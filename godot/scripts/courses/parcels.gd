extends Course
## Delivery round: a post machine throws out parcels. Each has a colour and a shape, and belongs to the house with
## the same ones. The houses hop to new places now and then. A hit makes a racer drop the parcel.
## Layout 1: the parcels ride in on two belts that run opposite ways, and out again at the end.
## Layout 2: the houses roll round a round green on wagons.

const SLOTS := [[-15.0, -11.5], [15.0, -11.5], [-15.0, 11.5], [15.0, 11.5]]
const COLORS := ["ff4d5e", "3f8cff", "ffc928", "35c98a"]
const KINDS := ["ball", "box", "cone", "ring"]          # the signs, made in tools/blender/world_giants.py
const NAMES := ["RED BALL", "BLUE BOX", "YELLOW CONE", "GREEN RING"]
const COUNT := 15
const GRAV := 24.0
const SWAP := 19.0
## Belt Street: where the belts lie, how wide they are, how fast and which way they run.
const BELT_Z := 4.4
const BELT_W := 3.4
const BELT_V := 3.3
const BELT_X := 18.2
## House Parade: size of the green, how far out the houses roll, how fast (rad/s), and how long one way.
const GREEN := 20.0
const ROAD := 15.6
const PACE := 0.105
const MARCH := 17.0
const LIFT := 0.5
const HEDGES := [[-6.5, -8.0, 4.0], [6.5, 8.0, 4.0], [6.5, -8.0, 4.0], [-6.5, 8.0, 4.0]]

var parcels: Array = []           # { "kind", "gold", "state", "p", "v", "by", "node", "t", "no" (racer who may not take it yet) }
var houses: Array = []            # { "slot", "from", "hop", "node", "ring" }
var holding := {}
var swap_t := SWAP
var spit_t := 0.0
var time := 0.0
var machine: Node3D
var puff := 0.0
var arrow: MeshInstance3D
var meshes: Array = []
var hedges: Array = HEDGES
var parade := 0.0                 # how far the houses have come
var pace := 0.0
var way_ := 1                     # which way round
var hatches: Array = []           # Belt Street: the two machines { "x", "z", "node", "t" }

func _init() -> void:
	mode = "points"
	points_goal = 4
	points_name = "PARCELS"
	kill_y = -6.0
	sea_y = -9.0
	duration = 110.0
	custom_ai = true
	flyover = [Vector3(0, 25, 35), Vector3(29, 13, 4), Vector3(0, 10, -27), Vector3(-26, 10, 0), Vector3(0, 11, 25)]
	finish_area = {"x": [-8.0, 8.0], "z": [6.0, 10.0]}

func arrange() -> void:
	if layout == 1:
		hedges = [[0.0, -9.6, 4.0], [0.0, 9.6, 4.0]]
		finish_area = {"x": [-6.0, 6.0], "z": [-1.5, 1.5]}
	elif layout == 2:
		hedges = []

func build(k: Kit, _round) -> void:
	match layout:
		0:
			_village(k)
		1:
			_street(k)
		2:
			_green(k)
	for d in hedges:
		_hedge(k, d)
	for i in 4:
		_house(k, i)
	# parcels with their house's sign on top, and last the golden one that every house takes
	for what in KINDS + ["gold"]:
		meshes.append(World.pick("giants", "parcel_" + what))
	for i in COUNT:
		var n := k._mesh(meshes[0], Mats.paint())
		k.soft(n)
		k.worn(n)
		n.visible = false
		parcels.append({"kind": 0, "gold": false, "state": "gone", "p": Vector3.ZERO, "v": Vector3.ZERO, "by": null, "node": n, "t": 0.0, "no": null})
	arrow = k._mesh(Mats.toy_mesh([[Mats.tube(0.0, 0.62, 0.9, 4), Transform3D(Basis(), Vector3(0, 0.0, 0)), Mats.YELLOW], [Mats.tube(0.26, 0.26, 0.7, 10), Transform3D(Basis(), Vector3(0, 0.7, 0)), Mats.YELLOW]]), Mats.paint())
	arrow.visible = false

