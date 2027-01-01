class_name World
extends Node3D
## The floating islands: walking, looking around, finding altars. Only the islands around
## the player exist. The others are built when they come near and dropped again behind.

signal pane_wanted(id: String)
signal island_changed(island: int)
signal pane_found(id: String)
signal aimed(id: String)  # a finger chose this altar
signal window_wanted(island: int)

const SPEED := 4.6
const FIND_RANGE := 3.4
const SIGHT := 2  # islands to be seen before and behind the player
const SLICE := 5000  # microseconds in a frame for building what comes near
const FAR := 330.0  # how far the camera sees
const MOORED := Vector3(20.5, 3.6, 7.0)  # from the middle of the last island
const MOORED_TURN := -1.35
const AHEAD := 1.1  # how far the camera looks along the way he runs
const DUST := {"grass": Color("d8cba9b0"), "stone": Color("cfc9bd90"), "wood": Color("c9b08c70"), "snow": Color("f2f6fbd0")}
const CHEST := 1.0  # the height of what must never be hidden, over his feet

var atlas := Atlas.new()
var me := Vector2.ZERO
var island := 0
var active := true  # false while the title or a pane covers the world
var beside := true  # the title needs room on the left
var steady := false  # the picture holds still under a finger that ended a celebration
var show_: Show

var _builder: IslandBuilder
var _lands := {}  # island -> its ground and all that stands on it
var _glass := {}  # island -> its great window
var _tiles := {}  # island -> the panes on its altars
var _bridges := {}  # island -> the bridge that leads on from it
var _mist := {}  # island -> the cloud over it while it is closed
var _daylight := {}
var _open := 1
var _building := -1
var _dim := -1  # see refresh()
var _misty := -1
var _figure: Hero
var _middle: Vector3  # of the islands in sight, for the sky
var _gliding: Tween
var _pane: ShaderMaterial
var _lead: ShaderMaterial
var _spent := 0.0
var _frames := 0
var _camera: Camera3D
var _marker: MeshInstance3D
var _ring: MeshInstance3D  # where the last tap sent the player
var _ring_tween: Tween
var _dust: Array[CPUParticles3D] = []  # one for each boot
var _dust_skin: StandardMaterial3D
var _puff: CPUParticles3D  # when he lands
var _pace := 0.0  # share of full speed
var _hop := INF  # seconds since a jump for joy
var _heaven: ShaderMaterial
var _airy: Array[ShaderMaterial] = []  # what wears the colours of the sky
var _air: Environment
var _relief := 0.0
var _weather := {}
var _weather_from := {}
var _weather_share := 1.0
var _held: Array[String] = []  # panes still on their way to the window
var _watch := Vector3.ZERO  # something else than the player to look at
var _watching := false
var _step_back := 0.0  # how much farther away the camera stands meanwhile
var _back := 0.0
var _dive := 0.0  # 1 with the camera right over an altar
var _dive_id := ""
var _aim := Callable()
var _resting := false  # a page lies over the islands
var _sitting := false  # for a picture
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
var _ahead := Vector3.ZERO
var _sag := 0.0  # how far a blow has pushed the camera down
var _sagging := 0.0  # and how fast it moves
var _facing := 0.0
var _press := Vector2.ZERO
var _dragging := false
var _fingers := {}
var _pinch := 0.0
var _hill := 0.0  # how steeply the camera has to look down to see over the hill in front of the player
var _pitch_now := 0.72
var _see := 0.0  # how far things in front of him are cut away
var _in_way := false
var _open_until := {}  # island -> when nothing on it has to be cut away any more
var _looked := 0.0  # seconds since it was last worked out
var _ferry: Ferry  # null until it has come home
var _shot := 0.0  # 1 with the camera where the ending is seen from


