class_name CharacterAnimator
extends RefCounted

## Builds SpriteFrames for Aarav and Kavya from processed transparent PNGs
## covering all 8 required states:
##   idle, run, grab, fake_grab, carry, tag, victory, defeat
## Prioritises the ChatGPT 8-frame running sequences under chatgpt_run/run_0..7.png
## while keeping Phase 3 single-pose backups as fallback.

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


static func build_sprite_frames(character_id: String) -> SpriteFrames:
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	var base_dir: String = "res://assets/art/characters/%s/" % character_id
	var idle_tex: Texture2D = _load_tex(base_dir + "idle.png")
	var grab_tex: Texture2D = _load_tex(base_dir + "grab.png")
	var fake_tex: Texture2D = _load_tex(base_dir + "fake_grab.png")
	var carry_tex: Texture2D = _load_tex(base_dir + "carry.png")
	var tag_tex: Texture2D = _load_tex(base_dir + "tag.png")
	var victory_tex: Texture2D = _load_tex(base_dir + "victory.png")
	var defeat_tex: Texture2D = _load_tex(base_dir + "defeat.png")

	# Prefer the 8 sliced ChatGPT running frames (run_0..run_7)
	var chatgpt_run: Array[Texture2D] = []
	for i in range(8):
		var t: Texture2D = _load_tex(base_dir + "chatgpt_run/run_%d.png" % i)
		if t != null:
			chatgpt_run.append(t)

	var run_frames: Array = []
	if chatgpt_run.size() >= 4:
		run_frames = chatgpt_run
	else:
		var run1: Texture2D = _load_tex(base_dir + "run_1.png")
		var run2: Texture2D = _load_tex(base_dir + "run_2.png")
		if run1 != null: run_frames.append(run1)
		if run2 != null: run_frames.append(run2)
		if run_frames.is_empty() and idle_tex != null:
			run_frames.append(idle_tex)

	if grab_tex == null and not run_frames.is_empty(): grab_tex = run_frames[0]
	if fake_tex == null: fake_tex = grab_tex
	if carry_tex == null and not run_frames.is_empty(): carry_tex = run_frames[0]
	if tag_tex == null: tag_tex = grab_tex
	if victory_tex == null: victory_tex = idle_tex
	if defeat_tex == null: defeat_tex = idle_tex

	_add_anim(frames, "idle", [idle_tex] if idle_tex != null else run_frames, 4.0, true)
	_add_anim(frames, "run", run_frames, 11.0, true)
	_add_anim(frames, "grab", [grab_tex], 10.0, false)
	_add_anim(frames, "fake_grab", [fake_tex], 10.0, false)
	_add_anim(frames, "carry", run_frames if chatgpt_run.size() >= 4 else [carry_tex], 11.0, true)
	_add_anim(frames, "tag", [tag_tex], 10.0, false)
	_add_anim(frames, "victory", [victory_tex], 6.0, true)
	_add_anim(frames, "defeat", [defeat_tex], 4.0, true)

	return frames


static func has_chatgpt_run_frames(character_id: String) -> bool:
	var base_dir: String = "res://assets/art/characters/%s/chatgpt_run/" % character_id
	for i in range(8):
		if not ResourceLoader.exists(base_dir + "run_%d.png" % i):
			return false
	return true


static func has_all_core_assets(character_id: String) -> bool:
	var base_dir: String = "res://assets/art/characters/%s/" % character_id
	return ResourceLoader.exists(base_dir + "idle.png") and (
		has_chatgpt_run_frames(character_id) or ResourceLoader.exists(base_dir + "run_1.png")
	)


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
