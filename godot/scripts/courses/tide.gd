extends Course
## Race across the sea floor. The tide comes in every few seconds: at low water racers run along the bottom, at high
## water they wait on the rocks or go on over little rafts that come up. Whoever is caught gets washed back.

const HALF := 12.0
const ROCK_Y := 2.8
const LOW := -1.4
const HIGH := 2.0
const T_LOW := 7.4
const T_MOVE := 1.3
const T_HIGH := 4.2
## Rows of rocks: z, and the x of each rock (radius 4.2).
var rows := [[-42.0, [-6.5, 6.5]], [-76.0, [-7.0, 7.0]], [-110.0, [-6.0, 6.5]], [-144.0, [-7.0, 6.0]]]
const ROCK_R := 4.3
var end := -178.0
## Coral walls across the sea floor: z, and on which side they start. The other side is open.
var walls := []
var kelp := [[-4.0, -58.0, 3.4], [6.5, -62.0, 3.0], [-7.5, -126.0, 3.2], [2.5, -130.0, 3.4]]

var level := LOW
var clock := 0.0
var sea: MeshInstance3D
var rafts: Array = []
var passing := {}                 # [racer, raft] -> the racer is below it
var floats: Array[Mover] = []
var warned := false
var wet := {}

func arrange() -> void:
	if layout == 1:
		# a maze of coral walls between rows of three small steps
		rows = [[-40.0, [0.0]], [-70.0, [-7.2, 7.2]], [-100.0, [0.0]], [-130.0, [-7.2, 7.2]], [-160.0, [0.0]]]
		kelp = [[-7.0, -53.0, 3.0], [7.0, -86.0, 3.0], [-7.0, -114.0, 3.0], [7.0, -146.0, 3.0]]
		end = -186.0
		walls = [[-26.0, -1.0], [-55.5, 1.0], [-85.0, -1.0], [-115.5, 1.0], [-145.0, -1.0], [-171.0, 1.0]]
	elif layout == 2:
		# few rocks, long stretches: who sets off late gets wet
		rows = [[-50.0, [-6.5, 6.5]], [-92.0, [-7.0, 0.0, 7.0]], [-134.0, [-6.5, 6.5]]]
		kelp = [[0.0, -30.0, 3.4], [-6.5, -66.0, 3.2], [6.0, -72.0, 3.2], [0.0, -110.0, 3.6], [-6.0, -152.0, 3.0], [6.0, -156.0, 3.0]]
	mode = "race"
	kill_y = -9.0
	sea_y = -12.0
	finish_z = end - 9.0
	finish_min_y = 1.5
	time_limit = 150.0
	custom_ai = true
	flyover = [Vector3(0, 17, -196), Vector3(12, 16, -146), Vector3(-10, 14, -96), Vector3(8, 13, -46), Vector3(0, 12, 18)]
	for r in rows:
		var z: float = r[0]
		var x: float = r[1][0]
		checkpoints.append({"test": func(p: Vector3) -> bool: return p.z < z + 4.0 and p.y > 2.0, "spawn": {"x": [x - 2, x + 2], "y": ROCK_Y + 1.2, "z": [z + 1.5, z - 1.5]}})

