extends SceneTree
## Balance: real runs with the smart bot under candidate requirement curves.
func _init() -> void:
	var catalog: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/catalog.json"))
	var Run = load("res://core/run.gd")
	var SB = load("res://tests/smart_bot.gd")
	var curves := {
		"A_now": [600, 3000, 7000, 12000, 18000, 25000, 34000, 45000],
		"B": [400, 1200, 3000, 6000, 10000, 16000, 24000, 34000],
		"C": [300, 900, 2200, 4500, 8000, 13000, 20000, 30000],
	}
	var n := int(OS.get_environment("CURVE_RUNS")) if OS.get_environment("CURVE_RUNS") != "" else 16
	for name in curves:
		var antes := []
		var wins := 0
		for k in n:
			var x = Run.new_run(catalog, "CURVE%d" % k)
			x.req_table = curves[name]
			var steps := 0
			while SB.step(x) and steps < 6000 and not x.won:
				steps += 1
			if x.won:
				wins += 1
			antes.append(x.ante)
		antes.sort()
		print("CURVE %s wins=%d/%d median_ante=%d antes=%s" % [name, wins, n, antes[n / 2], antes])
	quit()
