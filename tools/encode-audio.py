"""Opus 16k mono in MP4, like Riyad and Seerah, from the originals. Low priority; resumable.
   py tools/encode-audio.py jahiliya 70
D:/Dars audio/Aqeedah/original/<kitab>/NNN.mp3 -> D:/Dars audio/Aqeedah/audio/<kitab>/NNN.mp4 (the folder that
<media>/audio/<kitab> points to). Waits for lessons still downloading."""
import os, subprocess, sys, time

KITAB, COUNT = sys.argv[1], int(sys.argv[2])
ROOT = os.environ.get('AQEEDAH_DARS', 'D:/Dars audio/Aqeedah')
FF = os.environ.get('FFMPEG', 'D:/_Setups/ffmpeg/bin/ffmpeg.exe')
SRC, OUT = f'{ROOT}/original/{KITAB}', f'{ROOT}/audio/{KITAB}'
os.makedirs(OUT, exist_ok=True)
for n in (range(COUNT, 0, -1) if os.environ.get('ENCODE_BACKWARDS') else range(1, COUNT + 1)):  # two workers: one from each end
    src, out = f'{SRC}/{n:03d}.mp3', f'{OUT}/{n:03d}.mp4'
    if os.path.exists(out) or (os.path.exists(out + '.part') and time.time() - os.path.getmtime(out + '.part') < 120): continue  # done, or the other worker has it
    while not os.path.exists(src): time.sleep(30)
    subprocess.run([FF, '-hide_banner', '-loglevel', 'error', '-y', '-threads', '1', '-i', src, '-map', '0:a:0', '-map_metadata', '-1',
                    '-vn', '-ac', '1', '-af', 'highpass=f=70,loudnorm=I=-16:TP=-1.5:LRA=11', '-ar', '48000', '-c:a', 'libopus', '-b:a', '16k',
                    '-vbr', 'on', '-application', 'voip', '-compression_level', '10', '-f', 'mp4', '-movflags', '+faststart', out + '.part'],
                   check=True, creationflags=0x4000)  # BELOW_NORMAL_PRIORITY_CLASS: the listening goes first
    os.replace(out + '.part', out); print(KITAB, n, os.path.getsize(out), flush=True)
print('done', KITAB)
