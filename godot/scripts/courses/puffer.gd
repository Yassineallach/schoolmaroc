extends Course
## Race: hop across the backs of puffer fish. They let their air out under your feet and dive when they are flat.

const FLAT := 2.7             # a fish this far down is out of air
const REST := 1.7

## Rows of fish: z, height, the x places, and how far the row swims from side to side.
var shoals := [
	[-12.9, 0.0, [-9.0, -3.0, 3.0, 9.0], 0.0], [-18.6, 0.0, [-6.5, -0.5, 5.5, 11.0], 0.0], [-24.3, 0.0, [-9.0, -3.0, 3.0, 9.0], 0.0],
	[-30.0, 0.0, [-6.5, -0.5, 5.5, 11.0], 0.0], [-35.7, 0.0, [-9.0, -3.0, 3.0, 9.0], 0.0],
	[-52.4, 0.0, [-8.0, 0.0, 8.0], 2.6], [-58.4, 0.0, [-8.0, 0.0, 8.0], 2.6], [-64.4, 0.0, [-8.0, 0.0, 8.0], 2.6], [-70.4, 0.0, [-8.0, 0.0, 8.0], 2.6],
	[-96.4, 4.0, [-9.0, -3.0, 3.0, 9.0], 0.0], [-102.0, 4.4, [-7.5, 0.0, 7.5], 2.4], [-107.6, 4.8, [-9.0, -3.0, 3.0, 9.0], 0.0], [-113.2, 5.2, [-7.5, 0.0, 7.5], 2.4],
	[-118.8, 5.6, [-9.0, -3.0, 3.0, 9.0], 0.0], [-124.4, 6.0, [-7.5, 0.0, 7.5], 2.4], [-130.0, 6.4, [-6.0, 0.0, 6.0], 0.0]]

var fish: Array = []          # per row: [{ "x", "z", "y", "swim", "row", "sink", "state", "t", "riders", "node", "body" }]
var clock := 0.0

func arrange() -> void:
	mode = "race"
	kill_y = -7.0
	sea_y = -10.0
	finish_z = -142.0
	finish_min_y = 5.0
	time_limit = 180.0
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
	if layout > 0:
		shoals = []
		if layout == 1:
			return _stair_school(k)
		return _two_channels(k)
	start_area(k, 24, 18, 0)
	k.plat(Vector3(0, -0.5, -44), Vector3(20, 1, 9.4), Color("d8ffef"), Color("b5f5dc"), Mats.MINT)
	k.pillar(Vector3(0, 0, -44), 1.4, -1, -22, Mats.MINT)
	k.plat(Vector3(0, -0.5, -78.3), Vector3(20, 1, 9.6), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE)
	k.pillar(Vector3(0, 0, -78.3), 1.4, -1, -22, Mats.ORANGE)
	for x in [-7.5, 0.0, 7.5]:
		k.bounce_pad(Vector3(x, 0.0, -81.0), Vector2(5.6, 3.2), 18.0, Vector2(0, -2.5))
	k.plat(Vector3(0, 3.1, -89.1), Vector3(22, 1, 9.0), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	k.pillar(Vector3(-6, 0, -89.8), 1.0, 2.6, -22, Mats.PURPLE)
	k.pillar(Vector3(6, 0, -89.8), 1.0, 2.6, -22, Mats.PURPLE)
	for r in shoals.size():
		_row_of_fish(k, r)
	k.arch(Vector3(0, 0, -47.8), 17, Mats.MINT)
	# the dock behind them, and out to sea again
	var tr := Track.new(k, self, Vector3(0, 7, -133.2))
	Stretch.belts(tr, 4)
	_lay_fish(k, tr, [[[-9.0, -3.0, 3.0, 9.0], 0.0, -0.4], [[-7.5, 0.0, 7.5], 2.4, -0.6], [[-9.0, -3.0, 3.0, 9.0], 0.0, -0.6], [[-7.5, 0.0, 7.5], 2.4, -0.6], [[-9.0, -3.0, 3.0, 9.0], 0.0, -0.6], [[-7.5, 0.0, 7.5], 2.8, -0.6]])
	Stretch.wave(tr, 7)
	_lay_fish(k, tr, [[[-8.0, 0.0, 8.0], 2.6, 0.0], [[-9.0, -3.0, 3.0, 9.0], 0.0, 0.3], [[-8.0, 0.0, 8.0], 2.6, 0.3], [[-9.0, -3.0, 3.0, 9.0], 0.0, 0.3]])
	Stretch.lifts(tr)
	tr.finish()

func _row_of_fish(k: Kit, r: int) -> void:
	var skins := [Mats.YELLOW, Mats.EDGE, Mats.BLUE, Mats.MINT]
	var row := []
	var xs: Array = shoals[r][2]
	for i in xs.size():
		var f := {"x": xs[i], "z": shoals[r][0], "y": shoals[r][1], "swim": shoals[r][3], "row": r, "sink": 0.0, "state": "up", "t": 0.0, "riders": 0}
		var g := Node3D.new()
		f.node = k.toy("step_fish", Vector3.ZERO, skins[(r + i) % 4], g)
		var top := CylinderShape3D.new()
		top.radius = 2.25
		top.height = 0.9
		var m := k.mover(g, [{"shape": top, "xf": Transform3D(Basis(), Vector3(0, -0.45, 0))}],
			func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(fish_x(f, t), f.y - f.sink, f.z)))
		m.set_meta("fish", f)
		m.set_meta("no_climb", true)
		row.append(f)
	fish.append(row)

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
						f.sink += dt * (0.75 + 0.2 * minf(f.riders, 4.0))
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
	var z: float = shoals[r][0]
	var y: float = shoals[r][1]
	return {"pf": func(t: float, b) -> Vector3: return Vector3(fish_x(_pick(r, b, t), t + 0.2), y, z - 0.4), "reach": 1.3}

