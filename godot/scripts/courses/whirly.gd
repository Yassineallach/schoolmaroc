extends Course
## Race: sweepers, gap, conveyor with bounce pads or side ramps, pendulum bridge,
## then spinning discs or stepping stones. Mill Yard and Wrecking Row are laid with Track.

const STONE_Z := -149.95
const STONE_STEP := 5.9

func arrange() -> void:
	mode = "race"
	kill_y = -8.0
	sea_y = -12.0
	finish_z = -184.0
	finish_min_y = 2.5
	time_limit = 180.0
	flyover = [Vector3(0, 14, -200), Vector3(14, 16, -150), Vector3(-12, 16, -100), Vector3(10, 12, -50), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -58 and p.y > -3, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-58.5, -61]}},
		{"test": func(p: Vector3) -> bool: return p.z < -86 and p.y > 2.5, "spawn": {"x": [-10, 10], "y": 5.2, "z": [-88, -96]}},
		{"test": func(p: Vector3) -> bool: return p.z < -141 and p.y > 2.5, "spawn": {"x": [-8, 8], "y": 5.2, "z": [-141.5, -144.5]}},
	]
	_nav()

func build(k: Kit, _round) -> void:
	if layout == 1:
		return _mill_yard(k)
	if layout == 2:
		return _wrecking_row(k)
	start_area(k, 24, 18, 0)
	k.plat(Vector3(0, -0.5, -31.75), Vector3(22, 1, 45.5), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	k.sweeper(Vector3(0, 0, -19), 10.5, 0.6, Callable(), 1.5, 0.0, 1, 0.38, Mats.RED, 8.0)
	# its bar ends three metres before the edge, so there is room for a run-up
	k.sweeper(Vector3(0, 0, -41), 10.5, 0.6, Callable(), -1.6, 0.6, 2, 0.38, Mats.ORANGE, 8.0)
	for sx in [-1, 1]:
		k.wall(Vector3(sx * 11.3, 0.45, -31.75), Vector3(0.6, 0.9, 44.5), Mats.YELLOW)
	k.pillar(Vector3(-8, 0, -30), 1.2, -1, -22, Mats.BLUE)
	k.pillar(Vector3(8, 0, -30), 1.2, -1, -22, Mats.BLUE)
	k.lamp_line(Vector3(-11, 5, -9), Vector3(-11, 5, -52))
	k.lamp_line(Vector3(11, 5, -9), Vector3(11, 5, -52))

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
		k.toy("table", Vector3(0, 0.6, 0), Mats.ORANGE if i % 2 else Mats.BLUE, g)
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
	# through the revolving doors, down between the walls, and over a field of mills
	var tr := Track.new(k, self, Vector3(0, 4, -177.5))
	Stretch.turnstiles(tr, 2)
	Stretch.slalom(tr, 4, 5.0)
	Stretch.mills(tr, "gold", 1.0, [Mats.HOT, Mats.PURPLE])
	Stretch.discs(tr, 3)
	tr.finish()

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

# ---------------------------------------------------------------- Mill Yard

## Three round mills left and right of the way, belts that push sideways, a pair of mills, then two rows of discs.
func _mill_yard(k: Kit) -> void:
	var tr := Track.new(k, self)
	var at := [Vector3(-4.5, 0, -19.6), Vector3(4.5, 0, -36.6), Vector3(-4.5, 0, -53.6)]
	var tones := [Mats.BLUE, Mats.ORANGE, Mats.EDGE]
	nav.append_array([{"p": Vector3(-4.5, 0, -7.4), "w": 1.2}, {"p": Vector3(-4.5, 0, -8.5), "w": 1.2, "jump": true, "jump_dist": 0.4}])
	for i in 3:
		var p: Vector3 = at[i]
		k.cyl_plat(p - Vector3(0, 0.5, 0), 8.6, 1.0, Color("fff0c4"), Color("ffe08a"), tones[i], 44)
		k.pillar(p, 1.6, -1.0, -22, tones[i])
		k.sweeper(p, 7.9, 0.6, Callable(), [1.35, -1.5, 1.45][i], i * 1.3, 1, 0.38, [Mats.RED, Mats.PURPLE, Mats.HOT][i], 6.5)
		var out: Vector3 = p.direction_to(at[i + 1]) if i < 2 else Vector3(0.25, 0, -1).normalized()
		nav.append_array([{"p": p + Vector3(3.8 if i % 2 == 0 else -3.8, 0, 0.5), "w": 0.6}, {"p": p + out * 6.4, "w": 0.6}, {"p": p + out * 8.0, "w": 0.4, "jump": true, "jump_dist": 0.4}])
	k.lamp_line(Vector3(-13.4, 5, -14), Vector3(-13.4, 5, -58))
	k.lamp_line(Vector3(13.4, 5, -20), Vector3(13.4, 5, -50))
	# belts that run to the side, and heavy balls where two of them meet
	tr.z = -64.2
	tr.save(6.0)
	tr.plate(7.0, 18, "gold")
	for i in 3:
		var side := 1.0 if i % 2 else -1.0
		tr.z -= 7.0
		k.conveyor(Vector3(0, -0.5, tr.z + 3.5), Vector3(16, 1, 7), Vector2(side, 0), 3.6, [Mats.PURPLE, Mats.BLUE, Mats.PURPLE][i])
		tr.go(3.5, 3.0)
		if i < 2:
			k.pendulum(Vector3(0, 15, tr.z), 11.5, 1.6, 0.72, 1.75, i * 1.9, "z", Mats.ORANGE if i else Mats.HOT)
	k.pillar(Vector3(0, 0, tr.z + 10.5), 1.6, -1, -22, Mats.PURPLE)
	tr.plate(3.0, 18, "lilac")
	tr.pads([-5.5, 0.0, 5.5], 18, "lilac")
	# a pair of mills: right between them only the quickest get through dry
	tr.save(9.0)
	var mid := tr.plate(20.0, 26, "mint", 0.0, "pad", 5.0)
	for s in [-1.0, 1.0]:
		k.sweeper(Vector3(s * 6.6, tr.y, mid), 6.0, 0.6, Callable(), s * 1.7, 0.7 * s, 2, 0.38, Mats.RED if s < 0 else Mats.ORANGE, 8.0)
	tr.go(17.0, 3.0, 0.0, {"lanes": [-10.5, -3.0, 0.0, 3.0, 10.5]})
	tr.go(3.5, 3.0, 0.0, {"lanes": [-10.5, -3.0, 0.0, 3.0, 10.5]})
	tr.save(7.0)
	tr.plate(5.0, 20, "blue")
	# two rows of discs
	var rows := []
	for s in [-1.0, 1.0]:
		var way := [{"p": Vector3(s * 5.6, 4, tr.z + 2.0), "w": 1.0}, {"p": Vector3(s * 5.6, 4, tr.z + 0.6), "w": 1.0, "jump": true, "jump_dist": 0.4}]
		for i in 4:
			var p := Vector3(s * 5.6, 4, tr.z - 6.3 - i * 10.9)
			tr.table(p, 4.5, (1.0 if i % 2 else -1.0) * s * (0.8 + i * 0.12), [Mats.BLUE, Mats.ORANGE, Mats.EDGE, Mats.MINT][(i + int(s > 0)) % 4])
			way.append({"p": p + Vector3(0, 0, -0.4), "w": 1.0})
			way.append({"p": p + Vector3(0, 0, -4.0), "w": 0.8, "jump": true, "jump_dist": 0.7})
		rows.append(way)
	nav.append({"choose": rows})
	tr.z -= 6.3 + 3 * 10.9 + 4.5 + 1.8
	tr.plate(4.0, 22, "blue")
	Stretch.turnstiles(tr, 3, "mint")
	Stretch.belts(tr, 4)
	Stretch.balls(tr, 3, 3.0, "pink")
	# one last bar right in front of the finish
	k.sweeper(Vector3(0, 4, tr.z - 9.0), 10.5, 0.6, Callable(), 1.55, 0.0, 1, 0.38, Mats.HOT, 8.0)
	nav.append({"p": Vector3(0, 4, tr.z - 9.0), "w": 2.0, "lanes": [-7.0, -4.0, 4.0, 7.0]})
	tr.finish(26, 17.0)

# ---------------------------------------------------------------- Wrecking Row

## A quick belt under the wrecking balls or a slow lane beside it, hopping over a river, bars from both sides, a merry disc.
func _wrecking_row(k: Kit) -> void:
	var tr := Track.new(k, self)
	tr.z -= 2.4
	var top := tr.z
	k.conveyor(Vector3(0, -0.5, top - 18), Vector3(8.2, 1, 36), Vector2(0, -1), 2.6, Mats.ORANGE)
	for s in [-1.0, 1.0]:
		k.plat(Vector3(s * 8.1, -0.5, top - 18), Vector3(8.0, 1, 36), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
		k.pillar(Vector3(s * 8.1, 0, top - 18), 1.3, -1, -22, Mats.BLUE)
		k.wall(Vector3(s * 4.1, 0.5, top - 18), Vector3(0.6, 1.0, 31), Mats.YELLOW)
		for i in 2:
			k.sweeper(Vector3(s * 8.1, 0, top - 10.0 - i * 14.0), 3.2, 0.6, Callable(), s * (1.7 - i * 3.5), i * 1.1, 1, 0.34, Mats.RED if i else Mats.PURPLE, 7.0)
	for i in 3:
		k.pendulum(Vector3(0, 15.2, top - 8.0 - i * 10.0), 12.0, 1.7, 0.95, 1.6 + i * 0.1, i * 1.5, "z", Mats.HOT if i % 2 else Mats.ORANGE)
	var lane := func(x: float) -> Array:
		var near := clampf(x, -8.0, 8.0)
		return [{"p": Vector3(near, 0, top + 4.5), "w": 0.8}, {"p": Vector3(near, 0, top + 3.0), "w": 0.8, "jump": true, "jump_dist": 0.4}, {"p": Vector3(x, 0, top - 2.0), "w": 1.0}, {"p": Vector3(x, 0, top - 18.0), "w": 0.6}, {"p": Vector3(x, 0, top - 35.0), "w": 1.0}]
	var sides := []
	for x in [-10.6, -5.9, 5.9, 10.6]:
		sides.append(lane.call(x))
	nav.append({"choose": [lane.call(-1.2), lane.call(1.2)] + sides, "weights": [2, 2, 1, 1, 1, 1]})
	tr.z -= 36.0
	tr.plate(4.0, 24, "gold")
	tr.gap()
	tr.save(8.0)
	tr.plate(9.0, 22, "pink")
	# over the river from pad to pad, a metre higher every time
	var ways := []
	for x in [-6.5, 0.0, 6.5]:
		var way := [{"p": Vector3(x, 0, tr.z + 2.0), "w": 0.8}, {"p": Vector3(x, 0, tr.z + 0.6), "w": 0.6, "jump": true, "jump_dist": 0.4}]
		for i in 3:
			var p := Vector3(x, 0.7 + i * 1.2, tr.z - 4.2 - i * 6.0)
			k.bounce_pad(p, Vector2(6.38, 5.0), 14.5, Vector2(0, -1.0), [Mats.MINT, Mats.EDGE, Mats.YELLOW][i])
			k.pillar(p, 0.8, p.y - 0.3, -20, Mats.PURPLE)
			way.append({"p": p + Vector3(0, 0, -0.3), "w": 0.4, "reach": 0.3})
		ways.append(way)
	nav.append({"choose": ways})
	tr.z -= 4.2 + 2 * 6.0 + 4.0
	tr.y = 4.0
	tr.save(8.0)
	tr.plate(9.0, 22, "mint", 0.0, "pad", 5.0)
	# a narrow way, and bars that reach over it from the left and from the right
	var long := 30.0
	for i in 3:
		var s := 1.0 if i % 2 else -1.0
		var p := Vector3(s * 6.1, 4, tr.z - 6.0 - i * 9.0)
		k.cyl_plat(p - Vector3(0, 0.6, 0), 1.6, 1.2, Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, 24)
		k.pillar(p, 0.8, 2.8, -22, Mats.ORANGE)
		k.sweeper(p, 8.6, 0.6, Callable(), s * (1.3 + i * 0.1), i * 0.9, 1, 0.38, [Mats.RED, Mats.PURPLE, Mats.HOT][i], 6.0)
	tr.go(-1.0, 1.0)
	tr.plate(long, 7.4, "pink", 0.0, "stripe")
	tr.go(1.0, 1.2)
	tr.save(7.0)
	tr.plate(8.0, 20, "blue")
	# a big disc turns one way, its bar the other
	tr.gap(1.8, 4.0)
	var d := Vector3(0, 4, tr.z - 9.0)
	tr.table(d, 9.0, 0.3, Mats.PURPLE)
	k.sweeper(d, 8.2, 0.6, Callable(), -1.2, 0.0, 1, 0.38, Mats.RED, 5.5)
	nav.append({"p": d, "w": 1.0, "lanes": [-4.0, 4.0]})
	nav.append({"p": d + Vector3(0, 0, -8.0), "w": 2.0, "jump": true, "jump_dist": 0.8})
	tr.z -= 18.0 + 1.8
	Stretch.mills(tr, "mint", -1.0)
	Stretch.slalom(tr, 5, 6.0, "gold")
	Stretch.turnstiles(tr, 2, "blue")
	tr.finish()
