extends Node
## Walks to every altar and over every bridge, and lets the world build and drop islands.
## Run: godot --headless -s tests/drive_main.gd -- node=world

var passed := 0
var failed := 0


func check(ok: bool, what: String) -> void:
	if ok:
		passed += 1
	else:
		failed += 1
		print("FAIL ", what)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	for _i in 4:
		await get_tree().process_frame
	Engine.max_fps = 0
	Save.path = "user://world_test_%d.json" % OS.get_process_id()
	Save.settings.reduced_motion = true
	_lists()
	_paths()
	_drawn()
	_panes()
	_cut()
	await _stream()
	await _moves()
	_clear()
	_hero()
	_springs()
	print("world: %d passed, %d failed" % [passed, failed])
	DirAccess.remove_absolute(Save.path)
	# The engine crashes at exit when half an island is left over.
	while get_tree().root.get_node("Main").world._building >= 0:
		await get_tree().process_frame
	get_tree().quit(1 if failed else 0)


func _lists() -> void:
	var names := {}
	for i in Isles.LIST.size():
		var l: Dictionary = Isles.LIST[i]
		check(not names.has(l.name), "two islands are called " + l.name)
		names[l.name] = true
		check(Isles.LOOKS.has(l.look), l.name + " has a look")
		check(l.sights.all(func(k: String) -> bool: return Atlas.GIRTH.has(k)), l.name + " has sights that can be built")
		check(l.mark in ["dome", "cathedral"] or l.mark == "" or Atlas.MARKS.has(l.mark), l.name + " has a landmark that can be built")
		var n := Levels.visible_ids(i).size()
		var rows := IslandBuilder.panels(n)
		check(rows.reduce(func(a: int, b: int) -> int: return a + b, 0) == n, l.name + " has a shard for each pane")
		check(rows.is_empty() or (rows.min() > 0 and rows.max() <= 7), "%s has rows of a fair length: %s" % [l.name, rows])
	check(BenchTop.SCENE_OF.size() == Isles.LIST.size(), "every island has a bench")


## Every altar shows the outline of its own pane.
func _panes() -> void:
	for id: String in Levels.panes:
		var p: Pane = Levels.panes[id]
		var box := AABB()
		for v in AltarPane.kit(id)._verts:
			box = box.expand(v)
		var own := AltarPane.extent(p)
		check(own.x <= AltarPane.ROOM.x + 0.001 and own.y <= AltarPane.ROOM.y + 0.001, id + " fits on its altar")
		check(box.size.x <= own.x + 0.001 and box.size.z < own.y, id + " is no larger there than it says")
	var p := Levels.pane("5-3")
	var order := {}
	for n in p.cells.size():
		order[p.cells[n]] = n
	var s := BoardState.new(p)
	var before := AltarPane.stamp(p.id)
	for e in range(0, p.edges.size(), 3):
		s.cuts[e] = 1
	s.colours[2] = 4
	Save.boards[p.id] = s.to_dict()
	check(AltarPane.stamp(p.id) != before, "a pane that was worked on looks different")
	var leads := AltarPane._leads(p, Save.boards[p.id], order)
	check(range(p.edges.size()).all(func(e: int) -> bool: return leads.has(p.edge_pos[e]) == (s.cuts[e] == 1)), "its leads lie where they were laid")
	check(AltarPane._tints(p, Save.boards[p.id], order)[2] == 4, "and its colours where they were painted")
	Save.boards.erase(p.id)
	Save.solved[p.id] = true
	var cuts := p.solution_cuts()
	leads = AltarPane._leads(p, {}, order)
	check(range(p.edges.size()).all(func(e: int) -> bool: return leads.has(p.edge_pos[e]) == (cuts[e] == 1)), "a restored one has the leads of the answer")
	Save.solved.erase(p.id)


func _paths() -> void:
	var a := Atlas.new()
	_stones(a)
	var last := Isles.LIST.size()
	for i in last:
		var who: String = Isles.LIST[i].name
		a.stand_on(i, last)
		var from := a.entry(i)
		check(a.island_at(from) == i, who + ": one arrives on the island")
		var spots: Array[Vector2] = []
		for id: String in Levels.by_island[i]:
			var at := a.altar(id)
			check(a.island_at(at) == i, id + " stands on its island")
			var way := a.route(from, a.before(id))
			check(not way.is_empty() and way[-1].distance_to(at) < 2.2, id + " can be walked to")
			check(way.is_empty() or absf(a.height(way[-1]) - a.height(at)) < 0.3, id + " is not reached from below")
			for q in spots:
				check(at.distance_to(q) > 1.9, id + " is not too close to another altar")
			spots.append(at)
		var window := a.route(from, a.windows[i] + Vector2(0, 2.0))
		check(not window.is_empty() and window[-1].distance_to(a.windows[i]) < 3.5, who + ": the window can be walked to")
		if i + 1 < last:
			var over := a.route(from, a.entry(i + 1))
			check(not over.is_empty() and over[-1].distance_to(a.entry(i + 1)) < 1.5, who + ": the bridge can be crossed")
			for k in 11:
				check(a.height(a.bridges[i][0].lerp(a.bridges[i][1], k / 10.0)) > -INF, who + ": the bridge has no gap")
			check(Atlas.SPOTS[i].at.distance_to(Atlas.SPOTS[i + 1].at) > (Atlas.SPOTS[i].r + Atlas.SPOTS[i + 1].r) * 1.02, who + " keeps clear of the next island")


