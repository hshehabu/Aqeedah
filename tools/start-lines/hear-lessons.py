"""Writes down the opening 5 minutes and the last 3 minutes of every lesson of a kitab, for find-starts.py.
   <venv with faster-whisper>/python tools/start-lines/hear-lessons.py jahiliya 70
   -> <media>/data/match/<kitab>/NNN.json and end-NNN.json: [[second, "heard text"], ...]
Reads D:/Dars audio/Aqeedah/original/<kitab>/NNN.mp3; waits for lessons still downloading. Resumable.
HEAR_NO_END=1: openings only (about half the time). Add `more N...` to listen on 300-900 s into lessons N whose start was not heard (more-NNN.json)."""
import ctypes, json, os, subprocess, sys, time
import numpy as np
from faster_whisper import WhisperModel

sys.stdout.reconfigure(encoding='utf-8')
ctypes.windll.kernel32.SetThreadExecutionState(0x80000001)  # no sleep while it runs
KITAB, COUNT = sys.argv[1], int(sys.argv[2]); MORE = [int(x) for x in sys.argv[4:]] if sys.argv[3:4] == ['more'] else []
SRC = os.environ.get('AQEEDAH_ORIGINAL', 'D:/Dars audio/Aqeedah/original') + '/' + KITAB
OUT = os.environ.get('AQEEDAH_MEDIA', 'C:/Users/Admin/Music/Aqeedah') + f'/data/match/{KITAB}'; os.makedirs(OUT, exist_ok=True)
FF = os.environ.get('FFMPEG', 'D:/_Setups/ffmpeg/bin/ffmpeg.exe')
model = WhisperModel('large-v3-turbo', device='cpu', compute_type='int8', cpu_threads=int(os.environ.get('HEAR_THREADS', 4)))


def hear(n, start, length):
    seek = ['-ss', str(start)] if start >= 0 else ['-sseof', str(start)]
    raw = subprocess.run([FF, '-v', 'error', *seek, '-i', f'{SRC}/{n:03d}.mp3', '-t', str(length), '-ar', '16000', '-ac', '1',
                          '-f', 's16le', '-'], capture_output=True, check=True).stdout
    s, _ = model.transcribe(np.frombuffer(raw, np.int16).astype(np.float32) / 32768, language='ar', vad_filter=True, beam_size=1,
                            temperature=0, condition_on_previous_text=False, max_new_tokens=160)
    return [(round(start + x.start), x.text.strip()) for x in s]


def save(f, r): json.dump(r, open(f + '.part', 'w', encoding='utf-8'), ensure_ascii=False); os.replace(f + '.part', f)


if MORE:
    for n in MORE:
        f = f'{OUT}/more-{n:03d}.json'; r = json.load(open(f, encoding='utf-8')) if os.path.exists(f) else []
        done = max([t for t, _ in r], default=0)
        for a in range(300, 900, 150):
            if a + 150 <= done: continue
            t = time.time(); r += hear(n, a, 150); save(f, r); print('more', n, a, round(time.time() - t), 's', flush=True)
    sys.exit()

for n in range(1, COUNT + 1):
    while not os.path.exists(f'{SRC}/{n:03d}.mp3'): time.sleep(30)  # still downloading
    for name, a, length in ((f'{n:03d}', 0, 300), (f'end-{n:03d}', -180, 180))[:1 if os.environ.get('HEAR_NO_END') else 2]:
        f = f'{OUT}/{name}.json'
        if os.path.exists(f): continue
        t = time.time(); r = hear(n, a, length); save(f, r); print(name, len(r), round(time.time() - t), 's', flush=True)
print('done', KITAB)
