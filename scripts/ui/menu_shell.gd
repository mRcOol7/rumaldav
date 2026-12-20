class_name MenuShell
extends CanvasLayer

## Complete Phase 4 UI Navigation Shell (Royal Blue & Gold playground theme).
## Screens:
##   SPLASH, HOME, MODE_SELECT, CHARACTER_SELECT, ARENA_SELECT,
##   DIFFICULTY_SELECT, PROFILE, STATS, SETTINGS, RESULT, NONE (in active match)
##
## Features:
## - Smooth fade transitions with double-press input lock
## - Hidden screens strictly set visible=false so they never steal input
## - Safe-area awareness for display cutouts on 16:9 / 18:9 / 19.5:9 / 20:9
## - Android back navigation via go_back()
## - Uses existing splash_bg.png, app_icon.png, school.png, 6 arenas & ChatGPT v2 previews

enum Screen {
	SPLASH = 0,
	HOME = 1,
	MODE_SELECT = 2,
	CHARACTER_SELECT = 3,
	ARENA_SELECT = 4,
	DIFFICULTY_SELECT = 5,
	PROFILE = 6,
	STATS = 7,
	SETTINGS = 8,
	RESULT = 9,
	NONE = 10,
}

signal play_match_requested()
signal start_practice_requested()
signal rematch_requested()
signal arena_changed(arena_id: String)
signal character_changed(char_id: String)
signal difficulty_changed(diff_name: String)
signal local_requested()
signal settings_changed()
signal returned_home()
signal screen_changed(new_screen: int)

var data_store: GameDataStore = null
var current_screen: int = Screen.SPLASH
var is_transitioning: bool = false

var _root: Control
var _bg_rect: TextureRect
var _fade_overlay: ColorRect
var _screens: Dictionary = {}
var _back_stack: Array[int] = []
var _splash_timer: float = 0.0
var _transition_timer: float = 0.0

# Dynamic widgets updated on screen open / language switch
var _home_player_name: Label
var _home_avatar: TextureRect
var _home_logo: TextureRect
var _home_gu_title: Label
var _home_play_btn: Button
var _home_aarav: AnimatedSprite2D
var _home_kavya: AnimatedSprite2D
var _char_preview_a: AnimatedSprite2D
var _char_preview_b: AnimatedSprite2D
var _char_sel_label_a: Label
var _char_sel_label_b: Label
var _profile_name_edit: LineEdit
var _profile_stats_lbl: Label
var _stats_summary_lbl: Label
var _stats_history_box: VBoxContainer
var _sound_btn: Button
var _settings_toggles: Dictionary = {}
var _sensitivity_slider: HSlider
var _settings_lang_btn: Button
var _settings_reset_dialog: Control
var _info_dialog: Control
var _info_title: Label
var _info_body: Label

var _res_title: Label
var _res_score: Label
var _res_metrics: Label
var _res_char_anim: AnimatedSprite2D
var _res_particles: Array[Dictionary] = []
var _res_confetti_node: Control

# Cached arena thumbnails so full-res PNGs aren't kept simultaneously in memory
var _arena_thumbs: Dictionary = {}


func _ready() -> void:
	layer = 30
	_build_shell()
	show_screen(Screen.SPLASH, false)


func bind_store(store: GameDataStore) -> void:
	data_store = store
	if data_store != null:
		Loc.set_language(str(data_store.settings.get("language", "en")))
		_refresh_dynamic_ui()


var content := Control.new()

func _build_shell() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)

	# Shared dimmed school backdrop behind menus
	_bg_rect = TextureRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://rumal_art/arenas/school.png"):
		_bg_rect.texture = load("res://rumal_art/arenas/school.png") as Texture2D
	_bg_rect.modulate = Color(0.55, 0.56, 0.64, 1.0)
	_root.add_child(_bg_rect)
	content.set_anchors_preset(Control.PRESET_FULL_RECT)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(content)

	_screens[Screen.SPLASH] = _build_splash()
	_screens[Screen.HOME] = _build_home()
	_screens[Screen.MODE_SELECT] = _build_mode_select()
	_screens[Screen.CHARACTER_SELECT] = _build_character_select()
	_screens[Screen.ARENA_SELECT] = _build_arena_select()
	_screens[Screen.DIFFICULTY_SELECT] = _build_difficulty_select()
	_screens[Screen.PROFILE] = _build_profile()
	_screens[Screen.STATS] = _build_stats()
	_screens[Screen.SETTINGS] = _build_settings()
	_screens[Screen.RESULT] = _build_result()

	for k in _screens.keys():
		var scr: Control = _screens[k]
		scr.set_anchors_preset(Control.PRESET_FULL_RECT)
		scr.visible = false
		if k == Screen.SPLASH:
			_root.add_child(scr)
		else:
			content.add_child(scr)

	_fade_overlay = ColorRect.new()
	_fade_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_overlay.color = Color(0.03, 0.08, 0.22, 0.0)
	_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade_overlay)


