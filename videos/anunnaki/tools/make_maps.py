"""Pen-drawn maps for the board, as black line drawings on white (assets/Mxx.png), so they go
through the same pen as the ChatGPT drawings. Natural Earth 1:110m (public domain, bundled).

    python tools/make_maps.py
"""
import json, math, os
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.dirname(HERE)
SK = os.path.join(PROJ, '..', '..', '.claude', 'skills', 'paper-explainer-video')
GEO = json.load(open(os.path.join(SK, 'assets', 'geo', 'countries_110m.json')))
FONT = os.path.join(SK, 'assets', 'fonts', 'Fraunces500i.ttf')


def country(iso):
    return next(c for c in GEO if c['iso'] == iso)


def us_map(path, pin=(-123.6, 47.8), label='Parc national Olympic'):
    Wd, Hd, pad = 1500, 900, 70
    lat0 = math.radians(39)
    rings = []
    for poly in country('USA')['polys']:
        for ring in poly:
            if all(-128 < x < -65 and 24 < y < 50 for x, y in ring):
                rings.append(ring)
    xs = [x * math.cos(lat0) for r in rings for x, _ in r]
    ys = [y for r in rings for _, y in r]
    k = min((Wd - 2 * pad) / (max(xs) - min(xs)), (Hd - 2 * pad - 120) / (max(ys) - min(ys)))
    ox, oy = min(xs), max(ys)

    def P(lon, lat):
        return (pad + (lon * math.cos(lat0) - ox) * k, pad + 120 + (oy - lat) * k)
    im = Image.new('RGB', (Wd, Hd), 'white')
    d = ImageDraw.Draw(im)
    for r in rings:
        d.line([P(x, y) for x, y in r] + [P(*r[0])], fill='black', width=6, joint='curve')
    px, py = P(*pin)
    # a hand-drawn pin: a ring with a dot, on a short stem
    d.ellipse((px - 22, py - 70, px + 22, py - 26), outline='black', width=6)
    d.ellipse((px - 6, py - 54, px + 6, py - 42), fill='black')
    d.line((px, py - 26, px, py), fill='black', width=6)
    # the label is not drawn here: the pen writes it on the board, left to right (board.write)
    im.save(path)
    json.dump({'pin': [px / Wd, py / Hd]}, open(path[:-4] + '.json', 'w'))
    print(path)


def curves(path, Wd=1300, Hd=820):
    """C01: two hand-drawn trends crossing (illustrative, no numbers: the narration gives none):
    production rising, price falling, around the turn of the 20th century."""
    import numpy as np
    r = np.random.default_rng(1900)
    im = Image.new('RGB', (Wd, Hd), 'white')
    d = ImageDraw.Draw(im)
    x0, y0, x1, y1 = 110, 60, Wd - 60, Hd - 90
    d.line([(x0, y0), (x0, y1), (x1, y1)], fill='black', width=7)          # the two axes
    d.polygon([(x0 - 14, y0 + 22), (x0, y0 - 6), (x0 + 14, y0 + 22)], fill='black')
    d.polygon([(x1 - 22, y1 - 14), (x1 + 6, y1), (x1 - 22, y1 + 14)], fill='black')
    xs = np.linspace(x0 + 30, x1 - 40, 120)
    u = (xs - xs[0]) / (xs[-1] - xs[0])
    up = y1 - 40 - (y1 - y0 - 120) * (0.08 + 0.92 / (1 + np.exp(-(u - 0.55) * 11)))
    down = y0 + 70 + (y1 - y0 - 160) * (0.05 + 0.95 / (1 + np.exp(-(u - 0.5) * 10)))
    for ys, wd in ((up, 9), (down, 9)):
        ys = ys + r.normal(0, 1.4, len(ys))
        d.line(list(zip(xs, ys)), fill='black', width=wd, joint='curve')
    im.save(path)
    json.dump({'up_end': [float(xs[-1]) / Wd, float(up[-1]) / Hd], 'down_end': [float(xs[-1]) / Wd, float(down[-1]) / Hd]},
              open(path[:-4] + '.json', 'w'))
    print(path)


