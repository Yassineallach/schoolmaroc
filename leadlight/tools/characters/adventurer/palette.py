"""Colours of the Adventurer's materials, by family."""

# colour, shade, tint, roughness, metal, weave (threads for each pixel), sheen, subsurface
TABLE = {
    "FABRICS": {
        "Fabric_Red": ("b01e1e", "560d10", "d2402f", 0.82, 0, 0.8, 0.06, 0),
        "Fabric_Red_Dark": ("7e1719", "3c0a0e", "9c2a26", 0.88, 0, 0.8, 0.05, 0),
        "Fabric_Blue": ("385168", "1a2938", "5f819c", 0.85, 0, 0.9, 0.06, 0),
        "Fabric_Cream": ("dfc6ad", "967660", "f0dfcc", 0.86, 0, 0.9, 0.2, 0),
        "Fabric_Emblem": ("e6bf9c", "b98766", "f2d3b4", 0.8, 0, 0.9, 0.1, 0),
        "Fabric_Slate": ("31323d", "17171f", "4c4e5d", 0.86, 0, 0.8, 0.08, 0),
        "Fabric_Undershirt": ("a5432f", "5c2018", "bf5f45", 0.86, 0, 0.9, 0.2, 0),
        "Fabric_Rust": ("b0652f", "5f3216", "d28a4c", 0.72, 0, 0.7, 0.05, 0),
        "Fabric_Tan": ("8a5f38", "44291a", "bd8a55", 0.72, 0, 0.7, 0.05, 0),
    },
    "LEATHERS": {
        "Leather_Belt": ("7b431f", "38190c", "a9673a", 0.55, 0, 0, 0, 0),
        "Leather_Glove": ("4f2f1f", "24140d", "7d5035", 0.6, 0, 0, 0, 0),
        "Leather_Boot": ("6e3f25", "331a10", "9a5f3a", 0.5, 0, 0, 0, 0),
        "Leather_Cuff": ("68391f", "331a0f", "985f38", 0.6, 0, 0, 0, 0),
        "Leather_Sole": ("5f3c27", "2f1c12", "7f5538", 0.75, 0, 0, 0, 0),
    },
    "METALS": {
        "Bronze": ("bd9b64", "57411f", "ecd6a2", 0.38, 0.6, 0, 0, 0),
    },
    "SKIN": {
        "Skin": ("f6ad80", "bf6238", "e0533a", 0.55, 0, 0, 0, 0.10),
        "Mouth_Inside": ("8c3b3b", "4a1a1e", "b85a56", 0.5, 0, 0, 0, 0),
        "Nail": ("f3a883", "cf7a58", "f8bd9c", 0.3, 0, 0, 0, 0.05),
        "Teeth": ("fbf6ee", "d9cfc4", "ffffff", 0.35, 0, 0, 0, 0),
    },
    "HAIR": {
        "Hair_Brown": ("543020", "180a06", "24120b", 0.5, 0, 0, 0, 0),
        "Hair_Under": ("2f1d18", "1a0e0b", "2f1d18", 0.7, 0, 0, 0, 0),
        "Brow": ("38211a", "20110d", "4a2e24", 0.7, 0, 0, 0, 0),
        "Lash": ("1c0f0d", "120908", "2e1a16", 0.6, 0, 0, 0, 0),
    },
    "EYES": {
        "Eye_White": ("f5f0ea", "c4b4b0", "ffffff", 0.25, 0, 0, 0, 0),
        "Eye_Iris": ("85380f", "1c0804", "d8812f", 0.5, 0, 0, 0, 0),
        "Eye_Pupil": ("150907", "0a0403", "24100a", 0.45, 0, 0, 0, 0),
        "Eye_Highlight": ("ffffff", "ffffff", "ffffff", 0.2, 0, 0, 0, 0),
    },
}
