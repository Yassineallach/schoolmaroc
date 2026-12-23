class_name World
extends Node3D
## Scenery of one world. The toys come from a GLB made by tools/blender/world_<name>.py; every toy is one mesh
## with a painted and a glowing part. Subclasses place them and move them in tick().

const PAINT := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(1.0);
uniform float many = 0.0;                 // 1 = copies of a MultiMesh, each with its own tint
uniform vec3 lamp : source_color = vec3(1.0, 0.8, 0.5);
uniform float spill = 0.9;                // light that the toy's own bulbs throw on it
uniform float rough = 0.45;
// the air: far scenery fades into its colour, so that the racers and the course stand out in front of it
uniform vec3 haze : source_color = vec3(1.0);
uniform float veil = 0.0;
varying vec3 own;
void vertex() {
	vec3 t = mix(tint, INSTANCE_CUSTOM.rgb, many);
	own = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2))) * mix(vec3(1.0), t, COLOR.a);
}
void fragment() {
	float air = veil * (0.22 + 0.78 * smoothstep(18.0, 125.0, length(VERTEX)));
	ALBEDO = mix(own, haze, air);
	ROUGHNESS = rough;
	SPECULAR = 0.4 * (1.0 - air);
	EMISSION = own * lamp * UV.x * spill * (1.0 - air);
}
"""
## uv.x = moment in the blinking; uv.y = 0 steady, 0.5 chasing, 1 twinkling
const GLOW := """
shader_type spatial;
render_mode unshaded;
uniform float power = 1.25;
uniform float still = 0.0;                // 1 = no blinking (reduced motion)
uniform vec3 tint : source_color = vec3(1.0);
uniform float many = 0.0;
uniform vec3 haze : source_color = vec3(1.0);
uniform float veil = 0.0;
varying vec3 own;
varying float lit;
void vertex() {
	own = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2))) * mix(vec3(1.0), mix(tint, INSTANCE_CUSTOM.rgb, many), COLOR.a);
	float chase = smoothstep(0.25, 0.6, abs(fract(UV.x - TIME * 0.55) * 2.0 - 1.0));
	float twinkle = 0.5 + 0.5 * sin(TIME * 2.6 + UV.x * 6.283);
	float beat = UV.y < 0.25 ? 1.0 : (UV.y < 0.75 ? chase : twinkle);
	lit = mix(mix(0.42, 1.0, beat), 0.85, still);
}
void fragment() {
	ALBEDO = mix(own * lit * power, haze, 0.7 * veil * smoothstep(30.0, 150.0, length(VERTEX)));
}
"""

static var _shaders := {}
var toys := {}
var stage: Stage
var paints: Array[ShaderMaterial] = []
var glows: Array[ShaderMaterial] = []
var _by_tint := {}
## Scenery left out when the graphics are on low.
var extras: Array[Node3D] = []

static var _scenes := {}

## Reads the toys of all worlds during the loading screen, so the first round there starts without a wait.
static func fetch() -> void:
	for k in ["fair", "alps"]:
		scene_of(k)

static func scene_of(k: String) -> PackedScene:
	if not _scenes.has(k):
		_scenes[k] = load("res://assets/worlds/%s.glb" % k)
	return _scenes[k]

static func shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]

func setup(s: Stage) -> void:
	stage = s

func build() -> void:
	pass

func tick(_t: float, _dt: float) -> void:
	pass

func set_mood(d: Dictionary) -> void:
	for m in paints + glows:
		m.set_shader_parameter("haze", Color(d.get("haze", d.fog)))
		m.set_shader_parameter("veil", float(d.get("veil", 0.0)))

func set_sea(y: float) -> void:
	position.y = y

## Where the course ends (z). Long courses get more scenery along the way.
func set_end(_z: float) -> void:
	pass

func apply_quality(q: String) -> void:
	for n in extras:
		n.visible = q != "low"
	# weak phones draw every second tree, lamp and cloud
	for n in find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_meta("thin"):
			n.multimesh.visible_instance_count = n.multimesh.instance_count / 2 if q == "low" else -1

# ---------------------------------------------------------------- toys

func load_toys(k: String) -> void:
	var inst: Node = scene_of(k).instantiate()
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		toys[String(mi.name)] = mi.mesh
	inst.free()

static var _picked := {}

## One toy of a world as a plain mesh, for the courses.
static func pick(of: String, what: String) -> Mesh:
	if not _picked.has(of):
		var all := {}
		var inst: Node = scene_of(of).instantiate()
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			all[String(mi.name)] = mi.mesh
		inst.free()
		_picked[of] = all
	return _picked[of][what]

## One toy, ready to stand anywhere.
static func prop(of: String, what: String, tint := Color.WHITE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = pick(of, what)
	for i in mi.mesh.get_surface_count():
		var made := mi.mesh.surface_get_material(i)
		var m := ShaderMaterial.new()
		m.shader = shader(GLOW if made != null and made.resource_name.begins_with("glow") else PAINT)
		m.set_shader_parameter("tint", tint)
		mi.set_surface_override_material(i, m)
	return mi

func _mat(glow: bool, tint: Color, many := false) -> ShaderMaterial:
	var key := "%s|%s|%s" % [glow, tint.to_html(), many]
	if not _by_tint.has(key):
		var m := ShaderMaterial.new()
		m.shader = shader(GLOW if glow else PAINT)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("many", 1.0 if many else 0.0)
		(glows if glow else paints).append(m)
		_by_tint[key] = m
	return _by_tint[key]

func _dress(mi: GeometryInstance3D, mesh: Mesh, tint: Color, many := false) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		var made := mesh.surface_get_material(i)
		var m := _mat(made != null and made.resource_name.begins_with("glow"), tint, many)
		if many:
			mesh.surface_set_material(i, m)
		else:
			(mi as MeshInstance3D).set_surface_override_material(i, m)

func toy(what: String, xf := Transform3D.IDENTITY, tint := Color.WHITE, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = toys[what]
	mi.transform = xf
	_dress(mi, mi.mesh, tint)
	(parent if parent else self).add_child(mi, true)
	return mi

## Many copies in one go, each with its own tint.
func many(what: String, places: Array, tints: Array, parent: Node3D = null) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true               # without colours of their own, copies are black in the OpenGL renderer of older phones
	mm.use_custom_data = true
	var mesh: Mesh = toys[what].duplicate()
	mm.mesh = mesh
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_custom_data(i, tints[i % tints.size()])
		mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.name = what + "s"
	mi.multimesh = mm
	mi.set_meta("places", places)
	_dress(mi, mesh, Color.WHITE, true)
	(parent if parent else self).add_child(mi, true)
	return mi

static func at(p: Vector3, yaw := 0.0, size := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), p)
