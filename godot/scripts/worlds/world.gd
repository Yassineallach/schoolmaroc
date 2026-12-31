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
uniform float calm = 0.0;
varying vec3 own;
void vertex() {
	vec3 mine = OUTPUT_IS_SRGB ? INSTANCE_CUSTOM.rgb : pow(INSTANCE_CUSTOM.rgb, vec3(2.2));      // the engine hands it over as it is
	vec3 t = mix(tint, mine, many);
	own = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2))) * mix(vec3(1.0), t, COLOR.a);
}
void fragment() {
	float far = length(VERTEX);
	// beyond the rides next to the course everything turns into quiet shapes in the colour of the air
	float air = mix(veil * (0.06 + 0.94 * smoothstep(35.0, 200.0, far)), 1.0, calm * smoothstep(75.0, 220.0, far));
	ALBEDO = mix(own, haze, air);
	ROUGHNESS = rough;
	SPECULAR = 0.4 * (1.0 - air);
	EMISSION = own * lamp * UV.x * spill * (1.0 - air);
}
"""
## Islands and hills: the corner colour is lawn or sand, its alpha says how much of the place is bare rock. The layers of
## the rock and the tufts in the grass are painted here, dot by dot, so they stay sharp on few triangles. uv.y = open sky.
const LAND := """
shader_type spatial;
render_mode diffuse_lambert, specular_schlick_ggx;
uniform vec3 tint : source_color = vec3(1.0);
uniform float many = 0.0;
uniform sampler2D marks : repeat_enable, filter_linear_mipmap;
uniform vec3 rock_a : source_color = vec3(0.98, 0.62, 0.42);
uniform vec3 rock_b : source_color = vec3(0.92, 0.45, 0.36);
uniform vec3 rock_c : source_color = vec3(1.0, 0.78, 0.55);
uniform vec3 deep : source_color = vec3(0.30, 0.22, 0.52);      // colour of the hollows
uniform vec3 haze : source_color = vec3(1.0);
uniform float veil = 0.0;
uniform float calm = 0.0;                                        // how quiet the far land gets
uniform float layer = 5.6;
uniform float ragged = 0.0;                                      // how torn the edge between snow and rock is
uniform float gloss = 0.25;
varying vec3 own;
varying float stone;
varying vec3 at;
varying vec3 up;
void vertex() {
	own = OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2));
	stone = COLOR.a;
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0)).xyz;
	up = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}
