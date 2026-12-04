"""Ağaç görsellerini üretir: 5 dal rengi, 4 süs teması x 3 yoğunluk, çoraplar, baston şekerler,
kalpler, hediyeler, saksı, yıldız ve ışık konumları (isiklar.json).

Kullanım:  python agac_gorselleri.py [--cikti ../gorseller]
"""
import math, json, random, os, argparse
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'gorseller')
W, H = 640, 960
SS = 3
SW, SH = W*SS, H*SS
CX = W/2
TOP, BOT, MAXHW = 118, 770, 262
S = lambda v: v*SS

def hw(y):
    t = max(0.0, (y-TOP)/(BOT-TOP))
    return MAXHW * (t ** 0.93) * (1 + 0.06*math.sin(t*math.pi*7.0))

def new_layer():
    img = Image.new('RGBA', (SW, SH), (0,0,0,0))
    return img, ImageDraw.Draw(img)

def save(img, name):
    img.resize((W, H), Image.LANCZOS).save(f'{OUT}/{name}.png', optimize=True)

def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(len(a)))

# ======================= layout (shared) =======================
rng = random.Random(11)
branches = []
for _ in range(1500):
    while True:
        y = rng.uniform(TOP+6, BOT-20)
        if rng.random() < (hw(y)/MAXHW)**0.6 + 0.08: break
    th = rng.uniform(0, 2*math.pi)
    branches.append((math.cos(th), y, th, hw(y)*rng.uniform(0.82, 1.06), rng.random()))
branches.sort(key=lambda b: b[0])

taken = []   # (x, y, r)
def free(x, y, r, pad):
    return all((x-a)**2 + (y-b)**2 >= (r+c+pad)**2 for a,b,c in taken)

def place(n, rmin, rmax, ymin, ymax, radfrac, pad, thmax=1.0):
    res = []; tries = 0
    while len(res) < n and tries < 20000:
        tries += 1
        y = rng.uniform(ymin, ymax)
        th = rng.uniform(-thmax, thmax)
        x = CX + hw(y)*rng.uniform(*radfrac)*math.sin(th)
        r = rng.uniform(rmin, rmax) * (0.78 + 0.22*(y-TOP)/(BOT-TOP))
        if not free(x, y, r, pad): continue
        taken.append((x, y, r)); res.append((x, y, r))
    return res

stockings = place(4, 28, 28, TOP+260, BOT-90, (0.35, 0.75), 18, 0.9)
canes = place(6, 24, 24, TOP+130, BOT-70, (0.3, 0.8), 14, 1.0)
orn_sets = [place(12, 13, 21, TOP+50, BOT-25, (0.4, 0.85), 14),
            place(10, 12, 19, TOP+50, BOT-25, (0.4, 0.85), 12),
            place(14, 10, 17, TOP+45, BOT-25, (0.35, 0.88), 8)]
lights = []
tries = 0
while len(lights) < 120 and tries < 30000:
    tries += 1
    y = rng.uniform(TOP+14, BOT-8)
    th = rng.uniform(-1.5, 1.5)
    x = CX + hw(y)*rng.uniform(0.45, 0.86)*math.sin(th)
    if any((x-a)**2 + (y-b)**2 < 17**2 for a,b in lights): continue
    if not free(x, y, 3, 3): continue
    lights.append((x, y))
_saved = list(taken); taken[:] = [(x, y, r) for (x, y, r) in _saved[:len(stockings)+len(canes)]]
hearts = place(10, 21, 26, TOP+90, BOT-40, (0.3, 0.82), 10, 1.0)
taken[:] = _saved + hearts

