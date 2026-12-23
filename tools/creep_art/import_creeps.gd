extends SceneTree


# Imports the creep sheets from art/creeps/sheets/ and puts them
# into the creep scenes. The sheets are our own Blender models,
# made by tools/creep_art/own_creeps/build.py.
#
# Every sheet is 3 rows of 4 frames: walking toward the viewer
# facing down-right, walking away facing up-left, dying. The
# game's 4 creep directions on screen are:
#   E = down-right: row 1
#   S = down-left:  row 1 mirrored
#   W = up-left:    row 2
#   N = up-right:   row 2 mirrored
# Air creeps have 8 directions, each uses the closest of these.
#
# For every creep this:
# - removes the magenta background and grid lines
# - cuts the 12 frames, lines them up by their feet, scales
#   them to the creep's size and saves
#   art/creeps/<creep>/frames.png (6 rows: the 3 rows and their
#   mirrored copies)
# - rewrites the creep's scenes with the new frames
# - draws art/creeps/review/creeps.png to check the cut-outs
#
# Run with the project, then import, then run again (the
# scenes need the imported frames):
#   godot --headless --path <project> --script res://tools/creep_art/import_creeps.gd
# (add "-- --only=boss,mass" to import only some creeps)
#   godot --headless --path <project> --import

const CREEPS: Dictionary = {
	"normal": {"height": 130, "scenes": ["orc/orc_normal_creep"]},
	"mass": {"height": 95, "scenes": ["orc/orc_mass_creep"]},
	"challenge_mass": {"height": 120, "scenes": ["challenge/challenge_mass_creep"]},
	"champion": {"height": 170, "scenes": ["orc/orc_champion_creep"]},
	"boss": {"height": 250, "scenes": ["orc/orc_boss_creep"]},
	"challenge_boss": {"height": 270, "scenes": ["challenge/challenge_boss_creep"]},
	"air": {"height": 185, "scenes": ["orc/orc_air_creep"]},
}
const ROWS: int = 3
const DEFAULT_COLUMNS: int = 4
# Frames are stored this much bigger than shown at zoom 1, so
# they stay sharp when zoomed in
const STORE_SCALE: float = 1.5
const PADDING: int = 6
const WALK_FPS: float = 7.0
const DEATH_FPS: float = 6.0
# How far from an even grid line (part of a cell) cells can end
const EDGE_SEARCH: float = 0.2
# Grid lines are dark along this much of their length
const GRID_LINE_DARK_FRACTION: float = 0.85
# Pixels cleared on each side of a grid line
const GRID_LINE_EDGE: int = 3
# Rows of frames.png
const ROW_WALK: int = 0
const ROW_WALK_MIRRORED: int = 1
const ROW_BACK: int = 2
const ROW_BACK_MIRRORED: int = 3
const ROW_DEATH: int = 4
const ROW_DEATH_MIRRORED: int = 5

const WALK_ROWS: Dictionary = {"E": ROW_WALK, "S": ROW_WALK_MIRRORED, "W": ROW_BACK, "N": ROW_BACK_MIRRORED}
const FLY_ROWS: Dictionary = {"E": ROW_WALK, "SE": ROW_WALK, "S": ROW_WALK_MIRRORED, "SW": ROW_WALK_MIRRORED, "W": ROW_BACK, "NW": ROW_BACK, "N": ROW_BACK_MIRRORED, "NE": ROW_WALK}
const DEATH_ROWS: Dictionary = {"E": ROW_DEATH, "S": ROW_DEATH_MIRRORED, "W": ROW_DEATH_MIRRORED, "N": ROW_DEATH}

var _project_dir: String
# Frames per row and speeds of the creep being imported. Sheets
# rendered in Blender (own_creeps/stage.py) have more frames and the
# speeds of their animations, in <sheet>.json next to them.
var _columns: int = DEFAULT_COLUMNS
var _walk_fps: float = WALK_FPS
var _death_fps: float = DEATH_FPS
# Rendered sheets: where the ground under the creep is in each
# row's frames, in pixels from a frame's top left (from the
# .json). _cut_rows() turns them into _row_grounds, the same in
# the cropped frames. _make_frames() sets _ground_y_in_frame: how
# far down frames.png's frames the creep's position is, or -1
# (at their bottom).
var _ground_points: Array = []
var _row_grounds: Array[Vector2] = []
var _ground_y_in_frame: float = -1.0
# Creep -> its frames per row, for the review picture
var _review_columns: Dictionary = {}
# Packed frames.png: frames are cut to what's drawn in them and
# packed tightly, saving most of the empty space around them.
# [row][column] -> [region in frames.png, margin], the margin
# puts the cut frame back where it was in its full-size cell
var _layout: Array = []
# Creep -> the frames before packing (cells of frame_size), for
# the review picture
var _grid_sheets: Dictionary = {}
const PACK_WIDTH: int = 2048
# Space between packed frames, so they don't bleed into each other
const PACK_GAP: int = 2


