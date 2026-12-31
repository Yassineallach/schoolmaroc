extends Course
## Survival: low bars to jump, high bars that punish jumping, and they keep speeding up.
## Layouts: one round floor with both bars, four spinning tops that go under one by one, and a turning stage in a ring.

const TOP_R := 6.7                # the floor of a top
const TOP_AT := 9.75              # from the middle of the four to the middle of one
const TOP_BAR := 6.3
const STAGE_R := 5.9
const STAGE_H := 1.2
const INNER := 10.42              # the ring around the stage, and the outer one that falls away
const OUTER := 14.75
const WARN := 3.2                 # seconds a floor wobbles before it goes under

## Floors that go under: { "p", "at" (when, in seconds of play), "sink", "lean", "gone", "tint", "look", "ring" }
var parts: Array = []
var play := 0.0
var now := 0.0

static func low(t: float) -> float:
	return t + 0.0085 * t * t

## Runs after the low bar, now closer, now further, but never so close that nobody could pass both.
static func high(t: float) -> float:
	return low(t) + PI / 2 + 0.62 * sin(0.37 * t)

## The turn of the stage and its arms.
static func turn(t: float) -> float:
	return 0.62 * t + 0.0046 * t * t

## The bar of a top starts gently: nobody stands far from it.
static func own(t: float) -> float:
	return 0.8 * (t - 1.4 * (1.0 - exp(-t / 1.4))) + 0.0085 * t * t

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -10.0
	duration = 100.0
	custom_ai = true
	freeze_until_go = true
	flyover = [Vector3(0, 26, 34), Vector3(26, 14, 0), Vector3(0, 10, -24), Vector3(-20, 8, 0), Vector3(0, 10, 20)]
	finish_area = {"x": [-8.0, 8.0], "z": [-8.0, 8.0]}

func build(k: Kit, _round) -> void:
	[_plain, _tops, _stage][layout].call(k)
	k.bleachers(Vector3(0, -2, -22 - layout % 2 * 2), 0.0, 20)
	k.bleachers(Vector3(0, -2, 22 + layout % 2 * 2), PI, 20)
	var cols := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0"), Color("3ccf7a")]
	for i in 8:
		var a := TAU * i / 8.0
		k.mast(Vector3(cos(a) * (19 + layout % 2 * 2), 7 + i % 2, sin(a) * (19 + layout % 2 * 2)), cols[i % 4])

func _plain(k: Kit) -> void:
	k.cyl_plat(Vector3(0, -0.5, 0), 15.0, 1.0, Color("a8d8ff"), Color("a8d8ff"), Mats.BLUE, 48)
	for i in 3:
		k.floor_ring(Vector3(0, 0.01, 0), 4.0 + i * 4.5, 1.1, [Color("5146c4"), Color("ff3f86"), Color("ffc21f")][i])
	k.sweeper(Vector3.ZERO, 15.0, 0.55, low, 1.0, 0.0, 1, 0.38, Mats.RED, 4.5, true, false, true, 3.6)
	k.sweeper(Vector3.ZERO, 15.0, 2.5, high, 1.0, 0.0, 1, 0.5, Mats.HOT, 5.5, false, true, false)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.BLUE)

# ---------------------------------------------------------------- floors that go under

func _part(p: Vector3, at: float, tint: Color) -> Dictionary:
	var q := {"p": p, "at": at, "sink": 0.0, "lean": Vector2.ZERO, "gone": false, "tint": tint, "look": null, "said": false}
	parts.append(q)
	return q

static func _place(q: Dictionary) -> Transform3D:
	return Transform3D(Basis(Vector3(q.lean.x, 0, q.lean.y).normalized(), q.lean.length()) if q.lean.length() > 0.0001 else Basis(), q.p - Vector3(0, q.sink, 0))

