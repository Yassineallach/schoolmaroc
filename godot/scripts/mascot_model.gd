class_name MascotModel
extends Node3D
## The playable character: the rigged mascot (or a costume such as the dinosaur) with paint, hats and extras.
## Contestants call animate() every frame; it picks the clip that fits what the body is doing.
##
## look keys: skin ("classic", "dino" or another costume from G.SKINS), suit (costume colour), upper / lower / pattern / lower_pattern /
## pattern_color (paint of the classic skin), hat, accessory.

const FEET := -0.85          # the contestant's origin is the middle of its capsule
const SIZE := 1.5            # the model is 1 m tall
const SKINS_AT := "res://assets/characters/mascot/skins/"
## The costumes of tools/blender/costumes.py share the dinosaur's bones and clips. The number is how bright their main
## colour is, so that any other colour can take its place without losing the shading.
const COSTUMES := {"shark": "3f86cf", "octopus": "8a55dd", "axolotl": "ff94bd", "bumble": "ffc21e", "toadstool": "e5322d",
	"toucan": "2c3563", "diver": "23a79a", "cactus": "43b45c"}
const LOOPS := ["Idle", "LookAround", "Walk", "Run", "Fall", "Wave", "Victory", "Dance", "Hold", "Carry", "Tumble", "Slide", "Ready", "Stretch", "Worry", "Float", "Reach", "Hoist", "Twirl", "Flex", "Backflip", "Drums", "Nap", "Giggle", "Rocket"]
const IN_PLACE := ["JumpStart", "Jump", "Fall", "Tumble"]     # the physics does the jumping, so the clip must not rise
const ARMS := ["shoulder", "upper_arm", "forearm", "hand"]
const RIG := "MascotRig/Skeleton3D"
const SPLIT := 0.33          # height where the bottom colour ends
const TW := 256
const TH := 128

## The player is marked in the stencil buffer. Wherever something else covers them, a plain shape shows through.
const MARK := 1
const SHAPE_SHADER := """
shader_type spatial;
render_mode unshaded, depth_test_inverted, depth_draw_never, shadows_disabled, fog_disabled;
stencil_mode read, write, compare_not_equal, %d;          // writes too: arm over belly stays one even tone
uniform vec4 tint : source_color = vec4(0.27, 0.22, 0.42, 0.68);
void vertex() {
	// whatever is less than a hand's breadth in front does not count, such as the floor under the feet
	vec4 at = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION = PROJECTION_MATRIX * at;
	vec4 near = PROJECTION_MATRIX * (at + vec4(0.0, 0.0, 0.35, 0.0));
	POSITION.z = near.z / near.w * POSITION.w;
}
void fragment() {
	ALBEDO = tint.rgb;
	ALPHA = tint.a;
}
""" % MARK

const PAINT_SHADER := """
shader_type spatial;
uniform sampler2D paint : source_color, filter_linear, repeat_enable;
uniform vec3 arm_color : source_color;
varying vec3 rest;
varying float arm;
void vertex() {
	rest = CUSTOM0.xyz;
	arm = CUSTOM0.w;
}
void fragment() {
	vec2 uv = vec2(atan(rest.x, rest.z) / TAU, 1.0 - clamp(rest.y, 0.0, 1.0));
	ALBEDO = mix(textureLod(paint, uv, 0.0).rgb, arm_color, smoothstep(0.4, 0.6, arm));
	ROUGHNESS = 0.6;
	SPECULAR = 0.25;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	EMISSION = (ALBEDO * 0.7 + 0.12) * edge * 0.34;
}
"""
## Repaints the green parts of a costume and leaves cream, orange, white and black alone.
const SUIT_SHADER := """
shader_type spatial;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 suit : source_color;
void fragment() {
	vec3 c = texture(atlas, UV).rgb;
	float green = smoothstep(0.15, 0.45, (c.g - max(c.r, c.b)) / max(c.g, 0.001));
	float shade = c.g / 0.46;
	ALBEDO = mix(c, suit * shade, green);
	ROUGHNESS = 0.6;
	SPECULAR = 0.4;
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	EMISSION = (ALBEDO * 0.7 + 0.12) * edge * 0.34;
}
"""

## Costumes from the workshop. Alpha marks what takes the costume colour; the vertex colour marks glossy parts (red)
## and the face (green), which has the colour of the racer inside.
const COSTUME_SHADER := """
shader_type spatial;
uniform sampler2D atlas : source_color, filter_linear_mipmap;
uniform vec3 suit : source_color;
uniform vec3 own : source_color;
uniform vec3 face : source_color;
uniform bool dyed = false;
const vec3 LUM = vec3(0.30, 0.59, 0.11);
void fragment() {
	vec4 c = texture(atlas, UV);
	vec3 col = c.rgb;
	if (dyed) {
		col = mix(col, suit * min(dot(col, LUM) / dot(own, LUM), 1.6), c.a);
	}
	col = mix(col, face * min(dot(col, LUM) / 0.42, 1.25), COLOR.g);
	ALBEDO = col;
	ROUGHNESS = mix(0.62, 0.16, COLOR.r);
	SPECULAR = mix(0.35, 0.6, COLOR.r);
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.6);
	EMISSION = (ALBEDO * 0.7 + 0.12) * edge * 0.34 * (1.0 - 0.6 * COLOR.r);
}
"""

## Loose parts swing by themselves: pull back into place, damping, wind, furthest angle, weight.
const LOOSE := {"sw_fin": [150.0, 8.0, 1.2, 0.30, 0.0], "sw_Tent": [70.0, 5.0, 1.0, 0.55, 0.0], "sw_gill": [95.0, 5.0, 1.6, 0.60, 0.0],
	"sw_ant": [105.0, 4.0, 1.2, 0.75, 0.0], "sw_wing": [190.0, 9.0, 1.0, 0.35, 0.0], "sw_cap": [240.0, 10.0, 1.2, 0.15, 0.0],
	"sw_crest": [130.0, 6.0, 1.8, 0.55, 0.0], "sw_gauge": [30.0, 2.6, 0.5, 1.2, 9.0], "sw_flower": [115.0, 4.5, 1.6, 0.50, 0.0],
	"tail.1": [110.0, 8.0, 0.7, 0.35, 0.0], "tail.2": [80.0, 6.0, 0.7, 0.45, 0.0]}

static var _shaders := {}
static var _mats := {}
static var _paint := {}
static var _parts := {}      # per model file: {scene, mesh, library, front, back, side}

