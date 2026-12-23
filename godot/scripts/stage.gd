class_name Stage
extends Node3D
## Persistent environment: sky, sun, lagoon, clouds and a floating fairground of giant inflatables.
## Every round picks a mood (time of day); set_mood() recolours sky, light, fog and water.

## amb = light in the shade, bounce = light thrown up by the water, shade = how dark the sun's shadows get.
const MOODS := {
	"day": {"top": "3f97f5", "horizon": "d3f3ff", "fog": "d9f4ff", "sun": "fff1d6", "sun_e": 0.78, "angle": -54.0, "ambient": "e4e4ff", "amb_e": 0.56, "bounce": "a5f0ee", "bounce_e": 0.24, "shade": 0.95, "deep": "0a78b4", "shallow": "20cdd0", "foam": "e2fff8", "cloud": "ffffff"},
	"candy": {"top": "8a8cff", "horizon": "ffd3e8", "fog": "ffdcec", "sun": "fff0e4", "sun_e": 0.74, "angle": -58.0, "ambient": "f1e2ff", "amb_e": 0.58, "bounce": "ffc4e6", "bounce_e": 0.24, "shade": 0.92, "deep": "5566dc", "shallow": "5cc4f5", "foam": "ffeef8", "cloud": "fff4fa"},
	"sunset": {"top": "7a5fe0", "horizon": "ffc08a", "fog": "ffc9a0", "sun": "ffdca8", "sun_e": 0.92, "angle": -38.0, "ambient": "ecdcff", "amb_e": 0.56, "bounce": "ffb79a", "bounce_e": 0.28, "shade": 0.92, "deep": "3f56b8", "shallow": "4aa3d6", "foam": "ffe2b8", "cloud": "ffe2d4"},
	"polar": {"top": "131a55", "horizon": "4c62c8", "fog": "3d50b0", "sun": "cdd8ff", "sun_e": 0.42, "angle": -58.0, "ambient": "aebcff", "amb_e": 0.5, "bounce": "7fa4ff", "bounce_e": 0.22, "shade": 0.92, "deep": "141c5c", "shallow": "2a62b8", "foam": "a8dcff", "cloud": "7f8fdc"},
	# Moonlight Funfair
	"dusk": {"world": "fair", "top": "3b2f9c", "horizon": "ff9cbc", "fog": "d884c8", "sun": "ffe6ee", "sun_e": 0.64, "angle": -52.0, "ambient": "dccbff", "amb_e": 0.58, "bounce": "ff9ad8", "bounce_e": 0.3, "shade": 0.92, "deep": "2a2080", "shallow": "6a48c8", "foam": "ffb4e4", "cloud": "c994ee", "stars": 0.45, "beams": true, "haze": "c878d0", "veil": 0.62},
	"neon": {"world": "fair", "top": "150f4e", "horizon": "6a3ccc", "fog": "4f33b0", "sun": "e8e2ff", "sun_e": 0.6, "angle": -58.0, "ambient": "cbbfff", "amb_e": 0.56, "bounce": "ff86d4", "bounce_e": 0.32, "shade": 0.92, "deep": "130e4c", "shallow": "33279c", "foam": "a9b8ff", "cloud": "6a50c4", "stars": 1.0, "beams": true, "haze": "4a35b4", "veil": 0.62},
	"floss": {"world": "fair", "top": "5a37b4", "horizon": "ffa8d6", "fog": "ee94d0", "sun": "fff0f4", "sun_e": 0.68, "angle": -56.0, "ambient": "ead4ff", "amb_e": 0.58, "bounce": "ffb0e0", "bounce_e": 0.28, "shade": 0.92, "deep": "3a2a98", "shallow": "8a5cdc", "foam": "ffd0ee", "cloud": "f0b0ec", "stars": 0.6, "haze": "d886d6", "veil": 0.62},
	# Frosty Peaks. deep = the shaded side of the sea of clouds, shallow = its lit side
	"crisp": {"world": "alps", "top": "1f74ec", "horizon": "a6d8ff", "fog": "9cc6fb", "sun": "fff3da", "sun_e": 0.74, "angle": -46.0, "ambient": "d2defc", "amb_e": 0.55, "bounce": "c4dcff", "bounce_e": 0.22, "shade": 0.95, "deep": "6a94f0", "shallow": "edf5ff", "foam": "ffffff", "far": 420.0, "cloud": "f6faff", "snow": 0.22, "haze": "86b2f6", "veil": 0.62, "sat": 1.2},
	"glow": {"world": "alps", "top": "5560e0", "horizon": "ffb089", "fog": "f79fb4", "sun": "ffd6b0", "sun_e": 0.84, "angle": -36.0, "ambient": "d6ccff", "amb_e": 0.55, "bounce": "ffbccc", "bounce_e": 0.24, "shade": 0.92, "deep": "8a78e0", "shallow": "ffd9d6", "foam": "ffd6a8", "cloud": "ffdcd6", "snow": 0.3, "lamps": 1.2, "spill": 0.5, "haze": "d792cc", "veil": 0.6, "sat": 1.16},
	"aurora": {"world": "alps", "top": "0f1b5c", "horizon": "3c6cc6", "fog": "345aae", "sun": "d6e4ff", "sun_e": 0.46, "angle": -56.0, "ambient": "b6c6ff", "amb_e": 0.54, "bounce": "7fe8d0", "bounce_e": 0.24, "shade": 0.92, "deep": "2f46a6", "shallow": "8fabf0", "foam": "a9d4fa", "cloud": "5a76cc", "snow": 0.35, "stars": 1.0, "aurora": true, "lamps": 1.3, "spill": 0.9, "haze": "2f58b8", "veil": 0.55, "sat": 1.14},
	"flurry": {"world": "alps", "top": "5f8ae6", "horizon": "bcd6fc", "fog": "a9c8f8", "sun": "fbf6ff", "sun_e": 0.62, "angle": -58.0, "ambient": "d6defc", "amb_e": 0.6, "bounce": "cfdcff", "bounce_e": 0.22, "shade": 0.8, "deep": "8fabea", "shallow": "e9f1ff", "foam": "ffffff", "cloud": "e6effd", "snow": 1.0, "far": 230.0, "lamps": 1.2, "spill": 0.6, "haze": "8fb0ee", "veil": 0.6, "sat": 1.2},
	"night": {"top": "2b2278", "horizon": "9a6ce6", "fog": "8668d6", "sun": "efeaff", "sun_e": 0.66, "angle": -60.0, "ambient": "d2caff", "amb_e": 0.58, "bounce": "8fb4ff", "bounce_e": 0.3, "shade": 0.92, "deep": "242a80", "shallow": "3585e0", "foam": "b8f4ff", "cloud": "b8a8f5"},
}
const TOY := [Color("ffd23f"), Color("4cc9f0"), Color("3ccf7a"), Color("ff8c42"), Color("8b5cf6"), Color("ff6fae")]

