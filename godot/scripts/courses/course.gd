class_name Course
extends RefCounted
## Base class for every round. Subclasses build geometry, rules and AI navigation data.

var id := ""
## Which of its layouts this is, see Courses.LAYOUTS.
var layout := 0
var mode := "race"
var kill_y := -8.0
var sea_y := -12.0
var time_limit := 150.0
var duration := 90.0
var finish_z := -100.0
var finish_min_y := -2.0
## [{ "test": Callable(p: Vector3) -> bool, "spawn": { "x": [a, b], "y": h, "z": [a, b] } }]
var checkpoints: Array = []
## Navigation nodes for race bots (see BotBrain).
var nav: Array = []
var flyover: Array[Vector3] = []
var finish_area := {"x": [-4.0, 4.0], "z": [-4.0, 4.0]}
var kit: Kit
var custom_ai := false
## Obstacles stay still until GO (arenas where they would hit waiting players).
var freeze_until_go := false
## Points rounds: this many points qualify straight away.
var points_goal := 10
var points_name := "POINTS"
## Replaces the usual status text while it is not empty (memory round).
var hud_text := ""
var hud_icon: Texture2D
## Rhythm rounds: the beats to draw on the screen { "tune", "at" (step), "mine", "word" }.
var strip := {}
## Holding jump in the air opens an umbrella (gliding rounds). lift_at() says where the air carries it up.
var glide := false
## Everybody wears a rubber ring: racers bounce off each other instead of tumbling.
var rings := false
## A round can give the grab button another job. It is then called on_action() and shows this word.
var action := ""
## The music of this round, if it is not the usual one for its kind.
var own_music := ""
## The introduction: which lesson is on { "i", "n", "again" }. The STEPS of its course say what the card shows.
var lesson := {}

## Called once the layout is known and before anything is built.
func arrange() -> void:
	pass

func build(_kit: Kit, _round) -> void:
	pass

func spawns(n: int) -> Array:
	return Course.spawn_grid(n)

## The middle of the way from the start to the finish: the flight at the start follows it.
func way() -> Array[Vector3]:
	var pts: Array[Vector3] = [Vector3(0, spawns(1)[0].pos.y - 1.2, 0)]
	for n in nav:
		var one: Dictionary = n.choose[0][0] if n.has("choose") else n
		if one.has("p"):
			pts.append(Vector3(0, one.p.y, one.p.z))
	for c in checkpoints:
		pts.append(Vector3((c.spawn.x[0] + c.spawn.x[1]) / 2.0 if nav.is_empty() else 0.0, c.spawn.y - 1.2, (c.spawn.z[0] + c.spawn.z[1]) / 2.0))
	pts.append(Vector3((finish_area.x[0] + finish_area.x[1]) / 2.0, finish_area.get("y", 1.2) - 1.2, finish_z))
	pts.sort_custom(func(a: Vector3, b: Vector3) -> bool: return a.z > b.z)
	# one point every few metres is enough, and close ones would make the flight bumpy
	var out: Array[Vector3] = [pts[0]]
	for p in pts.slice(1, -1):
		if out[-1].z - p.z > 9.0 and p.z - pts[-1].z > 9.0:
			out.append(p)
	out.append(pts[-1])
	return out

## Places to show before the race where a flight along the way would mostly see water, see FollowCam.shots.
func sights() -> Array:
	return []

func update(_t: float, _dt: float, _round) -> void:
	pass

func finish_test(p: Vector3) -> bool:
	return p.z < finish_z and p.y > finish_min_y

func on_tile(_tile, _c) -> void:
	pass

func on_action(_c) -> void:
	pass

## A racer who is being carried pressed jump.
func on_seat_jump(_c) -> void:
	pass

## Speed of the rising air at this place, 0 where there is none.
func lift_at(_p: Vector3) -> float:
	return 0.0

## Two racers ran into each other while wearing rings.
func on_ring_bump(_a, _b, _force: float) -> void:
	pass

## Survival rounds override this: return a move vector (x, z) for the bot.
func bot_think(_brain, _dt: float, _t: float, _think: bool) -> Vector2:
	return Vector2.ZERO

# ---------------------------------------------------------------- shared helpers

var _web: Array = []

## For bots in arenas with big things in the middle: the next point on the shortest way from here to there that keeps out of all boxes.
## `nodes` are the corners worth walking to; they have to stay the same during a round.
func detour(from: Vector2, to: Vector2, boxes: Array, nodes: Array) -> Vector2:
	if Course.free_way(from, to, boxes):
		return to
	var n := nodes.size()
	if _web.is_empty():
		for i in n:
			var row := []
			for j in n:
				row.append(0.0 if i == j else ((nodes[i] as Vector2).distance_to(nodes[j]) if Course.free_way(nodes[i], nodes[j], boxes) else 1e6))
			_web.append(row)
		for k in n:
			for i in n:
				for j in n:
					_web[i][j] = minf(_web[i][j], _web[i][k] + _web[k][j])
	# how far it is from every corner to the goal, then the best corner to start with
	var last := []
	for j in n:
		last.append((nodes[j] as Vector2).distance_to(to) if Course.free_way(nodes[j], to, boxes) else 1e6)
	var best := to
	var cost := 9e5
	for i in n:
		var here: float = from.distance_to(nodes[i])
		if here < 0.9 or here > cost or not Course.free_way(from, nodes[i], boxes):
			continue
		for j in n:
			var all: float = here + _web[i][j] + last[j]
			if all < cost:
				cost = all
				best = nodes[i]
	return best

