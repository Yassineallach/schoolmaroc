"""Paints the model from the character sheet. Each part is fitted to its outline on the sheet, view by view."""
import os
import numpy as np
from PIL import Image, ImageFilter
from scipy.interpolate import RBFInterpolator
from scipy.ndimage import gaussian_filter, gaussian_filter1d, map_coordinates
from scipy.spatial import cKDTree
from cloth import BACK as BACK_EDGE, LEFT, RIGHT, mantle_at, over_wing, wing_at, wing_uv
from looks import tunic

FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../../art/glazier/sheet.png")
UNIT = 1.1526  # of the model for one pixel of the sheet
K = 3  # the views are measured at three times the size of the sheet
# Where each view stands on the sheet, its middle, its ground and its scale.
VIEWS = {"f": ((100, 5, 445, 515), 279, 503, 1), "s": ((635, 5, 865, 515), 767, 506, 1), "m": ((635, 5, 865, 515), 767, 506, 1), "b": ((95, 520, 450, 1000), 274, 992, 1.046), "t": ((580, 600, 945, 870), 763, 711, 1)}
TOWARD = {"f": (0, -1, 0), "s": (-1, 0, 0), "m": (1, 0, 0), "b": (0, 1, 0), "t": (0, 0, 1)}

# The outline of a part in a view: rows of height, left and right side. Names before the bar measure the model, those
# after it are painted. L and R stand for the half at his left and right hand.
FRONT = {
    "Sleeves:L": [(700, 668, 705), (740, 677, 748), (812, 699, 790), (832, 706, 712)],
    "Cuffs:L": [(814, 730, 794), (834, 705, 800), (1000, 743, 853), (1012, 745, 780)],
    "Hands:L": [(1008, 768, 834), (1050, 770, 828), (1088, 792, 812)],
    "Trousers:L": [(1190, 535, 762), (1250, 533, 767), (1290, 548, 757), (1328, 578, 722)],
    "Boots:L": [(1325, 578, 722), (1395, 574, 726), (1402, 590, 700), (1445, 590, 715), (1475, 597, 732), (1495, 600, 733)],
    "Tunic Chest_Strap Front_Strip": [(612, 412, 645), (640, 405, 655), (700, 384, 663), (770, 378, 668), (828, 373, 674)],
    "Belt Buckle": [(830, 373, 688), (913, 368, 690)],
    "Hip_Straps:R": [(925, 500, 545), (960, 440, 545), (1000, 380, 512), (1050, 326, 430), (1085, 315, 372), (1112, 312, 335)],
    "Hip_Straps:L": [(925, 540, 588), (960, 562, 680), (1000, 612, 716), (1050, 680, 740), (1088, 730, 752)],
    "Banner": [(980, 538, 550), (1100, 520, 580), (1196, 511, 622)],
    "Hood Collar": [(492, 442, 600), (520, 405, 630), (560, 350, 690), (598, 325, 712), (615, 368, 680), (634, 480, 580)],
    "Shoulder_Cloth_L": [(612, 628, 702), (650, 652, 735), (700, 688, 765), (750, 738, 784), (796, 790, 802)],
    "Shoulder_Cloth_R": [(590, 334, 412), (650, 310, 396), (700, 285, 350), (750, 262, 292), (790, 245, 258)],
}
SIDE = {
    "Ears": [(308, 300, 340), (340, 275, 350), (380, 290, 350), (425, 328, 350)],
    "Hood Collar": [(490, 322, 436), (525, 275, 452), (560, 240, 470), (600, 222, 478), (640, 218, 300), (700, 218, 238)],
    "Shoulder_Cloth_L": [(600, 312, 430), (640, 272, 434), (700, 242, 390), (735, 240, 335)],
    "Shoulder_Cloth_R": [(600, 312, 430), (640, 272, 434), (700, 242, 390), (750, 222, 330), (800, 205, 290), (850, 185, 250), (890, 160, 190)],
    "Sleeves": [(715, 342, 378), (760, 302, 382), (838, 292, 385)],
    "Hands": [(1046, 302, 380), (1085, 303, 400), (1126, 325, 384)],
    "Cuffs": [(842, 276, 386), (940, 271, 398), (1050, 269, 405)],
    "Tunic Chest_Strap Front_Strip": [(640, 440, 480), (700, 400, 490), (780, 386, 505), (838, 388, 528)],
    "Belt Buckle": [(840, 392, 535), (914, 398, 540)],
    "Coat_Right Coat_Back Hip_Straps Coat_Left|Hip_Straps": [(922, 402, 540), (1000, 406, 545), (1080, 396, 540), (1130, 285, 540), (1200, 264, 540), (1262, 500, 530)],
    "Trousers": [(1195, 300, 492), (1240, 276, 497), (1290, 264, 495), (1327, 290, 468)],
    "Boots": [(1332, 286, 461), (1405, 288, 461), (1412, 298, 445), (1450, 298, 480), (1480, 298, 518), (1500, 302, 524)],
}
BACK = {
    "Ears:L": [(285, 325, 345), (320, 318, 365), (350, 325, 385), (383, 350, 408)],
    "Hood Collar": [(434, 468, 606), (460, 456, 614), (500, 386, 698), (525, 353, 729), (560, 386, 694), (600, 472, 608), (630, 535, 545)],
    "Tunic Chest_Strap": [(640, 458, 510), (700, 458, 560), (768, 458, 606)],
    "Belt": [(768, 457, 606), (830, 455, 620)],
    "Hip_Straps": [(862, 458, 622), (985, 458, 628)],
    "Trousers:L": [(1135, 340, 530), (1190, 327, 533), (1230, 342, 520), (1255, 370, 500)],
    "Boots:L": [(1257, 360, 506), (1322, 360, 506), (1330, 372, 493), (1370, 347, 493), (1410, 340, 493)],
}
# The hanging panels: corners by turn and height, and where they stand on the sheet.
CORNERS = {
    ("f", "Coat_Right"): [(-3, 218, 536, 930), (-5, 160, 522, 1085), (-10, 95, 500, 1249), (-21, 102, 455, 1231), (-32, 109, 410, 1212), (-47, 115.5, 362, 1193), (-62, 122, 318, 1174), (-60, 218, 365, 925), (-60, 170, 335, 1030), (-30, 218, 455, 925)],
    ("f", "Coat_Left"): [(4, 218, 543, 930), (9, 185, 556, 1000), (20, 112, 618, 1185), (25.5, 96, 636, 1234), (31, 80, 655, 1281), (38.5, 96, 683, 1245), (46, 112, 712, 1206), (54, 116.5, 740, 1193), (62, 121, 764, 1180), (60, 218, 690, 925), (60, 170, 728, 1030), (30, 218, 625, 925)],
    ("f", "Cape"): [(194, 169, 1000, 1070), (130, 107, 862, 1213), (116, 56, 818, 1347), (152, 206, 905, 1000), (124, 252, 850, 890), (96, 296, 803, 785)],
    ("b", "Cape"): [(194, 169, 37, 978), (130, 107, 203, 1140), (116, 56, 238, 1268), (54, 144, 395, 1042), (36, 112, 450, 1148), (35, 210, 450, 850), (30, 318, 450, 625), (152, 206, 145, 910), (124, 252, 215, 805), (96, 296, 285, 695)],
    ("b", "Shoulder_Cloth_L"): [(130, 240, 318, 774), (112, 268, 288, 693), (146, 274, 375, 695), (161, 306, 440, 632), (112, 330, 352, 548)],
    ("b", "Shoulder_Cloth_R"): [(133, 170, 757, 960), (146, 212, 655, 845), (157, 252, 560, 735), (174, 304, 445, 610), (121, 226, 778, 850), (108, 266, 792, 735), (108, 330, 735, 548)],
    ("b", "Coat_Back"): [(180, 84, 540, 1204), (150, 102, 452, 1132), (210, 102, 648, 1132), (150, 218, 458, 868), (210, 218, 622, 868)],
}
OUTLINES = {"f": FRONT, "s": SIDE, "m": SIDE, "b": BACK}
PLAIN = ("Hair", "Head")  # these stand where the sheet has them
PAPERS = ("Hair", "Hair_Under", "Cape_Lining", "Skin", "Skin_Shade", "Ear", "Tunic", "Weave", "Slit", "Collar", "Hood", "Mantle", "Cape", "Linen", "Cuff", "Trousers", "Belt", "Leather", "Boot", "Boot_Cuff", "Gold")


