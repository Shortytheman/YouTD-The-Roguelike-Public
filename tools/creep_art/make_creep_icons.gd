extends SceneTree


# Redraws the creep icons from the Blender-rendered creep sheets
# (art/creeps/sheets/<creep>.png, see own_creeps/stage.py): the first
# walking frame, facing the viewer, fitted into the icon over a
# dark background with the old icon's tone, which differs per
# race (one atlas row per race).
#
# <creep>_icon.png next to the sheet is used instead of the
# walking frame, for creeps that don't read well from it (the
# air creep). Icons whose creep has no rendered sheet are left as
# they are.
#
# Run, then import:
#   godot --headless --path <project> --script res://tools/creep_art/make_creep_icons.gd

const ICON_SIZE: int = 128
# The creep fills this much of the icon
const FILL: float = 0.94
const BOTTOM_MARGIN: int = 2
# Tall creeps are cut off at the knees so the upper body, which
# tells them apart, is big enough to see
const MAX_HEIGHT_RATIO: float = 1.3
# The renders are dark for the map, icons are small
const BRIGHTEN: float = 1.15

# Atlas file -> {column: creep sheet}
const ATLASES: Dictionary = {
	"art/icons/creep_icons_atlas.png": {0: "boss", 1: "normal", 2: "mass", 3: "air", 4: "champion"},
	"art/icons/creep_icons_challenge.png": {0: "challenge_boss", 1: "challenge_mass"},
}

var _project_dir: String


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	for atlas_path in ATLASES:
		var atlas: Image = Image.load_from_file(_project_dir.path_join(atlas_path))
		atlas.convert(Image.FORMAT_RGBA8)
		var rows: int = atlas.get_height() / ICON_SIZE
		var columns: Dictionary = ATLASES[atlas_path]
		for column in columns:
			var creep: Image = _get_creep_picture(columns[column])
			if creep == null:
				print("no sheet for %s, icon kept" % columns[column])
				continue
			for row in range(rows):
				var cell: Rect2i = Rect2i(column * ICON_SIZE, row * ICON_SIZE, ICON_SIZE, ICON_SIZE)
				var icon: Image = _make_background(atlas, cell)
				var pos: Vector2i = Vector2i((ICON_SIZE - creep.get_width()) / 2, ICON_SIZE - BOTTOM_MARGIN - creep.get_height())
				icon.blend_rect(creep, Rect2i(Vector2i.ZERO, creep.get_size()), pos)
				atlas.blit_rect(icon, Rect2i(Vector2i.ZERO, icon.get_size()), cell.position)
			print("%s: %s" % [atlas_path.get_file(), columns[column]])
		atlas.save_png(_project_dir.path_join(atlas_path))

	quit()


# The first walking frame, cropped to the creep and scaled to fit
func _get_creep_picture(creep_name: String) -> Image:
	var sheet_path: String = _project_dir.path_join("art/creeps/sheets/%s.png" % creep_name)
	var info_path: String = _project_dir.path_join("art/creeps/sheets/%s.json" % creep_name)
	if !FileAccess.file_exists(sheet_path) || !FileAccess.file_exists(info_path):
		return null

	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(info_path))
	var frame_size: int = int(info.get("frame_size", 512))
	var sheet: Image = Image.load_from_file(sheet_path)
	sheet.convert(Image.FORMAT_RGBA8)
	var frame: Image = sheet.get_region(Rect2i(0, 0, frame_size, frame_size))
	var icon_path: String = _project_dir.path_join("art/creeps/sheets/%s_icon.png" % creep_name)
	if FileAccess.file_exists(icon_path):
		frame = Image.load_from_file(icon_path)
		frame.convert(Image.FORMAT_RGBA8)
	var used: Rect2i = frame.get_used_rect()
	used.size.y = mini(used.size.y, roundi(used.size.x * MAX_HEIGHT_RATIO))
	var creep: Image = frame.get_region(used)
	for y in range(creep.get_height()):
		for x in range(creep.get_width()):
			var color: Color = creep.get_pixel(x, y)
			creep.set_pixel(x, y, Color(minf(color.r * BRIGHTEN, 1.0), minf(color.g * BRIGHTEN, 1.0), minf(color.b * BRIGHTEN, 1.0), color.a))
	var limit: float = ICON_SIZE * FILL
	var scale: float = minf(limit / creep.get_width(), limit / creep.get_height())
	creep.resize(maxi(1, roundi(creep.get_width() * scale)), maxi(1, roundi(creep.get_height() * scale)), Image.INTERPOLATE_LANCZOS)

	return creep


# Dark, lighter in the middle like the old icons: the tone of
# the old icon's corners in the middle, brightened, and its
# corners at the edge
func _make_background(atlas: Image, cell: Rect2i) -> Image:
	var edge: Color = Color(0, 0, 0)
	var corners: Array[Vector2i] = [Vector2i(3, 3), Vector2i(ICON_SIZE - 4, 3), Vector2i(3, ICON_SIZE - 4), Vector2i(ICON_SIZE - 4, ICON_SIZE - 4)]
	for corner in corners:
		edge += atlas.get_pixelv(cell.position + corner) / corners.size()
	edge.a = 1.0
	var middle: Color = edge.lightened(0.12)
	middle.a = 1.0

	var icon: Image = Image.create(ICON_SIZE, ICON_SIZE, false, Image.FORMAT_RGBA8)
	var center: Vector2 = Vector2(ICON_SIZE, ICON_SIZE) / 2.0
	for y in range(ICON_SIZE):
		for x in range(ICON_SIZE):
			var t: float = clampf(Vector2(x, y).distance_to(center) / (ICON_SIZE * 0.7), 0.0, 1.0)
			icon.set_pixel(x, y, middle.lerp(edge, t))

	return icon