func _process(delta: float) -> void:
	if _transition_timer > 0.0:
		_transition_timer = maxf(0.0, _transition_timer - delta)
		_fade_overlay.color.a = sin((_transition_timer / 0.18) * PI) * 0.45
		if _transition_timer <= 0.0:
			is_transitioning = false
			_fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	if current_screen == Screen.SPLASH:
		_splash_timer += delta
		if _splash_timer >= 0.85:
			show_screen(Screen.HOME, false)

	if current_screen == Screen.RESULT and _res_confetti_node != null and not _res_particles.is_empty():
		for p in _res_particles:
			var pos: Vector2 = p["pos"]
			pos.y += float(p["vy"]) * delta
			pos.x += sin(pos.y * 0.04) * 28.0 * delta
			if pos.y > 760.0:
				pos.y = -20.0
			p["pos"] = pos
		_res_confetti_node.queue_redraw()


func show_screen(target: int, push_back: bool = true) -> void:
	if is_transitioning and target != Screen.NONE:
		return

	if push_back and current_screen != Screen.NONE and current_screen != Screen.SPLASH and current_screen != target:
		_back_stack.append(current_screen)

	current_screen = target
	_refresh_dynamic_ui()

	var in_match: bool = (target == Screen.NONE)
	_root.visible = not in_match
	_bg_rect.visible = (target != Screen.SPLASH and not in_match)

	for k in _screens.keys():
		var scr: Control = _screens[k]
		var active: bool = (k == target)
		scr.visible = active
		scr.mouse_filter = Control.MOUSE_FILTER_STOP if active else Control.MOUSE_FILTER_IGNORE

	if not in_match and target != Screen.SPLASH:
		is_transitioning = true
		_transition_timer = 0.18
		_fade_overlay.mouse_filter = Control.MOUSE_FILTER_STOP

	screen_changed.emit(target)


func go_back() -> bool:
	if current_screen == Screen.SETTINGS:
		for dialog: Control in [_info_dialog, _settings_reset_dialog]:
			if dialog.visible:
				dialog.hide()
				return true
	if current_screen == Screen.NONE or current_screen == Screen.SPLASH or current_screen == Screen.HOME:
		return false
	if _back_stack.is_empty():
		show_screen(Screen.HOME, false)
	else:
		var prev: int = _back_stack.pop_back()
		show_screen(prev, false)
	return true


func open_result_screen(summary: MatchTypes.MatchSummary, player_id: String, grabs: int, escapes: int, catches: int, duration_sec: float) -> void:
	if summary == null:
		return
	var won: bool = (summary.winner_participant_id == player_id)
	var is_draw: bool = summary.winner_participant_id.is_empty()
	_res_title.text = Loc.t("victory") if won else (Loc.t("draw") if is_draw else Loc.t("defeat"))
	_res_title.add_theme_color_override("font_color", UIThemeHelper.GOLD if won else (Color.WHITE if is_draw else Color(1.0, 0.52, 0.45)))
	_res_score.text = "%d  -  %d" % [summary.score_a, summary.score_b]
	_res_metrics.text = "Grabs: %d   •   Escapes: %d   •   Catches: %d   •   Time: %.1fs" % [grabs, escapes, catches, duration_sec]

	var char_id: String = str(data_store.profile.get("selectedCharacter", "aarav")) if data_store != null else "aarav"
	if _res_char_anim != null:
		_res_char_anim.sprite_frames = CharacterAnimator.build_sprite_frames(char_id)
		_res_char_anim.play("victory" if won else ("idle" if is_draw else "defeat"))

	_res_particles.clear()
	if won and (data_store == null or not bool(data_store.settings.get("reducedMotion", false))):
		var colors: Array[Color] = [UIThemeHelper.GOLD, Color(0.18, 0.65, 1.0), Color(0.95, 0.25, 0.25), Color(0.32, 0.95, 0.52)]
		for i in range(36):
			_res_particles.append({
				"pos": Vector2(randf_range(60, 1220), randf_range(-120, 420)),
				"vy": randf_range(90.0, 180.0),
				"size": randf_range(6.0, 11.0),
				"color": colors[i % colors.size()],
			})

	_back_stack.clear()
	show_screen(Screen.RESULT, false)


