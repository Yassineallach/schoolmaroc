extends Node
## Save files that are damaged, half written, from long ago or from the future: the game starts and every screen opens.
##   godot --headless --fixed-fps 60 --path . res://tests/saves_test.tscn
const BROKEN := {
	"empty": "",
	"cut off": "{\"name\":\"You\",\"look\":{\"upper\":\"or",
	"not an object": "[1,2,3]",
	"wrong kinds": "{\"name\":7,\"look\":5,\"progress\":[],\"settings\":\"x\",\"goals\":1,\"league\":null,\"layouts\":false,\"fresh\":\"a\"}",
	"wrong kinds inside": "{\"name\":null,\"look\":{\"skin\":4,\"hat\":null,\"upper\":[],\"pattern\":true},\"progress\":{\"xp\":\"many\",\"level\":null,\"wins\":[],\"shows\":\"3\",\"rounds_qualified\":{}},\"settings\":{\"music\":\"loud\",\"quality\":4,\"keys\":[1],\"sensitivity\":null,\"difficulty\":2,\"qualify\":false,\"control_size\":\"big\"},\"goals\":{\"daily\":3},\"league\":{\"stars\":\"x\",\"cup\":5,\"last\":[]},\"layouts\":{\"whirly\":\"x\",\"teeter\":[9,\"a\"]},\"fresh\":[1,null,{}]}",
	"things that do not exist": "{\"name\":\"A name that is much longer than any name that fits on a button anywhere\",\"look\":{\"skin\":\"dragon\",\"hat\":\"crown9\",\"accessory\":\"nope\",\"upper\":\"octarine\",\"lower\":\"x\",\"pattern\":\"zz\",\"pattern_color\":\"yy\",\"suit\":\"q\",\"cheer\":\"Moonwalk\",\"emote1\":\"Fly\",\"emote2\":\"\",\"emote3\":\"x\",\"emote4\":\"y\"},\"progress\":{\"xp\":-50,\"level\":0,\"wins\":-1,\"shows\":5,\"rounds_qualified\":3},\"fresh\":[\"nothing\"]}",
	"enormous": "{\"look\":{\"skin\":\"classic\"},\"progress\":{\"xp\":1e12,\"level\":99999,\"wins\":1e9,\"shows\":1e9,\"rounds_qualified\":1e9}}",
}
var bad := 0

func _ready() -> void:
	var clean: Dictionary = G.data.duplicate(true)
	var only := OS.get_cmdline_user_args()
	for what in BROKEN:
		if not only.is_empty() and not what in only:
			continue
		print("CASE  ", what)
		G.data = clean.duplicate(true)
		for end in ["", ".old", ".new"]:
			if FileAccess.file_exists(G.SAVE_PATH + end):
				DirAccess.remove_absolute(G.SAVE_PATH + end)
		var f := FileAccess.open(G.SAVE_PATH, FileAccess.WRITE)
		f.store_string(BROKEN[what])
		f.close()
		G.load_save()
		var main = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		for i in 400:
			await get_tree().process_frame
			if main.state == "menu":
				break
		var ok: bool = main.state == "menu"
		for n in ["menu", "goals", "shows", "practice", "settings", "keys", "league", "cabinet"]:
			main.ui.show_screen(n)
			await get_tree().process_frame
		main.open_customize()
		await get_tree().process_frame
		main.close_customize()
		main.start_show("classic")
		main.intro_t = 0.05
		for i in 30:
			await get_tree().process_frame
		ok = ok and main.state == "round"
		main.rnd.start_countdown()
		for i in 30:
			await get_tree().process_frame
		main.rnd.phase = "play"
		main.rnd.qualify(main.player)
		main.rnd.end()
		for i in 260:
			await get_tree().process_frame
			if main.state == "results":
				break
		ok = ok and main.state == "results"
		main.show.out = true
		main.to_rewards()
		for i in 5:
			await get_tree().process_frame
		ok = ok and main.state == "rewards"
		G.write_save()
		ok = ok and G._read(G.SAVE_PATH) != null
		print("%s  %s" % ["ok  " if ok else "FAIL", what])
		bad += 0 if ok else 1
		main.to_menu()
		main.free()
		await get_tree().process_frame
	G.data = clean
	G.write_save()
	print("SAVES ", "PASS" if bad == 0 else "FAIL %d" % bad)
	get_tree().quit(1 if bad else 0)
