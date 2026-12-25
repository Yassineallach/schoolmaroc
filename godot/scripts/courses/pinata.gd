extends Course
## Points: paper piñatas swing from candy canes. Run, jump or dive into them until they burst and collect the sweets.
## Layouts: a square with a stage under the golden one, a parade where they ride round on a rail and turn back when it whistles, and a
## factory whose belts carry the sweets away.

const HALF := 17.0
## the stage in the middle: radius, height
const TIERS := [[[4.6, 2.4], [7.4, 1.2]], [[4.6, 1.2]], []]
const RAIL := 11.6
const BELT := 3.4                # speed of the belts, and half their width
const BELT_W := 2.6
const MACHINE := 3.1
const LIFE := 10.0
const MOST := 150
const ROPE := 3.4

## { "hook": Vector3, "len", "drop" (0..1, let down from the hook), "o", "v" (swing), "r", "hp", "full", "gold", "node", "rope", "back", "hits": {}, "hurt" }
var toys: Array = []
## { "p", "v", "gold", "t", "tint", "turn" }
var sweets: Array = []
var pile: MultiMesh
var now := 0.0
## On Parade: how far round the rail has gone, how fast, which way, and when it turns
var round_a := 0.0
var round_v := 0.0
var round_way := 1.0
var turn_in := 14.0
var trolleys: Array = []
## Sweet Factory: the machine, and when it spits next
var machine: Node3D
var spit_in := 6.0

func _init() -> void:
	mode = "points"
	points_goal = 22
	points_name = "SWEETS"
	kill_y = -7.0
	sea_y = -11.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 24, 38), Vector3(26, 12, 8), Vector3(8, 7, -22), Vector3(-22, 9, -4), Vector3(0, 11, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [9.0, 14.0]}

func arrange() -> void:
	points_goal = [22, 24, 22][layout]

func floor_y(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	for t in TIERS[layout]:
		if r < t[0]:
			return t[1]
	return 0.0

## Which way the belt runs at this place, nothing beside the belts.
func belt(x: float, z: float) -> Vector2:
	if layout != 2 or maxf(absf(x), absf(z)) < 3.6:
		return Vector2.ZERO
	if absf(x) < BELT_W:
		return Vector2(0, signf(z))
	return Vector2(signf(x), 0) if absf(z) < BELT_W else Vector2.ZERO

func build(k: Kit, _round) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("ffd9b0"), Color("ffc48c"), Mats.ORANGE)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.ORANGE)
	match layout:
		0: _square(k)
		1: _parade(k)
		2: _factory(k)
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 24)
		k.bunting(Vector3(s * 16.6, 8.6, -16.0), Vector3(s * 16.6, 8.6, 16.0), 2.2)
		k.balloon(Vector3(s * 24, 9, -8), [Mats.YELLOW, Mats.MINT][(s + 1) / 2])
		k.balloon(Vector3(s * 25, 8, 10), [Mats.BLUE, Mats.EDGE][(s + 1) / 2])
	pile = MultiMesh.new()
	pile.transform_format = MultiMesh.TRANSFORM_3D
	pile.use_colors = true
	pile.mesh = _sweet()
	pile.instance_count = MOST
	for i in MOST:
		_hide(i)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = pile
	mi.material_override = Mats.paint()
	mi.custom_aabb = AABB(Vector3(-HALF - 6, -8, -HALF - 6), Vector3(HALF + 6, 12, HALF + 6) * 2.0)
	k.root.add_child(mi)
	k.soft(mi)

