class_name Models
## Shapes from the model kits, and the materials of one island.
## Each island has its own materials, so its season and its daylight are its own.

const KITS: Array[String] = ["nature", "village", "props", "story", "rocks", "clouds"]
const SOLID := {  # surface name -> picture, tint, tones
	"PathRocks": ["path", "ffffff", 5.0], "Mushrooms": ["mushroom", "ffffff", 5.0],
	"MI_WoodTrim": ["wood", "ffffff", 5.0], "MI_WoodTrim_Wear": ["wood", "ffffff", 5.0],
	"MI_UnevenBrick": ["brick_rough", "ffffff", 5.0], "MI_Brick": ["brick", "ffffff", 5.0],
	"MI_Plaster": ["plaster", "fff6e8", 5.0], "MI_RockTrim": ["stone_trim", "ffffff", 5.0],
	"MI_RoundTiles": ["tiles", "ffffff", 5.0], "MI_MetalOrnaments": ["metal", "ffffff", 5.0],
	"MI_Trim_Furniture": ["furniture", "ffffff", 5.0], "MI_Trim_Metal": ["metal", "ffffff", 5.0],
}
const LEAVES := {  # surface name -> picture, takes the season's colour, sway, height
	"Leaves": ["plants", false, 0.07, 2.0],
	"Flowers": ["flowers", false, 0.07, 2.0], "Grass": ["grass_blade", false, 0.12, 1.3], "MI_Vine": ["vine", true, 0.0, 1.0],
}

## Trees, bushes and rocks of the nature kit give way to our own: what a name begins with, the shapes, the leaves
## they wear and how much larger they are.
const TOLD: Array[Array] = [["CommonTree", ["Story_Oak_1", "Story_Oak_2"], "Story_Leaf", 1.25], ["Pine", ["Story_Fir_1", "Story_Fir_2"], "", 1.25],
		["TwistedTree", ["Story_Twist_1", "Story_Twist_2"], "Story_Bloom", 1.1], ["Bush_Common_Flowers", ["Story_Bush_1", "Story_Bush_2"], "Story_Rose", 1.0],
		["Bush_Common", ["Story_Bush_1", "Story_Bush_2"], "Story_Shrub", 1.0], ["Rock_Medium", ["Story_Stone_1", "Story_Stone_2", "Story_Stone_3"], "", 1.0]]
const LEAFY: Array[String] = ["Story_Leaf", "Story_Bloom", "Story_Shrub", "Story_Rose", "Story_Fir", "Story_Posy", "Story_Bed"]

var _meshes := {}
var _parts := {}
var _crowns := {}  # model -> middle and reach of its leaves
var _cores := {}
var _pictures := {}
var _shaders := {}


## An id may name the leaves it wears after a space.
func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		for kit in KITS:
			var scene: Node = load("res://assets/models/%s.glb" % kit).instantiate()
			for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				_meshes[String(m.name)] = m.mesh
			scene.free()
	return _meshes[id.get_slice(" ", 0)]


## The surfaces of a model as arrays, for Cluster.
func parts(id: String) -> Array:
	if not _parts.has(id):
		var out: Array = []
		var shape := mesh(id)
		for s in shape.get_surface_count():
			var a := shape.surface_get_arrays(s)
			var soft := PackedVector3Array()
			if a[Mesh.ARRAY_TEX_UV2]:
				for e: Vector2 in a[Mesh.ARRAY_TEX_UV2]:
					soft.append(Vector3.octahedron_decode(e))
			out.append({"kind": shape.surface_get_material(s).resource_name, "verts": a[Mesh.ARRAY_VERTEX], "normals": a[Mesh.ARRAY_NORMAL],
					"uvs": a[Mesh.ARRAY_TEX_UV], "soft": soft, "index": a[Mesh.ARRAY_INDEX]})
		_parts[id] = out
	return _parts[id]


func picture(id: String) -> Texture2D:
	if not _pictures.has(id):
		var path := "res://assets/models/%s.jpg" % id
		_pictures[id] = load(path if ResourceLoader.exists(path) else path.replace(".jpg", ".png"))
	return _pictures[id]


