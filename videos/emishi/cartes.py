"""Maps in the film's engraving: real coastlines (Natural Earth 1:10m, public domain), lines along the shore, small hatched mountains; the colours are laid by the act."""
import json, math, numpy as np, cv2
from gravure import *
COAST = json.load(open(HERE + '/assets/geo/japan_coast.json'))
# the main ranges, as ridge lines (lon, lat): where the mountains really are, not every summit
RIDGES = [[(140.9, 40.9), (140.9, 40.3), (140.85, 39.8), (140.8, 39.4), (140.75, 38.95), (140.6, 38.4), (140.35, 37.9), (140.2, 37.5), (139.9, 37.1)], [(141.6, 40.2), (141.5, 39.8), (141.45, 39.4), (141.35, 39.0)], [(140.3, 40.3), (140.35, 39.75)], [(140.05, 39.15), (140.0, 38.55), (139.75, 38.15)], [(139.6, 37.6), (139.2, 37.1), (138.9, 36.8), (138.5, 36.55)],
          [(137.75, 36.85), (137.65, 36.4), (137.7, 36.0), (137.85, 35.6)], [(138.3, 35.9), (138.2, 35.3)], [(136.8, 36.25), (136.75, 35.95), (136.4, 35.7)], [(138.8, 36.1), (138.95, 35.65)], [(135.9, 34.4), (135.9, 34.0), (135.6, 33.85)], [(134.7, 35.25), (134.0, 35.2), (133.3, 35.05), (132.7, 34.75), (132.1, 34.5), (131.6, 34.35)], [(134.1, 33.9), (133.5, 33.8), (133.0, 33.6)], [(131.2, 33.1), (131.1, 32.7), (131.1, 32.3), (130.9, 31.95)],
          [(142.5, 44.3), (142.85, 43.7), (142.85, 43.2), (142.75, 42.8), (143.0, 42.35)], [(143.9, 43.6), (144.4, 43.75), (145.0, 44.1)], [(141.1, 43.0), (140.6, 42.75)], [(128.3, 38.6), (128.8, 37.7), (128.8, 36.9)]]
