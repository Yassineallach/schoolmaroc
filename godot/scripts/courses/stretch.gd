class_name Stretch
extends RefCounted
## Big stretches of a race, 25 to 45 metres long, that every race can be made longer with. Each one lays its floor
## through a Track, brings its own way back after a fall and tells the computer players how to get through.

const LIFT_BEAT := 6.4
const LIFT := 5.0

## A wide floor full of turning bars: two, one in the middle, two again.
static func mills(tr: Track, tint := "blue", spin := 1.0, tones := [Mats.RED, Mats.ORANGE]) -> void:
	var top := tr.z
	tr.save(9.0)
	tr.plate(38.0, 26, tint)
	var spots := [[-6.6, 9.0], [6.6, 9.0], [0.0, 19.5], [-6.6, 30.0], [6.6, 30.0]]
	for i in spots.size():
		tr.k.sweeper(Vector3(spots[i][0], tr.y, top - spots[i][1]), 5.6, 0.6, Callable(), spin * (1.0 if i % 2 else -1.0) * (1.55 + i * 0.07), i * 1.1, 2 if i == 2 else 1, 0.38, tones[i % 2], 8.0)
	var lanes := [-9.6, -2.8, 2.8, 9.6]
	for back in [34.0, 22.0, 13.5, 2.5]:
		tr.go(back, 2.0, 0.0, {"lanes": lanes})

## Heavy balls cross the way from the left and from the right, one lane after the other.
static func traffic(tr: Track, lanes := 5, tint := "gold", fast := 1.0) -> void:
	var w := 18.0
	var top := tr.z
	tr.save(6.5)
	tr.plate(lanes * 6.2 + 5.0, w, tint)
	for i in lanes:
		var z := top - 5.6 - i * 6.2
		var s := 1.0 if i % 2 else -1.0
		var many := 1 if i % 3 == 2 else 2
		var speed := fast * (9.4 if many == 1 else 6.2 + 0.4 * (i % 2))
		var r := 1.75 if many == 1 else 1.4
		var long := w + 3.6
		for n in many:
			tr.k.roller(Vector3(-s * long / 2.0, tr.y + r, z), Vector3(s * long / 2.0, tr.y + r, z), r, speed, i * 4.7 + n * (long + speed * 0.6) / 2.0, 0.0, Mats.HOT if many == 1 else [Mats.ORANGE, Mats.PURPLE][i % 2], 10.0)
		for side in [-1.0, 1.0]:
			tr.k.plat(Vector3(0, tr.y + 0.02, z + side * 1.9), Vector3(w - 0.6, 0.08, 0.28), Mats.NAVY, Mats.NAVY, Mats.NAVY, "")
		tr.c.nav.append({"p": Vector3(0, tr.y, z + 3.1), "w": 5.5, "reach": 0.8})
	tr.go(2.4, 5.0)

static func lift_y(t: float, phase: float) -> float:
	var u := fposmod(t / LIFT_BEAT + phase, 1.0)
	# down for a while, up, up there for a while, and down again
	if u < 0.30:
		return 0.0
	if u < 0.50:
		return LIFT * smoothstep(0.30, 0.50, u)
	return LIFT * (1.0 - smoothstep(0.80, 1.0, u))

