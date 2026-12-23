class_name World
extends Node3D
## The floating islands: walking, looking around, finding altars. Only the islands around
## the player exist. The others are built when they come near and dropped again behind.

signal pane_wanted(id: String)
signal island_changed(island: int)
signal pane_found(id: String)
signal window_wanted(island: int)

const SPEED := 5.2
const FIND_RANGE := 3.4
const CLOUDS := 183.0  # how far the field of clouds reaches
const SIGHT := 2  # islands to be seen before and behind the player
const SLICE := 5000  # microseconds in a frame for building what comes near

var atlas := Atlas.new()
var me := Vector2.ZERO
var island := 0
var active := true  # false while the title or a pane covers the world
var beside := true  # the title needs room on the left
var steady := false  # the picture holds still under a finger that ended a celebration
var show_: Show

var _builder: IslandBuilder
var _lands := {}  # island -> its ground and all that stands on it
var _glass := {}  # island -> its panes
var _bridges := {}  # island -> the bridge that leads on from it
var _mist := {}  # island -> the cloud over it while it is closed
var _daylight := {}
var _open := 1
var _building := -1
var _dim := -1  # see refresh()
var _misty := -1
var _figure: Node3D
var _moves: AnimationPlayer
var _sea: ShaderMaterial
var _water: MeshInstance3D
var _cloud: ShaderMaterial
var _pane: ShaderMaterial
var _spent := 0.0
var _frames := 0
var _camera: Camera3D
var _marker: MeshInstance3D
var _ring: MeshInstance3D  # where the last tap sent the player
var _ring_tween: Tween
var _dust: CPUParticles3D
var _pace := 0.0  # share of full speed
var _hop := INF  # seconds since a jump for joy
var _clouds: MultiMeshInstance3D
var _puff_places: Array[Transform3D] = []
var _heaven: ProceduralSkyMaterial
var _air: Environment
var _weather := {}
var _held: Array[String] = []  # panes still on their way to the window
var _watch := Vector3.ZERO  # something else than the player to look at
var _watching := false
var _step_back := 0.0  # how much farther away the camera stands meanwhile
var _back := 0.0
var painted := true  # soft light and tinted shadows instead of flat steps
var _dive := 0.0  # 1 with the camera right over an altar
var _dive_to := Vector3.ZERO
var _dive_tween: Tween
var _beam: Tween
var _sun: DirectionalLight3D
var _path := PackedVector2Array()
var _goal := ""
var _yaw := 0.0
var _pitch := 0.72
var _distance := 22.0
var _aside := 1.0
var _focus := Vector3.ZERO
var _stride := 0.0
var _facing := 0.0
var _press := Vector2.ZERO
var _dragging := false
var _fingers := {}
var _pinch := 0.0


func _ready() -> void:
	_builder = IslandBuilder.new(atlas)
	_pane = _builder.models.material("pane")
	_sky()
	_figure = _builder.glazier()
	add_child(_figure)
	_moves = _figure.find_child("AnimationPlayer", true, false)
	for id in _moves.get_animation_list():
		_moves.get_animation(id).loop_mode = Animation.LOOP_LINEAR
	_moves.play("Idle")
	_marker = _make_marker()
	add_child(_marker)
	_ring = _make_ring()
	add_child(_ring)
	_dust = _make_dust()
	add_child(_dust)
	show_ = Show.new(self)
	add_child(show_)
	_camera = Camera3D.new()
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.fov = 42
	_camera.far = 160
	add_child(_camera)
	me = atlas.entry(0)
	if Save.player.get("x") is float and Save.player.get("y") is float:
		var p := Vector2(Save.player.x, Save.player.y)
		if atlas.island_at(p) >= 0 and atlas.island_at(p) < Levels.open_count():
			me = p
	island = atlas.island_at(me)
	need(island)
	need(mini(island + 1, Atlas.SPOTS.size() - 1))
	refresh()
	_arrive(false)
	if not atlas.can_stand(me):
		me = atlas.entry(island)
	_place()
	_focus = _figure.position
	_look(1.0)


