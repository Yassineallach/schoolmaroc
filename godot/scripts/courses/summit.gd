extends Course
## Final race: ramp with pendulums, conveyor with hammers, sliding hops, stairs, golden goal pad.

const ROWS := [-66.0, -73.0]
const EDGES := [-63.5, -68.5]
const GOAL := Vector3(0, 9.6, -106)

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

func finish_test(p: Vector3) -> bool:
	return Vector2(p.x - GOAL.x, p.z - GOAL.z).length() < 2.3 and p.y > GOAL.y + 0.4

func progress(c) -> float:
	var p: Vector3 = c.global_position
	return -p.z + p.y * 2.0 - Vector2(p.x, p.z - GOAL.z).length() * (0.5 if p.z < -95 else 0.0)

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 4.0, 12.0, 3.0, 1.2, 6)

func build(k: Kit, _round) -> void:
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
	# golden goal pad
	k.cyl_plat(GOAL + Vector3(0, 0.2, 0), 2.4, 0.4, Color("ffc83d"), Color("ffe48a"), Color("ffb300"))
	var ring := TorusMesh.new()
	ring.inner_radius = 2.3
	ring.outer_radius = 2.6
	k.soft(k._mesh(ring, Mats.mat(Color("ffd23f"), 0.25, 0.6, Color("ff9d00"), 0.6), Transform3D(Basis(), GOAL + Vector3(0, 0.42, 0))))
	var star := PrismMesh.new()
	star.size = Vector3(1.4, 1.6, 0.5)
	var crown := Node3D.new()
	k.root.add_child(crown)
	k.soft(crown)
	var a := k._mesh(star, Mats.mat(Color("ffd23f"), 0.2, 0.7, Color("ff9d00"), 0.8), Transform3D.IDENTITY, crown)
	var b := k._mesh(star, a.material_override, Transform3D(Basis(Vector3.BACK, PI), Vector3(0, -0.5, 0)), crown)
	b.position.y = -0.55
	k.updaters.append(func(t: float, _dt: float) -> void:
		crown.position = GOAL + Vector3(0, 3.2 + sin(t * 2) * 0.3, 0)
		crown.rotation.y = t * 1.5)
	k.arch(Vector3(0, 9.6, -108.5), 8.0, Mats.RED, "WIN!", true)
	k.pillar(Vector3(0, 0, -101), 3.0, 7, -22, Mats.ORANGE)
	k.balloon(Vector3(-7, 16, -108), Color("ff6fae"))
	k.balloon(Vector3(7, 16.5, -108), Color("4cc9f0"))
	finish_area = {"x": [-1.5, 1.5], "z": [-107.0, -105.0], "y": 11.0}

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
