// Dev-only: serves <media>/audio to a phone on USB, before the files are uploaded.
//   node tools/serve-audio.js ; adb reverse tcp:8767 tcp:8767
//   flutter run --dart-define=AUDIO_BASE_URL=http://127.0.0.1:8767/
const http = require('http'), fs = require('fs'), path = require('path');
const DIR = path.join(process.env.AQEEDAH_MEDIA || 'C:/Users/Admin/Music/Aqeedah', 'audio');
http.createServer((req, res) => {
  const name = new URL(req.url, 'http://x').pathname.slice(1);
  if (!/^[a-z-]+\/\d{3}\.mp[34]$/.test(name)) { res.writeHead(404); return res.end(); }
  const file = path.join(DIR, name);
  fs.stat(file, (err, st) => {
    if (err) { res.writeHead(404); return res.end(); }
    const headers = { 'Content-Type': name.endsWith('3') ? 'audio/mpeg' : 'audio/mp4', 'Accept-Ranges': 'bytes' };
    const r = /bytes=(\d+)-(\d*)/.exec(req.headers.range || '');
    const start = r ? +r[1] : 0, end = r && r[2] ? +r[2] : st.size - 1;
    if (r) headers['Content-Range'] = `bytes ${start}-${end}/${st.size}`;
    res.writeHead(r ? 206 : 200, { ...headers, 'Content-Length': end - start + 1 });
    fs.createReadStream(file, { start, end }).on('error', () => res.destroy()).pipe(res);
  });
}).listen(8767, '127.0.0.1', () => console.log('serving', DIR));
