extends Course
## Tag: ticking clams sit on a few heads. Touch somebody to pass yours on. When the time is up the clams snap shut
## and whoever wears one is out.
## Layout 1: islands and bridges in a shallow lagoon. The water is no danger, but it makes everybody slow.
## Layout 2: a machine blows soap bubbles. Whoever pops into one cannot be given a clam for three seconds.

const HALF := 16.0
const CASTLES := [[-8.5, -8.5, 2.0], [8.5, -8.5, 2.0], [-8.5, 8.5, 2.0], [8.5, 8.5, 2.0], [-11.5, 0.0, 1.5], [11.5, 0.0, 1.5]]
const WHEEL := 4.6
## Lagoon: the four islands and the castles on them. The water is knee-deep: DEEP is where its floor lies.
const ISLANDS := [[-10.0, -10.0], [10.0, -10.0], [-10.0, 10.0], [10.0, 10.0]]
const ISLAND_R := 4.5
const ISLETS := [[-10.0, -10.0, 1.5], [10.0, -10.0, 1.5], [-10.0, 10.0, 1.5], [10.0, 10.0, 1.5]]
const DEEP := -0.3
const WADE := 0.62
const PLANK := 2.7
## Bubble Shelter
const DUNES := [[0.0, -10.5, 1.7], [10.0, -3.2, 1.7], [6.2, 8.5, 1.7], [-6.2, 8.5, 1.7], [-10.0, -3.2, 1.7], [0.0, 0.0, 1.95]]
const BUBBLES := 6
const BUBBLE_SHADER := """
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, fog_disabled;
void vertex() {
	VERTEX += NORMAL * (sin(TIME * 2.3 + VERTEX.y * 4.0) + sin(TIME * 1.7 + VERTEX.x * 5.0)) * 0.018;
}
void fragment() {
	float rim = pow(1.0 - abs(dot(normalize(NORMAL), normalize(VIEW))), 2.2);
	vec3 film = 0.72 + 0.28 * cos(6.2832 * (rim * 0.9 + NORMAL.y * 0.35 + TIME * 0.08) + vec3(0.0, 2.1, 4.2));
	// one round window of light at the upper left, a small one opposite
	float shine = smoothstep(0.955, 0.975, dot(normalize(NORMAL), normalize(vec3(-0.45, 0.55, 0.70))));
	shine += 0.6 * smoothstep(0.985, 0.992, dot(normalize(NORMAL), normalize(vec3(0.50, -0.45, 0.74))));
	ALBEDO = mix(film, vec3(1.0), clamp(shine, 0.0, 1.0));
	ALPHA = clamp(0.10 + rim * 0.75 + shine * 0.85, 0.0, 0.95);
}
"""
const SAFE := 3.0
const POP_R := 1.15
const REACH := 1.5
const FAST := 1.14

var clams: Array = []             # { "who", "giver", "lock", "node", "lid", "hop", "from" }
var fuse := 0.0
var fuse_len := 14.0
var pause := 2.5
var wave := 0
var tick_t := 0.0
var spin := 0.0
var marks: Array = []
var time := 0.0
var castles: Array = CASTLES
var bubbles: Array = []           # { "node", "p", "t": seconds until it is back, "size" }
var shield := {}                  # racer -> safe until then
var skins := {}                   # racer -> the bubble round it
var wading := {}                  # racers in the water
var pump: Node3D

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -9.0
	duration = 150.0
	custom_ai = true
	flyover = [Vector3(0, 24, 34), Vector3(26, 12, 4), Vector3(0, 8, -24), Vector3(-22, 8, 0), Vector3(0, 11, 24)]
	finish_area = {"x": [-6.0, 6.0], "z": [5.0, 12.0]}

func arrange() -> void:
	castles = [CASTLES, ISLETS, DUNES][layout]
	if layout == 1:
		finish_area = {"x": [-3.0, 3.0], "z": [9.0, 11.0]}

