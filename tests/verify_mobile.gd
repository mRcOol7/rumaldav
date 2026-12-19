extends SceneTree

var failures := 0

func _initialize() -> void:
	run.call_deferred()

func check(value: bool, detail: String) -> void:
	print("PASS " if value else "FAIL ", detail)
	if not value:
		failures += 1

func touch(index: int, point: Vector2, pressed: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	root.push_input(event, true)

func run() -> void:
	var app := load("res://scenes/main/main.tscn").instantiate() as AppController
	var path := OS.get_cache_dir().path_join("rd-mobile-" + str(Time.get_ticks_usec()))
	DirAccess.make_dir_recursive_absolute(path)
	app.data_store = GameDataStore.new(path)
	root.add_child(app)
	await process_frame
	var menu := app.menu_shell
	menu._sound_btn.pressed.emit()
	check(AudioServer.is_bus_mute(0) and menu._sound_btn.text == "OFF", "Home mutes music and effects")
	menu._sound_btn.pressed.emit()
	check(not AudioServer.is_bus_mute(0) and menu._sound_btn.text == "ON", "Home restores sound")
	for key in ["musicEnabled", "sfxEnabled"]:
		var bus := AudioServer.get_bus_index("Music" if key == "musicEnabled" else "SFX")
		var btn: Button = menu._settings_toggles[key]
		btn.button_pressed = false
		check(AudioServer.is_bus_mute(bus) and btn.get_node("State").text == "OFF", key + " off")
		btn.button_pressed = true
		check(not AudioServer.is_bus_mute(bus), key + " on")
	menu.show_screen(MenuShell.Screen.NONE, false)
	app._on_menu_start_practice()
	for left in [false, true]:
		app._apply_control_layout(left)
		app._on_practice_mode_requested(PracticeController.Exercise.GRAB)
		var stick := app.virtual_joystick.get_global_rect().get_center() + Vector2(90, 0)
		var grab := app.grab_button.get_global_rect().get_center()
		touch(0, stick, true)
		touch(1, grab, true)
		check(app.grab_button.is_held() and app.virtual_joystick.direction.x > 0.75, "two fingers, left handed " + str(left))
		for i in range(60):
			app._physics_process(GameConfig.FIXED_DT)
		check(app.practice_ctrl.completed, "hold while approaching picks up rumal")
		touch(1, grab, false)
		touch(0, stick, false)
		app._on_practice_retry_requested()
		app.practice_ctrl.simulation.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS
		touch(1, grab, true)
		touch(1, grab, false)
		app._physics_process(GameConfig.FIXED_DT)
		check(app.practice_ctrl.completed, "quick in-range tap")
		app._on_practice_retry_requested()
		app.practice_ctrl.simulation.positions[MatchTypes.Side.LEFT] = GameConfig.RUMAL_START_POS
		touch(1, grab, true)
		app.human_input.on_contest_started()
		app._physics_process(GameConfig.FIXED_DT)
		check(not app.practice_ctrl.completed, "countdown hold stays locked")
		touch(1, grab, false)
	app.queue_free()
	await process_frame
	var temp := DirAccess.open(path)
	for file in temp.get_files():
		temp.remove(file)
	DirAccess.remove_absolute(path)
	quit(1 if failures else 0)
