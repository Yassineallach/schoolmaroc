class_name Interlude
extends Node3D
## The scenes between rounds, played with the racers' own models.
##   stand: everybody waits on a floating grandstand. Whoever is out drifts home in a soap bubble, the rest cheer.
##   crown: the winner rides up on a whale's water spout and catches the golden starfish.
##   podium: after the last show of a weekly cup the best three hop onto the podium and get their cups.
## main.gd calls begin_...(), then tick() every frame, and end() before anything else happens to the racers.

const ROW := 8                 # racers per row of the stand
const GAP := 1.62
const CREW_GAP := 0.65         # extra room between two crews, in places
const STEP_Y := 1.0
const STEP_CREW := 1.6         # crews have a board over their heads, so their rows are steeper
const STEP_Z := 1.75
const ARC := 15.0              # radius of the front row
const VERDICT := 3.0           # the first bubble
const SEA := -1.3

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

const JET_SHADER := """
shader_type spatial;
render_mode unshaded, shadows_disabled;
void vertex() {
	float a = atan(VERTEX.z, VERTEX.x);
	VERTEX.xz *= 1.0 + 0.09 * sin(a * 3.0 + UV.y * 14.0 + TIME * 16.0) + 0.05 * sin(UV.y * 30.0 + TIME * 23.0);
}
void fragment() {
	float s = sin(UV.x * 31.4159 + sin(UV.y * 9.0 + TIME * 12.0) * 0.7);
	ALBEDO = mix(vec3(0.42, 0.80, 0.98), vec3(1.0), smoothstep(-0.1, 0.25, s));
}
"""

## Shapes are made once, while a round is loading, so that no scene starts with a stutter.
static var _made := {}

static func prepare(racers: int, crown: bool, crew := 1) -> void:
	var shape := shape_for(racers, crew)
	_stand_mesh(shape.x, shape.y, STEP_Y if crew == 1 else STEP_CREW)
	if crown:
		World.pick("giants", "whale_glad")
		_trophy_mesh()
		_umbrella()
		_ring_mesh(Mats.HOT, RING_R[crew], 0.36)
		for c in RINGS:
			_ring_mesh(c, 0.86, 0.36)

const RINGS := [Mats.EDGE, Mats.YELLOW, Mats.MINT, Mats.PURPLE]

static func _umbrella() -> ArrayMesh:
	if not _made.has("umbrella"):
		_made.umbrella = preload("res://scripts/courses/glide.gd")._brolly(Mats.RED, Color.WHITE)
	return _made.umbrella

var kind := ""
var t := 0.0
var cam: FollowCam
var player: Contestant
var cast: Array = []           # {"c", "m", "home", "out", "at", "bubble", "clip", "swing"}
var me: Dictionary = {}
var kit: Kit
var bubbles_done := 0.0        # when the last bubble has left
var told := false              # the verdict is over: the title may come
var left := 0                  # racers who are still on the stand
var said := {}
var target := Transform3D()
var view := 48.0
# winner
var whale: Node3D
var lids: Array = []
var pad: Node3D
var ring_r := 1.12
var my_spot := Vector2.ZERO
var pad_y := 0.0
var pad_v := 0.0
var jet: MeshInstance3D
var trophy: Node3D
var chute: MeshInstance3D
var caught := false
var aside := 0.0
var spray := 0.0
var friends: Array = []
var pals: Array = []           # partners of the winner, on the back of the whale
var shape := Vector2i.ONE      # rows of the stand, places in a row
var step_y := STEP_Y
var boards: Array = []         # { "crew", "node", "size" }
var centre := Vector3.ZERO     # where the own crew stands

signal verdict                 # stand: every bubble has left. crown, podium: the trophy is in the winner's hands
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
	m.mesh.material_overlay = null          # nothing to find here: no shape through the swim ring
	return m

