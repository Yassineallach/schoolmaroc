extends Course
## Chase: wind-up ducks waddle about and run from everybody. Touch one to catch it. Gold ducks are quicker and count three times.
## Layouts: flower beds with two bars; a wind-up mother goose who runs down whoever takes one of her ducklings; and a picnic where the
## ducks hide under the tables until somebody jumps on top.

const HALF := 18.0
const BUSHES := [[-9.5, -9.5, 2.1], [9.5, -9.5, 2.1], [-9.5, 9.5, 2.1], [9.5, 9.5, 2.1], [0.0, 0.0, 3.0]]
const GARDENS := [BUSHES, [[-10.5, -5.5, 2.1], [10.5, 5.5, 2.1], [-5.5, 10.5, 2.1], [5.5, -10.5, 2.1]], [[0.0, 0.0, 2.1], [-14.2, -14.2, 2.1], [14.2, 14.2, 2.1]]]
## Duck Picnic: x, z, turn. A table is 6.4 by 2.8 and 1.25 high.
const TABLES := [[-8.6, -6.4, 0.35], [8.2, -8.0, -0.5], [8.8, 5.8, 0.4], [-7.6, 7.8, -0.35], [0.4, -13.0, 0.0], [-0.6, 13.0, 0.0]]
const TABLE := Vector3(3.2, 1.25, 1.4)
## Cross Goose: how far she hears her ducklings, how fast she runs, how long her spring lasts and takes to wind up again
const HEARS := 13.0
const RUSH := 8.4
const SPRING := 3.6
const REWIND := 2.8
var goose := {}               # { "p", "dir": Vector2, "state" (walk, cross, still), "t", "prey", "fast", "node", "key", "bob" }
var full := {}                # when a racer has a hand free for the next duck
var landed := {}              # racers who were in the air a moment ago
const SCARE := 6.0
const REACH := 1.35
const FLOCK := 14

## { "p": Vector2, "dir": Vector2, "gold", "wind" (0..1, how much spring is left), "away" (s until it is back), "wander", "node", "key", "bob" }
var ducks: Array = []
var meshes: Array = []
var time := 0.0

func _init() -> void:
	mode = "points"
	points_goal = 7
	points_name = "DUCKS"
	kill_y = -7.0
	sea_y = -11.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 26, 38), Vector3(28, 14, 6), Vector3(0, 10, -28), Vector3(-24, 9, 0), Vector3(0, 11, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [6.0, 14.0]}

func arrange() -> void:
	points_goal = [7, 7, 8][layout]

func build(k: Kit, _round) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("fff0d2"), Color("ffe3b0"), Mats.ORANGE)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.ORANGE)
	for b in GARDENS[layout]:
		_bush(k, Vector3(b[0], 0, b[1]), b[2])
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 24)
		if layout == 0:
			k.sweeper(Vector3(s * 9.5, 0, 0), 4.6, 0.55, Callable(), 1.15 * s, 0.0, 1, 0.32, Mats.RED, 8.0)
			k.cyl_plat(Vector3(0, -0.46, s * 11.0), 3.4, 1.0, Color("9fe6ff"), Color("c8f4ff"), Mats.BLUE, 32)      # paddling pools
		elif layout == 2:
			k.sweeper(Vector3(s * 13.6, 0, -s * 1.0), 3.4, 0.55, Callable(), 1.15 * s, 0.0, 1, 0.32, Mats.RED, 7.0)
	if layout == 1:
		k.cyl_plat(Vector3(0, -0.46, 0), 5.2, 1.0, Color("9fe6ff"), Color("c8f4ff"), Mats.BLUE, 40)          # her pond
		_goose(k)
	elif layout == 2:
		for d in TABLES:
			_table(k, d)
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 26, 9 + i % 2, sin(a) * 26), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	meshes = [World.pick("props", "duck"), World.pick("props", "duck_gold")]
	for i in FLOCK:
		var node := k.toy("duck")
		k.soft(node)
		var kn := k.toy("duck_key", Vector3(0, 0.72, -0.6), Color.WHITE, node)
		ducks.append({"p": Vector2.ZERO, "dir": Vector2.from_angle(randf() * TAU), "gold": false, "wind": 1.0, "away": 0.0, "wander": randf() * TAU, "node": node, "key": kn, "bob": randf() * 9.0, "fast": 0.0})
		_place(ducks[i], [])

