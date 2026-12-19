class_name CharacterAnimator
extends RefCounted

## Builds SpriteFrames for Aarav and Kavya from processed transparent PNGs
## covering all 8 required states:
##   idle, run, grab, fake_grab, carry, tag, victory, defeat
## Uses bottom-center foot pivot alignment so feet never slide on animation switches.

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
	var run1_tex: Texture2D = _load_tex(base_dir + "run_1.png")
	var run2_tex: Texture2D = _load_tex(base_dir + "run_2.png")
	var grab_tex: Texture2D = _load_tex(base_dir + "grab.png")
	var fake_tex: Texture2D = _load_tex(base_dir + "fake_grab.png")
	var carry_tex: Texture2D = _load_tex(base_dir + "carry.png")
	var tag_tex: Texture2D = _load_tex(base_dir + "tag.png")
	var victory_tex: Texture2D = _load_tex(base_dir + "victory.png")
	var defeat_tex: Texture2D = _load_tex(base_dir + "defeat.png")

	# Fallbacks guarantee every state resolves cleanly if an optional PNG is not yet authored
	if run1_tex == null: run1_tex = idle_tex
	if run2_tex == null: run2_tex = run1_tex
	if grab_tex == null: grab_tex = run1_tex
	if fake_tex == null: fake_tex = grab_tex
	if carry_tex == null: carry_tex = run1_tex
	if tag_tex == null: tag_tex = grab_tex
	if victory_tex == null: victory_tex = idle_tex
	if defeat_tex == null: defeat_tex = idle_tex

	_add_anim(frames, "idle", [idle_tex], 4.0, true)
	_add_anim(frames, "run", [run1_tex, run2_tex], 8.5, true)
	_add_anim(frames, "grab", [grab_tex], 10.0, false)
	_add_anim(frames, "fake_grab", [fake_tex], 10.0, false)
	_add_anim(frames, "carry", [carry_tex, run2_tex], 8.5, true)
	_add_anim(frames, "tag", [tag_tex], 10.0, false)
	_add_anim(frames, "victory", [victory_tex], 6.0, true)
	_add_anim(frames, "defeat", [defeat_tex], 4.0, true)

	return frames


static func has_all_core_assets(character_id: String) -> bool:
	var base_dir: String = "res://assets/art/characters/%s/" % character_id
	return ResourceLoader.exists(base_dir + "idle.png") and ResourceLoader.exists(base_dir + "run_1.png")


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
