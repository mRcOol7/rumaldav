class_name CharacterAnimator
extends RefCounted

## Builds SpriteFrames for Aarav and Kavya.
## Prioritises the staged ChatGPT v2 96-frame pack (assets/art/characters/<id>/chatgpt_v2/)
## supporting all 10 clips:
##   idle (4), run (8), run_up (4), run_down (4), grab (4),
##   fake_grab (4), carry (8), tag (4), victory (4), defeat (4)
## Loop rules match references/chatgpt_v2/ANTIGRAVITY.md:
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
	if has_chatgpt_v2_frames(character_id):
		for clip in V2_CLIP_CONFIG.keys():
			var cfg: Dictionary = V2_CLIP_CONFIG[clip]
			var count: int = int(cfg["count"])
			var fps: float = float(cfg["fps"])
			var loop: bool = bool(cfg["loop"])
			var texs: Array = []
			for i in range(count):
				var t: Texture2D = _load_tex("%s%s/frame_%d.png" % [v2_dir, clip, i])
				if t != null:
					texs.append(t)
			if not texs.is_empty():
				_add_anim(frames, clip, texs, fps, loop)
		return frames

	# Fallback to earlier single-pose / v1 run sheets if v2 folder not present
	var base_dir: String = "res://assets/art/characters/%s/" % character_id
	var idle_tex: Texture2D = _load_tex(base_dir + "idle.png")
	var chatgpt_run: Array[Texture2D] = []
	for i in range(8):
		var t: Texture2D = _load_tex(base_dir + "chatgpt_run/run_%d.png" % i)
		if t != null:
			chatgpt_run.append(t)
	var run_frames: Array = chatgpt_run if chatgpt_run.size() >= 4 else [idle_tex]
	_add_anim(frames, "idle", [idle_tex] if idle_tex != null else run_frames, 4.0, true)
	_add_anim(frames, "run", run_frames, 11.0, true)
	_add_anim(frames, "grab", [run_frames[0]], 10.0, false)
	_add_anim(frames, "fake_grab", [run_frames[0]], 10.0, false)
	_add_anim(frames, "carry", run_frames, 11.0, true)
	_add_anim(frames, "tag", [run_frames[0]], 10.0, false)
	_add_anim(frames, "victory", [idle_tex] if idle_tex != null else run_frames, 6.0, true)
	_add_anim(frames, "defeat", [idle_tex] if idle_tex != null else run_frames, 4.0, false)
	return frames


static func has_chatgpt_v2_frames(character_id: String) -> bool:
	var v2_dir: String = "res://assets/art/characters/%s/chatgpt_v2/" % character_id
	return ResourceLoader.exists(v2_dir + "run/frame_0.png") and ResourceLoader.exists(v2_dir + "idle/frame_0.png")


static func has_chatgpt_run_frames(character_id: String) -> bool:
	var base_dir: String = "res://assets/art/characters/%s/chatgpt_run/" % character_id
	for i in range(8):
		if not ResourceLoader.exists(base_dir + "run_%d.png" % i):
			return false
	return true


static func has_all_core_assets(character_id: String) -> bool:
	return has_chatgpt_v2_frames(character_id) or has_chatgpt_run_frames(character_id)


static func _add_anim(frames: SpriteFrames, anim_name: String, textures: Array, fps: float, loop: bool) -> void:
	frames.add_animation(anim_name)
	frames.set_animation_speed(anim_name, fps)
	frames.set_animation_loop(anim_name, loop)
	for tex in textures:
		if tex != null:
			frames.add_frame(anim_name, tex)


static func _load_tex(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D
