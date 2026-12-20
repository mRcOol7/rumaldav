class_name AppController
extends Node

## Top-level scene controller connecting MenuShell, GameDataStore, MatchController,
## PracticeController, InputProviders, Renderers and HUD.
## Single unified ChatGPT v2 animation system — zero mode toggles.

@onready var arena_renderer: ArenaRenderer = $ArenaRoot/ArenaRenderer
@onready var runner_a_view: RunnerView = $ArenaRoot/RunnerA
@onready var runner_b_view: RunnerView = $ArenaRoot/RunnerB
@onready var rumal_view: RumalView = $ArenaRoot/Rumal
@onready var hud: HudController = $HUD
@onready var touch_layer: CanvasLayer = $TouchControls
@onready var virtual_joystick: ThumbJoystick = $TouchControls/Root/VirtualJoystick
@onready var grab_button: GrabButton = $TouchControls/Root/GrabButton
@onready var fake_button: FakeButton = $TouchControls/Root/FakeButton
@onready var menu_shell: MenuShell = $MenuShell
@onready var audio: AudioManager = $AudioManager

var match_ctrl: MatchController = MatchController.new(GameConfig.make_phase2_tuned())
var practice_ctrl: PracticeController = PracticeController.new()
var human_input: LocalPlayerInput = LocalPlayerInput.new()
var bot_input: BotFSM = BotFSM.new(MatchTypes.BotDifficulty.MEDIUM)
var data_store: GameDataStore = GameDataStore.new()
var playtest_stats: PlaytestStats = PlaytestStats.new()

var _in_gameplay: bool = false
var _debug_visible: bool = false
var _last_phase: int = MatchTypes.MatchPhase.READY
var _last_carrier_side: int = MatchTypes.Side.NONE
var _last_human_cd: int = 0
var _round_first_carrier_is_human: bool = false
var _round_human_faked: bool = false

# Per-match stats for GameDataStore (kept separate from dev PlaytestStats)
var _match_grabs: int = 0
var _match_misses: int = 0
var _match_fakes: int = 0
var _match_escapes: int = 0
var _match_catches: int = 0
var _match_fastest_escape: float = 0.0
var _match_active_ticks: int = 0
var _round_pickup_tick: int = 0


var lan := preload("res://scripts/lan/lan_screen.gd").new()
var group := preload("res://scripts/lan/group_screen.gd").new()

func _ready() -> void:
	add_child(lan)
	lan.setup(self)
	add_child(group)
	group.setup(self)
	menu_shell.local_requested.connect(lan.open)
	data_store.load_all()
	if OS.has_feature("android"):
		get_window().mode = Window.MODE_FULLSCREEN
	get_viewport().size_changed.connect(_layout_viewport)
	_layout_viewport()
	human_input.bind_controls(virtual_joystick, grab_button, fake_button)

	# Connect match signals
	match_ctrl.round_started.connect(_on_round_started)
	match_ctrl.round_ended.connect(_on_round_ended)
	match_ctrl.match_ended.connect(_on_match_ended)
	match_ctrl.phase_changed.connect(_on_phase_changed)

	# Connect HUD signals
	hud.pause_toggled.connect(_on_pause_toggled)
	hud.resume_requested.connect(_on_resume_requested)
	hud.restart_round_requested.connect(_on_restart_round_requested)
	hud.rematch_requested.connect(_on_rematch_requested)
	hud.difficulty_selected.connect(_on_difficulty_selected)
	hud.debug_toggled.connect(_on_debug_toggled)
	hud.practice_mode_requested.connect(_on_practice_mode_requested)
	hud.practice_retry_requested.connect(_on_practice_retry_requested)
	hud.practice_exit_requested.connect(_on_practice_exit_requested)
	hud.practice_auto_pickup_toggled.connect(_on_practice_auto_pickup_toggled)
	hud.arena_selected.connect(_on_arena_selected)
	hud.home_requested.connect(_on_home_requested)

	# Connect Phase 4 MenuShell signals
	menu_shell.bind_store(data_store)
	menu_shell.play_match_requested.connect(_on_menu_play_match)
	menu_shell.start_practice_requested.connect(_on_menu_start_practice)
	menu_shell.rematch_requested.connect(_on_rematch_requested)
	menu_shell.arena_changed.connect(_on_arena_selected)
	menu_shell.character_changed.connect(_on_character_selected)
	menu_shell.difficulty_changed.connect(_on_menu_difficulty_changed)
	menu_shell.settings_changed.connect(_apply_settings)
	menu_shell.settings_changed.connect(func(): audio.play_sfx("ui_click"))
	menu_shell.returned_home.connect(_on_home_requested)

	_apply_character_selection()
	_apply_arena_selection()
	_apply_settings()
	_set_gameplay_active(false)
	audio.ensure_music_playing()