## Everybody gets their own model back. Safe to call twice.
func end() -> void:
	for a in cast:
		if is_instance_valid(a.c) and is_instance_valid(a.m) and a.m.get_parent() == self:
			remove_child(a.m)
			a.c.add_child(a.m)
			a.m.transform = Transform3D.IDENTITY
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
	# the player's own bubble comes last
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
		var a := {"c": c, "m": m, "home": (spot(i, n) if size == 1 else crew_spot(i / size, i % size, n / size, size)) + Vector3(0, -MascotModel.FEET, 0), "out": not through.has(c), "at": INF, "bubble": null,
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
	if size > 1:
		centre = (crew_spot(0, 0, n / size, size) + crew_spot(0, size - 1, n / size, size)) / 2.0 + Vector3(0, -MascotModel.FEET, 0)
	bubbles_done = VERDICT + (maxf(0.0, out - 1) * pause + 0.9 if out > 0 else -0.6) + (0.45 if me and me.out and gone > 1 else 0.0)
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
	kit._mesh(Mats.rbox(Vector3(wide, 0.62, 0.16), 0.08), Mats.mat(Color("fffaf0"), 0.5), Transform3D(Basis(), at + Vector3(0, y, -0.62)), board)
	kit._mesh(Mats.rbox(Vector3(wide - 0.12, 0.50, 0.2), 0.08), cloth, Transform3D(Basis(), at + Vector3(0, y, -0.62)), board)
	for s in [-1.0, 1.0]:
		kit._mesh(Mats.tube(0.05, 0.05, y + 0.4, 10), Mats.mat(Color("fffaf0"), 0.5), Transform3D(Basis(), at + Vector3(s * (wide * 0.5 - 0.22), y * 0.5 - 0.3, -0.72)), board)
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
	kit._mesh(_stand_mesh(rows, per, step_y), Mats.paint())
	var deck := kit._mesh(Mats.tube(1.0, 1.0, 0.5, 40), Mats.tex_mat(Mats.stripe_tex(Color("ffe9b8"), Color("fff6dc"), 8), 0.5), Transform3D(Basis.from_scale(Vector3(half + 2.2, 1, 3.5 - back * 0.5)), Vector3(0, -0.95, back * 0.5 + 1.0)))
	deck.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for s in [-1.0, 1.0]:
		_palm(Vector3(s * (half + 1.7), -0.8, back * 0.5 + 0.4), s)
		for i in 3:
			kit.balloon(Vector3(s * (half + 3.4 + i * 0.9), 5.6 + (i % 2) * 1.3, back - 1.0 + i * 1.2), [Mats.YELLOW, Mats.EDGE, Mats.MINT, Mats.BLUE][(i + (0 if s < 0 else 2)) % 4])
	var top := on_arc(0, rows - 1, step_y).y + 3.6
	kit.bunting(Vector3(-half - 1.4, top, back - 1.6), Vector3(half + 1.4, top, back - 1.6), 0.9)

static func _stand_mesh(rows: int, per: int, step := STEP_Y) -> ArrayMesh:
	var key := "stand%d,%d,%.1f" % [rows, per, step]
	if _made.has(key):
		return _made[key]
	var half := (per * 0.5 + 0.35) * GAP
	var back := on_arc(0, rows - 1).z
	var cols := [Mats.EDGE, Mats.YELLOW, Mats.BLUE, Mats.MINT]
	var parts := []
	for row in rows:
		# every row is a stack of long striped tubes, the way pool noodles pile up
		for low in row + 1:
			var y := -0.93 - low * step
			var segs := per + 1
			for i in segs:
				var x0 := lerpf(-half, half, i / float(segs))
				var x1 := lerpf(-half, half, (i + 1) / float(segs))
				var col: Color = cols[(row + low) % 4] if i % 2 == 0 else Color("fffaf0")
				parts.append([hose(func(u: float) -> Vector3: return on_arc(lerpf(x0, x1, u), row, step) + Vector3(0, y, 0), 0.95, 4, 22), Transform3D(), col])
				if i == 0:
					parts.append([Mats.ball(0.95, 22), Transform3D(Basis(), on_arc(x0, row, step) + Vector3(0, y, 0)), col])
				if i == segs - 1:
					parts.append([Mats.ball(0.95, 22), Transform3D(Basis(), on_arc(x1, row, step) + Vector3(0, y, 0)), col])
	# a big soft raft under it all
	for i in 26:
		var a := TAU * i / 26.0
		parts.append([Mats.ball(1.15, 14), Transform3D(Basis.from_scale(Vector3(1, 0.7, 1)), Vector3(cos(a) * (half + 2.4), -1.0, sin(a) * (3.6 - back * 0.5) + back * 0.5 + 1.0)), Color.WHITE if i % 2 else Mats.EDGE])
	_made[key] = Mats.toy_mesh(parts)
	return _made[key]

## A piece of inflated tube along a curve (u = 0..1). Pieces that share an end fit together without a seam.
static func hose(path: Callable, r: float, steps := 4, sides := 18) -> ArrayMesh:
	var v := PackedVector3Array()
	var nrm := PackedVector3Array()
	var idx := PackedInt32Array()
	for i in steps + 1:
		var u := i / float(steps)
		var p: Vector3 = path.call(u)
		var dir: Vector3 = (path.call(u + 0.01) - path.call(u - 0.01)).normalized()
		var across := Vector3.UP.cross(dir).normalized()
		var up := dir.cross(across)
		for j in sides:
			var a := TAU * j / sides
			var o := across * cos(a) + up * sin(a)
			v.append(p + o * r)
			nrm.append(o)
			if i < steps:
				var q := i * sides + j
				var w := i * sides + (j + 1) % sides
				idx.append_array([q, w, q + sides, w, w + sides, q + sides])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nrm
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

## An inflatable palm tree made of rings.
func _palm(p: Vector3, s: float) -> void:
	if Mats.world != "lagoon":                       # other places, other plants
		var plant := World.prop("fair", "lolly", Mats.HOT if s > 0 else Mats.BLUE) if Mats.world == "fair" else World.prop("alps", "pine_a")
		plant.transform = World.at(p + Vector3(s * 0.7, -0.3, -0.6), -s * 0.3, 0.36)
		kit.root.add_child(plant)
		return
	var parts := []
	for i in 7:
		parts.append([Mats.ball(0.42 - i * 0.022, 14), Transform3D(Basis.from_scale(Vector3(1, 0.86, 1)), Vector3(s * 0.05 * i * i * 0.35, 0.3 + i * 0.56, 0)), Mats.ORANGE if i % 2 else Mats.YELLOW])
	var head := Vector3(s * 0.05 * 36 * 0.35, 4.2, 0)
	for i in 7:
		var a := TAU * i / 7.0
		parts.append([Mats.ball(0.8, 14), Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.BACK, -0.42) * Basis.from_scale(Vector3(1.35, 0.26, 0.5)), head + Vector3(cos(a) * 0.95, -0.12, -sin(a) * 0.95)), Mats.MINT if i % 2 else Color("3fbf7f")])
	parts.append([Mats.ball(0.28, 10), Transform3D(Basis(), head + Vector3(0.2, -0.3, 0.3)), Mats.HOT])
	parts.append([Mats.ball(0.28, 10), Transform3D(Basis(), head + Vector3(-0.25, -0.32, 0.25)), Mats.HOT])
	kit._mesh(Mats.toy_mesh(parts), Mats.paint(), Transform3D(Basis(), p))

