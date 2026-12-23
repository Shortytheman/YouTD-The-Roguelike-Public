extends SceneTree


# Draws imported animated towers the way the game shows them,
# to check new art at a glance: per tower its 4 frames on the
# build tile at game scale, then the strike frame facing left
# (mirrored, unless the tower already attacks to the left).
#
# Things to look for:
# - the platform fills the green tile, not bigger or smaller
# - the tower doesn't jump between frames
# - no parts of neighbouring frames, no magenta or pink edges
# - the last strike attacks to the left (if not, fix the
#   tower in facing_overrides.json)
#
# Writes one image per animation sheet to
# art/towers/review/<sheet>.png. Run after the import tool,
# from outside the project:
#   godot --headless --script <project>/tools/tower_art/review_tower_art.gd -- <project folder> [sheet file names]
# Without sheet names, all sheets are reviewed.

const TowerArt = preload("tower_art.gd")

const TILE_SIZE: Vector2 = Vector2(256, 128)
const CELL_SIZE: Vector2i = Vector2i(300, 340)
const BACKGROUND: Color = Color(0.62, 0.52, 0.4)
const TILE_COLOR: Color = Color(0.1, 0.8, 0.1)


func _initialize():
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var project_dir: String = args[0]
	var wanted_sheets: PackedStringArray = args.slice(1)
	var review_dir: String = project_dir.path_join("art/towers/review")
	DirAccess.make_dir_recursive_absolute(review_dir)
	if !FileAccess.file_exists(review_dir.path_join(".gdignore")):
		FileAccess.open(review_dir.path_join(".gdignore"), FileAccess.WRITE).store_string("")

	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string(project_dir.path_join("tools/tower_art/animation_sheets.json")))
	for sheet in manifest:
		var sheet_name: String = sheet["file"].get_basename()
		if !wanted_sheets.is_empty() && !wanted_sheets.has(sheet["file"]) && !wanted_sheets.has(sheet_name):
			continue

		var slugs: Array = sheet["towers"].filter(func(slug): return FileAccess.file_exists(project_dir.path_join("art/towers/%s_frame1.png" % slug)))
		if slugs.is_empty():
			continue

		var out: Image = _draw_sheet(project_dir, slugs)
		var out_path: String = review_dir.path_join(sheet_name + ".png")
		out.save_png(out_path)
		print("Review: %s" % out_path)

	quit()


func _draw_sheet(project_dir: String, slugs: Array) -> Image:
	var out: Image = Image.create(CELL_SIZE.x * 5, CELL_SIZE.y * slugs.size(), false, Image.FORMAT_RGBA8)
	out.fill(BACKGROUND)

	for row in range(slugs.size()):
		var slug: String = slugs[row]
		var scene_text: String = FileAccess.get_file_as_string(project_dir.path_join("src/towers/tower_sprites/%s_1.tscn" % slug))
		var sprite_scale: float = _read_number(scene_text, "scale = Vector2(")
		var offset: Vector2 = Vector2(_read_number(scene_text, "offset = Vector2("), _read_number(scene_text, "offset = Vector2(", 1))
		var facing: int = 1 if !scene_text.contains("facing = -1") else -1

		for column in range(5):
			var frame_number: int = 3 if column == 4 else column + 1
			var frame: Image = Image.load_from_file(project_dir.path_join("art/towers/%s_frame%d.png" % [slug, frame_number]))
			var mirrored: bool = column == 4 && facing == 1
			var cell_origin: Vector2i = Vector2i(column * CELL_SIZE.x, row * CELL_SIZE.y)
			var tile_center: Vector2i = cell_origin + Vector2i(CELL_SIZE.x / 2, CELL_SIZE.y - int(TILE_SIZE.y / 2) - 10)
			_draw_tile(out, tile_center)
			_draw_frame(out, frame, sprite_scale, offset, mirrored, tile_center)

	return out


# Draws a frame the way Sprite2D does: centered on the
# offset, scaled, optionally mirrored (which mirrors the
# offset too, see AnimatedTowerSprite.face_towards())
func _draw_frame(out: Image, frame: Image, sprite_scale: float, offset: Vector2, mirrored: bool, tile_center: Vector2i):
	var image: Image = frame.duplicate()
	if mirrored:
		image.flip_x()
		offset.x = -offset.x
	var size: Vector2i = Vector2i(roundi(image.get_width() * sprite_scale), roundi(image.get_height() * sprite_scale))
	image.resize(size.x, size.y, Image.INTERPOLATE_BILINEAR)
	var top_left: Vector2 = (offset - Vector2(frame.get_size()) / 2.0) * sprite_scale
	out.blend_rect(image, Rect2i(Vector2i.ZERO, size), tile_center + Vector2i(top_left.round()))


func _draw_tile(out: Image, center: Vector2i):
	var half: Vector2 = TILE_SIZE / 2
	for i in range(int(TILE_SIZE.x)):
		var dx: float = i - half.x
		var dy: float = half.y * (1.0 - absf(dx) / half.x)
		for y in [-dy, dy]:
			var p: Vector2i = center + Vector2i(roundi(dx), roundi(y))
			if p.x >= 0 && p.y >= 0 && p.x < out.get_width() && p.y < out.get_height():
				out.set_pixelv(p, TILE_COLOR)


# Reads the number after "prefix" in a scene file, or the
# n-th number of a Vector2
func _read_number(text: String, prefix: String, index: int = 0) -> float:
	var start: int = text.find(prefix)
	if start == -1:
		return 0.0 if prefix.begins_with("offset") else 1.0

	var values: String = text.substr(start + prefix.length()).get_slice(")", 0)

	return float(values.get_slice(",", index).strip_edges())