var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var bounce: DirectionalLight3D
var sea: MeshInstance3D
var sea_mat: ShaderMaterial
var cloud_mat: StandardMaterial3D
var decor: Node3D
var clouds: Array = []
var bobbing: Array = []        # [node, height, size of the bob, phase, turn speed]
var wheels: Array = []
var flyers: Array = []
var beams: Node3D
var beam_mat: StandardMaterial3D
var parade: MascotModel
var t := 0.0
var quality := "high"
var mood := ""
## The place the round is in: lagoon (built here), fair or alps (scripts/worlds, built when first needed).
var world := ""
var worlds := {}
var waters := {}

const SEA_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 deep : source_color = vec4(0.03, 0.36, 0.56, 1.0);
uniform vec4 shallow : source_color = vec4(0.10, 0.72, 0.74, 1.0);
uniform vec4 foam : source_color = vec4(0.80, 0.98, 0.94, 1.0);
// red = wave strokes, blue = soft patches of light (tools/make_textures.py)
uniform sampler2D marks : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.18 + TIME * 1.3) * 0.25 + cos(w.z * 0.15 + TIME * 1.1) * 0.25;
	wpos = w;
}
void fragment() {
	vec2 sway = vec2(sin(TIME * 0.5 + wpos.z * 0.05), cos(TIME * 0.4 + wpos.x * 0.05)) * 0.02;
	float light = texture(marks, wpos.xz / 95.0 + vec2(TIME * 0.006, 0.0)).b;
	float strokes = texture(marks, wpos.xz / 46.0 + sway).r;
	float dist = clamp(length(wpos.xz - vec2(0.0, -80.0)) / 260.0, 0.0, 1.0);
	vec3 col = mix(shallow.rgb, deep.rgb, clamp(dist * 0.85 + (0.5 - light) * 0.55, 0.0, 1.0));
	col = mix(col, foam.rgb, strokes * 0.5 * (1.0 - dist * 0.7));
	ALBEDO = col;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	EMISSION = col * 0.12;
}
"""

## The lake of the funfair: dark water in which all the lights are drawn out into long streaks.
const LAKE_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 deep : source_color;
uniform vec4 shallow : source_color;
uniform vec4 foam : source_color;
uniform sampler2D marks : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.14 + TIME * 0.9) * 0.16 + cos(w.z * 0.12 + TIME * 0.8) * 0.16;
	wpos = w;
}
float lamp(float az, float n, float wob) {
	float x = az * n + wob;
	float cell = floor(x);
	float h = fract(sin(mod(cell, n) * 78.233) * 43758.5);
	float d = abs(fract(x) - 0.5) * 2.0;
	return (1.0 - smoothstep(0.0, 0.55, d)) * step(0.35, h) * (0.45 + 0.55 * h);
}
void fragment() {
	vec2 to = wpos.xz - CAMERA_POSITION_WORLD.xz;
	float far = length(to);
	float az = atan(to.x, to.y) / 6.2831853 + 0.5;
	vec2 sway = vec2(TIME * 0.012, sin(TIME * 0.4) * 0.02);
	float soft = texture(marks, wpos.xz / 60.0 + sway).b;
	float strokes = texture(marks, wpos.xz / 52.0 - sway).r;
	float wob = (soft - 0.5) * 1.1 + strokes * 0.25;
	float a = lamp(az, 64.0, wob);
	float b = lamp(az + 0.031, 41.0, wob * 0.8);
	vec3 ca = 0.55 + 0.45 * cos(6.2831853 * (vec3(0.0, 0.36, 0.62) + fract(floor(az * 64.0 + wob) * 0.381)));
	float bars = smoothstep(0.32, 0.62, soft + strokes * 0.3) * smoothstep(25.0, 110.0, far) * (1.0 - smoothstep(170.0, 330.0, far) * 0.7);
	vec3 col = mix(shallow.rgb, deep.rgb, clamp(0.35 + (0.5 - soft) * 0.9 + (1.0 - smoothstep(20.0, 160.0, far)) * 0.35, 0.0, 1.0));
	col = mix(col, foam.rgb, strokes * 0.28);
	ALBEDO = col;
	ROUGHNESS = 0.16;
	SPECULAR = 0.6;
	EMISSION = col * 0.18 + (ca * a + vec3(1.0, 0.75, 0.42) * b) * bars * 0.62;
}
"""

