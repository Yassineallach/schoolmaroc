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
	await _stream()
	print("world: %d passed, %d failed" % [passed, failed])
	DirAccess.remove_absolute(Save.path)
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


func _paths() -> void:
	var a := Atlas.new()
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
			var way := a.route(from, at + Vector2(0, 1.1))
			check(not way.is_empty() and way[-1].distance_to(at) < 2.2, id + " can be walked to")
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


## Islands drawn by hand: water and houses stop the player, stairs and footbridges carry them.
func _drawn() -> void:
	var a := Atlas.new()
	check(not a.plots.is_empty(), "there is an island drawn by hand")
	for i: int in a.plots:
		var plot: Plot = a.plots[i]
		var who: String = Isles.LIST[i].name
		a.stand_on(i, i + 1)
		check(plot.drawn.altars.size() == Levels.visible_ids(i).size() and plot.drawn.nooks.size() >= Levels.hidden_ids(i).size(), who + " has a place for every pane")
		for h: Dictionary in plot.drawn.houses:
			check(not a.can_stand(plot.centre + h.at), who + ": nobody walks through a house")
			check(a.island_at(plot.centre + h.at) == i, who + ": its houses stand on it")
		for s in plot.stream:
			var p := Vector2(s.x, s.y)
			check(plot._on_steps(p, 0.0) or not a.can_stand(p), who + ": nobody walks on water")
		for part: Array in [["stairs", "foot", "top"], ["crossings", "from", "to"]]:
			for s: Dictionary in plot.drawn[part[0]]:
				var from: Vector2 = plot.centre + s[part[1]]
				var to: Vector2 = plot.centre + s[part[2]]
				var last := a.height(from)
				for k in 21:
					var p := from.lerp(to, k / 20.0)
					check(a.can_stand(p), who + ": one can walk all along its " + part[0])
					check(absf(a.height(p) - last) < 0.2, who + ": no jumps on its " + part[0])
					last = a.height(p)
		check(is_equal_approx(a.sill(i), Atlas.SPOTS[i].h + plot.terraces[0].rise), who + ": the window stands on the terrace")


func _stream() -> void:
	var w: World = get_tree().root.get_node("Main").world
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
	check(w._bridges.size() < w._lands.size() + 1, "bridges go with their islands")
