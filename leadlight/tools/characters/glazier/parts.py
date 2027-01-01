"""Every part of the Glazier: its shape, its place in the file, its papers and how the rig moves it."""
import features as F
import cloth as K
import hair as R
import leather as L


def parts():
    out = []

    def add(name, shape, where, mats, move, keys=None):
        out.append(dict(name=name, shape=shape, where="CHARACTER/" + where, mats=mats, move=move, sub=0, keys=keys, paint=None))
    add("Head", F.head(), "HEAD", ["Skin", "Skin_Shade", "Skin_Shade", "Scalp"], "head")
    add("Ears", F.ears(), "HEAD", ["Ear", "Ear_Deep"], "skull")
    two = lambda a, b: F.Paper().add(a).add(b.mirror())
    eyes = {"Blink_L": two(F.eye(shut=1), F.eye()), "Blink_R": two(F.eye(), F.eye(shut=1)), "Eyes_Wide": F.eye(wide=1).both(), "Eyes_Squint": F.eye(squint=1).both(), "Smile": F.eye(squint=.12).both()}
    # Flat eyes would cut into the face if they turned, so they stay with the head.
    add("Eyes", F.eye().both(), "HEAD", ["Ink"], "skull", eyes)
    add("Brows", F.brow().both(), "HEAD", ["Brow"], "skull", {"Brows_Up": F.brow(1).both(), "Brows_Down": F.brow(-1).both(), "Brows_Angry": F.brow(0, 1).both(), "Brows_Sad": F.brow(0, -1).both()})
    add("Mouth", F.mouth(), "HEAD", ["Lip"], "skull", {"Smile": F.mouth(smile=1), "Jaw_Open": F.mouth(jaw=1), "Pout": F.mouth(pout=1)})
    add("Hair", R.hair(), "HAIR", ["Hair", "Hair_Under"], "hair")
    add("Hands", F.hand().both(), "BODY", ["Skin"], "hand")
    add("Tunic", K.shirt(), "CLOTHING", ["Tunic"], "trunk")
    add("Front_Strip", K.front_strip(), "CLOTHING", ["Weave"], "trunk")
    right, left, back, slit = K.panels()
    add("Coat_Right", right, "CLOTHING", ["Tunic", "Tunic_Lining"], "skirt")
    add("Coat_Left", left, "CLOTHING", ["Tunic", "Tunic_Lining"], "skirt")
    add("Coat_Back", back, "CLOTHING", ["Tunic", "Tunic_Lining"], "skirt")
    add("Banner", slit, "CLOTHING", ["Slit", "Tunic_Lining"], "skirt")
    add("Collar", K.collar(), "CLOTHING", ["Collar"], "collar")
    add("Sleeves", K.sleeve().both(), "CLOTHING", ["Linen"], "sleeve")
    add("Cuffs", K.cuff().both(), "CLOTHING", ["Cuff", "Cuff_Lining"], "cuff")
    add("Trousers", K.trousers().both(), "CLOTHING", ["Trousers"], "trousers")
    add("Hood", K.cowl(), "CAPE", ["Hood"], "mantle")
    a, b = K.shoulder_cloth()
    add("Shoulder_Cloth_L", a, "CAPE", ["Mantle", "Mantle_Lining"], "drape")
    add("Shoulder_Cloth_R", b, "CAPE", ["Mantle", "Mantle_Lining"], "drape")
    add("Cape", K.wing().both(), "CAPE", ["Cape", "Cape_Lining"], "cape")
    edge = ["Leather", "Leather_Edge"]
    add("Belt", L.belt(), "ACCESSORIES", ["Belt", "Leather_Edge"], "trunk")
    add("Buckle", L.buckle(), "ACCESSORIES", ["Gold", "Belt"], "trunk")
    add("Chest_Strap", L.chest_strap(), "ACCESSORIES", edge, "trunk")
    add("Hip_Straps", L.hip_straps(), "ACCESSORIES", edge, "skirt")
    add("Boots", L.boot().both(), "FOOTWEAR", ["Boot", "Sole", "Boot_Cuff"], "boot")
    return out
