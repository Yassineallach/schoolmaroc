extends Course
## Final survival on crumbling floors over the water. Last one standing wins. Three layouts, see Courses.LAYOUTS.

const TURN := 7.0                  # so far down one turn of the ramp leads
const RINGS := 6

var arena: HexArena
var auto_t := 0.0
var next_ring := 6.0
var fallen := 0                    # rings that have gone: first those of the upper floor, from the outside in

func _init() -> void:
	mode = "survival"
	kill_y = -22.0
	sea_y = -26.0
	duration = 240.0
	custom_ai = true
	freeze_until_go = true
	flyover = [Vector3(0, 30, 34), Vector3(26, 12, 0), Vector3(0, 4, -24), Vector3(-20, 6, 0), Vector3(0, 10, 18)]
	finish_area = {"x": [-4.0, 4.0], "z": [-4.0, 4.0]}

func arrange() -> void:
	if layout == 1:
		kill_y = -27.0
		sea_y = -31.0
		flyover = [Vector3(0, 27, 38), Vector3(31, 9, 6), Vector3(4, -3, -33), Vector3(-29, -4, 0), Vector3(-6, 9, 27)]

func build(k: Kit, _round) -> void:
	match layout:
		1:
			_corkscrew(k)
		2:
			_closing_in(k)
		_:
			arena = HexArena.new(k, [{"y": 0.0, "color": Color("ff7ab8")}, {"y": -7.0, "color": Color("ffd23f")}, {"y": -14.0, "color": Color("5fd4ff")}], RINGS, 0.95)
			k.sweeper(Vector3(0, 0.4, 0), 14.0, 0.55, func(t: float) -> float: return 0.9 * t + 0.004 * t * t, 1.0, 0.0, 1, 0.38, Mats.ORANGE, 6.5, true, false, true, 2.2)
	var cols := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0")]
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 24, 6, sin(a) * 24), cols[i % 3])

## Where a cell lies on its turn: 0 at the top, 1 where the next turn begins.
static func along(c: Vector2i) -> float:
	return fposmod(HexArena.middle_of(c).angle() / TAU, 1.0)

## A ramp of crumbling cells, three times round a tower.
func _corkscrew(k: Kit) -> void:
	var belt := HexArena.disc(RINGS).filter(func(c: Vector2i) -> bool: return HexArena.ring_of(c) > 2)
	var turns := []
	for i in 3:
		var from: Color = [Color("ff7ab8"), Color("ffb347"), Color("7f8cff")][i]
		var to: Color = [Color("ffb347"), Color("7f8cff"), Color("3fd0c9")][i]
		turns.append({"y": -TURN * i, "color": from, "cells": belt, "bare": true, "lift": func(c: Vector2i) -> float: return -TURN * along(c), "tone": func(c: Vector2i) -> Color: return from.lerp(to, along(c))})
	arena = HexArena.new(k, turns, RINGS, 0.75)
	arena.wind()
	# high up is a good place, as long as the way does not end there
	arena.bias = func(tile: Dictionary) -> float: return 0.16 * tile.y
	k.root.add_child(World.prop("finals", "tower"))
	k.solid([[Mats.tube(4.4, 4.4, 39.0, 40), Transform3D(Basis(), Vector3(0, -16.4, 0)), Mats.PURPLE], [Mats.tube(4.95, 4.75, 1.4, 40), Transform3D(Basis(), Vector3(0, 3.8, 0)), Mats.PURPLE],
		[Mats.tube(5.35, 5.45, 0.6, 40), Transform3D(Basis(), Vector3(0, 4.65, 0)), Mats.PURPLE], [Mats.tube(5.4, 4.65, 0.55, 40), Transform3D(Basis(), Vector3(0, 5.22, 0)), Mats.PURPLE],
		[Mats.tube(4.65, 3.5, 1.2, 40), Transform3D(Basis(), Vector3(0, 6.1, 0)), Mats.PURPLE], [Mats.tube(3.6, 1.45, 3.0, 40), Transform3D(Basis(), Vector3(0, 8.2, 0)), Mats.PURPLE], [Mats.tube(1.45, 0.3, 1.4, 40), Transform3D(Basis(), Vector3(0, 10.4, 0)), Mats.PURPLE]])

