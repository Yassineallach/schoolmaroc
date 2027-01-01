extends Course
## Team round: jump on your own pumps to blow up your balloon fish. The first fish to burst wins the round for its team.
## Whoever stands on the other side's valve lets their air out, and the golden pump in the middle gives four times as much.
## Layouts: six pumps in each half; pumps on a turning floor that belong to whichever side they are on; and two giant bellows for each
## side that give the more, the more friends come down on them together.

const HALF := Vector2(21.0, 12.5)
const PUMPS := [[5.6, -8.2], [5.6, 8.2], [11.4, -4.4], [11.4, 4.4], [16.8, -9.2], [16.8, 9.2]]
const VALVE := Vector2(17.6, 0.0)
const VALVE_R := 2.5
const LEAK := 0.6
const TURN_R := 7.7               # Pump Carousel: how far from the middle the pumps stand
const DISC := 0.3
const BIG := [[8.4, -7.4], [8.4, 7.4]]
const BIG_R := 3.35
const TOGETHER := 0.42            # Big Bellows: whoever lands within this time after the first one counts too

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

static func turn(t: float) -> float:
	return 0.15 * t + 0.0011 * t * t

func build(k: Kit, rnd) -> void:
	sizes = [ceili(rnd.contestants.size() / 2.0), rnd.contestants.size() / 2]
	for team in 2:
		var s := -1.0 if team == 0 else 1.0
		var col: Color = G.COLORS.team_a if team == 0 else G.COLORS.team_b
		k.plat(Vector3(s * HALF.x / 2.0, -0.5, 0), Vector3(HALF.x, 1, HALF.y * 2), col.lightened(0.62), col.lightened(0.5), col)
		k.pillar(Vector3(s * 11, 0, 0), 2.2, -1, -22, col)
		# hoses painted from the pumps to the fish
		var hose := []
		var mine: Array = [PUMPS, [[12.8, -4.0], [12.8, 4.0]], BIG][layout]
		for d in mine:
			var a := Vector2(d[0] * s, d[1])
			var b := Vector2(HALF.x * s, signf(d[1]) * 2.0)
			for i in 9:
				var q := a.lerp(b, i / 8.0)
				hose.append([Mats.ball(0.3, 8), Transform3D(Basis.from_scale(Vector3(1, 0.3, 1)), Vector3(q.x, 0.03, q.y)), Color.WHITE if i % 2 else col])
		k._mesh(Mats.toy_mesh(hose), Mats.paint()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if layout != 1:
			for d in mine:
				_pump(k, Vector3(d[0] * s, 0, d[1]), team, col, layout == 2)
		_valve(k, Vector3(VALVE.x * s, 0, VALVE.y), col)
		_fish(k, team, s, col)
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -2, s * 21), 0.0 if s < 0 else PI, 30)
		if layout == 1:
			continue
		# a soft wall in the middle that anybody can hop over
		var parts := []
		for i in 8:
			parts.append([Mats.ball(0.66, 14), Transform3D(Basis(), Vector3(0, 0.5, s * (3.4 + i * 1.18))), Mats.YELLOW if i % 2 else Color.WHITE])
		k._mesh(Mats.toy_mesh(parts), Mats.paint())
		k.solid(parts)
	if layout == 1:
		_carousel(k)
	_pump(k, Vector3(0, DISC if layout == 1 else 0.0, 0), -1, Mats.YELLOW)

