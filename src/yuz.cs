// Yılbaşı cini için yüz yerleştirme.
// Fotoğraftaki yüzün ayrıntıları (göz, burun, ağız) alınır; ten rengi ve ışık
// cinin yüzünden gelir. Kenarlar yumuşak geçişle kaynaştırılır.
using System;
using System.Drawing;
using System.Drawing.Drawing2D;
using System.Drawing.Imaging;
using System.Runtime.InteropServices;

public static class CinYuz
{
    // Fotoğrafı EXIF yönüne göre düzeltir, gerekirse küçültür ve PNG olarak kaydeder.
    public static void NormalizePhoto(string src, string dst, int maxSide)
    {
        using (Image img = Image.FromFile(src))
        {
            if (Array.IndexOf(img.PropertyIdList, 0x0112) >= 0)
            {
                int o = img.GetPropertyItem(0x0112).Value[0];
                RotateFlipType t = RotateFlipType.RotateNoneFlipNone;
                switch (o)
                {
                    case 2: t = RotateFlipType.RotateNoneFlipX; break;
                    case 3: t = RotateFlipType.Rotate180FlipNone; break;
                    case 4: t = RotateFlipType.Rotate180FlipX; break;
                    case 5: t = RotateFlipType.Rotate90FlipX; break;
                    case 6: t = RotateFlipType.Rotate90FlipNone; break;
                    case 7: t = RotateFlipType.Rotate270FlipX; break;
                    case 8: t = RotateFlipType.Rotate270FlipNone; break;
                }
                img.RotateFlip(t);
            }
            double k = Math.Min(1.0, (double)maxSide / Math.Max(img.Width, img.Height));
            int w = Math.Max(1, (int)Math.Round(img.Width * k)), h = Math.Max(1, (int)Math.Round(img.Height * k));
            using (Bitmap b = new Bitmap(w, h, PixelFormat.Format32bppArgb))
            {
                using (Graphics g = Graphics.FromImage(b))
                {
                    g.InterpolationMode = InterpolationMode.HighQualityBicubic;
                    g.PixelOffsetMode = PixelOffsetMode.HighQuality;
                    g.Clear(Color.White);
                    g.DrawImage(img, 0, 0, w, h);
                }
                b.Save(dst, ImageFormat.Png);
            }
        }
    }

    static int[] ReadPixels(Bitmap src, out int w, out int h)
    {
        w = src.Width; h = src.Height;
        using (Bitmap b = new Bitmap(w, h, PixelFormat.Format32bppArgb))
        {
            using (Graphics g = Graphics.FromImage(b))
            {
                g.CompositingMode = CompositingMode.SourceCopy;
                g.InterpolationMode = InterpolationMode.NearestNeighbor;
                g.DrawImage(src, new Rectangle(0, 0, w, h), 0, 0, w, h, GraphicsUnit.Pixel);
            }
            BitmapData d = b.LockBits(new Rectangle(0, 0, w, h), ImageLockMode.ReadOnly, PixelFormat.Format32bppArgb);
            int[] px = new int[w * h];
            for (int y = 0; y < h; y++)
                Marshal.Copy(IntPtr.Add(d.Scan0, y * d.Stride), px, y * w, w);
            b.UnlockBits(d);
            return px;
        }
    }

    static double Clamp(double v, double a, double b) { return v < a ? a : (v > b ? b : v); }
    static int Clampi(int v, int a, int b) { return v < a ? a : (v > b ? b : v); }