func _square(k: Kit) -> void:
	k.cyl_plat(Vector3(0, 0.6, 0), 7.4, 1.2, Color("ffc9e3"), Color("ffe3f1"), Mats.EDGE, 48)
	k.cyl_plat(Vector3(0, 1.2, 0), 4.6, 2.4, Color("ffe08a"), Color("fff5c9"), Mats.YELLOW, 40)
	for i in 6:
		var a := TAU * i / 6.0 + TAU / 12.0
		_cane(k, Vector3(cos(a), 0, sin(a)) * 15.6, a, [Mats.RED, Mats.MINT, Mats.PURPLE][i % 3])
		var hook := Vector3(cos(a), 0, sin(a)) * 11.6 + Vector3(0, 6.5 + 0.3 * (i % 2), 0)
		_toy(k, hook, 1.0, i % 3, false)
	# the golden one hangs from a tall arch over the stage
	var arch := []
	for i in 45:
		var a := PI * i / 44.0
		arch.append([Mats.ball(0.66, 14), Transform3D(Basis(), Vector3(cos(a) * 16.0, 0.3 + sin(a) * 9.4, 0)), Mats.EDGE if i % 2 else Color("fffaf0")])
	k.overhead.append(k._mesh(Mats.toy_mesh(arch), Mats.paint()))
	k.solid(arch)
	_toy(k, Vector3(0, 9.0, 0), 1.55, 0, true)

## Eight of them on a round rail, the golden one among them. Pads throw you up to them.
func _parade(k: Kit) -> void:
	k.cyl_plat(Vector3(0, 0.6, 0), 4.6, 1.2, Color("ffc9e3"), Color("ffe3f1"), Mats.EDGE, 40)
	for i in 6:
		var a := TAU * i / 6.0 + TAU / 12.0
		_cane(k, Vector3(cos(a), 0, sin(a)) * 15.6, a, [Mats.RED, Mats.MINT, Mats.PURPLE][i % 3])
		var out := Vector2.from_angle(a - TAU / 12.0)
		k.bounce_pad(Vector3(out.x * 7.6, 0.05, out.y * 7.6), Vector2(3.0, 3.0), 13.0, out * 4.0, Mats.YELLOW if i % 2 else Mats.MINT)
	for i in 6:          # in pieces, so the camera can hide the one in its way
		var rail := World.prop("games", "rail")
		rail.position.y = 6.6
		rail.rotation.y = TAU * i / 6.0
		rail.set_meta("links", range(9).map(func(j): return AABB(Vector3(cos((j - 4) * TAU / 96.0), 0, sin((j - 4) * TAU / 96.0)) * RAIL, Vector3.ZERO).grow(0.7)))
		k.root.add_child(rail)
		k.soft(rail)
		k.overhead.append(rail)
	for i in 8:
		_toy(k, _on_rail(i), 1.35 if i == 0 else 1.0, i % 3, i == 0)
		var t := World.prop("games", "trolley")
		k.root.add_child(t)
		k.soft(t)
		trolleys.append(t)
	_ride(0.0, null)

func _on_rail(i: int) -> Vector3:
	var a := round_a + TAU * i / 8.0
	return Vector3(cos(a) * RAIL, 6.6, sin(a) * RAIL)

## The rail goes round. One whistle, it slows down, stops and goes the other way.
func _ride(dt: float, rnd) -> void:
	if rnd and rnd.phase == "play":
		turn_in -= dt
		if turn_in <= 0.0:
			turn_in = randf_range(11.0, 17.0)
			round_way = -round_way
			Sfx.play("whistle_m", null, 0.7, 0.0, 0.8)
			rnd.announce.emit("+THE PARADE TURNS ROUND!", Mats.YELLOW)
		round_v = move_toward(round_v, 0.21 * round_way, dt * 0.16)
	round_a += round_v * dt
	for i in 8:
		var at := _on_rail(i)
		toys[i].hook = at - Vector3(0, 0.45, 0)
		trolleys[i].position = at
		trolleys[i].rotation.y = -round_a - TAU * i / 8.0 + PI / 2.0