func _refresh_dynamic_ui() -> void:
	if data_store == null:
		return
	var local := _root.find_child("LocalPlay", true, false) as Button
	if local:
		local.text = "સ્થાનિક રમત" if Loc.get_language() == "gu" else "LOCAL MULTIPLAYER"
	var p_name: String = str(data_store.profile.get("playerName", "Player"))
	var p_char: String = str(data_store.profile.get("selectedCharacter", "aarav"))
	if _home_player_name != null:
		_home_player_name.text = p_name
	if _home_avatar != null:
		_home_avatar.texture = UIThemeHelper.load_avatar(p_char)
	if _home_gu_title != null:
		_home_gu_title.visible = (Loc.get_language() == "gu")
	if _home_play_btn != null and _home_play_btn.has_node("Caption"):
		(_home_play_btn.get_node("Caption") as Label).text = Loc.t("play")
	if _char_sel_label_a != null:
		_char_sel_label_a.text = "AARAV  •  SELECTED" if p_char == "aarav" else "AARAV"
	if _char_sel_label_b != null:
		_char_sel_label_b.text = "KAVYA  •  SELECTED" if p_char == "kavya" else "KAVYA"
	if _profile_name_edit != null and not _profile_name_edit.has_focus():
		_profile_name_edit.text = p_name
	if _profile_stats_lbl != null:
		var st: Dictionary = data_store.statistics
		_profile_stats_lbl.text = "Matches: %d   |   Wins: %d   |   Losses: %d   |   Draws: %d\nWin Rate: %.1f%%   |   Streak: %d   |   Best Streak: %d" % [
			int(st.get("matches", 0)), int(st.get("wins", 0)), int(st.get("losses", 0)), int(st.get("draws", 0)),
			data_store.get_win_percentage(), int(data_store.profile.get("currentStreak", 0)), int(data_store.profile.get("bestStreak", 0)),
		]
	if _stats_summary_lbl != null:
		var st2: Dictionary = data_store.statistics
		_stats_summary_lbl.text = "Matches: %d  |  Grabs: %d  |  Escapes: %d  |  Catches: %d\nMissed: %d  |  Fakes: %d  |  Fastest Escape: %.2fs  |  Playtime: %.0fs" % [
			int(st2.get("matches", 0)), int(st2.get("grabs", 0)), int(st2.get("escapes", 0)), int(st2.get("catches", 0)),
			int(st2.get("missedGrabs", 0)), int(st2.get("fakeGrabs", 0)),
			float(st2.get("fastestEscapeSeconds", 0.0)), float(st2.get("totalPlaytimeSeconds", 0.0)),
		]
	if _stats_history_box != null:
		for ch in _stats_history_box.get_children():
			ch.queue_free()
		for item in data_store.history:
			if item is Dictionary:
				var line := "%s  %d-%d  (%s • %s • %.1fs)" % [
					"WIN" if str(item.get("winnerParticipantId", "")) == "aarav" or str(item.get("winnerParticipantId", "")) == "player" else ("DRAW" if str(item.get("winnerParticipantId", "")).is_empty() else "LOSS"),
					int(item.get("scoreA", 0)), int(item.get("scoreB", 0)),
					str(item.get("difficulty", "Medium")),
					str(item.get("arena", "school")).capitalize(),
					float(item.get("durationSeconds", 0.0)),
				]
				_stats_history_box.add_child(UIThemeHelper.make_label(line, 15, Color(0.92, 0.94, 0.98)))
	_refresh_switches()
	_sensitivity_slider.set_value_no_signal(float(data_store.settings.get("joystickSensitivity", 1.0)))
	if _settings_lang_btn != null:
		_settings_lang_btn.text = "Language: ગુજરાતી (GU)" if Loc.get_language() == "gu" else "Language: English (EN)"


# --- Screen Builders ---

func _build_splash() -> Control:
	var c := Control.new()
	var splash := TextureRect.new()
	splash.set_anchors_preset(Control.PRESET_FULL_RECT)
	splash.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	splash.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	if ResourceLoader.exists("res://assets/art/ui/splash_bg.png"):
		splash.texture = load("res://assets/art/ui/splash_bg.png") as Texture2D
	c.add_child(splash)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(center)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	center.add_child(vb)
	var logo := TextureRect.new()
	logo.custom_minimum_size = Vector2(460, 175)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists("res://assets/art/ui/rumal_daav_logo.png"):
		logo.texture = load("res://assets/art/ui/rumal_daav_logo.png") as Texture2D
	vb.add_child(logo)
	var gu_splash := UIThemeHelper.make_label("રૂમાલ દાવ", 36, UIThemeHelper.GOLD, 8, true)
	gu_splash.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(gu_splash)
	return c


func _sound_on() -> bool:
	var prefs := data_store.settings
	return not prefs.masterMuted and (prefs.musicEnabled or prefs.sfxEnabled)


func _refresh_switches() -> void:
	var prefs := data_store.settings
	_sound_btn.text = "ON" if _sound_on() else "OFF"
	_sound_btn.self_modulate = Color.WHITE if _sound_on() else Color(0.82, 0.84, 0.92)
	for key in _settings_toggles:
		var btn: Button = _settings_toggles[key]
		var enabled := bool(prefs.get(key, false))
		if key in ["musicEnabled", "sfxEnabled"] and prefs.masterMuted:
			enabled = false
		btn.set_pressed_no_signal(enabled)
		var state := btn.get_node("State") as Label
		state.text = "ON" if enabled else "OFF"
		state.add_theme_color_override("font_color", Color(0.04, 0.16, 0.29) if enabled else Color.WHITE)
		var pill := StyleBoxFlat.new()
		pill.set_corner_radius_all(25)
		pill.bg_color = Color(0.48, 0.98, 0.77) if enabled else Color(0.19, 0.31, 0.48)
		state.add_theme_stylebox_override("normal", pill)


