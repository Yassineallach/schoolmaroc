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
## Ground, leaves, pine needles, blossom, rock and low bushes. All go from dark to light but rock, which starts with
## its lit side. "dust" is the earth of the paths, "petals" the small flowers in the grass.
const LOOKS := {
	"landing": {"ground": ["44591f", "9eac46"], "leaf": ["2f5418", "86a83c"], "pine": ["2c5a35", "6d9c4c"], "bloom": ["b8546c", "f6b9c0"], "rock": ["b3a892", "453d3c"], "shrub": ["4c6420", "a3b04a"]},
	"rose": {"ground": ["475f2c", "a2b054"], "leaf": ["34591f", "8cac46"], "pine": ["2c5a35", "6d9c4c"], "bloom": ["b9486a", "f9b6c4"], "rock": ["aca6a6", "3e3c46"], "shrub": ["44632c", "98b052"], "petals": "ff9ab4"},
	"cliff": {"ground": ["4c5e2c", "a09c48"], "leaf": ["3a551f", "8c9c40"], "pine": ["1f4a35", "5a8a4d"], "bloom": ["a63d24", "e98a3c"], "rock": ["b99f82", "4c3934"], "shrub": ["50601f", "a8a044"]},
	"autumn": {"ground": ["6e6028", "bf9c44"], "leaf": ["a8481c", "f0b03c"], "pine": ["35572f", "86934a"], "bloom": ["8f2f1d", "e4722e"], "rock": ["b29a80", "49352f"], "shrub": ["7c4a1c", "dba23c"]},
	"moss": {"ground": ["3a583c", "849a5a"], "leaf": ["214c40", "68a068"], "pine": ["1d4c48", "4f8f78"], "bloom": ["5f5a9c", "b9b2e6"], "rock": ["93a39c", "293c3e"], "shrub": ["2c5a48", "7aa876"], "petals": "c4bcf0"},
	"gold": {"ground": ["6a7030", "bcb657"], "leaf": ["8c7a20", "e8cf58"], "pine": ["35572f", "86934a"], "bloom": ["d29a86", "fff0de"], "rock": ["c2b292", "544634"], "shrub": ["6c6a20", "ccbc50"]},
	"shoal": {"ground": ["8a7c4c", "ddcb8c"], "leaf": ["3a6430", "8caa54"], "pine": ["2f6348", "78a866"], "bloom": ["c65c3e", "ffbf84"], "rock": ["c6b59a", "584c46"], "shrub": ["4c6e30", "a6b858"]},
	"meadow": {"ground": ["4c6a24", "b0bc4c"], "leaf": ["356420", "8cb444"], "pine": ["2c6238", "78a850"], "bloom": ["c24a78", "ffcadb"], "rock": ["aaaa9e", "3c4242"], "shrub": ["466c20", "a6c448"], "petals": "fff0c0"},
	"moor": {"ground": ["5a5236", "aa9860"], "leaf": ["6d4f82", "c09ad2"], "pine": ["3c5638", "82925a"], "bloom": ["7a4590", "d7a4e2"], "rock": ["9490a2", "322f42"], "shrub": ["553a6c", "b288c6"], "petals": "d9a2ec"},
	"orchard": {"ground": ["466026", "a6b04c"], "leaf": ["356021", "82aa42"], "pine": ["2c5a35", "6d9c4c"], "bloom": ["d97f94", "fff1f0"], "rock": ["b6a694", "4a3d3a"], "shrub": ["44661f", "9cb844"], "petals": "fff1f0"},
	"town": {"ground": ["6f6a42", "bcb07a"], "leaf": ["3c5c2a", "889c4a"], "pine": ["31592f", "7c9548"], "bloom": ["a5422c", "ee9c4c"], "rock": ["b8a88e", "4b413f"], "shrub": ["56682c", "a8ac50"]},
	"slate": {"ground": ["4c5e52", "92a486"], "leaf": ["2c5240", "74a068"], "pine": ["244f45", "5f8f74"], "bloom": ["4c5f96", "b2c6ec"], "rock": ["8f9cac", "29323f"], "shrub": ["38604a", "86a86c"], "petals": "b2c6ec"},
	"ring": {"ground": ["47561c", "a9a640"], "leaf": ["14301a", "3f6a27"], "pine": ["112e26", "42693c"], "bloom": ["b8506e", "ffb8b0"], "rock": ["949ba6", "2c3442"], "shrub": ["46551c", "959c3e"]},
	"fen": {"ground": ["38563a", "84985a"], "leaf": ["28523a", "749e5a"], "pine": ["1e4d40", "559070"], "bloom": ["46669a", "a6c6ea"], "rock": ["869a92", "25373b"], "shrub": ["31583a", "82a658"], "petals": "a6c6ea"},
	"marsh": {"ground": ["545c2a", "a2a24e"], "leaf": ["50581f", "a2a44e"], "pine": ["35572f", "7f9148"], "bloom": ["8a5a2c", "e2b05e"], "rock": ["9c9678", "383a2c"], "shrub": ["5c6424", "b0b04e"]},
	"barrow": {"ground": ["424f36", "889658"], "leaf": ["7c3826", "d57c3c"], "pine": ["28503a", "68895a"], "bloom": ["6e3a5e", "c88ab4"], "rock": ["989a8e", "33362f"], "shrub": ["5e3a24", "b87a40"]},
	"snow": {"snow": true, "ground": ["8ca4c4", "bccfe2"], "leaf": ["7fa6bd", "e6f3f9"], "pine": ["2f6468", "c6dfe2"], "bloom": ["8f7fb4", "ebe0f6"], "rock": ["a2b2ca", "36476a"], "shrub": ["6d90a8", "d8e8f0"], "dust": "b4c0d4"},
	"frost": {"snow": true, "ground": ["8a9fb2", "c2ced6"], "leaf": ["b3783a", "f2d797"], "pine": ["2f6058", "a2c6b8"], "bloom": ["b85c62", "f8d2c8"], "rock": ["a8b0be", "3a4456"], "shrub": ["96652f", "e0bc78"], "dust": "c4c2c4"},
	"night": {"snow": true, "ground": ["4c6078", "8ea2ae"], "leaf": ["2c5a7a", "78b2c0"], "pine": ["1f485e", "4e8c92"], "bloom": ["7c5cb0", "d8c2f6"], "rock": ["8790a6", "262c46"], "shrub": ["264a68", "6498ae"], "dust": "5c7290"},
	"sand": {"ground": ["b08648", "ecce8a"], "leaf": ["426830", "98ae58"], "pine": ["3a6640", "8aa85c"], "bloom": ["b8472c", "ffb066"], "rock": ["d8b07a", "6e462c"], "shrub": ["56703a", "b0b45c"], "dust": "f0d8a0"},
	"glass": {"ground": ["9c6a4a", "dcae7c"], "leaf": ["2a7472", "8ccfb6"], "pine": ["1f5a5a", "66a894"], "bloom": ["c43a58", "ffa69c"], "rock": ["bd9270", "4c2e2c"], "shrub": ["2c645e", "84b89c"]},
	"ember": {"molten": true, "ground": ["7c4e40", "c48e74"], "leaf": ["b43c1c", "ffb03e"], "pine": ["4a4a2c", "93894a"], "bloom": ["9c1f2c", "ff8050"], "rock": ["a07468", "3a2428"], "shrub": ["8a341c", "e08a34"], "dust": "54302c"},
	"ruby": {"ground": ["67506a", "b494a8"], "leaf": ["862848", "ea7e8e"], "pine": ["3a4a62", "7c94a8"], "bloom": ["a02a5c", "ffb0c8"], "rock": ["9c8098", "392639"], "shrub": ["6c2844", "cc6c80"], "petals": "ffb0c8"},
}
## Sky overhead and at the horizon, haze, and the two lights with their strength. Banks of cloud lie below:
## "cream" where the light falls on them, "rose" beside it, "shade" under them, "deep" in the gaps and "glow" at the edges.
const SKIES := {
	"morning": {"top": "4f8cbc", "low": "ffdcb4", "haze": "f4d2ba", "sun": "ffe6bc", "bright": 0.92, "fill": "a9bcec", "soft": 0.42,
			"cream": "fff3dc", "rose": "ffc8a2", "shade": "c795a0", "deep": "55a9cf", "glow": "ffcf78"},
	"noon": {"top": "3b86c4", "low": "dcecec", "haze": "cbe3ec", "sun": "fff0d0", "bright": 0.95, "fill": "a9c4ee", "soft": 0.42,
			"cream": "fffcf2", "rose": "d9e6f2", "shade": "86aed2", "deep": "3a98cc", "glow": "fff0c0"},
	"evening": {"top": "5a6cab", "low": "ffbe84", "haze": "f0b892", "sun": "ffd09a", "bright": 0.92, "fill": "a8a6e2", "soft": 0.42,
			"cream": "ffe8c4", "rose": "ff9f74", "shade": "965c84", "deep": "5474b0", "glow": "ffb04e"},
	"mist": {"top": "5f8a8c", "low": "dde6cc", "haze": "c2d6ca", "sun": "f8efcc", "bright": 0.84, "fill": "a2c0c4", "soft": 0.46,
			"cream": "f2f5e2", "rose": "bad0c0", "shade": "76a09a", "deep": "4f8c92", "glow": "e6e8a8"},
	"winter": {"top": "5a86c0", "low": "eef2fa", "haze": "d4e2f4", "sun": "fff0e0", "bright": 0.72, "fill": "a6bcee", "soft": 0.42,
			"cream": "ffffff", "rose": "ccd8f4", "shade": "90a4d8", "deep": "4d88c6", "glow": "ffe6dc"},
	"night": {"top": "141c3c", "low": "4c5a8c", "haze": "3c4c80", "sun": "b8c8ff", "bright": 0.85, "fill": "8c9ae0", "soft": 0.62,
			"cream": "93a6de", "rose": "5a69ae", "shade": "343f7c", "deep": "161f4c", "glow": "8f7cd0"},
	"sunset": {"top": "4a78b8", "low": "ffc79a", "haze": "f2b8b0", "sun": "ffdcae", "bright": 0.92, "fill": "a9b4e8", "soft": 0.4,
			"cream": "fff2e0", "rose": "ffb399", "shade": "bd7094", "deep": "3087ba", "glow": "ffa85c"},
	"dusk": {"top": "41407c", "low": "f69c7a", "haze": "d48f9c", "sun": "ffc896", "bright": 0.9, "fill": "a094dc", "soft": 0.44,
			"cream": "ffdcb4", "rose": "ee8480", "shade": "744a8c", "deep": "353c80", "glow": "ff9a4c"},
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
