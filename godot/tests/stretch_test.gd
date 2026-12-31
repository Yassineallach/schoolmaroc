extends Node3D
## Runs 32 computer players over one stretch at a time and prints how long it takes them, how often they fall and where they hang.
##   godot --headless --fixed-fps 60 --path . res://tests/stretch_test.tscn -- mills traffic lifts ...
## With "look=<folder>" it takes a picture of each one instead (needs a screen).

class Bench extends Course:
	var what := ""
	func arrange() -> void:
		mode = "race"
		time_limit = 90.0
	func build(k: Kit, _round) -> void:
		var tr := Track.new(k, self)
		(Stretch as Script).call(what, tr)
		tr.finish()

var fails := 0
var folder := ""
var stage: Stage

func _ready() -> void:
	add_child(Fx.new())
	var ids := Array(OS.get_cmdline_user_args())
	if not ids.is_empty() and ids[0].begins_with("look="):
		folder = ids.pop_front().trim_prefix("look=")
	if ids.is_empty():
		ids = ["mills", "traffic", "lifts", "wave", "balls", "slalom", "turnstiles", "belts", "discs", "hammers"]
	for id in ids:
		await _try(id)
	print("STRETCH ", "PASS" if fails == 0 else "FAIL %d" % fails)
	get_tree().quit(fails)

func _try(id: String) -> void:
	seed(5)
	var list := []
	var names := G.random_names(32)
	for i in 32:
		var c := Contestant.new()
		c.setup(i, names[i], G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		list.append(c)
	var rnd := Round.new()
	if folder != "" and stage == null:
		stage = Stage.new()
		add_child(stage)
		stage.set_mood("day")
	rnd.setup("whirly", list, 32, false, stage, true)
	var b := Bench.new()
	b.what = id
	b.arrange()
	rnd.course = b
	rnd.target = 32
	add_child(rnd)
	rnd.build()
	rnd.start_countdown()
	rnd.countdown = 0.05
	var t := 0.0
	var times := []
	if folder != "":
		var cam := Camera3D.new()
		add_child(cam)
		cam.fov = 58.0
		cam.look_at_from_position(Vector3(12, 11, -9), Vector3(-1, 0.5, -34))
		cam.make_current()
		RenderingServer.render_loop_enabled = false          # drawing is what takes long
		for i in 230:
			await get_tree().physics_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, id])
		rnd.queue_free()
		cam.queue_free()
		return
	while t < 80.0 and rnd.qualified.size() < 32:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		while times.size() < rnd.qualified.size():
			times.append(t)
	var falls := 0
	var hits := 0
	var hang := {}
	for c in list:
		falls += c.stats.falls
		hits += c.stats.knocks
		if c.status == "active":
			var at := int(c.global_position.z / 4.0) * 4
			hang[at] = hang.get(at, 0) + 1
	var at := func(n: int) -> float: return times[n - 1] if times.size() >= n else INF
	var good: bool = at.call(28) < 70.0
	fails += 0 if good else 1
	print("%s  %-11s %3.0f m  first %4.1f  10th %4.1f  20th %4.1f  28th %4.1f  falls %.1f  hits %.1f  left %s" % ["ok  " if good else "FAIL", id, absf(b.finish_z), at.call(1), at.call(10), at.call(20), at.call(28), falls / 32.0, hits / 32.0, hang])
	rnd.queue_free()
	await get_tree().physics_frame
