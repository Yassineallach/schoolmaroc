class_name Wear
extends RefCounted
## Hats and extras. The models come from assets/wear/wear.glb (tools/blender/wear.py) and stand where they are worn,
## on a character that is one metre tall.

const AT := "res://assets/wear/wear.glb"
## Which bone each one follows. Everything that is not listed sits on the head.
const ON_TORSO := ["scarf", "bowtie", "backpack", "cape", "medal", "swimring", "wings", "ukulele", "balloon", "jetpack", "snowboard", "sash", "banner", "rosette",
	"bib", "whistle", "towel", "skis", "titlebelt"]

## These would look unfinished in plain white, so with a white accent they come in a colour of their own.
const FESTIVE := {"balloon": "red", "beacon": "red", "sash": "purple", "banner": "hotpink", "rosette": "blue",
	"backcap": "red", "sweatband": "blue", "cyclist": "yellow", "skigoggles": "teal", "visor": "blue", "rally": "red", "bib": "blue", "sportshades": "red", "whistle": "red", "towel": "blue", "skis": "red",
	"titlebelt": "red"}

static var _toys := {}
static var _mats := {}

static func bone_of(id: String) -> String:
	return "torso" if id in ON_TORSO else "head"

static func toy(what: String) -> Mesh:
	if _toys.is_empty():
		var inst: Node = (load(AT) as PackedScene).instantiate()
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			_toys[String(mi.name)] = mi.mesh
		inst.free()
	return _toys.get(what)

static func has(what: String) -> bool:
	return toy(what) != null

static func _mat(glow: bool, tint: Color) -> ShaderMaterial:
	var key := "%s|%s" % [glow, tint.to_html()]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = World.shader(World.GLOW if glow else World.PAINT)
		m.set_shader_parameter("tint", tint)
		if not glow:
			m.set_shader_parameter("rough", 0.55)
			m.set_shader_parameter("spill", 0.5)
		_mats[key] = m
	return _mats[key]

static func piece(what: String, tint: Color, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = toy(what)
	mi.position = pos
	for i in mi.mesh.get_surface_count():
		var made := mi.mesh.surface_get_material(i)
		mi.set_surface_override_material(i, _mat(made != null and made.resource_name.begins_with("glow"), tint))
	return mi

## The colour of the pieces that go with the outfit.
static func accent(look: Dictionary) -> Color:
	return G.color("white" if look.pattern_color == look.upper else look.pattern_color)

## Builds one item. Parts that move by themselves are put into `loose` under the name of their movement.
static func build(id: String, look: Dictionary, loose: Dictionary) -> Node3D:
	var g := Node3D.new()
	var tint := accent(look)
	if tint == G.color("white"):
		tint = G.color(FESTIVE.get(id, "white"))
	match id:
		"cat", "bunny":
			g.add_child(piece(id, G.color(look.upper)))
		"propeller":
			g.add_child(piece(id, tint))
			loose.spin = piece("propeller_spin", tint, Vector3(0, 1.108, 0))
			g.add_child(loose.spin)
		"halo":
			loose.hover = piece(id, tint, Vector3(0, 1.15, 0))
			g.add_child(loose.hover)
		"ufo":
			loose.hover = piece(id, tint, Vector3(0, 1.15, 0))
			g.add_child(loose.hover)
		"cape":
			loose.cape = piece(id, tint, Vector3(0, 0.625, -0.295))
			g.add_child(loose.cape)
			g.add_child(piece("cape_clasp", tint))
		"wings":
			loose.wings = []
			for s in ["wing_l", "wing_r"]:
				var w := piece(s, tint, Vector3(0.02 if s == "wing_l" else -0.02, 0.5, -0.33))
				loose.wings.append(w)
				g.add_child(w)
			g.add_child(piece("balloon_knot", tint))
		"balloon":
			loose.sway = piece(id, tint, Vector3(0, 0.5, -0.335))
			g.add_child(loose.sway)
			g.add_child(piece("balloon_knot", tint))
		"banner":
			loose.flag = piece(id, tint, Vector3(0, 0.5, -0.37))
			g.add_child(loose.flag)
			g.add_child(piece("banner_strap", tint))
		"jetpack":
			g.add_child(piece(id, tint))
			loose.flame = piece("jet_flame", tint, Vector3(0, 0.25, -0.437))
			loose.flame.scale = Vector3(1, 0.01, 1)
			loose.flame.visible = false
			g.add_child(loose.flame)
		_:
			g.add_child(piece(id, tint))
	return g