func _layout_viewport() -> void:
	var view := get_viewport().get_visible_rect()
	# Translate the entire world together, leaving simulation coordinates intact.
	$ArenaRoot.position = (view.size - Vector2(1280, 720)) * 0.5 + Vector2(140, 146)
	arena_renderer.queue_redraw()
	var safe := view
	if OS.has_feature("android"):
		var pixels := Rect2(DisplayServer.get_display_safe_area())
		var bounds := Rect2(Vector2.ZERO, Vector2(get_window().size))
		if pixels.intersects(bounds):
			safe = pixels.intersection(bounds)
			safe.position *= view.size / bounds.size
			safe.size *= view.size / bounds.size
	for control: Control in [$TouchControls/Root, hud.root, menu_shell.content, lan.safe_root, group.safe_root]:
		control.offset_left = safe.position.x
		control.offset_top = safe.position.y
		control.offset_right = safe.end.x - view.end.x
		control.offset_bottom = safe.end.y - view.end.y


func _set_gameplay_active(active: bool) -> void:
	_in_gameplay = active
	hud.visible = active
	touch_layer.visible = active
	if not active:
		human_input.clear_inputs()


func _apply_character_selection() -> void:
	var chosen: String = str(data_store.profile.get("selectedCharacter", "aarav"))
	var opp: String = "kavya" if chosen == "aarav" else "aarav"
	runner_a_view.set_participant(chosen)
	runner_b_view.set_participant(opp)
	arena_renderer.set_player_is_blue(chosen == "aarav")


func _apply_arena_selection() -> void:
	var arena_id: String = str(data_store.profile.get("selectedArena", "school"))
	arena_renderer.load_arena(arena_id)
	var is_wet: bool = (arena_id == "monsoon")
	runner_a_view.is_wet_arena = is_wet
	runner_b_view.is_wet_arena = is_wet


func _apply_settings() -> void:
	Loc.set_language(str(data_store.settings.get("language", "en")))
	if audio != null:
		audio.apply_settings(data_store.settings)
	if virtual_joystick != null:
		virtual_joystick.sensitivity = float(data_store.settings.get("joystickSensitivity", 1.0))
	var left_handed: bool = bool(data_store.settings.get("leftHanded", false))
	_apply_control_layout(left_handed)


func _apply_control_layout(left_handed: bool) -> void:
	if virtual_joystick == null or grab_button == null or fake_button == null:
		return
	_place_pad(virtual_joystick, left_handed, Vector2(152, 158), 240)
	_place_pad(grab_button, not left_handed, Vector2(134, 142), 188)
	_place_pad(fake_button, not left_handed, Vector2(290, 240), 128)


func _place_pad(pad: Control, right: bool, inset: Vector2, diameter: float) -> void:
	pad.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT if right else Control.PRESET_BOTTOM_LEFT)
	var center := Vector2(-inset.x if right else inset.x, -inset.y)
	pad.offset_left = center.x - diameter / 2
	pad.offset_right = center.x + diameter / 2
	pad.offset_top = center.y - diameter / 2
	pad.offset_bottom = center.y + diameter / 2


func _diff_name_to_enum(dname: String) -> int:
	if dname == "Easy":
		return MatchTypes.BotDifficulty.EASY
	if dname == "Hard":
		return MatchTypes.BotDifficulty.HARD
	return MatchTypes.BotDifficulty.MEDIUM


