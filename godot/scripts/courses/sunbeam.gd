extends Course
## Survival: a freezing night. Racers keep warm in the sunbeams that wander over the ice. A crowded beam warms less,
## so it pays to look for one with room, or to push somebody out. No warmth left means ice cube.
## Layouts: a round pond, seven islands the beams wander between, and a round track with the beams running along it.

const R := 16.0
const START := 72.0
const LOSS := 7.5
const GAIN := 24.0
const FAR := 11.2                 # from the island in the middle to the six others
const BIG := 5.4
const SMALL := 4.7
const TOWER := 6.8                # the lantern in the middle of the track
const LANE := 11.5                # where the beams run
const BANKS := [[0.35, 9.2], [1.75, 13.7], [2.75, 9.2], [3.9, 13.7], [5.2, 9.2]]        # angle and distance of the snow banks

var warmth := {}
var beams: Array = []             # { "p", "v", "r", "goal", "node", "disc", "ph", "on", "count" }
var cubes: Array = []
var flakes := {}                  # racer -> snowflake over its head
var time := 0.0
var play := 0.0
var beep := 0.0
var isles: Array = []             # places of the islands (Vector2), the middle one first
var course_way := 1.0             # which way round the beams run
var turn_t := 13.0

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -9.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 23, 33), Vector3(25, 12, 4), Vector3(0, 9, -26), Vector3(-22, 9, 0), Vector3(0, 10, 24)]
	finish_area = {"x": [-6.0, 6.0], "z": [-6.0, 6.0]}

func arrange() -> void:
	if layout == 1:
		isles = [Vector2.ZERO]
		for i in 6:
			isles.append(Vector2.from_angle(TAU * i / 6.0 + 0.26) * FAR)
		finish_area = {"x": [-4.0, 4.0], "z": [-4.0, 4.0]}
	elif layout == 2:
		finish_area = {"x": [-4.0, 4.0], "z": [9.0, 14.0]}

static func size_of(isle: int) -> float:
	return BIG if isle == 0 else SMALL

func build(k: Kit, rnd) -> void:
	if layout == 1:
		_isles(k)
	else:
		_pond(k)
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -3, s * (R + 9)), 0.0 if s < 0 else PI, 22)
	for i in 4:
		_beam(k, i)
	for c in rnd.contestants:
		warmth[c] = START
	for c in rnd.contestants:
		var l := Label3D.new()
		l.text = "*"
		l.font = Kit.title_font
		l.font_size = 190
		l.pixel_size = 0.006
		l.outline_size = 34
		l.outline_modulate = Color("1f3d7a")
		l.modulate = Color("bfe9ff")
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.visible = false
		k.root.add_child(l)
		flakes[c] = l
	for i in 10:
		var n := k._mesh(Mats.rbox(Vector3(1.5, 1.9, 1.5), 0.22), _ice())
		n.visible = false
		cubes.append({"node": n, "t": 9.0, "p": Vector3.ZERO})

## Islands of ice on frozen pillars, a jump apart.
func _isles(k: Kit) -> void:
	var ice := k._surface_body({"slip": 0.75})
	for i in isles.size():
		var p := Vector3(isles[i].x, 0, isles[i].y)
		var what: String = "floe_big" if i == 0 else ("floe_a" if i % 2 else "floe_b")
		k.toy(what, p, Color.WHITE, null, World.pick("arenas", what)).rotation.y = i * 1.9
		var cyl := CylinderShape3D.new()
		cyl.radius = size_of(i)
		cyl.height = 0.6
		k._add_shape(ice, cyl, Transform3D(Basis(), p - Vector3(0, 0.3, 0)))
		var pts := PackedVector3Array()
		for y in [[0.96, -0.5], [0.62, -2.1], [0.3, -2.75]]:
			for j in 14:
				pts.append(Vector3(cos(TAU * j / 14.0) * y[0] * size_of(i), y[1], sin(TAU * j / 14.0) * y[0] * size_of(i)))
		var under := ConvexPolygonShape3D.new()
		under.points = pts
		k._add_shape(k.statics, under, Transform3D(Basis(), p))
		k.pillar(p, 1.7 if i == 0 else 1.4, -2.6, -20, Color("7fb2f0"))

