"""5. One line: an endless canvas drawn by a single line that never breaks. python3 line.py still T ... | python3 line.py"""
import math, os, subprocess, sys
from multiprocessing import Pool
import numpy as np, skia
HERE = os.path.dirname(os.path.abspath(__file__)); ONI = f'{HERE}/../../oni'; OUT = f'{HERE}/../out'
W, H, FPS, END = 1920, 1080, 30, 21.0
A1, A2, A3 = .4, 6.95, 11.85                                                    # where the three clips start
JAPON, L_ONI, OGRE, DEMON = A1 + 2.14, A1 + 3.22, A1 + 5.26, A1 + 5.82
MASSIVE, GRANDE, HOMME = A2 + 1.34, A2 + 2.94, A2 + 4.20
import json
_w = [(x['w'].lower().strip(" '.,«»"), x['s']) for x in json.load(open(f'{ONI}/timing/words.json'))['3']]
def w3(s): return A3 + next(b for a, b in _w if a.startswith(s))
ROUGE, BLEUE, CORNES, DENTS, OGRE2 = w3('rouge'), w3('bleu'), w3('corne'), w3('dent'), [b for a, b in _w if a.startswith('ogre')][-1] + A3
PAPER, INK, RED, REDD, BLUE, BLUED, GOLD, SEA, SEA2, CREAM = (244, 235, 217), (22, 30, 54), (214, 58, 42), (178, 38, 34), (58, 112, 176), (40, 84, 142), (236, 172, 62), (38, 78, 124), (92, 142, 176), (252, 247, 234)
LW = 7.5


def cl(x, a=0., b=1.): return max(a, min(b, x))
def ss(t, a, b): x = cl((t - a) / (b - a)); return x * x * x * (x * (6 * x - 15) + 10)
def out(t, a, b, p=3): return 1 - (1 - cl((t - a) / (b - a))) ** p
def spring(t, a, d=.7, z=5.5, w=11): x = max(0, t - a) / d; return 0 if x <= 0 else 1 - math.exp(-z * x) * math.cos(w * x)
def lerp(a, b, k): return a + (b - a) * k
def fillp(c, a=1.): return skia.Paint(AntiAlias=True, Color=skia.Color(*[int(v) for v in c], int(255 * cl(a))))
def strk(c=INK, w=LW, a=1., trim=None):
    p = fillp(c, a); p.setStyle(skia.Paint.kStroke_Style); p.setStrokeWidth(w); p.setStrokeCap(skia.Paint.kRound_Cap); p.setStrokeJoin(skia.Paint.kRound_Join)
    if trim is not None:
        if trim[1] <= .001: p.setAlpha(0)
        elif trim[1] < .999: p.setPathEffect(skia.TrimPathEffect.Make(0, cl(trim[1])))
    return p
def P(s):
    """A path from a short drawing text: M L Q C Z, absolute."""
    p = skia.Path(); tk = s.replace(',', ' ').split(); i = 0; n = {'M': 2, 'L': 2, 'Q': 4, 'C': 6, 'Z': 0}; cmd = 'M'
    while i < len(tk):
        if tk[i] in n: cmd = tk[i]; i += 1
        v = [float(x) for x in tk[i:i + n[cmd]]]; i += n[cmd]
        {'M': p.moveTo, 'L': p.lineTo, 'Q': p.quadTo, 'C': p.cubicTo, 'Z': p.close}[cmd](*v)
    return p
def flip(p): q = skia.Path(p); q.transform(skia.Matrix().setScale(-1, 1)); return q
def draw(c, p, col, k=1., lw=LW, ink=INK):
    if col is not None: c.drawPath(p, fillp(col))
    if lw and k > 0: c.drawPath(p, strk(ink, lw, 1, (0, k) if k < 1 else None))


# ------------------------------------------------------------------ the line itself
G = 880                                                                         # the ground
OX, OY = 1920 + 800, 455                                                        # the oni
MX = 1920 + 1650                                                                # the man
def hair_pts():
    """The mane: locks that sweep up and out, the same on both sides."""
    r = []
    for i, (a, R) in enumerate(((-24, 418), (-4, 456), (15, 446), (33, 478), (51, 440), (68, 418), (83, 398))): r.append((a, R))
    return r
