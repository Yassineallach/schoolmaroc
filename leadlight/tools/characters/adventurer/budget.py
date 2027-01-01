"""How much of the Adventurer goes into the game version."""

HIDDEN = {"Body_Trunk", "Body_Legs"}  # nothing of the base layer shows but the arms
LINED = "Scarf_Tail"
KEEP = {  # share of the triangles that stays
    "Hair_": 0.25, "Scarf": 0.2, "Scarf_Tail": 0.25, "Shirt": 0.13, "Shirt_Sleeves": 0.45, "Vest": 0.28, "Vest_Sleeves": 0.3, "Coat_": 0.36, "Banner": 0.3, "Trousers": 0.34, "Boots": 0.28, "Boot_Cuffs": 0.26,
    "Gloves": 0.7, "Irises": 0.7, "Pupils": 0.5, "Eyeballs": 0.4, "Ears": 0.8, "Teeth": 0.6, "Body_Arms": 0.8}
ORNAMENTS = 0.28
# Texture room: the face and the eyes get more, linings and soles less.
ROOM = {"Head": 1.8, "Brows": 1.4, "Eyelashes": 1.4, "Irises": 3.0, "Pupils": 0.6, "Eye_Highlights": 0.4, "Eyeballs": 0.5, "Ears": 1.2, "Hands": 1.2, "Teeth_And_Tongue": 0.5, "Hair_Cap": 0.35, "Shirt": 0.7}