func _toggle_sound() -> void:
	var prefs := data_store.settings
	prefs.masterMuted = _sound_on()
	if not prefs.masterMuted and not prefs.musicEnabled and not prefs.sfxEnabled:
		prefs.musicEnabled = true
		prefs.sfxEnabled = true
	_save_switches()


func _change_switch(on: bool, key: String) -> void:
	var prefs := data_store.settings
	if key in ["musicEnabled", "sfxEnabled"] and prefs.masterMuted:
		prefs.masterMuted = false
		prefs.musicEnabled = false
		prefs.sfxEnabled = false
	prefs[key] = on
	_save_switches()


func _save_switches() -> void:
	data_store.save_settings()
	_refresh_switches()
	settings_changed.emit()


func _build_home() -> Control:
	var c := Control.new()

	# Top-left profile button
	var prof_btn := UIThemeHelper.make_blue_button("", Vector2(288, 82), 16)
	prof_btn.position = Vector2(24, 18)
	prof_btn.pressed.connect(func(): show_screen(Screen.PROFILE))
	c.add_child(prof_btn)
	var pr := HBoxContainer.new()
	pr.set_anchors_preset(Control.PRESET_FULL_RECT)
	pr.offset_left = 10
	pr.offset_right = -10
	pr.alignment = BoxContainer.ALIGNMENT_BEGIN
	pr.add_theme_constant_override("separation", 10)
	pr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prof_btn.add_child(pr)
	_home_avatar = TextureRect.new()
	_home_avatar.custom_minimum_size = Vector2(64, 64)
	_home_avatar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_home_avatar.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_home_avatar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pr.add_child(_home_avatar)
	_home_player_name = UIThemeHelper.make_label("Player", 26, Color.WHITE)
	_home_player_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_home_player_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_home_player_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pr.add_child(_home_player_name)

	# Top-right Settings / Sound / Language
	var tr := HBoxContainer.new()
	tr.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -376
	tr.offset_top = 18
	tr.offset_right = -24
	tr.offset_bottom = 96
	tr.add_theme_constant_override("separation", 10)
	c.add_child(tr)
	var lang_btn := UIThemeHelper.make_blue_button("EN/GU", Vector2(108, 76), 23)
	lang_btn.pressed.connect(_toggle_language)
	tr.add_child(lang_btn)
	_sound_btn = UIThemeHelper.make_blue_button("ON", Vector2(142, 76), 22)
	_sound_btn.icon = UIThemeHelper.load_icon("res://rumal_art/ui/sound.tres")
	_sound_btn.expand_icon = true
	_sound_btn.add_theme_constant_override("icon_max_width", 52)
	_sound_btn.pressed.connect(_toggle_sound)
	tr.add_child(_sound_btn)
	var set_btn := UIThemeHelper.make_blue_button("", Vector2(82, 76), 15)
	set_btn.icon = UIThemeHelper.load_icon("res://rumal_art/ui/settings.tres")
	set_btn.expand_icon = true
	set_btn.pressed.connect(func(): show_screen(Screen.SETTINGS))
	tr.add_child(set_btn)

	# Center Illustrated Logo & Native Gujarati Bold Title
	_home_logo = TextureRect.new()
	_home_logo.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_home_logo.offset_left = -260
	_home_logo.offset_top = 72
	_home_logo.offset_right = 260
	_home_logo.offset_bottom = 265
	_home_logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_home_logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_home_logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://assets/art/ui/rumal_daav_logo.png"):
		_home_logo.texture = load("res://assets/art/ui/rumal_daav_logo.png") as Texture2D
	c.add_child(_home_logo)

	_home_gu_title = UIThemeHelper.make_label("રૂમાલ દાવ", 38, UIThemeHelper.GOLD, 8, true)
	_home_gu_title.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_home_gu_title.offset_left = -260
	_home_gu_title.offset_top = 258
	_home_gu_title.offset_right = 260
	_home_gu_title.offset_bottom = 312
	_home_gu_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_home_gu_title.visible = (Loc.get_language() == "gu")
	c.add_child(_home_gu_title)

	_home_aarav = AnimatedSprite2D.new()
	_home_aarav.sprite_frames = CharacterAnimator.build_sprite_frames("aarav")

	_home_aarav.scale = Vector2(0.75, 0.75)
	_home_aarav.play("run")
	c.add_child(_home_aarav)

	_home_kavya = AnimatedSprite2D.new()
	_home_kavya.sprite_frames = CharacterAnimator.build_sprite_frames("kavya")

	_home_kavya.scale = Vector2(0.75, 0.75)
	_home_kavya.flip_h = true
	_home_kavya.play("run")
	c.add_child(_home_kavya)
	c.resized.connect(func():
		_home_aarav.position = c.size * Vector2(0.195, 0.583)
		_home_kavya.position = c.size * Vector2(0.805, 0.583)
	)

	# Bottom navigation row
	var bot := HBoxContainer.new()
	bot.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bot.offset_left = -575
	bot.offset_top = -143
	bot.offset_right = 575
	bot.offset_bottom = -34
	bot.alignment = BoxContainer.ALIGNMENT_CENTER
	bot.add_theme_constant_override("separation", 14)
	c.add_child(bot)

	_home_play_btn = UIThemeHelper.make_ninepatch_gold_button(Loc.t("play"), Vector2(244, 106), 34)
	_home_play_btn.pressed.connect(func(): show_screen(Screen.MODE_SELECT))
	bot.add_child(_home_play_btn)

	var prac_btn := UIThemeHelper.make_blue_button("PRACTICE", Vector2(213, 96), 24)
	prac_btn.icon = UIThemeHelper.load_icon("res://rumal_art/ui/tutorial.tres")
	prac_btn.expand_icon = true
	prac_btn.pressed.connect(func():
		show_screen(Screen.NONE, false)
		start_practice_requested.emit()
	)
	bot.add_child(prac_btn)

	var char_btn := UIThemeHelper.make_blue_button("CHARACTERS", Vector2(257, 96), 24)
	char_btn.icon = UIThemeHelper.load_icon("res://rumal_art/ui/teams.tres")
	char_btn.expand_icon = true
	char_btn.pressed.connect(func(): show_screen(Screen.CHARACTER_SELECT))
	bot.add_child(char_btn)

	var arena_btn := UIThemeHelper.make_blue_button("ARENAS", Vector2(194, 96), 24)
	arena_btn.icon = UIThemeHelper.load_icon("res://assets/court.svg")
	arena_btn.expand_icon = true
	arena_btn.pressed.connect(func(): show_screen(Screen.ARENA_SELECT))
	bot.add_child(arena_btn)

	var stats_btn := UIThemeHelper.make_blue_button("STATS", Vector2(167, 96), 24)
	stats_btn.icon = UIThemeHelper.load_icon("res://rumal_art/ui/trophy.tres")
	stats_btn.expand_icon = true
	stats_btn.pressed.connect(func(): show_screen(Screen.STATS))
	bot.add_child(stats_btn)
	for btn in [prac_btn, char_btn, arena_btn, stats_btn]:
		btn.add_theme_constant_override("icon_max_width", 52)
		btn.add_theme_constant_override("h_separation", 8)
		for style_name in ["normal", "hover", "pressed"]:
			var style: StyleBox = btn.get_theme_stylebox(style_name)
			style.content_margin_left = 10
			style.content_margin_right = 10

	return c


