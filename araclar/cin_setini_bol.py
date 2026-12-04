"""Cin setini (5 saç modeli x 6 saç rengi, şeffaf arka planlı tek görsel) programın
kullandığı katmanlara böler.

Her cin için şu dosyalar üretilir (gorseller klasörüne):
  cin_<model>_<renk>_govde.png     bacakları çıkarılmış gövde
  cin_<model>_<renk>_bacaksol.png  sol bacak (kalçadan döner)
  cin_<model>_<renk>_bacaksag.png  sağ bacak
  cin_<model>_<renk>_yuzbos.png    fotoğraf yüzünün yerleştirileceği boş ten bölgesi
ve tüm cinler için ortak ölçüler: cin_yuz.json

Satırlar saç modeli (uzun düz, uzun dalgalı, afro, kısa düz, kısa dalgalı),
sütunlar saç rengi (siyah, kahverengi, sarı, turuncu, pembe, beyaz) olmalıdır.
Bütün cinler aynı pozda olmalıdır.

Kullanım:  python cin_setini_bol.py cin_seti.png [--cikti ../gorseller]
"""
import argparse, json, os
import numpy as np
from PIL import Image, ImageFilter
from scipy.ndimage import gaussian_filter, binary_dilation, binary_closing, binary_fill_holes, label

Image.MAX_IMAGE_PIXELS = None
STYLES = ['uzun_duz', 'uzun_dalgali', 'afro', 'kisa_duz', 'kisa_dalgali']
COLORS = ['siyah', 'kahve', 'sari', 'turuncu', 'pembe', 'beyaz']

W, H = 600, 899          # her cin bu boyuta getirilir (ekranda 150x225, 4 kat yoğunluk)
ELF_H, TOP = 860, 20     # cinin şapka tepesinden ayakkabı altına yüksekliği ve üst boşluk
CUT, EXT, SPLIT = 676, 40, 302   # bacak kesim çizgisi, etek altına uzatma, iki bacağın ayrımı
yy, xx = np.mgrid[0:H, 0:W]
FACE_EL = ((xx - 304)/110.0)**2 + ((yy - 306)/84.0)**2 < 1

GEOMETRY = dict(tEye=280, tCx=304, tHalfW=104, tCy=308, tRy=78,
                handL=[62, 480], handR=[492, 524], pivotLegL=[262, 646], pivotLegR=[340, 646], W=W, H=H)


def row_bands(alpha):
    """Satırlar arasındaki boş şeritlere göre cin satırlarını bulur."""
    filled = (alpha > 40).sum(1) >= 3
    bands, y = [], 0
    while y < len(filled):
        if filled[y]:
            y0 = y
            while y < len(filled) and filled[y]:
                y += 1
            if y - y0 > 200:
                bands.append((y0, y))
        y += 1
    return bands


def cut_cells(sheet):
    """Görseli satır satır tarar; her satırdaki en büyük 6 parçayı (cinleri) soldan sağa döndürür."""
    A = np.asarray(sheet)
    cells = []
    for y0, y1 in row_bands(A[..., 3]):
        band = A[y0:y1]
        lab, n = label(band[..., 3] > 40)
        sizes = np.bincount(lab.ravel()); sizes[0] = 0
        big = [i for i in np.argsort(sizes)[::-1] if sizes[i] > sizes.max()*0.25][:6]
        comps = []
        for i in big:
            ys, xs = np.nonzero(lab == i)
            comps.append((xs.min(), xs.max(), ys.min(), ys.max()))
        comps.sort()
        row = []
        for x0, x1, cy0, cy1 in comps:
            crop = band[cy0:cy1 + 1, x0:x1 + 1].copy()
            crop[..., 3] = np.where(lab[cy0:cy1 + 1, x0:x1 + 1] > 0, crop[..., 3], 0)
            row.append(Image.fromarray(crop))
        cells.append(row)
    return cells


def normalize(cell):
    """Cini ortak ölçeğe ve konuma getirir: boyu ELF_H, bacakları ortada."""
    a = np.asarray(cell)[..., 3] > 40
    h, w = a.shape
    xs = np.nonzero(a[int(h*0.80):int(h*0.90)].any(0))[0]
    legs_cx = (xs.min() + xs.max())/2
    k = ELF_H/h
    small = cell.resize((max(1, int(w*k)), ELF_H), Image.LANCZOS)
    canvas = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    canvas.alpha_composite(small, (int(W/2 - legs_cx*k), TOP))
    # komşu cinlerden kalan parçaları temizle: ana parça ve onun içindeki küçük parçalar kalır
    A = np.asarray(canvas).copy()
    lab, n = label(A[..., 3] > 10)
    sizes = np.bincount(lab.ravel()); sizes[0] = 0
    main = sizes.argmax()
    ys, xs = np.nonzero(lab == main)
    keep = np.zeros(n + 1, bool); keep[main] = True
    for i in range(1, n + 1):
        if i == main or sizes[i] < 30:
            continue
        iy, ix = np.nonzero(lab == i)
        if xs.min() + 20 < ix.mean() < xs.max() - 20 and ys.min() < iy.mean() < ys.max():
            keep[i] = True
    A[..., 3] = np.where(keep[lab], A[..., 3], 0)
    return Image.fromarray(A)


