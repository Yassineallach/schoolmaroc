extends Course
## Race: three hammer bridges, twin rolling logs, piston corridor, bounce tiers to the top.
## Punch Alley and Timber Yard are laid with Track.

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

func arrange() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_z = -146.0
	finish_min_y = 6.0
	time_limit = 180.0
	flyover = [Vector3(0, 18, -165), Vector3(14, 16, -120), Vector3(-12, 12, -75), Vector3(10, 12, -30), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -52 and p.y > -2, "spawn": {"x": [-8, 8], "y": 1.2, "z": [-52, -55]}},
		{"test": func(p: Vector3) -> bool: return p.z < -86 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-86, -89]}},
		{"test": func(p: Vector3) -> bool: return p.z < -123 and p.y > -2, "spawn": {"x": [-6, 6], "y": 1.2, "z": [-123, -125.5]}},
		{"test": func(p: Vector3) -> bool: return p.z < -130 and p.y > 3, "spawn": {"x": [-7, -1], "y": 5.2, "z": [-130, -132]}},
	]
	_nav()

func build(k: Kit, _round) -> void:
	if layout == 1:
		return _punch_alley(k)
	if layout == 2:
		return _timber_yard(k)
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
		var tone := Mats.YELLOW if i else Mats.MINT
		var rot := Basis(Vector3.RIGHT, PI / 2)
		var links := Trim.Heap.new()
		for n in 16:
			var col := Mats.NAVY if n == 0 else (tone.darkened(0.08) if n % 2 else tone)
			Trim.puff(links, func(u: float) -> Transform3D: return Transform3D(rot, Vector3(0, 0, -13.3 + 26.6 * (n + u) / 16.0)), 1.5, 1.62, col, col, false, 20)
		k._mesh(links.mesh(), Mats.puff(), Transform3D.IDENTITY, g)
		for s in [-1.0, 1.0]:
			k.toy("log_end", Vector3(0, 0, s * 14.0), Mats.RED, g).rotation.x = s * PI / 2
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
		_punch(k, pz.s, pz.z, pz.ph)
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
	# across the lanes of the heavy balls, through the field of hammers, down, and up again under four wrecking balls
	var tr := Track.new(k, self, Vector3(0, 8, -139))
	Stretch.traffic(tr, 5)
	Stretch.hammers(tr, 3, "blue")
	Stretch.slalom(tr, 4, 5.0, "mint")
	Stretch.balls(tr, 4, 4.0)
	tr.finish()
	k.pillar(Vector3(0, 0, -149), 2, 7, -22, Mats.ORANGE)

## A padded fist that shoots out of the wall on side s: x is where that wall stands, reach how far the fist comes out.
func _punch(k: Kit, s: float, z: float, ph: float, y := 0.0, x := 11.5, reach := 7.3) -> void:
	var g := Node3D.new()
	k.toy("ram", Vector3.ZERO, Mats.RED, g).rotation.y = 0.0 if s > 0 else PI
	var face := CylinderMesh.new()
	face.top_radius = 0.9
	face.bottom_radius = 0.9
	face.height = 0.3
	var motion := func(t: float) -> Transform3D:
		return Transform3D(Basis(), Vector3(s * (x - reach * piston_ext(t, ph)), y + 1.1, z))
	k.mover(g, k.fit([[Mats.rbox(Vector3(6, 2.2, 3), 0.4), Transform3D()], [face, Transform3D(Basis(Vector3.BACK, PI / 2), Vector3(-s * 3.05, 0, 0))]]), motion, {"power": 11.0, "up": 0.45})
	k.add_hazard(motion, [{"c": Vector3.ZERO, "h": Vector3(3, 1.1, 1.5)}], Vector3(s * 6, y + 1, z), 10.0)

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

# ---------------------------------------------------------------- Punch Alley