func _sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var m := ProceduralSkyMaterial.new()
	_heaven = m
	_air = env
	m.sky_curve = 0.2
	m.ground_curve = 0.12
	m.sun_angle_max = 1.0
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 24
	env.fog_depth_end = 95
	env.fog_sky_affect = 0.0
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.78, 0.75, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42
	sun.shadow_opacity = 1.0
	add_child(sun)
	_sun = sun

	_sea = _builder.models.material("sea", {"noise": _builder.models.picture("noise")})
	var sea := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(420, 420)
	sea.mesh = plane
	sea.material_override = _sea
	add_child(sea)
	_water = sea

	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	_cloud = _builder.models.material("cloud", {"skin": _builder.models.picture("cloud")})
	for k in 90:
		var wide := rng.randf_range(7, 17)
		_puff_places.append(Transform3D(Basis.from_scale(Vector3(wide, wide * 0.55, 1)), Vector3(rng.randf_range(-70, 70), rng.randf_range(-19, -10), rng.randf_range(-CLOUDS, 0))))
	_clouds = _puffs(_puff_places, _cloud)
	add_child(_clouds)


## The same clouds lie around every island, moved along by whole fields of them.
func _spread_clouds() -> void:
	var near := me.y + 18
	var places: Array[Transform3D] = []
	for t in _puff_places:
		t.origin.z = near - fposmod(near - t.origin.z, CLOUDS)
		places.append(t)
	places.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.z < b.origin.z)
	for k in places.size():
		_clouds.multimesh.set_instance_transform(k, places[k])


## Another chapter has another sky.
func _change_weather(slowly: bool) -> void:
	var from := _weather
	var to := Isles.sky(island)
	if from == to:
		return
	_weather = to
	if from.is_empty():
		from = to
	var blend := func(k: float) -> void:
		var tint := func(key: String) -> Color: return Color(from[key]).lerp(Color(to[key]), k)
		_heaven.sky_top_color = tint.call("top")
		_heaven.sky_horizon_color = tint.call("low")
		_heaven.ground_horizon_color = tint.call("haze")
		_heaven.ground_bottom_color = tint.call("haze")
		_air.fog_light_color = tint.call("haze")
		_air.ambient_light_color = tint.call("fill")
		_air.ambient_light_energy = lerpf(from.soft, to.soft, k)
		_sun.light_color = tint.call("sun")
		_sun.light_energy = lerpf(from.bright, to.bright, k)
	if slowly:
		Motion.play(self, "weather", blend)
	else:
		blend.call(1.0)


## Builds an island at once, for when the player is about to see it.
func need(i: int) -> void:
	while not _lands.has(i):
		_builder.hurry()
		if _building < 0:
			_build(i)


func _build(i: int) -> void:
	_building = i
	var l: Node3D = await _builder.land(i)
	_building = -1
	add_child(l)
	_lands[i] = l
	_glass[i] = Node3D.new()
	add_child(_glass[i])
	_mist[i] = _make_mist(i)
	add_child(_mist[i])
	if i < atlas.bridges.size():
		_bridges[i] = _builder.bridge(i)
		add_child(_bridges[i])
	_thin_out(l)
	_dress(i)


## Goes on building the closest island that is missing, and drops one that is out of sight.
func _keep_up() -> void:
	_builder.work(SLICE)
	if _building >= 0:
		return
	for i: int in _lands.keys():
		if absi(i - island) > SIGHT + 1:
			for part: Dictionary in [_lands, _glass, _mist, _bridges]:
				if part.has(i):
					part[i].queue_free()
					part.erase(i)
			_builder.forget(i)
			return
	for d: int in [0, 1, -1, 2, -2]:
		var i := island + d
		if i >= 0 and i < Atlas.SPOTS.size() and not _lands.has(i):
			_build(i)
			return


## What changes when the player sets foot on another island.
func _arrive(slowly := true) -> void:
	Sound.chapter(Isles.chapter(island))
	atlas.stand_on(island, _open)
	_water.position = Vector3(0, -24, me.y - 70)
	_spread_clouds()
	_change_weather(slowly)


## Painted clouds, the farthest first so that nearer ones cover them.
func _puffs(places: Array[Transform3D], m: ShaderMaterial) -> MultiMeshInstance3D:
	places.sort_custom(func(a: Transform3D, b: Transform3D) -> bool: return a.origin.z < b.origin.z)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = QuadMesh.new()
	mm.instance_count = places.size()
	for k in places.size():
		mm.set_instance_transform(k, places[k])
		mm.set_instance_custom_data(k, Color(fposmod(k * 0.37, 1.0), 0, 0))
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.material_override = m
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


