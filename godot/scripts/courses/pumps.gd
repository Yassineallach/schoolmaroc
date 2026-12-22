extends Course
## Team round: jump on your own pumps to blow up your balloon fish. The first fish to burst wins the round for its team.
## Whoever stands on the other side's valve lets their air out, and the golden pump in the middle gives four times as much.

const HALF := Vector2(21.0, 12.5)
const PUMPS := [[5.6, -8.2], [5.6, 8.2], [11.4, -4.4], [11.4, 4.4], [16.8, -9.2], [16.8, 9.2]]
const VALVE := Vector2(17.6, 0.0)
const VALVE_R := 2.5
const LEAK := 0.6

var counts := [0, 0]
var air := [0.0, 0.0]
var pumps: Array = []             # { "p", "team" (-1: golden), "lift", "rate", "body", "node" }
var fish: Array = []
var valves: Array = []
var up := {}                      # racers who were in the air a moment ago
var hiss := 0.0
var burst := -1
var burst_t := 0.0
var sizes := [16, 16]
var time := 0.0

func _init() -> void:
	mode = "team"
	kill_y = -7.0
	sea_y = -11.0
	duration = 95.0
	custom_ai = true
	flyover = [Vector3(0, 27, 37), Vector3(32, 15, 10), Vector3(0, 12, -28), Vector3(-30, 11, 8), Vector3(0, 12, 27)]
	finish_area = {"x": [-14.0, 14.0], "z": [-9.0, 9.0]}

func build(k: Kit, rnd) -> void:
	sizes = [ceili(rnd.contestants.size() / 2.0), rnd.contestants.size() / 2]
	for team in 2:
		var s := -1.0 if team == 0 else 1.0
		var col: Color = G.COLORS.team_a if team == 0 else G.COLORS.team_b
		k.plat(Vector3(s * HALF.x / 2.0, -0.5, 0), Vector3(HALF.x, 1, HALF.y * 2), col.lightened(0.62), col.lightened(0.5), col)
		k.pillar(Vector3(s * 11, 0, 0), 2.2, -1, -22, col)
		# hoses painted from the pumps to the fish
		var hose := []
		for d in PUMPS:
			var a := Vector2(d[0] * s, d[1])
			var b := Vector2(HALF.x * s, signf(d[1]) * 2.0)
			for i in 9:
				var q := a.lerp(b, i / 8.0)
				hose.append([Mats.ball(0.3, 8), Transform3D(Basis.from_scale(Vector3(1, 0.3, 1)), Vector3(q.x, 0.03, q.y)), Color.WHITE if i % 2 else col])
		k._mesh(Mats.toy_mesh(hose), Mats.paint()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for d in PUMPS:
			_pump(k, Vector3(d[0] * s, 0, d[1]), team, col)
		_valve(k, Vector3(VALVE.x * s, 0, VALVE.y), col)
		_fish(k, team, s, col)
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * 21), 0.0 if s < 0 else PI, 30)
		# a soft wall in the middle that anybody can hop over
		var parts := []
		for i in 8:
			parts.append([Mats.ball(0.66, 14), Transform3D(Basis(), Vector3(0, 0.5, s * (3.4 + i * 1.18))), Mats.YELLOW if i % 2 else Color.WHITE])
		k._mesh(Mats.toy_mesh(parts), Mats.paint())
		k._add_shape(k.statics, k._box(Vector3(0.9, 1.1, 9.4)), Transform3D(Basis(), Vector3(0, 0.55, s * 7.5)))
	_pump(k, Vector3.ZERO, -1, Mats.YELLOW)

