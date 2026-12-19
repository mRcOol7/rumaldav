extends SceneTree

## Verifies every supplied rumal_art resource (6 arenas, 27 AtlasTextures)
## and all 16 sliced ChatGPT character running frames.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Rumal Daav rumal_art & ChatGPT Sprite Verification ===")
	for a in ["school", "village", "society", "beach", "monsoon", "stadium"]:
		_check_tex("res://rumal_art/arenas/%s.png" % a)

	for fx in ["arrow", "dust", "leaf", "rumal_ground", "rumal_held", "rumal_wave", "sparkle", "speed", "splash"]:
		_check_tex("res://rumal_art/effects/%s.tres" % fx)

	for pr in ["bag_blue", "bag_purple", "bell", "bench", "books", "bottle", "flowers", "neem_tree", "shrub"]:
		_check_tex("res://rumal_art/props/%s.tres" % pr)

	for ui in ["home", "pause", "play", "restart", "settings", "sound", "teams", "trophy", "tutorial"]:
		_check_tex("res://rumal_art/ui/%s.tres" % ui)

	for c in ["aarav", "kavya"]:
		_check(CharacterAnimator.has_chatgpt_run_frames(c), "ChatGPT 8-frame run set ready for %s" % c)
		var sf: SpriteFrames = CharacterAnimator.build_sprite_frames(c)
		_check(sf.get_frame_count("run") == 8, "%s AnimatedSprite2D 'run' has 8 frames" % c)

	print("-----------------------------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check_tex(path: String) -> void:
	var ok: bool = ResourceLoader.exists(path) and (load(path) is Texture2D)
	_check(ok, "Loads Texture2D: %s" % path)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)
