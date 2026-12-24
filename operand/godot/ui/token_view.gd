## A drawn game object. Nothing here is a card:
##   cell    – a square grid tile with a digit (menu art, keypad, collection previews)
##   relic   – a hexagonal medallion (Relics, the game's Joker equivalents) with a rarity rim
##   upgrade – a small orb (Upgrades: Pattern and Form level-ups)
##   rule    – a Rule Variant emblem: a mini 3×3 grid in the variant's colour
##   chip    – a Challenge coin
##   locked  – an undiscovered collection slot
##   theorem – a scroll with a wax seal (Theorems, the shop's vouchers)
##   pack    – a crimped packet (Packs); glyph "orb" or "hex" for what is inside, tile.size
##   tool    – an instrument plate (Tools): a slate tablet with a ruled edge and initials
## The container lays the token out; motion (bob, lift, juice, drag) is an offset applied when
## drawing, so animation never fights the layout.
extends Control

const K = preload("res://ui/kit.gd")

signal tapped(token)
signal dropped(token)

static var reduced_motion := false
## Settings → Graphics: shadows under tokens (0 hides them) and smooth or crisp pictures.
static var shadow_alpha := 1.0
static var smooth_art := true

## Frame animation runs on one shared real-time clock at a fixed rate, so every animated token
## steps together and the frame never depends on how fast the screen redraws.
const ANIMATION_FPS := 10.0
const CHIP_FRAMES := 24         # the Challenge coin's rim: one dot spacing per loop
const GLINT_FRAMES := 40        # the coin's glint loop: a sweep in the first 8 frames, then rest

var kind := "relic"
var title := ""             # cell: the digit; others: the name
var glyph := ""             # centre symbol
var accent := K.BLUE
## Picture under res://art/ without ".png" (e.g. "relic_scenes/echo"). When it loads, the token
## draws the picture in its frame instead of the drawn symbol; when it does not, the symbol stays.
var art := "":
	set(v):
		art = v
		if v == "":
			texture_filter = CanvasItem.TEXTURE_FILTER_PARENT_NODE
		else:
			texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS if smooth_art else CanvasItem.TEXTURE_FILTER_NEAREST_WITH_MIPMAPS
static var _art_cache := {}
static var _focus := {}
var tile := {}              # cell: special properties (coating, finish, mark)
var selected := false
var dimmed := false
var draggable := false
var show_title := true
var base_rot := 0.0
var base_off := Vector2.ZERO
var fly := Vector2.ZERO
var juice := 0.0
var juice_rot := 0.0
var drag_off := Vector2.ZERO
## Float: a slow sway and a drifting shadow, as if the token hovers over the table. The
## phases come from the token's place on screen, so neighbours never sway in step.
var float_motion := false
var offset_seconds := 0.0       # animation start; frames count from here
var _shadow := Vector2(3, 6)
## Height above the table: 0 resting, about 0.35 hovered or held, 1 selected, 1.3 dragged.
## A higher token draws its shadow further off and smaller, so it reads as lifted.
var _height := 0.0
var _shadow_scale := 1.0
## Tilt toward the pointer while hovered or held (-0.5..0.5 each way); off with reduced motion.
var _tilt := Vector2.ZERO
static var _touch := DisplayServer.is_touchscreen_available()

var _t := 0.0
var _hover := false
var _pressed := false
var _dragging := false
var _press_pos := Vector2.ZERO


func _ready() -> void:
	_t = randf() * 20.0
	offset_seconds = real_time()
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(func(): _hover = true)
	mouse_exited.connect(func(): _hover = false)


static func real_time() -> float:
	return Time.get_ticks_msec() / 1000.0


## Current frame of a looping animation of `frames` frames started at `start` seconds.
static func anim_frame(frames: int, start: float, now: float) -> int:
	return posmod(int(floor(ANIMATION_FPS * (now - start))), frames)


func _process(delta: float) -> void:
	_t += delta
	# A sold or taken item with a picture darkens as a whole, whatever its shape.
	self_modulate = Color(0.42, 0.42, 0.42) if dimmed and art != "" else Color.WHITE
	# On a touchscreen the last tapped token keeps "hover" after the finger lifts, so there only
	# a finger that is down counts.
	var near := _pressed or (_hover and not _touch)
	var target_h := 1.3 if _dragging else (1.0 if selected else (0.35 if near else 0.0))
	_height = lerpf(_height, target_h, clampf(delta * 12.0, 0.0, 1.0))
	var target_t := Vector2.ZERO
	if near and not _dragging and not reduced_motion and size.x > 0.0:
		target_t = ((get_local_mouse_position() - size / 2.0) / size).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5))
	_tilt = _tilt.lerp(target_t, clampf(delta * 10.0, 0.0, 1.0))
	queue_redraw()


