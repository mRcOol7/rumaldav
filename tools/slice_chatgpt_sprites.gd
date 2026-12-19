extends SceneTree

## Slices the ChatGPT 1774x887 4x2 right-facing running sheets from references/sprites/
## using the exact boundaries specified in references/sprites/ANTIGRAVITY.md:
##   x = [0, 444, 887, 1331, 1774]
##   y = [0, 444, 887]
## Preserves airborne height relative to a shared bottom baseline per sheet,
## strips near-white border background cleanly (preserving white headbands & shoes!),
## and writes transparent 444x444 PNGs into assets/art/characters/<name>/chatgpt_run/.

const X_BOUNDS: Array[int] = [0, 444, 887, 1331, 1774]
const Y_BOUNDS: Array[int] = [0, 444, 887]
const OUT_SIZE: int = 320  # Optimised for mobile Android VRAM while staying razor-sharp


func _init() -> void:
	print("=== Slicing ChatGPT Running Sprite Sheets ===")
	_slice_sheet("references/sprites/aarav_run.png", "assets/art/characters/aarav/chatgpt_run")
	_slice_sheet("references/sprites/kavya_run.png", "assets/art/characters/kavya/chatgpt_run")
	print("=== Done slicing ChatGPT running sheets ===")
	quit(0)


func _slice_sheet(src_rel: String, out_dir_rel: String) -> void:
	var abs_src: String = ProjectSettings.globalize_path("res://" + src_rel)
	var img := Image.new()
	var err: Error = img.load(abs_src)
	if err != OK:
		printerr("[ERR] Failed to load %s (err=%d)" % [src_rel, err])
		return
	img.convert(Image.FORMAT_RGBA8)
	print("[INFO] Loaded %s (%dx%d)" % [src_rel, img.get_width(), img.get_height()])

	var abs_out_dir: String = ProjectSettings.globalize_path("res://" + out_dir_rel)
	DirAccess.make_dir_recursive_absolute(abs_out_dir)

	var cells: Array[Image] = []
	var max_bottom_y: int = 0
	var used_rects: Array[Rect2i] = []

	for row in range(2):
		for col in range(4):
			var rx: int = mini(X_BOUNDS[col], img.get_width() - 1)
			var ry: int = mini(Y_BOUNDS[row], img.get_height() - 1)
			var rw: int = mini(X_BOUNDS[col + 1], img.get_width()) - rx
			var rh: int = mini(Y_BOUNDS[row + 1], img.get_height()) - ry
			var cell: Image = img.get_region(Rect2i(rx, ry, rw, rh))
			# Remove near-white edge background while keeping white headbands/socks/shoes intact!
			_remove_near_white_border_flood(cell)
			var used: Rect2i = cell.get_used_rect()
			if used.size.y > 0:
				max_bottom_y = maxi(max_bottom_y, used.position.y + used.size.y)
			cells.append(cell)
			used_rects.append(used)

	# Align horizontally by bounding-box center while preserving relative vertical height above max_bottom_y
	for i in range(cells.size()):
		var cell: Image = cells[i]
		var cw: int = cell.get_width()
		var ch: int = cell.get_height()
		var used: Rect2i = used_rects[i]
		if used.size.x <= 0 or used.size.y <= 0:
			continue

		# Compute target shift so horizontal center sits at cell center & ground aligns cleanly
		var aligned := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
		aligned.fill(Color(0, 0, 0, 0))
		var dst_x: int = clampi((cw - used.size.x) / 2, 0, cw - used.size.x)
		# Keep original airborne vertical lift relative to the sheet's lowest foot contact!
		var dst_y: int = clampi((ch - 18) - (max_bottom_y - used.position.y), 0, ch - used.size.y)
		aligned.blit_rect(cell, used, Vector2i(dst_x, dst_y))

		aligned.resize(OUT_SIZE, OUT_SIZE, Image.INTERPOLATE_LANCZOS)
		var out_path: String = "%s/run_%d.png" % [abs_out_dir, i]
		var save_err: Error = aligned.save_png(out_path)
		if save_err == OK:
			print("[OK] Saved %s/run_%d.png (used=%s)" % [out_dir_rel, i, str(used)])
		else:
			printerr("[ERR] Failed to save %s" % out_path)


func _remove_near_white_border_flood(img: Image) -> void:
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
		if c.a < 0.08:
			img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
			if p.x > 0: queue.append(Vector2i(p.x - 1, p.y))
			if p.x < w - 1: queue.append(Vector2i(p.x + 1, p.y))
			if p.y > 0: queue.append(Vector2i(p.x, p.y - 1))
			if p.y < h - 1: queue.append(Vector2i(p.x, p.y + 1))
			continue
		var is_bg: bool = (c.r > 0.88 and c.g > 0.88 and c.b > 0.88 and absf(c.r - c.g) < 0.07 and absf(c.g - c.b) < 0.07)
		if is_bg:
			img.set_pixel(p.x, p.y, Color(c.r, c.g, c.b, 0.0))
			if p.x > 0: queue.append(Vector2i(p.x - 1, p.y))
			if p.x < w - 1: queue.append(Vector2i(p.x + 1, p.y))
			if p.y > 0: queue.append(Vector2i(p.x, p.y - 1))
			if p.y < h - 1: queue.append(Vector2i(p.x, p.y + 1))