func _initialize():
	_project_dir = ProjectSettings.globalize_path("res://")
	var review_list: Array = []
	var only_list: PackedStringArray = []
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only_list = arg.trim_prefix("--only=").split(",")

	for creep_name in CREEPS:
		if !only_list.is_empty() && !only_list.has(creep_name):
			continue

		var path: String = _find_sheet(creep_name)
		if path.is_empty():
			print("MISSING sheet for %s" % creep_name)
			continue

		_load_sheet_info(path)
		_review_columns[creep_name] = _columns
		var frame_size: Vector2i = _make_frames(creep_name, path)
		review_list.append(creep_name)
		print("%s: frames %s" % [creep_name, frame_size])

		var frames_path: String = "res://art/creeps/%s/frames.png" % creep_name
		if !ResourceLoader.exists(frames_path):
			print("  import the project, then run again to update the scenes")
			continue
		for scene in CREEPS[creep_name]["scenes"]:
			_rewrite_scene(scene, creep_name, frame_size)

	_draw_review(review_list)
	quit()


func _load_sheet_info(sheet_path: String):
	_columns = DEFAULT_COLUMNS
	_walk_fps = WALK_FPS
	_death_fps = DEATH_FPS
	_ground_points = []
	var info_path: String = sheet_path.get_basename() + ".json"
	if !FileAccess.file_exists(info_path):
		return

	var info: Variant = JSON.parse_string(FileAccess.get_file_as_string(info_path))
	if info is Dictionary:
		_columns = int(info.get("columns", DEFAULT_COLUMNS))
		_walk_fps = float(info.get("walk_fps", WALK_FPS))
		_death_fps = float(info.get("death_fps", DEATH_FPS))
		_ground_points = info.get("ground", [])
		print("  %d frames per row, walk %.1f fps, death %.1f fps" % [_columns, _walk_fps, _death_fps])


func _find_sheet(creep_name: String) -> String:
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = _project_dir.path_join("art/creeps/sheets/%s.%s" % [creep_name, extension])
		if FileAccess.file_exists(path):
			return path

	return ""


# Cuts the sheet into frames.png and returns the size of one
# frame. A walk sheet <creep>_walk.png (2 rows of 4 frames:
# walking toward the viewer facing down-right, and away facing
# up-left, each a full step cycle) replaces the walk
# rows of the sheet, which then only gives the death row.
func _make_frames(creep_name: String, path: String) -> Vector2i:
	var frames: Array = _cut_rows(path, ROWS)
#	Where in each row's frames the ground under the creep is (see
#	_cut_rows()), for rendered sheets
	var grounds: Array[Vector2] = _row_grounds.duplicate()
	var row_scales: Array[float] = [1.0, 1.0, 1.0]
	var back_faces_right: bool = CREEPS[creep_name].get("back_faces_right", false)
	var walk_path: String = _find_sheet(creep_name + "_walk")
	if !walk_path.is_empty():
		var walk_frames: Array = _cut_rows(walk_path, 2)
		var walk_drawn_height: int = 0
		for frame in walk_frames[0]:
			walk_drawn_height = maxi(walk_drawn_height, _get_drawn_rect(frame).size.y)
#		The two walk rows can come from different pictures: the
#		walking-away row is scaled to the same height
		var back_drawn_height: int = 0
		for frame in walk_frames[1]:
			back_drawn_height = maxi(back_drawn_height, _get_drawn_rect(frame).size.y)
		row_scales[1] = walk_drawn_height / float(maxi(1, back_drawn_height))
#		The death row is drawn at another size: scaled so its
#		first frame (still standing) is as tall as the walk
		var standing_height: int = _get_drawn_rect(frames[2][0]).size.y
		row_scales[2] = walk_drawn_height / float(maxi(1, standing_height))
