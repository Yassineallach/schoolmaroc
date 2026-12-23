extends Course
## Bumper rings on a giant pinball table. Bumpers give points, the one that glows gives three, and knocking somebody
## off the table gives five. The table leans towards the drain, and two flippers throw everybody back up.

const W := 13.0
const TOP := -19.0
const END := 17.0
const PADS := [[0.0, -11.5, 1.7], [-6.2, -7.5, 1.5], [6.2, -7.5, 1.5], [0.0, -4.2, 1.5], [-7.6, 0.4, 1.35], [7.6, 0.4, 1.35], [-3.2, 2.6, 1.25], [3.2, 2.6, 1.25]]
const KO := 5

var pads: Array = []              # { "p", "r", "node", "pulse", "cap" }
var lit := 0
var lit_t := 0.0
var floats := {}                  # racer -> its rubber ring
var last_hit := {}                # racer -> [who bumped it, when]
var cool := {}
var flips: Array = []
var time := 0.0
var lamp_on: StandardMaterial3D
var lamp_off: StandardMaterial3D

func _init() -> void:
	mode = "points"
	rings = true
	points_goal = 50
	points_name = "POINTS"
	kill_y = -5.0
	sea_y = -8.0
	duration = 100.0
	custom_ai = true
	flyover = [Vector3(0, 24, 34), Vector3(24, 12, 0), Vector3(0, 8, -26), Vector3(-22, 9, -4), Vector3(0, 12, 26)]
	finish_area = {"x": [-7.0, 7.0], "z": [-16.0, 6.0]}

func build(k: Kit, rnd) -> void:
	var g := Node3D.new()
	k.root.add_child(g)
	var length := END - TOP
	var mid := (END + TOP) / 2.0
	k._mesh(Mats.rbox(Vector3(W * 2, 0.5, length), 0.3), Mats.relief("studs", Color("9c86ff")), Transform3D(Basis(), Vector3(0, -0.25, mid)), g).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k._mesh(Mats.rbox(Vector3(W * 2 - 0.4, 1.4, length - 0.4), 0.5), Mats.mat(Mats.HOT), Transform3D(Basis(), Vector3(0, -1.1, mid)), g)
	var deck := k._surface_body({"slip": 0.42, "conveyor": Vector3(0, 0, 1.5)})
	k._add_shape(deck, k._box(Vector3(W * 2, 1.0, length)), Transform3D(Basis(), Vector3(0, -0.5, mid)))
	for s in [-1, 1]:
		k.pillar(Vector3(s * 8.0, 0, mid - 8), 1.5, -1.6, -20, Mats.HOT)
		k.pillar(Vector3(s * 8.0, 0, mid + 8), 1.5, -1.6, -20, Mats.HOT)
		k.bleachers(Vector3(s * (W + 7), -2, mid), -PI / 2 * s, 26)
	# arrows painted on the table, pointing up
	var paint := []
	for i in 4:
		for s in [-1.0, 1.0]:
			paint.append([Mats.rbox(Vector3(1.5, 0.03, 0.42), 0.01), Transform3D(Basis(Vector3.UP, s * 0.7), Vector3(s * 0.48, 0.015, 12.0 - i * 1.6)), Color("ffe37a") if i % 2 else Color.WHITE])
	for i in 24:
		var a := TAU * i / 24.0
		paint.append([Mats.ball(0.2, 8), Transform3D(Basis.from_scale(Vector3(1, 0.2, 1)), Vector3(cos(a) * 10.6, 0.02, sin(a) * 9.4 - 5.0)), [Mats.YELLOW, Mats.MINT, Color.WHITE][i % 3]])
	k._mesh(Mats.toy_mesh(paint), Mats.paint())
	# soft walls with gaps: rivals leave through those, or down the drain
	for w in [[Vector3(0, 0.55, TOP + 0.45), Vector3(16.0, 1.1, 0.9)], [Vector3(-W + 0.45, 0.55, -10.5), Vector3(0.9, 1.1, 9.0)], [Vector3(W - 0.45, 0.55, -10.5), Vector3(0.9, 1.1, 9.0)],
			[Vector3(-W + 0.45, 0.55, 4.5), Vector3(0.9, 1.1, 11.0)], [Vector3(W - 0.45, 0.55, 4.5), Vector3(0.9, 1.1, 11.0)]]:
		k._mesh(Mats.rbox(w[1], 0.45), Mats.tex_mat(Mats.stripe_tex(Mats.YELLOW, Color.WHITE, 6, true), 0.35, Color.WHITE, true), Transform3D(Basis(), w[0]))
		k._add_shape(k.statics, k._box(w[1]), Transform3D(Basis(), w[0]))
	lamp_on = Mats.mat(Mats.YELLOW, 0.3, 0.0, Mats.YELLOW, 0.9)
	lamp_off = Mats.mat(Color("fff4dc"), 0.4)
	for i in PADS.size():
		_bumper(k, i)
	for s in [-1.0, 1.0]:
		_flipper(k, s)
	for i in 6:
		var a := TAU * i / 6.0 + 0.5
		k.balloon(Vector3(cos(a) * 21, 8 + i % 2, sin(a) * 25), [Mats.YELLOW, Mats.EDGE, Mats.BLUE][i % 3])
	var cols := [[Mats.RED, Color.WHITE], [Mats.YELLOW, Color.WHITE], [Mats.BLUE, Color.WHITE], [Mats.MINT, Color("fff3b8")], [Mats.EDGE, Color.WHITE]]
	var meshes := cols.map(func(c): return _float_mesh(c[0], c[1]))
	for c in rnd.contestants:
		var n := k._mesh(meshes[0] if c.is_player else meshes[1 + c.cid % 4], Mats.paint())
		k.soft(n)
		if c.is_player:
			k.worn(n)
		floats[c] = n

