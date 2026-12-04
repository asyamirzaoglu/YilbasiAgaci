"""Görselleri kaliteyi gözle fark edilmeyecek ölçüde koruyarak 256 renkli PNG'ye çevirir
(libimagequant). Fotoğraf yüzünün yerleştirildiği *_yuzbos.png dosyalarına dokunmaz.

Kullanım:  python sikistir.py [--klasor ../gorseller]
"""
import argparse, os
import imagequant
from PIL import Image


def main():
    here = os.path.dirname(os.path.abspath(__file__))
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('--klasor', default=os.path.join(here, '..', 'gorseller'))
    args = ap.parse_args()
    before = after = 0
    for name in sorted(os.listdir(args.klasor)):
        if not name.endswith('.png') or name.endswith('_yuzbos.png'):
            continue
        path = os.path.join(args.klasor, name)
        size = os.path.getsize(path); before += size
        im = Image.open(path).convert('RGBA')
        q = imagequant.quantize_pil_image(im, dithering_level=1.0, max_colors=256, min_quality=0, max_quality=100)
        tmp = path + '.tmp.png'
        q.save(tmp, optimize=True)
        if os.path.getsize(tmp) < size:
            os.replace(tmp, path)
        else:
            os.remove(tmp)
        after += os.path.getsize(path)
    print(f'{before/1e6:.1f} MB -> {after/1e6:.1f} MB')


if __name__ == '__main__':
    main()