# ======================= foliage =======================
VARIANTS = {
    'yesil':  dict(base=[(34,92,52),(46,108,58)], tip=(70,132,74), frost=(110,150,120), snow=0.0, inner=(6,26,14)),
    'ladin':  dict(base=[(44,88,96),(56,104,108)], tip=(98,146,150), frost=(150,180,190), snow=0.0, inner=(8,24,28)),
    'karli':  dict(base=[(30,84,48),(40,98,54)], tip=(64,124,70), frost=(120,155,130), snow=0.55, inner=(6,24,14)),
    'beyaz':  dict(base=[(205,212,220),(225,230,236)], tip=(248,250,252), frost=(190,205,225), snow=0.0, inner=(120,130,145)),
    'pembe':  dict(base=[(214,120,156),(228,146,176)], tip=(250,196,214), frost=(240,210,225), snow=0.0, inner=(90,36,58)),
}

def foliage(name, v):
    img, d = new_layer()
    r = random.Random(99)
    cone = Image.new('L', (SW, SH), 0)
    cd = ImageDraw.Draw(cone)
    pts = []
    for i in range(101):
        y = TOP + 10 + (BOT-TOP-10)*i/100; pts.append((S(CX + hw(y)*0.62), S(y)))
    for i in range(100, -1, -1):
        y = TOP + 10 + (BOT-TOP-10)*i/100; pts.append((S(CX - hw(y)*0.62), S(y)))
    cd.polygon(pts, fill=255)
    cone = cone.filter(ImageFilter.GaussianBlur(S(3)))
    img.paste(v['inner'] + (255,), (0,0), cone)
    bright_tree = name in ('beyaz', 'pembe')
    for z, y, th, L, k in branches:
        sx = math.sin(th)
        x0, y0 = CX + sx*L*0.12, y
        x1 = CX + sx*L
        y1 = y + L*(0.18 + 0.14*k)
        steps = max(6, int(L/5))
        pts = []
        for i in range(steps+1):
            u = i/steps
            pts.append((x0 + (x1-x0)*u, y0 + (y1-y0)*(u**1.4) - 3*math.sin(u*math.pi), u))
        twig = ((52,36,22,255) if z > 0 else (25,20,12,255)) if not bright_tree else tuple(int(c*0.7) for c in v['base'][0]) + (255,)
        d.line([(S(p[0]), S(p[1])) for p in pts], fill=twig, width=int(S(1.2)) if z > 0 else SS)
        dirx, diry = x1-x0, y1-y0
        nl = math.hypot(dirx, diry) or 1; dirx /= nl; diry /= nl
        for (px, py, u) in pts:
            for side in (-1, 1):
                for _ in range(2):
                    ln = r.uniform(7, 13) * (0.7 + 0.5*(1-u)) * (0.7 + 0.3*abs(z))
                    ang = math.atan2(diry, dirx) + side*r.uniform(0.6, 1.15) + r.uniform(-0.15, 0.15)
                    ex = px + math.cos(ang)*ln*0.8 + dirx*ln*0.45
                    ey = py + math.sin(ang)*ln*0.8 + diry*ln*0.45 + ln*0.15
                    light = 0.16 + 0.82*((z+1)/2)**1.6
                    if bright_tree: light = 0.45 + 0.6*((z+1)/2)**1.4
                    light *= (0.50 + 0.65*u) if not bright_tree else (0.75 + 0.3*u)
                    ph = ((py-TOP)/(BOT-TOP))*7.0 % 1.0
                    light *= 0.80 + 0.30*(1-ph)
                    light *= 1.0 + 0.18*(-(px-CX)/MAXHW)
                    light *= 1.0 - 0.15*((py-TOP)/(BOT-TOP))
                    rv = r.random()
                    base = np.array(v['base'][0] if rv < 0.7 else v['base'][1], dtype=float)
                    if u > 0.8 and r.random() < 0.35: base = np.array(v['tip'], dtype=float)
                    if r.random() < 0.05: base = np.array(v['frost'], dtype=float)
                    snowy = v['snow'] > 0 and z > -0.3 and ey < py + 2 and r.random() < v['snow']*(0.4 + 0.6*u)
                    if snowy:
                        c = np.array([236, 242, 250]) * (0.75 + 0.3*((z+1)/2)) * r.uniform(0.92, 1.05)
                    else:
                        c = base*light*r.uniform(0.85, 1.15)
                    c = tuple(np.clip(c, 0, 255).astype(int)) + (255,)
                    d.line([(S(px), S(py)), (S(ex), S(ey))], fill=c, width=SS if r.random() < 0.6 else SS+1)
            if v['snow'] > 0 and z > 0.1 and r.random() < 0.10*v['snow']:
                rr = r.uniform(2, 4.5)
                d.ellipse([S(px-rr*1.4), S(py-rr-2), S(px+rr*1.4), S(py+rr*0.4-2)], fill=(246, 249, 255, 255))
    save(img, f'agac_{name}')