def warm(c):
    return c[..., 0] > c[..., 1] * 1.08


def back_drop(c):
    return (np.ptp(c, -1) < 0.045) & (c.mean(-1) > 0.55)


def fleshy(c):
    return (c[..., 0] > 0.45) & (c[..., 0] < c[..., 1] * 1.62) & (c[..., 1] < c[..., 2] * (1.25 + 0.5 * np.clip(0.92 - c[..., 0], 0, 1)))


def blond(c):
    bright = (c[..., 0] < c[..., 1] * 1.17) & (c[..., 1] > c[..., 2] * 1.08) & (c[..., 0] > 0.8)
    return (c[..., 0] > c[..., 1] * 1.02) & (bright | (c[..., 1] > c[..., 2] * 1.22))


# What the paper of a part can look like. Anything else on the sheet belongs to a neighbour.
FITS = {
    "Hair": blond, "Hair_Under": blond,
    "Skin": fleshy, "Skin_Shade": fleshy,
    "Ear": lambda c: (c[..., 0] > 0.55) & (c[..., 0] > c[..., 1] * 1.2) & ((c[..., 1] < c[..., 2] * 1.3) | (c[..., 0] > c[..., 1] * 1.8)),
    "Tunic": lambda c: ~warm(c) | (c[..., 0] < c[..., 1] * 1.2), "Weave": lambda c: ~warm(c), "Slit": lambda c: ~warm(c), "Collar": lambda c: (c.mean(-1) < 0.42) & ~warm(c), "Hood": lambda c: c[..., 1] > c[..., 0] * 0.98, "Mantle": lambda c: c[..., 1] > c[..., 0] * 0.98,
    "Cape": lambda c: c[..., 0] > c[..., 2] * 1.5, "Cape_Lining": lambda c: c[..., 0] > c[..., 2] * 1.5, "Linen": lambda c: (c[..., 0] > c[..., 2] * 1.2) & (c[..., 0] > 0.4), "Cuff": lambda c: (c[..., 1] > c[..., 0] * 0.94) & (c.mean(-1) > 0.2),
    "Trousers": lambda c: (c[..., 0] < c[..., 2] * 1.05) & (c.mean(-1) < 0.33), "Belt": lambda c: (c[..., 0] > c[..., 2] * 1.25) & (c[..., 0] > 0.2), "Leather": lambda c: (c[..., 0] > c[..., 1] * 1.25) & (c[..., 0] > c[..., 2] * 1.3) & (c[..., 1] < 0.5) & (c[..., 0] > 0.28), "Boot": lambda c: c[..., 0] > c[..., 2] * 1.2, "Boot_Cuff": lambda c: c[..., 0] > c[..., 2] * 1.2,
    "Gold": lambda c: c[..., 0] > c[..., 2] * 1.2,
}