## Three lifts side by side carry everybody up to the next floor.
static func lifts(tr: Track, tint := "mint", tones := [Mats.BLUE, Mats.ORANGE, Mats.EDGE]) -> void:
	tr.save(7.0)
	tr.plate(6.0, 24, tint)
	var y := tr.y
	var edge := tr.z
	var xs := [-7.6, 0.0, 7.6]
	var phase := [0.0, 0.36, 0.70]
	for i in 3:
		var g := Node3D.new()
		tr.k._mesh(Mats.rbox(Vector3(6.6, 0.8, 6.6), 0.2), Mats.relief("deck", tones[i], 0.45), Transform3D.IDENTITY, g)
		var mast := CylinderMesh.new()
		mast.top_radius = 0.7
		mast.bottom_radius = 0.7
		mast.height = 22.0
		tr.k._mesh(mast, Mats.mat(Mats.STEEL, 0.35, 0.2), Transform3D(Basis(), Vector3(0, -11.4, 0)), g)
		var base := Vector3(xs[i], y - 0.4, edge - 3.5)
		tr.k.mover(g, [{"shape": tr.k._box(Vector3(6.6, 0.8, 6.6))}], func(t: float) -> Transform3D: return Transform3D(Basis(), base + Vector3(0, lift_y(t, phase[i]), 0)))
	var key := "lift%d" % int(-edge)
	# the lift that is down now, or the next one to come down
	var best := func(t: float, b) -> int:
		var m: Dictionary = b.memo.get_or_add(key, {"n": -1, "next": 0.0})
		if t >= m.next:
			m.next = t + randf_range(0.4, 0.9)
			var cost := INF
			for i in 3:
				var u := fposmod(t / LIFT_BEAT + phase[i], 1.0)
				var c := (0.0 if u < 0.2 else (1.0 - u) * LIFT_BEAT) + absf(xs[i] - b.c.global_position.x) * 0.22
				if c < cost:
					cost = c
					m.n = i
		return m.n
	var on := func(b) -> int:
		var n := 0
		for i in 3:
			if absf(xs[i] - b.c.global_position.x) < absf(xs[n] - b.c.global_position.x):
				n = i
		return n
	tr.c.nav.append({"pf": func(t: float, b) -> Vector3: return Vector3(xs[best.call(t, b)], y, edge + 1.1), "reach": 0.5, "wait_dist": 1.2,
		"wait": func(b, t: float) -> bool: return fposmod(t / LIFT_BEAT + phase[best.call(t, b)], 1.0) > 0.24})
	tr.c.nav.append({"pf": func(_t: float, b) -> Vector3: return Vector3(xs[on.call(b)], y, edge - 3.2), "reach": 0.7})
	tr.c.nav.append({"pf": func(_t: float, b) -> Vector3: return Vector3(clampf(b.c.global_position.x, xs[on.call(b)] - 2.4, xs[on.call(b)] + 2.4), y + LIFT, edge - 7.6), "wait_dist": 5.0,
		"wait": func(b, t: float) -> bool: return lift_y(t, phase[on.call(b)]) < LIFT - 0.3})
	tr.z -= 7.1
	tr.y += LIFT
	tr.save(8.0)
	tr.plate(8.0, 24, tint, 0.0, "pad", 5.6)
	tr.go(2.0, 6.0)

## A deck of big blocks that rise and sink in waves.
static func wave(tr: Track, rows := 6, tones := [Mats.BLUE, Mats.PURPLE, Mats.MINT], high := 0.8) -> void:
	tr.save(7.0)
	tr.plate(5.0, 22, "lilac")
	var y := tr.y
	var up := func(t: float, r: int, col: int) -> float: return high * sin(t * 1.7 - r * 0.85 + col * 1.4)
	for r in rows:
		var z := tr.z - 2.3 - r * 4.6
		tr.c.nav.append({"p": Vector3(0, y, z + 2.9), "w": 7.0, "lanes": [-7.2, 0.0, 7.2], "jump": true, "jump_dist": 0.5})
		for col in 3:
			var g := Node3D.new()
			var tone: Color = tones[(r + col) % tones.size()]
			tr.k._mesh(Mats.rbox(Vector3(7.1, 5.0, 4.5), 0.12), Mats.relief("studs", tone, 0.45), Transform3D.IDENTITY, g)
			var x := (col - 1) * 7.2
			tr.k.mover(g, [{"shape": tr.k._box(Vector3(7.1, 5.0, 4.5))}], func(t: float) -> Transform3D: return Transform3D(Basis(), Vector3(x, y - 2.5 + up.call(t, r, col), z)))
	tr.z -= rows * 4.6
	tr.c.nav.append({"p": Vector3(0, y, tr.z + 0.6), "w": 7.0, "lanes": [-7.2, 0.0, 7.2], "jump": true, "jump_dist": 0.5})
	tr.save(7.0)
	tr.plate(5.0, 22, "lilac")

