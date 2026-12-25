extends Course
## Final on the back of a whale who wants to be alone. It rolls, spouts, slaps its tail and gets the hiccups, faster
## and faster. The last racer on board wins. Three layouts, see Courses.LAYOUTS: the whale alone, with a calf that leaps
## across her back, and one that dives while rocks of barnacles come up through the mat.

const R := 12.5
const WORDS := {"roll": "IT ROLLS!", "spout": "SPOUT! LEAVE THE MIDDLE", "tail": "TAIL SLAP! JUMP", "hic": "HICCUPS!", "dive": "IT DIVES! UP ON A ROCK"}
const NO_ROCKS := "NO ROCKS LEFT! TO THE HEAD"
const DEEP := 8.15                # so far down it dives; the sea then stands over the mat, but not over the rocks
const ROCK_H := 1.25
const CALF_R := 2.1
const LAST_ROCK := 72.0            # from now on it dives without any rocks

var tilt := Vector2.ZERO
var tilt_v := Vector2.ZERO
var lean := Vector2.ZERO
var bump := 0.0
var bump_v := 0.0
var deck := {"conveyor": Vector3.ZERO, "slip": 0.62}
var act := ""                     # what comes next or happens now
var last_act := ""
var phase_ := "rest"              # rest, warn, go
var act_t := 1.6
var hics := 0
var swung := false
var front := 99.0                 # where the tail wave is
var washed := {}
var play := 0.0
var seen := {}
var now := 0.0
var jet: MeshInstance3D
var jet_t := 9.0
var ripple: MeshInstance3D
var flukes: Node3D
var lids: Array = []
var bubbles := 0.0
var sink := 0.0                   # how deep it is just now
var rocks: Array = []             # { "at": Vector2, "up": 0..1, "want", "body", "shape", "deck" }
var dives := 0
var wet := false                  # the sea is over the mat
var calf: Node3D
var mark: Node3D
var leap := {"t": 99.0, "warn": 1.5, "from": Vector2.ZERO, "to": Vector2.ZERO, "way": Vector2.RIGHT, "hit": {}}
var next_leap := 5.0

func _init() -> void:
	mode = "survival"
	kill_y = -6.5
	sea_y = -7.5
	duration = 110.0
	custom_ai = true
	flyover = [Vector3(0, 24, 36), Vector3(27, 13, 0), Vector3(6, 8, 26), Vector3(-24, 10, -6), Vector3(0, 11, 25)]
	finish_area = {"x": [-5.0, 5.0], "z": [-5.0, 5.0]}

func basis() -> Basis:
	var a := tilt.length()
	if a < 0.0005:
		return Basis()
	return Basis(Vector3(tilt.y, 0, -tilt.x) / a, a)

func build(k: Kit, _round) -> void:
	var g := Node3D.new()
	# the whale and the mat on its back come from tools/blender/world_giants.py; the floor of the mat is flat
	k._mesh(Mats.tube(R - 0.3, R - 0.1, 0.5, 64), Mats.tex_mat(Mats.stripe_tex(Color("8fd3f5"), Color("a6e0fb"), 8), 0.45), Transform3D(Basis(), Vector3(0, -0.25, 0)), g)
	for what in ["whale", "whale_mat"]:
		g.add_child(World.prop("giants", what))
	for s in [-1.0, 1.0]:
		var lid := World.prop("giants", "whale_brow")
		lid.transform = Transform3D(Basis(Vector3.BACK, -s * 0.35), Vector3(s * 3.3, 3.75, -13.6))
		g.add_child(lid)
		lids.append(lid)
		k.soft(lid)
	flukes = Node3D.new()
	flukes.position = Vector3(0, -4.5, 15.5)
	g.add_child(flukes)
	flukes.add_child(World.prop("giants", "whale_tail"))
	# the forehead and the eyes stand above the floor: nobody walks through them
	var brow := [[Mats.ball(6.6, 32), Transform3D(Basis.from_scale(Vector3(1.35, 0.82, 1.0)), Vector3(0, -3.2, -15.5))]]
	for s in [-1.0, 1.0]:
		brow.append([Mats.ball(1.84, 24), Transform3D(Basis(), Vector3(s * 3.4, 2.3, -14.6))])
	var floor_s := CylinderShape3D.new()
	floor_s.radius = R
	floor_s.height = 1.0
	k.mover(g, [{"shape": floor_s, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}] + k.fit(brow), func(_t: float) -> Transform3D: return Transform3D(basis(), Vector3(0, bump - sink, 0)), {}, deck)
	jet = World.prop("giants", "whale_spout")
	ripple = World.prop("giants", "whale_wave")
	for n: Node3D in [jet, ripple]:
		k.root.add_child(k.soft(n))
		n.visible = false
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 8:
		var a := TAU * i / 8.0
		k.balloon(Vector3(cos(a) * 24, 8 + i % 2, sin(a) * 24), [Mats.EDGE, Mats.YELLOW, Mats.MINT, Mats.ORANGE][i % 4])
	for s in [-1, 1]:
		k.bleachers(Vector3(s * (R + 13), -3, 0), -PI / 2 * s, 22)

	if layout == 1:
		calf = World.prop("finals", "calf")
		mark = Node3D.new()
		k._mesh(_disc(CALF_R + 0.25), Mats.glow(Color(1.0, 0.25, 0.6, 0.42)), Transform3D.IDENTITY, mark).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		k._mesh(_disc(0.8), Mats.glow(Color(1.0, 0.85, 0.95, 0.7)), Transform3D(Basis(), Vector3(0, 0.02, 0)), mark).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for n: Node3D in [calf, mark]:
			k.root.add_child(k.soft(n))
			n.visible = false
	elif layout == 2:
		for i in 4:
			_rock(k, i)