static var _bubble_mat: ShaderMaterial
static var _jet_mat: ShaderMaterial

func _bubble() -> MeshInstance3D:
	if _bubble_mat == null:
		_bubble_mat = ShaderMaterial.new()
		_bubble_mat.shader = Shader.new()
		_bubble_mat.shader.code = BUBBLE_SHADER
	var b := MeshInstance3D.new()
	b.mesh = Mats.ball(1.2, 28)
	b.material_override = _bubble_mat
	b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(b)
	return b

func _tick_stand(dt: float) -> void:
	var cheering := t > bubbles_done
	for a in cast:
		var m: MascotModel = a.m
		var st := {"speed": 0.0, "grounded": true, "state": "normal"}
		var s: float = t - a.at
		if s >= 0.0:
			if a.bubble == null:
				a.bubble = _bubble()
				left -= 1
				var pitch := 0.8 + 0.6 * (1.0 - left / float(cast.size()))
				Sfx.play("pop", null, 0.9 if a == me else 0.6, 0.0, pitch)
				Fx.ring(a.home + Vector3(0, -0.8, 0), Color("dff6ff"), 1.9, 0.3)
				if a == me:
					Sfx.play("ooh", null, 0.7)
			# the bubble closes round the racer, lifts off and is carried away by the wind
			var grow := 1.0 - exp(-s * 9.0) * cos(s * 17.0)
			var up := maxf(0.0, s - 0.35)
			var speed: float = 1.6 if a == me or a.c.is_mate(player) else 2.5
			var rise := speed * (up - 0.8 * (1.0 - exp(-up / 0.8)))
			var ours: bool = a == me or a.c.is_mate(player)
			if ours:
				rise = 7.0 * (1.0 - exp(-rise / 7.0))
			var drift := Vector3(sin(up * 1.3 + a.swing) * 0.35 * minf(1.0, up) + (0.0 if ours else signf(a.home.x + 0.01) * up * 0.35), rise, 0.6 * (1.0 - exp(-up)) if ours else -up * 0.25)
			m.position = a.home + drift
			m.rotation = Vector3(sin(up * 1.1 + a.swing) * 0.16, m.rotation.y * exp(-dt * 2.0), sin(up * 0.9 + a.swing * 2.0) * 0.2)
			a.bubble.position = m.position + Vector3(0, 0.02, 0)
			var wob := 0.05 * exp(-up * 0.7) * sin(s * 12.0)
			a.bubble.scale = Vector3(1.0 + wob, 1.0 - wob, 1.0 + wob) * maxf(0.01, grow)
			st.fidget = "Fall" if s < 0.75 else "Float"
			if rise > 26.0:
				m.visible = false
				a.bubble.visible = false
		elif cheering and not a.out:
			st.fidget = a.clip
			if t > bubbles_done + a.cheer:
				if not a.get("glad", false):
					a.glad = true
					m.happy = m.look.get("cheer", "Victory")
				st = {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": true}
		else:
			st.fidget = a.clip
		m.animate(dt, st)
	for b in boards:
		# a board goes when its crew goes, and in the end only the own one is left
		var gone: bool = cast.any(func(a): return a.out and a.c.crew == b.crew and t > a.at)
		b.size = move_toward(b.size, 0.0 if gone or (t > bubbles_done and b.crew != player.crew) else 1.0, dt * 3.0)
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
		me.m.marker.visible = t > 1.4 and t < bubbles_done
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
			close = _look(at + Vector3(1.5 + sin(t * 0.3) * 0.5, 1.5, 5.8), at + Vector3(0, -0.1, 0))
		else:
			close = _look(me.home + Vector3(sin(t * 0.32) * 1.1, 0.75, 7.6), me.home + Vector3(0, 0.45, 0))
		if centre != Vector3.ZERO:
			# the whole crew in the picture, on the stand or in its bubbles
			var mid: Vector3 = centre + (me.m.position - me.home if me.out else Vector3.ZERO)
			close = _look(mid + Vector3(sin(t * 0.32) * 1.1, 0.95, 9.2), mid + Vector3(0, 0.7, 0))
	if G.calm():
		# reduced motion: two still pictures
		target = all if t < bubbles_done + 0.4 else close
		cam.global_transform = target
		cam.fov = 46.0
		return
	var back := smoothstep(1.35, 2.75, t)
	var on := smoothstep(bubbles_done - (0.4 if me.get("out", false) else -0.1), bubbles_done + 1.5, t)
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
const BACK_Y := 3.05           # top of the whale
const HIGH := 3.6

## Who stands where on the ring of the spout (x, z), the player first; and how big the ring is.
const SPOTS := {1: [Vector2.ZERO], 2: [Vector2(-0.78, 0), Vector2(0.78, 0)], 4: [Vector2(-0.7, 0.4), Vector2(0.7, 0.4), Vector2(-1.85, -0.35), Vector2(1.85, -0.35)]}
const RING_R := {1: 1.12, 2: 1.75, 4: 2.45}

func begin_crown(who: Contestant, finalists: Array, camera: FollowCam) -> void:
	kind = "crown"
	cam = camera
	player = who
	kit = Kit.new(self)
	ring_r = RING_R[1 if who.crew == null else who.crew.members.size()]
	_build_whale()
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
		# the others watch from swim rings
		var m := _borrow(c)
		var s := -1.0 if k % 2 else 1.0
		var i := k / 2
		var p := Vector3(s * [5.3, 7.5, 9.6, 11.6][i], SEA, [5.0, 3.6, 2.7, 0.9][i])
		var ring := kit._mesh(_ring_mesh(RINGS[k % 4], 0.86, 0.36), Mats.paint())
		var a := {"c": c, "m": m, "p": p, "ring": ring, "ph": k * 1.7}
		m.happy = ["Wave", "Victory", "Dance"][k % 3]
		cast.append(a)
		friends.append(a)
		k += 1
	pad_y = BACK_Y
	_tick_crown(0.0)

static func _ring_mesh(col: Color, r: float, thick: float) -> ArrayMesh:
	var key := "ring%s%.2f" % [col.to_html(), r]
	if _made.has(key):
		return _made[key]
	var parts := []
	for i in 8:
		parts.append([hose(func(u: float) -> Vector3: return Vector3(cos(TAU * (i + u) / 8.0) * r, 0, sin(TAU * (i + u) / 8.0) * r), thick, 5, 16), Transform3D(), col if i % 2 else Color("fffaf0")])
	_made[key] = Mats.toy_mesh(parts)
	return _made[key]

const WHALE := Color("4f86ff")

func _build_whale() -> void:
	whale = Node3D.new()
	add_child(whale)
	whale.add_child(World.prop("giants", "whale_glad"))
	for s in [-1.0, 1.0]:
		var lid := kit._mesh(Mats.ball(0.9, 20), Mats.mat(WHALE.darkened(0.12), 0.34), Transform3D(), whale)
		lid.set_meta("s", s)
		lids.append(lid)
	pad = Node3D.new()
	add_child(pad)
	kit._mesh(_ring_mesh(Mats.HOT, ring_r, 0.36), Mats.paint(), Transform3D.IDENTITY, pad)
	kit._mesh(Mats.tube(ring_r - 0.02, ring_r - 0.02, 0.16, 36), Mats.mat(Color("fff6dc")), Transform3D(Basis(), Vector3(0, 0.12, 0)), pad)
	if _jet_mat == null:
		_jet_mat = ShaderMaterial.new()
		_jet_mat.shader = Shader.new()
		_jet_mat.shader.code = JET_SHADER
	var col := CylinderMesh.new()
	col.top_radius = 0.95 * lerpf(1.0, ring_r / 1.12, 0.8)
	col.bottom_radius = 0.72 * lerpf(1.0, ring_r / 1.12, 0.45)
	col.height = 1.0
	col.radial_segments = 24
	col.rings = 14
	col.cap_top = false
	col.cap_bottom = false
	jet = kit._mesh(col, _jet_mat)
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jet.visible = false
	trophy = make_trophy(kit)
	trophy.visible = false
	chute = kit._mesh(_umbrella(), Mats.paint(), Transform3D(Basis(), Vector3(0, 1.35, 0)), trophy)
	for s in [-1.0, 1.0]:
		for i in 3:
			kit.balloon(Vector3(s * (12.0 + i * 2.2), 7.0 + (i % 2) * 2.4, -5.0 - i * 2.0), [Mats.YELLOW, Mats.EDGE, Mats.MINT, Mats.ORANGE][(i + (0 if s < 0 else 1)) % 4])

static func _trophy_mesh() -> Array:
	if _made.has("trophy"):
		return _made.trophy
	var gold := Color("ffc21f")
	var parts := [[Mats.ball(0.34, 20), Transform3D(Basis.from_scale(Vector3(1, 1, 0.62)), Vector3.ZERO), gold]]
	for i in 5:
		var a := TAU * i / 5.0 + PI / 2
		for j in 6:
			var u := j / 5.0
			parts.append([Mats.ball(lerpf(0.235, 0.105, u), 14), Transform3D(Basis.from_scale(Vector3(1, 1, 0.68)), Vector3(cos(a), sin(a), 0) * lerpf(0.2, 0.62, u)), gold.lightened(0.10 * u)])
		for j in 3:
			parts.append([Mats.ball(0.034, 6), Transform3D(Basis(), Vector3(cos(a) * (0.28 + j * 0.12), sin(a) * (0.28 + j * 0.12), 0.155 - j * 0.022)), Color("fff2b8")])
	var face := []
	for s in [-1.0, 1.0]:
		face.append([Mats.ball(0.062, 12), Transform3D(Basis.from_scale(Vector3(0.8, 1.35, 0.6)), Vector3(s * 0.105, 0.05, 0.205)), Color("2a1f4d")])
		face.append([Mats.ball(0.05, 8), Transform3D(Basis.from_scale(Vector3(1.2, 0.7, 0.4)), Vector3(s * 0.19, -0.055, 0.17)), Color("ff8a5c")])
	for i in 7:
		var u := (i - 3) / 3.0
		face.append([Mats.ball(0.017, 6), Transform3D(Basis(), Vector3(u * 0.062, -0.075 + u * u * 0.028, 0.212)), Color("2a1f4d")])
	_made.trophy = [Mats.toy_mesh(parts), Mats.toy_mesh(face)]
	return _made.trophy

## The prize of every show: a chubby golden starfish with a face.
static func make_trophy(k: Kit, parent: Node3D = null) -> Node3D:
	var g := Node3D.new()
	(parent if parent else k.root).add_child(g)
	var body := MeshInstance3D.new()
	body.mesh = _trophy_mesh()[0]
	var m := Mats.paint().duplicate() as StandardMaterial3D
	m.roughness = 0.22
	m.emission_enabled = true
	m.emission = Color("ff9d00")
	m.emission_energy_multiplier = 0.35
	body.material_override = m
	g.add_child(body)
	var f := MeshInstance3D.new()
	f.mesh = _trophy_mesh()[1]
	f.material_override = Mats.paint()
	g.add_child(f)
	return g

## Where the trophy sits while the hands hold it up.
static func over_hands(m: MascotModel) -> Vector3:
	var sk := m.skeleton
	var l := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand.L"))).origin
	var r := (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("hand.R"))).origin
	var h := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("head"))
	var top := h * Vector3(0, 0.42, 0)
	var tall: float = 0.4 if m.hat and m.look.hat != "none" else m.tall
	return Vector3((l.x + r.x) * 0.5, maxf(top.y + 0.44 + tall, maxf(l.y, r.y) + 0.42), (l.z + r.z) * 0.5)