func _pond(k: Kit) -> void:
	# frozen pond with a snowy rim
	k._mesh(Mats.tube(R, R, 0.6, 56), Mats.mat(Color("7fb0ee"), 0.12), Transform3D(Basis(), Vector3(0, -0.3, 0)))
	k._mesh(Mats.tube(R * 0.72, R - 0.3, 2.6, 48), Mats.mat(Color("7fb2f0"), 0.4), Transform3D(Basis(), Vector3(0, -1.9, 0)))
	var ice := k._surface_body({"slip": 0.5})
	var cyl := CylinderShape3D.new()
	cyl.radius = R
	cyl.height = 1.2
	k._add_shape(ice, cyl, Transform3D(Basis(), Vector3(0, -0.6, 0)))
	k.pillar(Vector3.ZERO, 4.0, -3, -20, Color("7fb2f0"))
	var parts := []
	k.root.add_child(k.soft(World.prop("common", "snowbank")))
	# cracks and swirls in the ice
	for i in 26:
		var a := i * 2.4
		var r := 1.6 + i * 0.52
		parts.append([Mats.rbox(Vector3(1.5 + sin(i) * 0.6, 0.02, 0.09), 0.01), Transform3D(Basis(Vector3.UP, i * 1.3), Vector3(cos(a) * r, 0.012, sin(a) * r)), Color("a9cdf7")])
	# snow-covered trees on little drifts
	var drifts := []
	var trees := []
	for i in 7:
		var a := TAU * i / 7.0 + 0.3
		var p := Vector3(cos(a), 0, sin(a)) * (R + 4.0) + Vector3(0, -3.0, 0)
		drifts.append(World.at(p, a * 3.0, 0.30))
		trees.append(World.at(p + Vector3(0, 0.6, 0), a, 0.52 + 0.1 * sin(i * 2.0)))
	k.soft(World.copies("alps", "knoll_small", drifts, [Color.WHITE], k.root))
	k.soft(World.copies("alps", "pine_b", trees, [Color.WHITE], k.root))
	k._mesh(Mats.toy_mesh(parts), Mats.paint())
	if layout == 0:
		# three snowmen give cover from pushes, and something to run around
		for i in 3:
			_snowman(k, i, Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5)) * 8.6)
		return
	# the lantern in the middle, and banks of snow across the track
	k.toy("lantern", Vector3.ZERO, Color.WHITE, null, World.pick("arenas", "lantern"))
	var w := Color.WHITE
	var blocks := []
	# { radius below, radius above, from, to }: every step has a cap of snow, then the lamp room and its roof
	for q in [[6.81, 6.81, 0, 1.35], [6.5, 6.25, 1.35, 1.55], [6.43, 6.43, 1.5, 2.7], [6.1, 5.85, 2.7, 2.9], [5.44, 5.44, 2.8, 3.95], [5.1, 4.85, 3.95, 4.15], [4.35, 4.35, 4.0, 5.15], [4.0, 3.75, 5.15, 5.35], [3.22, 3.22, 5.2, 6.3], [2.85, 2.6, 6.3, 6.5],
			[1.85, 1.85, 6.3, 8.6], [2.5, 2.2, 8.5, 9.25], [2.2, 1.5, 9.25, 9.85], [1.5, 0.5, 9.85, 10.3], [0.4, 0.2, 10.2, 10.9]]:
		blocks.append([Mats.tube(q[0], q[1], q[3] - q[2], 40), Transform3D(Basis(), Vector3(0, (q[2] + q[3]) / 2.0, 0)), w])
	for i in 4:                       # the snow around the doors
		var turned := Basis(Vector3.UP, TAU * i / 4.0 + 0.4)
		blocks.append([Mats.tube(1.1, 1.1, 0.34, 24), Transform3D(turned * Basis(Vector3.RIGHT, PI / 2.0), turned * Vector3(0, 1.1, 6.76)), w])
	k.solid(blocks, Transform3D.IDENTITY, true)
	for q in BANKS:
		var at: Vector3 = Vector3(cos(q[0]), 0, sin(q[0])) * q[1]
		var xf := Transform3D(Basis(Vector3.UP, -q[0]), at)
		k.toy("bank", at, Color.WHITE, null, World.pick("arenas", "bank")).transform = xf
		k.solid([[Mats.rbox(Vector3(3.7, 0.72, 1.0), 0.3), Transform3D(Basis(), Vector3(0, 0.36, 0)), w]], xf)

static func _ice() -> StandardMaterial3D:
	var m := Mats.toy()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.62, 0.88, 1.0, 0.72)
	m.roughness = 0.08
	m.metallic_specular = 0.9
	return m