func _goose(k: Kit) -> void:
	var g := Node3D.new()
	g.add_child(World.prop("games", "goose"))
	var key := k.toy("duck_key", Vector3(0, 1.75, -1.0), Color.WHITE, g)
	key.scale = Vector3.ONE * 2.6
	key.rotation.x = -0.5
	k.soft(key)
	goose = {"p": Vector2.ZERO, "dir": Vector2.DOWN, "state": "walk", "t": 0.0, "prey": null, "fast": 0.0, "node": g, "key": key, "bob": 0.0}
	var body := SphereShape3D.new()
	body.radius = 1.12
	var neck := CapsuleShape3D.new()
	neck.radius = 0.5
	neck.height = 2.5
	var top := SphereShape3D.new()
	top.radius = 0.58
	var tail := CapsuleShape3D.new()
	tail.radius = 0.42
	tail.height = 1.5
	var wings := BoxShape3D.new()
	wings.size = Vector3(2.5, 0.9, 1.7)
	var motion := func(_t: float) -> Transform3D: return _goose_xf()
	var m := k.mover(g, [{"shape": body, "xf": Transform3D(Basis(), Vector3(0, 1.12, -0.1))}, {"shape": neck, "xf": Transform3D(Basis(), Vector3(0, 2.05, 0.8))}, {"shape": top, "xf": Transform3D(Basis(), Vector3(0, 3.35, 0.85))},
		{"shape": tail, "xf": Transform3D(Basis(Vector3.RIGHT, -0.75), Vector3(0, 1.5, -1.2))}, {"shape": wings, "xf": Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0, 1.45, -0.3))}], motion, {"power": 9.5, "up": 0.5}, {"bounce": 9.5, "push": Vector2.ZERO, "off": Vector3.ZERO, "climb": false})
	goose.body = m
	k.add_hazard(motion, [{"c": Vector3(0, 1.4, 0.1), "h": Vector3(1.0, 1.4, 1.3)}], Vector3.ZERO, 30.0)

func _goose_xf() -> Transform3D:
	var rock: float = sin(goose.bob) * (0.06 + 0.008 * goose.fast)
	return Transform3D(Basis(Vector3.UP, atan2(goose.dir.x, goose.dir.y)) * Basis(Vector3.BACK, rock), Vector3(goose.p.x, absf(sin(goose.bob)) * 0.02 * goose.fast, goose.p.y))

## She waddles about with her ducklings. Whoever takes one of them near her gets chased until her spring has run down.
func _guard(dt: float, racers: Array, rnd) -> void:
	var g := goose
	g.t -= dt
	var want: Vector2 = g.dir
	var speed := 0.0
	match g.state:
		"walk":
			speed = 1.7
			want = (Vector2.from_angle(time * 0.23) * 5.5 - g.p).normalized()
		"cross":
			speed = RUSH * clampf(g.t / 0.7, 0.35, 1.0)
			if g.prey == null or g.prey.hidden_out or g.prey.status != "active" or g.prey.state == "tumble" or g.t <= 0.0:
				g.state = "still"
				g.t = REWIND
				Sfx.play("quack", Vector3(g.p.x, 2.5, g.p.y), 0.8, 0.0, 0.5)
			else:
				want = (Vector2(g.prey.global_position.x, g.prey.global_position.z) - g.p).normalized()
		"still":
			if g.t <= 0.0:
				g.state = "walk"
	for b in GARDENS[layout]:
		var off: Vector2 = g.p - Vector2(b[0], b[1])
		var gap: float = off.length() - b[2] - 1.4
		if gap < 1.5:
			var out := off.normalized()
			want += out * (1.5 - gap) + out.orthogonal() * signf(out.orthogonal().dot(g.dir) + 0.001) * 0.7
	if want.length() > 0.05 and g.state != "still":
		g.dir = Vector2.from_angle(rotate_toward(g.dir.angle(), want.angle(), dt * (3.1 if g.state == "cross" else 1.6)))
	g.fast = move_toward(g.fast, speed, dt * (16.0 if g.state == "cross" else 9.0))
	g.p = (g.p + g.dir * g.fast * dt).clamp(Vector2(-14.6, -14.6), Vector2(14.6, 14.6))
	for b in GARDENS[layout]:
		var off: Vector2 = g.p - Vector2(b[0], b[1])
		if off.length() < b[2] + 1.4:
			g.p = Vector2(b[0], b[1]) + off.normalized() * (b[2] + 1.4)
	g.bob += dt * (2.2 + g.fast * 1.5)
	g.body.surface.off = Vector3(g.p.x, 1.5, g.p.y)
	g.body.hit_power = 9.5 if g.state == "cross" else 0.0
	g.key.rotation.z += dt * (-6.0 if g.state == "still" else 1.0 + g.fast)