## Two belts across the green, one running left and one right, each from its own post machine to a sack at the other end.
func _street(k: Kit) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(40, 1, 32), Color("d9f7c8"), Color("bfeda6"), Mats.MINT)
	for s in [-1.0, 1.0]:
		k.pillar(Vector3(s * 12, 0, 0), 2.2, -1, -20, Mats.MINT)
		k.bleachers(Vector3(0, -2, s * 23), 0.0 if s < 0.0 else PI, 26)
		k.conveyor(Vector3(0, 0.02, s * BELT_Z), Vector3(BELT_X * 2.0 + 3.4, 0.24, BELT_W), Vector2(s, 0), BELT_V, Mats.BLUE if s < 0.0 else Mats.ORANGE)
		# the machine at the upper end
		var g := Node3D.new()
		g.position = Vector3(-s * (BELT_X + 0.1), 0, s * BELT_Z)
		k.root.add_child(g)
		var post := World.prop("common", "post_machine")
		post.scale = Vector3(0.92, 0.86, 0.92)
		g.add_child(post)
		k.solid(_machine_parts(), Transform3D(Basis.from_scale(Vector3(0.92, 0.86, 0.92)), g.position), true)
		hatches.append({"x": -s * (BELT_X + 0.1), "z": s * BELT_Z, "way": s, "node": post, "t": 0.4 + absf(s - 1.0) * 0.3, "puff": 0.0})
	k.sweeper(Vector3(0, 0, 0), 6.4, 0.72, Callable(), 1.25, 0.0, 2, 0.34, Mats.RED, 8.5, true, false, false)
	for x in [-9.0, 9.0]:
		k.bounce_pad(Vector3(x, 0.05, 0), Vector2(2.8, 2.8), 14.0, Vector2.ZERO, Mats.MINT if x < 0.0 else Mats.YELLOW)

## A round green with a road for the houses, and the big post machine in the middle.
func _green(k: Kit) -> void:
	k.cyl_plat(Vector3(0, -0.5, 0), GREEN, 1.0, Color("d9f7c8"), Color("bfeda6"), Mats.MINT, 64)
	k.pillar(Vector3.ZERO, 5.0, -1, -20, Mats.MINT)
	k._mesh(_ring(ROAD - 2.35, ROAD + 2.35, 80), Mats.mat(Color("fff0cf"), 0.7), Transform3D(Basis(), Vector3(0, 0.012, 0))).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.floor_ring(Vector3(0, 0.02, 0), ROAD - 2.35, 0.3, Color("ffc877"))
	k.floor_ring(Vector3(0, 0.02, 0), ROAD + 2.35, 0.3, Color("ffc877"))
	for i in 3:
		var a := TAU * i / 3.0
		k.bleachers(Vector3(sin(a + PI) * 27, -2, cos(a + PI) * 27), a, 24)
	_machine(k)
	for i in 4:
		var a := TAU * (i + 0.5) / 4.0
		if i % 2 == 0:
			k.sweeper(Vector3(cos(a) * 8.2, 0, sin(a) * 8.2), 3.4, 0.55, Callable(), 1.5, 0.0, 2, 0.34, Mats.RED, 8.5, true, false, false)
		else:
			k.bounce_pad(Vector3(cos(a) * 8.6, 0.05, sin(a) * 8.6), Vector2(3.0, 3.0), 14.0)

