extends Course
## Final survival: three crumbling floors and a sweeping bar on top. Last one standing wins.

var arena: HexArena
var auto_t := 0.0

func _init() -> void:
	mode = "survival"
	kill_y = -22.0
	sea_y = -26.0
	duration = 240.0
	custom_ai = true
	freeze_until_go = true
	flyover = [Vector3(0, 30, 34), Vector3(26, 12, 0), Vector3(0, 4, -24), Vector3(-20, 6, 0), Vector3(0, 10, 18)]

func build(k: Kit, _round) -> void:
	arena = HexArena.new(k, [{"y": 0.0, "color": Color("ff7ab8")}, {"y": -7.0, "color": Color("ffd23f")}, {"y": -14.0, "color": Color("5fd4ff")}], 6, 0.6)
	k.sweeper(Vector3(0, 0.4, 0), 14.0, 0.55, func(t: float) -> float: return 0.9 * t + 0.004 * t * t, 1.0, 0.0, 1, 0.38, Mats.ORANGE, 6.5, true, false, true, 2.2)
	var cols := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0")]
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 24, 6, sin(a) * 24), cols[i % 3])
	finish_area = {"x": [-4.0, 4.0], "z": [-4.0, 4.0]}

func spawns(n: int) -> Array:
	return Course.ring_spawns(n, 1.4, 7.5)

func on_tile(tile, _c) -> void:
	arena.touch(tile)

func update(_t: float, dt: float, rnd) -> void:
	arena.update(dt)
	if rnd.phase == "play" and rnd.play_time > 30.0:
		auto_t -= dt
		if auto_t <= 0.0:
			auto_t = maxf(0.25, 1.2 - (rnd.play_time - 30.0) * 0.01)
			var tile = arena.random_idle_on_top()
			if tile:
				arena.touch(tile)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	var r := arena.bot_think(b, dt, t, think)
	if think:
		var p: Vector3 = b.c.global_position
		var hz: Dictionary = b.hazard_check(p, r.normalized() if r.length() > 0.01 else Vector2.ZERO, 5.0, t)
		if hz.t >= 0.0 and hz.jumpable and hz.t < 0.3 and b.c.grounded and randf() > b.p.mistake:
			b.jump()
	return r
