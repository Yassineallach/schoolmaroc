class_name EditorBoard
extends BoardView
## One room of a puzzle being made, square on, with every wall showing. Tapping, dragging or
## the arrow keys and Enter reach its cells.

signal touched(cell: Vector2i, first: bool)

var room := 0  # in puzzle.rooms
var _cursor := Vector2i(-1, -1)  # where the keys are, once they have been used
var _last := Vector2i(-1, -1)


func _ready() -> void:
	super()
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
	accessibility_name = "The room being made. Arrow keys move, Enter puts something down."
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


## There may be nobody in it yet, so nothing here asks where the player is.
func show_draft(p: Puzzle, which: int) -> void:
	puzzle = p
	room = which
	if _cursor.x >= 0:
		_cursor = _cursor.min(Vector2i.ONE * (_cells() - 1))  # the room may have shrunk
	if p.boxes.is_empty() or p.boxes[p.who[0]].kind != Puzzle.Kind.PLAYER and not p.boxes[p.who[0]].eyes:
		p.who = PackedInt32Array([-1, -1])
	scheme = Catalog.scheme_of(p.id)
	_jolts.clear()  # they go by number, and the numbers have changed
	for cache: Dictionary in [_crops, _mirrors, _dug, _solids]:
		cache.clear()
	queue_redraw()


func _cells() -> int:
	return puzzle.rooms[room].size


func _cell() -> float:
	return minf(size.x, size.y) / (_cells() + 0.5)


func _origin() -> Vector2:
	return (size - Vector2.ONE * _cells() * _cell()) * 0.5


## Every wall counts here, also those that touch no floor.
func _is_outermost(_r: int) -> bool:
	return false


func _draw() -> void:
	if puzzle == null:
		return
	_rooms_at.clear()
	_draw_room(room, _origin(), _cell(), 0, false)
	if _cursor.x >= 0 and has_focus(true):
		_draw_ring(Vector3(_cursor.x, _cursor.y, 1.0), _origin(), _cell())


## Something has been put down here, or taken away.
func set_down(cell: Vector2i, first: bool) -> void:
	if calm:
		return
	var b := puzzle.box_at(room, cell.x, cell.y)
	if b >= 0:
		jolt(b, 0.18)
	var paint := _box_color(b) if b >= 0 else _room_color(room)
	sparks.burst(room, Vector2(cell) + Vector2.ONE * 0.5, 6 if first else 3, 0.08, 2.4, [paint.lightened(0.2), paint.darkened(0.15)])


func cell_at(point: Vector2) -> Vector2i:
	var cell := Vector2i(((point - _origin()) / _cell()).floor())
	return cell if Rect2i(0, 0, _cells(), _cells()).has_point(cell) else Vector2i(-1, -1)


## Where a cell is on this control, for tests and for pointing.
func middle_of(cell: Vector2i) -> Vector2:
	return _origin() + (Vector2(cell) + Vector2.ONE * 0.5) * _cell()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_last = cell_at(event.position) if event.pressed else Vector2i(-1, -1)
		if _last.x >= 0:
			_cursor = _last
			touched.emit(_last, true)
		accept_event()
	elif event is InputEventMouseMotion and _last.x >= 0:
		var cell := cell_at(event.position)
		if cell.x >= 0 and cell != _last:
			_last = cell
			_cursor = cell
			touched.emit(cell, false)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		if _cursor.x < 0:
			_cursor = Vector2i.ZERO
		touched.emit(_cursor, true)
		accept_event()
	else:
		for way in ["up", "right", "down", "left"].size():
			if event.is_action_pressed("ui_" + ["up", "right", "down", "left"][way], true):
				var next := _cursor + Puzzle.DIRS[way] if _cursor.x >= 0 else Vector2i.ONE * (_cells() / 2)
				if Rect2i(0, 0, _cells(), _cells()).has_point(next):  # past the edge the focus moves on
					_cursor = next
					queue_redraw()
					accept_event()