## Low cloud over an island that cannot be reached yet.
func _make_mist(i: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + i
	var places: Array[Transform3D] = []
	var count := int(Atlas.SPOTS[i].r * 4.2)
	for k in count:
		var way := Vector2.from_angle(k * 2.4) * sqrt(float(k) / count) * float(Atlas.SPOTS[i].r) * 1.02
		var wide := rng.randf_range(6.0, 10.0)
		places.append(Transform3D(Basis.from_scale(Vector3(wide, wide * 0.6, 1)), Vector3(way.x, rng.randf_range(0.6, 3.2), way.y)))
	return _puffs(places, _builder.models.material("cloud", {"skin": _builder.models.picture("cloud")}))


func _make_marker() -> MeshInstance3D:
	var kit := MeshKit.new()
	var ring := MeshKit.ring(12)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		var lo := Color(1, 1, 1, 0.95)
		var hi := Color(lo, 0.0)
		var pts: Array = [[Vector3(a.x, 0, a.y), lo], [Vector3(b.x, 0, b.y), lo], [Vector3(b.x, 2.6, b.y), hi], [Vector3(a.x, 2.6, a.y), hi]]
		for k: int in [0, 1, 2, 0, 2, 3]:
			kit.point(pts[k][0], Vector3(pts[k][0].x, 0, pts[k][0].z).normalized(), pts[k][1])
	var m := kit.node(_builder.models.material("beam"))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func _make_ring() -> MeshInstance3D:
	var kit := MeshKit.new()
	var ring := MeshKit.ring(28)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		kit.quad(Vector3(a.x, 0, a.y) * 0.72, Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, 0, b.y) * 0.72, Kit.IVORY)
	var m := IslandBuilder.glow_material()
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.disable_fog = true
	var out := kit.node(m)
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	out.visible = false
	return out


## Shows where the player is sent: a ring that spreads on the ground.
func _point_to(at: Vector2, wide := 1.25) -> void:
	if _ring_tween:
		_ring_tween.kill()
	var h := atlas.height(at)
	if h == -INF:
		return
	_ring.position = Vector3(at.x, h + 0.09, at.y)
	_ring_tween = Motion.play(self, "ring", func(k: float) -> void:
		_ring.visible = k < 1.0
		_ring.scale = Vector3.ONE * wide * lerpf(0.25, 1.0, k)
		(_ring.material_override as StandardMaterial3D).albedo_color.a = 1.0 - k * k * k)


## Little clouds behind the feet.
func _make_dust() -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.11
	ball.height = 0.2
	ball.radial_segments = 8
	ball.rings = 4
	var m := IslandBuilder.glow_material()
	m.albedo_color = Color("d8cba9b0")
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material = m
	p.mesh = ball
	p.amount = 14
	p.lifetime = 0.5
	p.randomness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.7
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 50
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, -0.6, 0)
	p.scale_amount_curve = Show._dying()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## The glazier jumps for joy, facing what there is to be glad about.
func hop(at: Vector3) -> void:
	if Motion.still() or not _path.is_empty():
		return
	_turn_to(Vector2(at.x, at.z) - me)
	_hop = 0.0
	Sound.play("leap")


## Crouches, flies and lands. Returns the height and how far the body is stretched.
func _leap() -> Vector2:
	var k := Motion.at("hop", _hop)
	if k >= 1.0:
		return Vector2(0, 1)
	if k < 0.15:
		return Vector2(0, 1.0 - 0.18 * sin(k / 0.15 * PI / 2))
	if k < 0.8:
		var t := (k - 0.15) / 0.65
		return Vector2(3.4 * t * (1.0 - t), lerpf(1.12, 1.0, t))
	return Vector2(0, 1.0 - 0.16 * sin((k - 0.8) / 0.2 * PI))


func set_quality(q: String) -> void:
	painted = Save.settings.island_look == "painted"
	RenderingServer.global_shader_parameter_set("painted_look", 1.0 if painted else 0.0)
	_builder.set_wind(0.0 if Motion.still() else 1.0)
	_sea.set_shader_parameter("drift", 0.0 if Motion.still() else 1.0)
	var port := get_viewport()
	port.scaling_3d_scale = 0.6 if q == "battery" else 1.0
	port.msaa_3d = {"battery": Viewport.MSAA_DISABLED, "balanced": Viewport.MSAA_2X, "best": Viewport.MSAA_4X}[q]
	_sun.shadow_enabled = q != "battery"
	for i: int in _lands:
		_thin_out(_lands[i])


