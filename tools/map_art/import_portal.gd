extends SceneTree


# Prepares the portal art in art/map/portal/ (see
# docs/portal_prompts.md): removes the magenta from
# portal_ring.png (saved as portal_ring_keyed.png). The vortex is
# on black and drawn additive, so it's used as it is.
#
# Run from outside the project:
#   godot --headless --script <project>/tools/map_art/import_portal.gd -- <project folder>

const TowerArt = preload("../tower_art/tower_art.gd")


func _initialize():
	var portal_dir: String = OS.get_cmdline_user_args()[0].path_join("art/map/portal")
	for extension in ["png", "jpg", "jpeg", "webp"]:
		var path: String = portal_dir.path_join("portal_ring." + extension)
		if !FileAccess.file_exists(path):
			continue
		var ring: Image = TowerArt.remove_magenta(Image.load_from_file(path))
		ring.save_png(portal_dir.path_join("portal_ring_keyed.png"))
		print("Saved portal_ring_keyed.png")
	for extension in ["jpg", "jpeg", "webp"]:
		var path: String = portal_dir.path_join("portal_vortex." + extension)
		if FileAccess.file_exists(path):
			Image.load_from_file(path).save_png(portal_dir.path_join("portal_vortex.png"))
			print("Saved portal_vortex.png")
	quit()