def mane(t=0., grow=1.):
    """From the left shoulder over the head to the right shoulder: one stroke."""
    R = hair_pts(); right = []
    for i, (a, L) in enumerate(R):
        s = math.radians(a + 1.6 * math.sin(t * 1.6 + i * .9)); L *= 1 + .012 * math.sin(t * 2.1 + i * 1.7); tip = (L * math.cos(s), -L * math.sin(s) * .93 - 20); b = math.radians((a + (R[i + 1][0] if i + 1 < len(R) else 97)) / 2 + 1); v = 338 if i + 1 < len(R) else 372; val = (v * math.cos(b) if i + 1 < len(R) else 0, -v * math.sin(b) * .93 - 20); right.append((tip, val))
    p = skia.Path(); seq = [((-x, y), None if i == 0 else (-right[i - 1][1][0], right[i - 1][1][1])) for i, ((x, y), _) in enumerate(right)]
    p.moveTo(-306, 150); cur = (-306, 150)
    def to(q, k):
        nonlocal cur; mx, my = (cur[0] + q[0]) / 2, (cur[1] + q[1]) / 2; dx, dy = q[0] - cur[0], q[1] - cur[1]; p.quadTo(mx - dy * k, my + dx * k, *q); cur = q
    for tip, prev in seq:
        if prev: to(prev, .16)
        to(tip, -.20 if prev else -.1)
    to(right[-1][1], .16)
    for i in range(len(right) - 1, -1, -1):
        to(right[i][0], .16)
        if i: to(right[i - 1][1], -.20)
    to((306, 150), -.1); return p
SH_L, SH_R = P(f'M -720 {G-OY} C -706 270 -560 176 -306 150'), P(f'M 306 150 C 560 176 706 270 720 {G-OY}')
def master():
    p = skia.Path(); p.moveTo(-60, G - 60)
    for i in range(3):                                                          # three breaking waves
        x = 20 + i * 205; h = (150, 210, 170)[i]; p.cubicTo(x + 30, G - 20, x + 40, G - h, x + 130, G - h); p.cubicTo(x + 196, G - h, x + 206, G - h + 86, x + 158, G - h + 88); p.cubicTo(x + 128, G - h + 88, x + 126, G - h + 48, x + 152, G - h + 48); p.moveTo(x + 152, G - h + 48) if 0 else p.cubicTo(x + 120, G - h + 40, x + 100, G - h + 118, x + 206, G - 34 if i < 2 else G)
    p.cubicTo(690, G, 720, G - 26, 760, G - 80); p.cubicTo(850, G - 210, 930, G - 400, 986, G - 500); p.cubicTo(1000, G - 516, 1020, G - 498, 1034, G - 510); p.cubicTo(1048, G - 520, 1060, G - 500, 1076, G - 498); p.cubicTo(1130, G - 400, 1210, G - 210, 1306, G - 76); p.cubicTo(1340, G - 28, 1370, G, 1420, G)
    p.lineTo(1488, G); p.lineTo(1503, G - 300); p.lineTo(1430, G - 300); p.quadTo(1410, G - 340, 1392, G - 372); p.quadTo(1580, G - 338, 1768, G - 372); p.quadTo(1750, G - 340, 1730, G - 300); p.lineTo(1657, G - 300); p.lineTo(1672, G)
    p.lineTo(OX - 720 * .88, G); return p
A = master(); LA = skia.PathMeasure(A, False).getLength()
def upto(p, k):
    m = skia.PathMeasure(p, False); (q, _) = m.getPosTan(m.getLength() * cl(k)); return q.x(), q.y()
def key(t, ks):
    """Smooth progress through (time, value) marks."""
    if t <= ks[0][0]: return ks[0][1]
    for (a, x), (b, y) in zip(ks, ks[1:]):
        if t < b: k = (t - a) / (b - a); return lerp(x, y, k)
    return ks[-1][1]
def lens(x): 
    m = skia.PathMeasure(A, False); L = m.getLength(); return min(np.arange(0, 1, .002), key=lambda k: abs(m.getPosTan(L * k)[0].x() - x))

