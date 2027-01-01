class_name MapBadges
extends Control
## How hard each unrestored pane is, floating above its altar. The closest altar also shows
## which pane it holds.

var world: World
var _seen := Transform3D()
var _near := ""
var _shown := INF  # seconds since the sign came up
var _struck := ""  # the badge that was tapped or has just been found
var _struck_for := INF
var _chips := Splinters.new()  # of glass, from a hidden pane that has come to light
var _find := ""  # where they come from


func _init(w: World) -> void:
	world = w
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	for news: Signal in [world.aimed, world.pane_found]:
		news.connect(func(id: String) -> void:
			_struck = id
			_struck_for = 0.0)
	_chips.show_behind_parent = true
	add_child(_chips)
	world.pane_found.connect(func(id: String) -> void:
		_find = id
		_chips.clear()
		for wave in 2:
			for c in Kit.GLASSES:
				_chips.glints(Vector2.ZERO, 4, Kit.glass(c), 90.0 + 70.0 * wave))


func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	var now := world.view()
	var near := world.nearest_altar()
	if world.show_.busy():
		near = ""  # its sign would cover the window
	if near != _near:
		_shown = 0.0
	if _chips.count() > 0:
		# The camera moves on, and they stay with the altar.
		var at: Variant = world.on_screen(world.altar_glass(_find).origin)
		_chips.visible = at != null
		if at != null:
			_chips.position = at
	var grows := _shown < Motion.secs("sign") or _struck_for < Motion.secs("bump")
	_shown += dt
	_struck_for += dt
	if grows or not now.is_equal_approx(_seen) or near != _near:
		_seen = now
		_near = near
		queue_redraw()


func _draw() -> void:
	var spots: Array[Dictionary] = world.altars_in_view()
	spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.far > b.far)
	for s in spots:
		if Save.is_solved(s.id) or s.id == _near or not get_rect().grow(80).has_point(s.at):
			continue
		var by := 1.0 + 0.55 * Motion.swing(Motion.at("bump", _struck_for)) if s.id == _struck else 1.0
		Badge.paint(self, s.at, clampf(Kit.fs(24) * 21.0 / s.far, 13, 60) * by, Levels.panes[s.id].difficulty)
	for s in spots:
		if s.id == _near:
			_sign(s)


func _sign(s: Dictionary) -> void:
	var pane: Pane = Levels.panes[s.id]
	var big := Kit.fs(30)
	var small := Kit.fs(25)
	var note := Words.fill("Restored, number {number}" if Save.is_solved(s.id) else "Number {number}", {"number": pane.number()})
	var big_text := Levels.full_title(s.id)
	var wide := maxf(Kit.bold.get_string_size(big_text, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x, Kit.body.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x)
	var r := big * 0.85
	var box := Vector2(wide + r * 2 + 48, big + small + 34)
	var at: Vector2 = (s.at - Vector2(box.x / 2, box.y)).clamp(Vector2(8, 8), size - box - Vector2(8, 8))
	# It grows out of the altar.
	var by := maxf(0.02, Motion.at("sign", _shown))
	var foot := at + Vector2(box.x / 2, box.y)
	draw_set_transform(foot * (1.0 - by), 0, Vector2.ONE * by)
	draw_style_box(Kit.box(Kit.IVORY, Vector2.ZERO, Kit.LEAD, 4), Rect2(at, box))
	Badge.paint(self, at + Vector2(16 + r, box.y / 2), r, pane.difficulty)
	var x := at.x + r * 2 + 30
	draw_string(Kit.bold, Vector2(x, at.y + 10 + big * 0.86), big_text, HORIZONTAL_ALIGNMENT_LEFT, -1, big, Kit.INK)
	draw_string(Kit.body, Vector2(x, at.y + 16 + big + small * 0.86), note, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Kit.INK_SOFT)
	draw_set_transform(Vector2.ZERO)