static func _float_mesh(a: Color, b: Color) -> ArrayMesh:
	var parts := []
	for i in 16:
		var t := TAU * i / 16.0
		parts.append([Mats.ball(0.27, 10), Transform3D(Basis(Vector3.UP, -t) * Basis.from_scale(Vector3(1, 0.95, 1.12)), Vector3(cos(t) * 0.66, 0, sin(t) * 0.66)), a if i % 4 < 2 else b])
	return Mats.toy_mesh(parts)

func _bumper(k: Kit, i: int) -> void:
	var p := Vector3(PADS[i][0], 0, PADS[i][1])
	var r: float = PADS[i][2]
	var col: Color = [Mats.HOT, Mats.BLUE, Mats.MINT, Mats.ORANGE][i % 4]
	var g := Node3D.new()
	g.position = p
	k.root.add_child(g)
	var parts := [[Mats.tube(r * 1.02, r * 0.8, 0.5, 28), Transform3D(Basis(), Vector3(0, 0.25, 0)), Color("fffaf0")], [Mats.tube(r * 0.72, r * 0.72, 0.9, 24), Transform3D(Basis(), Vector3(0, 0.7, 0)), col.darkened(0.12)],
		[Mats.ball(r, 26), Transform3D(Basis.from_scale(Vector3(1.02, 0.42, 1.02)), Vector3(0, 1.2, 0)), col]]
	for j in 10:
		var a := TAU * j / 10.0
		parts.append([Mats.ball(0.15, 8), Transform3D(Basis(), Vector3(cos(a) * r * 0.98, 1.2, sin(a) * r * 0.98)), Color.WHITE])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	var cap := k._mesh(Mats.ball(r * 0.58, 20), lamp_off, Transform3D(Basis.from_scale(Vector3(1, 0.42, 1)), Vector3(0, 1.2 + r * 0.34, 0)), g)
	parts.append([Mats.ball(r * 0.58, 20), Transform3D(Basis.from_scale(Vector3(1, 0.42, 1)), Vector3(0, 1.2 + r * 0.34, 0)), col])
	k.solid(parts, Transform3D(Basis(), p), true, 0.25)
	pads.append({"p": Vector2(p.x, p.z), "r": r, "node": g, "pulse": 0.0, "cap": cap, "col": col})

func _flipper(k: Kit, s: float) -> void:
	var f := {"side": s, "t": 9.0, "next": 2.0 + (0.7 if s > 0 else 0.0), "hit": {}}
	var g := Node3D.new()
	var parts := []
	for i in 8:
		var u := i / 7.0
		parts.append([Mats.ball(lerpf(0.95, 0.5, u), 14), Transform3D(Basis.from_scale(Vector3(1, 0.75, 1)), Vector3(-s * u * 6.4, 0.5, 0)), Mats.YELLOW if i % 2 == 0 else Color.WHITE])
	parts.append([Mats.ball(0.5, 12), Transform3D(Basis(), Vector3(0, 1.15, 0)), Mats.RED])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	k.mover(g, k.fit(parts), func(_t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, s * _flip_angle(f)), Vector3(s * 9.0, 0, 13.4)))
	flips.append(f)