func _ready() -> void:
	_builder = IslandBuilder.new(atlas)
	_pane = _builder.models.material("pane", {"grain": Kit.GRAIN})
	_lead = _builder.models.material("pane", {"plain": 1.0})
	_sky()
	_figure = Hero.new(_builder.models)
	_figure.stepped.connect(_tread)
	add_child(_figure)
	_marker = _make_marker()
	add_child(_marker)
	_ring = _make_ring()
	add_child(_ring)
	for _side in 2:
		var d := _make_dust()
		d.amount = 6
		add_child(d)
		_dust.append(d)
	_puff = _make_dust()
	_puff.flatness = 1.0
	_puff.spread = 180
	_puff.direction = Vector3.RIGHT
	_puff.initial_velocity_min = 1.0
	_puff.initial_velocity_max = 2.2
	add_child(_puff)
	show_ = Show.new(self)
	add_child(show_)
	_camera = Camera3D.new()
	_camera.keep_aspect = Camera3D.KEEP_HEIGHT
	_camera.fov = 42
	_camera.far = FAR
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
	# Drawn like this once at the start, or the first tree in the way would make the phone stutter.
	_builder.models.see_through(_builder.mats[island], true)
	_looked = -0.5


func _sky() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	_air = env
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_depth_begin = 24
	env.fog_depth_end = 150
	env.fog_depth_curve = 2.4
	# Only what is brighter than sunlit paper glows: lamps, lit windows, fire and beams.
	env.glow_enabled = true
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.glow_hdr_threshold = 1.0
	env.glow_hdr_scale = 2.0
	env.glow_intensity = 1.8
	env.glow_strength = 1.15
	env.glow_bloom = 0.0
	var holder := WorldEnvironment.new()
	holder.environment = env
	add_child(holder)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.74, -1.2, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 42
	sun.shadow_opacity = 1.0
	add_child(sun)
	_sun = sun
	RenderingServer.global_shader_parameter_set("sun_way", sun.global_basis.z)

	_heaven = _builder.models.material("heaven", {"noise": _builder.models.picture("noise"), "heaven_map": _builder.models.picture("heaven")})
	var dome := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = FAR * 0.9
	ball.height = FAR * 1.8
	dome.mesh = ball
	dome.extra_cull_margin = 16384
	dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dome.material_override = _heaven
	add_child(dome)
	_airy.append(_heaven)


func _cloud_material() -> ShaderMaterial:
	var m := _builder.models.material("cloud", {"heaps": _builder.models.picture("heaps"), "heaven_map": _builder.models.picture("heaven"), "drift": 0.0 if Motion.still() else 1.0})
	_airy.append(m)
	_tint(m)
	return m


func _heap_at(at: Vector3, size: float, rng: RandomNumberGenerator) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled_local(Vector3(size, size * rng.randf_range(0.75, 1.05), size * rng.randf_range(0.85, 1.2))), at)


## Another chapter has another sky.
func _change_weather(slowly: bool) -> void:
	var from := _weather
	var to := Isles.sky(island)
	if from == to:
		return
	_weather = to
	if from.is_empty():
		from = to
	_weather_from = from
	var blend := func(k: float) -> void:
		_weather_share = k
		for m in _airy:
			_tint(m)
		var tint := func(key: String) -> Color: return Color(from[key]).lerp(Color(to[key]), k)
		_air.fog_light_color = tint.call("haze")
		_air.background_color = tint.call("low")
		for own: Dictionary in _builder.mats.values():
			_haze(own)
		_air.ambient_light_color = tint.call("fill")
		_air.ambient_light_energy = lerpf(from.soft, to.soft, k)
		for key: String in ["stars"]:
			_heaven.set_shader_parameter(key, lerpf(from.get(key, 0.0), to.get(key, 0.0), k))
		_air.fog_depth_begin = lerpf(from.get("near", 24.0), to.get("near", 24.0), k)
		_air.fog_depth_end = lerpf(from.get("far", 150.0), to.get("far", 150.0), k)
		_air.fog_depth_curve = lerpf(from.get("curve", 2.4), to.get("curve", 2.4), k)
		_sun.light_color = tint.call("sun")
		_sun.light_energy = lerpf(from.bright, to.bright, k)
	if slowly:
		Motion.play(self, "weather", blend)
	else:
		blend.call(1.0)


## What a closed island fades into.
func _haze(own: Dictionary) -> void:
	for m: ShaderMaterial in own.values():
		m.set_shader_parameter("haze", Color(_weather_from.haze).lerp(Color(_weather.haze), _weather_share))
	own.aurora.set_shader_parameter("lit", _starry())


