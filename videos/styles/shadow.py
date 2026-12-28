"""1. The shadow theatre: jointed puppets of coloured leather behind a paper screen, one lamp, a still camera."""
import skia
from common import *
P, C4 = skia.Paint, skia.Color
INK = (16, 7, 12)
def paint(c, a=255, w=0, blur=0, mode=None, cap=True):
    p = P(AntiAlias=True, Color=C4(*[int(cl(x, 0, 255)) for x in c], int(cl(a, 0, 255))))
    if w: p.setStyle(P.kStroke_Style); p.setStrokeWidth(w); p.setStrokeCap(P.kRound_Cap); p.setStrokeJoin(P.kRound_Join)
    if blur: p.setMaskFilter(skia.MaskFilter.MakeBlur(skia.kNormal_BlurStyle, blur))
    if mode: p.setBlendMode(mode)
    return p
def path(d): return skia.Path.Make() if False else skia.ParsePath.FromSVGString(d) if hasattr(skia, 'ParsePath') else None
def poly(pts, close=True, smooth=False):
    p = skia.Path(); p.moveTo(*pts[0])
    if smooth:
        q = pts + pts[:1] if close else pts
        for i in range(1, len(q) - 1 + (1 if not close else 0)):
            a = q[i]; b = q[i + 1] if i + 1 < len(q) else q[i]; p.quadTo(*a, (a[0] + b[0]) / 2, (a[1] + b[1]) / 2)
        if close: p.quadTo(*q[-1], (q[-1][0] + q[1][0]) / 2, (q[-1][1] + q[1][1]) / 2)
        else: p.lineTo(*q[-1])
    else:
        for a in pts[1:]: p.lineTo(*a)
    if close: p.close()
    return p
def leather(c, p, col, edge=5, a=255, rnd=7):
    """A piece of dyed leather: the lamp comes through the colour, the rim is dark."""
    for q in (paint(col, a), paint(INK, a, edge)): q.setPathEffect(skia.CornerPathEffect.Make(rnd)); c.drawPath(p, q)
def cut(c, p, w=2.4, col=(255, 214, 140), a=230): c.drawPath(p, paint(col, a, w))        # a slit: the lamp seen through it
def strand(c, pts, w0, col=INK, a=255):
    """A lock of hair, thick at the root and thin at the tip."""
    n = len(pts); L, R = [], []
    for i, (x, y) in enumerate(pts):
        x0, y0 = pts[max(0, i - 1)]; x1, y1 = pts[min(n - 1, i + 1)]; d = math.hypot(x1 - x0, y1 - y0) or 1; w = w0 * (1 - i / (n - 1)) ** .8 / 2 + .3
        nx, ny = -(y1 - y0) / d * w, (x1 - x0) / d * w; L.append((x + nx, y + ny)); R.append((x - nx, y - ny))
    c.drawPath(poly(L + R[::-1]), paint(col, a))


# ---------- Raikô, in profile, looking right; the origin is his hips
BLUE, BLUE2, IVORY, RED = (26, 62, 138), (18, 40, 96), (236, 214, 170), (196, 30, 22)
def limb(c, L, w0, w1, col):
    leather(c, poly([(-w0, 0), (-w0 * 1.1, L * .4), (-w1, L), (w1, L), (w0 * 1.1, L * .4), (w0, 0)], smooth=True), col)
def leg(c, x, th, sh, col):
    c.save(); c.translate(x, 0); c.rotate(th); leather(c, poly([(-24, -8), (-34, 40), (-27, 86), (22, 88), (32, 40), (24, -8)], smooth=True), col)
    c.translate(-2, 80); c.rotate(sh - th); leather(c, poly([(-17, -6), (-13, 62), (13, 62), (17, -6)]), IVORY, 4)
    for y in (10, 24, 38, 52): cut(c, poly([(-10, y), (10, y)], False), 2, INK)
    c.translate(0, 62); c.rotate(-sh); leather(c, poly([(-15, -2), (-16, 14), (36, 14), (30, 4), (12, -4)]), INK, 3); c.restore()
def katana(c, glow):
    leather(c, poly([(-3.5, -20), (-3.5, 28), (3.5, 28), (3.5, -20)]), (80, 20, 24), 3); c.drawRect(skia.Rect.MakeLTRB(-13, -25, 13, -20), paint(INK))
    b = skia.Path(); b.moveTo(-4, -25); b.quadTo(-6, -130, 22, -214); b.quadTo(8, -128, 5, -25); b.close()
    if glow > 0: c.drawPath(b, paint((255, 250, 230), 255 * glow, 0, 12))
    c.drawPath(b, paint((255, 246, 222))); c.drawPath(b, paint(INK, 255, 1.6))
