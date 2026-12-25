"""Every word a board film writes on screen, photographed from the finished acts: read each spelling before the final mix.

  python SK/scripts/check_words.py OUT_DIR [ACT ...]      OUT_DIR/words_0.jpg, words_1.jpg… (12 a sheet) and the list as text

The narration script is often spelled for the voice (« Ouésougui Kènchine »); the screen needs the usual spelling
(« Uesugi Kenshin »). On « Samouraïs » this was found after 30 of 31 acts were rendered: 17 had to be rendered again.
Loading a late act loads every act before it (1-3 minutes)."""
import glob, importlib, os, re, subprocess, sys
from PIL import Image, ImageDraw, ImageFont

P = os.path.abspath(os.environ.get('VOX_PROJECT', os.getcwd()))
sys.path[:0] = [os.path.dirname(os.path.abspath(__file__)), P]
W = []


def spy(mod, name):
    old = getattr(mod, name, None)
    if old is None: return

    def new(text, size, dx, dy, at, *a, **k):
        m = re.match(r'act(\d+)\.py', os.path.basename(sys._getframe(1).f_code.co_filename))
        if m: W.append((int(m[1]), text, float(at)))
        return old(text, size, dx, dy, at, *a, **k)
    setattr(mod, name, new)


def main(out, only):
    os.makedirs(out, exist_ok=True)
    for mod in ('board', 'soak'):                       # before the acts import them
        try: m = importlib.import_module(mod)
        except ImportError: continue
        for name in ('write', 'nib'): spy(m, name)
    ns = sorted(int(re.search(r'act(\d+)\.py$', f)[1]) for f in glob.glob(os.path.join(P, 'act*.py')) if re.search(r'act(\d+)\.py$', f))
    for n in ns:
        if not only or n <= max(only): importlib.import_module(f'act{n}')
    font = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf', 20)
    T = []
    for n, text, at in sorted(W, key=lambda w: (w[0], w[2])):
        if only and n not in only: continue
        print(f'act {n}  {at:6.1f} s  {text}')
        f = next((p for p in (os.path.join(P, d, f'act{n}.mp4') for d in ('out/final', 'out')) if os.path.exists(p)), None)
        if not f: print('   not rendered yet'); continue
        j = os.path.join(out, '_f.jpg')
        t = at + max(.6, .12 * len(text.replace(' ', ''))) + .1    # just as the pen lifts: later, the camera may have left
        subprocess.run(['ffmpeg', '-y', '-v', 'error', '-ss', f'{t:.2f}', '-i', f, '-frames:v', '1', '-vf', 'scale=640:360', j], check=True)
        c = Image.new('RGB', (640, 386), 'white'); c.paste(Image.open(j), (0, 26))
        ImageDraw.Draw(c).text((4, 1), f'act {n}, {at:.1f} s: {text}', fill='red', font=font); T.append(c); os.remove(j)
    for k in range(0, len(T), 12):
        s = Image.new('RGB', (1920, 386 * 4), 'white')
        for i, c in enumerate(T[k:k + 12]): s.paste(c, (i % 3 * 640, i // 3 * 386))
        s.save(os.path.join(out, f'words_{k // 12}.jpg'))


if __name__ == '__main__': main(sys.argv[1], [int(x) for x in sys.argv[2:]])