# ======================= base (pot + trunk + shadow) =======================
def base_layer():
    img, d = new_layer()
    shadow = Image.new('L', (SW, SH), 0)
    ImageDraw.Draw(shadow).ellipse([S(CX-230), S(868), S(CX+230), S(918)], fill=150)
    shadow = shadow.filter(ImageFilter.GaussianBlur(S(14)))
    img.paste((0,0,0,255), (0,0), shadow.point(lambda v: int(v*0.55)))
    for x in range(int(S(CX-22)), int(S(CX+22))):
        t = (x - S(CX-22)) / S(44)
        d.line([(x, S(700)), (x, S(800))], fill=lerp((92,60,34), (40,24,12), abs(t-0.35)/0.65)+(255,))
    pt, pb = 778, 890
    for y in range(int(S(pt)), int(S(pb))):
        ty = (y - S(pt)) / S(pb-pt)
        half = S(92 - 16*ty)
        n = 40
        for i in range(n):
            u0 = i/n; u1 = (i+1)/n; u = (u0+u1)/2
            br = 0.35 + 0.75*math.exp(-((u-0.30)/0.13)**2) + 0.25*math.exp(-((u-0.78)/0.08)**2) - 0.25*(abs(u-0.5)*2)**3
            br *= (1.0 - 0.18*ty)
            col = tuple(min(255, int(c*br)) for c in (212,160,70))
            d.line([(S(CX)-half + 2*half*u0, y), (S(CX)-half + 2*half*u1, y)], fill=col+(255,))
    for by in (pt+18, pb-16):
        ty = (S(by)-S(pt))/S(pb-pt); half = S(92-16*ty)
        d.line([(S(CX)-half, S(by)), (S(CX)+half, S(by))], fill=(120,82,30,255), width=int(S(3)))
        d.line([(S(CX)-half, S(by)+S(3)), (S(CX)+half, S(by)+S(3))], fill=(245,215,140,255), width=SS)
    d.ellipse([S(CX-96), S(pt-12), S(CX+96), S(pt+12)], fill=(150,105,40,255))
    d.ellipse([S(CX-90), S(pt-8), S(CX+90), S(pt+8)], fill=(55,35,15,255))
    save(img, 'saksi')