#		Walking-away frames drawn turned the other way (up-right):
#		flipped, or the creep turns back and forth as it walks
		for column in CREEPS[creep_name].get("back_flip_frames", []):
			walk_frames[1][column].flip_x()
		frames = [walk_frames[0], walk_frames[1], frames[2]]
		grounds.clear()
		back_faces_right = false
		print("  walk rows from %s" % walk_path.get_file())

	var walk_height: int = 0
	var max_size: Vector2 = Vector2.ZERO
	for row in range(ROWS):
		for frame in frames[row]:
			max_size = max_size.max(Vector2(frame.get_size()) * row_scales[row])
			if row < 2:
				walk_height = maxi(walk_height, roundi(frame.get_height() * row_scales[row]))

#	Scale so the walking creep is as tall as set in CREEPS
	var scale: float = CREEPS[creep_name]["height"] * STORE_SCALE / float(walk_height)
	var frame_size: Vector2i = Vector2i(roundi(max_size.x * scale), roundi(max_size.y * scale)) + Vector2i(PADDING, PADDING) * 2

#	Rendered creeps: the ground under the creep goes to the same
#	point in every frame, the creep's position, where its shadow
#	is. The frame reaches as far as the creep does from it in each
#	direction (left and right the same, rows are mirrored).
	var use_ground: bool = grounds.size() == ROWS
	var ground_in_cell: Vector2 = Vector2.ZERO
	if use_ground:
		var side: float = 0.0
		var up: float = 0.0
		var down: float = 0.0
		for row in range(ROWS):
			for frame in frames[row]:
				side = maxf(side, maxf(grounds[row].x, frame.get_width() - grounds[row].x) * scale)
				up = maxf(up, grounds[row].y * scale)
				down = maxf(down, (frame.get_height() - grounds[row].y) * scale)
		frame_size = Vector2i(2 * ceili(side) + 2 * PADDING, ceili(up) + ceili(down) + 2 * PADDING)
		ground_in_cell = Vector2(frame_size.x / 2.0, PADDING + ceili(up))
	_ground_y_in_frame = ground_in_cell.y if use_ground else -1.0

#	Frames lined up by their feet: centered, bottom at the
#	same height
	var sheet: Image = Image.create(frame_size.x * _columns, frame_size.y * 6, false, Image.FORMAT_RGBA8)
	var source_rows: Array[int] = [0, 0, 1, 1, 2, 2]
	for out_row in range(6):
		var mirrored: bool = out_row % 2 == 1
#		Sheets whose walking-away row faces up-right: flipped so
#		the unmirrored copy faces up-left like the others
		if source_rows[out_row] == 1 && back_faces_right:
			mirrored = !mirrored
		var frame_scale: float = scale * row_scales[source_rows[out_row]]
		for column in range(_columns):
			var frame: Image = frames[source_rows[out_row]][column].duplicate()
			frame.resize(maxi(1, roundi(frame.get_width() * frame_scale)), maxi(1, roundi(frame.get_height() * frame_scale)), Image.INTERPOLATE_LANCZOS)
			if mirrored:
				frame.flip_x()
			var pos: Vector2i = Vector2i(column * frame_size.x + (frame_size.x - frame.get_width()) / 2, out_row * frame_size.y + frame_size.y - PADDING - frame.get_height())
			if use_ground:
				var ground: Vector2 = grounds[source_rows[out_row]] * frame_scale
				if mirrored:
					ground.x = frame.get_width() - ground.x
				pos = Vector2i(column * frame_size.x, out_row * frame_size.y) + Vector2i((ground_in_cell - ground).round())
			sheet.blit_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), pos)

	var out_dir: String = _project_dir.path_join("art/creeps/%s" % creep_name)
	DirAccess.make_dir_recursive_absolute(out_dir)
	_grid_sheets[creep_name] = sheet
	_pack(sheet, frame_size, 6).save_png(out_dir.path_join("frames.png"))

	return frame_size


