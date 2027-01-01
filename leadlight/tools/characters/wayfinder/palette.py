"""Colours of the Wayfinder's materials, by family."""

# colour, shade, tint, roughness, metal, weave (threads for each pixel), sheen, subsurface
TABLE = {
    "FABRICS": {
        "Fabric_Ivory": ("f4e7cb", "c6a67c", "fdf3dc", 0.86, 0, 0.8, 0.25, 0),
        "Fabric_Cape_Lining": ("c3a57f", "866a4c", "d9bf98", 0.9, 0, 0.8, 0.2, 0),
        "Fabric_White": ("f3ede6", "b7aca8", "fffaf4", 0.84, 0, 0.9, 0.25, 0),
        "Fabric_Gray": ("aba7a8", "6f6b74", "c0bcbc", 0.88, 0, 0.7, 0.3, 0),
        "Fabric_Undershirt": ("b9b7bb", "7c7a86", "cbc9cc", 0.86, 0, 0.9, 0.2, 0),
        "Fabric_Navy": ("2f3446", "171a27", "4a5168", 0.78, 0, 0.8, 0.08, 0),
        "Fabric_Gold": ("d2a146", "8a5a1e", "ecc777", 0.5, 0.3, 1.1, 0.1, 0),
        "Leather_White": ("f1ebe4", "b3a6a0", "fffaf2", 0.52, 0, 0, 0, 0),
        "Sole_Rubber": ("b08146", "6b4824", "c89a5c", 0.75, 0, 0, 0, 0),
        "Sole_Tread": ("8f6636", "573a1c", "a87b46", 0.8, 0, 0, 0, 0),
    },
    "METALS": {
        "Gold_Polished": ("e3ad48", "8c5719", "f7d58a", 0.33, 0.8, 0, 0, 0),
    },
    "SKIN": {
        "Skin": ("fbd2b4", "dc9478", "ee8f76", 0.55, 0, 0, 0, 0.10),
        "Mouth_Inside": ("8c3b3b", "4a1a1e", "b85a56", 0.5, 0, 0, 0, 0),
        "Nail": ("fbd9ca", "e6a894", "fff0e8", 0.3, 0, 0, 0, 0.05),
        "Teeth": ("fbf6ee", "d9cfc4", "ffffff", 0.35, 0, 0, 0, 0),
    },
    "HAIR": {
        "Hair_Silver": ("e6e0dc", "7f757e", "aaa1a5", 0.5, 0, 0, 0.1, 0),
        "Hair_Under": ("a9a2a6", "857d84", "a9a2a6", 0.7, 0, 0, 0, 0),
        "Brow": ("938b8b", "6d6568", "a8a0a0", 0.7, 0, 0, 0, 0),
        "Lash": ("2e1e1d", "1a100f", "4a3230", 0.6, 0, 0, 0, 0),
    },
    "EYES": {
        "Eye_White": ("f7f2ee", "c9bcc0", "ffffff", 0.25, 0, 0, 0, 0),
        "Eye_Iris": ("c48216", "4a2208", "f8c94a", 0.25, 0, 0, 0, 0),
        "Eye_Pupil": ("241008", "120803", "3a1c0c", 0.2, 0, 0, 0, 0),
        "Eye_Highlight": ("ffffff", "ffffff", "ffffff", 0.2, 0, 0, 0, 0),
    },
}
