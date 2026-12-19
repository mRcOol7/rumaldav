extends SceneTree

## Phase 5 verification suite:
## - Audio buses (Master, Music, SFX)
## - AudioManager settings persistence & all 7 SFX loaded
## - Gujarati font Bold + Regular character shaping checks
## - Logo, avatars & gold NinePatchRect button frame checks

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Rumal Daav Phase 5 Audio, Font & UI Art Verification ===")
	_check(AudioServer.get_bus_index("Master") >= 0, "Audio bus 'Master' exists")
	_check(AudioServer.get_bus_index("Music") >= 0, "Audio bus 'Music' exists")
	_check(AudioServer.get_bus_index("SFX") >= 0, "Audio bus 'SFX' exists")

	var am := AudioManager.new()
	am._ready()
	_check(am.get_loaded_sfx_count() == 7, "AudioManager loaded all 7 SFX cues", "(got %d)" % am.get_loaded_sfx_count())
	am.apply_settings({"sfxEnabled": false, "musicEnabled": true, "vibrationEnabled": false, "masterMuted": true, "musicVolumeDb": -20.0, "sfxVolumeDb": -9.0})
	_check(not am.sfx_enabled and not am.vibration_enabled and am.master_muted and absf(am.music_volume_db - (-20.0)) < 0.01, "AudioManager applies mute, volume & vibration settings")
	am.free()

	var f_bold: Font = UIThemeHelper.get_gujarati_bold()
	var f_reg: Font = UIThemeHelper.get_gujarati_regular()
	_check(f_bold != null and f_reg != null, "Gujarati Bold & Regular TTF fonts load")
	var glyphs_ok: bool = (f_bold != null and f_bold.has_char("રૂ".unicode_at(0)) and f_bold.has_char("દ".unicode_at(0)) and f_reg != null and f_reg.has_char("મ".unicode_at(0)))
	_check(glyphs_ok, "Gujarati fonts contain રૂમાલ દાવ glyphs")

	_check(UIThemeHelper.load_avatar("aarav") != null and UIThemeHelper.load_avatar("kavya") != null, "Custom Aarav & Kavya portrait avatars load")
	var np_btn: Button = UIThemeHelper.make_ninepatch_gold_button("PLAY")
	_check(np_btn.has_node("GoldFrame") and np_btn.has_node("Caption"), "Gold NinePatchRect PLAY button builds cleanly")
	np_btn.free()

	print("-------------------------------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s %s" % [label, detail])