def country_map(path, iso, pin, Wd=1300, Hd=900, pad=60, min_ring=8, extra=(), lon_min=-999):
    """One country's outline (its larger rings only) with a pen pin; the pin's place is saved
    beside the image so the pen can write the label there."""
    rings = [r for poly in country(iso)['polys'] for r in poly if len(r) >= min_ring and min(x for x, _ in r) > lon_min]
    lat0 = math.radians(sum(y for r in rings for _, y in r) / sum(len(r) for r in rings))
    xs = [x * math.cos(lat0) for r in rings for x, _ in r]
    ys = [y for r in rings for _, y in r]
    k = min((Wd - 2 * pad) / (max(xs) - min(xs)), (Hd - 2 * pad) / (max(ys) - min(ys)))
    ox, oy = min(xs), max(ys)
    w_, h_ = (max(xs) - min(xs)) * k, (max(ys) - min(ys)) * k
    sx, sy = (Wd - w_) / 2, (Hd - h_) / 2

    def P(lon, lat):
        return (sx + (lon * math.cos(lat0) - ox) * k, sy + (oy - lat) * k)
    im = Image.new('RGB', (Wd, Hd), 'white')
    d = ImageDraw.Draw(im)
    for r in rings:
        d.line([P(x, y) for x, y in r] + [P(*r[0])], fill='black', width=6, joint='curve')
    if pin:
        px, py = P(*pin)
        d.ellipse((px - 22, py - 70, px + 22, py - 26), outline='black', width=6)
        d.ellipse((px - 6, py - 54, px + 6, py - 42), fill='black')
        d.line((px, py - 26, px, py), fill='black', width=6)
    else:                                       # no pin: the narration names only the country
        px, py = Wd / 2, Hd / 2
    im.save(path)
    json.dump({'pin': [px / Wd, py / Hd], 'extra': [[P(*e)[0] / Wd, P(*e)[1] / Hd] for e in extra]},
              open(path[:-4] + '.json', 'w'))
    print(path)


