class_name Stage
extends Node3D
## Persistent environment: sky, sun, water and clouds; the land around a course comes from scripts/worlds.
## Every round picks a mood (time of day); set_mood() recolours sky, light, fog and water.

## amb = light in the shade, bounce = light thrown up by the water, shade = how dark the sun's shadows get.
const MOODS := {
	"day": {"top": "3f97f5", "horizon": "d3f3ff", "fog": "d9f4ff", "sun": "fff1d6", "sun_e": 0.78, "angle": -54.0, "ambient": "e4e4ff", "amb_e": 0.56, "bounce": "a5f0ee", "bounce_e": 0.24, "shade": 0.95, "deep": "0a78b4", "shallow": "20cdd0", "foam": "e2fff8", "cloud": "ffffff"},
	"candy": {"top": "8a8cff", "horizon": "ffd3e8", "fog": "ffdcec", "sun": "fff0e4", "sun_e": 0.74, "angle": -58.0, "ambient": "f1e2ff", "amb_e": 0.58, "bounce": "ffc4e6", "bounce_e": 0.24, "shade": 0.92, "deep": "5566dc", "shallow": "5cc4f5", "foam": "ffeef8", "cloud": "fff4fa"},
	"sunset": {"top": "7a5fe0", "horizon": "ffc08a", "fog": "ffc9a0", "sun": "ffdca8", "sun_e": 0.92, "angle": -38.0, "ambient": "ecdcff", "amb_e": 0.56, "bounce": "ffb79a", "bounce_e": 0.28, "shade": 0.92, "deep": "2f5cc4", "shallow": "3fc4dc", "foam": "fff4e0", "cloud": "ffe2d4"},
	"polar": {"top": "131a55", "horizon": "4c62c8", "fog": "3d50b0", "sun": "cdd8ff", "sun_e": 0.42, "angle": -58.0, "ambient": "aebcff", "amb_e": 0.5, "bounce": "7fa4ff", "bounce_e": 0.22, "shade": 0.92, "deep": "141c5c", "shallow": "2a62b8", "foam": "a8dcff", "cloud": "7f8fdc"},
	# Skyline Arena
	"dusk": {"world": "fair", "top": "2f3cb0", "horizon": "ffb48c", "fog": "c793dc", "sun": "fff2e2", "sun_e": 0.74, "angle": -52.0, "ambient": "d8d2ff", "amb_e": 0.58, "bounce": "ffb4c4", "bounce_e": 0.3, "shade": 0.92, "deep": "16308c", "shallow": "2a86d2", "foam": "bfeaff", "cloud": "ffb2c8", "stars": 0.2, "beams": true, "haze": "a98ae0", "calm": 0.62, "veil": 0.2, "air": 0.42, "sat": 1.1},
	"neon": {"world": "fair", "top": "0e1250", "horizon": "5a49da", "fog": "3d42b8", "sun": "eee8ff", "sun_e": 0.68, "angle": -58.0, "ambient": "cbbfff", "amb_e": 0.56, "bounce": "ff86d4", "bounce_e": 0.32, "shade": 0.92, "deep": "0a1a58", "shallow": "1c64ba", "foam": "9fe6ff", "cloud": "6f68dc", "stars": 0.4, "beams": true, "haze": "3f42b6", "calm": 0.62, "veil": 0.2, "air": 0.42, "sat": 1.1},
	"floss": {"world": "fair", "top": "4f74e6", "horizon": "ffc6d8", "fog": "efb0dc", "sun": "fff6ea", "sun_e": 0.76, "angle": -56.0, "ambient": "ead4ff", "amb_e": 0.58, "bounce": "ffb0e0", "bounce_e": 0.28, "shade": 0.92, "deep": "2458c0", "shallow": "4fbce8", "foam": "f4fcff", "cloud": "ffd8ec", "stars": 0.25, "haze": "d4a2e4", "calm": 0.62, "veil": 0.2, "air": 0.42, "sat": 1.08},
	# Summit Station. deep = snow in the shade, shallow = snow in the sun, ice = the frozen lakes
	"crisp": {"world": "alps", "top": "1f74ec", "horizon": "a6d8ff", "fog": "9cc6fb", "sun": "fff3da", "sun_e": 0.74, "angle": -46.0, "ambient": "d2defc", "amb_e": 0.55, "bounce": "c4dcff", "bounce_e": 0.22, "shade": 0.95, "deep": "7fa6f2", "shallow": "f3f8ff", "foam": "ffffff", "far": 420.0, "calm": 0.5, "cloud": "f6faff", "snow": 0.22, "haze": "86b2f6", "veil": 0.42, "sat": 1.16, "ice": "4cc3f0"},
	"glow": {"world": "alps", "top": "5560e0", "horizon": "ffc08c", "fog": "e8a0c8", "sun": "ffd6b0", "sun_e": 0.84, "angle": -36.0, "ambient": "d6ccff", "amb_e": 0.55, "bounce": "ffbccc", "bounce_e": 0.24, "shade": 0.92, "deep": "8c90f0", "shallow": "fbeef6", "foam": "ffe6cc", "cloud": "ffdcd6", "snow": 0.3, "lamps": 1.2, "spill": 0.5, "haze": "b48fe0", "veil": 0.34, "sat": 1.12, "ice": "ff9fc0", "air": 0.45},
	"aurora": {"world": "alps", "top": "0f1b5c", "horizon": "3c6cc6", "fog": "345aae", "sun": "d6e4ff", "sun_e": 0.46, "angle": -56.0, "ambient": "b6c6ff", "amb_e": 0.54, "bounce": "7fe8d0", "bounce_e": 0.24, "shade": 0.92, "deep": "3350b4", "shallow": "9db8f6", "foam": "cfe6ff", "cloud": "5a76cc", "snow": 0.35, "stars": 1.0, "aurora": true, "lamps": 1.3, "spill": 0.9, "haze": "2f58b8", "veil": 0.4, "sat": 1.14, "ice": "35c9c0"},
	"flurry": {"world": "alps", "top": "5f8ae6", "horizon": "bcd6fc", "fog": "a9c8f8", "sun": "fbf6ff", "sun_e": 0.62, "angle": -58.0, "ambient": "d6defc", "amb_e": 0.6, "bounce": "cfdcff", "bounce_e": 0.22, "shade": 0.8, "deep": "93b2f0", "shallow": "eef4ff", "foam": "ffffff", "cloud": "e6effd", "snow": 1.0, "far": 230.0, "lamps": 1.2, "spill": 0.6, "haze": "8fb0ee", "veil": 0.42, "sat": 1.2, "ice": "6cc6f2"},
	"night": {"top": "2b2278", "horizon": "9a6ce6", "fog": "8668d6", "sun": "efeaff", "sun_e": 0.66, "angle": -60.0, "ambient": "d2caff", "amb_e": 0.58, "bounce": "8fb4ff", "bounce_e": 0.3, "shade": 0.92, "deep": "242a80", "shallow": "3585e0", "foam": "b8f4ff", "cloud": "b8a8f5"},
}