func _pump(k: Kit, p: Vector3, team: int, col: Color) -> void:
	var gold := team < 0
	var q := {"p": p, "team": team, "lift": 1.0, "rate": 0.32 if gold else 1.05, "by": -1}
	k._mesh(Mats.toy_mesh([[Mats.tube(2.0, 1.85, 0.16, 30), Transform3D(Basis(), p + Vector3(0, 0.08, 0)), Color("fffaf0")]]), Mats.paint())
	var folds := Node3D.new()
	folds.position = p
	k.root.add_child(folds)
	var parts := []
	for i in 3:
		parts.append([Mats.ball(1.42, 24), Transform3D(Basis.from_scale(Vector3(1, 0.17, 1)), Vector3(0, 0.22 + i * 0.27, 0)), col if i % 2 == 0 else col.lightened(0.35)])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, folds)
	q.folds = folds
	var g := Node3D.new()
	k._mesh(Mats.toy_mesh([[Mats.tube(1.6, 1.5, 0.3, 30), Transform3D(Basis(), Vector3(0, -0.15, 0)), Mats.YELLOW if gold else Color.WHITE], [Mats.tube(1.05, 1.05, 0.03, 26), Transform3D(Basis(), Vector3(0, 0.01, 0)), Color("fff3b0") if gold else col],
		[Mats.rbox(Vector3(0.5, 0.04, 1.1), 0.02), Transform3D(Basis(), Vector3(0, 0.03, 0)), Color.WHITE], [Mats.rbox(Vector3(1.1, 0.04, 0.5), 0.02), Transform3D(Basis(), Vector3(0, 0.03, 0)), Color.WHITE]]), Mats.paint(), Transform3D.IDENTITY, g)
	var cyl := CylinderShape3D.new()
	cyl.radius = 1.55
	cyl.height = 0.3
	q.body = k.mover(g, [{"shape": cyl, "xf": Transform3D(Basis(), Vector3(0, -0.15, 0))}], func(_t: float) -> Transform3D: return Transform3D(Basis(), p + Vector3(0, 0.36 + 0.72 * q.lift, 0)))
	pumps.append(q)

func _valve(k: Kit, p: Vector3, col: Color) -> void:
	k.floor_ring(p + Vector3(0, 0.03, 0), VALVE_R, 0.35, Mats.RED)
	k._mesh(Mats.toy_mesh([[Mats.tube(0.5, 0.36, 0.5, 18), Transform3D(Basis(), p + Vector3(0, 0.2, 0)), Mats.YELLOW], [Mats.tube(0.62, 0.62, 0.16, 18), Transform3D(Basis(), p + Vector3(0, 0.48, 0)), Mats.RED], [Mats.tube(VALVE_R - 0.4, VALVE_R - 0.4, 0.02, 30), Transform3D(Basis(), p + Vector3(0, 0.012, 0)), col.lightened(0.2)]]), Mats.paint())
	valves.append({"p": p, "n": 0})

func _fish(k: Kit, team: int, s: float, col: Color) -> void:
	var g := Node3D.new()
	g.position = Vector3(s * 31.0, 0.0, 0)
	g.rotation.y = -s * PI / 2.0
	k.root.add_child(g)
	# it looks towards the middle; the mesh looks along +z
	var parts := [[Mats.ball(5.0, 32), Transform3D(Basis.from_scale(Vector3(0.92, 1.0, 1.08)), Vector3.ZERO), col], [Mats.ball(4.6, 28), Transform3D(Basis.from_scale(Vector3(0.86, 0.8, 0.98)), Vector3(0, -1.25, 0.5)), Color("fff6e6")]]
	for x in [-1.0, 1.0]:
		parts.append([Mats.ball(1.15, 20), Transform3D(Basis(), Vector3(x * 2.15, 1.7, 4.0)), Color.WHITE])
		parts.append([Mats.ball(0.62, 16), Transform3D(Basis(), Vector3(x * 2.05, 1.75, 4.85)), Color("2a1f4d")])
		parts.append([Mats.ball(0.2, 8), Transform3D(Basis(), Vector3(x * 2.05 + 0.2, 2.05, 5.32)), Color.WHITE])
		parts.append([Mats.ball(1.5, 16), Transform3D(Basis(Vector3.BACK, x * 0.5) * Basis.from_scale(Vector3(1.3, 0.24, 0.8)), Vector3(x * 5.0, -0.6, 0.6)), col.lightened(0.3)])
		parts.append([Mats.ball(1.7, 16), Transform3D(Basis(Vector3.RIGHT, x * 0.7) * Basis.from_scale(Vector3(0.24, 1.2, 0.7)), Vector3(0, x * 1.4, -5.9)), col.lightened(0.3)])
	parts.append([Mats.ball(0.95, 18), Transform3D(Basis.from_scale(Vector3(1.3, 0.75, 0.7)), Vector3(0, -0.5, 5.3)), Mats.EDGE])
	parts.append([Mats.ball(0.5, 14), Transform3D(Basis.from_scale(Vector3(1.3, 0.6, 0.6)), Vector3(0, -0.5, 5.8)), Color("5c2450")])
	for i in 5:
		parts.append([Mats.tube(0.45, 0.02, 1.3, 8), Transform3D(Basis(Vector3.RIGHT, -0.5 - i * 0.28), Vector3(0, 5.0 - i * i * 0.22, 0.6 - i * 1.15)), col.lightened(0.3)])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	fish.append({"node": g, "size": 0.4, "jig": 0.0})

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var j := i / 2
		out.append({"pos": Vector3(side * (8.6 + (j / 4) * 2.1), 1.2, [-1.6, 1.6, -9.6, 9.6][j % 4] + 0.5 * (j / 4 % 2)), "yaw": PI / 2 * side})
	return out