func build(k: Kit, rnd) -> void:
	if layout == 1:
		_lagoon(k)
	else:
		k.plat(Vector3(0, -0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("ffe6c9"), Color("ffd6ae"), Mats.PURPLE)
	k.pillar(Vector3.ZERO, 5.0, -1, -20, Mats.PURPLE)
	# a soft rail: you can jump over it, but you do not just slip off
	for s in [-1.0, 1.0]:
		for ax in 2:
			var p := Vector3(s * (HALF - 0.45), 0.45, 0) if ax == 0 else Vector3(0, 0.45, s * (HALF - 0.45))
			var size := Vector3(0.9, 0.9, HALF * 2) if ax == 0 else Vector3(HALF * 2 - 1.8, 0.9, 0.9)
			k._mesh(Mats.rbox(size, 0.42), Mats.tex_mat(Mats.stripe_tex(Mats.BLUE, Mats.BLUE.darkened(0.3), 6, true), 0.35, Color.WHITE, true), Transform3D(Basis(), p))
			k._add_shape(k.statics, k._box(size), Transform3D(Basis(), p))
		k.bleachers(Vector3(0, -2, s * (HALF + 6)), 0.0 if s < 0 else PI, 24)
	for c in castles.slice(0, 5 if layout == 2 else castles.size()):
		_castle(k, Vector3(c[0], 0, c[1]), c[2])
	if layout == 2:
		_soap(k, rnd)
	else:
		_wheel(k)
	for i in 4:
		var a := TAU * i / 4.0 + 0.78
		k.mast(Vector3(cos(a) * 26, 9 + i % 2, sin(a) * 26), [Mats.YELLOW, Mats.EDGE, Mats.BLUE, Mats.MINT][i])
	for i in 7:
		_clam(k)

func _wheel(k: Kit) -> void:
	# a merry-go-round in the middle carries you away from trouble, or into it
	var g := Node3D.new()
	k.toy("table", Vector3(0, 0.27, 0), Mats.HOT, g, World.widened("props", "table", WHEEL - 4.5, 1.0, 3.5))
	k.toy("jelly", Vector3(0, 0.5, 0), Mats.HOT, g).scale = Vector3(0.85, 0.68, 0.85) / 1.35
	var parts := [[Mats.ball(0.85, 16), Transform3D(Basis.from_scale(Vector3(1, 0.8, 1)), Vector3(0, 0.5, 0))]]
	var disc := CylinderShape3D.new()
	disc.radius = WHEEL
	disc.height = 0.5
	var knob := k.fit([parts[-1]])
	k.mover(g, [{"shape": disc, "xf": Transform3D(Basis(), Vector3(0, 0.02, 0))}] + knob, func(_t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, spin), Vector3.ZERO), {}, {"soft": true})
	if layout == 1:
		return
	for i in 4:
		k.bounce_pad(Vector3([0, 0, -5.8, 5.8][i], 0.05, [-11.5, 11.5, 0, 0][i]), Vector2(2.6, 2.6), 15.0, Vector2.ZERO, [Mats.MINT, Mats.MINT, Mats.YELLOW, Mats.YELLOW][i])

