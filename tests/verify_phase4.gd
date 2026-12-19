extends SceneTree

## Phase 4 verification suite:
## Tests all 12 requested areas (navigation, profile, character, arena, difficulty,
## statistics math, duplicate match prevention, language switching, corrupted save
## recovery, practice exclusion, rematch, returning Home).

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Rumal Daav Phase 4 UI & Persistence Verification ===")
	var tmp_dir: String = ProjectSettings.globalize_path("res://.phase4_test_tmp")
	DirAccess.make_dir_recursive_absolute(tmp_dir)

	_test_profile_character_arena_difficulty(tmp_dir)
	_test_stats_duplicate_and_practice_exclusion(tmp_dir)
	_test_corrupted_save_backup_recovery(tmp_dir)
	_test_language_switching()
	_test_navigation_and_back_stack()
	_test_rematch_retains_prefs()
	_test_reset_statistics(tmp_dir)

	# Cleanup isolated test dir
	_cleanup_dir(tmp_dir)

	print("---------------------------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s %s" % [label, detail])


func _make_summary(id: String, winner: String, sa: int, sb: int) -> MatchTypes.MatchSummary:
	var s := MatchTypes.MatchSummary.new()
	s.match_id = id
	s.difficulty = "Medium"
	s.score_a = sa
	s.score_b = sb
	s.winner_participant_id = winner
	var r := MatchTypes.RoundResult.new()
	r.round_number = 1
	r.winning_participant_id = winner
	r.reason = MatchTypes.RoundReason.ESCAPE
	r.simulation_tick = 180
	s.round_results.append(r)
	return s


func _test_profile_character_arena_difficulty(tmp_dir: String) -> void:
	var store := GameDataStore.new(tmp_dir)
	store.load_all()
	store.set_player_name("  Viral Dev  ")
	store.set_selected_character("kavya")
	store.set_selected_arena("monsoon")
	store.set_selected_difficulty("Hard")

	var reloaded := GameDataStore.new(tmp_dir)
	reloaded.load_all()
	var ok: bool = (
		str(reloaded.profile["playerName"]) == "Viral Dev"
		and str(reloaded.profile["selectedCharacter"]) == "kavya"
		and str(reloaded.profile["selectedArena"]) == "monsoon"
		and str(reloaded.profile["selectedDifficulty"]) == "Hard"
	)
	_check(ok, "Profile, character, arena & difficulty persist")


func _test_stats_duplicate_and_practice_exclusion(tmp_dir: String) -> void:
	var store := GameDataStore.new(tmp_dir)
	store.load_all()
	store.reset_statistics()

	var win_sum := _make_summary("m_win_1", "aarav", 3, 1)
	var ok_first: bool = store.record_completed_match(win_sum, "aarav", 4, 1, 2, 1.85, 24.0, false)
	var ok_dup: bool = store.record_completed_match(win_sum, "aarav", 4, 1, 2, 1.85, 24.0, false)
	var prac_sum := _make_summary("m_prac_1", "aarav", 3, 0)
	var ok_prac: bool = store.record_completed_match(prac_sum, "aarav", 2, 0, 1, 1.50, 12.0, true)

	var stats_ok: bool = (
		ok_first and (not ok_dup) and (not ok_prac)
		and int(store.statistics["matches"]) == 1
		and int(store.statistics["wins"]) == 1
		and int(store.statistics["grabs"]) == 4
		and int(store.statistics["escapes"]) == 1
		and int(store.profile["currentStreak"]) == 1
		and int(store.profile["bestStreak"]) == 1
		and absf(store.get_win_percentage() - 100.0) < 0.01
		and absf(float(store.statistics["fastestEscapeSeconds"]) - 1.85) < 0.01
	)
	_check(stats_ok, "Stats math, duplicate rejection & practice exclusion")


func _test_corrupted_save_backup_recovery(tmp_dir: String) -> void:
	var store := GameDataStore.new(tmp_dir)
	store.load_all()
	store.set_player_name("FirstValid")
	store.set_player_name("SecondValid")  # Rotates FirstValid into profile.json.bak
	# Corrupt primary file
	var f := FileAccess.open(tmp_dir.path_join("profile.json"), FileAccess.WRITE)
	f.store_string("{corrupted_json!!")
	f.close()
	var recovered := GameDataStore.new(tmp_dir)
	recovered.load_all()
	_check(str(recovered.profile["playerName"]) == "FirstValid", "Corrupted save recovers cleanly from .bak backup", "(got %s)" % str(recovered.profile["playerName"]))


func _test_language_switching() -> void:
	Loc.set_language("en")
	var en_play: String = Loc.t("play")
	Loc.set_language("gu")
	var gu_play: String = Loc.t("play")
	Loc.set_language("en")
	_check(en_play == "PLAY" and gu_play == "રમો", "Language switching EN <-> GU works offline", "(en=%s, gu=%s)" % [en_play, gu_play])


func _test_navigation_and_back_stack() -> void:
	var shell := MenuShell.new()
	shell._build_shell()
	shell.show_screen(MenuShell.Screen.HOME, false)
	shell.is_transitioning = false
	shell.show_screen(MenuShell.Screen.MODE_SELECT, true)
	shell.is_transitioning = false
	shell.show_screen(MenuShell.Screen.CHARACTER_SELECT, true)
	shell.is_transitioning = false
	var back1: bool = shell.go_back()
	var at_mode: bool = (shell.current_screen == MenuShell.Screen.MODE_SELECT)
	shell.is_transitioning = false
	var back2: bool = shell.go_back()
	var at_home: bool = (shell.current_screen == MenuShell.Screen.HOME)
	shell.show_screen(MenuShell.Screen.NONE, false)
	var hidden_root: bool = (not shell._root.visible)
	shell.free()
	_check(back1 and at_mode and back2 and at_home and hidden_root, "Navigation stack, back navigation & Home/match visibility")


func _test_rematch_retains_prefs() -> void:
	var ctrl := MatchController.new()
	ctrl.start_new_match(MatchTypes.BotDifficulty.HARD, MatchTypes.Side.LEFT, "rm_1")
	ctrl.score_a = 3
	ctrl.rematch()
	var ok: bool = (ctrl.score_a == 0 and ctrl.score_b == 0 and ctrl.difficulty == MatchTypes.BotDifficulty.HARD)
	_check(ok, "Rematch resets scores while retaining difficulty")


func _test_reset_statistics(tmp_dir: String) -> void:
	var store := GameDataStore.new(tmp_dir)
	store.load_all()
	store.reset_statistics()
	var ok: bool = (int(store.statistics["matches"]) == 0 and int(store.profile["bestStreak"]) == 0 and store.history.is_empty())
	_check(ok, "Reset statistics clears counters, streaks & history")


func _cleanup_dir(dir_path: String) -> void:
	var d := DirAccess.open(dir_path)
	if d != null:
		d.list_dir_begin()
		var fname: String = d.get_next()
		while fname != "":
			if not d.current_is_dir():
				d.remove(fname)
			fname = d.get_next()
		d.list_dir_end()
	DirAccess.remove_absolute(dir_path)
