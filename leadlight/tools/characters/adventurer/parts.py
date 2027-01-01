"""Every part of the Adventurer: its shape, its place in the file, materials, paint and how the rig moves it."""
import numpy as np
from lib import smooth
from face import add_all, lock_paint, two, z_shade, CLOTH, FINE
import cloth as K
import hair as R
import leather as L
import scarf as F
from looks import under_him


def parts():
    out = []

    def add(name, shape, where, mats, paint, move, sub=1, keys=None):
        if move in ("trousers", "shin", "boot"):
            shape.v = [under_him(shape.all(), move != "trousers")]
        out.append(dict(name=name, shape=shape, where="CHARACTER/" + where, mats=mats, paint=paint, move=move, sub=sub, keys=keys))
    add_all(add, True, "Fabric_Slate", 300)
    add("Hair_Cap", R.cap(), "HAIR", ["Hair_Under"], FINE, "skull")
    for k, m in R.locks().items():
        add(k, m, "HAIR", ["Hair_Brown"], lock_paint, k)
    add("Shirt", K.shirt(), "CLOTHING", ["Fabric_Cream", "Fabric_Tan"], two(reach=4, depth=1.0), "trunk")
    add("Shirt_Sleeves", K.sleeve().both(), "CLOTHING", ["Fabric_Cream", "Fabric_Tan"], two(reach=4, depth=1.3), "sleeve")
    add("Vest", K.vest(), "CLOTHING", ["Fabric_Blue", "Fabric_Tan"], two(shade=z_shade(330, 372, 0.25), reach=4), "trunk")
    add("Vest_Sleeves", K.cap_sleeve().both(), "CLOTHING", ["Fabric_Blue", "Fabric_Tan"], two(reach=4), "sleeve")
    front, back = K.coat()
    add("Coat_Front", front, "CLOTHING", ["Fabric_Blue", "Fabric_Tan"], two(shade=z_shade(288, 262, -0.4), reach=4), "skirt_side")
    add("Coat_Back", back, "CLOTHING", ["Fabric_Blue", "Fabric_Tan"], two(reach=4), "tail")
    add("Banner", K.banner(), "CLOTHING", ["Fabric_Red", "Fabric_Rust", "Fabric_Emblem"], FINE, "skirt_front")
    add("Trousers", K.trousers(), "CLOTHING", ["Fabric_Slate"], two(shade=lambda m: 0.4 * smooth(26, 4, np.abs(m.all()[:, 0])) * smooth(205, 170, m.all()[:, 2]) + 0.3 * smooth(134, 118, m.all()[:, 2]), reach=8, depth=2.0), "trousers")
    add("Scarf", F.folds(), "CAPE", ["Fabric_Red"], two(reach=5, depth=1.3), "mantle")
    add("Scarf_Tail", F.tail(), "CAPE", ["Fabric_Red", "Fabric_Red_Dark", "Fabric_Emblem"], two(reach=6, depth=1.6), "cape")
    add("Brooch", F.brooch(), "ACCESSORIES", ["Bronze"], two(reach=2, depth=0.6), "brooch", 1)
    belt = ["Leather_Belt", "Leather_Cuff", "Bronze", "Fabric_Tan"]
    small = two(reach=2, depth=0.6)
    add("Belts", L.belts(), "ACCESSORIES", belt, two(reach=2, depth=2.5), "waist", 1)
    add("Shoulder_Strap", L.strap(), "ACCESSORIES", belt, small, "trunk", 1)
    add("Pouch", L.pouch(), "ACCESSORIES", belt, two(reach=3, depth=2.6), "pouch", 1)
    add("Gloves", L.glove().both(), "ACCESSORIES", ["Leather_Glove", "Leather_Cuff", "Bronze"], two(reach=3, depth=0.9), "hand", 2)
    add("Glove_Cuffs", L.cuff().both(), "ACCESSORIES", ["Leather_Glove", "Leather_Cuff", "Bronze"], small, "cuff", 1)
    boot = ["Leather_Boot", "Leather_Cuff", "Bronze", "Leather_Sole"]
    add("Boots", L.boot().both(), "FOOTWEAR", boot, two(reach=4, depth=1.2), "boot")
    add("Boot_Cuffs", L.boot_cuff().both(), "FOOTWEAR", boot, two(reach=3, depth=1.0), "shin")
    add("Boot_Straps", L.boot_straps().both(), "FOOTWEAR", boot, small, "boot")
    return out
