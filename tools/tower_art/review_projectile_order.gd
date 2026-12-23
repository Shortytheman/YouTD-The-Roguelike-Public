extends SceneTree


# Draws art/projectiles/review/order_<sheet>.png for every still
# attack object sheet: the sheet on top, and below it the cut
# out objects in the order of their towers in the manifest. If
# an object below doesn't match its place on the sheet, the
# importer cut that sheet wrong (objects merged or split), see
# "grid" in projectile_fixes.json.
#
# Run with the project:
#   godot --headless --path <project> --script res://tools/tower_art/review_projectile_order.gd

const CELL: int = 120
const PER_ROW: int = 10
const SHEET_WIDTH: int = CELL * PER_ROW


func _initialize():
	var out_dir: String = ProjectSettings.globalize_path("res://art/projectiles/review")
	DirAccess.make_dir_recursive_absolute(out_dir)
	var count: int = 0
	for manifest_path in ["res://tools/tower_art/projectile_sheets.json", "res://tools/tower_art/ability_projectile_sheets.json"]:
		var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(manifest_path))
		for sheet in manifest["still"]:
			_draw_sheet_review(sheet, out_dir)
			count += 1
	print("REVIEWED %d SHEETS" % count)
	quit()


func _draw_sheet_review(sheet: Dictionary, out_dir: String):
	var sheet_image: Image = null
	for extension in ["jpg", "png", "jpeg", "webp"]:
		var path: String = ProjectSettings.globalize_path("res://art/projectiles/sheets/%s.%s" % [sheet["file"].get_basename(), extension])
		if FileAccess.file_exists(path):
			sheet_image = Image.load_from_file(path)
			break
	if sheet_image == null:
		print("MISSING %s" % sheet["file"])
		return
	sheet_image.convert(Image.FORMAT_RGBA8)
	var sheet_height: int = int(sheet_image.get_height() * SHEET_WIDTH / float(sheet_image.get_width()))
	sheet_image.resize(SHEET_WIDTH, sheet_height, Image.INTERPOLATE_LANCZOS)

	var towers: Array = sheet["towers"]
	var object_rows: int = ceili(towers.size() / float(PER_ROW))
	var review: Image = Image.create_empty(SHEET_WIDTH, sheet_height + 10 + object_rows * CELL, false, Image.FORMAT_RGBA8)
	review.fill(Color(0.22, 0.26, 0.22))
	review.blit_rect(sheet_image, Rect2i(Vector2i.ZERO, sheet_image.get_size()), Vector2i.ZERO)
	for i in range(towers.size()):
		var path: String = ProjectSettings.globalize_path("res://art/projectiles/%s.png" % towers[i])
		if !FileAccess.file_exists(path):
			path = ProjectSettings.globalize_path("res://art/projectiles/%s_frame1.png" % towers[i])
		if !FileAccess.file_exists(path):
			continue
		var object: Image = Image.load_from_file(path)
		object.convert(Image.FORMAT_RGBA8)
		var s: float = minf(1.0, (CELL - 8) / float(maxi(object.get_width(), object.get_height())))
		object.resize(maxi(1, int(object.get_width() * s)), maxi(1, int(object.get_height() * s)), Image.INTERPOLATE_LANCZOS)
		var cell_position: Vector2i = Vector2i((i % PER_ROW) * CELL, sheet_height + 10 + (i / PER_ROW) * CELL)
		review.blend_rect(object, Rect2i(Vector2i.ZERO, object.get_size()), cell_position + (Vector2i(CELL, CELL) - object.get_size()) / 2)
	review.save_png(out_dir.path_join("order_%s.png" % sheet["file"].get_basename()))