## Less grass to save the battery.
func _thin_out(l: Node3D) -> void:
	for m: Node in l.get_children():
		if m.is_in_group("scatter"):
			m.multimesh.visible_instance_count = m.multimesh.instance_count / 3 if Save.settings.quality == "battery" else -1


## Rebuilds everything that depends on progress. What a celebration is about to show stays
## as it was: "held" panes are not in their window yet, "dim" has no daylight and "misty"
## is still covered.
func refresh(held: Array[String] = [], dim := -1, misty := -1) -> void:
	_held = held.duplicate()
	_dim = dim
	_misty = misty
	_open = Levels.open_count()
	atlas.stand_on(island, _open)
	for i: int in _lands:
		_dress(i)
	_move_beam(held[-1] if not held.is_empty() else "")


func _dress(i: int) -> void:
	set_daylight(i, 1.0 if Levels.stage(i) > 0 and i != _dim else 0.0)
	_build_glass(i)
	lift_mist(1.0 if i < _open and i != _misty else 0.0, i)
	if _bridges.has(i):
		_show_bridge(1.0 if i + 1 < _open and i + 1 != _misty else 0.0, i)


## The beam sinks into the altar of a pane that is done and rises over the next one.
func _move_beam(from: String) -> void:
	if _beam:
		_beam.kill()
	var next := Levels.next_id()
	var rise := func(k: float) -> void:
		_marker.visible = next != "" and k > 0
		_marker.scale.y = maxf(0.01, k)
	if from == "" or Motion.still():
		_beam_over(next)
		rise.call(1.0)
		return
	_beam_over(from)
	_marker.visible = true
	_beam = create_tween()
	Motion.add(_beam, "beam", func(k: float) -> void: _marker.scale.y = maxf(0.01, 1.0 - k))
	_beam.tween_callback(_beam_over.bind(next))
	Motion.add(_beam, "beam", rise)


func _beam_over(id: String) -> void:
	if id:
		var p: Vector2 = atlas.altar(id)
		_marker.position = Vector3(p.x, atlas.height(p) + 1.35, p.y)


## Colours are grey until the great window of an island shines.
func set_daylight(i: int, k: float) -> void:
	if not _builder.mats.has(i):
		return
	_daylight[i] = k
	for m: ShaderMaterial in _builder.mats[i].values():
		m.set_shader_parameter("day", k)


func lay_wave(i: int, m: ShaderMaterial) -> void:
	var own: Dictionary = _builder.mats[i]
	for each: ShaderMaterial in [own.ground, own.ink, own.cliff.next_pass]:
		each.next_pass = m


## Uncovers an island, and builds the bridge that leads to it.
func lift_mist(k: float, i: int) -> void:
	if _mist.has(i):
		_mist[i].visible = k < 1
		(_mist[i].material_override as ShaderMaterial).set_shader_parameter("show", 1.0 - k)
		_mist[i].position = Vector3(Atlas.SPOTS[i].at.x, Atlas.SPOTS[i].h + k * 3.0, Atlas.SPOTS[i].at.y)
		_mist[i].scale = Vector3(1 + 0.35 * k, 1, 1 + 0.35 * k)
	if _bridges.has(i - 1):
		_show_bridge(k, i - 1)


func _show_bridge(k: float, b: int) -> void:
	_bridges[b].visible = k > 0
	_builder.lay_bridge(k, b)


## Whether an island stands close enough to look at.
func near(i: int) -> bool:
	return _lands.has(i) and absi(i - island) <= 1


func window_middle(i: int) -> Vector3:
	return Vector3(atlas.windows[i].x, atlas.sill(i) + 0.35 + IslandBuilder.window_size(i).y * 0.46, atlas.windows[i].y)


func over_bridge(b: int) -> Vector3:
	var mid: Vector2 = (atlas.bridges[b][0] + atlas.bridges[b][1]) / 2
	return Vector3(mid.x, atlas.bridge_height(b, mid), mid.y)


func altar_glass(id: String) -> Transform3D:
	var p: Vector2 = atlas.altar(id)
	return Transform3D(Basis.IDENTITY, Vector3(p.x, atlas.height(p) + 1.1, p.y))


