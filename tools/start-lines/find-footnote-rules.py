"""Finds the short rule above the footnotes on each lesson's last page, below where the next lesson
starts, so the app softens only the next lesson's text and leaves those footnotes clear.

   py -3.12 tools/start-lines/find-footnote-rules.py   -> data/footnote_rules.json {kitab: {lesson: [page, top]}}

Reads app/assets/data/lessons.json (run tools/build-app-data.js first, then again after this).
Checked by eye on the page images (2026-12-24): right on every page kept. A page with no rule
found simply fades to the bottom, as before.
"""
import json, os, pymupdf

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
KITAB = os.environ.get('AQEEDAH_MEDIA', 'C:/Users/Admin/Music/Aqeedah') + '/kitab'
# Photographed pages with red matn: lines inside the sharh look like rules there.
SKIP = {'shubuhat'}


def rule(pm, top):
    """Top of the first thin, short, solitary horizontal line below [top] (shares of the page)."""
    W, H, s = pm.w, pm.h, pm.samples
    dark = lambda x, y: s[y * W + x] < 200
    y = int(H * (top + .03))
    while y < H - 2:
        run = cur = start = bs = gap = 0  # longest dark run on the row; gaps up to 3px (faint scans)
        for x in range(W):
            if dark(x, y):
                if cur == 0: start = x
                cur += 1 + gap; gap = 0
            elif cur:
                gap += 1
                if gap > 3:
                    if cur > run: run, bs = cur, start
                    cur = gap = 0
        if cur > run: run, bs = cur, start
        if .08 * W <= run <= .75 * W:
            t = y
            while t + 1 < H and sum(dark(x, t + 1) for x in range(bs, bs + run)) > .8 * run: t += 1
            clear = lambda yy: 0 <= yy < H and sum(dark(x, yy) for x in range(bs, bs + run)) < .08 * run
            if t - y + 1 <= max(3, .006 * H) and all(clear(yy) for yy in (y - 3, y - 2, t + 2, t + 3)):
                return round(y / H, 4)
            y = t + 1
        y += 1
    return None


if __name__ == '__main__':
    data = json.load(open(f'{ROOT}/app/assets/data/lessons.json', encoding='utf8'))
    ids = {k['n']: k['id'] for k in data['kutub']}
    out, docs = {}, {}
    for l, nxt in zip(data['lessons'], data['lessons'][1:]):
        k = ids[l['kitab']]
        if k in SKIP or nxt['kitab'] != l['kitab'] or not nxt.get('line') or nxt['page'] != l['to']: continue
        d = docs.setdefault(k, pymupdf.open(f'{KITAB}/{k}.pdf'))
        y = rule(d[l['to'] - 1].get_pixmap(dpi=90, colorspace=pymupdf.csGRAY), nxt['line'][0])
        if y: out.setdefault(k, {})[str(l['n'])] = [l['to'], y]
    json.dump(out, open(f'{ROOT}/data/footnote_rules.json', 'w', encoding='utf8', newline='\n'), indent=1)
    print({k: len(v) for k, v in out.items()})
