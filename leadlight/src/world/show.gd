class_name Show
extends Node3D
## What the islands do after a pane is solved: it flies into its great window, the window
## may reach a new stage, and the mist may lift from the next island. Everything runs in
## one tween, so that any touch can take it to its end at once.

signal landed(id: String)
signal told(text: String)
signal ended

const STAGES: Array[String] = ["", "The great window of {island} shines again.", "Every pane in sight is set. The window of {island} turns silver.",
	"The hidden panes are in. The window of {island} turns gold."]

var world: World
var _run: Tween
var _hurried := false
static var _round: GradientTexture2D  # a soft round light
var _news := PackedStringArray()
var _wave: ShaderMaterial
var _halo: MeshInstance3D
var _lamps: Array[CPUParticles3D] = []  # bursts of light, used again and again
var _trails: Array[CPUParticles3D] = []


func _init(w: World) -> void:
	world = w


func _ready() -> void:
	_wave = ShaderMaterial.new()
	_wave.shader = preload("res://assets/shaders/wave.gdshader")
	var kit := MeshKit.new()
	var ring := MeshKit.ring(24)
	for i in ring.size():
		var a := ring[i]
		var b := ring[(i + 1) % ring.size()]
		for v: Array in [[Vector3.ZERO, 0.75], [Vector3(a.x, a.y, 0), 0.0], [Vector3(b.x, b.y, 0), 0.0]]:
			kit.point(v[0], Vector3.BACK, Color(1.0, 0.82, 0.5, v[1]))
	_halo = kit.node()
	_halo.material_override = IslandBuilder.beam_material()
	_halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_halo.visible = false
	add_child(_halo)


## Ended by a touch, so that all the news comes in this frame.
func is_hurried() -> bool:
	return _hurried


func busy() -> bool:
	return _run != null and _run.is_running()


## Everything ends as it would have, in the same frame.
func skip() -> void:
	if not busy():
		return
	_hurried = true
	_run.custom_step(120.0)
	_hurried = false


## "won" flies to the window of its island, "stage" is the one just reached or 0, "opening"
## an island to uncover or -1.
func play(island: int, won: Array[String], stage: int, opening: int, finale: bool) -> void:
	skip()
	if won.is_empty() and opening < 0:
		return
	_news.clear()
	_run = create_tween()
	_run.tween_interval(Motion.secs("watch") * 0.7)
	if not won.is_empty():
		world.watch(world.window_middle(island), 3.0)
		_fly(won)
	if stage > 0:
		_window(island, stage)
	if opening >= 0:
		_uncover(opening)
	if finale:
		_finale()
	_run.tween_callback(_rest)


func _rest() -> void:
	_halo.visible = false
	world.unwatch()
	ended.emit()


func _tell(text: String) -> void:
	# News that comes all at once is read as one message.
	if not (_hurried or Motion.still()):
		_news.clear()
	_news.append(text)
	told.emit(" ".join(_news))


func _fly(won: Array[String]) -> void:
	var secs := Motion.secs("flight")
	for n in won.size():
		var id := won[n]
		var wait := n * Motion.FLIGHT_GAP if secs > 0 else 0.0
		var from: Transform3D = world.altar_glass(id)
		var to: Transform3D = world.shard_place(id)
		var pane := world.loose_pane(id)
		pane.visible = false
		add_child(pane)
		var trail := _trail(world._pane_colour(id))
		var move := func(k: float) -> void:
			pane.visible = k > 0 and k < 1
			var way := from.interpolate_with(to, k)
			# One turn about itself on the way, and it swells a little as it takes off.
			way.basis = Basis(Vector3.UP, TAU * k) * way.basis * Basis.from_scale(Vector3.ONE * (1.0 + 0.45 * sin(PI * minf(1.0, k * 1.6))))
			pane.transform = way
			pane.position.y += sin(PI * k) * 1.7
			trail.position = pane.position
			trail.emitting = pane.visible and not Motion.still()
		if n > 0:
			_run.parallel()
		Motion.add(_run, "flight", move).set_delay(wait)
		_run.parallel().tween_callback(func() -> void:
			pane.queue_free()
			world.set_shard(id)
			landed.emit(id)
			trail.emitting = false
			trail.set_meta("taken", false)
			if not _hurried:
				Sound.play("set")
				Sound.clink(4 + n)
				Sound.buzz(25)
				_sparkle(to.origin, 26, 0.5, [world.pane_light(id)])
				world.hop(to.origin)).set_delay(wait + secs)
	_run.tween_interval(Motion.secs("watch") * 0.5)


func _window(island: int, stage: int) -> void:
	_run.tween_callback(func() -> void:
		_tell(Words.fill(STAGES[stage], {"island": Levels.island_name(island)}))
		if _hurried:
			return
		Sound.chord("window%d" % stage)
		Sound.buzz(40)
		_shine_at(island)
		_sparkle(world.window_middle(island), 50 + 35 * stage, 2.4)
		_sparkle(world.window_middle(island), 24 + 12 * stage, 1.6, _glass(), 2.4)
		world.jolt(0.1 + 0.03 * stage)
		_wave.set_shader_parameter("tints", PackedColorArray(range(Kit.GLASSES).map(Kit.glass)))
		_wave.set_shader_parameter("from", world.window_middle(island)))
	Motion.add(_run, "window", _light_up.bind(island, stage == 1))
	_run.tween_callback(func() -> void: world.lay_wave(island, null))


func _light_up(k: float, island: int, dawn: bool) -> void:
	if dawn:
		world.set_daylight(island, k)
	if k >= 1:
		_halo.visible = false
		return
	world.lay_wave(island, _wave)
	_wave.set_shader_parameter("reach", k * Atlas.SPOTS[island].r * 2.6)
	_wave.set_shader_parameter("strength", 0.75 * (1.0 - k * k))
	_glow_halo(minf(1.0, k * 8) * (1.0 - k))


