"""The bones of his loose clothes and hair, and the weights of every part."""
import numpy as np
from lib import smooth
from weighting import (Bones, core, FWD, BACK, spine, mix, sided, trunk, arm, hand, leg, shin, boot, rows, trousers, head, skull, eyes, hair, ahoge, limited, finger_joints, along, SPINE, FINGERS)
import body as B
import cloth as K
import scarf as F
from looks import under_him

CAPE = ("cape_r", "cape_m", "cape_l")  # columns of bones down the tail of the scarf
CAPE_U, CAPE_V = (0.10, 0.5, 0.90), (0.04, 0.17, 0.32, 0.47, 0.63, 0.80, 0.98)
FRONT, BANNER, TAIL = (288, 256, 225, 190), (284, 250, 217, 184, 150), (289, 257, 224, 188)
POUCH = np.array([[-61, -20, 291], [-69, -24, 262], [-76, -28, 226]], float)

CHAINS = {}  # chains that swing: name -> bones


def bones():
    """name -> head, tail, parent, z axis, group."""
    b = Bones()
    add, run = b.add, b.run
    core(add)
    down = lambda a, zs, out: np.array([K.on(a, z, out + 5 * (zs[0] - z) / 100, K.HIPS) for z in zs])
    for s, e in ((1, "_l"), (-1, "_r")):
        # Cloth that hangs over the legs starts at a bone that a driver turns with the thigh.
        # Two columns, so that a panel can bend round a raised thigh.
        p = down(0.72 * s, FRONT, 2.0)
        add("skirt_drive" + e, p[0] + [0, 3, 0], p[0] + [0, 3, -13], "pelvis", FWD, "Secondary")
        run("skirt" + e, p, "skirt_drive" + e, FWD)
        run("skirt_out" + e, down(1.28 * s, FRONT, 2.0), "skirt_drive" + e, FWD)
        p = down(2.45 * s, TAIL, 1.0)
        add("tail_drive" + e, p[0] - [0, 3, 0], p[0] + [0, -3, -13], "pelvis", BACK, "Secondary")
        run("tail" + e, p, "tail_drive" + e, BACK)
        add("hair_side" + e, (34 * s, 0, 540), (60 * s, 6, 500), "head", (s, 0, 0.2), "Secondary")
        add("hair_bangs" + e, (17 + 6 * s, -52, 550), (14 + 30 * s, -66, 512), "head", FWD, "Secondary")
    add("skirt_drive", (0, -50, 284), (0, -50, 271), "pelvis", FWD, "Secondary")
    run("skirt_front", np.array([[0, -56 - 0.05 * (284 - z), z] for z in BANNER], float), "skirt_drive", FWD)
    run("pouch", POUCH, "pelvis", (-0.8, -0.58, 0))
    for c, name in enumerate(CAPE):
        q = F.tail_at(CAPE_U[c], np.array(CAPE_V))
        run(name, q, "spine_03", BACK)
    add("hair_top", (10, -14, 558), (0, 34, 566), "head", (0, 0, 1), "Secondary")
    add("hair_back", (0, 44, 535), (0, 68, 480), "head", BACK, "Secondary")
    run("hair_ahoge", np.array([[18, -45, 552], [31, -56, 568], [25, -44, 583]], float), "head", (0, -1, 0), swing=False)
    CHAINS.update(b.chains)
    return b.out


def skirt_front(p, t):
    w = rows(p, BANNER, ["skirt_front_%02d" % k for k in (1, 2, 3, 4)])
    return mix(w, spine(p), smooth(274, 284, p[:, 2]))


def skirt_side(p, t):
    def f(q):
        turn = np.arctan2(np.abs(q[:, 0]) / np.interp(q[:, 2], K.HIPS[:, 0], K.HIPS[:, 1]), -q[:, 1] / 49)
        w = mix(rows(q, FRONT, ["skirt*_%02d" % k for k in (1, 2, 3)]), rows(q, FRONT, ["skirt_out*_%02d" % k for k in (1, 2, 3)]), smooth(0.72, 1.28, turn))
        # Its rear edge lies on the back panel and goes with it.
        return mix(w, rows(q, TAIL, ["tail*_%02d" % k for k in (1, 2, 3)]), 0.75 * smooth(1.35, 1.95, turn))
    w = sided(p, f)
    return mix(w, spine(p), smooth(278, 288, p[:, 2]))


def tail(p, t):
    # The slit is on his right, so the broad piece turns from one chain to the other near it.
    left = smooth(-34, 24, p[:, 0])
    a = rows(p, TAIL, ["tail_l_%02d" % k for k in (1, 2, 3)])
    b = rows(p, TAIL, ["tail_r_%02d" % k for k in (1, 2, 3)])
    return mix(mix(b, a, left), spine(p), smooth(278, 288, p[:, 2]))