func gain(team: int) -> float:
	return 0.46 * pow(16.0 / maxf(1.0, sizes[team]), 0.75)

func press(q: Dictionary, c: Contestant, rnd) -> void:
	var team: int = c.team
	if q.lift < 0.72 or (q.team >= 0 and q.team != team):
		return
	q.lift = 0.0
	var worth: float = gain(team) * (4.0 if q.team < 0 else 1.0)
	air[team] = minf(100.0, air[team] + worth)
	fish[team].jig = 1.0
	c.score += 4 if q.team < 0 else 1
	c.score_t = rnd.play_time
	c.model.kick(-3.0)
	var mine: bool = c == rnd.watch
	Sfx.play("pump", q.p, 1.0 if mine else 0.4, 0.05, 0.85 + 0.5 * air[team] / 100.0)
	Fx.puff(q.p + Vector3(0, 0.4, 0), 6)
	if mine:
		rnd.jolt("land", 0.5)
		if q.team < 0:
			rnd.announce.emit("GOLDEN PUMP!", Mats.YELLOW)

func update(t: float, dt: float, rnd) -> void:
	time = t
	var live: bool = rnd.phase == "play"
	for q in pumps:
		q.lift = minf(1.0, q.lift + dt * q.rate)
		q.folds.scale = Vector3(1.0 + 0.16 * (1.0 - q.lift), 0.32 + 0.68 * q.lift, 1.0 + 0.16 * (1.0 - q.lift))
	for v in valves:
		v.n = 0
	for c in rnd.contestants:
		if c.hidden_out or c.team < 0:
			continue
		var was: bool = up.get(c, false)
		up[c] = not c.grounded
		if not live:
			continue
		if c.grounded and was:
			for q in pumps:
				if c.ground_collider == q.body:
					press(q, c, rnd)
		var foe: int = 1 - c.team
		var d: Vector3 = c.global_position - valves[foe].p
		if c.state != "tumble" and Vector2(d.x, d.z).length() < VALVE_R and d.y < 2.5:
			valves[foe].n += 1
	hiss -= dt
	for team in 2:
		var n: int = mini(3, valves[team].n)
		if live and n > 0 and air[team] > 0.0:
			air[team] = maxf(0.0, air[team] - LEAK * n * dt * pow(16.0 / maxf(1.0, sizes[team]), 0.4))
			if hiss <= 0.0:
				hiss = 0.16
				Fx.puff(valves[team].p + Vector3(0, 0.7, 0), 3)
				Sfx.play("whoosh", valves[team].p, 0.35, 0.1, 1.6)
				if rnd.watch and rnd.watch.team == team and fmod(rnd.play_time, 9.0) < 0.17:
					rnd.announce.emit("+ THEY ARE AT OUR VALVE!", Mats.RED)
		var f: Dictionary = fish[team]
		f.jig = move_toward(f.jig, 0.0, dt * 5.0)
		if burst == team:
			f.node.visible = false
			continue
		f.size = lerpf(f.size, 0.4 + 0.62 * air[team] / 100.0, minf(1.0, dt * 5.0))
		var tight := maxf(0.0, air[team] - 80.0) / 20.0
		var shake := tight * 0.035 * sin(t * 42.0)
		var s: float = f.size + 0.03 * f.jig + shake
		f.node.scale = Vector3(s + 0.02 * f.jig, s - 0.03 * f.jig, s)
		f.node.position.y = 5.0 * s + 0.4 + 0.35 * sin(t * 1.3 + team * 2.0)
	counts = [int(air[0]), int(air[1])]
	if live and burst < 0:
		for team in 2:
			if air[team] >= 100.0:
				_bang(team, rnd)

