extends SceneTree

## Pure-Godot headless asset processor (no Pillow/ImageMagick required).
## Removes solid white or magenta backgrounds cleanly, splits 2x2 character sprite sheets,
## auto-trims transparent margins and aligns every frame to a common bottom-center foot pivot.
##
## Run with:
##   Godot_v4.8-stable_win64_console.exe --headless --path . --script tools/process_assets.gd

const CHAR_CANVAS: int = 256
const CHAR_FOOT_MARGIN: int = 12


func _init() -> void:
	print("=== Rumal Daav Asset Processor ===")
	_process_prop("assets/art/environment/neem_tree_raw.jpg", "assets/art/environment/neem_tree.png", "white_flood", 512)
	_process_prop("assets/art/environment/school_bench_raw.jpg", "assets/art/environment/school_bench.png", "white_flood", 512)
	_process_prop("assets/art/ui/rumal_raw.jpg", "assets/art/ui/rumal.png", "white_flood", 256)

	_process_character_sheet("assets/art/characters/aarav_sheet_a_raw.jpg", "assets/art/characters/aarav", ["idle", "run_1", "run_2", "grab"])
	_process_character_sheet("assets/art/characters/aarav_sheet_b_raw.jpg", "assets/art/characters/aarav", ["fake_grab", "carry", "tag", "victory"])
	_process_character_single("assets/art/characters/aarav_defeat_raw.jpg", "assets/art/characters/aarav/defeat.png")

	_process_character_sheet("assets/art/characters/kavya_sheet_a_raw.jpg", "assets/art/characters/kavya", ["idle", "run_1", "run_2", "grab"])
	_process_character_sheet("assets/art/characters/kavya_sheet_b_raw.jpg", "assets/art/characters/kavya", ["fake_grab", "carry", "tag", "victory"])
	_process_character_single("assets/art/characters/kavya_defeat_raw.jpg", "assets/art/characters/kavya/defeat.png")

	print("=== Done processing assets ===")
	quit(0)


func _load_image_abs(rel_path: String) -> Image:
	var abs_path: String = ProjectSettings.globalize_path("res://" + rel_path)
	if not FileAccess.file_exists(abs_path):
		return null
	var img := Image.new()
	var err: Error = img.load(abs_path)
	if err != OK:
		printerr("[WARN] Failed to load: %s (err=%d)" % [abs_path, err])
		return null
	img.convert(Image.FORMAT_RGBA8)
	return img


