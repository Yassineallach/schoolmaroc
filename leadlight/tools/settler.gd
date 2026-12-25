extends "res://tools/sower.gd"
## Does the work of settle.gd.

const SPANS: Array[Vector2] = [Vector2(2.9, 2.2), Vector2(2.4, 2.0), Vector2(3.4, 2.3), Vector2(2.2, 2.6), Vector2(4.0, 2.4), Vector2(2.0, 1.8), Vector2(1.8, 1.5)]


func _go() -> void:
	var args := OS.get_cmdline_user_args()
	var out := FileAccess.open(args[0], FileAccess.WRITE)
	for n in range(1, args.size()):
		i = int(args[n])
		_settle()
		out.store_line("\t%d: {\n\t\t\"villas\": [%s],\n\t\t\"yards\": [%s],\n\t\t\"parapets\": [%s],\n\t\t\"rocks\": [%s],\n\t}," % [i, _list(quarter.villas), _list(quarter.yards), _list(quarter.parapets), _list(quarter.rocks)])
		print(i, " ", Isles.LIST[i].name, " ", quarter.villas.map(func(v: Dictionary) -> String: return v.get("style", "")) if Gothic.on(i) else [], " houses %d, towers %d, walls %d, rocks %d" % [quarter.villas.filter(func(v: Dictionary) -> bool: return not v.has("round")).size(),
				quarter.villas.filter(func(v: Dictionary) -> bool: return v.has("round")).size(), quarter.yards.size(), quarter.rocks.size()])
	out.close()
	get_tree().quit()


func _list(all: Array) -> String:
	return "" if all.is_empty() else "\n\t\t\t" + ",\n\t\t\t".join(all.map(_text)) + ",\n\t\t"


func _text(v: Variant) -> String:
	if v is Dictionary:
		return "{%s}" % ", ".join(v.keys().map(func(k: String) -> String: return "\"%s\": %s" % [k, _text(v[k])]))
	if v is Array:
		return "[%s]" % ", ".join(v.map(_text))
	if v is Vector2:
		return "Vector2(%s, %s)" % [snappedf(v.x, 0.01), snappedf(v.y, 0.01)]
	return "\"%s\"" % v if v is String else str(v)


func _settle() -> void:
	rng.seed = 9100 + i
	c = Atlas.SPOTS[i].at
	sown = {}
	spots = []
	hidden = {}
	quarter = {"villas": [], "yards": [], "parapets": [], "rocks": []}
	_lay()
	firm = _firm()
	_look()
	for id: String in Levels.visible_ids(i):
		if not _seen(a.altar(id), 4.0):
			hidden[id] = true
	if Town.on(i):
		var fair: bool = Isles.LIST[i].name in ["The Motley Fair", "The Mirror House"]
		_some("villas", 4, 400, _tower)
		_some("villas", 7 if fair else 16, 900, _perched)
		_some("villas", 6 if fair else 18, 1300, _villa)
		_some("yards", 8, 400, _wall)
		_rail_off()
		_some("rocks", 5 if fair else 9, 500, _rock)
	else:
		_some("villas", 2, 500, _ruin.bind("chapel"))
		_some("villas", 3, 400, _ruin.bind("spire"))
		_some("villas", 2, 400, _ruin.bind("arcade"))
		_some("villas", 4, 500, _ruin.bind("arch"))
		_rail_off()
		_some("rocks", 7, 500, _rock)


## Adds up to "most" of a kind. What spoils a way is taken out again.
func _some(kind: String, most: int, tries: int, make: Callable) -> void:
	var n := 0
	for _t in tries:
		if n >= most:
			return
		var one: Variant = make.call()
		if one == null:
			continue
		quarter[kind].append(one)
		if kind == "rocks" or _sound():
			n += 1
			firm = _firm()
		else:
			quarter[kind].pop_back()
			_lay()


## Runs of parapet along the rim, wherever nothing stands on it.
func _rail_off() -> void:
	var angle := rng.randf() * TAU
	var end := angle + TAU - 0.1
	var line: Array = []
	while angle < end:
		var q := (Vector2.from_angle(angle) * (Atlas.rim(i, angle) - 0.4)).snappedf(0.01)
		var good := not _gate(angle, 0.16) and absf(a.height(c + q) - Atlas.SPOTS[i].h) < 0.03 and not p.wet(c + q, 0.6) and _open(q, Atlas.SPOTS[i].h + 0.7, 0.3)
		for f in firm:
			good = good and q.distance_to(Vector2(f.x, f.y)) > f.z + 0.25
		for t: Dictionary in p.terraces:
			good = good and not p._by(c + q, t.edge, 0.5, true)
		if good:
			line.append(q)
		if not good or line.size() > 6:
			if line.size() > 2:
				quarter.parapets.append(line)
				if not _sound():
					quarter.parapets.pop_back()
					_lay()
			line = []
			angle += rng.randf_range(0.0, 0.08)
		angle += 1.15 / q.length()