## One of her ducklings is gone: she looks for whoever has it.
func _rouse(who: Contestant, rnd) -> void:
	var at := Vector2(who.global_position.x, who.global_position.z)
	if goose.is_empty() or goose.state == "still" or at.distance_to(goose.p) > HEARS:
		return
	if goose.state != "cross":
		goose.t = SPRING
		Sfx.play("quack", Vector3(goose.p.x, 2.5, goose.p.y), 1.0, 0.0, 0.62)
	elif goose.prey != null and Vector2(goose.prey.global_position.x, goose.prey.global_position.z).distance_to(goose.p) < at.distance_to(goose.p):
		return
	goose.state = "cross"
	goose.prey = who
	if who == rnd.watch:
		rnd.announce.emit("+SHE IS AFTER YOU!", Mats.RED)

func _table(k: Kit, d: Array) -> void:
	var xf := Transform3D(Basis(Vector3.UP, d[2]), Vector3(d[0], 0, d[1]))
	var t := World.prop("games", "picnic")
	t.transform = xf
	k.root.add_child(t)
	var top := BoxShape3D.new()
	top.size = Vector3(6.4, 0.2, 3.0)
	k._add_shape(k.statics, top, xf * Transform3D(Basis(), Vector3(0, 1.15, 0)))
	for x in [-2.75, 2.75]:
		for z in [-1.0, 1.0]:
			var leg := CylinderShape3D.new()
			leg.radius = 0.1
			leg.height = 1.84
			var from := Vector3(x, 0.08, z * 0.95)
			var to := Vector3(x, 1.06, -z * 0.62)
			k._add_shape(k.statics, leg, xf * Transform3D(Basis(Quaternion(Vector3.UP, (to - from).normalized())), (from + to) / 2.0))

## Which table is over (or under) this place, -1 for none.
static func table_at(p: Vector2, more := 0.0) -> int:
	for i in TABLES.size():
		var q := (p - Vector2(TABLES[i][0], TABLES[i][1])).rotated(TABLES[i][2])
		if absf(q.x) < TABLE.x + more and absf(q.y) < TABLE.z + more:
			return i
	return -1

