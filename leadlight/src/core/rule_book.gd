class_name RuleBook
## Names, wording and examples for every rule.

const ORDER: Array[String] = ["precision", "range", "minimum", "maximum", "boxy", "nonboxy", "bank", "rose", "solitude",
	"match", "mismatch", "mingle", "sizesep", "bricky", "loopy", "area", "poly", "compass", "palisade", "watch",
	"gemini", "delta", "ineq", "diff"]

const NAMES := {
	"precision": "Precision", "range": "Range", "minimum": "Minimum", "maximum": "Maximum",
	"boxy": "Boxy", "nonboxy": "Non-Boxy", "bank": "Shape Bank",
	"mingle": "Mingle", "rose": "Rose Window", "solitude": "Solitude", "match": "Match",
	"mismatch": "Mismatch", "sizesep": "Size Separation", "bricky": "Bricky", "loopy": "Loopy", "compass": "Compass",
	"area": "Area Number", "poly": "Polyomino", "palisade": "Palisade", "watch": "Watchtower",
	"gemini": "Gemini", "delta": "Delta", "ineq": "Inequality", "diff": "Difference",
	"loose": "Loose lead",
}

const TEXT := {
	"precision": "Every piece has exactly {n} cell.|Every piece has exactly {n} cells.",
	"range": "Every piece has {lo} to {hi} cells.",
	"minimum": "Every piece has {n} cell or more.|Every piece has {n} cells or more.",
	"maximum": "Every piece has {n} cell.|Every piece has {n} cells or fewer.",
	"boxy": "Every piece is a rectangle.",
	"nonboxy": "No piece is a rectangle.",
	"bank": "Every piece is one of these shapes, turned or flipped.",
	"mingle": "Touching pieces have different shapes.",
	"rose": "Every piece holds one of each symbol.",
	"solitude": "Every piece holds just one symbol, number or mark.",
	"match": "All pieces have the same shape.",
	"mismatch": "No two pieces have the same shape.",
	"sizesep": "Touching pieces differ in size.",
	"bricky": "Lead lines never cross. Three can meet, not four.",
	"loopy": "Two or four leads meet at a point, never three. The frame counts.",
	"area": "A number is the size of its piece.",
	"poly": "A small shape is the shape of its piece.",
	"compass": "Each number counts the cells of its piece that lie further that way.",
	"palisade": "The mark shows the lead around its cell, in any turn.",
	"watch": "A corner number counts the pieces meeting there.",
	"gemini": "Same shape on both sides of the sign.",
	"delta": "Different shapes on each side of the sign.",
	"ineq": "The wide end of the sign faces the bigger piece.",
	"diff": "The number is the size difference across the lead.",
}

## The form for one or many goes by {have}, or by {hi} or {n} above.
## Why a piece fails, shown when the player asks for a check.
const BROKEN := {
	"loose": "This lead stops short. It has to separate two pieces.",
	"precision": "This piece has {have} cell and needs {n}.|This piece has {have} cells and needs {n}.",
	"range": "This piece has {have} cell. It needs {lo} to {hi}.|This piece has {have} cells. It needs {lo} to {hi}.",
	"minimum": "This piece has {have} cell and needs at least {n}.|This piece has {have} cells and needs at least {n}.",
	"maximum": "This piece has {have} cell and can have {n} at most.|This piece has {have} cells and can have {n} at most.",
	"boxy": "This piece is not a rectangle.",
	"nonboxy": "This piece is a rectangle.",
	"bank": "This shape is not in the bank.",
	"mingle": "These two touch and have the same shape.",
	"rose": "This piece needs exactly one of each symbol.",
	"solitude": "This piece holds {have} symbol or mark and needs one.|This piece holds {have} symbols or marks and needs one.",
	"match": "These two pieces have different shapes.",
	"mismatch": "These two pieces have the same shape.",
	"sizesep": "These two touch and have the same size.",
	"bricky": "Four leads cross at this corner.",
	"loopy": "Three leads meet at this point.",
	"area": "This piece has {have} cell and its number says {n}.|This piece has {have} cells and its number says {n}.",
	"poly": "This piece does not match its small shape.",
	"compass": "The compass says {n} {side}. This piece has {have}.",
	"palisade": "The lead around this cell does not match its mark.",
	"watch": "{have} piece meets here and the corner says {n}.|{have} pieces meet here and the corner says {n}.",
	"gemini": "These two need the same shape.",
	"delta": "These two need different shapes.",
	"ineq": "The wide end has to face the bigger piece.",
	"diff": "These differ by {have} and the lead says {n}.",
}

