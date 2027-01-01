class_name Bench
extends Control
## The workbench layout: tools on the left, the pane in the middle, words on the right.

signal left

const TOOLS_WIDE := 232.0  # grows by 80 as text doubles
const TILES_WIDE := 104.0  # one tool beside the other column, on a long page
const SHELF := 64.0  # room for the tools at both edges of the board, on a long page
const LONG := 1500.0  # room from which the tools stand in a column of their own
const WORDS_WIDE := Vector2(404, 540)  # narrowest and widest right column
const GAP := 14
const EDGE := 10.0  # from the board to the edge of the page

var tools: VBoxContainer
var words: VBoxContainer
var board: BoardView
var corner: HBoxContainer  # beside the back button
var chest: BoxContainer  # the tools and what belongs to the one in hand
var _back: Tag
var _grid: GridContainer
var _bench: BenchTop
var _untidy := false
var _margins: MarginContainer


func build(back_text: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_bench = BenchTop.new(-1, true)
	add_child(_bench)
	_margins = MarginContainer.new()
	_margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margins)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	_margins.add_child(row)

	tools = VBoxContainer.new()
	tools.custom_minimum_size.x = _tools_wide()
	tools.add_theme_constant_override("separation", 10)
	corner = HBoxContainer.new()
	tools.add_child(corner)
	_back = Tag.make("back", "Back", back_text)
	_back.pressed.connect(func() -> void: left.emit())
	corner.add_child(_back)
	corner.add_child(Kit.spacer())
	chest = BoxContainer.new()
	chest.vertical = true
	chest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	chest.add_theme_constant_override("separation", 12)
	tools.add_child(chest)

	board = BoardView.new()
	board.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	board.resized.connect(_light)

	words = VBoxContainer.new()
	words.add_theme_constant_override("separation", 10)
	var columns: Array[Control] = [tools, board, words]
	if Save.settings.left_handed:
		columns.reverse()
	for c in columns:
		row.add_child(c)


func _ready() -> void:
	resized.connect(fit)
	fit()


func look_out(picture: Backdrop, sky: Dictionary) -> void:
	_bench.look_out(picture.get_texture() if picture else null, sky)


func _tools_wide() -> float:
	var more: float = 80 * (Save.settings.text_size - 1)
	return (TILES_WIDE + 12 + Kit.RING.x if beside() else TOOLS_WIDE) + more


## Whether the page is long enough for the tools to stand beside their colours.
func beside() -> bool:
	return not Kit.big() and size.x >= LONG


## The words get whatever width the pane cannot use at full height.
func fit() -> void:
	if not is_inside_tree():
		return
	var room := Kit.fit_margins(_margins, self)
	tools.custom_minimum_size.x = _tools_wide()
	_back.fit_in(_tools_wide() - corner.get_theme_constant("separation") * 2 - 96)
	chest.vertical = not beside()
	if _grid:
		_grid.columns = 1 if beside() else 2
		_grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER if beside() else Control.SIZE_FILL
	var share := 1.0
	if board.pane:
		share = (board.pane.width + board.margin * 2) / (board.pane.height + board.margin * 2)
	var extra: float = 160 * (Save.settings.text_size - 1)
	words.custom_minimum_size.x = clampf(room.x - _tools_wide() - GAP * 2 - room.y * share - (SHELF if beside() else 0.0), WORDS_WIDE.x + extra, WORDS_WIDE.y + extra)
	_light()


func _light() -> void:
	if board.pane == null or board.size.x <= 0:
		return
	var r := board.board_rect()
	r.position += board.global_position - global_position
	_bench.light_from(r, slab())
	if not _untidy:
		_untidy = true
		_tidy.call_deferred()


## The board under the pane: as high as the page, and at least nearly square. It stays as it is
## while the pane is zoomed.
func slab() -> Rect2:
	var high := size.y - 2 * EDGE
	var middle := board.global_position - global_position + board.size / 2
	var wide := board.whole_size().x + 2 * maxf(44, board.margin * board.whole_size().y / board.pane.height)
	wide = minf(maxf(wide, high * 0.9), board.size.x + GAP)
	return Rect2(middle.x - wide / 2, EDGE - 3, wide, high)


## Lays the props where nothing is read or touched.
func _tidy() -> void:
	if not is_inside_tree():  # the page was left in the same frame
		return
	await get_tree().process_frame  # the columns are laid out by then
	if not is_inside_tree():
		return
	_untidy = false
	var taken: Array[Rect2] = [_reserved()]
	var covers: Array[Rect2] = []
	# Things lie on the board or half over its edge, never out on the island.
	var on := slab().grow(56)
	taken.append(Rect2(Vector2(-size.x, 0), Vector2(size.x + on.position.x, size.y)))
	taken.append(Rect2(Vector2(on.end.x, 0), size))
	var glass := Rect2(-board.whole_size() / 2, board.whole_size())
	glass.position += board.global_position - global_position + board.size / 2
	glass = glass.grow(10)
	taken.append(glass)
	var left_end := board.global_position.x - GAP
	var strips: Array[Vector2] = [Vector2(maxf(left_end, slab().position.x - 34), glass.position.x),
			Vector2(glass.end.x, minf(board.get_global_rect().end.x + GAP, slab().end.x + 34))]
	_bench.lay_tools(strips, 0 if Save.settings.left_handed else 1)
	for k in 2:
		taken.append(Rect2(strips[k].x, size.y * (0.4 if k == 1 else 0.16), strips[k].y - strips[k].x, size.y * 0.4))
	for column: Control in [tools, words]:
		_gather(column, taken, covers)
	_bench.arrange(taken, covers)


func _gather(node: Control, taken: Array[Rect2], covers: Array[Rect2]) -> void:
	for c in node.get_children():
		if not c is Control or not c.visible:
			continue
		if c is PanelContainer:
			covers.append(c.get_global_rect())
		elif c is BaseButton or c is LineEdit or (c is Label and c.text):
			taken.append(c.get_global_rect())
		else:
			_gather(c, taken, covers)


## Room for words that come and go.
func _reserved() -> Rect2:
	return Rect2()


## Text in the tools column that scrolls when it is too long for it.
static func scrolled(l: Label) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.set_anchors_preset(Control.PRESET_FULL_RECT)
	s.offset_left = 8
	s.offset_top = 8
	s.add_child(l)
	return s


## Light that falls through a finished pane onto the wood.
func glow(v: float, slowly := false) -> void:
	_bench.cast(board.colours_image() if v > 0 else null)
	if slowly:
		Motion.play(self, "bench_light", func(k: float) -> void: _bench.set_uniform("glow", v * k))
	else:
		_bench.set_uniform("glow", v)


## The tools: two by two, or in one column on a long page.
func tool_plate() -> GridContainer:
	_grid = GridContainer.new()
	_grid.columns = 2
	_grid.add_theme_constant_override("h_separation", 4)
	_grid.add_theme_constant_override("v_separation", 2)
	chest.add_child(_grid)
	if Save.settings.left_handed:  # the tools stay at the outer side
		_grid.ready.connect(func() -> void: chest.move_child(_grid, -1 if beside() else 0), CONNECT_DEFERRED)
	return _grid
