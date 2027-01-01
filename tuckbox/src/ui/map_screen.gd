class_name MapScreen
extends WalkScreen
## Choosing what to play by walking there. Boxes can also be tapped, and Play goes
## straight to the next puzzle.

signal level_chosen(world: int, index: int, from: Rect2)
signal worlds_wanted

## Where to start: a level to stand in front of, a world (level -1), or the open floor.
var start := Vector2i(-1, -1)

var _map: MapView
var _title: Label
var _line: Label
var _play: Button
var _menu: IconButton
var _back: IconButton
var _list: IconButton
var _doors := {}  # box -> the button lying over it
var _facing := 2
var _wide := 0.0  # of the right-hand column


func _ready() -> void:
	_map = MapView.new()
	board = _map
	add_child(board)
	board.settled.connect(_on_settled)
	_map.drawn.connect(_place_doors)
	_title = Kit.label("", 44, true)
	_line = Kit.label("", 26)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plate = Kit.plate([_title, _line])
	_map.calm = Progress.calm
	_map.show_map()
	for box: int in _map.spots:
		_doors[box] = _make_door(box)
	add_child(_plate)
	add_pad()
	_play = Kit.button("", func() -> void: _choose(_map.next.x, _map.next.y, Rect2()), true)
	_menu = IconButton.make("menu", "Settings", func() -> void: menu_wanted.emit())
	_back = IconButton.make("back", "Back to the worlds", leave_world)
	_list = IconButton.make("worlds", "All worlds", func() -> void: worlds_wanted.emit())
	for button in [_play, _menu, _list, _back]:
		add_child(button)
	resized.connect(_layout)
	Juice.breathe(_play)
	_go_to_start()
	refresh()
	_play.grab_focus.call_deferred(true)


func _go_to_start() -> void:
	if start.x < 0:
		var cell := MapView.cell_of_world(maxi(_map.next.x, 0))
		_facing = 1
		_map.place_player(0, cell + Vector2i.LEFT, Vector2.RIGHT, false)
	elif start.y < 0:
		_map.place_player(start.x + 1, MapView.middle_of(start.x), Vector2.ZERO, false)
	else:
		var cell := MapView.cell_before(start.x, start.y)
		var way := MapView.cell_of_level(start.x, start.y) - cell
		_facing = Puzzle.DIRS.find(way)
		_map.place_player(start.x + 1, cell, Vector2(way), false)


## Read progress and settings again.
func refresh() -> void:
	tune_board()
	board.pace = 1.0
	_map.read_progress()
	if world_here() >= 0 and not _map.is_open(_map.box_for(world_here())):
		start = Vector2i(-1, -1)
		_go_to_start()
	_map.forget_previews()
	for box: int in _doors:
		var door: Button = _doors[box]
		door.accessibility_name = _spoken(_map.spots[box])
		door.disabled = not _map.is_open(box)
	_play.visible = _map.next.x >= 0
	if _play.visible:
		_play.text = "Play %s %s" % [Catalog.WORLDS[_map.next.x].name, Catalog.level_name(_map.next.x, _map.next.y)]
	_layout()
	_arrive()


## The world the player is standing in, or -1 out on the floor.
func world_here() -> int:
	return _map.world_here()


# ---- words ----------------------------------------------------------------------

func _spoken(spot: Vector2i) -> String:
	if spot.y < 0:
		var world_name: String = Catalog.WORLDS[spot.x].name
		return "%s, %s" % [world_name, _count(spot.x)] if Catalog.is_world_open(spot.x) else "%s, locked" % world_name
	var solved := Progress.is_solved(Catalog.levels(spot.x)[spot.y].id)
	var title := Catalog.level_name(spot.x, spot.y)
	return "%s, %s%s" % [title.capitalize() if Catalog.is_side(spot.x, spot.y) else "Level " + title, "tough, " if Catalog.is_tough(spot.x, spot.y) else "",
			"solved" if solved else "open" if Catalog.is_level_open(spot.x, spot.y) else "locked"]


func _count(w: int) -> String:
	var main := Catalog.main_count(w)
	var extras := "%d of %d extras" % [Catalog.solved_count(w, true), Catalog.levels(w).size() - main]
	return "%d of %d solved, %s" % [Catalog.solved_count(w, false), main, extras] if main > 0 else extras


## Say what the player is standing in front of.
func _describe() -> void:
	var here := world_here()
	var title := "Boxwards"
	var line := "Walk into a box." if by_pad else "Walk into a box, or tap it." if Progress.arrows else "Swipe to walk into a box, or tap it."
	var spot := _ahead()
	if spot.x >= 0:
		var level := Catalog.level_name(spot.x, spot.y) if spot.y >= 0 else ""
		title = ("%s %s" % [Catalog.WORLDS[spot.x].name, level]).strip_edges()
		if not _map.is_open(_map.box_for(spot.x, spot.y)):
			line = "Locked. Solve more of the boxes before it."
		elif spot.y < 0:
			line = _count(spot.x)
		else:
			var id: String = Catalog.levels(spot.x)[spot.y].id
			line = Kit.solved_in(Progress.best(id)) if Progress.is_solved(id) else "A tough one, not solved yet" if Catalog.is_tough(spot.x, spot.y) else "Not solved yet"
	elif here >= 0:
		title = Catalog.WORLDS[here].name
		line = _count(here)
	_title.text = title
	_line.text = line
	_fit_plate()


## The box the player faces, or failing that any box beside them.
func _ahead() -> Vector2i:
	var at := _map.puzzle.pos[0]
	for d: int in [_facing, 0, 1, 2, 3]:
		var b := _map.puzzle.box_at(at.x, at.y + Puzzle.DIRS[d].x, at.z + Puzzle.DIRS[d].y)
		if b > 0:
			return _map.spots[b]
	return Vector2i(-1, -1)


