extends SceneTree
## Plays every solution and compares pictures: a move has to begin exactly where the last
## picture ended and end exactly on the next, and so does taking it back.
##   xvfb-run godot --path . --script tests/smooth.gd -- 0 6      (part 0 of 6)
## Ways through a paradox cut on purpose, behind a flash. So does an undo out of a room that
## was inside itself, which no longer lies anywhere.

const SIDE := 158
const ACROSS := 10
const TOO_MUCH := 6.0  # mean difference in a picture, of 255

var _bad := 0
var _ran := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	root.size = Vector2i(1600, 960)
	var catalog: GDScript = load("res://src/core/catalog.gd")
	var args := OS.get_cmdline_user_args()
	var levels: Array[Dictionary] = []
	var i := 0
	for w: int in catalog.WORLDS.size():
		for level: Dictionary in catalog.levels(w):
			if i % int(args[1]) == int(args[0]):
				levels.push_back(level)
			i += 1
	for at in range(0, levels.size(), 60):
		await _play(levels.slice(at, at + 60))
	print("%d pictures compared, %d jumps" % [_ran, _bad])
	quit(1 if _bad or _ran == 0 else 0)


func _play(levels: Array[Dictionary]) -> void:
	var boards := []
	for i in levels.size():
		var board: Control = load("res://src/game/dress.gd").board(levels[i].style)
		board.position = Vector2(i % ACROSS, i / ACROSS) * 160.0
		board.size = Vector2.ONE * SIDE
		root.add_child(board)
		board.set_process(false)
		board.show_puzzle(load("res://src/core/level_file.gd").build(levels[i]))
		boards.push_back(board)
	await process_frame
	var rest: Image = await _picture()
	for move in 100:
		var busy := range(levels.size()).filter(func(i: int) -> bool: return move < levels[i].solution.length())
		if busy.is_empty():
			break
		var cuts := {}
		for i: int in busy:
			var d := "urdl".find(levels[i].solution[move])
			var outcome: RefCounted = boards[i].puzzle.step(d)
			cuts[i] = outcome.infinite_enter or outcome.infinite_exit
			boards[i].play(outcome, d)
		_hold(boards, busy, 0.00001)
		_compare("begins", rest, await _picture(), levels, move, boards, busy, cuts)
		_hold(boards, busy, 0.99999)
		var last: Image = await _picture()
		for i: int in busy:
			boards[i].show_puzzle(boards[i].puzzle)
		rest = await _picture()
		_compare("ends", last, rest, levels, move, boards, busy, {})
		if move % 3 == 0:
			for i: int in busy:
				var before: Array[Vector3i] = boards[i].puzzle.snapshot()
				boards[i].puzzle.undo()
				boards[i].play_from(before)
				cuts[i] = cuts[i] or _in_itself(boards[i].puzzle, before)
			_hold(boards, busy, 0.00001)
			_compare("taken back, begins", rest, await _picture(), levels, move, boards, busy, cuts)
			for i: int in busy:
				boards[i].puzzle.redo()
				boards[i].show_puzzle(boards[i].puzzle)
	for board in boards:
		board.free()


## Whether the player was in a room that goes round in circles, and now is in none of those.
func _in_itself(puzzle: RefCounted, before: Array[Vector3i]) -> bool:
	var room := before[before.back().y].x
	var been := {}
	while not been.has(room):
		been[room] = true
		var box: int = puzzle.box_of(room)
		if box < 0 or before[box].x < 0:
			return false
		room = before[box].x
	return not been.has(puzzle.player_room())


## Stop a move at one moment, without the things that fly about.
func _hold(boards: Array, busy: Array, t: float) -> void:
	for i: int in busy:
		boards[i]._t = t
		boards[i]._chips.clear()
		boards[i]._flash = 0.0
		boards[i].queue_redraw()


func _picture() -> Image:
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _compare(what: String, a: Image, b: Image, levels: Array[Dictionary], move: int, boards: Array, busy: Array, cuts: Dictionary) -> void:
	for i: int in busy:
		if cuts.get(i, false):
			continue
		var part := Rect2i(Vector2i(boards[i].position), Vector2i.ONE * SIDE)
		if boards[i]._left_by >= 0 and boards[i]._rewinding:
			part = part.grow(-SIDE / 8)  # back out by a twin: round the room lies something else there
		var off: float = a.get_region(part).compute_image_metrics(b.get_region(part), false).mean
		_ran += 1
		if off > TOO_MUCH:
			_bad += 1
			print("  JUMP: %s, move %d %s with a jump of %.1f" % [levels[i].id, move + 1, what, off])
