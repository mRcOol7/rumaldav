extends SceneTree

## Verifies all Phase 3 textures, transparent PNGs and SpriteFrames animations.

var _passed: int = 0
var _failed: int = 0


func _init() -> void:
	print("=== Rumal Daav Phase 3 Asset & Animation Verification ===")
	var env_paths: Array[String] = [
		"res://assets/art/environment/ground_sand.jpg",
		"res://assets/art/environment/school_facade.jpg",
		"res://assets/art/environment/neem_tree.png",
		"res://assets/art/environment/school_bench.png",
		"res://assets/art/ui/rumal.png",
	]
	for p in env_paths:
		var ok: bool = ResourceLoader.exists(p) and (load(p) is Texture2D)
		_check(ok, "Env/Prop texture loads: %s" % p)

	for char_id in ["aarav", "kavya"]:
		_check(CharacterAnimator.has_all_core_assets(char_id), "Core assets exist for %s" % char_id)
		var sf: SpriteFrames = CharacterAnimator.build_sprite_frames(char_id)
		for anim in CharacterAnimator.REQUIRED_ANIMS:
			var has_anim: bool = sf.has_animation(anim) and sf.get_frame_count(anim) > 0 and sf.get_frame_texture(anim, 0) != null
			_check(has_anim, "%s animation '%s' ready" % [char_id, anim])

	print("---------------------------------------------------------")
	print("PASSED: %d | FAILED: %d" % [_passed, _failed])
	quit(0 if _failed == 0 else 1)


func _check(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
		print("[PASS] %s" % label)
	else:
		_failed += 1
		printerr("[FAIL] %s" % label)