## Upright in the window and as large as the shard. A hidden pane has none, so it melts
## into the middle.
func shard_place(id: String) -> Transform3D:
	var i: int = Levels.panes[id].island
	var k := Levels.visible_ids(i).find(id)
	var up := Basis(Vector3.RIGHT, PI / 2 - 0.6)
	if k < 0:
		return Transform3D(up.scaled(Vector3.ONE * 0.3), window_middle(i) + Vector3(0, 0, 0.15))
	var shard: PackedVector2Array = IslandBuilder.shards(i)[k]
	var box := Rect2(shard[0], Vector2.ZERO)
	for q in shard:
		box = box.expand(q)
	var mid := box.get_center()
	return Transform3D(up.scaled(Vector3(box.size.x / 0.94, box.size.y / 0.8, 1) * 0.8),
			Vector3(atlas.windows[i].x + mid.x, atlas.sill(i) + mid.y, atlas.windows[i].y + 0.12))


func loose_pane(id: String) -> MeshInstance3D:
	var kit := MeshKit.new()
	_tile(kit, Vector3(0, -0.2, 0), _pane_colour(id), true)
	var m := kit.node()
	m.material_override = _pane
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func set_shard(id: String) -> void:
	_held.erase(id)
	if _glass.has(Levels.panes[id].island):
		_build_glass(Levels.panes[id].island)


func _pane_colour(id: String) -> Color:
	var i: int = Levels.panes[id].island
	var k := Levels.visible_ids(i).find(id)
	return Color("ffcf6b") if k < 0 else Kit.glass((k * 3 + i) % Kit.GLASSES).lightened(0.1)


func _build_glass(i: int) -> void:
	Kit.clear(_glass[i])
	var h := atlas.sill(i)
	var kit := MeshKit.new()
	var ids := Levels.visible_ids(i)
	for id: String in Levels.by_island[i]:
		var done := Save.is_solved(id)
		var p: Vector2 = atlas.altar(id)
		var c := Color("39454f")
		if done:
			c = _pane_colour(id)
		_tile(kit, Vector3(p.x, atlas.height(p) + 0.9, p.y), c, done)
	var at := Vector3(atlas.windows[i].x, h, atlas.windows[i].y)
	var shards := IslandBuilder.shards(i)
	var pool := MeshKit.new()
	var lit := 0
	for k in shards.size():
		var shard: PackedVector2Array = shards[k]
		var done := Save.is_solved(ids[k]) and not _held.has(ids[k])
		var c := _pane_colour(ids[k]) if done else Color("2f3a43").lightened(0.03 * (k % 3))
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
	var metal: Color = WindowArt.METAL.get(Levels.window_state(i, _held), Color("14181c"))
	for k in 12:
		var v0 := k / 12.0
		var v1 := (k + 1) / 12.0
		var a := IslandBuilder.arch(v0) * s.x
		var b := IslandBuilder.arch(v1) * s.x
		var y0 := 0.35 + v0 * s.y
		var y1 := 0.35 + v1 * s.y
		lead.quad(at + Vector3(-a, y0, 0), at + Vector3(a, y0, 0), at + Vector3(b, y1, 0), at + Vector3(-b, y1, 0), metal)
	for part: Array in [[kit, _pane], [lead, IslandBuilder.glow_material()]]:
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


func _process(dt: float) -> void:
	Moving.clock += dt
	_keep_up()
	if not visible:
		return
	if not Motion.still():
		_clouds.position.x = sin(Time.get_ticks_msec() * 0.00004) * 6
	if active:
		_steer(dt)
		_keep_pace(dt)
	_look(1.0 - exp(-dt * 5))


## On balanced quality a phone that falls behind gets a coarser picture, then loses the shadows.
func _keep_pace(dt: float) -> void:
	if Save.settings.quality != "balanced" or dt > 0.8 or _building >= 0:
		return
	_spent += dt
	_frames += 1
	if _spent < 1.5:
		return
	var goal := 1.0 / clampf(float(Engine.max_fps) if Engine.max_fps else 60.0, 30, 60)
	var slow := _spent / _frames > goal * 1.3
	_spent = 0.0
	_frames = 0
	if not slow:
		return
	var port := get_viewport()
	if port.scaling_3d_scale > 0.65:
		port.scaling_3d_scale -= 0.12
	else:
		_sun.shadow_enabled = false