func _make_modal_frame(title_text: String) -> Array:
	var c := Control.new()
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style())
	panel.custom_minimum_size = Vector2(1020, 590) if title_text == "SETTINGS" else Vector2(760, 460)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)
	var header := HBoxContainer.new()
	vb.add_child(header)
	var back_btn := UIThemeHelper.make_blue_button("BACK", Vector2(126, 58), 21)
	back_btn.pressed.connect(func(): go_back())
	header.add_child(back_btn)
	var title := UIThemeHelper.make_label(title_text, 32, UIThemeHelper.GOLD, 4)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(title)
	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(126, 1)
	header.add_child(spacer)
	return [c, vb]


func _build_mode_select() -> Control:
	var frame := _make_modal_frame("SELECT MODE")
	var vb: VBoxContainer = frame[1]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	vb.add_child(grid)

	var vs_cpu := UIThemeHelper.make_gold_button("VS COMPUTER", Vector2(320, 96), 24)
	vs_cpu.pressed.connect(func(): show_screen(Screen.DIFFICULTY_SELECT))
	grid.add_child(vs_cpu)

	var prac := UIThemeHelper.make_blue_button("PRACTICE MODE", Vector2(320, 96), 22)
	prac.pressed.connect(func():
		show_screen(Screen.NONE, false)
		start_practice_requested.emit()
	)
	grid.add_child(prac)

	var local_mp := UIThemeHelper.make_blue_button("LOCAL MULTIPLAYER", Vector2(320, 96), 17)
	local_mp.name = "LocalPlay"
	local_mp.add_theme_font_override("font", UIThemeHelper.get_gujarati_bold())
	local_mp.pressed.connect(func(): local_requested.emit())
	grid.add_child(local_mp)

	var online_mp := UIThemeHelper.make_blue_button("ONLINE MULTIPLAYER\n(COMING SOON)", Vector2(320, 96), 17)
	online_mp.disabled = true
	grid.add_child(online_mp)

	var qp := UIThemeHelper.make_gold_button("QUICK PLAY (SAVED PREFS)", Vector2(340, 56), 18)
	qp.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	qp.pressed.connect(func():
		show_screen(Screen.NONE, false)
		play_match_requested.emit()
	)
	vb.add_child(qp)
	return frame[0]


