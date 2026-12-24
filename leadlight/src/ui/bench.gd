class_name Bench
extends Control
## The workbench layout: tools on the left, the pane in the middle, words on the right.

signal left

const TOOLS_WIDE := 216.0  # grows by 80 as text doubles
const WORDS_WIDE := Vector2(404, 540)  # narrowest and widest right column
const GAP := 14

var tools: VBoxContainer
var words: VBoxContainer
var board: BoardView
var corner: HBoxContainer  # beside the back button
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
	var back := IconButton.make("back", back_text, false)
	back.pressed.connect(func() -> void: left.emit())
	corner.add_child(back)
	corner.add_child(Kit.spacer())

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
	return TOOLS_WIDE + 80 * (Save.settings.text_size - 1)


## The words get whatever width the pane cannot use at full height.
func fit() -> void:
	if not is_inside_tree():
		return
	var room := Kit.fit_margins(_margins, self)
	var share := 1.0
	if board.pane:
		share = (board.pane.width + board.margin * 2) / (board.pane.height + board.margin * 2)
	var extra: float = 160 * (Save.settings.text_size - 1)
	words.custom_minimum_size.x = clampf(room.x - _tools_wide() - GAP * 2 - room.y * share, WORDS_WIDE.x + extra, WORDS_WIDE.y + extra)
	_light()


func _light() -> void:
	if board.pane == null or board.size.x <= 0:
		return
	var r := board.board_rect()
	r.position += board.global_position - global_position
	_bench.light_from(r)
	if not _untidy:
		_untidy = true
		_tidy.call_deferred()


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
	# What lies on the bench stays clear of its ends.
	var on := board.board_rect()
	on.position += board.global_position - global_position
	on = on.grow(BenchTop.RIM * 0.55)
	taken.append(Rect2(Vector2(-size.x, 0), Vector2(size.x + on.position.x, size.y)))
	taken.append(Rect2(Vector2(on.end.x, 0), size))
	var u := board.cell_size()
	for c in board.pane.cells:
		taken.append(Rect2(board.global_position + board.board_rect().position + Vector2(c) * u, Vector2(u, u)).grow(u * 0.16))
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


## Two by two buttons on a raised plate. Returns the grid.
func tool_plate() -> GridContainer:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", Kit.box(Kit.STONE_UP, Vector2(4, 4)))
	tools.add_child(plate)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 4)
	plate.add_child(grid)
	return grid