def raiko(c, x, y, lean, arm, fore, sword, head=0, step=0, glow=0):
    c.save(); c.translate(x, y)
    leg(c, -14, 26 + step * 10, 12 + step * 14, BLUE2); leg(c, 16, -34 - step * 16, 4, BLUE)
    c.rotate(lean)
    arm_ = lambda dx, col: _arm(c, dx, arm, fore, sword, col, glow, dx == 6)
    arm_(16, BLUE2)
    # trunk and plates
    leather(c, poly([(-36, 4), (-42, -60), (-34, -112), (28, -114), (44, -66), (34, 4)], smooth=True), BLUE)
    for i in range(6):
        yy = -98 + i * 16; cut(c, poly([(-33 + abs(i - 2), yy), (34 - abs(i - 2), yy + 2)], False), 2.2)
        for k in range(6): cut(c, poly([(-27 + k * 11, yy + 5), (-27 + k * 11, yy + 10)], False), 1.6)
    for k in range(4):
        c.save(); c.translate(-30 + k * 20, 0); c.rotate(14 - k * 10 + 3 * step); leather(c, poly([(-13, -4), (-17, 52), (17, 52), (13, -4)]), BLUE2, 4)
        for yy in (10, 22, 34, 45): cut(c, poly([(-12, yy), (12, yy)], False), 2)
        c.restore()
    c.drawRect(skia.Rect.MakeLTRB(-38, -8, 38, 4), paint((150, 28, 26)))
    # head
    c.save(); c.translate(2, -112); c.rotate(head)
    leather(c, poly([(-14, 6), (-20, -26), (-8, -50), (20, -48), (24, -30), (34, -22), (24, -16), (26, -4), (14, 8)]), IVORY, 3)
    c.drawPath(poly([(8, -30), (20, -31)], False), paint(INK, 255, 3)); c.drawPath(poly([(20, -10), (27, -9)], False), paint(INK, 255, 3)); c.drawPath(poly([(14, -18), (27, -17)], False), paint(INK, 255, 3))
    leather(c, poly([(-30, 14), (-40, -6), (-28, -40), (-20, -44), (-12, -20), (-14, 8)], smooth=True), BLUE2, 4)          # the neck guard
    for k in range(3): cut(c, poly([(-34 + k * 3, 4 - k * 14), (-15, 6 - k * 13)], False), 2)
    leather(c, poly([(-32, -34), (-26, -72), (0, -84), (24, -70), (32, -38)], smooth=False), BLUE, 4)
    for k in range(4): cut(c, poly([(-20 + k * 13, -42), (-12 + k * 8, -76)], False), 2)
    leather(c, poly([(-38, -34), (40, -42), (48, -32), (-38, -26)]), BLUE2, 3)
    g = skia.Path(); g.moveTo(26, -46); g.quadTo(58, -76, 40, -132); g.quadTo(40, -84, 16, -58); g.close(); leather(c, g, (232, 170, 52), 3)
    g = skia.Path(); g.moveTo(18, -52); g.quadTo(28, -88, 4, -128); g.quadTo(14, -84, 6, -60); g.close(); leather(c, g, (232, 170, 52), 3)
    c.restore(); arm_(6, BLUE); c.restore()
def _arm(c, dx, arm, fore, sword, col, glow, front):
    c.save(); c.translate(dx - 6, -98); c.rotate(arm); limb(c, 60, 17, 13, col)
    c.save(); c.translate(0, 56); c.rotate(fore); limb(c, 54, 13, 10, IVORY if front else BLUE2)
    if front:
        for yy in (14, 26, 38): cut(c, poly([(-8, yy), (8, yy)], False), 2, INK)
        c.translate(0, 56); c.rotate(sword); katana(c, glow); c.drawCircle(0, 0, 11, paint(IVORY)); c.drawCircle(0, 0, 11, paint(INK, 255, 3)); c.drawCircle(1, 17, 10, paint(IVORY)); c.drawCircle(1, 17, 10, paint(INK, 255, 3))
    c.restore()
    if front:                                                                    # the big shoulder plate
        leather(c, poly([(-22, -12), (-27, 44), (21, 48), (22, -12)]), BLUE2, 4)
        for yy in (2, 13, 24, 35): cut(c, poly([(-19, yy), (17, yy + 1)], False), 2)
    c.restore()


