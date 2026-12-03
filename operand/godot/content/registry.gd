## Builds item objects from catalog entries. An item is implemented when
## res://content/<kind>/<id>.gd exists; otherwise it gets the inert base Effect.
extends RefCounted

const Effect = preload("res://core/effect.gd")


static func script_path(kind: String, id: String) -> String:
	return "res://content/%s/%s.gd" % [kind, id]


static func is_implemented(kind: String, id: String) -> bool:
	return ResourceLoader.exists(script_path(kind, id))


static func make(kind: String, entry: Dictionary):
	var path := script_path(kind, entry["id"])
	var e = load(path).new() if ResourceLoader.exists(path) else Effect.new()
	e.setup(entry)
	return e


static func implemented_ids(kind: String) -> Array[String]:
	var out: Array[String] = []
	var dir := DirAccess.open("res://content/" + kind)
	if dir:
		for f in dir.get_files():
			if f.ends_with(".gd"):
				out.append(f.get_basename())
	return out
