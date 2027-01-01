extends Node
## Solved levels, achievements, settings, and the half-played level, kept in user://.

signal achieved(ids: PackedStringArray)

const MUSIC_AT_FIRST := 0.7
const SOUNDS_AT_FIRST := 1.0
## How fast things move, for each step of the speed bar.
const PACES: Array[float] = [0.6, 1.0, 1.5, 2.2, 3.5]

var path := "user://progress.cfg"  # tests point this elsewhere
var music := MUSIC_AT_FIRST  # volumes, from 0 to 1
var sounds := SOUNDS_AT_FIRST
var speed := 1  # which of PACES
var vibration := true
var shapes := true
var arrows := false  # arrow buttons on the screen, for those who would rather not swipe
var calm := false  # follows the phone until the player changes it
var open_all := false  # debug builds only

var _phone_calm := false
var _solved := {}  # level id -> fewest moves
var _resume := {}  # level id, positions, whether hints helped
var _helped := {}  # level id -> true when its best was reached with a hint
var _earned := {}  # achievement id -> true


func _ready() -> void:
	_phone_calm = _phone_wants_calm()
	calm = _phone_calm
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	music = _volume(file.get_value("settings", "music", true), MUSIC_AT_FIRST)
	sounds = _volume(file.get_value("settings", "sounds", true), SOUNDS_AT_FIRST)
	speed = clampi(file.get_value("settings", "speed", 1), 0, PACES.size() - 1)
	vibration = file.get_value("settings", "vibration", true)
	shapes = file.get_value("settings", "shapes", true)
	arrows = file.get_value("settings", "arrows", false)
	calm = file.get_value("settings", "calm", _phone_calm)
	open_all = OS.is_debug_build() and file.get_value("settings", "open_all", false)
	_solved = file.get_value("progress", "solved", {})
	_resume = file.get_value("progress", "resume", {})
	_earned = file.get_value("progress", "earned", {})
	_helped = file.get_value("progress", "helped", {})


## Before version 0.10 these were only on or off.
static func _volume(saved: Variant, at_first: float) -> float:
	if saved is bool:
		return at_first if saved else 0.0
	return clampf(saved, 0.0, 1.0)


## The phone's "remove animations" setting may change while the game is in the background.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED:
		var now := _phone_wants_calm()
		if calm == _phone_calm:
			calm = now
		_phone_calm = now


func _phone_wants_calm() -> bool:
	if Engine.has_singleton("AndroidRuntime"):
		# Godot's own call does not report this on Android, so read the setting itself.
		var resolver: JavaObject = Engine.get_singleton("AndroidRuntime").getApplicationContext().getContentResolver()
		var settings: JavaClass = JavaClassWrapper.wrap("android.provider.Settings$Global")
		return settings.getFloat(resolver, "animator_duration_scale", 1.0) == 0.0
	return DisplayServer.accessibility_should_reduce_animation() == 1


func save() -> void:
	var file := ConfigFile.new()
	for key in ["music", "sounds", "speed", "vibration", "shapes", "arrows", "open_all"]:
		file.set_value("settings", key, get(key))
	if calm != _phone_calm:
		file.set_value("settings", "calm", calm)
	file.set_value("progress", "solved", _solved)
	file.set_value("progress", "resume", _resume)
	file.set_value("progress", "earned", _earned)
	file.set_value("progress", "helped", _helped)
	# Write beside the old file first, so a crash never leaves half a save.
	if file.save(path + ".new") == OK:
		DirAccess.rename_absolute(path + ".new", path)
	else:
		push_warning("Could not save progress")


func is_solved(id: String) -> bool:
	return _solved.has(id)


func has_solved_any() -> bool:
	return not _solved.is_empty()


## 0 when it is not solved, or solved in a number of moves nobody knows.
func best(id: String) -> int:
	return _solved.get(id, 0)


## Until version 0.15.1 a level taken up again half way counted only the moves since. Nothing
## can be solved in fewer moves than its shortest solution, so such a number is wrong.
func doubt(id: String, shortest: int) -> void:
	if best(id) > 0 and best(id) < shortest:
		_solved[id] = 0


## Whether the best so far was reached with the game making some of the moves.
func was_helped(id: String) -> bool:
	return _helped.has(id)


func mark_solved(id: String, moves: int, helped := false) -> void:
	if not helped and moves <= best(id):
		_helped.erase(id)
	if best(id) == 0 or moves < best(id):
		_solved[id] = moves
		if helped:
			_helped[id] = true
		else:
			_helped.erase(id)
	_resume = {}
	save()


func hold_place(id: String, positions: Array[Vector3i], moves: int, helped := false) -> void:
	_resume = {"id": id, "pos": positions.duplicate(), "moves": moves, "helped": helped}
	save()


func held_place(id: String) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if _resume.get("id", "") == id:
		out.assign(_resume.pos)
	return out


## How many moves led to the held place, or 0 when that is not known.
func held_moves(id: String) -> int:
	return _resume.get("moves", 0) if _resume.get("id", "") == id else 0


func held_with_help(id: String) -> bool:
	return _resume.get("id", "") == id and _resume.get("helped", false)


func held_level() -> String:
	return _resume.get("id", "")


func drop_place() -> void:
	if not _resume.is_empty():
		_resume = {}
		save()


func forget_everything() -> void:
	_solved.clear()
	_earned.clear()
	_helped.clear()
	_resume = {}
	save()


func has_earned(id: String) -> bool:
	return _earned.has(id)


## Keeps the ones that are new, and tells of them together.
func earn(ids: PackedStringArray) -> void:
	var fresh := PackedStringArray()
	for id in ids:
		if not _earned.has(id):
			_earned[id] = true
			fresh.push_back(id)
	if not fresh.is_empty():
		save()
		achieved.emit(fresh)


func pace() -> float:
	return PACES[speed]


func buzz(ms: int, strength := 0.4) -> void:
	if vibration:
		Input.vibrate_handheld(ms, strength)