# ======================= gifts =======================
def gifts_layer():
    img, d = new_layer()
    sc = lambda p: [(S(a),S(b)) for a,b in p]
    shade = lambda c,f: tuple(min(255,int(v*f)) for v in c)+(255,)
    def gift(x, y, w, h, dpt, col, rib):
        dx, dy = dpt*0.55, -dpt*0.45
        for yy in range(int(S(y)), int(S(y+h))):
            t = (yy-S(y))/S(h)
            d.line([(S(x), yy), (S(x+w), yy)], fill=shade(col, 1.0-0.25*t))
        d.polygon(sc([(x,y),(x+dx,y+dy),(x+w+dx,y+dy),(x+w,y)]), fill=shade(col, 1.28))
        d.polygon(sc([(x+w,y),(x+w+dx,y+dy),(x+w+dx,y+h+dy),(x+w,y+h)]), fill=shade(col, 0.62))
        rw = w*0.09; cxr = x + w/2
        d.polygon(sc([(cxr-rw,y),(cxr+rw,y),(cxr+rw,y+h),(cxr-rw,y+h)]), fill=shade(rib,1.0))
        d.polygon(sc([(cxr-rw,y),(cxr-rw+dx,y+dy),(cxr+rw+dx,y+dy),(cxr+rw,y)]), fill=shade(rib,1.25))
        cyr = y+h*0.5
        d.polygon(sc([(x+w,cyr-rw),(x+w+dx,cyr-rw+dy),(x+w+dx,cyr+rw+dy),(x+w,cyr+rw)]), fill=shade(rib,0.65))
        mx, my = cxr+dx/2, y+dy/2
        d.polygon(sc([(x+dx/2, my-rw*0.6),(x+w+dx/2, my-rw*0.6),(x+w+dx/2, my+rw*0.6),(x+dx/2, my+rw*0.6)]), fill=shade(rib,1.15))
        for sgn in (-1,1):
            for k in range(14):
                t = k/13
                bx = mx + sgn*(4 + t*w*0.22); by = my - 6 - math.sin(t*math.pi)*h*0.18
                rr = 5.5 - 2*t
                d.ellipse([S(bx-rr),S(by-rr),S(bx+rr),S(by+rr)], fill=shade(rib, 1.15 - 0.35*t))
        d.ellipse([S(mx-6),S(my-12),S(mx+6),S(my)], fill=shade(rib,1.3))
    gift(118, 820, 96, 66, 46, (150, 16, 28), (230, 190, 95))
    gift(430, 838, 74, 52, 38, (236, 228, 210), (170, 20, 30))
    gift(212, 858, 60, 40, 30, (22, 70, 48), (210, 170, 80))
    save(img, 'hediyeler')

# ======================= ornaments =======================
def bauble(r, base, metal, rs):
    R = int(S(r)); sz = 2*R+2
    yy, xx = np.mgrid[0:sz, 0:sz].astype(np.float32)
    nx = (xx - R) / R; ny = (yy - R) / R
    rr = nx*nx + ny*ny
    mask = np.clip((1 - np.sqrt(rr)) * R / 1.2, 0, 1)
    nz = np.sqrt(np.clip(1 - rr, 0, 1))
    L = np.array([-0.55, -0.6, 0.58]); L = L/np.linalg.norm(L)
    diff = np.clip(nx*L[0] + ny*L[1] + nz*L[2], 0, 1)
    Hh = L + np.array([0,0,1]); Hh = Hh/np.linalg.norm(Hh)
    spec = np.clip(nx*Hh[0] + ny*Hh[1] + nz*Hh[2], 0, 1)
    sp = spec ** (25 if metal else 60)
    fres = (1 - nz) ** 2.5
    col = base[None,None,:] * (0.18 + 0.95*diff[...,None]**(0.9 if metal else 1.3))
    col = col + fres[...,None] * (base*0.5 + 40)[None,None,:] * 0.6
    env = np.zeros_like(diff)
    for _ in range(5):
        a = rs.uniform(0.2, 0.85); b = rs.uniform(-0.8, 0.8)
        env += np.exp(-(((nx - b)**2 + (ny - a)**2) / 0.004))
    col = col + env[...,None] * np.array([255, 210, 140])[None,None,:] * 0.6
    col = col + sp[...,None] * 255 * (0.9 if metal else 1.0)
    col = col + np.exp(-(((nx+0.35)**2)/0.02 + ((ny+0.42)**2)/0.008))[...,None]*120
    col = np.clip(col, 0, 255)
    return Image.fromarray(np.dstack([col.astype(np.uint8), (mask*255).astype(np.uint8)]), 'RGBA')