## Quick scale-and-wobble pulse, used when the item triggers during scoring.
func juice_up(amount := 0.22) -> void:
	juice = amount
	juice_rot = (randf() - 0.5) * 0.5
	var tw := create_tween()
	tw.tween_property(self, "juice", 0.0, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			_pressed = true
			_press_pos = e.position
		elif _pressed:
			_pressed = false
			if _dragging:
				_dragging = false
				z_index = 0
				dropped.emit(self)
				drag_off = Vector2.ZERO
			elif Rect2(Vector2.ZERO, size).grow(10).has_point(e.position):
				if kind == "lemma":
					Sound.play("paper", randf_range(0.55, 0.65), 0.42)   # a Lemma is a paper tag
				else:
					Sound.play("card", randf_range(0.92, 1.08), 0.8)
				tapped.emit(self)
		accept_event()
	elif e is InputEventMouseMotion and _pressed and draggable:
		var d: Vector2 = e.position - _press_pos
		if _dragging or d.length() > 18:
			_dragging = true
			z_index = 10
			drag_off = d


## Where the token's centre is drawn, including drag (used to work out drop slots).
func visual_center() -> Vector2:
	return global_position + size / 2.0 + drag_off


func _draw() -> void:
	var motion := 0.0 if reduced_motion else 1.0
	var rot := base_rot + juice_rot * juice * 3.0
	var lift := Vector2(0, -9.0 * _height)
	var bob := Vector2(0, sin(_t * 1.6) * 2.0 * motion) if kind in ["relic", "upgrade"] else Vector2.ZERO
	var s := 1.0 + juice + (0.06 if _dragging else 0.0)
	_shadow = Vector2(3, 6)
	if float_motion and not reduced_motion and not _dragging:
		var now := real_time()
		var gp := global_position / 100.0
		rot += 0.02 * sin(2.0 * now + gp.x)
		_shadow = Vector2(3.0 * (0.7 + 0.2 * sin(0.666 * now + gp.x)) / 0.7, 6.0 * (1.0 + 0.3 * sin(0.666 * now + gp.y)))
	# The shadow stays on the table: it is pushed back down by the lift, falls further out to the
	# lower right with height, and gets a little smaller (1 − 0.1 × height). A larger shrink
	# would tuck the shadow of a hexagon or orb behind the token itself.
	_shadow += Vector2(6.0, 8.0) * _height + Vector2(0, 9.0 * _height) / maxf(s, 0.1)
	_shadow_scale = clampf(1.0 - 0.1 * _height, 0.85, 1.0)
	# Tilt: the side under the pointer dips (narrower) and the face shears toward it.
	var sc := Vector2(s * (1.0 - 0.12 * absf(_tilt.x)), s * (1.0 - 0.12 * absf(_tilt.y)))
	var skew := -0.5 * _tilt.x * _tilt.y
	draw_set_transform_matrix(Transform2D(rot + 0.06 * _tilt.x, sc, skew, size / 2.0 + base_off + fly + lift + bob + drag_off))
	var r := Rect2(-size / 2.0, size)
	var tex := art_texture(art)
	if tex != null and kind != "locked":
		_draw_art(r, tex)
	else:
		_draw_kind(r)
	if dimmed and tex == null:
		draw_circle(Vector2.ZERO, min(r.size.x, r.size.y) * 0.5, Color(0, 0, 0, 0.45))


## The picture for `path`, loaded once. Mipmaps keep it smooth at any token size; null when the
## file is missing, so the caller falls back to the drawn symbol.
static func art_texture(path: String) -> Texture2D:
	if path == "":
		return null
	if _art_cache.has(path):
		return _art_cache[path]
	var full := "res://art/%s.png" % path
	var t: Texture2D = null
	if ResourceLoader.exists(full):
		var src := load(full) as Texture2D
		if src != null:
			var img := src.get_image()
			if img != null:
				if img.is_compressed():
					img.decompress()
				# Trim the empty margin so every picture fills its frame the same way.
				var used := img.get_used_rect()
				if used.size.x > 0 and used.size.y > 0 and used.size != img.get_size():
					img = img.get_region(used.grow(1).intersection(Rect2i(Vector2i.ZERO, img.get_size())))
				img.generate_mipmaps()
				t = ImageTexture.create_from_image(img)
			else:
				t = src
	_art_cache[path] = t
	return t


## The part of a Relic picture that must stay on its card (the character and its props), in the
## picture's pixels, from tools/relic-focus.py; the whole picture when it isn't listed.
static func relic_focus(id: String, ts: Vector2) -> Rect2:
	if _focus.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://data/relic_focus.json"))
		_focus = data if data is Dictionary else {"": []}
	var whole := Rect2(Vector2.ZERO, ts)
	var b: Array = _focus.get(id, [])
	if b.size() != 4:
		return whole
	var f := Rect2(b[0], b[1], b[2], b[3])
	return f if f.has_area() and whole.encloses(f) else whole


## Where the whole picture goes so that its focus fills the card's panel. Glow and sparks around
## the focus can reach past the panel; the caller cuts them off at its edge.
static func relic_fit(focus: Rect2, ts: Vector2, panel: Rect2) -> Rect2:
	var k: float = minf(panel.size.x * 0.95 / focus.size.x, panel.size.y * 0.95 / focus.size.y)
	return Rect2(panel.get_center() - focus.get_center() * k, ts * k)


## Relic cards are this wide for their height (playing-card proportions).
const CARD_ASPECT := 0.75
const BACKDROP_SIZE := Vector2i(36, 48)
## Soft backdrop colours: [base, pattern ink].
const BACKDROP_PALETTES := [
	["f3ead7", "e0cfad"], ["cfe3f7", "a6c6ea"], ["d4f0df", "a3d9b8"], ["f8dcc4", "eeb98f"],
	["e4d9f6", "c4b1ea"], ["f6d3dc", "e8a6b8"], ["f7edb5", "ecd476"], ["dbe5cf", "b6c9a2"],
	["cfd6e2", "a8b3c7"], ["c9ecea", "94d2ce"]]
static var _backdrop_cache := {}


## Each Relic's own card backdrop: a small pixel pattern picked from its id, so it never
## changes between runs. Drawn with nearest filtering so the pixels stay crisp.
static func relic_backdrop(id: String) -> Texture2D:
	if _backdrop_cache.has(id):
		return _backdrop_cache[id]
	var hv: int = absi(hash(id))
	var pattern: int = hv % 14
	var pal: Array = BACKDROP_PALETTES[(hv / 14) % BACKDROP_PALETTES.size()]
	var base := Color(pal[0])
	var ink := Color(pal[1])
	if pattern == 7:            # night sky
		base = Color("223056")
		ink = Color("2e3f6e")
	var W := BACKDROP_SIZE.x
	var H := BACKDROP_SIZE.y
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			img.set_pixel(x, y, _backdrop_pixel(pattern, x, y, W, H, base, ink))
	var ct := CanvasTexture.new()
	ct.diffuse_texture = ImageTexture.create_from_image(img)
	ct.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_backdrop_cache[id] = ct
	return ct


static func _backdrop_pixel(pattern: int, x: int, y: int, W: int, H: int, base: Color, ink: Color) -> Color:
	var cx := x - W / 2.0 + 0.5
	var cy := y - H / 2.0 + 0.5
	var on := false
	match pattern:
		0, 12, 13:              # plain card
			on = false
		1:                      # graph paper
			on = x % 6 == 0 or y % 6 == 0
		2:                      # dots, every other row shifted
			on = (x + (3 if (y / 6) % 2 == 1 else 0)) % 6 in [2, 3] and y % 6 in [2, 3]
		3:                      # diagonal stripes
			on = posmod(x + y, 8) < 4
		4:                      # sunburst
			on = int(floor((atan2(cy, cx) + PI) / (TAU / 18.0))) % 2 == 0
		5:                      # rings
			on = int(sqrt(cx * cx + cy * cy) / 3.0) % 2 == 0
		6:                      # wavy contour lines
			on = posmod(y + 3.0 * sin(x * 0.35), 6.0) < 1.5
		7:                      # night sky with stars
			var n: int = absi(hash(Vector2i(x, y))) % 61
			if n == 0:
				return Color("fff6c8")
			if n == 1:
				return Color("9fb6ff")
			on = y > H * 0.8 and posmod(x + y, 2) == 0
		8:                      # soft checker
			on = (x / 6 + y / 6) % 2 == 0
		9:                      # chevrons
			on = posmod(y + absf(cx), 8.0) < 3.0
		10:                     # banded sky, darker towards the top
			var band := int(y / (H / 6.0))
			return ink.lerp(base, band / 5.0)
		11:                     # swirl
			on = int(floor((atan2(cy, cx) + PI) / TAU * 8.0 + sqrt(cx * cx + cy * cy) / 4.0)) % 2 == 0
	return ink if on else base


## A token with a picture. Relics are cards with a patterned backdrop (a thin line shows rarity) and Boss coins
## their coin, with the picture on the face; every other kind is the picture itself.
func _draw_art(r: Rect2, tex: Texture2D) -> void:
	var bh := _band_h(r) + 4 if show_title and title != "" else 0.0
	var avail := Vector2(r.size.x, r.size.y - bh)
	var c := Vector2(0, -bh / 2.0)
	var ts := tex.get_size()
	match kind:
		"relic":
			# A card in playing-card proportions: light card stock, a patterned backdrop of the
			# Relic's own, a thin rarity-coloured line around it, the mascot on top.
			var h: float = minf(avail.y, avail.x / CARD_ASPECT)
			var w: float = h * CARD_ASPECT
			var card := Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h))
			var rad := int(w * 0.07)
			draw_style_box(K.sb(Color(0, 0, 0, shadow_alpha * 0.32), rad, 0), Rect2(c + (card.position - c) * _shadow_scale + _shadow, card.size * _shadow_scale))
			var stock := K.sb(Color("eceff4"), rad, 0)
			stock.set_border_width_all(maxi(1, int(w * 0.018)))
			stock.border_color = Color("9aa3b5")
			draw_style_box(stock, card)
			var panel := card.grow(-maxf(3.0, w * 0.06))
			draw_texture_rect(relic_backdrop(art.get_file()), panel, false)
			var line := K.sb(Color(0, 0, 0, 0), maxi(2, int(w * 0.03)), 0)
			line.draw_center = false
			line.set_border_width_all(maxi(2, int(w * 0.025)))
			line.border_color = accent
			var dst := relic_fit(relic_focus(art.get_file(), ts), ts, panel)
			var shown := dst.intersection(panel)
			var k: float = dst.size.x / ts.x
			draw_texture_rect_region(tex, shown, Rect2((shown.position - dst.position) / k, shown.size / k))
			draw_style_box(line, panel)
			if selected:
				var ring := K.sb(Color(0, 0, 0, 0), rad + 3, 0)
				ring.set_border_width_all(4)
				ring.border_color = K.GOLD
				ring.draw_center = false
				draw_style_box(ring, card.grow(4))
		"chip":
			var rr: float = min(avail.x, avail.y) * 0.5
			draw_circle(c + _shadow + Vector2(1, 1), rr * _shadow_scale, Color(0, 0, 0, shadow_alpha * 0.32))
			draw_circle(c, rr, accent.darkened(0.3))
			draw_circle(c, rr * 0.9, accent.darkened(0.55))
			var side := rr * 1.72
			draw_texture_rect(tex, Rect2(c - Vector2(side, side) / 2.0, Vector2(side, side)), false)
			if selected:
				draw_arc(c, rr * 1.06, 0, TAU, 48, K.GOLD, 4.0)
		_:
			var k: float = min(avail.x / ts.x, avail.y / ts.y) * 0.96
			var dst := Rect2(c - ts * k / 2.0, ts * k)
			var sh := Rect2(c + (dst.position - c) * _shadow_scale + _shadow, dst.size * _shadow_scale)
			draw_texture_rect(tex, sh, false, Color(0, 0, 0, shadow_alpha * 0.3))
			draw_texture_rect(tex, dst, false)
			if selected and kind == "upgrade":
				draw_arc(c, dst.size.x * 0.56, 0, TAU, 48, K.GOLD, 4.0)
			if kind == "pack":
				var size_word: String = str(tile.get("size", "")).capitalize()
				if size_word != "":
					var fs := int(clamp(dst.size.y * 0.12, 12.0, 20.0))
					var band := Rect2(Vector2(dst.position.x + dst.size.x * 0.12, dst.end.y - fs * 1.9), Vector2(dst.size.x * 0.76, fs * 1.4))
					draw_style_box(K.sb(Color(0, 0, 0, 0.6), 6, 0), band)
					_fit_text(band.get_center(), size_word, fs, Color.WHITE, band.size.x - 6)
	if kind != "chip":
		_name_band(r, r.end.y - _band_h(r))


