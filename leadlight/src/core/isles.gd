class_name Isles
## The forty islands in the order of the journey: names, colours, and what stands on them.

## "from" is the first island of a chapter.
const CHAPTERS: Array[Dictionary] = [
	{"name": "The First Isles", "from": 0, "sky": "morning"},
	{"name": "The Green Shallows", "from": 6, "sky": "noon"},
	{"name": "The Old Town", "from": 13, "sky": "evening"},
	{"name": "The Wild Reach", "from": 20, "sky": "mist"},
	{"name": "The Winter Shelf", "from": 27, "sky": "winter"},
	{"name": "The High Glassworks", "from": 33, "sky": "dusk"},
]
## "sights" are strewn over an island, and one "mark" stands out from afar.
const LIST: Array[Dictionary] = [
	{"name": "The Landing", "intro": "Size and rectangles", "look": "landing", "sights": ["tree", "tree", "bush", "rock"], "mark": ""},
	{"name": "Rose Garden", "intro": "Symbols", "look": "rose", "sights": ["rose", "rose", "bush", "tree", "column"], "mark": ""},
	{"name": "Palisade Cliffs", "intro": "Outlines and shapes", "look": "cliff", "sights": ["pine", "pine", "rock", "crag"], "mark": ""},
	{"name": "Twin Spires", "intro": "Same and different", "look": "autumn", "sights": ["pine", "rock", "tree", "spire"], "mark": ""},
	{"name": "The Observatory", "intro": "Comparing pieces", "look": "moss", "sights": ["pine", "bush", "rock", "column"], "mark": "dome"},
	{"name": "Crown Cathedral", "intro": "Everything together", "look": "gold", "sights": ["column", "tree", "rose", "rock"], "mark": "cathedral"},

	{"name": "Minnow Quay", "intro": "Pieces with a least size", "look": "shoal", "sights": ["goods", "rock", "bush", "house"], "mark": "lighthouse"},
	{"name": "Thimble Hill", "intro": "Pieces with a greatest size", "look": "meadow", "sights": ["tree", "rose", "bush", "goods"], "mark": "well"},
	{"name": "Crookback Wood", "intro": "No rectangles", "look": "wood", "sights": ["twisted", "twisted", "toadstool", "rock", "bush"], "mark": ""},
	{"name": "Weathervane Moor", "intro": "The compass", "look": "moor", "sights": ["bush", "rock", "stone", "twisted"], "mark": "windmill"},
	{"name": "Ringstone Isle", "intro": "Lead in loops", "look": "ring", "sights": ["stone", "rock", "bush", "tree"], "mark": "circle", "sky": "sunset"},
	{"name": "Orchard Steps", "intro": "Numbers that count", "look": "fruit", "sights": ["blossom", "blossom", "tree", "goods"], "mark": "well"},
	{"name": "The Wren Gardens", "intro": "One of each symbol", "look": "meadow", "sights": ["rose", "column", "blossom", "bush"], "mark": "pavilion"},

	{"name": "Cooper's Row", "intro": "Rectangles only", "look": "oldtown", "sights": ["house", "goods", "tree", "lamp"], "mark": "well"},
	{"name": "Slate Market", "intro": "Shapes from the bank", "look": "market", "sights": ["goods", "house", "lamp", "goods", "bush"], "mark": "pavilion"},
	{"name": "Locksmith's Yard", "intro": "Shapes in sight", "look": "oldtown", "sights": ["house", "lamp", "goods", "rock"], "mark": "tower"},
	{"name": "Masons' Terrace", "intro": "No crossed leads", "look": "market", "sights": ["column", "stone", "goods", "tree"], "mark": "gate"},
	{"name": "Candle Street", "intro": "One mark to a piece", "look": "candle", "sights": ["lamp", "house", "lamp", "tree"], "mark": "tower"},
	{"name": "The Mirror House", "intro": "All pieces alike", "look": "oldtown", "sights": ["column", "rose", "lamp", "bush"], "mark": "pavilion"},
	{"name": "The Motley Fair", "intro": "No two alike", "look": "fair", "sights": ["goods", "blossom", "house", "lamp", "rose"], "mark": "windmill"},

	{"name": "Twin Herons", "intro": "Pairs across the lead", "look": "fen", "sights": ["reeds", "tree", "bush", "rock"], "mark": ""},
	{"name": "Odd Stones", "intro": "Strangers across the lead", "look": "barrow", "sights": ["stone", "stone", "rock", "twisted"], "mark": "circle"},
	{"name": "Fenwatch", "intro": "Corners and towers", "look": "fen", "sights": ["reeds", "pine", "rock", "bush"], "mark": "lighthouse"},
	{"name": "The Broken Weir", "intro": "Outlines", "look": "weir", "sights": ["crag", "pine", "rock", "reeds"], "mark": "gate"},
	{"name": "Tipping Marsh", "intro": "Larger and smaller", "look": "marsh", "sights": ["reeds", "toadstool", "twisted", "bush"], "mark": ""},
	{"name": "Ferryman's Count", "intro": "The difference", "look": "fen", "sights": ["goods", "reeds", "tree", "rock"], "mark": "well"},
	{"name": "Hollow Barrow", "intro": "Neighbours of other sizes", "look": "barrow", "sights": ["crag", "toadstool", "stone", "twisted"], "mark": "barrow"},

	{"name": "The Quarrelling Pines", "intro": "Neighbours of other shapes", "look": "snow", "sights": ["pine", "pine", "rock", "crag"], "mark": ""},
	{"name": "Frostfall", "intro": "An exact size", "look": "snow", "sights": ["pine", "stone", "rock", "twisted"], "mark": "circle"},
	{"name": "Kettle Ridge", "intro": "Between two sizes", "look": "frost", "sights": ["pine", "house", "goods", "rock"], "mark": "kiln"},
	{"name": "The Long Night", "intro": "Lone marks and corners", "look": "night", "sights": ["lamp", "pine", "twisted", "stone"], "mark": "dome", "sky": "night"},
	{"name": "Ice Harbour", "intro": "Compass, loops and scales", "look": "snow", "sights": ["goods", "crag", "rock", "house"], "mark": "lighthouse"},
	{"name": "The Frozen Fair", "intro": "Alike and unlike", "look": "frost", "sights": ["lamp", "goods", "blossom", "pine"], "mark": "pavilion"},

	{"name": "Sandmelt", "intro": "Numbers against each other", "look": "sand", "sights": ["goods", "rock", "crag", "column"], "mark": "kiln"},
	{"name": "The Blowing House", "intro": "Crooked shapes and symbols", "look": "glass", "sights": ["house", "goods", "lamp", "tree"], "mark": "kiln"},
	{"name": "Lead Street", "intro": "How the leads may meet", "look": "slate", "sights": ["house", "lamp", "column", "goods"], "mark": "gate"},
	{"name": "The Drawing Loft", "intro": "Shapes and their likeness", "look": "glass", "sights": ["column", "rose", "lamp", "house"], "mark": "windmill"},
	{"name": "Ruby Kiln", "intro": "Every size, no two alike", "look": "ember", "sights": ["crag", "goods", "twisted", "stone"], "mark": "kiln"},
	{"name": "The Scaffold", "intro": "The largest panes", "look": "ruby", "sights": ["spire", "column", "goods", "rock"], "mark": "tower"},
	{"name": "The Last Window", "intro": "All that you have learned", "look": "gold", "sights": ["column", "rose", "blossom", "spire"], "mark": "cathedral"},
]
## Ground, leaves, pine needles, blossom, rock and low bushes. All go from dark to light but rock, which starts with
## its lit side. "dust" is the earth of the paths, "petals" the small flowers in the grass.
const LOOKS := {
	"landing": {"ground": ["46551c", "a5aa41"], "leaf": ["1d3715", "59762e"], "pine": ["1e412e", "568242"], "bloom": ["b8546c", "f6b9c0"], "rock": ["b1afaa", "3b3c42"], "shrub": ["3d4b17", "848a39"]},
	"rose": {"ground": ["485721", "a6ab47"], "leaf": ["1f3916", "5b7830"], "pine": ["1e412e", "568242"], "bloom": ["b9486a", "f9b6c4"], "rock": ["aeaeb2", "393b46"], "shrub": ["3a4b1b", "808a3b"], "petals": "ff9ab4"},
	"cliff": {"ground": ["4a5721", "a5a342"], "leaf": ["213816", "5a732e"], "pine": ["183a2e", "4e7a43"], "bloom": ["a63d24", "e98a3c"], "rock": ["b4aca4", "3e3a3f"], "shrub": ["3e4a16", "868536"]},
	"autumn": {"ground": ["5f5a22", "b6a142"], "leaf": ["8f451b", "d5a739"], "pine": ["24442c", "668243"], "bloom": ["8f2f1d", "e4722e"], "rock": ["b1aaa3", "3d393d"], "shrub": ["583f16", "a28432"]},
	"candle": {"ground": ["615d34", "bdae6b"], "leaf": ["a05e38", "f3c556"], "pine": ["294430", "697f4e"], "bloom": ["8f3d2e", "dd7435"], "rock": ["b1aaa3", "3d393d"], "shrub": ["583f16", "a28432"]},
	"moss": {"ground": ["425428", "9aa249"], "leaf": ["193521", "51753a"], "pine": ["183b36", "4a7c54"], "bloom": ["5f5a9c", "b9b2e6"], "rock": ["a4adae", "303b43"], "shrub": ["324826", "758848"], "petals": "c4bcf0"},
	"weir": {"ground": ["485635", "a3a86a"], "leaf": ["223b29", "61854a"], "pine": ["1d3b37", "527a5a"], "bloom": ["68649c", "b6afdf"], "rock": ["a4adae", "303b43"], "shrub": ["324826", "758848"], "petals": "c4bcf0"},
	"gold": {"ground": ["5c6427", "b4b04d"], "leaf": ["786e1f", "cec150"], "pine": ["24442c", "668243"], "bloom": ["d29a86", "fff0de"], "rock": ["b7b3aa", "413f3f"], "shrub": ["4e5118", "9a923d"]},
	"shoal": {"ground": ["64653e", "c6c081"], "leaf": ["2b4327", "6c8844"], "pine": ["254438", "618357"], "bloom": ["c66c52", "f7bc86"], "rock": ["b9b4ad", "434246"], "shrub": ["3d4f1d", "858e3e"]},
	"meadow": {"ground": ["515e30", "b4b76b"], "leaf": ["294322", "6c8c41"], "pine": ["244433", "618350"], "bloom": ["c25c83", "f7c7d6"], "rock": ["aeb0af", "383e44"], "shrub": ["3a4e17", "859238"], "petals": "fff0c0"},
	"wood": {"ground": ["4e5931", "aeb26b"], "leaf": ["294020", "6c8941"], "pine": ["234131", "5d7f4d"], "bloom": ["b95976", "f2b4c1"], "rock": ["aeaeb2", "393b46"], "shrub": ["3a4b1b", "808a3b"], "petals": "ff9ab4"},
	"moor": {"ground": ["555437", "b1a873"], "leaf": ["6d5b7c", "c6aecd"], "pine": ["2c4334", "687e54"], "bloom": ["7d5090", "d1a2db"], "rock": ["a5a6b0", "343644"], "shrub": ["423642", "8b757f"], "petals": "d9a2ec"},
	"fair": {"ground": ["4d5a30", "b0b269"], "leaf": ["294222", "69883f"], "pine": ["234131", "5d7f4d"], "bloom": ["d98c9e", "f7eaea"], "rock": ["b2aeab", "3d3c41"], "shrub": ["3a4c16", "828e36"], "petals": "fff1f0"},
	"fruit": {"ground": ["4d5a30", "b0b269"], "leaf": ["294222", "69883f"], "pine": ["234131", "5d7f4d"], "bloom": ["d98c9e", "f7eaea"], "rock": ["b2aeab", "3d3c41"], "shrub": ["3a4c16", "828e36"], "petals": "fff1f0"},
	"oldtown": {"ground": ["5b5e39", "b8b478"], "leaf": ["2b4124", "6a8341"], "pine": ["25402f", "617c4c"], "bloom": ["a5513e", "e79b52"], "rock": ["b3afa8", "3e3d43"], "shrub": ["404d1b", "86893a"]},
	"slate": {"ground": ["4a5730", "a0a65b"], "leaf": ["1c3721", "54753a"], "pine": ["1a3c35", "507c52"], "bloom": ["4c5f96", "b2c6ec"], "rock": ["a3aab4", "303743"], "shrub": ["364a26", "7a8845"], "petals": "b2c6ec"},
	"market": {"ground": ["4f593c", "a8ad78"], "leaf": ["253e2a", "64854a"], "pine": ["1f3c36", "577a59"], "bloom": ["576796", "afc2e5"], "rock": ["a3aab4", "303743"], "shrub": ["364a26", "7a8845"], "petals": "b2c6ec"},
	"ring": {"ground": ["515a2e", "b2ab68"], "leaf": ["22402a", "6c8a42"], "pine": ["1c3c34", "587c50"], "bloom": ["b8506e", "ffb8b0"], "rock": ["b0b4ba", "353b46"], "shrub": ["384416", "777d32"]},
	"fen": {"ground": ["485635", "a3a86a"], "leaf": ["253e28", "648446"], "pine": ["1d3c34", "547a58"], "bloom": ["536e9a", "a4c2e3"], "rock": ["9faaaa", "2f3942"], "shrub": ["334720", "78873e"], "petals": "a6c6ea"},
	"marsh": {"ground": ["515830", "adad67"], "leaf": ["314020", "718743"], "pine": ["26402f", "617a4b"], "bloom": ["8a613a", "dbad62"], "rock": ["a8a8a0", "363b3c"], "shrub": ["424b18", "888a3a"]},
	"barrow": {"ground": ["495236", "9ea36b"], "leaf": ["784a37", "d99753"], "pine": ["234034", "5d7a53"], "bloom": ["6e4260", "c289b0"], "rock": ["a6aaa8", "34393d"], "shrub": ["47361a", "8f6e34"]},
	"snow": {"snow": true, "ground": ["849cbe", "a2b6ce"], "leaf": ["7fa6bd", "cfdbe5"], "pine": ["265252", "99b8a8"], "bloom": ["8f7fb4", "dbd0e7"], "rock": ["a9b3c2", "364158"], "shrub": ["6d90a8", "d8e8f0"], "dust": "8c9ab2"},
	"frost": {"snow": true, "ground": ["8297ad", "a7b5c3"], "leaf": ["b3783a", "dac28b"], "pine": ["264f48", "82a88d"], "bloom": ["b85c62", "e7c3bc"], "rock": ["acb2bc", "38404e"], "shrub": ["96652f", "e0bc78"], "dust": "999ba5"},
	"night": {"snow": true, "ground": ["4c6078", "8ea2ae"], "leaf": ["2c5a7a", "78b2c0"], "pine": ["1b404c", "4b8274"], "bloom": ["7c5cb0", "d8c2f6"], "rock": ["9ca2b0", "2e3446"], "shrub": ["1e3b53", "507a8b"], "dust": "5c7290"},
	"sand": {"ground": ["91763a", "d8c373"], "leaf": ["2d4a22", "6e8541"], "pine": ["274b35", "688c4c"], "bloom": ["b8472c", "ffb066"], "rock": ["c6b297", "544138"], "shrub": ["425223", "8a8d41"], "dust": "f0d8a0"},
	"glass": {"ground": ["4a4c2c", "98945a"], "leaf": ["1f3c30", "6f9448"], "pine": ["1c3c38", "4f7c5a"], "bloom": ["b8445c", "ffb09c"], "rock": ["b4acae", "3c3642"], "shrub": ["384622", "808540"], "petals": "ffb060"},
	"ember": {"molten": true, "ground": ["6c4f35", "bc9664"], "leaf": ["7e3a1b", "c59f38"], "pine": ["2f3d2b", "6c7c43"], "bloom": ["9c1f2c", "ff8050"], "rock": ["a7918d", "382e36"], "shrub": ["583716", "9e7a2f"], "dust": "54302c"},
	"ruby": {"ground": ["5e5152", "b19a88"], "leaf": ["53272f", "9a6c5e"], "pine": ["273d46", "618272"], "bloom": ["a02a5c", "ffb0c8"], "rock": ["a597a7", "372f3f"], "shrub": ["4b3227", "966d51"], "petals": "ffb0c8"},
}
## Sky overhead and at the horizon, haze, and the two lights with their strength. Banks of cloud lie below:
## "cream" where the light falls on them, "rose" beside it, "shade" under them, "deep" in the gaps and "glow" at the edges. "lamps" is how brightly the lamps shine on the ground.
const SKIES := {
	"morning": {"top": "4f8cbc", "low": "ffdcb4", "haze": "f0cfc0", "sun": "ffe2b0", "bright": 1.0, "fill": "a8b8d8", "soft": 0.44,
			"cream": "fff0d8", "rose": "f9a89a", "shade": "d0808e", "deep": "3f9ecb", "glow": "ffc070"},
	"noon": {"top": "5c94c8", "low": "e4e8ea", "haze": "d6dee4", "sun": "ffeed0", "bright": 1.0, "fill": "acbcd4", "soft": 0.46,
			"cream": "fffaf0", "rose": "f6e0d2", "shade": "c6bacb", "deep": "4c9cd2", "glow": "fff0dc",
			"near": 24.0, "far": 122.0, "curve": 1.3, "veil": 0.4},
	"evening": {"top": "6a80b8", "low": "f4c6a4", "haze": "dfbdb4", "sun": "ffd8a0", "bright": 0.96, "fill": "aeb0d0", "soft": 0.46,
			"cream": "ffecd4", "rose": "f8b49c", "shade": "c88894", "deep": "4c8ac0", "glow": "f2a878",
			"near": 24.0, "far": 128.0, "curve": 1.3, "veil": 0.4},
	"mist": {"top": "7ba0aa", "low": "e2e8da", "haze": "cbd8d2", "sun": "f8ecc8", "bright": 0.94, "fill": "a8bec4", "soft": 0.5,
			"cream": "f8f4e4", "rose": "ecd8cc", "shade": "aab4b2", "deep": "5aa2ae", "glow": "f4e4c0",
			"near": 22.0, "far": 112.0, "curve": 1.25, "veil": 0.5},
	"winter": {"top": "7c9cc4", "low": "dfe6f0", "haze": "bccadd", "sun": "ffeeda", "bright": 0.72, "fill": "a6bcea", "soft": 0.46,
			"cream": "f4f5fb", "rose": "e6daea", "shade": "adb4d4", "deep": "6698c6", "glow": "f8dccc",
			"near": 24.0, "far": 122.0, "curve": 1.3, "veil": 0.42},
	"night": {"top": "141c3c", "low": "4c5a8c", "haze": "4a4f9c", "sun": "93a4ff", "bright": 0.72, "fill": "6f78e4", "soft": 0.72,
			"cream": "a294d8", "rose": "6458ae", "shade": "3a3884", "deep": "272e78", "glow": "f0b088", "lamps": 1.6, "stars": 1.0, "clear": 1.0},
	"sunset": {"top": "6f97c4", "low": "ffd9b8", "haze": "f4d6c6", "sun": "ffe0b0", "bright": 0.98, "fill": "b0b8d0", "soft": 0.48,
			"cream": "fff2e2", "rose": "f8c4b2", "shade": "d49aa2", "deep": "4c9aca", "glow": "ffcc98",
			"near": 24.0, "far": 112.0, "curve": 1.3, "veil": 0.45},
	"dusk": {"top": "2e2f7a", "low": "a878c0", "haze": "6c62b4", "sun": "9c98ff", "bright": 0.66, "fill": "6c62d8", "soft": 0.7,
			"cream": "f8c89c", "rose": "8f72b8", "shade": "544ea2", "deep": "3b3f94", "glow": "ffc27c", "lamps": 1.7, "stars": 1.0, "clear": 1.0},
}


static func chapter(island: int) -> int:
	var c := CHAPTERS.size() - 1
	while island < CHAPTERS[c].from:
		c -= 1
	return c


## The islands of a chapter, first and one past the last.
static func span(c: int) -> Vector2i:
	return Vector2i(CHAPTERS[c].from, CHAPTERS[c + 1].from if c + 1 < CHAPTERS.size() else LIST.size())


static func look(island: int) -> Dictionary:
	return LOOKS[LIST[island].look]


static func sky(island: int) -> Dictionary:
	return SKIES[LIST[island].get("sky", CHAPTERS[chapter(island)].sky)]
