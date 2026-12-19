class_name CharacterAnimator
extends RefCounted

## Unified ChatGPT v2 SpriteFrames loader for Aarav and Kavya.
## Loads all 10 multi-frame clips (96 total frames across both runners):
##   idle (4), run (8), run_up (4), run_down (4), grab (4),
##   fake_grab (4), carry (8), tag (4), victory (4), defeat (4)
## Loop rules:
##   - Loop: idle, run, run_up, run_down, carry, victory
##   - Play once (hold final pose): grab, fake_grab, tag, defeat

const REQUIRED_ANIMS: Array[String] = [
	"idle",
	"run",
	"grab",
	"fake_grab",
	"carry",
	"tag",
	"victory",
	"defeat",
]

const V2_CLIP_CONFIG: Dictionary = {
	"idle": {"count": 4, "fps": 5.5, "loop": true},
	"run": {"count": 8, "fps": 11.5, "loop": true},
	"run_up": {"count": 4, "fps": 10.0, "loop": true},
	"run_down": {"count": 4, "fps": 10.0, "loop": true},
	"grab": {"count": 4, "fps": 11.0, "loop": false},
	"fake_grab": {"count": 4, "fps": 11.0, "loop": false},
	"carry": {"count": 8, "fps": 11.5, "loop": true},
	"tag": {"count": 4, "fps": 12.0, "loop": false},
	"victory": {"count": 4, "fps": 7.0, "loop": true},
	"defeat": {"count": 4, "fps": 6.0, "loop": false},
}


static func build_sprite_frames(character_id: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	var v2_dir: String = "res://assets/art/characters/%s/chatgpt_v2/" % character_id
	for clip in V2_CLIP_CONFIG.keys():
		var cfg: Dictionary = V2_CLIP_CONFIG[clip]
		var count: int = int(cfg["count"])
		var fps: float = float(cfg["fps"])
		var loop: bool = bool(cfg["loop"])
		var texs: Array = []
		for i in range(count):
			var path: String = "%s%s/frame_%d.png" % [v2_dir, clip, i]
			if ResourceLoader.exists(path):
				var t: Texture2D = load(path) as Texture2D
				if t != null:
					texs.append(t)
		if not texs.is_empty():
			_add_anim(frames, clip, texs, fps, loop)
	return frames


static func has_chatgpt_v2_frames(character_id: String) -> bool:
	var v2_dir: String = "res://assets/art/characters/%s/chatgpt_v2/" % character_id
	return ResourceLoader.exists(v2_dir + "run/frame_0.png") and ResourceLoader.exists(v2_dir + "idle/frame_0.png")


static func has_all_core_assets(character_id: String) -> bool:
	return has_chatgpt_v2_frames(character_id)


static func _add_anim(frames: SpriteFrames, anim_name: String, textures: Array, fps: float, loop: bool) -> void:
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)
	for tex in textures:
		if tex != null:
			frames.add_frame(anim_name, tex)
