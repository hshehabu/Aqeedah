"""Where on its page every lesson of a scanned kitab begins: the first line that is read on from.
   py -3.12 tools/start-lines/find-starts.py barbahari [first last]   -> data/start_lines.json, data/start_pages.json
From <media>/data/ocr/<kitab>/NN.tsv (Tesseract's lines) and <media>/data/match/<kitab>/NNN.json, end-NNN.json, more-NNN.json
(transcripts). data/line-fixes.json holds what was decided by ear or eye: {"barbahari": {"7": [9, "والإيمان بالميزان"]}},
the page and how the line begins, or null for no marker. A third item "above" puts the marker on the line just above
that one, for a line the OCR missed: {"7": [10, "ويسقط في جهنم", "above"]}."""
import csv, glob, json, math, os, re, sys, unicodedata
from collections import Counter
sys.stdout.reconfigure(encoding='utf-8')
HERE = os.path.dirname(os.path.abspath(__file__)); DATA = f'{HERE}/../../data'
KITAB = sys.argv[1]; M = os.environ.get('AQEEDAH_MEDIA', 'C:/Users/Admin/Music/Aqeedah') + '/data'

def norm(s):
    s = unicodedata.normalize('NFKC', s); s = re.sub('[\u064b-\u065f\u0670\u0640]', '', s)
    s = re.sub('[أإآٱ]', 'ا', s).replace('ى', 'ي').replace('ئ', 'ي').replace('ة', 'ه').replace('ؤ', 'و')
    return re.sub(r'\s+', ' ', re.sub('[^ء-ي ]', ' ', s)).strip()
def grams(s): return {s[i:i + 4] for i in range(len(s) - 3)}

def read_lines():
    """[page, top, bottom, text] of the kitab's own text; the header and the footnotes left out."""
    out = []
    for f in sorted(glob.glob(f'{M}/ocr/{KITAB}/*.tsv')):
        rows, height, number = {}, 1, int(os.path.basename(f)[:2])
        for r in csv.DictReader(open(f, encoding='utf-8'), delimiter='\t', quoting=csv.QUOTE_NONE):
            if r['level'] == '1': height = int(r['height'])
            if r['level'] == '4': rows[r['block_num'], r['par_num'], r['line_num']] = [int(r['top']), int(r['height']), []]
            if r['level'] == '5' and r['text'].strip(): rows[r['block_num'], r['par_num'], r['line_num']][2].append(r['text'])
        for top, h, words in sorted(rows.values()):
            raw = ' '.join(words); text = norm(raw)
            if top > height * .12 and re.match(r'\W*[\(١-٩0-9].{0,8}\)', raw) and '[' not in raw[:3] and ']' not in raw[:10]: break    # the footnotes begin
            if len(text) > 7 and top > height * (.04 if number in (7, 8) else .09): out.append([number, top / height, (top + h) / height, text])
    return out

LINES = read_lines(); OWN = [grams(l[3]) for l in LINES]
PAIR = [grams(l[3] + ' ' + (LINES[i + 1][3] if i + 1 < len(LINES) else '')) for i, l in enumerate(LINES)]
DF = Counter(x for g in OWN for x in g); W = lambda x: math.log(len(LINES) / DF.get(x, 1))

def evidence(heard):
    """Heard sentences that clearly come from one line: (time, line, quality, margin, heard)."""
    out, seen = [], set()
    for t, text in heard:
        key = norm(text); g = grams(key)
        if len(g) < 9 or key in seen: continue
        seen.add(key); total = sum(map(W, g))
        s = sorted(((sum(W(x) for x in g & PAIR[i]), sum(W(x) for x in g & OWN[i]), -i) for i in range(len(LINES))), reverse=True)
        line = -s[0][2]; far = next((b for b, _, j in s if abs(-j - line) > 1), 0)
        if s[0][0] / total > .5 and s[0][0] - far > 12: out.append((t, line, round(s[0][0] / total, 2), round(s[0][0] - far), text))
    return out

def load(f, default=None): return json.load(open(f, encoding='utf-8')) if os.path.exists(f) else default
def say(i): return f'p{LINES[i][0]} #{i} {LINES[i][3][:62]}'

if __name__ == '__main__':
    T = f'{M}/match/{KITAB}'; fixes = load(f'{DATA}/line-fixes.json', {}).get(KITAB, {}); starts = {}
    todo = sorted(int(os.path.basename(f)[:3]) for f in glob.glob(f'{T}/[0-9][0-9][0-9].json')); show = range(int(sys.argv[2]), int(sys.argv[3]) + 1) if len(sys.argv) > 3 else todo
    end = 0; above = set()
    for n in todo:
        heard = load(f'{T}/{n:03d}.json') + load(f'{T}/more-{n:03d}.json', []); ev = evidence(heard)
        near = [e for e in ev if any(f is not e and 0 <= f[1] - e[1] <= 8 and f[0] >= e[0] for f in ev)]
        k = next((e for e in near if e[1] >= end - 2), None); i = k and k[1]; why = 'heard' if k else 'NOT FOUND'
        if str(n) in fixes:
            x = fixes[str(n)]; why = 'decided'; i = x and next(j for j, l in enumerate(LINES) if l[0] == x[0] and l[3].startswith(norm(x[1])))
            if x and x[2:] == ['above']: above.add(n)
        last = evidence(load(f'{T}/end-{n:03d}.json', []))
        if n in show:
            print(f'\n## {n} {why}', say(i) if i is not None else '', f'| the one before reached {say(end)}')
            for e in ev[:9]: print('  >' if e is k else '   ', e[0], e[2], e[3], say(e[1]), '|', e[4][:60])
            for e in last[-3:]: print('    end', e[0], e[2], e[3], say(e[1]), '|', e[4][:60])
        if i is not None: starts[n] = i; end = i
        good = [e[1] for e in last if e[1] >= end and e[1] - end < 60]
        if good: end = max(good[-3:])
    print('\nin order:', all(a <= b for a, b in zip(starts.values(), list(starts.values())[1:])), '| missing:', [n for n in todo if n not in starts])
    for name, value in (('start_pages', {str(n): LINES[i][0] for n, i in starts.items()}), ('start_lines', {str(n): {'line': [round(LINES[i - 1][2], 4), round(LINES[i][1], 4)] if n in above else [round(LINES[i][1], 4), round(LINES[i][2], 4)], 'text': ('(above) ' if n in above else '') + LINES[i][3]} for n, i in starts.items()})):
        d = load(f'{DATA}/{name}.json', {}); d[KITAB] = value; json.dump(d, open(f'{DATA}/{name}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