## Bridges of stone: every stone knows when it is laid, the pier has a rock to itself, and the deck lies where one walks.
func _stones(a: Atlas) -> void:
	for b in a.bridges.size():
		if not StoneBridge.on(b):
			continue
		var who := "bridge %d" % b
		var made := StoneBridge.new(a, b)
		var deck := 0
		for id: String in made.kits:
			if made.kits[id].is_empty():
				continue
			var arrays: Array = (made.kits[id] as MeshKit).build(false).surface_get_arrays(0)
			var at: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var late := 0.0
			for v in at.size():
				late = maxf(late, absf(arrays[Mesh.ARRAY_COLOR][v].a * a.bridges[b][0].distance_to(a.bridges[b][1]) - (Vector2(at[v].x, at[v].z) - a.bridges[b][0]).dot((a.bridges[b][1] - a.bridges[b][0]).normalized())))
				var p := Vector2(at[v].x, at[v].z)
				if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a.bridges[b][0], a.bridges[b][1])) < 1.1:
					deck = maxi(deck, int((at[v].y - a.bridge_height(b, p)) * 100))
			check(late < 1.9, "%s: the stones of %s rise near where they lie (%.1f)" % [who, id, late])
		check(deck < 6, "%s: nothing stands in the way (%d cm)" % [who, deck])
		if StoneBridge.rests(a, b):
			var rock: Dictionary = StoneBridge.rock(a, b)
			var mid: Vector2 = a.plots[b].centre + rock.each[0].at
			for i: int in [b, b + 1]:
				for o: Dictionary in a.plots[i].part("rocks"):
					check((a.plots[i].centre + o.at).distance_to(mid) > o.r + rock.each[0].r - 0.3, "%s: its rock keeps clear of the one at %s of island %d" % [who, o.at, i])


## The houses added to the Old Town hide no pane, and those outside the rim keep off the bridges.
func _quarter(a: Atlas, plot: Plot, who: String) -> void:
	var all: Array = plot.part("villas").map(func(v: Dictionary) -> Array: return [v, 0.0])
	for o: Dictionary in plot.part("rocks"):
		for j: int in a.plots:
			for other: Dictionary in a.plots[j].part("rocks"):
				check(is_same(o, other) or (plot.centre + o.at).distance_to(a.plots[j].centre + other.at) > o.r + other.r - 0.3, "%s: the rock at %s keeps clear of the one at %s of island %d" % [who, o.at, other.at, j])
		for v: Dictionary in o.villas:
			all.append([v, o.drop])
			check((v.at as Vector2).distance_to(o.at) < o.r, "%s: the house at %s stands on its rock" % [who, v.at])
	for one: Array in all:
		var v: Dictionary = one[0]
		for x in range(-2, 3):
			for y in range(-2, 3):
				var p: Vector2 = plot.centre + v.at + (v.span / 4 * Vector2(x, y)).rotated(-v.turn)
				for b: Array in a.bridges:
					check(p.distance_to(Geometry2D.get_closest_point_to_segment(p, b[0], b[1])) > StoneBridge.EDGE, "%s: the house at %s keeps off the bridge" % [who, v.at])
				var ground: float = a.height(p) if a.island_at(p) == plot.island else Atlas.SPOTS[plot.island].h + v.get("rise", 0.0)
				for id: String in Levels.visible_ids(plot.island):
					var off: Vector2 = p - a.altar(id)
					var sight: float = a.height(a.altar(id)) + 1.1 + off.y * tan(0.72)
					check(off.y < 0 or absf(off.x) > 0.3 or ground - one[1] + v.tall < sight, "%s: the house at %s does not hide pane %s" % [who, v.at, id])