## A turning floor with eight pumps. A pump that crosses the middle takes the colour of the other side.
func _carousel(k: Kit) -> void:
	var g := Node3D.new()
	g.add_child(World.prop("games", "carousel"))
	k.root.add_child(World.prop("games", "carousel_rim"))
	var cols := []
	for i in 24:
		cols.append({"shape": _wedge([[2.92, -0.2], [2.92, DISC], [11.0, -0.2], [11.0, DISC]], TAU * i / 24.0, TAU / 24.0)})
		k._add_shape(k.statics, _wedge([[11.04, -0.2], [11.04, DISC], [11.2, DISC], [12.4, 0.0], [12.4, -0.2]], TAU * i / 24.0, TAU / 24.0), Transform3D.IDENTITY)
	k.mover(g, cols, func(t: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, turn(t)), Vector3.ZERO))
	k.cyl_plat(Vector3(0, DISC / 2.0 - 0.1, 0), 2.88, DISC + 0.2, Color("ffe08a"), Color("fff5c9"), Mats.ORANGE, 48)
	for i in 8:
		var a := TAU * (i + 0.5) / 8.0
		var p := Vector3(cos(a) * TURN_R, DISC, sin(a) * TURN_R)
		_pump(k, p, 0 if p.x < 0.0 else 1, Color.WHITE, false, g)
	# where the middle is: a string of flags high above it
	for s in [-1.0, 1.0]:
		k._strut(Vector3(0, -3.0, s * 13.3), Vector3(0, 7.6, s * 13.3), 0.35)
		k._post(Vector3(0, 2.3, s * 13.3), 0.35, 10.6)
	k.lamp_line(Vector3(0, 7.4, -13.3), Vector3(0, 7.4, 13.3), 1.2)

## A piece of a ring with this profile [(radius, height)].
static func _wedge(profile: Array, from: float, long: float) -> ConvexPolygonShape3D:
	var pts := PackedVector3Array()
	for e in [0.0, 0.5, 1.0]:
		var a: float = from + long * e
		for q in profile:
			pts.append(Vector3(cos(a) * q[0], q[1], sin(a) * q[0]))
	var shape := ConvexPolygonShape3D.new()
	shape.points = pts
	return shape

func _pump(k: Kit, p: Vector3, team: int, col: Color, big := false, disc: Node3D = null) -> void:
	var gold := team < 0
	var q := {"p": p, "team": team, "lift": 1.0, "rate": 0.32 if gold else (0.45 if big else (1.6 if disc else 1.05)), "by": -1, "big": big, "r": BIG_R if big else 1.55, "win": 0.0, "who": [], "told": false, "home": p, "rides": disc != null, "skins": []}
	var wide := BIG_R / 1.6 if big else 1.0
	if disc:
		k.toy("pump_base", p, Color.WHITE, disc)
		var both := Node3D.new()
		both.position = p
		disc.add_child(both)
		var g := Node3D.new()
		for side in 2:
			var tint: Color = G.COLORS.team_a if side == 0 else G.COLORS.team_b
			q.skins.append([k.toy("pump_folds", Vector3.ZERO, tint, both), k.toy("pump_pedal", Vector3.ZERO, tint, g)])
			for n in q.skins[side]:
				n.visible = side == team
		q.folds = both
		var plate := CylinderShape3D.new()
		plate.radius = 1.55
		plate.height = 0.3
		q.body = k.mover(g, [{"shape": plate, "xf": Transform3D(Basis(), Vector3(0, -0.15, 0))}], func(t: float) -> Transform3D:
			var way := Basis(Vector3.UP, turn(t))
			return Transform3D(way, way * p + Vector3(0, 0.36 + 0.72 * q.lift, 0)))
		pumps.append(q)
		return
	k.toy("pump_base", p).scale = Vector3(wide, 1, wide)
	var folds := Node3D.new()
	folds.position = p
	k.root.add_child(folds)
	k.toy("pump_folds", Vector3.ZERO, col, folds).scale = Vector3(wide, 1, wide)
	q.folds = folds
	var g := Node3D.new()
	k.toy("pump_pedal", Vector3.ZERO, Color("ffd64a") if gold else col, g).scale = Vector3(wide, 1, wide)
	var cyl := CylinderShape3D.new()
	cyl.radius = BIG_R - 0.05 if big else 1.55
	cyl.height = 0.3
	q.body = k.mover(g, [{"shape": cyl, "xf": Transform3D(Basis(), Vector3(0, -0.15, 0))}], func(_t: float) -> Transform3D: return Transform3D(Basis(), p + Vector3(0, 0.36 + 0.72 * q.lift, 0)))
	pumps.append(q)

