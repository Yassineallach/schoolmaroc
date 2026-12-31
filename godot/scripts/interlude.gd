class_name Interlude
extends Node3D
## The scenes between rounds, played with the racers' own models.
##   stand: everybody waits on the terraces, each on a plate. It turns red under whoever is out and throws them off.
##   crown: the lift takes the winner up between jets of fire, and a drone brings the trophy.
##   podium: after the last show of a weekly cup the best three hop onto the podium and get their cups.
## main.gd calls begin_...(), then tick() every frame, and end() before anything else happens to the racers.

const ROW := 8                 # racers per row of the stand
const GAP := 1.62
const CREW_GAP := 0.65         # extra room between two crews, in places
const STEP_Y := 1.0
const STEP_CREW := 1.6         # crews have a board over their heads, so their rows are steeper
const STEP_Z := 1.75
const ARC := 15.0              # radius of the front row
const VERDICT := 3.0           # the first plate goes off
const SEA := -1.3

const FLAME := """
shader_type spatial;
render_mode unshaded, shadows_disabled, cull_disabled, depth_draw_never;
varying float up;
void vertex() {
	up = VERTEX.y;
	float beat = NODE_POSITION_WORLD.x * 3.0 + NODE_POSITION_WORLD.z;
	VERTEX.x += sin(up * 9.0 - TIME * 21.0 + beat) * 0.09 * up;
	VERTEX.z += sin(up * 7.0 - TIME * 17.0 + beat * 2.0) * 0.09 * up;
}
void fragment() {
	float core = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float lick = up + 0.10 * sin(TIME * 25.0 + up * 14.0) + (1.0 - core) * 0.45;
	ALBEDO = mix(mix(vec3(1.0, 0.97, 0.72), vec3(1.0, 0.72, 0.12), smoothstep(0.15, 0.5, lick)), vec3(1.0, 0.27, 0.05), smoothstep(0.5, 1.0, lick));
	ALPHA = clamp(1.25 - lick, 0.0, 1.0) * 0.95;
}
"""

static var _flame_mat: ShaderMaterial

## Shapes are made once, while a round is loading, so that no scene starts with a stutter.
static var _made := {}

static func prepare(racers: int, crown: bool, crew := 1) -> void:
	var shape := shape_for(racers, crew)
	_stand_mesh(shape.x, shape.y, STEP_Y if crew == 1 else STEP_CREW)
	World.pick("show", "lift" if crown else "plate")

var kind := ""
var t := 0.0
var cam: FollowCam
var player: Contestant
var cast: Array = []           # {"c", "m", "home", "out", "at", "chute", "no", "clip", "swing"}
var me: Dictionary = {}
var kit: Kit
var done_at := 0.0             # when the last one is off the stand
var plates: MultiMesh          # one under every racer
var told := false              # the verdict is over: the title may come
var left := 0                  # racers who are still on the stand
var said := {}
var target := Transform3D()
var view := 48.0
# winner
var lift: Node3D
var columns: Array = []
var pad: Node3D
var ring_r := 1.12
var my_spot := Vector2.ZERO
var pad_y := 0.0
var pad_v := 0.0
var trophy: Node3D
var drone: Node3D
var rotors: Array = []
var caught := false
var aside := 0.0
var fire := 0.0                # how high the jets of fire are burning
var flames: Array = []
var friends: Array = []
var pals: Array = []           # partners of the winner, on the same plate
var shape := Vector2i.ONE      # rows of the stand, places in a row
var step_y := STEP_Y
var boards: Array = []         # { "crew", "node", "size" }
var centre := Vector3.ZERO     # where the own crew stands

signal verdict                 # stand: everybody who is out has gone. crown, podium: the trophy is in the winner's hands
signal stepped(place: int)     # podium: this one is up

# ------------------------------------------------------------------ borrowing the racers
func _borrow(c: Contestant) -> MascotModel:
	var m := c.model
	c.remove_child(m)
	add_child(m)
	m.visible = true
	m.transform = Transform3D.IDENTITY
	if m.marker:
		m.marker.visible = false
	m.mesh.material_overlay = null          # nothing to find here: no shape through the plate
	return m

## Everybody gets their own model back. Safe to call twice.
func end() -> void:
	for a in cast:
		if is_instance_valid(a.c) and is_instance_valid(a.m) and a.m.get_parent() == self:
			remove_child(a.m)
			a.c.add_child(a.m)
			a.m.transform = Transform3D.IDENTITY
			a.m.visible = true
			a.m.happy = a.m.look.get("cheer", "Victory")
			if a.m.marker:
				a.m.marker.visible = true
			if a.m.see_through:
				a.m.show_through()
	cast.clear()
	queue_free()

# ------------------------------------------------------------------ the grandstand
static func rows_for(n: int) -> int:
	return clampi(ceili(n / float(ROW)), 1, 4)

## Rows of the stand and places in a row. Crews stand together, with half a place between two crews.
static func shape_for(n: int, crew: int) -> Vector2i:
	if crew == 1:
		return Vector2i(rows_for(n), ceili(n / float(rows_for(n))))
	var teams := n / crew
	var wide := mini(teams, ROW / crew)
	return Vector2i(ceili(teams / float(wide)), wide * crew + (wide - 1) / (1 if crew == 4 else 2) + (0 if crew == 4 or wide % 2 else 1))

## Where member k of crew number q stands.
static func crew_spot(q: int, k: int, teams: int, crew: int) -> Vector3:
	var wide := mini(teams, ROW / crew)
	var row := q / wide
	var here := mini(wide, teams - row * wide)
	var pitch := crew + CREW_GAP
	return on_arc(((q % wide) - (here - 1) / 2.0) * pitch * GAP + (k - (crew - 1) / 2.0) * GAP, row, STEP_CREW)

## Where racer i of n stands: the rows bend round the camera, the front row is number 0.
static func spot(i: int, n: int) -> Vector3:
	var rows := rows_for(n)
	var per := ceili(n / float(rows))
	var row := i / per
	var here := mini(per, n - row * per)
	# from the middle outwards, so the first one in each row stands in the centre
	var k := i % per
	var side := ceilf(k / 2.0) * (1.0 if k % 2 else -1.0) + (0.5 if here % 2 == 0 else 0.0)
	return on_arc(side * GAP, row)

