"""How much of the Wayfinder goes into the game version."""

HIDDEN = {"Body_Trunk", "Body_Arms", "Body_Legs"}  # nothing of the base layer shows
LINED = "Cape"
KEEP = {  # share of the triangles that stays
    "Hair_": 0.26, "Cape": 0.42, "Cape_Mantle": 0.32, "Cape_Band": 0.4, "Sleeves": 0.3, "Trousers": 0.7, "Trouser_Cuffs": 0.3, "Robe_": 0.32, "Sash": 0.4, "Shoes": 0.35, "Tunic": 0.2, "Undershirt_Collar": 0.3,
    "Neck_Ribbons": 0.5, "Irises": 0.7, "Pupils": 0.5, "Eyeballs": 0.4, "Ears": 0.8, "Teeth": 0.6, "Sash_Tassels": 0.6, "Boot_Shafts": 0.8, "Cape_Plaque": 0.6, "Sleeve_Cuffs": 0.7}
ORNAMENTS = 0.36
# Texture room: the face and the eyes get more, linings and soles less.
ROOM = {"Head": 1.7, "Brows": 1.4, "Eyelashes": 1.4, "Irises": 3.0, "Pupils": 0.6, "Eye_Highlights": 0.4, "Eyeballs": 0.5, "Ears": 1.2, "Hands": 1.2, "Teeth_And_Tongue": 0.5, "Hair_Cap": 0.35, "Tunic": 0.6}