func _draw_kind(r: Rect2) -> void:
	match kind:
		"cell": _draw_cell(r)
		"relic": _draw_relic(r)
		"upgrade": _draw_upgrade(r)
		"rule": _draw_rule(r)
		"chip": _draw_chip(r)
		"theorem": _draw_theorem(r)
		"pack": _draw_pack(r)
		"tool": _draw_tool(r)
		"lemma": _draw_lemma(r)
		"anomaly": _draw_anomaly(r)
		_: _draw_locked(r)


func _text(pos: Vector2, text: String, size: int, color: Color, width := -1.0) -> void:
	var f := K.font()
	var w := width if width > 0 else size * 8.0
	draw_string(f, pos + Vector2(-w / 2.0, size * 0.35), text, HORIZONTAL_ALIGNMENT_CENTER, w, size, color)


## Shrinks the font until the text fits the width.
func _fit_text(c: Vector2, text: String, size: int, color: Color, width: float) -> void:
	var f := K.font()
	var sz := size
	while sz > 10 and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x > width:
		sz -= 1
	_text(c, text, sz, color, width)


const NAME_MIN := 14            # a name smaller than this goes on two lines instead
var _split_for := ""            # the title and width the split below was worked out for
var _split: PackedStringArray = []


## The name's lines: one, or two when it would have to shrink below NAME_MIN on one.
func _name_lines(r: Rect2) -> PackedStringArray:
	var key := "%s|%d" % [title, int(r.size.x)]
	if key == _split_for:
		return _split
	_split_for = key
	_split = PackedStringArray([title])
	var f := K.font()
	if title.contains(" ") and f.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_MIN).x > r.size.x - 10:
		var best := INF
		var words := title.split(" ")
		for i in range(1, words.size()):
			var a := " ".join(words.slice(0, i))
			var b := " ".join(words.slice(i))
			var w := maxf(f.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_MIN).x, f.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_MIN).x)
			if w < best:
				best = w
				_split = PackedStringArray([a, b])
	return _split