static func _ring(r0: float, r1: float, n: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	for i in n + 1:
		var d := Vector3(cos(TAU * i / n), 0, sin(TAU * i / n))
		st.add_vertex(d * r0)
		st.add_vertex(d * r1)
	for i in n:
		for v in [0, 1, 2, 1, 3, 2]:
			st.add_index(i * 2 + v)
	return st.commit()

func _hedge(k: Kit, d: Array) -> void:
	var parts := []
	for i in 5:
		parts.append([Mats.ball(0.72, 12), Transform3D(Basis(), Vector3(d[0] + (i - 2) * 0.86, 0.5, d[1])), Color("35b873") if i % 2 else Color("4ccf88")])
	var green := World.prop("common", "hedge")
	green.position = Vector3(d[0], 0, d[1])
	green.rotation.y = PI if d[2] * d[0] > 0.0 else 0.0
	k.root.add_child(green)
	k.solid(parts)

func _village(k: Kit) -> void:
	k.plat(Vector3(0, -0.5, 0), Vector3(40, 1, 32), Color("d9f7c8"), Color("bfeda6"), Mats.MINT)
	for s in [-1, 1]:
		k.pillar(Vector3(s * 12, 0, 0), 2.2, -1, -20, Mats.MINT)
		k.bleachers(Vector3(s * 26, -2, 0), -PI / 2 * s, 22)
	# paths from the machine to the houses
	var paint := []
	for s in SLOTS:
		var to := Vector2(s[0], s[1])
		for i in 7:
			var q := to * (0.26 + i * 0.09)
			paint.append([Mats.rbox(Vector3(1.6, 0.03, 1.0), 0.01), Transform3D(Basis(Vector3.UP, -to.angle()), Vector3(q.x, 0.015, q.y)), Color("fff4dc")])
	k._mesh(Mats.toy_mesh(paint), Mats.paint()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_machine(k)
	for x in [-9.5, 9.5]:
		k.sweeper(Vector3(x, 0, 0), 4.6, 0.55, Callable(), 1.5 * signf(x), 0.0, 2, 0.34, Mats.RED, 8.5, true, false, false)
	for z in [-12.4, 12.4]:
		k.bounce_pad(Vector3(0, 0.05, z), Vector2(3.6, 3.0), 13.0)

static func _shape(kind: int, s: float, p: Vector3, turn := Basis()) -> Array:
	var c := Color(COLORS[kind])
	match kind:
		0:
			return [[Mats.ball(s, 16), Transform3D(turn, p), c]]
		1:
			return [[Mats.rbox(Vector3.ONE * s * 1.7, s * 0.25), Transform3D(turn, p), c]]
		2:
			return [[Mats.tube(s * 1.1, 0.04, s * 2.0, 18), Transform3D(turn, p), c]]
	var out := []
	for i in 12:
		var a := TAU * i / 12.0
		out.append([Mats.ball(s * 0.36, 8), Transform3D(Basis(), p + turn * Vector3(cos(a) * s * 0.85, sin(a) * s * 0.85, 0)), c])
	return out

func _machine(k: Kit) -> void:
	k.cyl_plat(Vector3(0, 0.3, 0), 3.4, 0.6, Color("fff0c4"), Color("ffe08a"), Mats.ORANGE, 36)
	machine = Node3D.new()
	k.root.add_child(machine)
	machine.add_child(World.prop("common", "post_machine"))
	k.solid(_machine_parts())

static func _machine_parts() -> Array:
	var parts := [[Mats.tube(1.7, 1.5, 3.0, 28), Transform3D(Basis(), Vector3(0, 2.0, 0)), Mats.RED], [Mats.tube(1.86, 1.86, 0.4, 28), Transform3D(Basis(), Vector3(0, 0.8, 0)), Color.WHITE], [Mats.ball(1.62, 26), Transform3D(Basis.from_scale(Vector3(1, 0.6, 1)), Vector3(0, 3.5, 0)), Mats.RED],
		[Mats.tube(0.7, 1.05, 0.9, 22), Transform3D(Basis(), Vector3(0, 4.7, 0)), Mats.YELLOW], [Mats.tube(0.85, 0.85, 0.05, 20), Transform3D(Basis(), Vector3(0, 5.14, 0)), Color("35255e")]]
	for i in 4:
		var a := TAU * i / 4.0
		var d := Vector3(sin(a), 0, cos(a))
		parts.append([Mats.rbox(Vector3(1.5, 0.26, 0.2), 0.08), Transform3D(Basis(Vector3.UP, a), d * 1.62 + Vector3(0, 2.6, 0)), Color("35255e")])
		for s in [-1.0, 1.0]:
			parts.append([Mats.ball(0.2, 10), Transform3D(Basis(), d * 1.48 + Basis(Vector3.UP, a) * Vector3(s * 0.42, 0, 0) + Vector3(0, 3.3, 0)), Color("2a1f4d")])
	return parts

func _house(k: Kit, i: int) -> void:
	var c := Color(COLORS[i])
	var g := Node3D.new()
	if layout != 2:
		k.root.add_child(g)
	var home := World.prop("giants", "post_house", c)
	home.position.y = LIFT if layout == 2 else 0.0
	g.add_child(home)
	var top := World.prop("giants", "sign_" + KINDS[i])
	top.position.y = 5.9 + home.position.y
	g.add_child(top)
	# walls with their corner posts, doorstep, logs, roof, chimney and the sign
	var parts := [[Mats.rbox(Vector3(4.0, 3.0, 3.46), 0.2), Transform3D(Basis(), Vector3(0, 1.5, 0)), c], [Mats.rbox(Vector3(1.8, 0.24, 0.72), 0.05), Transform3D(Basis(), Vector3(0, 0.12, 1.92)), c],
		[Mats.rbox(Vector3(4.2, 0.95, 1.2), 0.1), Transform3D(Basis(), Vector3(0, 0.45, -0.1)), c], [Mats.tube(3.52, 0.70, 2.1, 4), Transform3D(Basis(Vector3.UP, PI / 4), Vector3(0, 3.78, 0)), c],
		[Mats.rbox(Vector3(1.66, 1.9, 0.4), 0.1), Transform3D(Basis(), Vector3(0, 1.15, 1.70)), c], [Mats.rbox(Vector3(3.36, 0.5, 0.4), 0.1), Transform3D(Basis(), Vector3(0, 1.24, 1.74)), c],
		[Mats.rbox(Vector3(1.95, 0.42, 0.8), 0.1), Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 2.36, 1.92)), c], [Mats.tube(0.72, 0.72, 0.4, 20), Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, 1.62, -1.72)), c],
		[Mats.rbox(Vector3(0.62, 1.7, 0.62), 0.08), Transform3D(Basis(), Vector3(1.25, 3.85, -1.0)), c]] + _shape(i, 0.85, Vector3(0, 5.9, 0))
	var ring := Node3D.new()
	k.root.add_child(ring)
	var disc := k._mesh(Mats.tube(2.9, 2.9, 0.03, 36), Mats.mat(c.lightened(0.45), 0.6), Transform3D(Basis(), Vector3(0, 0.02, 0)), ring)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := TorusMesh.new()
	rim.inner_radius = 2.65
	rim.outer_radius = 2.95
	rim.rings = 36
	rim.ring_segments = 6
	k._mesh(rim, Mats.mat(c), Transform3D(Basis(), Vector3(0, 0.04, 0)), ring).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if layout == 2:
		# house and wagon roll as one
		g.add_child(World.prop("tricks", "wagon", c))
		var solid := k.fit(parts, Transform3D(Basis(), Vector3(0, LIFT, 0)))
		solid.append({"shape": k._box(Vector3(4.75, 0.55, 4.5)), "xf": Transform3D(Basis(), Vector3(0, 0.3, 0))})
		k.mover(g, solid, func(_t: float) -> Transform3D: return _rolling(i))
		houses.append({"slot": i, "from": i, "hop": 1.0, "node": g, "ring": ring})
		return
	# the houses trade places but have the same walls and roof, so the solid part can stay where it is
	var at := Vector3(SLOTS[i][0] * 1.13, 0, SLOTS[i][1] * 1.17)
	k.solid(parts, Transform3D(Basis(Vector3.UP, atan2(-at.x, -at.z * 1.6)), at))
	houses.append({"slot": i, "from": i, "hop": 1.0, "node": g, "ring": ring})

