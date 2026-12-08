extends Course
## Survival: two layers of crumbling hexagons. The last ones standing qualify.

var arena: HexArena

func _init() -> void:
	mode = "survival"
	kill_y = -21.0
	sea_y = -25.0
	duration = 150.0
	custom_ai = true
	flyover = [Vector3(0, 30, 40), Vector3(30, 18, 0), Vector3(0, 14, -30), Vector3(-24, 10, 0), Vector3(0, 12, 22)]

func build(k: Kit, _round) -> void:
	arena = HexArena.new(k, [0.0, -7.0, -14.0], 9, [Color("ffb84d"), Color("7c9cff"), Color("6fe0a8")], 1.1)
	k.bleachers(Vector3(0, -2, -34), 0.0, 22)
	k.bleachers(Vector3(0, -2, 34), PI, 22)
	var cols := [Color("ff6fae"), Color("ffd23f"), Color("4cc9f0")]
	for i in 6:
		var a := TAU * i / 6.0
		k.balloon(Vector3(cos(a) * 32, 8, sin(a) * 32), cols[i % 3])
	finish_area = {"x": [-6.0, 6.0], "z": [-6.0, 6.0]}

func spawns(n: int) -> Array:
	return Course.ring_spawns(n, 1.4, 14.0)

func on_tile(tile, _c) -> void:
	arena.touch(tile)

func update(_t: float, dt: float, _round) -> void:
	arena.update(dt)

func bot_think(b, dt: float, t: float, think: bool) -> Vector2:
	return arena.bot_think(b, dt, t, think)
