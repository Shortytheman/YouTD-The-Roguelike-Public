class_name MapTogether


# The maps for "Build together" (Co-op "Play together" option):
# one big build area which both players build on, with one
# road winding to the portal (layouts in MapLadder), so the
# creeps pass the towers again and again. Flyers fly straight
# to the portal.
#
# Made at game start from the multiplayer map: its tiles are
# replaced by the spiral, and the paths, portal, camera and
# build areas are moved to it. The map painter and props then
# work on it like on any map.
#
# The spiral, in tile cells (# road, . build area):
#
#   S###########
#   ...........#
#   .#########.#
#   .#.......#.#
#   .#.#####.#.#
#   .#.#..P..#.#   and so on, inward
#
# NOTE: deterministic, the same on every player's computer.

# Road width is 2 * ROAD_HALF_WIDTH + 1 cells, the build band
# between two roads is LAP_STEP - road width cells
const ROAD_HALF_WIDTH: int = 1
const LAP_STEP: int = 7
# Road from where creeps spawn to the spiral
const ENTRY_LENGTH: int = 9
# Plateau around everything, in cells
const MARGIN: int = 30
# Build area also this many cells outside the spiral
const OUTER_BUILD_BAND: int = 3

const LAYER_ROAD: int = 0
const LAYER_ROAD_TALL: int = 1
const LAYER_PLATEAU: int = 2
const TILE_SOURCE: int = 1
# Columns of art/map/tile_shapes.png, see
# tools/map_art/make_tile_shapes.gd
const FLOOR_TILE: Vector2i = Vector2i(0, 0)
# Wall pieces on road cells next to a
# plateau: plateau on the left (x - 1), above (y - 1) or only
# diagonal (x - 1, y - 1). Learned from the original map.
const WALL_LEFT: Vector2i = Vector2i(1, 0)
const WALL_UP: Vector2i = Vector2i(2, 0)
const WALL_CORNER: Vector2i = Vector2i(5, 0)
const BUILD_TILE_SOURCE: int = 0
const BUILD_TILE: Vector2i = Vector2i(3, 0)
const GROUND_TILE: Vector2i = Vector2i(4, 0)
# The portal fits the room in the middle
const PORTAL_SIZE: float = 560.0
const PORTAL_OFFSET: Vector2 = Vector2(0, 48)
# See _set_paths()
const ROAD_OFFSET: Vector2 = Vector2(0, 64)
# Cells of plateau the camera shows around the spiral
const CAMERA_BORDER: int = 2
# How much further out the camera can zoom than the spiral and
# its border, 0.1 = 10%
const CAMERA_EXTRA: float = 0.1
# Plateau beyond what the camera shows, in pixels
const FILL_BEYOND_CAMERA: float = 512.0


# Replaces the map's tiles with the spiral and moves the paths,
# portal and cameras in world to it. Call before the map is
# added to the scene tree.
static func apply(map: Map, world: Node2D, map_index: int = 0):
	var tile_map: TileMap = map.get_node("MainTileMap")
	for layer in range(tile_map.get_layers_count()):
		tile_map.clear_layer(layer)

	var vertices: Array[Vector2i] = MapLadder.get_vertices(map_index)
#	The road comes in from outside, in line with its first stretch
	var first_direction: Vector2i = (vertices[1] - vertices[0]).sign()
	var entry: Vector2i = vertices[0] - first_direction * ENTRY_LENGTH
	var road: Dictionary = {}
	_add_road_segment(road, entry, vertices[0])
	for i in range(vertices.size() - 1):
		_add_road_segment(road, vertices[i], vertices[i + 1])
#	Room around the portal in the middle
	var center: Vector2i = vertices.back()
	for dx in range(-ROAD_HALF_WIDTH - 1, ROAD_HALF_WIDTH + 2):
		for dy in range(-ROAD_HALF_WIDTH - 1, ROAD_HALF_WIDTH + 2):
			road[center + Vector2i(dx, dy)] = true

	var spiral_rect: Rect2i = Rect2i(vertices[0], Vector2i.ZERO)
	for vertex in vertices:
		spiral_rect = spiral_rect.expand(vertex)
	spiral_rect = spiral_rect.grow(ROAD_HALF_WIDTH)
