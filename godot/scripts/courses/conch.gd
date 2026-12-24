extends Course
## Final: one golden conch. Whoever holds it earns a point a second, two on top of the hill. A dive takes it away.
## It blows everybody back when it is picked up, so each new owner gets a head start.

const R := 17.0
const MID := 9.0
const TOP := 3.7
const BLAST := 4.6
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

func _init() -> void:
	mode = "points"
	points_goal = 18
	points_name = "SECONDS"
	kill_y = -6.0
	sea_y = -9.0
	duration = 90.0
	custom_ai = true
	flyover = [Vector3(0, 25, 35), Vector3(27, 13, 4), Vector3(0, 10, -27), Vector3(-24, 9, 0), Vector3(0, 11, 26)]
	finish_area = {"x": [-3.0, 3.0], "z": [-3.0, 3.0]}

func build(k: Kit, _round) -> void:
	k.cyl_plat(Vector3(0, -0.6, 0), R, 1.2, Color("cfe3ff"), Color("b6d2ff"), Mats.PURPLE, 56)
	k.cyl_plat(Vector3(0, 0.75, 0), MID, 1.5, Color("ffe3f1"), Color("ffc9e3"), Mats.EDGE, 48)
	k.cyl_plat(Vector3(0, 2.25, 0), TOP, 1.5, Color("fff0b8"), Color("ffe07a"), Mats.ORANGE, 40)
	k.pillar(Vector3.ZERO, 5.0, -1.2, -20, Mats.PURPLE)
	k.floor_ring(Vector3(0, 3.02, 0), TOP - 0.7, 0.35, Color.WHITE)
	for i in 4:
		var a := TAU * i / 4.0 + PI / 4
		var d := Vector3(cos(a), 0, sin(a))
		k.bounce_pad(d * 13.6 + Vector3(0, 0.05, 0), Vector2(3.4, 3.4), 15.5, Vector2(-d.x, -d.z) * 5.5)
	# two big shells roll around the hill
	for i in 2:
		var g := Node3D.new()
		k.toy("beach_ball", Vector3.ZERO, Mats.RED, g).scale = Vector3.ONE * 1.15
		var sh := SphereShape3D.new()
		sh.radius = 1.15
		var motion := func(t: float) -> Transform3D:
			var a := t * 0.62 + PI * i
			return Transform3D(Basis(Vector3(cos(a), 0, sin(a)), t * 6.0), Vector3(cos(a) * 11.2, 1.15, sin(a) * 11.2))
		k.mover(g, [{"shape": sh}], motion, {"power": 9.0, "up": 0.5})
		k.add_hazard(motion, [{"c": Vector3.ZERO, "h": Vector3(1.2, 1.2, 1.2)}], Vector3.ZERO, R)
	k.sweeper(Vector3(0, 1.5, 0), MID - 0.6, 0.55, Callable(), 0.85, 0.0, 1, 0.34, Mats.ORANGE, 8.0, true, false, false)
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

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var r := 13.8 if n <= 12 or i % 2 else 15.6
		out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

func on_top(c) -> bool:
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
			var floor_y := 3.6 if far < TOP else (2.1 if far < MID else 0.6)
			if p.y < floor_y and v.y < 0.0 and far < R - 0.3:
				p.y = floor_y
				state = "rest"
				lost = 0.0
			elif p.y < -7.0:
				Fx.splash(Vector3(p.x, sea_y + 0.5, p.z))
				_home()
		"rest":
			lost += dt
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
			what = "%s   SLIPS IN %d" % ["HILLTOP x2" if on_top(who) else "RUN!", ceili(grip)]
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
			goal = Vector2.ZERO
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
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think and c.grounded:
		var feet := at.y - 0.85
		var r := me.length()
		# up a step when the way leads inwards
		if m.dot(me) < 0.0 and climb > feet + 0.6:
			if (feet < 1.0 and r < MID + 1.7 and r > MID) or (feet > 1.0 and feet < 2.6 and r < TOP + 1.7 and r > TOP):
				b.jump()
		b.hop(m, t)
	return m