func _unhandled_input(event: InputEvent) -> void:
	if lan.visible:
		if event.is_action_pressed("pause"):
			lan.back()
			get_viewport().set_input_as_handled()
		return
	if group.visible:
		if event.is_action_pressed("pause"):
			group.back()
			get_viewport().set_input_as_handled()
		return
	if not _in_gameplay:
		if event.is_action_pressed("pause"):
			menu_shell.go_back()
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("pause"):
		_on_pause_toggled()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		_on_debug_toggled()
		get_viewport().set_input_as_handled()
	elif practice_ctrl.active and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_R:
		_on_practice_retry_requested()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if lan.visible:
			lan.back()
			return
		if group.visible:
			group.back()
			return
		if practice_ctrl.active:
			_on_home_requested()
		elif _in_gameplay:
			_on_pause_toggled()
		elif not menu_shell.go_back():
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if _in_gameplay and not practice_ctrl.active and not match_ctrl.is_paused and match_ctrl.phase != MatchTypes.MatchPhase.MATCH_RESULT:
			match_ctrl.set_paused(true)
			human_input.clear_inputs()


func _physics_process(_delta: float) -> void:
	if not _in_gameplay:
		return

	if practice_ctrl.active:
		var psnap: MatchTypes.SimulationSnapshot = practice_ctrl.simulation.get_snapshot()
		var p_intent: MatchTypes.PlayerIntent = human_input.get_intent(psnap, MatchTypes.Side.LEFT)
		var running := not practice_ctrl.completed and not practice_ctrl.failed
		practice_ctrl.step(p_intent)
		if running and psnap.carrier_side == MatchTypes.Side.NONE:
			if practice_ctrl.simulation.carrier_side == MatchTypes.Side.LEFT:
				audio.play_sfx("rumal_grab")
				runner_a_view.trigger_burst(GameConfig.COLOR_GRAB_READY)
			elif p_intent.grab_pressed:
				audio.play_sfx("grab_miss")
				hud.show_toast("Move closer or hold GRAB", 0.9)
		return

	if match_ctrl.is_paused:
		return

	var snap: MatchTypes.SimulationSnapshot = match_ctrl.simulation.get_snapshot()
	var side_a: int = match_ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
	var side_b: int = MatchTypes.opposite_side(side_a)

	var intent_a: MatchTypes.PlayerIntent
	var intent_b: MatchTypes.PlayerIntent

	if match_ctrl.phase == MatchTypes.MatchPhase.CONTEST or match_ctrl.phase == MatchTypes.MatchPhase.CARRY:
		_match_active_ticks += 1
		playtest_stats.record_tick(true)
		intent_a = human_input.get_intent(snap, side_a)
		if intent_a.fake_grab_pressed:
			_round_human_faked = true
			_match_fakes += 1
			playtest_stats.record_fake_grab()
		intent_b = bot_input.get_intent(snap, side_b)
	else:
		if match_ctrl.phase != MatchTypes.MatchPhase.MATCH_RESULT:
			playtest_stats.record_tick(false)
		intent_a = MatchTypes.PlayerIntent.new()
		intent_b = MatchTypes.PlayerIntent.new()

	match_ctrl.step(intent_a, intent_b)


func _process(delta: float) -> void:
	if _in_gameplay:
		_sync_views(delta)


