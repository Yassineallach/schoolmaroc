class_name HexArena
extends RefCounted
## Hexagon floors that crumble a moment after being stepped on. One MultiMesh per floor and kind of cell.

const SIZE := 1.62 # layout circumradius (includes a hairline gap)
const TILE_R := 1.59
const AROUND := [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i(1, -1)]
const GOLD_LASTS := 3.0             # so many times longer than the others
const GOLD := Color("ffb000")

var layers: Array = []
var tiles: Array = []
var shake := 0.5
var radius := 0.0
var dirty := {}
## The floors are the turns of one long ramp: the way leads from each into the next, see wind().
var ramp := false
## What a clever racer knows about this arena: (tile) -> how good a place it is, added to what everybody sees.
var bias := Callable()

## How many steps a cell is away from the middle.
static func ring_of(c: Vector2i) -> int:
	return maxi(absi(c.x), maxi(absi(c.y), absi(c.x + c.y)))

static func disc(rings: int) -> Array:
	var out := []
	for q in range(-rings, rings + 1):
		for r in range(maxi(-rings, -q - rings), mini(rings, -q + rings) + 1):
			out.append(Vector2i(q, r))
	return out

static func middle_of(c: Vector2i) -> Vector2:
	return Vector2(sqrt(3.0) * SIZE * (c.x + c.y / 2.0), 1.5 * SIZE * c.y)

## A floor is { "y", "color" } and, where it is no plain disc: "cells" (Array of Vector2i), "lift" (Vector2i -> metres
## above y), "gold" (Vector2i -> bool: a cell that holds longer), "tone" (Vector2i -> Color) and "bare" (no rope round it).
func _init(k: Kit, floors: Array, rings := 6, shake_time := 0.5) -> void:
	shake = shake_time
	var hull := PackedVector3Array()
	for i in 6:
		var a := TAU * i / 6.0
		hull.append(Vector3(sin(a) * TILE_R, 0.4, cos(a) * TILE_R))
		hull.append(Vector3(sin(a) * TILE_R, -0.4, cos(a) * TILE_R))
	var shape := ConvexPolygonShape3D.new()
	shape.points = hull
	for li in floors.size():
		var plan: Dictionary = floors[li]
		var coords: Array = plan.cells if plan.has("cells") else disc(rings)
		var base: Color = plan.color
		var map := {}
		var layer := {"y": plan.y, "mid": plan.y, "tiles": [], "map": map}
		var top := 0.0
		var kinds := [{"xf": [], "col": [], "of": []}, {"xf": [], "col": [], "of": []}]
		for c: Vector2i in coords:
			var at := middle_of(c)
			var up: float = plan.lift.call(c) if plan.has("lift") else 0.0
			var gold: bool = plan.has("gold") and plan.gold.call(c)
			var y: float = plan.y + up
			top = maxf(top, up)
			var ring := ring_of(c)
			var col: Color = GOLD if gold else (plan.tone.call(c) if plan.has("tone") else base)
			if not gold:
				col.v = clampf(col.v + posmod(c.x * 7 + c.y * 3, 3) * 0.03 - (ring % 2) * 0.06, 0, 1)
			var body := StaticBody3D.new()
			body.collision_layer = Kit.L_WORLD
			body.collision_mask = 0
			body.position = Vector3(at.x, y, at.y)
			var cs := CollisionShape3D.new()
			cs.shape = shape
			body.add_child(cs)
			k.root.add_child(body)
			var kind: Dictionary = kinds[int(gold)]
			var tile := {"layer": li, "idx": kind.xf.size(), "x": at.x, "y": y, "z": at.y, "q": c.x, "r": c.y, "ring": ring, "state": "idle", "t": 0.0, "col": col, "cs": cs, "neighbors": [], "gold": gold, "lasts": shake * (GOLD_LASTS if gold else 1.0)}
			kind.xf.append(Transform3D(Basis(), Vector3(at.x, y, at.y)))
			kind.col.append(col)
			kind.of.append(tile)
			body.set_meta("tile", tile)
			tile.key = tiles.size()
			layer.tiles.append(tile)
			tiles.append(tile)
			map[c] = tile
		layer.mid += top / 2.0
		for tile in layer.tiles:
			for d in AROUND:
				var key: Vector2i = Vector2i(tile.q, tile.r) + d
				if map.has(key):
					tile.neighbors.append(map[key])
		for i in 2:
			if kinds[i].xf.size():
				var many: MultiMeshInstance3D = World.copies("arenas", ["cell", "honey_cell"][i], kinds[i].xf, kinds[i].col, k.root)
				many.set_meta("cells", kinds[i].of)
				for tile in kinds[i].of:
					tile.mm = many.multimesh
		layers.append(layer)
		if plan.get("bare", false):
			continue
		var rim_r := sqrt(3.0) * SIZE * rings + 1.6
		var rim := TorusMesh.new()
		rim.inner_radius = rim_r - 0.35
		rim.outer_radius = rim_r + 0.35
		rim.rings = 48
		k._mesh(rim, Mats.tex_mat(Mats.stripe_tex(base, Color.WHITE, 8, true), 0.4), Transform3D(Basis(), Vector3(0, plan.y - 0.3, 0)))
	radius = sqrt(3.0) * SIZE * rings + TILE_R