func _name_band(r: Rect2, y: float) -> void:
	if not show_title or title == "":
		return
	var band := Rect2(Vector2(r.position.x + 2, y), Vector2(r.size.x - 4, _band_h(r)))
	draw_style_box(K.sb(Color(0, 0, 0, 0.55), 6, 0), band)
	var lines := _name_lines(r)
	var lh := band.size.y / lines.size()
	for i in lines.size():
		_fit_text(Vector2(band.get_center().x, band.position.y + lh * (i + 0.5)), lines[i], int(lh * (0.66 if lines.size() == 1 else 0.85)), Color.WHITE, band.size.x - 6)


## Name band height: a fifth of the token, between 20 and 30.
func _band_h(r: Rect2) -> float:
	return clamp(r.size.y * 0.2, 20.0, 30.0) if _name_lines(r).size() == 1 else 38.0


func _draw_cell(r: Rect2) -> void:
	var rad := int(r.size.x * 0.14)
	draw_style_box(K.sb(Color(0, 0, 0, shadow_alpha * 0.3), rad, 0), Rect2(r.position * _shadow_scale + _shadow, r.size * _shadow_scale))
	var body := K.sb(K.CARD_FACE, rad, 0)
	body.border_width_bottom = int(r.size.y * 0.06)
	body.border_color = Color("b9ad95")
	if selected:
		body.set_border_width_all(5)
		body.border_color = K.GOLD
	draw_style_box(body, r)
	var v := int(title) if title.is_valid_int() else 0
	if tile.get("face", false):
		_draw_face(r)
		_text(Vector2(0, r.size.y * 0.16), title, int(r.size.y * 0.5), K.ODD, r.size.x)
		return
	_text(Vector2(0, -r.size.y * 0.03), title, int(r.size.y * 0.6), K.ODD if v % 2 == 1 else K.EVEN, r.size.x)