func _valve(k: Kit, p: Vector3, col: Color) -> void:
	k.floor_ring(p + Vector3(0, 0.03, 0), VALVE_R, 0.35, Mats.RED)
	var parts := [[Mats.tube(0.5, 0.36, 0.5, 18), Transform3D(Basis(), p + Vector3(0, 0.2, 0)), Mats.YELLOW], [Mats.tube(0.62, 0.62, 0.16, 18), Transform3D(Basis(), p + Vector3(0, 0.48, 0)), Mats.RED], [Mats.tube(VALVE_R - 0.4, VALVE_R - 0.4, 0.02, 30), Transform3D(Basis(), p + Vector3(0, 0.012, 0)), col.lightened(0.2)]]
	k._mesh(Mats.toy_mesh([parts[2]]), Mats.paint())
	k.toy("valve", p)
	k.solid(parts)
	valves.append({"p": p, "n": 0})

func _fish(k: Kit, team: int, s: float, col: Color) -> void:
	var g := Node3D.new()
	g.position = Vector3(s * 31.0, 0.0, 0)
	g.rotation.y = -s * PI / 2.0
	k.root.add_child(g)
	# it looks towards the middle; the mesh looks along +z
	k.toy("puffer", Vector3.ZERO, col, g)
	fish.append({"node": g, "size": 0.4, "jig": 0.0})

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var side := -1.0 if i % 2 == 0 else 1.0
		var j := i / 2
		if layout > 0:
			out.append({"pos": Vector3(side * (13.4 + (j / 4) * 2.0), 1.2, [-5.4, 5.4, -9.8, 9.8][j % 4]), "yaw": PI / 2 * side})
			continue
		out.append({"pos": Vector3(side * (8.6 + (j / 4) * 2.1), 1.2, [-1.6, 1.6, -9.6, 9.6][j % 4] + 0.5 * (j / 4 % 2)), "yaw": PI / 2 * side})
	return out

func gain(team: int) -> float:
	return 0.46 * pow(16.0 / maxf(1.0, sizes[team]), 0.75)

func press(q: Dictionary, c: Contestant, rnd) -> void:
	var team: int = c.team
	if q.lift < 0.72 or (q.team >= 0 and q.team != team):
		return
	if q.big:
		if q.win <= 0.0:
			q.win = TOGETHER
			q.who = []
		if not q.who.has(c):
			q.who.append(c)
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

## Everybody who came down on the big bellows together: the more, the better each of them counts.
func heave(q: Dictionary, rnd) -> void:
	var n: int = q.who.size()
	var team: int = q.team
	q.lift = 0.0
	q.told = false
	air[team] = minf(100.0, air[team] + gain(team) * n * (1.0 + 0.15 * (n - 1)))
	fish[team].jig = 1.0
	Sfx.play("pump", q.p, 1.0, 0.05, 1.15 - 0.05 * mini(n, 8))
	Fx.ring(q.p + Vector3(0, 0.3, 0), G.COLORS.team_a if team == 0 else G.COLORS.team_b, 3.4 + 0.35 * n, 0.35)
	Fx.puff(q.p + Vector3(0, 0.4, 0), mini(16, 4 + 2 * n))
	for c in q.who:
		c.score += n
		c.score_t = rnd.play_time
		c.model.kick(-3.5)
		if c == rnd.watch:
			rnd.jolt("land", minf(1.0, 0.4 + 0.1 * n))
			if n > 1:
				rnd.announce.emit("HEAVE HO! x%d" % n, Mats.YELLOW)
	q.who = []