# ------------------------------------------------------------------ the oni, drawn on one half and mirrored
FACE = P('M 0 -232 C 150 -238 262 -150 268 -20 C 271 60 296 104 262 186 C 226 262 132 322 0 326'); FACE_ = skia.Path(FACE); FACE_.addPath(flip(FACE)); 
FULL = P('M 0 -232 C 150 -238 262 -150 268 -20 C 271 60 296 104 262 186 C 226 262 132 322 0 326 C -132 322 -226 262 -262 186 C -296 104 -271 60 -268 -20 C -262 -150 -150 -238 0 -232 Z')
HALF = P('M 0 -240 L 330 -240 L 330 340 L 0 340 C 46 300 58 250 40 200 C 20 150 78 130 70 88 C 60 40 22 10 24 -60 C 26 -130 10 -180 0 -240 Z')
EAR = P('M 262 -36 C 318 -108 392 -122 398 -78 C 402 -14 342 66 272 70 Z'); EARIN = P('M 288 -20 C 322 -62 362 -80 366 -62 C 364 -20 322 28 286 38')
CHEST = P('M -200 90 L 200 90 L 150 260 L 66 430 L -66 430 L -150 260 Z')
ROBE = P('M -720 425 C -706 270 -560 176 -306 150 L -150 130 L 0 425 L 150 130 L 306 150 C 560 176 706 270 720 425 Z')
LAPEL = P('M 150 118 L 214 126 L 62 425 L -18 425 L 0 392 Z')
BROW = P('M 20 -78 C 66 -96 92 -146 150 -166 C 196 -184 244 -176 268 -196 C 262 -168 250 -160 262 -146 C 244 -142 232 -138 240 -122 C 214 -118 196 -118 196 -104 C 150 -100 96 -72 58 -40 C 34 -44 18 -56 20 -78 Z')
EYE = P('M 44 -18 C 80 -66 164 -86 206 -44 C 192 26 92 46 44 -18 Z')
NOSE = P('M 34 -8 C 34 44 96 50 92 98 C 88 136 38 134 0 122'); NOSEF = P('M 0 -20 C 40 -10 34 44 92 74 C 100 136 38 134 0 122 C -38 134 -100 136 -92 74 C -34 44 -40 -10 0 -20 Z')
CHEEK = P('M 236 40 C 176 36 142 84 172 116 C 200 142 240 112 218 88 C 204 74 186 88 194 100')
WR = [P('M 0 -108 C 24 -112 40 -128 52 -148'), P('M 0 -146 C 26 -150 48 -166 62 -190')]
HORN = P('M 84 -206 C 74 -310 128 -404 262 -470 C 246 -392 232 -262 204 -160 C 170 -190 124 -206 84 -206 Z'); HS = P('M 158 -186 C 190 -280 214 -380 262 -470 C 246 -392 232 -262 204 -160 Z'); BANDS = [P('M 82 -252 C 130 -254 182 -236 222 -206'), P('M 92 -306 C 142 -310 196 -292 236 -264'), P('M 118 -360 C 160 -364 206 -348 246 -326')]
TUSK = P('M 104 262 C 96 204 118 150 162 106 C 172 160 168 222 146 262 Z'); UP = P('M 44 150 L 76 154 L 62 214 Z')
def mirrored(c, f):
    f(c); c.save(); c.scale(-1, 1); f(c); c.restore()
def chest(c, a, b): c.drawPath(CHEST, fillp(b))
def skin(c, a, b):
    mirrored(c, lambda c: c.drawPath(EAR, fillp(a))); c.drawPath(FULL, fillp(a)); c.save(); c.clipPath(FULL, True); c.drawPath(HALF, fillp(b)); c.restore(); c.drawPath(NOSEF, fillp(tuple(min(255, v + 18) for v in a))); c.save(); c.scale(-1, 1); c.drawPath(EAR, fillp(b)); c.restore()
SEI = skia.Path()
for j in range(12):
    for i in range(24):
        for r in (15, 28, 41): x, y = -760 + i * 84 + (j % 2) * 42, 130 + j * 27; SEI.addArc(skia.Rect.MakeLTRB(x - r, y - r, x + r, y + r), 180, 180)
MOUTH = lambda m: P(f'M -186 {172-8*m} C -120 {150-14*m} 120 {150-14*m} 186 {172-8*m} C 190 {172+70*m} 104 {176+104*m} 0 {176+104*m} C -104 {176+104*m} -190 {172+70*m} -186 {172-8*m} Z')