## Joins the floors to one ramp: neighbours are the cells beside each other that are no more than a step apart.
func wind(step := 1.3) -> void:
	ramp = true
	for tile in tiles:
		tile.neighbors = []
		for d in AROUND:
			for l in layers:
				var other = l.map.get(Vector2i(tile.q, tile.r) + d)
				if other != null and absf(other.y - tile.y) < step:
					tile.neighbors.append(other)

## This cell goes by itself, after a warning everybody can see.
func doom(tile: Dictionary, after: float) -> void:
	if tile.state != "idle":
		return
	tile.doomed = true
	tile.lasts = after
	tile.state = "shake"
	tile.t = 0.0
	dirty[tile.key] = tile

func touch(tile: Dictionary) -> void:
	if tile.state != "idle":
		return
	tile.state = "shake"
	tile.t = 0.0
	dirty[tile.key] = tile
	Sfx.play("crack", Vector3(tile.x, tile.y, tile.z), 0.35, 0.2)

func update(dt: float) -> void:
	for key in dirty.keys():
		var tile: Dictionary = dirty[key]
		tile.t += dt
		var mm: MultiMesh = tile.mm
		var y: float = tile.y
		var x: float = tile.x
		if tile.state == "shake":
			var k := minf(1.0, tile.t / tile.lasts)
			mm.set_instance_custom_data(tile.idx, tile.col.lerp(Color("ff3d6e"), 0.25 if fmod(tile.t, 0.4) > 0.24 else 0.75 + 0.25 * k) if tile.has("doomed") else tile.col.lerp(Color.WHITE, 0.35 + k * 0.5) if not tile.gold else tile.col.lerp(Color("fff1c9") if fmod(tile.t, 0.36) < 0.12 else Color("e06a1a"), 0.25 + k * 0.6))
			x += sin(tile.t * 70) * 0.05
			y -= k * 0.12
			if tile.t > tile.lasts:
				tile.state = "fall"
				tile.t = 0.0
				tile.cs.set_deferred("disabled", true)
		elif tile.state == "fall":
			y = tile.y - 0.12 - 7 * tile.t * tile.t
			if tile.t > 0.9:
				tile.state = "gone"
				dirty.erase(key)
				mm.set_instance_transform(tile.idx, Transform3D(Basis().scaled(Vector3.ZERO), Vector3(x, y, tile.z)))
				continue
		mm.set_instance_transform(tile.idx, Transform3D(Basis(), Vector3(x, y, tile.z)))

## Tile under a world point on a layer (axial hex rounding), or null.
func tile_at(layer: int, x: float, z: float):
	var rf := z / (1.5 * SIZE)
	var qf := x / (sqrt(3.0) * SIZE) - rf / 2.0
	var sf := -qf - rf
	var q := roundi(qf)
	var r := roundi(rf)
	var s := roundi(sf)
	var dq := absf(q - qf)
	var dr := absf(r - rf)
	var ds := absf(s - sf)
	if dq > dr and dq > ds:
		q = -r - s
	elif dr > ds:
		r = -q - s
	return layers[layer].map.get(Vector2i(q, r))

