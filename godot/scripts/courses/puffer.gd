extends Course
## Race: hop across the backs of puffer fish. They let their air out under your feet and dive when they are flat.

const FLAT := 2.7             # a fish this far down is out of air
const REST := 1.7

## Rows of fish: z, height, the x places, and how far the row swims from side to side.
const ROWS := [
	[-12.9, 0.0, [-9.0, -3.0, 3.0, 9.0], 0.0], [-18.6, 0.0, [-6.5, -0.5, 5.5, 11.0], 0.0], [-24.3, 0.0, [-9.0, -3.0, 3.0, 9.0], 0.0],
	[-30.0, 0.0, [-6.5, -0.5, 5.5, 11.0], 0.0], [-35.7, 0.0, [-9.0, -3.0, 3.0, 9.0], 0.0],
	[-52.4, 0.0, [-8.0, 0.0, 8.0], 2.6], [-58.4, 0.0, [-8.0, 0.0, 8.0], 2.6], [-64.4, 0.0, [-8.0, 0.0, 8.0], 2.6], [-70.4, 0.0, [-8.0, 0.0, 8.0], 2.6],
	[-96.4, 4.0, [-9.0, -3.0, 3.0, 9.0], 0.0], [-102.0, 4.4, [-7.5, 0.0, 7.5], 2.4], [-107.6, 4.8, [-9.0, -3.0, 3.0, 9.0], 0.0], [-113.2, 5.2, [-7.5, 0.0, 7.5], 2.4],
	[-118.8, 5.6, [-9.0, -3.0, 3.0, 9.0], 0.0], [-124.4, 6.0, [-7.5, 0.0, 7.5], 2.4], [-130.0, 6.4, [-6.0, 0.0, 6.0], 0.0]]

var fish: Array = []          # per row: [{ "x", "z", "y", "swim", "row", "sink", "state", "t", "riders", "node", "body" }]
var clock := 0.0

func _init() -> void:
	mode = "race"
	kill_y = -7.0
	sea_y = -10.0
	finish_z = -142.0
	finish_min_y = 5.0
	time_limit = 150.0
	flyover = [Vector3(0, 22, -158), Vector3(16, 18, -112), Vector3(-16, 13, -66), Vector3(12, 11, -30), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -39 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-41, -45]}},
		{"test": func(p: Vector3) -> bool: return p.z < -74 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-74.6, -77]}},
		{"test": func(p: Vector3) -> bool: return p.z < -86 and p.y > 3, "spawn": {"x": [-7, 7], "y": 4.8, "z": [-88, -91]}},
	]
	_nav()

static func fish_x(f: Dictionary, t: float) -> float:
	return f.x + (f.swim * sin(0.8 * t + f.row * 1.3) if f.swim > 0.0 else 0.0)