## The sweet machine in the middle, four belts that run from it to the edge, and a piñata in every corner.
func _factory(k: Kit) -> void:
	machine = World.prop("games", "sweet_machine")
	k.root.add_child(machine)
	var chutes := []
	for i in 4:
		chutes.append([Mats.tube(0.72, 0.72, 0.6, 18), Transform3D(Basis(Vector3.UP, i * PI / 2.0) * Basis(Vector3.BACK, PI / 2.0), Vector3(2.65, 1.05, 0).rotated(Vector3.UP, i * PI / 2.0))])
	k.solid(chutes + [[Mats.tube(1.64, 1.64, 0.5, 24), Transform3D(Basis(), Vector3(0, 5.68, 0))], [Mats.tube(0.42, 0.42, 0.6, 16), Transform3D(Basis(), Vector3(0, 6.7, 0))], [Mats.tube(3.02, 2.66, 0.6, 32), Transform3D(Basis(), Vector3(0, 0.3, 0))], [Mats.tube(2.62, 2.62, 1.5, 32), Transform3D(Basis(), Vector3(0, 1.3, 0))], [Mats.ball(2.35, 24), Transform3D(Basis(), Vector3(0, 3.7, 0))],
		[Mats.tube(1.6, 0.5, 0.9, 24), Transform3D(Basis(), Vector3(0, 6.0, 0))]], Transform3D.IDENTITY, true)
	for i in 4:
		var d := Vector2.DOWN.rotated(-i * PI / 2.0).round()
		var long := HALF - 3.4
		k.conveyor(Vector3(d.x, 0, d.y) * (3.4 + long / 2.0) + Vector3(0, -0.19, 0), Vector3(BELT_W * 2.0, 0.5, long) if d.x == 0.0 else Vector3(long, 0.5, BELT_W * 2.0), d, BELT, [Mats.BLUE, Mats.EDGE][i % 2])
		var a := TAU * i / 4.0 + TAU / 8.0
		_cane(k, Vector3(cos(a), 0, sin(a)) * 17.2, a, [Mats.RED, Mats.MINT, Mats.PURPLE, Mats.BLUE][i])
		_toy(k, Vector3(cos(a), 0, sin(a)) * 13.2 + Vector3(0, 6.5, 0), 1.0, i % 3, false)

## Every ten seconds the machine shakes and spits sweets onto all four belts.
func _work(dt: float, rnd) -> void:
	spit_in -= dt
	var shake := clampf(1.4 - spit_in, 0.0, 1.4) / 1.4
	machine.rotation = Vector3(sin(now * 37.0), 0, cos(now * 31.0)) * 0.012 * shake
	machine.scale = Vector3(1.0 + 0.02 * shake * sin(now * 26.0), 1.0 - 0.03 * shake * sin(now * 26.0), 1.0 + 0.02 * shake * sin(now * 26.0))
	if spit_in > 0.0:
		return
	spit_in = 10.0
	Sfx.play("burst", Vector3(0, 3, 0), 1.0, 0.05, 0.7)
	rnd.announce.emit("+SWEETS ON THE BELTS!", Mats.YELLOW)
	var many := clampi(roundi(rnd.alive_count() * 0.22), 2, 6)
	for i in 4:
		var d := Vector2.DOWN.rotated(i * PI / 2.0).round()
		Fx.puff(Vector3(d.x * 3.2, 1.1, d.y * 3.2), 8)
		for j in many:
			if sweets.size() >= MOST:
				sweets.pop_front()
			var v := d * randf_range(3.0, 9.0) + d.orthogonal() * randf_range(-1.6, 1.6)
			sweets.append({"p": Vector3(d.x * 3.3, 1.2, d.y * 3.3), "v": Vector3(v.x, randf_range(2.0, 6.5), v.y), "gold": j == 0 and i % 2 == int(now) % 2, "t": 0.0, "tint": [Color("ff5c9a"), Color("56b8ff"), Color("5be3a4"), Color("b48cff"), Color("ff9550")].pick_random(), "turn": randf() * TAU})

func _hide(i: int) -> void:
	pile.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), Vector3(0, -30, 0)))
	pile.set_instance_color(i, Color.WHITE)