## The mascot's eyes: two ink ovals that blink every few seconds and glance about a little.
func _draw_face(r: Rect2) -> void:
	var blink := fmod(_t, 3.7) < 0.12
	var look := Vector2(sin(_t * 0.9) * 0.03, 0) * r.size.x
	for sx in [-1.0, 1.0]:
		var c := Vector2(sx * r.size.x * 0.17, -r.size.y * 0.2) + look
		if blink:
			draw_line(c - Vector2(r.size.x * 0.06, 0), c + Vector2(r.size.x * 0.06, 0), K.INK, maxf(r.size.y * 0.03, 2.0))
		else:
			var pts := PackedVector2Array()
			for i in 16:
				var a := TAU * i / 16.0
				pts.append(c + Vector2(cos(a), sin(a) * 1.35) * r.size.x * 0.055)
			draw_colored_polygon(pts, K.INK)
			draw_circle(c + Vector2(r.size.x * 0.018, -r.size.x * 0.025), r.size.x * 0.018, Color.WHITE)


## Hexagon medallion: rarity rim, light inner face, glyph, name band below.
func _draw_relic(r: Rect2) -> void:
	var bh := _band_h(r) + 4 if show_title and title != "" else 0.0
	var rad: float = min(r.size.x, r.size.y - bh) * 0.5
	var c := Vector2(0, -bh / 2.0)
	var hex := func(scale: float) -> PackedVector2Array:
		var pts := PackedVector2Array()
		for i in 6:
			var a := TAU * i / 6.0 + PI / 6.0
			pts.append(c + Vector2(cos(a), sin(a)) * rad * scale)
		return pts
	var shadow: PackedVector2Array = hex.call(1.0)
	for i in shadow.size():
		shadow[i] = c + (shadow[i] - c) * _shadow_scale + _shadow
	draw_colored_polygon(shadow, Color(0, 0, 0, shadow_alpha * 0.32))
	draw_colored_polygon(hex.call(1.0), accent.darkened(0.25))
	draw_colored_polygon(hex.call(0.9), accent)
	draw_colored_polygon(hex.call(0.74), accent.lerp(Color.WHITE, 0.7))
	if selected:
		var ring: PackedVector2Array = hex.call(1.08)
		ring.append(ring[0])
		draw_polyline(ring, K.GOLD, 4.0)
	_fit_text(c + Vector2(0, -2), glyph, int(rad * (0.62 if glyph.length() <= 2 else 0.42)), K.INK, rad * 1.3)
	_name_band(r, r.end.y - _band_h(r))


