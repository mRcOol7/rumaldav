class_name GameDataStore
extends RefCounted

## Phase 4 Versioned Local JSON Persistence under user://.
## Files:
##   - user://profile.json       (editable player name, character, arena, difficulty, streaks)
##   - user://settings.json      (language, sfx, music, vibration, reducedMotion, leftHanded, sensitivity)
##   - user://statistics.json    (lifetime counters, fastest escape, total playtime)
##   - user://match_history.json (most recent 50 completed match summaries)
##
## Features:
## - Atomic temp-write + .bak backup rotation + validation
## - Automatic recovery from .bak if primary file is corrupted
## - Schema migration hook (preserves older settings.json keys!)
## - Duplicate match ID rejection
## - Practice matches NEVER affect permanent statistics or history

const SCHEMA_VERSION: int = 1
const MAX_HISTORY: int = 50

const PROFILE_PATH: String = "user://profile.json"
const SETTINGS_PATH: String = "user://settings.json"
const STATS_PATH: String = "user://statistics.json"
const HISTORY_PATH: String = "user://match_history.json"

var base_dir_override: String = ""  # Used by headless tests to isolate temp storage

var profile: Dictionary = {}
var settings: Dictionary = {}
var statistics: Dictionary = {}
var history: Array = []


func _init(p_base_dir_override: String = "") -> void:
	base_dir_override = p_base_dir_override
	_init_defaults()


func _resolve(path: String) -> String:
	if base_dir_override.is_empty():
		return path
	var filename: String = path.get_file()
	return base_dir_override.path_join(filename)


func _init_defaults() -> void:
	profile = {
		"schemaVersion": SCHEMA_VERSION,
		"playerName": "Player",
		"selectedCharacter": "aarav",
		"selectedArena": "school",
		"selectedDifficulty": "Medium",
		"currentStreak": 0,
		"bestStreak": 0,
	}
	settings = {
		"schemaVersion": SCHEMA_VERSION,
		"language": "en",
		"sfxEnabled": true,
		"musicEnabled": true,
		"vibrationEnabled": true,
		"reducedMotion": false,
		"leftHanded": false,
		"joystickSensitivity": 1.0,
		"masterMuted": false,
		"musicVolumeDb": -16.0,
		"sfxVolumeDb": -7.0,
		# Legacy keys kept for backward compatibility
		"soundEnabled": true,
		"difficulty": "Medium",
	}
	statistics = {
		"schemaVersion": SCHEMA_VERSION,
		"matches": 0,
		"wins": 0,
		"losses": 0,
		"draws": 0,
		"grabs": 0,
		"escapes": 0,
		"catches": 0,
		"missedGrabs": 0,
		"fakeGrabs": 0,
		"fastestEscapeSeconds": 0.0,
		"totalPlaytimeSeconds": 0.0,
	}
	history = []


func load_all() -> void:
	_init_defaults()
	var p = _read_with_backup(_resolve(PROFILE_PATH))
	if p is Dictionary:
		_merge_dict(profile, _migrate_profile(p))

	var s = _read_with_backup(_resolve(SETTINGS_PATH))
	if s is Dictionary:
		_merge_dict(settings, _migrate_settings(s))
		# Sync legacy difficulty into profile if profile file didn't exist yet
		if not (p is Dictionary) and settings.has("difficulty"):
			profile["selectedDifficulty"] = str(settings["difficulty"])

	var st = _read_with_backup(_resolve(STATS_PATH))
	if st is Dictionary:
		_merge_dict(statistics, st)

	var h = _read_with_backup(_resolve(HISTORY_PATH))
	if h is Dictionary and h.get("history") is Array:
		history = h["history"]


func _merge_dict(target: Dictionary, source: Dictionary) -> void:
	for k in source.keys():
		target[k] = source[k]