def pouch(p, t):
    w = rows(p, POUCH[:, 2], ["pouch_01", "pouch_02"], 0.3)
    return mix(w, spine(p), smooth(284, 294, p[:, 2]))


def mantle(p, t):
    x = np.abs(p[:, 0])
    w = mix({"spine_03": np.ones(len(p))}, sided(p, lambda q: {"clavicle*": np.ones(len(q))}), 0.7 * smooth(20, 56, x))
    w = mix(w, {"neck_01": np.ones(len(p))}, 0.45 * smooth(404, 430, p[:, 2]) * smooth(66, 48, x))
    return mix(w, sided(p, lambda q: {"upperarm*": np.ones(len(q))}), 0.55 * smooth(46, 92, x))


def brooch(p, t):
    """The clasp is stiff: all of it moves as the cloth under its middle."""
    w = mantle(F.BROOCH[None], None)
    return {k: np.full(len(p), v[0]) for k, v in w.items()}


def cape(p, t):
    """The tail: each point knows its place on the sheet and is shared by the four nearest bones."""
    u, v = F.decode(t)
    mids = (np.array(CAPE_V[:-1]) + CAPE_V[1:]) / 2
    hats = lambda x, at: np.array([np.interp(x, at, row) for row in np.eye(len(at))])
    a, b = hats(u, CAPE_U), hats(v, mids)
    out = {"%s_%02d" % (name, r + 1): a[c] * b[r] for c, name in enumerate(CAPE) for r in range(len(mids))}
    return mix(out, mantle(p, t), smooth(0.13, 0.03, v))


RULES = dict(trunk=trunk, waist=trunk, arm=arm, sleeve=arm, cuff=arm, hand=hand, leg=leg, trousers=trousers, shin=shin, boot=boot, skirt_front=skirt_front, skirt_side=skirt_side, tail=tail,
             pouch=pouch, mantle=mantle, brooch=brooch, cape=cape, head=head, skull=skull, eyes=eyes, Hair_Ahoge=ahoge, Hair_Top=hair("hair_top"), Hair_Back=hair("hair_back"),
             Hair_Side_L=hair("hair_side_l"), Hair_Side_R=hair("hair_side_r"), Hair_Bangs_L=hair("hair_bangs_l"), Hair_Bangs_R=hair("hair_bangs_r"))


def weights(move, p, t):
    return limited(RULES[move](p, t), p, move)


# Stiffness, how far it hangs, how much speed it keeps, room to the legs, and where its outer edge is: a shift and one more for each bone.
SPEC = {"skirt": (.12, .35, .86, 9, 0), "tail": (.12, .45, .88, 9, ((0, 0, 0), (9, -4, 6))), "pouch": (.16, .60, .80, 16, 0)}
HAIR_SWAY = {"hair_top": .35, "hair_back": .6, "hair_side_l": .7, "hair_side_r": .7, "hair_bangs_l": .8, "hair_bangs_r": .8, "hair_ahoge_01": 1.2, "hair_ahoge_02": 1.8}
# Balls the cloth keeps clear of: place at rest, the bones that carry it, radius.
SOLIDS = [((34, 2, 240), {"thigh": .45, "pelvis": .55}, 48), ((44, 2, 200), {"thigh": .85, "pelvis": .15}, 50), ((51, 2, 165), {"thigh": .75, "calf": .25}, 50), ((55, 4, 140), {"calf": .6, "thigh": .4}, 43),
          ((62, 12, 95), {"calf": 1}, 30), ((70, 8, 40), {"foot": 1}, 28)]
SOLIDS = [(tuple(under_him(p)), by, r) for p, by, r in SOLIDS]
NEAR_HANDS = ("Pouch", "Coat_Front", "Coat_Back", "Banner", "Trousers", "Belts", "Shirt", "Vest")
UNDER, PANELS = "Trousers", {"Coat_Front": "skirt_", "Coat_Back": "tail", "Banner": "skirt_front"}  # what lies on what, by which chains
BEHIND = ("Coat_Back", "Belts", "Vest")  # what the tail of the scarf lies on
SIDEWAYS = 10  # how far a panel may swing to the side of where its thigh takes it
STRAIGHT = 7  # degrees the feet turn in from the rest pose when he moves
NARROW = 16  # how much closer the feet stand in the actions than in the rest pose
LOOSE = "tail of the scarf, coat, banner, pouch, hair"
