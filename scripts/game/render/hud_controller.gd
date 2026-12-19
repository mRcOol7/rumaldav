class_name HudController
extends CanvasLayer

## Clean mobile-game-style HUD inspired by the reference image:
## - Pill scoreboard at top center: [YOU 1] [0:09] [1 CPU]
## - Circular Pause button (||) at top right
## - Development hints & debug stats hidden during normal gameplay (toggle with F3)

signal pause_toggled()
signal resume_requested()
signal restart_round_requested()
signal rematch_requested()
signal difficulty_selected(diff: int)
signal debug_toggled()
signal practice_mode_requested(exercise: int)
signal practice_retry_requested()
signal practice_exit_requested()
signal practice_auto_pickup_toggled()
signal arena_selected(arena_id: String)
signal home_requested()

var _you_score_label: Label
var _cpu_score_label: Label
var _timer_label: Label
var _round_badge: Label
var _countdown_label: Label
var _toast_label: Label
var _debug_panel: PanelContainer
var _debug_label: Label
var _banner_panel: PanelContainer
var _banner_title: Label
var _banner_detail: Label

var top_center := HBoxContainer.new()
var pause_btn := Button.new()
var _practice_bar: PanelContainer
var _practice_label: Label
var _practice_next_btn: Button
var _practice_auto_btn: Button
var _arena_overlay: Control

var _pause_overlay: Control
var _result_overlay: Control
var _result_title: Label
var _result_score: Label
var _result_breakdown: Label
var _diff_button: Button

var _current_difficulty: int = MatchTypes.BotDifficulty.MEDIUM
var _last_score_a: int = -1
var _last_score_b: int = -1
var _last_timer_text: String = ""
var _last_round_text: String = ""
var _toast_timer: float = 0.0


func _ready() -> void:
	layer = 10
	_build_ui()


var root := Control.new()

