class_name RuleBook
## Names, wording and examples for every rule.

const ORDER: Array[String] = ["precision", "range", "boxy", "bank", "mingle", "rose", "solitude",
	"match", "mismatch", "sizesep", "bricky", "area", "poly", "palisade", "watch", "gemini",
	"delta", "ineq", "diff"]

const NAMES := {
	"precision": "Precision", "range": "Range", "boxy": "Boxy", "bank": "Shape Bank",
	"mingle": "Mingle", "rose": "Rose Window", "solitude": "Solitude", "match": "Match",
	"mismatch": "Mismatch", "sizesep": "Size Separation", "bricky": "Bricky",
	"area": "Area Number", "poly": "Polyomino", "palisade": "Palisade", "watch": "Watchtower",
	"gemini": "Gemini", "delta": "Delta", "ineq": "Inequality", "diff": "Difference",
	"loose": "Loose lead",
}

const TEXT := {
	"precision": "Every piece has exactly {n} cells.",
	"range": "Every piece has {lo} to {hi} cells.",
	"boxy": "Every piece is a rectangle.",
	"bank": "Every piece is one of these shapes, turned or flipped.",
	"mingle": "Every piece is two of these shapes joined.",
	"rose": "Every piece holds one of each symbol.",
	"solitude": "No piece holds two symbols.",
	"match": "All pieces have the same shape.",
	"mismatch": "No two pieces have the same shape.",
	"sizesep": "Touching pieces differ in size.",
	"bricky": "Lead lines never cross. Three can meet, not four.",
	"area": "A number is the size of its piece.",
	"poly": "A small shape is the shape of its piece.",
	"palisade": "The mark shows the lead around its cell, in any turn.",
	"watch": "A corner number counts the pieces meeting there.",
	"gemini": "Same shape on both sides of the sign.",
	"delta": "Different shapes on each side of the sign.",
	"ineq": "The wide end of the sign faces the bigger piece.",
	"diff": "The number is the size difference across the lead.",
}

## Why a piece fails, shown when the player asks for a check.
const BROKEN := {
	"loose": "This lead stops short. It has to separate two pieces.",
	"precision": "This piece has {have} cells and needs {n}.",
	"range": "This piece has {have} cells. It needs {lo} to {hi}.",
	"boxy": "This piece is not a rectangle.",
	"bank": "This shape is not in the bank.",
	"mingle": "This piece is not two bank shapes joined.",
	"rose": "This piece needs exactly one of each symbol.",
	"solitude": "This piece holds more than one symbol.",
	"match": "These two pieces have different shapes.",
	"mismatch": "These two pieces have the same shape.",
	"sizesep": "These two touch and have the same size.",
	"bricky": "Four leads cross at this corner.",
	"area": "This piece has {have} cells and its number says {n}.",
	"poly": "This piece does not match its small shape.",
	"palisade": "The lead around this cell does not match its mark.",
	"watch": "{have} pieces meet here and the corner says {n}.",
	"gemini": "These two need the same shape.",
	"delta": "These two need different shapes.",
	"ineq": "The wide end has to face the bigger piece.",
	"diff": "These differ by {have} and the lead says {n}.",
}

## Small worked examples: "good" obeys the rule, "bad" breaks it.
const EXAMPLES := {
	"precision": {"rule": {"n": 3}, "good": ["aab", "abb"], "bad": ["aaa", "abb"]},
	"range": {"rule": {"lo": 2, "hi": 3}, "good": ["aab", "ccb"], "bad": ["aab", "aac"]},
	"boxy": {"good": ["aab", "aab"], "bad": ["aab", "abb"]},
	"bank": {"rule": {"shapes": ["XX/X."]}, "good": ["aab", "abb"], "bad": ["aaa", "bbb"]},
	"mingle": {"rule": {"shapes": ["XX"]}, "good": ["aaaa", "bbcc", "bbcc"], "bad": ["aaab", "bbbb", "cccc"]},
	"rose": {"good": ["aab", "abb"], "bad": ["abb", "abb"],
		"clues": [{"t": "symbol", "x": 0, "y": 0, "n": 0}, {"t": "symbol", "x": 1, "y": 0, "n": 1},
			{"t": "symbol", "x": 2, "y": 0, "n": 0}, {"t": "symbol", "x": 1, "y": 1, "n": 1}]},
	"solitude": {"good": ["aab", "aab"], "bad": ["aaa", "bbb"],
		"clues": [{"t": "symbol", "x": 0, "y": 0, "n": 0}, {"t": "symbol", "x": 2, "y": 0, "n": 0}]},
	"match": {"good": ["aab", "abb"], "bad": ["aab", "aab"]},
	"mismatch": {"good": ["aab", "aab"], "bad": ["aab", "abb"]},
	"sizesep": {"good": ["aab", "aab"], "bad": ["aab", "abb"]},
	"bricky": {"good": ["aabb", "cddd"], "bad": ["aabb", "ccdd"]},
	"area": {"good": ["aab", "abb"], "bad": ["aab", "aab"],
		"good_clues": [{"t": "area", "x": 0, "y": 0, "n": 3}, {"t": "area", "x": 2, "y": 1, "n": 3}],
		"bad_clues": [{"t": "area", "x": 0, "y": 0, "n": 3}, {"t": "area", "x": 2, "y": 1, "n": 3}]},
	"poly": {"good": ["aab", "abb"], "bad": ["aaa", "bbb"],
		"clues": [{"t": "poly", "x": 0, "y": 0, "shape": "XX/X."}]},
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
	"solitude": "A piece with no symbol is allowed.",
	"palisade": "Count the frame as lead. The mark tells you how many sides are closed and whether two closed sides touch or face each other. It never tells you which way it is turned.",
	"mingle": "The two shapes can be the same one twice.",
	"gemini": "The lead under the sign is fixed. Turned and flipped copies count as the same shape.",
	"delta": "The lead under the sign is fixed. The pieces may still have the same size.",
	"ineq": "The lead under the sign is fixed.",
	"diff": "The lead under the sign is fixed. A zero means equal size.",
	"watch": "Four cells touch a corner, so the count is between 1 and 4.",
	"bricky": "Think of a brick wall: seams stop at the next course.",
	"mismatch": "Turned and flipped copies count as the same shape.",
}


static func describe(type: String, rule: Dictionary) -> String:
	return TEXT[type].format(_ints(rule))


static func explain(problem: Dictionary) -> String:
	return BROKEN[problem.rule].format(_ints(problem.get("data", {})))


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