def oni(c, t):
    k = lerp(.88, 1, spring(t, MASSIVE - .05, .9, 5, 9)); br = math.sin(t * 1.9); c.save(); c.translate(OX, G); c.scale(k, k * (1 + .005 * br)); c.translate(0, OY - G)
    kB = cl((t - 3.05) / 1.62); kB = kB + .18 * math.sin(2 * math.pi * kB) / (2 * math.pi) * -1
    B = skia.Path(SH_L); B.addPath(mane(t), skia.Path.kExtend_AddPathMode); B.addPath(SH_R, skia.Path.kExtend_AddPathMode)
    f = out(t, 4.68, 5.4); body = skia.Path(B); body.close()
    if f > 0:
        c.save(); c.clipRect(skia.Rect.MakeLTRB(-760, lerp(425, -560, f), 760, 440)); c.drawPath(mane(t), fillp(INK)); c.save(); c.clipPath(mane(t), True)
        hl = [(-1, a, L) for a, L in hair_pts()] + [(1, a, L) for a, L in hair_pts()]
        for sg, a, L in hl:                                                    # light in the hair
            q = math.radians(a + 1.6 * math.sin(t * 1.6)); x0, y0, x1, y1 = 318 * math.cos(q + .10), -318 * math.sin(q + .10) * .93 - 20, (L - 40) * math.cos(q), -(L - 40) * math.sin(q) * .93 - 20; e = skia.Path(); e.moveTo(sg * x0, y0); e.quadTo(sg * ((x0 + x1) / 2 + 9), (y0 + y1) / 2 - 12, sg * x1, y1); c.drawPath(e, strk((78, 96, 142), 4.5))
        c.restore(); c.drawPath(ROBE, fillp(SEA)); c.save(); c.clipPath(ROBE, True); c.drawPath(SEI, strk(SEA2, 3, .55)); c.restore(); c.restore()
    m = skia.PathMeasure(B, False); sg = skia.Path(); m.getSegment(0, m.getLength() * kB, sg, True); kB > 0 and c.drawPath(sg, strk())
    sk = out(t, 4.9, 5.5)
    if sk > 0:
        c.save(); c.clipRect(skia.Rect.MakeLTRB(-420, lerp(425, -260, sk), 420, 425))
        for part in (chest, skin):
          if part is skin and sk > .5: mirrored(c, lambda c: (c.drawPath(LAPEL, fillp(GOLD)), c.drawPath(LAPEL, strk())))
          part(c, (240, 212, 178), (222, 186, 150))
          for t0, a, b in ((ROUGE - .02, RED, REDD), (BLEUE - .02, BLUE, BLUED), (OGRE2 - 1.35, RED, REDD)):
            g = ss(t, t0, t0 + .55)
            if g > 0: c.save(); cp = skia.Path(); cp.addCircle(0, 100, 560 * g); c.clipPath(cp, True); part(c, a, b); c.restore()
        c.restore()
    fl = out(t, 5.05, 5.75); L = lambda p, a=0, w=LW: c.drawPath(p, strk(INK, w, 1, (0, cl(fl * 1.3 - a)))) if fl * 1.3 - a > 0 else None
    if fl > 0:
        mirrored(c, lambda c: (L(FACE), L(EAR), L(EARIN, .2, 5), L(NOSE, .1), L(CHEEK, .25, 5.5), [L(q, .3, 6) for q in WR]))
        a = cl((fl - .6) / .3); mirrored(c, lambda c: c.drawOval(skia.Rect.MakeXYWH(26, 92, 40, 22), fillp(INK, a)))
        # beard
        if a > 0:
            for i in range(-3, 4): e = skia.Path(); x = i * 34; e.moveTo(x - 15, 318 - abs(i) * 5); e.quadTo(x - 2 + i * 3, 352, x + i * 7 + 3 * math.sin(t * 2 + i), 384 - abs(i) * 10); e.quadTo(x + 10, 346, x + 15, 318 - abs(i) * 5); e.close(); c.drawPath(e, fillp(INK, a))
    # mouth
    if fl > .5:
        op = lerp(.16, .30, ss(t, MASSIVE - .1, MASSIVE + .3)); op = lerp(op, 1, spring(t, DENTS - .12, .8)); CR = A3 + 6.56
        for z in (CR - .02, CR + .34): op *= 1 - .75 * math.exp(-(((t - z) / .075) ** 2))
        op = lerp(op, .72, ss(t, OGRE2 - .2, OGRE2 + .3)); M = MOUTH(op); al = cl((fl - .5) * 3); c.drawPath(M, fillp((74, 14, 26), al)); c.save(); c.clipPath(M, True)
        c.drawOval(skia.Rect.MakeLTRB(-84, 200 + 40 * op, 84, 330), fillp((226, 104, 92), al))
        for i in range(-4, 5): r = skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(i * 37 - 17, 130, 34, 30 + 24 * min(1, op + .25)), 8, 8); c.drawRRect(r, fillp(CREAM, al)); c.drawRRect(r, strk(INK, 4, al))
        for i in range(-3, 4): r = skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(i * 34 - 16, 176 + 104 * op - 30 + abs(i) * abs(i) * -2.2, 32, 60), 8, 8); c.drawRRect(r, fillp((240, 230, 208), al)); c.drawRRect(r, strk(INK, 4, al))
        c.restore(); c.drawPath(M, strk(INK, LW, al))
    g = spring(t, DENTS - .02, .75)
    if g > 0: c.save(); mirrored(c, lambda c: (c.save(), c.translate(126, 256), c.scale(lerp(.55, 1, min(1, g)), g), c.translate(-126, -256), draw(c, TUSK, CREAM), c.restore())); c.restore()
    # eyes
    e = back = out(t, DEMON - .1, DEMON + .22)
    if fl > .5:
        bl = min(1, *[1 - math.exp(-(((t - z) / .06) ** 2)) for z in (8.05, 10.2, 13.1, 14.6, 18.9)]); op = max(.02, e * bl); lx, ly = key(t, ((7.2, 0), (7.5, 0), (9.95, 0), (10.35, 24), (12.2, 24), (12.6, 0), (17.4, 0), (17.7, 20), (20.9, 27))), key(t, ((9.95, 0), (10.35, 15), (12.2, 15), (12.6, 0), (17.4, 0), (17.7, 12), (20.9, 13)))
        for sg in (-1, 1):
            c.save(); c.scale(sg, 1); c.translate(0, -18); c.scale(1, op); c.translate(0, 18); c.drawPath(EYE, fillp((255, 224, 130) if t > DEMON - .1 else CREAM)); c.save(); c.clipPath(EYE, True); x, y = 128 + sg * lx, -26 + ly; c.drawCircle(x, y, 27, fillp(INK)); c.drawCircle(x, y, 14, fillp((232, 86, 40))); c.drawCircle(x, y, 7, fillp(INK)); c.drawCircle(x + sg * 9, y - 10, 6, fillp(CREAM)); c.restore(); c.drawPath(EYE, strk()); c.restore()
        fr = 12 * ss(t, OGRE2 - .3, OGRE2 + .2) + 9 * ss(t, DEMON - .1, DEMON + .2); al = cl((fl - .5) * 3); mirrored(c, lambda c: (c.save(), c.translate(0, -10 + fr), c.drawPath(BROW, fillp(INK, al)), c.restore()))
    # horns
    g = spring(t, CORNES - .02, .8)
    if g > 0:
        def horn(c): c.save(); c.translate(126, -180); c.scale(.86 * lerp(.6, 1, min(1, g)), .82 * g); c.translate(-126, 180); draw(c, HORN, CREAM); c.save(); c.clipPath(HORN, True); c.drawPath(P('M 178 -160 C 214 -246 236 -336 222 -430 L 262 -430 L 262 -160 Z'), fillp((226, 206, 170), 0)); c.drawPath(HS, fillp((236, 214, 176))); [c.drawPath(b, strk(INK, 5.5)) for b in BANDS]; c.restore(); c.drawPath(HORN, strk()); c.restore()
        mirrored(c, horn); e = P('M 62 -196 C 66 -222 78 -214 92 -232 C 104 -214 120 -220 138 -230 C 146 -208 168 -212 184 -216 C 188 -194 204 -190 222 -178 C 222 -156 214 -146 204 -140 C 172 -178 118 -200 62 -196 Z'); mirrored(c, lambda c: c.drawPath(e, fillp(INK, min(1, g * 3))))
    c.restore()
    if 0 < kB < 1: q = upto(B, kB); return OX + q[0] * k, G + (q[1] + OY - G) * k
    return None
