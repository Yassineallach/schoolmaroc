extends Node
## Looks for racers that get thrown further than any obstacle should throw them.
## The hit-pause is on, because physics steps are much shorter while it lasts.
## godot --headless --fixed-fps 60 --path . res://tests/launch_test.tscn -- whirly 40 1

var main
var prev := {}
var seen := 0
var top_y := 0.0
var spikes := 0
var hot := {}
var pauses := 0
var beat := 0

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[2]) if a.size() > 2 else 1)
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().create_timer(1.0).timeout
	main.autoplay = true
	main.filming = a.size() < 4 or a[3] != "nopause"
	main.start_practice(a[0])
	main.intro_t = 0.05
	await get_tree().create_timer(0.3).timeout
	main.rnd.countdown = 0.3
	var end := Time.get_ticks_msec() + 45000
	while main.rnd and main.rnd.play_time < float(a[1]) and Time.get_ticks_msec() < end:
		await get_tree().physics_frame
		# many more pauses than a real round has
		if main.filming and int(main.rnd.play_time) != beat:
			beat = int(main.rnd.play_time)
			pauses += 1
			main.slow_motion(0.35 if beat % 4 == 0 else 0.05, 0.4 if beat % 4 == 0 else 0.1)
		for c in main.rnd.contestants if main.rnd else []:
			# a shot from a cannon is meant to be fast
			if c.hidden_out or c.ballistic or c.seat != null:
				continue
			var v: Vector3 = c.linear_velocity
			# falling into the water is fast too, only sideways and upwards count
			var thrown := Vector3(v.x, maxf(v.y, 0.0), v.z)
			# a single step of a hard hit is fine: the speed limit catches it in the next one
			hot[c.cid] = int(hot.get(c.cid, 0)) + 1 if thrown.length() > 28.0 else 0
			if hot[c.cid] > 0:
				spikes += 1
			top_y = maxf(top_y, c.global_position.y)
			if hot[c.cid] == 2:
				seen += 1
				if seen < 8:
					print("LAUNCH t=%.2f %s %s v=%s before=%s pos=%s time=%.2f ground=%s" % [main.rnd.play_time, "PLAYER" if c.is_player else "bot", c.state, v.snapped(Vector3.ONE * 0.1), prev.get(c.cid), c.global_position.snapped(Vector3.ONE * 0.1), Engine.time_scale, c.ground_collider])
			prev[c.cid] = v.snapped(Vector3.ONE * 0.1)
	print("LAUNCH TEST %s: %d launches, %d single-step spikes, highest point %.1f m, %d pauses, %.0f s played" % [a[0], seen, spikes, top_y, pauses, main.rnd.play_time if main.rnd else -1.0])
	get_tree().quit(1 if seen else 0)
