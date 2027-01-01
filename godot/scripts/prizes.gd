class_name Prizes
extends RefCounted
## Cups, badges and the podium of the league, from assets/league/league.glb (tools/blender/league.py).

const AT := "res://assets/league/league.glb"
const METALS := [Color("ffbe2e"), Color("cbd6ea"), Color("e2925a")]        # gold, silver, bronze

static var _toys := {}
static var _mats := {}

static func toy(what: String) -> Mesh:
	if _toys.is_empty():
		var inst: Node = (load(AT) as PackedScene).instantiate()
		for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
			_toys[String(mi.name)] = mi.mesh
		inst.free()
	return _toys.get(what)

static func _mat(glow: bool, tint: Color, rough: float) -> ShaderMaterial:
	var key := "%s|%s|%.2f" % [glow, tint.to_html(), rough]
	if not _mats.has(key):
		var m := ShaderMaterial.new()
		m.shader = World.shader(World.GLOW if glow else World.PAINT)
		m.set_shader_parameter("tint", tint)
		if not glow:
			m.set_shader_parameter("rough", rough)
			m.set_shader_parameter("spill", 0.5)
		_mats[key] = m
	return _mats[key]

static func piece(what: String, tint := Color.WHITE, rough := 0.55) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = what
	mi.mesh = toy(what)
	for i in mi.mesh.get_surface_count():
		var made := mi.mesh.surface_get_material(i)
		mi.set_surface_override_material(i, _mat(made != null and made.resource_name.begins_with("glow"), tint, rough))
	return mi

## The cup of a theme; medal: 0 gold, 1 silver, 2 bronze.
static func cup(theme: String, medal: int) -> MeshInstance3D:
	return piece("cup_" + theme, METALS[medal], 0.24)

static func badge(tier: int) -> MeshInstance3D:
	return piece("badge_pearl" if tier == 3 else "badge", Color(League.COLORS[tier]), 0.26)