## The sea of clouds below the mountains: big round heaps, lit from the side of the sun.
const CLOUD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 deep : source_color;
uniform vec4 shallow : source_color;
uniform vec4 foam : source_color;
uniform sampler2D puffs : repeat_enable, filter_linear_mipmap;
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += (textureLod(puffs, w.xz / 190.0 + vec2(TIME * 0.0011, 0.0), 3.0).r - 0.5) * 7.0 - 1.5;
	wpos = w;
}
float high(vec2 p) {
	return texture(puffs, p / 190.0 + vec2(TIME * 0.0011, 0.0)).r * 24.0 + texture(puffs, p / 74.0 + vec2(-TIME * 0.0022, 0.31)).r * 6.5;
}
void fragment() {
	float h = high(wpos.xz);
	vec2 slope = vec2(high(wpos.xz + vec2(1.6, 0.0)) - h, high(wpos.xz + vec2(0.0, 1.6)) - h) / 1.6;
	vec3 n = normalize(vec3(-slope.x, 1.0, -slope.y));
	float sun = clamp(dot(n, normalize(vec3(-0.62, 0.62, 0.48))) * 0.62 + 0.42, 0.0, 1.0);
	float top = smoothstep(7.0, 24.0, h);
	vec3 col = mix(deep.rgb, shallow.rgb, clamp(sun * 0.78 + top * 0.5 - 0.24, 0.0, 1.0));
	ALBEDO = mix(col, foam.rgb, smoothstep(0.86, 1.0, sun) * top * 0.5);
}
"""

func _water(id: String) -> ShaderMaterial:
	if not waters.has(id):
		var m := ShaderMaterial.new()
		m.shader = World.shader({"fair": LAKE_SHADER, "alps": CLOUD_SHADER}[id])
		m.set_shader_parameter("puffs" if id == "alps" else "marks", load("res://assets/textures/billow.png" if id == "alps" else "res://assets/textures/sea.png"))
		waters[id] = m
	return waters[id]

const PLACES := {"lagoon": {"name": "Sunny Lagoon", "color": "5fd8e8"}, "fair": {"name": "Moonlight Funfair", "color": "c79bff"}, "alps": {"name": "Frosty Peaks", "color": "b9dcff"}}

static func world_of(m: String) -> String:
	return MOODS.get(m, {}).get("world", "lagoon")

## Swaps the whole place around the course. Worlds stay in memory once built.
func set_world(id: String) -> void:
	if id == world:
		return
	world = id
	Mats.world = id
	if id != "lagoon" and not worlds.has(id):
		var w: World = load("res://scripts/worlds/%s.gd" % id).new()
		w.name = id.capitalize()
		w.setup(self)
		add_child(w)
		w.build()
		w.set_sea(sea.position.y)
		w.set_end(far_end)
		w.apply_quality(quality)
		worlds[id] = w
	for k in worlds:
		worlds[k].visible = k == id
	decor.visible = id == "lagoon"
	sea_mat = _water(id)
	sea.material_override = sea_mat
	_show_flyers()

func _show_flyers() -> void:
	for i in flyers.size():
		var blimp := i == flyers.size() - 1             # the airship with the name visits every world
		flyers[i][0].visible = (blimp and quality != "low") if world != "lagoon" else (quality != "low" or i == 0)

func _ready() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	sky_mat = ProceduralSkyMaterial.new()
	sky_mat.sun_angle_max = 20.0
	sky_mat.sky_curve = 0.12
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	# a flat, slightly violet ambient keeps every colour true (sky light tinted shadows blue)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.tonemap_exposure = 1.0
	env.fog_enabled = true
	# clear around the player, soft in the distance
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_density = 0.75
	env.fog_depth_begin = 45.0
	env.fog_depth_end = 330.0
	env.fog_sky_affect = 0.0
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	# only the brightest spots bloom: shiny vinyl, stars, foam in the sun
	env.glow_intensity = 0.35
	env.glow_strength = 1.0
	env.glow_bloom = 0.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_hdr_threshold = 1.05
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_blur = 1.6
	add_child(sun)
	# the lagoon throws light back up: undersides and shaded sides stay colourful instead of grey
	bounce = DirectionalLight3D.new()
	bounce.shadow_enabled = false
	bounce.light_specular = 0.0
	bounce.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	bounce.rotation = Vector3(deg_to_rad(28), deg_to_rad(25), 0)
	add_child(bounce)

	sea = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.subdivide_width = 60
	pm.subdivide_depth = 60
	sea.mesh = pm
	var sh := Shader.new()
	sh.code = SEA_SHADER
	sea_mat = ShaderMaterial.new()
	sea_mat.shader = sh
	sea_mat.set_shader_parameter("marks", load("res://assets/textures/sea.png"))
	waters["lagoon"] = sea_mat
	sea.material_override = sea_mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

	decor = Node3D.new()
	add_child(decor)
	_build_clouds()
	_build_fair()
	set_sea(-12.0)
	set_mood("day")
	apply_quality(G.setting("quality"))

func set_mood(m: String) -> void:
	if m == mood:
		return
	mood = m
	var d: Dictionary = MOODS[m]
	set_world(d.get("world", "lagoon"))
	var starry: float = d.get("stars", 0.0)
	sky_mat.sky_cover = load("res://assets/textures/stars.png") if starry > 0.0 else null
	sky_mat.sky_cover_modulate = Color(starry, starry, starry)
	env.fog_depth_end = d.get("far", 330.0)
	env.adjustment_saturation = d.get("sat", 1.08)
	sky_mat.sky_top_color = Color(d.top)
	sky_mat.sky_horizon_color = Color(d.horizon)
	sky_mat.ground_horizon_color = Color(d.horizon if world == "lagoon" else d.fog)
	sky_mat.ground_bottom_color = Color(d.shallow if world == "lagoon" else d.fog)
	env.fog_light_color = Color(d.fog)
	env.ambient_light_color = Color(d.ambient)
	env.ambient_light_energy = d.amb_e
	sun.light_color = Color(d.sun)
	sun.light_energy = d.sun_e
	sun.shadow_opacity = d.shade
	bounce.light_color = Color(d.bounce)
	bounce.light_energy = d.bounce_e
	sun.rotation = Vector3(deg_to_rad(d.angle), deg_to_rad(-35), 0)
	for k in ["deep", "shallow", "foam"]:
		sea_mat.set_shader_parameter(k, Color(d[k]))
	cloud_mat.albedo_color = Color(d.cloud)
	cloud_mat.emission = Color(d.cloud)
	beams.visible = _beams_on()
	if worlds.has(world):
		worlds[world].set_mood(d)

func _beams_on() -> bool:
	return quality != "low" and (mood in ["night", "polar"] or MOODS.get(mood, {}).get("beams", false))

func set_sea(y: float) -> void:
	sea.position = Vector3(0, y, -80)
	decor.position.y = y
	beams.position.y = y
	for w: World in worlds.values():
		w.set_sea(y)

var far_end := -100.0

func set_end(z: float) -> void:
	far_end = z
	for w: World in worlds.values():
		w.set_end(z)

func follow(p: Vector3) -> void:
	# Keep the sea centred so its edge never shows.
	sea.position.x = snappedf(p.x, 30.0)
	sea.position.z = snappedf(p.z, 30.0)

func apply_quality(q: String) -> void:
	quality = q
	# The OpenGL fallback blends shadowed light in a separate pass that washes every colour out.
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	sun.shadow_enabled = q != "low" and not compat
	sun.directional_shadow_max_distance = 45.0 if q == "medium" else 62.0
	RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM if q == "high" else RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW)
	RenderingServer.directional_shadow_atlas_set_size(2048 if q == "high" else 1024, true)
	env.glow_enabled = q == "high" and not compat
	env.fog_enabled = q != "low"
	env.adjustment_enabled = q == "high"
	beams.visible = _beams_on()
	for c in clouds:
		c.visible = q != "low" or c.get_index() % 2 == 0
	_show_flyers()
	for w: World in worlds.values():
		w.apply_quality(q)

# ------------------------------------------------------------------ building

func _m(mesh: Mesh, mat: Material, xf := Transform3D.IDENTITY, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else decor).add_child(mi)
	return mi

static func _ball(r: float, h := 0.0, seg := 20) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h if h > 0.0 else r * 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	return s

static func _donut(r: float, tube: float) -> TorusMesh:
	var m := TorusMesh.new()
	m.inner_radius = r - tube
	m.outer_radius = r + tube
	m.rings = 26
	m.ring_segments = 12
	return m

static func _tube(r0: float, r1: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = h
	m.radial_segments = 14
	return m

static func _stripes(c: Color, n := 6, repeat := Vector3.ONE) -> StandardMaterial3D:
	var m: StandardMaterial3D = Mats.tex_mat(Mats.stripe_tex(c, Color.WHITE, n), 0.3, Color.WHITE, true).duplicate()
	m.uv1_scale = repeat
	return m

func _build_clouds() -> void:
	cloud_mat = Mats.mat(Color(1, 1, 1), 0.9, 0.0, Color(1, 0.95, 0.88), 0.25).duplicate()
	cloud_mat.rim_enabled = false
	var puff := _ball(1.0, 2.0, 12)
	for i in 18:
		var a := randf() * TAU
		var r := randf_range(110, 220)
		var g := Node3D.new()
		g.position = Vector3(cos(a) * r, randf_range(25, 60), -80 + sin(a) * r)
		for k in 5:
			var s := randf_range(5, 11)
			_m(puff, cloud_mat, Transform3D(Basis.from_scale(Vector3(s, s * 0.6, s)), Vector3(k * 7 - 14 + randf_range(-2, 2), randf_range(-2, 2), randf_range(-3, 3))), g)
		_bake_cloud(g)
		g.set_meta("speed", randf_range(0.5, 1.6))
		add_child(g)
		clouds.append(g)

## A cloud is one mesh too, but keeps its own material because the mood recolours it.
func _bake_cloud(g: Node3D) -> void:
	var st := SurfaceTool.new()
	for mi in g.get_children():
		st.append_from(mi.mesh, 0, mi.transform)
		mi.free()
	_m(st.commit(), cloud_mat, Transform3D.IDENTITY, g)

static var _paint: StandardMaterial3D

## Joins the plain-coloured pieces of a prop into one mesh (colour per vertex), so a phone draws it in one go.
## Striped pieces and labels stay as they are.
func _bake(g: Node3D) -> void:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for mi in g.get_children():
		if not mi is MeshInstance3D or not mi.material_override is StandardMaterial3D or mi.material_override.albedo_texture:
			continue
		var arr: Array = mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var nrm: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var turn: Basis = mi.transform.basis.inverse().transposed()
		var base := verts.size()
		var c: Color = mi.material_override.albedo_color
		for i in v.size():
			verts.append(mi.transform * v[i])
			norms.append((turn * nrm[i]).normalized())
			cols.append(c)
		if arr[Mesh.ARRAY_INDEX] == null or arr[Mesh.ARRAY_INDEX].is_empty():
			for i in v.size():
				idx.append(base + i)
		else:
			for i in arr[Mesh.ARRAY_INDEX]:
				idx.append(base + i)
		mi.free()
	if verts.is_empty():
		return
	if not _paint:
		_paint = Mats.mat(Color.WHITE, 0.32).duplicate()
		_paint.vertex_color_use_as_albedo = true
		_paint.vertex_color_is_srgb = true
	var out := []
	out.resize(Mesh.ARRAY_MAX)
	out[Mesh.ARRAY_VERTEX] = verts
	out[Mesh.ARRAY_NORMAL] = norms
	out[Mesh.ARRAY_COLOR] = cols
	out[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, out)
	_m(mesh, _paint, Transform3D.IDENTITY, g)

func _float(n: Node3D, y := 0.0, size := 0.5, turn := 0.0) -> void:
	if n.get_parent() == null:
		decor.add_child(n)
	bobbing.append([n, y, size, randf() * 6.0, turn])

func _build_fair() -> void:
	# swimming rings, balls and wedges, near the course
	var shapes := [_donut(2.3, 0.75), _ball(2.4), _donut(1.7, 0.6)]
	for i in 22:
		var side := -1 if i % 2 else 1
		var n := _m(shapes[i % 3], _stripes(TOY[i % 6], 6, Vector3(2, 1, 1)) if i % 3 != 1 else _stripes(TOY[i % 6], 6), Transform3D(Basis.from_euler(Vector3(randf_range(-0.2, 0.2), randf() * TAU, randf_range(-0.2, 0.2))), Vector3(side * randf_range(28, 80), 0.4, randf_range(-230, 60))))
		_float(n, 0.4, 0.6, 0.15)
	# inflatable palm islands
	for i in 6:
		var g := Node3D.new()
		g.position = Vector3((-1 if i % 2 else 1) * (46 + 9 * (i % 3)), 0, 10 - i * 44)
		_m(_donut(6.0, 2.0), _stripes(TOY[(i + 2) % 6], 6, Vector3(3, 1, 1)), Transform3D.IDENTITY, g)
		_m(_ball(5.6, 3.6), Mats.mat(Color("ffe9b8"), 0.5), Transform3D(Basis(), Vector3(0, 0.6, 0)), g)
		var top := Vector3(0, 1.6, 0)
		for k in 6:                                   # the trunk: a stack of fat rolls that leans over
			top += Vector3(0.16 * k, 1.75, 0)
			_m(_ball(1.15 - 0.07 * k, 2.3), Mats.mat(Color("ffb35c") if k % 2 else Color("ff8f4a"), 0.35), Transform3D(Basis(), top), g)
		for k in 6:
			var b := Basis(Vector3.UP, TAU * k / 6.0) * Basis(Vector3.BACK, -0.45)
			_m(_ball(1.0, 2.0, 14), Mats.mat(Color("3ccf7a") if k % 2 else Color("2fb86a"), 0.3), Transform3D(b * Basis.from_scale(Vector3(3.6, 0.55, 1.25)), top + Vector3(0, 1.0, 0) + b * Vector3(3.0, 0, 0)), g)
		_bake(g)
		_float(g, 0.0, 0.5, 0.0)
	# spinning pinwheels on striped masts
	for i in 6:
		var g := Node3D.new()
		var side := 1 if i % 2 else -1
		g.position = Vector3(side * (34 + 7 * (i % 3)), 0, -12 - i * 40)
		g.rotation.y = -side * 0.7
		_m(_tube(0.9, 0.6, 26.0), _stripes(TOY[(i + 5) % 6], 6, Vector3(1, 5, 1)), Transform3D(Basis(), Vector3(0, 11, 0)), g)
		var w := Node3D.new()
		w.position = Vector3(0, 24, 1.4)
		g.add_child(w)
		for k in 6:
			var b := Basis(Vector3.BACK, TAU * k / 6.0)
			_m(_ball(1.0, 2.0, 12), Mats.mat(TOY[(i + k) % 6], 0.3), Transform3D(b * Basis(Vector3.UP, 0.35) * Basis.from_scale(Vector3(1.5, 3.4, 0.6)), b * Vector3(0, 3.9, 0)), w)
		_m(_ball(1.5), Mats.mat(Color("ffd23f"), 0.3), Transform3D.IDENTITY, w)
		_bake(w)
		decor.add_child(g)
		wheels.append([w, randf_range(0.5, 1.1) * side])
	# big striped hoops standing in the water
	for i in 4:
		var n := _m(_donut(13.0, 1.7), _stripes(TOY[(i * 2 + 5) % 6], 6, Vector3(4, 1, 1)), Transform3D(Basis(Vector3.UP, 0.5 if i % 2 else -0.5) * Basis(Vector3.RIGHT, PI / 2), Vector3((-1 if i % 2 else 1) * 62, 3, -40 - i * 52)))
		_float(n, 3.0, 0.4, 0.0)
	# hot-air balloons
	for i in 5:
		var g := Node3D.new()
		var c: Color = TOY[(i * 2) % 6]
		_m(_ball(7.0, 15.0, 24), _stripes(c, 6, Vector3(2, 1, 1)), Transform3D.IDENTITY, g)
		_m(_tube(1.6, 3.6, 3.0), Mats.mat(c, 0.35), Transform3D(Basis(), Vector3(0, -7.4, 0)), g)
		_m(Mats.rbox(Vector3(2.6, 2.2, 2.6), 0.5), Mats.mat(Color("c98a55"), 0.7), Transform3D(Basis(), Vector3(0, -12.2, 0)), g)
		for s in 4:
			_m(_tube(0.07, 0.07, 3.0), Mats.mat(Color.WHITE), Transform3D(Basis(), Vector3(1.1 if s % 2 else -1.1, -9.9, 1.1 if s > 1 else -1.1)), g)
		_bake(g)
		add_child(g)
		flyers.append([g, Vector3((-1 if i % 2 else 1) * randf_range(80, 120), randf_range(24, 46), 0 - i * 48), 9.0, randf_range(0.04, 0.08), randf() * TAU])
	# the blimp with the game's name flies a slow circle
	var bl := Node3D.new()
	_m(_ball(6.0, 26.0, 24), _stripes(Color("ff6fae"), 6, Vector3(2, 1, 1)), Transform3D(Basis(Vector3.BACK, PI / 2), Vector3.ZERO), bl)
	_m(Mats.rbox(Vector3(7, 2.2, 3), 0.9), Mats.mat(Color("ffd23f"), 0.3), Transform3D(Basis(), Vector3(0, -6.4, 0)), bl)
	for k in 4:
		var b := Basis(Vector3.RIGHT, TAU * k / 4.0 + PI / 4)
		_m(_ball(1.0, 2.0, 12), Mats.mat(Color("8b5cf6"), 0.3), Transform3D(b * Basis.from_scale(Vector3(2.6, 3.6, 0.6)), Vector3(-11, 0, 0) + b * Vector3(0, 4.0, 0)), bl)
	for s in [1, -1]:
		var l := Label3D.new()
		l.text = "WOBBLE RUSH"
		l.font = load("res://assets/fonts/Fredoka-Bold.woff2")
		l.font_size = 160
		l.pixel_size = 0.017
		l.outline_size = 44
		l.outline_modulate = Color("2a1f4d")
		l.modulate = Color("ffd23f")
		l.position = Vector3(0, 0.6, 6.15 * s)
		l.rotation.y = 0.0 if s > 0 else PI
		bl.add_child(l)
	_bake(bl)
	add_child(bl)
	flyers.append([bl, Vector3(0, 40, -120), 95.0, 0.035, 0.0])
	# the orange hero as a giant parade balloon, waving from the lagoon
	parade = MascotModel.new(G.DEFAULT_LOOK.duplicate())
	parade.name = "Parade"
	parade.set_shadows(false)
	var hero := Node3D.new()
	hero.position = Vector3(-46, 0, -62)
	hero.rotation.y = 0.75
	hero.add_child(parade)
	parade.scale = Vector3.ONE * 11.0
	parade.position.y = 0.85 * 11.0 + 0.5
	_m(_donut(8.0, 2.2), _stripes(Color("4cc9f0"), 6, Vector3(3, 1, 1)), Transform3D.IDENTITY, hero)
	_float(hero, 0.0, 0.5, 0.0)
	# searchlights, only at night
	beams = Node3D.new()
	add_child(beams)
	beam_mat = Mats.toy()
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.vertex_color_use_as_albedo = false
	beam_mat.disable_fog = true
	beam_mat.albedo_color = Color(0.75, 0.6, 1.0, 0.09)
	for i in 8:
		var b := Node3D.new()
		b.position = Vector3((-1 if i % 2 else 1) * 55, 0, 10 - i * 30)
		_m(_tube(0.6, 6.0, 90.0), beam_mat, Transform3D(Basis(), Vector3(0, 45, 0)), b)
		b.set_meta("ph", randf() * TAU)
		beams.add_child(b)

func _process(dt: float) -> void:
	t += dt
	for g in clouds:
		g.position.x += g.get_meta("speed") * dt
		if g.position.x > 240:
			g.position.x = -240
	if beams.visible:
		for b in beams.get_children():
			var ph: float = b.get_meta("ph")
			b.rotation = Vector3(sin(t * 0.5 + ph) * 0.35, 0, cos(t * 0.4 + ph) * 0.35)
	for f in flyers:
		var g: Node3D = f[0]
		if not g.visible:
			continue
		var a: float = t * f[3] + f[4]
		g.position = f[1] + Vector3(cos(a) * f[2], sin(a * 3.0) * 1.2, sin(a) * f[2])
		if f[2] > 50.0:
			g.rotation.y = -a - PI / 2             # the blimp flies nose first
	if world != "lagoon":
		worlds[world].tick(t, dt)
		return
	for b in bobbing:
		var n: Node3D = b[0]
		n.position.y = b[1] + sin(t * 0.8 + b[3]) * b[2]
		n.rotation.z = sin(t * 0.6 + b[3]) * 0.04
		if b[4] != 0.0:
			n.rotation.y += dt * b[4]
	for w in wheels:
		w[0].rotation.z += dt * w[1]
	if parade:
		parade.animate(dt, {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": true})
