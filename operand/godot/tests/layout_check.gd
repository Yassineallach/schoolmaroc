## Finds layout faults in a live UI tree (used by tests/ui_shots.gd after every screenshot):
## - off screen: a visible control reaches outside the viewport;
## - overflow: a visible control sticks out of its parent container;
## - clipped: a Label that cuts its text (clip_text, or more wrapped lines than fit).
## Controls inside a ScrollContainer are only checked against the scroll area itself; controls
## inside a clipping control (clip_contents, like the grid camera's frame) are cut to it, so they
## are only checked where they show; and
## nodes still fading or flying in (alpha below 0.95, or a running tween) are skipped by callers
## waiting long enough before the check.
extends RefCounted

const SLACK := 1.5   # pixels of rounding allowed


static func check(root: Node, vp: Rect2) -> Array:
	var out := []
	_walk(root, vp, out, false, false)
	return out


static func _walk(n: Node, vp: Rect2, out: Array, in_scroll: bool, clipped := false) -> void:
	if n is CanvasItem and not (n as CanvasItem).is_visible_in_tree():
		return
	if n is Control:
		var c := n as Control
		if c.modulate.a >= 0.95 and c.size.x > 0.5 and c.size.y > 0.5 and not c.has_meta("layout_ignore"):
			var r := c.get_global_rect()
			if not in_scroll and not clipped and not vp.grow(SLACK).encloses(r):
				out.append("off screen: %s %s (screen %s)" % [_path(c), _rect(r), _rect(vp)])
			var p := c.get_parent()
			if p is Container and not (p is ScrollContainer) and (p as Control).size.x > 0.5:
				var pr := (p as Control).get_global_rect()
				if not pr.grow(SLACK).encloses(r):
					out.append("overflow: %s %s outside parent %s" % [_path(c), _rect(r), _rect(pr)])
			if c is Label:
				var msg := _label_clipped(c as Label)
				if msg != "":
					out.append("clipped: %s \"%s\" %s" % [_path(c), (c as Label).text.replace("\n", " "), msg])
		if n is ScrollContainer:
			in_scroll = true
		if c.clip_contents and not (n is ScrollContainer):
			clipped = true
	for ch in n.get_children():
		_walk(ch, vp, out, in_scroll, clipped)


static func _label_clipped(l: Label) -> String:
	if l.text == "":
		return ""
	var font := l.get_theme_font("font")
	var fs := l.get_theme_font_size("font_size")
	if l.clip_text or l.text_overrun_behavior != TextServer.OVERRUN_NO_TRIMMING:
		var widest := 0.0
		for line in l.text.split("\n"):
			widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
		if widest > l.size.x + SLACK:
			return "(text %d px wide, box %d px)" % [widest, l.size.x]
	if l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.get_line_count() > l.get_visible_line_count():
		return "(%d lines, %d fit)" % [l.get_line_count(), l.get_visible_line_count()]
	return ""


static func _path(c: Control) -> String:
	var parts := []
	var n: Node = c
	for i in 4:
		if n == null:
			break
		var label := n.get_class()
		if n is Label or n is Button:
			label += "(%s)" % str(n.text).replace("\n", " ").left(24)
		parts.push_front(label)
		n = n.get_parent()
	return "/".join(parts)


static func _rect(r: Rect2) -> String:
	return "[%d,%d %dx%d]" % [r.position.x, r.position.y, r.size.x, r.size.y]