## Where parcels for this house are handed in.
func door(i: int) -> Vector2:
	if layout == 2:
		return Vector2.from_angle(parade + TAU * i / 4.0) * (ROAD - 4.3)
	var s: Array = SLOTS[houses[i].slot]
	return Vector2(s[0] * 0.9, s[1] * 0.78)

func _rolling(i: int) -> Transform3D:
	var a := parade + TAU * i / 4.0
	return Transform3D(Basis(Vector3.UP, -a - PI / 2.0), Vector3(cos(a), 0, sin(a)) * ROAD)

func spawns(n: int) -> Array:
	var out := []
	for i in n:
		var a := TAU * i / n
		var r := 5.4 if i % 2 else 8.0
		var p := Vector3(cos(a) * r * 1.1, 1.2, sin(a) * r * 0.82)
		if absf(absf(p.x) - 9.5) < 5.0 and absf(p.z) < 1.2:
			p.z = 2.4
		if layout == 1:
			# between the belts and on both sides of them
			p = Vector3((i % 8 - 3.5) * 3.6 + (0.6 if (i / 8) % 2 else -0.6), 1.2, [-7.6, 7.6, 1.4, -1.4][(i / 8) % 4])
			if absf(p.z) < 2.0 and (absf(absf(p.x) - 9.0) < 1.9 or absf(p.x) < 1.6):
				p.x += 2.3
		elif layout == 2:
			p = Vector3(cos(a) * (5.2 if i % 2 else 11.0), 1.2, sin(a) * (5.2 if i % 2 else 11.0))
		out.append({"pos": p, "yaw": atan2(-cos(a), -sin(a))})
	out.shuffle()
	return out