func material(shader: String, values := {}) -> ShaderMaterial:
	if not _shaders.has(shader):
		_shaders[shader] = load("res://assets/shaders/%s.gdshader" % shader)
	var m := ShaderMaterial.new()
	m.shader = _shaders[shader]
	for key: String in values:
		m.set_shader_parameter(key, values[key])
	return m


## Lets the camera look through the solid things of an island, or not. Phones draw them faster when nothing can be cut away.
func see_through(mats: Dictionary, on: bool) -> void:
	for id: String in ["prop", "rock"]:
		if not _shaders.has(id + " see"):
			var open := Shader.new()
			open.code = (_shaders[id] as Shader).code.replace("render_mode", "#define SEE\nrender_mode").replace("#include \"", "#include \"res://assets/shaders/")
			_shaders[id + " see"] = open
		for m: ShaderMaterial in mats.values():
			if m.shader == _shaders[id if on else id + " see"]:
				m.shader = _shaders[id + " see" if on else id]


## Another material like this one. ShaderMaterial.duplicate() would reset every Color kept in a vec3, in the original too.
static func like(m: ShaderMaterial) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = m.shader
	for each: Dictionary in m.shader.get_shader_uniform_list():
		var value: Variant = m.get_shader_parameter(each.name)
		if value != null:
			out.set_shader_parameter(each.name, value)
	return out


## The materials of one island by surface name.
func set_for(island: int) -> Dictionary:
	var season := Isles.look(island)
	var out := {}
	for id: String in SOLID:
		var s: Array = SOLID[id]
		out[id] = material("prop", {"skin": picture(s[0]), "tint": Color(s[1]), "steps": s[2]})
	for id: String in LEAVES:
		var s: Array = LEAVES[id]
		var tones: Array = season.leaf if s[1] else ["b4bcaa", "fffff4"]
		out[id] = material("leaf", {"skin": picture(s[0]), "plain": 1.0 if s[1] else 0.0, "sway": s[2], "tall": s[3],
				"low": Color(tones[0]), "high": Color(tones[1])})
	out.Grass.set_shader_parameter("plain", 1.0)
	out.Grass.set_shader_parameter("low", Color(season.ground[0]).darkened(0.1))
	out.Grass.set_shader_parameter("high", Color(season.ground[1]))
	out.PathRocks.set_shader_parameter("tint", Color(season.rock[0]) * 2.0)
	out.MI_WindowGlass = material("prop", {"skin": picture("plaster"), "tint": Color("ffb84e"), "glow": 0.9, "shine": 2.0})
	out.light = material("prop", {"skin": picture("plaster"), "tint": Color("ffc460"), "glow": 0.9, "shine": 2.6, "size": 0.5, "painted": 1.0})
	out.glass = material("prop", {"skin": picture("plaster"), "tint": Color(1.1, 1.0, 0.86), "glow": 0.72, "shine": 1.1, "size": 0.5, "painted": 1.0})
	out.gem = material("prop", {"skin": picture("plaster"), "tint": Color(1.42, 1.44, 1.55), "glow": 0.3, "shine": 1.5, "steps": 5.0, "painted": 1.0})
	for own: Array in [["brick", "brick", 0.55, 4.0], ["dressed", "dressed", 0.5, 4.0], ["slate", "slate", 0.9, 5.0], ["plank", "plank", 0.5, 5.0]]:
		out[own[0]] = material("prop", {"skin": picture(own[1]), "size": own[2], "steps": own[3], "painted": 1.0, "deep": 0.05 if own[0] == "brick" else 0.0})
	out.deck = material("prop", {"skin": picture("plank"), "size": 0.5, "steps": 5.0, "painted": 1.0, "moves": 4})
	out.rope = material("prop", {"skin": picture("dressed"), "size": 0.5, "steps": 4.0, "painted": 1.0, "moves": 4})
	out.tinted = material("prop", {"skin": picture("plaster"), "tint": Color(1.42, 1.44, 1.55), "steps": 5.0, "painted": 1.0})
	out.cloth = out.tinted
	out.lime = material("prop", {"skin": picture("plaster"), "tint": Color(1.36, 1.52, 1.86), "size": 0.45, "steps": 6.0, "soft": 0.4, "painted": 1.0})
	out.clay = material("prop", {"skin": picture("plaster"), "tint": Color(1.3, 1.38, 1.36), "size": 1.3, "steps": 5.0, "soft": 0.3, "painted": 1.0})
	out.tiled = material("prop", {"skin": picture("tiles"), "tint": Color(0.78, 1.42, 1.3), "steps": 5.0, "painted": 1.0})
	out.steam = material("prop", {"skin": picture("plaster"), "tint": Color(1.6, 1.62, 1.7), "glow": 0.25, "painted": 1.0})
	out.puff = material("prop", {"skin": picture("plaster"), "tint": Color(1.6, 1.62, 1.7), "glow": 0.25, "painted": 1.0, "moves": 1})
	out.flame = material("prop", {"skin": picture("plaster"), "tint": Color("ffc460"), "glow": 0.9, "shine": 2.0, "size": 0.5, "painted": 1.0, "moves": 2})
	out.flag = material("prop", {"skin": picture("plaster"), "tint": Color(1.42, 1.44, 1.55), "steps": 5.0, "painted": 1.0, "moves": 3})
	out.aurora = material("aurora")
	out.water = material("water", {"noise": picture("noise")})
	out.water.set_shader_parameter("deep", Color("2a9fd0"))
	out.water.set_shader_parameter("shallow", Color("7fdcf0"))
	# Dressed stone was cut from the rock of its island.
	out.dressed.set_shader_parameter("tint", Color(season.rock[0]).lerp(Color("a8a6a4"), 0.4) * Color(1.26, 1.36, 1.54))
	out.merge(_story_set(season))
	if Town.on(island):
		out.Story_Rose.set_shader_parameter("blossom", Color("9a78d8"))
	if season.get("snow", false):
		for id: String in out:
			if out[id].shader == _shaders.prop and id not in ["PathRocks", "MI_WindowGlass", "light", "plank", "deck", "tinted", "cloth", "steam", "puff", "flame", "flag"]:
				out[id].set_shader_parameter("snow", 0.4 if id in ["tiled", "slate"] else 0.72)
	return out


