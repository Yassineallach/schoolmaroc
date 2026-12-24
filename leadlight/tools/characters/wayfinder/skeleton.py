"""Bones and weights, in reference pixels and without Blender. Every bone bends toward its `z` when
it turns about its x axis: legs, arms and spine forward, fingers toward the palm, cloth outward."""
import numpy as np
from lib import patch, smooth, unit
from weighting import (Bones, core, FWD, BACK, spine, mix, sided, chain, trunk, arm, hand, leg, shin, boot, shoe, rows, trousers, head, skull, eyes, hair, ahoge, limited,
                       finger_joints, along, SPINE, FINGERS)
import body as B
import cloth as K

CAPE = ("cape_front", "cape_front_side", "cape_side", "cape_back_side", "cape_back")
CAPE_U, CAPE_V = (0.04, 0.27, 0.5, 0.73, 0.96), (0.05, 0.2, 0.35, 0.51, 0.67, 0.84, 1.0)


def cape_points():
    """Joints of the cape, column by column, on the side of the character's left arm."""
    g = patch(K.cape_net(), len(CAPE_V), len(CAPE_U), au=np.array(CAPE_U), av=np.array(CAPE_V))
    return g.transpose(1, 0, 2)


CHAINS = {}  # chains that swing: name -> bones


def bones():
    """name -> head, tail, parent, z axis, group."""
    b = Bones()
    add, run = b.add, b.run
    core(add)
    cape = cape_points()
    for s, e in ((1, "_l"), (-1, "_r")):
        m = np.array([s, 1, 1.0])
        # Cloth that hangs over the legs starts at a bone that a driver turns with the thigh.
        add("skirt_drive" + e, (26 * s, -48, 293), (26 * s, -48, 280), "pelvis", FWD, "Secondary")
        run("skirt" + e, np.array([[26, -52, 293], [28, -57, 249], [31, -62, 206], [35, -65, 158]]) * m, "skirt_drive" + e, FWD)
        add("tail_drive" + e, (24 * s, 40, 292), (24 * s, 40, 279), "pelvis", BACK, "Secondary")
        run("tail" + e, np.array([[19, 42, 292], [28, 52, 245], [36, 60, 195], [42, 63, 140]]) * m, "tail_drive" + e, BACK)
        run("ribbon" + e, np.array([[16, 22, 427], [40, 40, 437.5], [66, 65, 415]]) * m, "spine_03", (0.3 * s, 0.5, 0.8))
        run("tassel" + e, np.array([[31, -53, 309], [31, -57, 277], [31, -58, 246]]) * m, "pelvis", FWD)
        for c, name in enumerate(CAPE):
            q = cape[c] * m
            mid = np.array([30.0 * s, 0, 0])
            z = np.array([unit(((q[k] + q[k + 1]) / 2 - mid) * [1, 1, 0]) for k in range(len(q) - 1)])
            run(name + e, q, "clavicle" + e, z)
        add("hair_side" + e, (30 * s, 0, 530), (52 * s, 6, 490), "head", (s, 0, 0.2), "Secondary")
        add("hair_bangs" + e, (8 * s, -38, 544), (30 * s, -58, 500), "head", FWD, "Secondary")
    add("skirt_drive", (0, -46, 293), (0, -46, 280), "pelvis", FWD, "Secondary")
    run("skirt_front", np.array([[0, -50, 293], [0, -57, 247], [0, -64, 200], [0, -69, 150], [0, -72, 98]]), "skirt_drive", FWD)
    add("hair_top", (0, -10, 545), (0, 35, 552), "head", (0, 0, 1), "Secondary")
    add("hair_back", (0, 40, 525), (0, 58, 470), "head", BACK, "Secondary")
    run("hair_ahoge", np.array([[0.5, -31, 547], [-5.5, -39, 566], [20, -28, 573]]), "head", (0, -1, 0), swing=False)
    CHAINS.update(b.chains)
    return b.out


def skirt_front(p, t):
    w = rows(p, [293, 247, 200, 150, 98], ["skirt_front_%02d" % k for k in (1, 2, 3, 4)])
    return mix(w, spine(p), smooth(282, 292, p[:, 2]))


def skirt_side(p, t):
    w = sided(p, lambda q: rows(q, [293, 249, 206, 158], ["skirt*_%02d" % k for k in (1, 2, 3)]))
    return mix(w, spine(p), smooth(282, 292, p[:, 2]))


def skirt_marks(p, t):
    return mix(skirt_front(p, t), skirt_side(p, t), (np.abs(p[:, 0]) > 14.6).astype(float))


def tail(p, t):
    left = smooth(-14, 14, p[:, 0])
    a = rows(p, [292, 245, 195, 140], ["tail_l_%02d" % k for k in (1, 2, 3)])
    b = rows(p, [292, 245, 195, 140], ["tail_r_%02d" % k for k in (1, 2, 3)])
    return mix(mix(b, a, left), spine(p), smooth(280, 291, p[:, 2]))