#	The camera shows the spiral, where the creeps come in and a
#	small border, no more. The plateau fills everything the
#	camera can show, also the corners of the screen rectangle
#	around the diamond shaped spiral.
	var camera_rect: Rect2 = _get_screen_rect(tile_map, spiral_rect.expand(entry).grow(CAMERA_BORDER))
#	Room to zoom out a bit further, to see where the creeps come in
	camera_rect = camera_rect.grow_individual(camera_rect.size.x * CAMERA_EXTRA / 2, camera_rect.size.y * CAMERA_EXTRA / 2, camera_rect.size.x * CAMERA_EXTRA / 2, camera_rect.size.y * CAMERA_EXTRA / 2)
	var fill_rect: Rect2 = camera_rect.grow(FILL_BEYOND_CAMERA)
	var whole_rect: Rect2i = spiral_rect.expand(entry).grow(MARGIN)
	var build_rect: Rect2i = spiral_rect.grow(OUTER_BUILD_BAND)

	var plateau_cells: Array[Vector2i] = []
	for x in range(whole_rect.position.x, whole_rect.end.x):
		for y in range(whole_rect.position.y, whole_rect.end.y):
			var cell: Vector2i = Vector2i(x, y)
			if !road.has(cell) && !fill_rect.has_point(tile_map.map_to_local(cell)):
				continue
			if road.has(cell):
				tile_map.set_cell(LAYER_ROAD, cell, TILE_SOURCE, FLOOR_TILE)
			else:
				tile_map.set_cell(LAYER_PLATEAU, cell, TILE_SOURCE, FLOOR_TILE)
				plateau_cells.append(cell)

#	Wall pieces hide creeps behind walls
	for cell in road:
		var left: bool = !road.has(cell + Vector2i(-1, 0))
		var up: bool = !road.has(cell + Vector2i(0, -1))
		var diagonal: bool = !road.has(cell + Vector2i(-1, -1))
		if left:
			tile_map.set_cell(LAYER_ROAD_TALL, cell, TILE_SOURCE, WALL_LEFT)
		elif up:
			tile_map.set_cell(LAYER_ROAD_TALL, cell, TILE_SOURCE, WALL_UP)
		elif diagonal:
			tile_map.set_cell(LAYER_ROAD_TALL, cell, TILE_SOURCE, WALL_CORNER)

	_set_ground(map, road)
	_set_build_area(map, tile_map, plateau_cells, build_rect)
	_set_paths(world, tile_map, entry, vertices)
	_set_portal_and_cameras(map, world, tile_map, entry, center, camera_rect)



static func _add_road_segment(road: Dictionary, from: Vector2i, to: Vector2i):
	var rect: Rect2i = Rect2i(from, Vector2i.ZERO).expand(to).grow(ROAD_HALF_WIDTH)
	for x in range(rect.position.x, rect.end.x + 1):
		for y in range(rect.position.y, rect.end.y + 1):
			road[Vector2i(x, y)] = true


static func _set_ground(map: Map, road: Dictionary):
	var ground_map: TileMap = map.get_node("GroundIndicatorMap")
	ground_map.clear_layer(0)
	for cell in road:
		ground_map.set_cell(0, cell, TILE_SOURCE, GROUND_TILE)


# All plateau cells in and around the spiral are one build
# area, the first player's. Teammates build there too, the team
# shares build space.
static func _set_build_area(map: Map, tile_map: TileMap, plateau_cells: Array[Vector2i], build_rect: Rect2i):
	var parent: Node2D = map.get_node("BuildableAreaParent")
	var first_area: BuildableArea = null
	for area in parent.get_children():
		if !area is BuildableArea:
			continue
		area.clear()
		if area.player_id == 0:
			first_area = area
	if first_area == null:
		return

	for cell in plateau_cells:
		if !build_rect.has_point(cell):
			continue
		var center: Vector2 = tile_map.map_to_local(cell)
		for offset in [Vector2(0, -32), Vector2(64, 0), Vector2(0, 32), Vector2(-64, 0)]:
			var area_pos: Vector2 = center + offset - parent.position - first_area.position
			first_area.set_cell(first_area.local_to_map(area_pos), BUILD_TILE_SOURCE, BUILD_TILE)