class Map:
    def __init__(s, lon, lat, width):
        """Centre of the view, and its width in degrees of longitude."""
        s.lon, s.lat, s.q = lon, lat, W / width; s.c = math.cos(math.radians(lat))
    def xy(s, lon, lat): return W / 2 + (np.asarray(lon) - s.lon) * s.q, H / 2 - (np.asarray(lat) - s.lat) * s.q / s.c
    def u(s, lon, lat): x, y = s.xy(lon, lat); return x / K, y / K
    def ll(s, x, y): return s.lon + (np.asarray(x) * K - W / 2) / s.q, s.lat - (np.asarray(y) * K - H / 2) * s.c / s.q
    def land(s):
        m = np.zeros((H * 2, W * 2), np.uint8)
        for hole, *r in sorted(COAST, key=lambda r: r[0]):
            r = np.array(r); x, y = s.xy(r[:, 0], r[:, 1]); cv2.fillPoly(m, [np.stack([x * 2, y * 2], 1).astype(np.int32)], 0 if hole else 255, cv2.LINE_AA)
        return cv2.resize(m, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255
def engrave(M, land, mount=1., shore=5, seed=3):
    """The black plate of the map: how much ink at each point."""
    r = np.random.default_rng(seed); wob = 1.3 * noise(41, 9); out = cv2.distanceTransform((land < .5).astype(np.uint8), cv2.DIST_L2, 5) + wob; ins = cv2.distanceTransform((land >= .5).astype(np.uint8), cv2.DIST_L2, 5); ink = np.zeros((H, W), np.float32)
    ink = np.maximum(ink, 1 - sm(np.abs(out - ins + .5) - (1.5 + .35 * noise(42, 5)), 0, 1.2))                                   # the coast
    for i in range(shore): d = 9 + 9.5 * i + 1.1 * i * i; ink = np.maximum(ink, (1 - sm(np.abs(out - d), .35, 1.25)) * (.80 - .13 * i) * sm(noise(50 + i, 12) + 1.5 - .34 * i, 0, .5))      # the lines that follow it, broken by hand
    c = np.zeros((H * 2, W * 2), np.uint8); z = 2 * mount * M.q * .26                                                          # relief in hachures: short strokes running down both sides of each ridge
    for rd in RIDGES:
        p = np.array([M.xy(*q) for q in rd]) * 2; d = np.r_[0, np.cumsum(np.hypot(*np.diff(p, axis=0).T))]; n = int(d[-1] / (5.2 * mount ** .3)); v = np.linspace(0, d[-1], n); ph = r.uniform(0, 6, 3)
        X = np.interp(v, d, p[:, 0]); Y = np.interp(v, d, p[:, 1]); w = z * .16 * (np.sin(v / z * 2.1 + ph[0]) + .6 * np.sin(v / z * 4.7 + ph[1])); g = np.gradient(np.stack([X, Y], 1), axis=0); g = cv2.GaussianBlur(g, (1, 0), sigmaX=.1, sigmaY=max(1, n / 40)) if n > 8 else g; g /= np.hypot(*g.T)[:, None] + 1e-6; X, Y = X - g[:, 1] * w, Y + g[:, 0] * w
        big = (.62 + .38 * np.sin(v / z * 1.7 + ph[2])) * np.clip(np.minimum(v, d[-1] - v) / z * 1.6 + .25, 0, 1)
        for i in range(n):
            for sd in (-1, 1):
                l = z * big[i] * r.uniform(.55, 1.05) * (.8 if sd < 0 else 1.05); a = math.atan2(g[i, 0] * sd, -g[i, 1] * sd) + r.normal(0, .13) + .35 * math.sin(v[i] / z * 3.3 + ph[0]); o = z * .05; x0, y0 = X[i] + math.cos(a) * o, Y[i] + math.sin(a) * o
                for k in range(3): cv2.line(c, (int(x0 + math.cos(a) * l * k / 3), int(y0 + math.sin(a) * l * k / 3)), (int(x0 + math.cos(a + .05) * l * (k + 1) / 3), int(y0 + math.sin(a + .05) * l * (k + 1) / 3)), (235, 190, 130)[k] if sd > 0 else (170, 130, 90)[k], (4, 3, 2)[k] if sd > 0 else 2, cv2.LINE_AA)
    m = cv2.resize(c, (W, H), interpolation=cv2.INTER_AREA).astype(np.float32) / 255 * sm(ins, 2, 9)
    return np.maximum(ink, m * .95)
def draw(M, tints, mount=1., sea=True, shore=5):
    """tints: [(weight 0-1 over the picture, colour)], laid on the land like watercolour. Returns the finished map."""
    land = M.land(); ink = engrave(M, land, mount, shore)[..., None]; a = paper().astype(np.float32); g = a / np.maximum(blur(a, 9), 1); wash = 1 + .045 * noise(61, 26)[..., None] + .05 * noise(62, 5)[..., None]
    out = cv2.distanceTransform((land < .5).astype(np.uint8), cv2.DIST_L2, 5)
    if sea: k = ((land < .5) * (.16 + .42 * np.exp(-out / 62)) * np.clip(.9 + .22 * noise(63, 46), .3, 1.3))[..., None]; a = a * (1 - k) + rgb(150, 186, 208) * g * wash * k
    k = blur(land, 1.2)[..., None] * .55; a = a * (1 - k) + rgb(232, 206, 158) * g * wash * k
    for w, c in tints: k = (blur(land, 1.2) * w)[..., None]; a = a * (1 - k) + rgb(*c) * g * wash * k
    return np.clip(a * (1 - ink) + INK * ink, 0, 255).astype(np.uint8)
