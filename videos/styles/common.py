"""Three animation styles tried on the same 15 seconds of « Les oni » (clips 37 and 38). python3 NAME.py [still T ...]"""
import math, os, subprocess, sys
from multiprocessing import Pool
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); ONI = os.path.join(HERE, '..', 'oni'); SRC = os.path.join(ONI, 'assets/aquarelle/src')
W, H, FPS, END = 1280, 720, 24, 14.9
# the words, in seconds of the test
RAIKO, LEVA, SABRE, TRANCHA, TETE, DEMON, PUISSANT, TUER, SATETE, BOUGER, MORDRE, HOMMES = 3.16, 3.50, 3.84, 4.36, 4.82, 7.18, 8.16, 10.02, 10.78, 11.6, 12.52, 13.44


def cl(x, a=0., b=1.): return max(a, min(b, x))
def ss(t, a, b): x = cl((t - a) / (b - a)); return x * x * (3 - 2 * x)
def lerp(a, b, k): return a + (b - a) * k
def out(t, a, b): return 1 - (1 - cl((t - a) / (b - a))) ** 3
def inn(t, a, b): return cl((t - a) / (b - a)) ** 3
def back(t, a, b, s=1.7): x = cl((t - a) / (b - a)) - 1; return x * x * ((s + 1) * x + s) + 1
def noise(t, k=0.): return (math.sin(t * 1.7 + k) + math.sin(t * 2.9 + k * 2.3) + math.sin(t * 5.3 + k * 1.1)) / 3


def _one(a):
    f, lo, hi, p = a
    q = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '14', '-preset', 'fast',
                          '-pix_fmt', 'yuv420p', p], stdin=subprocess.PIPE)
    for i in range(lo, hi): q.stdin.write(f(i / FPS).tobytes())
    q.stdin.close(); q.wait(); return p


def main(frame, name):
    from PIL import Image
    os.makedirs(f'{HERE}/out', exist_ok=True)
    if 'still' in sys.argv:
        ts = [float(x) for x in sys.argv[sys.argv.index('still') + 1:]]; c = 3 if len(ts) > 4 else 2
        with Pool(4) as p: fs = p.map(frame, ts)
        s = Image.new('RGB', (640 * c, 360 * ((len(ts) + c - 1) // c)))
        for i, f in enumerate(fs): s.paste(Image.fromarray(f).resize((640, 360), 1), (i % c * 640, i // c * 360))
        s.save(f'{HERE}/out/{name}.png'); return
    n = int(END * FPS); k = 8
    with Pool(4) as p: ps = p.map(_one, [(frame, n * i // k, n * (i + 1) // k, f'{HERE}/out/{name}_{i}.mp4') for i in range(k)], 1)
    open(f'{HERE}/out/{name}.txt', 'w').write(''.join(f"file '{x}'\n" for x in ps))
    subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', f'{HERE}/out/{name}.txt', '-i', f'{HERE}/out/sound.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k',
                    '-shortest', '-movflags', '+faststart', f'{HERE}/out/{name}.mp4'], check=True)
    for x in ps: os.remove(x)
    print(name, 'done')
