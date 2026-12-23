extends World
## Frosty Peaks: high up between snowy mountains, above a sea of clouds.

const RED := Color("ff5a68")
const BLUE := Color("4f9dff")
const GOLD := Color("ffc93c")
const TEAL := Color("2fc3bf")
const VIOLET := Color("9b7bff")
const ORANGE := Color("ff9550")
const WOOD := Color("d08a58")
const ROPE := Vector3(47, 6, 62)         # where the cableway starts; it runs along -z

var cabins: Array = []          # [node, side, phase]
var flyers: Array = []          # [node, centre, radius, speed, phase]
var birds: MultiMeshInstance3D
var smoke: MultiMeshInstance3D
var chimneys: Array[Vector3] = []
var snow: MeshInstance3D
var snow_mat: ShaderMaterial
var lights: Node3D
var light_mat: ShaderMaterial
var hero: MascotModel
var heap_mat: ShaderMaterial
var snowmen: Array = []

const NEXT := -332.0           # so far on stands the second valley, for the long courses
var ahead := []                # what always stands behind the finish: [node, z]
var beside: Array[Node] = []   # what the second valley repeats
var valley: Node3D

func build() -> void:
	load_toys("alps")
	_mountains()
	_heaps()
	_villages()
	beside.assign(get_children().filter(func(n): return (n is MeshInstance3D or n is MultiMeshInstance3D) and not ahead.any(func(a): return a[0] == n) and not extras.has(n)))
	_cableway()
	_air()

func _mountains() -> void:
	for k in 7:                                      # the horizon
		var a := TAU * k / 7.0 + 0.2
		var n := toy("ridge", Transform3D(Basis(Vector3.UP, -a + PI / 2), Vector3(cos(a) * 285, -6, -70 + sin(a) * 285)))
		if k == 5:
			ahead.append([n, n.position.z])
		elif k % 2 and k > 3:
			extras.append(n)
	for m in [["peak_a", Vector3(-98, 0, -96), 0.4, 1.0], ["peak_b", Vector3(104, 0, -142), 2.0, 1.15], ["peak_c", Vector3(-74, 0, -196), 1.0, 1.1], ["peak_a", Vector3(70, 0, -232), 3.6, 1.2], ["peak_b", Vector3(-112, 0, 16), 4.4, 0.95], ["peak_c", Vector3(108, 0, -28), 5.2, 1.15], ["peak_a", Vector3(64, 0, 112), 1.5, 0.9], ["peak_b", Vector3(-58, 0, 122), 0.3, 0.9]]:
		toy(m[0], at(m[1], m[2], m[3]))
	ahead.append([toy("peak_c", at(Vector3(-10, 0, -338), 2.4, 1.75)), -338.0])

func set_end(z: float) -> void:
	for a in ahead:
		a[0].position.z = a[1] + minf(0.0, z + 255.0)
	if z < NEXT and valley == null:
		valley = Node3D.new()
		add_child(valley)
		valley.position.z = NEXT
		for n in beside:
			if not n.name.begins_with("ridge") or absf(n.position.x) > 200.0:
				var twin := n.duplicate(0)
				valley.add_child(twin)
				twin.name = n.name
	if valley:
		valley.visible = z < NEXT

## Round heaps on the sea of clouds, so that it can be read as clouds from every side.
const HEAP := """
shader_type spatial;
render_mode unshaded;
uniform vec4 deep : source_color;
uniform vec4 shallow : source_color;
varying vec3 n;
varying float up;
void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	VERTEX *= 1.0 + 0.035 * sin(TIME * 0.6 + o.x);
	n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	up = NORMAL.y;
}
void fragment() {
	float light = clamp(dot(normalize(n), normalize(vec3(-0.5, 0.75, 0.43))) * 0.75 + 0.3, 0.0, 1.0);
	ALBEDO = mix(deep.rgb, shallow.rgb, light * smoothstep(-0.35, 0.55, up));
}
"""

