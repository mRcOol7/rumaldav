class_name AppController
extends Node

## Top-level scene controller connecting MatchController, InputProviders, Renderers and HUD.
## Handles fixed 60 Hz physics ticking, visual feedback triggers, lifecycle pause and rematch.

@onready var arena_renderer: ArenaRenderer = $ArenaRoot/ArenaRenderer
@onready var runner_a_view: RunnerView = $ArenaRoot/RunnerA
@onready var runner_b_view: RunnerView = $ArenaRoot/RunnerB
@onready var rumal_view: RumalView = $ArenaRoot/Rumal
@onready var hud: HudController = $HUD
@onready var virtual_joystick: ThumbJoystick = $TouchControls/Root/VirtualJoystick
@onready var grab_button: GrabButton = $TouchControls/Root/GrabButton

var match_ctrl: MatchController = MatchController.new(GameConfig.make_phase2_tuned())
var human_input: LocalPlayerInput = LocalPlayerInput.new()
var bot_input: BotFSM = BotFSM.new(MatchTypes.BotDifficulty.MEDIUM)
var storage: SettingsStore = SettingsStore.new()

var _debug_visible: bool = false
var _last_phase: int = MatchTypes.MatchPhase.READY
var _last_carrier_side: int = MatchTypes.Side.NONE


func _ready() -> void:
	storage.load_all()
	runner_a_view.set_participant(MatchController.PARTICIPANT_A_ID)
	runner_b_view.set_participant(MatchController.PARTICIPANT_B_ID)
	human_input.bind_controls(virtual_joystick, grab_button)

	rumal_view.set_grab_radius(match_ctrl.tuning.grab_radius)
	bot_input.set_grab_radius(match_ctrl.tuning.grab_radius)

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

	# Apply saved difficulty if available
	var saved_diff: String = str(storage.settings.get("difficulty", "Medium"))
	var diff_enum: int = MatchTypes.BotDifficulty.MEDIUM
	if saved_diff == "Easy":
		diff_enum = MatchTypes.BotDifficulty.EASY
	elif saved_diff == "Hard":
		diff_enum = MatchTypes.BotDifficulty.HARD
	bot_input.set_difficulty(diff_enum)
	hud.set_difficulty_label(diff_enum)

	match_ctrl.start_new_match(diff_enum, MatchTypes.Side.LEFT)
	_sync_views(0.0)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_on_pause_toggled()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F3:
		_on_debug_toggled()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		if not match_ctrl.is_paused and match_ctrl.phase != MatchTypes.MatchPhase.MATCH_RESULT:
			match_ctrl.set_paused(true)
			human_input.clear_inputs()


func _physics_process(_delta: float) -> void:
	if match_ctrl.is_paused:
		return

	var snap: MatchTypes.SimulationSnapshot = match_ctrl.simulation.get_snapshot()
	var side_a: int = match_ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
	var side_b: int = MatchTypes.opposite_side(side_a)

	var intent_a: MatchTypes.PlayerIntent
	var intent_b: MatchTypes.PlayerIntent

	if match_ctrl.phase == MatchTypes.MatchPhase.CONTEST or match_ctrl.phase == MatchTypes.MatchPhase.CARRY:
		intent_a = human_input.get_intent(snap, side_a)
		intent_b = bot_input.get_intent(snap, side_b)
	else:
		intent_a = MatchTypes.PlayerIntent.new()
		intent_b = MatchTypes.PlayerIntent.new()

	match_ctrl.step(intent_a, intent_b)


func _process(delta: float) -> void:
	_sync_views(delta)


func _sync_views(delta: float) -> void:
	var snap: MatchTypes.SimulationSnapshot = match_ctrl.simulation.get_snapshot()
	var side_a: int = match_ctrl.get_side_for_participant(MatchController.PARTICIPANT_A_ID)
	var side_b: int = MatchTypes.opposite_side(side_a)

	# Detect fresh pickup for crisp visual feedback & grab animation
	if _last_carrier_side == MatchTypes.Side.NONE and snap.carrier_side != MatchTypes.Side.NONE:
		rumal_view.trigger_pickup_pop()
		if snap.carrier_side == side_a:
			runner_a_view.trigger_anim_override("grab", 0.20)
			runner_a_view.trigger_burst(GameConfig.COLOR_GRAB_READY)
			arena_renderer.trigger_flash(GameConfig.COLOR_BLUE_TEAM, 0.14)
			hud.show_toast("RUN HOME!", 1.25)
		else:
			runner_b_view.trigger_anim_override("grab", 0.20)
			runner_b_view.trigger_burst(GameConfig.COLOR_GRAB_READY)
			arena_renderer.trigger_flash(GameConfig.COLOR_GOLD_TEAM, 0.14)
			hud.show_toast("TAG THE CPU!", 1.25)
	_last_carrier_side = snap.carrier_side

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


