extends Course
## Race: sweepers, gap, conveyor with bounce pads or side ramps, pendulum bridge,
## then spinning discs or stepping stones.

const STONE_Z := -149.95
const STONE_STEP := 5.9

func _init() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_z = -184.0
	finish_min_y = 2.5
	time_limit = 150.0
	flyover = [Vector3(0, 14, -200), Vector3(14, 16, -150), Vector3(-12, 16, -100), Vector3(10, 12, -50), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -58 and p.y > -3, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-58.5, -61]}},
		{"test": func(p: Vector3) -> bool: return p.z < -86 and p.y > 2.5, "spawn": {"x": [-10, 10], "y": 5.2, "z": [-88, -96]}},
		{"test": func(p: Vector3) -> bool: return p.z < -141 and p.y > 2.5, "spawn": {"x": [-8, 8], "y": 5.2, "z": [-141.5, -144.5]}},
	]
	_nav()

func build(k: Kit, _round) -> void:
	start_area(k, 24, 18, 0)
	k.plat(Vector3(0, -0.5, -31.75), Vector3(22, 1, 45.5), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	k.sweeper(Vector3(0, 0, -19), 10.5, 0.6, Callable(), 1.5, 0.0, 1, 0.38, Mats.RED, 8.0)
	# its bar ends three metres before the edge, so there is room for a run-up
	k.sweeper(Vector3(0, 0, -41), 10.5, 0.6, Callable(), -1.6, 0.6, 2, 0.38, Mats.ORANGE, 8.0)
	for sx in [-1, 1]:
		k.wall(Vector3(sx * 11.3, 0.45, -31.75), Vector3(0.6, 0.9, 44.5), Mats.YELLOW)
	k.pillar(Vector3(-8, 0, -30), 1.2, -1, -22, Mats.BLUE)
	k.pillar(Vector3(8, 0, -30), 1.2, -1, -22, Mats.BLUE)
	k.bunting(Vector3(-11, 5, -9), Vector3(-11, 5, -52))
	k.bunting(Vector3(11, 5, -9), Vector3(11, 5, -52))

	# conveyor running backwards with bounce pads, or the slower side ramps
	k.conveyor(Vector3(0, -0.5, -68.5), Vector3(18, 1, 23), Vector2(0, 1), 3.0, Mats.PURPLE)
	for sx in [-1, 1]:
		k.plat(Vector3(sx * 11.25, -0.5, -64.5), Vector3(4.5, 1, 15), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE)
		var th := atan2(4.0, 12.0)
		k.plat(Vector3(sx * 11.25, 2 - 0.5 * cos(th), -78 - 0.5 * sin(th)), Vector3(4.5, 1, sqrt(160.0)), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, "stripe", Vector3(th, 0, 0))
	k.plat(Vector3(0, -0.5, -82), Vector3(18, 1, 4), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	for x in [-5.5, 0.0, 5.5]:
		k.bounce_pad(Vector3(x, 0, -82), Vector2(4, 3.4), 16.5, Vector2(0, -3))
	k.plat(Vector3(0, 1.5, -94), Vector3(27, 5, 20), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	k.pillar(Vector3(0, 0, -68), 1.5, -1, -22, Mats.PURPLE)

	# pendulum bridge
	k.plat(Vector3(0, 3.4, -122), Vector3(8, 1.2, 36), Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE, "stripe")
	var zs := [-110.0, -117.0, -124.0, -131.0]
	for i in zs.size():
		k.pendulum(Vector3(0, 16, zs[i]), 11.0, 1.6, 1.0, 1.7 + i * 0.08, i * 1.3, "z", Mats.HOT if i % 2 else Mats.ORANGE)
	k.pillar(Vector3(0, 0, -122), 1.6, 2.8, -22)

	# landing, spinning discs and stepping stones
	k.plat(Vector3(0, 3.4, -143), Vector3(22, 1.2, 6), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	var disc_z := [-151.5, -162.5, -173.5]
	for i in disc_z.size():
		var g := Node3D.new()
		var top := CylinderMesh.new()
		top.top_radius = 4.5
		top.bottom_radius = 4.5
		top.height = 0.5
		top.radial_segments = 36
		k._mesh(top, Mats.tex_mat(Mats.stripe_tex(Mats.YELLOW if i % 2 else Mats.MINT, Color.WHITE, 8, true), 0.45), Transform3D(Basis(), Vector3(0, 0.35, 0)), g)
		var under := CylinderMesh.new()
		under.top_radius = 4.2
		under.bottom_radius = 3.2
		under.height = 0.9
		under.radial_segments = 36
		k._mesh(under, Mats.mat(Mats.ORANGE if i % 2 else Mats.BLUE), Transform3D(Basis(), Vector3(0, -0.3, 0)), g)
		var spd := -1.0 if i % 2 else 0.85
		var base := Vector3(3, 3.4, disc_z[i])
		var cs := CylinderShape3D.new()
		cs.radius = 4.5
		cs.height = 1.2
		k.mover(g, [{"shape": cs}], func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * spd), base))
		k.pillar(Vector3(3, 0, disc_z[i]), 0.9, 2.6, -22, Mats.PURPLE)
	# as far apart as a running jump is long
	for i in 5:
		var z := STONE_Z - i * STONE_STEP
		k.plat(Vector3(-7, 2.4, z), Vector3(3.2, 3.2, 3.9), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, "pad", Vector3.ZERO, 0.3)
		k.pillar(Vector3(-7, 0, z), 0.5, 0.8, -22, Mats.ORANGE)
	finish_zone(k, -177.5, 4, 26, 22.5, -184)

func _nav() -> void:
	var lanes := [-8, -5, -3, 3, 5, 8]
	var discs := [
		{"p": Vector3(3, 4, -146), "w": 0.8, "jump": true, "jump_dist": 0.6},
		{"p": Vector3(3, 4, -152), "w": 1.2},
		{"p": Vector3(3, 4, -155.6), "w": 0.8, "jump": true, "jump_dist": 0.8},
		{"p": Vector3(3, 4, -163), "w": 1.2},
		{"p": Vector3(3, 4, -166.6), "w": 0.8, "jump": true, "jump_dist": 0.8},
		{"p": Vector3(3, 4, -174), "w": 1.2},
		{"p": Vector3(3, 4, -177.6), "w": 0.8, "jump": true, "jump_dist": 0.8},
	]
	var stones := [{"p": Vector3(-6.6, 4, -141.6), "w": 0.3, "reach": 0.7}, {"p": Vector3(-7, 4, -143.4), "w": 0.2, "reach": 0.5}, {"p": Vector3(-7, 4, -144.9), "w": 0.2, "jump": true, "jump_dist": 0.3}]
	for i in 5:
		stones.append({"p": Vector3(-7, 4, STONE_Z - i * STONE_STEP - 0.9), "w": 0.2, "jump": true, "jump_dist": 0.3})
	var pad := func(x: float) -> Array: return [{"p": Vector3(x, 0, -79.5), "w": 0.6}, {"p": Vector3(x, 0, -82), "w": 0.4, "reach": 0.2}]
	var side := func(x: float) -> Array: return [{"p": Vector3(x, 0, -61.5), "w": 0.6}, {"p": Vector3(x, 0, -71), "w": 0.8}, {"p": Vector3(x, 4, -86), "w": 0.8}]
	nav = [
		{"p": Vector3(0, 0, -9), "w": 8, "lanes": lanes},
		{"p": Vector3(0, 0, -30), "w": 8, "lanes": lanes},
		{"p": Vector3(0, 0, -52.4), "w": 7, "lanes": [-6, -3, 3, 6]},
		{"p": Vector3(0, 0, -53.9), "w": 7, "lanes": [-6, -3, 3, 6], "jump": true, "jump_dist": 0.4},
		{"p": Vector3(0, 0, -60), "w": 7},
		{"choose": [pad.call(-5.5), pad.call(0.0), pad.call(5.5), side.call(-11.25), side.call(11.25)], "weights": [3, 3, 3, 1.2, 1.2]},
		{"p": Vector3(0, 4, -95), "w": 2.5},
		{"p": Vector3(0, 4, -104), "w": 1.8},
		{"p": Vector3(0, 4, -139), "w": 1.8},
		{"p": Vector3(0, 4, -141.2), "w": 3},
		{"choose": [discs, stones], "weights": [3, 1.4]},
		{"p": Vector3(0, 4, -186), "w": 5, "final": true},
		{"p": Vector3(0, 4, -192), "w": 7},
	]