func _migrate_profile(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	if not out.has("schemaVersion"):
		out["schemaVersion"] = SCHEMA_VERSION
	if str(out.get("selectedCharacter", "aarav")) not in ["aarav", "kavya"]:
		out["selectedCharacter"] = "aarav"
	if str(out.get("selectedArena", "school")) not in ArenaRenderer.ARENA_IDS:
		out["selectedArena"] = "school"
	return out


func _migrate_settings(d: Dictionary) -> Dictionary:
	var out: Dictionary = d.duplicate(true)
	if not out.has("schemaVersion"):
		out["schemaVersion"] = SCHEMA_VERSION
	# Migrate Phase 1/2 soundEnabled -> sfxEnabled
	if out.has("soundEnabled") and not out.has("sfxEnabled"):
		out["sfxEnabled"] = bool(out["soundEnabled"])
	out["joystickSensitivity"] = clampf(float(out.get("joystickSensitivity", 1.0)), 0.5, 1.8)
	return out


func save_profile() -> bool:
	profile["schemaVersion"] = SCHEMA_VERSION
	return _write_atomic(_resolve(PROFILE_PATH), profile)


func save_settings() -> bool:
	settings["schemaVersion"] = SCHEMA_VERSION
	settings["soundEnabled"] = bool(settings.get("sfxEnabled", true))
	settings["difficulty"] = str(profile.get("selectedDifficulty", settings.get("difficulty", "Medium")))
	return _write_atomic(_resolve(SETTINGS_PATH), settings)


func save_statistics() -> bool:
	statistics["schemaVersion"] = SCHEMA_VERSION
	return _write_atomic(_resolve(STATS_PATH), statistics)


func save_history() -> bool:
	return _write_atomic(_resolve(HISTORY_PATH), {"schemaVersion": SCHEMA_VERSION, "history": history})


func set_player_name(raw_name: String) -> void:
	var trimmed: String = raw_name.strip_edges().substr(0, 18)
	profile["playerName"] = "Player" if trimmed.is_empty() else trimmed
	save_profile()


func set_selected_character(char_id: String) -> void:
	if char_id in ["aarav", "kavya"]:
		profile["selectedCharacter"] = char_id
		save_profile()


func set_selected_arena(arena_id: String) -> void:
	if arena_id in ArenaRenderer.ARENA_IDS:
		profile["selectedArena"] = arena_id
		save_profile()


func set_selected_difficulty(diff_name: String) -> void:
	if diff_name in ["Easy", "Medium", "Hard"]:
		profile["selectedDifficulty"] = diff_name
		settings["difficulty"] = diff_name
		save_profile()
		save_settings()


func get_win_percentage() -> float:
	var m: int = int(statistics.get("matches", 0))
	if m <= 0:
		return 0.0
	return (float(statistics.get("wins", 0)) / float(m)) * 100.0


## Records a completed non-practice match. Rejects duplicate match IDs.
func record_completed_match(
	summary: MatchTypes.MatchSummary,
	player_id: String,
	grabs: int,
	missed_grabs: int,
	fake_grabs: int,
	fastest_escape_sec: float,
	duration_sec: float,
	is_practice: bool = false
) -> bool:
	if is_practice or summary == null or summary.match_id.is_empty():
		return false

	# Reject duplicate match IDs before updating totals
	for item in history:
		if item is Dictionary and str(item.get("matchId", "")) == summary.match_id:
			return false

	statistics["matches"] = int(statistics.get("matches", 0)) + 1
	statistics["grabs"] = int(statistics.get("grabs", 0)) + grabs
	statistics["missedGrabs"] = int(statistics.get("missedGrabs", 0)) + missed_grabs
	statistics["fakeGrabs"] = int(statistics.get("fakeGrabs", 0)) + fake_grabs
	statistics["totalPlaytimeSeconds"] = float(statistics.get("totalPlaytimeSeconds", 0.0)) + maxf(0.0, duration_sec)

	if fastest_escape_sec > 0.0:
		var prev_fast: float = float(statistics.get("fastestEscapeSeconds", 0.0))
		if prev_fast <= 0.0 or fastest_escape_sec < prev_fast:
			statistics["fastestEscapeSeconds"] = snappedf(fastest_escape_sec, 0.01)

	for r in summary.round_results:
		if r.winning_participant_id == player_id:
			if r.reason == MatchTypes.RoundReason.ESCAPE:
				statistics["escapes"] = int(statistics.get("escapes", 0)) + 1
			elif r.reason == MatchTypes.RoundReason.TAG:
				statistics["catches"] = int(statistics.get("catches", 0)) + 1

	var won: bool = (summary.winner_participant_id == player_id)
	var is_draw: bool = summary.winner_participant_id.is_empty()
	if won:
		statistics["wins"] = int(statistics.get("wins", 0)) + 1
		var cur_streak: int = int(profile.get("currentStreak", 0)) + 1
		profile["currentStreak"] = cur_streak
		profile["bestStreak"] = maxi(int(profile.get("bestStreak", 0)), cur_streak)
	elif is_draw:
		statistics["draws"] = int(statistics.get("draws", 0)) + 1
		profile["currentStreak"] = 0
	else:
		statistics["losses"] = int(statistics.get("losses", 0)) + 1
		profile["currentStreak"] = 0

	var entry: Dictionary = summary.to_dict()
	entry["durationSeconds"] = snappedf(maxf(0.0, duration_sec), 0.1)
	entry["arena"] = str(profile.get("selectedArena", "school"))
	entry["playerCharacter"] = str(profile.get("selectedCharacter", "aarav"))
	history.push_front(entry)
	while history.size() > MAX_HISTORY:
		history.pop_back()

	save_profile()
	save_statistics()
	save_history()
	return true


func reset_statistics() -> void:
	statistics = {
		"schemaVersion": SCHEMA_VERSION,
		"matches": 0,
		"wins": 0,
		"losses": 0,
		"draws": 0,
		"grabs": 0,
		"escapes": 0,
		"catches": 0,
		"missedGrabs": 0,
		"fakeGrabs": 0,
		"fastestEscapeSeconds": 0.0,
		"totalPlaytimeSeconds": 0.0,
	}
	profile["currentStreak"] = 0
	profile["bestStreak"] = 0
	history.clear()
	save_profile()
	save_statistics()
	save_history()


func _read_with_backup(path: String):
	var primary = _read_json(path)
	if primary is Dictionary:
		return primary
	# Corrupted or missing primary -> attempt .bak recovery
	var bak_path: String = path + ".bak"
	var backup = _read_json(bak_path)
	if backup is Dictionary:
		return backup
	return null


func _read_json(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var text: String = f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(text)
	return parsed


func _write_atomic(target_path: String, data: Dictionary) -> bool:
	var dir_path: String = target_path.get_base_dir()
	if not dir_path.is_empty():
		DirAccess.make_dir_recursive_absolute(dir_path)

	var tmp_path: String = target_path + ".tmp"
	var bak_path: String = target_path + ".bak"

	var f := FileAccess.open(tmp_path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data, "\t"))
	f.close()

	# Validate written temp file before replacing live file
	var check = _read_json(tmp_path)
	if not (check is Dictionary):
		DirAccess.remove_absolute(tmp_path)
		return false

	# Rotate previous valid file to .bak
	if FileAccess.file_exists(target_path):
		var old_valid = _read_json(target_path)
		if old_valid is Dictionary:
			if FileAccess.file_exists(bak_path):
				DirAccess.remove_absolute(bak_path)
			DirAccess.rename_absolute(target_path, bak_path)
		else:
			DirAccess.remove_absolute(target_path)

	return DirAccess.rename_absolute(tmp_path, target_path) == OK