func build(k: Kit, _round) -> void:
	start_area(k, 24, 18, 0, ROCK_Y)
	k.wall(Vector3(0, 0.9, 0), Vector3(23.7, 1.96, 17.7), Mats.ORANGE)          # closed underneath: nobody gets lost there
	var length := 9.0 - end
	var mid := (end - 9.0) / 2.0
	k.plat(Vector3(0, -0.6, mid), Vector3(HALF * 2, 1.2, length), Color("ffe9bd"), Color("ffdca0"), Mats.ORANGE, "waves")
	k.plat(Vector3(0, 1.1, -11.5), Vector3(23.6, 0.5, 6.6), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, "stripe", Vector3(-0.45, 0, 0))
	for s in [-1.0, 1.0]:
		_bank(k, s)
		k.pillar(Vector3(s * 8, 0, -60), 1.8, -1.2, -22, Mats.ORANGE)
		k.pillar(Vector3(s * 8, 0, -140), 1.8, -1.2, -22, Mats.ORANGE)
	for r in rows:
		for x in r[1]:
			_rock(k, Vector3(x, 0, r[0]))
	var from := -12.0
	for r in rows + [[end - 4.0, []]]:
		_rafts(k, from, r[0] + ROCK_R)
		from = r[0] - ROCK_R
	# the sea floor has its own dangers
	if layout == 1:
		_maze(k)
	elif layout == 2:
		_open_sea(k)
	else:
		_first_dangers(k)
	_kelp(k)
	# up to the finish
	k.plat(Vector3(0, 1.15, end + 4.2), Vector3(23.6, 0.5, 6.6), Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, "stripe", Vector3(0.45, 0, 0))
	finish_zone(k, end + 1.4, ROCK_Y, 26, 22, end - 9.0)
	k.wall(Vector3(0, 0.8, end - 9.6), Vector3(25.7, 1.76, 21.7), Mats.ORANGE)
	var box := BoxMesh.new()
	box.size = Vector3(HALF * 2 - 0.2, 0.1, length - 14.0)
	var m := Mats.toy()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.2, 0.72, 0.95, 0.62)
	m.roughness = 0.12
	m.metallic_specular = 0.8
	sea = k._mesh(box, m, Transform3D(Basis(), Vector3(0, LOW, mid)))
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _first_dangers(k: Kit) -> void:
	for x in [-6.0, 6.0]:
		k.sweeper(Vector3(x, 0, -26), 5.6, 0.55, Callable(), 1.3 * signf(x), 0.0, 2, 0.36, Mats.RED, 8.0, true, false, false)
	for i in 2:
		k.roller(Vector3(-HALF + 1.6, 1.3, -92.0 - i * 7.0) if i == 0 else Vector3(HALF - 1.6, 1.3, -99.0), Vector3(HALF - 1.6, 1.3, -92.0) if i == 0 else Vector3(-HALF + 1.6, 1.3, -99.0), 1.3, 7.5, i * 1.4, 0.0, Mats.PURPLE, 9.0)
	for x in [-7.0, 0.0, 7.0]:
		k.sweeper(Vector3(x, 0, -161), 3.3, 0.55, Callable(), 1.9 if x == 0.0 else -1.7, x, 1, 0.34, Mats.ORANGE, 8.0, true, false, false)

## Low coral walls with openings that change sides, and a bar in every second opening.
func _maze(k: Kit) -> void:
	for d in walls:
		# from one bank to well past the middle, not higher than a racer can jump
		k.wall(Vector3(d[1] * 4.0, 0.75, d[0]), Vector3(15.6, 1.5, 1.2), Mats.EDGE if d[1] > 0.0 else Mats.PURPLE)
	for i in 3:
		var s := 1.0 if i % 2 == 0 else -1.0
		k.sweeper(Vector3(s * 8.2, 0, [-29.8, -59.3, -88.8][i]), 3.3, 0.55, Callable(), 1.7 * s, i * 1.0, 1, 0.34, Mats.RED if i % 2 else Mats.ORANGE, 7.0, true, false, false)
	k.roller(Vector3(-HALF + 1.6, 1.3, -120.5), Vector3(HALF - 1.6, 1.3, -120.5), 1.3, 7.0, 0.0, 0.0, Mats.PURPLE, 8.0)
	k.roller(Vector3(HALF - 1.6, 1.3, -150.5), Vector3(-HALF + 1.6, 1.3, -150.5), 1.3, 7.0, 1.6, 0.0, Mats.RED, 8.0)