static func on_arc(along: float, row: int, step := STEP_Y) -> Vector3:
	var r := ARC + row * STEP_Z
	var a := along / r
	return Vector3(sin(a) * r, 0.62 + row * step, ARC - cos(a) * r)

func begin_stand(racers: Array, through: Array, who: Contestant, camera: FollowCam, crews := []) -> void:
	kind = "stand"
	cam = camera
	player = who
	var n := racers.size()
	left = n
	var size: int = 1 if crews.is_empty() else crews[0].members.size()
	shape = shape_for(n, size)
	step_y = STEP_Y if size == 1 else STEP_CREW
	_build_stand()
	var others: Array = racers.filter(func(c): return c != who)
	others.shuffle()
	var order: Array = ([who] if racers.has(who) else []) + others
	var out := 0
	var gone := racers.size() - through.size()
	var pause := minf(0.22, 2.0 / maxf(1.0, gone))
	# the player's own plate comes last
	var last: Array = order.filter(func(c): return not through.has(c) and c != who)
	last.shuffle()
	if not through.has(who):
		last.append(who)
	if size > 1:
		# crews stand together, the own one in front, and leave together
		var teams: Array = crews.filter(func(q): return q != who.crew)
		teams.shuffle()
		teams.push_front(who.crew)
		order = []
		for q in teams:
			order += q.members
		var going: Array = teams.filter(func(q): return not q.through)
		going.erase(who.crew)
		if not who.crew.through:
			going.append(who.crew)
		last = []
		for q in going:
			last += q.members
		pause = minf(0.22, 2.4 / maxf(1.0, gone))
		for k in teams.size():
			_sign(teams[k], (crew_spot(k, 0, teams.size(), size) + crew_spot(k, size - 1, teams.size(), size)) / 2.0)
	for i in n:
		var c: Contestant = order[i]
		var m := _borrow(c)
		var a := {"c": c, "m": m, "home": (spot(i, n) if size == 1 else crew_spot(i / size, i % size, n / size, size)) + Vector3(0, -MascotModel.FEET, 0), "out": not through.has(c), "at": INF, "chute": null, "no": i, "gone": false,
			"clip": ["Worry", "LookAround", "Worry", "Ready", "Worry", "Stretch"][randi() % 6], "swing": randf() * TAU, "cheer": randf() * 0.5, "face": randf_range(-0.14, 0.14)}
		if a.out:
			a.at = VERDICT + last.find(c) * pause + (0.45 if c == who and gone > 1 else 0.0)
			out += 1
		if c == who:
			me = a
			a.clip = "Worry"
			a.face = 0.0
		m.position = a.home
		m.rotation = Vector3(0, a.face - a.home.x * 0.045, 0)
		cast.append(a)
	plates = World.copies("show", "plate", cast.map(func(a): return Transform3D(Basis(), a.home + Vector3(0, MascotModel.FEET, 0))), [WAIT], self).multimesh
	if size > 1:
		centre = (crew_spot(0, 0, n / size, size) + crew_spot(0, size - 1, n / size, size)) / 2.0 + Vector3(0, -MascotModel.FEET, 0)
	done_at = VERDICT + (maxf(0.0, out - 1) * pause + 0.9 if out > 0 else -0.6) + (0.45 if me and me.out and gone > 1 else 0.0)
	_stand_camera(0.0, true)

## A board with the name of the crew above the heads.
func _sign(q: Crew, at: Vector3) -> void:
	var y := 2.3
	var board := Node3D.new()
	board.position = at
	add_child(board)
	boards.append({"crew": q, "node": board, "size": 1.0})
	at = Vector3.ZERO
	var wide := 0.62 + q.name.length() * 0.215
	var cloth := Mats.mat(q.color, 0.55)
	kit._mesh(Mats.rbox(Vector3(wide, 0.62, 0.16), 0.08), Mats.mat(Mats.NAVY, 0.5), Transform3D(Basis(), at + Vector3(0, y, -0.62)), board)
	kit._mesh(Mats.rbox(Vector3(wide - 0.12, 0.50, 0.2), 0.08), cloth, Transform3D(Basis(), at + Vector3(0, y, -0.62)), board)
	for s in [-1.0, 1.0]:
		kit._mesh(Mats.tube(0.05, 0.05, y + 0.4, 10), Mats.mat(Mats.STEEL, 0.5), Transform3D(Basis(), at + Vector3(s * (wide * 0.5 - 0.22), y * 0.5 - 0.3, -0.72)), board)
	var l := Label3D.new()
	l.text = q.name
	l.font = UIKit.title_font
	l.font_size = 64
	l.pixel_size = 0.0058
	l.modulate = UIKit.INK
	l.outline_size = 0
	l.position = at + Vector3(0, y + 0.005, -0.5)
	board.add_child(l)

func _build_stand() -> void:
	kit = Kit.new(self)
	var rows := shape.x
	var per := shape.y
	var half := (per * 0.5 + 0.35) * GAP
	var back := on_arc(0, rows - 1).z
	var made := _stand_mesh(rows, per, step_y)
	kit._mesh(made[0], Mats.paint())
	kit._mesh(made[1], _led()).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_barge(Vector3(0, -0.70, back * 0.5 + 1.0), Vector2(half + 2.6, 3.9 - back * 0.5), Mats.YELLOW)
	for s in [-1.0, 1.0]:
		_pylon(Vector3(s * (half + 1.5), -0.7, back * 0.5 + 1.6), s)
		for i in 3:
			kit.mast(Vector3(s * (half + 3.4 + i * 0.9), 5.6 + (i % 2) * 1.3, back - 1.0 + i * 1.2), [Mats.YELLOW, Mats.EDGE, Mats.MINT, Mats.BLUE][(i + (0 if s < 0 else 2)) % 4])
	var top := on_arc(0, rows - 1, step_y).y + 3.6
	kit.lamp_line(Vector3(-half - 1.4, top, back - 1.6), Vector3(half + 1.4, top, back - 1.6), 0.9)

const WAIT := Color("55c8ff")
const STAY := Color("2fe08a")
const LEAVE := Color("ff2a44")
const LIPS := [Mats.HOT, Mats.YELLOW, Mats.MINT, Mats.ORANGE]