func update(t: float, dt: float, rnd) -> void:
	time = t
	var live: bool = rnd.phase == "play"
	puff = move_toward(puff, 0.0, dt * 4.0)
	if machine:
		machine.scale = Vector3(1.0 + puff * 0.12, 1.0 - puff * 0.14, 1.0 + puff * 0.12)
	if live:
		spit_t -= dt
		if layout == 1:
			_feed(dt, rnd)
		elif spit_t <= 0.0:
			_spit(rnd)
		swap_t -= dt
		if swap_t <= 0.0:
			_swap(rnd)
	if layout == 2:
		_roll(dt, live)
	for h in houses if layout != 2 else []:
		h.hop = minf(1.0, h.hop + dt * 0.8)
		var a := Vector2(SLOTS[h.from][0] * 1.13, SLOTS[h.from][1] * 1.17)
		var b := Vector2(SLOTS[h.slot][0] * 1.13, SLOTS[h.slot][1] * 1.17)
		var q := a.lerp(b, smoothstep(0.0, 1.0, h.hop))
		h.node.position = Vector3(q.x, absf(sin(h.hop * PI)) * 7.5, q.y)
		var face := Vector2(-q.x, -q.y * 1.6)
		h.node.rotation.y = atan2(face.x, face.y) if q.length() > 2.0 else h.node.rotation.y
		h.ring.visible = h.hop >= 1.0
		var s: Array = SLOTS[h.slot]
		h.ring.position = Vector3(s[0] * 0.9, 0, s[1] * 0.78)
	for c in holding.keys():
		if c.hidden_out or c.status != "active" or c.state == "tumble" or c.fall_t > 0.0:
			_drop(c)
	for q in parcels:
		_move(q, dt, rnd)
	if live:
		for c in rnd.contestants:
			if holding.has(c) and houses[0].hop >= 1.0:
				_deliver(c, rnd)
	var w: Contestant = rnd.watch
	arrow.visible = w != null and holding.has(w) and live
	if live and w:
		var what := "GRAB A PARCEL"
		if holding.has(w):
			var q: Dictionary = holding[w]
			var i: int = q.kind
			if q.gold:
				what = "ANY HOUSE  +2"
				i = _nearest(Vector2(w.global_position.x, w.global_position.z))
			else:
				what = "TO: %s" % NAMES[i]
			var at := door(i)
			arrow.position = Vector3(at.x, 3.4 + 0.4 * sin(t * 5.0), at.y)
			arrow.rotation.y = t * 2.0
		if swap_t < 4.0:
			what = ("HOUSES MOVE IN  %d" if layout != 2 else "THEY TURN ROUND IN  %d") % ceili(swap_t)
		hud_text = "%s   ·   %s   ·   %s" % [what, rnd.tally(), rnd.through_text()]

