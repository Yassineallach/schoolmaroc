class_name World
extends Node3D
## The floating islands: walking, looking around, finding altars.

signal pane_wanted(id: String)
signal island_changed(island: int)
signal pane_found(id: String)
signal window_wanted(island: int)

const SPEED := 5.2
const FIND_RANGE := 3.4

var atlas := Atlas.new()
var me := Vector2.ZERO
var island := 0
var active := true  # false while the title or a pane covers the world

var _builder: IslandBuilder
var _lands: Array[MeshInstance3D] = []
var _glass: Array[Node3D] = []
var _bridges: Array[MeshInstance3D] = []
var _figure: Node3D
var _camera: Camera3D
var _marker: MeshInstance3D
var _clouds: MultiMeshInstance3D
var _sun: DirectionalLight3D
var _path := PackedVector2Array()
var _goal := ""
var _yaw := 0.0
var _pitch := 0.72
var _distance := 20.0
var _aside := 1.0  # 1 moves the view so the title has room on the left
var _focus := Vector3.ZERO
var _stride := 0.0
var _facing := 0.0
var _press := Vector2.ZERO
var _dragging := false
var _fingers := {}
var _pinch := 0.0


func _ready() -> void:
	_builder = IslandBuilder.new(atlas)
	_sky()
	for i in Atlas.SPOTS.size():
		var l := _builder.land(i)
		add_child(l)
		_lands.append(l)
		var g := Node3D.new()
		add_child(g)
		_glass.append(g)
	for b in atlas.bridges.size():
		var m := _builder.bridge(b)
		add_child(m)
		_bridges.append(m)
	_figure = IslandBuilder.glazier()
	add_child(_figure)
	_marker = _make_marker()
	add_child(_marker)
	_camera = Camera3D.new()
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.fov = 42
	_camera.far = 160
	add_child(_camera)
	me = atlas.entry(0)
	if Save.player.has("x") and Save.player.has("y"):
		var p := Vector2(float(Save.player.x), float(Save.player.y))
		if atlas.island_at(p) >= 0 and atlas.island_at(p) < Levels.open_count():
			me = p
	refresh()
	_place()
	_focus = _figure.position
	_look(1.0)


func _sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var m := ProceduralSkyMaterial.new()
	m.sky_top_color = Color("35566b")
	m.sky_horizon_color = Color("e6c9a0")
	m.ground_horizon_color = Color("e6c9a0")
	m.ground_bottom_color = Color("7f97a3")
	m.sky_curve = 0.2
	m.ground_curve = 0.12
	m.sun_angle_max = 1.0
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9bccb")
	env.ambient_light_energy = 0.5
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_light_color = Color("b9bfb6")
	env.fog_depth_begin = 24
	env.fog_depth_end = 95
	env.fog_sky_affect = 0.0
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.78, 0.75, 0)
	sun.light_color = Color("ffdcae")
	sun.light_energy = 0.92
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42
	sun.shadow_opacity = 0.72
	add_child(sun)
	_sun = sun

	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var kit := MeshKit.new()
	for k in 4:
		kit.blob(Vector3(k * 1.3 - 2, rng.randf_range(-0.1, 0.2), rng.randf_range(-0.4, 0.4)), Vector3(1.3, 0.42, 0.9), Color("b3b8b6"), rng, 0.1)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = kit.build()
	mm.instance_count = 170
	for k in mm.instance_count:
		var size := rng.randf_range(1.2, 3.6)
		var at := Vector3(rng.randf_range(-80, 80), rng.randf_range(-19, -8), rng.randf_range(-165, 22))
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)).scaled(Vector3.ONE * size), at))
	_clouds = MultiMeshInstance3D.new()
	_clouds.multimesh = mm
	_clouds.material_override = IslandBuilder.glow_material()
	_clouds.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_clouds)


