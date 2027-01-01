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
	"landing": {"ground": ["565f27", "aeaf46"], "leaf": ["1d3715", "59762e"], "pine": ["1e401e", "567f30"], "bloom": ["b8546c", "f6b9c0"], "rock": ["b1afaa", "3b3c42"], "shrub": ["3e461b", "9c9e3e"]},
	"rose": {"ground": ["58612c", "afb04c"], "leaf": ["1f3916", "5b7830"], "pine": ["1e401e", "567f30"], "bloom": ["b9486a", "f9b6c4"], "rock": ["aeaeb2", "393b46"], "shrub": ["3e471f", "9b9e43"], "petals": "ff9ab4"},
	"cliff": {"ground": ["59612c", "aaa747"], "leaf": ["213816", "5a732e"], "pine": ["18391e", "4e7830"], "bloom": ["a63d24", "e98a3c"], "rock": ["b4aca4", "3e3a3f"], "shrub": ["40471e", "9a973e"]},
	"autumn": {"ground": ["6a682e", "bbaf48"], "leaf": ["8f451b", "d5a739"], "pine": ["24431d", "667f30"], "bloom": ["8f2f1d", "e4722e"], "rock": ["b1aaa3", "3d393d"], "shrub": ["564118", "a58a35"]},
	"candle": {"ground": ["615d34", "bdae6b"], "leaf": ["a05e38", "f3c556"], "pine": ["294320", "697c38"], "bloom": ["8f3d2e", "dd7435"], "rock": ["b1aaa3", "3d393d"], "shrub": ["583f16", "a28432"]},
	"moss": {"ground": ["535e33", "a4a74e"], "leaf": ["193521", "51753a"], "pine": ["183a24", "4a7a3c"], "bloom": ["5f5a9c", "b9b2e6"], "rock": ["a4adae", "303b43"], "shrub": ["3a4525", "919848"], "petals": "c4bcf0"},
	"weir": {"ground": ["586040", "acad6f"], "leaf": ["223b29", "61854a"], "pine": ["1d3a24", "527841"], "bloom": ["68649c", "b6afdf"], "rock": ["a4adae", "303b43"], "shrub": ["3c462c", "979c5f"], "petals": "c4bcf0"},
	"gold": {"ground": ["6a7034", "b9b652"], "leaf": ["786e1f", "cec150"], "pine": ["24431d", "667f30"], "bloom": ["d29a86", "fff0de"], "rock": ["b7b3aa", "413f3f"], "shrub": ["4c5122", "a9a548"]},
	"shoal": {"ground": ["70714b", "bdb97d"], "leaf": ["2b4327", "6c8844"], "pine": ["254325", "61803f"], "bloom": ["c66c52", "f7bc86"], "rock": ["b9b4ad", "434246"], "shrub": ["4c5030", "a7a666"]},
	"meadow": {"ground": ["61693c", "bcbc71"], "leaf": ["294322", "6c8c41"], "pine": ["244322", "61803a"], "bloom": ["c25c83", "f7c7d6"], "rock": ["aeb0af", "383e44"], "shrub": ["434c26", "a6a95d"], "petals": "fff0c0"},
	"wood": {"ground": ["5d643c", "b7b770"], "leaf": ["294020", "6c8941"], "pine": ["234020", "5d7c37"], "bloom": ["b95976", "f2b4c1"], "rock": ["aeaeb2", "393b46"], "shrub": ["414927", "a1a45d"], "petals": "ff9ab4"},
	"moor": {"ground": ["5f5f42", "b6b178"], "leaf": ["6d5b7c", "c6aecd"], "pine": ["2c4222", "687b3c"], "bloom": ["7d5090", "d1a2db"], "rock": ["a5a6b0", "343644"], "shrub": ["42393e", "917f7c"], "petals": "d9a2ec"},
	"fair": {"ground": ["5d653b", "b7b76e"], "leaf": ["294222", "69883f"], "pine": ["234020", "5d7c37"], "bloom": ["d98c9e", "f7eaea"], "rock": ["b2aeab", "3d3c41"], "shrub": ["414a25", "a2a45a"], "petals": "fff1f0"},
	"fruit": {"ground": ["5d653b", "b7b76e"], "leaf": ["294222", "69883f"], "pine": ["234020", "5d7c37"], "bloom": ["d98c9e", "f7eaea"], "rock": ["b2aeab", "3d3c41"], "shrub": ["414a25", "a2a45a"], "petals": "fff1f0"},
	"oldtown": {"ground": ["676945", "bdba7d"], "leaf": ["2b4124", "6a8341"], "pine": ["253f1f", "617a37"], "bloom": ["a5513e", "e79b52"], "rock": ["b3afa8", "3e3d43"], "shrub": ["484c2c", "a7a666"]},
	"slate": {"ground": ["59613b", "a9ab60"], "leaf": ["1c3721", "54753a"], "pine": ["1a3b23", "507a3b"], "bloom": ["4c5f96", "b2c6ec"], "rock": ["a3aab4", "303743"], "shrub": ["3e4729", "969b54"], "petals": "b2c6ec"},
	"market": {"ground": ["5d6447", "b1b27d"], "leaf": ["253e2a", "64854a"], "pine": ["1f3b24", "577840"], "bloom": ["576796", "afc2e5"], "rock": ["a3aab4", "303743"], "shrub": ["404830", "9b9f69"], "petals": "b2c6ec"},
	"ring": {"ground": ["5f6539", "b7b36d"], "leaf": ["22402a", "6c8a42"], "pine": ["1c3b22", "587a3a"], "bloom": ["b8506e", "ffb8b0"], "rock": ["b0b4ba", "353b46"], "shrub": ["414824", "9f9d58"]},
	"fen": {"ground": ["586040", "acad6f"], "leaf": ["253e28", "648446"], "pine": ["1d3b22", "54783f"], "bloom": ["536e9a", "a4c2e3"], "rock": ["9faaaa", "2f3942"], "shrub": ["3c462a", "989c5d"], "petals": "a6c6ea"},
	"marsh": {"ground": ["5e633b", "b2b16c"], "leaf": ["314020", "718743"], "pine": ["263f1f", "617836"], "bloom": ["8a613a", "dbad62"], "rock": ["a8a8a0", "363b3c"], "shrub": ["444826", "9f9f5a"]},
	"barrow": {"ground": ["565c40", "a6a870"], "leaf": ["784a37", "d99753"], "pine": ["233f22", "5d783c"], "bloom": ["6e4260", "c289b0"], "rock": ["a6aaa8", "34393d"], "shrub": ["45381e", "92783e"]},
	"snow": {"snow": true, "ground": ["849cbe", "a2b6ce"], "leaf": ["7fa6bd", "cfdbe5"], "pine": ["265252", "99b8a8"], "bloom": ["8f7fb4", "dbd0e7"], "rock": ["a9b3c2", "364158"], "shrub": ["6d90a8", "d8e8f0"], "dust": "8c9ab2"},
	"frost": {"snow": true, "ground": ["8297ad", "a7b5c3"], "leaf": ["b3783a", "dac28b"], "pine": ["264f48", "82a88d"], "bloom": ["b85c62", "e7c3bc"], "rock": ["acb2bc", "38404e"], "shrub": ["96652f", "e0bc78"], "dust": "999ba5"},
	"night": {"snow": true, "ground": ["4c6078", "8ea2ae"], "leaf": ["2c5a7a", "78b2c0"], "pine": ["1b404c", "4b8274"], "bloom": ["7c5cb0", "d8c2f6"], "rock": ["9ca2b0", "2e3446"], "shrub": ["1e3b53", "507a8b"], "dust": "5c7290"},
	"sand": {"ground": ["91763a", "d8c373"], "leaf": ["2d4a22", "6e8541"], "pine": ["274a23", "688937"], "bloom": ["b8472c", "ffb066"], "rock": ["c6b297", "544138"], "shrub": ["425223", "8a8d41"], "dust": "f0d8a0"},
	"glass": {"ground": ["4a4c2c", "98945a"], "leaf": ["1f3c30", "6f9448"], "pine": ["1c3b25", "4f7a41"], "bloom": ["b8445c", "ffb09c"], "rock": ["b4acae", "3c3642"], "shrub": ["384622", "808540"], "petals": "ffb060"},
	"ember": {"molten": true, "ground": ["6c4f35", "bc9664"], "leaf": ["7e3a1b", "c59f38"], "pine": ["2f3c1c", "6c7a30"], "bloom": ["9c1f2c", "ff8050"], "rock": ["a7918d", "382e36"], "shrub": ["583716", "9e7a2f"], "dust": "54302c"},
	"ruby": {"ground": ["5e5152", "b19a88"], "leaf": ["53272f", "9a6c5e"], "pine": ["273c2e", "617f52"], "bloom": ["a02a5c", "ffb0c8"], "rock": ["a597a7", "372f3f"], "shrub": ["4b3227", "966d51"], "petals": "ffb0c8"},
}
## The painted sky, haze, and the two lights with their strength. The open sky goes from "low", the pale middle, over
## "top" to "deep". Its clouds are "cream" in the light, then "rose" or gold ("glow"), and "shade". "lamps" is how brightly the lamps shine on the ground.
const SKIES := {
	"morning": {"top": "4fb4cf", "low": "f6e4da", "haze": "f0d6ca", "sun": "ffdca0", "bright": 1.28, "fill": "b8bed4", "soft": 0.58,
			"cream": "fff0dc", "rose": "f58f92", "shade": "b8688a", "deep": "0f56b4", "glow": "fdb468"},
	"noon": {"top": "62bfd8", "low": "f4ece4", "haze": "e6e0de", "sun": "ffeccc", "bright": 1.26, "fill": "b8c4d8", "soft": 0.6,
			"cream": "fff6e8", "rose": "f7b0a8", "shade": "b08aaa", "deep": "1f6cc0", "glow": "fcc888", "near": 24.0, "far": 135.0, "curve": 1.4},
	"evening": {"top": "5aa6c8", "low": "f6dcc8", "haze": "eccbb8", "sun": "ffd090", "bright": 1.24, "fill": "bab6d0", "soft": 0.58,
			"cream": "ffe8c8", "rose": "f08878", "shade": "a85e80", "deep": "2a55a8", "glow": "fba85c", "near": 24.0, "far": 135.0, "curve": 1.4},
	"mist": {"top": "7fc0c4", "low": "eef0e4", "haze": "d6e0d8", "sun": "fbeac0", "bright": 1.2, "fill": "b0c4c8", "soft": 0.54,
			"cream": "fbf6e6", "rose": "e8c4b8", "shade": "94a0a8", "deep": "3f88a8", "glow": "f4d8a8", "near": 22.0, "far": 120.0, "curve": 1.3},
	"winter": {"top": "8cc4e0", "low": "eef0f8", "haze": "ccd8ea", "sun": "ffeeda", "bright": 0.94, "fill": "aec0ea", "soft": 0.5,
			"cream": "fffaf4", "rose": "f0c0cc", "shade": "9a9cc8", "deep": "3a78c4", "glow": "fcd8c0", "near": 24.0, "far": 130.0, "curve": 1.4},
	"night": {"top": "3c4a96", "low": "5f55a6", "haze": "4a4f9c", "sun": "93a4ff", "bright": 0.8, "fill": "6f78e4", "soft": 0.76,
			"cream": "f4c8a0", "rose": "8a62b0", "shade": "3c3682", "deep": "151c4c", "glow": "f0a878", "lamps": 1.6, "stars": 1.0},
	"sunset": {"top": "62b0cc", "low": "fbe0cc", "haze": "f2cfbe", "sun": "ffd898", "bright": 1.27, "fill": "bcc0d4", "soft": 0.6,
			"cream": "fff0d4", "rose": "f4867e", "shade": "b0608c", "deep": "2a60b4", "glow": "ffb05c", "near": 24.0, "far": 125.0, "curve": 1.4},
	"dusk": {"top": "5f58b4", "low": "c48cc8", "haze": "7c68b8", "sun": "a8a0ff", "bright": 0.78, "fill": "7068dc", "soft": 0.74,
			"cream": "ffd8a8", "rose": "b878b8", "shade": "544ea2", "deep": "1f2868", "glow": "ffb878", "lamps": 1.7, "stars": 1.0},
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
