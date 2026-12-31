"""Draws the app's icons (24 x 24, rounded lines) into assets/fonts/ui/AppIcons.ttf.

  pip install fonttools skia-pathops;  python tools/make-icons.py

The names and code points are those of AppIcons in app/lib/core/theme/app_icons.dart.
An icon: [(svg path, line width, or 0 for a filled shape), ...] and the size of its box.
"""
import os
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.recordingPen import DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.svgLib.path import parse_path
from fontTools.ttLib import TTFont
from pathops import LineCap, LineJoin, Path, PathOp, op

HERE = os.path.dirname(os.path.abspath(__file__))
FONTS = os.path.join(HERE, '../app/assets/fonts/ui')
W = 1.9


def circle(x, y, r):
    return f'M{x - r} {y}a{r} {r} 0 1 0 {2 * r} 0a{r} {r} 0 1 0 {-2 * r} 0z'


def box(x, y, w, h, r):
    return (f'M{x + r} {y}h{w - 2 * r}a{r} {r} 0 0 1 {r} {r}v{h - 2 * r}a{r} {r} 0 0 1 {-r} {r}'
            f'h{-(w - 2 * r)}a{r} {r} 0 0 1 {-r} {-r}v{-(h - 2 * r)}a{r} {r} 0 0 1 {r} {-r}z')


BELL = 'M6.5 17v-6a5.5 5.5 0 0 1 11 0v6l1.5 1.5H5z'
MARK = 'M7 4h10a1.5 1.5 0 0 1 1.5 1.5V20L12 15.5 5.5 20V5.5A1.5 1.5 0 0 1 7 4z'
SKIP = 'M6 7.2v9.6c0 .8.9 1.3 1.6.8l6.8-4.8c.6-.4.6-1.2 0-1.6L7.6 6.4C6.9 5.9 6 6.4 6 7.2z'
LOOP = [('M17 3l3 3-3 3', W), ('M4 11.5V10a4 4 0 0 1 4-4h12M7 21l-3-3 3-3', W), ('M20 12.5V14a4 4 0 0 1-4 4H4', W)]
ICONS = [
    ('back', [('M15 5l-7 7 7 7', W)]),
    ('forward', [('M9.5 6l6 6-6 6', 2.2)]),
    ('down', [('M6 9.5l6 6 6-6', 2.2)]),
    ('check', [('M5 12.5l4.5 4.5L19 7.5', 2.6)]),
    ('close', [('M6.5 6.5l11 11M17.5 6.5l-11 11', W)]),
    ('settings', [('M4 8h8M19 8h1M4 16h1M12 16h8', W), (circle(15.5, 8, 2.75), W), (circle(8.5, 16, 2.75), W)]),
    ('bell', [(BELL, W), ('M10.5 21.5h3', W)]),
    ('bellOn', [(BELL, W), (BELL, 0), ('M10.5 21.5h3', W)]),
    ('book', [('M12 6.5C10 5 7 4.5 3.5 4.5V18c3.5 0 6.5.5 8.5 2 2-1.5 5-2 8.5-2V4.5C17 4.5 14 5 12 6.5zM12 6.5V20', W)]),
    ('headphones', [('M4 17v-4a8 8 0 0 1 16 0v4', W),
                    ('M4 14.5h2.5a1 1 0 0 1 1 1V19a1 1 0 0 1-1 1H6a2 2 0 0 1-2-2z', W),
                    ('M20 14.5h-2.5a1 1 0 0 0-1 1V19a1 1 0 0 0 1 1h.5a2 2 0 0 0 2-2z', W)]),
    ('download', [('M12 4v11M7.5 10.5L12 15l4.5-4.5M5 19.5h14', W)]),
    ('play', [('M8.5 5.8c0-.8.9-1.3 1.6-.9l9 6.2c.6.4.6 1.3 0 1.7l-9 6.2c-.7.5-1.6 0-1.6-.8z', 0)]),
    ('pause', [(box(6.5, 5, 4, 14, 1.5), 0), (box(13.5, 5, 4, 14, 1.5), 0)]),
    ('previous', [(SKIP, 0), (SKIP, 2.2), ('M18 6v12', 2.2)], 24, 'mirror'),
    ('next', [(SKIP, 0), (SKIP, 2.2), ('M18 6v12', 2.2)]),
    ('back10', [('M16 6a10.5 10.5 0 1 1-10.5 10.5', 2.1), ('M20 2l-4 4 4 4', 2.1), ('10', 9.5)], 32),
    ('forward10', [('M16 6a10.5 10.5 0 1 0 10.5 10.5', 2.1), ('M12 2l4 4-4 4', 2.1), ('10', 9.5)], 32),
    ('repeat', LOOP),
    ('repeatOne', LOOP + [('M10.8 10.9L12.3 10v4.2', 1.6)]),
    ('bookmark', [(MARK, W)]),
    ('bookmarks', [('M6 7h7.5A1.5 1.5 0 0 1 15 8.5V21l-5.2-3.7L4.500 21V8.500A1.500 1.500 0 0 1 6 7z', W),
                   ('M8.500 3.500H17A1.500 1.500 0 0 1 18.500 5v11.500', W)]),
    ('lock', [(box(5.5, 10.5, 13, 9.5, 3), W), ('M8.5 10.5V8a3.5 3.5 0 0 1 7 0v2.5', W)]),
    ('stairs', [('M4 19h4v-4.5h4V10h4V5.5h4', W)]),
    ('sun', [(circle(12, 12, 4), W),
             ('M12 3.5v1.5M12 19v1.5M3.5 12H5M19 12h1.5M6 6l1 1M17 17l1 1M18 6l-1 1M7 17l-1 1', W)]),
    ('globe', [(circle(12, 12, 8.5), W),
               ('M3.5 12h17M12 3.5c2.5 2.5 3.5 5.3 3.5 8.5s-1 6-3.5 8.5c-2.5-2.5-3.5-5.3-3.5-8.5s1-6 3.5-8.5z', W)]),
    ('bulb', [('M9 16.500c0-1.800-2.800-3-2.800-6.700a5.800 5.800 0 0 1 11.600 0c0 3.700-2.800 4.900-2.800 6.700z', W), ('M10 20.300h4', W)]),
    ('list', [('M10 6.5h10M10 12h10M10 17.5h10', W)] + [(circle(5.3, y, 1.5), 0) for y in (6.5, 12, 17.5)]),
    ('covers', [(box(x, y, 6, 6, 1.8), W) for y in (4.5, 13.5) for x in (4.5, 13.5)]),
    ('undo', [('M8.5 5L4.5 9l4 4M4.5 9h9.75a5 5 0 0 1 0 10H9', W)]),
    ('pen', [('M4.5 19.5l1-4.5L15.700 4.800a2.050 2.050 0 0 1 2.900 0l.600.600a2.050 2.050 0 0 1 0 2.900L9 18.500zM13.500 7l3.500 3.500', W)]),
    ('search', [(circle(11, 11, 6.5), 2), ('M16 16l4 4', 2)]),
    ('timer', [(circle(12, 13.5, 7), W), ('M12 13.5V9.5M9.5 3.5h5', W)]),
    ('sort', [('M8 19V5M4.5 8.5L8 5l3.5 3.5M16 5v14M12.5 15.5L16 19l3.5-3.5', W)]),
]