func _tick_crown(dt: float) -> void:
	var sway := Vector3(0, sin(t * 1.3) * 0.16, 0)
	var shiver := smoothstep(ERUPT - 0.7, ERUPT, t) * (1.0 if t < ERUPT else exp(-(t - ERUPT) * 3.0))
	whale.position = sway + Vector3(sin(t * 47.0), sin(t * 53.0), 0) * 0.05 * shiver
	whale.rotation = Vector3(sin(t * 1.1) * 0.02 - 0.05 * shiver, 0, sin(t * 0.8) * 0.025)
	# eyes: a blink now and then, squeezed shut while it blows
	var shut := maxf(shiver, maxf(0.0, 1.0 - absf(fmod(t, 3.1) - 2.0) / 0.09))
	for lid in lids:
		var s: float = lid.get_meta("s")
		lid.transform = Transform3D(Basis.from_scale(Vector3(0.98, lerpf(0.02, 1.2, shut), lerpf(0.8, 1.0, shut))), Vector3(s * 2.74, lerpf(1.1, 0.4, shut), lerpf(3.4, 3.72, shut)))
		lid.visible = shut > 0.02
	# the spout and the ring that dances on it
	var top := BACK_Y + sway.y
	if t >= ERUPT:
		if _once("erupt"):
			Sfx.play("splash", null, 1.0, 0.0, 0.7)
			Sfx.play("whoosh", null, 1.0)
			Sfx.voice("jump", player, 1.0)
			Fx.splash(Vector3(0, BACK_Y, 0.6))
			cam.shake(0.35)
		var want := top + HIGH + sin(t * 2.4) * 0.16
		var h := minf(dt, 0.05)
		pad_v += ((want - pad_y) * 30.0 - pad_v * 5.2) * h
		pad_y += pad_v * h
	else:
		pad_y = top
		pad_v = 0.0
	pad.position = Vector3(0, pad_y, 0)
	pad.rotation = Vector3(sin(t * 3.1) * 0.05, t * 0.25, cos(t * 2.7) * 0.05) * (1.0 if t > ERUPT else 0.0)
	var long := pad_y - top
	jet.visible = long > 0.1
	jet.position = Vector3(0, top + long * 0.5 - 0.1, 0)
	jet.scale = Vector3(1, maxf(0.05, long + 0.2), 1)
	spray -= dt
	if long > 0.4 and spray <= 0.0 and Fx.inst:
		spray = 0.05
		for i in 3:
			var a := randf() * TAU
			var o := Vector3(cos(a), 0, sin(a))
			Fx.inst.spawn(pad.position + o * 1.15 + Vector3(0, -0.45, 0), o * randf_range(1.6, 3.2) + Vector3(0, randf_range(0.6, 2.6), 0), 1.0, randf_range(0.22, 0.4), Color("bdeaff") if i % 2 else Color.WHITE, -11)
	# the winner
	var m: MascotModel = me.m
	m.position = pad.position + pad.basis * Vector3(my_spot.x, 0.2, my_spot.y).rotated(Vector3.UP, -pad.rotation.y) + Vector3(0, -MascotModel.FEET, 0)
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
	# the trophy sails down on a little umbrella
	if t > DROP:
		trophy.visible = true
		var hold := over_hands(m)
		if t < CATCH:
			var k := (t - DROP) / (CATCH - DROP)
			var fall := 1.0 - (1.0 - k) * (1.0 - k) * 0.35 - (1.0 - k) * 0.65
			trophy.global_position = hold + Vector3(sin(t * 3.4) * 0.8 * (1.0 - k), 8.0 * (1.0 - fall), 0)
			trophy.rotation = Vector3(0, 0, sin(t * 3.4 + 0.9) * 0.22 * (1.0 - k))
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
			# the umbrella flies on by itself
			var gone := t - CATCH
			chute.top_level = true
			chute.global_position = hold + Vector3(gone * 1.6 + 0.3, 1.35 + gone * 2.4, -gone * 1.2)
			chute.visible = gone < 4.0
	for a in pals:
		# the partners ride along and bounce for joy
		var since: float = t - CATCH - a.ph * 0.15
		var hop := absf(sin(since * 5.2)) * 0.5 * exp(-since * 0.4) if since > 0.0 and since < 7.0 else 0.0
		a.m.position = pad.position + pad.basis * Vector3(a.at.x, 0.2, a.at.y).rotated(Vector3.UP, -pad.rotation.y) + Vector3(0, hop - MascotModel.FEET, 0)
		a.m.rotation = Vector3(0, -a.at.x * (0.3 if t < CATCH + 1.0 else 0.08), 0)
		a.m.animate(dt, {"speed": 0.0, "grounded": hop < 0.08, "state": "normal", "celebrate": t > CATCH, "fidget": "LookAround" if t < ERUPT else ("Fall" if t < ERUPT + 1.0 else "Reach")})
	for a in friends:
		var y := SEA + 0.25 + sin(t * 1.5 + a.ph) * 0.12
		a.ring.position = Vector3(a.p.x, y, a.p.z)
		a.ring.rotation = Vector3(sin(t * 1.2 + a.ph) * 0.06, a.ph, cos(t * 1.4 + a.ph) * 0.06)
		a.m.position = Vector3(a.p.x, y + 0.42, a.p.z)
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