# ---- layout ---------------------------------------------------------------------

func _layout() -> void:
	var side := lay_out_board()
	var safe := Kit.safe_rect(self).grow(-20.0)
	_plate.position = side.position
	_wide = side.size.x
	_fit_plate()
	put(_menu, Rect2(safe.position, Vector2(SMALL, SMALL)))
	put(_list, Rect2(safe.position + Vector2(0, SMALL + GAP), Vector2(SMALL, SMALL)))
	put(_back, Rect2(safe.position.x, safe.end.y - SMALL, SMALL, SMALL))
	Kit.fit(_play, 36, _wide - 56.0)  # first, or the longer text would hold the button wide
	var low := _pad[0].position.y - 10.0 if Progress.arrows else side.end.y
	put(_play, Rect2(side.position.x, low - Kit.TOUCH, side.size.x, Kit.TOUCH))


func _fit_plate() -> void:
	Kit.fit(_title, 44, _wide - 28.0)
	Kit.set_wide(_plate, _wide)


## An unseen button over every box, for tapping and for screen readers.
func _make_door(box: int) -> Button:
	var door := Button.new()
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		door.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	door.focus_mode = Control.FOCUS_ACCESSIBILITY
	door.mouse_filter = Control.MOUSE_FILTER_PASS
	door.pressed.connect(func() -> void:
		if not _swiped:
			_enter(box))
	door.gui_input.connect(func(event: InputEvent) -> void:
		if door.disabled and event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed and not _swiped:
			_refuse(box))
	add_child(door)
	return door


## It is locked, and it says so.
func _refuse(box: int) -> void:
	if paused or board.is_animating():
		return
	_map.rattle(box)
	Sound.play("locked", -6.0)
	Progress.buzz(8, 0.25)


## Keep the buttons over what the board has just drawn: the worlds when out on the
## floor, the levels when inside a world.
func _place_doors() -> void:
	var here := world_here()
	for box: int in _doors:
		var spot: Vector2i = _map.spots[box]
		var door: Button = _doors[box]
		door.visible = _map.box_rects.has(box) and (spot.y < 0 and here < 0 or spot.y >= 0 and spot.x == here)
		if door.visible:
			var rect: Rect2 = _map.box_rects[box]
			put(door, rect.grow(maxf(0.0, Kit.TOUCH - rect.size.x) * 0.5))


func _pad_button(button: JoyButton, echo: bool) -> bool:
	if echo:
		return false
	match button:
		JOY_BUTTON_A:
			var spot := _ahead()
			if spot.x < 0:
				if _map.next.x >= 0:
					_choose(_map.next.x, _map.next.y, Rect2())
			elif _map.is_open(_map.box_for(spot.x, spot.y)):
				_enter(_map.box_for(spot.x, spot.y))
			else:
				_refuse(_map.box_for(spot.x, spot.y))
		JOY_BUTTON_B: leave_world()
	return false


func _controls_changed() -> void:
	_describe()


# ---- moving ---------------------------------------------------------------------

func _press(d: int, fresh := true) -> void:
	if paused:
		return
	if board.is_animating():
		_queued = d if fresh else -1
		return
	_facing = d
	var at := _map.puzzle.pos[0]
	var b := _map.puzzle.box_at(at.x, at.y + Puzzle.DIRS[d].x, at.z + Puzzle.DIRS[d].y)
	if b > 0 and _map.is_open(b) and _map.spots[b].y >= 0:
		if fresh:  # holding an arrow never starts a puzzle by accident
			_enter(b)
		return
	var was_in := at.x
	var outcome: Puzzle.Outcome = null if b > 0 and not _map.is_open(b) else _map.puzzle.step(d)
	if outcome == null:
		if fresh:
			board.bump(d)
			if b > 0:
				_refuse(b)
			else:
				Sound.play("bump", -8.0)
		_describe()
		return
	board.play(outcome, d)
	Sound.play("enter" if outcome.entered else "exit" if outcome.exited else "step", -3.0 if outcome.entered or outcome.exited else -10.0)
	if _map.puzzle.player_room() != was_in:
		_held_dir = -1  # stop at the door instead of running through
		_arrive()


func _on_settled() -> void:
	_describe()
	if _queued >= 0:
		var d := _queued
		_queued = -1
		_press(d)


func _enter(box: int) -> void:
	if paused or board.is_animating():
		return
	var spot: Vector2i = _map.spots[box]
	if spot.y >= 0:
		_choose(spot.x, spot.y, _map.box_rects.get(box, Rect2()))
		return
	Sound.play("enter", -3.0)
	_map.place_player(spot.x + 1, MapView.middle_of(spot.x), Vector2.ZERO, true)
	_arrive()


## From the list of all worlds straight into one of them.
func go_to(w: int) -> void:
	if world_here() != w and not board.is_animating():
		_enter(_map.box_for(w))


func _choose(w: int, i: int, from: Rect2) -> void:
	release_all()
	Sound.play("enter", -3.0)
	level_chosen.emit(w, i, from)


func go_back() -> bool:
	if world_here() < 0:
		return false
	leave_world()
	return true


func leave_world() -> void:
	if world_here() < 0 or board.is_animating():
		return
	Sound.play("exit", -3.0)
	_facing = 1
	_map.place_player(0, MapView.cell_of_world(world_here()) + Vector2i.LEFT, Vector2.RIGHT, true)
	_arrive()


## The player has come into a world, or out of one.
func _arrive() -> void:
	_back.visible = world_here() >= 0
	Sound.set_tune(Catalog.tune(world_here()) if world_here() >= 0 else "map")
	_describe()
	_place_doors()