## The terraces: [painted mesh, mesh of the lights]. Every row is a step with a coloured lip and a strip of light under it.
static func _stand_mesh(rows: int, per: int, step := STEP_Y) -> Array:
	var key := "stand%d,%d,%.1f" % [rows, per, step]
	if _made.has(key):
		return _made[key]
	var half := (per * 0.5 + 0.35) * GAP
	var n := per * 2
	var parts := []
	var led := []
	var low := -0.72
	for row in rows:
		var r := ARC + row * STEP_Z
		var a := half / r
		var f := r - STEP_Z / 2.0
		var b := r + STEP_Z / 2.0
		var top := on_arc(0, row, step).y
		var lip: Color = LIPS[row % 4]
		for q in [[f, low, f, top - 0.30, Mats.NAVY], [f, top - 0.20, f - 0.10, top - 0.18, lip.darkened(0.3)], [f - 0.10, top - 0.18, f - 0.10, top - 0.03, lip], [f - 0.10, top - 0.03, f - 0.07, top, lip],
				[f - 0.07, top, f + 0.16, top, lip], [f + 0.16, top, b + 0.02, top, Color("4d43bd") if row % 2 else Color("5a4fd0")]]:
			parts.append([_strip(q[0], q[1], q[2], q[3], a, n), Transform3D(), q[4]])
		led.append([_strip(f - 0.02, top - 0.30, f - 0.02, top - 0.20, a, n), Transform3D(), Color("eaf6ff")])
		# upright bars of light between the places
		for i in per + 1:
			var at := lerpf(-a, a, i / float(per))
			var high := top - 0.42 - low
			led.append([Mats.rbox(Vector3(0.07, high * 0.62, 0.05), 0.02), Transform3D(Basis(Vector3.UP, -at), Vector3(sin(at) * (f - 0.01), low + high * 0.52, ARC - cos(at) * (f - 0.01))), lip.lightened(0.15)])
		for s in [-1.0, 1.0]:
			# the side of the step, closed down to the deck
			parts.append([_cheek(f - 0.05, b, -0.72, top, a * s), Transform3D(), Color("323878")])
		low = top
	# a parapet behind the last row
	var br := ARC + (rows - 0.5) * STEP_Z
	var ba := half / (br - STEP_Z / 2.0)
	for q in [[br, low, br, low + 0.86, Color("323878")], [br - 0.05, low + 0.86, br - 0.05, low + 1.0, Mats.YELLOW], [br - 0.05, low + 1.0, br + 0.25, low + 1.0, Mats.YELLOW], [br + 0.25, low + 1.0, br + 0.25, -0.72, Mats.NAVY]]:
		parts.append([_strip(q[0], q[1], q[2], q[3], ba, n), Transform3D(), q[4]])
	led.append([_strip(br - 0.02, low + 0.74, br - 0.02, low + 0.82, ba, n), Transform3D(), Color("eaf6ff")])
	_made[key] = [Mats.toy_mesh(parts), Mats.toy_mesh(led)]
	return _made[key]

## A band that bends with the terraces from -a to a, between two points (distance from the middle of the bend, height).
static func _strip(r0: float, y0: float, r1: float, y1: float, a: float, n: int) -> ArrayMesh:
	var out := Vector2(-(y1 - y0), r1 - r0).normalized()
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in n + 1:
		var b := lerpf(-a, a, i / float(n))
		v.append(Vector3(sin(b) * r0, y0, ARC - cos(b) * r0))
		v.append(Vector3(sin(b) * r1, y1, ARC - cos(b) * r1))
		var o := Vector3(sin(b) * out.x, out.y, -cos(b) * out.x)
		nrm.append(o)
		nrm.append(o)
		if i < n:
			idx.append_array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 2, i * 2 + 1, i * 2 + 3])
	return _surface(v, nrm, idx)

static func _cheek(r0: float, r1: float, y0: float, y1: float, b: float) -> ArrayMesh:
	var v := PackedVector3Array()
	for q in [[r0, y0], [r0, y1], [r1, y0], [r1, y1]]:
		v.append(Vector3(sin(b) * q[0], q[1], ARC - cos(b) * q[0]))
	var o := Vector3(cos(b), 0, sin(b)) * signf(b)
	return _surface(v, PackedVector3Array([o, o, o, o]), PackedInt32Array([0, 1, 2, 2, 1, 3] if b < 0.0 else [0, 2, 1, 2, 3, 1]))

static func _surface(v: PackedVector3Array, nrm: PackedVector3Array, idx: PackedInt32Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func _led() -> StandardMaterial3D:
	if not _made.has("led"):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		_made.led = m
	return _made.led

## The oval pontoon under a scene: deck, coloured edge, a strip of light and the hull. p is the middle of the deck.
func _barge(p: Vector3, size: Vector2, col: Color) -> void:
	var parts := []
	# { how far inside the edge, from, to, colour }
	for q in [[0.42, -0.02, 0.0, Color("4d43bd")], [0.0, -0.34, 0.03, col], [0.10, -0.60, -0.34, Mats.NAVY], [0.02, -0.72, -0.60, col.darkened(0.25)], [0.30, -2.2, -0.72, Mats.NAVY]]:
		parts.append([Mats.tube(1.0, 1.0, q[2] - q[1], 72), Transform3D(Basis.from_scale(Vector3(size.x - q[0], 1, size.y - q[0])), Vector3(0, (q[1] + q[2]) / 2.0 + (0.04 if q[0] == 0.42 else 0.0), 0)), q[3]])
	kit._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D(Basis(), p)).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var line := kit._mesh(Mats.toy_mesh([[Mats.tube(1.0, 1.0, 0.10, 72), Transform3D(Basis.from_scale(Vector3(size.x - 0.07, 1, size.y - 0.07)), Vector3(0, -0.46, 0)), Color("eaf6ff")]]), _led(), Transform3D(Basis(), p))
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _pylon(p: Vector3, s: float) -> void:
	var it := World.prop("show", "pylon", Mats.HOT if s > 0 else Mats.BLUE)
	it.transform = World.at(p, -s * 0.35)
	kit.root.add_child(it)