## Balls that roll across, two big mills, and a belt of current that helps along.
func _open_sea(k: Kit) -> void:
	for i in 3:
		var s := 1.0 if i % 2 else -1.0
		var z: float = [-36.0, -76.0, -82.5][i]
		k.roller(Vector3(s * (HALF - 1.6), 1.3, z), Vector3(-s * (HALF - 1.6), 1.3, z), 1.3, 7.0, i * 1.4, 0.0, [Mats.PURPLE, Mats.RED, Mats.ORANGE][i], 8.0)
	for s in [-1.0, 1.0]:
		k.sweeper(Vector3(s * 6.0, 0, -61.5), 5.6, 0.55, Callable(), 1.35 * s, 0.0, 1, 0.36, Mats.RED, 7.5, true, false, false)
		k.sweeper(Vector3(s * 6.0, 0, -120.5), 5.6, 0.55, Callable(), -1.5 * s, 0.8, 2, 0.36, Mats.HOT, 7.5, true, false, false)
	for x in [-7.0, 0.0, 7.0]:
		k.sweeper(Vector3(x, 0, -165.0), 3.3, 0.55, Callable(), 1.8 if x == 0.0 else -1.6, x, 1, 0.34, Mats.ORANGE, 7.5, true, false, false)

func _bank(k: Kit, s: float) -> void:
	var parts := []
	var places := [[], [], []]
	for i in 34:
		var z := -10.5 - i * 5.0
		var big := 1.0 + 0.25 * sin(i * 2.3)
		var xf := Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI) * Basis.from_scale(Vector3(1, big, 1)), Vector3(s * (HALF + 1.2), 0.6, z))
		parts.append([World.pick("props", ["reef_a", "reef_b", "reef_c"][i % 3]), xf])
		# the corals look to the middle of the channel
		places[i % 3].append(xf)
	for kind in 3:
		World.copies("props", ["reef_a", "reef_b", "reef_c"][kind], places[kind], [Color("ff9f80"), Color("ffb48f"), Color("ff8fa8"), Color("e59aff")], k.root)
		k.soft(World.copies("props", ["coral_a", "coral_b", "coral_c"][kind], places[kind], [Color.WHITE], k.root))
	k.solid(parts)
	# above the rocks an unseen fence keeps the race in the channel
	k.fence(Vector3(s * (HALF + 1.2), 7.0, -92.0), Vector3(1.0, 14.0, 190.0))

func _rock(k: Kit, p: Vector3) -> void:
	k.cyl_plat(p + Vector3(0, ROCK_Y / 2.0, 0), ROCK_R, ROCK_Y, Color("d8ffef"), Color("b5f5dc"), Color("ff9f80"), 36)
	for s in [-1.0, 1.0]:
		# steps on both sides, so nobody who gets washed back is stuck behind it
		k.plat(p + Vector3(0, 0.7, s * (ROCK_R + 0.9)), Vector3(5.4, 1.4, 3.0), Color("fff0c4"), Color("ffe08a"), Mats.EDGE, "pad", Vector3.ZERO, 0.3)

func _rafts(k: Kit, a: float, b: float) -> void:
	for x in [-6.4, 6.4]:
		var n := int((a - b - 1.0) / 5.4)
		var gap := (a - b) / (n + 0.0)
		for i in n:
			var at := Vector3(x + sin(i * 1.7 + x) * 1.2, 0, a - gap * (i + 0.5))
			if walls.any(func(d): return absf(d[0] - at.z) < 2.9 and at.x * d[1] > -6.0):
				continue
			var g := Node3D.new()
			var parts := []
			for j in 5:
				parts.append([Mats.rbox(Vector3(0.66, 0.42, 3.4), 0.2), Transform3D(Basis(), Vector3((j - 2) * 0.68, -0.21, 0)), Mats.YELLOW if j % 2 else Color("fffaf0")])
			k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
			floats.append(k.mover(g, [{"shape": k._box(Vector3(3.4, 0.42, 3.4)), "xf": Transform3D(Basis(), Vector3(0, -0.21, 0))}], func(t: float) -> Transform3D:
				return Transform3D(Basis(Vector3.BACK, sin(t * 1.6 + i) * 0.04), at + Vector3(0, maxf(-0.25, level + 0.42 + 0.06 * sin(t * 2.2 + i * 2.0)), 0))))
			rafts.append(at)

