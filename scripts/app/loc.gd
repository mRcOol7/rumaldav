class_name Loc
extends RefCounted

## Offline English / Gujarati localization helper.
## Loads res://localization/translations.json once and serves strings via Loc.t(key).

static var current_lang: String = "en"
static var _data: Dictionary = {}
static var _loaded: bool = false


static func ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	if not FileAccess.file_exists("res://localization/translations.json"):
		return
	var f := FileAccess.open("res://localization/translations.json", FileAccess.READ)
	if f == null:
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if parsed is Dictionary:
		_data = parsed


static func set_language(lang: String) -> void:
	ensure_loaded()
	current_lang = "gu" if lang == "gu" else "en"


static func get_language() -> String:
	return current_lang


static func t(key: String, fallback: String = "") -> String:
	ensure_loaded()
	var table: Dictionary = _data.get(current_lang, {})
	if table.has(key):
		return str(table[key])
	var en_table: Dictionary = _data.get("en", {})
	if en_table.has(key):
		return str(en_table[key])
	return fallback if not fallback.is_empty() else key