def tassel(p, t):
    w = sided(p, lambda q: rows(q, [309, 277, 246], ["tassel*_01", "tassel*_02"], 0.3))
    return mix(w, spine(p), smooth(300, 307, p[:, 2]))


def ribbon(p, t):
    w = sided(p, lambda q: chain(q, [[16, 22, 427], [40, 40, 437.5], [66, 65, 415]], ["ribbon*_01", "ribbon*_02"], [14]))
    return mix(w, collar(p, t), smooth(24, 14, np.abs(p[:, 0])))


def collar(p, t):
    k = 0.55 * smooth(408, 432, p[:, 2])
    return mix(trunk(p, t), {"neck_01": np.ones(len(p))}, k)


def mantle(p, t):
    x = np.abs(p[:, 0])
    arm = 0.62 * smooth(44, 100, x)
    w = mix({"spine_03": np.ones(len(p))}, sided(p, lambda q: {"clavicle*": np.ones(len(q))}), 0.7 * smooth(18, 52, x))
    w = mix(w, {"neck_01": np.ones(len(p))}, 0.4 * smooth(408, 425, p[:, 2]))
    return mix(w, sided(p, lambda q: {"upperarm*": np.ones(len(q))}), arm)


def cape(p, t):
    """Each point is shared by the four nearest bones of the net."""
    nv, nu = 30, 37
    k = np.arange(len(p)) % (nv * nu)
    v, u = (k // nu) / (nv - 1), (k % nu) / (nu - 1)
    left = np.arange(len(p)) < len(p) // 2
    mids = (np.array(CAPE_V[:-1]) + CAPE_V[1:]) / 2

    def hats(x, at):
        return np.array([np.interp(x, at, row) for row in np.eye(len(at))])
    a, b = hats(u, CAPE_U), hats(v, mids)
    out = {"%s%s_%02d" % (name, e, r + 1): a[c] * b[r] * on for c, name in enumerate(CAPE) for r in range(len(mids)) for e, on in (("_l", left), ("_r", ~left))}
    return mix(out, mantle(p, t), smooth(0.14, 0.03, v))


RULES = dict(trunk=trunk, waist=trunk, arm=arm, sleeve=arm, cuff=arm, hand=hand, leg=leg, trousers=trousers, shin=shin, boot=boot, shoe=shoe, skirt_front=skirt_front, skirt_side=skirt_side,
             skirt_marks=skirt_marks, tail=tail, tassel=tassel, ribbon=ribbon, collar=collar, mantle=mantle, cape=cape, head=head, skull=skull, eyes=eyes, Hair_Ahoge=ahoge,
             Hair_Top=hair("hair_top"), Hair_Back=hair("hair_back"), Hair_Side_L=hair("hair_side_l"), Hair_Side_R=hair("hair_side_r"), Hair_Bangs_L=hair("hair_bangs_l"),
             Hair_Bangs_R=hair("hair_bangs_r"))


def weights(move, p, t):
    return limited(RULES[move](p, t), p, move)


# Stiffness, how far it hangs, how much speed it keeps, room to the legs, and where its outer edge is: a shift and one more for each bone.
SPEC = {"skirt": (.10, .35, .86, 3, 0), "tail": (.10, .45, .88, 4, ((0, 0, 0), (9, -4, 6))), "tassel": (.05, .95, .92, 0, 0), "ribbon": (.22, .15, .86, 0, 0)}
HAIR_SWAY = {"hair_top": .5, "hair_back": .8, "hair_side_l": 1, "hair_side_r": 1, "hair_bangs_l": .9, "hair_bangs_r": .9, "hair_ahoge_01": 1.4, "hair_ahoge_02": 2.2}
# Round shapes the cloth keeps clear of: place at rest, the bones that carry it, radius.
SOLIDS = [((36, 4, 240), {"thigh": .45, "pelvis": .55}, 50), ((47, 5, 200), {"thigh": .85, "pelvis": .15}, 54), ((52, 4, 165), {"thigh": .75, "calf": .25}, 55), ((54, 6, 132), {"calf": .6, "thigh": .4}, 51), ((53, 8, 92), {"calf": 1}, 27), ((56, 6, 40), {"foot": 1}, 24),
          ((60, 4, 362), {"upperarm": 1}, 21), ((74, 5, 341), {"upperarm": 1}, 23), ((86, 4, 322), {"lowerarm": .6, "upperarm": .4}, 26), ((106, -2, 296), {"lowerarm": 1}, 20), ((120, -6, 268), {"hand": 1}, 13)]
NEAR_HANDS = ()  # his cape gives way instead
UNDER, PANELS, BEHIND = None, {}, ()
SIDEWAYS = 99  # how far a panel may swing to the side of where its thigh takes it
STRAIGHT = 0
NARROW = 0  # how much closer the feet stand in the actions than in the rest pose
LOOSE = "cape, skirts, tail, tassels, ribbons, hair"
