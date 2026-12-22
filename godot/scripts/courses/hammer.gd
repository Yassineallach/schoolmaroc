extends Course
## Race: three hammer bridges, twin rolling logs, piston corridor, bounce tiers to the top.

static func piston_ext(t: float, ph: float) -> float:
	# quick punch out, slow retract
	var c := fposmod(t * 0.55 + ph, 1.0)
	# never faster than a racer can be thrown, or it would run right over them
	if c < 0.24:
		return c / 0.24
	if c < 0.42:
		return 1.0
	if c < 0.8:
		return 1.0 - (c - 0.42) / 0.38
	return 0.0

func _init() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_z = -146.0
	finish_min_y = 6.0
	time_limit = 150.0
	flyover = [Vector3(0, 18, -165), Vector3(14, 16, -120), Vector3(-12, 12, -75), Vector3(10, 12, -30), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -52 and p.y > -2, "spawn": {"x": [-8, 8], "y": 1.2, "z": [-52, -55]}},
		{"test": func(p: Vector3) -> bool: return p.z < -86 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-86, -89]}},
		{"test": func(p: Vector3) -> bool: return p.z < -123 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-123, -125.5]}},
		{"test": func(p: Vector3) -> bool: return p.z < -130 and p.y > 3, "spawn": {"x": [-7, -1], "y": 5.2, "z": [-130, -132]}},
	]
	_nav()