func _kelp(k: Kit) -> void:
	var places := []
	for d in kelp:
		for i in 22:
			var a := i * 2.4
			var r: float = d[2] * sqrt(i / 22.0)
			places.append(Transform3D(Basis(Vector3.UP, i * 1.9) * Basis.from_scale(Vector3.ONE * (0.75 + 0.3 * sin(i * 3.1))), Vector3(d[0] + cos(a) * r, 0, d[1] + sin(a) * r)))
	k.soft(World.copies("props", "kelp", places, [Color.WHITE], k.root))

func spawns(n: int) -> Array:
	return Course.spawn_grid(n, 6.0, 19.0, 2.6, ROCK_Y + 1.2)

## Water level some seconds from now.
func level_in(ahead: float) -> float:
	var t := fmod(maxf(0.0, clock + ahead), T_LOW + T_HIGH + 2.0 * T_MOVE)
	if t < T_LOW:
		return LOW
	if t < T_LOW + T_MOVE:
		return lerpf(LOW, HIGH, smoothstep(0.0, 1.0, (t - T_LOW) / T_MOVE))
	if t < T_LOW + T_MOVE + T_HIGH:
		return HIGH
	return lerpf(HIGH, LOW, smoothstep(0.0, 1.0, (t - T_LOW - T_MOVE - T_HIGH) / T_MOVE))

## Seconds until the water comes in; 0 while it is in.
func dry_time() -> float:
	var t := fmod(clock, T_LOW + T_HIGH + 2.0 * T_MOVE)
	return maxf(0.0, T_LOW + 0.55 - t) if t < T_LOW + 0.55 else 0.0

