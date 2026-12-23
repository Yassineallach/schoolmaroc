"""Bones and weights, in reference pixels and without Blender. Every bone bends toward its `z` when
it turns about its x axis: legs, arms and spine forward, fingers toward the palm, cloth outward."""
import numpy as np
from lib import patch, smooth, unit
import body as B
import cloth as K

FWD, BACK = (0, -1, 0), (0, 1, 0)
SPINE = {"pelvis": 215, "spine_01": 295, "spine_02": 331, "spine_03": 366, "neck_01": 403, "head": 432}
FINGERS = {5: "thumb", 1: "index", 2: "middle", 3: "ring", 4: "pinky"}
CAPE_U, CAPE_V = (0.07, 0.5, 0.93), (0.05, 0.26, 0.46, 0.65, 0.83, 1.0)


def finger_joints():
    """Four points for each finger of the left hand, from the loops of its mesh."""
    h, _ = B.hand()
    p, t = h.all(), h.tags()
    out = {}
    for k, name in FINGERS.items():
        at = {}
        for seg, f in ((0, .45), (0, .88), (1, .12), (1, .8), (2, .14), (2, .6), (2, .93)):
            q = p[np.abs(t - (k + (seg + f) / 3.001)) < 1e-3]
            at[seg, f] = q.mean(0)
        a = at[0, .45] - (at[0, .88] - at[0, .45]) * (.45 / .43)
        out[name] = [a, (at[0, .88] + at[1, .12]) / 2, (at[1, .8] * .41 + at[2, .14] * .59), at[2, .93] + unit(at[2, .93] - at[2, .6]) * 1.5]
    return out


def cape_points():
    """Joints of the cape, column by column, on the side of the character's left arm."""
    g = patch(K.cape_net(), len(CAPE_V), 3, au=np.array(CAPE_U), av=np.array(CAPE_V))
    return g.transpose(1, 0, 2)


CHAINS = {}  # chains that swing: name -> bones


def bones():
    """name -> head, tail, parent, z axis, group."""
    out = {}

    def add(name, head, tail, parent, z, group="Body"):
        out[name] = (np.asarray(head, float), np.asarray(tail, float), parent, np.asarray(z, float), group)

    def run(name, pts, parent, z, group="Secondary", swing=True):
        names = ["%s_%02d" % (name, k + 1) for k in range(len(pts) - 1)]
        for k, n in enumerate(names):
            add(n, pts[k], pts[k + 1], parent if k == 0 else names[k - 1], z[k] if np.ndim(z) == 2 else z, group)
        if swing:
            CHAINS[name] = names
        return names
    add("root", (0, 0, 0), (0, 0, 30), None, FWD)
    y = {"pelvis": 2, "spine_01": 1, "spine_02": 0, "spine_03": -1, "neck_01": 1, "head": -2}
    names = list(SPINE)
    for a, b in zip(names, names[1:] + [None]):
        tail = (0, y[b], SPINE[b]) if b else (0, -4, 520)
        add(a, (0, y[a], SPINE[a]), tail, "root" if a == "pelvis" else names[names.index(a) - 1], FWD)
    fj = finger_joints()
    palm = -unit(np.array([0.80, 0.25, 0.46]))
    cape = cape_points()
    for s, e in ((1, "_l"), (-1, "_r")):
        m = np.array([s, 1, 1.0])
        add("eye" + e, (13.7 * s, -26.6, 473.6), (13.7 * s, -56, 473.6), "head", (0, 0, 1), "Face")
        add("clavicle" + e, B.CLAV * m, B.SHOULDER * m, "spine_03", FWD)
        add("upperarm" + e, B.SHOULDER * m, B.ELBOW * m, "clavicle" + e, FWD)
        add("lowerarm" + e, B.ELBOW * m, B.WRIST * m, "upperarm" + e, FWD)
        add("hand" + e, B.WRIST * m, (B.WRIST + B.HAND * 18) * m, "lowerarm" + e, palm * m)
        for f, j in fj.items():
            z = palm if f != "thumb" else unit(np.array([-0.5, 0.35, -0.7]))
            for k in range(3):
                add("%s_%02d%s" % (f, k + 1, e), j[k] * m, j[k + 1] * m, "hand" + e if k == 0 else "%s_%02d%s" % (f, k, e), z * m, "Fingers")
        add("thigh" + e, B.HIP * m, B.KNEE * m, "pelvis", FWD)
        add("calf" + e, B.KNEE * m, B.ANKLE * m, "thigh" + e, FWD)
        add("foot" + e, B.ANKLE * m, B.BALL * m, "calf" + e, (0, 0, 1))
        add("ball" + e, B.BALL * m, B.TOE * m, "foot" + e, (0, 0, 1))
        # Cloth that hangs over the legs starts at a bone that a driver turns with the thigh.
        add("skirt_drive" + e, (26 * s, -48, 293), (26 * s, -48, 280), "pelvis", FWD, "Secondary")
        run("skirt" + e, np.array([[26, -52, 293], [28, -57, 249], [31, -62, 206], [35, -65, 158]]) * m, "skirt_drive" + e, FWD)
        add("tail_drive" + e, (24 * s, 40, 292), (24 * s, 40, 279), "pelvis", BACK, "Secondary")
        run("tail" + e, np.array([[19, 42, 292], [28, 52, 245], [36, 60, 195], [42, 63, 140]]) * m, "tail_drive" + e, BACK)
        run("ribbon" + e, np.array([[16, 22, 427], [40, 40, 437.5], [66, 65, 415]]) * m, "spine_03", (0.3 * s, 0.5, 0.8))
        run("tassel" + e, np.array([[31, -53, 309], [31, -57, 277], [31, -58, 246]]) * m, "pelvis", FWD)
        for c, name in enumerate(("cape_front", "cape_side", "cape_back")):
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
    return out