THEMES = {
    'klasik':  [((160,12,24),0),((160,12,24),0),((205,150,52),1),((222,196,150),1),((95,8,30),0)],
    'gumus':   [((200,205,212),1),((90,140,205),0),((232,236,242),0),((30,50,110),0),((170,195,225),1)],
    'ask':     [((180,10,40),0),((235,90,140),0),((205,140,120),1),((245,190,210),0),((120,6,30),0)],
    'renkli':  [((170,14,26),0),((205,150,52),1),((30,100,200),0),((25,125,60),0),((130,40,160),0),((225,90,150),0)],
}
def ornaments(theme, idx):
    img, d = new_layer()
    rs = random.Random(500 + idx)
    pal = THEMES[theme]
    for i, (x, y, r) in enumerate(orn_sets[idx]):
        col, metal = pal[(i*7 + idx*3) % len(pal)]
        d.line([(S(x), S(y-r-9)), (S(x), S(y-r-2))], fill=(200,170,90,255), width=SS)
        d.rectangle([S(x-r*0.28), S(y-r-4), S(x+r*0.28), S(y-r+2)], fill=(190,150,70,255))
        d.line([(S(x-r*0.28), S(y-r-3)), (S(x+r*0.28), S(y-r-3))], fill=(250,225,150,255), width=SS)
        b = bauble(r, np.array(col, dtype=np.float32), metal, rs)
        img.alpha_composite(b, (int(S(x)-b.width/2), int(S(y)-b.height/2)))
    save(img, f'susler_{theme}_{idx+1}')

# ======================= hearts =======================
def heart_mask(r):
    R = int(S(r)); sz = 2*R+4
    yy, xx = np.mgrid[0:sz, 0:sz].astype(np.float32)
    x = (xx - sz/2)/R*1.25; y = -(yy - sz/2)/R*1.25 + 0.25
    f = (x*x + y*y - 1)**3 - x*x*y**3
    m = (f <= 0).astype(np.float32)
    return gaussian_blur_np(m, 1.2)

def gaussian_blur_np(m, s):
    from scipy.ndimage import gaussian_filter
    return gaussian_filter(m, s)

def hearts_layer():
    from scipy.ndimage import gaussian_filter
    img, d = new_layer()
    cols = [(200,12,40), (236,84,140), (210,150,120), (170,8,36), (240,120,170)]
    for i, (x, y, r) in enumerate(hearts):
        m = heart_mask(r)
        hgt = gaussian_filter(m, S(r)*0.35)
        gy, gx = np.gradient(hgt); k = S(r)*1.2
        nx, ny, nz = -gx*k, -gy*k, np.ones_like(m)
        n = np.sqrt(nx*nx+ny*ny+nz*nz); nx/=n; ny/=n; nz/=n
        L = np.array([-0.55,-0.6,0.58]); L/=np.linalg.norm(L)
        dif = np.clip(nx*L[0]+ny*L[1]+nz*L[2], 0, 1)
        Hh = L+np.array([0,0,1]); Hh/=np.linalg.norm(Hh)
        sp = np.clip(nx*Hh[0]+ny*Hh[1]+nz*Hh[2], 0, 1)**40
        metal = (i % 5 == 2)
        base = np.array(cols[i % 5], np.float32)
        col = base[None,None,:]*(0.22 + 0.9*dif[...,None]) + 255*sp[...,None]*(0.9 if metal else 1.0)
        col += ((1-nz)**2.5)[...,None]*(base*0.5+40)*0.6
        arr = np.dstack([np.clip(col,0,255), m*255]).astype(np.uint8)
        hs = Image.fromarray(arr, 'RGBA').rotate([8,-10,5,-6,12,-4,7,-9,3][i % 9], resample=Image.BICUBIC, expand=True)
        px, py = int(S(x)-hs.width/2), int(S(y)-hs.height/2)
        d.line([(S(x), S(y - r*1.15 - 8)), (S(x), S(y - r*0.6))], fill=(210,180,100,255), width=SS)
        sh = Image.new('RGBA', hs.size, (0,0,0,0)); sh.putalpha(hs.split()[3].point(lambda v: int(v*0.4)).filter(ImageFilter.GaussianBlur(S(2))))
        img.alpha_composite(sh, (px+S(2), py+S(3)))
        img.alpha_composite(hs, (px, py))
    save(img, 'kalpler')

