extends Course
## Survival: a raft tips towards wherever the crowd stands, and the swell grows. Things roll about on it.
## Layouts: one big round raft with beach balls, two small ones that sink the deeper the fuller they are, and a long
## boat with barrels that roll from end to end.

const MAX_TILT := 0.42
const APART := 18.3               # between the middles of the two rafts
const LONG := 13.5                # half the boat, and half its width
const WIDE := 8.5
const LANE := 5.5                 # barrels keep to three lanes this far apart
const CABIN := 1.65
const DEEP := 0.85                # how far the fuller raft goes down, and the emptier one up

## One floating floor. Its tilt points downhill, length in radians.
class Hull:
	var at := Vector3.ZERO
	var r := 13.0
	var long := 0.0                # a boat: half its length
	var tilt := Vector2.ZERO
	var speed := Vector2.ZERO
	var crowd := Vector2.ZERO
	var count := 0
	var y := 0.0
	var ph := 0.0
	var deck := {"conveyor": Vector3.ZERO, "slip": 0.6}

	func basis() -> Basis:
		var a := tilt.length()
		return Basis() if a < 0.0005 else Basis(Vector3(tilt.y, 0, -tilt.x) / a, a)

	func place() -> Transform3D:
		return Transform3D(basis(), at + Vector3(0, y, 0))

	## Is this place (seen from the middle of the raft) over the deck?
	func holds(p: Vector2, more := 0.0) -> bool:
		return absf(p.x) < long + more and absf(p.y) < WIDE + more if long > 0.0 else p.length() < r + more

var hulls: Array[Hull] = []
var balls: Array = []             # { "p", "v", "state", "t", "y", "spin", "body", "hull", "r", "lane" }
var now := 0.0
var play := 0.0

var tilt: Vector2:
	get: return hulls[0].tilt

func basis() -> Basis:
	return hulls[0].basis()

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -7.0
	duration = 90.0
	custom_ai = true
	flyover = [Vector3(0, 24, 34), Vector3(26, 13, 0), Vector3(0, 9, -26), Vector3(-22, 8, 0), Vector3(0, 10, 22)]
	finish_area = {"x": [-6.0, 6.0], "z": [-6.0, 6.0]}

func arrange() -> void:
	for i in (2 if layout == 1 else 1):
		var h := Hull.new()
		if layout == 1:
			h.at = Vector3((i - 0.5) * APART, 0, 0)
			h.r = 8.45
			h.ph = i * 2.2
		elif layout == 2:
			h.long = LONG
		hulls.append(h)
	if layout == 1:
		finish_area = {"x": [-13.0, -5.0], "z": [-4.0, 4.0]}
		flyover = [Vector3(0, 26, 36), Vector3(30, 13, 4), Vector3(0, 9, -26), Vector3(-28, 8, 0), Vector3(0, 11, 24)]
	elif layout == 2:
		finish_area = {"x": [3.0, 11.0], "z": [-4.0, 4.0]}

func build(k: Kit, _round) -> void:
	if layout == 2:
		_boat(k)
	else:
		for i in hulls.size():
			_round_raft(k, hulls[i], i)
	k.toy("beach_ball", Vector3(0, -6.2, 0), Mats.BLUE).scale = Vector3.ONE * (5.0 if layout != 1 else 3.6)
	for i in [6, 6, 7][layout]:
		if layout == 2:
			_barrel(k, i)
		else:
			_ball(k, i)
	var side := 22.0 if layout != 2 else 19.0
	for s in [-1, 1]:
		k.bleachers(Vector3(0, -3, s * side), 0.0 if s < 0 else PI, 22)
	for i in 8:
		var a := TAU * i / 8.0
		k.balloon(Vector3(cos(a) * 21 * (1.25 if layout else 1.0), 7 + i % 2, sin(a) * 21), [Mats.EDGE, Mats.YELLOW, Mats.BLUE, Mats.MINT][i % 4])

## The mast stands on the raft. Its shape is made of simple pieces, sized like the model.
func _mast(size: float) -> Array:
	return [[Mats.tube(0.5 * size, 0.35 * size, 7.0 * size, 16), Transform3D(Basis(), Vector3(0, 3.5, 0) * size), Color.WHITE], [Mats.ball(0.55 * size), Transform3D(Basis(), Vector3(0, 7.2, 0) * size), Color.WHITE],
		[Mats.tube(1.1 * size, 0.8 * size, 0.7 * size, 24), Transform3D(Basis(), Vector3(0, 0.3, 0) * size), Color.WHITE]]