func _corners(at: Vector2, span: Vector2, turn: float) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var n := Vector2i(ceili(span.x / 0.6), ceili(span.y / 0.6))
	for x in n.x + 1:
		for y in n.y + 1:
			out.append(at + ((Vector2(float(x) / n.x, float(y) / n.y) - Vector2(0.5, 0.5)) * span).rotated(-turn))
	return out


## Whether a building fits here: on level ground, clear of everything, and hiding nothing.
## With "over" it may lean out over the rim by so much.
func _fits(at: Vector2, span: Vector2, turn: float, top: float, over := -0.35) -> bool:
	var h: float = Atlas.SPOTS[i].h + _rise(at) if over > 0 else a.height(c + at)
	if h == -INF:
		return false
	for q in _corners(at, span, turn):
		var past := q.length() - Atlas.rim(i, q.angle())
		if past > over:
			return false
		for v: Dictionary in quarter.villas:
			var d: Vector2 = (q - v.at).rotated(v.turn).abs()
			if d.x < v.span.x / 2 - 0.2 and d.y < v.span.y / 2 - 0.2:
				return false
		if past < 0:
			if absf(a.height(c + q) - h) > 0.03 or p.paved(c + q) < 0.2 or p.wet(c + q, 0.3):
				return false
			for t: Dictionary in p.terraces:
				# On the rim a house stands on the wall itself.
				if (over < 0 or past < -0.9 or t.face != "white") and p._by(c + q, t.edge, 0.3, true):
					return false
		elif p.wet(c + q.limit_length(q.length() - past - 0.3), 0.9):
			return false  # a fall comes down here
		for f in firm:
			if q.distance_to(Vector2(f.x, f.y)) < f.z - (0.5 if _of_villa(Vector2(f.x, f.y)) else 0.0):
				return false
		for g: Dictionary in p.part("islets"):
			for o: Dictionary in g.each:
				if q.distance_to(o.at) < o.r + 0.1:
					return false
		for b: Array in a.bridges.slice(maxi(0, i - 1), i + 1):
			if (c + q).distance_to(Geometry2D.get_closest_point_to_segment(c + q, b[0], b[1])) < StoneBridge.EDGE + 0.1:
				return false
		if not _open(q, h + top, 0.4):
			return false
	return true


## How high the white terrace lies that the rim carries here.
func _rise(at: Vector2) -> float:
	var on := c + at.limit_length(Atlas.rim(i, at.angle()) - 0.7)
	return p.rise(on) if p.terraces.any(func(t: Dictionary) -> bool: return t.face == "white" and Geometry2D.is_point_in_polygon(on, t.edge)) else 0.0


## The same as an entry of a villa, if there is any.
func _raised(v: Dictionary) -> Dictionary:
	var high := _rise(v.at) if v.get("over", false) else 0.0
	return v.merged({"rise": high}) if high > 0 else v


func _of_villa(q: Vector2) -> bool:
	return quarter.villas.any(func(v: Dictionary) -> bool:
		var d: Vector2 = (q - v.at).rotated(v.turn).abs()
		return d.x < v.span.x / 2 + 0.05 and d.y < v.span.y / 2 + 0.05)


## Whether something that reaches up to "top" here leaves all panes, sights and ways in view.
func _open(at: Vector2, top: float, half: float) -> bool:
	for id: String in Levels.visible_ids(i):
		if not hidden.has(id) and _hides(at, top, a.altar(id) - c, 0.8, half + 0.35):
			return false
	for x in range(-2, 3):
		if _hides(at, top, p.drawn.window + Vector2(x * 0.8, 0), 1.0, half):
			return false
	for s in sights:
		if _hides(at, top, Vector2(s.x, s.y), s.z, half):
			return false
	for w: Array in p.ways():
		var n := ceili((w[0] as Vector2).distance_to(w[1]) / 0.8)
		for k in n + 1:
			if _hides(at, top, (w[0] as Vector2).lerp(w[1], float(k) / n) - c, 1.3, half):
				return false
	return true


## The turn that makes a door face the closest way.
func _towards_way(at: Vector2) -> float:
	var best := Vector2(0, 1)
	var near := INF
	for w: Array in p.ways():
		var q := Geometry2D.get_closest_point_to_segment(c + at, w[0], w[1]) - c - at
		if q.length() < near:
			near = q.length()
			best = q
	return snappedf(atan2(best.x, best.y), PI / 12)


func _anywhere() -> Vector2:
	var angle := rng.randf() * TAU
	return Vector2.from_angle(angle) * Atlas.rim(i, angle) * sqrt(rng.randf())


