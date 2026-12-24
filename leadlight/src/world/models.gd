class_name Models
## Shapes from the model kits, and the materials of one island.
## Each island has its own materials, so its season and its daylight are its own.

const KITS: Array[String] = ["nature", "village", "props", "story"]
const SOLID := {  # surface name -> picture, tint, tones
	"Bark_NormalTree": ["bark", "ffffff", 5.0], "Bark_TwistedTree": ["bark_grey", "ffffff", 5.0],
	"PathRocks": ["path", "ffffff", 5.0], "Rocks": ["rock", "ffffff", 5.0], "Mushrooms": ["mushroom", "ffffff", 5.0],
	"MI_WoodTrim": ["wood", "ffffff", 5.0], "MI_WoodTrim_Wear": ["wood", "ffffff", 5.0],
	"MI_UnevenBrick": ["brick_rough", "ffffff", 5.0], "MI_Brick": ["brick", "ffffff", 5.0],
	"MI_Plaster": ["plaster", "fff6e8", 5.0], "MI_RockTrim": ["stone_trim", "ffffff", 5.0],
	"MI_RoundTiles": ["tiles", "ffffff", 5.0], "MI_MetalOrnaments": ["metal", "ffffff", 5.0],
	"MI_Trim_Furniture": ["furniture", "ffffff", 5.0], "MI_Trim_Metal": ["metal", "ffffff", 5.0],
}
const LEAVES := {  # surface name -> picture, takes the season's colour, sway, height
	"Leaves_NormalTree": ["leaf_round", true, 0.16, 7.5], "Leaves_Pine": ["leaf_pine", true, 0.1, 7.5],
	"Leaves_TwistedTree": ["leaf_small", true, 0.3, 16.0], "Leaves": ["plants", false, 0.07, 2.0],
	"Flowers": ["flowers", false, 0.07, 2.0], "Grass": ["grass_blade", false, 0.12, 1.3], "MI_Vine": ["vine", true, 0.0, 1.0],
}

const TOLD: Array[Array] = [["CommonTree", "Story_Oak_1", "Story_Oak_2"], ["Pine", "Story_Fir_1", "Story_Fir_2"], ["Bush_Common", "Story_Bush_1", "Story_Bush_2"],
		["Rock_Medium", "Story_Stone_1", "Story_Stone_2"]]

var _meshes := {}
var _parts := {}
var _pictures := {}
var _shaders := {}


func mesh(id: String) -> Mesh:
	if _meshes.is_empty():
		for kit in KITS:
			var scene: Node = load("res://assets/models/%s.glb" % kit).instantiate()
			for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
				_meshes[String(m.name)] = m.mesh
			scene.free()
	return _meshes[id]


## The surfaces of a model as arrays, for Cluster.
func parts(id: String) -> Array:
	if not _parts.has(id):
		var out: Array = []
		var shape := mesh(id)
		for s in shape.get_surface_count():
			var a := shape.surface_get_arrays(s)
			var soft := PackedVector3Array()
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


