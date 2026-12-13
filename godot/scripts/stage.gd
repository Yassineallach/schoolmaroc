class_name Stage
extends Node3D
## Persistent environment: sky, sun, slime sea, clouds and floating decorations.

var env: Environment
var sun: DirectionalLight3D
var sea: MeshInstance3D
var decor: Node3D
var clouds: Array = []
var t := 0.0
var quality := "high"

const SEA_SHADER := """
shader_type spatial;
render_mode cull_disabled;
uniform vec4 deep : source_color = vec4(0.55, 0.25, 0.85, 1.0);
uniform vec4 shallow : source_color = vec4(1.0, 0.45, 0.8, 1.0);
uniform vec4 foam : source_color = vec4(1.0, 0.85, 0.97, 1.0);
varying vec3 wpos;
void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(w.x * 0.18 + TIME * 1.3) * 0.25 + cos(w.z * 0.15 + TIME * 1.1) * 0.25;
	wpos = w;
}
void fragment() {
	float n = sin(wpos.x * 0.35 + TIME * 0.9) * cos(wpos.z * 0.3 - TIME * 0.7);
	n += 0.5 * sin((wpos.x + wpos.z) * 0.8 + TIME * 1.7);
	float bands = smoothstep(0.75, 0.95, fract(n * 0.8 + 0.5));
	float dist = clamp(length(wpos.xz - vec2(0.0, -80.0)) / 260.0, 0.0, 1.0);
	vec3 col = mix(shallow.rgb, deep.rgb, dist * 0.9 + 0.1 * n);
	col = mix(col, foam.rgb, bands * 0.55);
	ALBEDO = col;
	ROUGHNESS = 0.18;
	SPECULAR = 0.6;
	EMISSION = col * 0.18;
}
"""

func _ready() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4aa8ff")
	sm.sky_horizon_color = Color("ffd6f2")
	sm.ground_horizon_color = Color("ffd6f2")
	sm.ground_bottom_color = Color("b98cff")
	sm.sun_angle_max = 20.0
	sm.sky_curve = 0.12
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.05
	env.fog_enabled = true
	env.fog_light_color = Color("ffd8f0")
	env.fog_density = 0.0045
	env.fog_sky_affect = 0.0
	env.fog_height = -30
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.rotation = Vector3(deg_to_rad(-52), deg_to_rad(-35), 0)
	sun.light_energy = 1.25
	sun.light_color = Color("fff3e3")
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 60.0
	sun.shadow_blur = 1.5
	add_child(sun)

	sea = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(900, 900)
	pm.subdivide_width = 60
	pm.subdivide_depth = 60
	sea.mesh = pm
	var sh := Shader.new()
	sh.code = SEA_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = sh
	sea.material_override = mat
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

	decor = Node3D.new()
	add_child(decor)
	_build_decor()
	set_sea(-12.0)
	apply_quality(G.setting("quality"))

func set_sea(y: float) -> void:
	sea.position = Vector3(0, y, -80)
	decor.position.y = y

func follow(p: Vector3) -> void:
	# Keep the sea centred so its edge never shows.
	sea.position.x = snappedf(p.x, 30.0)
	sea.position.z = snappedf(p.z, 30.0)

func apply_quality(q: String) -> void:
	quality = q
	sun.shadow_enabled = q != "low"
	sun.directional_shadow_max_distance = 45.0 if q == "medium" else 70.0
	env.fog_enabled = q != "low"
	env.adjustment_enabled = q == "high"
	for c in clouds:
		c.visible = q != "low" or c.get_index() % 2 == 0

func _build_decor() -> void:
	var cloud_m := Mats.mat(Color(1, 1, 1), 0.9, 0.0, Color(1, 0.94, 0.98), 0.25)
	var puff := SphereMesh.new()
	puff.radius = 1.0
	puff.height = 2.0
	puff.radial_segments = 12
	puff.rings = 6
	for i in 18:
		var a := randf() * TAU
		var r := randf_range(110, 220)
		var g := Node3D.new()
		g.position = Vector3(cos(a) * r, randf_range(25, 60), -80 + sin(a) * r)
		for k in 5:
			var mi := MeshInstance3D.new()
			mi.mesh = puff
			mi.material_override = cloud_m
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var s := randf_range(5, 11)
			mi.scale = Vector3(s, s * 0.6, s)
			mi.position = Vector3(k * 7 - 14 + randf_range(-2, 2), randf_range(-2, 2), randf_range(-3, 3))
			g.add_child(mi)
		g.set_meta("speed", randf_range(0.5, 1.6))
		add_child(g)
		clouds.append(g)
	# floating toys bobbing in the sea
	var shapes: Array[Mesh] = []
	var tor := TorusMesh.new()
	tor.inner_radius = 1.6
	tor.outer_radius = 3.0
	shapes.append(tor)
	var sp := SphereMesh.new()
	sp.radius = 2.5
	sp.height = 5
	shapes.append(sp)
	var pr := PrismMesh.new()
	pr.size = Vector3(4, 4, 4)
	shapes.append(pr)
	var cols := [Color("ffd23f"), Color("4cc9f0"), Color("3ccf7a"), Color("ff8c42"), Color("8b5cf6"), Color("ff6fae")]
	for i in 26:
		var mi := MeshInstance3D.new()
		mi.mesh = shapes[i % shapes.size()]
		mi.material_override = Mats.mat(cols[i % cols.size()], 0.3)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var side := -1 if i % 2 else 1
		mi.position = Vector3(side * randf_range(30, 90), 0.5, randf_range(-230, 60))
		mi.rotation = Vector3(randf() * 0.5, randf() * TAU, randf() * 0.5)
		mi.set_meta("ph", randf() * 6.0)
		decor.add_child(mi)

func _process(dt: float) -> void:
	t += dt
	for g in clouds:
		g.position.x += g.get_meta("speed") * dt
		if g.position.x > 240:
			g.position.x = -240
	for mi in decor.get_children():
		var ph: float = mi.get_meta("ph")
		mi.position.y = sin(t * 0.8 + ph) * 0.6
		mi.rotation.y += dt * 0.15