## White terraces: nothing stands in the way on their stairs, and what leans over their rim starts at the height of the wall.
func _hill(a: Atlas, plot: Plot, who: String) -> void:
	for s: Dictionary in plot.part("stairs"):
		if s.get("white", false) or s.get("wild", false):
			check(absf(a.height(plot.centre + s.top + (s.top - s.foot).normalized() * 0.5) - Atlas.SPOTS[plot.island].h - s.high) < 0.01, "%s: its stairs from %s lead up to a terrace" % [who, s.foot])
		if not s.get("white", false):
			continue
		var kits := {}
		for id: String in ["lime", "dressed", "light", "plank", "glass", "cloth", "clay"]:
			kits[id] = MeshKit.new()
		var foot := Vector3(plot.centre.x + s.foot.x, 0, plot.centre.y + s.foot.y)
		var top := Vector3(plot.centre.x + s.top.x, s.high - s.get("low", 0.0), plot.centre.y + s.top.y)
		Arcade.new(kits, 1).stairs(foot, top, s.wide)
		var over := 0.0
		for kit: MeshKit in kits.values():
			for v in kit._verts:
				var on := plot._on(Vector2(v.x, v.z), s.foot, s.top)
				if on.x > -0.1 and on.x < 1.05 and on.y < s.wide / 2 - 0.05:
					over = maxf(over, v.y - top.y * clampf(on.x, 0, 1))
		check(over < 0.3, "%s: nothing stands on its stairs from %s (%.2f)" % [who, s.foot, over])
	for v: Dictionary in plot.part("villas"):
		if v.has("rise"):
			var on: Vector2 = plot.centre + v.at.limit_length(Atlas.rim(plot.island, v.at.angle()) - 0.7)
			check(absf(plot.rise(on) - v.rise) < 0.01, "%s: the house at %s starts at the top of its wall" % [who, v.at])


