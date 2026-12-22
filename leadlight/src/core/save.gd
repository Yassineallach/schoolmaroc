extends Node
## Progress, settings and home-made panes, kept in one JSON file.
##
## The file is written to a temporary name and renamed, so closing the app
## halfway through a write cannot lose earlier progress.

signal settings_changed
signal look_changed  # text size, hand, contrast or glass: every screen has to be built again

const DEFAULTS := {
	"music": 0.6, "sounds": 0.8, "ambience": 0.5, "vibration": true,
	"live_check": true, "errors": "both", "show_check": true, "count": true, "auto_colour": true,
	"text_size": 1.0, "left_handed": false, "reduced_motion": false, "high_contrast": false,
	"read_aloud": false, "reader_offered": false, "palette": "jewel", "patterns": false,
	"quality": "balanced", "frame_rate": 60.0, "tool": "both",
}
const CHOICES := {"errors": ["both", "cards", "off"], "text_size": [1.0, 1.25, 1.5, 2.0],
	"palette": ["jewel", "dusk", "meadow", "clear"], "quality": ["battery", "balanced", "best"], "frame_rate": [30.0, 60.0, 0.0]}
const LOOKS: Array[String] = ["text_size", "left_handed", "high_contrast", "palette", "patterns"]
const BACKUP := "LEADSAVE1."
const VERSION := 8
## Panes remade since an earlier version of the save. A half-finished board of the old one cannot be used.
const REMADE := {
	2: ["2-6", "3-12", "3-15", "4-8", "5-8", "5-10", "6-4", "6-5", "6-6"],
	3: ["1-5", "1-h", "2-2", "2-7", "2-9", "3-5", "3-10", "3-13", "3-14", "3-h1", "4-5", "4-6", "4-7", "4-9", "5-2",
			"5-5", "5-6", "5-7", "5-9", "5-10", "6-1", "6-2", "6-3", "6-4", "6-5", "6-7", "6-8", "6-9", "6-10"],
	4: ["7-2", "7-12", "7-17", "7-19", "7-21", "7-22", "7-23", "7-25", "8-11", "8-13", "8-16", "8-19", "8-21", "8-22",
			"8-23", "8-25", "9-11", "9-14", "9-19", "9-21", "9-22", "9-23", "9-25", "10-8", "10-12", "10-16", "10-19", "10-21",
			"10-22", "10-23", "10-25", "11-9", "11-13", "11-19", "11-21", "11-22", "11-23", "11-25", "12-2", "12-13", "12-16", "12-19",
			"12-21", "12-22", "12-23", "12-25", "13-9", "13-13", "13-16", "13-19", "13-21", "13-22", "13-23", "13-25"],
	5: ["14-10", "14-16", "14-19", "14-21", "14-22", "14-23", "14-25", "15-11", "15-17", "15-19", "15-20", "15-22", "15-23",
			"15-25", "16-2", "16-11", "16-14", "16-17", "16-19", "16-21", "16-22", "16-23", "16-25", "17-11", "17-13", "17-16",
			"17-19", "17-21", "17-22", "17-23", "17-25", "18-10", "18-13", "18-16", "18-19", "18-21", "18-22", "18-23", "18-25",
			"19-11", "19-14", "19-17", "19-19", "19-21", "19-22", "19-23", "19-25", "20-10", "20-13", "20-17", "20-19", "20-21",
			"20-22", "20-23", "20-25"],
	6: ["21-10", "21-13", "21-17", "21-19", "21-21", "21-22", "21-23", "21-25", "22-10", "22-11", "22-19", "22-21", "22-22",
			"22-23", "22-25", "23-10", "23-14", "23-17", "23-21", "23-22", "23-23", "23-25", "24-6", "24-10", "24-12", "24-16",
			"24-19", "24-21", "24-22", "24-23", "24-25", "25-9", "25-17", "25-19", "25-21", "25-22", "25-23", "25-25", "26-11",
			"26-17", "26-19", "26-21", "26-22", "26-23", "26-25", "27-11", "27-13", "27-19", "27-21", "27-22", "27-23", "27-25"],
	7: ["28-8", "28-9", "28-10", "28-21", "28-22", "28-23", "28-25", "29-8", "29-9", "29-10", "29-21", "29-22", "29-23",
			"29-25", "30-10", "30-12", "30-17", "30-19", "30-21", "30-22", "30-23", "30-25", "31-8", "31-13", "31-17", "31-19",
			"31-21", "31-22", "31-23", "31-25", "32-9", "32-10", "32-13", "32-17", "32-19", "32-21", "32-22", "32-23", "32-25",
			"33-11", "33-12", "33-13", "33-17", "33-19", "33-21", "33-22", "33-23", "33-25"],
	8: ["34-10", "34-13", "34-17", "34-19", "34-21", "34-22", "34-23", "34-25", "35-4", "35-11", "35-17", "35-21", "35-22",
			"35-23", "35-25", "36-10", "36-11", "36-15", "36-21", "36-22", "36-23", "36-25", "37-7", "37-9", "37-17", "37-21",
			"37-22", "37-23", "37-25", "38-2", "38-5", "38-9", "38-11", "38-21", "38-22", "38-23", "38-25", "39-2", "39-8",
			"39-10", "39-21", "39-22", "39-23", "39-25", "40-7", "40-8", "40-11", "40-12", "40-15", "40-21", "40-22", "40-23",
			"40-25"],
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
	if data.is_empty():
		data = _read(path + ".tmp")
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
	boards = {}
	var version := VERSION if data.is_empty() else int(data.get("version", 1))
	var kept := _dict(data, "boards")
	for id: String in kept:
		if _is_board(kept[id]) and not REMADE.keys().any(func(v: int) -> bool: return version < v and REMADE[v].has(id)):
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
			"custom": custom, "player": player, "opened": opened}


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
	file.store_string(JSON.stringify(all))
	file.close()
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