## Rock, bark and the crowns of trees and bushes.
func _story_set(season: Dictionary) -> Dictionary:
	var out := {}
	var snow := float(season.get("snow", false))
	for id: Array in [["Story_Rock", 0.3, 0.75], ["crags", 0.22, 1.0], ["Story_Slab", 0.5, 0.8 * snow]]:
		out[id[0]] = material("rock", {"skin": picture("story_granite"), "high": picture("story_heights"), "turf": picture("story_turf"), "size": id[1], "moss": id[2], "low": Color(season.ground[0]), "high_": Color(season.ground[1]), "snow": snow,
				"plain": float(id[0] == "crags"), "light_rock": Color(season.rock[0]), "dark_rock": Color(season.rock[1])})
	out.Story_Slab.set_shader_parameter("deep", 0.012)
	out.Story_Slab.set_shader_parameter("light_rock", Color(season.rock[0]).lerp(Color("cfc8b8"), 0.45))
	for id: Array in [["Story_Posy", season.get("petals", "ffa833")], ["Story_Bed", season.get("bed", "b58ad8")]]:
		out[id[0]] = material("posy", {"low": Color(season.ground[0]), "high": Color(season.ground[1]), "petals": Color(id[1]), "sway": 0.03, "tall": 0.3})
	out.Story_Bark = material("prop", {"skin": picture("bark"), "tint": Color(0.5, 0.52, 0.56), "own_normals": 1.0})
	for id: Array in [["Story_Leaf", season.leaf, 0.1, 6.0], ["Story_Bloom", season.bloom, 0.1, 6.0], ["Story_Shrub", season.shrub, 0.03, 1.0], ["Story_Rose", season.shrub, 0.03, 1.0], ["Story_Fir", season.pine, 0.08, 6.0]]:
		out[id[0]] = material("crown", {"skin": picture("story_fir" if id[0] == "Story_Fir" else "story_tuft"), "low": Color(id[1][0]), "high": Color(id[1][1]), "sway": id[2], "tall": id[3],
				"puffs": float(id[0] != "Story_Fir"), "snow": snow, "blossom": Color(season.bloom[1]), "blooming": 0.24 if id[0] == "Story_Rose" else 0.0, "round_": float(id[0] in ["Story_Shrub", "Story_Rose"])})
		if id[0] in ["Story_Leaf", "Story_Bloom"]:
			for each: Array in [["bend", 0.95], ["grain", 1.15], ["even", 0.62], ["warm", 0.0 if snow else 0.85 if id[0] == "Story_Leaf" else 0.2]]:
				out[id[0]].set_shader_parameter(each[0], each[1])
		elif id[0] == "Story_Fir":
			for each: Array in [["twigs", 1.0], ["grain", 1.25], ["even", 0.66], ["warm", 0.0 if snow else 0.4]]:
				out[id[0]].set_shader_parameter(each[0], each[1])
		else:
			for each: Array in [["grain", 1.15], ["even", 0.6], ["warm", 0.0 if snow else 0.35]]:
				out[id[0]].set_shader_parameter(each[0], each[1])
	return out