# Cuts every cell of the grid sheet to what's drawn in it and
# packs them in rows (tallest first), filling _layout
func _pack(sheet: Image, frame_size: Vector2i, row_count: int) -> Image:
	var pieces: Array = []
	_layout.clear()
	for row in range(row_count):
		_layout.append([])
		for column in range(_columns):
			var cell: Rect2i = Rect2i(column * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y)
			var used: Rect2i = sheet.get_region(cell).get_used_rect()
			if used.size.x == 0 || used.size.y == 0:
				used = Rect2i(0, 0, 1, 1)
			pieces.append({"row": row, "column": column, "source": Rect2i(cell.position + used.position, used.size), "used": used})
			_layout[row].append(null)

	pieces.sort_custom(func(a, b): return a["source"].size.y > b["source"].size.y)
	var x: int = 0
	var y: int = 0
	var shelf_height: int = 0
	for piece in pieces:
		var piece_size: Vector2i = piece["source"].size
		if x + piece_size.x > PACK_WIDTH:
			x = 0
			y += shelf_height + PACK_GAP
			shelf_height = 0
		piece["pos"] = Vector2i(x, y)
		x += piece_size.x + PACK_GAP
		shelf_height = maxi(shelf_height, piece_size.y)

	var packed: Image = Image.create(PACK_WIDTH, y + shelf_height, false, Image.FORMAT_RGBA8)
	for piece in pieces:
		packed.blit_rect(sheet, piece["source"], piece["pos"])
		var used: Rect2i = piece["used"]
		var margin: Rect2 = Rect2(used.position, frame_size - used.size)
		_layout[piece["row"]][piece["column"]] = [Rect2(piece["pos"], used.size), margin]

	return packed


# Cuts a sheet of row_count rows into frames: rows of _columns
# images, each cropped to what's drawn in it sideways. Up and
# down all frames of a row keep the same crop, so they stay where
# they were drawn: cropping each to its lowest pixel makes creeps
# whose legs lift (beetles, golems) bob as if flying.
func _cut_rows(path: String, row_count: int) -> Array:
	var image: Image = Image.load_from_file(path)
	image.convert(Image.FORMAT_RGBA8)
#	Sheets rendered in Blender (own_creeps/stage.py) already have a
#	transparent background and no grid
	var already_transparent: bool = image.get_pixel(0, 0).a < 0.5
	if !already_transparent:
		_remove_magenta(image)
		_remove_grid_lines(image)

#	NOTE: rendered sheets are an exact grid
	var row_edges: Array[int] = _even_edges(image.get_height(), row_count) if already_transparent else _find_edges(image, row_count, false)
	var column_edges: Array[int] = _even_edges(image.get_width(), _columns) if already_transparent else _find_edges(image, _columns, true)
	var frames: Array = []
	_row_grounds.clear()
	for row in range(row_count):
		var cells: Array[Image] = []
		var used_rects: Array[Rect2i] = []
		var row_top: int = 1 << 30
		var row_bottom: int = 0
		var row_left: int = 1 << 30
		var row_right: int = 0
		for column in range(_columns):
			var cell: Rect2i = Rect2i(column_edges[column], row_edges[row], column_edges[column + 1] - column_edges[column], row_edges[row + 1] - row_edges[row])
			var cell_image: Image = image.get_region(cell)
			var used: Rect2i = _get_drawn_rect(cell_image)
			cells.append(cell_image)
			used_rects.append(used)
			row_top = mini(row_top, used.position.y)
			row_bottom = maxi(row_bottom, used.end.y)
			row_left = mini(row_left, used.position.x)
			row_right = maxi(row_right, used.end.x)

		var row_frames: Array[Image] = []
		for column in range(_columns):
			var used: Rect2i = used_rects[column]
#			Rendered frames share the camera: one crop for the
#			whole row keeps the creep where it is in each frame,
#			so a falling body doesn't slide back and forth
			if already_transparent:
				used = Rect2i(row_left, row_top, row_right - row_left, row_bottom - row_top)
			row_frames.append(cells[column].get_region(Rect2i(used.position.x, row_top, used.size.x, row_bottom - row_top)))
#		The ground under the creep, from own_creeps/stage.py, in the
#		cropped frames
		if already_transparent && row < _ground_points.size():
			var point: Array = _ground_points[row]
			_row_grounds.append(Vector2(float(point[0]) - row_left, float(point[1]) - row_top))
		frames.append(row_frames)

	return frames


func _even_edges(length: int, count: int) -> Array[int]:
	var edges: Array[int] = []
	for k in range(count + 1):
		edges.append(length * k / count)

	return edges


# Removes the magenta background, also from the soft edges
# where the creep's colors are mixed with it
func _remove_magenta(image: Image):
	var data: PackedByteArray = image.get_data()
	for i in range(image.get_width() * image.get_height()):
		var r: float = data[i * 4] / 255.0
		var g: float = data[i * 4 + 1] / 255.0
		var b: float = data[i * 4 + 2] / 255.0
#		How much the pixel looks like magenta: red and blue
#		both well above green
		var magenta: float = minf(r, b) - g
		var a: float = clampf((0.75 - magenta) / 0.45, 0.0, 1.0)
		if a <= 0.0:
			data[i * 4 + 3] = 0
			continue