func _nearest(p: Vector2) -> int:
	var best := 0
	for i in 4:
		if door(i).distance_to(p) < door(best).distance_to(p):
			best = i
	return best

## The parade: every now and then the whole of it stops and rolls back.
func _roll(dt: float, live: bool) -> void:
	pace = move_toward(pace, (PACE if way_ > 0 else -PACE) if live else 0.0, dt * 0.12)
	parade += pace * dt
	for i in houses.size():
		var at := door(i)
		houses[i].ring.position = Vector3(at.x, 0, at.y)

## Belt Street: a new parcel every second or so from each machine, as long as there are some left.
func _feed(dt: float, rnd) -> void:
	var out := parcels.filter(func(q): return q.state != "gone").size()
	var want := clampi(ceili(rnd.alive_count() * 0.6), 6, COUNT)
	for h in hatches:
		h.puff = move_toward(h.puff, 0.0, dt * 4.0)
		h.node.scale = Vector3(0.92 * (1.0 + h.puff * 0.12), 0.86 * (1.0 - h.puff * 0.14), 0.92 * (1.0 + h.puff * 0.12))
		h.t -= dt
		if h.t > 0.0 or out >= want:
			continue
		h.t = 1.15
		out += 1
		for q in parcels:
			if q.state == "gone":
				_pack(q)
				q.p = Vector3(h.x + h.way * 1.6, 2.6, h.z + randf_range(-0.7, 0.7))
				q.v = Vector3(h.way * 3.4, 4.5, 0)
				h.puff = 1.0
				Sfx.play("pop", q.p, 0.6, 0.12, 0.8)
				break

## Which way the belt under this place runs, 0 beside the belts.
static func belt_at(p: Vector3) -> float:
	return signf(p.z) if absf(absf(p.z) - BELT_Z) < BELT_W / 2.0 + 0.1 and absf(p.x) < BELT_X + 1.5 else 0.0

func _pack(q: Dictionary) -> void:
	q.kind = randi() % 4
	q.gold = time > 12.0 and randf() < 0.09
	q.node.mesh = meshes[4 if q.gold else q.kind]
	q.state = "fly"
	q.by = null
	q.no = null
	q.t = 0.0

func _spit(rnd) -> void:
	var out := 0
	for q in parcels:
		if q.state != "gone":
			out += 1
	# enough for about half of the racers, so there is always somebody to rob
	var want := clampi(ceili(rnd.alive_count() * 0.55), 4, COUNT)
	spit_t = 0.22 if out < want else 0.6
	if out >= want:
		return
	for q in parcels:
		if q.state != "gone":
			continue
		_pack(q)
		q.p = Vector3(0, 5.2, 0)
		var a := randf() * TAU
		var to := Vector2(cos(a) * randf_range(5.5, 14.0), sin(a) * randf_range(5.0, 11.0))
		var up := randf_range(9.0, 12.0)
		var air := (up + sqrt(up * up + 2.0 * GRAV * 4.7)) / GRAV
		q.v = Vector3(to.x / air, up, to.y / air)
		puff = 1.0
		Sfx.play("pop", Vector3(0, 5, 0), 0.6, 0.12, 0.8)
		return

