class_name MapPreview


# Pictures of the maps for the map picker, taken of the real
# maps with their scenery. Take them again after changing a map
# or the scenery:
#   godot --windowed --path <project> --script res://tools/map_art/render_maps.gd -- --previews=1
# then import.

const DIR: String = "res://art/map/previews"


# Map as in MapLadder, or -1 for the classic map
static func get_texture(map_index: int) -> Texture2D:
	return load(get_picture_path(map_index))


static func get_picture_path(map_index: int) -> String:
	return DIR.path_join("classic.jpg" if map_index < 0 else "map_%02d.jpg" % (map_index + 1))
