// Gives the lessons the topics they cover: as headings in a kitab with "chapters": true ("topics" in lessons.json),
// or as a short text under each lesson, two of them at most, in one with "short": true ("about").
//   node tools/topics.js     (adds them to the lessons.json there is; build-app-data.js does it too)
// Source: data/topics.json. "topics": [PDF page, (where on it, as a share of its height,) name], in the order of
// the kitab, with "y" where the headings of that kitab usually stand. "lessons" instead has
// the names lesson by lesson. A kitab with neither mark is shown without; its topics are kept there for later.
const fs = require('fs'), path = require('path');
const ROOT = path.resolve(__dirname, '..');
// A lesson that starts this close to a heading starts with it.
const NEAR = 0.06;

// Without "Chapter two:" before it: the number would be taken for that of the lesson.
const about = (names) => names.slice(0, 2).map((n) => n.replace(/^(الفصل|الدرس)[^:]*: /, ''));
function check(k, own) {
  const without = own.filter((l) => !l.about?.length).map((l) => l.n);
  if (without.length) throw new Error(`${k.id}: lessons without a text: ${without}`);
}

module.exports = function addTopics({ kutub, lessons }) {
  const all = JSON.parse(fs.readFileSync(path.join(ROOT, 'data/topics.json'), 'utf8'));
  for (const l of lessons) { delete l.topics; delete l.about; }
  for (const k of kutub) {
    const { chapters, short, y = 0, topics, lessons: each } = all[k.id] ?? {};
    if (!chapters && !short) continue;
    const own = lessons.filter((l) => l.kitab === k.n);
    if (each) {
      for (const l of own) l.about = about(each[l.n] ?? []);
      check(k, own);
      continue;
    }
    const at = topics.map((t) => (t.length === 3 ? { pos: t[0] + t[1], name: t[2] } : { pos: t[0] + y, name: t[1] }));
    at.forEach((t, i) => { if (i && t.pos <= at[i - 1].pos) throw new Error(`${k.id}: "${t.name}" is out of order`); });
    const start = (l) => l.page + (l.line?.[0] ?? 0);
    own.forEach((l, i) => {
      const from = start(l) + NEAR;
      // To the next lesson, or to where the reading stops when that is earlier.
      const next = own[i + 1] ? start(own[i + 1]) - NEAR : Infinity;
      const until = l.end ? Math.min(next, l.to + l.end) : next;
      const first = Math.max(0, at.findLastIndex((t) => t.pos <= from));
      // The topic it starts in, then those that begin further on in it.
      const in_ = at.filter((t, j) => j === first || (j > first && t.pos < until));
      if (chapters) l.topics = in_.map((t) => t.name);
      // What only comes to its end here makes room for what begins here.
      else l.about = about((in_.length > 2 && in_[0].pos < start(l) - NEAR ? in_.slice(1) : in_).map((t) => t.name));
    });
    if (short) { check(k, own); continue; }
    const unused = at.filter((t) => !own.some((l) => l.topics.includes(t.name)));
    if (unused.length) throw new Error(`${k.id}: in no lesson: ` + unused.map((t) => t.name).join(', '));
  }
};

if (require.main === module) {
  const file = path.join(ROOT, 'app/assets/data/lessons.json');
  const data = JSON.parse(fs.readFileSync(file, 'utf8'));
  for (const k of data.kutub) delete k.grouped; // written by an earlier version
  module.exports(data);
  fs.writeFileSync(file, JSON.stringify(data));
  for (const k of data.kutub) {
    const own = data.lessons.filter((l) => l.kitab === k.n);
    const names = [...new Set(own.flatMap((l) => l.topics ?? []))];
    console.log(k.id, own.length, 'lessons;', names.map((n) => { const of = own.filter((l) => l.topics.includes(n)); return `${n} ${of[0].n}-${of.at(-1).n}`; }).join(' | ') || 'no chapters');
  }
}
