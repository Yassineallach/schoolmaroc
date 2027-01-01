extends Node
## Progress, settings and home-made panes, kept in one JSON file.
##
## The file is written to a temporary name and renamed, so closing the app
## halfway through a write cannot lose earlier progress. The file as it was at the last start stays as a spare.

signal settings_changed
signal look_changed  # text size, hand, contrast, glass or language: every screen has to be built again

const DEFAULTS := {
	"music": 0.6, "sounds": 0.8, "ambience": 0.5, "vibration": true,
	"live_check": true, "errors": "both", "show_check": true, "count": true, "auto_colour": true,
	"text_size": 1.0, "left_handed": false, "reduced_motion": false, "high_contrast": false,
	"read_aloud": false, "reader_offered": false, "palette": "jewel", "patterns": false,
	"quality": "balanced", "frame_rate": 60.0, "tool": "both", "language": "",
}
const CHOICES := {"errors": ["both", "cards", "off"], "text_size": [1.0, 1.25, 1.5, 2.0],
	"palette": ["jewel", "dusk", "meadow", "clear"], "quality": ["battery", "balanced", "best"], "frame_rate": [30.0, 60.0, 0.0]}
const LOOKS: Array[String] = ["text_size", "left_handed", "high_contrast", "palette", "patterns", "language"]
const BACKUP := "LEADSAVE1."
const VERSION := 9
## Panes remade since an earlier version of the save. A half-finished board of the old one cannot be used.
const REMADE := {
	2: ["2-6", "3-12", "3-15", "4-8", "5-8", "5-10", "6-4", "6-5", "6-6"],
	3: ["1-5", "1-h", "2-2", "2-7", "2-9", "3-5", "3-10", "3-13", "3-14", "3-h1", "4-5", "4-6", "4-7", "4-9", "5-2",
			"5-5", "5-6", "5-7", "5-9", "5-10", "6-1", "6-2", "6-3", "6-4", "6-5", "6-7", "6-8", "6-9", "6-10"],
	9: ["2-4", "2-6", "2-10", "2-h", "3-3", "3-6", "3-7", "3-9", "3-11", "3-12", "3-h2", "4-2", "4-3",
			"4-4", "4-7", "4-8", "4-10", "4-h", "5-1", "5-3", "5-4", "5-6", "5-8", "5-10", "5-h", "6-2",
			"6-4", "6-5", "6-6", "6-8", "6-9", "6-10", "6-h1", "6-h2"],
}
const REDESIGNED := 9  # from island 7 on, every pane changed or moved with this version

var path := "user://save.json"
var solved := {}
var boards := {}
var found := {}
var rules_seen := {}
var custom: Array = []
var settings := DEFAULTS.duplicate()
var player := {}
var opened := 1  # islands whose bridge has already been shown opening
var told := 0  # parts of the story that were shown, see Story
var _soon := Timer.new()


func _ready() -> void:
	_soon.one_shot = true
	_soon.wait_time = 0.6
	_soon.ignore_time_scale = true
	_soon.process_mode = Node.PROCESS_MODE_ALWAYS
	_soon.timeout.connect(write)
	add_child(_soon)
	load_file()


func load_file() -> void:
	var data := _read(path)
	if not data.is_empty():
		DirAccess.copy_absolute(path, path + ".old")
	for spare: String in [".tmp", ".old"]:
		if data.is_empty():
			data = _read(path + spare)
	_take(data)
	settings = DEFAULTS.duplicate()
	var kept := _dict(data, "settings")
	if kept.get("mark_mistakes") == false:  # the name of "errors" up to 0.3
		settings.errors = "off"
	for k in DEFAULTS:
		if typeof(kept.get(k)) == typeof(DEFAULTS[k]) and (not CHOICES.has(k) or CHOICES[k].has(kept[k])):
			settings[k] = kept[k]