def to(view, p):
    """Where a point stands in a view, in pixels, and how near it is to the eye."""
    (x0, y0, _, _), mid, foot, grow = VIEWS[view]
    x, y, z = p[..., 0], p[..., 1], p[..., 2]
    a, h, d = {"f": (x, z, -y), "s": (-y, z, -x), "m": (-y, z, x), "b": (-x, z, y), "t": (x, y, z)}[view]
    s = UNIT * grow
    return np.stack([(a / s + mid - x0) * K, (foot - h / s - y0) * K], -1), d


def seen(view, parts):
    """Which part is in front at each pixel of a view, and how near it is."""
    x0, y0, x1, y1 = VIEWS[view][0]
    w, h = (x1 - x0) * K, (y1 - y0) * K
    near, who = np.full((h, w), -1e9), np.full((h, w), -1)
    for i, m in enumerate(parts):
        q, d = to(view, m["shape"].all())
        for t in m["shape"].f:
            a, b, c = q[list(t)]
            area = (b[0] - a[0]) * (c[1] - a[1]) - (b[1] - a[1]) * (c[0] - a[0])
            lo = np.maximum(np.floor(np.min([a, b, c], 0)).astype(int), 0)
            hi = np.minimum(np.ceil(np.max([a, b, c], 0)).astype(int) + 1, [w, h])
            if abs(area) < 1e-6 or (hi <= lo).any():
                continue
            y, x = np.mgrid[lo[1]:hi[1], lo[0]:hi[0]] + .5
            v = ((x - a[0]) * (c[1] - a[1]) - (y - a[1]) * (c[0] - a[0])) / area
            u = ((b[0] - a[0]) * (y - a[1]) - (b[1] - a[1]) * (x - a[0])) / area
            z = (1 - u - v) * d[t[0]] + v * d[t[1]] + u * d[t[2]]
            s = np.s_[lo[1]:hi[1], lo[0]:hi[0]]
            on = (u >= 0) & (v >= 0) & (u + v <= 1) & (z > near[s])
            near[s][on], who[s][on] = z[on], i
    return who, near