func _save_image_abs(img: Image, rel_path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path("res://" + rel_path)
	var dir_path: String = abs_path.get_base_dir()
	DirAccess.make_dir_recursive_absolute(dir_path)
	var err: Error = img.save_png(abs_path)
	if err == OK:
		print("[OK] Saved %s (%dx%d)" % [rel_path, img.get_width(), img.get_height()])
	else:
		printerr("[ERR] Save failed: %s (err=%d)" % [rel_path, err])


func _process_prop(in_path: String, out_path: String, mode: String, max_dim: int) -> void:
	var img := _load_image_abs(in_path)
	if img == null:
		print("[SKIP] Missing %s" % in_path)
		return
	if mode == "white_flood":
		_remove_white_border_flood(img)
	else:
		_remove_magenta_key(img)

	var used: Rect2i = img.get_used_rect()
	if used.size.x > 0 and used.size.y > 0:
		img = img.get_region(used)

	var w: int = img.get_width()
	var h: int = img.get_height()
	if w > max_dim or h > max_dim:
		var scale: float = float(max_dim) / float(maxi(w, h))
		img.resize(maxi(1, int(round(w * scale))), maxi(1, int(round(h * scale))), Image.INTERPOLATE_LANCZOS)

	_save_image_abs(img, out_path)


func _process_character_sheet(in_path: String, out_dir: String, names: Array[String]) -> void:
	var sheet := _load_image_abs(in_path)
	if sheet == null:
		print("[SKIP] Missing %s" % in_path)
		return
	_remove_magenta_key(sheet)

	var sw: int = sheet.get_width()
	var sh: int = sheet.get_height()
	var hw: int = sw / 2
	var hh: int = sh / 2

	var quadrants: Array[Rect2i] = [
		Rect2i(0, 0, hw, hh),
		Rect2i(hw, 0, sw - hw, hh),
		Rect2i(0, hh, hw, sh - hh),
		Rect2i(hw, hh, sw - hw, sh - hh),
	]

	for i in range(4):
		var cell: Image = sheet.get_region(quadrants[i])
		var used: Rect2i = cell.get_used_rect()
		if used.size.x <= 4 or used.size.y <= 4:
			printerr("[WARN] Empty panel %s in %s" % [names[i], in_path])
			continue
		var cropped: Image = cell.get_region(used)
		var target_h: float = float(CHAR_CANVAS - CHAR_FOOT_MARGIN * 2)
		var scale: float = minf(target_h / float(cropped.get_height()), float(CHAR_CANVAS - 20) / float(cropped.get_width()))
		var new_w: int = maxi(1, int(round(float(cropped.get_width()) * scale)))
		var new_h: int = maxi(1, int(round(float(cropped.get_height()) * scale)))
		cropped.resize(new_w, new_h, Image.INTERPOLATE_LANCZOS)

		var canvas := Image.create(CHAR_CANVAS, CHAR_CANVAS, false, Image.FORMAT_RGBA8)
		canvas.fill(Color(0, 0, 0, 0))
		var dst_x: int = (CHAR_CANVAS - new_w) / 2
		var dst_y: int = CHAR_CANVAS - CHAR_FOOT_MARGIN - new_h
		canvas.blit_rect(cropped, Rect2i(0, 0, new_w, new_h), Vector2i(dst_x, dst_y))

		_save_image_abs(canvas, "%s/%s.png" % [out_dir, names[i]])


func _process_character_single(in_path: String, out_path: String) -> void:
	var img := _load_image_abs(in_path)
	if img == null:
		print("[SKIP] Missing %s" % in_path)
		return
	_remove_magenta_key(img)
	var used: Rect2i = img.get_used_rect()
	if used.size.x <= 4 or used.size.y <= 4:
		printerr("[WARN] Empty image %s" % in_path)
		return
	var cropped: Image = img.get_region(used)
	var target_h: float = float(CHAR_CANVAS - CHAR_FOOT_MARGIN * 2)
	var scale: float = minf(target_h / float(cropped.get_height()), float(CHAR_CANVAS - 20) / float(cropped.get_width()))
	var new_w: int = maxi(1, int(round(float(cropped.get_width()) * scale)))
	var new_h: int = maxi(1, int(round(float(cropped.get_height()) * scale)))
	cropped.resize(new_w, new_h, Image.INTERPOLATE_LANCZOS)

	var canvas := Image.create(CHAR_CANVAS, CHAR_CANVAS, false, Image.FORMAT_RGBA8)
	canvas.fill(Color(0, 0, 0, 0))
	var dst_x: int = (CHAR_CANVAS - new_w) / 2
	var dst_y: int = CHAR_CANVAS - CHAR_FOOT_MARGIN - new_h
	canvas.blit_rect(cropped, Rect2i(0, 0, new_w, new_h), Vector2i(dst_x, dst_y))
	_save_image_abs(canvas, out_path)


func _remove_white_border_flood(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var visited := PackedByteArray()
	visited.resize(w * h)
	var queue: Array[Vector2i] = []

	for x in range(w):
		queue.append(Vector2i(x, 0))
		queue.append(Vector2i(x, h - 1))
	for y in range(1, h - 1):
		queue.append(Vector2i(0, y))
		queue.append(Vector2i(w - 1, y))

	var head: int = 0
	while head < queue.size():
		var p: Vector2i = queue[head]
		head += 1
		var idx: int = p.y * w + p.x
		if visited[idx] != 0:
			continue
		visited[idx] = 1
		var c: Color = img.get_pixel(p.x, p.y)
		# Near-white background check (leaves coloured art & interior whites untouched)
		var is_bg: bool = (c.r > 0.87 and c.g > 0.87 and c.b > 0.85 and absf(c.r - c.g) < 0.08 and absf(c.g - c.b) < 0.08)
		if is_bg:
			img.set_pixel(p.x, p.y, Color(c.r, c.g, c.b, 0.0))
			if p.x > 0: queue.append(Vector2i(p.x - 1, p.y))
			if p.x < w - 1: queue.append(Vector2i(p.x + 1, p.y))
			if p.y > 0: queue.append(Vector2i(p.x, p.y - 1))
			if p.y < h - 1: queue.append(Vector2i(p.x, p.y + 1))


func _remove_magenta_key(img: Image) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	for y in range(h):
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
			# Magenta has high red & blue, low green
			var rb_min: float = minf(c.r, c.b)
			var mag_score: float = rb_min - c.g
			if mag_score > 0.28 and c.r > 0.55 and c.b > 0.50:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
			elif mag_score > 0.14 and c.r > 0.45 and c.b > 0.40:
				# Soften magenta fringe along character outlines
				var alpha: float = clampf(1.0 - (mag_score - 0.14) / 0.16, 0.0, 1.0)
				var desat: float = (c.r + c.b) * 0.5
				img.set_pixel(x, y, Color(minf(c.r, desat * 0.55), c.g, minf(c.b, desat * 0.55), c.a * alpha))