# ======================= stockings =======================
def stocking_sprite(col, cuff, w=44, h=64, seed=0):
    rs = np.random.RandomState(seed)
    Wp, Hp = int(S(w+20)), int(S(h+16))
    mask = Image.new('L', (Wp, Hp), 0)
    md = ImageDraw.Draw(mask)
    o = S(8)
    leg = [(o+S(4), o+S(10)), (o+S(30), o+S(10)), (o+S(30), o+S(h-24))]
    md.polygon([(o+S(4), o+S(10)), (o+S(30), o+S(10)), (o+S(30), o+S(h-22)), (o+S(4), o+S(h-14))], fill=255)
    md.ellipse([o+S(2), o+S(h-36), o+S(w+2), o+S(h-2)], fill=255)
    md.ellipse([o+S(4), o+S(h-30), o+S(22), o+S(h-6)], fill=255)
    mask = mask.filter(ImageFilter.GaussianBlur(1.2))
    m = np.asarray(mask).astype(np.float32)/255
    yy, xx = np.mgrid[0:Hp, 0:Wp].astype(np.float32)
    # cylindrical shading across leg + ambient
    shade = 0.55 + 0.55*np.exp(-((xx - (o+S(13)))/S(14))**2)
    shade *= 1.0 - 0.25*(yy/Hp)
    noise = rs.normal(0, 0.06, (Hp, Wp)).astype(np.float32)
    noise = np.asarray(Image.fromarray(((noise+0.5)*255).clip(0,255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.5))).astype(np.float32)/255 - 0.5
    rgb = np.array(col, dtype=np.float32)[None,None,:] * (shade + noise*0.6)[...,None]
    # knit stripes (subtle)
    rgb *= (1 + 0.05*np.sin(yy/S(2.2)))[...,None]
    img = np.dstack([np.clip(rgb,0,255), m*255]).astype(np.uint8)
    im = Image.fromarray(img, 'RGBA')
    # fur cuff
    cuff_img = Image.new('RGBA', (Wp, Hp), (0,0,0,0))
    cd = ImageDraw.Draw(cuff_img)
    for _ in range(900):
        fx = o + S(1) + rs.rand()*S(32); fy = o + S(1) + rs.rand()*S(14)
        rr = S(1.2 + rs.rand()*1.8)
        b = 0.78 + 0.22*rs.rand() - 0.15*((fx-o)/S(34))
        c = tuple(int(v*b) for v in cuff)
        cd.ellipse([fx-rr, fy-rr, fx+rr, fy+rr], fill=c+(255,))
    im.alpha_composite(cuff_img)
    # hanging loop
    ImageDraw.Draw(im).arc([o+S(2), o-S(6), o+S(10), o+S(4)], 180, 360, fill=(210,180,100,255), width=SS*2)
    return im

def stockings_layer():
    img, d = new_layer()
    cols = [((165,18,28),(245,245,240)), ((22,92,52),(245,245,240)), ((165,18,28),(245,245,240)), ((236,232,225),(170,20,30))]
    for i, (x, y, r) in enumerate(stockings):
        sp = stocking_sprite(*cols[i % 4], seed=i)
        ang = [8, -6, 5, -9][i % 4]
        sp = sp.rotate(ang, resample=Image.BICUBIC, expand=True)
        sh = Image.new('RGBA', sp.size, (0,0,0,0))
        sh.putalpha(sp.split()[3].point(lambda v: int(v*0.45)).filter(ImageFilter.GaussianBlur(S(2))))
        px, py = int(S(x)-sp.width/2), int(S(y)-sp.height/2)
        img.alpha_composite(sh, (px+S(3), py+S(4)))
        img.alpha_composite(sp, (px, py))
    save(img, 'coraplar')

