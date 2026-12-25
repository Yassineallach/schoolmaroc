class_name NameTags
extends Control
## Names over (or under) somebody in the 3D picture. Partners who are out of sight get an arrow at the edge.
## list() gives { "p": place in the world, "text", "color", "edge": bool }.

var list := Callable()
var cam: Camera3D
var keep_off := Callable()      # rectangles the arrows stay out of

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	if not list.is_valid() or cam == null:
		return
	var f := UIKit.title_font
	var room := Rect2(Vector2.ZERO, size).grow(-54.0)
	room.position.y += 70.0
	room.size.y -= 70.0
	var taken: Array[Rect2] = []
	for e in list.call():
		var p: Vector3 = e.p
		var behind := cam.is_position_behind(p)
		var at := cam.unproject_position(p)
		var ink: Color = UIKit.INK
		if behind or not Rect2(Vector2.ZERO, size).grow(-10.0).has_point(at):
			if not e.edge:
				continue
			# out of the picture: an arrow at the edge shows the way
			var mid := room.get_center()
			var d := (at - mid) * (-1.0 if behind else 1.0)
			if behind:
				d.y = absf(d.y) + 40.0
			var k := minf(room.size.x * 0.5 / maxf(1.0, absf(d.x)), room.size.y * 0.5 / maxf(1.0, absf(d.y)))
			at = mid + d * k
			for r: Rect2 in (keep_off.call() if keep_off.is_valid() else []):
				if r.has_point(at):
					# along the edge, up or down, until it is clear
					at.y = r.position.y - 34.0 if r.position.y > 0.0 else r.end.y
			d = d.normalized()
			var side := d.orthogonal()
			for w in [[ink, 5.0], [e.color, 0.0]]:
				var g: float = w[1]
				draw_circle(at, 15.0 + g, w[0])
				draw_colored_polygon(PackedVector2Array([at + d * (31.0 + g * 1.5), at + side * (13.0 + g) + d * 7.0, at - side * (13.0 + g) + d * 7.0]), w[0])
			_word(f, e.text, at + Vector2(0, 38.0 if at.y < room.end.y - 30.0 else -26.0), UIKit.fs(16), e.color)
			continue
		# further away: smaller, but always readable
		var far := cam.global_position.distance_to(p)
		var s := UIKit.fs(int(clampf(330.0 / maxf(far, 1.0), 15.0, e.get("most", 22))))
		if e.get("under", false):
			_word(f, e.text, at + Vector2(0, s), s, e.color)
			continue
		var tip := s * 0.42
		for w in [[ink, 4.0], [e.color, 0.0]]:
			var g: float = w[1]
			draw_colored_polygon(PackedVector2Array([at + Vector2(0, g * 1.5), at + Vector2(-tip - g * 1.3, -tip * 1.2 - g * 0.8), at + Vector2(tip + g * 1.3, -tip * 1.2 - g * 0.8)]), w[0])
		var word := at + Vector2(0, -tip * 1.2 - 7.0)
		# names of partners who stand close together go one above the other
		var w := f.get_string_size(e.text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x + 10.0
		var box := Rect2(word.x - w / 2.0, word.y - s, w, s + 4.0)
		for i in 3:
			for o in taken:
				if box.intersects(o):
					box.position.y = o.position.y - box.size.y
		taken.append(box)
		_word(f, e.text, Vector2(word.x, box.position.y + s), s, e.color)

func _word(f: Font, text: String, at: Vector2, s: int, col: Color) -> void:
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x
	var x := clampf(at.x - w / 2.0, 8.0, size.x - w - 8.0)
	draw_string_outline(f, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, 9, UIKit.INK)
	draw_string(f, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, s, col.lightened(0.25))
