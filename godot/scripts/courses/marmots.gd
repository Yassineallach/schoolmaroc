extends Course
## Chase: marmots run from burrow to burrow under the snow. The bump shows where they are, the shaking heap where
## one comes up. Catch them while they look around, or stamp on the bump: then they pop out dizzy.

const HALF := 18.0
const REACH := 1.45
const PACK := 13
const ROCKS := [[-5.4, 4.4, 1.5], [6.2, -4.6, 1.7], [4.6, 7.4, 1.2], [-6.8, -6.0, 1.3]]

## Vector2 places of the burrows
var holes: Array = []
## { "state" (run, shake, up, dizzy, gone), "t", "p": Vector2, "from", "to" (hole), "gold", "rise" (0..1), "yaw", "node", "bump", "whistled" }
var pack: Array = []
var bodies: Array = []
var trail_t := 0.0
var now := 0.0

func _init() -> void:
	mode = "points"
	points_goal = 9
	points_name = "MARMOTS"
	kill_y = -7.0
	sea_y = -11.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 25, 38), Vector3(27, 13, 6), Vector3(4, 6, -24), Vector3(-23, 8, 0), Vector3(0, 11, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [9.0, 14.0]}
	for ring in [[5, 5.2, 0.3], [11, 12.6, 0.1]]:
		for i in ring[0]:
			var a: float = TAU * i / ring[0] + ring[2]
			holes.append(Vector2(cos(a), sin(a)) * (ring[1] + (0.9 if i % 2 else -0.6)))
	holes.append(Vector2.ZERO)

func build(k: Kit, _round) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("f2f8ff"), Color("dcebff"), Mats.BLUE)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.BLUE)
	var heaps := []
	var rims := []
	for h in holes:
		var at := Vector3(h.x, 0, h.y)
		# a ring of earth and snow around a dark hole, low enough to run over
		for i in 14:
			var a := TAU * i / 14.0
			heaps.append([Mats.ball(0.42, 10), Transform3D(Basis.from_scale(Vector3(1.1, 0.42, 1.1)), at + Vector3(cos(a) * 1.12, 0.0, sin(a) * 1.12)), Color("b98a63") if i % 2 else Color("cfa27a")])
			heaps.append([Mats.ball(0.3, 8), Transform3D(Basis.from_scale(Vector3(1.4, 0.4, 1.4)), at + Vector3(cos(a + 0.2) * 1.45, 0.0, sin(a + 0.2) * 1.45)), Color("ffffff")])
		rims.append([Mats.tube(0.95, 0.95, 0.02, 24), Transform3D(Basis(), at + Vector3(0, 0.02, 0)), Color("4a3040")])
	k.soft(k._mesh(Mats.toy_mesh(heaps + rims), Mats.paint()))
	for r in ROCKS:
		_boulder(k, Vector3(r[0], 0, r[1]), r[2])
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 24)
		_sign(k, Vector3(s * 15.4, 0, -15.4))
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 26, 9 + i % 2, sin(a) * 26), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	# flowers that look out of the snow
	var bloom := []
	for i in 46:
		var a := i * 2.4
		var q := Vector2(cos(a), sin(a)) * (3.0 + fposmod(i * 3.7, 14.0))
		if holes.any(func(h): return h.distance_to(q) < 2.0) or ROCKS.any(func(r): return Vector2(r[0], r[1]).distance_to(q) < r[2] + 0.8):
			continue
		for j in 5:
			var b := TAU * j / 5.0
			bloom.append([Mats.ball(0.1, 7), Transform3D(Basis.from_scale(Vector3(1, 0.4, 1)), Vector3(q.x + cos(b) * 0.13, 0.16, q.y + sin(b) * 0.13)), [Color("6f8cff"), Color("ff8fc0"), Color("b48cff")][i % 3]])
		bloom.append([Mats.ball(0.08, 7), Transform3D(Basis(), Vector3(q.x, 0.2, q.y)), Mats.YELLOW])
		bloom.append([Mats.tube(0.03, 0.03, 0.18, 5), Transform3D(Basis(), Vector3(q.x, 0.08, q.y)), Color("3fae6a")])
	k.soft(k._mesh(Mats.toy_mesh(bloom), Mats.paint()))
	bodies = [_marmot(false), _marmot(true)]
	var bump := Mats.toy_mesh([[Mats.ball(1.0, 18), Transform3D(Basis.from_scale(Vector3(1.05, 0.2, 1.35)), Vector3(0, 0.03, -0.1)), Color("b98a63")], [Mats.ball(0.8, 18), Transform3D(Basis.from_scale(Vector3(0.95, 0.72, 1.25)), Vector3.ZERO), Color("ffffff")], [Mats.ball(0.5, 14), Transform3D(Basis.from_scale(Vector3(1, 0.5, 1.2)), Vector3(0, 0.02, -0.95)), Color("e4efff")],
		[Mats.ball(0.2, 8), Transform3D(Basis(), Vector3(0.5, 0.3, 0.4)), Color("cfa27a")], [Mats.ball(0.16, 8), Transform3D(Basis(), Vector3(-0.42, 0.4, -0.1)), Color("b98a63")], [Mats.ball(0.14, 8), Transform3D(Basis(), Vector3(0.1, 0.5, 0.35)), Color("cfa27a")]])
	for i in PACK:
		var n := k._mesh(bodies[0], Mats.paint())
		var b := k._mesh(bump, Mats.paint())
		k.soft(n)
		k.soft(b)
		n.visible = false
		b.visible = false
		var home := i % holes.size()
		pack.append({"state": "gone", "t": 0.4 + i * 0.12, "p": holes[home], "from": home, "to": home, "gold": false, "rise": 0.0, "yaw": 0.0, "node": n, "bump": b, "whistled": false})