## Dresses the sky or a cloud for the weather, which may be on its way to another.
func _tint(m: ShaderMaterial) -> void:
	if _weather.is_empty():
		return
	for key: String in ["top", "low", "cream", "rose", "shade", "deep", "glow"]:
		m.set_shader_parameter(key, Color(_weather_from[key]).lerp(Color(_weather[key]), _weather_share))
	m.set_shader_parameter("dark", _starry())


func _starry() -> float:
	return lerpf(_weather_from.get("stars", 0.0), _weather.get("stars", 0.0), _weather_share)


## Builds an island at once, for when the player is about to see it.
func need(i: int) -> void:
	while not _lands.has(i):
		_builder.hurry()
		if _building < 0:
			_build(i)


func _build(i: int) -> void:
	_building = i
	var l: Node3D = await _builder.land(i)
	for id: String in Levels.by_island[i]:
		AltarPane.kit(id)
		await _builder._breathe()
	_building = -1
	add_child(l)
	_lands[i] = l
	_glass[i] = Node3D.new()
	add_child(_glass[i])
	_mist[i] = _make_mist(i)
	add_child(_mist[i])
	_fewer(_mist[i])
	if i < atlas.bridges.size():
		_bridges[i] = _builder.bridge(i)
		add_child(_bridges[i])
	_thin_out(l)
	_refine()
	_dress(i)
	if i == Atlas.SPOTS.size() - 1 and Story.ended():
		ferry()


## The ferry at the last island, which goes with it when it is dropped.
func ferry() -> Ferry:
	var last := Atlas.SPOTS.size() - 1
	need(last)
	if not is_instance_valid(_ferry):
		var ashore: Array[Vector3] = []
		for n in Story.ABOARD:
			var a := n * 2.4
			var p: Vector2 = Atlas.SPOTS[last].at + (Vector2(cos(a), sin(a)) * 3.4 * sqrt((n + 1.0) / Story.ABOARD) + Vector2(0, 3.2) if n % 3 else Vector2(1.3 * cos(a), -3.0 - 0.1 * n))
			ashore.append(Vector3(p.x, atlas.height(p) + 1.0, p.y))
		_ferry = Ferry.new(_builder.mats[last], Transform3D(Basis(Vector3.UP, MOORED_TURN), _ending_at() + MOORED), ashore)
		_lands[last].add_child(_ferry)
	return _ferry


func _ending_at() -> Vector3:
	var land: Dictionary = Atlas.SPOTS[-1]
	return Vector3(land.at.x, land.h, land.at.y)


## Moves the camera to where one sees the last window and the ferry together: all the way at 1.
func film(k: float) -> void:
	_shot = k


## Goes on building the closest island that is missing, and drops one that is out of sight.
func _keep_up() -> void:
	_builder.work(SLICE)
	if _building >= 0:
		return
	for i: int in _lands.keys():
		if absi(i - island) > SIGHT + 1:
			for part: Dictionary in [_lands, _glass, _tiles, _mist, _bridges]:
				if part.has(i):
					if part[i] is MultiMeshInstance3D:
						_airy.erase(part[i].material_override)
					part[i].queue_free()
					part.erase(i)
			_builder.forget(i)
			AltarPane.forget(Levels.by_island[i])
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
	var land: Dictionary = Atlas.SPOTS[island]
	var from := _middle
	var to := Vector3(land.at.x, land.h, land.at.y)
	var glide := func(k: float) -> void:
		_middle = from.lerp(to, k)
		_heaven.set_shader_parameter("middle", _middle)
	if _gliding:
		_gliding.kill()
	if slowly:
		_gliding = Motion.play(self, "weather", glide)
	else:
		glide.call(1.0)
	_change_weather(slowly)