func update(t: float, dt: float, rnd) -> void:
	now = t
	if rnd.phase == "play":
		play += dt
	for q in parts:
		var left: float = q.at - play
		q.gone = left < WARN
		if left >= WARN:
			continue
		if not q.said:
			q.said = true
			Sfx.play("horn", q.p, 0.8, 0.0, 1.25)
		if left > 0.0:
			var k := 1.0 - left / WARN
			q.lean = Vector2.from_angle(t * 7.0) * 0.045 * k
			_tint(q, Mats.RED if fmod(t, 0.44) < 0.22 else q.tint)
		else:
			if q.sink == 0.0:
				Sfx.play("splash", q.p, 1.0)
				_tint(q, q.tint)
			q.sink = minf(14.0, 1.2 * -left + 3.2 * left * left)
			q.lean = q.lean.normalized() * minf(0.3, 0.05 - left * 0.12)

static func _tint(q: Dictionary, c: Color) -> void:
	for i in q.look.mesh.get_surface_count():
		q.look.get_surface_override_material(i).set_shader_parameter("tint", c)

# ---------------------------------------------------------------- four tops

static func top_at(i: int) -> Vector3:
	return Vector3(cos(TAU * i / 4.0 + PI / 4.0), 0, sin(TAU * i / 4.0 + PI / 4.0)) * TOP_AT

func _tops(k: Kit) -> void:
	# one after the other round the square, so the ones that are left always lie side by side
	var first := randi() % 4
	var way := 1 if randf() < 0.5 else -1
	for i in 4:
		_top(k, i, [26.0, 42.0, 56.0, 9999.0][posmod((i - first) * way, 4)])
	# the mast between them carries the high bar over all four
	var post := 4.2
	k.toy("spin_post", Vector3(0, -1, 0), Mats.HOT, null, World.pulled("props", "spin_post", Vector3(0, post - 2.38, 0), Vector3(0, 0.3, 0), Vector3(0, 2.1, 0)))
	k.toy("spin_knob", Vector3(0, post - 1.0, 0), Mats.HOT)
	k._post(Vector3(0, post / 2.0 - 1.0, 0), 0.85, post)
	_bar(k, 16.4, 2.8, func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, -0.7 * t - 0.003 * t * t), Vector3.ZERO), Vector3.ZERO, false, 0.8, 0.0, 0.5, Mats.HOT, 5.5, [1.0])
	k.pillar(Vector3.ZERO, 1.5, -1.0, -22, Mats.PURPLE)
	# a springy cushion between them: it throws back whoever slides into the middle, and nobody can rest on it
	k.toy("cushion", Vector3.ZERO, Color.WHITE, null, World.pick("arenas", "cushion"))
	k.solid([[Mats.tube(2.35, 2.65, 1.9, 24), Transform3D(Basis(), Vector3(0, -0.5, 0)), Color.WHITE]], Transform3D.IDENTITY, true)

func _top(k: Kit, i: int, at: float) -> void:
	var q := _part(top_at(i), at, [Mats.BLUE, Mats.EDGE, Mats.MINT, Mats.ORANGE][i])
	var g := Node3D.new()
	q.look = k.toy("top", Vector3.ZERO, q.tint, g, World.pick("arenas", "top"))
	var floor_s := CylinderShape3D.new()
	floor_s.radius = TOP_R
	floor_s.height = 1.0
	var cone := PackedVector3Array()
	for y in [[6.2, -1.0], [3.9, -3.9], [0.9, -7.4]]:
		for j in 16:
			cone.append(Vector3(cos(TAU * j / 16.0) * y[0], y[1], sin(TAU * j / 16.0) * y[0]))
	var belly := ConvexPolygonShape3D.new()
	belly.points = cone
	# its post, short enough for the high bar to pass over
	var tall := 1.35
	k.toy("spin_post", Vector3.ZERO, Mats.RED, g, World.pulled("props", "spin_post", Vector3(0, tall - 2.38, 0), Vector3(0, 0.3, 0), Vector3(0, 2.1, 0)))
	k.toy("spin_knob", Vector3(0, tall, 0), Mats.RED, g).scale = Vector3(0.9, 0.62, 0.9)
	var post := CylinderShape3D.new()
	post.radius = 0.85
	post.height = tall + 0.4
	k.mover(g, [{"shape": floor_s, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}, {"shape": belly}, {"shape": post, "xf": Transform3D(Basis(), Vector3(0, post.height / 2.0, 0))}], func(_t: float) -> Transform3D: return _place(q))
	k.add_hazard(func(_t: float) -> Transform3D: return _place(q), [{"c": Vector3(0, tall / 2.0, 0), "h": Vector3(0.9, tall / 2.0, 0.9)}], q.p, 3.0).static = true
	# neighbours turn against each other
	var s := 1.0 if i % 2 else -1.0
	_bar(k, TOP_BAR, 0.55, func(t: float) -> Transform3D: return _place(q) * Transform3D(Basis(Vector3.UP, s * own(t) + i * 0.7), Vector3.ZERO), q.p, true, 0.0, 0.0, 0.36, Mats.RED, 2.4)