## Rests pointing a little downhill, snaps up, and sinks back.
func _flip_angle(f: Dictionary) -> float:
	var up := smoothstep(0.0, 0.1, f.t) * (1.0 - smoothstep(0.3, 0.75, f.t))
	return lerpf(0.38, -0.55, up)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var row := i / 8
		out.append({"pos": Vector3(((i % 8) - 3.5) * 2.7 + (0.5 if row % 2 else -0.5), 1.2, 8.0 - row * 0.0), "yaw": PI})
	# two rows in front of the flippers, two at the top
	var zs := [8.6, 6.2, -14.4, -16.4]
	for i in n:
		out[i].pos.z = zs[(i / 8) % 4]
	out.shuffle()
	return out

func update(t: float, dt: float, rnd) -> void:
	time = t
	lit_t -= dt
	if lit_t <= 0.0:
		var old := lit
		while lit == old:
			lit = randi() % pads.size()
		lit_t = 5.0
		for i in pads.size():
			pads[i].cap.material_override = lamp_on if i == lit else lamp_off
	for p in pads:
		p.pulse = move_toward(p.pulse, 0.0, dt * 4.5)
		var s: float = 1.0 + 0.12 * p.pulse
		p.node.scale = Vector3(s, 1.0 - 0.18 * p.pulse, s)
	var live: bool = rnd.phase == "play"
	var racers: Array = rnd.contestants.filter(func(c): return not c.hidden_out)
	for f in flips:
		f.t += dt
		# the arm still swings through racers it has just flicked: no second push from its round side
		if f.t < 0.45:
			for c in f.hit:
				if is_instance_valid(c) and c.state != "tumble":
					var v: Vector3 = c.linear_velocity
					if v.y > 9.0 or Vector2(v.x, v.z).length() > 20.0:
						var flat := Vector2(v.x, v.z).limit_length(20.0)
						c.linear_velocity = Vector3(flat.x, minf(v.y, 9.0), flat.y)
		f.next -= dt
		if f.next <= 0.0 and live:
			f.next = randf_range(1.5, 2.6)
			f.t = 0.0
			f.hit = {}
			Sfx.play("clam", Vector3(f.side * 9.0, 0, 13.4), 0.7, 0.05, 0.8)
		if f.t < 0.16:
			_flick(f, racers, rnd)
	for c in floats:
		var n: MeshInstance3D = floats[c]
		n.visible = not c.hidden_out
		if not n.visible:
			continue
		var tilt: Basis = Basis.from_euler(Vector3(c.lean_x(), c.yaw, c.lean_z())) if c.state != "tumble" else c.global_transform.basis
		n.transform = Transform3D(tilt, c.global_position + Vector3(0, -0.22 + 0.05 * sin(t * 7.0 + c.cid), 0))
		if live and c.status == "active":
			_touch(c, rnd)
	for c in rnd.contestants:
		# over the edge, and somebody gave the last push
		if c.fall_t > 0.0 and c.fall_t < 0.05 and last_hit.has(c) and live:
			var h: Array = last_hit[c]
			last_hit.erase(c)
			var by: Contestant = h[0]
			if time - h[1] < 3.5 and by.status == "active" and not by.hidden_out:
				rnd.add_points(by, KO)
				Sfx.play("star", by.global_position, 0.5, 0.0, 1.5)
				Fx.confetti(by.global_position + Vector3(0, 1, 0), 10, 1.8)
				if by == rnd.watch and by.is_player:
					rnd.announce.emit("KNOCK-OUT  +%d" % KO, Mats.YELLOW)
	if live and rnd.watch:
		hud_text = "POINTS  %d / %d   ·   QUALIFIED  %d / %d" % [rnd.watch.score, points_goal, rnd.qualified.size(), rnd.target]

