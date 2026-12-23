extends SceneTree


# Imports tower images from art/towers/source/<family>.png
# (or .jpg), generated on a solid magenta background:
# - removes the magenta background and trims the image
# - saves it to art/towers/<family>.png
# - points the sprite scenes of every tier of that tower
#   family (src/towers/tower_sprites/<family>_<tier>.tscn) to
#   the new image, scaled so its stone platform fills the
#   build tile
#
# Run from outside the project, so that the game's
# singletons (and save files) are not loaded:
#   godot --headless --script <project>/tools/tower_art/import_tower_sprites.gd -- <project folder>
# Then let Godot import the new images by opening the project
# in the editor, or with: godot --headless --path <project> --import

const TowerArt = preload("tower_art.gd")

# Height of the saved images, in pixels
const IMAGE_HEIGHT: int = 384
# Towers are scaled so their stone platform fills the build
# tile (256x128, centered on the tower's position), with the
# platform's lowest corner on the tile's lowest corner.
const TILE_SIZE: Vector2 = Vector2(256, 128)
# How much of the tile the platform fills
const PLATFORM_FILL: float = 0.95
# A platform narrower than this part of the whole subject is
# a mistake (a single stone found as the platform)
const MIN_PLATFORM_PART: float = 0.5
# A tower faces the side where its strike frame adds the most
# (see _get_facing): at least this part of the image must
# change, at least this far (part of the platform width) from
# the middle. Otherwise the tower faces DEFAULT_FACING.
const FACING_MIN_CHANGE: float = 0.01
const FACING_MIN_OFFSET: float = 0.12
# Image generators draw nearly every attack to the right. Towers
# with no clear direction (a fire pit, a front-facing yeti)
# face right too, so every tower turns towards its target.
const DEFAULT_FACING: int = 1
# Still images (no attack animation) are drawn from the
# front-left, so the subject looks to the left
const STILL_FACING: int = -1

# Family slug -> element, from data/tower_properties.csv
var _element_map: Dictionary = {}
# Family slug -> frame numbers to use, from frame_overrides.json
var _frame_overrides: Dictionary = {}
# Family slug -> facing (1 right, -1 left, 0 symmetric), from
# facing_overrides.json, for towers where _get_facing() guesses
# wrong
var _facing_overrides: Dictionary = {}
# Towers to import, from sheet or tower names given on the
# command line. Empty: all towers.
var _only_slugs: Dictionary = {}


func _initialize():
	var project_dir: String = OS.get_cmdline_user_args()[0]
	_load_only_slugs(project_dir, OS.get_cmdline_user_args().slice(1))
	_load_elements(project_dir)
	var overrides_path: String = project_dir.path_join("tools/tower_art/frame_overrides.json")
	if FileAccess.file_exists(overrides_path):
		_frame_overrides = JSON.parse_string(FileAccess.get_file_as_string(overrides_path))
	var facing_path: String = project_dir.path_join("tools/tower_art/facing_overrides.json")
	if FileAccess.file_exists(facing_path):
		_facing_overrides = JSON.parse_string(FileAccess.get_file_as_string(facing_path))
	var source_dir: String = project_dir.path_join("art/towers/source")
	var output_dir: String = project_dir.path_join("art/towers")
	var scene_dir: String = project_dir.path_join("src/towers/tower_sprites")

	DirAccess.make_dir_recursive_absolute(source_dir)

	DirAccess.make_dir_recursive_absolute(output_dir)
	var scene_list: PackedStringArray = DirAccess.get_files_at(scene_dir)
	var imported_count: int = 0

	for file_name in DirAccess.get_files_at(source_dir):
		var extension: String = file_name.get_extension().to_lower()
		if !(extension in ["png", "jpg", "jpeg", "webp"]):
			continue

		var slug: String = file_name.get_basename()
		if !_only_slugs.is_empty() && !_only_slugs.has(slug):
			continue
		var tier_scenes: Array = []
		for scene_name in scene_list:
			if scene_name.ends_with(".tscn") && TowerArt.get_family_slug(scene_name) == slug:
				tier_scenes.append(scene_name)

		if tier_scenes.is_empty():
			print("SKIPPED %s: no tower called \"%s\". Check the file name in docs/tower_sprite_prompts.md" % [file_name, slug])
			continue

		var image: Image = Image.load_from_file(source_dir.path_join(file_name))
		if image == null:
			print("SKIPPED %s: couldn't load image" % file_name)
			continue

		if TowerArt.is_keyed(image):
			image.convert(Image.FORMAT_RGBA8)
			image = image.get_region(image.get_used_rect())
		else:
			image = TowerArt.remove_magenta(image, true, _element_map.get(slug, ""))
		var width: int = roundi(image.get_width() * float(IMAGE_HEIGHT) / image.get_height())
		image.resize(width, IMAGE_HEIGHT, Image.INTERPOLATE_LANCZOS)
		image.save_png(output_dir.path_join(slug + ".png"))

