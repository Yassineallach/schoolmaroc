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
	{"name": "Crookback Wood", "intro": "No rectangles", "look": "rose", "sights": ["twisted", "twisted", "toadstool", "rock", "bush"], "mark": ""},
	{"name": "Weathervane Moor", "intro": "The compass", "look": "moor", "sights": ["bush", "rock", "stone", "twisted"], "mark": "windmill"},
	{"name": "Ringstone Isle", "intro": "Lead in loops", "look": "ring", "sights": ["stone", "rock", "bush", "tree"], "mark": "circle", "sky": "sunset"},
	{"name": "Orchard Steps", "intro": "Numbers that count", "look": "orchard", "sights": ["blossom", "blossom", "tree", "goods"], "mark": "well"},
	{"name": "The Wren Gardens", "intro": "One of each symbol", "look": "meadow", "sights": ["rose", "column", "blossom", "bush"], "mark": "pavilion"},

	{"name": "Cooper's Row", "intro": "Rectangles only", "look": "town", "sights": ["house", "goods", "tree", "lamp"], "mark": "well"},
	{"name": "Slate Market", "intro": "Shapes from the bank", "look": "slate", "sights": ["goods", "house", "lamp", "goods", "bush"], "mark": "pavilion"},
	{"name": "Locksmith's Yard", "intro": "Shapes in sight", "look": "town", "sights": ["house", "lamp", "goods", "rock"], "mark": "tower"},
	{"name": "Masons' Terrace", "intro": "No crossed leads", "look": "slate", "sights": ["column", "stone", "goods", "tree"], "mark": "gate"},
	{"name": "Candle Street", "intro": "One mark to a piece", "look": "autumn", "sights": ["lamp", "house", "lamp", "tree"], "mark": "tower"},
	{"name": "The Mirror House", "intro": "All pieces alike", "look": "town", "sights": ["column", "rose", "lamp", "bush"], "mark": "pavilion"},
	{"name": "The Motley Fair", "intro": "No two alike", "look": "orchard", "sights": ["goods", "blossom", "house", "lamp", "rose"], "mark": "windmill"},

	{"name": "Twin Herons", "intro": "Pairs across the lead", "look": "fen", "sights": ["reeds", "tree", "bush", "rock"], "mark": ""},
	{"name": "Odd Stones", "intro": "Strangers across the lead", "look": "barrow", "sights": ["stone", "stone", "rock", "twisted"], "mark": "circle"},
	{"name": "Fenwatch", "intro": "Corners and towers", "look": "fen", "sights": ["reeds", "pine", "rock", "bush"], "mark": "lighthouse"},
	{"name": "The Broken Weir", "intro": "Outlines", "look": "moss", "sights": ["crag", "pine", "rock", "reeds"], "mark": "gate"},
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
## Ground, leaves, pine needles and blossom, dark to light.
const LOOKS := {
	"landing": {"ground": ["4f7a2a", "9abf4a"], "leaf": ["3f6b1f", "a3c545"], "pine": ["2c5a35", "6d9c4c"], "bloom": ["b8546c", "f6b9c0"]},
	"rose": {"ground": ["52803a", "a3c65c"], "leaf": ["477326", "b0cc55"], "pine": ["2c5a35", "6d9c4c"], "bloom": ["b9486a", "f9b6c4"]},
	"cliff": {"ground": ["566f38", "93a852"], "leaf": ["4b6a27", "a9b84a"], "pine": ["1f4a35", "5a8a4d"], "bloom": ["a63d24", "e98a3c"]},
	"autumn": {"ground": ["7a7030", "c2a24a"], "leaf": ["a8481c", "f0b03c"], "pine": ["35572f", "86934a"], "bloom": ["8f2f1d", "e4722e"]},
	"moss": {"ground": ["3f6f4a", "86ac66"], "leaf": ["2d6450", "82b877"], "pine": ["1d4c48", "4f8f78"], "bloom": ["5f5a9c", "b9b2e6"]},
	"gold": {"ground": ["74803a", "bfc063"], "leaf": ["8c7a20", "e8cf58"], "pine": ["35572f", "86934a"], "bloom": ["d29a86", "fff0de"]},
	"shoal": {"ground": ["a8935a", "e6d598"], "leaf": ["4f7f3a", "aecb62"], "pine": ["2f6348", "78a866"], "bloom": ["c65c3e", "ffbf84"]},
	"meadow": {"ground": ["5a8a2c", "b2d352"], "leaf": ["4a8024", "b4da54"], "pine": ["2c6238", "78a850"], "bloom": ["c24a78", "ffcadb"]},
	"moor": {"ground": ["6d6243", "b3a06c"], "leaf": ["6d4f82", "c09ad2"], "pine": ["3c5638", "82925a"], "bloom": ["7a4590", "d7a4e2"]},
	"orchard": {"ground": ["57862f", "a8cb4e"], "leaf": ["4b7d28", "a4cf4e"], "pine": ["2c5a35", "6d9c4c"], "bloom": ["d97f94", "fff1f0"]},
	"town": {"ground": ["857a58", "c6b98c"], "leaf": ["527834", "a6bf56"], "pine": ["31592f", "7c9548"], "bloom": ["a5422c", "ee9c4c"]},
	"slate": {"ground": ["596a62", "9cae96"], "leaf": ["3d6b4c", "8fb873"], "pine": ["244f45", "5f8f74"], "bloom": ["4c5f96", "b2c6ec"]},
	"ring": {"story": true, "ground": ["47561c", "a9a640"], "leaf": ["14301a", "3f6a27"], "pine": ["112e26", "42693c"], "bloom": ["b8506e", "ffb8b0"], "rock": ["949ba6", "2c3442"], "shrub": ["46551c", "959c3e"]},
	"fen": {"ground": ["3e6146", "84a566"], "leaf": ["3a6a44", "92b966"], "pine": ["1e4d40", "559070"], "bloom": ["46669a", "a6c6ea"]},
	"marsh": {"ground": ["5f6a32", "a8aa56"], "leaf": ["6a7428", "c0c258"], "pine": ["35572f", "7f9148"], "bloom": ["8a5a2c", "e2b05e"]},
	"barrow": {"ground": ["4b5c40", "8c9d62"], "leaf": ["7c3826", "d57c3c"], "pine": ["28503a", "68895a"], "bloom": ["6e3a5e", "c88ab4"]},
	"snow": {"snow": true, "ground": ["9fb6d0", "d3e0ec"], "leaf": ["7fa6bd", "e6f3f9"], "pine": ["2f6468", "c6dfe2"], "bloom": ["8f7fb4", "ebe0f6"]},
	"frost": {"snow": true, "ground": ["9ab0bc", "d2ddde"], "leaf": ["b3783a", "f2d797"], "pine": ["2f6058", "a2c6b8"], "bloom": ["b85c62", "f8d2c8"]},
	"night": {"snow": true, "ground": ["33526c", "7298a4"], "leaf": ["2c5a7a", "78b2c0"], "pine": ["1f485e", "4e8c92"], "bloom": ["7c5cb0", "d8c2f6"]},
	"sand": {"ground": ["b08648", "ecce8a"], "leaf": ["56803c", "b4cc66"], "pine": ["3a6640", "8aa85c"], "bloom": ["b8472c", "ffb066"]},
	"glass": {"ground": ["9c6a4a", "dcae7c"], "leaf": ["2a7472", "8ccfb6"], "pine": ["1f5a5a", "66a894"], "bloom": ["c43a58", "ffa69c"]},
	"ember": {"molten": true, "ground": ["6c4034", "b47860"], "leaf": ["b43c1c", "ffb03e"], "pine": ["4a4a2c", "93894a"], "bloom": ["9c1f2c", "ff8050"]},
	"ruby": {"ground": ["67506a", "b494a8"], "leaf": ["862848", "ea7e8e"], "pine": ["3a4a62", "7c94a8"], "bloom": ["a02a5c", "ffb0c8"]},
}
## Sky overhead and at the horizon, haze, and the two lights with their strength. Clouds are white over blue
## unless "cloud", "deep" and "glow" say otherwise: where light falls on them, below them, and what the light turns to.
## "far" is where the haze hides everything, in metres.
const SKIES := {
	"morning": {"top": "35566b", "low": "e6c9a0", "under": "7f97a3", "haze": "a6cbe6", "sun": "fff0d2", "bright": 0.57, "fill": "a7b4e0", "soft": 0.52},
	"noon": {"top": "3478a4", "low": "d8ebe2", "under": "7fa6b0", "haze": "a4d6e8", "sun": "fff6e0", "bright": 0.6, "fill": "a9bfe2", "soft": 0.54},
	"evening": {"top": "565a80", "low": "f4b98a", "under": "a08a8c", "haze": "e6c0a4", "sun": "ffdcb0", "bright": 0.6, "fill": "b0a6d6", "soft": 0.5},
	"mist": {"top": "4c6b70", "low": "d2dcc0", "under": "8ca095", "haze": "b8d0c2", "sun": "f6f2d8", "bright": 0.52, "fill": "a4bcc4", "soft": 0.56},
	"winter": {"top": "5f80ae", "low": "ecf0f6", "under": "9aaec4", "haze": "d2e2f2", "sun": "fff4ea", "bright": 0.5, "fill": "acbde8", "soft": 0.54},
	"night": {"top": "141c3c", "low": "4c5a8c", "under": "2a3458", "haze": "46588a", "sun": "b8c8ff", "bright": 0.4, "fill": "8894d0", "soft": 0.5},
	"sunset": {"top": "4a78b8", "low": "ffc79a", "under": "b98aa0", "haze": "f2b8b0", "sun": "ffdcae", "bright": 0.92, "fill": "a9b4e8", "soft": 0.4, "story": 1.0, "cloud": "ffbcae", "deep": "4f8fd0", "glow": "ffdc9c", "far": 150.0},
	"dusk": {"top": "3a3764", "low": "f2a07e", "under": "8a6a80", "haze": "d89c9c", "sun": "ffd2a6", "bright": 0.58, "fill": "aa9cd8", "soft": 0.52},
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