MAN = P('M -78 0 L -24 0 L -20 -40 L -44 -44 C -42 -88 -32 -108 -20 -122 L -62 -120 L 0 -172 L 62 -120 L 20 -122 C 32 -108 42 -88 44 -44 L 20 -40 L 24 0 L 78 0')
def man(c, t, k):
    fear = ss(t, DENTS, DENTS + .25); run = max(0, t - (A3 + 7.2)); x = MX + 60 * fear + 330 * run ** 1.5 * .55; hop = abs(math.sin(run * 13)) * 16 * min(1, run * 4) + 34 * math.sin(math.pi * cl((t - DENTS) / .32)); c.save(); c.translate(x, G - hop); c.scale(1.12, 1.12); c.rotate(7 * fear + 9 * min(1, run * 3)); f = out(t, HOMME - .05, HOMME + .35)
    if f > 0:
        sw = 24 * math.sin(run * 13) * min(1, run * 4)
        for s in (-1, 1): c.drawPath(P(f'M {s*11} -46 L {s*14+s*sw} 0 L {s*14+s*sw+(-14)} 0'), strk(INK, 9, f))
        b = P('M -44 -44 C -42 -88 -32 -108 -20 -122 L 20 -122 C 32 -108 42 -88 44 -44 Z'); c.drawPath(b, fillp((86, 118, 92), f)); c.drawPath(P('M -40 -72 L 40 -72 L 42 -62 L -42 -62 Z'), fillp(GOLD, f)); c.drawPath(P('M -22 -122 C -20 -100 20 -100 22 -122 Z'), fillp((240, 212, 178), f)); c.drawCircle(-9 if not run else 9, -114, 3, fillp(INK, f)); hp = 26 * math.sin(math.pi * cl((t - DENTS) / .4)); c.save(); c.translate(0, -hp); c.drawPath(P('M -62 -120 L 0 -172 L 62 -120 Z'), fillp((232, 196, 120), f)); c.drawPath(P('M -62 -120 L 0 -172 L 62 -120 Z'), strk(INK, 6, f)); c.drawPath(P('M -28 -122 L 0 -168 L 28 -122'), strk(INK, 3.5, f)); c.restore(); c.drawPath(b, strk(INK, 6, f)); c.drawPath(P('M -60 0 L -52 -128'), strk((120, 78, 48), 6, f))
    if f < 1: c.drawPath(MAN, strk(INK, 6, 1 - f * .999, (0, k)))
    c.restore()


