"""Four ways to bring a colour storybook illustration onto the red board (a test for the user).

python tools/anim_test.py assets/red/G01.png out/anim_test.mp4
"""
import subprocess
import sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageFont
from scipy.ndimage import gaussian_filter

W, H, FPS = 1920, 1080, 30
SEG = 4.0
BG = Image.open('assets/red_board.png').convert('RGBA')
FONT = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 40)


def ease_out(u):
    return 1 - (1 - u) ** 3


def back_out(u, s=1.6):
    u -= 1
    return u * u * ((s + 1) * u + s) + 1


def fit(im, h):
    k = h / im.height
    return im.resize((int(im.width * k), h), Image.LANCZOS)


def shadow(im, blur=14, alpha=0.55):
    a = np.asarray(im)[..., 3].astype(np.float32) * alpha
    sh = np.zeros(a.shape + (4,), np.uint8)
    sh[..., 3] = a.astype(np.uint8)
    return Image.fromarray(sh, 'RGBA').filter(ImageFilter.GaussianBlur(blur))


def paste(frame, im, cx, cy):
    frame.alpha_composite(im, (int(cx - im.width / 2), int(cy - im.height / 2)))


def with_alpha(im, k):
    a = np.asarray(im).copy()
    a[..., 3] = (a[..., 3].astype(np.float32) * k).astype(np.uint8)
    return Image.fromarray(a, 'RGBA')


def label(frame, n, text):
    d = ImageDraw.Draw(frame)
    d.text((60, 50), f'{n}  {text}', font=FONT, fill=(238, 226, 200, 255))


# ---- A: the paper cut-out drops onto the board and settles, with its shadow
def drop(frame, im, t):
    u = min(1, t / 0.9)
    s = 1.18 - 0.18 * ease_out(u)
    rot = -6 * (1 - back_out(u))
    lift = (1 - ease_out(u))
    k = min(1, t / 0.25)
    sm = im.resize((int(im.width * s), int(im.height * s)), Image.LANCZOS).rotate(rot, Image.BICUBIC, expand=True)
    sh = shadow(sm, blur=10 + 30 * lift, alpha=0.6 * (1 - 0.5 * lift))
    paste(frame, with_alpha(sh, k), W / 2 + 10 + 40 * lift, H / 2 + 16 + 50 * lift)
    paste(frame, with_alpha(sm, k), W / 2, H / 2)


# ---- B: screen-print passes: dark key, then the mid colour, then the light colour, each slightly
#      off register and sliding into place
def passes(im):
    a = np.asarray(im).astype(np.float32)
    lum = a[..., :3] @ np.array([0.299, 0.587, 0.114])
    out = []
    for lo, hi in ((0, 70), (70, 150), (150, 256)):
        m = ((lum >= lo) & (lum < hi)).astype(np.float32)
        m = gaussian_filter(m, 0.7)
        p = a.copy()
        p[..., 3] *= m
        out.append(Image.fromarray(p.clip(0, 255).astype(np.uint8), 'RGBA'))
    return out


def screen(frame, im, t, layers):
    sh = shadow(im, 8, 0.35)
    paste(frame, with_alpha(sh, min(1, t / 1.6)), W / 2 + 6, H / 2 + 8)
    for i, p in enumerate(layers):
        u = np.clip((t - 0.15 - 0.55 * i) / 0.6, 0, 1)
        if u <= 0:
            continue
        off = (1 - ease_out(u)) * (30 if i % 2 else -30)
        paste(frame, with_alpha(p, ease_out(u)), W / 2 + off, H / 2 - off * 0.4)


# ---- C: grain dissolve: the paint soaks in through the paper texture, top to bottom
def dissolve(frame, im, t, thr):
    u = np.clip(t / 1.4, 0, 1)
    k = np.clip((u * 1.3 - thr) / 0.08, 0, 1)
    a = np.asarray(im).copy()
    a[..., 3] = (a[..., 3] * k).astype(np.uint8)
    paste(frame, with_alpha(shadow(im, 8, 0.35), u), W / 2 + 6, H / 2 + 8)
    paste(frame, Image.fromarray(a, 'RGBA'), W / 2, H / 2)


# ---- D: a paper puppet: it folds up from its base like a pop-up book, then sways gently
def puppet(frame, im, t):
    u = min(1, t / 0.8)
    sy = max(0.02, back_out(u, 2.2))
    sway = 1.4 * np.sin(2 * np.pi * (t - 0.8) / 2.6) * (t > 0.8) * min(1, (t - 0.8) / 0.6)
    sm = im.resize((im.width, max(2, int(im.height * sy))), Image.LANCZOS)
    big = Image.new('RGBA', (im.width * 2, im.height * 2), (0, 0, 0, 0))
    big.alpha_composite(sm, (im.width // 2, im.height * 2 - im.height // 2 - sm.height))
    big = big.rotate(sway, Image.BICUBIC, center=(im.width, im.height * 2 - im.height // 2))
    paste(frame, with_alpha(shadow(big, 12, 0.45), min(1, t / 0.4)), W / 2 + 12, H / 2 + 14)
    paste(frame, big, W / 2, H / 2)


def main(src, out):
    im = fit(Image.open(src).convert('RGBA'), 820)
    layers = passes(im)
    rng = np.random.default_rng(3)
    g = gaussian_filter(rng.standard_normal((im.height, im.width)), 3)
    g = (g - g.min()) / (g.max() - g.min())
    ramp = np.linspace(0, 1, im.height)[:, None]
    thr = 0.55 * ramp + 0.45 * g
    tests = [('Cut-out drop', lambda f, t: drop(f, im, t)),
             ('Screen-print passes', lambda f, t: screen(f, im, t, layers)),
             ('Grain dissolve', lambda f, t: dissolve(f, im, t, thr)),
             ('Pop-up puppet', lambda f, t: puppet(f, im, t))]
    ff = subprocess.Popen(['ffmpeg', '-y', '-loglevel', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24',
                           '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '20',
                           '-pix_fmt', 'yuv420p', out], stdin=subprocess.PIPE)
    for n, (name, fn) in enumerate(tests, 1):
        for i in range(int(SEG * FPS)):
            t = i / FPS - 0.3
            f = BG.copy()
            if t > 0:
                fn(f, t)
            label(f, n, name)
            ff.stdin.write(f.convert('RGB').tobytes())
    ff.stdin.close()
    ff.wait()


if __name__ == '__main__':
    main(*sys.argv[1:3])