var look: Dictionary
var hq := false
var team = null              # Color while a team round is on
var squash: Node3D
var root: Node3D
var player: AnimationPlayer
var skeleton: Skeleton3D
var mesh: MeshInstance3D
var part: Dictionary
var hat: Node3D
var acc: Node3D
var spinner: Node3D
var halo: Node3D
var cape: Node3D
var marker: Node3D
var badge: Node3D
var clip := ""
var skin := ""
var shadows := true

var sq := 1.0
var sq_v := 0.0
## Floppy lean: a loose spring that trails behind whatever the body does (x = sideways, y = forward).
var lean := Vector2.ZERO
var lean_v := Vector2.ZERO
var bob := 0.0
var t := randf() * 10.0
var air_t := 0.0
var land_t := 0.0
var was_air := false
var owed := 0.0
var happy := "Victory"
var ran := 0.0               # how fast it ran a moment ago: tells a sudden stop
var stop_t := 0.0
## Limp arms while it is knocked over: where each hand hangs (in the world) and how that swings.
var limp := [Vector3.DOWN, Vector3.DOWN]
var limp_v := [Vector3.ZERO, Vector3.ZERO]
var arm_bones := PackedInt32Array()
var see_through := false
var tall := 0.0              # how much further up a costume reaches than the bare mascot
var loose: Array = []        # per loose bone: bone, parent, length, numbers from LOOSE, end point, its speed, last target, wing

# ---------------------------------------------------------------- shared model data

static func _load_part(path: String) -> Dictionary:
	if _parts.has(path):
		return _parts[path]
	var scene: PackedScene = load(path)
	var inst := scene.instantiate()
	var mi: MeshInstance3D = inst.get_node(RIG + "/Mascot")
	var out := {"scene": scene, "mesh": mi.mesh, "front": {}, "back": {}, "side": {}}
	if inst.find_children("*", "AnimationPlayer", true, false).is_empty():
		var shared := _load_part(SKINS_AT + "dino_mobile.glb")
		out.library = shared.library
		out.lying = shared.lying
	else:
		out.library = _game_library(inst)
		out.lying = _lying(inst)
	if mi.mesh.get_surface_count() > 0 and (mi.mesh.surface_get_format(0) & Mesh.ARRAY_FORMAT_TEX_UV) == 0:
		out.mesh = _paintable(mi, out)
	inst.free()
	_parts[path] = out
	return out

## Where the upright body ends up at the start of "GetUp" (flat on its belly), in the model's own space.
static func _lying(inst: Node) -> Transform3D:
	var src: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	var skel: Skeleton3D = inst.get_node(RIG)
	var b := skel.find_bone("hips")
	var a := src.get_animation("GetUp")
	var path := NodePath(RIG + ":hips")
	var pose := Transform3D(Basis(a.rotation_track_interpolate(a.find_track(path, Animation.TYPE_ROTATION_3D), 0.0)), a.position_track_interpolate(a.find_track(path, Animation.TYPE_POSITION_3D), 0.0))
	var parent := skel.get_bone_global_rest(skel.get_bone_parent(b))
	var to_model: Transform3D = Transform3D(Basis().scaled(Vector3.ONE * SIZE), Vector3(0, FEET, 0)) * inst.get_node("MascotRig").transform * skel.transform
	var out: Transform3D = to_model * parent * pose * (parent * skel.get_bone_rest(b)).affine_inverse() * to_model.affine_inverse()
	out.basis = out.basis.orthonormalized()
	return out

## Copies the clips, keeps airborne ones at floor height, and adds "Carry": running with the arms held out.
static func _game_library(inst: Node) -> AnimationLibrary:
	var src: AnimationPlayer = inst.find_children("*", "AnimationPlayer", true, false)[0]
	var skel: Skeleton3D = inst.get_node(RIG)
	var hips: float = skel.get_bone_rest(skel.find_bone("hips")).origin.y
	var lib := AnimationLibrary.new()
	for n in src.get_animation_list():
		var a: Animation = src.get_animation(n).duplicate(true)
		if n in IN_PLACE:
			var tr := a.find_track(NodePath(RIG + ":hips"), Animation.TYPE_POSITION_3D)
			for k in a.track_get_key_count(tr):
				var p: Vector3 = a.track_get_key_value(tr, k)
				a.track_set_key_value(tr, k, Vector3(p.x, hips, p.z))
		a.loop_mode = Animation.LOOP_LINEAR if n in LOOPS else Animation.LOOP_NONE
		lib.add_animation(n, a)
	var carry: Animation = src.get_animation("Run").duplicate(true)
	var hold := src.get_animation("Hold")
	carry.loop_mode = Animation.LOOP_LINEAR
	for bone in ARMS:
		for s in [".L", ".R"]:
			var path := NodePath("%s:%s%s" % [RIG, bone, s])
			var from := hold.find_track(path, Animation.TYPE_ROTATION_3D)
			var to := carry.find_track(path, Animation.TYPE_ROTATION_3D)
			if from < 0:
				continue
			if to >= 0:
				carry.remove_track(to)
			to = carry.add_track(Animation.TYPE_ROTATION_3D)
			carry.track_set_path(to, path)
			carry.rotation_track_insert_key(to, 0.0, hold.rotation_track_interpolate(from, 0.0))
	lib.add_animation("Carry", carry)
	return lib

