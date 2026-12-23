class_name MapStudio


# Shows a map without starting a game, for pictures of it: the
# map picker's previews and check pictures while working on the
# scenery. Used by render_maps.gd.
#
# Map index as in MapLadder, or CLASSIC_SMALL (singleplayer) or
# CLASSIC_BIG (LAN).

const CLASSIC_SMALL: int = -1
const CLASSIC_BIG: int = -2


# The map with its portal, in a viewport of this size
static func make_view(map_index: int, size: Vector2i) -> SubViewport:
	Globals._player_mode = PlayerMode.enm.SINGLEPLAYER if map_index != CLASSIC_BIG else PlayerMode.enm.MULTIPLAYER
	Globals._map_index = maxi(map_index, -1)

	var view: SubViewport = SubViewport.new()
	view.size = size
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS

#	Only the parts of the game's world which belong to the map
	var game_scene: Node = load("res://src/game_scene/game_scene.tscn").instantiate()
	var world: Node2D = Node2D.new()
	world.name = "World"
	world.y_sort_enabled = true
	for node_name in ["PathContainer", "CameraOriginContainer", "EffectsContainer"]:
		var node: Node = game_scene.get_node("World/" + node_name)
		node.get_parent().remove_child(node)
		node.owner = null
		world.add_child(node)
	var map: Map
	if map_index == CLASSIC_SMALL:
		map = game_scene.get_node("World/MapSmall")
		map.get_parent().remove_child(map)
	else:
		map = load("res://src/map/map_big.tscn").instantiate()
	map.owner = null
	if map_index >= 0:
		MapTogether.apply(map, world, map_index)
	world.add_child(map)
	world.move_child(map, 0)
	game_scene.free()
	for area in map.find_children("*", "BuildableArea", true, false):
		area.visible = false
	map.get_camera_limits().visible = false

	var camera: Camera2D = Camera2D.new()
	camera.name = "Camera"
	world.add_child(camera)
	view.add_child(world)

	return view


# Call once the view is in the tree
static func finish(view: SubViewport):
	var portal: Node2D = view.get_node_or_null("World/EffectsContainer/VampiricAura")
	if portal != null:
		Portal.replace(portal)


static func get_map(view: SubViewport) -> Map:
	for child in view.get_node("World").get_children():
		if child is Map:
			return child

	return null


# Points the camera at an area of the map, all of it in view
static func look_at(view: SubViewport, area: Rect2):
	var camera: Camera2D = view.get_node("World/Camera")
	camera.position = area.get_center()
	var zoom: float = minf(view.size.x / area.size.x, view.size.y / area.size.y)
	camera.zoom = Vector2(zoom, zoom)
	camera.make_current()


static func get_camera_area(view: SubViewport) -> Rect2:
	return Utils.get_polygon_bounding_box(get_map(view).get_camera_limits())
