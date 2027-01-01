class_name LeagueUI
extends RefCounted
## The screens of the league and the weekly cup: league, cabinet, table, podium, and the card on the rewards screen.

const MEDAL_COLORS := [Color("ffc83d"), Color("c3cde2"), Color("e39a5c")]

var ui: GameUI
var main

func _init(u: GameUI) -> void:
	ui = u
	main = u.main

# ------------------------------------------------------------------ small parts
static var _stars := {}

## A star with round points.
static func star_tex(fill: Color, rim := UIKit.INK) -> Texture2D:
	var key := fill.to_html() + rim.to_html()
	if _stars.has(key):
		return _stars[key]
	var n := 96
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(Vector2.from_angle(-PI / 2 + i * PI / 5) * (31.0 if i % 2 == 0 else 17.0))
	for y in n:
		for x in n:
			var p := Vector2(x + 0.5 - n / 2.0, y + 2.5 - n / 2.0)
			var d := INF
			for i in 10:
				d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, pts[i], pts[(i + 1) % 10])))
			if Geometry2D.is_point_in_polygon(p, pts):
				d = -d
			d -= 5.5                                         # the round points
			var c := Color(fill.lightened(0.22) if p.y < -2.0 - p.x * 0.15 else fill, 1.0).lerp(rim, smoothstep(-0.5, 0.5, d))
			c.a = 1.0 - smoothstep(5.0, 6.0, d)
			img.set_pixel(x, y, c)
	_stars[key] = ImageTexture.create_from_image(img)
	return _stars[key]

