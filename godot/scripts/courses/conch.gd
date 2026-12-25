extends Course
## Final: one golden conch. Whoever holds it earns a point a second, two on top of the hill. A dive takes it away.
## It blows everybody back when it is picked up, so each new owner gets a head start. Three layouts, see Courses.LAYOUTS:
## a hill of three steps, the same hill with floors that turn, and two hills that take turns to count double.

const R := 17.0
const MID := 9.0
const TOP := 3.7
const BLAST := 4.6
const APART := 11.0                # two hills: so far is the middle of each from the middle of the island
const HILL := 6.4                 # and the radius of their lower step
const SHINE := 12.0               # so long one of them counts double
const GRIP := 6.0                 # so many seconds, then it slips away by itself

var state := "rest"               # rest (lying or hovering), fly, held
var who: Contestant
var p := Vector3(0, 4.0, 0)
var v := Vector3.ZERO
var lock := 0.0
var grip := 0.0
var no: Contestant
var no_t := 0.0
var held := {}
var tick := 0.0
var time := 0.0
var shell: Node3D
var beam: MeshInstance3D
var halo: MeshInstance3D
var lost := 0.0
var lit := 0                      # the hill that shines
var shine_t := SHINE
var lamp: MeshInstance3D
var crest: MeshInstance3D

func _init() -> void:
	mode = "points"
	points_goal = 15
	points_name = "SECONDS"
	kill_y = -6.0
	sea_y = -9.0
	duration = 90.0
	custom_ai = true
	flyover = [Vector3(0, 25, 35), Vector3(27, 13, 4), Vector3(0, 10, -27), Vector3(-24, 9, 0), Vector3(0, 11, 26)]
	finish_area = {"x": [-3.0, 3.0], "z": [-3.0, 3.0]}

func build(k: Kit, _round) -> void:
	match layout:
		1:
			_whirl(k)
		2:
			_twins(k)
		_:
			_steps(k)
	for i in 6:
		var a := TAU * i / 6.0 + 0.2
		k.balloon(Vector3(cos(a) * 25, 8 + i % 2, sin(a) * 25), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * (R + 9)), 0.0 if s < 0 else PI, 26)
	shell = Node3D.new()
	k.root.add_child(shell)
	k.soft(shell)
	var parts := []
	var gold := Color("ffc21f")
	for i in 15:
		# a coil that gets thinner towards the tip
		var u := i / 14.0
		var a := u * TAU * 1.9
		var r := 0.42 * (1.0 - u)
		parts.append([Mats.ball(lerpf(0.52, 0.1, u), 14), Transform3D(Basis(), Vector3(cos(a) * r, sin(a) * r, 0.35 - u * 1.25)), gold if i % 2 else gold.lightened(0.35)])
	parts.append([Mats.ball(0.46, 16), Transform3D(Basis.from_scale(Vector3(1.1, 0.8, 0.5)), Vector3(0.1, 0.1, 0.72)), Color("ff9ecb")])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, shell)
	k.worn(shell)
	beam = k._mesh(Mats.tube(0.7, 0.4, 16.0, 20), Mats.glow(Color(1.0, 0.8, 0.25, 0.22)))
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var ring := TorusMesh.new()
	ring.inner_radius = 0.82
	ring.outer_radius = 1.0
	ring.rings = 30
	ring.ring_segments = 6
	halo = k._mesh(ring, Mats.mat(Mats.YELLOW, 0.4, 0.0, Mats.YELLOW, 0.9))
	k.worn(halo)
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _steps(k: Kit) -> void:
	k.cyl_plat(Vector3(0, -0.6, 0), R, 1.2, Color("cfe3ff"), Color("b6d2ff"), Mats.PURPLE, 56)
	k.cyl_plat(Vector3(0, 0.75, 0), MID, 1.5, Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE, 48)
	k.cyl_plat(Vector3(0, 2.25, 0), TOP, 1.5, Color("fff0b8"), Color("ffe07a"), Mats.ORANGE, 40)
	k.pillar(Vector3.ZERO, 5.0, -1.2, -20, Mats.PURPLE)
	k.floor_ring(Vector3(0, 3.02, 0), TOP - 0.7, 0.35, Color.WHITE)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4
		var d := Vector3(cos(a), 0, sin(a))
		k.bounce_pad(d * 13.6 + Vector3(0, 0.05, 0), Vector2(3.4, 3.4), 15.5, Vector2(-d.x, -d.z) * 5.5)
	_rollers(k, 11.2, 0.62)
	k.sweeper(Vector3(0, 1.5, 0), MID - 0.6, 0.55, Callable(), 0.85, 0.0, 1, 0.34, Mats.ORANGE, 8.0, true, false, false)