## Clouds of four shapes with one material. Each shape is drawn by itself.
func _heap_up(places: Array[Transform3D], m: ShaderMaterial) -> MultiMeshInstance3D:
	var first: MultiMeshInstance3D
	for shape in 4:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true  # without them the shade in the shapes reads as black
		mm.mesh = _builder.models.mesh("Cloud_%d" % (shape + 1))
		mm.instance_count = (places.size() + 3 - shape) / 4
		for k in mm.instance_count:
			mm.set_instance_transform(k, places[k * 4 + shape])
			mm.set_instance_color(k, Color.WHITE)
			mm.set_instance_custom_data(k, Color(fposmod((k * 4 + shape) * 0.37, 1.0), 0, 0))
		var part := MultiMeshInstance3D.new()
		part.multimesh = mm
		part.material_override = m
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if first:
			first.add_child(part)
		else:
			first = part
	return first


## Low cloud over an island that cannot be reached yet.
func _make_mist(i: int) -> MultiMeshInstance3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + i
	var places: Array[Transform3D] = []
	var count := int(Atlas.SPOTS[i].r * 1.7)
	for k in count:
		var way := Vector2.from_angle(k * 2.4) * sqrt(float(k) / count) * float(Atlas.SPOTS[i].r) * 1.1
		places.append(_heap_at(Vector3(way.x, rng.randf_range(-1.6, 0.4), way.y), rng.randf_range(1.8, 3.4), rng))
	return _heap_up(places, _cloud_material())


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
	if _dust_skin == null:
		_dust_skin = IslandBuilder.glow_material()
		_dust_skin.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ball.material = _dust_skin
	p.mesh = ball
	p.amount = 14
	p.lifetime = 0.5
	p.randomness = 0.6
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.16
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.7
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = false
	p.direction = Vector3.UP
	p.spread = 50
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.8
	p.gravity = Vector3(0, -0.6, 0)
	p.scale_amount_curve = Show._dying()
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


## What the hero stands on.
func ground() -> String:
	var i := atlas.island_at(me)
	if i < 0:
		return "stone" if StoneBridge.on(maxi(0, atlas.bridge_at(me, Atlas.BRIDGE_WIDTH + 0.4))) else "wood"
	var built: String = atlas.plots[i].floor_at(me) if atlas.plots.has(i) else ""
	if built:
		return built
	return "snow" if Isles.look(i).get("snow", false) else "grass"


## A boot comes down: its sound, and a little cloud beside it. Both grow with the pace.
func _tread(side: int) -> void:
	if not active:
		return
	var on := ground()
	Sound.step(on, lerpf(-7.0, 0.0, _pace))
	if Motion.still():
		return
	_dust_skin.albedo_color = DUST[on]
	var d := _dust[maxi(0, side)]
	d.position = _figure.position + Vector3(0.15 * side, 0.07, 0).rotated(Vector3.UP, _figure.rotation.y)
	d.direction = Vector3(0, 1, -1.2).rotated(Vector3.UP, _figure.rotation.y)  # kicked back
	d.scale_amount_max = lerpf(0.9, 1.9, _pace)
	d.restart()


## A blow that is felt in the camera: it gives way downwards once and comes back.
func jolt(by: float) -> void:
	if not Motion.still():
		_sagging -= by * 16.0


func _settle(dt: float) -> void:
	if _sag == 0.0 and _sagging == 0.0:
		return
	var n := ceili(minf(dt, 0.1) * 120)
	for _i in n:
		_sagging += (-_sag * 260.0 - _sagging * 17.0) * minf(dt, 0.1) / n
		_sag += _sagging * minf(dt, 0.1) / n
	if absf(_sag) < 0.001 and absf(_sagging) < 0.01:
		_sag = 0.0
		_sagging = 0.0


## The hero jumps for joy, facing what there is to be glad about.
func hop(at: Vector3) -> void:
	if Motion.still() or not _path.is_empty():
		return
	_turn_to(Vector2(at.x, at.z) - me)
	_hop = 0.0
	Sound.play("leap")


## How high the jump is now. It crouches first and lands before its end.
func _leap() -> float:
	var t := clampf((Motion.at("hop", _hop) - 0.15) / 0.65, 0, 1)
	return 3.4 * t * (1.0 - t)


