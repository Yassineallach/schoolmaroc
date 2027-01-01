class_name TouchControls
extends Control
## Floating joystick (left), jump / dive / grab buttons (right), drag anywhere else to turn the camera.
## Keyboard (keys can be changed in the settings) and gamepad work too; drag with the mouse to look.

signal camera_drag(delta: Vector2)

var move := Vector2.ZERO
var jump := false
var jump_held := false
var dive := false
var grab := false
var emote := 0               # 1..4: one of the player's own moves was picked
var wheel_t := 0.0           # how much longer the four moves stay open
var icons: Array = []
var enabled := true

var fingers := {}             # every finger on the glass: [where it came down, where it is now]
var stick_touch := -1
var stick_base := Vector2.ZERO
var stick_pos := Vector2.ZERO
var cam_touches := {}
var btn_touches := {}
var buttons := {}
var radius := 80.0
var scale_k := 1.0
var lefty := false
var show_touch := true
var pad := false             # the gamepad was used last, not the keyboard
var hint := ""               # the introduction lights this one up: jump, dive, grab or stick
var known: Array = []        # and only shows what the player has learned already; empty: everything
var hint_t := 0.0
var base_tex: Texture2D
var knob_tex: Texture2D

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full(self)
	show_touch = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")
	base_tex = _ring_tex(256)
	knob_tex = UIKit._circle_tex(120, Color(1, 1, 1, 0.92), UIKit.INK)
	for b in [["jump", "JUMP", UIKit.YELLOW], ["dive", "DIVE", UIKit.SKY], ["grab", "GRAB", UIKit.PINK]]:
		buttons[b[0]] = {"label": b[1], "color": b[2], "rect": Rect2(), "down": false}
	buttons["emote"] = {"label": "", "color": UIKit.GREEN, "rect": Rect2(), "down": false}
	for i in 4:
		buttons["emote%d" % (i + 1)] = {"label": "", "color": Color.WHITE, "rect": Rect2(), "down": false}
	G.settings_changed.connect(_apply_settings)
	_apply_settings()

func _apply_settings() -> void:
	scale_k = float(G.setting("control_size"))
	lefty = bool(G.setting("left_handed"))
	radius = 80.0 * scale_k
	queue_redraw()