func _bush(k: Kit, p: Vector3, r: float) -> void:
	var parts := []
	var green := [Color("3ccf7a"), Color("5fe08f"), Color("2fb868")]
	parts.append([Mats.ball(r, 22), Transform3D(Basis.from_scale(Vector3(0.98, 0.62, 0.98)), p + Vector3(0, 0.35, 0)), green[0]])
	for i in 6:
		var a := TAU * i / 6.0
		parts.append([Mats.ball(r * 0.44, 14), Transform3D(Basis(), p + Vector3(cos(a) * r * 0.66, 0.45, sin(a) * r * 0.66)), green[1 + i % 2]])
		parts.append([Mats.ball(0.2, 10), Transform3D(Basis(), p + Vector3(cos(a + 0.5) * r * 0.62, r * 0.52 + 0.25, sin(a + 0.5) * r * 0.62)), [Mats.EDGE, Mats.YELLOW, Color.WHITE][i % 3]])
	k.toy("bush_big" if r > 2.5 else "bush", p)
	k.solid(parts)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		out.append({"pos": Vector3(cos(a) * 15.8, 1.2, sin(a) * 15.8), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

## Puts a duck back in play, as far from everybody as a few tries can find.
func _place(d: Dictionary, list: Array) -> void:
	var best := Vector2.ZERO
	var room := -1.0
	for i in 8:
		var p := Vector2(randf_range(-13, 13), randf_range(-13, 13))
		var near := 9.0
		for b in GARDENS[layout]:
			near = minf(near, p.distance_to(Vector2(b[0], b[1])) - b[2] - 0.6)
		for c in list:
			if not c.hidden_out and c.status == "active":
				near = minf(near, p.distance_to(Vector2(c.global_position.x, c.global_position.z)))
		if near > room:
			room = near
			best = p
	if layout == 2 and table_at(best, 0.4) >= 0:
		best = Vector2(TABLES[table_at(best, 0.4)][0], TABLES[table_at(best, 0.4)][1]).move_toward(Vector2.ZERO, 3.4)
	d.p = best
	d.gold = randf() < 0.15 and time > 12.0          # not right at the start, that would only be luck
	d.wind = 1.0
	d.bob = 0.0
	d.born = 0.0
	d.node.mesh = meshes[1 if d.gold else 0]

func update(_t: float, dt: float, rnd) -> void:
	time += dt
	var racers: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status == "active")
	if layout == 1:
		_guard(dt, racers, rnd)
	elif layout == 2:
		_stamp(racers)
	var wanted := clampi(ceili(racers.size() * 0.45), 5, FLOCK)
	for i in ducks.size():
		var d: Dictionary = ducks[i]
		if d.away > 0.0:
			d.away -= dt
			d.node.visible = false
			if d.away <= 0.0:
				if i >= wanted:
					d.away = 0.5          # fewer racers, fewer ducks
				else:
					_place(d, racers)
			continue
		d.node.visible = true
		_run(d, racers, dt)
		if rnd.phase == "play":
			_catch(d, racers, rnd)

## A landing on a table gives everybody under it a fright.
func _stamp(racers: Array) -> void:
	for c in racers:
		var was: bool = landed.get(c, false)
		landed[c] = not c.grounded
		if not (was and c.grounded and c.global_position.y > 1.6):
			continue
		var i := table_at(Vector2(c.global_position.x, c.global_position.z), 0.3)
		if i < 0:
			continue
		var out := false
		for d in ducks:
			if d.away <= 0.0 and table_at(d.p) == i:
				d.fright = 3.2
				d.wind = maxf(d.wind, 0.45)
				out = true
		if out:
			Sfx.play("quack", c.global_position, 0.8, 0.1, 1.3)
			Fx.puff(Vector3(TABLES[i][0], 0.5, TABLES[i][1]), 10)

func _run(d: Dictionary, racers: Array, dt: float) -> void:
	var flee := Vector2.ZERO
	var close := SCARE
	for c in racers:
		var off: Vector2 = d.p - Vector2(c.global_position.x, c.global_position.z)
		var l := off.length()
		if l < SCARE and l > 0.01:
			flee += off / l * (SCARE - l) / SCARE
			close = minf(close, l)
	var scared := close < SCARE
	d.wander += randf_range(-3.0, 3.0) * dt
	var want := flee.normalized() if scared else Vector2.from_angle(d.wander)
	d.fright = maxf(0.0, d.get("fright", 0.0) - dt)
	var under := table_at(d.p) if layout == 2 else -1
	if under >= 0:
		d.hid = d.get("hid", 0.0) + dt
		var mid := Vector2(TABLES[under][0], TABLES[under][1])
		if d.fright > 0.0 or d.hid > 6.0:
			# out on the long side where fewer racers wait
			var side := Vector2(0, 1).rotated(-TABLES[under][2])
			want = side * (signf(side.dot(flee)) if absf(side.dot(flee)) > 0.05 else signf(side.dot(d.p - mid) + 0.001))
			d.fright = maxf(d.fright, 1.2)
			scared = true
		else:
			want = (mid + Vector2.from_angle(d.wander) * 1.4 - d.p).limit_length(1.0)
			scared = false
	elif layout == 2:
		d.hid = 0.0
		if scared and d.fright <= 0.0:
			# to the nearest table
			var best := 99.0
			var home := Vector2.ZERO
			for q in TABLES:
				var l: float = d.p.distance_to(Vector2(q[0], q[1]))
				if l < best:
					best = l
					home = Vector2(q[0], q[1])
			want = (want + (home - d.p).normalized() * 1.5).normalized()
	elif layout == 1:
		if not scared and d.p.distance_to(goose.p) > 3.6:
			want = (want * 0.6 + (goose.p - d.p).normalized()).normalized()          # back to mother
	# ducks keep a little room between them, so that nobody scoops up a whole flock
	for o in ducks:
		if o.p != d.p and o.away <= 0.0 and o.p.distance_to(d.p) < 1.7:
			want += (d.p - o.p).normalized() * 0.7
	# keep off the edge and around the bushes
	for ax in 2:
		var over: float = absf(d.p[ax]) - (HALF - 3.6)
		if over > 0.0:
			want[ax] -= signf(d.p[ax]) * over * 0.9
	for b in GARDENS[layout]:
		var off: Vector2 = d.p - Vector2(b[0], b[1])
		var gap: float = off.length() - b[2] - 0.5
		if gap < 1.6:
			var out := off.normalized()
			want += out * (1.6 - gap) * 1.1 + out.orthogonal() * signf(out.orthogonal().dot(d.dir) + 0.001) * 0.5
	if want.length() > 0.05:
		d.dir = Vector2.from_angle(rotate_toward(d.dir.angle(), want.angle(), dt * (6.5 if d.gold else 5.0)))
	# the spring runs down while it flees, so nobody has to chase for ever
	d.wind = clampf(d.wind + (dt * 0.35 if not scared else -dt * (0.3 if d.gold else 0.42)), 0.0, 1.0)
	var speed := 1.5
	if scared:
		speed = (8.4 if d.gold else 7.0) if d.wind > 0.25 else 3.6
	d.fast = lerpf(d.fast, speed, minf(1.0, dt * 6.0))
	d.p += d.dir * d.fast * dt
	d.p = d.p.clamp(Vector2(-HALF + 1.0, -HALF + 1.0), Vector2(HALF - 1.0, HALF - 1.0))
	for b in GARDENS[layout]:
		var off: Vector2 = d.p - Vector2(b[0], b[1])
		if off.length() < b[2] + 0.5:
			d.p = Vector2(b[0], b[1]) + off.normalized() * (b[2] + 0.5)
	if scared and randf() < dt * 0.5:
		Sfx.play("quack", Vector3(d.p.x, 0.8, d.p.y), 0.4, 0.12)
	d.bob += dt * (4.0 + d.fast * 1.7)
	d.born = minf(1.0, d.get("born", 1.0) + dt * 3.0)
	var node: MeshInstance3D = d.node
	node.position = Vector3(d.p.x, absf(sin(d.bob)) * 0.05 * (1.0 + d.fast * 0.3), d.p.y)
	node.rotation = Vector3(0, atan2(d.dir.x, d.dir.y), sin(d.bob) * 0.16)
	var s: float = (1.2 if d.gold else 1.0) * (0.2 + 0.8 * ease(d.born, 0.4))
	# under a table it ducks its head
	d.low = move_toward(d.get("low", 1.0), 0.56 if layout == 2 and table_at(d.p, 0.45) >= 0 else 1.0, dt * 5.0)
	node.scale = Vector3(s * (1.1 - 0.1 * d.low), s * d.low, s * (1.1 - 0.1 * d.low))
	d.key.rotation.z += dt * (1.0 + 9.0 * d.wind)

func _catch(d: Dictionary, racers: Array, rnd) -> void:
	if layout == 2 and table_at(d.p, 0.1) >= 0:
		return          # nobody gets it there
	var who: Contestant = null
	var near := INF
	for c in racers:
		if c.state == "tumble" or c.status != "active" or time < full.get(c, 0.0):
			continue
		var p: Vector3 = c.global_position
		var l: float = Vector2(p.x - d.p.x, p.z - d.p.y).length() - (0.5 if c.state == "dive" else 0.0)
		if p.y < 2.4 and l < REACH and l < near:
			near = l
			who = c
	if who:
		var at := Vector3(d.p.x, 0.9, d.p.y)
		rnd.add_points(who, 3 if d.gold else 1)
		full[who] = time + 0.9
		if layout == 1:
			_rouse(who, rnd)
		Sfx.play("quack", at, 0.9, 0.1, 1.25)
		Fx.confetti(at, 14 if d.gold else 6, 1.6)
		d.away = randf_range(0.8, 1.8)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	var me := Vector2(p.x, p.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	var mine = b.memo.get("duck")
	if think and (mine == null or ducks[mine].away > 0.0 or b.memo.hold <= 0.0):
		var best = null
		var cost := INF
		for i in ducks.size():
			var d: Dictionary = ducks[i]
			if d.away > 0.0:
				continue
			var k: float = me.distance_to(d.p) * (0.72 if d.gold else 1.0) + d.wind * 3.0 + randf() * 7.0 * (1.2 - b.p.skill)
			if layout == 1 and goose.state != "still":
				k += maxf(0.0, 5.0 - d.p.distance_to(goose.p)) * (1.0 - b.p.aggression)
			if k < cost:
				cost = k
				best = i
		b.memo.duck = best
		b.memo.hold = randf_range(0.8, 2.2)
		mine = best
	if mine == null:
		return b.idle_around(dt, finish_area)
	var d: Dictionary = ducks[mine]
	var far: float = me.distance_to(d.p)
	if layout == 1 and goose.state == "cross":
		# run from her, in a curve, or step out of her way
		var from: Vector2 = me - goose.p
		if goose.prey == b.c and from.length() < 9.0:
			var turn := from.normalized().rotated((0.75 if b.c.cid % 2 else -0.75) * b.p.skill)
			for ax in 2:
				if absf(me[ax]) > HALF - 4.0 and turn[ax] * me[ax] > 0.0:
					turn[ax] = -turn[ax]
			return turn.normalized()
		if from.length() < 5.0 and from.normalized().dot(goose.dir) > 0.6 and b.p.skill > 0.3:
			var by: Vector2 = goose.dir.orthogonal()
			return by * signf(by.dot(from) + 0.001)
	elif layout == 2:
		return _to_table(b, d, me, p, t, think)
	# aim ahead of it, the better ones a little further
	var goal: Vector2 = d.p + d.dir * d.fast * minf(0.7, far / 9.0) * b.p.skill
	goal = goal.clamp(Vector2(-HALF + 1.2, -HALF + 1.2), Vector2(HALF - 1.2, HALF - 1.2))
	goal = _around(me, goal)
	if think and far < 2.9 and b.c.grounded and randf() < 0.1 * b.p.dive and me.abs()[me.abs().max_axis_index()] < HALF - 5.0:
		b.c.input.dive = true
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think:
		b.hop(m, t)
	return m

func _around(me: Vector2, goal: Vector2) -> Vector2:
	var way := goal - me
	for b in GARDENS[layout]:
		var c := Vector2(b[0], b[1])
		var k := clampf((c - me).dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		var near := me + way * k
		if k > 0.0 and k < 1.0 and near.distance_to(c) < b[2] + 0.7:
			var side := (near - c).normalized() if near.distance_to(c) > 0.05 else way.orthogonal().normalized()
			return c + side * (b[2] + 1.6)
	return goal

## Duck Picnic: a duck under a table is safe, so jump on top of it and catch it when it runs out. Tables are no detour, one runs over them.
func _to_table(b, d: Dictionary, me: Vector2, p: Vector3, t: float, think: bool) -> Vector2:
	var under := table_at(d.p)
	var goal: Vector2 = d.p + d.dir * d.fast * minf(0.7, me.distance_to(d.p) / 9.0) * b.p.skill
	var on := table_at(me, 0.2)
	if under >= 0:
		goal = Vector2(TABLES[under][0], TABLES[under][1])
		if on == under and p.y > 1.6:
			if think and b.c.grounded and d.fright <= 0.0 and randf() < 0.25:
				b.jump()
			if d.fright > 0.0:
				goal = d.p + d.dir * 2.5
			elif me.distance_to(goal) < 1.0:
				return Vector2.ZERO
	goal = _around(me, goal.clamp(Vector2(-HALF + 1.2, -HALF + 1.2), Vector2(HALF - 1.2, HALF - 1.2)))
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think and under < 0 and me.distance_to(d.p) < 2.9 and b.c.grounded and randf() < 0.1 * b.p.dive and me.abs()[me.abs().max_axis_index()] < HALF - 5.0:
		b.c.input.dive = true
	if think and b.c.grounded and p.y < 1.4 and m.length() > 0.2 and table_at(me + m.normalized() * 1.6) >= 0:
		b.jump()
	if think:
		b.hop(m, t)
	return m
