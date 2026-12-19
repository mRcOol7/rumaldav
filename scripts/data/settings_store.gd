class_name SettingsStore
extends RefCounted

## Versioned local JSON storage for settings & completed match summaries (schema ready for RD-08).
## Writes atomically via temp file + backup rotation under user://.

const SETTINGS_PATH: String = "user://settings.json"
const PROGRESS_PATH: String = "user://progress.json"
const PROGRESS_BAK_PATH: String = "user://progress.bak"
const MAX_HISTORY: int = 50

var settings: Dictionary = {
	"schemaVersion": 1,
	"language": "en",
	"difficulty": "Medium",
	"soundEnabled": true,
	"vibrationEnabled": true,
	"reducedMotion": false,
}

var progress: Dictionary = {
	"schemaVersion": 1,
	"matches": 0,
	"wins": 0,
	"losses": 0,
	"draws": 0,
	"tags": 0,
	"escapes": 0,
	"history": [],
}


func load_all() -> void:
	var loaded_settings = _read_json_file(SETTINGS_PATH)
	if loaded_settings is Dictionary:
		for key in loaded_settings.keys():
			settings[key] = loaded_settings[key]

	var loaded_progress = _read_json_file(PROGRESS_PATH)
	if loaded_progress is Dictionary and loaded_progress.has("schemaVersion"):
		progress = loaded_progress
	else:
		var backup = _read_json_file(PROGRESS_BAK_PATH)
		if backup is Dictionary and backup.has("schemaVersion"):
			progress = backup


func save_settings() -> bool:
	return _write_json_atomic(SETTINGS_PATH, "", settings)


func record_match_summary(summary: MatchTypes.MatchSummary, player_participant_id: String = "aarav") -> bool:
	if summary == null or summary.match_id.is_empty():
		return false

	# Reject duplicate match IDs before updating totals
	var history: Array = progress.get("history", [])
	for item in history:
		if item is Dictionary and item.get("matchId", "") == summary.match_id:
			return false

	progress["matches"] = int(progress.get("matches", 0)) + 1
	if summary.winner_participant_id == player_participant_id:
		progress["wins"] = int(progress.get("wins", 0)) + 1
	elif summary.winner_participant_id.is_empty():
		progress["draws"] = int(progress.get("draws", 0)) + 1
	else:
		progress["losses"] = int(progress.get("losses", 0)) + 1

	for r in summary.round_results:
		if r.winning_participant_id == player_participant_id:
			if r.reason == MatchTypes.RoundReason.TAG:
				progress["tags"] = int(progress.get("tags", 0)) + 1
			elif r.reason == MatchTypes.RoundReason.ESCAPE:
				progress["escapes"] = int(progress.get("escapes", 0)) + 1

	history.push_front(summary.to_dict())
	while history.size() > MAX_HISTORY:
		history.pop_back()
	progress["history"] = history

	return _write_json_atomic(PROGRESS_PATH, PROGRESS_BAK_PATH, progress)


func _read_json_file(path: String):
	if not FileAccess.file_exists(path):
		return null
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return null
	var text: String = file.get_as_text()
	file.close()
	var parsed = JSON.parse_string(text)
	return parsed


func _write_json_atomic(target_path: String, backup_path: String, data: Dictionary) -> bool:
	var tmp_path: String = target_path + ".tmp"
	var text: String = JSON.stringify(data, "\t")
	var file := FileAccess.open(tmp_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(text)
	file.close()

	# Validate temp file before rotating
	var check = _read_json_file(tmp_path)
	if not (check is Dictionary):
		DirAccess.remove_absolute(tmp_path)
		return false

	if not backup_path.is_empty() and FileAccess.file_exists(target_path):
		if FileAccess.file_exists(backup_path):
			DirAccess.remove_absolute(backup_path)
		DirAccess.rename_absolute(target_path, backup_path)

	if FileAccess.file_exists(target_path):
		DirAccess.remove_absolute(target_path)

	var err: Error = DirAccess.rename_absolute(tmp_path, target_path)
	return err == OK