func _ring_tex(size: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c := size / 2.0
	for y in size:
		for x in size:
			var d := Vector2(x + 0.5 - c, y + 0.5 - c).length() / c
			var a := 0.0
			if d < 1.0:
				a = 0.18 + 0.1 * d
				if d > 0.93:
					a = 0.65
			img.set_pixel(x, y, Color(1, 1, 1, a))
	return ImageTexture.create_from_image(img)

## The word on the grab button: some rounds use it for something else.
func set_action(word: String) -> void:
	buttons.grab.label = word if word != "" else "GRAB"
	queue_redraw()

func reset() -> void:
	move = Vector2.ZERO
	jump = false
	jump_held = false
	dive = false
	grab = false
	emote = 0
	hint = ""
	known = []
	wheel_t = 0.0
	icons = [1, 2, 3, 4].map(func(i): return UIKit.portrait("emote_" + str(G.data.look["emote%d" % i])))
	stick_touch = -1
	cam_touches.clear()
	btn_touches.clear()
	for k in buttons:
		buttons[k].down = false
	queue_redraw()

func _layout() -> void:
	var s := size
	var r := 70.0 * scale_k
	var m := 34.0 * scale_k
	var right := s.x - m if not lefty else m + r * 3.2
	var bottom := s.y - m
	# jump: big, bottom corner; dive: left of it; grab: above
	var jx := right - r if not lefty else m + r
	var dir := -1.0 if not lefty else 1.0
	buttons.jump.rect = Rect2(Vector2(jx - r, bottom - r * 2), Vector2(r * 2, r * 2))
	var r2 := r * 0.78
	buttons.dive.rect = Rect2(Vector2(jx + dir * r * 2.25 - r2, bottom - r2 * 2 - r * 0.1), Vector2(r2 * 2, r2 * 2))
	buttons.grab.rect = Rect2(Vector2(jx + dir * r * 0.9 - r2, bottom - r * 2 - r2 * 2 - r * 0.35), Vector2(r2 * 2, r2 * 2))

	# emotes: a small one further in, its four moves in a fan around it
	var at := Vector2(jx + dir * r * 2.5, bottom - r * 2.4)
	var r3 := r * 0.52
	buttons.emote.rect = Rect2(at - Vector2(r3, r3), Vector2(r3, r3) * 2.0)
	var r4 := r * 0.62 if wheel_t > 0.0 else 0.0
	for i in 4:
		var a := deg_to_rad(82.0 + 43.0 * i)
		var o := at + Vector2(-dir * cos(a), -sin(a)) * r * 1.85
		buttons["emote%d" % (i + 1)].rect = Rect2(o - Vector2(r4, r4), Vector2(r4, r4) * 2.0)

	if not known.is_empty():
		for k in buttons:
			if not known.has(k):
				buttons[k].rect = Rect2()

func _process(dt: float) -> void:
	if hint != "" and show_touch and enabled:
		hint_t += dt
		queue_redraw()
	if wheel_t > 0.0:
		wheel_t -= dt
		if wheel_t <= 0.0:
			queue_redraw()

func _stick_zone(p: Vector2) -> bool:
	return p.x > size.x * 0.55 if lefty else p.x < size.x * 0.45

func _button_at(p: Vector2) -> String:
	for k in buttons:
		var r: Rect2 = buttons[k].rect
		if r.size.x > 0.0 and r.grow(10 * scale_k).has_point(p) and p.distance_to(r.get_center()) < r.size.x * 0.5 + 12 * scale_k:
			return k
	return ""

func _press(k: String, down: bool) -> void:
	buttons[k].down = down
	if down:
		if k == "jump":
			jump = true
		elif k == "dive":
			dive = true
		elif k == "emote":
			wheel_t = 0.0 if wheel_t > 0.0 else 3.5
		elif k.begins_with("emote"):
			emote = int(k[-1])
			wheel_t = 0.0
	if k == "jump":
		jump_held = down
	if k == "grab":
		grab = down
	queue_redraw()

func _notification(what: int) -> void:
	# nobody tells us which fingers are lifted while the game is in the background
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		fingers.clear()

## A thumb that was down before the controls were there (or before a pause) takes the stick over as soon as they are.
func _take_over() -> void:
	for i in fingers:
		if stick_touch < 0 and not btn_touches.has(i) and not cam_touches.has(i) and _stick_zone(fingers[i][0]):
			stick_touch = i
			stick_base = fingers[i][0]
			_steer(fingers[i][1])

func _steer(to: Vector2) -> void:
	stick_pos = to
	var d: Vector2 = stick_pos - stick_base
	if d.length() > radius:
		# drag the base along so the stick never feels stuck
		stick_base = stick_pos - d.normalized() * radius
		d = d.normalized() * radius
	move = Vector2(d.x, -d.y) / radius
	queue_redraw()

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		event = make_input_local(event)
		if event is InputEventScreenDrag:
			if fingers.has(event.index):
				fingers[event.index][1] = event.position
		elif event.pressed:
			fingers[event.index] = [event.position, event.position]
		else:
			fingers.erase(event.index)
	# what is tapped in the pause menu is not meant for the racer
	if not enabled or not is_visible_in_tree() or get_tree().paused:
		return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if event.pressed:
			_layout()
			var b := _button_at(p)
			if b != "":
				btn_touches[event.index] = b
				_press(b, true)
			elif _stick_zone(p) and stick_touch < 0:
				stick_touch = event.index
				stick_base = p
				stick_pos = p
			else:
				cam_touches[event.index] = p
		else:
			if btn_touches.has(event.index):
				_press(btn_touches[event.index], false)
				btn_touches.erase(event.index)
			if event.index == stick_touch:
				stick_touch = -1
				move = Vector2.ZERO
			cam_touches.erase(event.index)
		queue_redraw()
	elif event is InputEventScreenDrag:
		if event.index == stick_touch:
			_steer(event.position)
		elif cam_touches.has(event.index):
			camera_drag.emit(event.relative)
			cam_touches[event.index] = event.position
	elif event is InputEventKey and not event.echo:
		pad = false
		var code: int = event.physical_keycode
		if code == G.key_for("grab"):
			grab = event.pressed
		elif code == G.key_for("jump"):
			jump_held = event.pressed
			jump = jump or event.pressed
		elif event.pressed and code == G.key_for("dive"):
			dive = true
		elif event.pressed and code >= KEY_1 and code <= KEY_4:
			emote = code - KEY_1 + 1
	elif event is InputEventJoypadButton:
		pad = true
		match event.button_index:
			JOY_BUTTON_A:
				jump_held = event.pressed
				if event.pressed:
					jump = true
			JOY_BUTTON_X, JOY_BUTTON_B:
				if event.pressed:
					dive = true
			JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT:
				if event.pressed:
					emote = [JOY_BUTTON_DPAD_UP, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT].find(event.button_index) + 1
			JOY_BUTTON_RIGHT_SHOULDER, JOY_BUTTON_LEFT_SHOULDER:
				grab = event.pressed

## Movement from keyboard / gamepad merged with the stick (x right, y forward).
func sample() -> Vector2:
	if not enabled:
		return Vector2.ZERO
	_take_over()
	var k := Vector2.ZERO
	if Input.is_physical_key_pressed(G.key_for("left")) or Input.is_physical_key_pressed(KEY_LEFT):
		k.x -= 1
	if Input.is_physical_key_pressed(G.key_for("right")) or Input.is_physical_key_pressed(KEY_RIGHT):
		k.x += 1
	if Input.is_physical_key_pressed(G.key_for("forward")) or Input.is_physical_key_pressed(KEY_UP):
		k.y += 1
	if Input.is_physical_key_pressed(G.key_for("back")) or Input.is_physical_key_pressed(KEY_DOWN):
		k.y -= 1
	var j := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), -Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
	if j.length() < 0.2:
		j = Vector2.ZERO
	var m := move + k + j
	return m.limit_length(1.0)

