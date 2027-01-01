extends Node
## Solved levels, achievements, settings, and the half-played level, kept in user://.

signal achieved(ids: PackedStringArray)

const MUSIC_AT_FIRST := 0.7
const SOUNDS_AT_FIRST := 1.0
## How fast things move, for each step of the speed bar.
const PACES: Array[float] = [0.6, 1.0, 1.5, 2.2, 3.5]
## The same for the view zooming in and out of boxes. At 0 it does not.
const ZOOMS: Array[float] = [0.0, 0.6, 1.0, 1.6, 2.6]
## Seconds from one step to the next while a way is being held.
const HOLDS: Array[float] = [0.45, 0.28, 0.19, 0.13, 0.065]
const STYLES: Array[String] = ["", "letters", "pencil", "plain"]

var path := "user://progress.cfg"  # tests point this elsewhere
var music := MUSIC_AT_FIRST  # volumes, from 0 to 1
var sounds := SOUNDS_AT_FIRST
var speed := 1  # which of PACES
var vibration := true
var shapes := true
var arrows := false  # arrow buttons on the screen, for those who would rather not swipe
var calm := false  # follows the phone until the player changes it
var open_all := false  # every puzzle can be played, whatever has been solved
var zoom := 2  # which of ZOOMS
var hold := 3  # which of HOLDS
var style := ""  # one of STYLES, for the puzzles that have none of their own
var apart := false  # boxes laid out side by side instead of one inside the other
var grid := false  # lines between the cells
var flying := true  # chips, stars and rings
var eyes := true  # they look where they go, and blink
var keys := {}  # action -> what the player chose for it. See Keys
var buttons := {}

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
	open_all = file.get_value("settings", "open_all", false)
	zoom = clampi(file.get_value("settings", "zoom", 2), 0, ZOOMS.size() - 1)
	hold = clampi(file.get_value("settings", "hold", 3), 0, HOLDS.size() - 1)
	style = file.get_value("settings", "style", "")
	if not STYLES.has(style):
		style = ""
	apart = file.get_value("settings", "apart", false)
	grid = file.get_value("settings", "grid", false)
	flying = file.get_value("settings", "flying", true)
	eyes = file.get_value("settings", "eyes", true)
	keys = Keys.read(file.get_value("settings", "keys", {}), false)
	buttons = Keys.read(file.get_value("settings", "buttons", {}), true)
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
	for key in ["music", "sounds", "speed", "vibration", "shapes", "arrows", "open_all", "zoom", "hold", "style", "apart", "grid", "flying", "eyes", "keys", "buttons"]:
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


## Everything that has been done, for taking along.
func record() -> Dictionary:
	return {"solved": _solved, "helped": _helped.keys(), "earned": _earned.keys()}


## A result from elsewhere. Returns whether it is new, or better than the one there was.
func take_over(id: String, moves: int, helped: bool) -> bool:
	if _solved.has(id) and (moves == 0 or best(id) > 0 and best(id) <= moves):
		return false
	_solved[id] = moves
	if helped:
		_helped[id] = true
	else:
		_helped.erase(id)
	return true


func take_over_award(id: String) -> void:
	_earned[id] = true


func hold_place(id: String, positions: Array[Vector3i], moves: int, helped := false, stamp := 0) -> void:
	_resume = {"id": id, "stamp": stamp, "pos": positions.duplicate(), "moves": moves, "helped": helped}
	save()


## Nothing when the puzzle has another look than it had then, since an update may change one.
func held_place(id: String, stamp := 0) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if _resume.get("id", "") == id and _resume.get("stamp", 0) == stamp:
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


## How much faster than usual the view zooms, or 0 when it does not.
func zoom_pace() -> float:
	return 0.0 if calm else ZOOMS[zoom]


func buzz(ms: int, strength := 0.4) -> void:
	if vibration:
		Input.vibrate_handheld(ms, strength)