## Small worked examples: "good" obeys the rule, "bad" breaks it.
const EXAMPLES := {
	"precision": {"rule": {"n": 3}, "good": ["aab", "abb"], "bad": ["aaa", "abb"]},
	"range": {"rule": {"lo": 2, "hi": 3}, "good": ["aab", "ccb"], "bad": ["aab", "aac"]},
	"minimum": {"rule": {"n": 3}, "good": ["aaa", "bbb"], "bad": ["aab", "aab"]},
	"maximum": {"rule": {"n": 3}, "good": ["aab", "ccb"], "bad": ["aab", "aab"]},
	"boxy": {"good": ["aab", "aab"], "bad": ["aab", "abb"]},
	"nonboxy": {"good": ["aab", "abb"], "bad": ["aab", "aab"]},
	"bank": {"rule": {"shapes": ["XX/X."]}, "good": ["aab", "abb"], "bad": ["aaa", "bbb"]},
	"mingle": {"good": ["abbc", "abbc"], "bad": ["aabb", "aabb"]},
	"rose": {"good": ["aab", "abb"], "bad": ["abb", "abb"],
		"clues": [{"t": "symbol", "x": 0, "y": 0, "n": 0}, {"t": "symbol", "x": 1, "y": 0, "n": 1},
			{"t": "symbol", "x": 2, "y": 0, "n": 0}, {"t": "symbol", "x": 1, "y": 1, "n": 1}]},
	"solitude": {"good": ["aab", "aab"], "bad": ["aab", "aab"],
		"good_clues": [{"t": "symbol", "x": 0, "y": 0, "n": 0}, {"t": "area", "x": 2, "y": 0, "n": 2}],
		"bad_clues": [{"t": "symbol", "x": 0, "y": 0, "n": 0}, {"t": "area", "x": 1, "y": 1, "n": 4}]},
	"match": {"good": ["aab", "abb"], "bad": ["aab", "aab"]},
	"mismatch": {"good": ["aab", "aab"], "bad": ["aab", "abb"]},
	"sizesep": {"good": ["aab", "aab"], "bad": ["aab", "abb"]},
	"bricky": {"good": ["aabb", "cddd"], "bad": ["aabb", "ccdd"]},
	"loopy": {"good": ["aaaa", "abba", "aaaa"], "bad": ["aaaa", "abbb", "aaaa"]},
	"area": {"good": ["aab", "abb"], "bad": ["aab", "aab"],
		"good_clues": [{"t": "area", "x": 0, "y": 0, "n": 3}, {"t": "area", "x": 2, "y": 1, "n": 3}],
		"bad_clues": [{"t": "area", "x": 0, "y": 0, "n": 3}, {"t": "area", "x": 2, "y": 1, "n": 3}]},
	"poly": {"good": ["aab", "abb"], "bad": ["aaa", "bbb"],
		"clues": [{"t": "poly", "x": 0, "y": 0, "shape": "XX/X."}]},
	"compass": {"good": ["aab", "aab"], "bad": ["abb", "aab"],
		"clues": [{"t": "compass", "x": 0, "y": 1, "reach": [2, 0, 0, 2]}]},
	"palisade": {"good": ["aab", "acb", "ccb"], "bad": ["aaa", "bbb", "ccc"],
		"clues": [{"t": "palisade", "x": 0, "y": 0, "n": 2}, {"t": "palisade", "x": 1, "y": 1, "n": 4}]},
	"watch": {"good": ["aab", "ccb"], "bad": ["aab", "aab"], "clues": [{"t": "watch", "x": 2, "y": 1, "n": 3}]},
	"gemini": {"good": ["aab", "abb"], "bad": ["abb", "abb"], "clues": [{"t": "gemini", "x": 0, "y": 1, "d": 0}]},
	"delta": {"good": ["abb", "abb"], "bad": ["aab", "abb"], "clues": [{"t": "delta", "x": 0, "y": 1, "d": 0}]},
	"ineq": {"good": ["aab", "aab"], "bad": ["abb", "abb"], "good_clues": [{"t": "ineq", "x": 1, "y": 0, "d": 0, "n": 1}],
		"bad_clues": [{"t": "ineq", "x": 0, "y": 0, "d": 0, "n": 1}]},
	"diff": {"good": ["aab", "aab"], "bad": ["aab", "abb"], "good_clues": [{"t": "diff", "x": 1, "y": 0, "d": 0, "n": 2}],
		"bad_clues": [{"t": "diff", "x": 1, "y": 0, "d": 0, "n": 2}]},
}