## A lamp post in the shape of a candy cane that leans over the square.
func _cane(k: Kit, foot: Vector3, a: float, c: Color) -> void:
	var back := Vector3(cos(a), 0, sin(a))
	var parts := [[Mats.tube(0.85, 0.7, 0.4, 20), Transform3D(Basis(), foot + Vector3(0, 0.2, 0)), Mats.YELLOW]]
	for i in 11:
		parts.append([Mats.tube(0.3, 0.3, 0.56, 14), Transform3D(Basis(), foot + Vector3(0, 0.6 + i * 0.56, 0)), c if i % 2 else Color("fffaf0")])
	for i in 11:
		var b := PI * i / 10.0
		var at := foot - back * (2.0 - cos(b) * 2.0) + Vector3(0, 6.7 + sin(b) * 1.5, 0)
		parts.append([Mats.ball(0.32, 12), Transform3D(Basis(), at), c if i % 2 else Color("fffaf0")])
	parts.append([Mats.ball(0.4, 12), Transform3D(Basis(), foot - back * 4.0 + Vector3(0, 6.6, 0)), Mats.YELLOW])
	k.overhead.append(k._mesh(Mats.toy_mesh(parts), Mats.paint()))
	k.solid(parts, Transform3D.IDENTITY, false, 0.6)

func _toy(k: Kit, hook: Vector3, r: float, kind: int, gold: bool) -> void:
	var g := Node3D.new()
	var what: String = "pinata_gold" if gold else ["pinata_star", "pinata_fish", "pinata_sun"][kind]
	k.toy(what, Vector3.ZERO, Color.WHITE, g).scale = Vector3.ONE * r
	var loose := k.toy(what + "_l", Vector3.ZERO, Color.WHITE, g)          # fringes and fins are only paper
	loose.scale = Vector3.ONE * r
	k.soft(loose)
	var rope := k._mesh(Mats.tube(0.045, 0.045, 1.0, 6), Mats.mat(Color("fffaf0"), 0.8))
	k.soft(rope)
	var no := toys.size()
	var full := 16 if gold else 6
	var d := {"hook": hook, "len": ROPE, "drop": 1.0, "o": Vector2.ZERO, "v": Vector2(randf_range(-2, 2), randf_range(-2, 2)), "r": r, "hp": full, "full": full, "gold": gold, "node": g, "rope": rope, "back": 0.0, "hits": {}, "hurt": 0.0, "turn": randf() * TAU}
	toys.append(d)
	var ball := SphereShape3D.new()
	ball.radius = r
	d.top = {"bounce": 9.0, "push": Vector2.ZERO, "off": hook, "climb": false}          # nobody stands on a piñata
	d.body = k.mover(g, [{"shape": ball}], func(_t: float) -> Transform3D: return _hang(no), {}, d.top)

## Where a piñata hangs right now.
func _hang(no: int) -> Transform3D:
	var d: Dictionary = toys[no]
	if d.back > 0.0:
		return Transform3D(Basis(), Vector3(0, -40, 0))
	var long: float = lerpf(0.4, d.len, d.drop)
	var o: Vector2 = d.o * long
	var at: Vector3 = d.hook + Vector3(o.x, -sqrt(maxf(0.05, long * long - o.length_squared())), o.y)
	var lean := Basis(Quaternion(Vector3.UP, (d.hook - at).normalized()))
	return Transform3D(lean * Basis(Vector3.UP, d.turn), at)

