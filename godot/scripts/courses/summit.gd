extends Course
## Final race up a mountain. First on the golden pad wins. Three layouts, see Courses.LAYOUTS.
## The first one: ramp with pendulums, conveyor with hammers, sliding hops, stairs.

const ROWS := [-66.0, -73.0]
const EDGES := [-63.5, -68.5]

var goal := Vector3(0, 9.6, -106)

static func row_x(k: int, side: int, t: float) -> float:
	return side * 4.5 * sin(0.8 * t + k * 2.1)

static func nearest_side(k: int, x: float, t: float) -> int:
	return -1 if absf(row_x(k, -1, t) - x) < absf(row_x(k, 1, t) - x) else 1

func _init() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	time_limit = 180.0
	flyover = [Vector3(0, 22, -125), Vector3(12, 18, -90), Vector3(-12, 14, -55), Vector3(10, 10, -20), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -40 and p.y > 4, "spawn": {"x": [-5, 5], "y": 7.2, "z": [-40, -43]}},
		{"test": func(p: Vector3) -> bool: return p.z < -62 and p.y > 4, "spawn": {"x": [-5, 5], "y": 7.2, "z": [-61.2, -62.2]}},
		{"test": func(p: Vector3) -> bool: return p.z < -78 and p.y > 4, "spawn": {"x": [-5, 5], "y": 7.2, "z": [-78.5, -81]}},
		{"test": func(p: Vector3) -> bool: return p.z < -92 and p.y > 8, "spawn": {"x": [-6, 6], "y": 10.8, "z": [-92.5, -94]}},
	]
	_nav()

func arrange() -> void:
	if layout > 0:
		flyover = []

func finish_test(p: Vector3) -> bool:
	return Vector2(p.x - goal.x, p.z - goal.z).length() < 2.3 and p.y > goal.y + 0.4

func progress(c) -> float:
	var p: Vector3 = c.global_position
	return -p.z + p.y * 2.0 - Vector2(p.x, p.z - goal.z).length() * (0.5 if p.z < goal.z + 11.0 else 0.0)

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 4.0, 12.0, 3.0, 1.2, 6)