## Extra line on the rule card for rules that are easy to misread.
const TIPS := {
	"rose": "Count one kind of symbol and you know how many pieces the pane has.",
	"solitude": "Everything drawn inside a cell counts, so you know how many pieces the pane has. Signs on the lead and at corners do not count.",
	"palisade": "Count the frame as lead. The mark tells you how many sides are closed and whether two closed sides touch or face each other. It never tells you which way it is turned.",
	"mingle": "Turned and flipped copies count as the same shape. Pieces that do not touch along an edge may repeat.",
	"gemini": "The lead under the sign is fixed. Turned and flipped copies count as the same shape.",
	"delta": "The lead under the sign is fixed. The pieces may still have the same size.",
	"ineq": "The lead under the sign is fixed.",
	"diff": "The lead under the sign is fixed. A zero means equal size.",
	"watch": "Four cells touch a corner, so the count is between 1 and 4.",
	"bricky": "Think of a brick wall: seams stop at the next course. Where the window has an inner corner, its frame counts as two leads.",
	"loopy": "A lead can never stop against the frame, so every line closes into a loop.",
	"nonboxy": "One cell alone is a rectangle, and so is a straight bar.",
	"compass": "The top number counts every cell of the piece in a higher row, not only the ones straight above. A side with no number can hold any count.",
	"mismatch": "Turned and flipped copies count as the same shape.",
}


## The name with the sizes it is about, such as "Range (3-6)".
static func heading(type: String, rule: Dictionary) -> String:
	if type == "range":
		return "%s (%d\u2013%d)" % [Words.of(NAMES[type]), rule.lo, rule.hi]
	return "%s (%d)" % [Words.of(NAMES[type]), rule.n] if type in ["precision", "minimum", "maximum"] else Words.of(NAMES[type])


static func describe(type: String, rule: Dictionary) -> String:
	var data := _ints(rule)
	return Words.count(TEXT[type], data.get("hi", data.get("n", 0)), data)


static func explain(problem: Dictionary) -> String:
	var data := _ints(problem.get("data", {}))
	if data.has("side"):
		data.side = Words.of(data.side)
	return Words.count(BROKEN[problem.rule], data.get("have", 0), data)


static func _ints(d: Dictionary) -> Dictionary:
	var out := {}
	for k in d:
		out[k] = int(d[k]) if d[k] is float else d[k]
	return out


static func example(type: String, good: bool) -> Pane:
	var ex: Dictionary = EXAMPLES[type]
	var rows: Array = ex["good" if good else "bad"]
	var blank: Array[String] = []
	for r: String in rows:
		blank.append(".".repeat(r.length()))
	var d := {"rows": blank, "solution": rows, "rules": [], "clues": []}
	d.clues = ex.get("good_clues" if good else "bad_clues", ex.get("clues", []))
	if d.clues.is_empty() or type == "rose" or type == "solitude":
		var rule: Dictionary = ex.get("rule", {}).duplicate()
		rule["t"] = type
		d.rules = [rule]
	return Pane.from_dict(d)
