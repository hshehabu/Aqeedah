"""Tesseract's lines for every page of a kitab, for find-starts.py.
   py -3.12 tools/start-lines/ocr-kitab.py jahiliya [workers]   -> <media>/data/ocr/<kitab>/NNN.tsv (1-based PDF page)
Pages already done are skipped, so it can be stopped and started again."""
import os, subprocess, sys, tempfile, threading
from concurrent.futures import ThreadPoolExecutor
import pymupdf
from PIL import Image, ImageOps

KITAB = sys.argv[1]; WORKERS = int(sys.argv[2]) if len(sys.argv) > 2 else 3
MEDIA = os.environ.get('AQEEDAH_MEDIA', 'C:/Users/Admin/Music/Aqeedah')
TESS = os.environ.get('TESSERACT', 'C:/Program Files/Tesseract-OCR/tesseract.exe')
TESSDATA = os.environ['TESSDATA']  # a folder holding ara.traineddata (tessdata_best)
OUT = f'{MEDIA}/data/ocr/{KITAB}'; os.makedirs(OUT, exist_ok=True)
doc = pymupdf.open(f'{MEDIA}/kitab/{KITAB}.pdf')
env = dict(os.environ, OMP_THREAD_LIMIT='1'); LOCK = threading.Lock()


def page(i):
    out = f'{OUT}/{i + 1:03d}'
    if os.path.exists(out + '.tsv'): return
    with LOCK: pix = doc[i].get_pixmap(dpi=300, colorspace=pymupdf.csGRAY)  # MuPDF is not thread-safe
    with tempfile.TemporaryDirectory() as tmp:
        img = f'{tmp}/p.png'
        ImageOps.autocontrast(Image.frombytes('L', (pix.width, pix.height), pix.samples), cutoff=(1, 40)).save(img)
        subprocess.run([TESS, img, out, '--tessdata-dir', TESSDATA, '-l', 'ara', '--psm', '6', '--dpi', '300', '-c', 'tessedit_create_tsv=1', '-c', 'tessedit_create_txt=0'],
                       check=True, capture_output=True, env=env)
    print(i + 1, flush=True)


with ThreadPoolExecutor(WORKERS) as pool: list(pool.map(page, range(len(doc))))
print('done', KITAB, len(doc), flush=True)
