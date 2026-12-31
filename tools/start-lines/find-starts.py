"""Where on its page every lesson of a scanned kitab begins: the first line that is read on from.
   py -3.12 tools/start-lines/find-starts.py barbahari [first last]   -> data/start_lines.json, data/start_pages.json
From <media>/data/ocr/<kitab>/NN.tsv (Tesseract's lines) and <media>/data/match/<kitab>/NNN.json, end-NNN.json, more-NNN.json
(transcripts). data/line-fixes.json holds what was decided by ear or eye: {"barbahari": {"7": [9, "والإيمان بالميزان"]}},
the page and how the line begins, or null for no marker. A third item "above" puts the marker on the line just above
that one, for a line the OCR missed: {"7": [10, "ويسقط في جهنم", "above"]}. Where the OCR merged or lost the lines, the
box itself, measured on the page image, and what is there: {"1": [2, [0.018, 0.058], "the title"]}."""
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

HEADER = {'jahiliya': .115, 'tahawiya': .04, 'usul-sunnah': .07, 'wasitiyya': .12, 'ahbash': .12, 'fath-majeed': .095}  # where the running header ends (Tahawiyya has none)
# kitabs whose start pages are already known (data/start_pages.json, from the captions): only the line is looked for
KNOWN = {'droos', 'thalatha', 'shubuhat', 'usul-sunnah', 'wasitiyya', 'ubudiyyah', 'ahbash'}
# kitabs made of masa'il: a lesson opens on a masala's title, then 'المسألة ...' (see masala_title)
TITLED = {'jahiliya'}
TITLE = {'jahiliya': 'مسايل الجاهليه', 'tahawiya': 'العقيده الطحاويه'}
STOCK = ['والله تعالي اعلم', 'والله اعلم', 'وصلي الله علي نبينا محمد', 'وعلي اله وصحبه اجمعين', 'وسلم علي نبينا محمد', 'سبحانه وتعالي', 'جل وعلا']

def bare(key):
    for x in [TITLE.get(KITAB, '~')] + STOCK: key = key.replace(x, '')
    return key.strip()

LAST = {'jahiliya': 301, 'tahawiya': 546, 'fath-majeed': 861}  # the text's last page: the indexes after it repeat its headings
AHEAD = {'jahiliya': 400, 'tahawiya': 400, 'fath-majeed': 400}  # big books: look for a lesson only this many lines past where the last one ended

def load(f, default=None): return json.load(open(f, encoding='utf-8')) if os.path.exists(f) else default

def read_lines():
    """[page, top, bottom, text, left] of the kitab's own text; the header and the footnotes left out.
    left: where the line ends, as a share of the page width (Arabic runs right to left: a short line ends far from the left)."""
    out = []; cut = load(f'{M}/ocr/{KITAB}/footnotes.json', {})  # where the footnote rule is, per page, read from the PDF's text layer
    for f in sorted(glob.glob(f'{M}/ocr/{KITAB}/*.tsv'), key=lambda f: int(re.match(r'\d+', os.path.basename(f))[0])):
        rows, height, width, number = {}, 1, 1, int(re.match(r'\d+', os.path.basename(f))[0])
        if number > LAST.get(KITAB, 10 ** 6): break
        for r in csv.DictReader(open(f, encoding='utf-8'), delimiter='\t', quoting=csv.QUOTE_NONE):
            if r['level'] == '1': height, width = int(r['height']), int(r['width'])
            if r['level'] == '4': rows[r['block_num'], r['par_num'], r['line_num']] = [int(r['top']), int(r['height']), [], int(r['left'])]
            if r['level'] == '5' and r['text'].strip(): rows[r['block_num'], r['par_num'], r['line_num']][2].append(r['text'])
        for top, h, words, left in sorted(rows.values()):
            raw = ' '.join(words); text = norm(raw)
            if not cut and top > height * .12 and re.match(r'\W*[\(١-٩0-9].{0,8}\)', raw) and '[' not in raw[:3] and ']' not in raw[:10]: break    # the footnotes begin
            if str(number) in cut and top / height >= cut[str(number)] - .005: break
            if len(text) > 7 and top > height * (.04 if KITAB == 'barbahari' and number in (7, 8) else HEADER.get(KITAB, .09)): out.append([number, top / height, (top + h) / height, text, left / width])
    return out