## One bar through the middle, or two arms from `from` outwards.
func _bar(k: Kit, long: float, height: float, motion: Callable, at: Vector3, jumpable: bool, from := 0.0, turned := 0.0, thick := 0.38, color := Mats.RED, power := 4.5, sides := [-1.0, 1.0]) -> void:
	var g := Node3D.new()
	var cols := []
	var boxes := []
	for side in ([0.0] if from == 0.0 else sides):
		var half := long if from == 0.0 else (long - from) / 2.0
		var out := Basis(Vector3.UP, turned) * Vector3(side * (from + half), 0, 0) + Vector3(0, height, 0)
		var xf := Transform3D(Basis(Vector3.UP, turned) * Basis(Vector3.FORWARD, PI / 2), out)
		k._mesh(Kit._bar(half, thick, color), Mats.puff(), xf, g)
		var cs := CapsuleShape3D.new()
		cs.radius = thick
		cs.height = half * 2.0
		cols.append({"shape": cs, "xf": xf})
		boxes.append({"c": out, "h": Vector3(half, thick, thick) if turned == 0.0 else Vector3(thick, thick, half)})
	if from == 0.0 or sides.size() == 1:
		var ring := k.toy("spin_ring", Vector3(0, height, 0), color, g)
		ring.scale.y = (thick + 0.10) / 0.36
	k.mover(g, cols, motion, {"power": power, "up": 0.55})
	k.add_hazard(motion, boxes, at, long + 2.0, jumpable, not jumpable)

# ---------------------------------------------------------------- turntable