## Islands drawn by hand: water and houses stop the player, stairs and footbridges carry them.
func _drawn() -> void:
	var a := Atlas.new()
	check(not a.plots.is_empty(), "there is an island drawn by hand")
	for i: int in a.plots:
		var plot: Plot = a.plots[i]
		var who: String = Isles.LIST[i].name
		a.stand_on(i, i + 1)
		check(plot.drawn.altars.size() == Levels.visible_ids(i).size() and plot.drawn.nooks.size() >= Levels.hidden_ids(i).size(), who + " has a place for every pane")
		for kind in Plot.BUILT:
			for h: Dictionary in plot.part(kind):
				check(not a.can_stand(plot.centre + h.at), "%s: nobody walks through its %s" % [who, kind])
				if h.get("over", false):
					check((h.at as Vector2).length() < Atlas.rim(i, h.at.angle()) + 1.0, "%s: the house at %s holds on to the rim" % [who, h.at])
					continue
				for x: int in [-1, 1]:
					for y: int in [-1, 1]:
						var corner: Vector2 = plot.centre + h.at + ((Plot.half(h) - Vector2(0.4, 0.4)) * Vector2(x, y)).rotated(-h.turn)
						check(a.island_at(corner) == i, "%s: the one of its %s at %s stands on it" % [who, kind, h.at])
		_quarter(a, plot, who)
		_hill(a, plot, who)
		for kind: Array in [["tents", 0.0], ["scaffolds", 0.5], ["carousels", 2.2], ["cranes", 1.1], ["mounds", 0.0], ["turrets", 0.0], ["dunes", 0.0], ["crucibles", 1.2]]:
			for e: Dictionary in plot.part(kind[0]):
				check(not a.can_stand(plot.centre + e.at), "%s: nobody walks through its %s" % [who, kind[0]])
				for k in 8:
					check(a.island_at(plot.centre + e.at + Vector2.from_angle(TAU * k / 8) * (e.get("r", 0.0) + kind[1])) == i, "%s: the one of its %s at %s stands on it" % [who, kind[0], e.at])
		for s in plot.stream:
			var p := Vector2(s.x, s.y)
			check(plot._on_steps(p, 0.0) or not a.can_stand(p), who + ": nobody walks on water")
		for shore in plot.lakes:
			for k in shore.size():
				check(a.island_at(shore[k]) == i, "%s: its lake keeps off the rim at %s" % [who, shore[k] - plot.centre])
			for x in range(-40, 41):
				for y in range(-40, 41):
					var cell := ((plot.centre / Atlas.CELL).floor() + Vector2(x + 0.5, y + 0.5)) * Atlas.CELL
					if Geometry2D.is_point_in_polygon(cell, shore):
						check(plot._on_steps(cell, 0.0) or not a.can_stand(cell), "%s: nobody walks on its lake at %s" % [who, cell - plot.centre])
		for shore in plot.rinks:
			for p in shore:
				check(a.island_at(p) == i, "%s: its ice keeps off the rim at %s" % [who, p - plot.centre])
		for g: Dictionary in plot.part("igloos"):
			check(not a.can_stand(plot.centre + g.at), who + ": nobody walks through an igloo")
		for g: Dictionary in plot.part("arches") + plot.part("ribs"):
			check(a.can_stand(plot.centre + g.at), who + ": one can walk through its arch")
		for g: Dictionary in plot.part("ribs"):
			for side: int in [-1, 1]:
				check(not a.can_stand(plot.centre + g.at + Vector2(side * g.half, 0).rotated(-g.turn)), who + ": nobody walks through the foot of a rib")
		for m: Dictionary in plot.part("mosaics"):
			check(a.can_stand(plot.centre + m.at), who + ": one can walk on its glass floor")
		for m: Dictionary in plot.part("moats"):
			for k in 24:
				var p: Vector2 = plot.centre + m.at + Vector2.from_angle(TAU * k / 24) * m.r
				check(plot._on_steps(p, 0.0) or not a.can_stand(p), who + ": nobody walks on its moat")
		for b: Dictionary in plot.part("basins"):
			check(not a.can_stand(plot.centre + b.at), who + ": nobody walks on its pool")
		for t: Dictionary in plot.part("toadhouses"):
			check(not a.can_stand(plot.centre + t.at), who + ": nobody walks through a toadstool")
			check(a.island_at(plot.centre + t.at + t.at.normalized() * t.r) == i, "%s: the toadstool at %s stands on it" % [who, t.at])
		for p: Dictionary in plot.part("piers"):
			check(plot.wet(plot.centre + p.to) or plot.iced(plot.centre + p.to), "%s: the pier at %s ends over water or ice" % [who, p.to])
			for k in 8:  # the last half metre stays closed
				check(a.can_stand(plot.centre + p.from.lerp(p.to, k / 10.0)), "%s: one can walk out on the pier at %s" % [who, p.from])
		for kind: Array in [["stairs", "foot", "top"], ["crossings", "from", "to"]]:
			for s: Dictionary in plot.part(kind[0]):
				var from: Vector2 = plot.centre + s[kind[1]]
				var to: Vector2 = plot.centre + s[kind[2]]
				var last := a.height(from)
				for k in 21:
					var p := from.lerp(to, k / 20.0)
					check(a.can_stand(p), "%s: one can walk all along its %s from %s, not at %s" % [who, kind[0], s[kind[1]], p - plot.centre])
					check(absf(a.height(p) - last) < 0.25, who + ": no jumps on its " + kind[0])
					last = a.height(p)
		if Atlas.RIMS.has(i):
			check(Atlas.RIMS[i].size() == 96 and Array(Atlas.RIMS[i]).max() < Atlas.SPOTS[i].r * 1.15, who + " has an edge all round, no farther out than its floor map")
		for t: Dictionary in plot.terraces:
			if t.face == "tor":
				for p: Vector2 in t.edge:
					check(not a.can_stand(p), "%s: nobody climbs its crag at %s" % [who, p - plot.centre])
		if not plot.woods.is_empty():
			for id: String in Levels.visible_ids(i):
				check(_in_sight(a, plot, a.altar(id)), "%s: pane %s can be seen from where the camera rests" % [who, id])
		for t: Dictionary in plot.woods:
			check(a.island_at(t.at) == i and not a.can_stand(t.at), "%s: the wood at %s is on it, and too thick to walk through" % [who, t.at - plot.centre])
		for g: Dictionary in plot.part("greens"):
			for t in plot.woods + plot.clumps:
				check(not t.has("sown") or (t.at as Vector2).distance_to(plot.centre + g.at) > g.r, "%s: nothing is sown on its lawn at %s" % [who, g.at])
		for g: Dictionary in plot.part("vistas"):
			for o: Dictionary in g.each:
				for j in Atlas.SPOTS.size():
					var off: Vector2 = plot.centre + o.at - Atlas.SPOTS[j].at
					check(off.length() > Atlas.rim(j, off.angle()) + o.r, "%s: the far island at %s keeps clear of island %d" % [who, o.at, j])
				for b: Array in a.bridges:
					check((plot.centre + o.at).distance_to(Geometry2D.get_closest_point_to_segment(plot.centre + o.at, b[0], b[1])) > o.r, "%s: the far island at %s lies under no bridge" % [who, o.at])
		var taken: Array = plot.blocks()
		for id: String in Levels.by_island[i]:
			taken.append(Vector3(a.altar(id).x, a.altar(id).y, 0.75))
			check(not plot.in_house(a.altar(id), 0.7) and not plot.in_nave(a.altar(id), 0.7) and not plot.wet(a.altar(id), 0.6), "%s: pane %s stands free" % [who, id])
		for t: Dictionary in plot.drawn.things:
			var p: Vector2 = plot.centre + t.at
			var wide: float = Atlas.GIRTH[t.kind] * t.size
			var what := "%s: the %s at %s" % [who, t.kind, t.at]
			check(a.island_at(p) == i, what + " stands on it")
			if t.kind in ["tree", "pine", "twisted", "blossom", "apple", "spire", "crag"]:
				for id: String in Levels.visible_ids(i):
					var off := a.altar(id) - p
					check(absf(off.x) > 1.1 * t.size or off.y > 0 or off.y < -2.4 * t.size, "%s hides pane %s" % [what, id])
			check(not plot.in_house(p, 0.1) and not plot.in_nave(p, 0.1) and not plot.wet(p, 0.1) and not plot._on_steps(p, 0.0), what + " stands on free ground")
			for b: Vector3 in taken:
				check(p.distance_to(Vector2(b.x, b.y)) > (wide + b.z) * 0.8, what + " keeps clear of what is at %s" % (Vector2(b.x, b.y) - plot.centre))
			taken.append(Vector3(p.x, p.y, wide))