    // ---- hızlı Gauss bulanıklığı (3 kutu bulanıklığı) ----
    static void BoxH(float[] s, float[] d, int w, int h, int r)
    {
        float iarr = 1f / (r + r + 1);
        for (int y = 0; y < h; y++)
        {
            int row = y * w; float val = 0;
            for (int k = -r - 1; k < r; k++) val += s[row + Clampi(k, 0, w - 1)];
            for (int x = 0; x < w; x++)
            {
                val += s[row + Clampi(x + r, 0, w - 1)] - s[row + Clampi(x - r - 1, 0, w - 1)];
                d[row + x] = val * iarr;
            }
        }
    }
    static void BoxV(float[] s, float[] d, int w, int h, int r)
    {
        float iarr = 1f / (r + r + 1);
        for (int x = 0; x < w; x++)
        {
            float val = 0;
            for (int k = -r - 1; k < r; k++) val += s[Clampi(k, 0, h - 1) * w + x];
            for (int y = 0; y < h; y++)
            {
                val += s[Clampi(y + r, 0, h - 1) * w + x] - s[Clampi(y - r - 1, 0, h - 1) * w + x];
                d[y * w + x] = val * iarr;
            }
        }
    }
    static float[] Blur(float[] src, int w, int h, double sigma)
    {
        float[] a = (float[])src.Clone();
        if (sigma < 0.5) return a;
        int n = 3;
        double wIdeal = Math.Sqrt(12 * sigma * sigma / n + 1);
        int wl = (int)Math.Floor(wIdeal); if (wl % 2 == 0) wl--;
        int wu = wl + 2;
        double mIdeal = (12 * sigma * sigma - n * wl * wl - 4 * n * wl - 3 * n) / (-4.0 * wl - 4);
        int m = (int)Math.Round(mIdeal);
        float[] b = new float[a.Length];
        for (int i = 0; i < n; i++)
        {
            int size = i < m ? wl : wu;
            int r = (size - 1) / 2;
            BoxH(a, b, w, h, r);
            BoxV(b, a, w, h, r);
        }
        return a;
    }

