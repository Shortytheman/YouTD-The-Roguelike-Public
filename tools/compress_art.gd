extends SceneTree


# Sets the generated art (towers, attack objects, map, icons) to be
# stored VRAM compressed, about 4 times smaller in video memory
# than uncompressed, so the game runs on weak laptops. UI art
# (art/ui: frames, buttons) is left alone, it should stay sharp.
#
# Run after Godot has imported new images, then import again:
#   godot --headless --script <project>/tools/compress_art.gd -- <project folder>
#   godot --headless --path <project> --import

const ART_DIRS: Array[String] = ["art/towers", "art/projectiles", "art/map", "art/effects", "art/creeps", "art/icons"]
# VRAM compressed, see the texture importer
const COMPRESS_MODE: int = 2
# Big title pictures, compressed in high quality (BPTC) so the
# sky's gradients and the logo's edges stay clean. Not the
# window icon: the window needs it as a plain image.
const HIGH_QUALITY_FILES: Array[String] = ["art/title/title_background.png", "art/title/title_logo_keyed.png", "art/title/loading_screen.png", "art/title/loading_screen.jpg"]


func _initialize():
	var project_dir: String = OS.get_cmdline_user_args()[0]
	var changed: int = 0
	for dir in ART_DIRS:
		changed += _process_dir(project_dir.path_join(dir))
	for file in HIGH_QUALITY_FILES:
		changed += _process_file(project_dir.path_join(file + ".import"), true)
	print("Set %d images to VRAM compressed" % changed)
	quit()


func _process_dir(dir: String) -> int:
	if !DirAccess.dir_exists_absolute(dir) || FileAccess.file_exists(dir.path_join(".gdignore")):
		return 0

	var changed: int = 0
	for file_name in DirAccess.get_files_at(dir):
		if !file_name.ends_with(".png.import"):
			continue
		changed += _process_file(dir.path_join(file_name), false)
	for sub_dir in DirAccess.get_directories_at(dir):
		changed += _process_dir(dir.path_join(sub_dir))

	return changed


# Sets one image to VRAM compressed, returns 1 if it changed
func _process_file(import_path: String, high_quality: bool) -> int:
	if !FileAccess.file_exists(import_path):
		return 0

	var text: String = FileAccess.get_file_as_string(import_path)
	var new_text: String = text.replace("compress/mode=0", "compress/mode=%d" % COMPRESS_MODE)
	if high_quality:
		new_text = new_text.replace("compress/high_quality=false", "compress/high_quality=true")
	if new_text == text:
		return 0

	FileAccess.open(import_path, FileAccess.WRITE).store_string(new_text)

	return 1