#		NOTE: a still image is a one frame animation, so the
#		tower still turns towards its target like animated ones
		var placement: Dictionary = _get_placement(image, slug)
		placement["facing"] = int(_facing_overrides.get(slug, STILL_FACING))
		for scene_name in tier_scenes:
			_write_animated_sprite_scene(scene_dir.path_join(scene_name), ["res://art/towers/%s.png" % slug], placement)

		print("Imported %s (%d tiers)" % [slug, tier_scenes.size()])
		imported_count += 1

	imported_count += _import_animated(project_dir, scene_list)

	print("Done: %d towers imported." % imported_count)
	quit()


# Imports 2x2 animation sheets from art/towers/animated/:
# frame 1 (top-left) is idle, frames 2-4 are the attack
func _import_animated(project_dir: String, scene_list: PackedStringArray) -> int:
	var animated_dir: String = project_dir.path_join("art/towers/animated")
	var output_dir: String = project_dir.path_join("art/towers")
	var scene_dir: String = project_dir.path_join("src/towers/tower_sprites")
	if !DirAccess.dir_exists_absolute(animated_dir):
		return 0

	var imported_count: int = 0

	for file_name in DirAccess.get_files_at(animated_dir):
		var extension: String = file_name.get_extension().to_lower()
		if !(extension in ["png", "jpg", "jpeg", "webp"]):
			continue

		var slug: String = file_name.get_basename()
		if !_only_slugs.is_empty() && !_only_slugs.has(slug):
			continue
		var tier_scenes: Array = []
		for scene_name in scene_list:
			if scene_name.ends_with(".tscn") && TowerArt.get_family_slug(scene_name) == slug:
				tier_scenes.append(scene_name)

		if tier_scenes.is_empty():
			print("SKIPPED animated %s: no tower called \"%s\"" % [file_name, slug])
			continue

		var sheet: Image = Image.load_from_file(animated_dir.path_join(file_name))
		if sheet == null:
			print("SKIPPED animated %s: couldn't load image" % file_name)
			continue

		var frames: Array = TowerArt.split_animation_frames(sheet, _element_map.get(slug, ""))
		frames = TowerArt.fix_mirrored_frames(frames, slug)
		frames = _apply_frame_override(slug, frames)
		var frame_paths: Array = []
		for i in range(frames.size()):
			var frame: Image = frames[i]
			var width: int = roundi(frame.get_width() * float(IMAGE_HEIGHT) / frame.get_height())
			frame.resize(width, IMAGE_HEIGHT, Image.INTERPOLATE_LANCZOS)
			var frame_file: String = "%s_frame%d.png" % [slug, i + 1]
			frame.save_png(output_dir.path_join(frame_file))
			frame_paths.append("res://art/towers/" + frame_file)

#		NOTE: the idle frame is measured, attack effects in the
#		other frames don't change the size
		var placement: Dictionary = _get_placement(frames[0], slug)
		placement["facing"] = int(_facing_overrides.get(slug, _get_facing(frames)))
		for scene_name in tier_scenes:
			_write_animated_sprite_scene(scene_dir.path_join(scene_name), frame_paths, placement)

		print("Imported animated %s (%d frames, %d tiers)" % [slug, frames.size(), tier_scenes.size()])
		imported_count += 1

	return imported_count


# Scale and offset that make the platform in "image" fill the
# build tile, see PLATFORM_FILL. The offset is in unscaled
# image pixels, relative to the image center.
func _get_placement(image: Image, slug: String = "") -> Dictionary:
	var platform: Vector3i = TowerArt.get_platform(image)

#	No platform found (the image generator left it out, or the
#	subject stands on something else): fit the whole subject
#	to the tile instead
	var used: Rect2i = image.get_used_rect()
	if platform.y - platform.x + 1 < used.size.x * MIN_PLATFORM_PART:
		print("  %s: no platform found, fitting the whole tower to the tile" % slug)
		platform = Vector3i(used.position.x, used.end.x - 1, used.end.y - 1)
	var platform_width: float = maxf(1.0, platform.y - platform.x + 1)
	var sprite_scale: float = TILE_SIZE.x * PLATFORM_FILL / platform_width
	var platform_center_x: float = (platform.x + platform.y + 1) / 2.0
	var tile_bottom: float = TILE_SIZE.y / 2.0 * PLATFORM_FILL
	var offset: Vector2 = Vector2(
		image.get_width() / 2.0 - platform_center_x,
		image.get_height() / 2.0 - (platform.z + 1) + tile_bottom / sprite_scale)

	return {"scale": sprite_scale, "offset": offset}