# ---------- the demon's head, in profile, looking left; the origin is the middle of the skull, about 200 px high
def demon_head(c, t, jaw, eye, wild, trail=(0, 0), hair=1., glow=0):
    tx, ty = trail
    for i in range(46):                                                          # the hair: roots along the back of the skull
        u = i / 45; a = math.radians(-118 + 205 * u); x0, y0 = 14 + 74 * math.cos(a), -6 + 82 * math.sin(a)
        Lh = (130 + 70 * math.sin(i * 2.4) + 40 * math.sin(i * 5.1)) * hair; pts = []
        dx, dy = math.cos(a) * .9 + tx * .02, math.sin(a) * .7 + .55 * (1 - wild) + ty * .02
        d = math.hypot(dx, dy); dx, dy = dx / d, dy / d
        for k in range(12):
            s = k / 11; amp = (4 + 26 * wild) * s ** 1.3 * hair ** .5; w = math.sin(s * 5.5 - t * (2.2 + 3.2 * wild) + i * .9) * amp
            pts.append((x0 + dx * Lh * s - dy * w + tx * s * s * .5, y0 + dy * Lh * s + dx * w + (1 - wild) * 40 * s * s - ty * s * s * .5))
        strand(c, pts, 17, (22, 9, 20) if i % 3 else (44, 14, 40))
    if glow > 0: c.drawCircle(-10, 0, 105, paint((255, 60, 20), 110 * glow, 0, 34))
    c.drawOval(skia.Rect.MakeLTRB(-66, -92, 100, 84), paint((22, 9, 20)))                 # the hair's mass behind the face
    a = math.radians(-jaw); f = lambda X, Y: (26 + X * math.cos(a) - Y * math.sin(a), 34 + X * math.sin(a) + Y * math.cos(a))
    c.drawPath(poly([(34, 24), (-72, 44), f(-84, 24), f(-20, 30), f(16, 10)]), paint((60, 4, 14)))      # the throat
    # lower jaw
    c.save(); c.translate(26, 34); c.rotate(-jaw)
    leather(c, poly([(20, -22), (12, 20), (-22, 52), (-62, 58), (-84, 44), (-90, 26), (-78, 14), (-44, 14), (-10, -4)], smooth=False), RED, 5)
    for x in (-34, -46, -58): leather(c, poly([(x - 5, 17), (x, 4), (x + 5, 17)]), IVORY, 2)
    leather(c, poly([(-82, 24), (-74, -22), (-64, 20)]), (255, 238, 200), 3)
    for i in range(7): strand(c, [(-20 - i * 10, 44), (-24 - i * 10 + 3 * math.sin(t * 3 + i), 62), (-22 - i * 11 + 6 * math.sin(t * 3 + i), 84 + 6 * (i % 3))], 8)
    c.restore()
    # skull and face
    leather(c, poly([(40, 44), (62, 4), (56, -44), (20, -80), (-28, -82), (-62, -62), (-68, -40), (-86, -36), (-80, -20), (-72, -12), (-88, 6), (-98, 20), (-88, 32), (-70, 30), (-68, 36), (-82, 44), (-74, 52), (-30, 46), (6, 30)]), RED, 5)
    for x in (-24, -36, -48): leather(c, poly([(x - 5, 42), (x, 56), (x + 5, 42)]), IVORY, 2)
    leather(c, poly([(-70, 40), (-64, 82), (-52, 42)]), (255, 238, 200), 3)
    leather(c, poly([(-6, 34), (-16, 74), (10, 30)]), (255, 238, 200), 3)
    # brow, nostril, cheek
    c.drawPath(poly([(-78, -30), (-52, -46), (-18, -50), (4, -38), (-16, -40), (-48, -32), (-70, -18)]), paint(INK))
    cut(c, poly([(-16, 8), (-30, 22), (-52, 24)], False), 2.6); cut(c, poly([(-4, 0), (-8, 18), (-22, 34)], False), 2.4); cut(c, poly([(10, -26), (26, -12), (24, 12)], False), 2.4); cut(c, poly([(-88, 20), (-80, 13), (-72, 20)], False), 3); leather(c, poly([(34, -20), (52, -40), (60, -16), (50, 10), (36, 6)], smooth=True), (150, 20, 18), 4)
    cut(c, poly([(-40, -58), (-18, -62), (6, -58)], False), 2.2)
    if eye > .03:
        e = 15 * eye; p = skia.Path(); p.moveTo(-64, -16); p.quadTo(-44, -16 - e * 1.5, -20, -20); p.quadTo(-40, -16 + e, -64, -16); p.close()
        c.drawPath(p, paint((255, 190, 60), 190, 0, 13)); c.drawPath(p, paint((255, 240, 170))); c.drawCircle(-47, -20, 6.2 * eye, paint((200, 60, 10))); c.drawCircle(-47, -20, 3.4 * eye, paint(INK))
    else: c.drawPath(poly([(-64, -16), (-42, -9), (-20, -18)], False, True), paint(INK, 255, 4))
    # horns
    for x, y, r, k in ((-34, -70, -14, 1), (8, -76, 10, .9)):
        c.save(); c.translate(x, y); c.rotate(r); c.scale(k, k); g = skia.Path(); g.moveTo(-15, 6); g.quadTo(-20, -44, 6, -92); g.quadTo(12, -40, 17, 4); g.close(); leather(c, g, (255, 232, 188), 4)
        for yy in (-10, -26, -42, -57): cut(c, poly([(-13 + (-yy) * .12, yy), (12 - (-yy) * .05, yy - 3)], False), 2, INK)
        c.restore()