## The materials of one island by surface name.
func set_for(island: int) -> Dictionary:
	var season := Isles.look(island)
	var story: bool = season.get("story", false)
	var out := {}
	for id: String in SOLID:
		var s: Array = SOLID[id]
		out[id] = material("prop", {"skin": picture(s[0]), "tint": Color(s[1]), "steps": s[2]})
	for id: String in LEAVES:
		var s: Array = LEAVES[id]
		var tones: Array = {"Leaves_Pine": season.pine, "Leaves_TwistedTree": season.bloom}.get(id, season.leaf)
		if not s[1]:
			tones = ["b4bcaa", "fffff4"]
		out[id] = material("leaf", {"skin": picture(s[0]), "plain": 1.0 if s[1] else 0.0, "sway": s[2], "tall": s[3],
				"low": Color(tones[0]), "high": Color(tones[1]), "rim": 0.6 if id.begins_with("Leaves_") else 0.0})
		if id.begins_with("Leaves_") and not story:
			out[id].next_pass = material("ink_leaf", {"skin": picture(s[0]), "sway": s[2], "tall": s[3]})
	out.Grass.set_shader_parameter("plain", 1.0)
	out.Grass.set_shader_parameter("low", Color(season.ground[0]).darkened(0.1))
	out.Grass.set_shader_parameter("high", Color(season.ground[1]))
	for id: String in ["Rocks", "PathRocks"]:
		out[id].set_shader_parameter("tint", Color(1.35, 1.24, 1.16) if not season.has("rock") or id == "PathRocks" else Color(1.3, 1.24, 1.36))
	out.MI_WindowGlass = material("prop", {"skin": picture("plaster"), "tint": Color("ffb84e"), "glow": 0.9})
	out.light = material("prop", {"skin": picture("plaster"), "tint": Color("ffc460"), "glow": 0.9, "size": 0.5, "painted": 1.0})
	for own: Array in [["brick", "brick", 0.55, 4.0], ["dressed", "dressed", 0.5, 4.0], ["slate", "slate", 0.9, 5.0], ["plank", "plank", 0.5, 5.0]]:
		out[own[0]] = material("prop", {"skin": picture(own[1]), "size": own[2], "steps": own[3], "painted": 1.0})
	out.deck = material("prop", {"skin": picture("plank"), "size": 0.5, "steps": 5.0, "painted": 1.0, "moves": 4})
	out.rope = material("prop", {"skin": picture("dressed"), "size": 0.5, "steps": 4.0, "painted": 1.0, "moves": 4})
	out.tinted = material("prop", {"skin": picture("plaster"), "tint": Color(1.42, 1.44, 1.55), "steps": 5.0, "painted": 1.0})
	out.cloth = out.tinted
	out.tiled = material("prop", {"skin": picture("tiles"), "steps": 5.0, "painted": 1.0})
	out.steam = material("prop", {"skin": picture("plaster"), "tint": Color(1.6, 1.62, 1.7), "glow": 0.25, "painted": 1.0})
	out.puff = material("prop", {"skin": picture("plaster"), "tint": Color(1.6, 1.62, 1.7), "glow": 0.25, "painted": 1.0, "moves": 1})
	out.flame = material("prop", {"skin": picture("plaster"), "tint": Color("ffc460"), "glow": 0.9, "size": 0.5, "painted": 1.0, "moves": 2})
	out.flag = material("prop", {"skin": picture("plaster"), "tint": Color(1.42, 1.44, 1.55), "steps": 5.0, "painted": 1.0, "moves": 3})
	out.aurora = material("aurora")
	out.water = material("water", {"noise": picture("noise")})
	out.ink = material("ink")
	if story:
		out.water.set_shader_parameter("deep", Color("3f8f9c"))
		out.water.set_shader_parameter("shallow", Color("7cc0c4"))
		out.dressed.set_shader_parameter("tint", Color(0.78, 0.84, 0.94))
		out.merge(_story_set(season))
	for id: String in out:
		if not story and out[id].shader == _shaders.prop and id not in ["PathRocks", "MI_WindowGlass", "steam", "puff"]:
			out[id].next_pass = material("ink", {"moves": {"flame": 2, "flag": 3, "deck": 4, "rope": 4}[id]}) if id in ["flame", "flag", "deck", "rope"] else out.ink
	if season.get("snow", false):
		for id: String in out:
			if out[id].shader == _shaders.prop and id not in ["PathRocks", "MI_WindowGlass", "light", "plank", "deck", "tinted", "cloth", "steam", "puff", "flame", "flag"]:
				out[id].set_shader_parameter("snow", 0.4 if id in ["tiled", "slate"] else 0.72)
	return out


## The rocks and trees of a storybook island.
func _story_set(season: Dictionary) -> Dictionary:
	var out := {}
	var grass := Color(season.ground[0]).lerp(Color(season.ground[1]), 0.5)
	for id: Array in [["Story_Rock", 0.3, 0.75], ["crags", 0.22, 1.0]]:
		out[id[0]] = material("story_rock", {"skin": picture("story_granite"), "turf": picture("story_turf"), "size": id[1], "moss": id[2], "grass": grass, "plain": float(id[0] == "crags"),
				"light_rock": Color(season.rock[0]), "dark_rock": Color(season.rock[1])})
	out.Story_Bark = material("prop", {"skin": picture("bark"), "tint": Color(0.8, 0.74, 0.72), "own_normals": 1.0})
	out.Story_Leaf = material("story_leaf", {"skin": picture("story_leaf"), "low": Color(season.leaf[0]), "high": Color(season.leaf[1]), "sway": 0.1})
	out.Story_Shrub = material("story_leaf", {"skin": picture("story_leaf"), "low": Color(season.shrub[0]), "high": Color(season.shrub[1]), "sway": 0.03, "tall": 1.0})
	out.Story_Fir = material("story_leaf", {"skin": picture("story_fir"), "low": Color(season.pine[0]), "high": Color(season.pine[1]), "sway": 0.08, "puffs": 0.0})
	return out


## Swaps a model of the kits for one of the storybook, at the same size: [name, size].
func told(id: String) -> Array:
	for each: Array in TOLD:
		if id.begins_with(each[0]):
			var to: String = each[1 + posmod(id.hash(), each.size() - 1)]
			var was := mesh(id).get_aabb().size
			var now := mesh(to).get_aabb().size
			return [to, 1.25 * was.y / now.y if each[0] in ["CommonTree", "Pine"] else maxf(was.x, was.z) / maxf(now.x, now.z)]
	return [id, 1.0]


## One model in many places. Places are transforms, each with a number from 0 to 1 that varies its colour.
func many(id: String, places: Array[Transform3D], mats: Dictionary, shadow := true) -> MultiMeshInstance3D:
	var shape: Mesh = mesh(id).duplicate()
	for s in shape.get_surface_count():
		var kind := shape.surface_get_material(s).resource_name
		shape.surface_set_material(s, mats["Story_Shrub" if id.begins_with("Story_Bush") else kind])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	# Without colours of their own, instances lose those of the mesh.
	mm.use_colors = id.begins_with("Story_")
	mm.mesh = shape
	mm.instance_count = places.size()
	for k in places.size():
		mm.set_instance_transform(k, places[k])
		if mm.use_colors:
			mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, Color(fposmod(places[k].origin.x * 7.31 + places[k].origin.z * 3.17, 1.0), 0, 0))
	var out := MultiMeshInstance3D.new()
	out.name = id
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func one(id: String, place: Transform3D, mats: Dictionary) -> MultiMeshInstance3D:
	return many(id, [place], mats)
