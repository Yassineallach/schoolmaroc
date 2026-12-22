class_name Models
## Shapes from the model kits, and the materials of one island.
## Each island has its own materials, so its season and its daylight are its own.

const KITS: Array[String] = ["nature", "village", "props"]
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
## Ground, leaves and blossom of each island, dark to light.
const SEASONS: Array[Dictionary] = [
	{"ground": ["4f7a2a", "9abf4a"], "leaf": ["3f6b1f", "a3c545"], "pine": ["2c5a35", "6d9c4c"], "bloom": ["b8546c", "f6b9c0"]},
	{"ground": ["52803a", "a3c65c"], "leaf": ["477326", "b0cc55"], "pine": ["2c5a35", "6d9c4c"], "bloom": ["b9486a", "f9b6c4"]},
	{"ground": ["566f38", "93a852"], "leaf": ["4b6a27", "a9b84a"], "pine": ["1f4a35", "5a8a4d"], "bloom": ["a63d24", "e98a3c"]},
	{"ground": ["7a7030", "c2a24a"], "leaf": ["a8481c", "f0b03c"], "pine": ["35572f", "86934a"], "bloom": ["8f2f1d", "e4722e"]},
	{"ground": ["3f6f4a", "86ac66"], "leaf": ["2d6450", "82b877"], "pine": ["1d4c48", "4f8f78"], "bloom": ["5f5a9c", "b9b2e6"]},
	{"ground": ["74803a", "bfc063"], "leaf": ["8c7a20", "e8cf58"], "pine": ["35572f", "86934a"], "bloom": ["d29a86", "fff0de"]},
]

var _meshes := {}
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
	var season := SEASONS[island]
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
				"low": Color(tones[0]), "high": Color(tones[1])})
		if id.begins_with("Leaves_"):
			out[id].next_pass = material("ink_leaf", {"skin": picture(s[0]), "sway": s[2], "tall": s[3]})
	out.Grass.set_shader_parameter("plain", 1.0)
	out.Grass.set_shader_parameter("low", Color(season.ground[0]).darkened(0.1))
	out.Grass.set_shader_parameter("high", Color(season.ground[1]))
	for id: String in ["Rocks", "PathRocks"]:
		out[id].set_shader_parameter("tint", Color(1.35, 1.24, 1.16))
	out.MI_WindowGlass = material("prop", {"skin": picture("plaster"), "tint": Color("ffb84e"), "glow": 0.9})
	for own: Array in [["brick", "brick", 0.55, 4.0], ["dressed", "dressed", 0.5, 4.0], ["slate", "slate", 0.9, 5.0], ["plank", "plank", 0.5, 5.0]]:
		out[own[0]] = material("prop", {"skin": picture(own[1]), "size": own[2], "steps": own[3], "painted": 1.0})
	out.ink = material("ink")
	for id: String in out:
		if out[id].shader == _shaders.prop and id not in ["PathRocks", "MI_WindowGlass"]:
			out[id].next_pass = out.ink
	return out


## One model in many places. Places are transforms, each with a number from 0 to 1 that varies its colour.
func many(id: String, places: Array[Transform3D], mats: Dictionary, shadow := true) -> MultiMeshInstance3D:
	var shape: Mesh = mesh(id).duplicate()
	for s in shape.get_surface_count():
		shape.surface_set_material(s, mats[shape.surface_get_material(s).resource_name])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = shape
	mm.instance_count = places.size()
	for k in places.size():
		mm.set_instance_transform(k, places[k])
		mm.set_instance_custom_data(k, Color(fposmod(places[k].origin.x * 7.31 + places[k].origin.z * 3.17, 1.0), 0, 0))
	var out := MultiMeshInstance3D.new()
	out.name = id
	out.multimesh = mm
	out.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return out


func one(id: String, place: Transform3D, mats: Dictionary) -> MultiMeshInstance3D:
	return many(id, [place], mats)