def half(view, names, who, side):
    """The pixels of some parts, or of the half at one hand."""
    on = np.isin(who, names)
    if side:
        x0, mid = VIEWS[view][0][0], VIEWS[view][1]
        left = (np.arange(who.shape[1]) + .5) / K + x0 > mid
        on &= left if (side == "L") == (view == "f") else ~left
    return on


def fit(on, rows):
    """Gives a map from the model's outline in a view to the one on the sheet."""
    ys = np.nonzero(on.sum(1) > 2)[0]
    if len(ys) < 4:
        return None
    # A part can show again below a belt. Only its tallest piece counts.
    ys = max(np.split(ys, np.nonzero(np.diff(ys) > 6)[0] + 1), key=len)
    lo, hi = ys[0], ys[-1]
    ys = np.arange(lo, hi + 1)
    some = [y for y in ys if on[y].any()]
    left = np.interp(ys, some, [np.nonzero(on[y])[0][0] for y in some])
    right = np.interp(ys, some, [np.nonzero(on[y])[0][-1] + 1 for y in some])
    left, right = gaussian_filter1d(left, 2), gaussian_filter1d(right, 2)
    r = np.array(rows, float)

    def go(q):
        y = np.interp(q[:, 1], [lo, hi + 1], [r[0, 0], r[-1, 0]])
        a, b = np.interp(q[:, 1], ys + .5, left), np.interp(q[:, 1], ys + .5, right)
        k = np.clip((q[:, 0] - a) / np.maximum(b - a, 1), 0.015, 0.985)
        c, d = np.interp(y, r[:, 0], r[:, 1]), np.interp(y, r[:, 0], r[:, 2])
        out = np.stack([c + k * (d - c), y], -1)
        out[(q[:, 1] < lo - 6) | (q[:, 1] > hi + 7)] = np.nan
        return out
    return go


def corner(name, a, z):
    """A corner in space: by turn and height, or for the cape by its place in the back view."""
    if name == "Cape":
        return np.array([wing_at(*map(np.array, wing_uv(*q))) for q in zip(a, z)])
    if name.startswith("Shoulder"):
        return over_wing(mantle_at(np.radians(a) * (1 if name.endswith("L") else -1), z, 1.5))
    return tunic(np.radians(a), z, 1.5)


def pulled(view, name, rows):
    """A map that moves the corners of a part to their places on the sheet, and what lies between them along."""
    r = np.array(rows, float)
    here, _ = to(view, corner(name, r[:, 0], r[:, 1]))
    move = RBFInterpolator(here, r[:, 2:] - here, kernel="linear")
    return lambda q: q + move(q)


def zigzag(t):
    """Up and down between 0 and 1, to go on with a pattern where the sheet shows no more of it."""
    return 1 - np.abs(np.mod(t, 2) - 1)