static func _sweet() -> ArrayMesh:
	var parts := [[Mats.ball(0.24, 12), Transform3D(Basis.from_scale(Vector3(1.2, 1, 1)), Vector3.ZERO), Color.WHITE]]
	for s in [-1.0, 1.0]:
		parts.append([Mats.tube(0.03, 0.2, 0.24, 8), Transform3D(Basis(Vector3.BACK, -s * PI / 2.0), Vector3(s * 0.36, 0, 0)), Color("fff3fa")])
	return Mats.toy_mesh(parts)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		out.append({"pos": Vector3(cos(a) * 14.2, 1.2, sin(a) * 14.2), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

# ---------------------------------------------------------------- the game

func update(_t: float, dt: float, rnd) -> void:
	now += dt
	if layout == 1:
		_ride(dt, rnd)
	elif layout == 2 and rnd.phase == "play":
		_work(dt, rnd)
	for i in toys.size():
		_swing(toys[i], i, dt, rnd)
	_fly(dt, rnd)

func _swing(d: Dictionary, no: int, dt: float, rnd) -> void:
	if d.back > 0.0:
		d.back -= dt
		if d.back <= 0.0:
			d.back = 0.0
			d.drop = 0.0
			d.hp = d.full
			d.o = Vector2.ZERO
			d.v = Vector2(randf_range(-1, 1), randf_range(-1, 1))
			Sfx.play("pop", d.hook, 0.4, 0.05, 1.5)
		else:
			d.node.visible = false
			d.rope.visible = false
			return
	d.node.visible = true
	d.rope.visible = true
	d.drop = minf(1.0, d.drop + dt * 1.1)
	d.body.collision_layer = Kit.L_OBST if d.drop > 0.1 else 0
	# a pendulum: pulled back to the middle, and a breath of wind so it never hangs still
	var wind := Vector2(sin(now * 1.3 + no * 2.1), cos(now * 1.1 + no * 1.7)) * 0.35
	d.v += (-d.o * 7.0 - d.v * 0.75 + wind) * dt
	d.o = (d.o + d.v * dt).limit_length(0.86)
	d.turn += dt * (0.5 + d.v.length() * 0.7)
	d.hurt = maxf(0.0, d.hurt - dt * 5.0)
	var xf := _hang(no)
	var at := xf.origin
	d.top.off = at
	var puff: float = 1.0 + 0.16 * d.hurt
	d.node.scale = Vector3(puff, 2.0 - puff, puff)
	var line: Vector3 = d.hook - at
	d.rope.transform = Transform3D(Basis(Quaternion(Vector3.UP, line.normalized())) * Basis.from_scale(Vector3(1, line.length(), 1)), (d.hook + at) / 2.0)
	if rnd.phase != "play" or d.drop < 0.95:
		return
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or c.state == "tumble" or now < d.hits.get(c, 0.0):
			continue
		var off: Vector3 = at - c.global_position
		# measured from the head to the feet, not from the middle of the racer only
		off.y -= clampf(off.y, -0.45, 0.45)
		if off.length() > d.r + 0.62:
			continue
		d.hits[c] = now + 0.45
		_hit(d, at, c, rnd)
		if d.back > 0.0:
			return

func _hit(d: Dictionary, at: Vector3, c: Contestant, rnd) -> void:
	var push := Vector2(at.x - c.global_position.x, at.z - c.global_position.z)
	push = push.normalized() if push.length() > 0.1 else Vector2.from_angle(randf() * TAU)
	var dive: bool = c.state == "dive"
	d.v += push * (3.4 if dive else 2.2) / (1.6 if d.gold else 1.0)
	d.hurt = 1.0
	d.hp -= 2 if dive else 1
	c.linear_velocity = Vector3(-push.x * 4.5, maxf(c.linear_velocity.y, 3.0), -push.y * 4.5)
	c.model.kick(-3.0)
	Fx.crumbs(at - Vector3(push.x, 0.2, push.y) * d.r, [Mats.EDGE, Mats.YELLOW, Mats.BLUE].pick_random())
	Sfx.play("paper", at, 1.0 if c == rnd.watch else 0.45, 0.1, 0.8 if d.gold else 1.0)
	if c == rnd.watch:
		rnd.jolt("hit", 0.55 if dive else 0.35)
	if d.hp > 0:
		# every hit shakes something loose
		_toss(at, 1, 0)
		return
	_toss(at, 24 if d.gold else 10, 4 if d.gold else 1)
	Fx.confetti(at, 50 if d.gold else 26, 5.0)
	Fx.ring(at, Color("fff4fb"), 5.0, 0.3)
	Sfx.play("burst", at, 1.0, 0.08, 0.8 if d.gold else 1.0)
	if rnd.watch and rnd.watch.global_position.distance_to(at) < 9.0:
		rnd.jolt("land", 0.8)
	if d.gold:
		rnd.announce.emit("SWEETS!", Mats.YELLOW)
	d.back = 9.0 if d.gold else 4.5
	d.body.collision_layer = 0          # it is taken away in one step and must not drag anybody along
	d.hits = {}

func _toss(at: Vector3, n: int, gold: int) -> void:
	for i in n:
		if sweets.size() >= MOST:
			sweets.pop_front()
		var a := randf() * TAU
		var far := randf_range(1.5, 6.0) if n > 1 else randf_range(1.0, 2.5)
		sweets.append({"p": at, "v": Vector3(cos(a) * far, randf_range(3.0, 9.0), sin(a) * far), "gold": i < gold, "t": 0.0, "tint": [Color("ff5c9a"), Color("56b8ff"), Color("5be3a4"), Color("b48cff"), Color("ff9550")].pick_random(), "turn": randf() * TAU})

func _fly(dt: float, rnd) -> void:
	var live: Array = rnd.contestants.filter(func(c): return not c.hidden_out and c.status == "active" and c.fall_t == 0.0)
	var keep := []
	for s in sweets:
		s.t += dt
		var rest: float = floor_y(s.p.x, s.p.z) + 0.3
		if absf(s.p.x) > HALF or absf(s.p.z) > HALF:
			rest = -20.0
		if s.v != Vector3.ZERO:
			s.v.y -= 24.0 * dt
			s.p += s.v * dt
			if s.p.y < rest and s.v.y < 0.0:
				if s.p.y < rest - 1.0 and rest > 0.0 and s.p.y > -0.5:
					s.v = Vector3(-s.v.x, s.v.y, -s.v.z) * 0.5          # ran into the side of the stage
				else:
					s.p.y = rest
					s.v = Vector3(s.v.x * 0.55, -s.v.y * 0.42, s.v.z * 0.55) if s.v.y < -2.0 else Vector3.ZERO
		elif layout == 2:
			# on a belt it rides along, and over the edge
			var d := belt(s.p.x, s.p.z)
			s.p += Vector3(d.x, 0, d.y) * BELT * dt
			if rest < 0.0:
				s.v = Vector3(d.x, 0.1, d.y) * BELT
		if s.t > LIFE or s.p.y < -9.0:
			continue
		var taken := false
		if s.t > 0.35 and rnd.phase == "play":
			for c in live:
				var off: Vector3 = c.global_position - s.p
				if absf(off.y) < 1.5 and Vector2(off.x, off.z).length() < 0.95:
					rnd.add_points(c, 3 if s.gold else 1)
					Sfx.play("chime" if s.gold else "sweet", s.p, 0.8 if c == rnd.watch else 0.25, 0.08)
					Fx.ring(s.p, Color("ffd23f") if s.gold else s.tint, 1.2, 0.2)
					taken = true
					break
		if not taken:
			keep.append(s)
	sweets = keep
	for i in MOST:
		if i >= sweets.size():
			_hide(i)
			continue
		var s: Dictionary = sweets[i]
		var size := (1.5 if s.gold else 1.12) * (1.0 if s.t < LIFE - 2.0 or int(s.t * 8.0) % 2 == 0 else 0.55)
		pile.set_instance_transform(i, Transform3D(Basis(Vector3.UP, s.turn + s.t * 1.6).rotated(Vector3.RIGHT, 0.0 if s.v == Vector3.ZERO else s.t * 9.0).scaled(Vector3.ONE * size), s.p + Vector3(0, 0.08 * sin(s.t * 4.0 + s.turn), 0)))
		pile.set_instance_color(i, Color("ffd02e") if s.gold else s.tint)

# ---------------------------------------------------------------- the bots

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think and b.memo.hold <= 0.0 or not b.memo.has("goal"):
		b.memo.hold = randf_range(0.35, 0.8)
		var best := INF
		b.memo.goal = Vector3.ZERO
		b.memo.toy = -1
		for s in sweets:
			if s.t < 0.25 or s.p.y < 0.0:
				continue
			var d := belt(s.p.x, s.p.z)
			if d != Vector2.ZERO:
				# where will it be by the time I am there?
				var then: Vector3 = s.p + Vector3(d.x, 0, d.y) * BELT * minf(2.5, p.distance_to(s.p) / 7.0)
				if maxf(absf(then.x), absf(then.z)) > HALF - 0.6:
					continue
				var way: float = p.distance_to(then) * (0.6 if s.gold else 1.0) + randf() * 5.0 * (1.1 - b.p.skill)
				if way < best:
					best = way
					b.memo.goal = then
				continue
			var far: float = p.distance_to(s.p) * (0.6 if s.gold else 1.0) + randf() * 5.0 * (1.1 - b.p.skill) + absf(s.p.y - p.y) * 1.2
			if far < best:
				best = far
				b.memo.goal = s.p
		for i in toys.size():
			var d: Dictionary = toys[i]
			if d.back > 0.0:
				continue
			var at := _hang(i).origin
			var far: float = Vector2(at.x - p.x, at.z - p.z).length() + 3.0 + 3.0 * d.hp / d.full + (2.0 if d.gold else 0.0) + randf() * 3.0
			if far < best:
				best = far
				b.memo.goal = at
				b.memo.toy = i
	var goal: Vector3 = b.memo.goal
	if b.memo.toy >= 0:
		goal = _hang(b.memo.toy).origin
		if layout == 1:
			goal += Vector3(-goal.z, 0, goal.x) * round_v * clampf(p.distance_to(goal) / 9.0, 0.0, 1.2)
	elif layout == 2:
		# round the machine
		var me := Vector2(p.x, p.z)
		var way := Vector2(goal.x, goal.z) - me
		var k := clampf(-me.dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		var near := me + way * k
		if k > 0.0 and k < 1.0 and near.length() < MACHINE + 0.6:
			near = (near.normalized() if near.length() > 0.05 else way.orthogonal().normalized()) * (MACHINE + 1.6)
			goal = Vector3(near.x, goal.y, near.y)
	var off := Vector2(goal.x - p.x, goal.z - p.z)
	var m: Vector2 = off.normalized() * b.p.speed if off.length() > 0.4 else Vector2.ZERO
	var dir := off.normalized()
	if b.memo.toy >= 0 and goal.y > -5.0:
		if off.length() < 2.9 and c.grounded and think and randf() < 0.55:
			b.jump()
		elif not c.grounded and off.length() < 2.6 and c.linear_velocity.y < 6.0 and think and randf() < 0.2 + b.p.dive * 0.4:
			c.input.dive = true
	# up the steps of the stage
	var ahead := p + Vector3(dir.x, 0, dir.y) * 1.1
	if c.grounded and floor_y(ahead.x, ahead.z) > p.y - 0.85 + 0.4 and off.length() > 1.0:
		b.jump()
	# around the posts
	var posts := 4 if layout == 2 else 6
	for i in posts:
		var a := TAU * (i + 0.5) / posts
		var post := Vector2(cos(a), sin(a)) * (17.2 if layout == 2 else 15.6) - Vector2(p.x, p.z)
		if post.length() < 1.7 and post.dot(m) > 0.0:
			m = post.orthogonal().normalized() * signf(post.orthogonal().dot(m) + 0.001) * m.length()
	if think:
		b.hop(m, t)
	return m