func joy_camera() -> Vector2:
	var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	return r if r.length() > 0.2 else Vector2.ZERO

func _draw() -> void:
	if not show_touch or not enabled:
		return
	_layout()
	var font := UIKit.title_font
	# stick hint / active stick
	if stick_touch >= 0:
		draw_texture_rect(base_tex, Rect2(stick_base - Vector2(radius, radius) * 1.25, Vector2(radius, radius) * 2.5), false)
		var kp := stick_base + (stick_pos - stick_base).limit_length(radius)
		var kr := 46.0 * scale_k
		draw_texture_rect(knob_tex, Rect2(kp - Vector2(kr, kr), Vector2(kr, kr) * 2), false)
	else:
		var hint_at := Vector2(size.x - 150 * scale_k, size.y - 150 * scale_k) if lefty else Vector2(150 * scale_k, size.y - 150 * scale_k)
		draw_texture_rect(base_tex, Rect2(hint_at - Vector2(radius, radius) * 1.25, Vector2(radius, radius) * 2.5), false, Color(1, 1, 1, 0.55))
		var kr := 40.0 * scale_k
		draw_texture_rect(knob_tex, Rect2(hint_at - Vector2(kr, kr), Vector2(kr, kr) * 2), false, Color(1, 1, 1, 0.6))
		if hint == "stick":
			_glow(hint_at, radius * 1.25)
			# a thumb that shows which way to push
			var u := fmod(hint_t * 0.7, 1.0)
			draw_texture_rect(knob_tex, Rect2(hint_at - Vector2(kr, kr) - Vector2(0, radius * 0.8 * smoothstep(0.1, 0.6, u)), Vector2(kr, kr) * 2), false, Color(1, 1, 1, 0.95 * smoothstep(1.0, 0.8, u)))
	for k in buttons:
		if k == hint and buttons[k].rect.size.x > 0.0:
			_glow(buttons[k].rect.get_center(), buttons[k].rect.size.x / 2.0)
		var b: Dictionary = buttons[k]
		var r: Rect2 = b.rect
		var c := r.get_center()
		var rad := r.size.x / 2
		if rad <= 0.0:
			continue
		var col: Color = b.color
		# dark glass with a ring in the colour of the button; JUMP is filled
		var full: bool = k == "jump" or (k.begins_with("emote") and k != "emote")
		draw_circle(c, rad, Color(UIKit.INK, 0.62))
		draw_circle(c, rad - 7 * scale_k, (col if full else Color(col, 0.55 if b.down else 0.0)).darkened(0.12 if b.down else 0.0))
		draw_arc(c, rad - 3 * scale_k, 0, TAU, 56, col if k == "jump" or not full else UIKit.GREEN, 5 * scale_k, true)
		if k.begins_with("emote"):
			if k == "emote":
				_burst(c, rad * 0.5)
			elif icons.size() == 4 and icons[int(k[-1]) - 1]:
				draw_texture_rect(icons[int(k[-1]) - 1], Rect2(c - Vector2(rad, rad) * 0.86, Vector2(rad, rad) * 1.72), false)
			continue
		var fs := int(UIKit.fs(26 if k == "jump" else 20) * scale_k)
		var tw := font.get_string_size(b.label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs).x
		draw_string(font, c + Vector2(-tw / 2, fs * 0.36), b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UIKit.INK if full else Color.WHITE)

## Rings that run outwards from the button to use now.
func _glow(at: Vector2, rad: float) -> void:
	for i in 2:
		var u := fmod(hint_t * 0.9 + i * 0.5, 1.0)
		draw_arc(at, rad * (1.0 + 0.55 * u), 0, TAU, 48, Color(1, 1, 1, 0.9 * (1.0 - u)), 9.0 * scale_k * (1.0 - 0.5 * u), true)

## The sign of the emote button: a five-pointed star.
func _burst(c: Vector2, rad: float) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(c + Vector2.UP.rotated(TAU * i / 10.0) * rad * (1.0 if i % 2 == 0 else 0.48))
	draw_colored_polygon(pts, Color.WHITE)
