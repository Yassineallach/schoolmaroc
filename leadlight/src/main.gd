extends Control
## Switches between the islands, a pane, the journal and the workshop.

var world: World
var hud: Hud
var _title: TitleScreen
var _page: Control  # whatever covers the world, or null
var _last_pane := ""


func _ready() -> void:
	theme = Kit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	world = World.new()
	add_child(world)
	hud = Hud.new(world)
	add_child(hud)
	world.pane_wanted.connect(open_pane)
	hud.next_wanted.connect(func() -> void: world.go_to(Levels.next_id()))
	hud.journal_wanted.connect(_open_journal)
	hud.workshop_wanted.connect(_open_workshop)
	hud.visible = false
	world.active = false
	_title = TitleScreen.new()
	add_child(_title)
	_title.begun.connect(_begin)


func _begin() -> void:
	_title.queue_free()
	_title = null
	if Save.solved.is_empty() and Save.boards.is_empty():
		_last_pane = Levels.next_id()
		world.stand_by(_last_pane)
		open_pane(_last_pane)
	else:
		_show_world()


func _cover(page: Control) -> void:
	if _page:
		remove_child(_page)
		_page.queue_free()
	_page = page
	hud.visible = false
	world.visible = false
	world.active = false
	get_viewport().disable_3d = true
	add_child(page)


func _show_world() -> void:
	if _page:
		remove_child(_page)
		_page.queue_free()
		_page = null
	get_viewport().disable_3d = false
	world.refresh()
	world.visible = true
	world.active = true
	hud.visible = true
	hud.refresh()
	_remember_place()
	var open := Levels.open_count()
	if open > Save.opened:
		Save.opened = open
		Save.write()
		world.reveal_bridge(open - 2)
		hud.say("The bridge to %s is open." % Levels.ISLANDS[open - 1].name, 5.0)


func open_pane(id: String) -> void:
	var p: Pane = Levels.panes[id]
	_last_pane = id
	if p.hidden:
		Save.found[id] = true
	_open_puzzle(p, Levels.ISLANDS[p.island].name, p.title, false)


func _open_puzzle(p: Pane, title: String, place: String, custom: bool) -> void:
	var s := PuzzleScreen.new()
	_cover(s)
	s.next_wanted.connect(open_pane)
	s.left.connect(func() -> void: _leave_page())
	s.open(p, title, place, custom)


func _open_journal() -> void:
	var j := Journal.new()
	_cover(j)
	j.left.connect(_leave_page)
	j.pane_wanted.connect(open_pane)


func _open_workshop() -> void:
	var w := Workshop.new()
	_cover(w)
	w.left.connect(_leave_page)
	w.edit_wanted.connect(_open_editor)
	w.play_wanted.connect(_play_custom)


func _open_editor(d: Dictionary) -> void:
	var e := Editor.new(d)
	_cover(e)
	e.left.connect(_leave_page)
	e.play_wanted.connect(_play_custom)


func _play_custom(d: Dictionary) -> void:
	var p := Pane.from_dict(d)
	_open_puzzle(p, p.title if p.title else "Untitled pane", "", true)


func _leave_page() -> void:
	if _page is Editor:
		if (_page as Editor).has_work():
			(_page as Editor).save_now()
		_open_workshop()
	elif _page is PuzzleScreen and (_page as PuzzleScreen).custom:
		_open_workshop()
	else:
		if _page is PuzzleScreen:
			world.stand_by(_last_pane)
		_show_world()


func _remember_place() -> void:
	Save.player = {"x": world.me.x, "y": world.me.y}


func _go_back() -> void:
	var sheets := get_tree().get_nodes_in_group("sheets")
	if not sheets.is_empty():
		(sheets[-1] as Sheet).close()
	elif _page:
		_leave_page()
	else:
		_remember_place()
		Save.write()
		get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE and (_page or not get_tree().get_nodes_in_group("sheets").is_empty()):
		_go_back()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and world.active:
		var id := world.nearest_altar()
		if id:
			open_pane(id)


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_WM_GO_BACK_REQUEST:
			_go_back.call_deferred()  # the tree is locked while it passes this on
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_CLOSE_REQUEST:
			if world:
				if _page is Editor and (_page as Editor).has_work():
					(_page as Editor).save_now()
				_remember_place()
				Save.write()