## Nothing between two points? A box that the first one is already in does not count.
static func free_way(a: Vector2, b: Vector2, boxes: Array) -> bool:
	var d := b - a
	for r: Rect2 in boxes:
		if r.has_point(a):
			continue
		var t0 := 0.0
		var t1 := 1.0
		for ax in 2:
			if absf(d[ax]) < 0.0001:
				if a[ax] < r.position[ax] or a[ax] > r.end[ax]:
					t1 = -1.0
				continue
			var u: float = (r.position[ax] - a[ax]) / d[ax]
			var v: float = (r.end[ax] - a[ax]) / d[ax]
			t0 = maxf(t0, minf(u, v))
			t1 = minf(t1, maxf(u, v))
		if t0 < t1:
			return false
	return true

static func spawn_grid(n: int, z0 := 6.0, width := 19.0, row_gap := 2.6, y := 1.2, per_row := 8) -> Array:
	var out := []
	for i in n:
		var row := i / per_row
		var col := i % per_row
		var cols := mini(per_row, n - row * per_row)
		var span := width / (per_row - 1) if cols > 1 else 0.0
		var x := (col - (cols - 1) / 2.0) * span + (0.6 if row % 2 else -0.6)
		out.append({"pos": Vector3(x, y, z0 - row * row_gap), "yaw": PI})
	out.shuffle()
	return out

static func ring_spawns(n: int, y: float, radius: float) -> Array:
	var out := []
	for i in n:
		var ring := 0 if i < 12 else 1
		var k := mini(n, 12) if ring == 0 else n - 12
		var idx := i if ring == 0 else i - 12
		var a := float(idx) / k * TAU + ring * 0.2
		var r := radius * 0.55 if ring == 0 else radius
		out.append({"pos": Vector3(cos(a) * r, y, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	return out

static func in_region(r: Dictionary) -> Dictionary:
	return {"pos": Vector3(randf_range(r.x[0], r.x[1]), r.y, randf_range(r.z[0], r.z[1])), "yaw": r.get("yaw", PI)}

func start_area(k: Kit, w := 24.0, d := 18.0, z := 0.0, y := 0.0) -> void:
	k.plat(Vector3(0, y - 0.5, z), Vector3(w, 1, d), Color("fff0d2"), Color("ffdca3"))
	k.arch(Vector3(0, y, z - d / 2 + 0.6), w - 3, Mats.BLUE, "GO!")
	k.bleachers(Vector3(-w / 2 - 3, y - 1, z), PI / 2, d - 2)
	k.bleachers(Vector3(w / 2 + 3, y - 1, z), -PI / 2, d - 2)
	k.balloon(Vector3(-w / 2 - 2, y + 8, z - d / 2 - 2), Color("ffd23f"))      # ahead of the camera, never in front of it
	k.balloon(Vector3(w / 2 + 2, y + 8.5, z - d / 2 - 2), Color("4cc9f0"))
	k.pillar(Vector3(-w / 2 + 3, 0, z), 1.2, y - 1, -22, Mats.EDGE)
	k.pillar(Vector3(w / 2 - 3, 0, z), 1.2, y - 1, -22, Mats.EDGE)

func finish_zone(k: Kit, z: float, y: float, w: float, length: float, line_z: float) -> void:
	k.plat(Vector3(0, y - 0.6, z - length / 2), Vector3(w, 1.2, length), Color("fff5c9"), Color("ffe48a"), Mats.ORANGE)
	k.arch(Vector3(0, y, line_z), w - 4, Mats.RED, "FINISH", true)
	k.finish_strip(Vector3(0, y, line_z), w - 2)
	k.balloon(Vector3(-w / 2 + 1.5, y + 7, line_z - 3), Color("ff6fae"))
	k.balloon(Vector3(w / 2 - 1.5, y + 7.5, line_z - 3), Color("3ccf7a"))
	k.balloon(Vector3(-w / 2 + 4, y + 8, z - length + 2), Color("8b5cf6"))
	k.balloon(Vector3(w / 2 - 4, y + 6, z - length + 2), Color("ffd23f"))
	k.pillar(Vector3(-w / 2 + 3, 0, z - length / 2), 1.2, y - 1.2, -22, Mats.ORANGE)
	k.pillar(Vector3(w / 2 - 3, 0, z - length / 2), 1.2, y - 1.2, -22, Mats.ORANGE)
	finish_area = {"x": [-w / 2 + 3, w / 2 - 3], "z": [line_z - 4, z - length + 3], "y": y + 1.2}

## How far along a contestant is (used to pick a winner on timeout).
func progress(c) -> float:
	return -c.global_position.z
