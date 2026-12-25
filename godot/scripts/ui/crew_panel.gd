class_name CrewPanel
extends PanelContainer
## Crew shows: how the own crew is doing right now, and what each member brings.

const W := 252.0

var head: Label
var head_box: PanelContainer
var where: Label
var bar: PanelContainer
var rows: Array = []
var last_place := 0

func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", UIKit.box(Color(1, 1, 1, 0.92), 22, 4, UIKit.INK, 4, 9))
	var v := UIKit.vbox(5)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	head_box = PanelContainer.new()
	head_box.mouse_filter = MOUSE_FILTER_IGNORE
	head = UIKit.label("", 19, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	head_box.add_child(head)
	v.add_child(head_box)
	bar = PanelContainer.new()
	bar.mouse_filter = MOUSE_FILTER_IGNORE
	where = UIKit.label("", 19, Color.WHITE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	bar.add_child(where)
	for i in 4:
		var h := UIKit.hbox(6)
		h.mouse_filter = MOUSE_FILTER_IGNORE
		var n := UIKit.label("", 17, UIKit.INK, UIKit.body_font)
		n.clip_text = true
		h.add_child(UIKit.expand(n))
		var s := UIKit.label("", 17, UIKit.PURPLE, UIKit.title_font, HORIZONTAL_ALIGNMENT_RIGHT)
		h.add_child(s)
		v.add_child(h)
		rows.append({"box": h, "name": n, "state": s})
	v.add_child(bar)
	add_child(v)

func refresh(rnd: Round) -> void:
	custom_minimum_size = Vector2(W * UIKit.pick(1.0, 1.24), 0)
	var crew: Crew = rnd.player.crew
	var table := rnd.count_crews() if rnd.phase in ["play", "countdown"] else rnd.crews
	head.text = crew.name
	head_box.add_theme_stylebox_override("panel", UIKit.box(crew.color, 14, 3, UIKit.INK, 0, 8))
	var live := rnd.phase != "countdown"
	for i in rows.size():
		var r: Dictionary = rows[i]
		r.box.visible = i < crew.members.size()
		if not r.box.visible:
			continue
		var c: Contestant = crew.members[i]
		r.name.text = "YOU" if c.is_player else c.display_name
		var word := ""
		var col := UIKit.PURPLE
		match rnd.mode:
			"race":
				word = Crew.nth(c.placement) if live else ""
				if rnd.qualified.has(c):
					col = Color("1f9e56")
			"points", "team":
				word = "+%d" % c.score
			_:
				word = "IN" if c.status == "active" else "OUT"
				col = Color("1f9e56") if c.status == "active" else UIKit.RED
		r.name.modulate.a = 0.45 if c.status == "eliminated" else 1.0
		r.state.text = word
		r.state.add_theme_color_override("font_color", col)
	var good := crew.place <= rnd.crews_on
	if rnd.mode == "team":
		where.text = "TEAM %s" % Round.TEAM_NAMES[rnd.player.team]
		good = rnd.course.counts[rnd.player.team] >= rnd.course.counts[1 - rnd.player.team]
	elif rnd.is_final and rnd.mode != "points":
		var left := rnd.crews.filter(func(q): return q.alive() > 0).size()
		where.text = "%d %s LEFT" % [left, crew.kind().to_upper()] if rnd.mode == "survival" else "ONE OF YOU IS ENOUGH"
		good = true
	else:
		where.text = "%s OF %d" % [Crew.nth(crew.place).to_upper(), table.size()] + ("  ·  TOP %d" % rnd.crews_on if not rnd.is_final else "")
	if not live:
		where.text = "TOP %d OF %d GO ON" % [rnd.crews_on, table.size()] if not rnd.is_final else "ONE %s WINS" % crew.kind().trim_suffix("s").to_upper()
		good = true
	bar.add_theme_stylebox_override("panel", UIKit.box(Color("1f9e56") if good else Color("e0365a"), 14, 3, UIKit.INK, 0, 6))
	if live and crew.place != last_place and rnd.mode != "team" and not rnd.is_final:
		if last_place > 0 and not G.calm():
			bar.pivot_offset = bar.size / 2
			bar.scale = Vector2.ONE * 1.1
			bar.create_tween().tween_property(bar, "scale", Vector2.ONE, 0.25)
		last_place = crew.place