# ---- weights: each takes points and tags and gives bone -> weight ----

def spine(p):
    names = list(SPINE)[:4]
    z, w, rest = p[:, 2], {}, 1.0
    for n, nxt in zip(names, names[1:] + [None]):
        up = smooth(SPINE[nxt] - 15, SPINE[nxt] + 15, z) if nxt else 0
        w[n] = rest * (1 - up)
        rest = rest * up
    return w


def mix(a, b, t):
    out = {k: v * (1 - t) for k, v in a.items()}
    for k, v in b.items():
        out[k] = out.get(k, 0) + v * t
    return out


def sided(p, f):
    """Splits a rule for the left side over both sides of the body."""
    out = {}
    for s, e in ((1, "_l"), (-1, "_r")):
        on = (p[:, 0] * s > 0).astype(float)
        for k, v in f(p * [s, 1, 1]).items():
            n = k.replace("*", e)
            out[n] = out.get(n, 0) + v * on
    return out


def along(p, pts):
    """Length along a path of points at the place nearest to p, and the length at each point."""
    best, at, start, ends = np.full(len(p), 1e9), np.zeros(len(p)), 0.0, [0.0]
    for a, b in zip(pts[:-1], pts[1:]):
        d = b - a
        n = np.linalg.norm(d)
        t = (p - a) @ d / n ** 2
        t = np.clip(t, 0, 1)
        r = np.linalg.norm(p - a - t[:, None] * d, axis=1)
        at = np.where(r < best, start + t * n, at)
        best = np.minimum(best, r)
        start += n
        ends.append(start)
    return at, ends


def chain(p, pts, names, blend):
    s, ends = along(p, np.asarray(pts, float))
    out, rest = {}, np.ones(len(p))
    for k, n in enumerate(names):
        up = smooth(ends[k + 1] - blend[k], ends[k + 1] + blend[k], s) if k + 1 < len(names) else 0
        out[n] = rest * (1 - up)
        rest = rest * up
    return out


def trunk(p, t):
    w = spine(p)
    side = 0.55 * smooth(26, 42, np.abs(p[:, 0])) * smooth(366, 388, p[:, 2])
    return mix(w, sided(p, lambda q: {"clavicle*": np.ones(len(q))}), side)


def arm(p, t):
    f = lambda q: chain(q, [B.CLAV, B.SHOULDER, B.ELBOW, B.WRIST, B.WRIST + B.HAND * 20], ["clavicle*", "upperarm*", "lowerarm*", "hand*"], [9, 15, 9])
    return sided(p, f)


def hand(p, t):
    def f(q):
        d = (q - B.WRIST) @ B.HAND
        w = smooth(-9, 5, d)
        return {"hand*": w, "lowerarm*": 1 - w}
    out = sided(p, f)
    for k, name in FINGERS.items():
        on = (np.floor(t + 1e-4) == k)
        a = (t - k) * 3.001
        one = np.abs(t - k) < 1e-4  # nails carry the number alone
        w = {"%s_01*" % name: 1 - smooth(.78, 1.22, a), "%s_02*" % name: smooth(.78, 1.22, a) * (1 - smooth(1.76, 2.2, a)), "%s_03*" % name: smooth(1.76, 2.2, a)}
        for n, v in w.items():
            v = np.where(one, 1.0 if "_03" in n else 0.0, v)
            for s, e in ((1, "_l"), (-1, "_r")):
                out[n.replace("*", e)] = v * on * (p[:, 0] * s > 0)
    root = np.floor(t + 1e-4) > 0
    for n in ("hand_l", "hand_r", "lowerarm_l", "lowerarm_r"):
        out[n] = out[n] * ~root
    return out


def leg(p, t):
    f = lambda q: chain(q, [B.HIP + [0, 0, 40], B.HIP, B.KNEE, B.ANKLE, B.BALL], ["pelvis", "thigh*", "calf*", "foot*"], [14, 16, 9])
    return sided(p, f)


def trousers(p, t):
    x, z = p[:, 0], p[:, 2]
    left = smooth(-9, 9, x)
    calf = smooth(B.KNEE[2] + 30, B.KNEE[2] - 26, z)
    legs = {"thigh_l": left * (1 - calf), "thigh_r": (1 - left) * (1 - calf), "calf_l": left * calf, "calf_r": (1 - left) * calf}
    # The seat follows both legs a little, so that it neither tears nor stands still.
    on = smooth(262, 186, z)
    return mix(spine(p), legs, on)