func set_quality(q: String) -> void:
	MeshKit.fine = q != "battery"
	_builder.set_wind(0.0 if Motion.still() else 1.0)
	for m in _airy:
		m.set_shader_parameter("drift", 0.0 if Motion.still() else 1.0)
	var port := get_viewport()
	port.scaling_3d_scale = 0.6 if q == "battery" else 1.0
	port.msaa_3d = {"battery": Viewport.MSAA_DISABLED, "balanced": Viewport.MSAA_2X, "best": Viewport.MSAA_4X}[q]
	_sun.shadow_enabled = q != "battery"
	set_bloom(q != "battery")
	set_relief({"battery": 0.0, "balanced": 8.0, "best": 14.0}[q])
	for part: MultiMeshInstance3D in _mist.values():
		_fewer(part)
	for i: int in _lands:
		_thin_out(_lands[i])
	_refine()


## How finely the depth of paving, turf and rock is worked out. 0 leaves them flat.
func set_relief(steps: float) -> void:
	_relief = steps
	RenderingServer.global_shader_parameter_set("relief", steps)


func set_bloom(on: bool) -> void:
	_air.glow_enabled = on
	RenderingServer.global_shader_parameter_set("bloom", float(on))


## Rocks close to the player are sculpted, those of islands farther off have few faces.
func _refine() -> void:
	for i: int in _lands:
		var rich: bool = _relief > 0.0 and me.distance_to(Atlas.SPOTS[i].at) < Atlas.SPOTS[i].r + 14.0
		if _lands[i].get_meta("rich", false) == rich:
			continue
		_lands[i].set_meta("rich", rich)
		for m: Node in _lands[i].find_children("*", "MultiMeshInstance3D", true, false):
			if m.has_meta("shapes"):
				m.multimesh.mesh = m.get_meta("shapes")[int(rich)]


## Half of the clouds to save the battery.
func _fewer(m: MultiMeshInstance3D) -> void:
	for part: MultiMeshInstance3D in [m] + m.get_children():
		part.multimesh.visible_instance_count = part.multimesh.instance_count / 2 if Save.settings.quality == "battery" else -1


## Less grass to save the battery.
func _thin_out(l: Node3D) -> void:
	for m: Node in l.get_children():
		if m.is_in_group("shafts"):
			m.visible = Save.settings.quality != "battery"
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
	_lay_panes(i)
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
	for each: ShaderMaterial in [own.ground, own.crags, own.Story_Rock, own.dressed]:
		each.next_pass = m


## Uncovers an island, and builds the bridge that leads to it.
func lift_mist(k: float, i: int) -> void:
	if _mist.has(i):
		_mist[i].visible = k < 1
		(_mist[i].material_override as ShaderMaterial).set_shader_parameter("show", 1.0 - k)
		_mist[i].position = Vector3(Atlas.SPOTS[i].at.x, Atlas.SPOTS[i].h + k * 3.0, Atlas.SPOTS[i].at.y)
		_mist[i].scale = Vector3(1 + 0.35 * k, 1, 1 + 0.35 * k)
	if _builder.mats.has(i):
		if not _weather.is_empty():
			_haze(_builder.mats[i])
		for m: ShaderMaterial in _builder.mats[i].values():
			m.set_shader_parameter("veil", 0.8 * (1.0 - k))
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


## Straight above the pane on an altar, so that it lies on the screen where "_aim" wants it.
func _close_up() -> Transform3D:
	var spot: Array = _aim.call() if _aim.is_valid() else []
	var page := get_viewport().get_visible_rect().size
	if spot.is_empty() or spot[1] <= 0:
		spot = [page / 2, page.y * 0.1]
	var unit: float = AltarPane.cell(Levels.panes[_dive_id]) / spot[1]
	var off: Vector2 = (spot[0] - page / 2) * unit
	var up := Basis(Vector3.RIGHT, AltarPane.TILT - PI / 2)
	return Transform3D(up, altar_glass(_dive_id).origin + up * Vector3(-off.x, off.y, unit * page.y / 2 / tan(deg_to_rad(_camera.fov / 2))))


func dives_to(id: String) -> bool:
	return _dive_id == id