## Orb: a planet (Pattern Upgrade, ringed) or a moon (Form Upgrade, crescent).
func _draw_upgrade(r: Rect2) -> void:
	var bh := _band_h(r) + 4 if show_title and title != "" else 0.0
	var rad: float = min(r.size.x, r.size.y - bh) * 0.4
	var c := Vector2(0, -bh / 2.0)
	draw_circle(c + _shadow, rad * _shadow_scale, Color(0, 0, 0, shadow_alpha * 0.32))
	draw_circle(c, rad * 1.12, Color("1d2747"))
	draw_circle(c, rad, accent)
	draw_circle(c + Vector2(-rad * 0.3, -rad * 0.3), rad * 0.35, accent.lightened(0.35))
	if glyph == "moon":
		draw_circle(c + Vector2(rad * 0.45, -rad * 0.25), rad * 0.8, Color("1d2747"))
	else:
		draw_arc(c, rad * 1.45, PI * 0.08, PI * 0.92, 24, accent.lightened(0.4), 3.0)
	if selected:
		draw_arc(c, rad * 1.3, 0, TAU, 40, K.GOLD, 4.0)
	_name_band(r, r.end.y - _band_h(r))


## Rule Variant emblem: a rounded plate with a 3×3 mini grid; the glyph sits in the centre cell.
func _draw_rule(r: Rect2) -> void:
	var rad := int(r.size.x * 0.12)
	draw_style_box(K.sb(Color(0, 0, 0, shadow_alpha * 0.3), rad, 0), Rect2(r.position + Vector2(4, 8), r.size))
	var body := K.sb(accent, rad, 0)
	body.set_border_width_all(5)
	body.border_color = accent.darkened(0.35)
	draw_style_box(body, r)
	var cs: float = min(r.size.x, r.size.y) * 0.24
	var gap := cs * 0.12
	for y in 3:
		for x in 3:
			var p := Vector2((x - 1) * (cs + gap), (y - 1) * (cs + gap)) - Vector2(cs, cs) / 2.0
			var blk := (x + y * 3) in [0, 8]
			draw_style_box(K.sb(accent.darkened(0.45) if blk else K.CARD_FACE, int(cs * 0.18), 0), Rect2(p, Vector2(cs, cs)))
	_fit_text(Vector2.ZERO, glyph, int(cs * 0.7), accent.darkened(0.3), cs)


## Challenge coin in the Challenge's colour with a notched rim and a centre glyph.
func _draw_chip(r: Rect2) -> void:
	var rr: float = min(r.size.x, r.size.y) * 0.5
	var now := offset_seconds if reduced_motion else real_time()
	draw_circle(_shadow + Vector2(1, 1), rr * _shadow_scale, Color(0, 0, 0, shadow_alpha * 0.32))
	draw_circle(Vector2.ZERO, rr, accent.darkened(0.3))
	draw_circle(Vector2.ZERO, rr * 0.9, accent)
	# The rim of dots turns in steps, one dot spacing per loop.
	var step := TAU / 12.0 * anim_frame(CHIP_FRAMES, offset_seconds, now) / CHIP_FRAMES
	for i in 12:
		var a := TAU * i / 12.0 + step
		draw_circle(Vector2(cos(a), sin(a)) * rr * 0.78, rr * 0.07, accent.lightened(0.35))
	draw_circle(Vector2.ZERO, rr * 0.58, accent.darkened(0.15))
	# Every four seconds a glint crosses the face, corner to corner, in eight frames.
	var g := anim_frame(GLINT_FRAMES, offset_seconds, now)
	if g < 8 and not reduced_motion:
		var along := Vector2(1, -1).normalized()
		var across := Vector2(1, 1).normalized()
		var at := lerpf(-rr, rr, (g + 0.5) / 8.0)
		var k := -rr
		while k <= rr:
			var p := across * at + along * k
			if p.length() < rr * 0.86:
				draw_circle(p, rr * 0.09, Color(1, 1, 1, 0.28))
			k += rr * 0.08
	_fit_text(Vector2(0, -1), glyph, int(rr * 0.62), Color.WHITE, rr * 1.1)


## Scroll: parchment between two rolled ends, the Theorem's initials, a red seal.
func _draw_theorem(r: Rect2) -> void:
	var bh := _band_h(r) + 4 if show_title and title != "" else 0.0
	var body := Rect2(r.position + Vector2(r.size.x * 0.12, r.size.y * 0.08), Vector2(r.size.x * 0.76, r.size.y - bh - r.size.y * 0.16))
	draw_style_box(K.sb(Color(0, 0, 0, shadow_alpha * 0.3), 6, 0), Rect2(body.position * _shadow_scale + _shadow, body.size * _shadow_scale))
	draw_style_box(K.sb(K.CARD_FACE, 4, 0), body)
	var roll_h := body.size.y * 0.1
	for y in [body.position.y - roll_h * 0.5, body.end.y - roll_h * 0.5]:
		draw_style_box(K.sb(Color("c9b48a"), int(roll_h / 2.0), 0), Rect2(Vector2(body.position.x - 6, y), Vector2(body.size.x + 12, roll_h)))
	for k in 3:
		var ly := body.position.y + body.size.y * (0.62 + 0.09 * k)
		draw_line(Vector2(body.position.x + body.size.x * 0.18, ly), Vector2(body.end.x - body.size.x * 0.3, ly), Color("b9ad95"), 2.0)
	_fit_text(Vector2(body.get_center().x, body.position.y + body.size.y * 0.36), glyph, int(body.size.y * 0.3), K.INK, body.size.x * 0.8)
	var seal := Vector2(body.end.x - body.size.x * 0.16, body.end.y - body.size.y * 0.2)
	draw_circle(seal, body.size.x * 0.13, K.RED.darkened(0.15))
	draw_circle(seal, body.size.x * 0.08, K.RED.lightened(0.15))
	_name_band(r, r.end.y - _band_h(r))