func _villa() -> Variant:
	var span := SPANS[rng.randi() % SPANS.size()]
	var tall: float = [1.55, 1.75, 2.6, 2.8, 3.8][rng.randi() % 5]
	var at := _anywhere()
	var turn := _towards_way(at)
	var others: Array = quarter.villas.filter(func(v: Dictionary) -> bool: return not v.has("round"))
	if others and rng.randf() < 0.6:
		# Leans against a neighbour, as in a street.
		var by: Dictionary = others[rng.randi() % others.size()]
		turn = by.turn
		var side := 1 if rng.randf() < 0.5 else -1
		at = by.at + Vector2(side * (by.span.x + span.x - 0.1) / 2, rng.randf_range(-0.3, 0.3)).rotated(-turn)
	at = at.snappedf(0.01)
	turn = snappedf(turn, 0.01)
	if not _fits(at, span, turn, tall + minf(span.x, span.y) * 0.3 + 0.1):
		return null
	return {"at": at, "span": span, "turn": turn, "tall": tall, "timber": tall > 2 and rng.randf() < 0.3}


## A house on the rim, its back over the clouds.
func _perched() -> Variant:
	var angle := rng.randf() * TAU
	if _gate(angle, 0.22):
		return null
	var span := SPANS[rng.randi() % SPANS.size()]
	var tall: float = [1.55, 1.75, 2.6, 2.8, 3.8][rng.randi() % 5]
	var at := (Vector2.from_angle(angle) * (Atlas.rim(i, angle) + rng.randf_range(-0.9, 0.7))).snappedf(0.01)
	var turn := snappedf(atan2(-at.x, -at.y) + rng.randf_range(-0.15, 0.15), 0.01)
	if not _fits(at, span, turn, tall + minf(span.x, span.y) * 0.3 + 0.1, 2.3):
		return null
	return _raised({"at": at, "span": span, "turn": turn, "tall": tall, "timber": tall > 2 and rng.randf() < 0.35, "over": true})


## The measure of a ruin.
func _shape(style: String) -> Dictionary:
	match style:
		"chapel":
			var wide := snappedf(rng.randf_range(3.2, 4.2), 0.1)
			return {"style": style, "span": Vector2(wide, snappedf(rng.randf_range(2.0, 3.0), 0.1)), "tall": snappedf(wide * rng.randf_range(1.25, 1.45), 0.1)}
		"spire":
			return {"style": style, "span": Vector2.ONE * snappedf(rng.randf_range(1.7, 2.3), 0.1), "tall": snappedf(rng.randf_range(3.6, 6.0), 0.1)}
		"arcade":
			return {"style": style, "span": Vector2(snappedf(rng.randf_range(3.6, 6.4), 0.1), 0.8), "tall": snappedf(rng.randf_range(2.8, 3.6), 0.1)}
	var tall := snappedf(rng.randf_range(3.0, 4.2), 0.1)
	return {"style": "arch", "span": Vector2(snappedf(tall * 0.48 + 1.5, 0.1), 0.9), "tall": tall}


## A ruin on the rim or, less often, farther in. The front of a chapel is turned to the camera.
func _ruin(style: String) -> Variant:
	var v := _shape(style)
	var angle := rng.randf() * TAU
	var over := rng.randf() < 0.75
	if _gate(angle, 0.24):
		return null
	var at := (Vector2.from_angle(angle) * (Atlas.rim(i, angle) + rng.randf_range(-1.2, 0.4))).snappedf(0.01) if over else _anywhere().snappedf(0.01)
	if style == "chapel" and at.y > 5:
		return null
	var turn := atan2(-at.x, -at.y)
	if style == "chapel":
		turn = clampf(turn, -0.7, 0.7)
	if style == "arcade" and absf(turn) > PI / 2:
		turn -= PI * signf(turn)
	v.at = at
	v.turn = snappedf(turn + rng.randf_range(-0.15, 0.15), 0.01)
	v.over = over
	if not _fits(at, v.span, v.turn, v.tall + (v.span.x if style == "spire" else 0.0), 2.3 if over else -0.35):
		return null
	return v


func _tower() -> Variant:
	var r := rng.randf_range(0.85, 1.15)
	var tall := rng.randf_range(3.6, 6.2)
	var at := _anywhere().snappedf(0.01)
	var over := rng.randf() < 0.6
	if over:
		var angle := rng.randf() * TAU
		if _gate(angle, 0.24):
			return null
		at = (Vector2.from_angle(angle) * (Atlas.rim(i, angle) - 0.4)).snappedf(0.01)
	var turn := snappedf(_towards_way(at), 0.01)
	var span := Vector2.ONE * snappedf(r * 2 + 0.2, 0.01)
	for v: Dictionary in quarter.villas:
		if v.has("round") and at.distance_to(v.at) < 7:
			return null
	if not _fits(at, span, turn, tall + 1.2, 1.0 if over else -0.35):
		return null
	return _raised({"at": at, "span": span, "turn": turn, "tall": snappedf(tall, 0.1), "round": true, "over": over})