func _take(data: Dictionary) -> void:
	solved = _dict(data, "solved")
	found = _dict(data, "found")
	rules_seen = _dict(data, "rules_seen")
	player = _dict(data, "player")
	opened = int(data.opened) if data.get("opened") is float else 1
	told = int(data.told) if data.get("told") is float else 0
	boards = {}
	var version := VERSION if data.is_empty() else int(data.get("version", 1))
	var kept := _dict(data, "boards")
	for id: String in kept:
		if _is_board(kept[id]) and not _outdated(id, version):
			boards[id] = kept[id]
	custom = []
	var own: Array = data.custom if data.get("custom") is Array else []
	for d in own:
		var clean := PaneCheck.clean(d)
		if not clean.is_empty():
			clean["id"] = str(d.get("id", new_custom_id()))
			clean["verified"] = bool(d.get("verified", false))
			if version < 2 and clean.rules.any(func(r: Dictionary) -> bool: return r.t in ["solitude", "mingle"]):
				clean.verified = false
			custom.append(clean)


static func _outdated(id: String, version: int) -> bool:
	if id.get_slice("-", 0).to_int() > 6:
		return version < REDESIGNED
	return REMADE.keys().any(func(v: int) -> bool: return version < v and REMADE[v].has(id))


static func _is_board(d: Variant) -> bool:
	if not d is Dictionary or not d.get("cell_notes", {}) is Dictionary:
		return false
	for k: String in ["colours", "joined", "edge_notes", "brushed", "auto"]:
		var list: Variant = d.get(k, [])
		if not list is Array or not list.all(func(v: Variant) -> bool: return v is float or v is int):
			return false
	return true


func _read(file: String) -> Dictionary:
	if not FileAccess.file_exists(file):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(file)) != OK or not json.data is Dictionary:
		return {}
	return json.data


func _dict(data: Dictionary, key: String) -> Dictionary:
	return data[key] if data.get(key) is Dictionary else {}


func _progress() -> Dictionary:
	return {"version": VERSION, "solved": solved, "boards": boards, "found": found, "rules_seen": rules_seen,
			"custom": custom, "player": player, "opened": opened, "told": told}


## Progress as text to keep somewhere safe. Settings stay out, because they belong to the phone.
func backup() -> String:
	var raw := JSON.stringify(_progress()).to_utf8_buffer()
	return BACKUP + Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))


## What a backup holds, or an empty dictionary when the text is not a whole one.
func read_backup(code: String) -> Dictionary:
	code = code.strip_edges()
	if not code.begins_with(BACKUP) or code.length() > 2_000_000:
		return {}
	var raw := Marshalls.base64_to_raw(code.substr(BACKUP.length()))
	if raw.is_empty():
		return {}
	var json := JSON.new()
	if json.parse(raw.decompress_dynamic(8_000_000, FileAccess.COMPRESSION_DEFLATE).get_string_from_utf8()) != OK:
		return {}
	return json.data if json.data is Dictionary and json.data.get("solved") is Dictionary else {}


func restore(data: Dictionary) -> void:
	_take(data)
	write()


## Forgets every pane that was played. Home-made panes and settings stay.
func clear_progress() -> void:
	_take({"version": VERSION, "custom": custom})
	write()


## For every stroke on a pane: a nearly finished game takes too long to write each time.
## Leaving the app writes at once (see main.gd).
func write_soon() -> void:
	_soon.start()


func write() -> void:
	_soon.stop()
	var file := FileAccess.open(path + ".tmp", FileAccess.WRITE)
	if file == null:
		push_warning("Could not save progress: %s" % error_string(FileAccess.get_open_error()))
		return
	var all := _progress()
	all["settings"] = settings
	var text := JSON.stringify(all).to_utf8_buffer()
	file.store_buffer(text)
	file.close()
	# On a full phone the text is cut short without an error.
	if FileAccess.get_size(path + ".tmp") != text.size():
		push_warning("Could not save progress: the phone is full")
		DirAccess.remove_absolute(path + ".tmp")
		return
	DirAccess.rename_absolute(path + ".tmp", path)


func is_solved(id: String) -> bool:
	return solved.has(id)


func set_setting(key: String, value: Variant) -> void:
	settings[key] = value
	settings_changed.emit()
	write()
	if LOOKS.has(key):
		look_changed.emit()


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