func _heaps() -> void:
	var spots := []
	for k in 76:
		var side := -1.0 if k % 2 else 1.0
		var c := Vector3(side * randf_range(12.0, 165.0), 0, randf_range(-285.0, 105.0))
		var big := randf_range(0.7, 1.0) + absf(c.x) / 170.0
		for i in 3:
			var r := randf_range(5.0, 8.5) * big * (1.0 if i == 0 else 0.68)
			var p := c + Vector3((i - 1.0) * 6.2 * big + randf_range(-1, 1), 0, randf_range(-3.5, 3.5) * big)
			# none under the course, whose lowest pieces hang just above the clouds; flat beside it, tall further out
			if absf(p.x) - r < 16.0:
				p.x = (16.0 + r) * side
			var tall := minf(r * 0.62, 1.6 + maxf(0.0, absf(p.x) - r - 26.0) * 0.4)
			p.y = tall * 0.2 - 0.6
			spots.append(Transform3D(Basis.from_scale(Vector3(r, tall, r)), p))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Mats.ball(1.0, 12)
	mm.instance_count = spots.size()
	for i in spots.size():
		mm.set_instance_transform(i, spots[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.name = "heaps"
	mi.set_meta("thin", true)
	mi.set_meta("places", spots)
	heap_mat = ShaderMaterial.new()
	heap_mat.shader = shader(HEAP)
	mi.material_override = heap_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _villages() -> void:
	var trees := []
	var bushes := []
	var i := 0
	# [place, big, what stands there]
	for k in [[Vector3(-42, 1, -30), true, "hero"], [Vector3(40, 0, -78), true, "chalet"], [Vector3(-41, 0, -104), true, "chalet"], [Vector3(37, 1, -8), false, "snowman"], [Vector3(-34, 0, -68), false, "igloo"], [Vector3(38, 0, -128), false, "cocoa"], [Vector3(-38, 1, -150), false, "skis"], [Vector3(42, 1, -172), true, "chalet"], [Vector3(-34, 0, 14), false, "crystals"], [Vector3(-52, 0, 62), true, "chalet"], [Vector3(36, 0, 48), true, "trees"], [Vector3(0, 0, 78), false, "snowman"], [Vector3(-36, 0, -196), true, "trees"], [Vector3(30, 0, -214), false, "crystals"]]:
		var p: Vector3 = k[0]
		var big: bool = k[1]
		var yaw := atan2(-p.x, -p.z * 0.25 + 8.0)          # everything looks towards the course
		toy("knoll_big" if big else "knoll_small", at(p, i * 1.3))
		var top := p + Vector3(0, 3.2 if big else 2.7, 0)
		match k[2]:
			"chalet":
				toy("chalet", at(top + Vector3(0, -0.6, 0), yaw, 1.15), [WOOD, Color("c98a86"), Color("b98f6a"), Color("9fb0d8")][i % 4])
				chimneys.append(top + Basis(Vector3.UP, yaw) * Vector3(3.1, 13.4, -1.8))
				toy("post", at(top + Basis(Vector3.UP, yaw) * Vector3(-7.5, -0.7, 8.5), yaw))
			"snowman":
				var n := toy("snowman", at(top + Vector3(0, -0.9, 0), yaw, 0.9), [RED, BLUE][i % 2])
				snowmen.append([n, yaw, randf() * TAU])
			"igloo":
				toy("igloo", at(top + Vector3(0, -0.5, 0), yaw), RED)
			"cocoa":
				toy("cocoa", at(top + Vector3(0, -0.5, 0), yaw + 0.6, 0.95), RED)
			"skis":
				toy("skis", at(top + Vector3(0, -0.5, 0), yaw, 1.1), BLUE)
			"crystals":
				toy("crystals", at(top + Vector3(0, -0.8, 0), yaw, 1.1), Color("b9f0ff"))
			"hero":
				var g := Node3D.new()
				g.transform = at(top + Vector3(0, -0.6, 0), yaw)
				add_child(g)
				toy("sledge", Transform3D.IDENTITY, Color.WHITE, g)
				var look: Dictionary = G.DEFAULT_LOOK.duplicate()
				look.hat = "beanie"
				look.accessory = "scarf"
				hero = MascotModel.new(look)
				hero.set_shadows(false)
				hero.scale = Vector3.ONE * 9.0
				hero.position.y = 0.85 * 9.0 + 2.8
				g.add_child(hero)
		var many_trees := {"trees": 9, "chalet": 5, "hero": 3}.get(k[2], 2) as int
		for q in many_trees:
			var a := yaw + PI + (q - (many_trees - 1) / 2.0) * (0.62 if big else 0.9) if k[2] != "trees" else q * 2.4
			var r := (14.0 if big else 8.4) if k[2] != "trees" else 13.0 * sqrt((q + 0.5) / 9.0)
			var where := at(top + Vector3(sin(a) * r, -1.5 - 0.02 * r * r * (0.0 if k[2] == "trees" else 0.35), cos(a) * r), a * 3.0, randf_range(0.85, 1.25))
			(trees if (q + i) % 3 else bushes).append(where)
		i += 1
	# mixed, so that half of them is still a forest
	trees.shuffle()
	bushes.shuffle()
	many("pine_a", trees, [Color.WHITE]).set_meta("thin", true)
	many("pine_b", bushes, [Color.WHITE]).set_meta("thin", true)
	var gates := []
	for q in 10:
		var side := -1.0 if q % 2 else 1.0
		gates.append(at(Vector3(side * 25.5, 3.0 + (q % 3) * 0.7, 6 - q * 23), 0.25 * side))
	var knolls := []
	for g: Transform3D in gates:
		knolls.append(Transform3D(Basis.from_scale(Vector3(0.5, 0.75, 0.5)), g.origin + Vector3(0, -2.4, 0)))
	many("slalom", gates, [RED, BLUE])
	many("knoll_small", knolls, [Color.WHITE])

func _cableway() -> void:
	toy("cableway", Transform3D(Basis(), ROPE))
	for k in 8:
		var n := toy("cabin", Transform3D(), [RED, BLUE, GOLD, TEAL][k % 4])
		cabins.append([n, -1.0 if k % 2 else 1.0, (k / 2) / 4.0 * 5.0 + (0.6 if k % 2 else 0.0)])

func _air() -> void:
	for k in 5:
		var n := toy("knit_balloon", Transform3D(), [RED, TEAL, VIOLET, ORANGE, BLUE][k])
		flyers.append([n, Vector3([-58, 66, -30, 60, 24][k], [36, 44, 52, 40, 46][k], [-60, -100, -168, 20, -215][k]), 9.0, [0.05, 0.04, 0.06, 0.045, 0.05][k], k * 1.3])
	var flock := []
	for k in 14:
		flock.append(Transform3D())
	birds = many("bird", flock, [Color("ff9d9d"), Color("9fd0ff"), Color.WHITE, Color("ffe08a")])
	birds.custom_aabb = AABB(Vector3(-150, 0, -250), Vector3(300, 120, 350))
	# smoke from the chimneys
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Mats.ball(1.0, 10)
	mm.instance_count = chimneys.size() * 7
	smoke = MultiMeshInstance3D.new()
	smoke.multimesh = mm
	var sm: StandardMaterial3D = Mats.toy()
	sm.albedo_color = Color("eef2ff")
	sm.emission_enabled = true
	sm.emission = Color("b8c4f0")
	sm.emission_energy_multiplier = 0.25
	smoke.material_override = sm
	smoke.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(smoke)
	extras.append(smoke)
	_build_snow()
	_build_lights()

const FLAKES := 620
const BOX := Vector3(46, 26, 46)
const SNOW := """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 box = vec3(46.0, 26.0, 46.0);
uniform vec3 drift = vec3(1.6, -2.6, 0.7);
uniform float much = 1.0;
varying float fade;
varying vec2 at;
void vertex() {
	// every flake is a small square that falls through a box around the camera and comes in again on the other side
	vec3 seed = NORMAL * 0.5 + 0.5;
	vec3 p = seed * box + drift * TIME * (0.7 + 0.6 * seed.x);
	p.x += sin(TIME * 0.9 + seed.y * 40.0) * 0.7;
	p.z += cos(TIME * 0.8 + seed.x * 40.0) * 0.7;
	vec3 centre = CAMERA_POSITION_WORLD - CAMERA_DIRECTION_WORLD * -10.0;
	p = mod(p - centre, box) - box * 0.5;
	float d = length(p);
	fade = (1.0 - smoothstep(0.36, 0.5, d / box.x)) * step(fract(seed.y * 57.0), much);
	at = UV - 0.5;
	float size = (0.045 + 0.07 * fract(seed.z * 31.0)) * step(0.01, fade);
	vec3 world = centre + p + (INV_VIEW_MATRIX[0].xyz * at.x + INV_VIEW_MATRIX[1].xyz * at.y) * size * 2.0;
	fade *= smoothstep(1.2, 4.0, distance(centre + p, CAMERA_POSITION_WORLD));
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world, 1.0);
}
void fragment() {
	ALBEDO = vec3(1.0);
	ALPHA = (1.0 - smoothstep(0.28, 0.5, length(at))) * fade * 0.92;
}
"""

func _build_snow() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var uv := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in FLAKES:
		var s := Vector3(randf(), randf(), randf()) * 2.0 - Vector3.ONE
		for c in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
			v.append(Vector3.ZERO)
			n.append(s)
			uv.append(c)
		for q in [0, 1, 2, 0, 2, 3]:
			idx.append(i * 4 + q)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_CUSTOM0] = null
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	snow = MeshInstance3D.new()
	snow.mesh = m
	snow.custom_aabb = AABB(Vector3(-1000, -1000, -1000), Vector3(2000, 2000, 2000))
	snow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	snow_mat = ShaderMaterial.new()
	snow_mat.shader = shader(SNOW)
	snow.material_override = snow_mat
	add_child(snow)

const CURTAIN := """
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, fog_disabled, shadows_disabled;
uniform sampler2D noise : repeat_enable, filter_linear_mipmap;
uniform vec3 low : source_color = vec3(0.25, 1.0, 0.68);
uniform vec3 high : source_color = vec3(0.62, 0.35, 1.0);
void vertex() {
	VERTEX.z += sin(UV.x * 11.0 + TIME * 0.22) * 13.0 + sin(UV.x * 23.0 - TIME * 0.17) * 6.0;
}
void fragment() {
	float x = UV.x * 5.0 + sin(TIME * 0.05) * 0.2;
	float rays = texture(noise, vec2(x, 0.3 + TIME * 0.006)).r * 0.6 + texture(noise, vec2(x * 3.1 - TIME * 0.01, 0.7)).r * 0.4;
	float wide = texture(noise, vec2(UV.x * 0.8 + TIME * 0.008, 0.1)).b;
	float up = 1.0 - UV.y;
	float shape = smoothstep(0.0, 0.1, up) * pow(1.0 - up, 1.5);
	float side = smoothstep(0.0, 0.14, UV.x) * smoothstep(1.0, 0.86, UV.x);
	ALBEDO = mix(low, high, smoothstep(0.12, 0.75, up)) * shape * side * smoothstep(0.25, 0.9, rays) * smoothstep(0.2, 0.7, wide) * 0.95;
}
"""

func _build_lights() -> void:
	lights = Node3D.new()
	add_child(lights)
	light_mat = ShaderMaterial.new()
	light_mat.shader = shader(CURTAIN)
	light_mat.set_shader_parameter("noise", load("res://assets/textures/billow.png"))
	for k in 3:
		var q := PlaneMesh.new()
		q.orientation = PlaneMesh.FACE_Z
		q.size = Vector2(430, 95)
		q.subdivide_width = 60
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = light_mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.transform = Transform3D(Basis(Vector3.UP, [0.12, -0.3, PI - 0.2][k]) * Basis(Vector3.RIGHT, 0.25), Vector3([-20, 40, 0][k], [112, 142, 120][k], [-250, -290, 210][k]))
		lights.add_child(mi)

func set_mood(d: Dictionary) -> void:
	super(d)
	lights.visible = d.get("aurora", false)
	heap_mat.set_shader_parameter("deep", Color(d.deep))
	heap_mat.set_shader_parameter("shallow", Color(d.shallow))
	snow_mat.set_shader_parameter("much", d.get("snow", 0.45))
	for m in glows:
		m.set_shader_parameter("power", d.get("lamps", 1.1))
	for m in paints:
		m.set_shader_parameter("spill", d.get("spill", 0.35))

## Height of the rope (same formula in tools/blender/world_alps.py), u counts the masts.
static func rope(u: float) -> float:
	var k := fposmod(u, 1.0)
	return 23.0 - 20.8 * k * (1.0 - k)

func tick(t: float, dt: float) -> void:
	for c in cabins:
		var u: float = fposmod(c[2] + t * 0.075 * c[1], 5.0)
		var n: Node3D = c[0]
		n.position = ROPE + Vector3(c[1] * 4.0, rope(u), -u * 46.0)
		n.rotation = Vector3(sin(t * 1.1 + c[2]) * 0.05, 0, sin(t * 0.8 + c[2]) * 0.04)
	for f in flyers:
		var a: float = t * f[3] + f[4]
		f[0].position = f[1] + Vector3(cos(a) * f[2], sin(a * 3.0) * 1.4, sin(a) * f[2])
		f[0].rotation.y = a * 0.5
	for i in 14:
		var a := -t * 0.11 + i * 0.05 + (0.8 if i > 6 else 0.0)
		var p := Vector3(cos(a) * (62 + (i % 3) * 3.5), 30 + sin(t * 0.5 + i) * 1.6 + (i % 4) * 1.4 + 6.0 * sin(a * 2.0), -70 + sin(a) * 78 + (i % 2) * 3.0)
		var flap := sin(t * 9.0 + i * 1.7)
		birds.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.12 + flap * 0.12) * Basis.from_scale(Vector3(1.0, 1.0 + flap * 0.22, 1.0) * 0.8), p))
	for k in chimneys.size():
		for i in 7:
			var age := fposmod(t * 0.28 + i / 7.0 + k * 0.13, 1.0)
			var s := 0.35 + 1.5 * age
			s *= 1.0 - smoothstep(0.7, 1.0, age)
			smoke.multimesh.set_instance_transform(k * 7 + i, Transform3D(Basis.from_scale(Vector3.ONE * maxf(s, 0.001)), chimneys[k] + Vector3(age * age * 5.0 + sin(age * 9.0 + k) * 0.4, age * 9.0, 0)))
	for s in snowmen:
		s[0].rotation.z = sin(t * 1.6 + s[2]) * 0.05
	hero.animate(dt, {"speed": 0.0, "grounded": true, "state": "normal", "celebrate": true})

func apply_quality(q: String) -> void:
	super(q)
	snow_mat.set_shader_parameter("box", BOX if q != "low" else BOX * 0.8)