## Whether neither a crag, a great stone nor a wood stands between a pane and the camera.
func _in_sight(a: Atlas, plot: Plot, p: Vector2) -> bool:
	var near := func(at: Vector2) -> bool: return absf(at.x - p.x) < 5.0 and at.y > p.y - 4.0 and at.y < p.y + 17.0
	var stones: Array = []
	for g: Dictionary in plot.part("henges"):
		if g.get("great", false):
			for stone in Plot.stones_of(g):
				if near.call(plot.centre + stone):
					stones.append([plot.centre + stone, a.height(plot.centre + stone) + 3.4 * g.get("tall", 1.0)])
	var woods := plot.woods.filter(func(t: Dictionary) -> bool: return near.call(t.at))
	var caps := plot.part("toadhouses").filter(func(h: Dictionary) -> bool: return near.call(plot.centre + h.at))
	var houses := plot.part("houses").filter(func(h: Dictionary) -> bool: return near.call(plot.centre + h.at))
	for k in range(1, 46):
		var q := p + Vector2(0, k * 0.3)
		var up := a.height(p) + 1.0 + k * 0.3 * tan(0.72)
		if a.height(q) > up:
			return false
		for stone: Array in stones:
			if q.distance_to(stone[0]) < 1.0 and up < stone[1]:
				return false
		for t: Dictionary in woods:
			if absf(q.y - t.at.y) < 0.16 and absf(q.x - t.at.x) < t.size and up < a.height(t.at) + 3.6 * t.size:
				return false
		for h: Dictionary in caps:
			if q.distance_to(plot.centre + h.at) < 1.35 * h.r and up < a.height(plot.centre + h.at) + 2.2 * h.r:
				return false
		for h: Dictionary in houses:
			var off: Vector2 = (q - plot.centre - h.at).rotated(h.turn).abs()
			var half := Plot.half(h)
			if off.x < half.x and off.y < half.y and up < a.height(plot.centre + h.at) + 1.0 + 1.15 * h.floors.size():
				return false
	return true


## The grass over a stream that ends in a lake is cut out, though it reaches no rim.
func _cut() -> void:
	var a: Atlas = get_tree().root.get_node("Main").world.atlas
	for i: int in [20, 24, 33]:
		var plot: Plot = a.plots[i]
		check(plot.inland(), "the stream of island %d ends in its lake" % (i + 1))
		var kit := MeshKit.new()
		Mason.cut(kit, plot.outline(0.45), plot.water, 0.0)
		var at: PackedVector3Array = kit.node(StandardMaterial3D.new()).mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var over := 0
		for k in range(0, at.size() - 2, 3):
			for s in plot.stream.slice(1, -1):
				if Geometry2D.point_is_inside_triangle(Vector2(s.x, s.y), Vector2(at[k].x, at[k].z), Vector2(at[k + 1].x, at[k + 1].z), Vector2(at[k + 2].x, at[k + 2].z)):
					over += 1
		check(at.size() > 9 and over == 0, "no grass lies over the stream of island %d" % (i + 1))
	check(not a.plots[25].inland(), "the ferry's river runs over the rim")


func _stream() -> void:
	var w: World = get_tree().root.get_node("Main").world
	w.need(10)
	w._builder.set_wind(0.0)
	for id: String in Models.LEAFY:
		check(w._builder.mats[10][id].get_shader_parameter("wind") == 0.0, "%s stands still without wind" % id)
	w._builder.set_wind(1.0)
	Save.opened = Isles.LIST.size()
	w.refresh()
	w._open = Isles.LIST.size()
	for i in [0, 9, 10, Isles.LIST.size() - 1]:
		w.visit(i)
		check(w.island == i and w._lands.has(i), "island %d is there on arrival" % (i + 1))
		var want := range(maxi(0, i - 2), mini(Isles.LIST.size(), i + 3))
		var stop := Time.get_ticks_msec() + 8000
		while Time.get_ticks_msec() < stop and (w._building >= 0 or w._lands.size() > want.size() + 2 or not want.all(func(k: int) -> bool: return w._lands.has(k))):
			await get_tree().process_frame
		check(want.all(func(k: int) -> bool: return w._lands.has(k)), "all islands around %d get built" % (i + 1))
		check(w._lands.size() <= 7 and w._builder.mats.size() == w._lands.size(), "those out of sight of %d are dropped" % (i + 1))
	_effects(w)
	_blows(w)
	var amber := Models.new().material("prop", {"tint": Color("ffc460"), "glow": 0.9})
	Models.like(amber)
	check(amber.get_shader_parameter("tint") == Color("ffc460"), "copying a material leaves its colours alone")
	check(w._bridges.size() < w._lands.size() + 1, "bridges go with their islands")