func _boulder(k: Kit, p: Vector3, r: float) -> void:
	var parts := [[Mats.ball(r, 20), Transform3D(Basis.from_scale(Vector3(1.0, 0.78, 0.94)), p + Vector3(0, r * 0.25, 0)), Color("93a4cc")], [Mats.ball(r * 0.62, 16), Transform3D(Basis(), p + Vector3(r * 0.62, r * 0.12, r * 0.4)), Color("a6b6da")]]
	k.solid(parts, Transform3D.IDENTITY, true)
	parts.append([Mats.ball(r * 0.8, 18), Transform3D(Basis.from_scale(Vector3(1.02, 0.42, 0.96)), p + Vector3(0, r * 0.78, 0)), Color.WHITE])
	k._mesh(Mats.toy_mesh(parts), Mats.paint())

func _sign(k: Kit, p: Vector3) -> void:
	var parts := [[Mats.tube(0.14, 0.16, 2.0, 10), Transform3D(Basis(), p + Vector3(0, 1.0, 0)), Color("a06a45")], [Mats.rbox(Vector3(2.2, 1.0, 0.2), 0.1), Transform3D(Basis(Vector3.BACK, 0.06), p + Vector3(0, 1.9, 0.12)), Color("c98d5e")]]
	k._mesh(Mats.toy_mesh(parts + [[Mats.ball(0.24, 12), Transform3D(Basis.from_scale(Vector3(1, 1, 0.2)), p + Vector3(-0.3, 1.92, 0.24)), Color("fff3e0")], [Mats.ball(0.12, 8), Transform3D(Basis.from_scale(Vector3(1, 1, 0.3)), p + Vector3(-0.48, 2.12, 0.24)), Color("fff3e0")],
		[Mats.ball(0.12, 8), Transform3D(Basis.from_scale(Vector3(1, 1, 0.3)), p + Vector3(-0.12, 2.12, 0.24)), Color("fff3e0")], [Mats.tube(0.2, 0.0, 0.4, 3), Transform3D(Basis(Vector3.BACK, -PI / 2.0) * Basis.from_scale(Vector3(1, 1, 0.2)), p + Vector3(0.5, 1.92, 0.24)), Mats.YELLOW]]), Mats.paint())
	k.solid(parts)