#		Take the magenta out of partly see-through edges
		if a < 1.0:
			r = clampf((r - (1.0 - a)) / a, 0.0, 1.0)
			b = clampf((b - (1.0 - a)) / a, 0.0, 1.0)
			g = clampf(g / a, 0.0, 1.0)
		data[i * 4] = int(r * 255)
		data[i * 4 + 1] = int(g * 255)
		data[i * 4 + 2] = int(b * 255)
		data[i * 4 + 3] = int(a * 255)
	image.set_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)


# Some sheets have dark grid lines between the frames: lines
# dark almost all the way across the picture (a wide dark
# creep only covers part of a line). Their soft edges go too.
func _remove_grid_lines(image: Image):
	var w: int = image.get_width()
	var h: int = image.get_height()
	var clear_rows: Array[int] = []
	for y in range(h):
		var dark: int = 0
		for x in range(0, w, 2):
			if _is_dark(image.get_pixel(x, y)):
				dark += 1
		if dark > w / 2 * GRID_LINE_DARK_FRACTION:
			clear_rows.append(y)
	var clear_columns: Array[int] = []
	for x in range(w):
		var dark: int = 0
		for y in range(0, h, 2):
			if _is_dark(image.get_pixel(x, y)):
				dark += 1
		if dark > h / 2 * GRID_LINE_DARK_FRACTION:
			clear_columns.append(x)

	for line_y in clear_rows:
		for y in range(maxi(0, line_y - GRID_LINE_EDGE), mini(h, line_y + GRID_LINE_EDGE + 1)):
			for x in range(w):
				image.set_pixel(x, y, Color(0, 0, 0, 0))
	for line_x in clear_columns:
		for x in range(maxi(0, line_x - GRID_LINE_EDGE), mini(w, line_x + GRID_LINE_EDGE + 1)):
			for y in range(h):
				image.set_pixel(x, y, Color(0, 0, 0, 0))


func _is_dark(c: Color) -> bool:
	return c.a > 0.5 && c.get_luminance() < 0.2


# Cell edges: near each even grid line, the line with the
# least drawn on it
func _find_edges(image: Image, count: int, vertical: bool) -> Array[int]:
	var length: int = image.get_width() if vertical else image.get_height()
	var across: int = image.get_height() if vertical else image.get_width()
	var step: float = length / float(count)
	var edges: Array[int] = [0]
	for k in range(1, count):
		var guess: int = int(step * k)
		var search: int = int(step * EDGE_SEARCH)
		var best: int = guess
		var best_sum: float = INF
		for i in range(guess - search, guess + search):
			var sum: float = 0.0
			for j in range(0, across, 3):
				sum += image.get_pixel(i, j).a if vertical else image.get_pixel(j, i).a
#			NOTE: ties go to the line closest to the grid line
			sum += absf(i - guess) * 0.01
			if sum < best_sum:
				best_sum = sum
				best = i
		edges.append(best)
	edges.append(length)

	return edges


# The area of a frame that's drawn on, ignoring faint specks
func _get_drawn_rect(frame: Image) -> Rect2i:
	var rect: Rect2i = Rect2i()
	var found: bool = false
	for y in range(frame.get_height()):
		for x in range(frame.get_width()):
			if frame.get_pixel(x, y).a > 0.3:
				if !found:
					rect = Rect2i(x, y, 1, 1)
					found = true
				else:
					rect = rect.expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
	if !found:
		return Rect2i(0, 0, 1, 1)

	return rect.grow(2).intersection(Rect2i(Vector2i.ZERO, frame.get_size()))


func _rewrite_scene(scene: String, creep_name: String, frame_size: Vector2i):
	var scene_path: String = "res://src/creeps/instances/%s.tscn" % scene
#	NOTE: everything set below is set fully each run, so it
#	works on the current scene
	var current: PackedScene = ResourceLoader.load(scene_path, "PackedScene", ResourceLoader.CACHE_MODE_IGNORE)
	var root: Node = current.instantiate()
	var sprite: AnimatedSprite2D = root.get_node("Visual/SpriteParent/Sprite")
	var health_bar: Control = root.get_node("Visual/HealthBar")

	var texture: Texture2D = load("res://art/creeps/%s/frames.png" % creep_name)
	var is_air: bool = creep_name == "air"
	var sprite_frames: SpriteFrames = SpriteFrames.new()
	sprite_frames.remove_animation(&"default")
	var move_rows: Dictionary = FLY_ROWS if is_air else WALK_ROWS
	var move_action: String = "fly" if is_air else "slow_run"
	for direction in move_rows:
		_add_animation(sprite_frames, "%s_%s" % [move_action, direction], texture, move_rows[direction], frame_size, _walk_fps, true)
	for direction in DEATH_ROWS:
		_add_animation(sprite_frames, "death_%s" % direction, texture, DEATH_ROWS[direction], frame_size, _death_fps, false)

	var scale: float = 1.0 / STORE_SCALE