## Parts that move do so, stay where they belong, and rest with reduced motion.
func _moves() -> void:
	var w: World = get_tree().root.get_node("Main").world
	for each: Array in [[13, ["turn"]], [19, ["turn", "orbit", "rock"]], [20, ["fish", "rock"]], [25, ["travel", "fish", "rock"]], [9, ["turn", "veer"]], [10, ["rock"]]]:
		var i: int = each[0]
		w.visit(i)
		w.need(i)
		var parts: Array = w._lands[i].get_children().filter(func(n: Node) -> bool: return n is Moving)
		for kind: String in each[1]:
			check(parts.any(func(m: Moving) -> bool: return m.how.kind == kind), "island %d has a part that can %s" % [i + 1, kind])
		var place := func() -> Array: return parts.map(func(m: Moving) -> Transform3D: return m.transform)
		await get_tree().process_frame
		var was: Array = place.call()
		await get_tree().create_timer(0.1).timeout
		check(place.call() == was, "island %d rests with reduced motion" % (i + 1))
		Save.settings.reduced_motion = false
		await get_tree().create_timer(0.1).timeout
		check(place.call() != was, "island %d moves" % (i + 1))
		Save.settings.reduced_motion = true
		var plot: Plot = w.atlas.plots[i]
		for m: Moving in parts:
			for k in 60:
				var at := m.pose(k * 0.5).origin
				check(at.is_finite() and at.distance_to(m.rest.origin) < 4.0, "island %d: a part stays near its place" % (i + 1))
				if m.how.kind == "travel":
					check(plot.wet(Vector2(at.x, at.z)), "the raft stays on the water")
	# The northern lights hang where the camera stands on arrival at the next island.
	for each: Array in [[29, 0.0], [30, 1.0], [31, 0.0], [32, 0.0]]:
		w.visit(each[0])
		w.need(30)
		check(is_equal_approx(w._builder.mats[30].aurora.get_shader_parameter("lit"), each[1]), "northern lights at island %d" % (each[0] + 1))


## Whatever hides the player is cut away, and the camera looks over a hill.
func _clear() -> void:
	var w: World = get_tree().root.get_node("Main").world
	var solid: Shader = w._builder.models._shaders.prop
	var look := func(i: int, at: Vector2, yaw: float) -> void:
		w.visit(i)
		w.need(i)
		w.me = at
		w._place()
		w._yaw = yaw
		w._open_until.clear()
		for k in 3:
			w._look(1.0)
			w._looked = 1.0
			w._clear_view(1.0)
	var brick := func(i: int) -> Shader: return w._builder.mats[i].brick.shader
	look.call(0, w.atlas.windows[0] + Vector2(0, -1.5), 0.0)
	check(w._see == 1.0 and brick.call(0) != solid, "the great window opens for the player behind it")
	check(w._builder.mats[0].brick.get_shader_parameter("skin") != null, "brick keeps its picture when it is cut")
	w._dive = 1.0
	w._clear_view(1.0)
	check(w._see == 0.0, "nothing is cut away on the way to an altar")
	w._dive = 0.0
	look.call(0, w.atlas.windows[0] + Vector2(0, 3.0), 0.0)
	check(w._see == 0.0 and brick.call(0) == solid, "nothing is cut away in front of the window")
	var tops: Dictionary = w._builder.tops[0]
	check(tops.values().max() > Atlas.SPOTS[0].h + 4.0, "the heights of the first island are known")
	var hills := 0
	for id: String in Levels.by_island[14]:
		look.call(14, w.atlas.before(id), 0.8)
		var from := w._figure.position + Vector3(0, World.CHEST, 0)
		var free := true
		for k in range(1, 15):
			var p := from + (w._camera.position - from) * k / 60.0
			free = free and w.atlas.height(Vector2(p.x, p.z)) < p.y
		check(free or w._pitch_now > 1.2, "no terrace of island 15 stands before the player at " + id)
		hills += int(w._pitch_now > w._pitch + 0.01)
	check(hills > 0, "the camera rises behind a terrace")
	w._yaw = 0.0


