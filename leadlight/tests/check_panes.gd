extends SceneTree
## Proves that every pane in a file has exactly one answer, and that it is the stored one.
## Run: godot --headless -s tests/check_panes.gd -- [file=data/levels.json] [from=7] [to=40] [part=0/4] [secs=30]


func _initialize() -> void:
	var o := {"file": "data/levels.json", "from": "1", "to": "40", "part": "0/1", "secs": "30"}
	for a in OS.get_cmdline_user_args():
		o[a.get_slice("=", 0)] = a.get_slice("=", 1)
	var part: PackedStringArray = o.part.split("/")
	var data: Array = JSON.parse_string(FileAccess.get_file_as_string(o.file if o.file.begins_with("/") else "res://" + o.file))
	var n := 0
	var bad := 0
	for k in data.size():
		var d: Dictionary = data[k]
		if k % int(part[1]) != int(part[0]) or int(d.island) < int(o.from) or int(d.island) > int(o.to):
			continue
		var p := Pane.from_dict(d)
		var why := ""
		if not Checker.problems(p, p.solution_cuts()).is_empty():
			why = "its answer breaks a rule"
		else:
			var s := Solver.new(p, int(o.secs) * 1000)
			var r := s.run()
			if r == Solver.Result.TOO_BIG:
				why = "no verdict in time"
			elif r != Solver.Result.UNIQUE:
				why = "%s answers" % ("no" if r == Solver.Result.NONE else "several")
			elif _cuts(p, s.solution) != p.solution_cuts():
				why = "another answer than the stored one"
		n += 1
		if why:
			bad += 1
			print("FAIL %s: %s" % [p.id, why])
	print("checked %d panes, %d bad" % [n, bad])
	quit(mini(bad, 1))


func _cuts(p: Pane, owner: PackedInt32Array) -> PackedByteArray:
	var out := PackedByteArray()
	for e in p.edges:
		out.append(int(owner[e.x] != owner[e.y]))
	return out
