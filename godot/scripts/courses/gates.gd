extends Course
## Race: five walls of doors (only some open), a bridge with side winds, then a climb against rolling balls.
## Crosswinds and Ball Alley are laid with Track.

const ROWS := [-20.0, -32.0, -44.0, -56.0, -68.0]
const REAL := [4, 3, 3, 2, 2]

var rows: Array = []

func arrange() -> void:
	mode = "race"
	finish_z = -178.0
	finish_min_y = 5.0
	time_limit = 180.0
	flyover = [Vector3(0, 20, -196), Vector3(14, 18, -150), Vector3(-14, 14, -100), Vector3(10, 12, -50), Vector3(0, 8, 16)]
	checkpoints = [
		{"test": func(p: Vector3) -> bool: return p.z < -70 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-72, -76]}},
		{"test": func(p: Vector3) -> bool: return p.z < -122 and p.y > -2, "spawn": {"x": [-7, 7], "y": 1.2, "z": [-123, -127]}},
	]
	_nav()

func build(k: Kit, _round) -> void:
	if layout == 1:
		return _crosswinds(k)
	if layout == 2:
		return _ball_alley(k)
	start_area(k, 24, 18, 0)
	k.plat(Vector3(0, -0.5, -43.5), Vector3(24, 1, 69), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE)
	var cols := [Mats.PURPLE, Mats.BLUE, Mats.MINT, Mats.EDGE, Mats.ORANGE]
	for i in ROWS.size():
		rows.append(k.door_row(ROWS[i], 0.0, 6, 3.8, REAL[i], cols[i]))
	for sx in [-1, 1]:
		k.wall(Vector3(sx * 11.8, 0.6, -39), Vector3(0.6, 1.2, 60), Mats.YELLOW)
		k.pillar(Vector3(sx * 8, 0, -40), 1.2, -1, -22, Mats.PURPLE)

	# windy bridge
	k.plat(Vector3(0, -0.5, -99.5), Vector3(8, 1, 43), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
	for i in 4:
		var side := 1.0 if i % 2 else -1.0
		var z := -84.0 - i * 9.5
		k.fan(Vector3(side * 8.5, 1.8, z), Vector3(-side, 0, 0), Vector3(0, 1.6, z), Vector3(7.5, 2.4, 3.2), 5.5, 2.2, 2.0, i * 1.3)
	k.pillar(Vector3(0, 0, -90), 1.4, -1, -22, Mats.BLUE)
	k.pillar(Vector3(0, 0, -110), 1.4, -1, -22, Mats.BLUE)

	# the climb
	k.plat(Vector3(0, -0.5, -126), Vector3(20, 1, 10), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE)
	var th := atan2(6.0, 40.0)
	k.plat(Vector3(0, 3 - 0.5 * cos(th), -151 - 0.5 * sin(th)), Vector3(20, 1, sqrt(1636.0)), Color("ffe9d6"), Color("ffcfa8"), Mats.EDGE, "stripe", Vector3(th, 0, 0))
	for sx in [-1, 1]:
		k.wall(Vector3(sx * 10.2, 3.4, -151), Vector3(0.6, 7.0, 40), Mats.YELLOW)
	k.pillar(Vector3(0, 0, -150), 1.6, 2, -22)
	var up := Vector3(0, 1.6, 0)
	var lanes := [-6.6, 0.0, 6.6]
	for i in lanes.size():
		k.roller(Vector3(lanes[i], 6.0, -171) + up, Vector3(lanes[i], 0.0, -131.5) + up, 1.6, 8.5 + (i % 2) * 1.2, i * 13.0, 1.1, Mats.RED if i % 2 else Mats.ORANGE)
	k.plat(Vector3(0, 0.03, -130.6), Vector3(19, 0.1, 1.6), Color("4b3a78"), Color("4b3a78"), Color("4b3a78"), "")
	# revolving doors up there, a way down between walls, and three more rows of doors
	var tr := Track.new(k, self, Vector3(0, 6, -171))
	Stretch.turnstiles(tr, 2, "mint")
	Stretch.slalom(tr, 4, 5.0, "pink")
	tr.save(7.0)
	_lay_doors(k, tr, [3, 2, 2], "blue")
	tr.finish()

func update(_t: float, dt: float, rnd) -> void:
	for r in rows:
		kit.update_doors(r, rnd.contestants, dt, rnd.watch)

## Bots cannot tell which doors are real. They follow open ones, and try another when theirs does not move.
func door_spot(i: int, t: float, b, y := 0.0) -> Vector3:
	var row: Dictionary = rows[i]
	var m: Dictionary = b.memo.get_or_add(i, {"door": -1, "next": 0.0, "bad": {}})
	if t >= m.next:
		m.next = t + randf_range(0.15, 0.55)
		var p: Vector3 = b.c.global_position
		var opened := []
		var closed := []
		for k in row.doors.size():
			if row.doors[k].open:
				opened.append(k)
			elif not m.bad.has(k):
				closed.append(k)
		var mine: int = m.door
		if mine >= 0 and row.doors[mine].tried and absf(p.z - row.z) < 1.8:
			m.bad[mine] = true
			mine = -1
		if (mine < 0 or not row.doors[mine].open) and not opened.is_empty() and randf() < 0.35 + 0.5 * b.p.skill:
			opened.sort_custom(func(x, y): return absf(row.doors[x].x - p.x) < absf(row.doors[y].x - p.x))
			mine = opened[0] if randf() < 0.75 else opened.pick_random()
		if mine < 0:
			mine = closed.pick_random() if not closed.is_empty() else randi() % row.doors.size()
			if randf() < 0.45 * b.p.skill:
				# spotted a rattling door
				var good := closed.filter(func(k): return row.doors[k].real)
				if not good.is_empty():
					mine = good.pick_random()
		m.door = mine
	return Vector3(row.doors[m.door].x, y, row.z - 1.3)

func _nav() -> void:
	nav = [{"p": Vector3(0, 0, -9), "w": 9}]
	for i in ROWS.size():
		nav.append({"pf": func(t: float, b) -> Vector3: return door_spot(i, t, b), "wait": func(_b, _t): return false})
	nav.append_array([
		{"p": Vector3(0, 0, -76), "w": 1.6},
		{"p": Vector3(0, 0, -98), "w": 1.0},
		{"p": Vector3(0, 0, -119), "w": 1.0},
		{"p": Vector3(0, 0, -127), "w": 6, "lanes": [-3.3, 3.3]},
		{"p": Vector3(0, 3, -150), "w": 6, "lanes": [-3.3, 3.3], "dodge": true},
		{"p": Vector3(0, 6, -170.4), "w": 6, "lanes": [-3.3, 3.3], "dodge": true},
		{"p": Vector3(0, 6, -181), "w": 6, "final": true},
		{"p": Vector3(0, 6, -186), "w": 7},
	])

# ---------------------------------------------------------------- the other two layouts

## Walls of doors on one floor, real of them open in each.
func _lay_doors(k: Kit, tr: Track, real: Array, tint: String) -> void:
	var cols := [Mats.PURPLE, Mats.BLUE, Mats.MINT, Mats.EDGE, Mats.ORANGE]
	var long := real.size() * 11.0 + 6.0
	for i in real.size():
		var n := rows.size()
		rows.append(k.door_row(tr.z - 8.0 - i * 11.0, tr.y, 6, 3.8, real[i], cols[n % 5]))
		var y := tr.y
		nav.append({"pf": func(t: float, b) -> Vector3: return door_spot(n, t, b, y), "wait": func(_b, _t): return false})
	tr.plate(long, 24, tint)
	tr.rails(long, 23.0)

## A slope with balls rolling down its lanes: against the racers on the way up, from behind on the way down.
func _lay_balls(k: Kit, tr: Track, long: float, up: float, speed: float, lanes := [-6.6, 0.0, 6.6]) -> void:
	var top := Vector3(0, tr.y + maxf(up, 0.0) + 1.6, tr.z - (long if up > 0.0 else 0.0))
	var low := Vector3(0, tr.y + minf(up, 0.0) + 1.6, tr.z - (0.0 if up > 0.0 else long))
	var from := tr.y
	var mid := tr.slope(long, 20, up, "gold" if up > 0.0 else "pink")
	for sx in [-1, 1]:
		k.wall(Vector3(sx * 10.2, from + up / 2.0 + 0.4, mid), Vector3(0.6, 7.0, long), Mats.YELLOW)
	for i in lanes.size():
		var off := Vector3(lanes[i], 0, 0)
		k.roller(top + off, low + off + (low - top).normalized() * -1.5, 1.6, speed + (i % 2) * 1.1, i * 13.0, 1.1, Mats.RED if i % 2 else Mats.ORANGE)
	var between := range(lanes.size() - 1).map(func(i: int) -> float: return (lanes[i] + lanes[i + 1]) / 2.0)
	for f in [0.66, 0.33, 0.0]:
		nav.append({"p": Vector3(0, lerpf(from, tr.y, 1.0 - f), tr.z + long * f), "w": 6.0, "lanes": between, "dodge": true})

## Two ways with a fan between them that blows both off, doors, a short climb, and two more walls of doors up there.
func _crosswinds(k: Kit) -> void:
	var tr := Track.new(k, self)
	var ways := []
	for s in [-1.0, 1.0]:
		k.plat(Vector3(s * 6.4, -0.5, tr.z - 20.0), Vector3(6.4, 1, 40), Color("d8ecff"), Color("bcdcff"), Mats.BLUE)
		for d in [9.0, 31.0]:
			k.pillar(Vector3(s * 6.4, 0, tr.z - d), 1.2, -1, -22, Mats.BLUE)
		for i in 3:
			k.fan(Vector3(s * 1.1, 1.8, tr.z - 8.0 - i * 12.0), Vector3(s, 0, 0), Vector3(s * 6.4, 1.6, tr.z - 8.0 - i * 12.0), Vector3(4.6, 2.4, 3.2), 5.5, 2.1, 1.9, i * 1.3 + (1.9 if s > 0 else 0.0))
		ways.append([{"p": Vector3(s * 6.0, 0, tr.z + 1.0), "w": 0.9}, {"p": Vector3(s * 5.4, 0, tr.z - 20.0), "w": 0.8}, {"p": Vector3(s * 5.6, 0, tr.z - 39.0), "w": 0.8}])
	nav.append({"choose": ways})
	tr.z -= 40.0
	tr.save(7.0)
	_lay_doors(k, tr, [4, 3, 2], "lilac")
	tr.save(7.0)
	tr.plate(9.0, 20, "mint")
	tr.rails(9.0, 20.0)
	_lay_balls(k, tr, 30.0, 4.4, 8.0, [-6.6, 0.0, 6.6])
	tr.save(7.0)
	_lay_doors(k, tr, [3, 2], "blue")
	Stretch.belts(tr, 4)
	Stretch.slalom(tr, 4, 5.0, "blue")
	Stretch.turnstiles(tr, 2, "gold")
	tr.finish()

## Up between the balls first, doors on the high floor, a windy way that swings from side to side, and down with the balls.
func _ball_alley(k: Kit) -> void:
	var tr := Track.new(k, self)
	tr.plate(6.0, 20, "mint")
	tr.rails(6.0, 20.0)
	_lay_balls(k, tr, 34.0, 5.0, 8.4)
	tr.save(7.0)
	_lay_doors(k, tr, [3, 3, 2], "lilac")
	tr.save(7.0)
	tr.plate(5.0, 22, "gold")
	for i in 3:
		var s := -1.0 if i % 2 else 1.0
		var x := s * 3.6
		tr.go(-1.0, 0.8, x)
		var mid := tr.plate(15.0, 7.0, ["blue", "pink", "blue"][i], x)
		k.fan(Vector3(x + s * 7.6, tr.y + 1.8, mid), Vector3(-s, 0, 0), Vector3(x, tr.y + 1.6, mid), Vector3(6.4, 2.4, 3.4), 5.5, 2.1, 1.9, i * 1.4)
		tr.go(1.2, 0.8, x)
	tr.save(7.0)
	tr.plate(5.0, 20, "mint")
	_lay_balls(k, tr, 30.0, -4.0, 9.6)
	Stretch.turnstiles(tr, 2, "blue")
	Stretch.traffic(tr, 5, "mint")
	tr.save(7.0)
	_lay_doors(k, tr, [2, 2], "pink")
	tr.finish()