func _round_raft(k: Kit, h: Hull, i: int) -> void:
	var g := Node3D.new()
	var small := layout == 1
	k._mesh(Mats.tube(h.r - 0.1, h.r, 0.6, 56), Mats.mat(Color("ffdca6"), 0.6), Transform3D(Basis(), Vector3(0, -0.3, 0)), g)
	if small:
		k.toy(["raft_ring_small", "raft_ring_pink"][i], Vector3(0, -0.74, 0), Color.WHITE, g, World.pick("arenas", ["raft_ring_small", "raft_ring_pink"][i]))
	else:
		k.toy("raft_ring", Vector3(0, -0.78, 0), Color.WHITE, g)
	var size := 0.72 if small else 1.0
	k.toy("raft_mast", Vector3.ZERO, Color.WHITE, g).scale = Vector3.ONE * size
	# seams between the planks, and a ring that shows how far the middle is
	var parts := []
	var n := int((h.r - 1.0) / 2.3)
	for j in range(-n, n + 1):
		var x := j * 2.3
		parts.append([Mats.rbox(Vector3(0.12, 0.03, 2.0 * sqrt((h.r - 0.9) * (h.r - 0.9) - x * x)), 0.01), Transform3D(Basis(), Vector3(x, 0.005, 0)), Color("e0a660")])
	var marks := 28 if not small else 18
	for j in marks:
		var a := TAU * j / marks
		parts.append([Mats.rbox(Vector3(1.0, 0.04, 0.4), 0.02), Transform3D(Basis(Vector3.UP, -a - PI / 2), Vector3(cos(a), 0, sin(a)) * h.r * 0.54 + Vector3(0, 0.02, 0)), [[Mats.RED], [Mats.BLUE, Mats.EDGE]][layout][i] if j % 2 else Color.WHITE])
	k._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D.IDENTITY, g)
	var floor_s := CylinderShape3D.new()
	floor_s.radius = h.r
	floor_s.height = 1.0
	k.mover(g, [{"shape": floor_s, "xf": Transform3D(Basis(), Vector3(0, -0.5, 0))}] + k.fit(_mast(size)), func(_t: float) -> Transform3D: return h.place(), {}, h.deck)

func _boat(k: Kit) -> void:
	var h := hulls[0]
	var g := Node3D.new()
	k.toy("boat", Vector3.ZERO, Color.WHITE, g, World.pick("arenas", "boat"))
	k.toy("wheelhouse", Vector3.ZERO, Color.WHITE, g, World.pick("arenas", "wheelhouse"))
	var pts := PackedVector3Array()
	for j in 24:                      # the rounded corners of the deck
		var a := TAU * (j + 0.5) / 24.0
		for y in [0.0, -1.0]:
			pts.append(Vector3(signf(cos(a)) * (LONG - 3.0) + cos(a) * 3.0, y, signf(sin(a)) * (WIDE - 3.0) + sin(a) * 3.0))
	var deck := ConvexPolygonShape3D.new()
	deck.points = pts
	var cabin := BoxShape3D.new()
	cabin.size = Vector3(3.3, 2.36, 3.3)
	var flue := CylinderShape3D.new()
	flue.radius = 0.58
	flue.height = 2.0
	k.mover(g, [{"shape": deck}, {"shape": cabin, "xf": Transform3D(Basis(), Vector3(0, 1.18, 0))}, {"shape": flue, "xf": Transform3D(Basis(), Vector3(0, 3.1, 0))}], func(_t: float) -> Transform3D: return h.place(), {}, h.deck)

func _thing(i: int, h: Hull, r: float, start: float) -> Dictionary:
	return {"p": Vector2.ZERO, "v": Vector2.ZERO, "state": "wait", "t": start, "y": -30.0, "spin": Basis(), "hull": h, "r": r, "lane": 0.0, "i": i}

func _ball(k: Kit, i: int) -> void:
	var r := 1.5 if layout == 0 else 1.2
	var b := _thing(i, hulls[i % hulls.size()], r, -6.0 - 14.0 * i if layout == 0 else -5.0 - 9.0 * i)
	var g := Node3D.new()
	k.toy("beach_ball", Vector3.ZERO, [Mats.HOT, Mats.ORANGE, Mats.RED][i % 3], g).scale = Vector3.ONE * r
	var sh := SphereShape3D.new()
	sh.radius = r
	b.body = k.mover(g, [{"shape": sh}], func(_t: float) -> Transform3D: return Transform3D(b.spin, _ball_at(b, 0.0)), {"power": 10.0, "up": 0.5})
	b.body.set_meta("stays", true)          # rolls along with a racer: the camera has to look over it
	k.add_hazard(func(t: float) -> Transform3D: return Transform3D(Basis(), _ball_at(b, clampf(t - now, 0.0, 0.8))), [{"c": Vector3.ZERO, "h": Vector3(r, r, r)}], b.hull.at, b.hull.r)
	balls.append(b)