## Four islands, a merry-go-round and eight bridges. In between the water is knee-deep.
func _lagoon(k: Kit) -> void:
	k.plat(Vector3(0, DEEP - 0.5, 0), Vector3(HALF * 2, 1, HALF * 2), Color("8fe6ff"), Color("6fd8fb"), Mats.PURPLE, "waves")
	var m := Mats.toy()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.10, 0.66, 1.0, 0.45)
	m.roughness = 0.12
	var top := PlaneMesh.new()
	top.size = Vector2(HALF * 2 - 1.4, HALF * 2 - 1.4)
	var water := k._mesh(top, m, Transform3D(Basis(), Vector3(0, -0.10, 0)))
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.soft(water)
	for i in ISLANDS:
		k.cyl_plat(Vector3(i[0], -0.3, i[1]), ISLAND_R, 0.6, Color("fff0cf"), Color("ffe2ac"), Color("ffc877"), 40)
		_foam(k, Vector3(i[0], -0.09, i[1]), ISLAND_R + 0.22)
	_foam(k, Vector3(0, -0.09, 0), WHEEL + 0.7)
	k.cyl_plat(Vector3(0, -0.3, 0), WHEEL + 0.5, 0.6, Color("fff0cf"), Color("ffe2ac"), Color("ffc877"), 40)
	for b in _planks():
		var from: Vector2 = b[0]
		var to: Vector2 = b[1]
		var n := int(from.distance_to(to) / 0.75)
		var turn := Basis(Vector3.UP, -(to - from).angle())
		var parts := []
		for i in n:
			var at := from.lerp(to, (i + 0.5) / n)
			parts.append([Mats.rbox(Vector3(from.distance_to(to) / n - 0.05, 0.3, PLANK), 0.09), Transform3D(turn, Vector3(at.x, -0.15, at.y)), Color("4a5296") if i % 2 else Color("5a64b4")])
		for s in [-1.0, 1.0]:
			for e in [0.06, 0.5, 0.94]:
				var at := from.lerp(to, e)
				parts.append([Mats.tube(0.2, 0.17, 0.42, 10), Transform3D(Basis(), Vector3(at.x, -0.12, at.y) + turn * Vector3(0, 0, s * (PLANK / 2.0 - 0.26))), Mats.YELLOW])
		k._mesh(Mats.toy_mesh(parts), Mats.paint())
		k._add_shape(k.statics, k._box(Vector3(from.distance_to(to) + 0.1, 0.3, PLANK + 0.24)), Transform3D(turn, Vector3((from.x + to.x) / 2.0, -0.15, (from.y + to.y) / 2.0)))

## Where the water laps against an island.
func _foam(k: Kit, p: Vector3, r: float) -> void:
	var m := TorusMesh.new()
	m.inner_radius = r - 0.21
	m.outer_radius = r + 0.21
	m.rings = 48
	m.ring_segments = 6
	var n := k._mesh(m, Mats.mat(Color("f4fdff"), 0.5), Transform3D(Basis.from_scale(Vector3(1, 0.07, 1)), p))
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.soft(n)

## From island to island, and from each of them to the middle.
static func _planks() -> Array:
	var out := []
	for e in [[0, 1], [1, 3], [3, 2], [2, 0]]:
		var a := Vector2(ISLANDS[e[0]][0], ISLANDS[e[0]][1])
		var b := Vector2(ISLANDS[e[1]][0], ISLANDS[e[1]][1])
		out.append([a + (b - a).normalized() * (ISLAND_R - 0.4), b - (b - a).normalized() * (ISLAND_R - 0.4)])
	for i in ISLANDS:
		var a := Vector2(i[0], i[1])
		out.append([a.normalized() * WHEEL, a - a.normalized() * (ISLAND_R - 0.4)])
	return out

## Whoever stands in the water is slow, clam or not.
func _wade(rnd) -> void:
	for c in rnd.contestants:
		var wet: bool = not c.hidden_out and c.status == "active" and c.global_position.y < 0.62 and c.grounded
		if wet and not wading.has(c):
			Fx.splash(Vector3(c.global_position.x, -0.05, c.global_position.z), Color("a8f0ff"))
			Sfx.play("splash", c.global_position, 0.5 if c == rnd.watch else 0.15, 0.1, 1.6)
			wading[c] = 0.0
		elif not wet and wading.has(c) and c.grounded:
			wading.erase(c)
		c.speed_mul = (FAST if not holder(c).is_empty() else 1.0) * (WADE if wading.has(c) else 1.0)