func _sync_views(delta: float) -> void:
	if practice_ctrl.active:
		var psnap: MatchTypes.SimulationSnapshot = practice_ctrl.simulation.get_snapshot()
		arena_renderer.set_side_a(MatchTypes.Side.LEFT)
		arena_renderer.set_practice_target(practice_ctrl.target_world)
		arena_renderer.update_snapshot(psnap, delta)
		var pa: MatchTypes.RunnerSnapshot = psnap.get_runner(MatchTypes.Side.LEFT)
		var pb: MatchTypes.RunnerSnapshot = psnap.get_runner(MatchTypes.Side.RIGHT)
		grab_button.set_visual_state(pa.in_grab_range and pa.miss_cooldown_ticks == 0,
			float(pa.miss_cooldown_ticks) / GameConfig.MISS_COOLDOWN_TICKS)
		runner_a_view.apply_snapshot(pa, psnap.carrier_side, psnap.tag_eligible, delta)
		runner_b_view.apply_snapshot(pb, psnap.carrier_side, psnap.tag_eligible, delta)
		var p_hand: Vector2 = Vector2.ZERO
		if psnap.carrier_side == MatchTypes.Side.LEFT:
			p_hand = runner_a_view.get_hand_global_position()
		elif psnap.carrier_side == MatchTypes.Side.RIGHT:
			p_hand = runner_b_view.get_hand_global_position()
		rumal_view.apply_snapshot(psnap, p_hand, delta)
		hud.update_practice_bar(true, practice_ctrl.get_exercise_title(), practice_ctrl.completed, practice_ctrl.auto_pickup_enabled, practice_ctrl.exercise == PracticeController.Exercise.FAKE_GRAB)
		return

	arena_renderer.set_practice_target(Vector2(-1, -1))
	hud.update_practice_bar(false, "", false, false)

	var snap: MatchTypes.SimulationSnapshot = match_ctrl.simulation.get_snapshot()
	var side_a: int = match_ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
	var side_b: int = MatchTypes.opposite_side(side_a)

	if _last_carrier_side == MatchTypes.Side.NONE and snap.carrier_side != MatchTypes.Side.NONE:
		_round_first_carrier_is_human = (snap.carrier_side == side_a)
		_round_pickup_tick = snap.tick
		playtest_stats.record_first_pickup(_round_first_carrier_is_human, snap.tick)
		rumal_view.trigger_pickup_pop()
		if snap.carrier_side == side_a:
			_match_grabs += 1
			audio.play_sfx("rumal_grab")
			audio.vibrate(35)
			runner_a_view.trigger_anim_override("grab", 0.20)
			runner_a_view.trigger_burst(GameConfig.COLOR_GRAB_READY)
			arena_renderer.trigger_flash(GameConfig.COLOR_BLUE_TEAM, 0.14)
			hud.show_toast("NICE GRAB! RUN HOME!", 1.25)
		else:
			audio.play_sfx("rumal_grab")
			runner_b_view.trigger_anim_override("grab", 0.20)
			runner_b_view.trigger_burst(GameConfig.COLOR_GRAB_READY)
			arena_renderer.trigger_flash(GameConfig.COLOR_GOLD_TEAM, 0.14)
			hud.show_toast("TAG THE CPU!", 1.25)
	_last_carrier_side = snap.carrier_side

	var human_snap_check: MatchTypes.RunnerSnapshot = snap.get_runner(side_a)
	var cur_cd: int = human_snap_check.miss_cooldown_ticks if human_snap_check != null else 0
	if _last_human_cd == 0 and cur_cd > 0:
		_match_misses += 1
		audio.play_sfx("grab_miss")
		playtest_stats.record_missed_grab()
		hud.show_toast("Move closer or hold GRAB", 0.9)
	_last_human_cd = cur_cd

	arena_renderer.set_side_a(side_a)
	arena_renderer.update_snapshot(snap, delta)

	var snap_a: MatchTypes.RunnerSnapshot = snap.get_runner(side_a)
	var snap_b: MatchTypes.RunnerSnapshot = snap.get_runner(side_b)

	runner_a_view.apply_snapshot(snap_a, snap.carrier_side, snap.tag_eligible, delta)
	runner_b_view.apply_snapshot(snap_b, snap.carrier_side, snap.tag_eligible, delta)

	var carrier_hand_pos: Vector2 = Vector2.ZERO
	if snap.carrier_side == side_a:
		carrier_hand_pos = runner_a_view.get_hand_global_position()
	elif snap.carrier_side == side_b:
		carrier_hand_pos = runner_b_view.get_hand_global_position()

	rumal_view.apply_snapshot(snap, carrier_hand_pos, delta)

	if grab_button != null and snap_a != null:
		var cd_ratio: float = float(snap_a.miss_cooldown_ticks) / float(match_ctrl.tuning.miss_cooldown_ticks)
		grab_button.set_visual_state(snap_a.in_grab_range and snap_a.miss_cooldown_ticks == 0, cd_ratio)

	hud.update_hud(match_ctrl, snap, bot_input.get_state_name(), _debug_visible, delta)


func _start_fresh_match() -> void:
	_apply_character_selection()
	_apply_arena_selection()
	var diff_name: String = str(data_store.profile.get("selectedDifficulty", "Medium"))
	var diff_enum: int = _diff_name_to_enum(diff_name)
	bot_input.set_difficulty(diff_enum)
	bot_input.reset_memory()
	bot_input.reset()
	hud.set_difficulty_label(diff_enum)

	_match_grabs = 0
	_match_misses = 0
	_match_fakes = 0
	_match_escapes = 0
	_match_catches = 0
	_match_fastest_escape = 0.0
	_match_active_ticks = 0
	playtest_stats.reset(diff_name)

	practice_ctrl.stop()
	hud.hide_round_result()
	hud.hide_match_result()
	human_input.clear_inputs()
	_set_gameplay_active(true)
	match_ctrl.start_new_match(diff_enum, MatchTypes.Side.LEFT)
	_sync_views(0.0)