func _shine_at(island: int) -> void:
	var s := IslandBuilder.window_size(island)
	_halo.position = world.window_middle(island) + Vector3(0, 0, 0.35)
	_halo.scale = Vector3(s.x * 2.6, s.y * 1.05, 1)
	_halo.visible = true


func _glow_halo(v: float) -> void:
	(_halo.material_override as StandardMaterial3D).albedo_color = Color(v, v, v)


func _uncover(island: int) -> void:
	_run.tween_callback(func() -> void:
		var chapter := Isles.chapter(island)
		_tell(Words.fill("The bridge to {island} is open." if Isles.CHAPTERS[chapter].from != island else "The bridge to {island} is open. A new chapter begins: {chapter}.",
				{"island": Levels.island_name(island), "chapter": Words.of(Isles.CHAPTERS[chapter].name)}))
		if _hurried:
			return
		Sound.play("mist")
		Sound.play("bridge")
		world.watch(world.over_bridge(island - 1), 5.0))
	Motion.add(_run, "mist", world.lift_mist.bind(island))


func _finale() -> void:
	# The last few windows shine in turn. The rest lie beyond the haze.
	for i in range(maxi(0, world.island - 1), mini(Levels.ISLANDS.size(), world.island + 2)):
		if not world.near(i):
			continue
		_run.tween_callback(func() -> void:
			if _hurried:
				return
			world.watch(world.window_middle(i), 2.0)
			_shine_at(i)
			_sparkle(world.window_middle(i), 40, 2.0)
			Sound.ring([0, 4, 7, 9, 12, 16][i % 6]))
		Motion.add(_run, "visit", func(k: float) -> void: _glow_halo(sin(PI * k)))
	_run.tween_callback(func() -> void:
		_tell(Words.of("Every great window is lit. Thank you for your work, glazier."))
		if not _hurried:
			Sound.chord("window3"))


static func spark() -> GradientTexture2D:
	if _round:
		return _round
	var t := GradientTexture2D.new()
	_round = t
	t.gradient = Gradient.new()
	t.gradient.offsets = PackedFloat32Array([0.0, 0.18, 0.4, 1.0])
	t.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.9), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 32
	t.height = 32
	return t


## What the flying pane leaves behind it: small lights in its own colour.
func _trail(colour: Color) -> CPUParticles3D:
	for old in _trails:
		if not old.get_meta("taken"):
			old.color = colour.lightened(0.25)
			old.set_meta("taken", true)
			return old
	var p := CPUParticles3D.new()
	p.set_meta("taken", true)
	_trails.append(p)
	add_child(p)
	p.mesh = _light(0.26)
	p.amount = 40
	p.lifetime = 0.7
	p.emitting = false
	p.local_coords = false
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.22
	p.direction = Vector3.UP
	p.spread = 180
	p.initial_velocity_max = 0.5
	p.gravity = Vector3(0, -1.2, 0)
	p.color = colour.lightened(0.25)
	p.scale_amount_curve = _dying()
	return p


## The glass the player chose, as light.
static func _glass() -> Array:
	return range(Kit.GLASSES).map(func(c: int) -> Color: return Kit.glass(c).lightened(0.08))


static func _light(size: float) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = Vector2(size, size)
	var m := IslandBuilder.beam_material()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = spark()
	quad.material = m
	return quad


static func _dying() -> Curve:
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.3))
	fade.add_point(Vector2(0.25, 1))
	fade.add_point(Vector2(1, 0))
	return fade


## A hidden pane has come to light.
func reveal(at: Vector3) -> void:
	Sound.chord("found")
	Sound.buzz(35)
	var p := _sparkle(at, 44, 0.6, _glass(), 2.8)
	if p:  # it may lie behind the great window
		(p.mesh as QuadMesh).material.no_depth_test = true
		p.scale_amount_min = 1.5
		p.scale_amount_max = 2.6
	world.jolt(0.06)


## Small lights that rise from a place and go out, golden or in some colours.
func _sparkle(at: Vector3, count: int, spread: float, colours := [], speed := 1.0) -> CPUParticles3D:
	if Motion.still():
		return null
	var p := _lamp()
	p.amount = count
	p.emission_sphere_radius = spread
	p.initial_velocity_min = 0.4 * speed
	p.initial_velocity_max = 1.8 * speed
	p.color = Color("ffb84a") if colours.is_empty() else Color.WHITE
	p.color_initial_ramp = null
	if not colours.is_empty():
		var mix := Gradient.new()
		mix.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
		mix.offsets = PackedFloat32Array(range(colours.size()).map(func(k: int) -> float: return float(k) / colours.size()))
		mix.colors = PackedColorArray(colours)
		p.color_initial_ramp = mix
	(p.mesh as QuadMesh).material.no_depth_test = false
	p.scale_amount_min = 1.0
	p.scale_amount_max = 1.0
	p.position = at
	p.restart()
	return p


## One that has gone out, or a new one.
func _lamp() -> CPUParticles3D:
	for old in _lamps:
		if not old.get_meta("lit"):
			old.set_meta("lit", true)
			return old
	var p := CPUParticles3D.new()
	p.set_meta("lit", true)
	p.finished.connect(p.set_meta.bind("lit", false))
	_lamps.append(p)
	p.mesh = _light(0.34)
	p.lifetime = 1.6
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.75
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.direction = Vector3(0, 1, 0.4)
	p.spread = 60
	p.gravity = Vector3(0, -0.5, 0)
	p.angle_max = 90
	p.scale_amount_curve = _dying()
	add_child(p)
	return p