func _write_animated_sprite_scene(scene_path: String, frame_paths: Array, placement: Dictionary):
	var sprite_scale: float = placement["scale"]
	var offset: Vector2 = placement["offset"]

	var text: String = ""
	text += "[gd_scene load_steps=%d format=3]\n\n" % (frame_paths.size() + 2)
	text += "[ext_resource type=\"Script\" path=\"res://src/towers/animated_tower_sprite.gd\" id=\"1_script\"]\n"
	for i in range(frame_paths.size()):
		text += "[ext_resource type=\"Texture2D\" path=\"%s\" id=\"frame_%d\"]\n" % [frame_paths[i], i]
	text += "\n[node name=\"Sprite2D\" type=\"Sprite2D\"]\n"
	text += "scale = Vector2(%.4f, %.4f)\n" % [sprite_scale, sprite_scale]
	text += "texture = ExtResource(\"frame_0\")\n"
	text += "offset = Vector2(%.1f, %.1f)\n" % [offset.x, offset.y]
	text += "script = ExtResource(\"1_script\")\n"
	if placement.get("facing", 0) != 0:
		text += "facing = %d\n" % placement["facing"]

	var frame_refs: Array = []
	for i in range(frame_paths.size()):
		frame_refs.append("ExtResource(\"frame_%d\")" % i)
	text += "frames = Array[Texture2D]([%s])\n" % ", ".join(frame_refs)

	var file: FileAccess = FileAccess.open(scene_path, FileAccess.WRITE)
	file.store_string(text)


func _load_elements(project_dir: String):
	var file: FileAccess = FileAccess.open(project_dir.path_join("data/tower_properties.csv"), FileAccess.READ)
	if file == null:
		return

	var header: PackedStringArray = file.get_csv_line()
	var sprite_column: int = header.find("sprite path")
	var element_column: int = header.find("element")
	var family_column: int = header.find("family id")
#	Hybrid towers get both elements, "fire+ice", see
#	TowerArt.remove_magenta()
	var second_elements: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(project_dir.path_join("data/hybrid_towers.json")))
	while !file.eof_reached():
		var line: PackedStringArray = file.get_csv_line()
		if line.size() <= maxi(sprite_column, element_column):
			continue
		var element: String = line[element_column]
		if second_elements.has(line[family_column]):
			element += "+" + second_elements[line[family_column]]
		_element_map[TowerArt.get_family_slug(line[sprite_column])] = element


# Reuses or reorders frames of a tower when one of the
# generated frames is unusable, for example [1, 2, 3, 1] to
# use the idle frame as follow-through
func _apply_frame_override(slug: String, frames: Array) -> Array:
	if !_frame_overrides.has(slug):
		return frames

	var result: Array = []
	for number in _frame_overrides[slug]:
		result.append(frames[int(number) - 1].duplicate())

	return result


# Which way the tower attacks in its art: 1 for right, -1 for
# left, DEFAULT_FACING when it's unclear. Found from
# what the strike frame adds to the idle frame (the breath,
# the arrow, the swung sword), compared to the platform's
# center.
func _get_facing(frames: Array) -> int:
	if frames.size() < 3:
		return DEFAULT_FACING

	var idle: Image = frames[0]
	var strike: Image = frames[2]
	var platform: Vector3i = TowerArt.get_platform(idle)
	var platform_center: float = (platform.x + platform.y) / 2.0
	var platform_width: float = maxf(1.0, platform.y - platform.x)

	var added_count: int = 0
	var offset_sum: float = 0.0
	for y in range(0, idle.get_height(), 2):
		for x in range(0, idle.get_width(), 2):
			if strike.get_pixel(x, y).a > 0.5 && idle.get_pixel(x, y).a < 0.2:
				added_count += 1
				offset_sum += x - platform_center

	var sample_count: int = (idle.get_width() / 2) * (idle.get_height() / 2)
	if added_count < sample_count * FACING_MIN_CHANGE:
		return DEFAULT_FACING

	var mean_offset: float = offset_sum / added_count
	if absf(mean_offset) < platform_width * FACING_MIN_OFFSET:
		return DEFAULT_FACING

	return 1 if mean_offset > 0 else -1


# Names can be animation sheets ("iron_animated_3.png" or
# "iron_animated_3") or towers ("green_dragon_roost")
func _load_only_slugs(project_dir: String, names: PackedStringArray):
	if names.is_empty():
		return

	var manifest: Array = JSON.parse_string(FileAccess.get_file_as_string(project_dir.path_join("tools/tower_art/animation_sheets.json")))
	for name in names:
		var is_sheet: bool = false
		for sheet in manifest:
			if sheet["file"] == name || sheet["file"].get_basename() == name:
				is_sheet = true
				for slug in sheet["towers"]:
					_only_slugs[slug] = true
		if !is_sheet:
			_only_slugs[name] = true