func _build_character_select() -> Control:
	var frame := _make_modal_frame("SELECT CHARACTER")
	var vb: VBoxContainer = frame[1]
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 36)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(row)

	for char_id in ["aarav", "kavya"]:
		var card := VBoxContainer.new()
		card.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_theme_constant_override("separation", 10)
		row.add_child(card)
		var holder := Control.new()
		holder.custom_minimum_size = Vector2(220, 210)
		card.add_child(holder)
		var sp := AnimatedSprite2D.new()
		sp.sprite_frames = CharacterAnimator.build_sprite_frames(char_id)
		sp.position = Vector2(110, 118)
		sp.scale = Vector2(0.68, 0.68)
		sp.play("victory")
		holder.add_child(sp)
		var lbl := UIThemeHelper.make_label(char_id.to_upper(), 20, UIThemeHelper.GOLD)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.add_child(lbl)
		var pick := UIThemeHelper.make_gold_button("CHOOSE " + char_id.to_upper(), Vector2(220, 50), 17)
		var cid: String = char_id
		pick.pressed.connect(func():
			if data_store != null:
				data_store.set_selected_character(cid)
			character_changed.emit(cid)
			_refresh_dynamic_ui()
		)
		card.add_child(pick)
		if char_id == "aarav":
			_char_preview_a = sp
			_char_sel_label_a = lbl
		else:
			_char_preview_b = sp
			_char_sel_label_b = lbl

	return frame[0]


func _build_arena_select() -> Control:
	var frame := _make_modal_frame("SELECT ARENA")
	var vb: VBoxContainer = frame[1]
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	vb.add_child(grid)

	for aid in ArenaRenderer.ARENA_IDS:
		var btn := UIThemeHelper.make_blue_button(str(ArenaRenderer.ARENA_LABELS.get(aid, aid)), Vector2(220, 146), 15)
		var path: String = "res://rumal_art/arenas/%s.png" % aid
		if ResourceLoader.exists(path):
			var tex := TextureRect.new()
			tex.texture = _get_cached_thumb(aid, path)
			tex.set_anchors_preset(Control.PRESET_FULL_RECT)
			tex.offset_left = 6
			tex.offset_top = 6
			tex.offset_right = -6
			tex.offset_bottom = -34
			tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(tex)
			var caption := Label.new()
			caption.text = btn.text
			btn.text = ""
			caption.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
			caption.offset_top = -34
			caption.offset_bottom = -5
			caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			caption.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(caption)
		var captured_id: String = aid
		btn.pressed.connect(func():
			if data_store != null:
				data_store.set_selected_arena(captured_id)
			arena_changed.emit(captured_id)
			go_back()
		)
		grid.add_child(btn)

	return frame[0]


func _get_cached_thumb(aid: String, path: String) -> Texture2D:
	if _arena_thumbs.has(aid):
		return _arena_thumbs[aid]
	if ResourceLoader.exists(path):
		var res_tex := load(path) as Texture2D
		if res_tex != null:
			_arena_thumbs[aid] = res_tex
			return res_tex
	return null


func _build_difficulty_select() -> Control:
	var frame := _make_modal_frame("SELECT DIFFICULTY")
	var vb: VBoxContainer = frame[1]
	var rows: Array[Array] = [
		["Easy", Loc.t("easy_desc")],
		["Medium", Loc.t("medium_desc")],
		["Hard", Loc.t("hard_desc")],
	]
	for item in rows:
		var dname: String = item[0]
		var desc: String = item[1]
		var btn := UIThemeHelper.make_gold_button("%s\n%s" % [dname.to_upper(), desc], Vector2(680, 86), 18)
		btn.pressed.connect(func():
			if data_store != null:
				data_store.set_selected_difficulty(dname)
			difficulty_changed.emit(dname)
			show_screen(Screen.NONE, false)
			play_match_requested.emit()
		)
		vb.add_child(btn)
	return frame[0]


func _build_profile() -> Control:
	var frame := _make_modal_frame("PLAYER PROFILE")
	var vb: VBoxContainer = frame[1]
	var name_row := HBoxContainer.new()
	name_row.alignment = BoxContainer.ALIGNMENT_CENTER
	name_row.add_theme_constant_override("separation", 12)
	vb.add_child(name_row)
	name_row.add_child(UIThemeHelper.make_label("Player Name:", 20, Color.WHITE))
	_profile_name_edit = LineEdit.new()
	_profile_name_edit.custom_minimum_size = Vector2(260, 46)
	_profile_name_edit.max_length = 18
	name_row.add_child(_profile_name_edit)
	var save_btn := UIThemeHelper.make_gold_button("SAVE", Vector2(120, 46), 18)
	save_btn.pressed.connect(func():
		if data_store != null:
			data_store.set_player_name(_profile_name_edit.text)
		_refresh_dynamic_ui()
	)
	name_row.add_child(save_btn)

	_profile_stats_lbl = UIThemeHelper.make_label("", 22, Color(0.95, 0.96, 1.0))
	_profile_stats_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_profile_stats_lbl)
	return frame[0]