func _build_ui() -> void:
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	# --- Pill Scoreboard (matches reference image) ---
	top_center.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_center.offset_left = -225
	top_center.offset_top = 12
	top_center.offset_right = 225
	top_center.offset_bottom = 68
	top_center.alignment = BoxContainer.ALIGNMENT_CENTER
	top_center.add_theme_constant_override("separation", 0)
	top_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(top_center)

	# Left Blue Pill (YOU)
	var you_panel := PanelContainer.new()
	var you_style := StyleBoxFlat.new()
	you_style.bg_color = GameConfig.COLOR_BLUE_TEAM
	you_style.border_color = Color(0.90, 0.96, 1.0, 0.95)
	you_style.border_width_left = 3
	you_style.border_width_top = 3
	you_style.border_width_bottom = 3
	you_style.corner_radius_top_left = 26
	you_style.corner_radius_bottom_left = 26
	you_style.content_margin_left = 24
	you_style.content_margin_right = 18
	you_style.content_margin_top = 6
	you_style.content_margin_bottom = 6
	you_panel.add_theme_stylebox_override("panel", you_style)
	you_panel.custom_minimum_size = Vector2(150, 50)
	top_center.add_child(you_panel)

	var you_row := HBoxContainer.new()
	you_row.alignment = BoxContainer.ALIGNMENT_CENTER
	you_row.add_theme_constant_override("separation", 12)
	you_panel.add_child(you_row)
	you_row.add_child(_make_label("YOU", 20, Color.WHITE))
	_you_score_label = _make_label("0", 30, Color.WHITE)
	you_row.add_child(_you_score_label)

	# Centre Navy Timer Block
	var timer_panel := PanelContainer.new()
	var timer_style := StyleBoxFlat.new()
	timer_style.bg_color = Color(0.05, 0.14, 0.34, 0.98)
	timer_style.border_color = Color(0.90, 0.96, 1.0, 0.95)
	timer_style.border_width_top = 3
	timer_style.border_width_bottom = 3
	timer_style.content_margin_left = 18
	timer_style.content_margin_right = 18
	timer_style.content_margin_top = 6
	timer_style.content_margin_bottom = 6
	timer_panel.add_theme_stylebox_override("panel", timer_style)
	timer_panel.custom_minimum_size = Vector2(118, 50)
	top_center.add_child(timer_panel)

	_timer_label = _make_label("0:15", 28, Color.WHITE)
	_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_panel.add_child(_timer_label)

	# Right Gold Pill (CPU)
	var cpu_panel := PanelContainer.new()
	var cpu_style := StyleBoxFlat.new()
	cpu_style.bg_color = GameConfig.COLOR_GOLD_TEAM
	cpu_style.border_color = Color(1.0, 0.98, 0.90, 0.95)
	cpu_style.border_width_right = 3
	cpu_style.border_width_top = 3
	cpu_style.border_width_bottom = 3
	cpu_style.corner_radius_top_right = 26
	cpu_style.corner_radius_bottom_right = 26
	cpu_style.content_margin_left = 18
	cpu_style.content_margin_right = 24
	cpu_style.content_margin_top = 6
	cpu_style.content_margin_bottom = 6
	cpu_panel.add_theme_stylebox_override("panel", cpu_style)
	cpu_panel.custom_minimum_size = Vector2(150, 50)
	top_center.add_child(cpu_panel)

	var cpu_row := HBoxContainer.new()
	cpu_row.alignment = BoxContainer.ALIGNMENT_CENTER
	cpu_row.add_theme_constant_override("separation", 12)
	cpu_panel.add_child(cpu_row)
	_cpu_score_label = _make_label("0", 30, Color(0.18, 0.12, 0.02))
	cpu_row.add_child(_cpu_score_label)
	cpu_row.add_child(_make_label("CPU", 20, Color(0.18, 0.12, 0.02)))

	# Small unobtrusive round badge under scoreboard
	_round_badge = _make_label("ROUND 1 / 7", 13, Color(1.0, 0.97, 0.90, 0.88))
	_round_badge.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_round_badge.offset_left = -80
	_round_badge.offset_top = 68
	_round_badge.offset_right = 80
	_round_badge.offset_bottom = 90
	_round_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_round_badge.add_theme_constant_override("outline_size", 4)
	_round_badge.add_theme_color_override("font_outline_color", Color(0.15, 0.10, 0.04, 0.85))
	root.add_child(_round_badge)

	# Circular Pause Icon Button at Top Right (matches reference image)
	pause_btn.text = "II"
	pause_btn.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pause_btn.offset_left = -74
	pause_btn.offset_top = 12
	pause_btn.offset_right = -18
	pause_btn.offset_bottom = 68
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.add_theme_font_size_override("font_size", 22)
	pause_btn.add_theme_color_override("font_color", Color.WHITE)
	var pause_style := StyleBoxFlat.new()
	pause_style.bg_color = Color(0.06, 0.24, 0.58, 0.95)
	pause_style.border_color = Color(0.92, 0.96, 1.0, 0.95)
	pause_style.set_border_width_all(3)
	pause_style.set_corner_radius_all(28)
	pause_btn.add_theme_stylebox_override("normal", pause_style)
	pause_btn.add_theme_stylebox_override("hover", pause_style)
	pause_btn.add_theme_stylebox_override("pressed", pause_style)
	pause_btn.pressed.connect(func(): pause_toggled.emit())
	root.add_child(pause_btn)

	# --- Big Centre Countdown ---
	_countdown_label = _make_label("", 96, Color(1.0, 0.97, 0.88))
	_countdown_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_countdown_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_countdown_label.add_theme_constant_override("outline_size", 12)
	_countdown_label.add_theme_color_override("font_outline_color", Color(0.12, 0.16, 0.28, 0.92))
	_countdown_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_countdown_label)

	# --- Subtle Action Toast (e.g. "RUN HOME!", "NICE GRAB!") ---
	_toast_label = _make_label("", 24, Color(1.0, 0.94, 0.30))
	_toast_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_toast_label.offset_top = -62
	_toast_label.offset_bottom = -26
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_constant_override("outline_size", 6)
	_toast_label.add_theme_color_override("font_outline_color", Color(0.10, 0.10, 0.12, 0.92))
	root.add_child(_toast_label)

	# --- Round Result Banner ---
	_banner_panel = PanelContainer.new()
	var banner_style := StyleBoxFlat.new()
	banner_style.bg_color = Color(0.06, 0.14, 0.30, 0.94)
	banner_style.border_color = Color(1.0, 0.86, 0.24, 0.98)
	banner_style.set_border_width_all(4)
	banner_style.set_corner_radius_all(18)
	banner_style.set_content_margin_all(18)
	_banner_panel.add_theme_stylebox_override("panel", banner_style)
	_banner_panel.set_anchors_preset(Control.PRESET_CENTER)
	_banner_panel.offset_left = -210
	_banner_panel.offset_top = -62
	_banner_panel.offset_right = 210
	_banner_panel.offset_bottom = 62
	_banner_panel.visible = false
	root.add_child(_banner_panel)

	var banner_vbox := VBoxContainer.new()
	banner_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner_panel.add_child(banner_vbox)
	_banner_title = _make_label("", 32, Color(1.0, 0.92, 0.30))
	_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_vbox.add_child(_banner_title)
	_banner_detail = _make_label("", 20, Color.WHITE)
	_banner_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner_vbox.add_child(_banner_detail)

	# --- Hidden Debug Panel (only shown when F3 is pressed) ---
	_debug_panel = PanelContainer.new()
	var dbg_style := StyleBoxFlat.new()
	dbg_style.bg_color = Color(0.05, 0.08, 0.12, 0.82)
	dbg_style.set_corner_radius_all(8)
	dbg_style.set_content_margin_all(10)
	_debug_panel.add_theme_stylebox_override("panel", dbg_style)
	_debug_panel.position = Vector2(16, 16)
	_debug_panel.visible = false
	root.add_child(_debug_panel)

	_debug_label = _make_label("", 12, Color(0.75, 1.0, 0.78, 0.96))
	_debug_panel.add_child(_debug_label)

	# --- Pause Overlay (includes AI difficulty switcher) ---
	_pause_overlay = _build_modal_overlay("PAUSED")
	var pause_vbox: VBoxContainer = _pause_overlay.get_node("Center/Panel/VBox")
	var resume_btn := _make_button("RESUME")
	resume_btn.pressed.connect(func(): resume_requested.emit())
	pause_vbox.add_child(resume_btn)
	_diff_button = _make_button("AI: Medium")
	_diff_button.pressed.connect(_on_diff_button_pressed)
	pause_vbox.add_child(_diff_button)
	var restart_btn := _make_button("RESTART ROUND")
	restart_btn.pressed.connect(func(): restart_round_requested.emit())
	pause_vbox.add_child(restart_btn)
	var rematch_pause_btn := _make_button("NEW MATCH")
	rematch_pause_btn.pressed.connect(func(): rematch_requested.emit())
	pause_vbox.add_child(rematch_pause_btn)
	if OS.is_debug_build():
		var dbg_toggle_btn := _make_button("TOGGLE DEBUG (F3)")
		dbg_toggle_btn.pressed.connect(func(): debug_toggled.emit())
		pause_vbox.add_child(dbg_toggle_btn)
	var practice_btn := _make_button("PRACTICE MODE")
	practice_btn.icon = _load_icon("res://rumal_art/ui/tutorial.tres")
	practice_btn.expand_icon = true
	practice_btn.pressed.connect(func(): practice_mode_requested.emit(0))
	pause_vbox.add_child(practice_btn)
	var arena_btn := _make_button("SELECT ARENA")
	arena_btn.icon = _load_icon("res://rumal_art/ui/teams.tres")
	arena_btn.expand_icon = true
	arena_btn.pressed.connect(func(): _arena_overlay.visible = true)
	pause_vbox.add_child(arena_btn)
	var home_btn := _make_button("HOME")
	home_btn.icon = _load_icon("res://rumal_art/ui/home.tres")
	home_btn.expand_icon = true
	home_btn.pressed.connect(func(): home_requested.emit())
	pause_vbox.add_child(home_btn)
	root.add_child(_pause_overlay)

	# --- Arena Selection Overlay (All 6 rumal_art arenas) ---
	_arena_overlay = _build_modal_overlay("SELECT ARENA")
	var arena_vbox: VBoxContainer = _arena_overlay.get_node("Center/Panel/VBox")
	var arena_grid := GridContainer.new()
	arena_grid.columns = 2
	arena_grid.add_theme_constant_override("h_separation", 10)
	arena_grid.add_theme_constant_override("v_separation", 10)
	arena_vbox.add_child(arena_grid)
	for aid in ArenaRenderer.ARENA_IDS:
		var abtn := _make_button(str(ArenaRenderer.ARENA_LABELS.get(aid, aid)))
		abtn.custom_minimum_size = Vector2(200, 44)
		var captured_id: String = aid
		abtn.pressed.connect(func():
			arena_selected.emit(captured_id)
			_arena_overlay.visible = false
		)
		arena_grid.add_child(abtn)
	var arena_close := _make_button("CLOSE")
	arena_close.pressed.connect(func(): _arena_overlay.visible = false)
	arena_vbox.add_child(arena_close)
	root.add_child(_arena_overlay)

	# --- Practice Mode Compact Bar (hidden during normal matches) ---
	_practice_bar = PanelContainer.new()
	var pbar_style := StyleBoxFlat.new()
	pbar_style.bg_color = Color(0.06, 0.14, 0.32, 0.94)
	pbar_style.border_color = Color(0.32, 0.92, 0.56, 0.95)
	pbar_style.set_border_width_all(3)
	pbar_style.set_corner_radius_all(12)
	pbar_style.content_margin_left = 14
	pbar_style.content_margin_right = 14
	pbar_style.content_margin_top = 8
	pbar_style.content_margin_bottom = 8
	_practice_bar.add_theme_stylebox_override("panel", pbar_style)
	_practice_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_practice_bar.offset_left = -550
	_practice_bar.offset_top = 12
	_practice_bar.offset_right = 550
	_practice_bar.offset_bottom = 68
	_practice_bar.visible = false
	root.add_child(_practice_bar)

	var pbar_row := HBoxContainer.new()
	pbar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pbar_row.add_theme_constant_override("separation", 10)
	_practice_bar.add_child(pbar_row)
	_practice_label = _make_label("PRACTICE", 22, Color.WHITE)
	_practice_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pbar_row.add_child(_practice_label)
	var p_retry := UIThemeHelper.make_blue_button("Retry", Vector2(124, 68), 22)
	p_retry.pressed.connect(func(): practice_retry_requested.emit())
	pbar_row.add_child(p_retry)
	_practice_auto_btn = UIThemeHelper.make_blue_button("Auto: Off", Vector2(150, 68), 21)
	_practice_auto_btn.pressed.connect(func(): practice_auto_pickup_toggled.emit())
	pbar_row.add_child(_practice_auto_btn)
	_practice_next_btn = UIThemeHelper.make_gold_button("Next", Vector2(144, 68), 24)
	_practice_next_btn.pressed.connect(func(): practice_mode_requested.emit(-1))
	pbar_row.add_child(_practice_next_btn)
	var p_exit := UIThemeHelper.make_blue_button("Exit", Vector2(110, 68), 22)
	p_exit.pressed.connect(func(): practice_exit_requested.emit())
	pbar_row.add_child(p_exit)

	# --- Match Result Overlay ---
	_result_overlay = _build_modal_overlay("MATCH COMPLETE")
	var res_vbox: VBoxContainer = _result_overlay.get_node("Center/Panel/VBox")
	_result_title = res_vbox.get_node("Title")
	_result_score = _make_label("", 40, Color(1.0, 0.92, 0.30))
	_result_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	res_vbox.add_child(_result_score)
	_result_breakdown = _make_label("", 16, Color(0.92, 0.94, 0.98))
	_result_breakdown.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	res_vbox.add_child(_result_breakdown)
	var rematch_btn := _make_button("REMATCH")
	rematch_btn.pressed.connect(func(): rematch_requested.emit())
	res_vbox.add_child(rematch_btn)
	root.add_child(_result_overlay)