func _touch(c: Contestant, rnd) -> void:
	var me := Vector2(c.global_position.x, c.global_position.z)
	for i in pads.size():
		var b: Dictionary = pads[i]
		var off: Vector2 = me - b.p
		if off.length() > b.r + 0.75 or c.global_position.y > 3.4 or cool.get(c, 0.0) > time:
			continue
		cool[c] = time + 0.3
		var d := off.normalized().rotated(randf_range(-0.18, 0.18))
		var into: float = maxf(0.0, -c.last_hv.dot(off.normalized()))
		c.linear_velocity = Vector3(d.x, 0, d.y) * clampf(9.5 + into * 0.45, 9.5, 15.0) + Vector3(0, 3.6, 0)
		if c.state == "dive":
			c.state = "normal"
		c.model.kick(-4.0)
		b.pulse = 1.0
		rnd.add_points(c, 3 if i == lit else 1)
		var mine: bool = c == rnd.watch
		Sfx.play("chime", Vector3(b.p.x, 1, b.p.y), 1.0 if mine else 0.3, 0.0, [1.0, 1.12, 1.26, 1.34, 1.5, 1.68, 1.89, 2.0][i] * (1.0 if i != lit else 1.5) * 0.8)
		Fx.ring(Vector3(b.p.x, 1.1, b.p.y), b.col.lightened(0.3), 1.2 + b.r, 0.25)
		if mine:
			rnd.jolt("bounce", 0.7)
		return

func _flick(f: Dictionary, racers: Array, rnd) -> void:
	for c in racers:
		if f.hit.has(c) or c.global_position.y > 2.6 or c.status != "active":
			continue
		var x: float = (f.side * 9.0 - c.global_position.x) * f.side
		var z: float = c.global_position.z - 13.4
		if x > -0.6 and x < 7.4 and z > -3.4 and z < 1.6 + 0.3 * x:
			f.hit[c] = true
			c.linear_velocity = Vector3(-f.side * randf_range(0.0, 4.0), 8.5, -18.0)
			c.model.kick(5.0)
			Sfx.play("bounce", c.global_position, 0.9 if c == rnd.watch else 0.5, 0.05, 0.9)
			Fx.ring(c.global_position, Mats.YELLOW, 2.6, 0.3)
			if c == rnd.watch:
				rnd.jolt("bounce", 1.0)

func on_ring_bump(a, b, _force: float) -> void:
	last_hit[a] = [b, time]
	last_hit[b] = [a, time]

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var me := Vector2(c.global_position.x, c.global_position.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	if think and (b.memo.hold <= 0.0 or not b.memo.has("plan")):
		b.memo.hold = randf_range(0.7, 1.8)
		b.memo.plan = "pad"
		b.memo.pad = lit if randf() < 0.25 + 0.55 * b.p.skill else randi() % pads.size()
		if randf() < 0.18 + 0.5 * b.p.aggression:
			# somebody near an edge is an easy target
			var best = null
			var cost := 7.5
			for o in b.round_ref.contestants:
				if o == c or o.hidden_out or o.status != "active":
					continue
				var at := Vector2(o.global_position.x, o.global_position.z)
				var edge: float = minf(W - absf(at.x), END - at.y)
				var k: float = me.distance_to(at) + edge * 0.5
				if k < cost:
					cost = k
					best = o
			if best:
				b.memo.plan = "ram"
				b.memo.prey = best
	var goal: Vector2 = pads[b.memo.get("pad", 0)].p
	if b.memo.get("plan", "") == "ram":
		var o = b.memo.prey
		if is_instance_valid(o) and not o.hidden_out and o.status == "active":
			goal = Vector2(o.global_position.x, o.global_position.z) + Vector2(o.linear_velocity.x, o.linear_velocity.z) * 0.2
			if think and me.distance_to(goal) < 3.6 and c.grounded and me.y < 9.0 and absf(me.x) < 9.0 and randf() < 0.3 * b.p.dive:
				c.input.dive = true
	# keep off the edges and out of the drain
	var danger := Vector2.ZERO
	if me.y > 9.5:
		danger.y = -(me.y - 9.5) * 0.6 * (0.4 + b.p.skill)
	if absf(me.x) > W - 2.6:
		danger.x = -signf(me.x) * (absf(me.x) - W + 2.6) * 0.7
	if me.y < TOP + 2.4:
		danger.y = 0.8
	return (b.seek(goal.x, goal.y, b.p.speed) + danger).limit_length(1.0)