def region_map(path, continent, box, pins, Wd=1400, Hd=1000, pad=40, waves=(), frame=False):
    """The coastline of a continent inside a lon/lat box (no inner borders: the countries are
    filled together and only the outer edge is kept), with pen pins at `pins`."""
    import numpy as np
    from scipy import ndimage
    lon0, lon1, lat0_, lat1 = box
    latm = math.radians((lat0_ + lat1) / 2)
    k = min((Wd - 2 * pad) / ((lon1 - lon0) * math.cos(latm)), (Hd - 2 * pad) / (lat1 - lat0_))

    def P(lon, lat):
        return (pad + (lon - lon0) * math.cos(latm) * k, pad + (lat1 - lat) * k)
    m = Image.new('L', (Wd, Hd), 0)
    dm = ImageDraw.Draw(m)
    for c in GEO:
        if continent and c['continent'] not in (continent if isinstance(continent, tuple) else (continent,)):
            continue
        for poly in c['polys']:
            for j, ring in enumerate(poly):
                dm.polygon([P(x, y) for x, y in ring], fill=0 if j else 255)
    a = np.asarray(m) > 0
    edge = a ^ ndimage.binary_erosion(a, iterations=3)
    if not frame:
        edge[:pad // 2 + 4, :] = edge[-pad // 2 - 4:, :] = False      # the box's own edge is not a coast
        edge[:, :pad // 2 + 4] = edge[:, -pad // 2 - 4:] = False
    else:
        edge[:pad // 2 + 3, :] = edge[-pad // 2 - 3:, :] = False
        edge[:, :pad // 2 + 3] = edge[:, -pad // 2 - 3:] = False
    im = Image.fromarray(np.where(edge, 0, 255).astype(np.uint8)).convert('RGB')
    d = ImageDraw.Draw(im)
    out = []
    for p in pins:
        lon, lat = p[0], p[1]
        px, py = P(lon, lat)
        out.append([px / Wd, py / Hd])
        if len(p) > 2 and not p[2]:                               # a route end with no pin
            continue
        d.ellipse((px - 22, py - 70, px + 22, py - 26), outline='black', width=6)
        d.ellipse((px - 6, py - 54, px + 6, py - 42), fill='black')
        d.line((px, py - 26, px, py), fill='black', width=6)
    if frame:                                                 # an inset frame closes the cut-off land
        im_a = np.asarray(im.convert('L')) < 128
        d.rectangle((pad // 2, pad // 2, Wd - pad // 2, Hd - pad // 2), outline='black', width=6)
    if waves:
        for wx, wy in waves:
            px, py = P(wx, wy)
            for k in range(3):
                d.arc((px - 40 + k * 30, py - 12, px - 10 + k * 30, py + 12), 200, 340, fill='black', width=4)
    im.save(path)
    json.dump({'pin': out[0], 'pins': out}, open(path[:-4] + '.json', 'w'))
    print(path)


def dashed_sword(path, Wd=1500, Hd=520):
    """C01: the sword that does not exist yet (« Il manquait une arme qui réunisse les deux »):
    a straight sword's outline in dashes, empty, drawn by the pen."""
    import numpy as np
    im = Image.new('RGB', (Wd, Hd), 'white')
    d = ImageDraw.Draw(im)
    cy = Hd / 2
    # outline: pommel, grip, guard, long straight blade, point (left to right)
    pts = [(70, cy - 34), (120, cy - 46), (150, cy - 22), (330, cy - 22), (330, cy - 80), (370, cy - 80),
           (370, cy - 34), (1300, cy - 30), (1440, cy), (1300, cy + 30), (370, cy + 34), (370, cy + 80),
           (330, cy + 80), (330, cy + 22), (150, cy + 22), (120, cy + 46), (70, cy + 34), (55, cy)]
    pts.append(pts[0])
    on, gap = 26, 18
    for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
        L = math.hypot(x1 - x0, y1 - y0)
        k = 0.0
        while k < L:
            e = min(L, k + on)
            d.line([(x0 + (x1 - x0) * k / L, y0 + (y1 - y0) * k / L), (x0 + (x1 - x0) * e / L, y0 + (y1 - y0) * e / L)],
                   fill='black', width=7)
            k += on + gap
    im.save(path)
    print(path)


# Tigris and Euphrates, hand-traced from atlas positions (lon, lat), source to the Shatt al-Arab
EUPHRATES = [(38.6, 38.6), (38.3, 37.6), (38.0, 36.9), (38.2, 36.3), (38.6, 35.95), (39.0, 35.95), (40.1, 35.3),
             (40.9, 34.45), (41.6, 34.4), (42.4, 34.1), (43.3, 33.4), (44.1, 32.9), (44.4, 32.4), (45.0, 31.8),
             (45.3, 31.3), (46.3, 31.0), (47.0, 30.95), (47.4, 31.0)]
TIGRIS = [(39.9, 38.4), (40.2, 37.9), (41.2, 37.6), (42.2, 37.3), (42.7, 36.8), (43.1, 36.3), (43.3, 35.5),
          (43.7, 34.6), (43.9, 34.2), (44.4, 33.3), (45.0, 32.9), (45.8, 32.5), (46.5, 32.2), (47.1, 31.8), (47.4, 31.0)]
SHATT = [(47.4, 31.0), (47.8, 30.5), (48.2, 30.2), (48.6, 29.95)]
CITIES = [(46.10, 30.82), (45.64, 31.32)]          # Eridu, Uruk


def mesopotamia(path, Wd=1300, Hd=1100, pad=40, box=(38.2, 52.2, 26.2, 37.4)):
    """M01: the coasts (the Gulf, the eastern Mediterranean edge), the two rivers in bold, the
    present-day border of Iraq dashed, and two small dots for Eridu and Uruk (the pen writes their
    names on the board). An atlas inset frame closes the land cut by the box."""
    import numpy as np
    from scipy import ndimage
    lon0, lon1, lat0_, lat1 = box
    latm = math.radians((lat0_ + lat1) / 2)
    k = min((Wd - 2 * pad) / ((lon1 - lon0) * math.cos(latm)), (Hd - 2 * pad) / (lat1 - lat0_))

    def P(lon, lat):
        return (pad + (lon - lon0) * math.cos(latm) * k, pad + (lat1 - lat) * k)
    m = Image.new('L', (Wd, Hd), 0)
    dm = ImageDraw.Draw(m)
    for c in GEO:
        for poly in c['polys']:
            for j, ring in enumerate(poly):
                dm.polygon([P(x, y) for x, y in ring], fill=0 if j else 255)
    a = np.asarray(m) > 0
    edge = a ^ ndimage.binary_erosion(a, iterations=3)
    edge[:pad // 2 + 3, :] = edge[-pad // 2 - 3:, :] = False
    edge[:, :pad // 2 + 3] = edge[:, -pad // 2 - 3:] = False
    cx, cy = P(47.5, 35.5)                      # the Caspian's southern shore is not part of the story
    edge[:int(cy), int(cx):] = False
    im = Image.fromarray(np.where(edge, 0, 255).astype(np.uint8)).convert('RGB')
    d = ImageDraw.Draw(im)
    # the rivers, smoothed (Catmull-Rom through the traced points)
    def smooth(pts, n=12):
        p = [pts[0]] + pts + [pts[-1]]; out = []
        for i in range(1, len(p) - 2):
            for t in np.linspace(0, 1, n, endpoint=False):
                out.append(tuple(0.5 * ((2 * p[i][j]) + (-p[i - 1][j] + p[i + 1][j]) * t
                                        + (2 * p[i - 1][j] - 5 * p[i][j] + 4 * p[i + 1][j] - p[i + 2][j]) * t * t
                                        + (-p[i - 1][j] + 3 * p[i][j] - 3 * p[i + 1][j] + p[i + 2][j]) * t ** 3) for j in (0, 1)))
        return out + [p[-2]]
    rv = Image.new('L', (Wd, Hd), 0)
    dr = ImageDraw.Draw(rv)
    for r in (EUPHRATES, TIGRIS, SHATT):
        dr.line(smooth([P(*q) for q in r]), fill=255, width=9, joint='curve')
    inside = Image.new('L', (Wd, Hd), 0)
    ImageDraw.Draw(inside).rectangle((pad // 2 + 3, pad // 2 + 3, Wd - pad // 2 - 3, Hd - pad // 2 - 3), fill=255)
    from PIL import ImageChops
    im.paste((0, 0, 0), mask=ImageChops.multiply(rv, inside))
    pins = []
    for lon, lat in CITIES:
        px, py = P(lon, lat)
        d.ellipse((px - 13, py - 13, px + 13, py + 13), fill='black')
        pins.append([px / Wd, py / Hd])
    d.rectangle((pad // 2, pad // 2, Wd - pad // 2, Hd - pad // 2), outline='black', width=6)
    im.save(path)
    json.dump({'pin': pins[0], 'pins': pins}, open(path[:-4] + '.json', 'w'))
    print(path)


def anatolia(path, Wd=1400, Hd=1050, pad=40, box=(27.0, 51.5, 26.6, 42.6)):
    """M02: « son culte a ensuite gagné d'autres peuples, comme les Hourrites et les Hittites »:
    the coasts from the Aegean to the Gulf, the two rivers, a dashed route north from Eridu up the
    Euphrates to the Hurrian lands (Urkesh) and on to the Hittites (Hattusa), dots at both."""
    import numpy as np
    from scipy import ndimage
    lon0, lon1, lat0_, lat1 = box
    latm = math.radians((lat0_ + lat1) / 2)
    k = min((Wd - 2 * pad) / ((lon1 - lon0) * math.cos(latm)), (Hd - 2 * pad) / (lat1 - lat0_))

    def P(lon, lat):
        return (pad + (lon - lon0) * math.cos(latm) * k, pad + (lat1 - lat) * k)
    m = Image.new('L', (Wd, Hd), 0)
    dm = ImageDraw.Draw(m)
    for c in GEO:
        for poly in c['polys']:
            for j, ring in enumerate(poly):
                dm.polygon([P(x, y) for x, y in ring], fill=0 if j else 255)
    a = np.asarray(m) > 0
    edge = a ^ ndimage.binary_erosion(a, iterations=3)
    edge[:pad // 2 + 3, :] = edge[-pad // 2 - 3:, :] = False
    edge[:, :pad // 2 + 3] = edge[:, -pad // 2 - 3:] = False
    cx, cy = P(47.5, 35.5)                      # no Caspian
    edge[:int(cy), int(cx):] = False
    im = Image.fromarray(np.where(edge, 0, 255).astype(np.uint8)).convert('RGB')
    d = ImageDraw.Draw(im)
    for r in (EUPHRATES, TIGRIS, SHATT):
        d.line([P(*q) for q in r], fill='black', width=7, joint='curve')
    route = [(45.85, 31.15), (45.0, 32.2), (43.9, 33.9), (42.6, 35.4), (41.35, 36.55),
             (40.2, 37.3), (38.2, 38.3), (36.2, 39.2), (35.05, 39.8)]
    pts = [P(*q) for q in route]
    on, gap = 24, 18
    for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
        L = math.hypot(x1 - x0, y1 - y0); s = 0.0
        while s < L:
            e = min(L, s + on)
            d.line([(x0 + (x1 - x0) * s / L, y0 + (y1 - y0) * s / L), (x0 + (x1 - x0) * e / L, y0 + (y1 - y0) * e / L)],
                   fill='black', width=8)
            s += on + gap
    x1, y1 = pts[-1]; x0, y0 = pts[-2]; L = math.hypot(x1 - x0, y1 - y0); ux, uy = (x1 - x0) / L, (y1 - y0) / L
    d.polygon([(x1 + ux * 10, y1 + uy * 10), (x1 - ux * 34 - uy * 18, y1 - uy * 34 + ux * 18),
               (x1 - ux * 34 + uy * 18, y1 - uy * 34 - ux * 18)], fill='black')
    dots = [(46.10, 30.82), (41.0, 36.9), (34.62, 40.02)]   # Eridu, Urkesh (Hurrians), Hattusa (Hittites)
    out = []
    for q in dots:
        px, py = P(*q)
        d.ellipse((px - 14, py - 14, px + 14, py + 14), fill='black')
        out.append([px / Wd, py / Hd])
    d.rectangle((pad // 2, pad // 2, Wd - pad // 2, Hd - pad // 2), outline='black', width=6)
    im.save(path)
    json.dump({'pin': out[0], 'pins': out}, open(path[:-4] + '.json', 'w'))
    print(path)


if __name__ == '__main__':
    A = lambda c: os.path.join(PROJ, 'assets', c + '.png')
    # M01: « dans le sud de la Mésopotamie, dans l'actuel Irak »; dots: Eridu, Uruk
    mesopotamia(A('M01'))
    anatolia(A('M02'))