## Low and wide for the whale and its spout, closer for the trophy, face to face, and now and then back to see it all.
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
	kit._mesh(Mats.tube(1.0, 1.0, 0.5, 48), Mats.tex_mat(Mats.stripe_tex(Color("ffe9b8"), Color("fff6dc"), 8), 0.5), Transform3D(Basis.from_scale(Vector3(9.4, 1, 4.6)), Vector3(0, -0.27, 0.4)))
	kit._mesh(_raft_mesh(9.6, 4.8, col), Mats.paint(), Transform3D(Basis(), Vector3(0, -0.45, 0.4)))
	for i in 3:
		var l := Label3D.new()
		l.text = str(i + 1)
		l.font = UIKit.title_font
		l.font_size = 128
		l.pixel_size = [0.0040, 0.0032, 0.0024][i]
		l.modulate = UIKit.INK
		l.outline_size = 0
		l.position = Vector3(TOPS[i].x, [0.72, 0.46, 0.29][i], 1.285)
		add_child(l)
	for s in [-1.0, 1.0]:
		_palm(Vector3(s * 7.4, -0.2, -2.2), s)
		for i in 4:
			kit.balloon(Vector3(s * (4.6 + i * 1.5), 5.2 + (i % 2) * 1.1, -3.6 + i * 0.5), [col, Color.WHITE, Mats.YELLOW, Mats.EDGE][i])
	kit.bunting(Vector3(-7.4, 5.0, -2.8), Vector3(7.4, 5.0, -2.8), 1.1)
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

static func _raft_mesh(wide: float, deep: float, col: Color) -> ArrayMesh:
	var parts := []
	var n := 40
	for i in n:
		var a := TAU * i / n
		parts.append([Mats.ball(0.72, 14), Transform3D(Basis.from_scale(Vector3(1, 0.8, 1)), Vector3(cos(a) * wide, 0, sin(a) * deep)), Color("fffaf0") if i % 2 else col])
	return Mats.toy_mesh(parts)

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
				var hold := over_hands(m) - Vector3(0, 0.60 if m.look.hat != "none" or m.tall < 0.05 else 0.46, 0)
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
