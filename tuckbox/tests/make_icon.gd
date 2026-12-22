extends SceneTree
## Draws the launcher icons with the game's own paint. Needs a display:
##   xvfb-run godot --path . --script tests/make_icon.gd

class Art extends "res://src/game/board_view.gd":
	var backed := false
	var flat := false  # one-colour silhouette for themed icons
	var figure := 1.0  # share of the canvas the box fills

	func _draw() -> void:
		if backed:
			draw_rect(Rect2(Vector2.ZERO, size), Color("f0b22e"))
		if figure <= 0.0:
			return
		var s := size.x * figure
		var box := Rect2((size - Vector2(s, s)) * 0.5, Vector2(s, s))
		if flat:
			_round(box, Color.WHITE, s * 0.15)
			draw_rect(Rect2(box.position + Vector2(0.15, 0.15) * s, Vector2(0.7, 0.64) * s), Color.BLACK)
			draw_rect(Rect2(box.position + Vector2(0.36, 0.0) * s, Vector2(0.28, 0.2) * s), Color.BLACK)
			_round(Rect2(box.position + Vector2(0.23, 0.225) * s, Vector2(0.54, 0.5) * s), Color.WHITE, s * 0.09)
			return
		var blue := Color("3579b4")
		_round(box, blue.darkened(0.26), s * 0.15)
		_round(box.grow_individual(0, 0, 0, -s * 0.07), blue, s * 0.15)
		# the room inside, open at the top, with the player tucked in
		var room := Rect2(box.position + Vector2(0.15, 0.15) * s, Vector2(0.7, 0.64) * s)
		_round(room, Color("3579b4").lerp(Palette.BONE, 0.74), s * 0.06)
		draw_rect(Rect2(box.position + Vector2(0.36, 0.0) * s, Vector2(0.28, 0.2) * s), Color("3579b4").lerp(Palette.BONE, 0.74))
		var me := Rect2(box.position + Vector2(0.23, 0.225) * s, Vector2(0.54, 0.54) * s)
		_solid(me, Palette.PLAYER)
		_draw_face(me)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	OS.low_processor_usage_mode = false
	for job in [["icon", 512, true, 0.74], ["foreground", 432, false, 0.54], ["background", 432, true, 0.0], ["monochrome", 432, false, 0.54]]:
		var view := SubViewport.new()
		view.size = Vector2i(job[1], job[1])
		view.transparent_bg = true
		view.msaa_2d = Viewport.MSAA_4X
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var art := Art.new()
		art.preview = true
		art.backed = job[2]
		art.figure = job[3]
		art.flat = job[0] == "monochrome"
		art.size = Vector2(job[1], job[1])
		view.add_child(art)
		await process_frame
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var image := view.get_texture().get_image()
		if art.flat:
			# Black was only a stand-in for "cut out".
			for y in image.get_height():
				for x in image.get_width():
					var c := image.get_pixel(x, y)
					image.set_pixel(x, y, Color(1, 1, 1, c.r * c.a))
		image.save_png("res://assets/icon/%s.png" % job[0])
	quit()