## Where the pane of the dive shows now: its middle, and the size of a cell.
func pane_spot() -> Array:
	var at := altar_glass(_dive_id).origin
	var side := Vector3.RIGHT * AltarPane.cell(Levels.panes[_dive_id]) * 2
	return [_camera.unproject_position(at), _camera.unproject_position(at + side).distance_to(_camera.unproject_position(at - side)) / 4]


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
	var own := AltarPane.extent(Levels.panes[id])
	return Transform3D(up.scaled(Vector3(box.size.x / own.x, box.size.y / own.y, 1) * 0.8),
			Vector3(atlas.windows[i].x + mid.x, atlas.sill(i) + mid.y, atlas.windows[i].y + 0.12))


func loose_pane(id: String) -> MeshInstance3D:
	var m := AltarPane.kit(id).node(_pane, false)
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return m


func set_shard(id: String) -> void:
	_held.erase(id)
	if _glass.has(Levels.panes[id].island):
		_build_glass(Levels.panes[id].island)


func pane_light(id: String) -> Color:
	return _pane_colour(id).lightened(0.25)


func _pane_colour(id: String) -> Color:
	var i: int = Levels.panes[id].island
	var k := Levels.visible_ids(i).find(id)
	return Color("ffcf6b") if k < 0 else Kit.glass((k * 3 + i) % Kit.GLASSES).lightened(0.1)


## The panes on the altars, made anew only when one of them looks different.
func _lay_panes(i: int) -> void:
	var now: Array = Levels.by_island[i].map(AltarPane.stamp)
	if _tiles.has(i) and _tiles[i].get_meta("made") == now:
		return
	if _tiles.has(i):
		_tiles[i].queue_free()
	var kit := MeshKit.new()
	for id: String in Levels.by_island[i]:
		kit.add(AltarPane.kit(id), altar_glass(id).origin)
	_tiles[i] = kit.node(_pane, false)
	_tiles[i].set_meta("made", now)
	_tiles[i].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_tiles[i])
	var left: Array = Levels.by_island[i].filter(func(id: String) -> bool: return not Save.is_solved(id))
	if not left.is_empty():
		_tiles[i].add_child(_make_glints(left))


## A thin beam on each pane that is still to be mended.
func _make_glints(ids: Array) -> MultiMeshInstance3D:
	var sheet := QuadMesh.new()
	sheet.size = Vector2(0.9, 7.0)
	sheet.center_offset = Vector3(0, 3.5, 0)
	sheet.material = _builder.models.material("glint")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = sheet
	mm.instance_count = ids.size()
	for k in ids.size():
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY, altar_glass(ids[k]).origin))
	var out := MultiMeshInstance3D.new()
	out.multimesh = mm
	out.extra_cull_margin = 1.0
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func _build_glass(i: int) -> void:
	Kit.clear(_glass[i])
	var h := atlas.sill(i)
	var kit := MeshKit.new()
	var ids := Levels.visible_ids(i)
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
				pool.quad(fall[0], fall[1], fall[2], fall[3], Color(c, 0.16 if Isles.look(i).get("snow", false) else 0.24))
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
	for part: Array in [[kit, _pane], [lead, _lead]]:
		var m: MeshInstance3D = part[0].node()
		m.material_override = part[1]
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glass[i].add_child(m)
	if lit:
		var m := pool.node()
		m.material_override = IslandBuilder.beam_material()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_glass[i].add_child(m)


func _process(dt: float) -> void:
	Moving.clock += dt
	_keep_up()
	if not visible:
		return
	if active:
		_steer(dt)
		_keep_pace(dt)
	_settle(dt)
	_look(1.0 - exp(-dt * 5))
	_clear_view(dt)


## Looks a few times a second whether something hides the player, and cuts it away or looks over it.
func _clear_view(dt: float) -> void:
	_looked += dt
	if _looked > 0.15:
		_looked = 0.0
		_in_way = false
		for i: int in _lands:
			if _blocks(i):
				_open_until[i] = Moving.clock + 0.7
			var here: bool = _open_until.get(i, 0.0) > Moving.clock
			_in_way = _in_way or here
			# What was cut has to fade back first.
			if here or _see <= 0.0:
				_builder.models.see_through(_builder.mats[i], here)
		_hill = _over_hill()
	_see = move_toward(_see, float(_in_way) * (1.0 - smoothstep(0.1, 0.5, maxf(_dive, _shot))), 1.0 if Motion.still() else dt * 4.0)
	var at := _watch if _watching else _figure.position + Vector3(0, CHEST, 0)
	RenderingServer.global_shader_parameter_set("see_at", Vector4(at.x, at.y, at.z, _see))