static func _warm() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1.0, 0.8, 0.36, 0.62)
	return m

func _snowman(k: Kit, i: int, p: Vector3) -> void:
	var w := Color.WHITE
	var parts := [[Mats.ball(1.05, 20), Transform3D(Basis(), Vector3(0, 0.75, 0)), w], [Mats.ball(0.72, 18), Transform3D(Basis(), Vector3(0, 2.0, 0)), w], [Mats.tube(0.78, 0.75, 0.42, 18), Transform3D(Basis(), Vector3(0, 1.49, 0)), w],
		[Mats.tube(0.14, 0.02, 0.62, 8), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 2.09, 0.92)), w]]
	for s in [-1.0, 1.0]:                          # mittens and the arms they sit on
		parts.append([Mats.ball(0.26, 12), Transform3D(Basis(), Vector3(s * 1.13, 0.93, 0.58)), w])
		parts.append([Mats.ball(0.27, 12), Transform3D(Basis(), Vector3(s * 0.94, 1.12, 0.32)), w])
	match i:
		0: parts += [[Mats.tube(0.65, 0.65, 0.13, 18), Transform3D(Basis(), Vector3(0, 2.575, 0)), w], [Mats.tube(0.44, 0.44, 0.60, 18), Transform3D(Basis(), Vector3(0, 2.86, 0)), w]]
		1: parts += [[Mats.ball(0.80, 18), Transform3D(Basis(Vector3.RIGHT, 0.236) * Basis.from_scale(Vector3(1, 0.68, 1)), Vector3(0, 2.38, 0)), w], [Mats.ball(0.26, 12), Transform3D(Basis(), Vector3(0, 3.09, -0.02)), w]]
		2: parts += [[Mats.tube(0.69, 0.46, 0.78, 18), Transform3D(Basis(Vector3.BACK, -0.09), Vector3(0.06, 2.88, 0)), w]]
	var body := World.prop("giants", ["snow_hat", "snow_bobble", "snow_bucket"][i])
	body.transform = Transform3D(Basis(Vector3.UP, atan2(p.x, p.z)), p)
	k.root.add_child(body)
	k.solid(parts, body.transform)

func _beam(k: Kit, i: int) -> void:
	var g := Node3D.new()
	k.root.add_child(g)
	var shaft := k._mesh(Mats.tube(1.0, 0.55, 22.0, 32), Mats.glow(Color(1.0, 0.78, 0.3, 0.14)), Transform3D(Basis(), Vector3(0, 11.0, 0)), g)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var disc := k._mesh(Mats.tube(1.0, 1.0, 0.02, 40), _warm(), Transform3D(Basis(), Vector3(0, 0.05, 0)), g)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := TorusMesh.new()
	rim.inner_radius = 0.955
	rim.outer_radius = 1.0
	rim.rings = 40
	rim.ring_segments = 5
	var edge := k._mesh(rim, Mats.mat(Mats.YELLOW, 0.4, 0.0, Mats.YELLOW, 0.9), Transform3D(Basis(), Vector3(0, 0.05, 0)), g)
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beams.append({"p": Vector2.from_angle(TAU * i / 4.0 + 0.8) * 8.0, "goal": Vector2.ZERO, "hold": 0.0, "r": 0.1, "node": g, "disc": disc, "edge": edge, "on": true, "count": 0, "isle": 1 + i, "a": TAU * i / 4.0 + 0.8, "ph": i * 1.7})
	var b: Dictionary = beams[-1]
	if layout == 1:
		b.isle = [0, 1, 3, 5][i]
		b.p = isles[b.isle]
		b.goal = b.p
	elif layout == 2:
		b.p = Vector2.from_angle(b.a) * LANE