## Is the straight walk between two points over intact tiles?
func path_clear(layer: int, a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var n := int(d.length() / 0.9) + 1
	for i in range(1, n + 1):
		var p := a + d * (float(i) / n)
		var t = tile_at(layer, p.x, p.y)
		if t == null or t.state != "idle":
			return false
	return true

func layer_at(y: float) -> int:
	var best := -1
	var bd := INF
	for i in layers.size():
		var d := absf(y - 0.85 - (layers[i].mid + 0.4))
		if d < bd:
			bd = d
			best = i
	return best if bd < 3.2 else -1

func idle_count(layer: int) -> int:
	var n := 0
	for t in layers[layer].tiles:
		if t.state == "idle":
			n += 1
	return n

## AI helper: the best cell to go to next. One step further if possible, for every cell on the way breaks; if there is
## none, a jump over the hole.
func pick_target(b: BotBrain, layer: int, on):
	var p := b.c.global_position
	var me := Vector2(p.x, p.z)
	var clever: float = b.p.skill
	var best = null
	var bs := -INF
	var near: Array = on.neighbors if on != null else []
	for far in 2:
		for t in (near if far == 0 else (tiles if ramp else layers[layer].tiles)):
			if t.state != "idle" or t == on:
				continue
			var d := Vector2(t.x, t.z).distance_to(me)
			if far == 1 and (d < 1.2 or d > 7.0 or absf(t.y + 1.25 - p.y) > 2.4):
				continue
			var ways := 0
			for n in t.neighbors:
				if n.state == "idle":
					ways += 1
			var s: float = ways * (0.35 + 0.35 * b.p.caution) + (2.6 * clever if t.gold else 0.0) - Vector2(t.x, t.z).length() * 0.05 * b.p.caution + randf() * 2.4
			if bias.is_valid():
				s += bias.call(t) * clever
			if far == 1:
				s -= d * 0.6
			if s > bs:
				bs = s
				best = t
		if best != null:
			return best
	return best

func random_idle_on_top():
	if ramp:
		var left := tiles.filter(func(t): return t.state == "idle")
		left.sort_custom(func(a, b): return a.y > b.y)
		return left.slice(0, 10).pick_random() if left.size() else null
	for l in layers:
		var idle: Array = l.tiles.filter(func(t): return t.state == "idle")
		if not idle.is_empty():
			return idle.pick_random()
	return null

## Shared bot behaviour on hex floors: wait on a cell until it is about to go, then on to the next one.
func bot_think(b: BotBrain, _dt: float, _t: float, think: bool) -> Vector2:
	var c := b.c
	var p := c.global_position
	var on = c.ground_collider.get_meta("tile") if c.grounded and c.ground_collider and is_instance_valid(c.ground_collider) and c.ground_collider.has_meta("tile") else null
	var layer: int = on.layer if on != null else (0 if ramp else layer_at(p.y))
	if layer < 0:
		return Vector2.ZERO
	var tg = b.target
	if think:
		b.retarget_t -= 0.1
		var bad: bool = not (tg is Dictionary) or (absf(tg.y + 1.25 - p.y) > 3.0 if ramp else tg.layer != layer) or tg.state == "fall" or tg.state == "gone" or (tg.state == "shake" and on != tg)
		if not bad and on == tg:
			# clever feet stay until the cell is nearly through, nervous ones leave at once
			if not b.memo.has("stay"):
				b.memo.stay = clampf(0.12 + 0.62 * b.p.skill + randf_range(-0.22, 0.12), 0.05, 0.66)
			bad = tg.state == "shake" and tg.t > tg.lasts - shake * (1.0 - b.memo.stay)
		if bad or b.retarget_t <= 0.0:
			b.memo.erase("stay")
			b.target = pick_target(b, layer, on)
			b.retarget_t = 1.2 + randf() * 1.2 + (shake * GOLD_LASTS if b.target != null and b.target.gold else 0.0)
			tg = b.target
		if c.grounded and tg is Dictionary and on != tg:
			var v := c.linear_velocity
			var hs := Vector2(v.x, v.z).length()
			var gap := Vector2(tg.x - p.x, tg.z - p.z).length()
			if tg.y > p.y - 0.85 and gap < 2.7:                         # up a step
				b.jump()
			elif hs > 1.5:
				var a := p + Vector3(v.x / hs, 0, v.z / hs) * (1.0 if hs < 6.0 else 1.4)
				a.y -= 0.85
				if not b.ground_at(a, 1.6) and randf() > b.p.mistake:
					b.jump()
			if on != null and on.state == "shake" and on.t > on.lasts - 0.25 and randf() < 0.5 * b.p.skill:
				b.jump()
	if not (tg is Dictionary):
		return Vector2.ZERO
	var d := Vector2(tg.x - p.x, tg.z - p.z)
	if d.length() < 0.55:
		return Vector2.ZERO
	# careful feet: slow walking breaks fewer cells, but a jump over a hole needs speed
	var sp: float = 1.0 if d.length() > 3.6 else 0.42 + b.p.speed * 0.2
	return d.normalized() * sp