func _steer(dt: float) -> void:
	var push := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if get_viewport().gui_get_focus_owner() is Button:
		push = Vector2.ZERO
	var before := me
	var going := push.length() > 0.2 or not _path.is_empty()
	# Two or three frames to get going, and shorter steps on the last bit of the way.
	var close := me.distance_to(_path[-1]) if _path.size() == 1 else INF
	_pace = move_toward(_pace, clampf(close * 1.4 + 0.3, 0.3, 1.0) if going else 0.0, dt * 7)
	if push.length() > 0.2:
		_path.clear()
		_goal = ""
		var step := push.rotated(-_yaw) * SPEED * _pace * dt
		for part in [step, Vector2(step.x, 0), Vector2(0, step.y)]:
			if atlas.can_stand(me + part):
				me += part
				break
	else:
		var left := SPEED * _pace * dt
		while not _path.is_empty() and left > 0:
			var d := me.distance_to(_path[0])
			if d <= left:
				me = _path[0]
				_path.remove_at(0)
				left -= d
			else:
				me = me.move_toward(_path[0], left)
				left = 0
		if _path.is_empty() and _goal != "" and me.distance_to(atlas.altar(_goal)) < 2.2:
			var id := _goal
			_goal = ""
			_turn_to(atlas.altar(id) - me)
			pane_wanted.emit(id)
	if me != before:
		_turn_to(me - before)
		_stride += me.distance_to(before)
		if _stride > 0.75:
			_stride = 0
			Sound.play("step")
		_notice()
	_place()
	var move := "Walk" if me != before else "Idle"
	if Motion.still() and move == "Idle":
		_moves.pause()
	elif _moves.current_animation != move or not _moves.is_playing():
		_moves.play(move, 0.15, 2.0 if move == "Walk" else 1.0)
	_dust.emitting = me != before and not Motion.still()
	_hop += dt
	# Leans into the way while walking.
	_figure.rotation.x = lerpf(_figure.rotation.x, 0.13 * _pace if me != before else 0.0, minf(1, dt * 10))
	_figure.rotation.y = lerp_angle(_figure.rotation.y, _facing, minf(1, dt * 12))


func _turn_to(dir: Vector2) -> void:
	if dir.length() > 0.0001:
		_facing = PI / 2 - dir.angle()


func _place() -> void:
	var h := atlas.height(me)
	var jump := _leap()
	_figure.position = Vector3(me.x, (h if h > -INF else 0.0) + jump.x, me.y)
	_figure.scale = Vector3(1.0 / sqrt(jump.y), jump.y, 1.0 / sqrt(jump.y))
	_dust.position = Vector3(me.x, h + 0.08 if h > -INF else 0.0, me.y)
	var now := atlas.island_at(me)
	if now >= 0 and now != island:
		island = now
		_arrive()
		island_changed.emit(island)


func _notice() -> void:
	for id: String in Levels.hidden_ids(island):
		if not Save.found.has(id) and me.distance_to(atlas.altar(id)) < FIND_RANGE:
			Save.found[id] = true
			pane_found.emit(id)


func _look(k: float) -> void:
	var lead := Vector3(0, 0.6, -3.2).rotated(Vector3.UP, _yaw)
	if steady:
		return
	_focus = _focus.lerp(_watch if _watching else _figure.position + lead - Vector3(0, _leap().x, 0), k)
	var back := Vector3(0, sin(_pitch), cos(_pitch)).rotated(Vector3.UP, _yaw)
	_aside = lerpf(_aside, 1.0 if beside else 0.0, k)
	_camera.h_offset = -_aside * _distance * 0.27
	_back = lerpf(_back, _step_back, k)
	_camera.position = _focus + back * (_distance + _back)
	_camera.look_at(_focus)
	if _dive > 0:
		var near := _camera.transform
		near.origin = _dive_to + Vector3(0, 1.6, 0.5)
		near = near.looking_at(_dive_to)
		_camera.transform = _camera.transform.interpolate_with(near, _dive)


func watch(at: Vector3, farther: float) -> void:
	_watching = not Motion.still()
	_watch = at
	_step_back = farther if _watching else 0.0


func unwatch() -> void:
	_watching = false
	_step_back = 0.0