def rocks(seed, base, amp, top):
    r = np.random.default_rng(seed); xs = np.linspace(-20, W + 20, 34); p = [(-20, -20 if top else H + 20)]
    for i, x in enumerate(xs):
        e = abs(x - W / 2) / (W / 2); d = base + amp * e ** 2.2 + r.uniform(-1, 1) * 22 + (r.random() < .3) * r.uniform(20, 60) * (.4 + e); p.append((float(x), float(d if top else H - d)))
    return poly(p + [(W + 20, -20 if top else H + 20)])
R1, R2, R3, F1, F2 = rocks(1, 40, 150, True), rocks(5, 8, 96, True), None, rocks(8, 92, 14, False), rocks(11, 10, 74, False)
_r = np.random.default_rng(3); GR = (_r.standard_normal((H // 2, W // 2)) * 3.2).repeat(2, 0).repeat(2, 1)
FIB = [(float(_r.uniform(0, W)), float(_r.uniform(0, H)), float(_r.uniform(-1, 1)), float(_r.uniform(20, 70))) for _ in range(110)]


def frame(t):
    sf = skia.Surface(W, H); c = sf.getCanvas()
    hit = TRANCHA + .06; flash = 1 if hit <= t < hit + .13 else 0; fl = 1 + .035 * noise(t * 3) + .5 * math.exp(-max(0, t - hit) * 5) * (t > hit)
    rage = ss(t, DEMON, TUER); dim = 1 - .45 * ss(t, 5.2, 6.6) + .5 * rage
    lx, ly = 690 + 8 * noise(t, 2), 330 + 6 * noise(t, 5)
    mix = lambda a, b: C4(*[int(cl(lerp(p, q, rage) * fl * dim ** (.75, 1.25, 1.9)[j], 0, 255)) for j, (p, q) in enumerate(zip(a, b))])
    bg = P(); bg.setShader(skia.GradientShader.MakeRadial((lx, ly), 760, [mix((255, 226, 150), (255, 170, 96)), mix((244, 150, 60), (230, 60, 26)), mix((150, 48, 30), (112, 10, 16)), mix((36, 12, 24), (22, 2, 8))], [0, .3, .66, 1])); c.drawPaint(bg)
    for x, y, a, L in FIB: c.drawPath(poly([(x, y), (x + L * .5, y + a * 9), (x + L, y + a * 14)], False, True), paint((255, 240, 200), 16, 1.4))
    if flash: c.clear(C4(250, 244, 232))
    dark = lambda a, b=0: paint(INK, a, 0, b)
    if not flash:
        c.drawPath(R1, paint((70, 18, 26), 150, 0, 9)); c.drawPath(R2, dark(235, 3))
        for i in range(3):                                                       # smoke of the lamps
            p = [(560 + i * 170 + 26 * math.sin(s * .5 + t * .7 + i * 2) * s / 6, 600 - s * 40) for s in range(13)]; c.drawPath(poly(p, False, True), paint((255, 226, 170), 20 * dim, 22, 14))
    c.drawPath(F1, dark(255, 1.2))
    # his four men, further from the paper: soft
    fear = ss(t, 9.6, 11.2); jump = ss(t, MORDRE, MORDRE + .5)
    for i in range(4):
        x = 78 + i * 62 - 34 * fear - 70 * jump + 2 * math.sin(t * 1.3 + i); y = 600 + (i % 2) * 8; k = .62 + .03 * (i % 2)
        c.save(); c.translate(x, y); c.scale(k, k); c.rotate(-13 * fear + 2 * noise(t * 2, i)); q = dark(210, 2.4)
        c.drawPath(poly([(-40, 0), (-30, -110), (-26, -190), (26, -190), (30, -110), (40, 0), (14, 0), (0, -90), (-14, 0)]), q); c.drawPath(poly([(-34, -196), (-28, -232), (0, -250), (28, -232), (36, -196), (20, -180), (-20, -180)]), q)
        a = math.radians(-60 - 50 * fear); c.drawPath(poly([(10, -170), (10 + 80 * math.cos(a), -150 + 80 * math.sin(a) + 40 * (1 - fear))], False), paint(INK, 210, 15, 2)); hx, hy = 10 + 80 * math.cos(a), -150 + 80 * math.sin(a) + 40 * (1 - fear)
        c.drawPath(poly([(hx, hy), (hx + 26, hy - 170)], False), paint(INK, 210, 5, 1.5)); c.restore()
    # ---- the demon's body: a mountain of robe that breathes, then sinks
    br = math.sin(t * 1.9) * (1 - ss(t, hit, hit + .3)); sink = ss(t, hit + .2, 6.4)
    c.save(); c.translate(1010, 640); c.scale(1 + .012 * br + .14 * sink, 1 + .028 * br - .52 * sink)
    leather(c, poly([(-250, 10), (-214, -70), (-150, -150), (-120, -236), (-40, -262), (60, -246), (150, -170), (214, -70), (262, 10)], smooth=True), (66, 26, 74), 7)
    for i, q in enumerate(([(-90, -236), (-60, -130), (-110, -10)], [(-20, -250), (10, -120), (-20, 0)], [(70, -236), (90, -120), (60, 0)], [(140, -170), (160, -90), (140, 0)], [(-160, -130), (-150, -60), (-186, 0)])): cut(c, poly(q, False, True), 3, (236, 130, 60), 190)
    for i in range(7): c.drawCircle(-120 + i * 46, -90 - 40 * math.sin(i * 1.9), 11, paint((230, 150, 60), 170, 2.6))
    leather(c, poly([(-196, -44), (-250, -30), (-292, -4), (-286, 10), (-190, 8), (-150, -20)], smooth=True), RED, 5)                       # his open hand
    for i in range(4): c.drawPath(poly([(-286 + i * 9, -4 + i * 1), (-310 + i * 12, 8)], False), paint((255, 236, 200), 255, 5))
    c.restore()
    c.save(); c.translate(700, 628); c.rotate(68); leather(c, poly([(-22, -16), (-26, 14), (0, 26), (26, 14), (22, -16)], smooth=True), (120, 60, 30), 4); c.restore()                # the empty cup
    # ---- the head
    bx, by = 878, 372 - 5 * br
    if t < hit: x, y, r, k = bx, by, -16 + 1.5 * br, 1.06
    else:
        u = t - hit; T = 1.05
        if u < T: q = u / T; x, y, r, k = lerp(bx, 792, q), by - 900 * q * (1 - q) * .95 + (560 - 372) * q * q, -16 - 344 * q, 1.06
        else: b = math.exp(-(u - T) * 6) * abs(math.cos((u - T) * 11)); x, y, r, k = 792, 560 - 46 * b, -4 * math.exp(-(u - T) * 5), 1.06
        g = ss(t, PUISSANT - .3, TUER + .2); x, y, k = lerp(x, 830, g), lerp(y, 388, g), lerp(k, 1.72, g)                    # nearer the lamp: its shadow grows
        fly = ss(t, SATETE, BOUGER); x += 90 * fly + 16 * math.sin(t * 2.6) * fly; y += -48 * fly + 18 * math.sin(t * 3.7) * fly
        z = inn(t, MORDRE - .15, 13.1); x, y, k = lerp(x, 560, z), lerp(y, 372, z), lerp(k, 2.0, z); z2 = inn(t, 13.55, 14.22); x, y, k = lerp(x, 1010, z2), lerp(y, 40, z2), lerp(k, 8.5, z2); r += 10 * fly * math.sin(t * 2.1) * (1 - z)
    jaw = 5 + 3 * br
    if t > hit: jaw = 14 * math.exp(-(t - hit)) + 30 * ss(t, 9.4, TUER) * (1 - ss(t, 10.3, 10.7))
    if t > SATETE:
        for a, b, o in ((11.0, 11.55, 34), (11.62, 11.95, 38), (12.1, 13.0, 50)): jaw = max(jaw, o * ss(t, a, b - .12) * (1 - inn(t, b - .1, b)) if b < 13 else o * ss(t, a, b))
        jaw = lerp(jaw, 62, ss(t, 13.3, 14.0)) * (1 - inn(t, 14.08, 14.24))
    eye = back(t, DEMON + .02, DEMON + .3) if t > DEMON else 0
    wild = ss(t, DEMON + .3, TUER); fast = inn(t, MORDRE - .1, 12.95) * (1 - ss(t, 13.2, 13.6))
    # ---- Raikô: walks in, raises the sword, strikes, then steps back and parries
    walk = ss(t, .1, 2.9); st = math.sin(t * 7.2) * (1 - ss(t, 2.5, 2.9)) * .9; rx = lerp(190, 560, walk); up = ss(t, LEVA - .1, SABRE + .28); cutk = out(t, TRANCHA - .03, TRANCHA + .15); rest = ss(t, 5.4, 6.6); guard = ss(t, 8.4, 9.6)
    low, high, dn, gd = (-24, -46, 128, 3), (-160, -22, 140, -9), (-62, -18, 212, 13), (-104, -40, 162, -8)
    q = [lerp(a, b, up) for a, b in zip(low, high)]; q = [lerp(a, b, cutk) for a, b in zip(q, dn)]; q = [lerp(a, b, rest) for a, b in zip(q, low)]; q = [lerp(a, b, guard) for a, b in zip(q, gd)]
    rx += 34 * cutk - 90 * rest - 90 * guard - 60 * ss(t, MORDRE, 13.0); sword_glow = max(up * (1 - ss(t, 5, 6)), .7 * guard)
    def hero(): raiko(c, rx, 500 + 3 * abs(st) + 8 * cutk * (1 - rest) + 12 * guard, q[3], q[0], q[1], q[2], 0 - 10 * guard, st + .6 * cutk * (1 - rest) + .5 * guard, sword_glow)
    def head():
        c.save(); c.translate(x, y); c.rotate(r); c.scale(k, k); demon_head(c, t, jaw, eye, wild, (110 * fast, -20 * fast) if t > MORDRE - .2 else ((60, -40) if hit < t < hit + 1 else (0, 0)), 1 + .5 * wild, .8 * rage); c.restore()
    if t < 12.6: hero(); head()
    else: hero(); head()
    # the blow: a crescent of light, one white image, then embers
    if TRANCHA - .02 < t < hit + .42:
        a = 1 - ss(t, hit + .05, hit + .42); g = skia.Path(); g.moveTo(560, 96); g.quadTo(1010, 150, 806, 560); g.quadTo(900, 190, 560, 96); g.close()
        c.drawPath(g, paint((255, 90, 40) if flash else (255, 236, 180), 255 * a, 0, 14)); c.drawPath(g, paint((214, 20, 16) if flash else (255, 255, 246), 255 * a))
    if t > hit:
        rr = np.random.default_rng(9)
        for i in range(90):
            u = t - hit - rr.random() * .12; an = rr.uniform(-2.6, .5); v = rr.uniform(120, 620); s = rr.uniform(1.5, 5); L = rr.uniform(.7, 2.4)
            if 0 < u < L: X, Y = 850 + math.cos(an) * v * (1 - math.exp(-u * 2.2)) / 2.2 + 12 * math.sin(u * 5 + i), 400 + math.sin(an) * v * (1 - math.exp(-u * 2.2)) / 2.2 + 70 * u * u; c.drawCircle(X, Y, s, paint((255, 120, 40) if i % 3 else (255, 220, 130), 255 * (1 - u / L)))
    c.drawPath(F2, dark(255, 5))
    v = P(); v.setShader(skia.GradientShader.MakeRadial((W / 2, H / 2), 800, [C4(0, 0, 0, 0), C4(0, 0, 0, 0), C4(8, 2, 8, 0 if flash else 190)], [0, .55, 1])); c.drawPaint(v)
    a = sf.toarray(colorType=skia.kRGB_888x_ColorType)[..., :3].astype(np.float32) + (0 if flash else 1) * GR[..., None]
    a *= ss(t, 0, .5) * (t < 14.27)
    return a.clip(0, 255).astype(np.uint8)


if __name__ == '__main__': main(frame, 'shadow')