func _make_marker() -> MeshInstance3D:
	var kit := MeshKit.new()
	var ring := MeshKit.ring(12)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var lo := Color(1.0, 0.68, 0.25, 0.6)
		var hi := Color(lo, 0.0)
		var pts: Array = [[Vector3(a.x, 0, a.y), lo], [Vector3(b.x, 0, b.y), lo], [Vector3(b.x, 2.6, b.y), hi], [Vector3(a.x, 2.6, a.y), hi]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			kit._verts.append(pts[k][0])
			kit._normals.append(Vector3.UP)
			kit._colours.append(pts[k][1])
	var m := kit.node()
	m.material_override = IslandBuilder.beam_material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func set_quality(q: String) -> void:
	var port := get_viewport()
	port.scaling_3d_scale = 0.6 if q == "battery" else 1.0
	port.msaa_3d = {"battery": Viewport.MSAA_DISABLED, "balanced": Viewport.MSAA_2X, "best": Viewport.MSAA_4X}[q]
	_sun.shadow_enabled = q != "battery"


## Rebuilds everything that depends on progress.
func refresh() -> void:
	var open := Levels.open_count()
	atlas.set_open(open)
	for b in _bridges.size():
		_bridges[b].visible = b + 1 < open
	for i in _lands.size():
		var state := Levels.window_state(i)
		var restored := state in ["restored", "silver", "gold"]
		(_lands[i].material_override as StandardMaterial3D).albedo_color = Color.WHITE if restored else Color(0.74, 0.79, 0.85)
		_build_glass(i)
	var next := Levels.next_id()
	_marker.visible = next != ""
	if next:
		var p: Vector2 = atlas.altars[next]
		_marker.position = Vector3(p.x, atlas.height(p) + 1.35, p.y)


func _build_glass(i: int) -> void:
	Kit.clear(_glass[i])
	var h: float = Atlas.SPOTS[i].h
	var kit := MeshKit.new()
	var ids := Levels.visible_ids(i)
	for id: String in Levels.by_island[i]:
		var hidden: bool = Levels.panes[id].hidden
		var done := Save.is_solved(id)
		var p: Vector2 = atlas.altars[id]
		var c := Color("39454f")
		if done:
			c = Color("ffcf6b") if hidden else Kit.GLASS[ids.find(id) % Kit.GLASS.size()].lightened(0.12)
		_tile(kit, Vector3(p.x, h + 0.9, p.y), c, done)
	var at := Vector3(atlas.windows[i].x, h, atlas.windows[i].y)
	var shards := IslandBuilder.shards(i)
	var pool := MeshKit.new()
	var lit := 0
	for k in shards.size():
		var shard: PackedVector2Array = shards[k]
		var done := Save.is_solved(ids[k])
		var c := Kit.GLASS[(k * 3 + i) % Kit.GLASS.size()].lightened(0.1) if done else Color("2f3a43").lightened(0.03 * (k % 3))
		var mid := Vector2.ZERO
		for q in shard:
			mid += q / shard.size()
		var pts: Array[Vector3] = []
		for q in shard:
			var v := q.lerp(mid, 0.0) + (mid - q).normalized() * 0.05
			pts.append(at + Vector3(v.x, v.y, 0.02))
		var n := pts.size()
		for j in n / 2 - 1:
			kit.quad(pts[j], pts[n - 1 - j], pts[n - 2 - j], pts[j + 1], c.lightened(0.05 * (j % 2)))
		if done:
			lit += 1
			for j in n / 2 - 1:
				var fall: Array[Vector3] = []
				for q: Vector3 in [pts[j], pts[n - 1 - j], pts[n - 2 - j], pts[j + 1]]:
					fall.append(Vector3(q.x + (q.y - h) * 0.22, h + 0.03, at.z + 0.7 + (q.y - h) * 0.72))
				pool.quad(fall[0], fall[1], fall[2], fall[3], Color(c, 0.34))
	# The lead behind the shards shows through the gaps between them.
	var lead := MeshKit.new()
	var s := IslandBuilder.window_size(i)
	for k in 12:
		var v0 := k / 12.0
		var v1 := (k + 1) / 12.0
		var a := IslandBuilder.arch(v0) * s.x
		var b := IslandBuilder.arch(v1) * s.x
		var y0 := 0.35 + v0 * s.y
		var y1 := 0.35 + v1 * s.y
		lead.quad(at + Vector3(-a, y0, 0), at + Vector3(a, y0, 0), at + Vector3(b, y1, 0), at + Vector3(-b, y1, 0), Color("14181c"))
	for part: Array in [[kit, IslandBuilder.glow_material()], [lead, IslandBuilder.glow_material()]]:
		var m: MeshInstance3D = part[0].node()
		m.material_override = part[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glass[i].add_child(m)
	if lit:
		var m := pool.node()
		m.material_override = IslandBuilder.beam_material()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glass[i].add_child(m)


## The small pane lying on an altar, tilted towards the path. A solved one is
## divided by lead, an unsolved one is a blank sheet.
func _tile(kit: MeshKit, at: Vector3, c: Color, done: bool) -> void:
	var tilt := Basis(Vector3.RIGHT, 0.6)
	var put := func(x0: float, y0: float, x1: float, y1: float, z: float, colour: Color) -> void:
		var p: Array[Vector3] = []
		for q in [Vector3(x0, z, y1), Vector3(x0, z, y0), Vector3(x1, z, y0), Vector3(x1, z, y1)]:
			p.append(at + tilt * q + Vector3(0, 0.2, 0))
		kit.quad(p[0], p[1], p[2], p[3], colour)
	put.call(-0.47, -0.4, 0.47, 0.4, 0.0, Color("14181c"))
	if done:
		put.call(-0.41, -0.34, -0.03, 0.06, 0.02, c)
		put.call(0.03, -0.34, 0.41, -0.08, 0.02, c.lightened(0.25))
		put.call(0.03, -0.02, 0.41, 0.34, 0.02, c.darkened(0.12))
		put.call(-0.41, 0.12, -0.03, 0.34, 0.02, c.lightened(0.12))
	else:
		put.call(-0.41, -0.34, 0.41, 0.34, 0.02, c)


## Builds a newly opened bridge plank by plank while the camera watches.
func reveal_bridge(b: int) -> void:
	var m := _bridges[b]
	m.visible = true
	Sound.play("bridge")
	var secs := Kit.motion(1.6)
	if secs == 0:
		return
	var box := m.mesh.get_aabb()
	m.scale = Vector3(1, 0.02, 1)
	m.position.y = -3
	var t := create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	t.tween_property(m, "scale:y", 1.0, secs)
	t.tween_property(m, "position:y", 0.0, secs)
	var look := box.get_center()
	t.tween_property(self, "_focus", Vector3(look.x, atlas.height(me), look.z), 0.7)


func _process(dt: float) -> void:
	if not visible:
		return
	if not Save.settings.reduced_motion:
		_clouds.position.x = sin(Time.get_ticks_msec() * 0.00004) * 6
	if active:
		_steer(dt)
	_look(1.0 - exp(-dt * 5))


func _steer(dt: float) -> void:
	var push := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if get_viewport().gui_get_focus_owner() is Button:
		push = Vector2.ZERO
	var before := me
	if push.length() > 0.2:
		_path.clear()
		_goal = ""
		var step := push.rotated(-_yaw) * SPEED * dt
		for part in [step, Vector2(step.x, 0), Vector2(0, step.y)]:
			if atlas.can_stand(me + part):
				me += part
				break
	else:
		var left := SPEED * dt
		while not _path.is_empty() and left > 0:
			var d := me.distance_to(_path[0])
			if d <= left:
				me = _path[0]
				_path.remove_at(0)
				left -= d
			else:
				me = me.move_toward(_path[0], left)
				left = 0
		if _path.is_empty() and _goal != "" and me.distance_to(atlas.altars[_goal]) < 2.2:
			var id := _goal
			_goal = ""
			_turn_to(atlas.altars[id] - me)
			pane_wanted.emit(id)
	if me != before:
		_turn_to(me - before)
		_stride += me.distance_to(before)
		if _stride > 0.75:
			_stride = 0
			Sound.play("step")
		_notice()
	_place()
	var lean := 0.0 if me == before or Save.settings.reduced_motion else absf(sin(_stride / 0.75 * PI)) * 0.09
	_figure.position.y += lean
	_figure.rotation.y = lerp_angle(_figure.rotation.y, _facing, minf(1, dt * 12))


func _turn_to(dir: Vector2) -> void:
	if dir.length() > 0.0001:
		_facing = PI / 2 - dir.angle()


func _place() -> void:
	var h := atlas.height(me)
	_figure.position = Vector3(me.x, h if h > -INF else 0.0, me.y)
	var now := atlas.island_at(me)
	if now >= 0 and now != island:
		island = now
		island_changed.emit(island)


func _notice() -> void:
	for id: String in Levels.hidden_ids(island):
		if not Save.found.has(id) and me.distance_to(atlas.altars[id]) < FIND_RANGE:
			Save.found[id] = true
			pane_found.emit(id)


func _look(k: float) -> void:
	var lead := Vector3(0, 0.6, -3.2).rotated(Vector3.UP, _yaw)
	_focus = _focus.lerp(_figure.position + lead, k)
	var back := Vector3(0, sin(_pitch), cos(_pitch)).rotated(Vector3.UP, _yaw)
	_aside = lerpf(_aside, 0.0 if active else 1.0, k)
	_camera.h_offset = -_aside * _distance * 0.27
	_camera.position = _focus + back * _distance
	_camera.look_at(_focus)


## Called with touches that no button used.
func touch(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			_fingers[event.index] = event.position
		else:
			_fingers.erase(event.index)
		_pinch = _spread()
	elif event is InputEventScreenDrag:
		_fingers[event.index] = event.position
		if _fingers.size() == 2:
			var now := _spread()
			if _pinch > 0 and now > 0:
				_zoom(_pinch / now)
			_pinch = now
			_dragging = true
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom(0.92)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom(1.08)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_press = event.position
				_dragging = false
			elif not _dragging:
				_tap(event.position)
	elif event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		if not _dragging and event.position.distance_to(_press) > 24:
			_dragging = true
		if _dragging and _fingers.size() < 2:
			_yaw -= event.relative.x * 0.005
			_pitch = clampf(_pitch + event.relative.y * 0.003, 0.5, 1.2)


func _spread() -> float:
	if _fingers.size() != 2:
		return 0.0
	var p := _fingers.values()
	return (p[0] as Vector2).distance_to(p[1])


func _zoom(k: float) -> void:
	_distance = clampf(_distance * k, 9, 30)


func view() -> Transform3D:
	return _camera.global_transform


## Altars on screen, hidden ones only once found: id, the point above it, and how far it is.
func altars_in_view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in Levels.open_count():
		for id: String in Levels.by_island[i]:
			if Levels.panes[id].hidden and not Save.found.has(id):
				continue
			var p: Vector2 = atlas.altars[id]
			var spot := Vector3(p.x, Atlas.SPOTS[i].h + 2.1, p.y)
			var far := _camera.position.distance_to(spot)
			if far < 40 and not _camera.is_position_behind(spot):
				out.append({"id": id, "at": _camera.unproject_position(spot), "far": far})
	return out


## The altar a finger points at, by its glass or by the badge above it.
func altar_at(at: Vector2) -> String:
	var best := ""
	var near := 62.0
	for i in Levels.open_count():
		for id: String in Levels.by_island[i]:
			var p: Vector2 = atlas.altars[id]
			for high: float in [0.8, 2.1]:
				var spot := Vector3(p.x, Atlas.SPOTS[i].h + high, p.y)
				if _camera.is_position_behind(spot) or _camera.position.distance_to(spot) > 45:
					continue
				var d := _camera.unproject_position(spot).distance_to(at)
				if d < near and (high < 1 or not Levels.panes[id].hidden or Save.found.has(id)):
					near = d
					best = id
	return best


## The island whose great window a finger points at, or -1.
func window_at(at: Vector2) -> int:
	for i in Levels.open_count():
		var s := IslandBuilder.window_size(i)
		var foot := Vector3(atlas.windows[i].x, Atlas.SPOTS[i].h + 0.35, atlas.windows[i].y)
		var lo := foot - Vector3(s.x, 0, 0)
		var hi := foot + Vector3(s.x, s.y, 0)
		if _camera.is_position_behind(lo) or _camera.is_position_behind(hi) or _camera.position.distance_to(foot) > 45:
			continue
		if Rect2(_camera.unproject_position(lo), Vector2.ZERO).expand(_camera.unproject_position(hi)).has_point(at):
			return i
	return -1


func _tap(at: Vector2) -> void:
	var best := altar_at(at)
	if best:
		go_to(best)
		return
	var window := window_at(at)
	if window >= 0:
		window_wanted.emit(window)
		return
	var from := _camera.project_ray_origin(at)
	var dir := _camera.project_ray_normal(at)
	for k in 500:
		var p := from + dir * (4 + k * 0.12)
		var ground := atlas.height(Vector2(p.x, p.z))
		if p.y <= ground:
			_goal = ""
			_path = atlas.route(me, Vector2(p.x, p.z))
			return


## Walks to an altar and opens it on arrival. Long trips start closer by.
func go_to(id: String) -> void:
	var target: Vector2 = atlas.altars[id]
	var where: int = Levels.panes[id].island
	if where != atlas.island_at(me):
		me = atlas.entry(where)
		_place()
		_focus = _figure.position
	_goal = id
	_path = atlas.route(me, target + Vector2(0, 1.1))


func stand_by(id: String) -> void:
	var target: Vector2 = atlas.altars[id]
	var path := atlas.route(atlas.entry(Levels.panes[id].island), target + Vector2(0, 1.1))
	if not path.is_empty():
		me = path[-1]
	_path.clear()
	_goal = ""
	_place()
	_turn_to(target - me)
	_figure.rotation.y = _facing
	_focus = _figure.position


## The closest altar within reach, for keyboards.
func nearest_altar() -> String:
	var best := ""
	var near := 2.4
	for id: String in Levels.by_island[island]:
		var d := me.distance_to(atlas.altars[id])
		if d < near:
			near = d
			best = id
	return best
