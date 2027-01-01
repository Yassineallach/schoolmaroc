extends Node3D
## Runs a race with 32 bots and prints where they fall, in steps of 5 m. Use it to find unfair spots.
## godot --headless --fixed-fps 60 --path . res://tests/falls_test.tscn -- teeter
func _ready() -> void:
	var id: String = OS.get_cmdline_user_args()[0]
	add_child(Fx.new())
	var l := []
	for i in 32:
		var c := Contestant.new()
		c.setup(i, "R%d" % i, G.random_look(), i == 0)
		c.persona = G.make_persona("normal")
		l.append(c)
	var r := Round.new()
	r.setup(id, l, 20, false, null, true)
	add_child(r)
	r.build()
	r.start_countdown()
	r.countdown = 0.05
	var at := {}
	var last := {}
	var ground := {}
	while r.phase != "over" and r.play_time < 120.0:
		await get_tree().physics_frame
		for c in l:
			if c.grounded:
				ground[c.cid] = c.global_position
			if c.stats.falls != last.get(c.cid, 0):
				last[c.cid] = c.stats.falls
				var g: Vector3 = ground.get(c.cid, Vector3.ZERO)
				var key := int(snappedf(g.z, 5.0))
				at[key] = at.get(key, 0) + 1
	var keys := at.keys()
	keys.sort()
	keys.reverse()
	print("FALLS %s over=%.0f total=%d  %s" % [id, r.play_time, l.map(func(c): return c.stats.falls).reduce(func(a, b): return a + b), " ".join(keys.map(func(k): return "z%d:%d" % [k, at[k]]))])
	get_tree().quit()