var env: Environment
var sky_mat: ProceduralSkyMaterial
var sun: DirectionalLight3D
var bounce: DirectionalLight3D
var sea: MeshInstance3D
var sea_mat: ShaderMaterial
var cloud_mat: ShaderMaterial
var clouds: Array = []
var flyers: Array = []
var beams: Node3D
var beam_mat: StandardMaterial3D
var t := 0.0
var quality := "high"
var mood := ""
## The place the round is in: lagoon, fair or alps (scripts/worlds, built when first needed).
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
// how far it is to the nearest beach, 24 m = white (tools/coast.gd)
uniform sampler2D coast : repeat_disable, filter_linear, hint_default_white;
uniform vec4 field = vec4(-180.0, -700.0, 360.0, 850.0);
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.18 + TIME * 1.3) * 0.12 + cos(w.z * 0.15 + TIME * 1.1) * 0.12;
	wpos = w;
}
void fragment() {
	vec2 sway = vec2(sin(TIME * 0.5 + wpos.z * 0.05), cos(TIME * 0.4 + wpos.x * 0.05)) * 0.02;
	float light = texture(marks, wpos.xz / 95.0 + vec2(TIME * 0.006, 0.0)).b;
	float strokes = texture(marks, wpos.xz / 46.0 + sway).r;
	float ripple = texture(marks, wpos.xz / 19.0 - sway * 2.0).b;
	float away = length(wpos.xz - CAMERA_POSITION_WORLD.xz);
	vec2 q = (wpos.xz - field.xy) / field.zw;
	float d = texture(coast, q).r * 24.0;
	d = mix(24.0, d, step(0.0, q.x) * step(q.x, 1.0) * step(0.0, q.y) * step(q.y, 1.0));
	// three clear steps of water: the open sea, the reef, the shallows over the sand
	float edge = d + (ripple - 0.5) * 3.2;
	vec3 col = mix(mix(deep.rgb, shallow.rgb, 0.45), deep.rgb, clamp(0.5 + (0.5 - light) * 1.3 + smoothstep(40.0, 260.0, away) * 0.45, 0.0, 1.0));
	col = mix(col, shallow.rgb, 1.0 - smoothstep(11.0, 15.0, edge));
	col = mix(col, mix(shallow.rgb, foam.rgb, 0.42), 1.0 - smoothstep(4.2, 6.6, edge));
	// foam: a line at the beach and one that rolls in
	float roll = fract(TIME * 0.13);
	float line = 1.0 - smoothstep(0.25, 0.6, abs(d - 0.9 - 0.35 * sin(TIME * 0.8) + (ripple - 0.5) * 1.1) / 0.9);
	line = max(line, (1.0 - smoothstep(0.3, 0.7, abs(d - 6.5 * (1.0 - roll) - 1.0 + (ripple - 0.5) * 2.2) / 0.55)) * sin(roll * 3.1416) * 0.8);
	line = max(line, 1.0 - smoothstep(-0.2, 0.3, d));
	col = mix(col, foam.rgb, max(strokes * 0.42 * (1.0 - smoothstep(60.0, 300.0, away)), line * 0.95));
	ALBEDO = col;
	ROUGHNESS = 0.32;
	SPECULAR = 0.35;
	EMISSION = col * 0.10;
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

## The valley below the mountains: soft dunes of snow with blue shadows, frozen lakes between them and the tracks of skis.
const VALLEY_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 deep : source_color;       // snow in the shade
uniform vec4 shallow : source_color;    // snow in the sun
uniform vec4 foam : source_color;       // where it glitters
uniform vec4 ice : source_color = vec4(0.36, 0.78, 0.95, 1.0);
uniform sampler2D puffs : repeat_enable, filter_linear_mipmap;      // slope and height (valley in tools/make_textures.py)
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += max(textureLod(puffs, w.xz / 330.0, 1.0).b - 0.40, 0.0) * 5.0 - 1.2;
	wpos = w;
}
float track(vec2 p, float k) {
	float x = p.x - k - 9.0 * sin(p.y / 23.0 + k) - 4.0 * sin(p.y / 9.5 + k * 2.0);
	float w = max(fwidth(x), 0.02);
	return smoothstep(0.24 + w, 0.24, abs(abs(x) - 0.75)) * min(1.0, 0.3 / w);
}
void fragment() {
	vec3 ground = texture(puffs, wpos.xz / 330.0).rgb;
	vec2 slope = ground.rg * 2.0 - 1.0;
	vec3 n = normalize(vec3(-slope.x * 0.85, 1.0, -slope.y * 0.85));
	float sun = dot(n, normalize(vec3(-0.55, 0.62, 0.46)));
	float lit = smoothstep(0.34, 0.74, sun);
	vec3 col = mix(deep.rgb, shallow.rgb, lit);
	col = mix(col, foam.rgb, smoothstep(0.78, 0.92, sun) * 0.5);
	float far = length(wpos.xz - CAMERA_POSITION_WORLD.xz);
	float tracks = max(track(wpos.xz, 34.0), max(track(wpos.xz, -39.0), track(wpos.xz * vec2(1.0, 0.8), 71.0)));
	// lakes lie in the hollows; a rim of blue shade under the edge of the snow
	float bank = (ground.b - 0.335) * 22.0;
	float e = max(fwidth(bank), 0.02);
	float lake = 1.0 - smoothstep(-e, e, bank);
	float shine = texture(puffs, wpos.xz / 97.0 + (wpos.xz - CAMERA_POSITION_WORLD.xz) / 260.0).b;
	vec3 frozen = mix(ice.rgb * 0.86, mix(ice.rgb, vec3(1.0), 0.5), smoothstep(0.45, 0.62, shine));
	frozen = mix(frozen, deep.rgb, (1.0 - smoothstep(0.0, 0.55, -bank)) * 0.7);
	col = mix(col, deep.rgb, tracks * 0.75 * (1.0 - smoothstep(90.0, 200.0, far)) * (1.0 - lake));
	col = mix(col, frozen, lake);
	ALBEDO = col;
}
"""

func _water(id: String) -> ShaderMaterial:
	if not waters.has(id):
		var m := ShaderMaterial.new()
		m.shader = World.shader({"fair": LAKE_SHADER, "alps": VALLEY_SHADER}[id])
		m.set_shader_parameter("puffs" if id == "alps" else "marks", load("res://assets/textures/valley.png" if id == "alps" else "res://assets/textures/sea.png"))
		waters[id] = m
	return waters[id]

const PLACES := {"lagoon": {"name": "Coral Bay", "color": "5fd8e8"}, "fair": {"name": "Skyline Arena", "color": "c79bff"}, "alps": {"name": "Summit Station", "color": "b9dcff"}}

static func world_of(m: String) -> String:
	return MOODS.get(m, {}).get("world", "lagoon")

## Swaps the whole place around the course. Worlds stay in memory once built.
func set_world(id: String) -> void:
	if id == world:
		return
	world = id
	Mats.world = id
	if not worlds.has(id):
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
	sea_mat.set_shader_parameter("coast", load("res://assets/textures/coast.png"))
	waters["lagoon"] = sea_mat
	sea.material_override = sea_mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)
	_build_clouds()
	_build_air()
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
	env.fog_density = d.get("air", 0.32 if world == "lagoon" else 0.5)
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
	if d.has("ice"):
		sea_mat.set_shader_parameter("ice", Color(d.ice))
	cloud_mat.set_shader_parameter("lit", Color(d.cloud).lightened(0.12))
	cloud_mat.set_shader_parameter("dim", Color(d.cloud).lerp(Color(d.top), 0.42))
	beams.visible = _beams_on()
	worlds[world].set_mood(d)

func _beams_on() -> bool:
	return quality != "low" and (mood in ["night", "polar"] or MOODS.get(mood, {}).get("beams", false))

func set_sea(y: float) -> void:
	sea.position = Vector3(0, y, -80)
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

func _m(mesh: Mesh, mat: Material, xf: Transform3D, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

static func _tube(r0: float, r1: float, h: float) -> CylinderMesh:
	var m := CylinderMesh.new()
	m.bottom_radius = r0
	m.top_radius = r1
	m.height = h
	m.radial_segments = 14
	return m

func _build_clouds() -> void:
	cloud_mat = ShaderMaterial.new()
	cloud_mat.shader = World.shader(World.CLOUD)
	for i in 16:
		var a := TAU * (i + randf() * 0.7) / 16.0
		var r := randf_range(150, 235)
		var mi := MeshInstance3D.new()
		mi.mesh = World.pick("common", ["cloud_a", "cloud_c", "cloud_b"][i % 3])
		mi.material_override = cloud_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# turned so that the long side is seen, now and then the other way round
		mi.transform = Transform3D(Basis(Vector3.UP, -a + PI / 2 + (PI if i % 2 else 0.0)).scaled(Vector3.ONE * randf_range(1.5, 2.6)), Vector3(cos(a) * r, randf_range(34, 78), -80 + sin(a) * r))
		mi.set_meta("speed", randf_range(0.4, 1.2))
		add_child(mi)
		clouds.append(mi)

func _build_air() -> void:
	# hot-air balloons
	for i in 4:
		var g := World.prop("lagoon", "balloon", [Color("ff5f6d"), Color("3fa9f5"), Color("ff9f3f"), Color("22c9b8")][i])
		add_child(g)
		flyers.append([g, Vector3((-1 if i % 2 else 1) * randf_range(70, 105), randf_range(30, 50), -30 - i * 58), 9.0, randf_range(0.04, 0.08), randf() * TAU])
	# the blimp with the game's name flies a slow circle
	var bl := World.prop("lagoon", "blimp")
	for s in [1, -1]:
		var l := Label3D.new()
		l.text = "WOBBLE RUSH"
		l.font = load("res://assets/fonts/Kanit-ExtraBoldItalic.woff2")
		l.font_size = 160
		l.pixel_size = 0.017
		l.outline_size = 44
		l.outline_modulate = Color("2a1f4d")
		l.modulate = Color("ffc21f")
		l.position = Vector3(0, 0.6, 6.4 * s)
		l.rotation.y = 0.0 if s > 0 else PI
		bl.add_child(l)
	add_child(bl)
	flyers.append([bl, Vector3(0, 40, -120), 95.0, 0.035, 0.0])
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
	worlds[world].tick(t, dt)