## Barrels lie across the boat and roll from end to end, low enough to jump over.
func _barrel(k: Kit, i: int) -> void:
	var r := 0.66
	var b := _thing(i, hulls[0], r, -3.5 - 6.5 * i)
	b.lane = [1.0, -1.0, 0.0][i % 3] * LANE
	var g := Node3D.new()
	k.toy("barrel", Vector3.ZERO, [Mats.MINT, Mats.ORANGE, Mats.EDGE, Mats.BLUE][i % 4], g, World.pick("arenas", "barrel")).scale = Vector3(r / 0.8, r / 0.8, 1.0)
	var sh := CylinderShape3D.new()
	sh.radius = r
	sh.height = 4.3
	b.body = k.mover(g, [{"shape": sh, "xf": Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)}], func(_t: float) -> Transform3D: return Transform3D(b.hull.basis() * b.spin, _ball_at(b, 0.0)), {"power": 7.0, "up": 0.5})
	b.body.set_meta("stays", true)
	k.add_hazard(func(t: float) -> Transform3D: return Transform3D(b.hull.basis(), _ball_at(b, clampf(t - now, 0.0, 0.8))), [{"c": Vector3.ZERO, "h": Vector3(r, r, 2.15)}], Vector3.ZERO, LONG + 2.0, true)
	balls.append(b)

func _ball_at(b: Dictionary, ahead: float) -> Vector3:
	var p: Vector2 = b.p + b.v * ahead
	return b.hull.place() * Vector3(p.x, b.r + b.y, p.y)

func spawns(n: int) -> Array:
	if layout == 0:
		return Course.ring_spawns(n, 1.2, 10.0)
	var out := []
	if layout == 1:
		for i in n:
			var a := TAU * (i / 2) / ceilf(n / 2.0) + 0.2
			var r := 5.8 if (i / 2) % 2 else 3.4
			out.append({"pos": Vector3((i % 2 - 0.5) * APART + cos(a) * r, 1.2, sin(a) * r), "yaw": atan2(-cos(a), -sin(a))})
	else:
		for i in n:
			var side := -1.0 if i % 2 else 1.0
			var cols := ceili(n / 8.0)
			out.append({"pos": Vector3(side * (3.6 + (i / 8) * 7.2 / cols), 1.2, ((i / 2) % 4 - 1.5) * 3.7), "yaw": -PI / 2 * side})
	out.shuffle()
	return out

func update(t: float, dt: float, rnd) -> void:
	now = t
	var live: bool = rnd.phase == "play"
	if live:
		play += dt
	var n := 0
	for h in hulls:
		var sum := Vector2.ZERO
		h.count = 0
		for c in rnd.contestants:
			if not c.hidden_out and c.grounded and c.global_position.y > -5.0:
				var off := Vector2(c.global_position.x - h.at.x, c.global_position.z - h.at.z)
				if h.holds(off, 0.6):
					sum += off
					h.count += 1
		n += h.count
		h.crowd = h.crowd.lerp(sum / (h.r * maxf(h.count, 1.0)) * h.count / (h.count + 5.0), minf(1.0, dt * 3.0))
	# fewer racers have more room, so their waves grow faster
	# whoever is still on board late in the round stands on wet planks: a tilt pulls harder and harder
	var wet := 1.0 + 0.8 * clampf((play - 38.0) / 40.0, 0.0, 1.0)
	var ease_in := clampf(2.1 - n / 22.0, 1.0, 1.8)
	for h in hulls:
		# the swell goes round slowly and gets stronger
		var power := minf(0.42, 0.05 + (0.0072 if layout != 2 else 0.0056) * play * ease_in) if live else 0.03
		var swell := Vector2.from_angle(play * 0.42 + sin(play * 0.31) * 2.0 + h.ph) * power * (0.72 + 0.28 * sin(play * 1.7 + h.ph))
		var lean := h.crowd * 0.5
		if layout == 2:                 # a boat rolls along its length, end up, end down
			swell = Vector2(sin(play * 0.86 + sin(play * 0.23) * 1.6) * 1.15, 0.38 * sin(play * 0.52 + 1.0)) * power
			lean = Vector2(lean.x * 0.7, lean.y * 0.45)
		elif layout == 1:
			var share := float(h.count) / maxf(n, 1.0)
			lean *= 0.6 + 0.9 * share          # the fuller one goes down and tips further
			h.y = lerpf(h.y, clampf((0.5 - share) * 3.4, -1.0, 1.0) * DEEP, minf(1.0, dt * 1.1))
		var want := (lean + swell).limit_length(MAX_TILT)
		h.speed += ((want - h.tilt) * 7.0 - h.speed * 3.2) * dt
		h.tilt = (h.tilt + h.speed * dt).limit_length(MAX_TILT)
		var down := h.tilt.normalized()
		var slide := maxf(0.0, h.tilt.length() - 0.06) * 14.5 * wet
		h.deck.conveyor = Vector3(down.x, 0, down.y) * slide
	for b in balls:
		_roll(b, dt, live)