## The soap machine stands where the merry-go-round was. Its bubbles drift about and come back a while after they were used.
func _soap(k: Kit, rnd) -> void:
	pump = World.prop("tricks", "soap_machine")
	k.root.add_child(pump)
	k.solid([[Mats.tube(2.02, 2.02, 1.46, 28), Transform3D(Basis(), Vector3(0, 0.73, 0))], [Mats.tube(2.2, 2.2, 1.0, 28), Transform3D(Basis(), Vector3(0, 1.0, 0))], [Mats.ball(1.9, 24), Transform3D(Basis.from_scale(Vector3(1, 0.44, 1)), Vector3(0, 1.4, 0))], [Mats.tube(0.34, 0.34, 1.2, 12), Transform3D(Basis(), Vector3(0, 2.0, 0))], [Mats.ball(1.1, 18), Transform3D(Basis.from_scale(Vector3(1, 1, 0.2)), Vector3(0, 3.5, 0))]], Transform3D.IDENTITY, true)
	k.floor_ring(Vector3(0, 0.02, 0), 3.2, 0.4, Color("bff2e2"))
	for s in [-1.0, 1.0]:
		k.bounce_pad(Vector3(s * 5.6, 0.05, 2.4), Vector2(2.6, 2.6), 15.0, Vector2.ZERO, Mats.MINT if s < 0 else Mats.YELLOW)
	var shader := Shader.new()
	shader.code = BUBBLE_SHADER
	var film := ShaderMaterial.new()
	film.shader = shader
	for i in BUBBLES:
		var n := k._mesh(Mats.ball(POP_R, 26), film)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.soft(n)
		bubbles.append({"node": n, "p": Vector2.ZERO, "from": Vector3(0, 3.5, 0), "t": i * 0.7, "age": 0.0, "live": false})
	for c in rnd.contestants:
		var n := k._mesh(Mats.ball(1.25, 24), film)
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k.soft(n)
		n.visible = false
		skins[c] = n

func safe(c) -> bool:
	return shield.get(c, 0.0) > time

func _blow(dt: float, rnd) -> void:
	pump.scale = pump.scale.lerp(Vector3.ONE, minf(1.0, dt * 5.0))
	for b in bubbles:
		if not b.live:
			b.t -= dt
			b.node.visible = false
			if b.t <= 0.0:
				# somewhere with room, not on top of another one
				for tries in 20:
					b.p = Vector2(randf_range(-13.0, 13.0), randf_range(-13.0, 13.0))
					var free: bool = castles.all(func(c): return Vector2(c[0], c[1]).distance_to(b.p) > c[2] + 1.8)
					if free and bubbles.all(func(o): return o == b or not o.live or o.p.distance_to(b.p) > 6.0):
						break
				b.live = true
				b.age = 0.0
				pump.scale = Vector3(1.08, 0.9, 1.08)
				Sfx.play("pop", Vector3(0, 3, 0), 0.35, 0.1, 0.6)
			continue
		b.age += dt
		var u := smoothstep(0.0, 1.6, b.age)
		var at := Vector3(b.p.x + sin(time * 0.7 + b.p.y) * 0.4, 1.2 + 0.16 * sin(time * 2.1 + b.p.x), b.p.y + cos(time * 0.6 + b.p.x) * 0.4)
		b.node.visible = true
		b.node.position = (b.from as Vector3).lerp(at, u) + Vector3(0, sin(u * PI) * 3.0, 0)
		b.node.scale = Vector3.ONE * (0.35 + 0.65 * u)
		if u < 0.8 or rnd.phase != "play":
			continue
		for c in rnd.contestants:
			if c.hidden_out or c.status != "active" or c.global_position.distance_to(b.node.position) > POP_R + 0.55:
				continue
			b.live = false
			b.t = randf_range(2.5, 5.0)
			Fx.ring(b.node.position, Color("dff6ff"), 3.4, 0.3)
			Sfx.play("pop", b.node.position, 1.0 if c == rnd.watch else 0.4, 0.08, 1.4)
			# a clam bites right through the soap
			if holder(c).is_empty():
				shield[c] = time + SAFE
				if c == rnd.watch and c.is_player:
					rnd.announce.emit("+SAFE!", Mats.MINT)
			break
	for c in skins:
		var n: MeshInstance3D = skins[c]
		var left: float = shield.get(c, 0.0) - time
		n.visible = left > 0.0 and not c.hidden_out and c.status == "active"
		if n.visible:
			# it trembles before it bursts
			var s := 1.0 + (0.06 * sin(time * 38.0) if left < 0.8 else 0.02 * sin(time * 9.0))
			n.transform = Transform3D(Basis.from_scale(Vector3(s, 1.18 * (2.0 - s), s)), c.global_position + Vector3(0, 0.12, 0))

