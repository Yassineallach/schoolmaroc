extends Course
## Survival: four floors of crumbling cells above each other. The last ones standing qualify.
## Layouts: plain floors, islands like blossoms joined by single cells, and a hill in terraces with golden cells.

const FLOORS := 4
const DROP := 6.4                 # from one floor to the next
const RINGS := 9
const PETALS := [Color("ff8fc0"), Color("8fc4ff"), Color("ffb45c"), Color("c0a2ff"), Color("7fe0c4"), Color("ff8f8f"), Color("ffe07a")]
const STEP := 0.7                 # one terrace of the hill

var arena: HexArena

func _init() -> void:
	mode = "survival"
	kill_y = -DROP * (FLOORS - 1) - 6.5
	sea_y = kill_y - 3.5
	duration = 150.0
	custom_ai = true
	flyover = [Vector3(0, 30, 40), Vector3(30, 18, 0), Vector3(0, 14, -30), Vector3(-24, 10, 0), Vector3(0, 12, 22)]

func build(k: Kit, _round) -> void:
	arena = HexArena.new(k, [_floors, _blossoms, _hill][layout].call(), RINGS, 1.1)
	k.bleachers(Vector3(0, -2, -34), 0.0, 22)
	k.bleachers(Vector3(0, -2, 34), PI, 22)
	var cols := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0")]
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 32, 8, sin(a) * 32), cols[i % 3])
	finish_area = {"x": [-6.0, 6.0], "z": [-6.0, 6.0]}

func _floors() -> Array:
	return range(FLOORS).map(func(i): return {"y": -DROP * i, "color": [Color("ffb84d"), Color("7c9cff"), Color("6fe0a8"), Color("ff8fc0")][i]})

## Seven blossoms: five cells across, their middles six cells apart, so one cell between two of them is the stem.
static func heart(i: int) -> Vector2i:
	return Vector2i.ZERO if i == 0 else HexArena.AROUND[i - 1] * 6

static func blossom_of(c: Vector2i) -> int:
	for i in 7:
		if HexArena.ring_of(c - heart(i)) <= 2:
			return i
	return -1

func _blossoms() -> Array:
	var cells := HexArena.disc(RINGS - 1).filter(func(c): return blossom_of(c) >= 0)
	for i in 6:
		cells.append(HexArena.AROUND[i] * 3)                                                   # from the middle one out
		cells.append(HexArena.AROUND[i] * 6 + (HexArena.AROUND[(i + 1) % 6] - HexArena.AROUND[i]) * 3)       # and all round
	var tone := func(c: Vector2i) -> Color:
		var i := blossom_of(c)
		if i < 0:
			return Color("6fd08a")
		return Color("ffd83d") if c == heart(i) and i > 0 else (PETALS[i] if HexArena.ring_of(c - heart(i)) > 0 else Color("ff9d5c"))
	var spokes := HexArena.disc(RINGS).filter(func(c): return mini(absi(c.x), mini(absi(c.y), absi(c.x + c.y))) <= 1)
	# the next two floors are darker, so nobody takes them for petals; the last one stands out from the water
	return [{"y": 0.0, "color": Color("6fd08a"), "cells": cells, "tone": tone},
		{"y": -DROP, "color": Color("6a78d8"), "cells": HexArena.disc(RINGS).filter(func(c): return HexArena.ring_of(c) >= 4)},
		{"y": -DROP * 2.0, "color": Color("2f9aa8"), "cells": spokes},
		{"y": -DROP * 3.0, "color": Color("e0924a")}]

## A hill, a bowl under it and two flat floors. Golden cells stand far enough apart that nobody can stay on them.
static func rise(c: Vector2i) -> float:
	return STEP * [3, 3, 2, 2, 1, 1, 0, 0, 0, 0][HexArena.ring_of(c)]

func _hill() -> Array:
	var gold := func(shift: int) -> Callable: return func(c: Vector2i) -> bool: return posmod(c.x + 3 * c.y + shift, 7) == 0
	var tones := [Color("ff9a94"), Color("ffb7a6"), Color("ffd6c2"), Color("fff1e2")]
	return [{"y": 0.0, "color": Color("ffb7a6"), "lift": rise, "gold": gold.call(0), "tone": func(c: Vector2i) -> Color: return tones[roundi(rise(c) / STEP)]},
		{"y": -DROP, "color": Color("a58cff"), "lift": func(c: Vector2i) -> float: return STEP * (2.0 if HexArena.ring_of(c) >= 7 else (1.0 if HexArena.ring_of(c) >= 5 else 0.0)),
			"tone": func(c: Vector2i) -> Color: return Color("d6c8ff") if HexArena.ring_of(c) >= 7 else (Color("bba8ff") if HexArena.ring_of(c) >= 5 else Color("9d86f7"))},
		{"y": -DROP * 2.0, "color": Color("6fd8e0"), "gold": gold.call(3)},
		{"y": -DROP * 3.0, "color": Color("7fe08f"), "cells": HexArena.disc(RINGS - 1)}]

func spawns(n: int) -> Array:
	if layout == 1:
		# a few on every blossom, all of them on petals
		var out := []
		for i in n:
			var c: Vector2i = heart(i % 7) + HexArena.AROUND[(i / 7 * 5 + i) % 6]
			var p := HexArena.middle_of(c)
			out.append({"pos": Vector3(p.x, 1.4, p.y), "yaw": atan2(-p.x, -p.y)})
		out.shuffle()
		return out
	var all := Course.ring_spawns(n, 1.4, 14.0)
	if layout == 2:
		for s in all:
			s.pos.y += STEP * 3.0          # they drop onto their terrace
	return all

func on_tile(tile, _c) -> void:
	arena.touch(tile)

func update(_t: float, dt: float, _round) -> void:
	arena.update(dt)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	return arena.bot_think(b, dt, t, think)
