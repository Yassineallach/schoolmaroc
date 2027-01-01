extends Control
## Switches between the islands, a pane, the journal and the workshop.

var world: World
var hud: Hud
var _title: TitleScreen
var _page: Control  # whatever covers the world, or null
var _last_pane := ""
var _window_back := Callable()  # where the window view returns to
var _won: Array[String] = []  # solved since the islands were last seen
var _diving := ""  # the pane that the camera is on its way to
var _coming: PuzzleScreen  # its page, laid out but not in sight yet
var _entry: Tween
var _leaving: Control  # the page before, while it fades
var _names: Array[String] = []  # found in the lead of hidden panes, not told yet
var _ending: Ending  # while the ferry comes home
var _swallow := false  # the finger that cut the dive short does not also paint


func _ready() -> void:
	_speak()
	theme = Kit.theme()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	world = World.new()
	add_child(world)
	world.pane_wanted.connect(_dive_to)
	world.show_.landed.connect(_on_landed)
	world.show_.told.connect(func(text: String) -> void: hud.say(text, 5.0))
	world.show_.ended.connect(_tell_story, CONNECT_DEFERRED)
	world.window_wanted.connect(func(i: int) -> void: _open_window(i, _show_world))
	world.active = false
	_make_hud()
	_make_title()
	Save.settings_changed.connect(_apply_quality)
	Save.look_changed.connect(_change_look, CONNECT_DEFERRED)
	_apply_quality()
	Reader.enter.call_deferred(_title)


func _speak() -> void:
	Words.speak(Save.settings.language)
	Kit.dress()
	Levels.name_panes()
	Reader.change_voice()


func _make_hud() -> void:
	hud = Hud.new(world)
	hud.visible = false
	add_child(hud)
	hud.next_wanted.connect(func() -> void: world.go_to(Levels.next_id()))
	hud.journal_wanted.connect(_open_journal)
	hud.workshop_wanted.connect(_open_workshop)
	hud.card.shown.connect(_heard)


func _make_title() -> void:
	_title = TitleScreen.new()
	add_child(_title)
	_title.begun.connect(_begin)
	_title.workshop_wanted.connect(func() -> void:
		_drop_title()
		_open_workshop())


func _drop_title() -> void:
	world.beside = false
	_fade_out(_title)
	_title = null


func _apply_quality() -> void:
	world.set_quality(Save.settings.quality)
	Engine.max_fps = int(Save.settings.frame_rate)


## Builds what is on screen again with the new text size, hand or contrast. A pane keeps
## its undo history, and the settings stay open where they were.
func _change_look() -> void:
	if Words.tongue != Save.settings.language:
		_speak()
	theme = Kit.theme()
	var at := -1
	for s: Sheet in get_tree().get_nodes_in_group("sheets"):
		if s.has_meta("settings"):
			at = s.scrolled()
		s.remove_from_group("sheets")
		s.queue_free()
	var shown := hud.visible
	remove_child(hud)
	hud.queue_free()
	_make_hud()
	hud.visible = shown
	if _title:
		remove_child(_title)
		_title.queue_free()
		_make_title()
	elif _page is PuzzleScreen:
		var old := _page as PuzzleScreen
		var title := old.heading if old.custom else Levels.island_name(old.pane.island)
		_open_puzzle(old.pane, title, old.pane.title, old.custom, old.state)
	if at >= 0:
		SettingsSheet.open(self, at, true)


## After progress was replaced or cleared.
func start_again() -> void:
	get_viewport().disable_3d = false
	get_tree().reload_current_scene()


func _begin() -> void:
	_drop_title()
	if Save.told > 0:
		_set_out()
	else:
		_show_letter(_set_out)


## The letter that starts the story. Whoever began to play before there was one finds the older notes in the journal.
func _show_letter(then: Callable) -> void:
	var s := Sheet.open(self, Story.TITLE, 860)
	for l in Story.LETTER:
		s.body.add_child(Kit.paragraph(l, 34))
	var go := Kit.button("Continue", "main")
	go.set_meta("first", true)
	go.pressed.connect(s.close)
	s.body.add_child(go)
	s.closed.connect(func() -> void:
		_heard(1 if Story.reached() == 0 else Story.FIRST_NOTE + mini(Story.reached(), Story.NOTES.size() - 1))
		then.call())