## Brings the camera down to an altar before its pane opens, or back up after it.
func dive(id: String, down: bool) -> void:
	if _dive_tween:
		_dive_tween.kill()
	_dive_to = altar_glass(id).origin
	var from := _dive if down else 1.0
	_dive_tween = Motion.play(self, "dive", func(k: float) -> void: _sink(lerpf(from, 1.0, k) if down else 1.0 - k))


func end_dive() -> void:
	if _dive_tween:
		_dive_tween.kill()
	_sink(0.0)


## The beam would blind a camera inside it, so it dims on the way down.
func _sink(k: float) -> void:
	_dive = k
	var lit := maxf(0.0, 1.0 - k * 1.6)
	(_marker.material_override as ShaderMaterial).set_shader_parameter("lit", lit)


## A touch ends any celebration and still does what it would have done.
func hurry() -> void:
	if show_.busy():
		show_.skip()
		steady = true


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
			steady = false
		if _dragging and _fingers.size() < 2:
			_yaw -= event.relative.x * 0.005
			_pitch = clampf(_pitch + event.relative.y * 0.003, 0.5, 1.2)


func let_go() -> void:
	steady = false


func _spread() -> float:
	if _fingers.size() != 2:
		return 0.0
	var p := _fingers.values()
	return (p[0] as Vector2).distance_to(p[1])


func _zoom(k: float) -> void:
	_distance = clampf(_distance * k, 9, 30)


func view() -> Transform3D:
	return _camera.global_transform


## The open islands around, without one that the mist has not left yet.
func _in_the_open() -> Array[int]:
	var out: Array[int] = []
	for i in range(maxi(0, island - 1), mini(_open, island + 2)):
		if _lands.has(i) and not _mist[i].visible:
			out.append(i)
	return out


## Altars on screen, hidden ones only once found: id, the point above it, and how far it is.
func altars_in_view() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for i in _in_the_open():
		for id: String in Levels.by_island[i]:
			if Levels.panes[id].hidden and not Save.found.has(id):
				continue
			var p: Vector2 = atlas.altar(id)
			var spot := Vector3(p.x, atlas.height(p) + 2.1, p.y)
			var far := _camera.position.distance_to(spot)
			if far < 40 and not _camera.is_position_behind(spot):
				out.append({"id": id, "at": _camera.unproject_position(spot), "far": far})
	return out


## The altar a finger points at, by its glass or by the badge above it.
func altar_at(at: Vector2) -> String:
	var best := ""
	var near := 62.0
	for i in _in_the_open():
		for id: String in Levels.by_island[i]:
			var p: Vector2 = atlas.altar(id)
			for high: float in [0.8, 2.1]:
				var spot := Vector3(p.x, atlas.height(p) + high, p.y)
				if _camera.is_position_behind(spot) or _camera.position.distance_to(spot) > 45:
					continue
				var d := _camera.unproject_position(spot).distance_to(at)
				if d < near and (high < 1 or not Levels.panes[id].hidden or Save.found.has(id)):
					near = d
					best = id
	return best


## The island whose great window a finger points at, or -1.
func window_at(at: Vector2) -> int:
	for i in _in_the_open():
		var s := IslandBuilder.window_size(i)
		var foot := Vector3(atlas.windows[i].x, atlas.sill(i) + 0.35, atlas.windows[i].y)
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
		_point_to(atlas.altar(best), 1.8)
		Sound.play("tap")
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
			if not _path.is_empty():
				_point_to(_path[-1])
				Sound.play("tap")
			return


## Walks to an altar and opens it on arrival. Long trips start closer by.
func go_to(id: String) -> void:
	var target: Vector2 = atlas.altar(id)
	var where: int = Levels.panes[id].island
	if where != atlas.island_at(me):
		visit(where)
	_goal = id
	_path = atlas.route(me, atlas.before(id))


## Puts the player down where the bridge to an island ends.
func visit(i: int) -> void:
	need(i)
	_path.clear()
	_goal = ""
	me = atlas.entry(i)
	_place()
	_focus = _figure.position


func stand_by(id: String) -> void:
	if not beside:
		_aside = 0.0
	visit(Levels.panes[id].island)
	var target: Vector2 = atlas.altar(id)
	var path := atlas.route(me, atlas.before(id))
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
		var d := me.distance_to(atlas.altar(id))
		if d < near:
			near = d
			best = id
	return best