## Sits up straight with folded paws, looks to +z.
static func _marmot(gold: bool) -> ArrayMesh:
	var fur := Color("c58a58")
	var light := Color("f0cfa0")
	var dark := Color("8a5a3c")
	var parts := [
		[Mats.ball(0.62, 20), Transform3D(Basis.from_scale(Vector3(0.96, 1.18, 0.9)), Vector3(0, 0.62, 0)), fur],
		[Mats.ball(0.5, 18), Transform3D(Basis.from_scale(Vector3(0.84, 1.1, 0.7)), Vector3(0, 0.56, 0.26)), light],
		[Mats.ball(0.47, 20), Transform3D(Basis.from_scale(Vector3(1.05, 0.95, 1.0)), Vector3(0, 1.42, 0.04)), fur],
		[Mats.ball(0.27, 14), Transform3D(Basis.from_scale(Vector3(1.25, 0.85, 0.9)), Vector3(0, 1.28, 0.4)), light],
		[Mats.ball(0.1, 10), Transform3D(Basis.from_scale(Vector3(1.25, 0.8, 0.8)), Vector3(0, 1.42, 0.62)), Color("3a2436")],
		[Mats.rbox(Vector3(0.18, 0.2, 0.06), 0.03), Transform3D(Basis(), Vector3(0, 1.1, 0.6)), Color("fffaf0")],
		[Mats.ball(0.3, 12), Transform3D(Basis(Vector3.RIGHT, -0.5) * Basis.from_scale(Vector3(0.6, 0.45, 1.4)), Vector3(0, 0.2, -0.72)), dark]]
	for s in [-1.0, 1.0]:
		parts.append([Mats.ball(0.085, 10), Transform3D(Basis.from_scale(Vector3(0.8, 1.35, 0.7)), Vector3(s * 0.2, 1.56, 0.42)), Color("2a1f4d")])
		parts.append([Mats.ball(0.12, 10), Transform3D(Basis.from_scale(Vector3(1, 0.6, 0.5)), Vector3(s * 0.36, 1.33, 0.36)), Color("ff9aa8")])
		parts.append([Mats.ball(0.16, 12), Transform3D(Basis.from_scale(Vector3(1, 1, 0.5)), Vector3(s * 0.36, 1.78, -0.04)), dark])
		parts.append([Mats.ball(0.15, 12), Transform3D(Basis(Vector3.BACK, s * 0.5) * Basis.from_scale(Vector3(0.9, 1.9, 0.9)), Vector3(s * 0.4, 0.86, 0.36)), dark])
		parts.append([Mats.ball(0.2, 12), Transform3D(Basis.from_scale(Vector3(1, 0.5, 1.5)), Vector3(s * 0.3, 0.06, 0.34)), dark])
	if gold:
		parts.append([Mats.ball(0.5, 18), Transform3D(Basis.from_scale(Vector3(1.1, 0.72, 1.06)), Vector3(0, 1.74, 0)), Color("ffc21f")])
		parts.append([Mats.tube(0.62, 0.58, 0.09, 22), Transform3D(Basis(), Vector3(0, 1.68, 0)), Color("ffe27a")])
		parts.append([Mats.ball(0.13, 12), Transform3D(Basis(), Vector3(0, 1.94, 0.44)), Color("fffbe0")])
	return Mats.toy_mesh(parts)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		out.append({"pos": Vector3(cos(a) * 16.0, 1.2, sin(a) * 16.0), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

# ---------------------------------------------------------------- the game

func update(_t: float, dt: float, rnd) -> void:
	now += dt
	trail_t -= dt
	var racers: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status == "active" and c.fall_t == 0.0)
	var wanted := clampi(ceili(racers.size() * 0.42), 4, PACK)
	for i in pack.size():
		_live(pack[i], i < wanted, racers, dt, rnd)
	if trail_t <= 0.0:
		trail_t = 0.12

func _live(d: Dictionary, wanted: bool, racers: Array, dt: float, rnd) -> void:
	d.t -= dt
	var up := false
	match d.state:
		"gone":
			if d.t <= 0.0 and wanted:
				d.gold = randf() < 0.15
				d.node.mesh = bodies[1 if d.gold else 0]
				_send(d, racers)
		"run":
			var goal: Vector2 = holes[d.to]
			var way: Vector2 = goal - d.p
			var step: float = (8.2 if d.gold else 6.6) * dt
			d.yaw = lerp_angle(d.yaw, atan2(way.x, way.y), minf(1.0, dt * 9.0))
			if way.length() <= step:
				d.p = goal
				d.state = "shake"
				d.t = randf_range(0.55, 0.9)
				Sfx.play("dig", Vector3(d.p.x, 0.4, d.p.y), 0.5, 0.1)
			else:
				# weaves around rocks
				var dir := way.normalized()
				for r in ROCKS:
					var off: Vector2 = d.p - Vector2(r[0], r[1])
					if off.length() < r[2] + 1.5 and off.dot(dir) < 0.0:
						var by := off.orthogonal().normalized()
						dir = (dir + by * signf(by.dot(dir) + 0.001) * 1.6).normalized()
				d.p += dir * step
				if trail_t <= 0.0:
					Fx.crumbs(Vector3(d.p.x, 0.3, d.p.y), Color("ffffff") if randf() < 0.6 else Color("cfa27a"))
				if rnd.phase == "play" and _stamped(d, racers, rnd):
					d.state = "dizzy"
					d.t = 2.4
		"shake":
			if d.t <= 0.0:
				d.state = "up"
				d.t = randf_range(1.5, 2.6) * (0.75 if d.gold else 1.0)
				d.whistled = false
				var near := _nearest(d.p, racers)
				d.yaw = atan2(near.x - d.p.x, near.y - d.p.y)
				Sfx.play("pop", Vector3(d.p.x, 0.8, d.p.y), 0.5, 0.1, 1.3)
		"up", "dizzy":
			up = d.t > 0.0
			if d.state == "up" and up:
				var near := _nearest(d.p, racers)
				d.yaw = lerp_angle(d.yaw, atan2(near.x - d.p.x, near.y - d.p.y) + sin(now * 5.0 + d.from) * 0.5, minf(1.0, dt * 6.0))
				if near.distance_to(d.p) < 5.0 and not d.whistled:
					# one whistle, then it goes down sooner than planned
					d.whistled = true
					d.t = minf(d.t, randf_range(0.6, 1.0))
					Sfx.play("whistle_m", Vector3(d.p.x, 1.4, d.p.y), 0.75, 0.08, 1.2 if d.gold else 1.0)
			if rnd.phase == "play" and up and d.rise > 0.45 and _caught(d, racers, rnd):
				return
			if not up and d.rise <= 0.02:
				_send(d, racers)
	d.rise = move_toward(d.rise, 1.0 if up else 0.0, dt * (6.0 if up else 7.5))
	_draw(d)

func _nearest(p: Vector2, racers: Array) -> Vector2:
	var best := Vector2(0, 40)
	for c in racers:
		var q := Vector2(c.global_position.x, c.global_position.z)
		if q.distance_to(p) < best.distance_to(p):
			best = q
	return best

## Off to another burrow, rather one with nobody around.
func _send(d: Dictionary, racers: Array) -> void:
	d.state = "run"
	var best := -INF
	for i in 4:
		var h := randi() % holes.size()
		if h == d.to or pack.any(func(o): return o != d and o.state != "gone" and o.to == h):
			continue
		var room: float = minf(9.0, _nearest(holes[h], racers).distance_to(holes[h])) - 0.35 * holes[h].distance_to(d.p) + randf() * 3.0
		if room > best:
			best = room
			d.from = d.to
			d.to = h
	if best == -INF:
		d.from = d.to
		d.to = (d.to + 1 + randi() % (holes.size() - 1)) % holes.size()

## Somebody comes down on the running bump.
func _stamped(d: Dictionary, racers: Array, rnd) -> bool:
	for c in racers:
		var p: Vector3 = c.global_position
		if c.linear_velocity.y < -2.0 and p.y < 1.75 and Vector2(p.x - d.p.x, p.z - d.p.y).length() < 1.35:
			c.linear_velocity.y = 7.0
			c.model.kick(-4.0)
			var at := Vector3(d.p.x, 0.4, d.p.y)
			Fx.impact(at, 0.8)
			Fx.ring(at, Color.WHITE, 2.8, 0.3)
			Sfx.play("bonk", at, 0.8 if c == rnd.watch else 0.4, 0.1)
			if c == rnd.watch:
				rnd.jolt("land", 0.6)
				rnd.announce.emit("+STAMP!", Mats.ORANGE)
			return true
	return false

func _caught(d: Dictionary, racers: Array, rnd) -> bool:
	var who: Contestant = null
	var near := INF
	for c in racers:
		if c.state == "tumble" or c.status != "active":
			continue
		var p: Vector3 = c.global_position
		var l: float = Vector2(p.x - d.p.x, p.z - d.p.y).length() - (0.5 if c.state == "dive" else 0.0)
		if p.y < 2.6 and l < REACH and l < near:
			near = l
			who = c
	if who == null:
		return false
	var at := Vector3(d.p.x, 1.0, d.p.y)
	rnd.add_points(who, 3 if d.gold else 1)
	Sfx.play("whistle_m", at, 0.8, 0.08, 1.5)
	Fx.confetti(at, 16 if d.gold else 8, 1.8)
	who.model.kick(3.0)
	d.state = "gone"
	d.t = randf_range(0.8, 1.6)
	d.rise = 0.0
	d.to = randi() % holes.size()
	d.p = holes[d.to]
	d.node.visible = false
	d.bump.visible = false
	return true

func _draw(d: Dictionary) -> void:
	var n: MeshInstance3D = d.node
	var b: MeshInstance3D = d.bump
	var at := Vector3(d.p.x, 0, d.p.y)
	n.visible = d.rise > 0.02
	if n.visible:
		var size := 1.14 if d.gold else 1.0
		var pop: float = 1.0 + 0.16 * sin(minf(1.0, d.rise) * PI)
		var tip := sin(now * 9.0) * 0.28 if d.state == "dizzy" else 0.0
		n.transform = Transform3D(Basis(Vector3.UP, d.yaw + (now * 5.0 if d.state == "dizzy" else 0.0)) * Basis(Vector3.BACK, tip) * Basis.from_scale(Vector3(size / pop, size * pop, size / pop)), at + Vector3(0, -2.2 * (1.0 - d.rise), 0))
	b.visible = d.state in ["run", "shake"]
	if b.visible:
		var shake := 0.0 if d.state == "run" else 1.0
		var hop := absf(sin(now * (14.0 if shake == 0.0 else 30.0) + d.from))
		b.transform = Transform3D(Basis(Vector3.UP, d.yaw) * Basis.from_scale(Vector3(1.0 + 0.12 * hop, 0.85 + 0.3 * hop, 1.0)), at + Vector3(sin(now * 41.0) * 0.07 * shake, 0.02, cos(now * 37.0) * 0.07 * shake))

# ---------------------------------------------------------------- the bots

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	var mine: int = b.memo.get("one", -1)
	if think and (mine < 0 or pack[mine].state == "gone" or b.memo.hold <= 0.0):
		var cost := INF
		mine = -1
		for i in pack.size():
			var d: Dictionary = pack[i]
			if d.state == "gone":
				continue
			var goal: Vector2 = holes[d.to] if d.state == "run" else d.p
			var far: float = me.distance_to(goal) * (0.75 if d.gold else 1.0) + randf() * 8.0 * (1.15 - b.p.skill)
			if d.state in ["up", "dizzy"] and me.distance_to(goal) > d.t * 8.0 + 1.0:
				far += 8.0          # too late for that one
			if far < cost:
				cost = far
				mine = i
		b.memo.one = mine
		b.memo.hold = randf_range(0.7, 1.8)
	if mine < 0:
		return b.idle_around(dt, finish_area)
	var d: Dictionary = pack[mine]
	var goal: Vector2 = holes[d.to] if d.state == "run" else d.p
	var far: float = me.distance_to(goal)
	if d.state == "run" and me.distance_to(d.p) < 4.0 and b.p.skill > 0.45:
		# close to the running bump: jump on it
		goal = d.p + (holes[d.to] - d.p).normalized() * 2.6
		if think and c.grounded and me.distance_to(goal) < 2.4 and randf() < 0.3:
			b.jump()
	elif d.state in ["run", "shake"] and far < 2.4:
		# wait a step beside the burrow
		return Vector2.ZERO if far > 1.6 else (me - goal).normalized() * 0.4
	elif think and d.state in ["up", "dizzy"] and far < 3.2 and far > 1.4 and c.grounded and randf() < 0.2 + 0.4 * b.p.dive and goal.length() < HALF - 3.5:
		c.input.dive = true
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	for r in ROCKS:
		var off := me - Vector2(r[0], r[1])
		if off.length() < r[2] + 1.3 and off.dot(m) < 0.0:
			var by := off.orthogonal().normalized()
			m = by * signf(by.dot(m) + 0.001) * m.length()
	if think:
		b.hop(m, t)
	return m
