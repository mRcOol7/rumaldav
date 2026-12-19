extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var app := load("res://scenes/main/main.tscn").instantiate() as AppController
	root.add_child(app)
	var menu := app.menu_shell
	for resolution in [Vector2i(1280,720), Vector2i(1920,1080), Vector2i(2160,1080), Vector2i(2340,1080), Vector2i(2400,1080), Vector2i(2520,1080), Vector2i(2560,1440)]:
		root.size = resolution
		await process_frame
		await process_frame
		print(root.size, " logical ", root.get_visible_rect())
		app._set_gameplay_active(false)
		for screen in range(11):
			menu.is_transitioning = false
			menu.show_screen(screen, false)
			menu._transition_timer = 0
			menu._fade_overlay.color.a = 0
			await process_frame
			if screen < 10:
				await capture(resolution, str(screen))
		app._on_menu_start_practice()
		for arena in ArenaRenderer.ARENA_IDS:
			app.arena_renderer.load_arena(arena)
			await capture(resolution, arena)
		for left in [false,true]:
			app._apply_control_layout(left)
			await process_frame
			for button in [app.virtual_joystick, app.grab_button, app.fake_button]:
				var rect: Rect2 = button.get_global_rect()
				if not root.get_visible_rect().encloses(rect) or not button._is_point_inside(rect.get_center()):
					push_error("Touch bounds failure %s" % button.name)
			await capture(resolution, str(left))
		app._on_menu_play_match()
		await capture(resolution, "match")
		app.match_ctrl.set_paused(true)
		await process_frame
		await capture(resolution, "pause")
		app.match_ctrl.set_paused(false)
	quit()

func capture(resolution: Vector2i, label: String) -> void:
	await RenderingServer.frame_post_draw
	var frame := root.get_texture().get_image()
	if frame.get_size() != resolution:
		push_error("Unexpected render size %s" % frame.get_size())
	for x in [0, frame.get_width()-1]:
		var lit := false
		for y in range(0, frame.get_height(), 16):
			if frame.get_pixel(x,y).v > 0.05:
				lit = true
				break
		if not lit:
			push_error("Black edge %s %s" % [resolution,label])
	frame.resize(300,roundi(300.0*resolution.y/resolution.x))
	frame.save_png("res://builds/%s_%s.png" % [resolution.x,label])