def shin(p, t):
    return sided(p, lambda q: {"calf*": np.ones(len(q))})


def boot(p, t):
    def f(q):
        w = smooth(58, 42, q[:, 2])
        d = unit((B.TOE - B.ANKLE) * [1, 1, 0])
        b = smooth(26, 42, (q - B.ANKLE) @ d) * smooth(40, 30, q[:, 2])
        return {"calf*": 1 - w, "foot*": w * (1 - b), "ball*": w * b}
    return sided(p, f)


def shoe(p, t):
    def f(q):
        d = unit((B.TOE - B.ANKLE) * [1, 1, 0])
        b = smooth(24, 46, (q - B.ANKLE) @ d)
        c = 0.4 * smooth(44, 60, q[:, 2])
        return {"calf*": c * (1 - b), "foot*": (1 - c) * (1 - b), "ball*": b}
    return sided(p, f)


def rows(p, zs, names, blend=0.5):
    """Weights down a hanging chain by height. Blends over half a bone on both sides of a joint."""
    z = p[:, 2]
    out, rest = {}, np.ones(len(p))
    for k, n in enumerate(names):
        if k + 1 < len(names):
            h = min(zs[k] - zs[k + 1], zs[k + 1] - zs[k + 2]) * blend
            up = smooth(zs[k + 1] + h, zs[k + 1] - h, z)
        else:
            up = 0
        out[n] = rest * (1 - up)
        rest = rest * up
    return out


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
    nv, nu = 30, 37
    n = nv * nu
    k = np.arange(len(p)) % n
    v, u = (k // nu) / (nv - 1), (k % nu) / (nu - 1)
    left = np.arange(len(p)) < len(p) // 2
    out = {}
    cols = ("cape_front", "cape_side", "cape_back")
    a = [1 - smooth(CAPE_U[0], CAPE_U[1], u), None, smooth(CAPE_U[1], CAPE_U[2], u)]
    a[1] = 1 - a[0] - a[2]
    zs = CAPE_V
    for c, name in enumerate(cols):
        rest = np.ones(len(p))
        for r in range(5):
            if r < 4:
                h = (zs[r + 2] - zs[r]) * 0.25
                up = smooth(zs[r + 1] - h, zs[r + 1] + h, v)
            else:
                up = 0
            w = rest * (1 - up) * a[c]
            rest = rest * up
            for e, on in (("_l", left), ("_r", ~left)):
                out["%s%s_%02d" % (name, e, r + 1)] = w * on
    return mix(out, mantle(p, t), smooth(0.24, 0.04, v))


def head(p, t):
    up = np.maximum(smooth(420, 438, p[:, 2]), smooth(-22, -32, p[:, 1]) * smooth(424, 430, p[:, 2]))
    low = smooth(412, 398, p[:, 2])
    w = {"neck_01": np.ones(len(p))}
    return mix(mix(w, {"spine_03": np.ones(len(p))}, low), {"head": np.ones(len(p))}, up)


def skull(p, t):
    return {"head": np.ones(len(p))}


def eyes(p, t):
    return sided(p, lambda q: {"eye*": np.ones(len(q))})


def hair(bone):
    def f(p, t):
        return mix(skull(p, t), {bone: np.ones(len(p))}, 0.95 * smooth(0.12, 0.8, t))
    return f


def ahoge(p, t):
    return mix(mix(skull(p, t), {"hair_ahoge_01": np.ones(len(p))}, smooth(0.0, 0.25, t)), {"hair_ahoge_02": np.ones(len(p))}, smooth(0.3, 0.75, t))


RULES = dict(trunk=trunk, waist=trunk, arm=arm, sleeve=arm, cuff=arm, hand=hand, leg=leg, trousers=trousers, shin=shin, boot=boot, shoe=shoe, skirt_front=skirt_front, skirt_side=skirt_side,
             skirt_marks=skirt_marks, tail=tail, tassel=tassel, ribbon=ribbon, collar=collar, mantle=mantle, cape=cape, head=head, skull=skull, eyes=eyes, Hair_Ahoge=ahoge,
             Hair_Top=hair("hair_top"), Hair_Back=hair("hair_back"), Hair_Side_L=hair("hair_side_l"), Hair_Side_R=hair("hair_side_r"), Hair_Bangs_L=hair("hair_bangs_l"),
             Hair_Bangs_R=hair("hair_bangs_r"))


def weights(move, p, t):
    """At most four bones for a point, adding up to one."""
    w = RULES[move](p, t)
    names = sorted(w)
    a = np.stack([np.broadcast_to(w[n], len(p)) for n in names], 1).astype(float)
    if a.shape[1] > 4:
        cut = np.sort(a, 1)[:, -4][:, None]
        a = np.where(a >= cut, a, 0)
    a[a < 0.004] = 0
    s = a.sum(1, keepdims=True)
    assert s.min() > 0.5, move
    return names, a / s