func _build_modal_overlay(title_text: String) -> Control:
	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.56)
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.visible = false

	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.name = "Panel"
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.14, 0.28, 0.97)
	style.border_color = Color(1.0, 0.86, 0.26, 0.95)
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.set_content_margin_all(28)
	panel.add_theme_stylebox_override("panel", style)
	panel.custom_minimum_size = Vector2(380, 260)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.name = "VBox"
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	var title := _make_label(title_text, 30, Color.WHITE)
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	return overlay


func _make_label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return lbl


func _make_button(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(230, 46)
	btn.add_theme_font_size_override("font_size", 18)
	btn.focus_mode = Control.FOCUS_NONE
	return btn


func set_difficulty_label(diff: int) -> void:
	_current_difficulty = diff
	if _diff_button != null:
		_diff_button.text = "AI: %s" % MatchTypes.difficulty_name(diff)


func _load_icon(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _on_diff_button_pressed() -> void:
	_current_difficulty = (_current_difficulty + 1) % 3
	set_difficulty_label(_current_difficulty)
	difficulty_selected.emit(_current_difficulty)


func show_toast(message: String, duration: float = 1.2) -> void:
	_toast_label.text = message
	_toast_timer = duration


func update_hud(
	match_ctrl: MatchController,
	snap: MatchTypes.SimulationSnapshot,
	bot_state_name: String,
	debug_visible: bool,
	delta: float = 0.0
) -> void:
	if _toast_timer > 0.0:
		_toast_timer = maxf(0.0, _toast_timer - delta)
		if _toast_timer <= 0.0:
			_toast_label.text = ""

	if match_ctrl.score_a != _last_score_a:
		_last_score_a = match_ctrl.score_a
		_you_score_label.text = str(match_ctrl.score_a)

	if match_ctrl.score_b != _last_score_b:
		_last_score_b = match_ctrl.score_b
		_cpu_score_label.text = str(match_ctrl.score_b)

	var round_txt: String = "ROUND %d / %d" % [maxi(1, match_ctrl.round_number), GameConfig.MAX_ROUNDS]
	if round_txt != _last_round_text:
		_last_round_text = round_txt
		_round_badge.text = round_txt

	var sec_total: int = ceili(float(snap.ticks_remaining) * GameConfig.FIXED_DT)
	var timer_txt: String = "%d:%02d" % [sec_total / 60, sec_total % 60]
	if timer_txt != _last_timer_text:
		_last_timer_text = timer_txt
		_timer_label.text = timer_txt
		if sec_total <= 4 and match_ctrl.phase != MatchTypes.MatchPhase.COUNTDOWN:
			_timer_label.add_theme_color_override("font_color", Color(1.0, 0.35, 0.30))
		else:
			_timer_label.add_theme_color_override("font_color", Color.WHITE)

	if match_ctrl.phase == MatchTypes.MatchPhase.COUNTDOWN:
		var sec_ceil: int = ceili(float(match_ctrl.countdown_ticks_remaining) * GameConfig.FIXED_DT)
		_countdown_label.text = str(maxi(1, sec_ceil))
	elif match_ctrl.phase == MatchTypes.MatchPhase.CONTEST and snap.tick < 28:
		_countdown_label.text = "GO!"
	else:
		_countdown_label.text = ""

	_debug_panel.visible = debug_visible
	if debug_visible:
		_debug_label.text = "Preset: %s\nTick: %d/900 | Grace: %d | TagReady: %s\nBot: %s | AI: %s\nKeys: WASD/Arrows • Space/E Grab • F Fake Grab • F3 Debug" % [
			match_ctrl.tuning.preset_name,
			snap.tick,
			snap.grace_remaining_ticks,
			str(snap.tag_eligible),
			bot_state_name,
			MatchTypes.difficulty_name(match_ctrl.difficulty),
		]

	_pause_overlay.visible = match_ctrl.is_paused


func show_round_result(result: MatchTypes.RoundResult, score_a: int, score_b: int) -> void:
	var reason_txt: String = MatchTypes.reason_name(result.reason)
	if result.winning_participant_id == MatchController.PARTICIPANT_A_ID:
		_banner_title.text = "YOU SCORE! (%s)" % reason_txt
	elif result.winning_participant_id == MatchController.PARTICIPANT_B_ID:
		_banner_title.text = "CPU SCORES (%s)" % reason_txt
	else:
		_banner_title.text = "DRAW (%s)" % reason_txt
	_banner_detail.text = "YOU %d  -  %d CPU" % [score_a, score_b]
	_banner_panel.visible = true


func hide_round_result() -> void:
	_banner_panel.visible = false


func show_match_result(summary: MatchTypes.MatchSummary) -> void:
	_banner_panel.visible = false
	if summary.winner_participant_id == MatchController.PARTICIPANT_A_ID:
		_result_title.text = "YOU WIN!"
	elif summary.winner_participant_id == MatchController.PARTICIPANT_B_ID:
		_result_title.text = "CPU WINS!"
	else:
		_result_title.text = "MATCH DRAW!"

	_result_score.text = "%d  -  %d" % [summary.score_a, summary.score_b]

	var escapes: int = 0
	var tags: int = 0
	var draws: int = 0
	for r in summary.round_results:
		if r.winning_participant_id == MatchController.PARTICIPANT_A_ID:
			if r.reason == MatchTypes.RoundReason.ESCAPE:
				escapes += 1
			elif r.reason == MatchTypes.RoundReason.TAG:
				tags += 1
		elif r.winning_participant_id.is_empty():
			draws += 1

	_result_breakdown.text = "Your Escapes: %d  •  Your Tags: %d  •  Draws: %d\nDifficulty: %s  •  Rounds: %d" % [
		escapes,
		tags,
		draws,
		summary.difficulty,
		summary.round_results.size(),
	]
	_result_overlay.visible = true


func hide_match_result() -> void:
	_result_overlay.visible = false


func update_practice_bar(active: bool, title_text: String, completed: bool, auto_pickup: bool = false, last: bool = false) -> void:
	top_center.visible = not active
	pause_btn.visible = not active
	_round_badge.visible = not active
	_practice_next_btn.text = "Finish" if last else "Next"
	if _practice_bar != null:
		_practice_bar.visible = active
	if _practice_label != null and active:
		_practice_label.text = ("All done! Tap Finish" if last else "Well done! Tap Next") if completed else title_text
		_practice_label.add_theme_color_override("font_color", Color(0.45, 1.0, 0.60) if completed else Color.WHITE)
	if _practice_auto_btn != null:
		_practice_auto_btn.text = "Auto: On" if auto_pickup else "Auto: Off"
	if _countdown_label != null and active:
		_countdown_label.text = ""
	if _pause_overlay != null and active:
		_pause_overlay.visible = false
