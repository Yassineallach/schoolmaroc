extends Node
## Solved levels, settings, and the half-played level, kept in user://.


var path := "user://progress.cfg"  # tests point this elsewhere
var music := true
var sounds := true
var vibration := true
var shapes := true
var arrows := false  # arrow buttons on the screen, for those who would rather not swipe
var calm := false  # follows the phone until the player changes it
var open_all := false  # debug builds only

var _phone_calm := false
var _solved := {}  # level id -> fewest moves
var _resume := {}  # level id, positions


func _ready() -> void:
	_phone_calm = _phone_wants_calm()
	calm = _phone_calm
	var file := ConfigFile.new()
	if file.load(path) != OK:
		return
	music = file.get_value("settings", "music", true)
	sounds = file.get_value("settings", "sounds", true)
	vibration = file.get_value("settings", "vibration", true)
	shapes = file.get_value("settings", "shapes", true)
	arrows = file.get_value("settings", "arrows", false)
	calm = file.get_value("settings", "calm", _phone_calm)
	open_all = OS.is_debug_build() and file.get_value("settings", "open_all", false)
	_solved = file.get_value("progress", "solved", {})
	_resume = file.get_value("progress", "resume", {})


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
	for key in ["music", "sounds", "vibration", "shapes", "arrows", "open_all"]:
		file.set_value("settings", key, get(key))
	if calm != _phone_calm:
		file.set_value("settings", "calm", calm)
	file.set_value("progress", "solved", _solved)
	file.set_value("progress", "resume", _resume)
	# Write beside the old file first, so a crash never leaves half a save.
	if file.save(path + ".new") == OK:
		DirAccess.rename_absolute(path + ".new", path)
	else:
		push_warning("Could not save progress")


func is_solved(id: String) -> bool:
	return _solved.has(id)


func has_solved_any() -> bool:
	return not _solved.is_empty()


func best(id: String) -> int:
	return _solved.get(id, 0)


func mark_solved(id: String, moves: int) -> void:
	_solved[id] = mini(moves, _solved.get(id, moves))
	_resume = {}
	save()


func hold_place(id: String, positions: Array[Vector3i]) -> void:
	_resume = {"id": id, "pos": positions.duplicate()}
	save()


func held_place(id: String) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	if _resume.get("id", "") == id:
		out.assign(_resume.pos)
	return out


func held_level() -> String:
	return _resume.get("id", "")


func drop_place() -> void:
	if not _resume.is_empty():
		_resume = {}
		save()


func forget_everything() -> void:
	_solved.clear()
	_resume = {}
	save()


func buzz(ms: int) -> void:
	if vibration:
		Input.vibrate_handheld(ms, 0.4)