func _build_stats() -> Control:
	var frame := _make_modal_frame("STATISTICS & HISTORY")
	var vb: VBoxContainer = frame[1]
	_stats_summary_lbl = UIThemeHelper.make_label("", 18, UIThemeHelper.GOLD)
	_stats_summary_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_stats_summary_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)
	_stats_history_box = VBoxContainer.new()
	_stats_history_box.add_theme_constant_override("separation", 6)
	scroll.add_child(_stats_history_box)
	return frame[0]


func _build_settings() -> Control:
	var frame := _make_modal_frame("SETTINGS")
	var vb: VBoxContainer = frame[1]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 10)
	vb.add_child(grid)

	_settings_lang_btn = UIThemeHelper.make_blue_button("Language: English (EN)", Vector2(468, 84), 24)
	_settings_lang_btn.pressed.connect(_toggle_language)
	_settings_lang_btn.add_theme_font_override("font", UIThemeHelper.get_gujarati_bold())
	grid.add_child(_settings_lang_btn)

	var toggles: Array[Array] = [
		["sfxEnabled", "Sound Effects"],
		["musicEnabled", "Background Music"],
		["vibrationEnabled", "Vibration"],
		["reducedMotion", "Reduced Motion"],
		["leftHanded", "Left-Handed Controls"],
	]
	for t in toggles:
		var key: String = t[0]
		var lbl_txt: String = t[1]
		var cb := UIThemeHelper.make_blue_button(lbl_txt, Vector2(468, 84), 25)
		cb.toggle_mode = true
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cb.text = "   " + lbl_txt
		var state := UIThemeHelper.make_label("", 24, Color.WHITE)
		state.name = "State"
		state.mouse_filter = Control.MOUSE_FILTER_IGNORE
		state.set_anchors_preset(Control.PRESET_RIGHT_WIDE)
		state.offset_top = 16
		state.offset_bottom = -18
		state.offset_left = -104
		state.offset_right = -16
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cb.add_child(state)
		_settings_toggles[key] = cb
		cb.toggled.connect(_change_switch.bind(key))
		grid.add_child(cb)

	var sens_row := HBoxContainer.new()
	sens_row.add_theme_constant_override("separation", 12)
	vb.add_child(sens_row)
	sens_row.add_child(UIThemeHelper.make_label("Joystick Sensitivity", 24, Color.WHITE))
	var slider := HSlider.new()
	slider.custom_minimum_size.y = 66
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.32, 0.48, 0.78)
	track.set_corner_radius_all(7)
	track.set_content_margin_all(7)
	slider.add_theme_stylebox_override("slider", track)
	var knob := GradientTexture2D.new()
	knob.width = 42
	knob.height = 42
	knob.fill = GradientTexture2D.FILL_RADIAL
	knob.fill_from = Vector2(0.5, 0.5)
	knob.fill_to = Vector2(1.0, 0.5)
	knob.gradient = Gradient.new()
	knob.gradient.offsets = PackedFloat32Array([0, 0.77, 0.82, 0.94, 1])
	knob.gradient.colors = PackedColorArray([Color.YELLOW, UIThemeHelper.GOLD, Color.WHITE, Color.WHITE, Color.TRANSPARENT])
	slider.add_theme_icon_override("grabber", knob)
	slider.add_theme_icon_override("grabber_highlight", knob)
	slider.min_value = 0.6
	slider.max_value = 1.6
	slider.step = 0.1
	_sensitivity_slider = slider
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(func(val: float):
		if data_store != null:
			data_store.settings["joystickSensitivity"] = val
			data_store.save_settings()
			settings_changed.emit()
	)
	sens_row.add_child(slider)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 12)
	vb.add_child(btn_row)

	var htp_btn := UIThemeHelper.make_blue_button("HOW TO PLAY", Vector2(268, 72), 22)
	htp_btn.pressed.connect(func(): _show_info("HOW TO PLAY", "Hold GRAB as you approach the red rumal, or tap when GRAB glows green.\nRun back across YOUR home line to score, or tag the carrier before they escape!"))
	btn_row.add_child(htp_btn)

	var abt_btn := UIThemeHelper.make_blue_button("ABOUT", Vector2(268, 72), 22)
	abt_btn.pressed.connect(func(): _show_info("ABOUT RUMAL DAAV", "Offline-first 1v1 Indian playground chase duel.\nBuilt with Godot 4.8. No ads, no accounts, no tracking."))
	btn_row.add_child(abt_btn)

	var rst_btn := UIThemeHelper.make_blue_button("RESET STATS", Vector2(268, 72), 22)
	rst_btn.pressed.connect(func(): _settings_reset_dialog.visible = true)
	btn_row.add_child(rst_btn)

	# Confirm reset dialog
	_settings_reset_dialog = _make_confirm_dialog("Reset all matches, streaks & history?", func():
		if data_store != null:
			data_store.reset_statistics()
		_refresh_dynamic_ui()
		_settings_reset_dialog.visible = false
	)
	frame[0].add_child(_settings_reset_dialog)

	_info_dialog = _make_info_dialog()
	frame[0].add_child(_info_dialog)
	return frame[0]