## Each thing he does has its clip, and reduced motion leaves him standing.
func _hero() -> void:
	var h := Hero.new(get_tree().root.get_node("Main").world._builder.models)
	add_child(h)
	var now := func() -> String: return h._moves.current_animation
	Save.settings.reduced_motion = false
	check(now.call() == "Idle", "the hero stands at first")
	h.sprint(5.2)
	check(now.call() == "Sprint" and h._moves.speed_scale > 1.0, "the hero runs as fast as he goes")
	h.sprint(Hero.GROUND.Run)
	check(now.call() == "Run" and is_equal_approx(h._moves.speed_scale, 1.0), "the hero jogs when he goes slower")
	h.stand()
	check(now.call() == "Idle", "the hero stops")
	_planted(h)
	h.leap(0.3, 0.62)
	check(now.call() == "Jump", "the hero jumps")
	h.leap(0.9, 0.62)
	h.stand()
	check(now.call() == "Land", "the hero lands before he stands")
	h.reach()
	h.stand()
	check(now.call() == "Reach", "the hero reaches for the altar")
	for id: String in ["Blink_L", "Blink_R", "Smile"]:
		check(h._face.find_blend_shape_by_name(id) >= 0, "the hero has the expression " + id)
	Save.settings.reduced_motion = true
	h.stand()
	check(not h._moves.is_playing(), "the hero rests with reduced motion")
	h.queue_free()


## While he runs, the ball of a foot that bears him keeps its place on the ground, and his knees fold forward.
func _planted(h: Hero) -> void:
	var s: Skeleton3D = h._body.find_child("Skeleton3D", true, false)
	var at := func(id: String) -> Vector3: return s.global_transform * s.get_bone_global_pose(s.find_bone(id)).origin
	for clip: String in Hero.GROUND:
		var slip := 0.0
		var stood := 0
		var side := 0.0
		for foot: String in ["_l", "_r"]:
			var landed := Vector3.INF
			for i in 60:
				var t := h._moves.get_animation(clip).length * i / 60.0
				h._moves.play(clip, 0)
				h._moves.seek(t, true)
				var ball: Vector3 = at.call("ball" + foot) + Vector3(0, 0, Hero.GROUND[clip] * t)
				if ball.y > 0.04:
					landed = Vector3.INF
				elif landed == Vector3.INF:
					landed = ball
				else:
					slip = maxf(slip, Vector2(ball.x, ball.z).distance_to(Vector2(landed.x, landed.z)))
					stood += 1
				var hip: Vector3 = at.call("thigh" + foot)
				side = maxf(side, absf(at.call("calf" + foot).x - hip.x))
		check(stood > 16 and slip < 0.025, "%s: a foot on the ground does not slide: %.3f in %d looks" % [clip, slip, stood])
		check(side < 0.09, "%s: the knees stay before the hips: %.3f" % [clip, side])
	h._moves.play("Idle", 0)
	h._moves.seek(0.0, true)
	for side: String in ["_l", "_r"]:
		var arm: Vector3 = at.call("hand" + side) - at.call("upperarm" + side)
		var out := rad_to_deg(atan2(absf(arm.x), -arm.y))
		check(out < 30, "Idle: an arm at rest hangs down: %.0f degrees" % out)
	h._moves.stop()
	h.stand()


## Hair and cloth lag behind a sudden stop, keep within bounds, stay off the arms and come to rest.
func _springs() -> void:
	var h := Hero.new(get_tree().root.get_node("Main").world._builder.models)
	add_child(h)
	h.set_process(false)
	var loose := h._loose
	var s := loose.get_skeleton()
	check(loose._links.size() == 48, "all hair and cloth hangs on springs")
	var far := 0.0
	var spent := 0
	for i in 300:
		var speed := Vector3(4.6, 0, 0) if i < 20 else Vector3.ZERO
		h.position += speed / 60
		h.rotation.y = 0.0 if i < 10 else PI / 2
		s.reset_bone_poses()
		var from := Time.get_ticks_usec()
		loose._process_modification_with_delta(1.0 / 60)
		spent += Time.get_ticks_usec() - from
		var near := INF
		for l: Loose.Link in loose._links:
			var at := s.get_bone_global_pose(l.bone)
			check(at.is_finite(), "a spring stays sound")
			far = maxf(far, at.basis.y.angle_to(l.pose.basis.y))
			if l.kind == Loose.KINDS["cape"]:
				var end := at.origin + at.basis.y.normalized() * l.size
				for arm in loose._arms:
					var hand := s.get_bone_global_pose(arm.y)
					near = minf(near, end.distance_to(Geometry3D.get_closest_point_to_segment(end, s.get_bone_global_pose(arm.x).origin, hand.origin)))
		check(near > 0.06, "the scarf stays off the arms")
	check(far > 0.3 and far < 1.6, "hair and cloth swing, but not too far: %.2f" % far)
	var left := 0.0
	for l: Loose.Link in loose._links:
		left = maxf(left, l.speed.length())
	check(left < 1.0, "the swing dies down: %.2f" % left)
	# A raised knee lifts the coat instead of going through it, with reduced motion too. The trousers under it are 0.08 thick.
	for calm: bool in [false, true]:
		loose.calm = calm
		for side: String in ["_l", "_r"]:
			var thigh := s.find_bone("thigh" + side)
			var least := INF
			for i in 30:
				s.reset_bone_poses()
				var up := Basis(Vector3.RIGHT, -minf(i * 0.08, 1.2)) * s.get_bone_global_pose(thigh).basis
				s.set_bone_pose_rotation(thigh, (s.get_bone_global_pose(s.get_bone_parent(thigh)).basis.inverse() * up).get_rotation_quaternion())
				loose._process_modification_with_delta(1.0 / 60)
				var hip := s.get_bone_global_pose(thigh).origin
				var knee := s.get_bone_global_pose(s.find_bone("calf" + side)).origin
				for l: Loose.Link in loose._links:
					if l.leg > 0.0:
						var at := s.get_bone_global_pose(l.bone)
						var end := at.origin + at.basis.y.normalized() * l.size
						least = minf(least, end.distance_to(Geometry3D.get_closest_point_to_segment(end, hip, knee)))
			check(least > 0.08, "the coat stays off a raised leg: %.3f" % least)
	print("world: springs take %.2f ms a frame" % (spent / 300000.0))
	h.queue_free()