def digits(text, size, pen):
    """The number inside an icon, centred, on the line y = 20."""
    font = TTFont(os.path.join(FONTS, 'Almarai-Bold.ttf'))
    glyphs, cmap, k = font.getGlyphSet(), font.getBestCmap(), size / font['head'].unitsPerEm
    x = 16 - sum(glyphs[cmap[ord(c)]].width for c in text) * k / 2
    for c in text:
        glyph, flat = glyphs[cmap[ord(c)]], DecomposingRecordingPen(glyphs)
        glyph.draw(flat)
        flat.replay(TransformPen(pen, (k, 0, 0, -k, x, 20)))
        x += glyph.width * k


def outline(parts, size, mirror):
    whole = None
    for d, width in parts:
        path = Path()
        if d.isdigit():
            digits(d, width, path.getPen(glyphSet=None))
        else:
            parse_path(d, path.getPen(glyphSet=None))
            if width:
                path.stroke(width, LineCap.ROUND_CAP, LineJoin.ROUND_JOIN, 4)
        path.convertConicsToQuads(0.01)
        whole = op(whole, path, PathOp.UNION) if whole else path
    k = 1000 / size
    glyph = TTGlyphPen(None)
    whole.draw(TransformPen(Cu2QuPen(glyph, 0.5, reverse_direction=mirror),
                            (-k, 0, 0, -k, 1000, 1000) if mirror else (k, 0, 0, -k, 0, 1000)))
    return glyph.glyph()


glyphs, cmap = {'.notdef': TTGlyphPen(None).glyph()}, {}
for i, (name, parts, *rest) in enumerate(ICONS):
    glyphs[name] = outline(parts, rest[0] if rest else 24, 'mirror' in rest)
    cmap[0xE000 + i] = name
fb = FontBuilder(1000, isTTF=True)
fb.setupGlyphOrder(list(glyphs))
fb.setupCharacterMap(cmap)
fb.setupGlyf(glyphs)
fb.setupHorizontalMetrics({n: (1000, getattr(fb.font['glyf'][n], 'xMin', 0)) for n in glyphs})
fb.setupHorizontalHeader(ascent=1000, descent=0)
fb.setupNameTable({'familyName': 'AppIcons', 'styleName': 'Regular'})
fb.setupOS2(sTypoAscender=1000, sTypoDescender=0, usWinAscent=1000, usWinDescent=0)
fb.setupPost()
out = os.path.join(FONTS, 'AppIcons.ttf')
fb.save(out)
print(os.path.getsize(out), 'bytes')