func _castle(k: Kit, p: Vector3, r: float) -> void:
	var sand := Color("3b43a0")
	# low enough to look over, with a round top nobody can sit on
	var parts := [[Mats.tube(r, r * 0.86, 1.5, 22), Transform3D(Basis(), p + Vector3(0, 0.75, 0)), sand], [Mats.ball(r * 0.66, 20), Transform3D(Basis.from_scale(Vector3(1, 0.62, 1)), p + Vector3(0, 1.45, 0)), Mats.HOT]]
	for i in 8:
		var a := TAU * i / 8.0
		parts.append([Mats.rbox(Vector3(0.42, 0.42, 0.42), 0.08), Transform3D(Basis(Vector3.UP, -a), p + Vector3(cos(a) * r * 0.78, 1.62, sin(a) * r * 0.78)), Mats.YELLOW])
	parts.append([Mats.ball(0.24, 10), Transform3D(Basis(), p + Vector3(0, 1.5 + r * 0.42, 0)), Mats.YELLOW])
	k._mesh(Mats.toy_mesh(parts), Mats.paint())
	k.solid(parts, Transform3D.IDENTITY, true)

func _clam(k: Kit) -> void:
	var n := Node3D.new()
	k.root.add_child(n)
	var shell := func(up: bool) -> ArrayMesh:
		var parts := []
		for i in 7:
			var a := (i - 3) * 0.4
			var c := Mats.PURPLE if i % 2 else Mats.EDGE
			parts.append([Mats.ball(0.34, 12), Transform3D(Basis(Vector3.UP, a) * Basis.from_scale(Vector3(0.9, 0.62, 2.0)), Vector3(sin(a) * 0.52, (0.14 if up else -0.12), cos(a) * 0.52 + 0.1)), c])
		if up:
			for s in [-1.0, 1.0]:
				parts.append([Mats.ball(0.12, 10), Transform3D(Basis(), Vector3(s * 0.62, 0.34, 0.5)), Mats.YELLOW])
		else:
			parts.append([Mats.ball(0.5, 12), Transform3D(Basis.from_scale(Vector3(1.1, 0.3, 1)), Vector3(0, 0.02, 0.6)), Mats.NAVY])
		for i in 7:
			var a := (i - 3) * 0.36
			parts.append([Mats.tube(0.09, 0.0, 0.2, 6), Transform3D(Basis(Vector3.RIGHT, PI) if up else Basis(), Vector3(sin(a) * 1.02, -0.02 if up else 0.08, cos(a) * 1.02 + 0.12)), Color.WHITE])
		return Mats.toy_mesh(parts)
	k._mesh(shell.call(false), Mats.paint(), Transform3D(Basis(), Vector3(0, 0, -0.5)), n)
	var hinge := Node3D.new()
	hinge.position = Vector3(0, 0.08, -0.5)
	n.add_child(hinge)
	k._mesh(shell.call(true), Mats.paint(), Transform3D.IDENTITY, hinge)
	k.worn(n)
	n.visible = false
	var ring := TorusMesh.new()
	ring.inner_radius = 0.84
	ring.outer_radius = 1.0
	ring.rings = 28
	ring.ring_segments = 6
	var m := Mats.toy()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ff2d55")
	var mark := k._mesh(ring, m)
	mark.visible = false
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	marks.append(mark)
	k.soft(mark)
	k.soft(n)
	clams.append({"who": null, "giver": null, "lock": 0.0, "node": n, "lid": hinge, "hop": 1.0, "from": Vector3.ZERO})

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var r := 6.6 if i % 2 else 13.2
		out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	for s in out:
		for c in castles:
			var off := Vector2(s.pos.x - c[0], s.pos.z - c[1])
			if off.length() < c[2] + 0.8:
				off = off.normalized() * (c[2] + 0.9) if off.length() > 0.05 else Vector2(0, c[2] + 0.9)
				s.pos = Vector3(c[0] + off.x, 1.2, c[1] + off.y)
	out.shuffle()
	return out

func holder(c) -> Dictionary:
	for cl in clams:
		if cl.who == c:
			return cl
	return {}

func update(t: float, dt: float, rnd) -> void:
	time = t
	spin = sin(t * 0.22) * 6.0
	if rnd.phase == "play":
		if pause > 0.0:
			pause -= dt
			if pause <= 0.0:
				_deal(rnd)
		else:
			_tick(dt, rnd)
	elif rnd.phase == "over":
		for cl in clams:
			_drop(cl)
	if layout == 1:
		_wade(rnd)
	elif layout == 2:
		_blow(dt, rnd)
	_show(dt, rnd)

