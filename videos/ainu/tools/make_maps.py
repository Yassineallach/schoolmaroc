"""Maps for Les Aïnous, painted in code in the film's blue watercolour (no pen: they soak in like the
paintings). Natural Earth 1:110m (public domain, bundled with the skill).

Each map is written twice, like an imported painting:
  assets/aquarelle/src/Mxx.png   the painting (blue lines and washes on white), what soaks in
  assets/aquarelle/Mxx.png       its lines, black on white (the board measures the drawn part from it)
  assets/Mxx.json                places on the map, as fractions of the picture (labels, routes)

    python tools/make_maps.py
"""
import json, math, os, sys
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage as ndi

HERE = os.path.dirname(os.path.abspath(__file__))
PROJ = os.path.dirname(HERE)
sys.path.insert(0, PROJ)
SK = os.path.join(PROJ, '..', '..', '.claude', 'skills', 'paper-explainer-video')
GEO = json.load(open(os.path.join(SK, 'assets', 'geo', 'countries_110m.json')))
LINE = (34, 70, 112)


def _noise(shape, rng, sigma):
    n = ndi.gaussian_filter(rng.normal(0, 1, shape), sigma)
    return n / (n.std() + 1e-6)


def chaikin(pts, n=3):
    """Round off the coarse 1:110m coasts so they read as drawn, not plotted."""
    for _ in range(n):
        out = []
        for (x0, y0), (x1, y1) in zip(pts, pts[1:] + pts[:1]):
            out += [(0.75 * x0 + 0.25 * x1, 0.75 * y0 + 0.25 * y1), (0.25 * x0 + 0.75 * x1, 0.25 * y0 + 0.75 * y1)]
        pts = out
    return pts


