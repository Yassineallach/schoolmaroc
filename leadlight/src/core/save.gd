extends Node
## Progress, settings and home-made panes, kept in one JSON file.
##
## The file is written to a temporary name and renamed, so closing the app
## halfway through a write cannot lose earlier progress.

signal settings_changed

const DEFAULTS := {
	"music": 0.6, "sounds": 0.8, "auto_colour": true, "live_check": true,
	"reduced_motion": false, "vibration": true, "mark_mistakes": true, "tool": "both",
}

var path := "user://save.json"
var solved := {}
var boards := {}
var found := {}
var rules_seen := {}
var custom: Array = []
var settings := DEFAULTS.duplicate()
var player := {}
var opened := 1  # islands whose bridge has already been shown opening


func _ready() -> void:
	load_file()


func load_file() -> void:
	var data := _read(path)
	if data.is_empty():
		data = _read(path + ".tmp")
	solved = _dict(data, "solved")
	boards = _dict(data, "boards")
	found = _dict(data, "found")
	rules_seen = _dict(data, "rules_seen")
	player = _dict(data, "player")
	opened = int(data.get("opened", 1))
	custom = []
	for d in data.get("custom", []):
		var clean := PaneCheck.clean(d)
		if not clean.is_empty():
			clean["id"] = str(d.get("id", new_custom_id()))
			clean["verified"] = bool(d.get("verified", false))
			custom.append(clean)
	settings = DEFAULTS.duplicate()
	var kept := _dict(data, "settings")
	for k in DEFAULTS:
		if typeof(kept.get(k)) == typeof(DEFAULTS[k]):
			settings[k] = kept[k]


func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return {}
	return json.data


func _dict(data: Dictionary, key: String) -> Dictionary:
	return data[key] if data.get(key) is Dictionary else {}


func write() -> void:
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Could not save progress: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify({"version": 1, "solved": solved, "boards": boards, "found": found,
			"rules_seen": rules_seen, "custom": custom, "settings": settings, "player": player,
			"opened": opened}))
	file.close()
	DirAccess.rename_absolute(path + ".tmp", path)


func is_solved(id: String) -> bool:
	return solved.has(id)


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	settings_changed.emit()
	write()


func new_custom_id() -> String:
	return "my-%d-%d" % [int(Time.get_unix_time_from_system()), randi() % 10000]


func put_custom(d: Dictionary) -> void:
	for i in custom.size():
		if custom[i].id == d.id:
			custom[i] = d
			write()
			return
	custom.append(d)
	write()


func remove_custom(id: String) -> void:
	custom = custom.filter(func(d: Dictionary) -> bool: return d.id != id)
	boards.erase(id)
	solved.erase(id)
	write()