func spawns(n: int) -> Array:
	if layout == 1:
		var out := []
		for i in n:
			var c: Vector2 = isles[i % 7]
			var a := TAU * (i / 7) / ceilf(n / 7.0) + i * 0.4
			out.append({"pos": Vector3(c.x + cos(a) * 2.7, 1.2, c.y + sin(a) * 2.7), "yaw": atan2(-cos(a), -sin(a))})
		out.shuffle()
		return out
	if layout == 2:
		var out := []
		for i in n:
			var a := TAU * i / n
			var r := 10.0 if i % 2 else 13.2
			out.append({"pos": Vector3(cos(a) * r, 1.4, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
		out.shuffle()
		return out
	return Course.ring_spawns(n, 1.2, 12.6)

## How many beams there are, and how big, for this many racers.
func wanted(alive: int) -> int:
	return clampi(ceili(alive / 8.0), 1, 4)

func update(t: float, dt: float, rnd) -> void:
	time = t
	var live: bool = rnd.phase == "play"
	if live:
		play += dt
	var alive: int = rnd.alive_count()
	var n := wanted(alive)
	var racers: Array = rnd.contestants.filter(func(c): return c.status == "active" and not c.hidden_out)
	if live and layout == 2:
		turn_t -= dt
		if turn_t <= 0.0:
			course_way = -course_way
			turn_t = randf_range(9.0, 15.0)
			Sfx.play("ding", null, 0.8)
	for i in beams.size():
		var b: Dictionary = beams[i]
		b.on = i < n
		var size := maxf(2.6, 4.6 - play * 0.024) if b.on else 0.0
		b.r = move_toward(b.r, size, dt * 2.2)
		b.node.visible = b.r > 0.12
		if live and layout == 1:
			_hop_isles(b, dt)
		elif live and layout == 2:
			# round and round, quicker and quicker; just after the bell they slow down and turn
			var pace := minf(5.4, 2.3 + play * 0.05)
			b.spin = move_toward(b.get("spin", 0.0), course_way * pace / LANE, dt * 0.5)
			b.a += b.spin * dt
			b.p = Vector2.from_angle(b.a) * (LANE + 1.5 * sin(play * 0.4 + b.ph))
			b.goal = Vector2.from_angle(b.a + b.spin * 0.8) * LANE
		elif live:
			b.hold -= dt
			if b.hold <= 0.0 or b.p.distance_to(b.goal) < 0.6:
				# far enough to make everybody run, and not on top of another beam
				b.hold = randf_range(3.5, 6.0)
				for tries in 8:
					b.goal = Vector2.from_angle(randf() * TAU) * randf_range(2.0, R - 4.6)
					if beams.all(func(o): return o == b or not o.on or o.goal.distance_to(b.goal) > 8.5):
						break
			b.p = b.p.move_toward(b.goal, dt * minf(4.6, 1.7 + play * 0.036))
		b.node.position = Vector3(b.p.x, 0, b.p.y)
		b.node.scale = Vector3(b.r, 1, b.r)
		if layout == 1:
			# no light on thin air: between two islands the bright spot is only as big as fits on the ice
			var fits: float = size_of(isle_at(b.p)) + 0.15 - b.p.distance_to(isles[isle_at(b.p)])
			var part := clampf(fits / maxf(b.r, 0.1), 0.001, 1.0)
			b.disc.visible = part > 0.05
			b.edge.visible = b.disc.visible
			b.disc.scale = Vector3(part, 1, part)
			b.edge.scale = b.disc.scale
		b.count = 0
		for c in racers:
			if inside(b, c.global_position):
				b.count += 1
	var room := capacity(alive)
	for c in racers:
		var rate := -LOSS - play * 0.05
		for b in beams:
			if b.on and inside(b, c.global_position):
				# the middle of a beam is warmer than its edge
				var out: float = Vector2(c.global_position.x, c.global_position.z).distance_to(b.p) / maxf(b.r, 0.1)
				rate = maxf(rate, GAIN * clampf(2.0 - float(b.count) / room + (0.55 - out) * 0.7, -0.26, 1.0))
		if live:
			warmth[c] = clampf(warmth[c] + rate * dt, 0.0, 100.0)
		var f: Label3D = flakes[c]
		f.visible = live and warmth[c] < 32.0
		if f.visible:
			f.position = c.global_position + Vector3(0, 1.9, 0)
			var s := 1.0 + 0.3 * absf(sin(t * lerpf(9.0, 3.0, warmth[c] / 32.0)))
			f.scale = Vector3(s, s, s)
			c.model.flop(sin(t * 40.0) * 0.14, 0.0)
	if live:
		var cold := racers.filter(func(c): return warmth[c] <= 0.0)
		for c in cold:
			if rnd.alive_count() > rnd.target:
				_freeze(c, rnd)
	for q in cubes:
		q.t += dt
		q.node.visible = q.t < 2.6
		if q.node.visible:
			var s := minf(1.0, q.t * 6.0) * (1.0 - smoothstep(1.7, 2.6, q.t))
			q.node.position = q.p + Vector3(0, 0.95 * s, 0)
			q.node.scale = Vector3(s, s, s) + Vector3.ONE * 0.001
	var w: Contestant = rnd.watch
	if live and w:
		var feel := "FREEZING"
		for b in beams:
			if b.on and inside(b, w.global_position):
				feel = "TOO CROWDED" if b.count > room * 1.6 else "WARMING UP"
		hud_text = "%s  %d%%   ·   %s" % [feel, roundi(warmth.get(w, 0.0)), rnd.alive_text()]
		beep -= dt
		if w.status == "active" and warmth[w] < 30.0 and beep <= 0.0:
			beep = lerpf(0.25, 0.8, warmth[w] / 30.0)
			Sfx.play("tick", null, 0.7, 0.0, 1.5)

## From one island to a neighbour nobody shines on, a rest there, and on.
func _hop_isles(b: Dictionary, dt: float) -> void:
	if b.p.distance_to(b.goal) > 0.05:
		b.p = b.p.move_toward(b.goal, dt * minf(5.0, 2.6 + play * 0.035))
		return
	b.hold -= dt
	if b.hold > 0.0:
		return
	b.hold = maxf(1.6, randf_range(3.4, 5.0) - play * 0.03)
	var free := next_to(b.isle).filter(func(i): return beams.all(func(o): return not o.on or o.isle != i))
	if free.size():
		b.isle = free.pick_random()
		b.goal = isles[b.isle]

## Islands one jump away.
func next_to(isle: int) -> Array:
	return range(1, 7) if isle == 0 else [0, (isle - 2 + 6) % 6 + 1, isle % 6 + 1]

func isle_at(p: Vector2) -> int:
	var best := 0
	for i in isles.size():
		if p.distance_to(isles[i]) < p.distance_to(isles[best]):
			best = i
	return best

## How many racers one beam keeps fully warm.
func capacity(alive: int) -> float:
	return maxf(1.3, alive * lerpf(0.62, 0.36, clampf(play / 52.0, 0.0, 1.0)) / wanted(alive))

func inside(b: Dictionary, p: Vector3) -> bool:
	return Vector2(p.x - b.p.x, p.z - b.p.y).length() < b.r + 0.25

func _freeze(c: Contestant, rnd) -> void:
	var q: Dictionary = cubes[0]
	for o in cubes:
		if o.t > q.t:
			q = o
	q.t = 0.0
	q.p = Vector3(c.global_position.x, maxf(0.0, c.global_position.y - 0.85), c.global_position.z)
	q.node.rotation.y = c.yaw
	Sfx.play("freeze", c.global_position, 1.0 if c == rnd.watch else 0.6)
	Fx.ring(c.global_position, Color("bfe9ff"), 3.4, 0.4)
	flakes[c].visible = false
	rnd.eliminate(c)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var me := Vector2(c.global_position.x, c.global_position.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think and b.memo.hold <= 0.0:
		b.memo.hold = randf_range(0.6, 1.8)
		var best := 0
		var cost := INF
		var room := capacity(b.round_ref.alive_count())
		for i in beams.size():
			if beams[i].on:
				if layout == 2:
					# along the track; a beam that comes this way is nearer than it looks
					var gap := wrapf(beams[i].a - me.angle(), -PI, PI)
					var kk: float = absf(gap) * LANE * (0.7 if gap * course_way < 0.0 else 1.25) + maxf(0.0, beams[i].count - room) * 3.0 * b.p.skill + randf() * 3.0
					if kk < cost:
						cost = kk
						best = i
					continue
				# clever racers count heads, the others run to the nearest light
				var k: float = me.distance_to(beams[i].p) + maxf(0.0, beams[i].count - room) * 3.0 * b.p.skill + randf() * 3.0
				if k < cost:
					cost = k
					best = i
		b.memo.beam = best
		b.memo.spot = Vector2.from_angle(randf() * TAU) * randf_range(0.0, 0.65)
	var i: int = b.memo.get("beam", 0)
	if not beams[i].on:
		i = 0
	var q: Dictionary = beams[i]
	var lead: Vector2 = (q.goal - q.p).limit_length(1.0) * 1.6 * b.p.skill
	var goal: Vector2 = q.p + lead + b.memo.get("spot", Vector2.ZERO) * q.r
	if layout == 1:
		return _over_isles(b, q, me, think)
	if layout == 2:
		return _round_track(b, goal, me, think)
	goal = goal.limit_length(R - 1.8)
	if think and c.grounded and inside(q, c.global_position) and q.count > capacity(b.round_ref.alive_count()) and randf() < 0.09 * b.p.aggression:
		for o in b.round_ref.contestants:
			if o != c and not c.is_mate(o) and not o.hidden_out and o.status == "active" and o.global_position.distance_to(c.global_position) < 2.4:
				var d := Vector2(o.global_position.x, o.global_position.z) - me
				if (me + d.normalized() * 3.5).length() < R - 2.0:
					c.input.dive = true
					return d.normalized()
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think and c.grounded and me.distance_to(goal) > 9.0 and warmth[c] < 25.0 and randf() < 0.05:
		c.input.dive = true
	# around the snowmen
	for s in 3:
		var a := TAU * s / 3.0 + 0.5
		var off := me - Vector2(cos(a), sin(a)) * 8.6
		if off.length() < 2.3 and m.dot(off) < 0.0:
			var side := off.orthogonal().normalized()
			return side * signf(side.dot(m) + 0.001) * m.length()
	return m

## From island to island: to the edge, a jump, and into the light.
func _over_isles(b, q: Dictionary, me: Vector2, think: bool) -> Vector2:
	var c: Contestant = b.c
	if play < b.memo.get_or_add("start", randf_range(0.1, 2.6)):
		return Vector2.ZERO                          # not everybody at the same gap at once
	var here := isle_at(me)
	var to: int = q.isle
	if here != to and not to in next_to(here):
		to = 0 if here != 0 else to                     # through the middle
	var mid: Vector2 = isles[here]
	if here == to:
		var edge := size_of(here) - 1.5
		var spot: Vector2 = mid + ((q.p - mid) + b.memo.get("spot", Vector2.ZERO) * q.r * 0.8).limit_length(edge)
		if not c.grounded:
			spot = mid
		if c.grounded and me.distance_to(mid) > size_of(here) - 1.0:
			return (mid - me).normalized()
		return b.seek(spot.x, spot.y, b.p.speed * 0.8)
	var way: Vector2 = (isles[to] - mid).normalized()
	var along := (me - mid).dot(way)
	var off := (me - mid).dot(way.orthogonal())
	var left := size_of(here) - along                 # floor in front of the feet
	if think and c.grounded:
		if left < 2.0:
			if left < 0.9 or Vector2(c.linear_velocity.x, c.linear_velocity.z).dot(way) > 3.0:
				b.jump()
		elif left < 4.2:
			# two in the air at one gap knock each other into the depth: wait here until it is free
			var gap: Vector2 = mid + way * (size_of(here) + 0.9)
			b.memo.busy = b.round_ref.contestants.any(func(o): return o != c and not o.hidden_out and o.status == "active" and o.global_position.y > -1.0 and Vector2(o.global_position.x, o.global_position.z).distance_to(gap) < (2.4 if not o.grounded else 1.0))
	if left > 2.0 and left < 4.2 and b.memo.get("busy", false):
		var back := left - 3.4
		return way * clampf(back * 0.8, -0.8, 0.5) - way.orthogonal() * clampf(off * 0.35, -0.7, 0.7)
	var m := way - way.orthogonal() * clampf(off * 0.35, -0.7, 0.7)
	return m.normalized() * b.p.speed

func _round_track(b, goal: Vector2, me: Vector2, think: bool) -> Vector2:
	var c: Contestant = b.c
	var gap := wrapf(goal.angle() - me.angle(), -PI, PI)
	var r := clampf(goal.length(), TOWER + 1.6, R - 1.8)
	var ahead := Vector2.from_angle(me.angle() + clampf(gap, -0.32, 0.32)) * lerpf(r, me.length(), minf(1.0, absf(gap)) * 0.5)
	var m: Vector2 = b.seek(ahead.x, ahead.y, b.p.speed) if absf(gap) < 0.3 else (ahead - me).normalized() * b.p.speed
	if think and c.grounded and m.length() > 0.2:
		for k in BANKS:
			var turn := wrapf(k[0] - me.angle(), -PI, PI)
			if turn * gap > 0.0 and absf(turn) * me.length() < 2.3 and absf(me.length() - k[1]) < 2.4:
				b.jump()
	return m
