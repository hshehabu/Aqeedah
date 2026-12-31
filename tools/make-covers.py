# Covers for the home cards: app/assets/covers/<id>.webp.   py tools/make-covers.py [id ...]
# Some kitabs have a real coloured cover. The others start with a black-on-white title page:
# its own lettering is printed in cream on a cloth colour.
import os, sys
import pypdfium2 as P
from PIL import Image, ImageDraw, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PDF = os.environ.get('AQEEDAH_MEDIA', 'C:/Users/Admin/Music/Aqeedah') + '/kitab/'
W, H = 480, 672
CREAM = (244, 232, 205)
# id: (pdf page, cloth colour or None, crop as fractions left/top/right/bottom)
COVERS = {
    'droos': (1, (31, 92, 88), (.10, .20, .84, .72)),
    'thalatha': (1, None, (0, 0, 1, 1)),
    'shubuhat': (1, None, (.005, .005, .985, .985)),
    'usul-sunnah': (1, (110, 38, 48), (.08, .08, .94, .86)),
    'wasitiyya': (1, None, (0, 0, .975, 1)),
    'ubudiyyah': (1, (34, 56, 94), (.14, .06, .86, .96)),
    'ahbash': (2, (92, 66, 40), (.08, .07, .92, .95)),
    'barbahari': (1, None, (.005, .005, .985, .985)),
    'jahiliya': (1, None, (.01, .005, .99, .995)),
    'tahawiya': (1, (44, 70, 50), (.06, .16, .94, .70)),
    'fath-majeed': (1, (84, 46, 70), (.30, .10, .70, .27)),
}
os.makedirs(ROOT + '/app/assets/covers', exist_ok=True)
for name, (page, cloth, box) in COVERS.items():
    if sys.argv[1:] and name not in sys.argv[1:]: continue
    p = P.PdfDocument(PDF + name + '.pdf')[page - 1]
    im = p.render(scale=1400 / p.get_width()).to_pil().convert('RGB')
    im = im.crop((int(box[0] * im.width), int(box[1] * im.height), int(box[2] * im.width), int(box[3] * im.height)))
    if cloth is None:
        out = ImageOps.fit(im, (W, H), Image.LANCZOS)
    else:
        out = Image.new('RGB', (W, H), cloth)
        d = ImageDraw.Draw(out)
        soft = tuple((a * 3 + b) // 4 for a, b in zip(cloth, CREAM))
        line = tuple((a + b) // 2 for a, b in zip(cloth, CREAM))
        d.rectangle((W - 26, 0, W, H), fill=tuple(int(c * .82) for c in cloth))  # spine on the right
        d.rectangle((22, 22, W - 48, H - 22), outline=line, width=3)
        d.rectangle((31, 31, W - 57, H - 31), outline=soft, width=1)
        ink = ImageOps.invert(ImageOps.autocontrast(im.convert('L'), cutoff=1))
        ink.thumbnail((W - 130, H - 120), Image.LANCZOS)
        ink = ink.point(lambda v: 0 if v < 40 else min(255, int((v - 40) * 1.5)))
        x, y = 22 + (W - 70 - ink.width) // 2, (H - ink.height) // 2
        out.paste(Image.new('RGB', ink.size, CREAM), (x, y), ink)
    out.save(f'{ROOT}/app/assets/covers/{name}.webp', quality=82, method=6)
    print(name, os.path.getsize(f'{ROOT}/app/assets/covers/{name}.webp') // 1024, 'KB')