func _swap(rnd) -> void:
	swap_t = SWAP if layout != 2 else MARCH
	if layout == 2:
		way_ = -way_
		Sfx.play("whistle", null, 0.7)
		rnd.announce.emit("ABOUT TURN!", Mats.YELLOW)
		return
	var order := [0, 1, 2, 3]
	while range(4).any(func(i): return order[i] == houses[i].slot):
		order.shuffle()
	for i in 4:
		houses[i].from = houses[i].slot
		houses[i].slot = order[i]
		houses[i].hop = 0.0
	Sfx.play("whistle", null, 0.7)
	rnd.announce.emit("HOUSES ON THE MOVE!", Mats.YELLOW)

func _drop(c: Contestant) -> void:
	var q: Dictionary = holding[c]
	holding.erase(c)
	c.speed_mul = 1.0
	q.state = "fly"
	q.by = null
	q.no = c
	q.t = 0.0
	q.p = c.global_position + Vector3(0, 1.4, 0)
	q.v = Vector3(randf_range(-3.5, 3.5), 7.5, randf_range(-3.5, 3.5))
	Sfx.play("pop", q.p, 0.6)

func _move(q: Dictionary, dt: float, rnd) -> void:
	q.t += dt
	q.node.visible = q.state != "gone"
	match q.state:
		"fly":
			q.v.y -= GRAV * dt
			q.p += q.v * dt
			q.node.rotation += Vector3(3.0, 2.0, 0.0) * dt
			var floor_y := 0.46 if layout == 1 or Vector2(q.p.x, q.p.z).length() > 3.4 else 1.06
			if layout == 1 and belt_at(q.p) != 0.0:
				floor_y = 0.6
			if q.p.y < floor_y and q.v.y < 0.0:
				if absf(q.p.x) > 19.6 or absf(q.p.z) > 15.6 if layout != 2 else Vector2(q.p.x, q.p.z).length() > GREEN - 0.3:
					if q.p.y < -8.0:
						q.state = "gone"
						Fx.splash(q.p)
				else:
					q.p.y = floor_y
					q.state = "ground"
					q.node.rotation = Vector3(0, randf() * TAU, 0)
					Sfx.play("land", q.p, 0.3)
					Fx.puff(q.p, 3)
		"ground":
			# it lies there and waves until somebody comes
			q.node.position = q.p + Vector3(0, 0.12 * absf(sin(q.t * 3.0)), 0)
			if layout == 1:
				var way := belt_at(q.p)
				q.p.x += way * BELT_V * dt
				if way != 0.0 and absf(q.p.x) > BELT_X + 0.6 and signf(q.p.x) == way:
					# over the end: gone with the post
					q.state = "fly"
					q.v = Vector3(way * 5.0, 5.0, 0)
					q.p.x = way * 19.7
					Sfx.play("swish", q.p, 0.4)
					return
			elif layout == 2:
				# a house rolls over it: pushed in front of the door
				for i in 4:
					var at := _rolling(i).affine_inverse() * (q.p as Vector3)
					if absf(at.x) < 2.7 and absf(at.z) < 2.6:
						q.p = _rolling(i) * Vector3(at.x, q.p.y, 2.9)
			if rnd.phase != "play":
				return
			for c in rnd.contestants:
				if c.hidden_out or c.status != "active" or c.state == "tumble" or holding.has(c) or (c == q.no and q.t < 1.0):
					continue
				if c.global_position.distance_to(q.p + Vector3(0, 0.4, 0)) < 1.3:
					q.state = "held"
					q.by = c
					holding[c] = q
					c.speed_mul = 0.9
					c.model.kick(2.0)
					Sfx.play("grab", c.global_position, 0.9 if c == rnd.watch else 0.3)
					break
			return
		"held":
			var c: Contestant = q.by
			q.p = c.global_position + Vector3(0, 1.62 if c.look.get("hat", "none") == "none" else 1.95, 0)
			q.node.rotation = Vector3(0, c.yaw, 0)
	q.node.position = q.p