## Two big balls roll around the hill.
func _rollers(k: Kit, far: float, speed: float) -> void:
	for i in 2:
		var g := Node3D.new()
		k.toy("beach_ball", Vector3.ZERO, Mats.RED, g).scale = Vector3.ONE * 1.15
		var sh := SphereShape3D.new()
		sh.radius = 1.15
		var motion := func(t: float) -> Transform3D:
			var a := t * speed + PI * i
			return Transform3D(Basis(Vector3(cos(a), 0, sin(a)), t * far * speed / 1.15), Vector3(cos(a) * far, 1.15, sin(a) * far))
		k.mover(g, [{"shape": sh}], motion, {"power": 9.0, "up": 0.5})
		k.add_hazard(motion, [{"c": Vector3.ZERO, "h": Vector3(1.2, 1.2, 1.2)}], Vector3.ZERO, R)

## The hill again, but its two lower floors turn against each other. Only the top stands still.
func _whirl(k: Kit) -> void:
	for f in [["whirl_out", 9.72, R, -1.2, 0.0, 0.17], ["whirl_in", 3.72, 9.5, 0.0, 1.5, -0.27]]:
		var g := Node3D.new()
		g.add_child(World.prop("finals", f[0]))
		# a ring of wedges: a round body with a hole
		var cols := []
		for i in 24:
			var pts := PackedVector3Array()
			for e in [0.0, 0.5, 1.0]:
				var a: float = TAU * (i + e) / 24.0
				for r in [f[1], f[2]]:
					for y in [f[3], f[4]]:
						pts.append(Vector3(cos(a) * r, y, sin(a) * r))
			var wedge := ConvexPolygonShape3D.new()
			wedge.points = pts
			cols.append({"shape": wedge})
		var speed: float = f[5]
		k.mover(g, cols, func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, speed * t), Vector3.ZERO))
	k.cyl_plat(Vector3(0, 1.0, 0), TOP, 4.0, Color("fff0b8"), Color("ffe07a"), Mats.ORANGE, 40)
	k.pillar(Vector3.ZERO, 5.0, -1.4, -20, Mats.PURPLE)
	# what one sees in the crack between the two floors
	var under := CylinderMesh.new()
	under.top_radius = 10.6
	under.bottom_radius = 9.0
	under.height = 0.5
	under.radial_segments = 64
	k._mesh(under, Mats.mat(Color("5f49b8"), 0.6), Transform3D(Basis(), Vector3(0, -0.55, 0)))
	k.floor_ring(Vector3(0, 3.02, 0), TOP - 0.7, 0.35, Color.WHITE)
	_rollers(k, 12.6, -0.42)
	k.sweeper(Vector3(0, 1.5, 0), MID - 0.5, 0.55, Callable(), 0.6, 0.0, 1, 0.34, Mats.ORANGE, 8.0, true, false, false)

## Middle of a hill.
static func hill(i: int) -> Vector3:
	return Vector3(-APART if i == 0 else APART, 0, 0) * 0.86

## Two hills on one island. One of them shines and counts double; the bell says when the light goes over to the other.
func _twins(k: Kit) -> void:
	k.cyl_plat(Vector3(0, -0.6, 0), R, 1.2, Color("cfe3ff"), Color("b6d2ff"), Mats.PURPLE, 56)
	k.pillar(Vector3.ZERO, 5.0, -1.2, -20, Mats.PURPLE)
	for i in 2:
		var at := hill(i)
		k.cyl_plat(at + Vector3(0, 0.75, 0), HILL, 1.5, Color("ffe3f1") if i else Color("d8ffef"), Color("ffc9e3") if i else Color("b5f5dc"), Mats.EDGE if i else Mats.MINT, 40)
		k.cyl_plat(at + Vector3(0, 2.25, 0), 3.0, 1.5, Color("fff0b8"), Color("ffe07a"), Mats.ORANGE, 32)
		k.floor_ring(at + Vector3(0, 3.02, 0), 2.4, 0.3, Color.WHITE)
	# a bridge from top to top, and pads that throw up to it from below
	k.plat(Vector3(0, 2.75, 0), Vector3(APART * 1.72 - 5.6, 0.5, 2.6), Color("e9e1ff"), Color("d4c6ff"), Mats.PURPLE, "stripe")
	for s in [-1.0, 1.0]:
		k.bounce_pad(Vector3(0, 0.05, s * 4.6), Vector2(3.4, 3.4), 15.5, Vector2(0, -s * 4.5))
		k.bounce_pad(Vector3(0, 0.05, s * 13.4), Vector2(3.4, 3.4), 15.5, Vector2(s, -s * 0.4) * 5.5)
	# a bar that sweeps the valley, under the bridge
	for s in [-1.0, 1.0]:
		k.sweeper(Vector3(0, 0, s * 9.0), 3.4, 0.6, Callable(), s * 1.3, 0.0, 2, 0.34, Mats.RED, 8.0, true, false, true, 1.8)
	lamp = k._mesh(Mats.tube(3.0, 2.0, 18.0, 28), Mats.glow(Color(1.0, 0.88, 0.45, 0.20)))
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.soft(lamp)
	var gold := TorusMesh.new()
	gold.inner_radius = 2.72
	gold.outer_radius = 3.12
	gold.rings = 40
	crest = k._mesh(gold, Mats.mat(Mats.YELLOW, 0.4, 0.0, Mats.YELLOW, 1.1))
	k.soft(crest)