## Wait on dry land until there is a fish with air in it.
func _shore(r: int, z: float, y := 0.0) -> Dictionary:
	return {
		"pf": func(t: float, b) -> Vector3: return Vector3(clampf(fish_x(_pick(r, b, t), t + 0.3), -9.0, 9.0), y, z),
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
	var pad := func(x: float) -> Array: return [{"p": Vector3(x, 0, -79), "w": 0.8}, {"p": Vector3(x, 0, -81.4), "w": 0.4, "reach": 0.2}, {"p": Vector3(x, 3.6, -87.5), "w": 0.6}]
	nav.append({"choose": [pad.call(-7.5), pad.call(0.0), pad.call(7.5)]})
	nav.append_array([{"p": Vector3(0, 3.6, -89.5), "w": 6}, _shore(9, -93.0, 3.4)])
	for r in range(9, 16):
		nav.append(_fish_node(r))
	nav.append_array([{"p": Vector3(0, 7.0, -136.5), "w": 6}, {"p": Vector3(0, 7.0, -144), "w": 6, "final": true}, {"p": Vector3(0, 7.0, -148), "w": 7}])

# ---------------------------------------------------------------- the other two layouts

## Rows of fish from the edge on: the x places, how far the row swims, and how much higher it is than the one before.
func _lay_fish(k: Kit, tr: Track, plan: Array, step := 5.8) -> void:
	nav.append(_shore(shoals.size(), tr.z + 0.7, tr.y))
	for i in plan.size():
		tr.y += plan[i][2]
		shoals.append([tr.z - 3.9 - i * step, tr.y, plan[i][0], plan[i][1]])
		_row_of_fish(k, shoals.size() - 1)
		nav.append(_fish_node(shoals.size() - 1))
	tr.z -= 3.9 + (plan.size() - 1) * step + 3.35

## Up a stair of fish to a high island, on up, and down again on wide-swimming ones.
func _stair_school(k: Kit) -> void:
	var tr := Track.new(k, self)
	var four := [-9.0, -3.0, 3.0, 9.0]
	var three := [-7.0, 0.0, 7.0]
	_lay_fish(k, tr, [[four, 0.0, 0.1], [three, 0.0, 0.25], [four, 0.0, 0.25], [four, 0.0, 0.25]])
	tr.y += 0.1
	tr.save(7.0)
	tr.plate(9.0, 20, "mint", 0.0, "pad", 2.0)
	k.sweeper(Vector3(0, tr.y, tr.z + 4.5), 6.4, 0.6, Callable(), 1.2, 0.0, 1, 0.38, Mats.HOT, 5.0)
	tr.go(4.5, 2.0, 0.0, {"lanes": [-6.0, -3.0, 3.0, 6.0]})
	_lay_fish(k, tr, [[four, 0.0, 0.2], [three, 1.6, 0.3], [four, 0.0, 0.3]])
	tr.y += 0.1
	tr.save(7.0)
	tr.plate(9.0, 20, "gold", 0.0, "pad", 2.0)
	_lay_fish(k, tr, [[four, 0.0, -0.2], [three, 1.8, -0.5], [four, 0.0, -0.5], [three, 1.8, -0.5]])
	tr.y -= 0.2
	Stretch.lifts(tr, "pink")
	Stretch.discs(tr, 4)
	_lay_fish(k, tr, [[four, 0.0, 0.0], [three, 1.8, -0.4], [four, 0.0, -0.4], [three, 1.8, -0.4]])
	Stretch.traffic(tr, 5)
	_lay_fish(k, tr, [[four, 0.0, 0.1], [three, 1.6, 0.2], [four, 0.0, 0.2]])
	tr.finish()

## Two channels side by side: many quiet fish on the left, on the right fewer that swim about but save a row.
func _two_channels(k: Kit) -> void:
	var tr := Track.new(k, self)
	var both := [-10.0, -4.6, 4.6, 10.0]
	_lay_fish(k, tr, [[both, 0.0, 0.0], [both, 0.0, 0.0], [[-10.0, -4.6, 3.4, 9.4], 0.0, 0.0], [both, 0.0, 0.0], [[-9.4, -3.4, 4.6, 10.0], 0.0, 0.0]])
	tr.save(7.0)
	# in the middle of the water a floor with belts that pull to the sides
	tr.plate(3.0, 20, "mint")
	for s in [-1.0, 1.0]:
		k.conveyor(Vector3(s * 5.0, tr.y - 0.5, tr.z - 5.0), Vector3(10, 1, 10), Vector2(s, 0), 1.8, Mats.PURPLE if s < 0 else Mats.BLUE)
	k.pillar(Vector3(0, 0, tr.z - 5.0), 1.6, -1.0, -22, Mats.PURPLE)
	k.sweeper(Vector3(0, tr.y, tr.z - 5.0), 8.8, 0.6, Callable(), -1.35, 0.0, 1, 0.38, Mats.RED, 7.0)
	nav.append({"p": Vector3(0, 0, tr.z - 5.0), "w": 1.0, "lanes": [-4.5, 4.5]})
	tr.z -= 10.0
	tr.plate(3.0, 20, "mint")
	_lay_fish(k, tr, [[[-8.0, 0.0, 8.0], 1.8, 0.0], [[-7.0, 0.0, 7.0], 2.2, 0.0], [[-9.0, -3.0, 3.0, 9.0], 0.0, 0.0], [[-7.0, 0.0, 7.0], 2.0, 0.0]])
	tr.save(7.0)
	tr.plate(6.0, 20, "gold")
	tr.pads([-6.5, 0.0, 6.5], 20, "gold")
	tr.save(7.0)
	tr.plate(8.0, 22, "lilac", 0.0, "pad", 5.0)
	_lay_fish(k, tr, [[both, 0.0, 0.2], [[-7.0, 0.0, 7.0], 1.8, 0.4], [both, 0.0, 0.4], [[-7.0, 0.0, 7.0], 1.8, 0.4], [both, 0.0, 0.4]])
	tr.y += 0.3
	Stretch.wave(tr, 8, [Mats.EDGE, Mats.ORANGE, Mats.PURPLE])
	_lay_fish(k, tr, [[[-8.0, 0.0, 8.0], 2.4, 0.0], [both, 0.0, 0.0], [[-7.0, 0.0, 7.0], 2.6, 0.0], [both, 0.0, 0.0], [[-7.0, 0.0, 7.0], 2.6, 0.0]])
	Stretch.belts(tr, 4, [Mats.PURPLE, Mats.BLUE, Mats.ORANGE], 3.0)
	_lay_fish(k, tr, [[both, 0.0, 0.0], [[-7.0, 0.0, 7.0], 1.8, 0.4], [both, 0.0, 0.4]])
	tr.y += 0.3
	tr.finish()