## The fists come first, in waves. Then three logs under a heavy ball, and two hammer bridges high up.
func _punch_alley(k: Kit) -> void:
	var tr := Track.new(k, self)
	tr.gap()
	var top := tr.z
	var mid := tr.plate(46.0, 16, "gold", 0.0, "stripe")
	# waves: left, right, left, then both at once, and again
	for i in 4:
		_punch(k, -1.0 if i % 2 else 1.0, top - 7.0 - i * 4.4, i * 0.22)
	for s in [-1.0, 1.0]:
		_punch(k, s, top - 25.0, 0.95)
		_punch(k, s, top - 38.5, 0.2)
	_punch(k, 1.0, top - 29.5, 0.55)
	_punch(k, -1.0, top - 34.0, 0.8)
	for s in [-1, 1]:
		k.wall(Vector3(s * 9.2, 1.4, mid), Vector3(2.4, 2.8, 46), Mats.BLUE, true, 0.2)
	var lanes := [-2.4, 0.0, 2.4]
	for back in [44.0, 30.0, 16.0, 5.0]:
		tr.go(back, 3.0, 0.0, {"lanes": lanes})
	tr.save(7.0)
	tr.plate(6.0, 22, "pink")
	# three logs, each turning against the one beside it, and a ball that sweeps over the one in the middle
	var ways := []
	for i in 3:
		var x := -6.4 + i * 6.4
		tr.timber(Vector3(x, tr.y, tr.z - 14.3), 1.7, 28, -1.0 if i % 2 else 0.9, [Mats.MINT, Mats.YELLOW, Mats.BLUE][i])
		ways.append([{"p": Vector3(x, 0, tr.z + 0.8), "w": 0.1}, {"p": Vector3(x, 0, tr.z - 27.4), "w": 0.1}])
	k.pendulum(Vector3(0, 15.4, tr.z - 14.3), 12.4, 1.6, 0.8, 1.55, 0.0, "z", Mats.HOT, 9.0)
	nav.append({"choose": ways, "weights": [2, 1, 2]})
	tr.z -= 28.6
	tr.save(7.0)
	tr.plate(6.0, 22, "blue")
	tr.pads([-6.0, 0.0, 6.0], 22, "lilac")
	tr.save(7.0)
	tr.plate(9.0, 22, "mint", 0.0, "pad", 5.0)
	# two bridges with three hammers each, no two of them in step
	var bridges := []
	for s in [-1.0, 1.0]:
		var x: float = s * 5.2
		k.plat(Vector3(x, tr.y - 0.5, tr.z - 17.0), Vector3(3.8, 1, 34), Color.WHITE, Color("eef0ff"), Mats.PURPLE if s < 0 else Mats.EDGE, "stripe", Vector3.ZERO, 0.35, 3.0)
		k.pillar(Vector3(x, 0, tr.z - 17.0), 0.9, 3, -22, Mats.PURPLE if s < 0 else Mats.EDGE)
		for i in 3:
			k.hammer(Vector3(x, tr.y + 6.2, tr.z - 7.0 - i * 10.0), 5.2, s * (1.0 if i % 2 else -1.0) * (1.75 + i * 0.12), i * 1.7 + s, "z", [Mats.RED, Mats.ORANGE, Mats.HOT][i], 11.0, Vector2(-2.9, 2.9))
		bridges.append([{"p": Vector3(x, tr.y, tr.z + 0.8), "w": 0.25}, {"p": Vector3(x, tr.y, tr.z - 33.2), "w": 0.25}])
	nav.append({"choose": bridges})
	tr.z -= 34.0
	Stretch.balls(tr, 4, -4.0, "gold")
	Stretch.traffic(tr, 6, "mint", 1.1)
	Stretch.hammers(tr, 3, "pink")
	tr.finish()

# ---------------------------------------------------------------- Timber Yard