## Swaps a model of the kits for one of ours, at the same size: [name, size].
func told(id: String) -> Array:
	for each: Array in TOLD:
		if id.begins_with(each[0]):
			var to: String = each[1][posmod(id.hash(), each[1].size())]
			var was := mesh(id).get_aabb().size
			var now := mesh(to).get_aabb().size
			var size: float = was.y / now.y if "Tree" in id or each[0] == "Pine" else maxf(was.x, was.z) / maxf(now.x, now.z)
			return [(to + " " + each[2]).strip_edges(), each[3] * size]
	return [id, 1.0]


func _dressed(id: String, mats: Dictionary) -> ArrayMesh:
	var shape: ArrayMesh = mesh(id).duplicate()
	for s in shape.get_surface_count():
		var kind := shape.surface_get_material(s).resource_name
		shape.surface_set_material(s, mats[id.get_slice(" ", 1) if kind == "Story_Leaf" and " " in id else kind])
	return shape


## The light shape, a little smaller. It casts the shadow of the sculpted one without darkening its faces.
func _core(id: String) -> ArrayMesh:
	if not _cores.has(id):
		var a := mesh(id).surface_get_arrays(0)
		var middle := mesh(id).get_aabb().get_center()
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = Transform3D(Basis.from_scale(Vector3.ONE * 0.9), middle * 0.1) * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		arrays[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		_cores[id] = ArrayMesh.new()
		_cores[id].add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _cores[id]


## Where the leaves of a tree are, seen from above, and how wide they reach.
func _crown(id: String) -> Vector3:
	if not id.begins_with("Story_"):
		return Vector3.ZERO
	if not _crowns.has(id):
		_crowns[id] = Vector3.ZERO
		for s in mesh(id).get_surface_count():
			if mesh(id).surface_get_material(s).resource_name in ["Story_Leaf", "Story_Fir"]:
				var corners: PackedVector3Array = mesh(id).surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
				var box := AABB(corners[0], Vector3.ZERO)
				for v in corners:
					box = box.expand(v)
				var middle := box.get_center()
				_crowns[id] = Vector3(middle.x, middle.z, (box.size.x + box.size.z) / 4)
	return _crowns[id]


## One model in many places. Places are transforms, each with a number from 0 to 1 that varies its colour.
func many(id: String, places: Array[Transform3D], mats: Dictionary, shadow := true) -> MultiMeshInstance3D:
	var shape := _dressed(id, mats)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# Without colours of their own, instances lose those of the mesh.
	mm.use_colors = id.begins_with("Story_")
	mm.mesh = shape
	mm.instance_count = places.size()
	var crown := _crown(id.get_slice(" ", 0))
	for k in places.size():
		mm.set_instance_transform(k, places[k])
		if mm.use_colors:
			mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, Color(fposmod(places[k].origin.x * 7.31 + places[k].origin.z * 3.17, 1.0), crown.x, crown.y, crown.z))
	var out := MultiMeshInstance3D.new()
	out.name = id
	out.multimesh = mm
	if _meshes.has(id + "_Rich"):
		var rich := _dressed(id + "_Rich", mats)
		rich.shadow_mesh = _core(id)
		out.set_meta("shapes", [shape, rich])
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func one(id: String, place: Transform3D, mats: Dictionary) -> MultiMeshInstance3D:
	return many(id, [place], mats)