func _heard(told: int) -> void:
	Save.told = maxi(Save.told, told)
	Save.write_soon()


func _set_out() -> void:
	if Save.solved.is_empty() and Save.boards.is_empty():
		_last_pane = Levels.next_id()
		world.stand_by(_last_pane)
		open_pane(_last_pane)
	else:
		_show_world()


## What is left behind fades and takes no more touches.
func _fade_out(page: Control) -> void:
	page.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	page.process_mode = Node.PROCESS_MODE_DISABLED
	page.accessibility_name = ""
	if Motion.still():
		page.queue_free()
		return
	var t := create_tween()
	Motion.add(t, "page", func(k: float) -> void:
		page.modulate.a = 1.0 - k
		if page is PuzzleScreen:
			_follow(page, 0.0))
	t.tween_callback(page.queue_free)


## The next page fades in over the last one, whose pane slides off the bench meanwhile.
func _set_aside(page: Control) -> void:
	page.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	page.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_DISABLED
	page.process_mode = Node.PROCESS_MODE_DISABLED
	_leaving = page


func _drop_last() -> void:
	if _leaving:
		_leaving.queue_free()
		_leaving = null


## The islands stay in sight until the page has faded in.
func _cover(page: Control, dived := false) -> void:
	world.show_.skip()
	world.steady = false
	_stop_entry()
	if _page and not Motion.still():
		_set_aside(_page)
	elif _page:
		remove_child(_page)
		_page.queue_free()
	_page = page
	hud.visible = false
	world.active = false
	Sound.outside(page is WindowView)
	if not page.is_inside_tree():
		add_child(page)
	if not Motion.still():
		var last := _leaving as PuzzleScreen
		_entry = Motion.play(page, "page", func(k: float) -> void:
			page.modulate.a = k
			if dived:
				_follow(page, k)
			if last:
				last.board.offset_transform_position.x = -160.0 * k)
	if _entry:
		_entry.tween_callback(func() -> void:
			_drop_last()
			_rest_world())
	else:
		_rest_world()
	if not page is PuzzleScreen:
		Reader.enter(page)


## The pane on the bench keeps to the one on the altar as long as the camera moves.
func _follow(page: PuzzleScreen, k: float) -> void:
	var board := page.board
	if k >= 1.0:
		board.lie_at(board.board_rect().get_center(), board.cell_size())
		return
	var spot := world.pane_spot()
	board.lie_at(spot[0] - board.global_position, spot[1])


func _rest_world() -> void:
	world.rest()
	world.end_dive()
	get_viewport().disable_3d = true


func _stop_entry() -> void:
	_diving = ""
	if _coming:
		_coming.queue_free()
		_coming = null
	_drop_last()
	if _entry:
		_entry.kill()
		_entry = null


## The camera goes down until the pane on the altar is as large as on the bench, which fades
## in round it over the end of the way.
func _dive_to(id: String) -> void:
	if _diving:
		return
	_stop_entry()
	if Motion.still():
		open_pane(id)
		return
	world.active = false
	hud.visible = false
	_coming = _ready_page(Levels.pane(id), false, Levels.island_name(Levels.panes[id].island), Levels.panes[id].title)
	_coming.modulate.a = 0.0
	_coming.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	_diving = id
	# Building the page makes one long frame, and the camera must not skip that part of its way.
	for _i in 2:
		await get_tree().process_frame
		if _diving != id:
			return
	world.dive(id, true, _aim_at(_coming.board))
	Sound.play("swoop")
	_entry = create_tween()
	_entry.tween_interval(Motion.secs("dive") - Motion.secs("page") * 0.6)
	_entry.tween_callback(open_pane.bind(id))


func _aim_at(board: BoardView) -> Callable:
	var last: Array = []
	var held: WeakRef = weakref(board)  # on the way back the page goes first
	return func() -> Array:
		var b: BoardView = held.get_ref()
		if b:
			last.assign([b.global_position + b.board_rect().get_center(), b.cell_size()])
		return last


