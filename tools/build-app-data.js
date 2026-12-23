// Builds app/assets/data/lessons.json and copies the kitab PDFs into the app.
//   node tools/build-app-data.js [--draft]     (--draft: lessons without a page open at the kitab's start)
// Sources: data/start_pages.json (1-based PDF pages), data/start_lines.json (where the marker goes), the files in <media>/audio and <media>/kitab.
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..');
const MEDIA = process.env.AQEEDAH_MEDIA || 'C:/Users/Admin/Music/Aqeedah';
const FFPROBE = process.env.FFPROBE || 'D:/_Setups/ffmpeg/bin/ffprobe.exe';
const draft = process.argv.includes('--draft');

// From the shortest foundations to the longer books. pageOffset = printed page - PDF page.
// end = PDF page where the text ends; after it come only the indexes.
// A new kitab gets the next number: n is part of what the phones keep of progress and downloads, so it never changes.
const kutub = [
  { n: 1, id: 'droos', title: 'الدروس المهمة لعامة الأمة', pageOffset: 0, end: 34 },
  { n: 2, id: 'thalatha', title: 'الأصول الثلاثة', pageOffset: 0, end: 13 },
  { n: 3, id: 'shubuhat', title: 'كشف الشبهات', pageOffset: 3, end: 120 },
  { n: 4, id: 'usul-sunnah', title: 'أصول السنة', pageOffset: 0, end: 132 },
  { n: 5, id: 'wasitiyya', title: 'العقيدة الواسطية', pageOffset: -1, end: 94 },
  { n: 6, id: 'ubudiyyah', title: 'العبودية', pageOffset: 0, end: 140 },
  { n: 7, id: 'ahbash', title: 'ضلال جماعة الأحباش', pageOffset: -1, end: 35 },
  { n: 8, id: 'barbahari', title: 'شرح السنة للبربهاري', pageOffset: -1, end: 41 },
];
const pages = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/start_pages.json'), 'utf8'));
const pageOf = (id, n) => { const p = pages[id]; return Array.isArray(p) ? p[n - 1] : p?.[n]; };

const lines = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/start_lines.json'), 'utf8'));
const lessons = [], missing = [];
for (const k of kutub) {
  let before = 1;
  for (const f of fs.readdirSync(path.join(MEDIA, 'audio', k.id)).filter((f) => /^\d{3}\.(mp3|mp4)$/.test(f)).sort()) {
    const n = +f.slice(0, 3), full = path.join(MEDIA, 'audio', k.id, f);
    let page = pageOf(k.id, n);
    if (!page) { missing.push(`${k.id} ${n}`); page = before; }
    if (page < before) throw new Error(`${k.id} ${n}: page ${page} is before the previous lesson's ${before}`);
    before = page;
    const dur = +execFileSync(FFPROBE, ['-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', full], { encoding: 'utf8' });
    lessons.push({ kitab: k.n, n, file: `${k.id}/${f}`, dur: Math.round(dur), bytes: fs.statSync(full).size, page, line: lines[k.id]?.[n]?.line });
  }
}
// A lesson's pages (page..to) run up to the page where the next lesson of the kitab starts.
lessons.forEach((l, i) => {
  const next = lessons[i + 1];
  l.to = next?.kitab === l.kitab ? next.page : kutub.find((k) => k.n === l.kitab).end;
});
if (missing.length && !draft) throw new Error('No page for: ' + missing.join(', '));

const assets = path.join(ROOT, 'app/assets');
fs.mkdirSync(path.join(assets, 'data'), { recursive: true });
fs.mkdirSync(path.join(assets, 'kitab'), { recursive: true });
for (const k of kutub) fs.copyFileSync(path.join(MEDIA, 'kitab', k.id + '.pdf'), path.join(assets, 'kitab', k.id + '.pdf'));
fs.writeFileSync(path.join(assets, 'data/lessons.json'), JSON.stringify({ version: 1, kutub, lessons }));
console.log(`${lessons.length} lessons, ${kutub.length} kitabs, ${missing.length} without a page`);
