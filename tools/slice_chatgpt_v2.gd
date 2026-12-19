extends SceneTree

## Slices all 20 ChatGPT v2 character sprite sheets (96 total frames) from
## references/chatgpt_v2/references/sprites/ using the exact 444x444 cell grid
## specified in references/chatgpt_v2/ANTIGRAVITY.md.
## Stages output cleanly under assets/art/characters/<char>/chatgpt_v2/<clip>/frame_<i>.png
## without overwriting existing v1 sprites or CharacterRig2D.

const CELL_SIZE: int = 444
const OUT_SIZE: int = 320  # Optimised for Android VRAM while staying razor-sharp

const CLIP_ROWS: Dictionary = {
	"idle": 1,
	"run": 2,
	"run_up": 1,
	"run_down": 1,
	"grab": 1,
	"fake_grab": 1,
	"carry": 2,
	"tag": 1,
	"victory": 1,
	"defeat": 1,
}


func _init() -> void:
	print("=== Slicing ChatGPT v2 Sprite Pack (20 sheets / 96 frames) ===")
	var total_saved: int = 0
	for char_id in ["aarav", "kavya"]:
		for clip in CLIP_ROWS.keys():
			var rows: int = int(CLIP_ROWS[clip])
			var src_rel: String = "references/chatgpt_v2/references/sprites/%s_%s.png" % [char_id, clip]
			var out_rel: String = "assets/art/characters/%s/chatgpt_v2/%s" % [char_id, clip]
			total_saved += _slice_sheet(src_rel, out_rel, rows, clip == "run" or clip == "carry")
	print("=== TOTAL V2 FRAMES SAVED: %d ===" % total_saved)
	quit(0 if total_saved == 96 else 1)


func _slice_sheet(src_rel: String, out_dir_rel: String, rows: int, preserve_airborne: bool) -> int:
	var abs_src: String = ProjectSettings.globalize_path("res://" + src_rel)
	var img := Image.new()
	var err: Error = img.load(abs_src)
	if err != OK:
		printerr("[ERR] Failed to load %s (err=%d)" % [src_rel, err])
		return 0
	img.convert(Image.FORMAT_RGBA8)

	var abs_out_dir: String = ProjectSettings.globalize_path("res://" + out_dir_rel)
	DirAccess.make_dir_recursive_absolute(abs_out_dir)

	var sw: int = img.get_width()
	var sh: int = img.get_height()
	var cell_w: float = float(sw) / 4.0
	var cell_h: float = float(sh) / float(rows)

	var cells: Array[Image] = []
	var used_rects: Array[Rect2i] = []
	var max_bottom_y: int = 0

	for r in range(rows):
		for c in range(4):
			var rx: int = int(round(float(c) * cell_w))
			var ry: int = int(round(float(r) * cell_h))
			var rw: int = mini(sw - rx, int(round(cell_w)))
			var rh: int = mini(sh - ry, int(round(cell_h)))
			var cell: Image = img.get_region(Rect2i(rx, ry, rw, rh))
			_remove_near_white_border_flood(cell)
			var used: Rect2i = cell.get_used_rect()
			if used.size.y > 0:
				max_bottom_y = maxi(max_bottom_y, used.position.y + used.size.y)
			cells.append(cell)
			used_rects.append(used)

	var saved: int = 0
	for i in range(cells.size()):
		var cell: Image = cells[i]
		var used: Rect2i = used_rects[i]
		if used.size.x <= 2 or used.size.y <= 2:
			printerr("[WARN] Empty frame %d in %s" % [i, src_rel])
			continue

		var cw: int = CELL_SIZE
		var ch: int = CELL_SIZE
		var aligned := Image.create(cw, ch, false, Image.FORMAT_RGBA8)
		aligned.fill(Color(0, 0, 0, 0))

		# Scale gently if a source pose exceeds 420px, preserving proportions across clip
		var scale_f: float = minf(1.0, minf(416.0 / float(used.size.x), 416.0 / float(used.size.y)))
		var cropped: Image = cell.get_region(used)
		if scale_f < 1.0:
			cropped.resize(maxi(1, int(round(used.size.x * scale_f))), maxi(1, int(round(used.size.y * scale_f))), Image.INTERPOLATE_LANCZOS)

		var dst_x: int = clampi((cw - cropped.get_width()) / 2, 0, cw - cropped.get_width())
		var dst_y: int
		if preserve_airborne:
			var lift: int = max_bottom_y - (used.position.y + used.size.y)
			dst_y = clampi(ch - 18 - cropped.get_height() - lift, 0, ch - cropped.get_height())
		else:
			dst_y = clampi(ch - 18 - cropped.get_height(), 0, ch - cropped.get_height())

		aligned.blit_rect(cropped, Rect2i(0, 0, cropped.get_width(), cropped.get_height()), Vector2i(dst_x, dst_y))
		aligned.resize(OUT_SIZE, OUT_SIZE, Image.INTERPOLATE_LANCZOS)

		var out_path: String = "%s/frame_%d.png" % [abs_out_dir, i]
		if aligned.save_png(out_path) == OK:
			saved += 1

	print("[OK] %s -> %d/%d frames (%dx%d source)" % [out_dir_rel, saved, rows * 4, sw, sh])
	return saved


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
			img.set_pixel(p.x, p.y, Color(0, 0, 0, 0))
			if p.x > 0: queue.append(Vector2i(p.x - 1, p.y))
			if p.x < w - 1: queue.append(Vector2i(p.x + 1, p.y))
			if p.y > 0: queue.append(Vector2i(p.x, p.y - 1))
			if p.y < h - 1: queue.append(Vector2i(p.x, p.y + 1))