static func pic(t: Texture2D, w: float, h := 0.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = t
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(w, h if h > 0.0 else w)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

static func badge(stars: int) -> Texture2D:
	return UIKit.portrait("badge_%d" % League.tier(stars))

## Four stars, the first `have` of them golden. In Pearl there is no next step: one star and the number of them.
class StarRow extends HBoxContainer:
	var px := 40.0
	var stars := 0
	func _init(s: float) -> void:
		px = s
		alignment = BoxContainer.ALIGNMENT_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_theme_constant_override("separation", int(s * 0.06))
	func put(total: int) -> void:
		stars = total
		for c in get_children():
			remove_child(c)
			c.queue_free()
		var on := League.on_step(total)
		if total >= League.PEARL:
			add_child(LeagueUI.pic(LeagueUI.star_tex(UIKit.YELLOW), px))
			add_child(UIKit.label("x %d" % on, 26, UIKit.INK, UIKit.title_font))
			return
		for i in League.STARS:
			add_child(LeagueUI.pic(LeagueUI.star_tex(UIKit.YELLOW if i < on else Color("ded6f2"), UIKit.INK if i < on else Color("a99fc9")), px))
	func pop() -> void:
		var on := League.on_step(stars)
		var c: Control = get_child(0) if stars >= League.PEARL else (get_child(on - 1) if on > 0 else null)
		if c and not G.calm():
			c.pivot_offset = Vector2(px, px) / 2.0
			c.scale = Vector2.ONE * 1.9
			c.create_tween().tween_property(c, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

static func _to_go(stars: int) -> String:
	if stars >= League.PEARL:
		return "The top of the league. Every star counts here."
	var n := League.STARS - League.on_step(stars)
	return "%d more star%s to %s" % [n, "s" if n > 1 else "", League.step_name(League.step(stars) + 1).capitalize()]

static func _days(n: int) -> String:
	return "tomorrow" if n == 1 else "in %d days" % n

# ------------------------------------------------------------------ the button on the menu
func menu_button() -> Button:
	var b := UIKit.button("LEAGUE", func() -> void: ui.show_screen("league"), Color("b9a4ff"), 28, Vector2(340, 72))
	var mark := pic(null, 92)
	mark.position = Vector2(4, -12)
	b.add_child(mark)
	var note := UIKit.pill("", UIKit.GREEN, UIKit.INK, 18)
	note.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	note.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	note.offset_right = 14
	note.offset_top = -14
	note.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(note)
	b.set_meta("fill", func() -> void:
		mark.texture = badge(League.state().stars)
		var left := League.SHOWS - League.shows_done()
		var told: bool = not League.state().last.get("seen", true)
		note.visible = told or (League.open() and left > 0)
		note.get_child(0).text = "CUP RESULT" if told else "CUP OPEN"
		# with large text the word moves over, out from under the ribbon
		b.text = "LEAGUE" + ("\u00a0".repeat(7) if note.visible and UIKit.large else ""))
	return b

# ------------------------------------------------------------------ the league
func build_league() -> Control:
	var c := ui._screen()
	c.add_child(ui._back_btn(func() -> void: ui.show_screen("menu")))
	var shelf := UIKit.button("TROPHIES", func() -> void: ui.show_screen("cabinet"), UIKit.YELLOW, 24, Vector2(210, 60))
	shelf.anchor_left = 1.0
	shelf.anchor_right = 1.0
	shelf.offset_left = -234
	shelf.offset_right = -24
	shelf.offset_top = 20
	c.add_child(shelf)
	var v := UIKit.vbox(16)
	v.add_child(UIKit.title("THE LEAGUE", 54))
	var two := UIKit.hbox(20)
	# where the player stands
	var a := UIKit.panel(Color.WHITE, 26, 5, 20)
	a.custom_minimum_size = Vector2(560, 0)
	var ah := UIKit.hbox(18)
	var mark := pic(null, 164)
	ah.add_child(mark)
	var av := UIKit.vbox(5)
	av.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_l := UIKit.label("", 40, UIKit.INK, UIKit.title_font)
	var row := StarRow.new(50)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var go := UIKit.label("", 20, UIKit.PURPLE)
	go.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var next := UIKit.hbox(8)
	var next_pic := pic(null, 58)
	var next_l := UIKit.label("", 17, UIKit.INK, UIKit.medium_font)
	next_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next.add_child(next_pic)
	next.add_child(UIKit.expand(next_l))
	for x in [name_l, row, go, next]:
		av.add_child(x)
	ah.add_child(UIKit.expand(av))
	a.add_child(ah)
	two.add_child(a)
	# the cup of the week
	var b := UIKit.panel(Color.WHITE, 26, 5, 20)
	b.custom_minimum_size = Vector2(620, 0)
	var bh := UIKit.hbox(16)
	var cup := pic(null, 150, 190)
	bh.add_child(cup)
	var bv := UIKit.vbox(6)
	var bt := UIKit.hbox(8)
	bt.add_child(UIKit.pill("CUP OF THE WEEK", UIKit.PURPLE, Color.WHITE, 16))
	var when := UIKit.label("", 17, UIKit.PURPLE, UIKit.body_font, HORIZONTAL_ALIGNMENT_RIGHT)
	bt.add_child(UIKit.expand(when))
	bv.add_child(bt)
	var cup_l := UIKit.label("", 31, UIKit.INK, UIKit.title_font)
	UIKit.write(cup_l, 31, 33)
	bv.add_child(cup_l)
	var about := UIKit.label("", 18, UIKit.INK, UIKit.medium_font)
	about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	about.size_flags_vertical = Control.SIZE_EXPAND_FILL
	about.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	bv.add_child(about)
	var bb := UIKit.hbox(10)
	var play := UIKit.button("", func() -> void: main.start_cup(), UIKit.GREEN, 24, Vector2(0, 62))
	var list := UIKit.button("TABLE", func() -> void: ui.show_screen("standings"), Color.WHITE, 24, Vector2(130, 62))
	bb.add_child(UIKit.expand(play))
	bb.add_child(list)
	bv.add_child(bb)
	bh.add_child(UIKit.expand(bv))
	b.add_child(bh)
	two.add_child(b)
	v.add_child(two)
	# the ladder with everybody on it
	var l := UIKit.panel(Color.WHITE, 26, 5, 14)
	l.custom_minimum_size = Vector2(1200, 0)
	var steps := UIKit.hbox(6)
	l.add_child(steps)
	v.add_child(l)
	var foot := UIKit.label("", 19, Color.WHITE, UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER)
	foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(foot)
	ui._fit(func() -> void:
		v.add_theme_constant_override("separation", UIKit.pick(16, 10))
		mark.custom_minimum_size = Vector2.ONE * UIKit.pick(164, 140))
	c.add_child(UIKit.center(v))
	c.set_meta("on_show", func() -> void:
		var st := League.state()
		var stars: int = st.stars
		mark.texture = badge(stars)
		name_l.text = League.title(stars)
		row.put(stars)
		go.text = _to_go(stars)
		var soon := G.rewards().filter(func(r): return r.by == "league" and not G.is_unlocked(r.item))
		next.visible = not soon.is_empty()
		if next.visible:
			next_pic.texture = UIKit.picture(soon[0].kind, soon[0].item.id)
			next_l.text = "At %s: %s" % [League.step_name(soon[0].item.league).capitalize(), soon[0].item.name]
		# the cup
		var t := League.theme()
		var done := League.shows_done()
		cup.texture = UIKit.portrait("cup_%s_0" % t.id)
		cup_l.text = t.name
		var over := done >= League.SHOWS
		about.text = t.desc + " Points for your place in each of them, medals for the best three."
		if over:
			var me: Dictionary = League.table().filter(func(r): return r.id == "you")[0]
			about.text = "You came %s with %d points. The next cup is the %s." % [Crew.nth(me.place), me.sum, League.theme_of(Goals.week_of(Goals.today()) + 1).name.capitalize()]
		elif done > 0:
			var me: Dictionary = League.table().filter(func(r): return r.id == "you")[0]
			about.text = "You are %s with %d points after %d of %d shows." % [Crew.nth(me.place), me.sum, done, League.SHOWS]
		var left := Goals.days_left()
		when.text = "Opens %s" % _days(League.days_to_open()) if not League.open() else ("Last day!" if left <= 1 else "%d days left" % left)
		play.disabled = over or not League.open()
		play.text = "CUP FINISHED" if over else ("OPENS ON FRIDAY" if not League.open() else "PLAY SHOW %d OF %d" % [done + 1, League.SHOWS])
		list.visible = done > 0
		_fill_ladder(steps, stars)
		foot.text = "Stars for your shows: win 3, final 2, through half of the rounds 1." + (" Out in the first round costs one, but a league you have reached is yours." if League.tier(stars) > 0 else "")
		_tell_last())
	return c

func _fill_ladder(steps: Control, stars: int) -> void:
	for ch in steps.get_children():
		steps.remove_child(ch)
		ch.queue_free()
	var here := League.step(stars)
	var last := League.TIERS.size() * League.STEPS - League.STEPS
	for s in last + 1:
		var col := Color(League.COLORS[mini(3, s / League.STEPS)])
		var cell := PanelContainer.new()
		cell.add_theme_stylebox_override("panel", UIKit.box(col.lightened(0.62) if s != here else col.lightened(0.25), 16, 5 if s == here else 2, UIKit.INK if s == here else col.darkened(0.25), 0, 4))
		cell.custom_minimum_size = Vector2(0, UIKit.pick(172, 160))
		var v := UIKit.vbox(2)
		v.add_child(UIKit.spacer(3))
		var head := UIKit.label(League.step_name(s).capitalize(), 15, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
		UIKit.write(head, 15, 18)
		v.add_child(head)
		var faces := League.RIVALS.filter(func(r): return League.step(League.rival_stars(r)) == s)
		var many := faces.size() + (1 if s == here else 0)
		var px := 48 if many <= 4 else 32
		var grid := GridContainer.new()
		grid.columns = 2 if many <= 4 else 3
		grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		grid.size_flags_vertical = Control.SIZE_EXPAND | Control.SIZE_SHRINK_CENTER
		grid.add_theme_constant_override("h_separation", 3)
		grid.add_theme_constant_override("v_separation", 3)
		if s == here:
			var me := PanelContainer.new()
			me.add_theme_stylebox_override("panel", UIKit.disc(UIKit.YELLOW, px / 2, 3, UIKit.INK, 0, 0))
			me.custom_minimum_size = Vector2(px, px)
			var yl := UIKit.label("YOU", 16 if px > 40 else 12, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
			UIKit.write(yl, 16 if px > 40 else 12, 18 if px > 40 else 13)
			me.add_child(yl)
			grid.add_child(me)
			UIKit.pop_in(me, 0.15)
		for r in faces:
			grid.add_child(face(r.id, px))
		if many == 0:                                        # nobody here: only the mark of the league
			var mark := pic(UIKit.portrait("badge_%d" % mini(3, s / League.STEPS)), 74)
			mark.modulate.a = 0.38
			grid.columns = 1
			grid.add_child(mark)
		v.add_child(grid)
		cell.add_child(v)
		steps.add_child(UIKit.expand(cell))

## A rival in a round frame.
static func face(id: String, px: float) -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.disc(Color("cfe6ff"), int(px / 2), 2, UIKit.INK, 0, 0))
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.clip_children = CanvasItem.CLIP_CHILDREN_AND_DRAW
	p.add_child(pic(UIKit.portrait("rival_" + id), px))
	return p

## A cup that ended while the player was away.
func _tell_last() -> void:
	var last: Dictionary = League.state().last
	if last.get("seen", true):
		return
	var r: Dictionary = main.cash_last_cup()
	var t := League.theme_by(last.theme)
	ui.confirm("THE CUP IS OVER", "%s: you came %s with %d points.%s" % [t.name.capitalize(), Crew.nth(last.place), last.sum, "\nThe %s medal is yours: +%d XP." % [League.MEDALS[last.place - 1], r.xp] if r.xp > 0 else ""],
		func() -> void: ui.show_screen("cabinet"), "TROPHIES", "OK", UIKit.YELLOW)

# ------------------------------------------------------------------ the cabinet
func build_cabinet() -> Control:
	var c := ui._screen()
	c.add_child(ui._back_btn(func() -> void: ui.show_screen("league")))
	var v := UIKit.vbox(16)
	v.add_child(UIKit.title("TROPHIES", 54))
	var p := UIKit.panel(Color.WHITE, 26, 5, 16)
	p.custom_minimum_size = Vector2(1200, 0)
	var row := UIKit.hbox(8)
	p.add_child(row)
	v.add_child(p)
	var q := UIKit.panel(Color.WHITE, 26, 5, 16)
	q.custom_minimum_size = Vector2(1200, 0)
	var qv := UIKit.vbox(8)
	qv.add_child(UIKit.label("ONLY FROM THE LEAGUE AND THE CUPS", 22, UIKit.INK, UIKit.title_font))
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ui._fit(func() -> void: sc.custom_minimum_size = Vector2(0, UIKit.pick(196, 226)))
	var strip := UIKit.hbox(7)
	sc.add_child(strip)
	qv.add_child(sc)
	q.add_child(qv)
	v.add_child(q)
	c.add_child(UIKit.center(v))
	c.set_meta("on_show", func() -> void:
		for box in [row, strip]:
			for ch in box.get_children():
				box.remove_child(ch)
				ch.queue_free()
		for t in League.THEMES:
			row.add_child(UIKit.expand(_shelf(t)))
		for r in G.rewards():
			if r.by in ["league", "places", "cups"]:
				strip.add_child(ui._reward_tile(r, false, false, UIKit.pick(122, 0))))     # all of them side by side
	return c

func _shelf(t: Dictionary) -> Control:
	var best := League.best_medal(t.id)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color(t.color).lightened(0.45) if best >= 0 else UIKit.SOFT, 20, 3 if best >= 0 else 2, UIKit.INK if best >= 0 else Color("c9bfe6"), 0, 8))
	p.custom_minimum_size = Vector2(150, 0)
	var v := UIKit.vbox(4)
	var cup := pic(UIKit.portrait("cup_%s_%d" % [t.id, maxi(0, best)]), 150)
	if best < 0:
		cup.modulate = Color(0.24, 0.17, 0.42, 0.22)            # only its shadow until it is won
	v.add_child(cup)
	var n := UIKit.label(t.name.capitalize(), 17, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	n.custom_minimum_size = Vector2(120, UIKit.pick(48, 60))
	v.add_child(n)
	var h := UIKit.hbox(4)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	var counts: Array = League.state().cabinet[t.id]
	for i in 3:
		var dot := PanelContainer.new()
		dot.add_theme_stylebox_override("panel", UIKit.disc(MEDAL_COLORS[i] if counts[i] > 0 else Color("e6def7"), 16, 2, UIKit.INK if counts[i] > 0 else Color("b9aeda"), 0, 0))
		dot.custom_minimum_size = Vector2(38, 32)
		dot.add_child(UIKit.label(str(counts[i]), 17, UIKit.INK if counts[i] > 0 else Color("8f84b3"), UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER))
		h.add_child(dot)
	v.add_child(h)
	p.add_child(v)
	return p

# ------------------------------------------------------------------ the table of the cup
const ROW := 53.0

func build_standings() -> Control:
	var c := ui._screen()
	var v := UIKit.vbox(10)
	var head := UIKit.title("", 50, UIKit.YELLOW)
	v.add_child(head)
	var sub := UIKit.label("", 24, Color.WHITE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	v.add_child(sub)
	var p := UIKit.panel(Color.WHITE, 26, 5, 14)
	var box := Control.new()
	box.custom_minimum_size = Vector2(900, ROW * League.ids().size() + 26)
	p.add_child(box)
	v.add_child(p)
	var b := UIKit.button("CONTINUE", func() -> void: _table_done(), UIKit.YELLOW, 28, Vector2(300, 66))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(b)
	c.add_child(UIKit.center(v))
	c.set_meta("parts", {"head": head, "sub": sub, "box": box, "btn": b})
	c.set_meta("on_show", func() -> void:
		if main.state != "table":
			fill_table([], 0))
	return c

func _table_done() -> void:
	if main.state == "table":
		main.table_continue()
	else:
		ui.show_screen("league")

## before: the table as it was before the show that has just been counted; the rows then move to their new places.
func fill_table(before: Array, my_place: int) -> void:
	var parts: Dictionary = ui.screens.standings.get_meta("parts")
	var box: Control = parts.box
	for ch in box.get_children():
		box.remove_child(ch)
		ch.queue_free()
	var now := League.table()
	var n: int = now[0].points.size()
	var t := League.theme_of(League.state().cup.week)
	parts.head.text = t.name
	parts.sub.text = "After show %d of %d" % [n, League.SHOWS] if my_place == 0 else "You came %s: +%d points" % [Crew.nth(my_place), League.pay(my_place)]
	parts.btn.text = "BACK" if my_place == 0 else ("TO THE PODIUM" if n >= League.SHOWS else "CONTINUE")
	# the head of the columns
	for i in League.SHOWS + 1:
		var l := UIKit.label("Show %d" % (i + 1) if i < League.SHOWS else "Points", 15, UIKit.PURPLE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
		UIKit.write(l, 15, 19)
		l.position = Vector2(_col(i), 0)
		l.size = Vector2(_wide(i), 24)
		box.add_child(l)
	var moved := not before.is_empty()
	for r in now:
		var was: int = r.place
		if moved:
			for o in before:
				if o.id == r.id:
					was = o.place
		var line := _line(r, was, moved)
		line.position = Vector2(0, 26 + (was - 1) * ROW)
		box.add_child(line)
		if moved:
			_move_line(line, r, was)

static func _col(i: int) -> float:
	return 480.0 + i * 98.0

static func _wide(i: int) -> float:
	return 92.0 if i < League.SHOWS else 122.0

func _line(r: Dictionary, was: int, moved: bool) -> Control:
	var me: bool = r.id == "you"
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UIKit.box(UIKit.YELLOW.lightened(0.35) if me else (UIKit.SOFT if r.place % 2 else Color.WHITE), 16, 3 if me else 0, UIKit.INK, 0, 0))
	p.size = Vector2(900, ROW - 4)
	var medal := PanelContainer.new()
	medal.position = Vector2(8, 5)
	medal.custom_minimum_size = Vector2(39, 39)
	var place := UIKit.label(str(was), 20, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	medal.add_child(place)
	_medal(medal, was, not moved or r.points.size() > 1)
	p.add_child(medal)
	if me:
		var you := PanelContainer.new()
		you.add_theme_stylebox_override("panel", UIKit.disc(UIKit.YELLOW, 22, 3, UIKit.INK, 0, 0))
		you.custom_minimum_size = Vector2(44, 44)
		var yl := UIKit.label("YOU", 15, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
		UIKit.write(yl, 15, 16)
		you.add_child(yl)
		you.position = Vector2(58, 2.5)
		p.add_child(you)
	else:
		var f := face(r.id, 44)
		f.position = Vector2(58, 2.5)
		p.add_child(f)
	var nm := UIKit.label(r.name, 23, UIKit.INK, UIKit.body_font)
	nm.clip_text = true
	nm.position = Vector2(114, 0)
	nm.size = Vector2(360, ROW - 4)
	p.add_child(nm)
	for i in League.SHOWS:
		var l := UIKit.label(str(r.points[i]) if i < r.points.size() else "–", 21, UIKit.INK if i < r.points.size() else Color("b9aeda"), UIKit.medium_font, HORIZONTAL_ALIGNMENT_CENTER)
		l.position = Vector2(_col(i), 0)
		l.size = Vector2(_wide(i), ROW - 4)
		p.add_child(l)
		if moved and i == r.points.size() - 1:
			l.modulate.a = 0.0
			p.set_meta("fresh", l)
	var sum := UIKit.label(str(r.sum - (r.points[-1] if moved else 0)), 26, UIKit.PURPLE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	sum.position = Vector2(_col(League.SHOWS), 0)
	sum.size = Vector2(_wide(League.SHOWS), ROW - 4)
	p.add_child(sum)
	p.set_meta("place", place)
	p.set_meta("medal", medal)
	p.set_meta("sum", sum)
	return p

static func _medal(p: PanelContainer, place: int, on: bool) -> void:
	p.add_theme_stylebox_override("panel", UIKit.disc(MEDAL_COLORS[place - 1] if on and place <= 3 else Color("e6def7"), 20, 2, UIKit.INK if on and place <= 3 else Color("b9aeda"), 0, 0))

## First the points of the show appear from the bottom to the top, then the sums, and last everybody goes to the new place.
func _move_line(line: Control, r: Dictionary, was: int) -> void:
	var fresh: Label = line.get_meta("fresh")
	var sum: Label = line.get_meta("sum")
	var from: int = r.sum - r.points[-1]
	var tw := line.create_tween()
	tw.tween_interval(0.35 + (8 - was) * 0.12)
	tw.tween_callback(func() -> void:
		Sfx.play("tick", null, 0.7)
		fresh.pivot_offset = fresh.size / 2.0
		if not G.calm():
			fresh.scale = Vector2.ONE * 1.6)
	tw.tween_property(fresh, "modulate:a", 1.0, 0.12)
	tw.parallel().tween_property(fresh, "scale", Vector2.ONE, 0.2)
	tw.tween_interval(maxf(0.0, 1.5 - (8 - was) * 0.12))
	tw.tween_method(func(x: float) -> void: sum.text = str(int(x)), float(from), float(r.sum), 0.5)
	tw.tween_interval(0.15)
	tw.tween_callback(func() -> void:
		line.get_meta("place").text = str(r.place)
		_medal(line.get_meta("medal"), r.place, true)
		if was != r.place:
			line.z_index = 2 if r.id == "you" else (1 if r.place < was else 0)
			if r.id == "you":
				Sfx.play("whoosh" if r.place < was else "swish"))
	tw.tween_property(line, "position:y", 26 + (r.place - 1) * ROW, 0.0 if G.calm() else 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if r.id == "you":
		tw.tween_callback(func() -> void: ui.bump(line, 1.03))

# ------------------------------------------------------------------ the podium
func build_podium() -> Control:
	var c := ui._screen(false)
	var v := UIKit.vbox(2)
	v.anchor_right = 1.0
	v.offset_top = 14
	var head := UIKit.title("", 74, UIKit.YELLOW, UIKit.INK, 20)
	var sub := UIKit.label("", 28, Color.WHITE, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	sub.add_theme_color_override("font_outline_color", UIKit.INK)
	sub.add_theme_constant_override("outline_size", 10)
	v.add_child(head)
	v.add_child(sub)
	c.add_child(v)
	var b := UIKit.button("CONTINUE", func() -> void: main.to_rewards(), UIKit.YELLOW, 30, Vector2(300, 80))
	b.anchor_left = 1.0
	b.anchor_right = 1.0
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = -334
	b.offset_right = -34
	b.offset_top = -110
	b.offset_bottom = -30
	c.add_child(b)
	# who was called: a sign at the bottom left
	var p := UIKit.panel(Color.WHITE, 26, 5, 16)
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = 34
	p.offset_top = -30
	p.offset_bottom = -30
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var h := UIKit.hbox(14)
	var medal := PanelContainer.new()
	medal.custom_minimum_size = Vector2(64, 64)
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var num := UIKit.label("", 34, UIKit.INK, UIKit.title_font, HORIZONTAL_ALIGNMENT_CENTER)
	medal.add_child(num)
	h.add_child(medal)
	var nv := UIKit.vbox(0)
	var nm := UIKit.label("", 32, UIKit.INK, UIKit.title_font)
	var pts := UIKit.label("", 20, UIKit.PURPLE, UIKit.medium_font)
	UIKit.write(pts, 20, 23)
	nv.add_child(nm)
	nv.add_child(pts)
	h.add_child(nv)
	p.add_child(h)
	c.add_child(p)
	c.set_meta("parts", {"head": head, "sub": sub, "btn": b, "sign": p, "medal": medal, "num": num, "name": nm, "points": pts})
	return c

func show_podium(theme: Dictionary, table: Array) -> void:
	var parts: Dictionary = ui.screens.podium.get_meta("parts")
	ui.screens.podium.set_meta("table", table)
	parts.head.text = theme.name
	parts.head.add_theme_color_override("font_color", UIKit.YELLOW)
	parts.sub.text = "The medals go to..."
	parts.sign.visible = false
	parts.btn.visible = false
	ui.show_screen("podium")
	var state_then: String = main.state
	ui.get_tree().create_timer(1.6).timeout.connect(func() -> void:          # never forced to watch it all
		if main.state == state_then and ui.current == "podium" and not parts.btn.visible:
			parts.btn.visible = true
			UIKit.pop_in(parts.btn))

func podium_step(place: int) -> void:
	var parts: Dictionary = ui.screens.podium.get_meta("parts")
	var r: Dictionary = ui.screens.podium.get_meta("table")[place - 1]
	parts.medal.add_theme_stylebox_override("panel", UIKit.disc(MEDAL_COLORS[place - 1], 32, 4, UIKit.INK, 0, 0))
	parts.num.text = str(place)
	parts.name.text = r.name
	parts.points.text = "%d points%s" % [r.sum, "" if r.id == "you" else "  ·  " + League.rival(r.id).line]
	parts.sign.reset_size()
	parts.sign.visible = true
	UIKit.pop_in(parts.sign)

func podium_verdict() -> void:
	var parts: Dictionary = ui.screens.podium.get_meta("parts")
	var table: Array = ui.screens.podium.get_meta("table")
	var me: Dictionary = table.filter(func(r): return r.id == "you")[0]
	parts.head.text = ["THE CUP IS YOURS!", "SILVER MEDAL!", "BRONZE MEDAL!"][me.place - 1] if me.place <= 3 else "%s WINS THE CUP" % table[0].name.to_upper()
	parts.head.add_theme_color_override("font_color", MEDAL_COLORS[mini(me.place, 3) - 1] if me.place <= 3 else Color.WHITE)
	parts.sub.text = "You collected %d points" % me.sum if me.place <= 3 else "You came %s with %d points" % [Crew.nth(me.place), me.sum]
	UIKit.pop_in(parts.head)

# ------------------------------------------------------------------ the card on the rewards screen
func build_card() -> Control:
	var p := UIKit.panel(Color.WHITE, 26, 5, 14)
	p.offset_left = 30
	p.offset_top = 24
	var v := UIKit.vbox(4)
	var h := UIKit.hbox(12)
	var mark := pic(null, 92)
	h.add_child(mark)
	var hv := UIKit.vbox(2)
	hv.alignment = BoxContainer.ALIGNMENT_CENTER
	var name_l := UIKit.label("", 28, UIKit.INK, UIKit.title_font)
	var row := StarRow.new(38)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	hv.add_child(name_l)
	hv.add_child(row)
	h.add_child(UIKit.expand(hv))
	v.add_child(h)
	var note := UIKit.label("", 18, UIKit.PURPLE, UIKit.body_font)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(note)
	p.add_child(v)
	ui._fit(func() -> void:
		p.custom_minimum_size = Vector2(UIKit.pick(400, 420), 0)
		note.custom_minimum_size = Vector2(UIKit.pick(360, 380), 0))         # known before the lines are broken
	p.set_meta("parts", {"mark": mark, "name": name_l, "row": row, "note": note})
	return p

## r is what League.move() returned; place in the show of `field` racers. The stars go up (or down) one by one.
func show_card(p: Control, r: Dictionary, place: int, field: int) -> void:
	p.visible = r.has("to")
	if not p.visible:
		return
	var parts: Dictionary = p.get_meta("parts")
	parts.mark.texture = badge(r.from)
	parts.name.text = League.title(r.from)
	parts.row.put(r.from)
	var said := "You came %s of %d. " % [Crew.nth(place), field] if place > 0 else ""
	if r.delta == 0:
		said += "No star this time." if r.to < League.PEARL or place > 0 else ""
	else:
		said += "%d star%s %s." % [absi(r.delta), "s" if absi(r.delta) > 1 else "", "won" if r.delta > 0 else "lost"]
	if not r.passed.is_empty():
		said += " You left %s behind!" % " and ".join(r.passed.slice(0, 2))
	parts.note.text = said
	parts.note.size = Vector2(parts.note.custom_minimum_size.x, 0)
	p.reset_size()
	UIKit.pop_in(p, 0.1)
	if p.has_meta("tw") and p.get_meta("tw").is_valid():
		p.get_meta("tw").kill()
	var tw := p.create_tween()
	p.set_meta("tw", tw)
	tw.tween_interval(0.9)
	var dir := signi(r.delta)
	for i in absi(r.delta):
		var s: int = r.from + dir * (i + 1)
		var up: bool = League.step(s) > League.step(s - dir) and dir > 0
		tw.tween_callback(func() -> void:
			parts.row.put(s)
			parts.name.text = League.title(s)
			if dir > 0:
				parts.row.pop()
				Sfx.play("league_star", null, 0.9, 0.0, 1.0 + 0.12 * i)
			elif League.step(s) == League.step(s - dir):
				Sfx.play("swish")
			if up:
				Sfx.play("rankup")
				parts.mark.texture = badge(s)
				ui.bump(parts.mark, 1.5)
				ui.bump(parts.name, 1.2)
			elif League.step(s) < League.step(s - dir):
				Sfx.play("rankdown")
				parts.mark.texture = badge(s))
		tw.tween_interval(0.42 if not up else 0.9)
