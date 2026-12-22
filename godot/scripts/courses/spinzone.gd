extends Course
## Survival: a round platform with a low bar to jump and a high bar that punishes jumping.

static func low(t: float) -> float:
	return 1.0 * t + 0.0065 * t * t

static func high(t: float) -> float:
	return 0.78 * t + 0.0048 * t * t + PI / 2

func _init() -> void:
	mode = "survival"
	kill_y = -6.0
	sea_y = -10.0
	duration = 100.0
	custom_ai = true
	freeze_until_go = true
	flyover = [Vector3(0, 26, 34), Vector3(26, 14, 0), Vector3(0, 10, -24), Vector3(-20, 8, 0), Vector3(0, 10, 20)]

func build(k: Kit, _round) -> void:
	k.cyl_plat(Vector3(0, -0.5, 0), 15.0, 1.0, Color("d8ecff"), Color.WHITE, Mats.BLUE, 48)
	for i in 3:
		k.floor_ring(Vector3(0, 0.01, 0), 4.0 + i * 4.5, 1.1, [Color("c9b6ff"), Color("a8d8ff"), Color("ffc1dd")][i])
	k.sweeper(Vector3.ZERO, 15.0, 0.55, low, 1.0, 0.0, 1, 0.38, Mats.RED, 4.5, true, false, true, 3.6)
	k.sweeper(Vector3.ZERO, 15.0, 2.5, high, 1.0, 0.0, 1, 0.5, Mats.HOT, 5.5, false, true, false)
	k.pillar(Vector3.ZERO, 4.0, -1, -22, Mats.BLUE)
	k.bleachers(Vector3(0, -2, -22), 0.0, 20)
	k.bleachers(Vector3(0, -2, 22), PI, 20)
	var cols := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0"), Color("3ccf7a")]
	for i in 8:
		var a := TAU * i / 8.0
		k.balloon(Vector3(cos(a) * 19, 7 + i % 2, sin(a) * 19), cols[i % 4])
	finish_area = {"x": [-8.0, 8.0], "z": [-8.0, 8.0]}

func spawns(n: int) -> Array:
	return Course.ring_spawns(n, 1.2, 11.0)

func bot_think(b, _dt: float, t: float, think: bool) -> Vector2:
	var c: Contestant = b.c
	var p := c.global_position
	if think:
		b.retarget_t -= 0.1
		var r := Vector2(p.x, p.z).length()
		if not (b.target is Vector2) or b.retarget_t <= 0.0 or r > 12.5 or r < 2.5:
			# stay near the current side so paths do not cross the slow, crowded centre
			var a := atan2(p.z, p.x) + randf_range(-1.0, 1.0)
			var rr: float = 4.0 + randf() * (9.0 - b.p.caution)
			b.target = Vector2(cos(a) * rr, sin(a) * rr)
			b.retarget_t = 1.5 + randf() * 3.0
		var hv := Vector2(c.linear_velocity.x, c.linear_velocity.z)
		var hz: Dictionary = b.hazard_check(p, hv.normalized() if hv.length() > 0.3 else Vector2.ZERO, hv.length(), t)
		if hz.t >= 0.0 and hz.jumpable and c.grounded:
			var window: float = 0.24 + (randf() - 0.5) * (1.0 - b.p.skill) * 0.4
			if hz.t <= maxf(0.1, window) and not b.high_threat(p, t) and randf() > b.p.mistake * 0.6:
				b.jump()
	if not (b.target is Vector2):
		return Vector2.ZERO
	var d: Vector2 = b.target - Vector2(p.x, p.z)
	if d.length() < 0.8:
		return Vector2.ZERO
	return d.normalized() * 0.55