## Height of the floor at a place. Whoever stands under the bridge asks for the floor without it.
func floor_at(x: float, z: float, bridge := true) -> float:
	if layout != 2:
		var far := Vector2(x, z).length()
		return 3.0 if far < TOP else (1.5 if far < MID else 0.0)
	var d := INF
	for i in 2:
		d = minf(d, Vector2(x - hill(i).x, z).length())
	return 3.0 if d < 3.0 or (bridge and absf(z) < 1.3 and absf(x) < hill(1).x) else (1.5 if d < HILL else 0.0)

func _shine(dt: float, t: float, rnd, live: bool) -> void:
	if live:
		shine_t -= dt
		if shine_t <= 0.0:
			shine_t = SHINE
			lit = 1 - lit
			Sfx.play("toll", null, 0.6, 0.02)
			Fx.ring(hill(lit) + Vector3(0, 3.2, 0), Mats.YELLOW, 7.0, 0.5)
			rnd.announce.emit("THE LIGHT CHANGES HILLS!", Mats.YELLOW)
	# it flickers before it goes
	var on := shine_t > 1.6 or fmod(shine_t, 0.32) < 0.18
	lamp.position = lamp.position.lerp(hill(lit) + Vector3(0, 11.6, 0), minf(1.0, dt * 6.0))
	lamp.visible = on
	crest.position = hill(lit) + Vector3(0, 3.06, 0)
	crest.visible = on
	crest.scale = Vector3(1, 0.5, 1) * (1.0 + 0.02 * sin(t * 6.0))

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var r := (13.8 if n <= 12 or i % 2 else 15.6) + (1.2 if layout == 2 else 0.0)
		if layout == 2:
			a = (0.27 + 0.46 * (i / 2) / maxf(1.0, (n - 1) / 2)) * PI + PI * (i % 2)          # not on the hills
			r = 11.0 if (i / 2) % 2 else 15.0
		out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

func on_top(c) -> bool:
	if layout == 2:
		return c.global_position.y > 3.2 and Vector2(c.global_position.x - hill(lit).x, c.global_position.z).length() < 3.3
	return c.global_position.y > 3.2 and Vector2(c.global_position.x, c.global_position.z).length() < TOP + 0.3

func take(c: Contestant, rnd) -> void:
	var old := who
	if old:
		old.speed_mul = 1.0
	who = c
	state = "held"
	lock = 1.25
	grip = GRIP
	c.speed_mul = 0.95
	if c.state == "dive":
		c.state = "normal"
	Sfx.play("conch", c.global_position, 1.0 if c == rnd.watch or old == rnd.watch else 0.7, 0.05)
	Fx.ring(c.global_position, Mats.YELLOW, BLAST * 2.0, 0.4)
	Fx.confetti(c.global_position + Vector3(0, 1, 0), 10, 2.0)
	for o in rnd.contestants:
		if o == c or c.is_mate(o) or o.hidden_out or o.status != "active":
			continue
		var d: Vector3 = o.global_position - c.global_position
		if d.length() < BLAST:
			d.y = 0.0
			o.hit_immune = 0.0
			o.knock((d.normalized() if d.length() > 0.1 else Vector3.BACK) * 8.5 + Vector3(0, 4.5, 0), o == old)
	if c == rnd.watch:
		rnd.jolt("bounce", 1.0)
		if c.is_player:
			rnd.announce.emit("YOU HAVE IT! RUN!", Mats.YELLOW)
	elif old and old == rnd.watch and old.is_player:
		rnd.announce.emit("STOLEN!", Mats.RED)