#	Feet at the creep position. "sink" lowers creeps seen from
#	above whose lowest pixel (a leg tip) is far in front of the
#	body, so the shadow is under the body: part of the height
	var sink: float = CREEPS[creep_name].get("sink", 0.0) * CREEPS[creep_name]["height"] * STORE_SCALE
	var offset: Vector2 = Vector2(0, -(frame_size.y / 2.0 - PADDING) + sink)
#	Rendered creeps: the ground under the creep, which Blender
#	knows, is the creep position
	if _ground_y_in_frame >= 0:
		offset = Vector2(0, frame_size.y / 2.0 - _ground_y_in_frame)
	sprite.sprite_frames = sprite_frames
	sprite.animation = "%s_E" % move_action
	sprite.position = Vector2.ZERO
	sprite.scale = Vector2(scale, scale)
	sprite.offset = offset
#	NOTE: no sheets dir, so the sprite doesn't rebuild its
#	frames in the editor or change its offset. The offset map
#	is still used for corpses.
	sprite.set("sprite_sheets_dir", "")
	var offset_map: Dictionary = {}
	for animation in sprite_frames.get_animation_names():
		offset_map[animation] = offset * scale
	sprite.set("_animation_offset_map", offset_map)

	var shown_height: float = CREEPS[creep_name]["height"]
	health_bar.offset_top = -shown_height - 22
	health_bar.offset_bottom = health_bar.offset_top + 9

	var packed: PackedScene = PackedScene.new()
	packed.pack(root)
	var uid: int = ResourceLoader.get_resource_uid(scene_path)
	ResourceSaver.save(packed, scene_path)
	if uid != ResourceUID.INVALID_ID:
		ResourceSaver.set_uid(scene_path, uid)
	root.free()
	print("  rewrote %s" % scene_path)


func _add_animation(sprite_frames: SpriteFrames, animation: String, texture: Texture2D, row: int, frame_size: Vector2i, fps: float, loop: bool):
	sprite_frames.add_animation(animation)
	sprite_frames.set_animation_speed(animation, fps)
	sprite_frames.set_animation_loop(animation, loop)
	for column in range(_columns):
		var atlas: AtlasTexture = AtlasTexture.new()
		atlas.atlas = texture
		atlas.region = _layout[row][column][0]
		atlas.margin = _layout[row][column][1]
		sprite_frames.add_frame(animation, atlas)


func _draw_review(creep_list: Array):
	var review_dir: String = _project_dir.path_join("art/creeps/review")
	DirAccess.make_dir_recursive_absolute(review_dir)
	if !FileAccess.file_exists(review_dir.path_join(".gdignore")):
		FileAccess.open(review_dir.path_join(".gdignore"), FileAccess.WRITE).store_string("")
	var cell: int = 130
	var max_columns: int = DEFAULT_COLUMNS
	for creep_name in creep_list:
		max_columns = maxi(max_columns, _review_columns[creep_name])
	var out: Image = Image.create(cell * max_columns * 2, cell * 3 * creep_list.size(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0.3, 0.27, 0.22))
	for i in range(creep_list.size()):
		_columns = _review_columns[creep_list[i]]
		var sheet: Image = _grid_sheets[creep_list[i]]
		var frame_size: Vector2i = Vector2i(sheet.get_width() / _columns, sheet.get_height() / 6)
		for row in range(6):
			for column in range(_columns):
				var frame: Image = sheet.get_region(Rect2i(column * frame_size.x, row * frame_size.y, frame_size.x, frame_size.y))
				var s: float = (cell - 4) / float(maxi(frame_size.x, frame_size.y))
				frame.resize(maxi(1, int(frame_size.x * s)), maxi(1, int(frame_size.y * s)))
#				Mirrored rows next to the drawn ones
				var pos: Vector2i = Vector2i(((row % 2) * _columns + column) * cell, (i * 3 + row / 2) * cell)
				out.blend_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), pos + (Vector2i(cell, cell) - frame.get_size()) / 2)
	out.save_png(review_dir.path_join("creeps.png"))