func _on_round_started(_round_number: int, _side_a: int) -> void:
	hud.hide_round_result()
	hud.hide_match_result()
	runner_a_view.clear_anim_override()
	runner_b_view.clear_anim_override()
	_last_carrier_side = MatchTypes.Side.NONE
	bot_input.reset()
	human_input.lock_held_grab_until_release()


func _on_phase_changed(new_phase: int) -> void:
	if _last_phase == MatchTypes.MatchPhase.COUNTDOWN and new_phase == MatchTypes.MatchPhase.CONTEST:
		human_input.on_contest_started()
	elif new_phase == MatchTypes.MatchPhase.COUNTDOWN:
		human_input.lock_held_grab_until_release()
	_last_phase = new_phase


func _on_round_ended(result: MatchTypes.RoundResult, score_a: int, score_b: int) -> void:
	if result.reason == MatchTypes.RoundReason.TAG:
		arena_renderer.trigger_flash(GameConfig.COLOR_TAG_ALERT, 0.24)
		if result.winning_participant_id == MatchController.PARTICIPANT_A_ID:
			runner_a_view.trigger_anim_override("tag", 1.8)
			runner_b_view.trigger_anim_override("defeat", 1.8)
			runner_a_view.trigger_burst(GameConfig.COLOR_TAG_ALERT)
		else:
			runner_b_view.trigger_anim_override("tag", 1.8)
			runner_a_view.trigger_anim_override("defeat", 1.8)
			runner_b_view.trigger_burst(GameConfig.COLOR_TAG_ALERT)
	elif result.reason == MatchTypes.RoundReason.ESCAPE:
		var win_col: Color = GameConfig.COLOR_BLUE_TEAM if result.winning_participant_id == MatchController.PARTICIPANT_A_ID else GameConfig.COLOR_GOLD_TEAM
		arena_renderer.trigger_flash(win_col, 0.22)
		if result.winning_participant_id == MatchController.PARTICIPANT_A_ID:
			runner_a_view.trigger_anim_override("victory", 1.8)
			runner_b_view.trigger_anim_override("defeat", 1.8)
			runner_a_view.trigger_burst(GameConfig.COLOR_BLUE_TEAM)
		else:
			runner_b_view.trigger_anim_override("victory", 1.8)
			runner_a_view.trigger_anim_override("defeat", 1.8)
			runner_b_view.trigger_burst(GameConfig.COLOR_GOLD_TEAM)
	hud.show_round_result(result, score_a, score_b)


func _on_match_ended(summary: MatchTypes.MatchSummary) -> void:
	if summary.winner_participant_id == MatchController.PARTICIPANT_A_ID:
		runner_a_view.trigger_anim_override("victory", 99.0)
		runner_b_view.trigger_anim_override("defeat", 99.0)
	elif summary.winner_participant_id == MatchController.PARTICIPANT_B_ID:
		runner_b_view.trigger_anim_override("victory", 99.0)
		runner_a_view.trigger_anim_override("defeat", 99.0)
	storage.record_match_summary(summary, MatchController.PARTICIPANT_A_ID)
	hud.show_match_result(summary)


func _on_pause_toggled() -> void:
	if match_ctrl.phase == MatchTypes.MatchPhase.MATCH_RESULT:
		return
	var next_pause: bool = not match_ctrl.is_paused
	match_ctrl.set_paused(next_pause)
	if next_pause:
		human_input.clear_inputs()


func _on_resume_requested() -> void:
	match_ctrl.set_paused(false)
	human_input.lock_held_grab_until_release()


func _on_restart_round_requested() -> void:
	hud.hide_round_result()
	match_ctrl.restart_current_round()
	human_input.clear_inputs()
	human_input.lock_held_grab_until_release()


func _on_rematch_requested() -> void:
	hud.hide_round_result()
	hud.hide_match_result()
	human_input.clear_inputs()
	bot_input.reset()
	match_ctrl.rematch()


func _on_difficulty_selected(diff: int) -> void:
	bot_input.set_difficulty(diff)
	match_ctrl.difficulty = diff
	storage.settings["difficulty"] = MatchTypes.difficulty_name(diff)
	storage.save_settings()


func _on_debug_toggled() -> void:
	_debug_visible = not _debug_visible
	arena_renderer.set_debug_visible(_debug_visible)
