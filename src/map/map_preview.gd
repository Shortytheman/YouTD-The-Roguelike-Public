class_name MapPreview


# Small pictures of the Build together maps (MapLadder) for the
# map picker: the layout seen from the same angle as in the
# game, road brown, plateau slate, the portal purple and an
# arrow where creeps come in.

const SIZE: Vector2i = Vector2i(360, 200)
const BORDER_CELLS: int = 3
const ROAD_COLOR: Color = Color(0.42, 0.33, 0.22)
const ROAD_EDGE_COLOR: Color = Color(0.3, 0.23, 0.15)
const PLATEAU_COLOR: Color = Color(0.3, 0.34, 0.4)
const PLATEAU_LIGHT_COLOR: Color = Color(0.36, 0.4, 0.47)
const WALL_COLOR: Color = Color(0.16, 0.18, 0.22)
const BACKGROUND_COLOR: Color = Color(0.07, 0.08, 0.1)
const PORTAL_COLOR: Color = Color(0.7, 0.45, 1.0)
const ENTRY_COLOR: Color = Color(1.0, 0.75, 0.3)

static var _cache: Dictionary = {}


static func get_texture(map_index: int) -> Texture2D:
	if !_cache.has(map_index):
		_cache[map_index] = ImageTexture.create_from_image(_make_image(map_index))

	return _cache[map_index]


static func _make_image(map_index: int) -> Image:
	var vertices: Array[Vector2i] = MapLadder.get_vertices(map_index)
	var half_width: int = MapTogether.ROAD_HALF_WIDTH
	var road: Dictionary = {}
	var first_direction: Vector2i = (vertices[1] - vertices[0]).sign()
	var entry: Vector2i = vertices[0] - first_direction * 4
	var all_points: Array[Vector2i] = [entry]
	all_points.append_array(vertices)
	for i in range(all_points.size() - 1):
		var rect: Rect2i = Rect2i(all_points[i], Vector2i.ZERO).expand(all_points[i + 1]).grow(half_width)
		for x in range(rect.position.x, rect.end.x + 1):
			for y in range(rect.position.y, rect.end.y + 1):
				road[Vector2i(x, y)] = true
	for dx in range(-half_width - 1, half_width + 2):
		for dy in range(-half_width - 1, half_width + 2):
			road[vertices.back() + Vector2i(dx, dy)] = true

	var cells: Rect2i = Rect2i(all_points[0], Vector2i.ZERO)
	for point in all_points:
		cells = cells.expand(point)
	cells = cells.grow(half_width + BORDER_CELLS)

#	Isometric: a cell is a diamond, x goes down-right, y down-left
	var span: float = cells.size.x + cells.size.y
	var cell_width: float = minf(SIZE.x * 2.0 / span, SIZE.y * 4.0 / span) * 0.94
	var origin: Vector2 = Vector2((cells.size.y) * cell_width / 2.0 + (SIZE.x - span * cell_width / 2.0) / 2.0, (SIZE.y - span * cell_width / 4.0) / 2.0)

	var image: Image = Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	image.fill(BACKGROUND_COLOR)
	for py in range(SIZE.y):
		for px in range(SIZE.x):
			var local: Vector2 = Vector2(px, py) - origin
#			Inverse of: screen = (x - y) * w / 2, (x + y) * w / 4
			var a: float = local.x / (cell_width / 2.0)
			var b: float = local.y / (cell_width / 4.0)
			var cx: float = (a + b) / 2.0
			var cy: float = (b - a) / 2.0
			if cx < 0 || cy < 0 || cx >= cells.size.x || cy >= cells.size.y:
				continue
			var cell: Vector2i = cells.position + Vector2i(floori(cx), floori(cy))
			var color: Color
			if road.has(cell):
				var at_edge: bool = !road.has(cell + Vector2i(1, 0)) || !road.has(cell + Vector2i(0, 1)) || !road.has(cell - Vector2i(1, 0)) || !road.has(cell - Vector2i(0, 1))
				color = ROAD_EDGE_COLOR if at_edge else ROAD_COLOR
#				Wall face: plateau just above on screen
				if !road.has(cell - Vector2i(1, 0)) && fposmod(cx, 1.0) < 0.35:
					color = WALL_COLOR
				elif !road.has(cell - Vector2i(0, 1)) && fposmod(cy, 1.0) < 0.35:
					color = WALL_COLOR
			else:
				color = PLATEAU_LIGHT_COLOR if (cell.x + cell.y) % 2 == 0 else PLATEAU_COLOR
			image.set_pixel(px, py, color)

	var to_screen: Callable = func(cell: Vector2) -> Vector2:
		var c: Vector2 = cell - Vector2(cells.position) + Vector2(0.5, 0.5)
		return origin + Vector2((c.x - c.y) * cell_width / 2.0, (c.x + c.y) * cell_width / 4.0)

	_draw_disc(image, to_screen.call(Vector2(vertices.back())), cell_width * 1.4, PORTAL_COLOR)
	_draw_disc(image, to_screen.call(Vector2(vertices.back())), cell_width * 0.7, Color(0.95, 0.85, 1.0))
	_draw_disc(image, to_screen.call(Vector2(entry)), cell_width * 0.9, ENTRY_COLOR)

	return image


static func _draw_disc(image: Image, center: Vector2, radius: float, color: Color):
	for y in range(floori(center.y - radius / 2), ceili(center.y + radius / 2) + 1):
		for x in range(floori(center.x - radius), ceili(center.x + radius) + 1):
			if x < 0 || y < 0 || x >= image.get_width() || y >= image.get_height():
				continue
#			Flat ellipse, lying on the ground
			var d: Vector2 = Vector2((x - center.x) / radius, (y - center.y) / (radius / 2.0))
			if d.length() <= 1.0:
				image.set_pixel(x, y, color)
