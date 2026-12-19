extends SceneTree

## Verifies all 20 ChatGPT v2 sprite sheets (96 frames), loop rules, app icon & splash background.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Rumal Daav ChatGPT v2 Pack Verification (96 Frames) ===")
	_check(ResourceLoader.exists("res://assets/art/ui/app_icon.png") and load("res://assets/art/ui/app_icon.png") is Texture2D, "app_icon.png loads")
	_check(ResourceLoader.exists("res://assets/art/ui/splash_bg.png") and load("res://assets/art/ui/splash_bg.png") is Texture2D, "splash_bg.png loads")

	var total_frames: int = 0
	for c in ["aarav", "kavya"]:
		_check(CharacterAnimator.has_chatgpt_v2_frames(c), "v2 frames detected for %s" % c)
		var sf: SpriteFrames = CharacterAnimator.build_sprite_frames(c)
		for clip in CharacterAnimator.V2_CLIP_CONFIG.keys():
			var cfg: Dictionary = CharacterAnimator.V2_CLIP_CONFIG[clip]
			var exp_count: int = int(cfg["count"])
			var exp_loop: bool = bool(cfg["loop"])
			var ok_count: bool = sf.has_animation(clip) and sf.get_frame_count(clip) == exp_count
			var ok_loop: bool = sf.has_animation(clip) and sf.get_animation_loop(clip) == exp_loop
			total_frames += sf.get_frame_count(clip) if sf.has_animation(clip) else 0
			_check(ok_count and ok_loop, "%s/%s (%d frames, loop=%s)" % [c, clip, exp_count, str(exp_loop)])

	_check(total_frames == 96, "Total v2 animation frames == 96", "(got %d)" % total_frames)
	print("----------------------------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String, detail: String = "") -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s %s" % [label, detail])
