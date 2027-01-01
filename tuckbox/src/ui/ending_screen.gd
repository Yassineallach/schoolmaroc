class_name EndingScreen
extends WalkScreen
## The way out. The player starts in the smallest of a nest of boxes and walks out through
## one after another. Each room they come into has something to say, and the last one holds
## a toy from every world.

signal left

const OUT := 9  # the room with the toys, counted from the inside
const LAST := 17  # how many cells across that is

var _title: Label
var _words: Label
var _menu: IconButton
var _home: Button
var _party_pending := false  # as soon as the last step is done


func _ready() -> void:
	board = EndingBoard.new()
	add_child(board)
	board.shapes = Progress.shapes
	board.settled.connect(_on_settled)
	_title = Kit.label("", 40, true)
	_words = Kit.label("", 28)
	for line: Label in [_title, _words]:
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_plate = Kit.plate([_title, _words], 6)
	_plate.accessibility_live = AccessibilityServer.LIVE_POLITE
	add_child(_plate)
	add_pad()
	_menu = IconButton.make("menu", "Menu", func() -> void: menu_wanted.emit())
	_home = Kit.button("Back to the map", func() -> void: go_back(), true)
	_home.hide()
	for button in [_menu, _home]:
		add_child(button)
	resized.connect(_layout)
	board.show_puzzle(build())
	Sound.set_tune("ending")
	refresh()
	_tell()


func refresh() -> void:
	board.calm = Progress.calm
	board.pace = Progress.pace()
	_layout()


## Room r stands in room r + 1. Doors are up, right, down and left in turn, and beyond each
## one there is a little way to walk before the next.
static func build() -> Puzzle:
	var p := Puzzle.new()
	p.id = "ending"
	for r in range(OUT, -1, -1):  # the outermost first, as in every puzzle
		var n := LAST if r == OUT else 5 if r % 2 == 0 else 7
		var i := p.add_room("ending", n)
		var door := Vector2i.ONE * (n / 2) + Puzzle.DIRS[(r + 1) % 4] * (n / 2)
		for y in n:
			for x in n:
				var rim := x == 0 or y == 0 or x == n - 1 or y == n - 1
				p.rooms[i].walls[y * n + x] = 1 if rim and (r == OUT or Vector2i(x, y) != door) else 0
	p.add_box(Puzzle.Kind.PLAYER, "p", Vector3i(OUT, 2, 2))
	for r in OUT:
		var outer := OUT - r - 1
		var middle := p.rooms[outer].size / 2
		p.boxes[p.add_box(Puzzle.Kind.ROOM, "ending", Vector3i(outer, middle, middle), OUT - r)].fixed = true
	var toys := Catalog.WORLDS.size()
	for i in toys:
		var turn := TAU * i / toys
		var at := Vector2.ONE * (LAST / 2) + Vector2(sin(turn), -cos(turn)) * 6.2
		p.add_box(Puzzle.Kind.CRATE, "toy", Vector3i(0, roundi(at.x), roundi(at.y)))
	p.finish_setup()
	return p


## How many boxes the player has come out of.
func _out() -> int:
	return OUT - board.puzzle.player_room()


func _tell() -> void:
	var solved := 0
	var moves := 0
	for w in Catalog.WORLDS.size():
		for level: Dictionary in Catalog.levels(w):
			if Progress.is_solved(level.id):
				solved += 1
				moves += Progress.best(level.id)
	var said: Array = [
		["The last lesson", "It is solved, and the box is open. Walk out."],
		["One push", "It began with a block, a floor and one push."],
		["Then a lid came off", "A block you could go into. After that, nothing was only a block."],
		["And inside it", "Boxes in boxes, a box in itself, and one with no bottom at all."],
		["%d puzzles" % solved, "That is how many you have solved."],
		["%d moves" % moves, "That is what your best solutions add up to."],
		["The letters", "Bagel Fat One and Gabarito, both free to use under the Open Font License."],
		["The workbench", "Boxwards was made with the Godot Engine."],
		["One more door", "It is a big room. Mind the toys."],
		["All of them", "One toy from every world. Thank you for playing. On the map, Hard nuts, Odds and ends and the Gallery are open now."],
	]
	_title.text = said[_out()][0]
	_words.text = said[_out()][1]
	Juice.nudge(_plate, 1.03)
	if _out() == OUT and not _home.visible:
		_home.show()
		Juice.pop_in(_home, 0.5)
		Juice.breathe.call_deferred(_home)
		Sound.play("world")
		Sound.play("puff", -7.0)
		Progress.buzz(90, 0.6)
		_party_pending = true
		Progress.earn(PackedStringArray(["ending"]))
		_home.grab_focus.call_deferred(true)
	_layout()


func go_back() -> bool:
	left.emit()
	return true


func _layout() -> void:
	var side := lay_out_board()
	var safe := Kit.safe_rect(self).grow(-20.0)
	_plate.position = side.position
	Kit.set_wide(_plate, side.size.x)
	put(_menu, Rect2(safe.position, Vector2(SMALL, SMALL)))
	Kit.fit(_home, 36, side.size.x - 56.0)
	var low := _pad[0].position.y - 10.0 if Progress.arrows else side.end.y
	put(_home, Rect2(side.position.x, low - Kit.TOUCH, side.size.x, Kit.TOUCH))


func _press(d: int, _fresh := true) -> void:
	if paused:
		return
	if board.is_animating():
		_queued = d
		return
	var was_in := _out()
	var outcome := board.puzzle.step(d)
	if outcome == null:
		board.bump(d)
		Sound.play("bump", -8.0)
		return
	board.play(outcome, d)
	Sound.play("exit" if outcome.exited else "enter" if outcome.entered else "push" if outcome.pushed else "step", -4.0 if outcome.exited or outcome.entered or outcome.pushed else -10.0)
	if _out() != was_in:
		_tell()


func _on_settled() -> void:
	if _party_pending:
		_party_pending = false
		board.celebrate(true)
	if _queued >= 0:
		var d := _queued
		_queued = -1
		_press(d)