## A long slope under wrecking balls that swing over its whole width.
static func balls(tr: Track, n := 4, up := 4.0, tint := "pink", tones := [Mats.HOT, Mats.ORANGE]) -> void:
	tr.save(7.0)
	tr.plate(4.0, 20, tint)
	var long := n * 8.4 + 2.0
	var from := tr.y
	var top := tr.z
	tr.slope(long, 20, up, tint)
	for i in n:
		var d := 5.2 + i * 8.4
		tr.k.pendulum(Vector3(0, from + up * d / long + 15.2, top - d), 13.0, 1.9, 0.78, 1.5 + (i % 2) * 0.12, i * 1.7, "z", tones[i % 2], 13.0)
	for f in [0.66, 0.33, 0.0]:
		tr.c.nav.append({"p": Vector3(0, lerpf(from, tr.y, 1.0 - f), tr.z + long * f), "w": 6.0, "lanes": [-6.0, 0.0, 6.0]})
	tr.save(7.0)
	tr.plate(5.0, 20, tint)

## Down a slope, left and right around padded walls, with a bar turning in every bend.
static func slalom(tr: Track, n := 4, down := 5.0, tint := "blue") -> void:
	tr.save(7.0)
	tr.plate(3.0, 22, tint)
	var long := n * 9.0 + 3.0
	var from := tr.y
	var top := tr.z
	var th := atan2(-down, long)
	tr.slope(long, 22, -down, tint)
	for s in [-1.0, 1.0]:
		tr.k.plat(Vector3(s * 11.3, from - down / 2.0 + 0.2, top - long / 2.0), Vector3(0.6, 1.4, sqrt(long * long + down * down)), Mats.YELLOW, Mats.YELLOW, Mats.NAVY, "", Vector3(th, 0, 0))
	for i in n:
		var s := 1.0 if i % 2 else -1.0
		var d := 6.0 + i * 9.0
		var y := from - down * d / long
		tr.k.wall(Vector3(s * 3.8, y + 0.7, top - d), Vector3(14.4, 2.6, 1.0), [Mats.PURPLE, Mats.HOT][i % 2])
		tr.k.sweeper(Vector3(-s * 7.4, y - 0.2, top - d - 3.6), 3.6, 0.72, Callable(), s * 1.7, i * 0.8, 1, 0.34, Mats.ORANGE, 7.0)
		tr.c.nav.append({"p": Vector3(-s * 6.0, y, top - d + 0.6), "w": 0.8, "lanes": [-s * 9.2, -s * 5.4]})
		tr.c.nav.append({"p": Vector3(-s * 5.6, y - 0.6, top - d - 2.0), "w": 0.8})
	tr.c.nav.append({"p": Vector3(0, tr.y, tr.z - 1.0), "w": 5.0})
	tr.save(7.0)
	tr.plate(4.0, 22, tint)