func drop(far := false) -> void:
	if who == null:
		return
	who.speed_mul = 1.0
	no = who
	no_t = 2.5 if far else 0.9
	p = who.global_position + Vector3(0, 1.4, 0)
	v = Vector3(randf_range(-4, 4), 8.0, randf_range(-4, 4))
	if far:
		# out of the hands and off to another part of the hill
		var to := Vector2.from_angle(randf() * TAU) * randf_range(4.5, 13.0)
		v = Vector3((to.x - p.x) / 1.15, 13.5, (to.y - p.z) / 1.15)
	who = null
	state = "fly"
	Sfx.play("ooh", null, 0.6)

func update(t: float, dt: float, rnd) -> void:
	time = t
	lock -= dt
	no_t -= dt
	var live: bool = rnd.phase == "play"
	if layout == 2:
		_shine(dt, t, rnd, live)
	if state == "held" and (who == null or who.hidden_out or who.status != "active" or who.fall_t > 0.0 or (who.state == "tumble" and lock <= 0.0)):
		if who and (who.hidden_out or who.fall_t > 0.0 or who.global_position.y < -1.0):
			who.speed_mul = 1.0
			who = null
			_home()
		else:
			drop()
	match state:
		"fly":
			v.y -= 24.0 * dt
			p += v * dt
			var far := Vector2(p.x, p.z).length()
			var floor_y := floor_at(p.x, p.z) + 0.6
			if p.y < floor_y and v.y < 0.0 and far < R - 0.3:
				p.y = floor_y
				state = "rest"
				lost = 0.0
			elif p.y < -7.0:
				Fx.splash(Vector3(p.x, sea_y + 0.5, p.z))
				_home()
		"rest":
			lost += dt
			if layout == 1 and p.y < 2.6:
				# it lies on a floor that turns
				p = p.rotated(Vector3.UP, (-0.27 if p.y > 1.0 else 0.17) * dt)
			if lost > 7.0 and p.distance_to(Vector3(0, 4.0, 0)) > 1.0:
				_home()
		"held":
			p = who.global_position + Vector3(0, 1.75 if who.look.get("hat", "none") == "none" else 2.1, 0)
			if live:
				_score(dt, rnd)
				grip -= dt
				if grip <= 0.0:
					if who == rnd.watch:
						rnd.announce.emit("IT SLIPPED AWAY!", Mats.ORANGE)
					Fx.puff(p, 8)
					Sfx.play("conch", p, 0.7, 0.0, 1.5)
					drop(true)
	if live and state != "held":
		for c in rnd.contestants:
			if c.hidden_out or c.status != "active" or c.state == "tumble" or (c == no and no_t > 0.0):
				continue
			if c.global_position.distance_to(p) < 1.45:
				take(c, rnd)
				break
	elif live and lock <= 0.0 and who:
		for c in rnd.contestants:
			if c == who or c.is_mate(who) or c.hidden_out or c.status != "active" or c.state != "dive":
				continue
			if c.global_position.distance_to(who.global_position) < 1.5:
				take(c, rnd)
				break
	shell.position = p + Vector3(0, 0.18 * sin(t * 3.0) if state == "rest" else 0.0, 0)
	# it wriggles more and more before it slips away
	var wriggle := 0.35 * (1.0 - grip / GRIP) if who else 0.0
	shell.rotation = Vector3(0.25 + wriggle * sin(t * 31.0), who.yaw if who else t * 1.8, wriggle * sin(t * 23.0))
	shell.scale = Vector3.ONE * (1.15 + 0.06 * sin(t * 6.0))
	beam.position = p + Vector3(0, 8.6, 0)
	beam.visible = who == null or who != rnd.watch
	halo.visible = who != null
	if who:
		halo.position = Vector3(p.x, who.shadow_y + 0.08, p.z)
		var r := 1.2 + 0.15 * sin(t * 7.0)
		halo.scale = Vector3(r, 0.5, r)
	if live and rnd.watch:
		var lead: int = (rnd.contestants.map(func(c): return c.score) if rnd.crews.is_empty() else rnd.crews.map(func(q): return q.score())).max()
		var what := "DIVE INTO THE HOLDER!" if state == "held" else "GET THE CONCH!"
		if who == rnd.watch:
			what = "%s   SLIPS IN %d" % ["HILLTOP x2" if on_top(who) else ("RUN!" if layout < 2 else "TO THE LIGHT!"), ceili(grip)]
		hud_text = "%s   ·   %s  %s   ·   BEST  %d" % [what, "YOU" if rnd.crews.is_empty() else "YOUR CREW", rnd.tally(), lead]

