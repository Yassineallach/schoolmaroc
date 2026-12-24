"""Every part of the Wayfinder: its shape, its place in the file, materials, paint and how the
rig moves it."""
import numpy as np
from lib import Mesh, smooth
import body as B
import cloth as K
import drape
import gold as G
import hair as R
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


def iris(m):
    d, g = P.iris(m, H.EYE, 6.7, 8.8)
    return d, g


def two(shade=None, tint=None, soft=1.0, reach=5, depth=1.6):
    """Paint: cavity shade times soft, and a tint."""
    def f(m):
        s = np.clip(P.shade(m, reach, depth), 0, 1) * soft
        if shade is not None:
            s = np.clip(s + shade(m), 0, 1)
        t = tint(m) if tint is not None else np.clip(-P.shade(m, reach, depth), 0, 1) * 0.8
        return s, np.clip(t, 0, 1)
    return f


def z_shade(z0, z1, k):
    """A soft darker tone toward z0."""
    return lambda m: k * smooth(z1, z0, m.all()[:, 2])


def parts(kinds=None):
    skin = two(tint=P.skin, soft=0.35, reach=4)
    cloth = two(soft=1.0, reach=6, depth=1.3)
    fine = two(soft=0.9, reach=3, depth=0.5)
    out = []

    def add(name, shape, where, mats, paint, move, sub=1, keys=None):
        out.append(dict(name=name, shape=shape, where="CHARACTER/" + where, mats=mats, paint=paint, move=move, sub=sub, keys=keys))
    add("Head", H.head(), "HEAD", ["Skin", "Mouth_Inside"], skin, "head", keys=head_keys())
    add("Ears", H.ear().both(), "HEAD", ["Skin"], two(tint=P.ear, soft=0.5, reach=3, depth=1.0), "skull")
    add("Teeth_And_Tongue", H.teeth_and_tongue(), "HEAD", ["Teeth", "Mouth_Inside"], fine, "skull", 0)
    add("Brows", H.brow().both(), "HEAD", ["Brow"], fine, "skull", keys=brow_keys())
    add("Eyeballs", H.eyeball().both(), "EYES", ["Eye_White"], lambda m: (0.75 * smooth(478, 484, m.all()[:, 2]), 0 * m.tags()), "eyes", 0)
    add("Irises", H.disc(6.7, 8.8, .25, rings=9, n=48).both(), "EYES", ["Eye_Iris"], iris, "eyes", 0)
    add("Pupils", H.disc(3.0, 4.2, .5, (0, .6)).both(), "EYES", ["Eye_Pupil"], fine, "eyes", 0)
    hi = Mesh().add(H.disc(1.45, 1.75, .8, (-2.3, 3.1), 3, 12)).add(H.disc(1.45, 1.75, .8, (2.3, 3.1), 3, 12).mirror())
    hi.add(H.disc(0.65, 0.75, .8, (2.0, -3.9), 3, 10)).add(H.disc(0.65, 0.75, .8, (-2.0, -3.9), 3, 10).mirror())
    add("Eye_Highlights", hi, "EYES", ["Eye_Highlight"], fine, "skull", 0)
    add("Eyelashes", H.lashes().both(), "EYES", ["Lash"], fine, "skull", keys=lash_keys())
    add("Hair_Cap", R.cap(), "HAIR", ["Hair_Under"], fine, "skull")
    for k, m in R.locks().items():
        add(k, m, "HAIR", ["Hair_Silver"], two(tint=P.hair, soft=1.0, reach=2, depth=0.45), k)
    add("Body_Trunk", B.trunk(), "BODY", ["Fabric_Undershirt"], cloth, "trunk")
    add("Body_Arms", B.arm().both(), "BODY", ["Fabric_Undershirt"], cloth, "arm")
    add("Body_Legs", B.leg().both(), "BODY", ["Fabric_Undershirt"], cloth, "leg")
    h, n = B.hand()
    add("Hands", h.both(), "BODY", ["Skin"], two(tint=P.hand, soft=0.45, reach=3, depth=1.0), "hand", 2)
    add("Fingernails", n.both(), "BODY", ["Nail"], fine, "hand")
    add("Tunic", K.tunic(), "CLOTHING", ["Fabric_Gray"], cloth, "trunk")
    add("Undershirt_Collar", K.inner_collar(), "CLOTHING", ["Fabric_Undershirt", "Fabric_Navy"], fine, "trunk")
    add("Robe_Front", K.front_panel(), "CLOTHING", ["Fabric_White"], fine, "trunk")
    add("Robe_Straps", K.straps(), "CLOTHING", ["Fabric_Gold"], fine, "trunk")
    add("Robe_Collar", K.gold_collar(), "CLOTHING", ["Fabric_Gold", "Fabric_Navy"], fine, "collar")
    add("Sleeves", K.sleeve().both(), "CLOTHING", ["Fabric_White"], two(shade=z_shade(286, 312, 0.35), reach=6, depth=1.1), "sleeve")
    add("Sleeve_Cuffs", K.cuff().both(), "CLOTHING", ["Fabric_White", "Fabric_Gold", "Fabric_Navy"], fine, "cuff")
    add("Sash", K.belt(), "CLOTHING", ["Fabric_Navy", "Fabric_Gold"], two(reach=3, depth=0.7), "waist")
    white, gold = K.skirt_front()
    add("Robe_Skirt_White", white, "CLOTHING", ["Fabric_White"], fine, "skirt_front")
    add("Robe_Skirt_Gold", gold, "CLOTHING", ["Fabric_Gold"], fine, "skirt_side")
    add("Robe_Tail", K.coat_tail(), "CLOTHING", ["Fabric_White", "Fabric_Gray"], two(reach=3, depth=1.0, soft=0.6), "tail")
    add("Trousers", K.trousers(), "CLOTHING", ["Fabric_Gray"], two(shade=lambda m: 0.45 * smooth(26, 4, np.abs(m.all()[:, 0])) * smooth(200, 160, m.all()[:, 2]) + 0.35 * smooth(124, 106, m.all()[:, 2]), reach=8, depth=2.0), "trousers")
    add("Trouser_Cuffs", K.leg_cuff().both(), "CLOTHING", ["Fabric_Gray"], fine, "shin")
    add("Cape", drape.cape().both(), "CAPE", ["Fabric_Ivory", "Fabric_Cape_Lining"], two(reach=14, depth=2.6), "cape")
    add("Cape_Mantle", K.mantle(), "CAPE", ["Fabric_Ivory", "Fabric_Cape_Lining"], two(reach=5, depth=0.9), "mantle")
    add("Cape_Band", K.shoulder_band(), "CAPE", ["Fabric_Gold"], cloth, "mantle")
    add("Cape_Plaque", K.back_plaque(), "CAPE", ["Fabric_Gold"], fine, "mantle")
    add("Neck_Ribbons", K.neck_wings(), "CAPE", ["Fabric_Gold"], fine, "ribbon")
    metal = ["Gold_Polished", "Fabric_Navy"]
    orn = two(reach=2, depth=0.45)
    for name, make, move in (("Chest_Ornament", G.chest, "trunk"), ("Cape_Buttons", G.buttons, "trunk"), ("Sash_Ornament", G.belt, "waist"), ("Strap_Embroidery", G.straps, "trunk"),
                             ("Band_Embroidery", G.band, "mantle"), ("Plaque_Embroidery", G.plaque, "mantle"), ("Collar_Embroidery", G.collar_marks, "collar"), ("Boot_Ornaments", G.boots, "boot"),
                             ("Sash_Tassels", G.tassels, "tassel")):
        add(name, make(), "ACCESSORIES", metal, orn, move, 0 if name != "Sash_Tassels" else 1)
    add("Skirt_Embroidery", G.skirt(), "ACCESSORIES", metal, orn, "skirt_marks", 0)
    add("Shoes", K.shoe().both(), "FOOTWEAR", ["Leather_White", "Fabric_Gold", "Sole_Rubber", "Sole_Tread"], two(reach=4, depth=1.0), "shoe")
    add("Boot_Shafts", K.shaft().both(), "FOOTWEAR", ["Fabric_Gold"], two(shade=z_shade(62, 40, 0.3), reach=4), "boot")
    return out