## Stores each vertex's rest position and "is this an arm" in CUSTOM0, so paint stays put while the body bends.
static func _paintable(mi: MeshInstance3D, out: Dictionary) -> ArrayMesh:
	var src: ArrayMesh = mi.mesh
	var skel: Skeleton3D = mi.get_parent()
	var is_arm := {}
	for i in mi.skin.get_bind_count():
		var bone := mi.skin.get_bind_name(i)
		if bone == "":
			bone = skel.get_bone_name(mi.skin.get_bind_bone(i))
		is_arm[i] = ARMS.has(str(bone).get_slice(".", 0))
	var dst := ArrayMesh.new()
	for s in src.get_surface_count():
		var arr := src.surface_get_arrays(s)
		var info := RenderingServer.mesh_get_surface(src.get_rid(), s)
		var pos: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arr[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
		var per := bones.size() / pos.size()
		var extra := PackedFloat32Array()
		extra.resize(pos.size() * 4)
		for i in pos.size():
			var w := 0.0
			for k in per:
				if is_arm[bones[i * per + k]]:
					w += weights[i * per + k]
			extra[i * 4] = pos[i].x
			extra[i * 4 + 1] = pos[i].y
			extra[i * 4 + 2] = pos[i].z
			extra[i * 4 + 3] = w
			if s == 0 and w < 0.3:
				# outline of the body, used to seat hats and extras
				var row := int(pos[i].y * 25.0)
				if absf(pos[i].x) < 0.09 and pos[i].z > 0.1:
					out.front[row] = maxf(out.front.get(row, 0.0), pos[i].z)
				elif absf(pos[i].x) < 0.09 and pos[i].z < -0.1:
					out.back[row] = minf(out.back.get(row, 0.0), pos[i].z)
				out.side[row] = maxf(out.side.get(row, 0.0), absf(pos[i].x))
		arr[Mesh.ARRAY_CUSTOM0] = extra
		var lods := {}
		for l in info.get("lods", []):
			var bytes: PackedByteArray = l.index_data
			var idx := PackedInt32Array()
			if pos.size() <= 65536:
				idx.resize(bytes.size() / 2)
				for i in idx.size():
					idx[i] = bytes.decode_u16(i * 2)
			else:
				idx = bytes.to_int32_array()
			lods[l.edge_length] = idx
		var flags := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		flags |= src.surface_get_format(s) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS
		dst.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], lods, flags)
		dst.surface_set_material(s, src.surface_get_material(s))
	return dst

static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]

# ---------------------------------------------------------------- painting