func _deal(rnd) -> void:
	var list: Array = rnd.contestants.filter(func(c): return c.status == "active" and not c.hidden_out and not safe(c))
	list.shuffle()
	if list.is_empty():
		pause = 0.5
		return
	var n := clampi(ceili(rnd.alive_count() / 5.5), 1, mini(clams.size(), maxi(1, rnd.alive_count() - rnd.target)))
	for i in mini(n, list.size()):
		clams[i].giver = null
		_give(clams[i], list[i], rnd, true)
	wave += 1
	fuse_len = maxf(8.5, 14.5 - wave * 1.1)
	fuse = fuse_len
	tick_t = 0.0
	Sfx.play("ooh", null, 0.7)

func _give(cl: Dictionary, c: Contestant, rnd, first := false) -> void:
	var old: Contestant = cl.who
	if old:
		old.speed_mul = 1.0
	cl.from = old.global_position + Vector3(0, 1.5, 0) if old else c.global_position + Vector3(0, 9.0, 0)
	cl.giver = old
	cl.who = c
	cl.lock = 0.75
	cl.hop = 0.0
	c.speed_mul = FAST
	c.model.kick(-3.0)
	Sfx.play("clam", c.global_position, 1.0 if c == rnd.watch or old == rnd.watch else 0.45, 0.05, 1.3)
	if not first:
		# a short daze, so whoever passed it on gets a head start
		var d := c.global_position - old.global_position
		d.y = 0.0
		c.hit_immune = 0.0
		c.knock(d.normalized() * 3.0 + Vector3(0, 2.0, 0), false)
		Fx.ring(c.global_position, Mats.EDGE, 2.6, 0.3)
	if c == rnd.watch:
		rnd.jolt("hit", 0.6)
		if c.is_player:
			rnd.announce.emit("YOU HAVE A CLAM!", Mats.NAVY)
	elif old == rnd.watch and old and old.is_player:
		rnd.announce.emit("PASSED!", Mats.MINT)

func _drop(cl: Dictionary) -> void:
	if cl.who:
		cl.who.speed_mul = 1.0
	cl.who = null

func _tick(dt: float, rnd) -> void:
	fuse -= dt
	for cl in clams:
		var c: Contestant = cl.who
		if c == null:
			continue
		if c.status != "active" or c.hidden_out:
			# it went swimming: the clam looks for the nearest other head
			var others: Array = rnd.contestants.filter(func(x): return x.status == "active" and not x.hidden_out and holder(x).is_empty())
			cl.who = null
			c.speed_mul = 1.0
			if not others.is_empty() and rnd.alive_count() > rnd.target:
				_give(cl, others.pick_random(), rnd, true)
			continue
		cl.lock -= dt
		if cl.lock > 0.0 or c.state == "tumble" or c.state == "stun":
			continue
		var best: Contestant = null
		var near := REACH + (0.55 if c.state == "dive" else 0.0)
		for o in rnd.contestants:
			if o == c or c.is_mate(o) or o.hidden_out or o.status != "active" or not holder(o).is_empty() or safe(o):
				continue
			if o == cl.giver and cl.lock > -1.2:
				continue             # not straight back
			var d: Vector3 = o.global_position - c.global_position
			if absf(d.y) < 1.6 and Vector2(d.x, d.z).length() < near:
				near = Vector2(d.x, d.z).length()
				best = o
		if best:
			_give(cl, best, rnd)
	tick_t -= dt
	if tick_t <= 0.0:
		var hurry := clampf(fuse / fuse_len, 0.0, 1.0)
		tick_t = lerpf(0.13, 0.7, hurry)
		var mine: bool = rnd.watch and not holder(rnd.watch).is_empty()
		Sfx.play("clam", null, 0.8 if mine else 0.35, 0.0, lerpf(1.35, 0.9, hurry))
	if fuse <= 0.0:
		_snap(rnd)

