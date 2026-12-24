extends Course
## Survival: a freezing night. Racers keep warm in the sunbeams that wander over the ice. A crowded beam warms less,
## so it pays to look for one with room, or to push somebody out. No warmth left means ice cube.

const R := 16.0
const START := 72.0
const LOSS := 7.5
const GAIN := 24.0

var warmth := {}
var beams: Array = []             # { "p", "v", "r", "goal", "node", "disc", "ph", "on", "count" }
var cubes: Array = []
var flakes := {}                  # racer -> snowflake over its head
var time := 0.0
var play := 0.0
var beep := 0.0

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -9.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 23, 33), Vector3(25, 12, 4), Vector3(0, 9, -26), Vector3(-22, 9, 0), Vector3(0, 10, 24)]
	finish_area = {"x": [-6.0, 6.0], "z": [-6.0, 6.0]}

func build(k: Kit, rnd) -> void:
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
	# three snowmen give cover from pushes, and something to run around
	for i in 3:
		_snowman(k, i, Vector3(cos(TAU * i / 3.0 + 0.5), 0, sin(TAU * i / 3.0 + 0.5)) * 8.6)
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
	k._mesh(rim, Mats.mat(Mats.YELLOW, 0.4, 0.0, Mats.YELLOW, 0.9), Transform3D(Basis(), Vector3(0, 0.05, 0)), g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	beams.append({"p": Vector2.from_angle(TAU * i / 4.0 + 0.8) * 8.0, "goal": Vector2.ZERO, "hold": 0.0, "r": 0.1, "node": g, "disc": disc, "on": true, "count": 0})

func spawns(n: int) -> Array:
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
	for i in beams.size():
		var b: Dictionary = beams[i]
		b.on = i < n
		var size := maxf(2.6, 4.6 - play * 0.024) if b.on else 0.0
		b.r = move_toward(b.r, size, dt * 2.2)
		b.node.visible = b.r > 0.12
		if live:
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
		b.count = 0
		for c in racers:
			if inside(b, c.global_position):
				b.count += 1
	var room := capacity(alive)
	for c in racers:
		var rate := -LOSS - play * 0.05
		for b in beams:
			if b.on and inside(b, c.global_position):
				rate = maxf(rate, GAIN * clampf(2.0 - float(b.count) / room, -0.22, 1.0))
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
		hud_text = "%s  %d%%   ·   ALIVE  %d   ·   NEED  %d" % [feel, roundi(warmth.get(w, 0.0)), alive, rnd.target]
		beep -= dt
		if w.status == "active" and warmth[w] < 30.0 and beep <= 0.0:
			beep = lerpf(0.25, 0.8, warmth[w] / 30.0)
			Sfx.play("tick", null, 0.7, 0.0, 1.5)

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
	goal = goal.limit_length(R - 1.8)
	if think and c.grounded and inside(q, c.global_position) and q.count > capacity(b.round_ref.alive_count()) and randf() < 0.09 * b.p.aggression:
		for o in b.round_ref.contestants:
			if o != c and not o.hidden_out and o.status == "active" and o.global_position.distance_to(c.global_position) < 2.4:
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