static func _disc(r: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = 0.02
	m.radial_segments = 40
	return m

## A rock of barnacles that waits inside the whale until it dives.
func _rock(k: Kit, i: int) -> void:
	var one := {"at": Vector2(6, 0).rotated(i * TAU / 4.0), "up": 0.0, "want": 0.0, "deck": {"conveyor": Vector3.ZERO, "slip": 0.62}}
	var cone := CylinderMesh.new()
	cone.bottom_radius = 1.78
	cone.top_radius = 1.44
	cone.height = ROCK_H
	var cs := {"shape": cone.create_convex_shape(), "xf": Transform3D(Basis(), Vector3(0, ROCK_H / 2.0, 0))}
	var g := Node3D.new()
	g.add_child(World.prop("finals", "barnacles"))
	one.body = k.mover(g, [cs], func(_t: float) -> Transform3D:
		var here := Vector3(one.at.x, (one.up - 1.0) * (ROCK_H + 0.25), one.at.y)
		return Transform3D(basis(), Vector3(0, bump - sink, 0)) * Transform3D(Basis(Vector3.UP, i * 1.3), here), {}, one.deck)
	one.shape = one.body.get_child(1)
	rocks.append(one)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n + 0.3
		var r := 6.2 if n <= 12 or i % 2 else 10.2
		out.append({"pos": Vector3(cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

func heat() -> float:
	return clampf(play / 35.0, 0.0, 1.0)

## After half a minute it really loses its temper, so the round always ends.
func fury() -> float:
	return clampf((play - 26.0) / 48.0, 0.0, 1.0)

func start(what: String) -> void:
	act = what
	phase_ = "warn"
	act_t = lerpf(1.35, 0.8, heat())
	if what == "roll":
		var side := 1.0 if randf() < 0.5 else -1.0
		lean = Vector2(side, randf_range(-0.7, 0.7)).normalized()
	elif what == "hic":
		hics = 1 + randi() % (1 + int(heat() * 2.6))
	elif what == "dive":
		_raise_rocks()
	Sfx.play("whale", Vector3(0, 0, -14), 0.9, 0.1)

## Before a dive rocks come up in new places: four at first, later only one, and in the end none.
func _raise_rocks() -> void:
	act_t = lerpf(2.5, 1.9, heat())
	var many := maxi(1, 4 - dives) if play < LAST_ROCK else 0
	var a := randf() * TAU
	for i in rocks.size():
		rocks[i].want = 1.0 if i < many else 0.0
		if i < many:
			rocks[i].at = Vector2.from_angle(a + i * TAU / many + randf_range(-0.3, 0.3)) * randf_range(4.0, 7.6)
	dives += 1
	Sfx.play("whoosh", null, 0.7, 0.05, 0.7)

func update(t: float, dt: float, rnd) -> void:
	now = t
	var live: bool = rnd.phase == "play"
	if live:
		play += dt
		act_t -= dt
		match phase_:
			"rest":
				if act_t <= 0.0:
					var list: Array = [["roll", "roll", "spout", "tail", "hic"], ["roll", "roll", "spout", "hic"], ["dive", "dive", "roll", "tail", "hic"]][layout]
					list = list.filter(func(x): return x != last_act)
					start(list.pick_random())
					if not seen.has(act):
						seen[act] = true
						rnd.announce.emit(WORDS[act], Mats.YELLOW)
					elif act == "dive" and play >= LAST_ROCK and not seen.has("none"):
						seen.none = true
						rnd.announce.emit(NO_ROCKS, Mats.HOT)
			"warn":
				if act_t <= 0.0:
					_go(rnd)
			"go":
				if act == "hic" and act_t <= 0.0 and hics > 0:
					_hic(rnd)
				elif act_t <= 0.0:
					last_act = act
					act = ""
					phase_ = "rest"
					act_t = lerpf(1.3, 0.25, heat())
		deck.slip = lerpf(0.62, 0.36, heat()) - 0.12 * fury()
		if act == "roll" and phase_ == "go" and not swung and heat() > 0.6 and act_t < 1.1:
			# and back to the other side
			swung = true
			act_t = 1.9
			lean = -lean
	var want := Vector2(sin(t * 0.7), cos(t * 0.53)) * 0.035
	if act == "roll":
		# a small lean the other way first, then the real one
		want = lean * (-0.07 if phase_ == "warn" else lerpf(0.25, 0.43, heat()))
	tilt_v += ((want - tilt) * 11.0 - tilt_v * 4.4) * dt
	tilt = (tilt + tilt_v * dt).limit_length(0.46)
	bump_v += (-bump * 90.0 - bump_v * 9.0) * dt
	bump += bump_v * dt
	deck.conveyor = Vector3(tilt.x, 0, tilt.y).normalized() * maxf(0.0, tilt.length() - 0.07) * (lerpf(16.0, 27.0, fury()) + maxf(0.0, play - 50.0) * 0.45)
	if layout == 1:
		_leap(dt, rnd, live)
	elif layout == 2:
		_dive(dt)
	_show(t, dt, rnd)
	if front < 90.0:
		_wash(dt, rnd)
	if live:
		var what: String = WORDS[act] if act != "" else "HOLD ON..."
		if act == "dive" and play >= LAST_ROCK:
			what = NO_ROCKS
		hud_text = "%s   ·   ALIVE  %d" % [what, rnd.alive_count()]

func _go(rnd) -> void:
	phase_ = "go"
	match act:
		"roll":
			act_t = lerpf(1.9, 2.5, heat())
			swung = false
			Sfx.play("wave", null, 0.8, 0.05, 1.3)
		"spout":
			act_t = 0.9
			jet_t = 0.0
			Sfx.play("boom", Vector3.ZERO, 0.9, 0.05, 1.3)
			for i in 3:
				Fx.splash(Vector3(randf_range(-1, 1), 1.0 + i * 2.0, randf_range(-1, 1)), Color("c8f4ff"))
			for c in rnd.contestants:
				if c.hidden_out or c.status != "active":
					continue
				var d := Vector2(c.global_position.x, c.global_position.z)
				if d.length() < 3.7 and c.global_position.y < 5.0:
					d = d.normalized() if d.length() > 0.2 else Vector2.from_angle(randf() * TAU)
					c.knock(Vector3(d.x * 7.5, 13.5, d.y * 7.5), true)
					if c == rnd.watch:
						rnd.jolt("hit", 1.0)
		"tail":
			act_t = 2.3
			front = R + 0.5
			washed = {}
			Sfx.play("stamp", Vector3(0, 0, R), 1.0, 0.05, 0.8)
			Fx.splash(Vector3(-4, 0, R + 1), Color("c8f4ff"))
			Fx.splash(Vector3(4, 0, R + 1), Color("c8f4ff"))
			if rnd.watch:
				rnd.jolt("land", 0.7)
		"hic":
			_hic(rnd)
		"dive":
			act_t = lerpf(3.9, 4.6, heat())
			Sfx.play("wave", null, 0.9, 0.05, 0.9)

## Down with the rocks out, the sea runs over the back towards the tail, and up again.
func _dive(dt: float) -> void:
	var down := act == "dive" and phase_ == "go" and act_t > 1.0
	var was := sink
	sink = move_toward(sink, DEEP if down else 0.0, dt * (DEEP / 1.35) * clampf(0.12 + 4.0 * minf(sink, DEEP - sink) / DEEP, 0.12, 1.25))
	kill_y = -6.5 - sink * 0.55
	if was < 7.6 and sink >= 7.6 or was > 7.6 and sink <= 7.6:
		Sfx.play("wave", null, 0.9, 0.05, 1.1)
		for i in 10:
			var a := TAU * i / 10.0
			Fx.splash(Vector3(cos(a) * R, sea_y + 0.4, sin(a) * R), Color("c8f4ff"))
	wet = sink > 7.6
	var flat: Vector3 = deck.conveyor
	if wet:
		deck.conveyor = flat + Vector3(0, 0, lerpf(9.5, 17.0, heat()) + maxf(0.0, play - LAST_ROCK) * 0.4)
	if act != "dive":
		for o in rocks:
			o.want = 0.0
	for o in rocks:
		o.up = move_toward(o.up, o.want, dt / (0.8 if o.want > 0.0 else 0.5))
		o.deck.conveyor = flat * 0.8
		o.deck.slip = deck.slip
		var off: bool = o.up < 0.25
		if o.shape.disabled != off:
			o.shape.set_deferred("disabled", off)

## The calf jumps out of the sea, lands on the pink spot and is gone on the other side.
func _leap(dt: float, rnd, live: bool) -> void:
	if live:
		next_leap -= dt
		if next_leap <= 0.0 and leap.t > 4.0:
			next_leap = lerpf(4.6, 2.5, heat())
			var way := Vector2.from_angle([0.0, PI][randi() % 2] + randf_range(-0.5, 0.5))
			# half of the time it goes for somebody
			var list: Array = rnd.contestants.filter(func(c): return c.status == "active" and not c.hidden_out)
			var to := Vector2.from_angle(randf() * TAU) * randf_range(0.0, 7.0)
			if list.size() and randf() < 0.5 + 0.3 * heat():
				var c: Contestant = list.pick_random()
				to = Vector2(c.global_position.x, c.global_position.z)
			leap = {"t": 0.0, "warn": lerpf(1.6, 1.0, heat()), "to": to.limit_length(9.0), "way": way, "hit": {}}
			Sfx.play("whale", Vector3(way.x, 0, way.y) * -R, 0.8, 0.05, 1.9)
			if not seen.has("calf"):
				seen.calf = true
				rnd.announce.emit("THE CALF! LEAVE THE PINK SPOT", Mats.HOT)
	var before: float = leap.t
	leap.t += dt
	var s: float = leap.t - leap.warn
	mark.visible = leap.t < leap.warn + 0.8
	if mark.visible:
		var grow := clampf(leap.t / 0.25, 0.05, 1.0) * (1.0 + 0.07 * sin(leap.t * 14.0))
		mark.transform = Transform3D(basis() * Basis.from_scale(Vector3(grow, 1.0, grow)), basis() * Vector3(leap.to.x, 0.04, leap.to.y) + Vector3(0, bump, 0))
	calf.visible = s > 0.0 and s < 1.75
	if not calf.visible:
		return
	var at := calf_at(s)
	var ahead := calf_at(s + 0.05) - at
	calf.transform = Transform3D(Basis.looking_at(ahead.normalized(), Vector3.UP), at)
	if before - leap.warn <= 0.0:
		Fx.splash(Vector3(at.x, sea_y + 0.5, at.z), Color("c8f4ff"))
		Sfx.play("wave", at, 0.7, 0.05, 1.5)
	if before - leap.warn < 0.8 and s >= 0.8:
		# it lands
		Sfx.play("stamp", at, 0.9, 0.05, 1.3)
		Fx.splash(at, Color("c8f4ff"))
		tilt_v += Vector2(leap.to.x, leap.to.y) * 0.035
		bump_v -= 1.6
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or leap.hit.has(c):
			continue
		var d: Vector3 = c.global_position - at
		if Vector2(d.x, d.z).length() < CALF_R and absf(d.y) < 1.9:
			leap.hit[c] = true
			var out: Vector2 = Vector2(d.x, d.z).normalized() * 4.0 + leap.way * 5.0
			c.knock(Vector3(out.x, 7.5, out.y), true)
			if c == rnd.watch:
				rnd.jolt("hit", 1.0)

## The way of the calf, s seconds after it left the water: up and down onto the spot, then one more hop into the sea.
func calf_at(s: float) -> Vector3:
	var far: float = R + 6.0 + leap.to.dot(leap.way)
	var on := Vector3(leap.to.x, 1.25 + bump, leap.to.y)
	var way := Vector3(leap.way.x, 0, leap.way.y)
	if s < 0.8:
		var u := s / 0.8
		return on - way * far * (1.0 - u) + Vector3(0, lerpf(sea_y - 1.0, 0.0, u) + 34.0 * u * (1.0 - u), 0)
	var u := (s - 0.8) / 0.95
	return on + way * (2.0 * R + 12.0 - far) * u + Vector3(0, lerpf(0.0, sea_y - 1.5, u) + 24.0 * u * (1.0 - u), 0)

func _hic(rnd) -> void:
	hics -= 1
	act_t = 1.15
	bump_v = 7.5
	Sfx.play("bounce", Vector3.ZERO, 1.0, 0.05, 0.7)
	for c in rnd.contestants:
		if not c.hidden_out and c.grounded and c.global_position.y > -2.0:
			var d := Vector2(c.global_position.x, c.global_position.z).normalized()
			c.linear_velocity += Vector3(d.x * 2.2, 11.5 + 2.0 * heat(), d.y * 2.2)
			c.launched = true
			c.model.kick(4.0)
			if c == rnd.watch:
				rnd.jolt("bounce", 1.0)

func _wash(dt: float, rnd) -> void:
	var was := front
	front -= dt * lerpf(9.5, 12.5, heat())
	if front < -R - 1.0:
		front = 99.0
		return
	var inv := basis().inverse()
	for c in rnd.contestants:
		if c.hidden_out or c.status != "active" or washed.has(c):
			continue
		var l: Vector3 = inv * c.global_position
		if l.z <= was + 0.45 and l.z > front - 0.45:
			if l.y - 0.85 < 0.62 and l.y > -0.5:
				washed[c] = true
				c.knock(Vector3(randf_range(-1.5, 1.5), 5.0, -9.5), true)
				if c == rnd.watch:
					rnd.jolt("hit", 0.8)

func _show(t: float, dt: float, rnd) -> void:
	jet_t += dt
	jet.visible = jet_t < 0.9
	if jet.visible:
		var s := sin(clampf(jet_t / 0.9, 0.0, 1.0) * PI)
		jet.scale = Vector3(0.7 + 0.5 * s, maxf(0.05, s), 0.7 + 0.5 * s)
		jet.position = Vector3(0, 4.5 * s, 0)
	bubbles -= dt
	if act == "spout" and phase_ == "warn" and bubbles <= 0.0:
		bubbles = 0.09
		Fx.puff(basis() * Vector3(randf_range(-1.2, 1.2), 0.3, randf_range(-1.2, 1.2)), 2)
	ripple.visible = front < 90.0
	if ripple.visible:
		var wide := sqrt(maxf(0.5, R * R - front * front)) / R
		ripple.transform = Transform3D(basis() * Basis.from_scale(Vector3(maxf(0.15, wide), 1, 1)), basis() * Vector3(0, 0.0, front))
	var raise := 0.0
	if act == "tail":
		raise = 0.75 if phase_ == "warn" else -0.12
	flukes.rotation.x = lerp_angle(flukes.rotation.x, -raise + 0.08 * sin(t * 1.6), minf(1.0, dt * (5.0 if raise > 0.0 else 16.0)))
	# the brows drop when something is coming
	var cross := 0.5 if act != "" else 0.18
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		lids[i].rotation.z = lerpf(lids[i].rotation.z, s * cross, minf(1.0, dt * 8.0))
		lids[i].position.y = lerpf(lids[i].position.y, 3.45 if act != "" else 3.75, minf(1.0, dt * 8.0))

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	var me := Vector2(p.x, p.z)
	if think:
		b.memo.lag = b.memo.get("lag", Vector2.ZERO).lerp(tilt, 0.14 + 0.3 * b.p.skill)
		b.retarget_t -= 0.1
		if not (b.target is Vector2) or b.retarget_t <= 0.0:
			b.target = Vector2.from_angle(randf() * TAU) * randf_range(3.6, 6.4)
			b.retarget_t = randf_range(1.4, 3.6)
		if b.memo.get("act", "") != act + phase_:
			b.memo.act = act + phase_
			b.memo.late = randf_range(0.1, 0.75 - 0.45 * b.p.skill)
			b.memo.asleep = randf() < b.p.mistake * 1.4 + 0.22 * fury()
			b.memo.beat = b.gauss() * (1.0 - b.p.skill) * 0.2
	if not (b.target is Vector2):
		return Vector2.ZERO
	b.memo.late = b.memo.get("late", 0.3) - dt
	var goal: Vector2 = (b.target - b.memo.get("lag", Vector2.ZERO) * (9.0 + 13.0 * b.p.skill)).limit_length(9.0)
	if act == "spout" and phase_ == "warn" and b.memo.late <= 0.0 and not b.memo.asleep and me.length() < 5.0:
		goal = (me.normalized() if me.length() > 0.3 else Vector2(1, 0)) * 6.4
	if front < 90.0 and c.grounded and not b.memo.asleep:
		var eta: float = (front - p.z) / 11.0
		if eta > 0.0 and eta < 0.24 + b.memo.beat:
			b.jump()
	if layout == 1 and leap.t < leap.warn + 1.0 and b.memo.get("leap", -1.0) != leap.warn + leap.way.x:
		if not b.memo.has("wake"):
			b.memo.wake = randf_range(0.15, 1.15 - 0.7 * b.p.skill) if randf() > 0.12 + b.p.mistake + 0.15 * fury() else 9.0
		if leap.t > b.memo.wake:
			var off := me - Vector2(leap.to)
			var side := Vector2(leap.way).orthogonal()
			if absf(off.dot(side)) < CALF_R + 1.0 and off.dot(leap.way) > -CALF_R - 1.4:
				# off its line, on the side that is nearer to the middle
				var to_side := signf(off.dot(side)) if absf(off.dot(side)) > 0.8 else (-signf(me.dot(side)) if me.dot(side) != 0.0 else 1.0)
				goal = (me + side * to_side * 4.0).limit_length(9.5)
	elif layout == 1:
		b.memo.erase("wake")
	var push: Vector3 = deck.conveyor
	if layout == 2 and act == "dive":
		var up := _climb(b, me, p)
		if up.has("m"):
			return up.m
		if up.has("goal"):
			goal = up.goal
		if up.has("on"):
			push = Vector3.ZERO
	var far := goal - me
	var m: Vector2 = far.normalized() * minf(1.0, far.length() * 0.45) * (0.5 + 0.5 * minf(1.0, tilt.length() * 5.0)) if far.length() > 0.7 else Vector2.ZERO
	m = (m - Vector2(push.x, push.z) / 8.2 * (0.35 + 0.65 * b.p.skill)).limit_length(1.0)
	if think and c.grounded and not act in ["roll", "dive"] and randf() < 0.035 * b.p.aggression:
		for o in b.round_ref.contestants:
			if o != c and not c.is_mate(o) and not o.hidden_out and o.status == "active" and o.global_position.distance_to(p) < 2.6 and me.length() < 7.0:
				c.input.dive = true
				return Vector2(o.global_position.x - p.x, o.global_position.z - p.z).normalized()
	return m

## The whale dives: onto a rock that is not too full, or up to the head and against the stream.
func _climb(b, me: Vector2, p: Vector3) -> Dictionary:
	var c: Contestant = b.c
	if phase_ == "go" and act_t < 1.0 or b.memo.late > 0.0:
		return {}
	for o in rocks:
		if c.grounded and c.ground_collider == o.body:
			return {"on": true, "goal": o.at}
	if b.memo.get("dive", -1) != dives:
		b.memo.dive = dives
		b.memo.erase("rock")
		var best := INF
		for o in rocks:
			if o.want < 0.5:
				continue
			var there := 0
			for q in b.round_ref.contestants:
				if q != c and q.status == "active" and not q.hidden_out and Vector2(q.global_position.x, q.global_position.z).distance_to(o.at) < 2.2:
					there += 1
			var cost: float = me.distance_to(o.at) + there * 2.5 * b.p.skill + randf() * 3.0
			if cost < best:
				best = cost
				b.memo.rock = o
		if b.memo.asleep:
			b.memo.erase("rock")
	if not b.memo.has("rock"):
		return {"goal": Vector2(clampf(me.x, -5.0, 5.0), -9.0)}
	var to: Vector2 = b.memo.rock.at - me
	if c.grounded and to.length() < 3.3 and b.memo.rock.up > 0.6:
		b.jump()
	return {"m": to.normalized() * (1.0 if to.length() > 1.0 else to.length())}