def paint(path_code, box, shade, Wd=1500, Hd=1000, pad=50, places=None, seed=7, shelf=0, deep_north=None):
    """Coasts of every country inside box (lon0, lon1, lat0, lat1); land in a pale wash, the rings
    chosen by shade(iso, index, ring) in a deeper one; places {name: (lon, lat)} saved as fractions."""
    lon0, lon1, lat0, lat1 = box
    latm = math.radians((lat0 + lat1) / 2)
    k = min((Wd - 2 * pad) / ((lon1 - lon0) * math.cos(latm)), (Hd - 2 * pad) / (lat1 - lat0))
    ox = (Wd - (lon1 - lon0) * math.cos(latm) * k) / 2
    oy = (Hd - (lat1 - lat0) * k) / 2

    def P(lon, lat):
        return (ox + (lon - lon0) * math.cos(latm) * k, oy + (lat1 - lat) * k)
    land = Image.new('L', (Wd, Hd), 0)
    deep = Image.new('L', (Wd, Hd), 0)
    dl, dd = ImageDraw.Draw(land), ImageDraw.Draw(deep)
    for c in GEO:
        for i, poly in enumerate(c['polys']):
            for j, ring in enumerate(poly):
                if not any(lon0 - 5 < x < lon1 + 5 and lat0 - 5 < y < lat1 + 5 for x, y in ring):
                    continue
                pts = chaikin([P(x, y) for x, y in ring])
                dl.polygon(pts, fill=0 if j else 255)
                if not j and shade(c['iso'], i, ring):
                    dd.polygon(pts, fill=255)
    L = np.asarray(land) > 0
    D = np.asarray(deep) > 0
    if deep_north is not None:                   # only the part of the shaded land north of this latitude
        xs_ = np.arange(Wd)[None, :]
        cut = P(lon0, deep_north)[1] + 14 * np.sin(xs_ / 23.0) + 9 * np.sin(xs_ / 7.0 + 1.3)   # a wash edge, not a ruler
        D = D & (np.arange(Hd)[:, None] < cut)
    rng = np.random.default_rng(seed)
    S_ = np.zeros_like(L)
    if shelf:                                    # the Ice Age: the shallow seas were land (bridges)
        S_ = ndi.binary_closing(ndi.binary_dilation(L, iterations=shelf), iterations=shelf // 2) & ~L
        L = ndi.binary_fill_holes(L | S_)
        S_ = L & ~(np.asarray(land) > 0)
    # the wash: pale on all land, mid-blue where shaded; blotchy, pooled at the coast
    t = np.where(D, 0.42, np.where(S_, 0.05, 0.12)) + 0.05 * _noise((Hd, Wd), rng, 30) + 0.02 * _noise((Hd, Wd), rng, 4)
    inside = ndi.distance_transform_edt(L)
    t = t + 0.10 * np.exp(-inside / 5.0) * L
    t = np.clip(t, 0, 1) * L
    soft = ndi.gaussian_filter(L.astype(np.float32), 1.2)
    # land cut by the picture's edge fades out like a wash running dry, never a straight cut
    yy, xx = np.mgrid[:Hd, :Wd]
    de = np.minimum(np.minimum(xx, Wd - 1 - xx), np.minimum(yy, Hd - 1 - yy)).astype(np.float32)
    fade = np.clip((de + 30 * _noise((Hd, Wd), rng, 45) - 20) / 90, 0, 1) ** 1.5
    soft = soft * fade
    pale, mid, dp = np.array([206, 226, 242.]), np.array([112, 160, 210.]), np.array([34, 74, 126.])
    tt = t[..., None]
    col = np.where(tt < 0.5, pale + (mid - pale) * (tt / 0.5), mid + (dp - mid) * ((tt - 0.5) / 0.5))
    g = rng.random((Hd, Wd))
    col = col * (1 - ((g < 0.05) * 0.15)[..., None]) + (255 - col) * ((g > 0.96) * 0.3)[..., None]
    img = 255 * (1 - soft[..., None]) + col * soft[..., None]
    # the coast in the line ink, a little uneven like a dip pen
    edge = L ^ ndi.binary_erosion(L, iterations=3)
    ink = ndi.gaussian_filter(edge.astype(np.float32), 0.8) * fade
    ink = np.clip(ink * (0.85 + 0.15 * _noise((Hd, Wd), rng, 6)) * 1.6, 0, 1)
    img = img * (1 - ink[..., None]) + np.array(LINE, float) * ink[..., None]
    os.makedirs(os.path.join(PROJ, 'assets', 'aquarelle', 'src'), exist_ok=True)
    Image.fromarray(np.clip(img, 0, 255).astype(np.uint8)).save(os.path.join(PROJ, 'assets', 'aquarelle', 'src', path_code + '.png'))
    Image.fromarray((255 - ink * 255).astype(np.uint8)).convert('RGB').save(os.path.join(PROJ, 'assets', 'aquarelle', path_code + '.png'))
    meta = {n: [P(*ll)[0] / Wd, P(*ll)[1] / Hd] for n, ll in (places or {}).items()}
    json.dump(meta, open(os.path.join(PROJ, 'assets', path_code + '.json'), 'w'), indent=1)
    print(path_code)


def m01():
    """M01, act 1: the archipelago, Hokkaido in the deeper blue; the route of « l'expansion japonaise »
    climbs from Kyushu to the south of Hokkaido."""
    paint('M01', (127.5, 150.5, 29.5, 48.6), lambda iso, i, r: iso == 'JPN' and i == 1,
          places={'Hokkaido': (143.2, 43.4), 'Kyushu': (130.8, 32.6), 'Kyoto': (135.8, 35.0),
                  'Tohoku': (140.8, 39.2), 'Hakodate': (140.7, 41.8)})


def m02():
    """M02, act 2: the archipelago in the last glacial period, the exposed shelf joining the islands
    to each other and to the continent (the land bridges); the Yayoi routes from Korea and the
    Yangzi delta are drawn on the board from the places saved here."""
    paint('M02', (117.5, 150.5, 27.5, 50.0), lambda iso, i, r: iso == 'JPN', shelf=22, seed=11,
          places={'Hokkaido': (143.2, 43.4), 'Kyushu': (130.8, 32.6), 'Korea': (127.6, 36.2),
                  'Busan': (129.0, 35.2), 'Yangzi': (121.4, 31.3), 'Honshu': (138.5, 36.4),
                  'Sakhalin': (142.8, 49.0)})


def m03():
    """M03, act 2: the Yayoi arrive (vers 1000 av. J.-C.): today's coasts, Kyushu in the deeper blue;
    the routes from the Korean peninsula and the Yangzi delta are drawn on the board."""
    paint('M03', (116.5, 145.5, 25.5, 42.5), lambda iso, i, r: False, seed=13,
          places={'Korea': (127.6, 36.6), 'Busan': (129.0, 35.2), 'Yangzi': (121.4, 31.3),
                  'Kyushu': (130.8, 32.8), 'Fukuoka': (130.4, 33.6), 'Nagasaki': (129.9, 32.8)})


def m04():
    """M04, act 3: the north, Hokkaido and Sakhalin in the deeper blue (the Epi-Jōmon, then the
    Okhotsk coming down Sakhalin in the 5th century); the route is drawn on the board."""
    def north(iso, i, ring):
        if iso == 'JPN' and i == 1:
            return True
        xs, ys = [x for x, _ in ring], [y for _, y in ring]
        return iso == 'RUS' and 141 < sum(xs) / len(xs) < 145.5 and 45.5 < sum(ys) / len(ys) < 54.8
    paint('M04', (131.5, 154.5, 40.2, 55.2), north, seed=17,
          places={'Hokkaido': (142.8, 43.3), 'Sakhalin': (142.7, 50.3), 'SakhalinN': (142.9, 53.6),
                  'SakhalinS': (142.2, 46.4), 'Soya': (141.9, 45.5), 'Amur': (140.5, 52.9)})


def m05():
    """M05, act 7: Sakhalin, its north half in the deeper blue (the Nivkhs, who called on the Yuan in
    1263); the lower Amur, where the Yuan held their post, and Hokkaido to the south."""
    def sak(iso, i, ring):
        xs, ys = [x for x, _ in ring], [y for _, y in ring]
        return iso == 'RUS' and 141 < sum(xs) / len(xs) < 145.5 and 45.5 < sum(ys) / len(ys) < 54.8
    paint('M05', (131.5, 154.5, 41.0, 56.0), sak, seed=19, deep_north=50.6,
          places={'Hokkaido': (142.8, 43.3), 'SakhalinN': (142.9, 52.6), 'SakhalinS': (142.4, 47.2),
                  'Amur': (139.2, 52.6), 'Tyr': (140.2, 52.9)})


def m08():
    """M08, act 6: the archipelago, the north of Honshu (the Emishi's land, Tōhoku) in the deeper
    blue; the ink trickle north to Hokkaido is drawn on the board."""
    def honshu(iso, i, ring):
        xs, ys = [x for x, _ in ring], [y for _, y in ring]
        return iso == 'JPN' and 34.5 < sum(ys) / len(ys) < 40 and 134 < sum(xs) / len(xs) < 141
    paint('M08', (128.5, 147.5, 31.0, 45.8), honshu, seed=23, deep_north=38.0,
          places={'Tohoku': (140.6, 39.6), 'Kyoto': (135.8, 35.0), 'Hokkaido': (143.0, 43.4),
                  'Taga': (141.0, 38.3), 'Tsugaru': (140.5, 40.9), 'Hakodate': (140.7, 41.8)})


def m09():
    """M09, act 6: north Honshu and Hokkaido, Tōhoku in the deeper blue; the ink trickle of the
    Emishi who fled north to Hokkaido is drawn on the board."""
    def honshu(iso, i, ring):
        xs, ys = [x for x, _ in ring], [y for _, y in ring]
        return iso == 'JPN' and 34.5 < sum(ys) / len(ys) < 40 and 134 < sum(xs) / len(xs) < 141
    paint('M09', (135.5, 147.0, 36.6, 45.8), honshu, seed=29, deep_north=38.0,
          places={'Tohoku': (140.7, 39.3), 'Tsugaru': (140.6, 40.7), 'Hakodate': (140.7, 41.9),
                  'Hokkaido': (142.8, 43.4), 'Ishikari': (141.6, 43.2)})


def m10():
    """M10, act 8: Hokkaido and Sakhalin, all of Sakhalin in the deeper blue (under the Yuan); the
    ink trickle north from Hokkaido stops at the strait."""
    def sak(iso, i, ring):
        xs, ys = [x for x, _ in ring], [y for _, y in ring]
        return iso == 'RUS' and 141 < sum(xs) / len(xs) < 145.5 and 45.5 < sum(ys) / len(ys) < 54.8
    paint('M10', (133.0, 152.0, 40.8, 54.0), sak, seed=31,
          places={'Hokkaido': (142.6, 43.3), 'Soya': (141.9, 45.3), 'Sakhalin': (142.7, 49.5),
                  'Strait': (142.0, 45.8), 'Ishikari': (141.6, 43.4)})


if __name__ == '__main__':
    import sys
    for f in (sys.argv[1:] or ['m01', 'm02', 'm03', 'm04', 'm05', 'm08', 'm09', 'm10']):
        globals()[f]()