## Walls with three revolving doors in each. They turn all the time: on one side they take you along, on the other they push you out.
static func turnstiles(tr: Track, rows := 2, tint := "lilac", tones := [Mats.EDGE, Mats.BLUE, Mats.ORANGE]) -> void:
	tr.save(8.0)
	var top := tr.z
	tr.plate(rows * 13.0 + 3.0, 25, tint)
	for r in rows:
		var z := top - 8.0 - r * 13.0
		var xs := [-8.0, 0.0, 8.0]
		for i in 4:
			var at := Vector3(-12.0 + i * 8.0, tr.y, z)
			var body := CylinderMesh.new()
			body.top_radius = 0.8
			body.bottom_radius = 0.8
			body.height = 3.6
			tr.k._mesh(body, Mats.mat(Mats.NAVY, 0.4, 0.1), Transform3D(Basis(), at + Vector3(0, 1.8, 0)))
			for h in [0.5, 2.3]:
				var band := CylinderMesh.new()
				band.top_radius = 0.84
				band.bottom_radius = 0.84
				band.height = 0.26
				tr.k._mesh(band, Mats.mat(Mats.YELLOW, 0.4, 0.0, Mats.YELLOW, 0.35), Transform3D(Basis(), at + Vector3(0, h, 0)))
			var jamb := CylinderShape3D.new()
			jamb.radius = 0.8
			jamb.height = 3.6
			tr.k._add_shape(tr.k.statics, jamb, Transform3D(Basis(), at + Vector3(0, 1.8, 0)))
		tr.k._strut(Vector3(-13.0, tr.y + 3.8, z), Vector3(13.0, tr.y + 3.8, z), 0.4)
		var beam := CylinderShape3D.new()
		beam.radius = 0.38
		beam.height = 26.0
		tr.k._add_shape(tr.k.statics, beam, Transform3D(Basis(Vector3.BACK, PI / 2.0), Vector3(0, tr.y + 3.8, z)))
		var ways := []
		for i in 3:
			var way := 1.0 if (i + r) % 2 else -1.0
			var speed := way * (1.25 + 0.12 * ((i + r) % 3))
			var g := Node3D.new()
			var cols := []
			var tone: Color = tones[(i + r) % tones.size()]
			for q in 4:
				var turn := Basis(Vector3.UP, q * PI / 2.0)
				var xf := Transform3D(turn, turn * Vector3(1.6, 1.25, 0))
				tr.k._mesh(Mats.rbox(Vector3(2.5, 1.9, 0.34), 0.16), Mats.relief("panel", tone if q % 2 else tone.darkened(0.1), 0.4, true), xf, g)
				cols.append({"shape": tr.k._box(Vector3(2.5, 1.9, 0.34)), "xf": xf})
			var post := CylinderMesh.new()
			post.top_radius = 0.42
			post.bottom_radius = 0.42
			post.height = 2.7
			tr.k._mesh(post, Mats.mat(Mats.NAVY, 0.4, 0.2), Transform3D(Basis(), Vector3(0, 1.35, 0)), g)
			var pole := CylinderShape3D.new()
			pole.radius = 0.42
			pole.height = 2.7
			cols.append({"shape": pole, "xf": Transform3D(Basis(), Vector3(0, 1.35, 0))})
			var at := Vector3(xs[i], tr.y, z)
			tr.k.mover(g, cols, func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, t * speed + i), at))
			# a turn to the left (seen from above) runs towards the finish on the right of the post
			var good := 1.0 if speed > 0.0 else -1.0
			ways.append([{"p": at + Vector3(good * 1.75, 0, 3.4), "w": 0.4}, {"p": at + Vector3(good * 1.5, 0, 0.0), "w": 0.2, "reach": 0.3}, {"p": at + Vector3(good * 0.9, 0, -3.0), "w": 0.8}])
		tr.c.nav.append({"choose": ways})
	tr.go(1.6, 6.0)

## A yard of belts, three abreast, that all run different ways.
static func belts(tr: Track, rows := 5, tones := [Mats.PURPLE, Mats.BLUE, Mats.ORANGE], fast := 3.8) -> void:
	tr.save(8.0)
	tr.plate(4.0, 24, "lilac")
	var ways := [Vector2(1, 0), Vector2(0, 1), Vector2(-1, 0), Vector2(0, -1)]
	var plan := [[1, 3, 1], [0, 1, 2], [3, 1, 3], [2, 3, 0], [1, 0, 1], [3, 1, 3]]
	for r in rows:
		var z := tr.z - 3.5
		for col in 3:
			var d: int = plan[r % plan.size()][col]
			tr.k.conveyor(Vector3((col - 1) * 8.0, tr.y - 0.5, z), Vector3(8, 1, 7), ways[d], fast, tones[d % tones.size()])
		if r % 2:
			tr.k.sweeper(Vector3(0, tr.y, z), 7.4, 0.6, Callable(), 1.5 if r % 4 == 1 else -1.6, r * 0.7, 1, 0.38, Mats.RED, 8.0)
		tr.z -= 7.0
		tr.c.nav.append({"p": Vector3(0, tr.y, z), "w": 1.4, "lanes": [-8.0, -3.4, 3.4, 8.0]})
	for x in [-8.0, 8.0]:
		tr.k.pillar(Vector3(x, 0, tr.z + rows * 3.5), 1.4, tr.y - 1.0, -22, Mats.PURPLE)
	tr.save(8.0)
	tr.plate(4.0, 24, "lilac")