func _roll(b: Dictionary, dt: float, live: bool) -> void:
	var h: Hull = b.hull
	b.t += dt if live else 0.0
	match b.state:
		"wait":
			b.y = -40.0
			if b.t > 0.0:
				b.state = "drop"
				b.t = 0.0
				b.v = Vector2.ZERO
				if layout == 2:
					# on the high side, so it rolls the whole way; barrels in one lane keep apart
					b.p = Vector2((-signf(h.tilt.x + 0.0001)) * randf_range(5.5, 8.5), b.lane)
				else:
					b.p = Vector2.from_angle(randf() * TAU) * randf_range(2.5, 5.0)
				b.y = 16.0
				Sfx.play("whistle", h.at + Vector3(b.p.x, 4, b.p.y), 0.35)
		"drop":
			b.y = maxf(0.0, 16.0 - 11.0 * b.t * b.t)
			if b.y <= 0.0:
				b.state = "roll"
				Sfx.play("bounce", _ball_at(b, 0.0), 0.8, 0.05, 0.8)
				Fx.dust(null, _ball_at(b, 0.0) - Vector3(0, b.r - 0.1, 0))
		"roll":
			if layout == 2:
				_roll_barrel(b, dt)
			else:
				b.v = (b.v + h.tilt * 17.0 * dt).limit_length(9.5)
				b.v -= b.v * 0.12 * dt
				var off: float = b.p.length()
				if off < b.r + 0.75 and b.v.dot(b.p) < 0.0:
					b.v = b.v.bounce(b.p / maxf(off, 0.01)) * 0.8        # off the mast
				b.p += b.v * dt
				b.spin = (Basis(Vector3(b.v.y, 0, -b.v.x).normalized(), b.v.length() * dt / b.r) * b.spin).orthonormalized() if b.v.length() > 0.05 else b.spin
			if not h.holds(b.p, 0.4):
				b.state = "off"
				b.t = 0.0
		"off":
			b.p += b.v * dt
			b.y = -13.0 * b.t * b.t
			if b.t > 1.3:
				var p := h.at + Vector3(b.p.x, 0, b.p.y)
				Fx.splash(Vector3(p.x, sea_y + 0.4, p.z))
				b.state = "wait"
				b.t = -randf_range(1.0, 3.0)

func _roll_barrel(b: Dictionary, dt: float) -> void:
	b.v.x = clampf(b.v.x + b.hull.tilt.x * 15.0 * dt, -8.0, 8.0)
	b.v.x -= b.v.x * 0.1 * dt
	if b.lane == 0.0 and absf(b.p.x) < CABIN + b.r and b.v.x * b.p.x < 0.0:
		b.v.x *= -0.7                       # off the wheelhouse
		Sfx.play("bump", _ball_at(b, 0.0), 0.5)
	for o in balls:                         # two in one lane knock against each other
		if o != b and o.lane == b.lane and o.state == "roll" and absf(o.p.x - b.p.x) < b.r * 2.0 and (o.p.x - b.p.x) * (b.v.x - o.v.x) > 0.0:
			var swap: float = b.v.x
			b.v.x = o.v.x * 0.9
			o.v.x = swap * 0.9
	b.p.x += b.v.x * dt
	b.spin = (Basis(Vector3.BACK, -b.v.x * dt / b.r) * b.spin).orthonormalized()