func update(t: float, dt: float, rnd) -> void:
	time = t
	var live: bool = rnd.phase == "play"
	for q in pumps:
		if q.win > 0.0:
			q.win -= dt
			if q.win <= 0.0:
				heave(q, rnd)
		else:
			q.lift = minf(1.0, q.lift + dt * q.rate)
		if q.big and q.lift >= 1.0 and not q.told and live:
			q.told = true          # full: this is the moment to jump
			Fx.ring(q.p + Vector3(0, 1.2, 0), Color.WHITE, BIG_R + 0.8, 0.4)
			Sfx.play("horn", q.p, 0.35, 0.02, 1.5)
		if q.rides:
			q.p = Basis(Vector3.UP, turn(t)) * q.home
			var side := 0 if q.p.x < 0.0 else 1
			if side != q.team:
				q.team = side
				for i in 2:
					for n in q.skins[i]:
						n.visible = i == side
				Fx.puff(q.p + Vector3(0, 1.0, 0), 8)
				if live:
					Sfx.play("pop", q.p, 0.5, 0.05, 1.3)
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
	if job == "pump" and layout == 2:
		return _heave_think(b, me, dt, think)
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
			if not b.memo.has("pump") or pumps[b.memo.pump].team == 1 - team or (think and c.grounded and pumps[b.memo.pump].lift < 0.35 and randf() < 0.5):
				var best := 0
				var cost := INF
				for i in pumps.size():
					var q: Dictionary = pumps[i]
					if q.team != team and q.team >= 0:
						continue
					var far := me.distance_to(Vector2(q.p.x, q.p.z))
					if q.rides:
						# is there time left before it changes sides?
						var after: Vector3 = Basis(Vector3.UP, turn(t + far / 7.0 + 1.0)) * q.home
						if (0 if after.x < 0.0 else 1) != team:
							continue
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
	if layout != 1 and think and c.grounded and absf(me.x) < 2.2 and m.x * me.x < 0.0:
		b.jump()                     # over the soft wall
	return m

## Big Bellows: get on, wait until it is full, and jump when the ring flashes.
func _heave_think(b, me: Vector2, dt: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var team: int = c.team
	b.memo.stay = b.memo.get("stay", 0.0) - dt
	if not b.memo.has("pump") or b.memo.stay <= 0.0:
		b.memo.stay = randf_range(7.0, 14.0)
		var cost := INF
		for i in pumps.size():
			var q: Dictionary = pumps[i]
			if q.team == 1 - team:
				continue
			var there := 0
			for o in b.round_ref.contestants:
				if o != c and o.team == team and Vector2(o.global_position.x - q.p.x, o.global_position.z - q.p.z).length() < q.r + 1.0:
					there += 1
			var k: float = me.distance_to(Vector2(q.p.x, q.p.z)) + randf() * 6.0 - (minf(there, 4) * 0.8 if q.big else 1.0 - 2.5 * there)
			if k < cost:
				cost = k
				b.memo.pump = i
	var q: Dictionary = pumps[b.memo.pump]
	var goal := Vector2(q.p.x, q.p.z)
	if q.big:
		if not b.memo.has("place"):
			b.memo.place = Vector2.from_angle(randf() * TAU) * randf_range(0.5, 2.2)
		goal += b.memo.place
	var far := me.distance_to(Vector2(q.p.x, q.p.z))
	if far < q.r:
		b.memo.ready = b.memo.get("ready", 0.0) - dt if q.lift >= 0.99 else randf_range(0.05, 0.15 + 0.5 * (1.1 - b.p.skill))
		if c.grounded and q.lift >= 0.99 and b.memo.ready <= 0.0:
			b.jump()
	elif far < q.r + 1.1 and c.grounded and think:
		b.jump()
	if think and c.grounded and absf(me.x) < 2.2 and (goal.x - me.x) * me.x < 0.0:
		b.jump()                     # over the soft wall
	return b.seek(goal.x, goal.y, b.p.speed) if me.distance_to(goal) > 0.6 else Vector2.ZERO
