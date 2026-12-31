"""The pictures behind the playback notification, for the three dars apps: the title from the
cover, light on the colour of the kitab, in the middle of a square (phones cut off the sides).
   python tools/make-now-playing.py"""
import os
import subprocess
import tempfile
import numpy as np
from PIL import Image
H = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../..'))
CHROME = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
CREAM = (240, 231, 205); SIDE = 720

def title(cover, box, ground, light, width=430):
    c = np.asarray(Image.open(cover).convert('RGB').crop(box).resize(((box[2] - box[0]) * 3, (box[3] - box[1]) * 3), Image.LANCZOS)).astype(float)
    y = c @ [.3, .59, .11]; lo, hi = np.percentile(y, 3), np.percentile(y, 99.5)
    a = np.clip((y - lo) / (hi - lo), 0, 1); a = a if light else 1 - np.clip((y - np.percentile(y, .5)) / (np.percentile(y, 60) - np.percentile(y, .5)), 0, 1)
    a = np.clip((a - .35) / .4, 0, 1)                     # only the letters
    m = Image.fromarray((a * 255).astype('uint8')); m = m.crop(m.point(lambda v: 255 * (v > 90)).getbbox())
    m = m.resize((width, round(m.height * width / m.width)), Image.LANCZOS)
    if m.height > 200: m = m.resize((round(m.width * 200 / m.height), 200), Image.LANCZOS)
    o = Image.new('RGB', (SIDE, SIDE), ground); o.paste(CREAM, ((SIDE - m.width) // 2, (SIDE - m.height) // 2), m); return o

A = f'{H}/Aqeedah/app/assets/covers/'
made = {
    f'{H}/Riyad/app/assets/brand/now_playing.webp': title(f'{H}/Riyad/app/assets/brand/cover.webp', (85, 70, 365, 168), (25, 79, 61), True),
    'ahbash': title(A + 'ahbash.webp', (70, 84, 322, 172), (84, 58, 36), True),
    'droos': title(A + 'droos.webp', (95, 200, 365, 335), (29, 92, 88), True),
    'thalatha': title(A + 'thalatha.webp', (20, 112, 350, 178), (24, 78, 112), False),
    'ubudiyyah': title(A + 'ubudiyyah.webp', (90, 84, 350, 185), (30, 53, 92), True),
    'usul-sunnah': title(A + 'usul-sunnah.webp', (65, 140, 385, 318), (106, 33, 45), True),
    'wasitiyya': title(A + 'wasitiyya.webp', (40, 95, 440, 268), (122, 70, 28), False),
    'barbahari': title(A + 'barbahari.webp', (66, 66, 396, 201), (98, 42, 18), True),
    'jahiliya': title(A + 'jahiliya.webp', (50, 100, 376, 182), (118, 26, 24), True),
    'fath-majeed': title(A + 'fath-majeed.webp', (90, 255, 370, 425), (84, 46, 71), True, 380),
    'tahawiya': title(A + 'tahawiya.webp', (140, 225, 345, 305), (44, 70, 50), True, 330),
}
p = Image.open(A + 'shubuhat.webp').convert('RGB').crop((0, 0, 480, 420)).resize((SIDE, 630), Image.LANCZOS)   # an ornate cover: as it is
o = Image.new('RGB', (SIDE, SIDE), (48, 34, 28)); o.paste(p, (0, 45)); made['shubuhat'] = o
# Seerah's cover is drawn by the app, so Chrome draws its title (PIL does not join Arabic letters)
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as t:
    with open(f'{t}/a.html', 'w', encoding='utf8') as w:
        w.write(f"""<meta charset=utf8><style>@font-face{{font-family:A;src:url('file:///{H.replace(os.sep, '/')}/Raheeq/app/assets/fonts/ui/Amiri-Bold.ttf')}}
body{{margin:0;width:720px;height:720px;background:#5E241D;color:#DDBB86;font:92px A;display:flex;align-items:center;justify-content:center}}</style><div dir=rtl>الرحيق المختوم</div>""")
    subprocess.run([CHROME, '--headless=new', '--disable-gpu', '--allow-file-access-from-files', f'--user-data-dir={t}/u', '--window-size=900,900',
                    f'--screenshot={t}/a.png', f'file:///{t}/a.html'.replace(os.sep, '/')], check=True, capture_output=True, timeout=60)
    o = Image.open(f'{t}/a.png').convert('RGB').crop((0, 0, SIDE, SIDE))
made[f'{H}/Raheeq/app/assets/brand/now_playing.webp'] = o
for k, im in made.items(): im.save(k if '/' in k else f'{H}/Aqeedah/app/assets/now/{k}.webp', quality=84)
sheet = Image.new('RGB', (len(made) * 250, 110))
for i, im in enumerate(made.values()): sheet.paste(im.crop((0, 207, 720, 513)).resize((245, 104)), (i * 250, 3))
sheet.save(os.environ.get('SHEET', 'now.png'))