func build(k: Kit, _round) -> void:
	match layout:
		1:
			return _snowball_run(k)
		2:
			return _sky_ladder(k)
	start_area(k, 18, 18, 0)
	var th := atan2(6.0, 30.0)
	k.plat(Vector3(0, 3 - 0.5 * cos(th), -24 - 0.5 * sin(th)), Vector3(16, 1, sqrt(936.0)), Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE, "stripe", Vector3(th, 0, 0))
	k.pendulum(Vector3(0, 13.8, -18), 11.0, 1.7, 0.95, 1.6, 0.0, "z", Mats.HOT, 11.0)
	k.pendulum(Vector3(0, 16.2, -30), 11.0, 1.7, 0.95, 1.75, 2.0, "z", Mats.ORANGE, 11.0)
	k.plat(Vector3(0, 5.5, -42), Vector3(16, 1, 6), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	k.conveyor(Vector3(0, 5.5, -53), Vector3(14, 1, 16), Vector2(0, 1), 3.2, Mats.BLUE)
	k.hammer(Vector3(-3.5, 12.2, -49), 5.2, 1.8, 0.0, "z", Mats.RED, 11.0, Vector2(-4.4, 11.4))
	k.hammer(Vector3(3.5, 12.2, -56), 5.2, -1.9, 1.4, "z", Mats.ORANGE, 11.0, Vector2(-11.4, 4.4))
	k.plat(Vector3(0, 5.5, -62.25), Vector3(14, 1, 2.5), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE)
	for kk in ROWS.size():
		for side in [-1, 1]:
			var g := Node3D.new()
			k._mesh(Mats.rbox(Vector3(5, 1, 5), 0.3), Mats.relief("studs", Mats.MINT if side > 0 else Mats.PURPLE, 0.45), Transform3D.IDENTITY, g)
			var z: float = ROWS[kk]
			var k2: int = kk
			var sd: int = side
			k.mover(g, [{"shape": k._box(Vector3(5, 1, 5))}], func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(row_x(k2, sd, t), 5.5, z)))
	k.plat(Vector3(0, 5.5, -80.25), Vector3(16, 1, 5.5), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	k.plat(Vector3(0, 6.6, -84.5), Vector3(16, 1.2, 3), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	k.plat(Vector3(0, 7.8, -87.5), Vector3(16, 1.2, 3), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	k.plat(Vector3(0, 8.1, -99.5), Vector3(18, 3, 21), Color("fff5c9"), Color("ffe48a"), Mats.ORANGE)
	k.sweeper(Vector3(0, 9.6, -98.5), 7.0, 0.6, Callable(), 1.6, 0.0, 2, 0.38, Mats.RED, 8.0, true, false, true, 2.0)
	_golden_pad(k)
	k.pillar(Vector3(0, 0, -101), 3.0, 7, -22, Mats.ORANGE)

## The end of every way up: the pad, the crown above it and the gate behind it.
func _golden_pad(k: Kit) -> void:
	k.cyl_plat(goal + Vector3(0, 0.2, 0), 2.4, 0.4, Color("ffc83d"), Color("ffe48a"), Color("ffb300"))
	var ring := TorusMesh.new()
	ring.inner_radius = 2.3
	ring.outer_radius = 2.6
	k.soft(k._mesh(ring, Mats.mat(Color("ffd23f"), 0.25, 0.6, Color("ff9d00"), 0.6), Transform3D(Basis(), goal + Vector3(0, 0.42, 0))))
	var star := PrismMesh.new()
	star.size = Vector3(1.4, 1.6, 0.5)
	var crown := Node3D.new()
	k.root.add_child(crown)
	k.soft(crown)
	var a := k._mesh(star, Mats.mat(Color("ffd23f"), 0.2, 0.7, Color("ff9d00"), 0.8), Transform3D.IDENTITY, crown)
	var b := k._mesh(star, a.material_override, Transform3D(Basis(Vector3.BACK, PI), Vector3(0, -0.5, 0)), crown)
	b.position.y = -0.55
	k.updaters.append(func(t: float, _dt: float) -> void:
		crown.position = goal + Vector3(0, 3.2 + sin(t * 2) * 0.3, 0)
		crown.rotation.y = t * 1.5)
	k.arch(goal + Vector3(0, 0, -2.5), 8.0, Mats.RED, "WIN!", true)
	k.balloon(goal + Vector3(-7, 6.4, -2), Color("ff6fae"))
	k.balloon(goal + Vector3(7, 6.9, -2), Color("4cc9f0"))
	finish_area = {"x": [-1.5, 1.5], "z": [goal.z - 1.0, goal.z + 1.0], "y": goal.y + 1.4}

# ---------------------------------------------------------------- the other two ways up

## The last floor of a layout: one more bar, then the pad.
func _top(k: Kit, tr: Track, speed: float) -> void:
	var from := tr.z
	tr.plate(21.0, 18, "gold", 0.0, "pad", 3.0)
	k.sweeper(Vector3(0, tr.y, from - 10.0), 7.0, 0.6, Callable(), speed, 0.0, 2, 0.38, Mats.RED, 8.0, true, false, true, 2.0)
	goal = Vector3(0, tr.y, from - 17.0)
	_golden_pad(k)
	finish_z = goal.z
	nav.append_array([
		{"p": Vector3(0, tr.y, from - 3.0), "w": 4.0},
		{"p": Vector3(0, tr.y, from - 12.0), "w": 2.0, "lanes": [-5, 5]},
		{"p": goal + Vector3(0, 0.4, 0), "w": 0.3, "final": true},
		{"p": goal + Vector3(0, 0.4, -0.5), "w": 0.2},
	])

func _snowball(k: Kit, from: Vector3, to: Vector3, r: float, speed: float, phase: float, weave := 0.0) -> void:
	k.roller(from, to, r, speed, phase, weave, Color.WHITE, 12.0, World.prop("finals", "snowball"))

## A slope with snowballs coming down its lanes.
func _snow_slope(k: Kit, tr: Track, long: float, w: float, up: float, r: float, speed: float, lanes: Array, ways: Array) -> void:
	var low := Vector3(0, tr.y + r, tr.z)
	var from := tr.y
	tr.slope(long, w, up, "blue")
	var top := Vector3(0, tr.y + r, tr.z)
	for i in lanes.size():
		var off := Vector3(lanes[i], 0, 0)
		_snowball(k, top + off, low + off - (low - top).normalized() * 1.5, r, speed + (i % 2) * 1.1, i * 13.0, 0.9 if r < 2.0 else 0.5)
	for f in [0.7, 0.35, 0.0]:
		nav.append({"p": Vector3(0, lerpf(from, tr.y, 1.0 - f), tr.z + long * f), "w": 5.0, "lanes": ways, "dodge": true})

## Up the slope against the snowballs, across the field where they roll from side to side, over the floes, and past the
## biggest two of them to the top.
func _snowball_run(k: Kit) -> void:
	var tr := Track.new(k, self)
	_snow_slope(k, tr, 36.0, 19.0, 6.0, 1.6, 8.0, [-6.4, 0.0, 6.4], [-3.2, 3.2])
	tr.save(7.0)
	var from := tr.z
	tr.plate(36.0, 20, "mint")
	for i in 5:
		var s := 1.0 if i % 2 else -1.0
		var z := from - 7.5 - i * 5.4
		_snowball(k, Vector3(-s * 11.0, tr.y + 1.5, z), Vector3(s * 11.0, tr.y + 1.5, z), 1.5, 8.0 + (i % 3) * 1.0, i * 7.0)
	for d in [2.5, 18.0, 33.0]:
		nav.append({"p": Vector3(0, tr.y, from - d), "w": 7.0, "dodge": true})
	# floes, each a step higher
	for i in 3:
		tr.gap(2.2, 4.5)
		if i == 0:
			tr.save(7.0)
		tr.y += 1.0
		tr.plate(5.4, [13.0, 11.0, 13.0][i], ["blue", "lilac", "blue"][i])
	tr.gap(2.2, 4.5)
	tr.save(4.5)
	tr.y += 1.0
	tr.plate(6.0, 18, "gold")
	_snow_slope(k, tr, 28.0, 17.0, 7.0, 2.5, 9.4, [-4.6, 4.6], [-0.4, 0.4])
	tr.save(6.0)
	_top(k, tr, 1.7)

## Four floors, one above the other. Bounce pads lead from each to the next.
func _sky_ladder(k: Kit) -> void:
	var tr := Track.new(k, self)
	tr.plate(17.0, 20, "mint")
	k.sweeper(Vector3(0, tr.y, tr.z + 8.5), 8.6, 0.6, Callable(), 1.5, 0.0, 2, 0.38, Mats.RED, 8.0)
	tr.go(12.0, 4.0, 0.0, {"lanes": [-6.0, -3.5, 3.5, 6.0]})
	tr.go(3.0, 5.0)
	tr.pads([-6.0, 0.0, 6.0], 20, "blue")
	tr.save(7.0)
	# belts that run sideways, with water between them
	tr.plate(6.0, 20, "pink")
	for i in 4:
		tr.gap(2.0, 5.0)
		k.conveyor(Vector3(0, tr.y - 0.5, tr.z - 3.0), Vector3(20, 1, 6.0), Vector2(1.0 if i % 2 else -1.0, 0), 4.2 + i * 0.5, [Mats.BLUE, Mats.EDGE, Mats.ORANGE, Mats.MINT][i])
		k.pillar(Vector3(0, 0, tr.z - 3.0), 1.4, tr.y - 1.0, -22, Mats.EDGE)
		tr.z -= 6.0
	tr.gap(2.0, 5.0)
	tr.save(7.0)
	tr.plate(5.0, 20, "gold")
	tr.pads([-6.0, 0.0, 6.0], 20, "lilac")
	tr.save(7.0)
	# turning discs, two ways
	tr.plate(6.0, 20, "mint")
	var ways := []
	for s in [-1.0, 1.0]:
		var way := [{"p": Vector3(s * 5.4, tr.y, tr.z + 2.0), "w": 0.8}, {"p": Vector3(s * 5.4, tr.y, tr.z + 0.6), "w": 0.8, "jump": true, "jump_dist": 0.4}]
		for i in 3:
			var p := Vector3(s * (5.4 - (i % 2) * 0.4), tr.y, tr.z - 6.3 - i * 10.9)
			tr.table(p, 4.5, (1.0 if i % 2 else -1.0) * s * (0.9 + i * 0.2), [Mats.BLUE, Mats.ORANGE, Mats.EDGE][(i + int(s > 0)) % 3])
			way.append({"p": p + Vector3(0, 0, -0.4), "w": 1.0})
			way.append({"p": p + Vector3(0, 0, -4.0), "w": 0.8, "jump": true, "jump_dist": 0.7})
		ways.append(way)
	nav.append({"choose": ways})
	for i in 2:
		k.pendulum(Vector3(0, tr.y + 11.2, tr.z - 11.8 - i * 10.9), 9.4, 1.6, 0.92, 1.5 + i * 0.2, i * 1.6, "z", [Mats.HOT, Mats.ORANGE][i], 9.0)
	tr.z -= 6.3 + 2 * 10.9 + 4.5 + 1.8
	tr.save(7.0)
	tr.plate(5.0, 20, "pink")
	tr.pads([-6.0, 0.0, 6.0], 20, "blue")
	tr.save(7.0)
	# along the ridge, between the hammers
	tr.plate(5.0, 18, "gold")
	var ridge := tr.z
	tr.go(-0.6, 1.0)
	tr.plate(26.0, 7.0, "lilac", 0.0, "stripe")
	for i in 3:
		var s := 1.0 if i % 2 else -1.0
		k.hammer(Vector3(s * 1.7, tr.y + 6.2, ridge - 5.5 - i * 7.5), 5.2, s * (1.85 + i * 0.12), i * 1.3, "z", [Mats.RED, Mats.ORANGE, Mats.HOT][i], 9.0, Vector2(-7.0 - s * 1.7, 7.0 - s * 1.7))
	tr.go(13.0, 1.4)
	tr.go(1.0, 1.4)
	tr.save(6.0)
	_top(k, tr, 1.75)

func _nav() -> void:
	var row_nodes := []
	for kk in ROWS.size():
		var k2: int = kk
		row_nodes.append({
			"pf": func(_t: float, b) -> Vector3: return Vector3(clampf(b.c.global_position.x, -5, 5), 6, EDGES[k2] + 0.5),
			"wait": func(b, t: float) -> bool:
				var x: float = b.c.global_position.x
				return absf(row_x(k2, nearest_side(k2, x, t + 0.85), t + 0.85) - x) > 1.5 - b.p.skill * 0.4,
			"wait_dist": 1.4, "jump": true, "jump_dist": 0.55, "speed": 0.85,
		})
		var z: float = ROWS[kk]
		row_nodes.append({"pf": func(t: float, b) -> Vector3: return Vector3(row_x(k2, nearest_side(k2, b.c.global_position.x, t), t), 6, z - 0.3), "reach": 0.4, "speed": 0.6})
	row_nodes.append({
		"pf": func(_t: float, b) -> Vector3: return Vector3(b.c.global_position.x, 6, -75.0),
		"wait": func(b, t: float) -> bool: return absf(row_x(1, nearest_side(1, b.c.global_position.x, t), t + 0.3)) > 6.0,
		"wait_dist": 1.4, "jump": true, "jump_dist": 0.55, "speed": 0.85,
	})
	nav = [
		{"p": Vector3(0, 0, -9), "w": 5},
		{"p": Vector3(0, 2, -20), "w": 5, "lanes": [-5, -2, 2, 5]},
		{"p": Vector3(0, 5, -36), "w": 5, "lanes": [-5, -2, 2, 5]},
		{"p": Vector3(0, 6, -44), "w": 5},
		{"p": Vector3(0, 6, -60), "w": 5, "lanes": [-5, 0, 5]},
	]
	nav.append_array(row_nodes)
	nav.append_array([
		{"p": Vector3(0, 6, -81.8), "w": 5, "jump": true, "jump_dist": 0.9},
		{"p": Vector3(0, 7.2, -84.8), "w": 5, "jump": true, "jump_dist": 0.9},
		{"p": Vector3(0, 8.4, -87.8), "w": 5, "jump": true, "jump_dist": 0.9},
		{"p": Vector3(0, 9.6, -92.5), "w": 4},
		{"p": Vector3(0, 9.6, -101), "w": 2, "lanes": [-5, 5]},
		{"p": Vector3(0, 10, -106), "w": 0.3, "final": true},
		{"p": Vector3(0, 10, -106.5), "w": 0.2},
	])