func update(_t: float, dt: float, rnd) -> void:
	if rnd.phase == "play" or rnd.phase == "over":
		clock += dt
	level = level_in(0.0)
	sea.position.y = level
	sea.visible = level > -0.05
	var left := dry_time()
	if left > 0.0 and left < 2.2 and not warned:
		warned = true
		Sfx.play("toll", null, 0.8, 0.0, 1.3)
		Sfx.play("wave", null, 0.9)
	elif left <= 0.0 and warned:
		warned = false
		if rnd.watch and rnd.watch.status == "active" and rnd.watch.global_position.y - 0.85 < HIGH:
			rnd.announce.emit("HIGH TIDE!", Mats.BLUE)
	for c in rnd.contestants:
		if c.hidden_out:
			continue
		var p: Vector3 = c.global_position
		c.speed_mul = 1.0
		if p.y < 1.4 and level < 0.2:
			for d in kelp:
				if Vector2(p.x - d[0], p.z - d[1]).length() < d[2]:
					c.speed_mul = 0.62
		# rafts only carry from above: one that comes down never presses a swimmer into the sea floor
		for f in floats:
			var at := f.global_position
			if absf(p.z - at.z) > 6.0:
				continue
			var was: bool = passing.get([c, f], false)
			var feet := p.y - 0.85
			var aside := maxf(absf(p.x - at.x), absf(p.z - at.z))
			var under: bool = aside < 2.3 and (feet < at.y - 0.05 if was else feet < 0.35 and at.y > 0.3 and at.y - 0.42 < p.y + 0.95)
			# or it swam up into one
			if aside < 1.9 and feet < at.y - 0.35 and at.y - 0.42 < p.y + 0.8:
				under = true
			if c.state == "climb" and c.climb_body == f:
				under = false
			if under:
				# out to the side, whatever the racer wants
				if c.state == "climb":
					c.state = "normal"
				c.linear_velocity.x = 8.0 if p.x > at.x else -8.0
			if under != was:
				passing[[c, f]] = under
				if under:
					c.add_collision_exception_with(f)
				else:
					c.remove_collision_exception_with(f)
		var deep: float = level - (p.y - 0.85)
		if level > 0.1 and deep > 0.35 and absf(p.x) < HALF and p.z < -9.0 and p.z > end:
			if not wet.get(c, false):
				wet[c] = true
				Sfx.play("splash", p, 0.9 if c == rnd.watch else 0.4)
				Fx.splash(Vector3(p.x, level, p.z))
				if c.state == "dive":
					c.state = "normal"
				if c == rnd.watch:
					rnd.jolt("fall", 0.6)
			# carried back by the current; paddling helps a little
			var want := Vector3(c.input.x * 4.5, clampf((deep - 0.75) * 5.0, -3.0, 6.0), 6.2 + c.input.z * 3.2)
			c.linear_velocity = c.linear_velocity.lerp(want, minf(1.0, dt * 6.0))
		elif deep < 0.1:
			wet[c] = false
	if rnd.phase == "play" and rnd.watch:
		hud_text = "%s   ·   %s" % ["TIDE IN  %d" % ceili(left) if left > 0.0 else "HIGH TIDE", rnd.through_text()]

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var feet := p.y - 0.85
	# the next rocks ahead, and those behind
	var next := rows.size()
	for i in rows.size():
		if rows[i][0] < p.z - (2.0 if feet > 2.2 else -2.0):
			next = i
			break
	if b.memo.get("row", -1) != next:
		b.memo.row = next
		b.memo.err = b.gauss() * (1.1 - b.p.skill)
		if next < rows.size():
			var xs: Array = rows[next][1]
			b.memo.x = xs.pick_random() if randf() < 0.4 else xs.reduce(func(m, x): return x if absf(x - p.x) < absf(m - p.x) else m)
		else:
			b.memo.x = randf_range(-7.0, 7.0)
	var edge: float = (rows[next][0] + ROCK_R + 2.4) if next < rows.size() else end + 7.0
	var need: float = maxf(0.0, p.z - edge) / (8.2 * b.p.speed) + 0.9 + b.memo.err
	var on_rock: bool = feet > 2.2 and c.grounded and level < HIGH + 0.3 and _rock_under(p)
	var tx: float = b.memo.x
	var m := Vector2.ZERO
	if on_rock or (p.z > -9.0 and feet > 2.0):
		var go: bool = dry_time() > need or (dry_time() <= 0.0 and level_in(0.9) < 0.2)
		# over the rafts at high water, for those who dare
		if level > HIGH - 0.1 and level_in(1.6) > HIGH - 0.1 and b.p.skill > 0.5 and b.p.caution < 0.62:
			go = true
			tx = _lane(p, tx)
		if not go:
			return b.seek(tx, p.z, 0.3) if p.z < -9.0 else Vector2(0, -0.25 if p.z > -5.0 else 0.0)
	elif level > 0.6 and feet > level - 0.1:
		tx = _lane(p, tx)
	m = Vector2(clampf((tx - p.x) * 0.22, -0.8, 0.8), -1.0).normalized() * b.p.speed
	for d in walls:
		var before: float = p.z - d[0]
		if feet < 1.4 and before > -0.4 and before < 11.0 and p.x * d[1] > -5.2:
			# along the wall to its open end
			m = Vector2(-d[1], -0.9 if before > 3.0 else (0.0 if before > 1.6 else 0.35)).normalized() * b.p.speed
	if c.grounded and feet < ROCK_Y - 0.3 and next < rows.size() and think:
		# up the steps
		var front: float = rows[next][0] + ROCK_R + 2.4
		if absf(p.x - b.memo.x) < 3.4 and ((feet < 0.6 and p.z - front < 1.5 and p.z - front > -0.5) or (feet > 1.0 and feet < 2.0)):
			b.jump()
	if think:
		b.hop(m, t)
	return m

func _rock_under(p: Vector3) -> bool:
	for r in rows:
		for x in r[1]:
			if Vector2(p.x - x, p.z - r[0]).length() < ROCK_R + 0.3:
				return true
	return false

## The next raft in front.
func _lane(p: Vector3, other: float) -> float:
	var best := other
	var near := 9.0
	for q in rafts:
		var ahead: float = p.z - q.z
		if ahead > 0.6 and absf(q.x - p.x) < 5.0 and ahead + absf(q.x - p.x) < near:
			near = ahead + absf(q.x - p.x)
			best = q.x
	return best