func _snap(rnd) -> void:
	pause = 2.6
	for cl in clams:
		var c: Contestant = cl.who
		if c == null:
			continue
		_drop(cl)
		if c.status != "active":
			continue
		var p := c.global_position
		Sfx.play("snap", p, 1.0 if c == rnd.watch else 0.75, 0.08)
		Sfx.voice("fall", c, 0.7)
		Fx.poof(null, p + Vector3(0, 0.6, 0))
		Fx.confetti(p + Vector3(0, 1.2, 0), 18, 2.4)
		Fx.ring(p, Mats.NAVY, 5.0, 0.45)
		if rnd.alive_count() > rnd.target:
			rnd.eliminate(c)
	if rnd.watch and rnd.watch.status == "active":
		rnd.jolt("land", 0.7)

func _show(dt: float, rnd) -> void:
	var hurry := 1.0 - clampf(fuse / fuse_len, 0.0, 1.0)
	for i in clams.size():
		var cl: Dictionary = clams[i]
		var c: Contestant = cl.who
		var on: bool = c != null and not c.hidden_out
		cl.node.visible = on
		marks[i].visible = on
		if not on:
			continue
		cl.hop = minf(1.0, cl.hop + dt * 3.6)
		var seat := c.global_position + Vector3(0, 1.32, 0)
		cl.node.position = cl.from.lerp(seat, cl.hop) + Vector3(0, sin(cl.hop * PI) * 1.8, 0)
		cl.node.rotation.y = c.yaw
		var beat := 1.0 - clampf(tick_t / lerpf(0.7, 0.13, hurry), 0.0, 1.0)
		cl.lid.rotation.x = -0.75 * absf(sin(beat * PI)) * (0.45 + 0.55 * hurry) - 0.12
		var s := 1.15 + 0.12 * hurry + 0.08 * sin(time * lerpf(6.0, 26.0, hurry))
		cl.node.scale = Vector3(s, s, s)
		marks[i].position = Vector3(c.global_position.x, maxf(c.shadow_y, 0.0) + 0.08, c.global_position.z)
		var r := 1.25 + 0.25 * sin(time * lerpf(5.0, 20.0, hurry))
		marks[i].scale = Vector3(r, 0.5, r)
	if rnd.phase == "play" and rnd.watch:
		var alive: String = rnd.alive_text()
		if pause > 0.0:
			hud_text = "NEXT CLAMS IN  %d   ·   %s" % [ceili(pause), alive]
		elif not holder(rnd.watch).is_empty():
			hud_text = "PASS IT ON!   ·   SNAPS IN  %d" % ceili(fuse)
		else:
			hud_text = "SNAPS IN  %d   ·   %s" % [ceili(fuse), alive]

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	var mine := holder(c)
	var goal = null
	if not mine.is_empty():
		b.memo.hold = b.memo.get("hold", 0.0) - dt
		var prey = b.memo.get("prey")
		if prey == null or not is_instance_valid(prey) or prey.hidden_out or not holder(prey).is_empty() or safe(prey) or b.memo.hold <= 0.0:
			prey = null
			var cost := INF
			for o in b.round_ref.contestants:
				if o == c or c.is_mate(o) or o.hidden_out or o.status != "active" or not holder(o).is_empty() or o == mine.giver or safe(o):
					continue
				var k: float = me.distance_to(Vector2(o.global_position.x, o.global_position.z)) + (0.0 if o.state != "tumble" else -2.0) + randf() * 4.0 * (1.1 - b.p.skill)
				if k < cost:
					cost = k
					prey = o
			b.memo.prey = prey
			b.memo.hold = randf_range(0.6, 1.6)
		if prey:
			var at := Vector2(prey.global_position.x + prey.linear_velocity.x * 0.28 * b.p.skill, prey.global_position.z + prey.linear_velocity.z * 0.28 * b.p.skill)
			goal = at
			var far := me.distance_to(at)
			if think and c.grounded and far < 3.6 and far > 1.8 and randf() < 0.22 * b.p.dive:
				c.input.dive = true
	else:
		# run from clams that are close, more from those coming this way
		var flee := Vector2.ZERO
		if pause <= 0.0:
			for cl in clams:
				if cl.who == null or cl.who == c:
					continue
				var off := me - Vector2(cl.who.global_position.x, cl.who.global_position.z)
				var reach: float = 5.0 + 4.0 * b.p.caution
				if off.length() < reach and off.length() > 0.01:
					flee += off.normalized() * (reach - off.length()) / reach * (1.0 if cl.giver != c else 0.4)
		if flee.length() > 0.08:
			for ax in 2:
				var over: float = absf(me[ax]) - (HALF - 4.5)
				if over > 0.0:
					flee[ax] -= signf(me[ax]) * over * 0.35
			if me.length() > 9.0:
				# along the rail instead of into the corner
				flee += me.orthogonal().normalized() * signf(me.orthogonal().dot(flee) + 0.001) * 0.35
			goal = me + flee.normalized() * 5.0
			if layout == 1:
				goal = _dry_way(b, me, goal, think)
		if layout == 2 and pause <= 0.0 and not safe(c) and (flee.length() > 0.08 or fuse < 4.0) and b.p.skill > 0.25:
			# a bubble nearby is better than running
			var near: float = 8.0 + 4.0 * b.p.skill
			for x in bubbles:
				if x.live and x.age > 1.0 and me.distance_to(x.p) < near and (x.p - me).dot(flee) > -2.0:
					near = me.distance_to(x.p)
					goal = x.p
	if goal == null:
		b.retarget_t -= dt
		if not (b.target is Vector2) or b.retarget_t <= 0.0 or me.distance_to(b.target) < 1.0:
			b.target = Vector2(randf_range(-12.5, 12.5), randf_range(-12.5, 12.5))
			b.retarget_t = randf_range(1.5, 4.0)
		goal = b.target
	goal = goal.clamp(Vector2(-HALF + 1.8, -HALF + 1.8), Vector2(HALF - 1.8, HALF - 1.8))
	goal = _around(me, goal)
	return b.seek(goal.x, goal.y, b.p.speed)

