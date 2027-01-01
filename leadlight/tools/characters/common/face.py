"""The parts that every character has: head, eyes, brows and the plain body, with their expressions."""
import numpy as np
from lib import Mesh, smooth
from looks import EYE, IRIS, GLINT, LID
import body as B
import head as H
import paint as P


def halves(make, left, right):
    return Mesh().add(make(**left)).add(make(**right).mirror())


def lash_keys():
    f = lambda a, b: halves(H.lashes, a, b)
    return {"Blink_L": f(dict(shut=1), {}), "Blink_R": f({}, dict(shut=1)), "Eyes_Wide": f(dict(wide=1), dict(wide=1)), "Eyes_Squint": f(dict(squint=1), dict(squint=1))}


def head_keys():
    h = H.head
    return {"Blink_L": h(shut=(1, 0)), "Blink_R": h(shut=(0, 1)), "Eyes_Wide": h(wide=1), "Eyes_Squint": h(squint=1), "Jaw_Open": h(jaw=1), "Smile": h(smile=1), "Pout": h(pout=1),
            "Cheeks_Puff": h(puff=1)}


def brow_keys():
    f = lambda **k: H.brow(**k).both()
    return {"Brows_Up": f(lift=1), "Brows_Down": f(lift=-1), "Brows_Angry": f(tilt=1), "Brows_Sad": f(tilt=-1)}


def two(shade=None, tint=None, soft=1.0, reach=5, depth=1.6):
    """Paint: cavity shade times soft, and a tint."""
    def f(m):
        s = np.clip(P.shade(m, reach, depth), 0, 1) * soft
        if shade is not None:
            s = np.clip(s + shade(m), 0, 1)
        t = tint(m) if tint is not None else np.clip(-P.shade(m, reach, depth), 0, 1) * 0.8
        return s, np.clip(t, 0, 1)
    return f


def lock_paint(m):
    """Dark at the roots and between strands. The tips stay clean."""
    s, t = two(tint=P.hair, reach=2, depth=0.45)(m)
    return s * (1 - smooth(0.6, 0.9, m.tags())), t


def z_shade(z0, z1, k):
    """A soft darker tone toward z0."""
    return lambda m: k * smooth(z1, z0, m.all()[:, 2])


SKIN = two(tint=P.skin, soft=0.35, reach=4)
CLOTH = two(soft=1.0, reach=6, depth=1.3)
FINE = two(soft=0.9, reach=3, depth=0.5)


def glints():
    """The lights in the eyes. Each is a place from the middle of the iris and a size, left eye then right."""
    m = Mesh()
    for (lx, lz), (rx, rz), a, b in GLINT:
        m.add(H.disc(a, b, .8, (lx, lz), 3, 12)).add(H.disc(a, b, .8, (rx, rz), 3, 12).mirror())
    return m


def add_all(add, skin_arms, legs="Fabric_Undershirt", waist=0):
    rx, rz, px, pz, pup = IRIS
    add("Head", H.head(), "HEAD", ["Skin", "Mouth_Inside"], SKIN, "head", keys=head_keys())
    add("Ears", H.ear().both(), "HEAD", ["Skin"], two(tint=P.ear, soft=0.5, reach=3, depth=1.0), "skull")
    add("Teeth_And_Tongue", H.teeth_and_tongue(), "HEAD", ["Teeth", "Mouth_Inside"], FINE, "skull", 0)
    add("Brows", H.brow().both(), "HEAD", ["Brow"], FINE, "skull", keys=brow_keys())
    add("Eyeballs", H.eyeball().both(), "EYES", ["Eye_White"], lambda m: (0.75 * smooth(EYE[1] + 4 * LID, EYE[1] + 10 * LID, m.all()[:, 2]), 0 * m.tags()), "eyes", 0)
    add("Irises", H.disc(rx, rz, .25, rings=9, n=48).both(), "EYES", ["Eye_Iris"], lambda m: P.iris(m, EYE, rx, rz), "eyes", 0)
    add("Pupils", H.disc(px, pz, .5, (0, pup)).both(), "EYES", ["Eye_Pupil"], FINE, "eyes", 0)
    add("Eye_Highlights", glints(), "EYES", ["Eye_Highlight"], FINE, "skull", 0)
    add("Eyelashes", H.lashes().both(), "EYES", ["Lash"], FINE, "skull", keys=lash_keys())
    add("Body_Trunk", B.trunk(waist), "BODY", ["Fabric_Undershirt", legs][:2 if waist else 1], CLOTH, "trunk")
    add("Body_Arms", B.arm().both(), "BODY", ["Skin" if skin_arms else "Fabric_Undershirt"], two(tint=lambda m: 0 * m.tags() + 0.1, soft=0.4) if skin_arms else CLOTH, "arm")
    add("Body_Legs", B.leg().both(), "BODY", [legs], CLOTH, "leg")
    h, n = B.hand()
    add("Hands", h.both(), "BODY", ["Skin"], two(tint=P.hand, soft=0.45, reach=3, depth=1.0), "hand", 2)
    add("Fingernails", n.both(), "BODY", ["Nail"], FINE, "hand")