func _wall() -> Variant:
	var ways := p.ways()
	var w: Array = ways[rng.randi() % ways.size()]
	var way: Vector2 = ((w[1] as Vector2) - w[0]).normalized()
	var from := (w[0] as Vector2).lerp(w[1], rng.randf()) - c + way.orthogonal() * rng.randf_range(1.5, 2.6) * (1 if rng.randf() < 0.5 else -1)
	var line: Array = [from.snappedf(0.01), (from + way * rng.randf_range(2.0, 4.4)).snappedf(0.01)]
	var h := a.height(c + line[0])
	for k in 9:
		var q: Vector2 = (line[0] as Vector2).lerp(line[1], k / 8.0)
		if h == -INF or absf(a.height(c + q) - h) > 0.03 or q.length() > Atlas.rim(i, q.angle()) - 0.5 or p.wet(c + q, 0.5) or p.paved(c + q) < 0.3:
			return null
		for t: Dictionary in p.terraces:
			if p._by(c + q, t.edge, 0.5, true):
				return null
		for f in firm:
			if q.distance_to(Vector2(f.x, f.y)) < f.z + 0.3:
				return null
		if not _open(q, h + 1.1, 0.3):
			return null
	return line


## A floating rock with a house or two, or a tower.
func _rock() -> Variant:
	var angle := rng.randf() * TAU
	var r := rng.randf_range(2.2, 4.3)
	var at := (Vector2.from_angle(angle) * (Atlas.rim(i, angle) + r + rng.randf_range(0.6, 3.0))).snappedf(0.1)
	var drop := snappedf(rng.randf_range(0.6, 3.6), 0.1)
	if _gate(angle, 0.3 + r * 0.05):
		return null
	for j in range(maxi(0, i - 2), mini(Atlas.SPOTS.size(), i + 3)):
		var to: Vector2 = c + at - Atlas.SPOTS[j].at
		# Closer to this island than to any other, so that rocks of two islands never meet.
		if j != i and to.length() - r - Atlas.rim(j, to.angle()) < at.length() + r - Atlas.rim(i, angle):
			return null
	for o: Dictionary in quarter.rocks:
		if at.distance_to(o.at) < r + o.r + 0.5:
			return null
	for g: Dictionary in p.part("islets"):
		for o: Dictionary in g.each:
			if at.distance_to(o.at) < r + o.r + 0.2:
				return null
	var villas: Array = []
	var turn := snappedf(atan2(-at.x, -at.y) + rng.randf_range(-0.5, 0.5), 0.01)
	for _k in 40:
		if villas.size() >= roundi(r * r * 0.32):
			break
		var round_ := rng.randf() < 0.25 and not villas.any(func(v: Dictionary) -> bool: return v.has("round"))
		var span := SPANS[rng.randi() % SPANS.size()]
		if round_:
			span = Vector2.ONE * snappedf(rng.randf_range(1.7, 2.3), 0.01)
		var v := {"at": (at + Vector2.from_angle(rng.randf() * TAU) * r * rng.randf() * 0.7).snappedf(0.01), "span": span, "turn": turn, "tall": [1.55, 1.75, 2.6, 2.8][rng.randi() % 4]}
		if round_:
			v.tall = snappedf(rng.randf_range(3.0, 5.2), 0.1)
			v.round = true
		elif v.tall > 2 and rng.randf() < 0.3:
			v.timber = true
		if not Town.on(i):
			var where: Vector2 = v.at
			var kinds := ["chapel", "spire", "arch", "arch", "arcade"] if villas.is_empty() else ["spire", "arch"]
			v = _shape(kinds[rng.randi() % kinds.size()])
			v.at = where
			v.turn = snappedf(clampf(turn, -0.6, 0.6), 0.01)
		var good := true
		for q in _corners(v.at, v.span, v.turn):
			good = good and q.distance_to(at) < r * 0.98 and _open(q, Atlas.SPOTS[i].h - drop + v.tall + 0.9, 0.4)
			for o: Dictionary in villas:
				var d: Vector2 = (q - o.at).rotated(o.turn).abs()
				good = good and not (d.x < o.span.x / 2 - 0.15 and d.y < o.span.y / 2 - 0.15)
			if not good:
				break
		if good:
			villas.append(v)
	return {"at": at, "r": snappedf(r, 0.1), "drop": drop, "villas": villas} if villas else null