func _bang(team: int, rnd) -> void:
	burst = team
	counts[team] = 100
	counts[1 - team] = mini(99, counts[1 - team])
	air[1 - team] = minf(99.0, air[1 - team])
	var p: Vector3 = fish[team].node.position
	Sfx.play("boom", p, 1.0)
	Sfx.play("cheer", null, 0.9)
	for i in 4:
		Fx.confetti(p + Vector3(0, 1.5 * i, (i - 1.5) * 2.5), 40, 8.0)
	Fx.ring(p, Color.WHITE, 16.0, 0.6)
	rnd.jolt("hit", 1.0)
	# the round's clock runs out right now
	duration = rnd.play_time

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var me := Vector2(c.global_position.x, c.global_position.z)
	var team: int = c.team
	if team < 0:
		return Vector2.ZERO
	var s := -1.0 if team == 0 else 1.0
	if not b.memo.has("job"):
		# most of them pump, some sneak over, a few guard the valve
		var r := randf()
		b.memo.job = "raid" if r < 0.05 + 0.14 * b.p.aggression else ("guard" if r > 0.92 else "pump")
	b.memo.hold = b.memo.get("hold", randf_range(6.0, 14.0)) - dt
	if b.memo.hold <= 0.0:
		b.memo.hold = randf_range(8.0, 16.0)
		b.memo.job = "raid" if randf() < 0.05 + 0.14 * b.p.aggression else "pump"
	var job: String = b.memo.job
	if job != "raid" and valves[team].n > 0 and me.distance_to(Vector2(VALVE.x * s, 0)) < 9.0 and randf() < 0.9:
		job = "guard"
	var goal := Vector2.ZERO
	match job:
		"raid":
			goal = Vector2(-VALVE.x * s, 0)
			if me.distance_to(goal) < VALVE_R - 0.8:
				return Vector2(sin(t * 3.0 + c.cid), cos(t * 2.3 + c.cid)) * 0.3
		"guard":
			goal = Vector2(VALVE.x * s, 0)
			for o in b.round_ref.contestants:
				if o.team == 1 - team and not o.hidden_out and o.state != "tumble":
					var q := Vector2(o.global_position.x, o.global_position.z)
					if q.distance_to(goal) < 4.5:
						goal = q
						if think and c.grounded and me.distance_to(q) < 2.8 and randf() < 0.3 * b.p.dive + 0.05:
							c.input.dive = true
							return (q - me).normalized()
						break
		_:
			if not b.memo.has("pump") or (think and c.grounded and pumps[b.memo.pump].lift < 0.35 and randf() < 0.5):
				var best := 0
				var cost := INF
				for i in pumps.size():
					var q: Dictionary = pumps[i]
					if q.team != team and q.team >= 0:
						continue
					var far := me.distance_to(Vector2(q.p.x, q.p.z))
					var ready: float = maxf(0.0, (1.0 - q.lift) / q.rate - far / 7.5)
					var k: float = far + ready * 6.0 + randf() * 4.0 - (2.5 if q.team < 0 else 0.0)
					if k < cost:
						cost = k
						best = i
				b.memo.pump = best
			var q: Dictionary = pumps[b.memo.pump]
			goal = Vector2(q.p.x, q.p.z)
			var far := me.distance_to(goal)
			if c.grounded and q.lift > (0.62 if far < 1.7 else 0.4) and far < 3.1 and think and randf() < 0.45 + 0.5 * b.p.skill:
				b.jump()
			if far < 0.5:
				return Vector2.ZERO
			if far > 1.7 and far < 2.7 and q.lift < 0.4 and c.grounded:
				return Vector2.ZERO
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	if think and c.grounded and absf(me.x) < 2.2 and m.x * me.x < 0.0:
		b.jump()                     # over the soft wall
	return m
