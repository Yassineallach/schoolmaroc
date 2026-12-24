extends Node3D
## 32 computer players race every layout of the races: enough of them have to get home in time, and no single place
## may throw so many into the water that the race turns into waiting.
##   godot --headless --fixed-fps 60 --path . res://tests/layouts_test.tscn -- [round[:layout] ...] [v]
## With "v" it also prints where they fell, ten metres at a time.
const PLACES := 20
const LATEST := 80.0            # seconds until the last place is taken
const FALLS := 4.0              # falls for each racer on average

var fails := 0

func _ready() -> void:
	var ids: Array = Array(OS.get_cmdline_user_args())
	var verbose := ids.has("v")
	ids.erase("v")
	if ids.is_empty():
		ids = Courses.RACES.duplicate()
	add_child(Fx.new())
	for id: String in ids:
		for one in ([id] if ":" in id else range(Courses.LAYOUTS[id].size()).map(func(i): return "%s:%d" % [id, i])):
			await race(one, verbose)
	print("LAYOUTS ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit(1 if fails else 0)

func race(id: String, verbose: bool) -> void:
	seed(int(OS.get_environment("SEED")) if OS.has_environment("SEED") else 8)
	var l := []
	for i in 32:
		var c := Contestant.new()
		c.setup(i, "R%d" % i, G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		l.append(c)
	var r := Round.new()
	r.setup(id, l, PLACES, false, null, true)
	add_child(r)
	r.build()
	r.start_countdown()
	r.countdown = 0.05
	var last := {}
	var count := {}
	var where := {}
	var first := 0.0
	while r.phase != "over" and r.play_time < LATEST + 10.0:
		await get_tree().physics_frame
		if first == 0.0 and not r.qualified.is_empty():
			first = r.play_time
		for c in l:
			if c.grounded:
				last[c] = c.global_position.z
			if c.stats.falls > count.get(c, 0):
				count[c] = c.stats.falls
				var bin := int(last.get(c, 0.0) / -10.0)
				where[bin] = where.get(bin, 0) + 1
	var falls := 0
	var knocks := 0
	for c in l:
		falls += c.stats.falls
		knocks += c.stats.knocks
	var ok: bool = r.qualified.size() >= PLACES and r.play_time <= LATEST and falls / 32.0 <= FALLS
	if not ok:
		fails += 1
	var bins := where.keys()
	bins.sort()
	print("%s %-13s %-15s home %2d, first %4.1f s, last %4.1f s, falls %.1f, knocks %.1f, %d m" % ["ok  " if ok else "FAIL", id, Courses.layout_name(id, r.course.layout), r.qualified.size(), first, r.play_time, falls / 32.0, knocks / 32.0, -r.course.finish_z])
	if verbose:
		print("     falls at " + ", ".join(bins.map(func(b): return "%d m: %d" % [b * 10, where[b]])))
		var rest := l.filter(func(c): return c.status != "qualified").map(func(c): return snappedi(int(-c.global_position.z), 5))
		rest.sort()
		print("     the others at %s m" % str(rest))
	r.queue_free()
	await get_tree().process_frame