## Over logs that lie across the way, past hammers on an open floor, along a ledge with fists on one side, up and home.
func _timber_yard(k: Kit) -> void:
	var tr := Track.new(k, self)
	# four logs, half sunk in a trough: those that turn towards the start hold everybody back, the others help along
	tr.y = -1.0
	tr.plate(27.9, 21, "gold", 0.0, "stripe", 1.4)
	tr.y = 0.0
	for i in 4:
		var p := Vector3(0, 0, -12.9 - i * 6.7)
		tr.timber(p, 2.6, 20, [-0.8, 0.75, -0.9, 0.9][i], [Mats.MINT, Mats.YELLOW, Mats.EDGE, Mats.BLUE][i], true)
		nav.append_array([{"p": Vector3(0, -1.0, p.z + 2.9), "w": 7.0, "jump": true, "jump_dist": 0.7}, {"p": p, "w": 7.0, "reach": 0.9}])
	nav.append({"p": Vector3(0, 0, tr.z + 1.4), "w": 7.0, "jump": true, "jump_dist": 0.7})
	tr.save(7.0)
	var top := tr.z
	tr.plate(40.0, 20, "pink")
	# hammers in the open: they strike left, right and in the middle, and there is always a way around
	var spots := [[-5.6, 9.0], [5.6, 9.0], [0.0, 17.5], [-5.6, 26.0], [5.6, 26.0], [0.0, 34.0]]
	for i in spots.size():
		k.hammer(Vector3(spots[i][0], 6.2, top - spots[i][1]), 5.2, (1.0 if i % 2 else -1.0) * (1.8 + (i % 3) * 0.14), i * 1.1, "z", [Mats.RED, Mats.ORANGE, Mats.HOT][i % 3], 11.0)
	var walk := []
	for x in [-9.2, -1.4, 1.4, 9.2]:
		walk.append([{"p": Vector3(x, 0, top - 6.0), "w": 0.3}, {"p": Vector3(x, 0, top - 11.5), "w": 0.3}, {"p": Vector3(5.0 * signf(x), 0, top - 17.5), "w": 1.2}, {"p": Vector3(x, 0, top - 23.0), "w": 0.3}, {"p": Vector3(x, 0, top - 28.5), "w": 0.3}, {"p": Vector3(5.0 * signf(x), 0, top - 34.0), "w": 1.2}])
	nav.append({"choose": walk})
	tr.gap()
	tr.save(7.0)
	tr.plate(6.0, 20, "blue")
	# a ledge: fists on the left, water on the right
	top = tr.z
	var x0 := -3.2
	tr.go(-1.0, 0.8, 0.0)
	tr.plate(32.0, 8.6, "gold", x0, "stripe")
	k.wall(Vector3(-8.7, 1.4, top - 16.0), Vector3(2.4, 2.8, 32), Mats.PURPLE, true, 0.2)
	for i in 5:
		_punch(k, -1.0, top - 5.0 - i * 5.5, i * 0.37, 0.0, 11.5, 7.0)
	for back in [22.0, 11.0, 1.0]:
		tr.go(back, 1.0, 0.0, {"lanes": [-3.0, -1.2, 0.3]})
	tr.save(6.0)
	tr.plate(5.0, 20, "pink")
	tr.pads([-6.0, 0.0, 6.0], 20, "lilac")
	tr.save(7.0)
	tr.plate(8.0, 22, "mint", 0.0, "pad", 5.0)
	Stretch.traffic(tr, 6, "blue")
	Stretch.balls(tr, 4, 4.0, "lilac")
	tr.plate(3.0, 20, "mint")
	# two long logs that turn away from each other, and a second step up
	var ways := []
	for s in [-1.0, 1.0]:
		tr.timber(Vector3(s * 3.4, tr.y, tr.z - 11.3), 1.6, 22, s * 1.05, Mats.YELLOW if s > 0 else Mats.EDGE)
		ways.append([{"p": Vector3(s * 3.4, tr.y, tr.z + 0.8), "w": 0.1}, {"p": Vector3(s * 3.4, tr.y, tr.z - 21.6), "w": 0.1}])
	nav.append({"choose": ways})
	tr.z -= 22.6
	tr.save(6.0)
	tr.plate(5.0, 20, "blue")
	tr.pads([-6.0, 0.0, 6.0], 20, "lilac")
	k.sweeper(Vector3(0, tr.y, tr.z - 6.0), 9.0, 0.6, Callable(), 1.4, 0.0, 1, 0.38, Mats.HOT, 8.0)
	nav.append({"p": Vector3(0, tr.y, tr.z - 6.0), "w": 2.0, "lanes": [-6.0, -3.5, 3.5, 6.0]})
	tr.finish(24, 13.0)
