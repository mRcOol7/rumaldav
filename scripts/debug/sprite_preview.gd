extends Node2D

## Standalone preview scene for inspecting the sliced ChatGPT running sheets
## at normal speed (11 fps) and slow motion (0.25x) with a shared ground baseline.

var _aarav: AnimatedSprite2D
var _kavya: AnimatedSprite2D
var _info: Label
var _speed_scale: float = 1.0
var _flip: bool = false


func _ready() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0.22, 0.24, 0.28, 1.0)
	bg.size = Vector2(1280, 720)
	add_child(bg)

	_aarav = AnimatedSprite2D.new()
	_aarav.sprite_frames = CharacterAnimator.build_sprite_frames("aarav")
	_aarav.position = Vector2(400, 460)
	_aarav.offset = Vector2(0, -145)
	_aarav.scale = Vector2(0.85, 0.85)
	_aarav.play("run")
	add_child(_aarav)

	_kavya = AnimatedSprite2D.new()
	_kavya.sprite_frames = CharacterAnimator.build_sprite_frames("kavya")
	_kavya.position = Vector2(880, 460)
	_kavya.offset = Vector2(0, -145)
	_kavya.scale = Vector2(0.85, 0.85)
	_kavya.play("run")
	add_child(_kavya)

	_info = Label.new()
	_info.position = Vector2(40, 30)
	_info.add_theme_font_size_override("font_size", 22)
	add_child(_info)
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode == KEY_SPACE:
			_speed_scale = 0.25 if _speed_scale > 0.5 else 1.0
		elif event.physical_keycode == KEY_F:
			_flip = not _flip
			_aarav.flip_h = _flip
			_kavya.flip_h = _flip
		_aarav.speed_scale = _speed_scale
		_kavya.speed_scale = _speed_scale


func _process(_delta: float) -> void:
	_info.text = "ChatGPT Sprite Preview  |  Speed: %.2fx (Space to toggle slow-mo)  |  Flip (F): %s  |  Aarav f%d  Kavya f%d" % [
		_speed_scale, str(_flip), _aarav.frame, _kavya.frame
	]


func _draw() -> void:
	# Shared ground baseline
	draw_line(Vector2(100, 460), Vector2(1180, 460), Color(0.95, 0.85, 0.25, 0.9), 3.0)