func _sculpted(w: World, i: int) -> bool:
	var rocks: Array = w._lands[i].find_children("*", "MultiMeshInstance3D", true, false).filter(func(m: Node) -> bool: return m.has_meta("shapes"))
	return not rocks.is_empty() and rocks.all(func(m: MultiMeshInstance3D) -> bool: return m.multimesh.mesh == m.get_meta("shapes")[1])


## Battery has neither depth nor bloom, and a phone that falls behind gives up one thing at a time.
func _effects(w: World) -> void:
	var was: String = Save.settings.quality
	for q: String in ["battery", "balanced", "best"]:
		w.set_quality(q)
		check(_sculpted(w, w.island) == (q != "battery") and MeshKit.fine == (q != "battery"), "rocks near the player are sculpted on " + q)
		check((w._relief > 0) == (q != "battery") and w._air.glow_enabled == (q != "battery"), "depth and bloom fit the quality " + q)
	Save.settings.quality = "balanced"
	w.set_quality("balanced")
	var lost: Array[String] = []
	for k in 12:
		w._spent = 0.0
		w._frames = 0
		for each in 3:
			w._keep_pace(0.6)
		for part: Array in [["depth", w._relief == 0], ["size", get_viewport().scaling_3d_scale <= 0.65], ["bloom", not w._air.glow_enabled], ["shadows", not w._sun.shadow_enabled]]:
			if part[1] and part[0] not in lost:
				lost.append(part[0])
	check(lost == ["depth", "size", "bloom", "shadows"], "a slow phone gives up depth, size, bloom and shadows in turn: %s" % [lost])
	Save.settings.quality = was
	w.set_quality(was)


## Steps, blows and bursts of light, which are made once and used again.
func _blows(w: World) -> void:
	Save.settings.reduced_motion = false
	var was := w.me
	w.me = w.atlas.bridges[0].reduce(func(a: Vector2, b: Vector2) -> Vector2: return (a + b) / 2)
	check(w.ground() in ["wood", "stone"], "a bridge is wood or stone")
	for i: int in w.atlas.plots:
		for c: Dictionary in w.atlas.plots[i].part("crossings"):
			check(w.atlas.plots[i].floor_at(w.atlas.plots[i].centre + (c.from + c.to) / 2) == ("wood" if c.get("flat", false) else "stone"), "a footbridge on %d sounds like what it is" % (i + 1))
	var heard := {}
	for i in Atlas.SPOTS.size():
		w.me = w.atlas.entry(i)
		heard[w.ground()] = true
	check(heard.keys().all(func(g: String) -> bool: return World.DUST.has(g)) and heard.has("snow") and heard.has("grass"), "the islands sound like their ground: %s" % [heard.keys()])
	w.me = was
	w.jolt(0.1)
	var least := 0.0
	var most := 0.0
	for k in 90:
		w._settle(1.0 / 60)
		least = minf(least, w._sag)
		most = maxf(most, w._sag)
	check(least < -0.03 and least > -0.2 and most < -least * 0.3 and w._sag == 0.0, "the camera gives once and is still again: %s to %s" % [least, most])
	for _k in 3:
		w.show_._sparkle(Vector3.ZERO, 10, 1.0)
	check(w.show_._lamps.size() == 3, "three bursts at once take three lamps")
	w.show_._lamps[1].finished.emit()
	w.show_._sparkle(Vector3.ZERO, 10, 1.0, [Color.RED, Color.BLUE])
	check(w.show_._lamps.size() == 3 and w.show_._lamps[1].color_initial_ramp != null, "one that has gone out is lit again")
	Save.settings.reduced_motion = true