func build(k: Kit, _round) -> void:
	start_area(k, 24, 18, 0)
	var bridges := [
		{"x": -8.0, "hz": [-20.0, -38.0], "col": Mats.PURPLE},
		{"x": 0.0, "hz": [-26.0, -44.0], "col": Mats.BLUE},
		{"x": 8.0, "hz": [-18.0, -34.0], "col": Mats.MINT},
	]
	for i in bridges.size():
		var b: Dictionary = bridges[i]
		k.plat(Vector3(b.x, -0.5, -30), Vector3(3.2, 1, 42), Color.WHITE, Color("eef0ff"), b.col, "stripe", Vector3.ZERO, 0.35, 3.0)
		for j in b.hz.size():
			k.hammer(Vector3(b.x, 6.2, b.hz[j]), 5.2, (-1.0 if j % 2 else 1.0) * (1.7 + i * 0.15), i * 1.1 + j * 2.0, "z", Mats.ORANGE if j % 2 else Mats.RED, 11.0)
		k.pillar(Vector3(b.x, 0, -30), 0.9, -1, -22, b.col)
	k.plat(Vector3(0, -0.5, -54), Vector3(22, 1, 6), Color("ffe3f1"), Color("ffc9e3"))

	# rolling logs
	for i in 2:
		var x := -3.5 if i == 0 else 3.5
		var g := Node3D.new()
		var log := CylinderMesh.new()
		log.top_radius = 1.6
		log.bottom_radius = 1.6
		log.height = 28
		log.radial_segments = 28
		var lm := Mats.tex_mat(Mats.stripe_tex(Mats.YELLOW if i else Mats.MINT, Color.WHITE, 8), 0.45)
		var rot := Basis(Vector3.RIGHT, PI / 2)
		k._mesh(log, lm, Transform3D(rot, Vector3.ZERO), g)
		for z in [-13.0, 13.0]:
			var cap := TorusMesh.new()
			cap.inner_radius = 1.5
			cap.outer_radius = 1.85
			k._mesh(cap, Mats.mat(Mats.RED), Transform3D(rot, Vector3(0, 0, z)), g)
		var spd := -0.95 if i else 0.95
		var base := Vector3(x, -1.6, -71)
		var cs := CylinderShape3D.new()
		cs.radius = 1.6
		cs.height = 28
		k.mover(g, [{"shape": cs, "xf": Transform3D(rot, Vector3.ZERO)}], func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.BACK, t * spd), base))
	k.plat(Vector3(0, -0.5, -87.5), Vector3(22, 1, 5), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)

	# piston corridor
	k.plat(Vector3(0, -0.5, -106), Vector3(16, 1, 32), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, "stripe")
	var pistons := [
		{"z": -95.0, "s": -1, "ph": 0.0}, {"z": -100.0, "s": 1, "ph": 0.35}, {"z": -105.0, "s": -1, "ph": 0.6},
		{"z": -110.0, "s": 1, "ph": 0.15}, {"z": -115.0, "s": -1, "ph": 0.8}, {"z": -115.0, "s": 1, "ph": 0.3},
	]
	for pz in pistons:
		var g := Node3D.new()
		k._mesh(Mats.rbox(Vector3(6, 2.2, 3), 0.4), Mats.tex_mat(Mats.stripe_tex(Mats.RED, Color.WHITE, 4, true), 0.4), Transform3D.IDENTITY, g)
		var face := CylinderMesh.new()
		face.top_radius = 0.9
		face.bottom_radius = 0.9
		face.height = 0.3
		k._mesh(face, Mats.mat(Mats.YELLOW), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-pz.s * 3.05, 0, 0)), g)
		var retracted: float = pz.s * 11.5
		var extended: float = pz.s * 4.2
		var ph: float = pz.ph
		var z: float = pz.z
		var motion := func(t: float) -> Transform3D:
			var e := piston_ext(t, ph)
			return Transform3D(Basis(), Vector3(retracted + (extended - retracted) * e, 1.1, z))
		k.mover(g, k.fit([[Mats.rbox(Vector3(6, 2.2, 3), 0.4), Transform3D()], [face, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-pz.s * 3.05, 0, 0))]]), motion, {"power": 11.0, "up": 0.45})
		k.add_hazard(motion, [{"c": Vector3.ZERO, "h": Vector3(3, 1.1, 1.5)}], Vector3(pz.s * 6, 1, z), 10.0)
	for s in [-1, 1]:
		k.wall(Vector3(s * 9.2, 1.4, -106), Vector3(2.4, 2.8, 32), Mats.PURPLE, true, 0.2)

	# bounce tiers
	k.plat(Vector3(0, -0.5, -125), Vector3(16, 1, 6), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	for x in [-4.0, 4.0]:
		k.bounce_pad(Vector3(x, 0, -127), Vector2(3.6, 3), 16.5, Vector2(0, -2.5))
	k.plat(Vector3(0, 1.5, -134.4), Vector3(16, 5, 10.8), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	k.sweeper(Vector3(0, 4, -133.5), 7.5, 0.6, Callable(), 1.4, 0.0, 1, 0.38, Mats.HOT, 8.0)
	for x in [-4.0, 4.0]:
		k.bounce_pad(Vector3(x, 4, -137.5), Vector2(3.6, 2.6), 16.5, Vector2(0, -2.5))
	finish_zone(k, -139, 8, 22, 20, -146)
	k.pillar(Vector3(0, 0, -149), 2, 7, -22, Mats.ORANGE)

func _nav() -> void:
	var bridge := func(x: float) -> Array: return [{"p": Vector3(x, 0, -9.5), "w": 0.25}, {"p": Vector3(x, 0, -50.5), "w": 0.25}]
	var log := func(x: float) -> Array: return [{"p": Vector3(x, 0, -57.5), "w": 0.1}, {"p": Vector3(x, 0, -84.5), "w": 0.1}]
	var pad1 := func(x: float) -> Array: return [{"p": Vector3(x, 0, -124.5), "w": 0.5}, {"p": Vector3(x, 0.3, -127), "w": 0.4, "reach": 0.2}]
	var pad2 := func(x: float) -> Array: return [{"p": Vector3(x, 4, -136), "w": 0.4}, {"p": Vector3(x, 4.3, -137.5), "w": 0.3, "reach": 0.2}]
	var pl := [-2.5, 0, 2.5]
	nav = [
		{"p": Vector3(0, 0, -6), "w": 6, "lanes": [-8, 0, 8]},
		{"choose": [bridge.call(-8.0), bridge.call(0.0), bridge.call(8.0)]},
		{"p": Vector3(0, 0, -54), "w": 4, "lanes": [-3.5, 3.5]},
		{"choose": [log.call(-3.5), log.call(3.5)]},
		{"p": Vector3(0, 0, -88), "w": 4},
		{"p": Vector3(0, 0, -92), "w": 3, "lanes": pl},
		{"p": Vector3(0, 0, -103), "w": 3, "lanes": pl},
		{"p": Vector3(0, 0, -119), "w": 3, "lanes": pl},
		{"choose": [pad1.call(-4.0), pad1.call(4.0)]},
		{"p": Vector3(0, 4, -131), "w": 3, "lanes": [-4, 4]},
		{"choose": [pad2.call(-4.0), pad2.call(4.0)]},
		{"p": Vector3(0, 8, -142), "w": 5},
		{"p": Vector3(0, 8, -148), "w": 5, "final": true},
		{"p": Vector3(0, 8, -153), "w": 6},
	]
