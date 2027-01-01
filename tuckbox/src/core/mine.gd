class_name Mine
extends RefCounted
## The puzzles the player has made, and those pasted in from somebody else.

static var path := "user://mine.cfg"
static var _file: ConfigFile


static func _load() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		_file.load(path)
	return _file


## Newest first.
static func ids() -> PackedStringArray:
	var out := Array(_load().get_sections()).filter(func(id: String) -> bool: return Draft.trouble_in(text(id)) == "" or is_own(id))
	out.reverse()
	return PackedStringArray(out)


static func text(id: String) -> String:
	return _load().get_value(id, "text", "")


static func is_own(id: String) -> bool:
	return _load().get_value(id, "own", true)


## Whether the puzzle has been solved here, and so may be passed on.
static func is_solved(id: String) -> bool:
	return _load().get_value(id, "solved", false)


static func solution(id: String) -> String:
	return _load().get_value(id, "solution", "")


## As LevelFile reads the ones that come with the game.
static func level(id: String) -> Dictionary:
	var out := LevelFile.parse(text(id))[0]
	out.solution = solution(id)
	return out


## Keep a puzzle. With new contents it has to be solved again.
static func keep(id: String, contents: String, own := true, known := "") -> String:
	var file := _load()
	if id == "":
		id = "mine-%d" % int(Time.get_unix_time_from_system() * 1000.0)
		while file.has_section(id):
			id += "b"
	contents = "level %s\n%s" % [id, contents.substr(contents.find("\n") + 1)]
	if _without_title(text(id)) != _without_title(contents):
		file.set_value(id, "solution", known)
		file.set_value(id, "solved", false)
	file.set_value(id, "text", contents)
	file.set_value(id, "own", own)
	_save()
	return id


## Beside the old file first, so a crash never leaves half a save.
static func _save() -> void:
	if _file.save(path + ".new") == OK:
		DirAccess.rename_absolute(path + ".new", path)
	else:
		push_warning("Could not save the puzzles")


static func _without_title(contents: String) -> String:
	return "\n".join(Array(contents.split("\n")).filter(func(line: String) -> bool: return not line.begins_with("title ")))


static func remove(id: String) -> void:
	if _load().has_section(id):
		_file.erase_section(id)
		_save()


## The player has solved one of these with these moves. The shortest way so far is kept, for hints.
static func solved(played: Dictionary, route: String) -> void:
	var id: String = played.id
	if not _load().has_section(id):
		return
	_file.set_value(id, "solved", true)
	if route != "" and route.length() <= Draft.LONGEST_SOLUTION and (solution(id) == "" or route.length() < solution(id).length()):
		_file.set_value(id, "solution", route)
		played.solution = route
	_save()
	if is_own(id):
		Progress.earn(PackedStringArray(["maker"]))


## What to send somebody: a line for people and a line for the game.
static func to_send(id: String) -> String:
	return "A Boxwards puzzle: %s\n%s" % [level(id).title, Draft.pack(text(id) + "solution %s\n" % solution(id))]


## Take in a pasted puzzle. Returns [id, ""] or ["", what is wrong with it].
static func take_in(pasted: String) -> Array:
	var contents := Draft.unpack(pasted)
	if contents == "":
		return ["", "There is no Boxwards puzzle in what you copied last." if not pasted.contains(Draft.STAMP) else "That puzzle is damaged. Copy the whole of it and try again."]
	var wrong := Draft.trouble_in(contents)
	if wrong != "":
		return ["", wrong]
	var known := LevelFile.parse(contents)[0].solution as String
	var trial := LevelFile.build(LevelFile.parse(contents)[0])
	for c in known:
		trial.step(Puzzle.DIR_NAMES.find(c))
	if known == "" or not trial.is_solved():
		return ["", "Nobody has solved that puzzle yet, so it cannot be taken in."]
	# Its name on the first line belongs to the one who sent it. Here it gets a new one.
	var lines := contents.split("\n", false)
	lines[0] = "level new"
	var kept := Array(lines).filter(func(line: String) -> bool: return not line.begins_with("solution"))
	var new := "\n".join(kept) + "\n"
	for id in ids():
		if text(id).get_slice("\n", 1) == new.get_slice("\n", 1) and _body(text(id)) == _body(new):
			return ["", "You have that one already."]
	return [keep("", new, false, known), ""]


## All but the first line, which holds the id, and the title.
static func _body(contents: String) -> String:
	return _without_title(contents.substr(contents.find("\n") + 1))