func _stage(k: Kit) -> void:
	k.toy("ring_in", Vector3.ZERO, Color.WHITE, null, World.pick("arenas", "ring_in"))
	var inner := CylinderShape3D.new()
	inner.radius = INNER
	inner.height = 1.0
	k._add_shape(k.statics, inner, Transform3D(Basis(), Vector3(0, -0.5, 0)))
	k.pillar(Vector3.ZERO, 4.0, -3.0, -22, Mats.BLUE)
	# the outer ring: a circle of short pieces
	var q := _part(Vector3.ZERO, 28.0, Mats.EDGE)
	q.ring = true
	var g := Node3D.new()
	q.look = k.toy("ring_out", Vector3.ZERO, q.tint, g, World.pick("arenas", "ring_out"))
	var pieces := []
	var n := 28
	for i in n:
		var pts := PackedVector3Array()
		for j in 3:
			var a := TAU * (i + j / 2.0) / n
			for y in [0.0, -1.0]:
				pts.append(Vector3(cos(a) * OUTER, y, sin(a) * OUTER))
				if j != 1:
					pts.append(Vector3(cos(a) * (INNER + 0.12), y, sin(a) * (INNER + 0.12)))
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		pieces.append({"shape": sh})
	k.mover(g, pieces, func(_t: float) -> Transform3D: return _place(q))
	# the stage with its arms: two low ones, and two high ones a quarter turn on
	var st := Node3D.new()
	k.toy("stage", Vector3.ZERO, Color.WHITE, st, World.pick("arenas", "stage"))
	var body := CylinderShape3D.new()
	body.radius = STAGE_R + 0.17                              # up to its padded edge
	body.height = STAGE_H + 0.9
	var motion := func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn(t)), Vector3.ZERO)
	var cols := [{"shape": body, "xf": Transform3D(Basis(), Vector3(0, STAGE_H - body.height / 2.0, 0))}]
	for s in [-1.0, 1.0]:                                     # the posts that carry the high arms
		var post := CylinderShape3D.new()
		post.radius = 0.36
		post.height = 1.9
		var at := Transform3D(Basis(), Vector3(0, STAGE_H + 0.85, s * (STAGE_R - 0.5)))
		cols.append({"shape": post, "xf": at})
		var knob := SphereShape3D.new()
		knob.radius = 0.6
		cols.append({"shape": knob, "xf": Transform3D(Basis(), at.origin + Vector3(0, 0.72, 0))})
		k._mesh(Mats.tube(0.34, 0.40, 1.9, 16), Mats.stuff(Mats.PURPLE), at, st)
		k._mesh(Mats.ball(0.62, 18), Mats.stuff(Mats.YELLOW), Transform3D(Basis(), at.origin + Vector3(0, 0.72, 0)), st)
	k.mover(st, cols, motion)
	_bar(k, OUTER - 0.2, 0.55, motion, Vector3.ZERO, true, STAGE_R + 0.1)
	_bar(k, OUTER - 0.2, 2.75, motion, Vector3.ZERO, false, STAGE_R - 0.4, PI / 2.0, 0.5, Mats.HOT, 5.5)
	# a bar of its own on the stage, against the turn
	k.sweeper(Vector3(0, STAGE_H, 0), 4.7, 0.55, func(t: float) -> float: return -turn(t) * 0.8, 1.0, 0.4, 1, 0.34, Mats.ORANGE, 5.0, true, false, true, 2.2)

# ---------------------------------------------------------------- racers

func spawns(n: int) -> Array:
	if layout == 1:
		var out := []
		for i in n:
			var c := top_at(i % 4)
			# on both sides of the bar, not in its way
			var many := ceilf(n / 8.0)
			var a := (i % 4) * -0.7 + PI * (i / 4 % 2) + PI / 2.0 + ((i / 8) - (many - 1.0) / 2.0) * minf(0.62, 1.9 / many)
			out.append({"pos": c + Vector3(cos(a) * 4.3, 1.2, sin(a) * 4.3), "yaw": atan2(-cos(a), -sin(a))})
		out.shuffle()
		return out
	if layout == 2:
		var out := []
		for i in n:
			var a := TAU * i / n
			var r := 8.4 if i % 2 else 12.4
			out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
		out.shuffle()
		return out
	return Course.ring_spawns(n, 1.2, 11.0)

## Bots jump low bars, and slip more often the longer the round goes on.
func _hop(b, t: float) -> void:
	var c: Contestant = b.c
	var hv := Vector2(c.linear_velocity.x - c.ground_vel.x, c.linear_velocity.z - c.ground_vel.z)
	var hz: Dictionary = b.hazard_check(c.global_position, hv.normalized() if hv.length() > 0.3 else Vector2.ZERO, hv.length(), t)
	if hz.t >= 0.0 and hz.jumpable and c.grounded:
		var window: float = 0.24 + (randf() - 0.5) * (1.0 - b.p.skill) * 0.4
		if hz.t <= maxf(0.1, window) and not b.high_threat(c.global_position, t) and randf() > b.p.mistake * lerpf(0.25, 1.3, minf(1.0, play / 45.0)):
			b.jump()