func _deliver(c: Contestant, rnd) -> void:
	var q: Dictionary = holding[c]
	var p := Vector2(c.global_position.x, c.global_position.z)
	var i: int = _nearest(p) if q.gold else q.kind
	if door(i).distance_to(p) > (2.95 if layout != 2 else 3.1) or c.global_position.y > 3.5:
		return
	holding.erase(c)
	c.speed_mul = 1.0
	q.state = "gone"
	Fx.confetti(Vector3(door(i).x, 1.5, door(i).y), 14, 2.4)
	Sfx.play("doorbell", c.global_position, 1.0 if c == rnd.watch else 0.35)
	rnd.add_points(c, 2 if q.gold else 1)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var me := Vector2(c.global_position.x, c.global_position.z)
	b.memo.hold = b.memo.get("hold", 0.0) - dt
	var goal = null
	if holding.has(c):
		var q: Dictionary = holding[c]
		var i: int = _nearest(me) if q.gold else q.kind
		# some need a moment to find the right house
		if b.memo.get("got") != q:
			b.memo.got = q
			b.memo.think = randf_range(0.0, 1.0 - 0.8 * b.p.skill)
		b.memo.think -= dt
		if b.memo.think > 0.0:
			return b.idle_around(dt, {"x": [me.x - 2, me.x + 2], "z": [me.y - 2, me.y + 2]})
		goal = door(i)
		if layout == 2:
			# where the door will be by the time it gets there
			goal = goal.rotated(pace * minf(2.5, me.distance_to(goal) / 8.0) * b.p.skill)
		elif swap_t < 1.6 and me.distance_to(goal) > 10.0:
			goal = goal * 0.4
	else:
		b.memo.got = null
		var prey = b.memo.get("prey")
		if think and b.memo.hold <= 0.0:
			b.memo.hold = randf_range(0.5, 1.3)
			var best = null
			var cost := INF
			prey = null
			for q in parcels:
				if q.state == "ground" or (q.state == "fly" and q.v.y < 0.0):
					var k: float = me.distance_to(Vector2(q.p.x, q.p.z)) - (4.0 if q.gold else 0.0) + randf() * 3.0
					if k < cost:
						cost = k
						best = q
			b.memo.box = best
			if (best == null or cost > 7.0) and randf() < b.p.aggression + 0.15:
				for o in holding:
					var k: float = me.distance_to(Vector2(o.global_position.x, o.global_position.z))
					if k < 9.0 and k < cost:
						cost = k
						prey = o
			b.memo.prey = prey
		if prey != null and is_instance_valid(prey) and holding.has(prey):
			goal = Vector2(prey.global_position.x, prey.global_position.z) + Vector2(prey.linear_velocity.x, prey.linear_velocity.z) * 0.25
			if think and c.grounded and me.distance_to(goal) < 3.2 and randf() < 0.35 * b.p.dive:
				c.input.dive = true
				return (goal - me).normalized()
		elif b.memo.get("box") != null and b.memo.box.state in ["ground", "fly"]:
			goal = Vector2(b.memo.box.p.x, b.memo.box.p.z)
			if layout == 1:
				# belts carry it on: meet it further down
				goal.x += belt_at(b.memo.box.p) * BELT_V * minf(1.2, me.distance_to(goal) / 9.0) * b.p.skill
	if goal == null:
		return b.idle_around(dt, {"x": [-12.0, 12.0], "z": [-8.0, 8.0]})
	goal = goal.clamp(Vector2(-18.4, -14.4), Vector2(18.4, 14.4)) if layout != 2 else goal.limit_length(ROAD - 2.8)
	if layout == 1:
		goal.x = clampf(goal.x, -16.4, 16.4)
	var m: Vector2 = b.seek(goal.x, goal.y, b.p.speed)
	# around the machine and the hedges
	for d in hedges.map(func(h): return [h[0], h[1], 2.8]) + ([[0.0, 0.0, 3.0]] if layout != 1 else []):
		var off := me - Vector2(d[0], d[1])
		if off.length() < d[2] and m.dot(off) < 0.0:
			var side := off.orthogonal().normalized()
			m = (side * signf(side.dot(m) + 0.001) + off.normalized() * 0.3).normalized() * m.length()
			break
	if think:
		b.hop(m, t)
	return m