def cloud(c, x, y, s, a=1.):
    """A cloud in the manner of the golden clouds of folding screens."""
    for dx, dy, w, h in ((0, 0, 420, 46), (70, -38, 260, 46), (-90, 38, 300, 40)): c.drawRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(x + dx * s, y + dy * s, w * s, h * s), h * s / 2, h * s / 2), fillp(CREAM, a))
SUNX, SUNY = 1236, G - 470
KA = [lens(x) for x in (225, 430, 640, 760)]
def frame(t):
    sf = skia.Surface(W, H); c = sf.getCanvas(); c.clear(skia.Color(*PAPER)); cx = 1920 * ss(t, 2.55, 4.05)
    ka = key(t, ((.15, 0), (.75, .30), (1.25, .44), (1.55, .50), (2.05, .70), (2.75, .94), (3.05, 1))); tip = upto(A, ka)
    # far away, slower than the canvas: two ranges of hills
    c.save(); c.translate(-cx * .55, 0)
    for col, pts in (((236, 221, 194), [(-100, 700), (260, 560), (520, 660), (900, 520), (1300, 650), (1700, 540), (2100, 640), (2500, 560), (3100, 680)]), ((229, 209, 178), [(-100, 780), (300, 720), (700, 790), (1200, 700), (1650, 770), (2050, 690), (2600, 760), (3100, 700)])):
        h = skia.Path(); h.moveTo(-100, G); h.lineTo(*pts[0])
        for (a, b), (d, e) in zip(pts, pts[1:]): h.cubicTo((a + d) / 2, b, (a + d) / 2, e, d, e)
        h.lineTo(3100, G); h.close(); c.drawPath(h, fillp(col))
    c.restore(); c.save(); c.translate(-cx, 0)
    # the sun, then what the line has already closed
    r = 158 * spring(t, JAPON - .55, .9, 5, 9); r > 0 and c.drawCircle(SUNX, SUNY + 120 * (1 - ss(t, JAPON - .6, JAPON + .4)), max(0, r), fillp(RED))
    halo = spring(t, MASSIVE - .05, 1.1, 5, 7); halo > 0 and c.drawCircle(OX, OY - 10, 535 * halo, fillp((250, 208, 128), .62))
    for x, y, s, v in ((300, 210, 1, 16), (1480, 170, .9, 22), (2010, 190, .85, 14), (3300, 250, 1, 20)): cloud(c, x + v * t - 60, y, s, .95 * ss(t, .2, 1.2))
    c.save(); c.clipRect(skia.Rect.MakeLTRB(-100, 0, tip[0] if ka < .44 else 9999, G + 2)); sea = skia.Path(A); 
    seaf = ss(t, .35, .9)
    c.restore()
    if ka > .3: # the mountain rises in colour
        f = out(t, 1.75, 2.45); fj = P(f'M 700 {G} C 730 {G-14} 740 {G-50} 760 {G-80} C 850 {G-210} 930 {G-400} 986 {G-500} C 1000 {G-516} 1020 {G-498} 1034 {G-510} C 1048 {G-520} 1060 {G-500} 1076 {G-498} C 1130 {G-400} 1210 {G-210} 1306 {G-76} C 1340 {G-28} 1370 {G} 1420 {G} Z'); c.save(); c.clipRect(skia.Rect.MakeLTRB(600, lerp(G, G - 540, f), 1500, G)); c.drawPath(fj, fillp(SEA)); c.save(); c.clipPath(fj, True); c.drawPath(P(f'M 1030 {G-520} C 1060 {G-300} 1010 {G-150} 1080 {G} L 1500 {G} L 1300 {G-520} Z'), fillp((30, 62, 104)))
        sn = P(f'M 880 {G-540} L 890 {G-318} L 925 {G-352} L 950 {G-290} L 985 {G-346} L 1012 {G-270} L 1046 {G-340} L 1076 {G-286} L 1106 {G-352} L 1150 {G-300} L 1180 {G-540} Z'); c.drawPath(sn, fillp(CREAM)); c.drawPath(sn, strk(INK, 5)); c.restore(); c.restore()
    # the torii
    f = out(t, 2.45, 2.95)
    if f > 0:
        tr = P(f'M 1488 {G} L 1503 {G-300} L 1430 {G-300} Q 1410 {G-340} 1392 {G-372} Q 1580 {G-338} 1768 {G-372} Q 1750 {G-340} 1730 {G-300} L 1657 {G-300} L 1672 {G} L 1634 {G} L 1622 {G-300} L 1538 {G-300} L 1526 {G} Z'); c.save(); c.clipRect(skia.Rect.MakeLTRB(1300, lerp(G, G - 400, f), 1900, G)); c.drawPath(tr, fillp(RED)); c.drawPath(tr, strk()); c.drawRect(skia.Rect.MakeLTRB(1444, G - 246, 1716, G - 212), fillp(RED)); c.drawRect(skia.Rect.MakeLTRB(1444, G - 246, 1716, G - 212), strk()); c.drawPath(P(f'M 1392 {G-372} Q 1580 {G-338} 1768 {G-372} L 1758 {G-352} Q 1580 {G-318} 1402 {G-352} Z'), fillp(INK)); c.drawRect(skia.Rect.MakeLTRB(1560, G - 300, 1600, G - 246), fillp(GOLD)); c.drawRect(skia.Rect.MakeLTRB(1560, G - 300, 1600, G - 246), strk(INK, 5)); c.restore()
    # the ground, below the line; the sea on the left
    c.drawRect(skia.Rect.MakeLTRB(-200, G, 6400, H), fillp((226, 203, 168)))
    for i in range(150):
        x = 760 + (i * 263.7) % 3600; y = G + 40 + (i * 71.3) % 150; w = 26 + (i * 37) % 60; c.drawRRect(skia.RRect.MakeRectXY(skia.Rect.MakeXYWH(x, y, w, 5), 3, 3), fillp((208, 180, 142)))
    w = skia.Path(); w.moveTo(-60, H); w.lineTo(-60, G - 60)
    for i in range(3): x = 20 + i * 205; h = (150, 210, 170)[i]; w.cubicTo(x + 30, G - 20, x + 40, G - h, x + 130, G - h); w.cubicTo(x + 196, G - h, x + 206, G - h + 86, x + 158, G - h + 88); w.cubicTo(x + 128, G - h + 88, x + 126, G - h + 48, x + 152, G - h + 48); w.cubicTo(x + 120, G - h + 40, x + 100, G - h + 118, x + 206, G - 34 if i < 2 else G)
    w.cubicTo(690, G + 10, 700, G + 60, 640, H); w.close(); f = out(t, .3, 1.25); c.save(); c.clipRect(skia.Rect.MakeLTRB(-100, lerp(H, G - 230, f), 760, H)); c.drawPath(w, fillp(SEA)); c.save(); c.clipPath(w, True)
    for j in range(5):
        for i in range(12): x, y = -80 + i * 84 + (j % 2) * 42 + 6 * math.sin(t * 1.4 + j), G + 48 + j * 34; [c.drawArc(skia.Rect.MakeLTRB(x - r, y - r, x + r, y + r), 180, 180, False, strk(SEA2, 4, .8)) for r in (15, 28, 41)]
    c.restore(); c.restore()
    # the one line
    sc = lerp(.88, 1, spring(t, MASSIVE - .05, .9, 5, 9)); c.drawPath(A, strk(INK, LW, 1, (0, ka) if ka < 1 else None)); tB = oni(c, t) if t > 3.0 else None
    kc, kd, ke = ss(t, 9.75, 10.5), ss(t, 10.45, HOMME + .1), ss(t, HOMME + .05, 12.1); X0 = OX + 720 * sc; x1 = lerp(X0, MX - 87, kc); t > 4.7 and c.drawLine(OX - 720 * sc, G, x1, G, strk())
    if kd > 0: man(c, t, kd)
    ke > 0 and c.drawLine(MX - 87, G, lerp(MX + 87, 4100, ke), G, strk())
    # its leading point
    if ka < 1: d = tip
    elif tB: d = tB
    elif kd <= 0: d = (x1, G)
    elif kd < 1: q = upto(MAN, kd); d = (MX + q[0] * 1.12, G + q[1] * 1.12)
    else: d = (lerp(MX + 87, 4100, ke), G)
    t > .15 and c.drawCircle(*d, 13 + (3 * math.sin(t * 6) if 4.7 < t < 9.7 else 0), fillp(RED)); c.restore()
    a = sf.toarray(colorType=skia.kRGB_888x_ColorType)[..., :3].astype(np.float32) * GR
    return a.clip(0, 255).astype(np.uint8)