func _on_landed(id: String) -> void:
	hud.in_flight.erase(id)
	hud.land(id, world.show_.is_hurried())


## Any touch or key ends what is only there to be watched, and still counts. On the way
## down to a pane there is nothing to touch yet, so it opens the pane at once.
func _input(event: InputEvent) -> void:
	var pointer := event is InputEventMouse or event is InputEventScreenTouch or event is InputEventScreenDrag
	if pointer:
		Feel.by_mouse = event is InputEventMouse and event.device != InputEvent.DEVICE_ID_EMULATION
	if _swallow and pointer:
		get_viewport().set_input_as_handled()
		if event is InputEventMouseButton and not event.pressed:
			_let_go.call_deferred()
		return
	if event is InputEventMouseButton and not event.pressed:
		world.let_go.call_deferred()
	if not event.is_pressed() or event.is_echo():
		return
	if _diving:
		_swallow = pointer
		get_viewport().set_input_as_handled()
		open_pane(_diving)
	elif pointer:
		world.hurry()
		hud.hurry()
	else:
		world.show_.skip()


func _let_go() -> void:
	_swallow = false


func _show_world() -> void:
	_stop_entry()
	if _page:
		_fade_out(_page)
		_page = null
	get_viewport().disable_3d = false
	var here := world.island
	var won: Array[String] = _won.filter(func(id: String) -> bool: return Levels.panes[id].island == here)
	_won.clear()
	var stage := Levels.stage(here)
	if stage == Levels.stage(here, won):
		stage = 0
	var open := Levels.open_count()
	var opening := open - 1 if open > Save.opened else -1
	world.need(here)
	if opening >= 0:
		Save.opened = open
		if opening == here + 1:
			world.need(opening)
	var finale := Levels.next_id() == "" and won.any(func(id: String) -> bool: return not Levels.panes[id].hidden)
	world.refresh(won, here if stage == 1 else -1, opening if opening == here + 1 else -1)
	world.wake()
	world.active = true
	hud.in_flight = won.duplicate()
	hud.visible = true
	hud.refresh()
	Sound.outside(true)
	Reader.enter(hud, Words.sentences([hud._place.text, hud._count.text]))
	_remember_place()
	if opening >= 0:
		Save.write()
	world.show_.play(here, won, stage, opening if opening == here + 1 else -1, finale)
	_names.append_array(won.map(Story.name_in).filter(func(n: String) -> bool: return n != ""))
	if not world.show_.busy():
		_tell_story()
	if opening >= 0 and opening != here + 1:
		hud.say(Words.fill("The bridge to {island} is open.", {"island": Levels.island_name(opening)}), 5.0)


## What the islanders have to say by now. Under a page or in a dive it waits for the next visit.
func _tell_story() -> void:
	if _page or _title or _diving or _ending or not world.active or world.show_.busy() or get_tree().get_nodes_in_group("sheets").any(func(s: Node) -> bool: return s.get_parent() == self):
		return
	if Save.told < 1:
		_show_letter(_tell_story)
		return
	if Story.ends():
		_come_home()
		return
	var pages := Story.due()
	for n in _names:
		pages.append({"title": "Scratched into the lead", "text": n})
	_names.clear()
	hud.tell(pages)


## The ending. Afterwards the hero stands on the last island, and the ferry stays.
func _come_home() -> void:
	if world.island != Levels.ISLANDS.size() - 1:
		world.visit(Levels.ISLANDS.size() - 1)
	world.active = false
	hud.visible = false
	_ending = Ending.new(world)
	add_child(_ending)
	_ending.done.connect(func() -> void:
		_ending = null
		var first := not Story.ended()
		_heard(Story.FIRST_NOTE + Story.NOTES.size())
		world.active = true
		hud.visible = true
		hud.refresh()
		if first:
			hud.tell([Story.note(Story.NOTES.size() - 1)] as Array[Dictionary]))


func _open_letters() -> void:
	Letters.open(self, func() -> void:
		_show_world()
		_come_home())