## Packet: crimped top and bottom edges, a window showing what is inside, the size below it.
func _draw_pack(r: Rect2) -> void:
	var bh := _band_h(r) + 4 if show_title and title != "" else 0.0
	var body := Rect2(r.position + Vector2(r.size.x * 0.1, r.size.y * 0.05), Vector2(r.size.x * 0.8, r.size.y - bh - r.size.y * 0.08))
	var pts := PackedVector2Array()
	var teeth := 7
	for k in teeth * 2 + 1:
		pts.append(Vector2(body.position.x + body.size.x * k / (teeth * 2.0), body.position.y + (4.0 if k % 2 else 0.0)))
	for k in range(teeth * 2, -1, -1):
		pts.append(Vector2(body.position.x + body.size.x * k / (teeth * 2.0), body.end.y - (4.0 if k % 2 else 0.0)))
	var sh := PackedVector2Array()
	for q in pts:
		sh.append(body.get_center() + (q - body.get_center()) * _shadow_scale + _shadow)
	draw_colored_polygon(sh, Color(0, 0, 0, shadow_alpha * 0.32))
	draw_colored_polygon(pts, accent)
	var win := Rect2(body.position + body.size * Vector2(0.15, 0.16), body.size * Vector2(0.7, 0.5))
	draw_style_box(K.sb(accent.lightened(0.6), 8, 0), win)
	var c := win.get_center()
	var rad: float = min(win.size.x, win.size.y) * 0.3
	if glyph == "tool":
		var t := Rect2(c - Vector2(rad * 0.75, rad), Vector2(rad * 1.5, rad * 2.0))
		draw_style_box(K.sb(Color("3aa38f"), 4, 0), t)
		for k in 4:
			draw_line(Vector2(t.position.x + 3, t.position.y + 4 + k * t.size.y * 0.2), Vector2(t.position.x + t.size.x * 0.45, t.position.y + 4 + k * t.size.y * 0.2), Color.WHITE, 2.0)
	elif glyph == "cell":
		var t := Rect2(c - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0))
		draw_style_box(K.sb(K.CARD_FACE, 6, 0), t)
		draw_style_box(K.sb(K.GOLD, 3, 0), Rect2(t.position + Vector2(3, 3), t.size * 0.34))
	elif glyph == "shard":
		_shard(c, rad * 1.1, Color("6a3fd0"))
	elif glyph == "hex":
		var hexp := PackedVector2Array()
		for i in 6:
			var a := TAU * i / 6.0 + PI / 6.0
			hexp.append(c + Vector2(cos(a), sin(a)) * rad)
		draw_colored_polygon(hexp, K.RED)
	else:
		draw_circle(c, rad, K.BLUE)
		draw_arc(c, rad * 1.45, -0.35, PI + 0.35, 24, K.GOLD, 3.0)
	var size_word: String = str(tile.get("size", "")).capitalize()
	if size_word != "":
		_fit_text(Vector2(body.get_center().x, body.end.y - body.size.y * 0.17), size_word, int(body.size.y * 0.13), Color.WHITE, body.size.x * 0.8)
	_name_band(r, r.end.y - _band_h(r))


## Tool: a slate tablet with a ruler's tick marks along its top edge and the Tool's initials.
func _draw_tool(r: Rect2) -> void:
	var bh := _band_h(r) + 4 if show_title and title != "" else 0.0
	var body := Rect2(r.position + Vector2(r.size.x * 0.12, r.size.y * 0.06), Vector2(r.size.x * 0.76, r.size.y - bh - r.size.y * 0.1))
	draw_style_box(K.sb(Color(0, 0, 0, shadow_alpha * 0.3), 10, 0), Rect2(body.position * _shadow_scale + _shadow, body.size * _shadow_scale))
	var plate := K.sb(accent.darkened(0.35), 10, 0)
	plate.border_width_bottom = int(body.size.y * 0.07)
	plate.border_color = accent.darkened(0.6)
	draw_style_box(plate, body)
	var face := Rect2(body.position + body.size * Vector2(0.1, 0.22), body.size * Vector2(0.8, 0.6))
	draw_style_box(K.sb(accent.lightened(0.55), 6, 0), face)
	for k in 9:
		var x := body.position.x + body.size.x * (0.14 + 0.09 * k)
		var tall := k % 4 == 0
		draw_line(Vector2(x, body.position.y + body.size.y * 0.05), Vector2(x, body.position.y + body.size.y * (0.16 if tall else 0.11)), accent.lightened(0.7), 2.0)
	_fit_text(face.get_center(), glyph, int(face.size.y * 0.5), K.INK, face.size.x * 0.85)
	_name_band(r, r.end.y - _band_h(r))


