// Builds app/assets/data/lessons.json.
//   node tools/build-app-data.js [--draft]     (--draft: lessons without a page open at the kitab's start)
// Sources: data/start_pages.json (1-based PDF pages), data/start_lines.json (where the marker goes), data/topics.json (the headings and names), the files in <media>/audio and <media>/kitab.
const fs = require('fs'), path = require('path'), { execFileSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..');
const MEDIA = process.env.AQEEDAH_MEDIA || 'C:/Users/Admin/Music/Aqeedah';
const FFPROBE = process.env.FFPROBE || 'D:/_Setups/ffmpeg/bin/ffprobe.exe';
const draft = process.argv.includes('--draft');

// Fath al-Majid first: the app was asked for because of it. Then in the order of study: the foundations, the short creeds, the
// longer explanations; the hardest, Ibn Abi al-Izz on the Tahawiyya, last. This is the order on the home page, until the
// student makes another. pageOffset = printed page - PDF page.
// end = PDF page where the text ends; after it come only the indexes.
// first = first PDF page the full reader shows, when page 1 is blank (default 1).
// title is the printed one, and names the saved files: never change it. am and en are what the app calls it in
// those languages, am as the Sheikh's students write it, and ar its name in Arabic where that is not the title: the
// Sheikh teaches the Mudhakkirah on the Wasitiyya, and its recordings are named after it.
// A new kitab gets the next number: n is part of what the phones keep of progress and downloads, so it never changes.
const kutub = [
  { n: 11, id: 'fath-majeed', title: 'فتح المجيد شرح كتاب التوحيد', am: 'ፈትሑል መጂድ', en: 'Fath al-Majid', pageOffset: 0, end: 861 },
  { n: 1, id: 'droos', title: 'الدروس المهمة لعامة الأمة', am: 'አድ-ዱሩሱል ሙሂማህ', en: 'Ad-Durus al-Muhimmah', pageOffset: 0, end: 34 },
  { n: 2, id: 'thalatha', title: 'الأصول الثلاثة', am: 'ሠላሠቱል ኡሱል', en: 'Al-Usul ath-Thalathah', pageOffset: 0, end: 13 },
  { n: 3, id: 'shubuhat', title: 'كشف الشبهات', am: 'ከሽፉ ሹቡሀት', en: 'Kashf ash-Shubuhat', pageOffset: 3, end: 120 },
  { n: 5, id: 'wasitiyya', title: 'العقيدة الواسطية', ar: 'مذكرة على العقيدة الواسطية', am: 'ሙዘኪራህ ዐለል ዐቂደቲል ዋሲጢያህ', en: 'Mudhakkirah ala al-Aqidah al-Wasitiyyah', pageOffset: -1, end: 94 },
  { n: 4, id: 'usul-sunnah', title: 'أصول السنة', am: 'ኡሱሉ ሱንናህ', en: 'Usul as-Sunnah', pageOffset: 0, end: 132 },
  { n: 7, id: 'ahbash', title: 'ضلال جماعة الأحباش', am: 'ደላሉ ጀማዐቲል አሕባሽ', en: 'The Misguidance of the Ahbash', pageOffset: -1, first: 2, end: 35 },
  { n: 9, id: 'jahiliya', title: 'شرح مسائل الجاهلية', am: 'መሳኢሉል ጃሂሊያህ', en: "Masa'il al-Jahiliyyah", pageOffset: 0, end: 301 },
  { n: 8, id: 'barbahari', title: 'شرح السنة للبربهاري', am: 'ሸርሑ ሱንና ሊልበርበሃሪ', en: 'Sharh as-Sunnah (al-Barbahari)', pageOffset: -1, end: 41 },
  { n: 6, id: 'ubudiyyah', title: 'العبودية', am: 'አልዑቡዲያህ', en: 'Al-Ubudiyyah', pageOffset: 0, end: 140 },
  { n: 10, id: 'tahawiya', title: 'شرح العقيدة الطحاوية', am: 'ሸርሑ ዐቂደቲ ጠሐዊያህ', en: 'Al-Aqidah at-Tahawiyyah', pageOffset: 0, end: 546 },
];
// No kitab comes inside the app: they are on R2 at aqeedah/kitab/{id}.pdf, and each is downloaded once. Never swap such a
// file for another copy: the markers and the page windows were measured on this one.
for (const k of kutub) k.pdfBytes = fs.statSync(path.join(MEDIA, 'kitab', k.id + '.pdf')).size;
const pages = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/start_pages.json'), 'utf8'));
const pageOf = (id, n) => { const p = pages[id]; return Array.isArray(p) ? p[n - 1] : p?.[n]; };

const lines = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/start_lines.json'), 'utf8'));
// From tools/start-lines/find-footnote-rules.py: {kitab: {lesson: [page, top of the rule]}}.
const feet = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/footnote_rules.json'), 'utf8'));
// Lessons whose reading stops before the next one starts (the pages between are in no recording), or goes on past it (the
// next one reads the title or the text again): {kitab: {lesson: [last page, where on it the reading stops, why]}}.
// Null for the place: no line is drawn there.
const ends = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/lesson_ends.json'), 'utf8'));
// Lessons in which he explains pages before the one he opens: {kitab: {lesson: [first page, why]}}.
const firsts = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/first_pages.json'), 'utf8'));
// Empty pages just before a new section: the lesson before ends on the page before them.
const blank = { ubudiyyah: [114], 'fath-majeed': [22] };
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
// A lesson's pages (page..to) run up to the page where the next lesson of the kitab starts, or the one
// before it when the next lesson starts with the first line of its page ("top" in start_lines.json).
lessons.forEach((l, i) => {
  const next = lessons[i + 1], k = kutub.find((k) => k.n === l.kitab);
  const top = next && lines[k.id]?.[next.n]?.top && next.page > l.page;
  l.to = next?.kitab === l.kitab ? next.page - (top ? 1 : 0) : k.end;
  while (blank[k.id]?.includes(l.to)) l.to--;
  const [last, end] = ends[k.id]?.[l.n] ?? [];
  if (last) l.to = last;
  if (end) l.end = end;
  // Footnotes under the next lesson's start on the last page stay clear: the fade stops at their rule.
  const [page, foot] = feet[k.id]?.[l.n] ?? [];
  if (page === l.to && !end) l.foot = foot;
  const [from] = firsts[k.id]?.[l.n] ?? [];
  if (from >= l.page) throw new Error(`${k.id} ${l.n}: its first page ${from} is not before its start ${l.page}`);
  if (from) l.from = from;
});
if (missing.length && !draft) throw new Error('No page for: ' + missing.join(', '));

const assets = path.join(ROOT, 'app/assets');
fs.mkdirSync(path.join(assets, 'data'), { recursive: true });
require('./topics.js')({ kutub, lessons });
fs.writeFileSync(path.join(assets, 'data/lessons.json'), JSON.stringify({ version: 1, kutub, lessons }));
console.log(`${lessons.length} lessons, ${kutub.length} kitabs, ${missing.length} without a page`);