def ends_part(i):
    """Line i closes a paragraph or a part (short line, stars, a title) or the page: a lesson does not begin there."""
    if i + 1 >= len(LINES) or LINES[i + 1][0] != LINES[i][0]: return True
    page = sorted(l[4] for l in LINES if l[0] == LINES[i][0])
    return LINES[i][4] > page[len(page) // 4] + .08  # ends well before the left margin of the page's full lines

LINES = read_lines(); OWN = [grams(l[3]) for l in LINES]
PAIR = [grams(l[3] + ' ' + (LINES[i + 1][3] if i + 1 < len(LINES) else '')) for i, l in enumerate(LINES)]
DF = Counter(x for g in OWN for x in g); W = lambda x: math.log(len(LINES) / DF.get(x, 1))

def evidence(heard, near=None):
    """Heard sentences that clearly come from one line: (time, line, quality, margin, heard).
    near: for a book in AHEAD, only lines from a little before that line to AHEAD lines after it are considered."""
    out, seen = [], set()
    lines = range(len(LINES)) if near is None or KITAB not in AHEAD else range(max(0, near - 30), min(len(LINES), near + AHEAD[KITAB]))
    for t, text in heard:
        key = norm(text); g = grams(key)
        if len(g) < 9 or key in seen or len(grams(bare(key))) < 9: continue  # the book's name or a formula, said often
        seen.add(key); total = sum(map(W, g))
        s = sorted(((sum(W(x) for x in g & PAIR[i]), sum(W(x) for x in g & OWN[i]), -i) for i in lines), reverse=True)
        line = -s[0][2]; far = next((b for b, _, j in s if abs(-j - line) > 1), 0)
        # a line is scored together with the next one, so a short title can be credited to the line above it
        # (often the stars that close the previous part): if that line ends a part and the words heard are hardly on it, take the next
        if line + 1 < len(LINES) and ends_part(line) and s[0][1] < .1 * s[0][0] and sum(W(x) for x in g & OWN[line + 1]) > .8 * s[0][0]:
            line += 1
        if s[0][0] / total > .5 and s[0][0] - far > 12: out.append((t, line, round(s[0][0] / total, 2), round(s[0][0] - far), text))
    return out

def gap_above(i, tight=False):
    """The space just above line i, where the OCR missed a line; on the first line of a page (or tight), one line's height above it."""
    if not tight and i > 0 and LINES[i - 1][0] == LINES[i][0]: return [round(LINES[i - 1][2], 4), round(LINES[i][1], 4)]
    h = LINES[i][2] - LINES[i][1]
    return [round(LINES[i][1] - 1.5 * h, 4), round(LINES[i][1], 4)]

HEAD = re.compile(r'(ال)?مساله |المسالتان |المسايل ')

def masala_title(i, heard):
    """In a TITLED kitab the Shaykh opens a lesson by reading the masala's title and 'المسألة ...', then its text; the
    matcher, which needs a long sentence, lands below them. If the start page has a heading above line i and in his
    opening he names a masala or reads that title, the lesson begins at the title: (line, False), or (heading, True)
    when the OCR missed the title. None: leave i."""
    p = LINES[i][0]
    if i + 1 < len(LINES) and LINES[i + 1][0] == p and HEAD.match(LINES[i + 1][3]) and LINES[i + 1][4] > .15: return None  # i is already a title
    h = next((j for j in range(i, -1, -1) if LINES[j][0] != p or (HEAD.match(LINES[j][3]) and LINES[j][4] > .15)), None)  # headings are centred
    if h is None or LINES[h][0] != p: return None
    title = h - 1 if h > 0 and LINES[h - 1][0] == p and LINES[h - 1][4] > .15 else None  # titles are centred
    opening = [text for t, text in heard if t < 200]
    said = grams(norm(' '.join(opening)))
    named = any(re.search('مسأل|مسال', text) for text in opening)
    read = title is not None and sum(W(x) for x in OWN[title] & said) >= .4 * sum(W(x) for x in OWN[title])
    if not (named or read): return None
    return (title, False) if title is not None else (h, True)

def say(i): return f'p{LINES[i][0]} #{i} {LINES[i][3][:62]}'

# Starts with text above them that the OCR lost (seen on the page images).
TEXT_ABOVE = {'wasitiyya': {11, 14}, 'ubudiyyah': {21, 24}}


def first_on_page(lines, starts):
    """Marks the starts with no text above them on their page ("top"): the lesson before ends on the page before."""
    for n, i in starts.items():
        x = lines[str(n)]
        x['top'] = n not in TEXT_ABOVE.get(KITAB, ()) and not any(l[0] == LINES[i][0] and l[2] <= x['line'][0] + .005 for l in LINES)
    return lines


if __name__ == '__main__':
    T = f'{M}/match/{KITAB}'; fixes = load(f'{DATA}/line-fixes.json', {}).get(KITAB, {}); starts = {}
    todo = sorted(int(os.path.basename(f)[:3]) for f in glob.glob(f'{T}/[0-9][0-9][0-9].json')); show = range(int(sys.argv[2]), int(sys.argv[3]) + 1) if len(sys.argv) > 3 else todo
    end = 0; prev = -1; above = set(); untitled = set(); box = {}
    for n in todo:
        heard = load(f'{T}/{n:03d}.json') + load(f'{T}/more-{n:03d}.json', []); ev = evidence(heard, end)
        near = [e for e in ev if any(f is not e and 0 <= f[1] - e[1] <= 8 and f[0] >= e[0] for f in ev)]
        if KITAB in KNOWN:  # the page is known: the first line of it heard, not in the opening prayer
            page = int(load(f'{DATA}/start_pages.json')[KITAB][str(n)]); ev = [e for e in ev if LINES[e[1]][0] == page]
            k = min((e for e in ev if e[0] >= 12), key=lambda e: e[0], default=None)
        elif KITAB in AHEAD:  # a quoted verse or stock phrase recurs far ahead: take the strong match nearest after the last end
            # (the first 12 s are the opening prayer; the Shaykh's own words recur in the commentary)
            sure = [e for e in ev if e[2] >= .8 and e[3] >= 20]
            after = [e for e in near + sure if e[0] >= 12 and e[1] > prev]
            close = [e for e in after if end - 40 <= e[1] <= end + 150]
            k = min(close or after, key=lambda e: e[0], default=None)
        else:
            k = next((e for e in near if e[1] >= end - 2), None)
        i = k and k[1]; why = 'heard' if k else 'NOT FOUND'
        if str(n) in fixes:
            x = fixes[str(n)]; why = 'decided'
            if x and isinstance(x[1], list): box[n] = x[1:]; i = next(j for j, l in enumerate(LINES) if l[0] == x[0])
            else: i = x and next(j for j, l in enumerate(LINES) if l[0] == x[0] and l[3].startswith(norm(x[1])))
            if x and x[2:] == ['above']: above.add(n)
        if i is not None and KITAB in TITLED and n not in above and n not in box and (t := masala_title(i, heard)):
            i, missed = t; why += ' + its title'
            if missed: untitled.add(n)
        last = evidence(load(f'{T}/end-{n:03d}.json', []), end if i is None else i)
        if n in show:
            print(f'\n## {n} {why}', say(i) if i is not None else '', f'| the one before reached {say(end)}')
            for e in ev[:9]: print('  >' if e is k else '   ', e[0], e[2], e[3], say(e[1]), '|', e[4][:60])
            for e in last[-3:]: print('    end', e[0], e[2], e[3], say(e[1]), '|', e[4][:60])
        if i is not None: starts[n] = i; end = i; prev = i
        good = [e[1] for e in last if e[1] >= end and e[1] - end < (200 if KITAB in AHEAD else 60)]
        if good: end = max(good[-3:])
    print('\nin order:', all(a <= b for a, b in zip(starts.values(), list(starts.values())[1:])), '| missing:', [n for n in todo if n not in starts])
    for name, value in (('start_pages', {str(n): LINES[i][0] for n, i in starts.items()}), ('start_lines', first_on_page({str(n): {'line': box[n][0], 'text': f'(box) {box[n][1]}'} if n in box else {'line': gap_above(i, n in untitled) if n in above or n in untitled else [round(LINES[i][1], 4), round(LINES[i][2], 4)], 'text': ('(above) ' if n in above or n in untitled else '') + LINES[i][3]} for n, i in starts.items()}, starts))):
        if name == 'start_pages' and KITAB in KNOWN: continue  # those pages came from the captions: kept as they are
        d = load(f'{DATA}/{name}.json', {}); d[KITAB] = value; json.dump(d, open(f'{DATA}/{name}.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
