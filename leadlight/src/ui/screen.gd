class_name Screen
extends Control
## A full page on the bench with a back button and a scrolling body.

signal left

var body: VBoxContainer
var top: HBoxContainer
var scroll: ScrollContainer
var widest := 1240.0
var _margins: MarginContainer


func build(title: String, back_text: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(BenchTop.new())
	_margins = MarginContainer.new()
	_margins.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_margins)
	var column := VBoxContainer.new()
	_margins.add_child(column)
	top = HBoxContainer.new()
	column.add_child(top)
	var back := IconButton.make("back", back_text, false)
	back.pressed.connect(func() -> void: left.emit())
	top.add_child(back)
	if title:
		var l := Kit.label(title, 52, Kit.IVORY, Kit.display())
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		top.add_child(l)
	scroll = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.follow_focus = true
	column.add_child(scroll)
	body = VBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 20)
	scroll.add_child(body)
	resized.connect(_fit)


func _ready() -> void:
	_fit()
	Motion.deal(self, body.get_children())


func _fit() -> void:
	Kit.fit_margins(_margins, self, widest)