func build(k: Kit, _round) -> void:
	start_area(k, 24, 18, 0)
	k.plat(Vector3(0, -0.5, -44), Vector3(20, 1, 9.4), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	k.pillar(Vector3(0, 0, -44), 1.4, -1, -22, Mats.MINT)
	k.plat(Vector3(0, -0.5, -78.3), Vector3(20, 1, 9.6), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE)
	k.pillar(Vector3(0, 0, -78.3), 1.4, -1, -22, Mats.ORANGE)
	for x in [-7.5, 0.0, 7.5]:
		k.bounce_pad(Vector3(x, 0.05, -81.2), Vector2(5.6, 3.2), 18.0, Vector2(0, -2.5))
	k.plat(Vector3(0, 3.1, -89.8), Vector3(22, 1, 7.6), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	k.pillar(Vector3(-6, 0, -89.8), 1.0, 2.6, -22, Mats.PURPLE)
	k.pillar(Vector3(6, 0, -89.8), 1.0, 2.6, -22, Mats.PURPLE)
	var skins := [[Color("ffd23f"), Color("ff8c42")], [Color("ff8ec2"), Color("ff3d8b")], [Color("7fdcff"), Color("2f80ff")], [Color("8ff0c4"), Color("19b36b")]]
	var meshes := skins.map(func(s): return _puffer(s[0], s[1]))
	for r in ROWS.size():
		var row := []
		var xs: Array = ROWS[r][2]
		for i in xs.size():
			var f := {"x": xs[i], "z": ROWS[r][0], "y": ROWS[r][1], "swim": ROWS[r][3], "row": r, "sink": 0.0, "state": "up", "t": 0.0, "riders": 0}
			var g := Node3D.new()
			f.node = k._mesh(meshes[(r + i) % 4], Mats.paint(), Transform3D.IDENTITY, g)
			var top := CylinderShape3D.new()
			top.radius = 2.25
			top.height = 0.9
			var m := k.mover(g, [{"shape": top, "xf": Transform3D(Basis(), Vector3(0, -0.45, 0))}],
				func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(fish_x(f, t), f.y - f.sink, f.z)))
			m.set_meta("fish", f)
			m.set_meta("no_climb", true)
			row.append(f)
		fish.append(row)
	k.arch(Vector3(0, 0, -47.8), 17, Mats.MINT)
	finish_zone(k, -133.2, 7.0, 24, 18, finish_z)

## A round toy fish with a flat back to stand on. It looks towards the racers.
static func _puffer(col: Color, fin: Color) -> ArrayMesh:
	var parts := [
		[Mats.ball(2.3, 20), Transform3D(Basis.from_scale(Vector3(1.0, 0.72, 1.0)), Vector3(0, -1.55, 0)), col],
		[Mats.ball(2.1, 14), Transform3D(Basis.from_scale(Vector3(0.96, 0.62, 0.96)), Vector3(0, -2.0, 0.12)), Color("fff6ea")],
		[Mats.tube(2.15, 2.25, 0.3, 24), Transform3D(Basis(), Vector3(0, -0.15, 0)), Color("fffaf0")],
		[Mats.tube(1.55, 1.55, 0.04, 20), Transform3D(Basis(), Vector3(0, 0.015, 0)), fin],
		[Mats.tube(1.2, 1.2, 0.04, 20), Transform3D(Basis(), Vector3(0, 0.03, 0)), Color("fffaf0")],
		[Mats.ball(0.34, 10), Transform3D(Basis.from_scale(Vector3(1.5, 0.8, 0.7)), Vector3(0, -1.75, 2.22)), fin],
		[Mats.ball(0.75, 10), Transform3D(Basis(Vector3.RIGHT, 0.3) * Basis.from_scale(Vector3(0.22, 1.0, 0.8)), Vector3(0, -1.2, -2.6)), fin]]
	for s in [-1.0, 1.0]:
		parts.append([Mats.ball(0.46, 12), Transform3D(Basis(), Vector3(s * 0.95, -1.05, 1.86)), Color.WHITE])
		parts.append([Mats.ball(0.27, 8), Transform3D(Basis(), Vector3(s * 0.92, -1.05, 2.13)), Color("2a1f4d")])
		parts.append([Mats.ball(0.7, 10), Transform3D(Basis(Vector3.UP, s * 0.5) * Basis.from_scale(Vector3(1.1, 0.25, 0.7)), Vector3(s * 2.45, -1.5, 0.1)), fin])
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var out := Vector3(cos(a), -0.12, sin(a)).normalized()
		if out.z > 0.8:
			continue
		parts.append([Mats.tube(0.2, 0.03, 0.55, 6), Transform3D(Basis(Quaternion(Vector3.UP, out)), Vector3(0, -1.3, 0) + out * 2.45), fin])
	return Mats.toy_mesh(parts)

func update(_t: float, dt: float, rnd) -> void:
	clock += dt
	for row in fish:
		for f in row:
			f.riders = 0
	if rnd.phase == "play" or rnd.phase == "over":
		for c in rnd.contestants:
			if not c.hidden_out and c.grounded and c.ground_collider and is_instance_valid(c.ground_collider) and c.ground_collider.has_meta("fish"):
				c.ground_collider.get_meta("fish").riders += 1
	for row in fish:
		for f in row:
			f.t += dt
			match f.state:
				"up":
					if f.riders > 0:
						f.sink += dt * (0.75 + 0.3 * minf(f.riders, 4.0))
						if f.sink > FLAT:
							f.state = "dive"
							f.t = 0.0
							Sfx.play("pop", Vector3(f.x, f.y, f.z), 0.8, 0.1, 0.7)
					else:
						f.sink = maxf(0.0, f.sink - dt * 1.5)
				"dive":
					f.sink += dt * (3.0 + f.t * 16.0)
					if f.t > 0.9:
						f.state = "gone"
						f.t = 0.0
				"gone":
					if f.t > REST:
						f.state = "rise"
						Fx.splash(Vector3(f.x, sea_y + 0.4, f.z))
				"rise":
					f.sink = maxf(0.0, f.sink - dt * 16.0)
					if f.sink <= 0.0:
						f.state = "up"
			# flat fish are wide and thin, full ones are round and wobble a little
			var air := clampf(1.0 - f.sink / FLAT, 0.0, 1.0)
			var breath := sin(clock * 2.0 + f.x + f.z) * 0.015
			f.node.scale = Vector3(1.0 + (1.0 - air) * 0.12 + breath, 0.5 + 0.5 * air, 1.0 + (1.0 - air) * 0.12 + breath)

func _pick(r: int, b, t: float) -> Dictionary:
	var x: float = b.c.global_position.x
	var best: Dictionary = fish[r][0]
	var cost := INF
	for f in fish[r]:
		var k: float = absf(fish_x(f, t + 0.4) - x) + f.sink * 2.2 + f.riders * (0.5 + b.p.skill)
		if f.state != "up":
			k += 16.0
		if k < cost:
			cost = k
			best = f
	return best

func _fish_node(r: int) -> Dictionary:
	var z: float = ROWS[r][0]
	var y: float = ROWS[r][1]
	return {"pf": func(t: float, b) -> Vector3: return Vector3(fish_x(_pick(r, b, t), t + 0.2), y, z - 0.4), "reach": 1.3}

## Wait on dry land until there is a fish with air in it.
func _shore(r: int, z: float) -> Dictionary:
	return {
		"pf": func(t: float, b) -> Vector3: return Vector3(clampf(fish_x(_pick(r, b, t), t + 0.3), -9.0, 9.0), ROWS[r][1] - 0.6 if r == 9 else 0.0, z),
		"wait": func(b, t: float) -> bool:
			var f := _pick(r, b, t)
			return f.state != "up" or f.sink > 0.9 + (1.0 - b.p.caution) * 0.8 or absf(fish_x(f, t + 0.4) - b.c.global_position.x) > 2.6,
		"wait_dist": 1.6, "reach": 0.5, "jump": true, "jump_dist": 0.7,
	}

func _nav() -> void:
	nav = [_shore(0, -8.3)]
	for r in range(0, 5):
		nav.append(_fish_node(r))
	nav.append_array([{"p": Vector3(0, 0, -43), "w": 5}, _shore(5, -48.0)])
	for r in range(5, 9):
		nav.append(_fish_node(r))
	nav.append({"p": Vector3(0, 0, -76), "w": 5})
	var pad := func(x: float) -> Array: return [{"p": Vector3(x, 0, -79), "w": 0.8}, {"p": Vector3(x, 0, -81.4), "w": 0.4, "reach": 0.2}]
	nav.append({"choose": [pad.call(-7.5), pad.call(0.0), pad.call(7.5)]})
	nav.append_array([{"p": Vector3(0, 3.6, -89.5), "w": 6}, _shore(9, -93.0)])
	for r in range(9, 16):
		nav.append(_fish_node(r))
	nav.append_array([{"p": Vector3(0, 7.0, -136.5), "w": 6}, {"p": Vector3(0, 7.0, -144), "w": 6, "final": true}, {"p": Vector3(0, 7.0, -148), "w": 7}])