func _on_menu_play_match() -> void:
	_start_fresh_match()


func _on_menu_start_practice() -> void:
	_apply_character_selection()
	_apply_arena_selection()
	hud.hide_round_result()
	hud.hide_match_result()
	human_input.clear_inputs()
	_set_gameplay_active(true)
	practice_ctrl.start_exercise(0)
	_sync_views(0.0)


func _on_character_selected(_char_id: String) -> void:
	_apply_character_selection()


func _on_menu_difficulty_changed(dname: String) -> void:
	var diff_enum: int = _diff_name_to_enum(dname)
	bot_input.set_difficulty(diff_enum)
	hud.set_difficulty_label(diff_enum)


func _on_home_requested() -> void:
	audio.play_sfx("ui_click")
	audio.set_music_ducked(false)
	practice_ctrl.stop()
	match_ctrl.set_paused(false)
	hud.hide_round_result()
	hud.hide_match_result()
	_set_gameplay_active(false)
	menu_shell.show_screen(MenuShell.Screen.HOME, false)


func _on_round_started(_round_number: int, _side_a: int) -> void:
	hud.hide_round_result()
	hud.hide_match_result()
	rumal_view.set_victory_wave(false)
	runner_a_view.clear_anim_override()
	runner_b_view.clear_anim_override()
	_last_carrier_side = MatchTypes.Side.NONE
	_round_first_carrier_is_human = false
	_round_human_faked = false
	bot_input.reset()
	human_input.lock_held_grab_until_release()


func _on_phase_changed(new_phase: int) -> void:
	if _last_phase == MatchTypes.MatchPhase.COUNTDOWN and new_phase == MatchTypes.MatchPhase.CONTEST:
		audio.play_sfx("whistle_go")
		human_input.on_contest_started()
	elif new_phase == MatchTypes.MatchPhase.COUNTDOWN:
		human_input.lock_held_grab_until_release()
	_last_phase = new_phase


func _on_round_ended(result: MatchTypes.RoundResult, score_a: int, score_b: int) -> void:
	var human_escaped: bool = (result.winning_participant_id == MatchController.PARTICIPANT_A_ID and result.reason == MatchTypes.RoundReason.ESCAPE)
	var human_caught: bool = (result.winning_participant_id == MatchController.PARTICIPANT_A_ID and result.reason == MatchTypes.RoundReason.TAG)
	if human_escaped:
		_match_escapes += 1
		var esc_sec: float = float(maxi(1, result.simulation_tick - _round_pickup_tick)) * GameConfig.FIXED_DT
		if _match_fastest_escape <= 0.0 or esc_sec < _match_fastest_escape:
			_match_fastest_escape = esc_sec
	elif human_caught:
		_match_catches += 1

	bot_input.notify_round_outcome(_round_first_carrier_is_human, human_escaped, _round_human_faked)
	playtest_stats.record_round_result(result)

	if result.reason == MatchTypes.RoundReason.TAG:
		audio.play_sfx("tag_pop")
		audio.vibrate(55)
		arena_renderer.trigger_flash(GameConfig.COLOR_TAG_ALERT, 0.24)
		if result.winning_participant_id == MatchController.PARTICIPANT_A_ID:
			runner_a_view.trigger_anim_override("tag", 1.0)
			runner_b_view.trigger_anim_override("defeat", 1.0)
			runner_a_view.trigger_tag_impact()
		else:
			runner_b_view.trigger_anim_override("tag", 1.0)
			runner_a_view.trigger_anim_override("defeat", 1.0)
			runner_b_view.trigger_tag_impact()
	elif result.reason == MatchTypes.RoundReason.ESCAPE:
		audio.play_sfx("escape_cheer")
		audio.vibrate(55)
		rumal_view.set_victory_wave(true)
		var win_col: Color = GameConfig.COLOR_BLUE_TEAM if result.winning_participant_id == MatchController.PARTICIPANT_A_ID else GameConfig.COLOR_GOLD_TEAM
		arena_renderer.trigger_flash(win_col, 0.22)
		if result.winning_participant_id == MatchController.PARTICIPANT_A_ID:
			runner_a_view.trigger_anim_override("victory", 1.0)
			runner_b_view.trigger_anim_override("defeat", 1.0)
			runner_a_view.trigger_burst(GameConfig.COLOR_BLUE_TEAM)
		else:
			runner_b_view.trigger_anim_override("victory", 1.0)
			runner_a_view.trigger_anim_override("defeat", 1.0)
			runner_b_view.trigger_burst(GameConfig.COLOR_GOLD_TEAM)
	hud.show_round_result(result, score_a, score_b)