func _around(me: Vector2, goal: Vector2) -> Vector2:
	var way := goal - me
	for b in castles:
		var c := Vector2(b[0], b[1])
		var k := clampf((c - me).dot(way) / maxf(way.length_squared(), 0.01), 0.0, 1.0)
		var near := me + way * k
		if k > 0.0 and near.distance_to(c) < b[2] + 0.6:
			var side := (near - c).normalized() if near.distance_to(c) > 0.05 else way.orthogonal().normalized()
			return c + side * (b[2] + 1.5)
	return goal

## Lagoon: dry feet are fast feet. Runs to the island that lies best for getting away, along the bridges.
func _dry_way(b, me: Vector2, goal: Vector2, think: bool) -> Vector2:
	var stops := [Vector2.ZERO] + ISLANDS.map(func(i): return Vector2(i[0], i[1]))
	if b.c.global_position.y < 0.62:
		# out of the water first, somewhere ahead
		var best := goal
		var cost := INF
		for s: Vector2 in stops:
			var k: float = me.distance_to(s) - ISLAND_R + goal.distance_to(s) * 0.7
			if k < cost:
				cost = k
				best = s + (me - s).normalized() * (ISLAND_R - 1.2)
		return best
	if think and (not b.memo.has("stop") or me.distance_to(b.memo.stop) < 3.8 or randf() < 0.02):
		var here := 0
		for i in stops.size():
			if me.distance_to(stops[i]) < me.distance_to(stops[here]):
				here = i
		# islands next to this one: the diagonal ones only across the middle
		var cost := INF
		for i in stops.size():
			if i == here or here > 0 and i > 0 and absf(stops[i].x - stops[here].x) > 1.0 and absf(stops[i].y - stops[here].y) > 1.0:
				continue
			var k: float = (stops[i] as Vector2).distance_to(goal) + randf() * 3.0
			for cl in clams:
				if cl.who != null and cl.who != b.c:
					k += maxf(0.0, 12.0 - Vector2(cl.who.global_position.x, cl.who.global_position.z).distance_to(stops[i]))
			if k < cost:
				cost = k
				b.memo.stop = stops[i]
	var to: Vector2 = b.memo.get("stop", goal)
	# round the castle, not into it
	return to + (me - to).normalized() * 2.6