func open_pane(id: String) -> void:
	var p := Levels.pane(id)
	_last_pane = id
	if p.hidden:
		Save.found[id] = true
	_open_puzzle(p, Levels.island_name(p.island), p.title, false)


func _open_puzzle(p: Pane, title: String, place: String, custom: bool, kept: BoardState = null) -> void:
	var dived := _coming != null and _coming.pane == p
	var s := _coming if dived else _ready_page(p, custom, title, place, kept)
	if dived:
		_coming = null
	s.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	var followed := dived and world.dives_to(p.id)  # a second tap can come before the camera starts
	_cover(s, followed)
	s.solved.connect(func(id: String) -> void:
		if not custom:
			_won.append(id)
			Ads.round_done())
	s.next_wanted.connect(func(id: String) -> void: _past_results(open_pane.bind(id)))
	s.left.connect(func() -> void: _leave_page())
	s.enter(kept == null, followed)
	if kept == null:
		var rules := p.active_types().map(func(t: String) -> String: return RuleBook.describe(t, p.rule(t)))
		Reader.enter(s, Words.sentences([title, Levels.pane_text(p.id) if not custom else Words.fill("Number {number}", {"number": p.number()})] + rules))


## Builds the page of a pane, with the island that lies round it.
func _ready_page(p: Pane, custom: bool, title := "", place := "", kept: BoardState = null) -> PuzzleScreen:
	var s := PuzzleScreen.new()
	add_child(s)
	s.open(p, title, place, custom, kept)
	s.look_out(world.picture("" if custom else p.id, s), Isles.sky(world.island if custom else p.island))
	return s


func _open_journal() -> void:
	var j := Journal.new(world.island)
	_cover(j)
	j.visit_wanted.connect(func(i: int) -> void:
		world.visit(i)
		_show_world())
	j.left.connect(_leave_page)
	j.pane_wanted.connect(open_pane)
	j.letters_wanted.connect(_open_letters)
	j.window_wanted.connect(func(i: int) -> void: _open_window(i, _open_journal))


func _open_window(i: int, back: Callable) -> void:
	_window_back = back
	var w := WindowView.new(i)
	_cover(w)
	w.left.connect(_leave_page)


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
	_open_puzzle(p, p.title if p.title else Words.of("Untitled pane"), "", true)


## Leaves the results of a pane restored just now, after an ad where one is due.
func _past_results(go: Callable) -> void:
	var page := _page as PuzzleScreen
	if page == null or not page.fresh:
		go.call()
		return
	page.fresh = false
	var id := page.pane.id
	if Story.reached() == Story.NOTES.size() and not Story.ended():
		go.call()  # nothing comes between the last pane and the ending
		return
	var finished := page._new_stage and not page.pane.hidden
	Ads.interstitial("island_done" if finished else "after_pane", Levels.stage(0, [id]) == 0, go)


func _leave_page() -> void:
	_past_results(_leave)


func _leave() -> void:
	if _page is WindowView:
		_window_back.call()
	elif _page is Editor:
		if (_page as Editor).has_work():
			(_page as Editor).save_now()
		_open_workshop()
	elif _page is PuzzleScreen and (_page as PuzzleScreen).custom:
		_open_workshop()
	else:
		var page := _page as PuzzleScreen
		if page:
			world.stand_by(_last_pane)
		_show_world()
		if page:
			world.dive(_last_pane, false, _aim_at(page.board))


func _remember_place() -> void:
	Save.player = {"x": world.me.x, "y": world.me.y}


func _go_back() -> void:
	if Ads.is_showing():
		return
	var sheets := get_tree().get_nodes_in_group("sheets")
	if not sheets.is_empty():
		(sheets[-1] as Sheet).close()
	elif _page:
		_leave_page()
	elif _ending:
		_ending.next()
	elif _diving:
		pass  # on the way to a pane there is nothing to leave yet
	else:
		_remember_place()
		Save.write()
		get_tree().quit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE and (_page or _ending or not get_tree().get_nodes_in_group("sheets").is_empty()):
		_go_back()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER] and world.active and get_tree().get_nodes_in_group("sheets").is_empty():
		var id := world.nearest_altar()
		if id:
			_dive_to(id)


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