func bot_think(b, _dt: float, t: float, think: bool) -> Vector2:
	if layout == 1:
		return _think_tops(b, t, think)
	var c: Contestant = b.c
	var p := c.global_position
	var r := Vector2(p.x, p.z).length()
	var up := layout == 2 and p.y > STAGE_H + 0.3 and r < STAGE_R + 0.5
	if think:
		b.retarget_t -= 0.1
		var lo := 2.5
		var hi := 12.5
		if layout == 2:
			lo = 7.0
			hi = 10.0 if parts[0].gone else 13.8
		var out: bool = r > hi or r < lo and not up
		if not (b.target is Vector2) or b.retarget_t <= 0.0 or out and b.retarget_t < 1.0:
			# stay near the current side so paths do not cross the slow, crowded centre
			var a := atan2(p.z, p.x) + randf_range(-1.0, 1.0)
			var rr: float = 4.0 + randf() * (9.0 - b.p.caution)
			if layout == 2:
				a = atan2(p.z, p.x) + randf_range(-0.5, 0.5)
				# now and then somebody bold climbs the stage
				var climb: bool = up or randf() < 0.16 * b.p.aggression + (0.12 if parts[0].gone else 0.0)
				rr = randf_range(2.4, 4.6) if climb else randf_range(lo + 0.7, hi - 0.9)
			b.target = Vector2(cos(a) * rr, sin(a) * rr)
			b.retarget_t = 1.5 + randf() * 3.0
		_hop(b, t)
		if layout == 2 and c.grounded and not up and b.target is Vector2 and b.target.length() < STAGE_R and r < STAGE_R + 1.7 and not b.high_threat(p, t):
			b.jump()
	if not (b.target is Vector2):
		return Vector2.ZERO
	var d: Vector2 = b.target - Vector2(p.x, p.z)
	if up:                       # the floor carries them round: only the distance to the middle counts
		d = Vector2(p.x, p.z).normalized() * (b.target.length() - r)
	if d.length() < 0.8:
		return Vector2.ZERO
	return d.normalized() * (0.55 if not (layout == 2 and parts[0].gone and r > INNER - 0.4) else 1.0)

func _think_tops(b, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	var here := 0
	for i in 4:
		if me.distance_to(Vector2(parts[i].p.x, parts[i].p.z)) < me.distance_to(Vector2(parts[here].p.x, parts[here].p.z)):
			here = i
	var mid := Vector2(parts[here].p.x, parts[here].p.z)
	if think:
		b.retarget_t -= 0.1
		if b.retarget_t <= 0.0 or not (b.target is Vector2):
			b.retarget_t = randf_range(1.2, 3.0)
			b.target = Vector2.from_angle((me - mid).angle() + randf_range(-0.9, 0.9)) * randf_range(2.4, 4.4)
			b.memo.erase("go")
			if not parts[here].gone and randf() < 0.05 and parts[(here + 1) % 4].at - play > 8.0:
				b.memo.go = (here + 1) % 4                # a change of scene
		if parts[here].gone and (not b.memo.has("go") or b.memo.go == here):
			var ways := [(here + 1) % 4, (here + 3) % 4].filter(func(i): return not parts[i].gone)
			if ways.is_empty():
				ways = [(here + 2) % 4]
			b.memo.go = ways.pick_random()
		_hop(b, t)
	if b.memo.has("go") and b.memo.go != here:
		# straight for the other top, and a jump where the floor ends
		var to := Vector2(parts[b.memo.go].p.x, parts[b.memo.go].p.z)
		var way := (to - mid).normalized()
		var off := (me - mid).dot(way.orthogonal())
		if think and c.grounded and (me - mid).dot(way) > TOP_R - 1.5 and not b.high_threat(p, t):
			b.jump()
		var post := (me - mid).length() < 1.9 and way.dot(me - mid) < 0.3
		return (way + way.orthogonal() * (clampf(-off * 0.4, -0.8, 0.8) if not post else signf(off + 0.01))).normalized()
	b.memo.erase("go")
	if not (b.target is Vector2):
		return Vector2.ZERO
	var d: Vector2 = mid + b.target - me
	return d.normalized() * 0.5 if d.length() > 0.7 else Vector2.ZERO