void fragment() {
	vec3 n = normalize(up);
	float soft = texture(marks, at.xz / 21.0 + at.y * 0.013).g;
	vec2 side = vec2(abs(n.x) > abs(n.z) ? at.z : at.x, at.y);
	float stroke = texture(marks, side / vec2(9.0, 7.0)).b;
	float h = (at.y + (soft - 0.5) * 1.7) / layer;
	float e = clamp(fwidth(h) * 1.2, 0.02, 0.4);
	float p = fract(h * 0.5) * 2.0;
	vec3 rock = mix(rock_a, rock_b, smoothstep(0.62 - e, 0.62 + e, p) - smoothstep(1.02 - e, 1.02 + e, p));
	rock = mix(rock, rock_c, smoothstep(1.32 - e, 1.32 + e, p) - smoothstep(1.72 - e, 1.72 + e, p));
	// far away the layers melt into one colour
	float far = length(VERTEX);
	rock = mix(rock, mix(rock_a, rock_c, 0.35), 0.8 * smoothstep(0.0, 0.4, calm) * smoothstep(45.0, 130.0, far));
	rock *= mix(0.90 + 0.20 * stroke, 1.0, smoothstep(50.0, 130.0, far));
	rock = mix(rock, rock_c, smoothstep(0.45, 0.9, n.y) * 0.45);
	float lawn = smoothstep(0.55, 0.85, n.y) * step(own.b, own.g * 0.72) * step(own.r, own.g * 0.92);
	float tuft = texture(marks, at.xz / 8.5).r * lawn * (1.0 - smoothstep(60.0, 130.0, length(VERTEX)));
	vec3 col = mix(own * (0.93 + 0.14 * soft), own * vec3(1.25, 1.18, 0.85) + 0.03, tuft * 0.55);
	float torn = texture(marks, side / vec2(26.0, 34.0)).g - 0.5 + (stroke - 0.5) * 0.35;
	col = mix(col, rock, smoothstep(0.46 - 0.03 * (1.0 - ragged), 0.54 + 0.03 * (1.0 - ragged), stone + torn * ragged));
	float open = clamp(UV.y, 0.0, 1.0);
	col = mix(col * mix(deep, vec3(1.0), 0.32), col, smoothstep(0.05, 0.95, open));
	float air = mix(veil * smoothstep(40.0, 260.0, far), 1.0, calm * smoothstep(95.0, 260.0, far));
	ALBEDO = mix(col * mix(vec3(1.0), tint, 0.0), haze, air);
	ROUGHNESS = 0.8;
	SPECULAR = gloss * (1.0 - air);
}
"""
## Clouds: no light of the engine, only the side that looks to the sun, the sky above and the shade below.
const CLOUD := """
shader_type spatial;
render_mode unshaded;
uniform vec3 lit : source_color = vec3(1.0);
uniform vec3 dim : source_color = vec3(0.72, 0.80, 0.98);
uniform vec3 tint : source_color = vec3(1.0);
uniform float many = 0.0;
varying vec3 n;
varying float open;
void vertex() {
	n = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	open = UV.y;
}
void fragment() {
	vec3 d = normalize(n);
	float light = dot(d, normalize(vec3(0.45, 0.72, 0.52))) * 0.5 + 0.5;
	light = smoothstep(0.22, 0.74, light) * mix(0.25, 1.0, smoothstep(0.15, 0.95, open));
	ALBEDO = mix(dim, lit, light);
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
uniform float calm = 0.0;
varying vec3 own;
varying float lit;
void vertex() {
	own = (OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb, vec3(2.2))) * mix(vec3(1.0), mix(tint, OUTPUT_IS_SRGB ? INSTANCE_CUSTOM.rgb : pow(INSTANCE_CUSTOM.rgb, vec3(2.2)), many), COLOR.a);
	float chase = smoothstep(0.25, 0.6, abs(fract(UV.x - TIME * 0.55) * 2.0 - 1.0));
	float twinkle = 0.5 + 0.5 * sin(TIME * 2.6 + UV.x * 6.283);
	float beat = UV.y < 0.25 ? 1.0 : (UV.y < 0.75 ? chase : twinkle);
	lit = mix(mix(0.62, 1.0, beat), 0.85, still);
}
void fragment() {
	float round_ = mix(0.66, 1.0, clamp(dot(NORMAL, VIEW), 0.0, 1.0));      // a bulb, not a flat dot
	float far = length(VERTEX);
	ALBEDO = mix(own * lit * power * round_, haze, max(0.7 * veil * smoothstep(30.0, 150.0, far), calm * smoothstep(75.0, 220.0, far)));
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
	for k in ["common", "show", "props", "arenas", "finals", "games", "tricks", "giants", "lagoon", "fair", "alps"]:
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
		m.set_shader_parameter("calm", float(d.get("calm", 0.4)))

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

## One toy, ready to stand anywhere. A changed mesh of it can be given, see pulled() and widened().
static func prop(of: String, what: String, tint := Color.WHITE, mesh: Mesh = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh if mesh else pick(of, what)
	for i in mi.mesh.get_surface_count():
		var m := skin(mi.mesh.surface_get_material(i))
		m.set_shader_parameter("tint", tint)
		mi.set_surface_override_material(i, m)
	return mi

static var _pulled := {}

## The same toy in another size, without squashing its ends: what lies beyond `b` moves out by `add` as it is, what lies
## within `a` of the middle stays, and only the part in between is stretched.
static func pulled(of: String, what: String, add: Vector3, a: Vector3, b: Vector3) -> Mesh:
	return _reshaped(of, what, "%s|%s|%s" % [add, a, b], func(v: Vector3) -> Vector3:
		for i in 3:
			if add[i] != 0.0:
				v[i] += signf(v[i]) * add[i] * clampf((absf(v[i]) - a[i]) / (b[i] - a[i]), 0.0, 1.0)
		return v)

## A round toy with another radius; its rim keeps its shape.
static func widened(of: String, what: String, add: float, a: float, b: float) -> Mesh:
	return _reshaped(of, what, "%s|%s|%s" % [add, a, b], func(v: Vector3) -> Vector3:
		var d := Vector2(v.x, v.z).length()
		if d < 0.001:
			return v
		var k := 1.0 + add * clampf((d - a) / (b - a), 0.0, 1.0) / d
		return Vector3(v.x * k, v.y, v.z * k))

static func _reshaped(of: String, what: String, how: String, fn: Callable) -> Mesh:
	var key := "%s|%s|%s" % [of, what, how]
	if not _pulled.has(key):
		var from := pick(of, what)
		var out := ArrayMesh.new()
		for i in from.get_surface_count():
			var all := from.surface_get_arrays(i)
			var at: PackedVector3Array = all[Mesh.ARRAY_VERTEX]
			for n in at.size():
				at[n] = fn.call(at[n])
			all[Mesh.ARRAY_VERTEX] = at
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, all)
			out.surface_set_material(i, from.surface_get_material(i))
		_pulled[key] = out
	return _pulled[key]

## The shader for a part of a toy, by the name its material got in Blender.
static func skin(made: Material) -> ShaderMaterial:
	var kind := made.resource_name.get_slice(".", 0) if made != null else "paint"
	var m := ShaderMaterial.new()
	m.shader = shader({"glow": GLOW, "land": LAND, "frost": LAND, "peak": LAND, "cloud": CLOUD}.get(kind, PAINT))
	if kind in ["land", "frost", "peak"]:
		m.set_shader_parameter("marks", load("res://assets/textures/land.png"))
	if kind in ["frost", "peak"]:                      # violet rock under snow
		for k in [["rock_a", "9488cc"], ["rock_b", "776bb4"], ["rock_c", "bfb0e4"], ["deep", "4a5fc4"]]:
			m.set_shader_parameter(k[0], Color(k[1]))
	if kind == "glow":
		m.set_shader_parameter("still", 1.0 if G.calm() else 0.0)
	if kind == "peak":
		m.set_shader_parameter("layer", 12.0)
		m.set_shader_parameter("ragged", 0.34)
	return m

func _mat(made: Material, tint: Color, many := false) -> ShaderMaterial:
	var kind := made.resource_name.get_slice(".", 0) if made != null else "paint"
	var key := "%s|%s|%s" % [kind, tint.to_html(), many]
	if not _by_tint.has(key):
		var m := skin(made)
		m.set_shader_parameter("tint", tint)
		m.set_shader_parameter("many", 1.0 if many else 0.0)
		(glows if kind == "glow" else paints).append(m)
		_by_tint[key] = m
	return _by_tint[key]

func _dress(mi: GeometryInstance3D, mesh: Mesh, tint: Color, many := false) -> void:
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mesh.get_surface_count():
		var made := mesh.surface_get_material(i)
		var m := _mat(made, tint, many)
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

static var _dressed := {}

## Many copies of a toy for the courses, each with its own tint.
static func copies(of: String, what: String, places: Array, tints: Array, to: Node3D) -> MultiMeshInstance3D:
	var key := of + "|" + what
	if not _dressed.has(key):
		var made: Mesh = pick(of, what).duplicate()
		for i in made.get_surface_count():
			var m := skin(made.surface_get_material(i))
			m.set_shader_parameter("tint", Color.WHITE)
			m.set_shader_parameter("many", 1.0)
			made.surface_set_material(i, m)
		_dressed[key] = made
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = _dressed[key]
	mm.instance_count = places.size()
	for i in places.size():
		mm.set_instance_transform(i, places[i])
		mm.set_instance_custom_data(i, tints[i % tints.size()])
		mm.set_instance_color(i, Color.WHITE)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	to.add_child(mi)
	return mi

static func at(p: Vector3, yaw := 0.0, size := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), p)