def wrapped(name, p):
    """Where the sheet paints a piece that goes round the body, by its turn and height. Returns view, pixels and which points."""
    a = np.linspace(-np.pi, np.pi, 721)
    if name == "Belt":
        ring = tunic(a, 228.0, 4.0)
        t = np.degrees(a[cKDTree(ring[:, :2]).query(p[:, :2])[1]])
        z0, z1 = np.percentile(p[:, 2], [1, 99])
        y = 913 - (p[:, 2] - z0) / (z1 - z0) * 83
        on = np.abs(t) < 130
        front = 531 + 158 * np.sin(np.radians(np.clip(t, -50, 50)))
        more = np.maximum(np.abs(t) - 50, 0) * 2.1
        left = 385 + 140 * zigzag((front - 385 - more) / 140)
        right = 600 + 84 * zigzag((front - 600 + more) / 84)
        return "f", np.stack([np.where(np.abs(t) <= 50, front, np.where(t < 0, left, right)), y], -1), on
    zs = np.linspace(70, 225, 78)
    net = np.concatenate([tunic(a, z, 1.0) for z in zs])
    k = cKDTree(net).query(p, workers=3)[1]
    t, z = np.degrees(a[k % len(a)]), zs[k // len(a)] + (p[:, 2] - net[k, 2])
    edge = {"Coat_Right": RIGHT, "Coat_Left": LEFT, "Coat_Back": BACK_EDGE}[name]
    e = np.array(sorted(q for q in edge if q[1] < 217), float)
    if name == "Coat_Back":
        t = np.mod(t, 360)
        side = np.sign(t - 180) + (t == 180)
        x = 550 + side * 95 * zigzag(np.abs(t - 180) / 33)
        up = (z - np.interp(t, e[:, 0], e[:, 1])) * 2.49
        y = np.interp(np.abs(x - 550), [0, 98], [1204, 1132]) - np.where(up < 140, up, 50 + 90 * zigzag((up - 50) / 90))
        return "b", np.stack([x, y], -1), np.ones(len(p), bool)
    # Beyond the edge of the front view the pattern runs back.
    u = np.where(np.abs(t) > 60, np.sign(t) * np.maximum(120 - np.abs(t), 14), t)
    low, low_u = np.interp(t, e[:, 0], e[:, 1]), np.interp(u, e[:, 0], e[:, 1])
    z = low_u + (z - low) * (TOP - low_u) / (TOP - low)
    r = np.array(CORNERS["f", name], float)
    go = RBFInterpolator(r[:, :2] * [1.5, 1], r[:, 2:], kernel="linear")
    return "f", go(np.stack([u * 1.5, z], -1)), np.ones(len(p), bool)


TOP = 218
WRAPPED = ("Belt", "Coat_Right", "Coat_Left", "Coat_Back")


def picture():
    """The sheet, a little sharper, and without the eyes, brows and mouth, which are parts of their own."""
    img = Image.open(FILE).convert("RGB")
    a = np.asarray(img, float) / 255
    # Boxes of the face that are filled from their edge.
    for x0, y0, x1, y1 in [(241, 111, 260, 143), (296, 111, 315, 143), (232, 95, 262, 107), (295, 95, 322, 109), (269, 156, 288, 163), (794, 112, 810, 146), (804, 97, 819, 107)]:
        b = a[y0 - 1:y1 + 1, x0 - 1:x1 + 1].copy()
        b[1:-1, 1:-1] = np.median(np.concatenate([b[0], b[-1], b[:, 0], b[:, -1]]), 0)
        for _ in range(400):
            b[1:-1, 1:-1] = (b[:-2, 1:-1] + b[2:, 1:-1] + b[1:-1, :-2] + b[1:-1, 2:]) / 4
        a[y0:y1, x0:x1] = b[1:-1, 1:-1]
    big = Image.fromarray((a * 255 + .5).astype("u1")).resize((img.width * 4, img.height * 4), Image.LANCZOS).filter(ImageFilter.UnsharpMask(4, 45, 0))
    return np.asarray(big, float) / 255, gaussian_filter(a, (1.1, 1.1, 0))


def project(skin, out):
    """Lays the sheet over the painted patterns where a view shows the paper."""
    img, calm = picture()
    names = [m["name"] for m in skin.parts]
    face = skin.face
    mats, owner = np.array(skin.mat), np.array([names.index(o) for o in skin.owner])
    sel = (face >= 0) & np.isin(mats, PAPERS)[np.maximum(face, 0)]
    f = face[sel]
    at, nor, mat, own = skin.at[sel], skin.nor[f], mats[f], owner[f]
    hair, head = own == names.index("Hair"), np.isin(own, [names.index("Head"), names.index("Ears")])
    look = nor.copy()
    # A lock belongs to the view it was traced from, whichever way its facets turn.
    way = (at - [0, 8, 455]) * [1, 1, 0.95]
    way /= np.linalg.norm(way, axis=1)[:, None]
    look[hair] = way[hair] * 0.8 + nor[hair] * 0.2
    look[head] = way[head] * [1, 1, 0] * 0.5 + nor[head] * 0.5
    neck = (own == names.index("Head")) & (at[:, 2] < 381)
    total, colour = np.zeros(len(f)), np.zeros((len(f), 3))
    only = np.full(len(f), "")
    laid = np.zeros((len(f), 2))
    for name in WRAPPED:
        m = np.nonzero((own == names.index(name)) & np.isin(mat, ("Belt", "Tunic", "Weave", "Slit")))[0]
        view, px, on = wrapped(name, at[m])
        only[m[on]], laid[m[on]] = view, px[on]
    only[np.isin(mat, ("Cape", "Cape_Lining"))] = "b"
    beside = np.full(len(f), "")
    fits, tones = np.zeros((len(VIEWS), len(f)), bool), np.zeros((len(VIEWS), len(f), 3), "f4")
    for view in VIEWS:
        who, near = seen(view, skin.parts)
        q, d = to(view, at)
        i = np.clip(q.astype(int), 0, np.array(who.shape)[::-1] - 1)
        facing = look @ np.array(TOWARD[view], float)
        good = (facing > 0.12) & (near[i[:, 1], i[:, 0]] < d + np.where(hair, 14, 4))
        to_sheet = np.full_like(q, np.nan)
        if view == "t":
            good &= hair
            to_sheet[hair] = (q[hair] - [551, 316]) * [1.10, 1.08] + [557, 345]
        else:
            plain = np.isin(own, [names.index(n) for n in PLAIN])
            to_sheet[plain] = q[plain]
            if view == "f":
                # The ear at his right hand is the one the sheet shows whole. It paints both.
                ear = own == names.index("Ears")
                middle = (VIEWS["f"][1] - VIEWS["f"][0][0]) * K
                to_sheet[ear] = np.stack([middle - np.abs(q[ear][:, 0] - middle) * 1.086, q[ear][:, 1]], -1)
                good |= ear & (facing > 0.12)
            for key, rows in OUTLINES[view].items():
                measure, _, painted = key.partition("|")
                on = np.zeros(who.shape, bool)
                take = np.zeros(len(f), bool)
                for word in measure.split():
                    n, _, side = word.partition(":")
                    on |= half(view, [names.index(n)], who, side)
                for word in (painted or measure).split():
                    n, _, side = word.partition(":")
                    mine = own == names.index(n)
                    if side and view in "fb":
                        mine &= (at[:, 0] > 0) == (side == "L")
                    take |= mine
                go = fit(on, rows)
                if go is not None:
                    take &= np.isnan(to_sheet[:, 0])
                    to_sheet[take] = go(q[take])
            for (v, n), rows in CORNERS.items():
                if v == view:
                    take = own == names.index(n)
                    to_sheet[take] = pulled(view, n, rows)(q[take])
            # Some pieces take one drawing all round.
            m = np.isin(own, [names.index(n) for n in WRAPPED]) & (only == view)
            to_sheet[m] = laid[m]
        good = np.where(only == view, True, good & (only == ""))
        good &= np.isfinite(to_sheet[:, 0])
        good = (good | hair) & np.isfinite(to_sheet[:, 0]) & ~neck
        x0, y0 = VIEWS[view][0][:2]
        s = (np.nan_to_num(to_sheet) / K + [x0, y0]) * 4 - 0.5
        c = np.stack([map_coordinates(img[..., k], [s[:, 1], s[:, 0]], order=1, mode="nearest") for k in range(3)], -1)
        # A pixel counts only if its whole surroundings are of the right paper.
        for dx, dy in ((0, 0), (1.3, 0), (-1.3, 0), (0, 1.3), (0, -1.3)):
            tone = np.stack([map_coordinates(calm[..., k], [s[:, 1] / 4 + dy, s[:, 0] / 4 + dx], order=1, mode="nearest") for k in range(3)], -1)
            good &= ~back_drop(tone)
            for name in PAPERS:
                m = mat == name
                good[m] &= FITS[name](tone[m])
        fits[list(VIEWS).index(view)], tones[list(VIEWS).index(view)] = good & hair, c
        if view == "f":
            ahead = good & hair & (-nor[:, 1] > np.maximum(0.2, 0.5 * np.abs(nor[:, 0]))) & (near[i[:, 1], i[:, 0]] < d + 3)
            ahead &= (c[:, 1] > c[:, 2] * 1.36) | (c[:, 0] > 0.8)  # not the brow in the shade of a lock
        if view == "b":
            behind = good & hair & (nor[:, 1] > np.maximum(0.2, np.abs(nor[:, 0]))) & (near[i[:, 1], i[:, 0]] < d + 3)
        if view in "sm":
            beside[good & hair & (nor[:, 0] * TOWARD[view][0] > np.maximum(0.2, np.abs(nor[:, 1:]).max(1))) & (near[i[:, 1], i[:, 0]] < d + 3)] = view
        good &= ~hair
        weight = np.where(good, np.where(only == view, 1, np.maximum(facing, 0) ** 7 + 1e-6), 0)
        total += weight
        colour += weight[:, None] * c
    # A facet of the hair belongs to one view: the one it was traced from, or the one it faces if it would smear there.
    h = skin.parts[names.index("Hair")]["shape"]
    turn = np.array([TOWARD[v] for v in VIEWS], float)
    order = np.argsort(f, kind="stable")
    for m in np.split(order, np.nonzero(np.diff(f[order]))[0] + 1):
        if not hair[m[0]]:
            continue
        k = f[m[0]]
        rank = turn @ skin.nor[k] * [1.25, 1, 1, 1.1, 0.9]
        rank = rank + np.minimum(fits[:, m].mean(1), 0.8) * 1.2
        v = int(np.argmax(rank))
        total[m], colour[m] = fits[v, m], tones[v, m] * fits[v, m][:, None]
    for v in "sm":
        m = beside == v
        total[m], colour[m] = 1, tones[list(VIEWS).index(v)][m]
    # The locks over the face are drawn as the front of the sheet shows them.
    total[ahead], colour[ahead] = 1, tones[0][ahead]
    total[behind], colour[behind] = 1, tones[list(VIEWS).index("b")][behind]
    fore = ahead.copy()
    ahead |= behind | (beside != "")
    for m in np.split(order, np.nonzero(np.diff(f[order]))[0] + 1):
        a, b = m[ahead[m]], m[~ahead[m]]
        if len(a) > 0.3 * len(m) and len(b):
            far, k = cKDTree(at[a]).query(at[b])
            b, k = b[far < 4], k[far < 4]
            total[b], colour[b] = 1, colour[a[k]]
    have = total > 0
    new = out[sel].copy()
    new[have] = colour[have] / total[have][:, None]
    new[mat == "Cape_Lining"] *= 0.8
    # Paper that no view shows takes the nearest colour of its part, or its own pattern in the colours of the sheet.
    for name in PAPERS:
        for o in np.unique(own[mat == name]):
            m = (mat == name) & (own == o) & ~neck
            a, b = np.nonzero(m & have)[0], np.nonzero(m & ~have)[0]
            if len(b) == 0 or len(a) < 50:
                continue
            old = new[b]
            base, wide = out[sel][a].mean(0), out[sel][a].std(0).mean()
            old = new[a].mean(0) * 0.92 + (old - base) * np.clip(new[a].std(0).mean() / max(wide, 1e-3), 0.2, 0.7)
            soft = name.startswith("Skin")
            dist, k = cKDTree(at[a]).query(at[b], k=40 if soft else 2, workers=3)
            far = np.clip((dist[:, 0] - 5) / 6, 0, 1)[:, None] * (not soft)
            new[b] = (new[a][k].mean(1) if soft else new[a][k[:, 0]]) * (1 - far) + old * far
    print("from the sheet: %.0f%%" % (100 * have.mean()), {n: int(100 * have[mat == n].mean()) for n in PAPERS if (mat == n).any()})
    # Specks where a strand or a strap was cut off at the edge of its outline.
    for name, low in (("Hair", 0.42), ("Hair_Under", 0.35), ("Leather", 0.13), ("Belt", 0.1)):
        m = np.nonzero(mat == name)[0]
        odd = (new[m].mean(1) < low) | (new[m][:, 0] < new[m][:, 1] * 1.03)
        if name.startswith("Hair"):  # green from the cloth, darker than any light strand
            odd |= (new[m][:, 0] < new[m][:, 1] * 1.13) & (new[m].mean(1) < 0.72)
            odd |= (new[m][:, 1] < new[m][:, 2] * 1.3) & (new[m].mean(1) < 0.72)  # and skin
            odd &= ~ahead[m] | (new[m].mean(1) < 0.24)
            odd |= (new[m][:, 0] > new[m][:, 1] * 1.55) & (new[m][:, 0] > 0.6) & ~fore[m] & (np.abs(at[m][:, 2] - 430) < 40)  # the ear
        if odd.any():
            _, k = cKDTree(at[m[~odd]]).query(at[m[odd]], k=12, workers=3)
            new[m[odd]] = new[m[~odd]][k].mean(1)
    # Deep under the fringe the forehead lies in shade.
    m = (own == names.index("Head")) & ~have & (at[:, 2] > 462) & (at[:, 1] < -20)
    new[m] = new[m] * 0.5 + np.array([0.74, 0.50, 0.39]) * 0.5
    # Smooth over the seam between what the sheet shows of the face and what the hair hides.
    m = np.nonzero((own == names.index("Head")) & (mat == "Skin") & (nor[:, 1] < -0.3))[0]
    edge = m[cKDTree(at[m[~have[m]]][::4]).query(at[m])[0] < 5]
    some = m[::8]
    new[edge] = new[some][cKDTree(at[some]).query(at[edge], k=40, workers=3)[1]].mean(1)
    under = (own == names.index("Head")) & (mat == "Skin_Shade") & (np.hypot(at[:, 0], at[:, 1] - 4) < 24) & (at[:, 2] < 394.5)
    neck |= under & (np.abs(nor[:, 2]) < 0.5)
    # Skin and ears are planes of one tone. Only the front of the face keeps the drawing.
    for k in np.unique(f[(head | (own == names.index("Hands"))) & ~neck]):
        m = f == k
        if skin.nor[k][1] < -0.3 and have[m].mean() > 0.1 and mats[k] == "Skin" and own[m][0] != names.index("Hands"):
            continue
        if own[m][0] == names.index("Head") and at[m][:, 2].mean() > 470 and not (m & have).any():
            continue
        new[m] = np.median(new[m & have] if (m & have).sum() > 30 else new[m], 0)
        if own[m][0] == names.index("Head") and not (mats[k] == "Skin_Shade" and have[m].mean() > 0.3):
            new[m] = new[m] * 0.45 + np.array([0.91, 0.71, 0.60]) * 0.55  # the sheet has the side of the face in strong shade
    # The planes under the cheeks are one band.
    for k in np.unique(f[(own == names.index("Head")) & (mat == "Skin_Shade") & ~neck]):
        m = f == k
        if np.abs(at[m][:, 0].mean()) > 20:
            new[m] = [0.84, 0.62, 0.50]
    new[neck] = [0.45, 0.28, 0.21]  # the shadow of the chin
    done = np.zeros(face.shape, bool)
    done[sel] = True
    out[sel] = np.clip(new, 0, 1)
    return done
