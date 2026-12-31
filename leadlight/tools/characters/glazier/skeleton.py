"""The bones of the cape, the skirts and the hair, and the weights of every part."""
import functools
import numpy as np
from lib import smooth, unit
from looks import tunic
from weighting import Bones, core, FWD, BACK as BEHIND_HIM, spine, mix, sided, arm, hand, rows, skull, eyes, limited, finger_joints, along, SPINE, FINGERS  # noqa: F401
import body as B
import cloth as K

CAPE = ("cape_in", "cape_mid", "cape_out")  # columns of bones down each wing, from the spine outward
CAPE_U, CAPE_V = (0.08, 0.5, 0.92), (0.05, 0.28, 0.52, 0.76, 1.0)
FRONT, TAIL = (216, 184, 150, 112), (216, 184, 150, 108)
CHAINS = {}  # chains that swing: name -> bones


def bones():
    """name -> head, tail, parent, z axis, group."""
    b = Bones()
    add, run = b.add, b.run
    core(add)
    down = lambda a, zs, out: np.array([tunic(np.array(a), float(z), out) for z in zs])
    for s, e in ((1, "_l"), (-1, "_r")):
        # Cloth over the legs starts at a bone that a driver turns with the thigh. Two columns let a panel bend round it.
        p = down(0.55 * s, FRONT, 1.0)
        add("skirt_drive" + e, p[0] + [0, 3, 0], p[0] + [0, 3, -11], "pelvis", FWD, "Secondary")
        run("skirt" + e, p, "skirt_drive" + e, FWD)
        run("skirt_out" + e, down(1.35 * s, FRONT, 1.0), "skirt_drive" + e, FWD)
        p = down(2.5 * s, TAIL, 0.0)
        add("tail_drive" + e, p[0] - [0, 3, 0], p[0] + [0, -3, -11], "pelvis", BEHIND_HIM, "Secondary")
        run("tail" + e, p, "tail_drive" + e, BEHIND_HIM)
        for c, name in enumerate(CAPE):
            q = K.wing_at(np.full(len(CAPE_V), CAPE_U[c]), np.array(CAPE_V)) * [s, 1, 1]
            run(name + e, q, "spine_03", BEHIND_HIM)
        add("hair_side" + e, (50 * s, 4, 535), (90 * s, 14, 480), "head", (s, 0, 0.2), "Secondary")
        add("hair_bangs" + e, (14 + 22 * s, -62, 536), (14 + 40 * s, -80, 470), "head", FWD, "Secondary")
    add("hair_top", (-6, 4, 548), (-6, 50, 560), "head", (0, 0, 1), "Secondary")
    add("hair_back", (0, 50, 530), (0, 98, 440), "head", BEHIND_HIM, "Secondary")
    CHAINS.update(b.chains)
    return b.out


def trunk(p, t):
    side = 0.45 * smooth(28, 52, np.abs(p[:, 0])) * smooth(292, 322, p[:, 2])
    return mix(spine(p), sided(p, lambda q: {"clavicle*": np.ones(len(q))}), side)


def collar(p, t):
    return mix(trunk(p, t), {"neck_01": np.ones(len(p))}, 0.6 * smooth(352, 380, p[:, 2]))


def skirt(p, t):
    """The tunic below the belt and the straps on it. Front, side and back go over into each other round him."""
    def f(q):
        turn = np.arctan2(q[:, 0] / np.interp(q[:, 2], [80, 222], [95, 61]), -q[:, 1] / np.interp(q[:, 2], [80, 222], [64, 50]))
        w = mix(rows(q, FRONT, ["skirt*_%02d" % k for k in (1, 2, 3)]), rows(q, FRONT, ["skirt_out*_%02d" % k for k in (1, 2, 3)]), smooth(0.55, 1.25, turn))
        return mix(w, rows(q, TAIL, ["tail*_%02d" % k for k in (1, 2, 3)]), 0.5 * smooth(1.25, 1.66, turn) + 0.5 * smooth(1.84, 2.35, turn))  # both panels move alike at their seam
    w = sided(p, f)
    # The piece in the slit stays behind the panel on either side of it.
    before = smooth(-10, -30, p[:, 1]) * smooth(9, 5, np.abs(p[:, 0]))
    down = lambda e: rows(p, FRONT, ["skirt_%s_%02d" % (e, k) for k in (1, 2, 3)])
    w = mix(w, mix(down("r"), down("l"), smooth(-9, 9, p[:, 0])), before)
    # The middle of the back belongs to both legs.
    behind = smooth(10, 30, p[:, 1])
    left = smooth(-26, 26, p[:, 0])
    both = mix(rows(p, TAIL, ["tail_r_%02d" % k for k in (1, 2, 3)]), rows(p, TAIL, ["tail_l_%02d" % k for k in (1, 2, 3)]), left)
    w = mix(w, both, behind * smooth(34, 20, np.abs(p[:, 0])))
    return mix(w, spine(p), smooth(203, 215, p[:, 2]))


def trousers(p, t):
    x, z = p[:, 0], p[:, 2]
    left = smooth(-8, 8, x)
    calf = smooth(B.KNEE[2] + 26, B.KNEE[2] - 20, z)
    legs = {"thigh_l": left * (1 - calf), "thigh_r": (1 - left) * (1 - calf), "calf_l": left * calf, "calf_r": (1 - left) * calf}
    return mix(spine(p), legs, smooth(182, 142, z))