static func _disc(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	var W := img.get_width()
	for yy in range(int(cy - ry), int(cy + ry) + 1):
		if yy < 0 or yy >= img.get_height():
			continue
		var k := 1.0 - pow((yy - cy) / ry, 2)
		if k < 0:
			continue
		var hw := rx * sqrt(k)
		var x0 := int(round(cx - hw))
		var x1 := int(round(cx + hw))
		for off in [0, W, -W]:
			var a := clampi(x0 + off, 0, W)
			var b := clampi(x1 + off, 0, W)
			if b > a:
				img.fill_rect(Rect2i(a, yy, b - a, 1), c)

static func _star(img: Image, cx: float, cy: float, r: float, c: Color) -> void:
	_disc(img, cx, cy, r * 0.45, r * 0.45, c)
	for k in 5:
		var a := -PI / 2 + k * TAU / 5
		for s in 4:
			var f := 0.45 + s * 0.17
			_disc(img, cx + cos(a) * r * f, cy + sin(a) * r * f, r * (0.3 - s * 0.06), r * (0.3 - s * 0.06), c)

static func _heart(img: Image, cx: float, cy: float, s: float, c: Color) -> void:
	_disc(img, cx - s * 0.45, cy - s * 0.2, s * 0.5, s * 0.5, c)
	_disc(img, cx + s * 0.45, cy - s * 0.2, s * 0.5, s * 0.5, c)
	for i in 6:
		var w := s * (0.95 - i * 0.16)
		img.fill_rect(Rect2i(int(cx - w), int(cy + i * s * 0.14), int(w * 2), int(ceil(s * 0.15))), c)

static func _pattern(img: Image, kind: String, col: Color, y0: int, h: int) -> void:
	var W := img.get_width()
	match kind:
		"stripes":
			var y := y0 + 3
			while y < y0 + h:
				img.fill_rect(Rect2i(0, y, W, mini(7, y0 + h - y)), col)
				y += 14
		"dots":
			var row := 0
			var y := y0 + 6
			while y < y0 + h + 4:
				var x := (row % 2) * 11
				while x < W + 11:
					_disc(img, x, y, 4, 5, col)
					x += 22
				y += 13
				row += 1
		"zigzag":
			var y := y0 + 7
			while y < y0 + h + 4:
				for x in range(0, W, 2):
					var off := absi((x % 16) - 8) * 0.75
					img.fill_rect(Rect2i(x, int(y + off), 2, 4), col)
				y += 17
		"checker":
			var s := 16
			var row := 0
			var y := y0
			while y < y0 + h:
				var x := (row % 2) * s
				while x < W:
					img.fill_rect(Rect2i(x, y, s, mini(12, y0 + h - y)), col)
					x += s * 2
				y += 12
				row += 1
		"stars":
			var row := 0
			var y := y0 + 10
			while y < y0 + h + 4:
				var x := (row % 2) * 16 + 8
				while x < W + 10:
					_star(img, x, y, 6, col)
					x += 32
				y += 20
				row += 1
		"hearts":
			var row := 0
			var y := y0 + 9
			while y < y0 + h + 4:
				var x := (row % 2) * 15 + 7
				while x < W + 10:
					_heart(img, x, y, 5, col)
					x += 30
				y += 19
				row += 1
		"split":
			img.fill_rect(Rect2i(W / 4, y0, W / 2, h), col)
		"belly":
			_disc(img, 0, y0 + h * 0.62, 35, h * 0.55, col)
		"sparkle":
			for i in 70:
				var x := fmod(i * 97.3 * 0.5, W)
				var y := y0 + fmod(i * 53.7, h)
				_star(img, x, y, 1.5 + (i % 4), Color("fff8c0"))
	# clip any overdraw from the region below/above happens naturally by caller order


static func paint_texture(lk: Dictionary) -> ImageTexture:
	var key := "%s|%s|%s|%s|%s" % [lk.upper, lk.lower, lk.pattern, lk.lower_pattern, lk.pattern_color]
	if _paint.has(key):
		return _paint[key]
	var img := Image.create(TW, TH, false, Image.FORMAT_RGBA8)
	var up := G.color(lk.upper)
	var lo := G.color(lk.lower)
	var y_split := int((1.0 - SPLIT) * TH)
	img.fill(up)
	_pattern(img, lk.pattern, G.color(lk.pattern_color), 0, y_split)
	if lk.lower != lk.upper or lk.lower_pattern != "solid":
		img.fill_rect(Rect2i(0, y_split, TW, TH - y_split), lo)
		_pattern(img, lk.lower_pattern, lo.darkened(0.14), y_split, TH - y_split)
		img.fill_rect(Rect2i(0, y_split - 2, TW, 4), lo.darkened(0.2))
	else:
		img.fill_rect(Rect2i(0, y_split, TW, TH - y_split), lo)
	_paint[key] = ImageTexture.create_from_image(img)
	return _paint[key]

func _paint_material() -> ShaderMaterial:
	var lk := look
	if team != null:
		lk = {"upper": team, "lower": team, "pattern": "solid", "lower_pattern": "solid", "pattern_color": team}
	var tex := paint_texture(lk)
	var key := "p%d%s" % [tex.get_instance_id(), lk.upper]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader(PAINT_SHADER)
		m.set_shader_parameter("paint", tex)
		m.set_shader_parameter("arm_color", G.color(lk.upper))
		_mats[key] = m
	return _mats[key]

func _costume_material() -> ShaderMaterial:
	return costume_material(skin, look.suit if team == null else team, look.upper, hq)

static func costume_material(id: String, suit: String, face: String, detailed: bool) -> ShaderMaterial:
	var key := "%s|%s|%s|%s" % [id, suit, face, detailed]
	if _mats.has(key):
		return _mats[key]
	var m := ShaderMaterial.new()
	m.shader = _shader(COSTUME_SHADER)
	m.set_shader_parameter("atlas", load(file_of(id) + ("_hq.png" if detailed else "_mobile.png")))
	m.set_shader_parameter("own", Color(COSTUMES[id]))
	m.set_shader_parameter("dyed", suit != "suit_green")
	m.set_shader_parameter("suit", G.color(suit))
	m.set_shader_parameter("face", G.color(face))
	if detailed:
		# a large picture takes 22 MB: whoever still wears one keeps it, the others tried on before are let go
		for k in _mats.keys():
			if k is String and k.ends_with("|true") and not k.begins_with(id + "|"):
				_mats.erase(k)
	_mats[key] = m
	return m

func _suit_material(original: BaseMaterial3D) -> Material:
	original.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	var suit: String = team if team != null else look.get("suit", "suit_green")
	if suit == "suit_green":
		return original                    # exactly the colours of the artwork
	var key := "s%d%s" % [original.get_instance_id(), suit]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = _shader(SUIT_SHADER)
		m.set_shader_parameter("atlas", original.albedo_texture)
		m.set_shader_parameter("suit", G.color(suit))
		_mats[key] = m
	return _mats[key]

# ---------------------------------------------------------------- construction

func _init(lk: Dictionary = {}, detailed := false) -> void:
	hq = detailed
	squash = Node3D.new()
	squash.position.y = FEET
	add_child(squash)
	set_look(lk if not lk.is_empty() else G.DEFAULT_LOOK)

static func file_of(id: String) -> String:
	return "res://assets/characters/mascot/mascot" if id == "classic" else SKINS_AT + id

func set_look(lk: Dictionary) -> void:
	look = G.DEFAULT_LOOK.duplicate()
	look.merge(lk, true)
	if look.skin != skin:
		_build_body()
	_dress()

## Everyone on a team wears its colour; null puts the own look back on.
func set_team(color_id) -> void:
	if team == color_id:
		return
	team = color_id
	_dress()
	_team_badge()

func _build_body() -> void:
	if root:
		squash.remove_child(root)
		root.queue_free()
	happy = look.get("cheer", ["Victory", "Dance"].pick_random())
	skin = look.skin if look.skin == "dino" or COSTUMES.has(look.skin) else "classic"
	hat = null
	acc = null
	part = _load_part(file_of(skin) + ("_hq.glb" if hq else "_mobile.glb"))
	root = part.scene.instantiate()
	root.scale = Vector3.ONE * SIZE
	squash.add_child(root)
	skeleton = root.get_node(RIG)
	mesh = skeleton.get_node("Mascot")
	mesh.mesh = part.mesh
	var players := root.find_children("*", "AnimationPlayer", true, false)
	if players:
		player = players[0]
	else:
		player = AnimationPlayer.new()
		root.add_child(player)
	for l in player.get_animation_library_list():
		player.remove_animation_library(l)
	player.add_animation_library("", part.library)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	clip = ""
	arm_bones = PackedInt32Array([skeleton.find_bone("upper_arm.L"), skeleton.find_bone("upper_arm.R")])
	loose = []
	for b in skeleton.get_bone_count():
		var n := skeleton.get_bone_name(b)
		for k in LOOSE if skin != "classic" else {}:
			if n.begins_with(k):
				loose.append({"bone": b, "parent": skeleton.get_bone_parent(b), "len": 0.22, "how": LOOSE[k], "own": k.begins_with("sw_"), "at": Vector3.INF, "v": Vector3.ZERO, "to": Vector3.ZERO,
					"wing": 0.0 if k != "sw_wing" else (1.0 if n.ends_with(".L") else -1.0)})
	tall = {"bumble": 0.42, "toadstool": 0.16, "toucan": 0.2, "diver": 0.2, "cactus": 0.3, "octopus": 0.12}.get(skin, 0.0)
	_play("Idle", 1.0, 0.0)
	player.advance(randf() * 3.0)
	set_shadows(shadows)

func _dress() -> void:
	if skin == "classic":
		mesh.set_surface_override_material(0, _paint_material())
	elif skin == "dino":
		mesh.set_surface_override_material(0, _suit_material(part.mesh.surface_get_material(0)))
	else:
		mesh.set_surface_override_material(0, _costume_material())
	for old in [hat, acc]:
		if old:
			old.get_parent().queue_free()
	hat = null
	acc = null
	spinner = null
	halo = null
	cape = null
	if skin != "classic":
		if see_through:
			show_through()
		return                             # a costume covers hats and extras
	if look.hat != "none":
		hat = _build_hat(look.hat)
		_attach(hat, "head", HAT_FIT.get(look.hat, Transform3D(Basis().scaled(Vector3.ONE * 0.72), Vector3(0, 0.375, 0))))
	if look.accessory != "none":
		acc = _build_acc(look.accessory)
		_attach(acc, "head" if look.accessory in ["glasses", "shades", "mustache", "headphones"] else "torso", Transform3D.IDENTITY)
	if see_through:
		show_through()

## Lets this racer show as a plain shape behind walls, obstacles and other racers. Only for the one you play:
## its materials are copied, because everybody else shares theirs.
func show_through() -> void:
	see_through = true
	var overlay := ShaderMaterial.new()
	overlay.shader = _shader(SHAPE_SHADER)
	overlay.render_priority = 100
	for mi: MeshInstance3D in skeleton.find_children("*", "MeshInstance3D", true, false):
		if mi == mesh:
			for i in mesh.mesh.get_surface_count():
				mesh.set_surface_override_material(i, marked(mesh.get_active_material(i)))
			mesh.material_overlay = overlay
		elif mi.material_override:
			mi.material_override = marked(mi.material_override)

static func marked(m: Material) -> Material:
	if m.has_meta("marked"):
		return m
	var key := "mark%d" % m.get_instance_id()
	if not _mats.has(key):
		var c: Material = m.duplicate()
		if c is ShaderMaterial:
			c.shader = _shader(m.shader.code.replace("shader_type spatial;", "shader_type spatial;\nstencil_mode write, %d;" % MARK))
		elif c is BaseMaterial3D:
			c.stencil_mode = BaseMaterial3D.STENCIL_MODE_CUSTOM
			c.stencil_flags = BaseMaterial3D.STENCIL_FLAG_WRITE
			c.stencil_reference = MARK
		c.set_meta("marked", true)
		_mats[key] = c
	return _mats[key]

## Pins a node to a bone; `at` is where it sits on the model in its rest pose.
func _attach(n: Node3D, bone: String, at: Transform3D) -> void:
	var b := BoneAttachment3D.new()
	b.bone_name = bone
	skeleton.add_child(b)
	n.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * at
	b.add_child(n)

## A bobbing arrow over the player's head, so they never lose themselves in the crowd.
func add_marker() -> void:
	var m := _mi(_cyl(0.4, 0.0, 0.6, 4), Mats.mat(Mats.YELLOW, 0.4, 0.0, Mats.YELLOW, 0.5), Vector3(0, 1.95, 0))
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var rim := _mi(_cyl(0.5, 0.0, 0.74, 4), Mats.mat(UIKit.INK, 0.9), Vector3(0, -0.005, 0))
	rim.material_override = Mats.mat(UIKit.INK, 0.9).duplicate()
	rim.material_override.cull_mode = BaseMaterial3D.CULL_FRONT
	rim.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(rim)
	m.material_override = Mats.mat(Mats.YELLOW, 0.4).duplicate()
	m.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	marker = m
	add_child(m)

## Small shape over the head that tells the teams apart without relying on colour.
func _team_badge() -> void:
	if badge:
		badge.queue_free()
		badge = null
	if team == null:
		return
	badge = _mi(_cyl(0.0, 0.2, 0.32, 3) if team == "team_a" else _sphere(0.15), Mats.mat(G.color(team), 0.4, 0.0, G.color(team), 0.4), Vector3(0, 1.2, 0))
	badge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(badge)

func set_shadows(on: bool) -> void:
	shadows = on
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if on else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _outline(what: String, y: float) -> float:
	var d: Dictionary = part[what]
	var row := int(y * 25.0)
	for off in [0, 1, -1, 2, -2]:
		if d.has(row + off):
			return d[row + off]
	return -0.3 if what == "back" else 0.3

const HAT_FIT := {}

func _mi(mesh: Mesh, m: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var o := MeshInstance3D.new()
	o.mesh = mesh
	o.material_override = m
	o.position = pos
	return o

static func _sphere(r: float, hemi := false) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * (1.0 if hemi else 2.0)
	s.is_hemisphere = hemi
	s.radial_segments = 18
	s.rings = 8
	return s

static func _cyl(rt: float, rb: float, h: float, seg := 18) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = rt
	c.bottom_radius = rb
	c.height = h
	c.radial_segments = seg
	c.rings = 1
	return c

static func _torus(r: float, tube: float) -> TorusMesh:
	var t := TorusMesh.new()
	t.inner_radius = r - tube
	t.outer_radius = r + tube
	t.rings = 24
	t.ring_segments = 8
	return t

static func _caps(r: float, h: float) -> CapsuleMesh:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = h
	c.radial_segments = 8
	c.rings = 3
	return c

func _build_hat(id: String) -> Node3D:
	var g := Node3D.new()
	var top := 0.82
	var accent := G.color("white" if look.pattern_color == look.upper else look.pattern_color)
	match id:
		"beanie":
			var cap := _mi(_sphere(0.4, true), Mats.mat(G.color(look.lower if look.lower != look.upper else "teal"), 0.8), Vector3(0, top - 0.16, 0))
			cap.scale = Vector3(1, 0.85, 1)
			g.add_child(cap)
			g.add_child(_mi(_torus(0.39, 0.07), Mats.mat(accent, 0.8), Vector3(0, top - 0.14, 0)))
			g.add_child(_mi(_sphere(0.12), Mats.mat(accent, 0.9), Vector3(0, top + 0.22, 0)))
		"propeller":
			var cap := _mi(_sphere(0.4, true), Mats.mat(G.COLORS.yellow), Vector3(0, top - 0.17, 0))
			cap.scale = Vector3(1, 0.7, 1)
			g.add_child(cap)
			var brim := _mi(_cyl(0.26, 0.26, 0.03), Mats.mat(G.COLORS.red), Vector3(0, top - 0.12, 0.22))
			brim.scale = Vector3(1, 1, 0.7)
			g.add_child(brim)
			g.add_child(_mi(_cyl(0.025, 0.025, 0.14, 6), Mats.mat(Color("888888")), Vector3(0, top + 0.17, 0)))
			spinner = Node3D.new()
			spinner.position = Vector3(0, top + 0.24, 0)
			var blade := BoxMesh.new()
			blade.size = Vector3(0.42, 0.02, 0.09)
			spinner.add_child(_mi(blade, Mats.mat(G.COLORS.red), Vector3(0.21, 0, 0)))
			spinner.add_child(_mi(blade, Mats.mat(G.COLORS.blue), Vector3(-0.21, 0, 0)))
			g.add_child(spinner)
		"cone":
			g.add_child(_mi(_cyl(0.0, 0.3, 0.6), Mats.mat(G.COLORS.orange, 0.5), Vector3(0, top + 0.17, 0)))
			g.add_child(_mi(_cyl(0.17, 0.215, 0.1), Mats.mat(Color.WHITE), Vector3(0, top + 0.17, 0)))
			var base := BoxMesh.new()
			base.size = Vector3(0.62, 0.05, 0.62)
			g.add_child(_mi(base, Mats.mat(G.COLORS.orange, 0.5), Vector3(0, top - 0.12, 0)))
		"party":
			var tex := Mats.stripe_tex(G.color("teal" if look.upper == "purple" else "purple"), G.COLORS.yellow, 8)
			g.add_child(_mi(_cyl(0.0, 0.22, 0.55), Mats.tex_mat(tex), Vector3(0, top + 0.15, 0)))
			g.add_child(_mi(_sphere(0.08), Mats.mat(G.COLORS.hotpink, 0.9), Vector3(0, top + 0.45, 0)))
		"cat", "bunny":
			var is_cat := id == "cat"
			for s in [-1, 1]:
				var e := _mi(_cyl(0.0, 0.14, 0.3, 4) if is_cat else _caps(0.08, 0.58), Mats.mat(G.color(look.upper)), Vector3(s * 0.19, top + (0.06 if is_cat else 0.22), 0))
				e.rotation.z = -s * 0.25
				g.add_child(e)
				var inr := _mi(_cyl(0.0, 0.08, 0.18, 4) if is_cat else _caps(0.045, 0.39), Mats.mat(G.COLORS.pink), Vector3(s * 0.19, top + (0.04 if is_cat else 0.22), 0.06 if is_cat else 0.045))
				inr.rotation = e.rotation
				g.add_child(inr)
		"tophat":
			g.add_child(_mi(_cyl(0.46, 0.46, 0.04, 24), Mats.mat(G.COLORS.black, 0.5), Vector3(0, top - 0.08, 0)))
			g.add_child(_mi(_cyl(0.27, 0.3, 0.5, 24), Mats.mat(G.COLORS.black, 0.5), Vector3(0, top + 0.17, 0)))
			g.add_child(_mi(_cyl(0.305, 0.305, 0.09, 24), Mats.mat(G.COLORS.red, 0.5), Vector3(0, top, 0)))
		"chef":
			g.add_child(_mi(_cyl(0.33, 0.33, 0.2, 20), Mats.mat(Color.WHITE, 0.85), Vector3(0, top - 0.05, 0)))
			for i in 5:
				var a := i / 5.0 * TAU
				g.add_child(_mi(_sphere(0.2), Mats.mat(Color.WHITE, 0.85), Vector3(cos(a) * 0.17, top + 0.18, sin(a) * 0.17)))
			g.add_child(_mi(_sphere(0.22), Mats.mat(Color.WHITE, 0.85), Vector3(0, top + 0.28, 0)))
		"sprout":
			g.add_child(_mi(_cyl(0.025, 0.03, 0.25, 6), Mats.mat(G.COLORS.green), Vector3(0, top + 0.08, 0)))
			for s in [-1, 1]:
				var leaf := _mi(_sphere(0.13), Mats.mat(G.COLORS.lime), Vector3(s * 0.12, top + 0.22, 0))
				leaf.scale = Vector3(1.2, 0.35, 0.7)
				leaf.rotation.z = s * 0.4
				g.add_child(leaf)
		"antenna":
			for s in [-1, 1]:
				var stalk := _mi(_cyl(0.02, 0.02, 0.34, 6), Mats.mat(Color("444444")), Vector3(s * 0.14, top + 0.1, 0))
				stalk.rotation.z = -s * 0.3
				g.add_child(stalk)
				g.add_child(_mi(_sphere(0.075), Mats.mat(G.COLORS.lime, 0.2, 0.0, Color("5a8f00"), 0.6), Vector3(s * 0.2, top + 0.26, 0)))
		"viking":
			var helm := _mi(_sphere(0.42, true), Mats.mat(Color("b8bcc8"), 0.3, 0.6), Vector3(0, top - 0.18, 0))
			helm.scale = Vector3(1, 0.8, 1)
			g.add_child(helm)
			g.add_child(_mi(_torus(0.41, 0.045), Mats.mat(G.COLORS.brown, 0.6), Vector3(0, top - 0.16, 0)))
			for s in [-1, 1]:
				var horn := _mi(_cyl(0.0, 0.08, 0.36, 10), Mats.mat(Color("fff4dc"), 0.5), Vector3(s * 0.42, top + 0.04, 0))
				horn.rotation.z = -s * 1.0
				g.add_child(horn)
		"halo":
			halo = _mi(_torus(0.28, 0.045), Mats.mat(G.COLORS.gold, 0.2, 0.0, Color("ffb300"), 0.7), Vector3(0, top + 0.3, 0))
			g.add_child(halo)
		"crown":
			var gold := Mats.mat(G.COLORS.gold, 0.2, 0.7)
			var band := _cyl(0.3, 0.3, 0.18, 20)
			g.add_child(_mi(band, gold, Vector3(0, top + 0.02, 0)))
			for i in 6:
				var a := i / 6.0 * TAU
				g.add_child(_mi(_cyl(0.0, 0.07, 0.17, 8), gold, Vector3(cos(a) * 0.29, top + 0.19, sin(a) * 0.29)))
				g.add_child(_mi(_sphere(0.04), Mats.mat(G.COLORS.red if i % 2 else G.COLORS.sky, 0.2), Vector3(cos(a) * 0.31, top + 0.02, sin(a) * 0.31)))
	return g


func _build_acc(id: String) -> Node3D:
	var g := Node3D.new()
	var accent := G.color(look.pattern_color)
	match id:
		"scarf":
			var y := 0.56
			var ring := _mi(_torus(1.0, 0.13), Mats.mat(G.COLORS.red, 0.85), Vector3(0, y, (_outline("front", y) + _outline("back", y)) / 2))
			ring.scale = Vector3(_outline("side", y), 0.42, (_outline("front", y) - _outline("back", y)) / 2)
			g.add_child(ring)
			var tail := _mi(Mats.rbox(Vector3(0.1, 0.24, 0.045), 0.02), Mats.mat(G.COLORS.red, 0.85), Vector3(0.12, y - 0.13, _outline("front", y - 0.1) + 0.02))
			tail.rotation.z = 0.15
			g.add_child(tail)
		"bowtie":
			var y := 0.52
			var z := _outline("front", y) + 0.015
			for s in [-1, 1]:
				var w := _mi(_cyl(0.015, 0.06, 0.1, 4), Mats.mat(accent), Vector3(s * 0.05, y, z))
				w.rotation.z = s * PI / 2
				g.add_child(w)
			g.add_child(_mi(_sphere(0.026), Mats.mat(accent), Vector3(0, y, z + 0.015)))
		"glasses", "shades":
			var y := 0.717
			var z := _outline("front", y) + 0.03
			var frame := Mats.mat(Color("111111") if id == "shades" else Color("5a3a26"), 0.3)
			for s in [-1, 1]:
				var rim := _mi(_torus(0.083, 0.012), frame, Vector3(s * 0.092, y, z))
				rim.rotation.x = PI / 2
				g.add_child(rim)
				if id == "shades":
					var lens := _mi(_cyl(0.083, 0.083, 0.008, 24), Mats.mat(Color("14141e"), 0.1, 0.4), Vector3(s * 0.092, y, z))
					lens.rotation.x = PI / 2
					g.add_child(lens)
				var arm := _mi(_cyl(0.009, 0.009, 0.17, 6), frame, Vector3(s * 0.215, y + 0.01, z - 0.07))
				arm.rotation = Vector3(PI / 2, -s * 0.62, 0)
				g.add_child(arm)
		"mustache":
			var y := 0.605
			for s in [-1, 1]:
				var h := _mi(_caps(0.022, 0.12), Mats.mat(Color("3a2418"), 0.8), Vector3(s * 0.047, y, _outline("front", y) + 0.01))
				h.rotation.z = s * (PI / 2 + 0.35)
				g.add_child(h)
		"backpack":
			var y := 0.42
			var z := _outline("back", y) - 0.05
			g.add_child(_mi(Mats.rbox(Vector3(0.36, 0.34, 0.2), 0.06), Mats.mat(G.COLORS.blue, 0.6), Vector3(0, y, z - 0.03)))
			g.add_child(_mi(Mats.rbox(Vector3(0.26, 0.13, 0.05), 0.02), Mats.mat(G.COLORS.yellow, 0.6), Vector3(0, y - 0.07, z - 0.13)))
		"headphones":
			var y := 0.72
			var r := _outline("side", y)
			var band := _mi(_torus(1.0, 0.07), Mats.mat(Color("222222"), 0.3), Vector3(0, y, 0))
			band.rotation = Vector3(PI / 2, 0, 0)
			band.scale = Vector3(r + 0.02, 0.6, 1.03 - y)
			g.add_child(band)
			for s in [-1, 1]:
				var cup := _mi(_cyl(0.085, 0.085, 0.07, 20), Mats.mat(G.COLORS.hotpink, 0.35), Vector3(s * (r + 0.01), y - 0.02, 0))
				cup.rotation.z = PI / 2
				g.add_child(cup)
		"cape":
			var y := 0.62
			cape = Node3D.new()
			cape.position = Vector3(0, y, _outline("back", y) - 0.05)
			cape.add_child(_mi(Mats.rbox(Vector3(0.5, 0.52, 0.03), 0.014), Mats.mat(G.COLORS.red, 0.7), Vector3(0, -0.26, -0.03)))
			g.add_child(cape)
			for s in [-1, 1]:
				g.add_child(_mi(_sphere(0.035), Mats.mat(G.COLORS.gold, 0.2, 0.7), Vector3(s * 0.2, y, _outline("back", y) - 0.045)))
		"medal":
			var y := 0.44
			var z := _outline("front", y)
			for s in [-1, 1]:
				var strap := _mi(Mats.rbox(Vector3(0.035, 0.16, 0.012), 0.005), Mats.mat(G.COLORS.blue), Vector3(s * 0.035, y + 0.11, z + 0.006))
				strap.rotation.z = -s * 0.4
				g.add_child(strap)
			var disc := _mi(_cyl(0.062, 0.062, 0.02, 24), Mats.mat(G.COLORS.gold, 0.2, 0.7), Vector3(0, y, z + 0.015))
			disc.rotation.x = PI / 2
			g.add_child(disc)
	return g

# ---------------------------------------------------------------- animation

func kick(amount: float) -> void:
	sq_v += amount

## A shove from outside: the body flops over and springs back.
func flop(side: float, ahead: float) -> void:
	lean_v += Vector2(side, ahead)

func main_color() -> Color:
	if team != null:
		return G.COLORS[team]
	if skin == "classic":
		return G.COLORS.get(look.get("upper", "orange"), Color.WHITE)
	if COSTUMES.has(skin) and look.get("suit") == "suit_green":
		return Color(COSTUMES[skin])
	return G.COLORS.get(look.get("suit", "suit_green"), Color.WHITE)

func _play(name: String, speed := 1.0, blend := 0.12) -> void:
	player.speed_scale = speed
	if clip != name:
		clip = name
		player.play(name, blend)

## st: speed, vy, grounded, state, grabbing, celebrate, sad, still (no wish to move), slide (belly on the floor),
## back (hit from the front), rise (seconds to get up), spin (rad/s), reach (grabbing at nothing), fidget (clip)
func animate(dt: float, st: Dictionary) -> void:
	t += dt
	var grounded: bool = st.get("grounded", true)
	var state: String = st.get("state", "normal")
	var speed: float = st.get("speed", 0.0)
	air_t = 0.0 if grounded else air_t + dt
	land_t -= dt
	if grounded and was_air:
		land_t = 0.28
	was_air = air_t > 0.25

	var acc_s := (1.0 - sq) * 220.0 - sq_v * 13.0
	sq_v += acc_s * dt
	sq += sq_v * dt
	var s := clampf(sq, 0.65, 1.4)
	squash.scale = Vector3(1.0 / sqrt(s), s, 1.0 / sqrt(s))
	# speeding up tips the body back, braking throws it forward, turning swings it outwards
	var pushed: Vector2 = st.get("lean", Vector2.ZERO)
	var want := (pushed * -0.0085).limit_length(0.42)
	if grounded and state == "normal":
		want.y += 0.012 * speed
		bob += dt * speed * 1.6
		want.x += sin(bob) * 0.012 * minf(speed, 8.0)
	lean_v += ((want - lean) * 95.0 - lean_v * 7.5) * dt
	lean = (lean + lean_v * dt).limit_length(0.6)
	squash.rotation = Vector3(lean.y, 0.0, -lean.x) if state != "tumble" else Vector3.ZERO

	# letting go of the stick at full speed: brake, stretch, settle
	stop_t -= dt
	if st.get("still", false) and grounded and state == "normal" and ran > 6.0 and speed < 6.0 and stop_t <= 0.0:
		stop_t = 0.46
		ran = 0.0
	elif not st.get("still", false) or not grounded or state != "normal":
		stop_t = 0.0
	ran = maxf(speed, ran - dt * 24.0) if grounded and state == "normal" else 0.0

	match state:
		"tumble":
			_play("Tumble", clampf(st.get("spin", 6.0) / 7.0, 0.45, 1.6), 0.08)     # the body itself is spun by the physics
		"dive":
			if st.get("slide", false):
				_play("Slide", 1.0, 0.1)
			else:
				_play("Dive", 1.7, 0.06)
		"getup":
			_play("GetUp", 0.9 / float(st.get("rise", 0.3)), 0.0 if st.get("flat", false) else 0.08)
		"stun":
			if st.get("back", false):
				_play("KnockBack", 1.7, 0.05)
			else:
				_play("Stumble", 1.8, 0.05)
		"climb":
			_play("Climb", 1.0, 0.06)
		_:
			if st.get("celebrate", false):
				_play(happy)
			elif st.get("sad", false):
				_play("Eliminated")
			elif st.get("gliding", false):
				_play("Hold", 0.7, 0.15)
			elif air_t > 0.09 or (not grounded and st.get("vy", 0.0) > 4.0):
				_play("Jump" if st.get("vy", 0.0) > 3.0 else "Fall", 1.2)
			elif st.get("grabbing", false):
				_play("Carry" if speed > 1.2 else "Hold", 1.2)
			elif st.get("reach", false):
				_play("Carry" if speed > 1.2 else "Grab", 1.2)
			elif stop_t > 0.0:
				_play("Stop", 1.08, 0.06)
			elif speed > 4.2:
				_play("Run", clampf(speed / 7.0, 0.85, 1.45))
			elif speed > 0.35:
				_play("Walk", clampf(speed / 1.7, 0.8, 2.2))
			elif land_t > 0.0:
				_play("Land", 1.7, 0.05)
			elif st.get("fidget", "") != "":
				_play(st.fidget, 1.0, 0.2)
			else:
				_play("Idle", 1.0, 0.18)

	# far away characters move at a lower frame rate
	owed += dt
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var d := cam.global_position.distance_to(global_position) if cam else 0.0
	if owed >= (0.0 if d < 22.0 else (0.045 if d < 45.0 else 0.09)):
		player.advance(owed)
		if loose and d < 24.0:
			_swing(owed, grounded)
		if state == "tumble" and d < 40.0:
			_hang(owed, st.get("spin", 0.0))
		elif clip != "Tumble":
			limp = [Vector3.ZERO, Vector3.ZERO]
		owed = 0.0

	if marker:
		# stays upright while the body tumbles
		marker.global_position = global_position + Vector3(0, 1.95 + tall + sin(t * 4.0) * 0.08, 0)
		marker.global_rotation = Vector3(0, t * 2.0, 0)
	if spinner:
		spinner.rotation.y += dt * (6.0 + speed * 3.0 + (0.0 if grounded else 20.0))
	if halo:
		halo.position.y = 1.12 + sin(t * 3.0) * 0.04
	if cape:
		var run := minf(1.0, speed / 7.0)
		cape.rotation.x = 0.22 + run * 0.5 + (0.0 if grounded else 0.4) + sin(t * 9.0) * 0.05 * run

## Limp arms: they hang down in the world, are flung outwards by the spin and always swing a little late.
func _hang(dt: float, spin: float) -> void:
	var to_world := skeleton.global_basis.orthonormalized()
	for i in 2:
		var b := arm_bones[i]
		var pose := skeleton.get_bone_global_pose(b)
		var dir := (to_world * pose.basis.y).normalized()
		var out := to_world * Vector3(1.0 if i == 0 else -1.0, 0, 0)
		if limp[i] == Vector3.ZERO:
			limp[i] = dir
			limp_v[i] = Vector3.ZERO
		var want := (Vector3.DOWN + out * (0.5 + 0.09 * minf(spin, 14.0))).normalized()
		var left := minf(dt, 0.1)
		while left > 0.0:
			var h := minf(left, 0.017)
			left -= h
			limp_v[i] += ((want - limp[i]) * 130.0 - limp_v[i] * 7.0) * h
			limp[i] = (limp[i] + limp_v[i] * h).normalized()
		# never through the own belly
		var side: float = limp[i].dot(out)
		var at: Vector3 = limp[i] if side > 0.25 else (limp[i] + out * (0.25 - side)).normalized()
		if dir.dot(at) < -0.98:
			continue
		var turn := to_world.inverse() * Basis(Quaternion(dir, at)) * to_world
		var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(b)).basis
		skeleton.set_bone_pose_rotation(b, (parent.inverse() * turn * pose.basis).get_rotation_quaternion())

## Fins, tentacles, antennae and the like: the end of each part is a weight on a spring that hurries after the body.
func _swing(dt: float, grounded: bool) -> void:
	var space := skeleton.global_transform
	var turn := space.basis.orthonormalized()
	for l: Dictionary in loose:
		var b: int = l.bone
		var how: Array = l.how
		if l.own:
			skeleton.set_bone_pose_rotation(b, skeleton.get_bone_rest(b).basis.get_rotation_quaternion())
		var pose := skeleton.get_bone_global_pose(b)
		var dir := (turn * pose.basis.y).normalized()
		var root_at := space * pose.origin
		var reach: float = l.len
		var to: Vector3 = root_at + dir * reach
		if l.at == Vector3.INF or to.distance_to(l.to) > 1.5:
			l.at = to
			l.v = Vector3.ZERO
			l.to = to
		var speed: Vector3 = (to - l.to) / maxf(dt, 0.001)
		l.to = to
		var at: Vector3 = l.at
		var v: Vector3 = l.v
		var left := minf(dt, 0.1)
		while left > 0.0:
			var h := minf(left, 0.017)
			left -= h
			v += ((to - at) * how[0] - (v - speed) * how[1] - speed * how[2] + Vector3.DOWN * how[4]) * h
			at += v * h
		var now := (at - root_at).normalized()
		var off := dir.angle_to(now)
		if off > how[3]:
			now = dir.slerp(now, how[3] / off)
			v = speed.lerp(v, 0.6)
		l.at = root_at + now * reach
		l.v = v
		if l.wing != 0.0:
			now = now.rotated((turn * Vector3.BACK).normalized(), l.wing * sin(t * 62.0) * (0.09 if grounded else 0.42))
		if dir.dot(now) > 0.99999:
			continue
		var swing := turn.inverse() * Basis(Quaternion(dir, now)) * turn
		var up: Basis = skeleton.get_bone_global_pose(l.parent).basis
		skeleton.set_bone_pose_rotation(b, (up.inverse() * swing * pose.basis).get_rotation_quaternion())
