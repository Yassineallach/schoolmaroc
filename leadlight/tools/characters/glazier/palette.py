"""Papers of the Glazier. Each has a base, a darker and a lighter tone for its triangles, the colour of its folds, how
wide a fold line is in pixels, and how rough the paper is."""

PAPERS = {
    "Hair": ("e6a951", "ad682a", "ffdf98", "fff3cd", 0.55, 0.75),
    "Hair_Under": ("7d4719", "5a300f", "a5682d", "c58a48", 0.45, 0.80),
    "Skin": ("fcd0b3", "f8c6a7", "fed8c0", "feeadb", 0.35, 0.70),
    "Skin_Shade": ("e4a686", "d9977a", "ecb598", "f4c9b0", 0.35, 0.70),
    "Scalp": ("d9977a", "cf8d70", "e0a184", "e8b196", 0.35, 0.70),
    "Ear": ("ee9072", "e07c5c", "f4a688", "fbc7b0", 0.45, 0.70),
    "Ear_Deep": ("c65f45", "b24c36", "d57258", "ee9f86", 0.45, 0.70),
    "Ink": ("0d0c0d", "0b0a0b", "121012", "121012", 0.0, 0.35),
    "Brow": ("bd8244", "ab7036", "cb9252", "d9a768", 0.3, 0.80),
    "Lip": ("7a3626", "6b2c20", "7a3626", "7a3626", 0.0, 0.80),
    "Tunic": ("4a6f66", "34554e", "638a7e", "b9cdb4", 0.55, 0.85),
    "Tunic_Lining": ("2a3c39", "223230", "33474a", "58706a", 0.45, 0.90),
    "Slit": ("2f4a4b", "233a3c", "3c5c5b", "8fa99b", 0.5, 0.85),
    "Weave": ("6f9184", "46685d", "a9bfa8", "dfe5cf", 0.6, 0.85),
    "Collar": ("1b2628", "131b1d", "283639", "74836f", 0.5, 0.85),
    "Hood": ("566e3b", "3f582b", "768b4b", "c9d19c", 0.5, 0.85),
    "Mantle": ("3c5745", "2c4437", "52725a", "bcc9a8", 0.5, 0.85),
    "Mantle_Lining": ("26352d", "1f2c26", "2e4036", "4b6052", 0.45, 0.90),
    "Cape": ("b32420", "8c1716", "d23a28", "f1b28c", 0.55, 0.80),
    "Cape_Lining": ("951c1a", "741413", "b52720", "e09a78", 0.5, 0.85),
    "Linen": ("efc695", "e2b47f", "f6d6ad", "fae5c8", 0.45, 0.85),
    "Cuff": ("b4bfa6", "8b9c86", "cfd6bd", "eceedd", 0.6, 0.85),
    "Cuff_Lining": ("4d5a4a", "434f41", "586655", "77856f", 0.4, 0.90),
    "Trousers": ("1b242a", "12191e", "28343b", "7f8b8a", 0.45, 0.90),
    "Belt": ("5f2420", "4a1a18", "762f28", "d99a72", 0.55, 0.60),
    "Leather": ("9c5a34", "7f4526", "b26c42", "dfae84", 0.6, 0.60),
    "Leather_Edge": ("6b3b22", "5a301b", "7a4529", "a06a46", 0.4, 0.65),
    "Boot": ("763d27", "5e2e1c", "8b4f34", "cf9d7e", 0.5, 0.60),
    "Boot_Cuff": ("7f432b", "683421", "955639", "d6a788", 0.5, 0.60),
    "Sole": ("6f4128", "5f3520", "7d4c30", "4a2a19", 0.8, 0.80),
    "Gold": ("c99a55", "a87c3f", "e6c283", "f6e2b4", 0.4, 0.40),
}
FAMILIES = {"SKIN": ("Skin", "Ear", "Lip"), "HAIR": ("Hair", "Brow"), "EYES": ("Ink",), "LEATHERS": ("Belt", "Leather", "Boot", "Sole"), "METALS": ("Gold",)}
TINTS = {"Hem": "cfc79a", "Hem_Dark": "3c4a3c", "Amber": "eb8f3c", "Orange": "e4602a", "Ember": "d9402a", "Flame": "d8402c", "Umber": "2f1412"}