## Whether something on an island hides the player, or stands right before the camera.
func _blocks(i: int) -> bool:
	var tops: Dictionary = _builder.tops[i]
	var at := _watch if _watching else _figure.position + Vector3(0, CHEST, 0)
	var way := _camera.position - at
	var side := _camera.basis.x
	var n := ceili(Vector2(way.x, way.z).length() / IslandBuilder.CELL)
	var last := Vector2i(1 << 20, 0)
	for k in range(1, n):
		var t := float(k) / n
		var near := way.length() * (1.0 - t)
		var p := at + way * t
		# Close to the camera the whole picture counts, farther away only what covers him.
		var wide := near * 0.7 if t > 0.64 else 0.4
		var low := maxf(p.y - (near * 0.35 if t > 0.64 else 0.3), at.y + 0.3)
		var steps := ceili(wide / IslandBuilder.CELL)
		for s in range(-steps, steps + 1):
			var q := p + side * (s * wide / steps)
			var cell := Vector2i(floori(q.x / IslandBuilder.CELL), floori(q.z / IslandBuilder.CELL))
			if cell != last and tops.get(cell, -INF) > low:
				return true
			last = cell
	return false


func _over_hill() -> float:
	var out := 0.0
	if _watching:
		return out
	var way := Vector2(0, 1).rotated(-_yaw)
	var from := _figure.position.y + CHEST
	for k in range(1, 16):
		out = maxf(out, atan2(atlas.height(me + way * k) + 0.5 - from, k))
	return minf(out, 1.25)


## On balanced quality a phone that falls behind loses the depth of its surfaces and the sculpted rocks,
## then gets a coarser picture, then loses the bloom and last the shadows.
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
	if _relief > 0:
		set_relief(0.0)
		_refine()
	elif port.scaling_3d_scale > 0.65:
		port.scaling_3d_scale -= 0.12
	elif _air.glow_enabled:
		set_bloom(false)
	else:
		_sun.shadow_enabled = false


func _steer(dt: float) -> void:
	var push := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var halt := get_tree().get_node_count_in_group("sheets") > 0  # no pane may open under a sheet
	if halt or get_viewport().gui_get_focus_owner() is Button:
		push = Vector2.ZERO
	var before := me
	var going := not halt and (push.length() > 0.2 or not _path.is_empty())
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
		if not halt and _path.is_empty() and _goal != "" and me.distance_to(atlas.altar(_goal)) < 2.2:
			var id := _goal
			_goal = ""
			_turn_to(atlas.altar(id) - me)
			_figure.reach()
			pane_wanted.emit(id)
	if me != before:
		_turn_to(me - before)
		_notice()
	_place()
	var flying := _leap() > 0.0
	_hop += dt
	var leaping := Motion.at("hop", _hop)
	if flying and _leap() <= 0.0:
		_dust_skin.albedo_color = DUST[ground()]
		_puff.position = _figure.position + Vector3(0, 0.1, 0)
		_puff.restart()
		jolt(0.09)
	if me != before:
		_figure.sprint(SPEED * _pace)
	elif leaping < 1.0:
		_figure.leap(leaping, Motion.secs("hop"))
	else:
		_figure.stand()
	var way := (me - before).normalized() if me != before and not Motion.still() else Vector2.ZERO
	_ahead = _ahead.lerp(Vector3(way.x, 0, way.y) * AHEAD * _pace, 1.0 - exp(-dt * 2.5))
	_figure.rotation.y = lerp_angle(_figure.rotation.y, _facing, minf(1, dt * 12))


func _turn_to(dir: Vector2) -> void:
	if dir.length() > 0.0001:
		_facing = PI / 2 - dir.angle()


func _place() -> void:
	var h := atlas.height(me)
	_figure.position = Vector3(me.x, (h if h > -INF else 0.0) + _leap(), me.y)
	_refine()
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
			show_.reveal(altar_glass(id).origin)
			_point_to(atlas.altar(id), 2.6)