## Round tables that turn, two and three abreast by turns, with water between them.
static func discs(tr: Track, rows := 4, tones := [Mats.BLUE, Mats.ORANGE, Mats.EDGE, Mats.MINT], up := 0.0) -> void:
	tr.save(7.0)
	tr.plate(5.0, 22, "mint")
	var xs := func(r: int) -> Array: return [-6.2, 6.2] if r % 2 == 0 else [-10.4, 0.0, 10.4]
	var y := tr.y
	var first := tr.z - 5.9
	var step := 9.4
	var pick := func(r: int, x: float) -> float: return xs.call(r).reduce(func(m, q): return q if absf(q - x) < absf(m - x) else m)
	tr.c.nav.append({"p": Vector3(0, y, tr.z + 0.6), "w": 1.6, "lanes": xs.call(0), "jump": true, "jump_dist": 0.4})
	for r in rows:
		var z := first - r * step
		var here := y + up * r
		for i in xs.call(r).size():
			tr.table(Vector3(xs.call(r)[i], here, z), 4.5, (1.0 if (i + r) % 2 else -1.0) * (0.75 + 0.1 * ((r + i) % 3)), tones[(r * 2 + i) % tones.size()])
		# from the middle of this one towards the nearest of the next row
		tr.c.nav.append({"pf": func(_t: float, b) -> Vector3: return Vector3(pick.call(r, b.c.global_position.x), here, z), "reach": 1.2})
		if r < rows - 1:
			tr.c.nav.append({"pf": func(_t: float, b) -> Vector3:
				var me: float = pick.call(r, b.c.global_position.x)
				var to: float = pick.call(r + 1, b.c.global_position.x + (0.5 if b.wander_ph > 5.0 else -0.5))
				var off := Vector2(to - me, -step).normalized() * 4.0
				return Vector3(me + off.x, here, z + off.y), "reach": 0.5, "jump": true, "jump_dist": 0.7})
		else:
			tr.c.nav.append({"pf": func(_t: float, b) -> Vector3: return Vector3(pick.call(r, b.c.global_position.x), here, z - 3.9), "reach": 0.5, "jump": true, "jump_dist": 0.7})
	tr.z = first - (rows - 1) * step - 5.9
	tr.y = y + up * (rows - 1)
	tr.save(8.0)
	tr.plate(6.0, 24, "mint")

## Hammers all over a wide floor. There is always a way around them, but never the same one.
static func hammers(tr: Track, rows := 3, tint := "gold", tones := [Mats.RED, Mats.ORANGE, Mats.HOT]) -> void:
	tr.save(8.0)
	var top := tr.z
	tr.plate(rows * 13.0 + 5.0, 23, tint)
	var n := 0
	for r in rows:
		for spot in [[-6.4, 8.0], [6.4, 8.0], [0.0, 14.5]]:
			tr.k.hammer(Vector3(spot[0], tr.y + 6.2, top - spot[1] - r * 13.0), 5.2, (1.0 if n % 2 else -1.0) * (1.8 + (n % 3) * 0.14), n * 1.1, "z", tones[n % 3], 11.0)
			n += 1
		for d in [4.4, 11.0]:
			tr.c.nav.append({"p": Vector3(0, tr.y, top - d - r * 13.0), "w": 1.0, "lanes": [-10.4, -2.0, 2.0, 10.4]})
		tr.c.nav.append({"p": Vector3(0, tr.y, top - 17.0 - r * 13.0), "w": 0.8, "lanes": [-7.6, -4.6, 4.6, 7.6]})
	tr.go(1.6, 6.0)