## A crystal shard: a tall, uneven diamond with a lit facet (Anomalies and their Packs).
func _shard(c: Vector2, rad: float, col: Color) -> void:
	var pts := PackedVector2Array([c + Vector2(0, -rad * 1.25), c + Vector2(rad * 0.62, -rad * 0.15),
		c + Vector2(rad * 0.3, rad * 1.05), c + Vector2(-rad * 0.4, rad * 0.95), c + Vector2(-rad * 0.66, -rad * 0.3)])
	draw_colored_polygon(pts, col)
	draw_colored_polygon(PackedVector2Array([pts[0], pts[1], c + Vector2(0, rad * 0.1)]), col.lightened(0.45))
	draw_colored_polygon(PackedVector2Array([pts[0], c + Vector2(0, rad * 0.1), pts[4]]), col.lightened(0.2))
	draw_polyline(pts + PackedVector2Array([pts[0]]), col.darkened(0.4), 2.0)


## Anomaly: a dark stone slab with a glowing shard and the Anomaly's initials below it.
func _draw_anomaly(r: Rect2) -> void:
	var bh := _band_h(r) + 4 if show_title and title != "" else 0.0
	var body := Rect2(r.position + Vector2(r.size.x * 0.13, r.size.y * 0.05), Vector2(r.size.x * 0.74, r.size.y - bh - r.size.y * 0.09))
	draw_style_box(K.sb(Color(0, 0, 0, shadow_alpha * 0.32), 12, 0), Rect2(body.position * _shadow_scale + _shadow, body.size * _shadow_scale))
	var plate := K.sb(Color("2a2440"), 12, 0)
	plate.border_width_left = 3
	plate.border_width_right = 3
	plate.border_width_top = 3
	plate.border_width_bottom = int(body.size.y * 0.06)
	plate.border_color = accent
	draw_style_box(plate, body)
	var c := body.position + body.size * Vector2(0.5, 0.4)
	var t: float = Time.get_ticks_msec() / 1000.0
	draw_circle(c, body.size.x * (0.34 + 0.02 * sin(t * 2.0)), Color(accent, 0.22))
	_shard(c, body.size.x * 0.24, accent)
	_fit_text(body.position + body.size * Vector2(0.5, 0.82), glyph, int(body.size.y * 0.16), accent.lightened(0.5), body.size.x * 0.8)
	_name_band(r, r.end.y - _band_h(r))


## A Lemma: a small luggage-style label with a punched eyelet and its initials.
func _draw_lemma(r: Rect2) -> void:
	var bh := _band_h(r) + 4 if show_title and title != "" else 0.0
	var side: float = minf(r.size.x * 0.84, r.size.y - bh - r.size.y * 0.08)
	var body := Rect2(Vector2(-side / 2.0, r.position.y + r.size.y * 0.04), Vector2(side, side))
	var pts := PackedVector2Array([
		body.position + Vector2(side * 0.5, 0), body.position + Vector2(side, side * 0.28),
		body.end, body.position + Vector2(0, side), body.position + Vector2(0, side * 0.28)])
	var sh := PackedVector2Array()
	for p in pts:
		sh.append(p * _shadow_scale + _shadow)
	draw_colored_polygon(sh, Color(0, 0, 0, shadow_alpha * 0.3))
	draw_colored_polygon(pts, accent.darkened(0.15))
	var inner := PackedVector2Array()
	var c := body.get_center() + Vector2(0, side * 0.06)
	for p in pts:
		inner.append(c + (p - c) * 0.84)
	draw_colored_polygon(inner, accent.lightened(0.18))
	var eye := body.position + Vector2(side * 0.5, side * 0.2)
	draw_circle(eye, side * 0.075, accent.darkened(0.55))
	draw_circle(eye, side * 0.04, Color(1, 1, 1, 0.35))
	_fit_text(c + Vector2(0, side * 0.1), glyph, int(side * 0.34), K.INK, side * 0.7)
	_name_band(r, r.end.y - _band_h(r))


func _draw_locked(r: Rect2) -> void:
	var rad: float = min(r.size.x, r.size.y) * 0.42
	draw_circle(Vector2.ZERO, rad, Color("48555b"))
	draw_circle(Vector2.ZERO, rad * 0.88, Color("5b6970"))
	_text(Vector2(0, -2), "?", int(rad * 0.9), Color("8d9ba1"), r.size.x)