def boot(p, t):
    """The folded cuff belongs to the shin, the shoe turns at the ankle and at the ball."""
    def f(q):
        w = smooth(43, 28, q[:, 2]) * (t < 0.5)
        b = smooth(18, 32, B.ANKLE[1] - q[:, 1]) * smooth(30, 20, q[:, 2])
        return {"calf*": 1 - w, "foot*": w * (1 - b), "ball*": w * b}
    return sided(p, f)


def head(p, t):
    up = np.where(t > 0.5, smooth(366, 392, p[:, 2]), 1.0)
    return mix({"neck_01": np.ones(len(p))}, {"head": np.ones(len(p))}, up)


def cuff(p, t):
    return sided(p, lambda q: {"lowerarm*": np.ones(len(q))})


def mantle(p, t):
    x = np.abs(p[:, 0])
    w = mix({"spine_03": np.ones(len(p))}, sided(p, lambda q: {"clavicle*": np.ones(len(q))}), 0.65 * smooth(18, 50, x))
    w = mix(w, {"neck_01": np.ones(len(p))}, 0.45 * smooth(346, 372, p[:, 2]) * smooth(66, 44, x))
    return mix(w, sided(p, lambda q: {"upperarm*": np.ones(len(q))}), 0.6 * smooth(56, 98, x) * smooth(60, 25, p[:, 1]) * smooth(345, 325, p[:, 2]))


def net(u, v, left):
    """Weights of a place on the wings: it is shared by the four nearest bones."""
    mids = (np.array(CAPE_V[:-1]) + CAPE_V[1:]) / 2
    hats = lambda x, at: np.array([np.interp(x, at, row) for row in np.eye(len(at))])
    a, b = hats(u, CAPE_U), hats(v, mids)
    return {"%s%s_%02d" % (name, e, r + 1): a[c] * b[r] * on for c, name in enumerate(CAPE) for r in range(len(mids)) for e, on in (("_l", left), ("_r", ~left))}


def cape(p, t):
    u, v = K.decode(t)
    return mix(net(u, v, p[:, 0] > 0), mantle(p, t), smooth(0.16, 0.03, v))


@functools.cache
def below(x, z):
    return K.wing_uv(x, z)


def drape(p, t):
    """The shoulder cloth. Behind him its points lie on the wings and go with them."""
    k = smooth(312, 262, p[:, 2]) * smooth(5, 34, p[:, 1])
    uv = np.array([below(round(abs(q[0]), 2), round(q[2], 2)) if w > 0 else (0, 0) for q, w in zip(p, k)])
    return mix(mantle(p, t), net(uv[:, 0], np.clip(uv[:, 1], 0, 1), p[:, 0] > 0), k)


def hair(p, t):
    """One surface over six springs. They fade into each other, so that no fold tears."""
    x, y, z = p.T
    top = smooth(505, 540, z)
    front, back = smooth(-10, -50, y), smooth(35, 75, y)
    left = smooth(-46, -26, x)  # the fringe parts here
    side = 1 - front - back
    right = smooth(20, -20, x)
    share = {"hair_top": top, "hair_back": (1 - top) * back, "hair_side_l": (1 - top) * side * (1 - right), "hair_side_r": (1 - top) * side * right,
             "hair_bangs_l": (1 - top) * front * left, "hair_bangs_r": (1 - top) * front * (1 - left)}
    return mix(skull(p, t), share, 0.95 * smooth(0.12, 0.9, t))


RULES = dict(trunk=trunk, collar=collar, skirt=skirt, arm=arm, sleeve=arm, cuff=cuff, hand=hand, trousers=trousers, boot=boot, mantle=mantle, drape=drape, cape=cape, head=head, skull=skull, eyes=eyes,
             hair=hair)


def weights(move, p, t):
    return limited(RULES[move](p, t), p, move)


# Stiffness, how far it hangs, how much speed it keeps, room to the legs, and where its outer edge is: a shift and one more for each bone.
SPEC = {"skirt": (.12, .35, .86, 5, 0), "tail": (.12, .45, .88, 5, ((0, 0, 0), (7, -4, 5)))}
HAIR_SWAY = {"hair_top": .3, "hair_back": .55, "hair_side_l": .7, "hair_side_r": .7, "hair_bangs_l": .7, "hair_bangs_r": .7}
# Balls the cloth keeps clear of: place at rest, the bones that carry it, radius.
SOLIDS = [((36, 1, 152), {"thigh": .55, "pelvis": .45}, 40), ((42, 1, 126), {"thigh": .9, "pelvis": .1}, 43), ((45, 1, 102), {"thigh": .6, "calf": .4}, 45), ((45, 1, 80), {"calf": 1}, 41), ((45, 3, 50), {"calf": 1}, 31)]
NEAR_HANDS = ("Coat_Right", "Coat_Left", "Coat_Back", "Trousers", "Belt", "Tunic", "Hip_Straps")
UNDER, PANELS = "Trousers", {"Coat_Right": "skirt_", "Coat_Left": "skirt_", "Coat_Back": "tail", "Banner": "skirt_"}  # what lies on what, by which chains
BEHIND = ("Coat_Back", "Belt", "Tunic", "Hip_Straps")  # what the wings lie on
SIDEWAYS = 10  # how far a panel may swing to the side of where its thigh takes it
STRAIGHT = 4  # degrees the feet turn in from the rest pose when he moves
NARROW = 10  # how much closer the feet stand in the actions than in the rest pose
WIDER = 5  # his boots are broad, so they pass each other further apart
BOUND = {"Run": 1.16, "Sprint": 1.22}
CURL = 0.55  # his hands are half closed already
FOLDED = True
LOOSE = "cape, tunic below the belt, hair"
