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
var _wall: ColorRect
var _margins: MarginContainer


func build(back_text: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_wall = ColorRect.new()
	_wall.set_anchors_preset(Control.PRESET_FULL_RECT)
	_wall.material = ShaderMaterial.new()
	_wall.material.shader = preload("res://assets/shaders/wall.gdshader")
	add_child(_wall)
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
	board.resized.connect(_light_wall)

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
	_light_wall()


func _light_wall() -> void:
	var m: ShaderMaterial = _wall.material
	m.set_shader_parameter("extent", size)
	m.set_shader_parameter("light_at", board.get_global_rect().get_center() - global_position)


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


func glow(v: float, secs := 0.0) -> void:
	secs = Kit.motion(secs)
	var m: ShaderMaterial = _wall.material
	if secs == 0:
		m.set_shader_parameter("glow", v)
		return
	create_tween().tween_method(func(k: float) -> void: m.set_shader_parameter("glow", k), 0.0, v, secs)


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