## Two floors. Upstairs the rings fall from the outside in, downstairs from the inside out.
func _closing_in(k: Kit) -> void:
	arena = HexArena.new(k, [{"y": 0.0, "color": Color("a78bfa"), "tone": func(c: Vector2i) -> Color: return Color("b9a2ff") if HexArena.ring_of(c) % 2 else Color("ff8fc4")},
		{"y": -8.0, "color": Color("38c6b4"), "tone": func(c: Vector2i) -> Color: return Color("ffd166") if HexArena.ring_of(c) % 2 else Color("4fd1c5")}], RINGS, 1.0)
	arena.bias = func(tile: Dictionary) -> float:
		# how many rings away the next hole is
		return 0.9 * minf(3.0, _turn_of(tile) - fallen)
	k.pillar(Vector3.ZERO, 0.8, 0.4, -30.0, Mats.PURPLE)
	k.sweeper(Vector3(0, 0.4, 0), 14.0, 0.55, func(t: float) -> float: return 0.8 * t + 0.006 * t * t, 1.0, 0.0, 1, 0.38, Mats.ORANGE, 6.5, true, false, true, 2.2)

## Which ring falls when: 0 is the first one.
static func _turn_of(tile: Dictionary) -> int:
	return RINGS - tile.ring if tile.layer == 0 else RINGS + 1 + tile.ring

func spawns(n: int) -> Array:
	if layout != 1:
		return Course.ring_spawns(n, 1.4, 7.5)
	# spread over the first half of the ramp
	var out := []
	for i in n:
		var a := (0.04 + 0.46 * (i / 2) / maxf(1.0, (n - 1) / 2)) * TAU
		var far := 10.0 if i % 2 else 13.6
		out.append({"pos": Vector3(cos(a) * far, 1.5 - TURN * a / TAU, sin(a) * far), "yaw": atan2(-sin(a), cos(a))})
	out.shuffle()
	return out

func on_tile(tile, _c) -> void:
	arena.touch(tile)

func update(_t: float, dt: float, rnd) -> void:
	arena.update(dt)
	if rnd.phase != "play":
		return
	if layout == 2:
		_rings(dt, rnd)
	elif rnd.play_time > (18.0 if layout == 1 else 30.0):
		auto_t -= dt
		if auto_t <= 0.0:
			auto_t = maxf(0.25, 1.2 - (rnd.play_time - 30.0) * 0.01) if layout == 0 else 0.3
			var tile = arena.random_idle_on_top()
			if tile:
				if layout == 1:
					arena.doom(tile, 1.2)
				else:
					arena.touch(tile)

func _rings(dt: float, rnd) -> void:
	next_ring -= dt
	if fallen <= RINGS and arena.idle_count(0) < 9:
		# nobody waits for the last few cells upstairs
		next_ring = minf(next_ring, 1.0)
	if next_ring > 0.0 or fallen >= RINGS * 2 + 2:
		return
	next_ring = lerpf(5.0, 3.4, fallen / 13.0)
	for tile in arena.tiles:
		if _turn_of(tile) == fallen:
			arena.doom(tile, 2.0 + randf() * 0.35)
	fallen += 1
	Sfx.play("toll", null, 0.5, 0.02)
	if fallen == 1 or fallen == RINGS + 2:
		rnd.announce.emit("FROM THE OUTSIDE IN!" if fallen == 1 else "FROM THE INSIDE OUT!", Mats.YELLOW)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var r := arena.bot_think(b, dt, t, think)
	if think:
		var p: Vector3 = b.c.global_position
		var hz: Dictionary = b.hazard_check(p, r.normalized() if r.length() > 0.01 else Vector2.ZERO, 5.0, t)
		if hz.t >= 0.0 and hz.jumpable and hz.t < 0.3 and b.c.grounded and randf() > b.p.mistake:
			b.jump()
	return r
