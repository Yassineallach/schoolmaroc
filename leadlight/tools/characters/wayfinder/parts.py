"""Every part of the Wayfinder: its shape, its place in the file, materials, paint and how the
rig moves it."""
import numpy as np
from lib import smooth
from face import add_all, two, z_shade, CLOTH, FINE
import cloth as K
import drapery
import gold as G
import hair as R
import paint as P


def parts():
    cloth, fine = CLOTH, FINE
    out = []

    def add(name, shape, where, mats, paint, move, sub=1, keys=None):
        out.append(dict(name=name, shape=shape, where="CHARACTER/" + where, mats=mats, paint=paint, move=move, sub=sub, keys=keys))
    add_all(add, False)
    add("Hair_Cap", R.cap(), "HAIR", ["Hair_Under"], fine, "skull")
    for k, m in R.locks().items():
        add(k, m, "HAIR", ["Hair_Silver"], two(tint=P.hair, soft=1.0, reach=2, depth=0.45), k)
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
    add("Cape", drapery.cape().both(), "CAPE", ["Fabric_Ivory", "Fabric_Cape_Lining"], two(reach=14, depth=2.6), "cape")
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
