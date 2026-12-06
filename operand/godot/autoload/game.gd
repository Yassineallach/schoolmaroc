## Global game access: catalog, the current run and saving.
## Saves go to user://run.json and user://profile.json via a temp file and rename, so an
## app killed mid-write never leaves a broken save (docs/02-design.md §14).
extends Node

const Run = preload("res://core/run.gd")
const RUN_PATH := "user://run.json"
const PROFILE_PATH := "user://profile.json"

var catalog: Dictionary
var run = null
var profile := {"version": 1, "runs": 0, "wins": 0, "best_ante": 0, "best_line": 0}


## Smallest desktop window: below this the text gets too small to read and taps too fine.
const MIN_WINDOW := Vector2i(960, 540)


func _ready() -> void:
	# Desktop: the window opens maximized (project setting) and cannot shrink below MIN_WINDOW.
	# Phones and tablets always run full screen, so this only applies to PC builds.
	if OS.has_feature("pc") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_min_size(MIN_WINDOW)
	catalog = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var p = _read(PROFILE_PATH)
	if p is Dictionary:
		profile.merge(p, true)


func new_run(bag_id: String, seed := "") -> void:
	if seed == "":
		seed = _random_seed()
	run = Run.new_run(catalog, seed, bag_id)
	profile["runs"] += 1
	save()


## A Trial: a normal run with the Trial's fixed rules applied from the start.
func new_trial(trial_id: String, seed := "") -> bool:
	if seed == "":
		seed = _random_seed()
	var r = Run.new_run(catalog, seed, "draft")
	if not r.apply_trial(trial_id).get("ok", false):
		return false
	run = r
	profile["runs"] += 1
	save()
	return true


## Trials beaten (Ante 8 Boss reached and won), by id.
func trial_won(trial_id: String) -> bool:
	return profile.get("trials_won", []).has(trial_id)


func has_saved_run() -> bool:
	return FileAccess.file_exists(RUN_PATH)


func load_run() -> bool:
	var d = _read(RUN_PATH)
	if not (d is Dictionary) or int(d.get("version", 0)) != 2:
		return false
	run = Run.from_dict(catalog, d)
	return true


func save() -> void:
	if run and run.phase not in ["lost", "won"]:
		_write(RUN_PATH, run.to_dict())
	_write(PROFILE_PATH, profile)


## Called when a run ends: record stats and delete the run save.
func finish_run() -> void:
	if run:
		profile["best_ante"] = max(profile["best_ante"], run.ante)
		profile["best_line"] = max(profile["best_line"], run.stats["best_line"])
		if run.won:
			profile["wins"] += 1
			if run.trial_id != "":
				var tw: Array = profile.get("trials_won", [])
				if not tw.has(run.trial_id):
					tw.append(run.trial_id)
				profile["trials_won"] = tw
	if FileAccess.file_exists(RUN_PATH):
		DirAccess.remove_absolute(RUN_PATH)
	_write(PROFILE_PATH, profile)


func _write(path: String, data) -> void:
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(tmp, path)


func _read(path: String):
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


func _random_seed() -> String:
	const CHARS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
	var r := RandomNumberGenerator.new()
	r.randomize()
	var s := ""
	for i in 8:
		s += CHARS[r.randi_range(0, CHARS.length() - 1)]
	return s


## Android: save when the app goes to the background.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		save()


## Catalog entry by kind and id ({} if unknown); usable without a run (menu screens).
func run_entry(kind: String, id: String) -> Dictionary:
	for e in catalog.get(kind, []):
		if e["id"] == id:
			return e
	return {}