## The parachute of somebody the camera stays with.
func _chute(c: Contestant) -> Node3D:
	var it := World.prop("show", "chute", c.crew.color if c.crew else Mats.HOT)
	it.scale = Vector3.ONE * 0.01
	add_child(it)
	return it

## The plate under this racer: how far it is tipped up, and its light.
func _plate(a: Dictionary, tip: float, light: Color) -> void:
	var at: Vector3 = a.home + Vector3(0, MascotModel.FEET, 0)
	var hinge := Vector3(0, 0.0, -0.62)
	plates.set_instance_transform(a.no, Transform3D(Basis(Vector3.RIGHT, -tip), at + hinge - Basis(Vector3.RIGHT, -tip) * hinge))
	plates.set_instance_custom_data(a.no, light)

func _tick_stand(dt: float) -> void:
	var cheering := t > done_at
	for a in cast:
		var m: MascotModel = a.m
		var st := {"speed": 0.0, "grounded": true, "state": "normal"}
		var s: float = t - a.at
		if s >= 0.0:
			var ours: bool = a == me or a.c.is_mate(player)
			if not a.gone:
				a.gone = true
				left -= 1
				var pitch := 0.8 + 0.5 * (1.0 - left / float(cast.size()))
				Sfx.play("bounce", null, 1.0 if a == me else 0.55, 0.0, pitch)
				Fx.ring(a.home + Vector3(0, -0.7, 0), LEAVE, 1.9, 0.3)
				if a == me:
					Sfx.play("ooh", null, 0.7)
					Sfx.voice("fall", a.c, 0.8)
			# the plate snaps up and throws the racer into the air
			_plate(a, 1.15 * exp(-s * 2.2) * minf(1.0, s * 14.0), LEAVE.darkened(0.45 * minf(1.0, s)))
			if ours:
				# up, the parachute opens, and then it sinks slowly
				var open := smoothstep(0.55, 0.95, s)
				var up := 5.6 * (1.0 - exp(-s * 2.6)) - 0.7 * smoothstep(0.9, 5.0, s)
				var swing := sin(s * 1.5 + a.swing) * 0.22 * open
				m.position = a.home + Vector3(sin(s * 0.9 + a.swing) * 0.3 * open, up, 1.2 * (1.0 - exp(-s)))
				m.rotation = Vector3(-0.5 * (1.0 - open) * minf(1.0, s * 6.0), m.rotation.y * exp(-dt * 2.0), swing)
				if a.chute == null and s > 0.5:
					a.chute = _chute(a.c)
					Sfx.play("flap", null, 0.8)
				if a.chute:
					var pop := 1.0 - exp(-(s - 0.5) * 8.0) * cos((s - 0.5) * 14.0)
					a.chute.transform = Transform3D(Basis(Vector3.BACK, swing) * Basis.from_scale(Vector3(pop, maxf(0.2, pop), pop) * 1.15), m.position + Vector3(0, 0.22, 0))
				st.fidget = "Fall" if s < 0.75 else "Float"
			else:
				var fly := minf(s, 1.9)
				m.position = a.home + Vector3((signf(a.home.x + 0.01) * 1.6 + sin(a.swing) * 1.5) * fly, 14.5 * fly - 3.6 * fly * fly, -1.2 * fly)
				m.rotation = Vector3(-4.6 * fly, a.swing * fly * 0.4, sin(a.swing) * 2.4 * fly)
				m.visible = s < 1.9
				st = {"speed": 0.0, "grounded": false, "state": "tumble"}
		elif a.out:
			# shortly before, the light turns red and blinks
			st.fidget = "Worry"
			var warn := s > -0.75
			_plate(a, 0.0, LEAVE if warn and fmod(-s, 0.22) < 0.14 else WAIT)
		elif cheering and not a.out:
			st.fidget = a.clip
			if t > done_at + a.cheer:
				if not a.get("glad", false):
					a.glad = true
					_plate(a, 0.0, STAY)
					m.happy = m.look.get("cheer", "Victory")
				st = {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": true}
		else:
			st.fidget = a.clip
		m.animate(dt, st)
	for b in boards:
		# a board goes when its crew goes, and in the end only the own one is left
		var gone: bool = cast.any(func(a): return a.out and a.c.crew == b.crew and t > a.at)
		b.size = move_toward(b.size, 0.0 if gone or (t > done_at and b.crew != player.crew) else 1.0, dt * 3.0)
		b.node.visible = b.size > 0.01
		b.node.scale = Vector3.ONE * maxf(0.01, b.size)
	if cheering and not told:
		told = true
		verdict.emit()
		var good: bool = not me.is_empty() and not me.out
		Sfx.play("cheer", null, 0.9 if good else 0.45)
		if good:
			Sfx.voice("yay", player, 0.9)
			var p: Vector3 = me.home
			Fx.confetti(p + Vector3(0, 1.0, 1.0), 40, 5.0)
			for s in [-1.0, 1.0]:
				Fx.cannon(p + Vector3(s * 5.5, -0.5, 1.5), Vector3(-s * 0.3, 1.0, 0.0), 26)
	if not me.is_empty() and me.m.marker:
		me.m.marker.visible = t > 1.4 and t < done_at
	_stand_camera(dt, false)

## Face to face, back until everybody is in the picture, and then to where the player ends up.
func _stand_camera(dt: float, cut: bool) -> void:
	var rows := shape.x
	var half := shape.y * 0.5 * GAP
	var vp := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var wide := maxf(half + 2.4, (rows * step_y + 3.0) * vp.x / vp.y * 0.5)
	var all_at := Vector3(0, 0.9 + rows * 0.62 * step_y, -0.5)
	var far := wide / (tan(deg_to_rad(23.0)) * vp.x / vp.y) + 0.8
	var all := _look(all_at + Vector3(sin(t * 0.25) * 0.8, 1.7 + rows * 0.3, far), all_at)
	var near := all
	var close := all
	if not me.is_empty():
		var face: Vector3 = me.home + Vector3(0, 0.12, 0)
		near = _look(face + Vector3(0.75, 0.25, 3.7 - minf(t, 1.6) * 0.25), face + Vector3(0, 0.05, 0))
		if centre != Vector3.ZERO:
			var far_off := 1.5 + shape.y * 0.1 + centre.distance_to(me.home) * 1.55
			near = _look(centre + Vector3(0.75, 0.45, 2.6 + far_off - minf(t, 1.6) * 0.3), centre + Vector3(0, 0.3, 0))
		if me.out:
			var at: Vector3 = me.m.position
			close = _look(at + Vector3(1.5 + sin(t * 0.3) * 0.5, 1.1, 9.0), at + Vector3(0, 1.25, 0))
		else:
			close = _look(me.home + Vector3(sin(t * 0.32) * 1.1, 0.75, 7.6), me.home + Vector3(0, 0.45, 0))
		if centre != Vector3.ZERO:
			# the whole crew in the picture, on the stand or under its parachutes
			var mid: Vector3 = centre + (me.m.position - me.home if me.out else Vector3.ZERO)
			close = _look(mid + Vector3(sin(t * 0.32) * 1.1, 0.95, 9.2), mid + Vector3(0, 0.7, 0))
	if G.calm():
		# reduced motion: two still pictures
		target = all if t < done_at + 0.4 else close
		cam.global_transform = target
		cam.fov = 46.0
		return
	var back := smoothstep(1.35, 2.75, t)
	var on := smoothstep(done_at - (0.4 if me.get("out", false) else -0.1), done_at + 1.5, t)
	var a := near.interpolate_with(all, back) if back < 1.0 else all
	target = a.interpolate_with(close, on) if on > 0.0 else a
	cam.global_transform = target
	cam.fov = lerpf(lerpf(40.0, 46.0, back), 44.0, on)

static func _look(from: Vector3, to: Vector3) -> Transform3D:
	return Transform3D(Basis.looking_at(to - from), from)

# ------------------------------------------------------------------ the winner
const ERUPT := 1.7
const DROP := 3.1
const CATCH := 4.9
const BACK_Y := 3.05           # top of the stage
const HIGH := 3.6

## Who stands where on the plate of the lift (x, z), the player first; and how big it is.
const SPOTS := {1: [Vector2.ZERO], 2: [Vector2(-0.78, 0), Vector2(0.78, 0)], 4: [Vector2(-0.7, 0.4), Vector2(0.7, 0.4), Vector2(-1.85, -0.35), Vector2(1.85, -0.35)]}
const RING_R := {1: 1.12, 2: 1.75, 4: 2.45}

func begin_crown(who: Contestant, finalists: Array, camera: FollowCam) -> void:
	kind = "crown"
	cam = camera
	player = who
	kit = Kit.new(self)
	ring_r = RING_R[1 if who.crew == null else who.crew.members.size()]
	_build_lift()
	me = {"c": who, "m": _borrow(who)}
	cast.append(me)
	var k := 0
	var spots: Array = SPOTS[1 if who.crew == null else who.crew.members.size()]
	my_spot = spots[0]
	if who.crew:
		spots = spots + [Vector2.ZERO, Vector2.ZERO]
		for c: Contestant in who.crew.members:
			if c != who:
				var a := {"c": c, "m": _borrow(c), "at": [spots[1], spots[2], spots[3]][pals.size()], "ph": pals.size() * 0.9}
				a.m.happy = ["Victory", "Dance", "Victory"][pals.size()]
				cast.append(a)
				pals.append(a)
	for c: Contestant in finalists:
		if c == who or c.is_mate(who) or k >= 8:
			continue
		# the others watch from hovering plates
		var m := _borrow(c)
		var s := -1.0 if k % 2 else 1.0
		var i := k / 2
		var p := Vector3(s * [5.3, 7.5, 9.6, 11.6][i], SEA, [5.0, 3.6, 2.7, 0.9][i])
		var ring := World.prop("show", "lift_plate")
		ring.scale = Vector3(1.15, 1.0, 1.15)
		add_child(ring)
		var a := {"c": c, "m": m, "p": p, "ring": ring, "ph": k * 1.7}
		m.happy = ["Wave", "Victory", "Dance"][k % 3]
		cast.append(a)
		friends.append(a)
		k += 1
	pad_y = BACK_Y
	_tick_crown(0.0)

func _build_lift() -> void:
	lift = World.prop("show", "lift")
	add_child(lift)
	for i in 3:
		var c := World.prop("show", "lift_column")
		add_child(c)
		columns.append(c)
	pad = World.prop("show", "lift_plate")
	add_child(pad)
	for i in 6:
		var a := TAU * i / 6.0 + 0.26
		var f := MeshInstance3D.new()
		f.mesh = World.pick("show", "flame")
		if not _flame_mat:
			_flame_mat = ShaderMaterial.new()
			_flame_mat.shader = World.shader(FLAME)
		f.material_override = _flame_mat
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.position = Vector3(sin(a) * 3.62, BACK_Y - 1.10, cos(a) * 3.62)
		add_child(f)
		flames.append(f)
	trophy = make_trophy(kit)
	trophy.visible = false
	drone = World.prop("show", "drone")
	drone.position = Vector3(0, 0.66, 0)
	trophy.add_child(drone)
	for i in 4:
		var r := World.prop("show", "drone_rotor")
		r.position = Vector3(0.92 if i % 2 else -0.92, 0.66, 0.70 if i < 2 else -0.70)
		drone.add_child(r)
		rotors.append(r)
	for s in [-1.0, 1.0]:
		for i in 3:
			kit.mast(Vector3(s * (12.0 + i * 2.2), 7.0 + (i % 2) * 2.4, -5.0 - i * 2.0), [Mats.YELLOW, Mats.EDGE, Mats.MINT, Mats.ORANGE][(i + (0 if s < 0 else 1)) % 4])

## The prize of every show: a cut golden star between two crescents.
static func make_trophy(k: Kit, parent: Node3D = null) -> Node3D:
	var g := Node3D.new()
	(parent if parent else k.root).add_child(g)
	g.add_child(World.prop("show", "trophy"))
	return g

## Where the trophy sits while the hands hold it up.
static func over_hands(m: MascotModel, over := 0.27) -> Vector3:
	var sk := m.skeleton
	var l := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand.L"))).origin
	var r := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand.R"))).origin
	var h := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))
	var top := h * Vector3(0, 0.42, 0)
	var tall: float = 0.4 if m.hat and m.look.hat != "none" else m.tall
	return Vector3((l.x + r.x) * 0.5, maxf(top.y + 0.44 + tall, maxf(l.y, r.y) + 0.42) + over, (l.z + r.z) * 0.5)