# ======================= candy canes =======================
def cane_sprite(flip=False):
    L, R, wid = 52, 9, 4.6
    Wp, Hp = int(S(40)), int(S(70))
    im = Image.new('RGBA', (Wp, Hp), (0,0,0,0)); d = ImageDraw.Draw(im)
    path = []
    cx0, cy0 = S(14), S(14)
    # hook: semicircle from straight top
    for i in range(60):
        a = math.pi + i/59*math.pi   # 180 -> 360
        path.append((cx0 + S(R)*math.cos(a) + S(R), cy0 + S(R)*math.sin(a)))
    path = path[::-1]   # start at hook tip going over to stick
    # tip is at right end after reversal; build straight stick downward from left side
    stick_x = cx0
    for i in range(1, 80):
        path.append((stick_x, cy0 + S(L)*i/79))
    path = path[::-1]
    # arc length
    s = [0.0]
    for i in range(1, len(path)):
        s.append(s[-1] + math.hypot(path[i][0]-path[i-1][0], path[i][1]-path[i-1][1]))
    total = s[-1]
    for i in range(len(path)):
        for j in range(-12, 13):
            w = j/12
            # normal
            a = path[max(i-1,0)]; b = path[min(i+1,len(path)-1)]
            tx, ty = b[0]-a[0], b[1]-a[1]; tl = math.hypot(tx, ty) or 1
            nx, ny = -ty/tl, tx/tl
            px, py = path[i][0] + nx*w*S(wid), path[i][1] + ny*w*S(wid)
            stripe = ((s[i]/S(1) + w*5) / 9.0) % 1.0 < 0.5
            base = np.array([200, 20, 30]) if stripe else np.array([248, 244, 238])
            sh = math.sqrt(max(0, 1 - w*w))
            c = base*(0.45 + 0.6*sh) + 90*max(0, 1 - abs(w+0.35)/0.18)
            c = tuple(np.clip(c, 0, 255).astype(int)) + (255,)
            d.ellipse([px-SS*0.9, py-SS*0.9, px+SS*0.9, py+SS*0.9], fill=c)
    if flip: im = im.transpose(Image.FLIP_LEFT_RIGHT)
    return im

def canes_layer():
    img, d = new_layer()
    for i, (x, y, r) in enumerate(canes):
        sp = cane_sprite(flip=(i % 2 == 1)).rotate([10, -12, 6, -8, 14, -5][i], resample=Image.BICUBIC, expand=True)
        sh = Image.new('RGBA', sp.size, (0,0,0,0))
        sh.putalpha(sp.split()[3].point(lambda v: int(v*0.4)).filter(ImageFilter.GaussianBlur(S(2))))
        px, py = int(S(x)-sp.width/2), int(S(y)-sp.height/2)
        img.alpha_composite(sh, (px+S(3), py+S(4)))
        img.alpha_composite(sp, (px, py))
    save(img, 'bastonlar')

# ======================= star =======================
def star_layer():
    img, d = new_layer()
    cx, cy, R, r = CX, 86, 40, 16
    pts = []
    for i in range(10):
        rad = R if i % 2 == 0 else r
        a = -math.pi/2 + i*math.pi/5
        pts.append((S(cx + rad*math.cos(a)), S(cy + rad*math.sin(a))))
    C = (S(cx), S(cy))
    for i in range(10):
        p1 = pts[i]; p2 = pts[(i+1) % 10]
        mx = (p1[0]+p2[0])/2 - C[0]; my = (p1[1]+p2[1])/2 - C[1]
        n = math.hypot(mx, my); mx/=n; my/=n
        f = 0.55 + 0.45*(mx*-0.6 + my*-0.8)
        f = f if i % 2 == 0 else f*0.72
        f = max(0.25, min(1.25, f))
        d.polygon([C, p1, p2], fill=tuple(min(255, int(c*f)) for c in (250, 200, 90))+(255,))
    d.line(pts + [pts[0]], fill=(255, 235, 170, 255), width=SS)
    save(img, 'yildiz')

if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--cikti', default=OUT, help='görsellerin yazılacağı klasör')
    args = ap.parse_args()
    OUT = args.cikti
    os.makedirs(OUT, exist_ok=True)
    base_layer(); gifts_layer(); star_layer(); stockings_layer(); canes_layer(); hearts_layer()
    for t in THEMES:
        for i in range(3): ornaments(t, i)
    for n, v in VARIANTS.items(): foliage(n, v)
    with open(f'{OUT}/isiklar.json', 'w') as f:
        json.dump([[round(x/2, 1), round(y/2, 1)] for x, y in lights], f)
    print('tamam:', len(lights), 'ışık,', sum(len(s) for s in orn_sets), 'süs,', len(hearts), 'kalp')