    // Fotoğrafta göz hizasını bulur: kutunun orta bölgesinde en koyu satır (göz bebekleri, kirpikler).
    static double EyeLine(int[] pp, int PW, int PH, double bx, double by, double bw, double bh)
    {
        int y0 = Clampi((int)(by + 0.18 * bh), 0, PH - 1), y1 = Clampi((int)(by + 0.62 * bh), y0 + 1, PH);
        int x0 = Clampi((int)(bx + 0.2 * bw), 0, PW - 1), x1 = Clampi((int)(bx + 0.8 * bw), x0 + 1, PW);
        int n = y1 - y0, wN = x1 - x0, k = Math.Max(3, wN / 6);
        double[] prof = new double[n];
        float[] row = new float[wN];
        for (int y = y0; y < y1; y++)
        {
            for (int x = x0; x < x1; x++)
            {
                int c = pp[y * PW + x];
                row[x - x0] = (((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255)) / 3f;
            }
            Array.Sort(row);
            double sum = 0; for (int i = 0; i < k; i++) sum += row[i];
            prof[y - y0] = sum / k;
        }
        int rad = Math.Max(1, (int)(bh * 0.03));
        double best = double.MaxValue; int bi = n / 2;
        for (int i = 0; i < n; i++)
        {
            double s = 0; int c = 0;
            for (int j = Math.Max(0, i - rad); j <= Math.Min(n - 1, i + rad); j++) { s += prof[j]; c++; }
            s /= c;
            if (s < best) { best = s; bi = i; }
        }
        return y0 + bi;
    }

    // photoPng: NormalizePhoto çıktısı. (bx,by,bw,bh): bulunan yüz kutusu.
    // blankPng: cinin boş (yüzsüz) ten katmanı. outPng: sonuç.
    // offX/offY: kaydırma (kutuya göre), zoom: yakınlık, yaw: yüz yönü, mirror: aynala.
    // tEye/tCx/tHalfW/tCy/tRy: cinin yüz alanı (göz hizası, merkez, yarı genişlik, elips merkezi ve yüksekliği).
    public static void Blend(string photoPng, double bx, double by, double bw, double bh,
                             string blankPng, string outPng, double offX, double offY, double zoom,
                             double yaw, bool mirror, double tEye, double tCx, double tHalfW, double tCy, double tRy)
    {
        int PW, PH, W, H;
        int[] pp, bp;
        using (Bitmap ph = new Bitmap(photoPng)) pp = ReadPixels(ph, out PW, out PH);
        using (Bitmap bl = new Bitmap(blankPng)) bp = ReadPixels(bl, out W, out H);

        double eye = EyeLine(pp, PW, PH, bx, by, bw, bh);
        double sxk = (2 * tHalfW) / (1.08 * bw) * 0.95 * zoom;
        double syk = sxk * 0.82;
        double scx = bx + bw / 2 + offX * bw;
        double sey = eye + offY * bh;
        double ecx = tCx, ecy = tCy;
        double erx = tHalfW * 1.02, ery = tRy;

        int N = W * H;
        float[] PR = new float[N], PG = new float[N], PB = new float[N];
        float[] TR = new float[N], TG = new float[N], TB = new float[N], AT = new float[N];
        float[] M = new float[N], RR = new float[N];

        for (int y = 0; y < H; y++)
        {
            for (int x = 0; x < W; x++)
            {
                int i = y * W + x;
                int a = bp[i];
                AT[i] = ((a >> 24) & 255) / 255f;
                TR[i] = (a >> 16) & 255; TG[i] = (a >> 8) & 255; TB[i] = a & 255;

                double u = Clamp((x - tCx) / tHalfW, -1.5, 1.5);
                double u2 = u + yaw * (1 - Math.Min(u * u, 1));
                double dxs = u2 * tHalfW / sxk;
                if (mirror) dxs = -dxs;
                double sx = Clamp(scx + dxs, 0, PW - 1.001);
                double sy = Clamp(sey + (y - tEye) / syk, 0, PH - 1.001);
                int x0 = (int)sx, y0 = (int)sy;
                int x1 = Math.Min(x0 + 1, PW - 1), y1 = Math.Min(y0 + 1, PH - 1);
                double fx = sx - x0, fy = sy - y0;
                int c00 = pp[y0 * PW + x0], c10 = pp[y0 * PW + x1], c01 = pp[y1 * PW + x0], c11 = pp[y1 * PW + x1];
                for (int ch = 0; ch < 3; ch++)
                {
                    int sh = 16 - ch * 8;
                    double v = ((c00 >> sh) & 255) * (1 - fx) * (1 - fy) + ((c10 >> sh) & 255) * fx * (1 - fy)
                             + ((c01 >> sh) & 255) * (1 - fx) * fy + ((c11 >> sh) & 255) * fx * fy;
                    if (ch == 0) PR[i] = (float)v; else if (ch == 1) PG[i] = (float)v; else PB[i] = (float)v;
                }
                double dx = (x - ecx) / erx, dy = (y - ecy) / ery;
                double r = Math.Sqrt(dx * dx + dy * dy);
                RR[i] = (float)r;
                double m = Clamp((1 - r) / 0.25, 0, 1);
                M[i] = (float)(m * m * (3 - 2 * m));
            }
        }

        // Teni cinin pürüzsüz 3D görünümüne yaklaştır: kenarları koruyan hafif yumuşatma
        {
            float[] BR = Blur(PR, W, H, 2.0), BG = Blur(PG, W, H, 2.0), BB = Blur(PB, W, H, 2.0);
            for (int i = 0; i < N; i++)
            {
                double dd = (Math.Abs(PR[i] - BR[i]) + Math.Abs(PG[i] - BG[i]) + Math.Abs(PB[i] - BB[i])) / 3.0;
                double wsm = 0.7 * Clamp(1 - dd / 18.0, 0, 1);
                PR[i] += (float)((BR[i] - PR[i]) * wsm);
                PG[i] += (float)((BG[i] - PG[i]) * wsm);
                PB[i] += (float)((BB[i] - PB[i]) * wsm);
            }
        }

        // Yüzün kendi ten rengi (merkez bölgenin ortalaması)
        double sr = 0, sg = 0, sb = 0; int cnt = 0;
        for (int i = 0; i < N; i++) if (RR[i] < 0.45) { sr += PR[i]; sg += PG[i]; sb += PB[i]; cnt++; }
        if (cnt == 0) { cnt = 1; sr = sg = sb = 128; }
        sr /= cnt; sg /= cnt; sb /= cnt;
        double rsum = sr + sg + sb + 1, cr = sr / rsum, cg = sg / rsum, rl = (sr + sg + sb) / 3;

        // Dış kenarda tene benzemeyen pikselleri (saç, arka plan) yumuşakça çıkar
        float[] SK = new float[N];
        for (int i = 0; i < N; i++)
        {
            double sum = PR[i] + PG[i] + PB[i] + 1;
            double dcx = PR[i] / sum - cr, dcy = PG[i] / sum - cg;
            double dc = Math.Sqrt(dcx * dcx + dcy * dcy) / 0.045;
            double dl = Math.Abs((PR[i] + PG[i] + PB[i]) / 3 - rl) / 110.0;
            double sk = Clamp(1.6 - (dc + dl), 0, 1);
            double inner = Clamp((0.70 - RR[i]) / 0.12, 0, 1);
            SK[i] = (float)Math.Max(sk, inner);
        }
        SK = Blur(SK, W, H, erx * 0.06);
        for (int i = 0; i < N; i++) M[i] *= SK[i] * AT[i];

        // Düşük frekans (renk + ışık) aktarımı
        double sig = 0.35 * erx;
        float[] Wt = new float[N];
        for (int i = 0; i < N; i++) Wt[i] = RR[i] < 1.05 ? Math.Max(M[i], 0.001f) : 0f;
        float[] WtB = Blur(Wt, W, H, sig);
        float[] ATB = Blur(AT, W, H, sig);
        float[] tmp = new float[N];
        float[][] P = { PR, PG, PB }, T = { TR, TG, TB };
        float[][] LP = new float[3][], LT = new float[3][];
        for (int c = 0; c < 3; c++)
        {
            for (int i = 0; i < N; i++) tmp[i] = P[c][i] * Wt[i];
            LP[c] = Blur(tmp, W, H, sig);
            for (int i = 0; i < N; i++) tmp[i] = T[c][i] * AT[i];
            LT[c] = Blur(tmp, W, H, sig);
            for (int i = 0; i < N; i++)
            {
                LP[c][i] /= (WtB[i] + 1e-4f);
                LT[c][i] /= (ATB[i] + 1e-4f);
            }
        }

        int[] outPx = new int[N];
        for (int i = 0; i < N; i++)
        {
            int a = (bp[i] >> 24) & 255;
            if (a == 0) { outPx[i] = 0; continue; }
            int[] rgb = new int[3];
            for (int c = 0; c < 3; c++)
            {
                double ratio = Clamp(P[c][i] / Math.Max(LP[c][i], 1.0), 0.05, 4.0);
                double R = Clamp(LT[c][i] * Math.Pow(ratio, 1.2), 0, 255);
                double v = T[c][i] * (1 - M[i]) + R * M[i];
                rgb[c] = (int)Clamp(Math.Round(v), 0, 255);
            }
            outPx[i] = (a << 24) | (rgb[0] << 16) | (rgb[1] << 8) | rgb[2];
        }

        using (Bitmap ob = new Bitmap(W, H, PixelFormat.Format32bppArgb))
        {
            BitmapData d = ob.LockBits(new Rectangle(0, 0, W, H), ImageLockMode.WriteOnly, PixelFormat.Format32bppArgb);
            for (int y = 0; y < H; y++)
                Marshal.Copy(outPx, y * W, IntPtr.Add(d.Scan0, y * d.Stride), W);
            ob.UnlockBits(d);
            ob.Save(outPng, ImageFormat.Png);
        }
    }
}