func _home() -> void:
	state = "fly"
	who = null
	p = Vector3(0, 15.0, 0)
	v = Vector3.ZERO
	no = null

func _score(dt: float, rnd) -> void:
	var c := who
	var was := int(held.get(c, 0.0))
	held[c] = held.get(c, 0.0) + dt * (2.0 if on_top(c) else 1.0)
	if int(held[c]) > was:
		if c == rnd.watch:
			Sfx.play("star", null, 0.55, 0.0, 1.0 + 0.04 * int(held[c]))
		c.score_t = rnd.play_time
		if int(held[c]) >= points_goal:
			c.score = points_goal - 1
			rnd.add_points(c, 1)
		else:
			c.score = int(held[c])

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var at := c.global_position
	var me := Vector2(at.x, at.z)
	var goal := Vector2.ZERO
	var climb := 0.0
	if who == c:
		# run from the others: every rival pushes, the rim pushes back, the top pulls when there is time
		var away := Vector2.ZERO
		var near := 99.0
		for o in b.round_ref.contestants:
			if o == c or c.is_mate(o) or o.hidden_out or o.status != "active":
				continue
			var d := me - Vector2(o.global_position.x, o.global_position.z)
			near = minf(near, d.length())
			away += d.normalized() * 14.0 / maxf(1.0, d.length_squared())
		if near > 6.0 - 2.0 * b.p.skill and b.p.skill > 0.3:
			goal = Vector2(hill(lit).x, 0) if layout == 2 else Vector2.ZERO
			climb = 3.0
			if on_top(c):
				return Vector2.ZERO
		else:
			away -= me.normalized() * pow(maxf(0.0, me.length() - 9.0) / 6.0, 2.0) * 1.6
			away += me.orthogonal().normalized() * 0.35 * (1.0 if c.cid % 2 else -1.0)
			goal = me + away.normalized() * 4.0
	elif c.is_mate(who):
		# a partner has it: stand between the two of them and the nearest rival
		var rival := Vector2.ZERO
		var near := 99.0
		for o in b.round_ref.contestants:
			if o == c or c.is_mate(o) or o.hidden_out or o.status != "active":
				continue
			var d: float = o.global_position.distance_to(who.global_position)
			if d < near:
				near = d
				rival = Vector2(o.global_position.x, o.global_position.z)
		goal = Vector2(p.x, p.z).lerp(rival, 0.6)
		climb = who.global_position.y - 0.85
		if think and near < 5.0 and me.distance_to(rival) < 3.0 and randf() < 0.12 + 0.2 * b.p.skill:
			c.input.dive = true
			return (rival - me).normalized()
	else:
		goal = Vector2(p.x, p.z)
		climb = p.y - 1.2 if state != "fly" else 0.0
		if who:
			goal += Vector2(who.linear_velocity.x, who.linear_velocity.z) * (0.1 + 0.3 * b.p.skill)
			climb = who.global_position.y - 0.85
			var d := goal - me
			if think and lock < 0.15 and d.length() < 3.3 and absf(who.global_position.y - at.y) < 1.9 and randf() < 0.16 + 0.3 * b.p.skill:
				c.input.dive = true
				return d.normalized()
	goal = goal.limit_length(R - 1.6)
	if layout == 2 and climb > 2.0 and at.y - 0.85 < 1.0:
		goal = _foot(me, goal)
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think and c.grounded:
		var feet := at.y - 0.85
		var r := me.length()
		if layout == 2:
			# up a step when there is one right ahead
			var step := floor_at(at.x + m.x * 1.7, at.z + m.y * 1.7, feet > 1.0)
			if climb > feet + 0.6 and step > feet + 0.6 and step < feet + 2.0:
				b.jump()
		elif m.dot(me) < 0.0 and climb > feet + 0.6:
			if (feet < 1.0 and r < MID + 1.7 and r > MID) or (feet > 1.0 and feet < 2.6 and r < TOP + 1.7 and r > TOP):
				b.jump()
		b.hop(m, t)
	return m

## Two hills, from below: the way up leads over the nearer side of the hill, never against the side of the bridge.
func _foot(me: Vector2, goal: Vector2) -> Vector2:
	if absf(me.x) < 3.8 and absf(me.y) < 2.4:
		return Vector2(me.x, 6.0 if me.y > 0.0 else -6.0)       # no room to jump under the bridge
	if absf(goal.x) > hill(1).x - 3.0:
		return goal
	return Vector2(hill(0).x if me.x < 0.0 else hill(1).x, 0.0)
