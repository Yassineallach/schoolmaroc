class_name Crew
extends RefCounted
## Racers who play a whole show together, in pairs or in fours. Every round brings points for the crew. The best crews
## go on with all their members, also those who fell, and in the final one winner is enough.

const NAMES := ["PANCAKES", "THUNDER", "PICKLES", "COMETS", "MITTENS", "WALRUSES", "NOODLES", "SPARKS",
	"TURNIPS", "BUBBLES", "BISCUITS", "LANTERNS", "PEBBLES", "WAFFLES", "KITES", "MUSTARD"]
const COLORS := ["ffd23f", "4cc9f0", "7ed957", "ff7a59", "c9a2ff", "5fe3d0", "ff8fc7", "ffa62b",
	"9be15d", "8ecbff", "e8b27a", "ffe48a", "b8c0d9", "f7b267", "7fe0b0", "f2d024"]

var name := ""
var color := Color.WHITE
var members: Array = []
var points := 0
var place := 1               # 1 is best; crews with the same points share a place
var through := false         # goes on to the next round

## Splits the racers into crews. The first one in the list, the player, gets the partners next in the list.
static func split(racers: Array, size: int) -> Array:
	var order := range(NAMES.size())
	order.shuffle()
	var out := []
	for i in racers.size() / size:
		var c := Crew.new()
		c.name = NAMES[order[i]]
		c.color = Color(COLORS[order[i]])
		c.members = racers.slice(i * size, (i + 1) * size)
		for m in c.members:
			m.crew = c
		out.append(c)
	return out

## The crews these racers belong to.
static func of(racers: Array) -> Array:
	var out := []
	for r in racers:
		if r.crew and not out.has(r.crew):
			out.append(r.crew)
	return out

## What to call them in counts: "pairs" or "crews".
func kind() -> String:
	return "pairs" if members.size() == 2 else "crews"

func alive() -> int:
	return members.filter(func(c): return c.status == "active").size()

func score() -> int:
	return members.reduce(func(a, c): return a + c.score, 0)

## When the last point came in: settles ties, the crew that got there first is ahead.
func score_t() -> float:
	return members.reduce(func(a, c): return maxf(a, c.score_t), 0.0)

## Best first, and gives every crew its place. The same points: whoever had them first, then whoever has the best member.
static func rank(crews: Array) -> Array:
	var list := crews.duplicate()
	var key := {}
	for q in list:
		key[q] = [q.points, -q.score_t(), q.members.reduce(func(a, c): return maxi(a, c.worth), 0)]
	list.sort_custom(func(a, b):
		for k in 3:
			if key[a][k] != key[b][k]:
				return key[a][k] > key[b][k]
		return false)
	for i in list.size():
		list[i].place = list[i - 1].place if i > 0 and key[list[i - 1]] == key[list[i]] else i + 1
	return list

static func nth(n: int) -> String:
	return "%d%s" % [n, "th" if n % 100 in [11, 12, 13] else {1: "st", 2: "nd", 3: "rd"}.get(n % 10, "th")]