func _look(k: float) -> void:
	var lead := Vector3(0, 0.6, -3.2).rotated(Vector3.UP, _yaw)
	if steady:
		return
	_focus = _focus.lerp(_watch if _watching else _figure.position + lead + _ahead - Vector3(0, _leap(), 0), k)
	_pitch_now = lerpf(_pitch_now, maxf(_pitch, _hill), k * 0.6 if k < 1.0 else 1.0)
	var back := Vector3(0, sin(_pitch_now), cos(_pitch_now)).rotated(Vector3.UP, _yaw)
	_aside = lerpf(_aside, 1.0 if beside else 0.0, k)
	_camera.h_offset = -_aside * _distance * 0.27
	_back = lerpf(_back, _step_back, k)
	_camera.position = _focus + back * (_distance + _back)
	_camera.look_at(_focus)
	_camera.position.y += _sag * _distance / 22.0
	if _dive > 0:
		# The pane grows by the same share in each frame, rather than all at once at the end.
		var close := _close_up()
		var to := altar_glass(_dive_id).origin
		var far := _camera.position.distance_to(to)
		var near := close.origin.distance_to(to)
		var way := (far - far * pow(near / far, _dive)) / (far - near)
		_camera.h_offset *= 1.0 - way
		_camera.transform = _camera.transform.interpolate_with(close, way)
	if _shot > 0:
		var on := _ending_at() + Vector3(6.5, 1.5, 0)
		var from := Transform3D(Basis.IDENTITY, on + Vector3(0, sin(0.2), cos(0.2)).rotated(Vector3.UP, 0.4) * 44.0).looking_at(on)
		_camera.h_offset *= 1.0 - _shot
		_camera.transform = _camera.transform.interpolate_with(from, _shot)


## Where a place shows on the screen, or null when it is not in the picture.
func on_screen(at: Vector3) -> Variant:
	if not visible or _camera.is_position_behind(at):
		return null
	var out := _camera.unproject_position(at)
	return out if get_viewport().get_visible_rect().has_point(out) else null


func watch(at: Vector3, farther: float) -> void:
	_watching = not Motion.still()
	_watch = at
	_step_back = farther if _watching else 0.0


func unwatch() -> void:
	_watching = false
	_step_back = 0.0


## Brings the camera down to an altar before its pane opens, or back up after it. "aim" tells
## where the bench has the pane: the middle of it, and the size of a cell.
func dive(id: String, down: bool, aim := Callable()) -> void:
	if _dive_tween:
		_dive_tween.kill()
	_dive_id = id
	_aim = aim
	var from := _dive if down else 1.0
	_dive_tween = Motion.play(self, "dive", func(k: float) -> void: _sink(lerpf(from, 1.0, k) if down else 1.0 - k))
	if not down:
		_look(0.0)  # not one frame from afar


func end_dive() -> void:
	if _dive_tween:
		_dive_tween.kill()
	_sink(0.0)


## The beam would blind a camera inside it, so it dims on the way down.
func _sink(k: float) -> void:
	_dive = k
	var lit := maxf(0.0, 1.0 - k * 1.6)
	(_marker.material_override as ShaderMaterial).set_shader_parameter("lit", lit)


## Out of sight under a page. Only a picture may still be taken.
func rest() -> void:
	_resting = true
	visible = _sitting


func wake() -> void:
	_resting = false
	visible = true


## Stays in sight until the picture of this frame is taken.
func sit() -> void:
	visible = true
	if not _sitting:
		_sitting = true
		RenderingServer.frame_post_draw.connect(_picture_taken, CONNECT_ONE_SHOT)


func _picture_taken() -> void:
	_sitting = false
	visible = not _resting


## A soft picture of the island round a pane, or round the player for "". Null while that
## island is not built.
func picture(id: String, on: Node) -> Backdrop:
	var i: int = Levels.panes[id].island if id else island
	if not _lands.has(i):
		return null
	var out := Backdrop.new()
	on.add_child(out)
	out.take(self, i, altar_glass(id).origin if id else _figure.position, _yaw)
	return out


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
		aimed.emit(best)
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