func _on_match_ended(summary: MatchTypes.MatchSummary) -> void:
	var duration_sec: float = float(_match_active_ticks) * GameConfig.FIXED_DT
	data_store.record_completed_match(
		summary,
		MatchController.PARTICIPANT_A_ID,
		_match_grabs,
		_match_misses,
		_match_fakes,
		_match_fastest_escape,
		duration_sec,
		false
	)
	playtest_stats.save_local_report()
	if OS.is_debug_build():
		print("[PlaytestStats] %s" % JSON.stringify(playtest_stats.to_dict()))
	if summary.winner_participant_id == MatchController.PARTICIPANT_A_ID:
		audio.play_sfx("match_win", 500)
		audio.vibrate(120)
	_set_gameplay_active(false)
	menu_shell.open_result_screen(summary, MatchController.PARTICIPANT_A_ID, _match_grabs, _match_escapes, _match_catches, duration_sec)


func _on_pause_toggled() -> void:
	if match_ctrl.phase == MatchTypes.MatchPhase.MATCH_RESULT:
		return
	audio.play_sfx("ui_click")
	var next_pause: bool = not match_ctrl.is_paused
	match_ctrl.set_paused(next_pause)
	audio.set_music_ducked(next_pause)
	if next_pause:
		human_input.clear_inputs()


func _on_resume_requested() -> void:
	audio.play_sfx("ui_click")
	audio.set_music_ducked(false)
	match_ctrl.set_paused(false)
	human_input.lock_held_grab_until_release()


func _on_restart_round_requested() -> void:
	hud.hide_round_result()
	match_ctrl.restart_current_round()
	human_input.clear_inputs()
	human_input.lock_held_grab_until_release()


func _on_rematch_requested() -> void:
	_start_fresh_match()


func _on_difficulty_selected(diff: int) -> void:
	var dname: String = MatchTypes.difficulty_name(diff)
	data_store.set_selected_difficulty(dname)
	bot_input.set_difficulty(diff)
	match_ctrl.difficulty = diff


func _on_debug_toggled() -> void:
	if not OS.is_debug_build():
		return
	_debug_visible = not _debug_visible
	arena_renderer.set_debug_visible(_debug_visible)


func _on_practice_mode_requested(exercise: int) -> void:
	match_ctrl.set_paused(false)
	hud.hide_round_result()
	hud.hide_match_result()
	runner_a_view.clear_anim_override()
	runner_b_view.clear_anim_override()
	human_input.clear_inputs()
	if exercise < 0 and practice_ctrl.exercise == PracticeController.Exercise.FAKE_GRAB:
		_on_home_requested()
		return
	var next_ex: int = practice_ctrl.exercise + 1 if exercise < 0 else exercise
	practice_ctrl.start_exercise(next_ex)
	_sync_views(0.0)


func _on_practice_retry_requested() -> void:
	if practice_ctrl.active:
		runner_a_view.clear_anim_override()
		runner_b_view.clear_anim_override()
		human_input.clear_inputs()
		practice_ctrl.restart_exercise()


func _on_practice_exit_requested() -> void:
	_on_home_requested()


func _on_practice_auto_pickup_toggled() -> void:
	practice_ctrl.auto_pickup_enabled = not practice_ctrl.auto_pickup_enabled
	hud.update_practice_bar(practice_ctrl.active, practice_ctrl.get_exercise_title(), practice_ctrl.completed, practice_ctrl.auto_pickup_enabled, practice_ctrl.exercise == PracticeController.Exercise.FAKE_GRAB)


func _on_arena_selected(arena_id: String) -> void:
	data_store.set_selected_arena(arena_id)
	_apply_arena_selection()
	if _in_gameplay:
		hud.show_toast("ARENA: %s" % str(ArenaRenderer.ARENA_LABELS.get(arena_id, arena_id)), 1.2)