func _tick_crown(dt: float) -> void:
	# a hum before it starts, then the lift shoots up between jets of fire
	var shiver := smoothstep(ERUPT - 0.7, ERUPT, t) * (1.0 if t < ERUPT else exp(-(t - ERUPT) * 3.0))
	var shake := Vector3(sin(t * 47.0), sin(t * 53.0), 0) * 0.035 * shiver
	lift.position = Vector3(0, BACK_Y, 0) + shake
	var top := BACK_Y
	if t >= ERUPT:
		if _once("erupt"):
			Sfx.play("boom", null, 0.9, 0.0, 0.8)
			Sfx.play("whoosh", null, 1.0)
			Sfx.voice("jump", player, 1.0)
			cam.shake(0.35)
		var want := top + HIGH
		var h := minf(dt, 0.05)
		pad_v += ((want - pad_y) * 30.0 - pad_v * 5.2) * h
		pad_y += pad_v * h
	else:
		pad_y = top
		pad_v = 0.0
	pad.position = Vector3(0, pad_y, 0) + shake
	pad.scale = Vector3(ring_r + 0.4, 1.0, ring_r + 0.4)
	var long := pad_y - top
	for i in 3:
		var thick: float = [1.15, 0.92, 0.70][i] * lerpf(1.0, ring_r / 1.12, 0.6)
		columns[i].position = Vector3(0, top - 0.42 + long * (i + 1) / 3.0, 0) + shake
		columns[i].scale = Vector3(thick, 1.0, thick)
		columns[i].visible = long > 0.3
	for i in rotors.size():
		rotors[i].rotation.y = t * (41.0 if i % 3 else -37.0)
	# fire: a long burst when it starts and when the trophy is caught, short ones now and then
	var since_catch := t - CATCH
	var burning := (t > ERUPT and t < ERUPT + 1.1) or (since_catch > 0.0 and since_catch < 0.9) or (since_catch > 3.0 and fmod(since_catch, 4.0) < 0.35)
	fire = move_toward(fire, 1.0 if burning else 0.0, dt * (7.0 if burning else 3.5))
	for i in flames.size():
		flames[i].visible = fire > 0.02
		flames[i].scale = Vector3(1.5, maxf(0.01, fire) * (3.0 + 0.35 * sin(t * 31.0 + i * 2.0)), 1.5) * (0.6 + 0.4 * fire)
	# the winner
	var m: MascotModel = me.m
	m.position = pad.position + Vector3(my_spot.x, 0.2, my_spot.y) + Vector3(0, -MascotModel.FEET, 0)
	m.rotation = Vector3(0, 0.0, 0)
	var clip := "LookAround"
	if t > CATCH:
		# holds it up, then lets it hover alongside for a while and does the winner move
		var turn := fmod(t - CATCH - 2.0, 9.5)
		aside = move_toward(aside, 1.0 if t > CATCH + 2.0 and turn < 6.4 else 0.0, dt * 2.0)
		clip = "Hoist" if aside < 0.5 else String(m.look.get("cheer", "Victory"))
	elif t > ERUPT + 1.0:
		clip = "Reach"
	elif t > ERUPT:
		clip = "Fall"
	m.animate(dt, {"speed": 0.0, "grounded": true, "state": "normal", "fidget": clip})
	# a drone brings the trophy
	if t > DROP:
		trophy.visible = true
		var hold := over_hands(m)
		if t < CATCH:
			var k := (t - DROP) / (CATCH - DROP)
			var fall := 1.0 - (1.0 - k) * (1.0 - k) * 0.35 - (1.0 - k) * 0.65
			trophy.global_position = hold + Vector3(sin(t * 3.4) * 0.8 * (1.0 - k), 8.0 * (1.0 - fall), 0)
			trophy.rotation = Vector3(0, 0, sin(t * 3.4 + 0.9) * 0.14 * (1.0 - k))
			if _once("coming"):
				Sfx.play("chime", null, 0.8, 0.0, 1.5)
			if int(t * 14.0) != int((t - dt) * 14.0) and Fx.inst:
				Fx.inst.spawn(trophy.global_position + Vector3(randf_range(-0.5, 0.5), 0.3, 0), Vector3(0, 0.6, 0), 0.6, 0.24, Color("ffe37a"), 0, false, "star")
		else:
			var off := smoothstep(0.0, 1.0, aside)
			var beside := pad.position + (Vector3(-1.75, 1.35, 0.35) if pals.is_empty() else Vector3(0, 2.8, 0.2)) + Vector3(0, sin(t * 2.2) * 0.1, 0)
			trophy.global_position = hold.lerp(beside, off) + Vector3(-0.5, 0.7, 0) * sin(PI * off)
			trophy.rotation = Vector3(0, sin(t * 1.4) * 0.3 + off * t * 1.2, sin((t - CATCH) * 3.9) * 0.07 * (1.0 - off))
			if not caught:
				caught = true
				_triumph()
			# the drone lets go and flies off
			var gone := t - CATCH
			drone.top_level = true
			drone.global_position = hold + Vector3(gone * gone * 1.7, 0.7 + gone * 2.6, -gone * 1.6)
			drone.rotation = Vector3(-0.12, 0, -0.32 * minf(1.0, gone * 1.5))
			drone.visible = gone < 3.0
	for a in pals:
		# the partners ride along and bounce for joy
		var since: float = t - CATCH - a.ph * 0.15
		var hop := absf(sin(since * 5.2)) * 0.5 * exp(-since * 0.4) if since > 0.0 and since < 7.0 else 0.0
		a.m.position = pad.position + Vector3(a.at.x, 0.2, a.at.y) + Vector3(0, hop - MascotModel.FEET, 0)
		a.m.rotation = Vector3(0, -a.at.x * (0.3 if t < CATCH + 1.0 else 0.08), 0)
		a.m.animate(dt, {"speed": 0.0, "grounded": hop < 0.08, "state": "normal", "celebrate": t > CATCH, "fidget": "LookAround" if t < ERUPT else ("Fall" if t < ERUPT + 1.0 else "Reach")})
	for a in friends:
		var y := SEA + 1.55 + sin(t * 1.5 + a.ph) * 0.12
		a.ring.position = Vector3(a.p.x, y, a.p.z)
		a.ring.rotation = Vector3(sin(t * 1.2 + a.ph) * 0.03, a.ph, cos(t * 1.4 + a.ph) * 0.03)
		a.m.position = Vector3(a.p.x, y + 0.2 - MascotModel.FEET, a.p.z)
		# they stand sideways: half to the winner, half to the camera
		a.m.rotation = Vector3(0, -signf(a.p.x) * 0.7, 0)
		a.m.animate(dt, {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": t > CATCH, "fidget": "LookAround" if t < ERUPT else "Reach"})
	if caught and int(t * 1.4) != int((t - dt) * 1.4):
		Fx.confetti(Vector3(0, pad_y + 2.0, 0.5), 22, 5.0)
	_crown_camera()

func _once(what: String) -> bool:
	if said.has(what):
		return false
	said[what] = true
	return true

func _triumph() -> void:
	var p := pad.position
	Fx.impact(trophy.global_position, 1.5)
	Fx.ring(p, Mats.YELLOW, 6.0, 0.6)
	Fx.confetti(p + Vector3(0, 1, 0), 60, 4.0)
	for s in [-1.0, 1.0]:
		Fx.cannon(p + Vector3(s * 5.0, -3.0, 1.0), Vector3(-s * 0.28, 1.0, 0.0), 44)
	Sfx.voice("yay", player, 1.0)
	cam.kick(-70.0)
	verdict.emit()

## Low and wide for the stage and its lift, closer for the trophy, face to face, and now and then back to see it all.
func _crown_camera() -> void:
	var top := pad_y + 1.05
	var wide := _look(Vector3(2.6 - t * 0.5, 2.3 + (pad_y - BACK_Y) * 0.35, 16.0 - t * 0.5), Vector3(0, 2.2 + (pad_y - BACK_Y) * 0.6, 0))
	var wait := _look(Vector3(1.6, top + 0.2, 8.6), Vector3(0, top + 1.1, 0))
	var since := t - CATCH
	var a := sin(since * 0.33) * 0.42
	# the button sits below and the title above, so racer and trophy stay in between
	var close := _look(Vector3(sin(a) * 6.7, top + 0.55, cos(a) * 6.7), Vector3(0, top + 0.95, 0))
	var all := _look(Vector3(sin(a) * 14.5, 5.2, cos(a) * 14.5), Vector3(0, 5.5, 0))
	if G.calm():
		cam.global_transform = wide if t < ERUPT else _look(Vector3(0, BACK_Y + HIGH + 1.6, 7.4), Vector3(0, BACK_Y + HIGH + 2.0, 0))
		cam.fov = 46.0
		return
	var k1 := smoothstep(ERUPT + 0.55, ERUPT + 1.5, t)
	var k2 := smoothstep(CATCH - 0.12, CATCH + 0.28, t)
	var k3 := 0.0 if since < 2.4 else 0.5 - 0.5 * cos((since - 2.4) * 0.5)
	var x := wide.interpolate_with(wait, k1).interpolate_with(close, k2)
	cam.global_transform = x.interpolate_with(all, smoothstep(0.0, 1.0, k3))
	cam.fov = lerpf(46.0, 53.0, k3) + cam.fov_kick

# ------------------------------------------------------------------ the podium
const TOPS := [Vector3(0, 1.31, 0), Vector3(-2.55, 0.91, 0), Vector3(2.55, 0.56, 0)]
const CALLS := [5.2, 3.1, 1.2]       # when first, second and third place start to jump
const LEAP := 0.95                   # seconds in the air
const HAND := 0.75                   # from landing to the cup in the hands
const CUP_SIZE := [0.86, 0.68, 0.60]

## best: the racers of the table, first place first.
func begin_podium(best: Array, who: Contestant, camera: FollowCam, theme: Dictionary) -> void:
	kind = "podium"
	cam = camera
	player = who
	kit = Kit.new(self)
	var col := Color(theme.color)
	add_child(Prizes.piece("podium"))
	_barge(Vector3(0, -0.02, 0.4), Vector2(9.9, 5.1), col)
	for i in 3:
		var l := Label3D.new()
		l.text = str(i + 1)
		l.font = UIKit.title_font
		l.font_size = 128
		l.pixel_size = [0.0040, 0.0032, 0.0024][i]
		l.modulate = UIKit.INK
		l.outline_size = 0
		l.position = Vector3(TOPS[i].x, [0.72, 0.46, 0.29][i], 1.285 if i else 1.32)
		add_child(l)
	for s in [-1.0, 1.0]:
		_pylon(Vector3(s * 7.4, 0.0, -1.9), s)
		for i in 4:
			kit.mast(Vector3(s * (9.0 + i * 1.9), 5.6 + (i % 2) * 1.4, -6.5 - i * 1.4), [col, Color.WHITE, Mats.YELLOW, Mats.EDGE][i])
	kit.lamp_line(Vector3(-7.4, 5.0, -2.8), Vector3(7.4, 5.0, -2.8), 1.1)
	# where they wait: four on each side, turned to the podium
	var spots := range(best.size())
	spots.shuffle()
	for i in best.size():
		var k: int = spots[i]
		var s := -1.0 if k % 2 else 1.0
		var home := Vector3(s * (4.35 + (k / 2) * 1.45), -MascotModel.FEET, 1.9 - (k / 2) * 0.45)
		var a := {"c": best[i], "m": _borrow(best[i]), "home": home, "at": home, "place": i, "s": s, "up": false, "cup": null, "caught": false, "ph": randf() * 3.0}
		a.m.position = home
		a.m.rotation.y = -s * 0.75
		if i < 3:
			a.cup = Prizes.cup(theme.id, i)
			a.cup.visible = false
			a.cup.scale = Vector3.ONE * CUP_SIZE[i]
			add_child(a.cup)
		if best[i] == who:
			me = a
		cast.append(a)
	_tick_podium(0.0)

func _tick_podium(dt: float) -> void:
	var over: float = CALLS[0] + LEAP + HAND
	for a in cast:
		var m: MascotModel = a.m
		var st := {"speed": 0.0, "grounded": true, "state": "normal", "fidget": ["LookAround", "Worry", "Ready", "Stretch"][a.place % 4]}
		if a.place < 3:
			var s: float = t - CALLS[a.place]
			var top: Vector3 = TOPS[a.place] + Vector3(0, -MascotModel.FEET, 0)
			if s > -0.45 and s <= 0.0:
				st.fidget = "Reach"                        # that is me!
			elif s > 0.0 and s < LEAP:
				if _once("leap%d" % a.place):
					Sfx.play("jump", null, 1.0)
					Sfx.voice("yay" if a.place == 0 else "jump", a.c, 0.9)
				var k := s / LEAP
				m.position = a.home.lerp(top, k) + Vector3(0, sin(PI * k) * 2.3, 0)
				m.rotation = Vector3(0, lerp_angle(-a.s * 0.75, 0.0, k) + TAU * a.s * smoothstep(0.1, 0.9, k), 0)
				st = {"speed": 4.0, "grounded": false, "vy": cos(PI * k) * 7.0, "state": "normal"}
			elif s >= LEAP:
				m.position = top
				m.rotation = Vector3.ZERO
				if not a.up:
					a.up = true
					m.kick(5.0)
					Sfx.play("land", null, 1.0)
					Sfx.play("stamp", null, 0.55 + 0.2 * (2 - a.place), 0.0, 1.0 + 0.12 * (2 - a.place))
					Fx.ring(TOPS[a.place], Prizes.METALS[a.place], 2.6, 0.35)
					Fx.poof(self, TOPS[a.place])
					cam.shake(0.12 + 0.1 * (2 - a.place))
					stepped.emit(a.place + 1)
				# the cup drops into the hands
				var hold := over_hands(m, 0.0) - Vector3(0, 0.60 if m.look.hat != "none" or m.tall < 0.05 else 0.46, 0)
				var k := clampf((s - LEAP) / HAND, 0.0, 1.0)
				a.cup.visible = true
				a.cup.global_position = hold + Vector3(0, 5.0 * (1.0 - k) * (1.0 - k * 0.6), 0)
				a.cup.rotation = Vector3(0, sin(t * 1.3 + a.place) * 0.35 + (1.0 - k) * 9.0, sin(t * 3.1 + a.place) * 0.05 * k)
				st.fidget = "Reach" if k < 1.0 else "Hoist"
				if k >= 1.0 and not a.caught:
					a.caught = true
					Fx.impact(a.cup.global_position + Vector3(0, 0.5, 0), 0.8 + 0.35 * (2 - a.place))
					Sfx.play("star" if a.place else "chime", null, 1.0, 0.0, [1.0, 1.12, 1.0][a.place])
					Sfx.play("cheer", null, [1.0, 0.5, 0.4][a.place])
					Fx.confetti(TOPS[a.place] + Vector3(0, 2.0, 0.6), [70, 26, 20][a.place], 4.0)
					if a.place == 0:
						_applause()
		elif t > over:
			st = {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": fmod(t + a.ph, 5.0) < 3.4, "fidget": "Wave"}
		elif t > CALLS[2] + LEAP and fmod(t + a.ph, 3.0) < 1.2:
			st.fidget = "Wave"
		m.animate(dt, st)
	if me and me.m.marker:
		me.m.marker.visible = me.place > 2 or t < CALLS[me.place]
	if caught and int(t * 1.2) != int((t - dt) * 1.2):
		Fx.confetti(Vector3(randf_range(-3.0, 3.0), 4.6, 0.8), 20, 5.0)
	_podium_camera()

func _applause() -> void:
	caught = true
	for s in [-1.0, 1.0]:
		Fx.cannon(Vector3(s * 5.2, 0.3, 1.6), Vector3(-s * 0.3, 1.0, 0.0), 46)
	cam.kick(-60.0)
	verdict.emit()

## Everybody first, then whoever is called, and in the end the winner, the player and all together in turn.
func _podium_camera() -> void:
	var vp := get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(16, 9)
	var far := 13.6 * maxf(1.0, 1.72 / (vp.x / vp.y))
	var all := _look(Vector3(sin(t * 0.3) * 1.2, 2.9, far), Vector3(0, 1.75, 0))
	if G.calm():
		cam.global_transform = all
		cam.fov = 46.0
		return
	var at := all
	for i in [2, 1, 0]:
		var s: float = t - CALLS[i]
		var close := _look(TOPS[i] + Vector3([0.9, 1.5, -1.5][i], 1.25, 6.3), TOPS[i] + Vector3(0, 1.45, 0))
		at = at.interpolate_with(close, smoothstep(0.35, 1.05, s))
		if i > 0:
			at = at.interpolate_with(all, smoothstep(LEAP + HAND - 0.05, LEAP + HAND + 0.35, s) * 0.55)
	var since := t - (CALLS[0] + LEAP + HAND)
	if since > 2.2:
		# round and round: all, the player, all, the winner
		var views := [all, all, _look(TOPS[0] + Vector3(sin(t * 0.4) * 1.6, 1.3, 6.3), TOPS[0] + Vector3(0, 1.45, 0))]
		if me:
			var p: Vector3 = me.m.position
			views[1] = _look(p + Vector3((1.3 if me.place < 3 else -signf(p.x) * 1.8) + sin(t * 0.4) * 0.5, 0.95, 5.2), p + Vector3(0, 0.75 if me.place < 3 else 0.35, 0))
		var turn := (since - 2.2) / 4.2
		var k := int(turn)
		var from: Transform3D = at if k == 0 else views[(k - 1) % 3]
		at = from.interpolate_with(views[k % 3], smoothstep(0.0, 0.28, turn - k))
	cam.global_transform = at
	cam.fov = 46.0 + cam.fov_kick

# ------------------------------------------------------------------
func tick(dt: float) -> void:
	t += dt
	if kit:
		kit.update(t, dt)
	if kind == "stand":
		_tick_stand(dt)
	elif kind == "podium":
		_tick_podium(dt)
	else:
		_tick_crown(dt)