static func _set_paths(world: Node2D, tile_map: TileMap, entry: Vector2i, vertices: Array[Vector2i]):
	var path_container: Node = world.get_node("PathContainer")
	for node in path_container.get_children():
		var path: Path2D = node as Path2D
		if path == null:
			continue
		var curve: Curve2D = Curve2D.new()
#		NOTE: on screen the wall faces along the road's upper
#		edge cover its upper part, so the road you see is lower
#		than the cells' middle. Creeps walk in the middle of what
#		you see.
		curve.add_point(tile_map.map_to_local(entry) + ROAD_OFFSET)
#		Air creeps fly over the walls, but by a point of the road
#		first, not straight to the portal
		if path.is_air:
			curve.add_point(_get_air_waypoint(tile_map, entry, vertices) + ROAD_OFFSET)
			curve.add_point(tile_map.map_to_local(vertices.back()) + ROAD_OFFSET)
		else:
			for vertex in vertices:
				curve.add_point(tile_map.map_to_local(vertex) + ROAD_OFFSET)
		path.curve = curve


# Where air creeps fly to before the portal: of the points in
# the middle half of the road, the one farthest from the straight
# line from the entry to the portal, so they always take a detour
static func _get_air_waypoint(tile_map: TileMap, entry: Vector2i, vertices: Array[Vector2i]) -> Vector2:
	var start: Vector2 = tile_map.map_to_local(entry)
	var end: Vector2 = tile_map.map_to_local(vertices.back())
	var best: Vector2 = _get_road_point(tile_map, vertices, 0.5)
	var best_distance: float = -1.0
	for i in range(11):
		var point: Vector2 = _get_road_point(tile_map, vertices, 0.25 + 0.05 * i)
		var distance: float = Geometry2D.get_closest_point_to_segment(point, start, end).distance_to(point)
		if distance > best_distance:
			best = point
			best_distance = distance

	return best


# The point at this fraction of the road's length, on screen
static func _get_road_point(tile_map: TileMap, vertices: Array[Vector2i], fraction: float) -> Vector2:
	var points: Array[Vector2] = []
	for vertex in vertices:
		points.append(tile_map.map_to_local(vertex))
	var total: float = 0.0
	for i in range(points.size() - 1):
		total += points[i].distance_to(points[i + 1])

	var left: float = total * fraction
	for i in range(points.size() - 1):
		var length: float = points[i].distance_to(points[i + 1])
		if left <= length:
			return points[i].lerp(points[i + 1], left / length)
		left -= length

	return points.back()


static func _set_portal_and_cameras(map: Map, world: Node2D, tile_map: TileMap, entry: Vector2i, center: Vector2i, camera_rect: Rect2):
	var portal_pos: Vector2 = tile_map.map_to_local(center)
	var portal: Node2D = world.get_node_or_null("EffectsContainer/VampiricAura")
	if portal != null:
#		The walls along the room's top edge hang down into it on
#		screen, so the floor you see is a bit lower
		portal.position = portal_pos + PORTAL_OFFSET
		portal.set_meta("portal_size", PORTAL_SIZE)

	var camera_container: Node = world.get_node_or_null("CameraOriginContainer")
	if camera_container != null:
		for camera_origin in camera_container.get_children():
			camera_origin.position = portal_pos

#	The camera stays over the spiral
	var corners: Array[Vector2] = [camera_rect.position, Vector2(camera_rect.end.x, camera_rect.position.y), camera_rect.end, Vector2(camera_rect.position.x, camera_rect.end.y)]
	var camera_limits: Polygon2D = map.get_node("CameraLimits")
	camera_limits.polygon = PackedVector2Array(corners)


# The screen rectangle around a rectangle of cells, which is a
# diamond on screen
static func _get_screen_rect(tile_map: TileMap, cells: Rect2i) -> Rect2:
	var rect: Rect2 = Rect2(tile_map.map_to_local(cells.position), Vector2.ZERO)
	for corner in [Vector2i(cells.end.x, cells.position.y), cells.end, Vector2i(cells.position.x, cells.end.y)]:
		rect = rect.expand(tile_map.map_to_local(corner))

	return rect