func bot_think(b, _dt: float, t: float, think: bool) -> Vector2:
	var p: Vector3 = b.c.global_position
	var h := hulls[0]
	if layout == 1 and p.x > 0.0:
		h = hulls[1]
	var me := Vector2(p.x - h.at.x, p.z - h.at.z)
	if think:
		b.memo.lag = b.memo.get("lag", Vector2.ZERO).lerp(h.tilt, 0.12 + 0.3 * b.p.skill)
		b.retarget_t -= 0.1
		if not (b.target is Vector2) or b.retarget_t <= 0.0:
			b.target = _place_to_be(b, h)
			b.retarget_t = randf_range(1.5, 4.0)
			if layout == 1:
				# too full here? Sharp eyes see it soon
				var share := float(h.count) / maxf(1.0, hulls[0].count + hulls[1].count)
				if share > 0.56 and randf() < (share - 0.5) * 3.0 * b.p.skill or randf() < 0.03:
					b.memo.over = _other(h)
	if not (b.target is Vector2):
		return Vector2.ZERO
	if b.memo.get("over") != null:
		if b.memo.over == h:
			b.memo.erase("over")
		else:
			return _cross(b, h, me, think)
	# lean uphill, but not all the way to the other edge
	var up: Vector2 = b.memo.get("lag", Vector2.ZERO) * (9.0 + 14.0 * b.p.skill)
	var goal: Vector2 = b.target - up * (h.r / 13.0 if layout != 2 else 1.0)
	if layout == 2:
		goal = Vector2(clampf(goal.x, -LONG + 3.0, LONG - 3.0), clampf(goal.y, -WIDE + 2.2, WIDE - 2.2))
	else:
		goal = goal.limit_length(h.r - 3.5 if layout == 0 else h.r - 2.4)
	var far := goal - me
	var m: Vector2 = far.normalized() * minf(1.0, far.length() * 0.45) * (0.45 + 0.5 * minf(1.0, h.tilt.length() * 5.0)) if far.length() > 0.7 else Vector2.ZERO
	var slide := Vector2(h.deck.conveyor.x, h.deck.conveyor.z) / 8.2
	m = (m - slide * (0.35 + 0.65 * b.p.skill)).limit_length(1.0)
	if think:
		b.memo.erase("dodge")
		var v := Vector2(b.c.linear_velocity.x, b.c.linear_velocity.z)
		var hz: Dictionary = b.hazard_check(p, v.normalized() if v.length() > 0.3 else Vector2.ZERO, v.length(), t)
		if hz.t >= 0.0 and randf() > b.p.mistake * 2.0:
			if layout == 2:
				if hz.t <= 0.3 and b.c.grounded:
					b.jump()
			else:
				var near: Dictionary = balls[0]
				for ball in balls:
					if ball.hull == h and (near.hull != h or ball.p.distance_to(me) < near.p.distance_to(me)):
						near = ball
				var side: Vector2 = near.v.orthogonal().normalized() if near.v.length() > 0.5 else (me - near.p).normalized()
				if side.dot(me - near.p) < 0.0:
					side = -side
				b.memo.dodge = (side - me / h.r * 0.4).normalized()
	if b.memo.has("dodge"):
		return b.memo.dodge
	if layout == 2 and me.length() < 3.4 and m.dot(me) < 0.0:          # round the wheelhouse
		var round_it := me.orthogonal().normalized()
		return round_it * signf(round_it.dot(m) + 0.001) * maxf(0.5, m.length())
	return m

func _other(h: Hull) -> Hull:
	return hulls[1] if h == hulls[0] else hulls[0]

func _place_to_be(b, h: Hull) -> Vector2:
	if layout == 2:
		# clever racers stand where two lanes meet
		var z: float = randf_range(-WIDE + 2.4, WIDE - 2.4) if randf() > b.p.skill else [-1.0, 1.0].pick_random() * LANE / 2.0 + randf_range(-0.3, 0.3)
		return Vector2(randf_range(-8.0, 8.0), z)
	return Vector2.from_angle(randf() * TAU) * randf_range(1.5, h.r * 0.615 - 3.0 * b.p.caution * h.r / 13.0)

## Over to the other raft: to the side where they meet, then a run and a jump.
func _cross(b, h: Hull, me: Vector2, think: bool) -> Vector2:
	var way := signf(-h.at.x)
	if me.x * way < h.r - 4.5 or absf(me.y) > 2.4:
		var to := Vector2(way * (h.r - 3.0), 0.0) - me
		if to.length() > 1.4:
			var post := me.length() < 1.6 and to.x * way > 0.0
			return to.normalized() if not post else (to.normalized() + Vector2(0, signf(me.y + 0.01))).normalized()
	if think and b.c.grounded and me.x * way > h.r - 1.5:
		b.jump()
	return Vector2(way, -me.y * 0.15).normalized()