func _build_result() -> Control:
	var c := Control.new()
	_res_confetti_node = _ConfettiLayer.new()
	_res_confetti_node.set_anchors_preset(Control.PRESET_FULL_RECT)
	_res_confetti_node.particles = _res_particles
	_res_confetti_node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_res_confetti_node)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style())
	panel.custom_minimum_size = Vector2(560, 390)
	center.add_child(panel)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	panel.add_child(vb)

	_res_title = UIThemeHelper.make_label("VICTORY!", 42, UIThemeHelper.GOLD, 8)
	_res_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_res_title)

	var holder := Control.new()
	holder.custom_minimum_size = Vector2(180, 120)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vb.add_child(holder)
	_res_char_anim = AnimatedSprite2D.new()
	_res_char_anim.position = Vector2(90, 68)
	_res_char_anim.scale = Vector2(0.45, 0.45)
	holder.add_child(_res_char_anim)

	_res_score = UIThemeHelper.make_label("3  -  1", 40, Color.WHITE)
	_res_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_res_score)
	_res_metrics = UIThemeHelper.make_label("", 16, Color(0.92, 0.94, 0.98))
	_res_metrics.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_res_metrics)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	vb.add_child(row)
	var rm_btn := UIThemeHelper.make_gold_button("REMATCH", Vector2(160, 50), 18)
	rm_btn.pressed.connect(func():
		show_screen(Screen.NONE, false)
		rematch_requested.emit()
	)
	row.add_child(rm_btn)
	var ar_btn := UIThemeHelper.make_blue_button("ARENA", Vector2(130, 50), 16)
	ar_btn.pressed.connect(func(): show_screen(Screen.ARENA_SELECT))
	row.add_child(ar_btn)
	var hm_btn := UIThemeHelper.make_blue_button("HOME", Vector2(130, 50), 16)
	hm_btn.pressed.connect(func():
		show_screen(Screen.HOME, false)
		returned_home.emit()
	)
	row.add_child(hm_btn)
	return c


func _toggle_language() -> void:
	var next_lang: String = "gu" if Loc.get_language() == "en" else "en"
	Loc.set_language(next_lang)
	if data_store != null:
		data_store.settings["language"] = next_lang
		data_store.save_settings()
	_refresh_dynamic_ui()
	settings_changed.emit()


func _make_confirm_dialog(msg: String, on_yes: Callable) -> Control:
	var ov := ColorRect.new()
	ov.color = Color(0, 0, 0, 0.6)
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.visible = false
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style())
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	p.add_child(vb)
	vb.add_child(UIThemeHelper.make_label(msg, 26, Color.WHITE))
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	vb.add_child(row)
	var yes := UIThemeHelper.make_gold_button("YES, RESET", Vector2(230, 74), 24)
	yes.pressed.connect(on_yes)
	row.add_child(yes)
	var no := UIThemeHelper.make_blue_button("CANCEL", Vector2(220, 74), 24)
	no.pressed.connect(func(): ov.visible = false)
	row.add_child(no)
	return ov


func _make_info_dialog() -> Control:
	var ov := ColorRect.new()
	ov.color = Color(0, 0, 0, 0.6)
	ov.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.visible = false
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	ov.add_child(cc)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIThemeHelper.make_panel_style())
	p.custom_minimum_size = Vector2(760, 320)
	cc.add_child(p)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	p.add_child(vb)
	_info_title = UIThemeHelper.make_label("", 32, UIThemeHelper.GOLD)
	_info_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_info_title)
	_info_body = UIThemeHelper.make_label("", 25, Color.WHITE)
	_info_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_info_body)
	var ok := UIThemeHelper.make_gold_button("CLOSE", Vector2(220, 72), 24)
	ok.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ok.pressed.connect(func(): ov.visible = false)
	vb.add_child(ok)
	return ov


func _show_info(t: String, b: String) -> void:
	_info_title.text = t
	_info_body.text = b
	_info_dialog.visible = true


class _ConfettiLayer:
	extends Control
	var particles: Array = []

	func _draw() -> void:
		for p in particles:
			var pos: Vector2 = p["pos"]
			var sz: float = float(p["size"])
			draw_rect(Rect2(pos - Vector2(sz, sz) * 0.5, Vector2(sz, sz * 0.6)), p["color"])