def hsv(rgb):
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    mx = rgb.max(2); mn = rgb.min(2); d = np.maximum(mx - mn, 1e-6)
    s = np.where(mx > 0, (mx - mn)/np.maximum(mx, 1e-6), 0)
    h = np.where(mx == r, ((g - b)/d) % 6, np.where(mx == g, (b - r)/d + 2, (r - g)/d + 4))*60
    return h, s, mx


def save(arr, out, name):
    Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGBA').save(os.path.join(out, name + '.png'), optimize=True)


def split_elf(im, name, out):
    # büyük görselden küçültüldüğü için hafif netleştirme
    rgb = im.convert('RGB').filter(ImageFilter.UnsharpMask(radius=1.3, percent=55, threshold=2))
    src = np.dstack([np.asarray(rgb), np.asarray(im)[..., 3]]).astype(np.float32)
    a = src[..., 3]/255
    h, s, v = hsv(src[..., :3]/255)

    # bacaklar: kalçadan dönebilmeleri için üst kısımları etek altına doğru uzatılır
    legL = (yy >= CUT) & (xx >= 170) & (xx < SPLIT) & (a > 0)
    legR = (yy >= CUT) & (xx >= SPLIT) & (xx < 430) & (a > 0)
    def leg_layer(m):
        o = np.zeros_like(src); o[m] = src[m]
        row = o[CUT + 2].copy()
        for y in range(CUT - EXT, CUT + 2):
            o[y] = row
        return o
    save(leg_layer(legL), out, name + '_bacaksol')
    save(leg_layer(legR), out, name + '_bacaksag')

    body = src.copy()
    body[legL | legR, 3] = 0
    save(body, out, name + '_govde')

    # boş yüz: ten bölgesi + gözler, ağız ve kaşlar (sabit konumlar; bütün cinler aynı pozda)
    skin = (h > 3) & (h < 34) & (s > 0.16) & (s < 0.56) & (v > 0.55) & (a > 0.9) & FACE_EL & (yy >= 222)
    lab, n = label(skin)
    if n:
        sizes = np.bincount(lab.ravel()); sizes[0] = 0
        skin = lab == sizes.argmax()
    zone = FACE_EL & (yy >= 222) & (a > 0.5)
    rr = np.sqrt(((xx - 304)/110.0)**2 + ((yy - 306)/84.0)**2)
    brows = (((xx - 250)/42.0)**2 + ((yy - 242)/11.0)**2 < 1) | (((xx - 356)/42.0)**2 + ((yy - 244)/11.0)**2 < 1)
    reg = binary_fill_holes(binary_closing(skin | (rr < 0.80) | brows, iterations=3)) & zone
    w = (skin & (v > 0.62)).astype(np.float32)
    def smooth_skin(sig):
        return gaussian_filter(src[..., :3]*w[..., None], (sig, sig, 0))/(gaussian_filter(w, sig)[..., None] + 1e-5)
    blank = src.copy()
    blank[..., :3] = 0.5*smooth_skin(7) + 0.5*smooth_skin(20)
    soft = np.clip(gaussian_filter(reg.astype(np.float32), 2.2)*1.25, 0, 1)*binary_dilation(reg, iterations=3)
    blank[..., 3] = soft*a*255
    save(blank, out, name + '_yuzbos')


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('set', help='şeffaf arka planlı cin seti (PNG)')
    ap.add_argument('--cikti', default=os.path.join(here, '..', 'gorseller'), help='çıktı klasörü')
    args = ap.parse_args()
    os.makedirs(args.cikti, exist_ok=True)
    cells = cut_cells(Image.open(args.set).convert('RGBA'))
    if len(cells) != len(STYLES) or any(len(r) != len(COLORS) for r in cells):
        raise SystemExit(f'Beklenen 5 satır x 6 sütun, bulunan: {[len(r) for r in cells]}')
    for r, row in enumerate(cells):
        for c, cell in enumerate(row):
            name = f'cin_{STYLES[r]}_{COLORS[c]}'
            split_elf(normalize(cell), name, args.cikti)
            print(name)
    with open(os.path.join(args.cikti, 'cin_yuz.json'), 'w') as f:
        json.dump(GEOMETRY, f)


if __name__ == '__main__':
    main()