_r = np.random.default_rng(3); GR = 1 + (_r.standard_normal((H, W, 1)).astype(np.float32) * .011)
def one(a):
    lo, hi, p = a; q = subprocess.Popen(['ffmpeg', '-y', '-v', 'error', '-f', 'rawvideo', '-pix_fmt', 'rgb24', '-s', f'{W}x{H}', '-r', str(FPS), '-i', '-', '-c:v', 'libx264', '-crf', '15', '-preset', 'fast', '-pix_fmt', 'yuv420p', p], stdin=subprocess.PIPE)
    for i in range(lo, hi): q.stdin.write(frame(i / FPS).tobytes())
    q.stdin.close(); q.wait(); return p
if __name__ == '__main__':
    from PIL import Image
    if 'still' in sys.argv:
        ts = [float(x) for x in sys.argv[2:]]
        with Pool(4) as p: fs = p.map(frame, ts)
        s = Image.new('RGB', (2400, 450 * ((len(ts) + 2) // 3)))
        for i, f in enumerate(fs): s.paste(Image.fromarray(f).resize((800, 450), 1), (i % 3 * 800, i // 3 * 450))
        s.save(f'{OUT}/line.png'); sys.exit()
    n = int(END * FPS); k = 8
    with Pool(4) as p: ps = p.map(one, [(n * i // k, n * (i + 1) // k, f'{OUT}/line_{i}.mp4') for i in range(k)], 1)
    open(f'{OUT}/line.txt', 'w').write(''.join(f"file '{x}'\n" for x in ps)); subprocess.run(['ffmpeg', '-y', '-v', 'error', '-f', 'concat', '-safe', '0', '-i', f'{OUT}/line.txt', '-i', f'{OUT}/line.wav', '-map', '0:v', '-map', '1:a', '-c:v', 'copy', '-c:a', 'aac', '-b:a', '256k', '-shortest', '-movflags', '+faststart', f'{OUT}/Une_seule_ligne.mp4'], check=True); [os.remove(x) for x in ps]
