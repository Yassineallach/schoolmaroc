"""Colours of the Adventurer's materials, by family."""

# colour, shade, tint, roughness, metal, weave (threads for each pixel), sheen, subsurface
TABLE = {
    "FABRICS": {
        "Fabric_Red": ("ab2c2a", "581416", "c94a43", 0.82, 0, 0.8, 0.25, 0),
        "Fabric_Red_Dark": ("7d2124", "3f0f14", "98302f", 0.88, 0, 0.8, 0.15, 0),
        "Fabric_Blue": ("415264", "202a36", "647687", 0.85, 0, 0.9, 0.2, 0),
        "Fabric_Cream": ("dcc7a9", "94775a", "efe0c8", 0.86, 0, 0.9, 0.2, 0),
        "Fabric_Emblem": ("e6bf9c", "b98766", "f2d3b4", 0.8, 0, 0.9, 0.1, 0),
        "Fabric_Slate": ("3b3b45", "1d1c24", "575866", 0.86, 0, 0.8, 0.2, 0),
        "Fabric_Undershirt": ("a5432f", "5c2018", "bf5f45", 0.86, 0, 0.9, 0.2, 0),
        "Fabric_Tan": ("9f7447", "573a20", "c79b66", 0.72, 0, 0.7, 0.05, 0),
    },
    "LEATHERS": {
        "Leather_Belt": ("7c4a2c", "3b2014", "a86e45", 0.55, 0, 0, 0, 0),
        "Leather_Glove": ("573828", "2a1812", "7e5640", 0.6, 0, 0, 0, 0),
        "Leather_Boot": ("7d492a", "3c2013", "a86b42", 0.5, 0, 0, 0, 0),
        "Leather_Cuff": ("7e4b2d", "402314", "b0774a", 0.6, 0, 0, 0, 0),
        "Leather_Sole": ("5f3c27", "2f1c12", "7f5538", 0.75, 0, 0, 0, 0),
    },
    "METALS": {
        "Bronze": ("bd9b64", "57411f", "ecd6a2", 0.38, 0.6, 0, 0, 0),
    },
    "SKIN": {
        "Skin": ("e9a077", "b5603f", "e06a4c", 0.55, 0, 0, 0, 0.10),
        "Mouth_Inside": ("8c3b3b", "4a1a1e", "b85a56", 0.5, 0, 0, 0, 0),
        "Nail": ("f2b795", "cf8262", "ffd9c0", 0.3, 0, 0, 0, 0.05),
        "Teeth": ("fbf6ee", "d9cfc4", "ffffff", 0.35, 0, 0, 0, 0),
    },
    "HAIR": {
        "Hair_Brown": ("51301f", "180b07", "2a1610", 0.5, 0, 0, 0.1, 0),
        "Hair_Under": ("2f1d18", "1a0e0b", "2f1d18", 0.7, 0, 0, 0, 0),
        "Brow": ("38211a", "20110d", "4a2e24", 0.7, 0, 0, 0, 0),
        "Lash": ("1c0f0d", "120908", "2e1a16", 0.6, 0, 0, 0, 0),
    },
    "EYES": {
        "Eye_White": ("f5f0ea", "c4b4b0", "ffffff", 0.25, 0, 0, 0, 0),
        "Eye_Iris": ("8a3f1a", "2a0f08", "bf6a30", 0.5, 0, 0, 0, 0),
        "Eye_Pupil": ("150907", "0a0403", "24100a", 0.45, 0, 0, 0, 0),
        "Eye_Highlight": ("ffffff", "ffffff", "ffffff", 0.2, 0, 0, 0, 0),
    },
}
