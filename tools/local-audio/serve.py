"""Serve the audio (and the big kitab PDFs) from this laptop to the phone over USB, for testing.

    py tools/local-audio/serve.py
    adb reverse tcp:8766 tcp:8766
    build with --dart-define=AUDIO_BASE_URL=http://127.0.0.1:8766/   (tools/local-audio/build.sh)

The phone's 127.0.0.1:8766 then reaches this server through the cable: no mobile data, no R2.
Such a build uses only this address (AudioConfig.isOverridden), so never share it.
"""
import os
import re
import shutil
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import unquote

PORT = 8766
AUDIO = 'D:/Dars audio/Aqeedah/audio'  # ubudiyyah/014.mp3 ...
KITAB = 'C:/Users/Admin/Music/Aqeedah/kitab'  # kitab/tahawiya.pdf


class Handler(BaseHTTPRequestHandler):
    def find(self):
        path = unquote(self.path.split('?')[0]).lstrip('/')
        if '..' in path:
            return None
        root, path = (KITAB, path[6:]) if path.startswith('kitab/') else (AUDIO, path)
        file = os.path.join(root, path)
        return file if os.path.isfile(file) else None

    def do_HEAD(self):
        self.answer(body=False)

    def do_GET(self):
        self.answer(body=True)

    def answer(self, body):
        file = self.find()
        if not file:
            return self.send_error(404)
        size = os.path.getsize(file)
        m = re.match(r'bytes=(\d+)-(\d*)$', self.headers.get('Range', ''))
        start = int(m[1]) if m else 0
        end = min(int(m[2]), size - 1) if m and m[2] else size - 1
        if start >= size:
            self.send_response(416)
            self.send_header('Content-Range', f'bytes */{size}')
            return self.end_headers()
        self.send_response(206 if m else 200)
        self.send_header('Content-Type', 'application/pdf' if file.endswith('.pdf') else 'audio/mpeg')
        self.send_header('Accept-Ranges', 'bytes')
        self.send_header('Content-Length', str(end - start + 1))
        if m:
            self.send_header('Content-Range', f'bytes {start}-{end}/{size}')
        self.end_headers()
        if body:
            with open(file, 'rb') as f:
                f.seek(start)
                try:
                    remaining = end - start + 1
                    while remaining > 0:
                        chunk = f.read(min(1 << 16, remaining))
                        if not chunk:
                            break
                        self.wfile.write(chunk)
                        remaining -= len(chunk)
                except (ConnectionResetError, BrokenPipeError, ConnectionAbortedError):
                    pass  # the player jumped elsewhere

    def log_message(self, fmt, *args):
        print(self.command, self.path, self.headers.get('Range', ''), flush=True)


if __name__ == '__main__':
    print(f'serving {AUDIO} and {KITAB} on 127.0.0.1:{PORT}', flush=True)
    ThreadingHTTPServer(('127.0.0.1', PORT), Handler).serve_forever()
