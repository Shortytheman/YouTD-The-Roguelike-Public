class_name MapProps extends Node2D


# Places props on the map to make it feel lived in (see
# data/map_props.json):
# - scenes on plateau tops which aren't build areas: camps
#   with buildings around a bonfire, a graveyard, ruins and
#   groves, each laid out by hand in SCENES
# - a few lone trees and rocks on plateau tops
# - props at the foot of the walls, torches and the like hung
#   up on the wall face ("raise")
# - a little flat clutter on open road, under the creeps
# Props with a "light" get a flickering glow.
#
# Placement uses a fixed seed, so the map looks the same in
# every game and for every player.
#
# NOTE: purely visual.

const PROPS_PATH: String = "res://data/map_props.json"
const PROPS_DIR: String = "res://art/map/props"
const SEED: int = 20261017
# Screen height of a plateau above the road, see MapPainter
const PLATEAU_HEIGHT: float = 128.0
# A wall prop stands this close to the foot of a wall
const WALL_FOOT_RANGE: float = 28.0
# Free space kept between props
const SPACING: float = 12.0
# How many loose props: one per this many road cells
const ROAD_CELLS_PER_PROP: int = 150
const ROAD_CELLS_PER_WALL_PROP: int = 120
const LONE_PROP_COUNT: int = 6
const LONE_PROPS: Array[String] = ["dead_tree", "dark_tree", "boulder", "rocks", "stump", "hollow_log"]
# The same loose prop is never closer than this to itself
const SAME_PROP_DISTANCE: float = 700.0
# Scenes are at least this far apart
const SCENE_DISTANCE: float = 1800.0
const ATTEMPTS_PER_PROP: int = 25
const ATTEMPTS_PER_SCENE: int = 400
const LIGHT_ALPHA: float = 0.45
# Torches along every lane, at these points of its path
# (before the lanes meet)
const LANE_TORCH: String = "torch"
const LANE_TORCH_FRACTIONS: Array[float] = [0.08, 0.22, 0.36]
const TORCH_SEARCH_RADIUS: int = 700
# Torches along the Build together spiral
const SPIRAL_TORCH_COUNT: int = 10
# All props this much bigger than their size in props.json
const SIZE_SCALE: float = 1.4

# Each scene is a list of [prop, offset from the scene's
# middle in screen pixels]. Props further down on screen
# (bigger y) are in front.
const SCENES: Array = [
#	Camps around a bonfire
	[["campfire", Vector2(0, 0)], ["goblin_hut", Vector2(-260, -110)], ["tent", Vector2(250, -100)], ["firewood", Vector2(-120, 70)], ["weapon_rack", Vector2(150, 80)], ["skull_pole", Vector2(-330, 60)]],
	[["campfire", Vector2(0, 0)], ["tent", Vector2(-250, -100)], ["ruined_hut", Vector2(260, -120)], ["cooking_pot", Vector2(120, 70)], ["haystack", Vector2(-170, 90)], ["signpost", Vector2(300, 60)]],
	[["brazier", Vector2(0, 0)], ["goblin_hut", Vector2(-250, -100)], ["watchtower", Vector2(240, -140)], ["crates", Vector2(-140, 80)], ["barrel", Vector2(-60, 110)], ["anvil", Vector2(140, 80)], ["palisade", Vector2(-450, -20)]],
#	Graveyard
	[["statue", Vector2(0, -110)], ["gravestones", Vector2(-100, 0)], ["gravestones", Vector2(110, -20)], ["dead_tree", Vector2(230, 50)], ["altar", Vector2(-220, 70)]],
#	Ruins
	[["archway", Vector2(0, -60)], ["fallen_pillar", Vector2(-200, 50)], ["obelisk", Vector2(230, -40)], ["rocks", Vector2(110, 90)], ["ferns", Vector2(-90, 110)]],
#	Groves
	[["dark_tree", Vector2(0, -40)], ["dead_tree", Vector2(-200, 30)], ["stump", Vector2(170, 50)], ["glow_mushrooms", Vector2(60, 100)], ["boulder", Vector2(-80, 110)]],
	[["dead_tree", Vector2(0, 0)], ["hollow_log", Vector2(-190, 60)], ["thorn_bush", Vector2(170, 40)], ["crystals", Vector2(40, 110)]],
]

var _tile_map: TileMap
var _top_cells: Dictionary = {}
var _road_cells: Dictionary = {}
var _build_cells: Dictionary = {}
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _placed_rects: Array[Rect2] = []
# Prop name -> positions where it was placed
var _placed_positions: Dictionary = {}
var _scene_centers: Array[Vector2] = []
var _props: Dictionary = {}
var _lights: Array = []
var _time: float = 0.0

static var _shadow_texture: Texture2D = null
static var _glow_texture: Texture2D = null


# Adds props to the map. Does nothing if the prop art isn't
# there.
static func place(map: Node2D, tile_map: TileMap, area_rect: Rect2):
	if !ResourceLoader.exists(PROPS_PATH) || !ResourceLoader.exists(PROPS_DIR.path_join("bones.png")):
		return

	var map_props: MapProps = MapProps.new()
	map_props.name = "MapProps"
	map_props.y_sort_enabled = true
	map.add_child(map_props)
	map_props._place_all(map, tile_map, area_rect)


func _process(delta: float):
	_time += delta
	for light in _lights:
		var glow: Sprite2D = light[0]
		var phase: float = light[1]
		var flicker: float = 0.8 + 0.12 * sin(_time * 7.0 + phase) + 0.08 * sin(_time * 13.0 + phase * 2.3)
		glow.modulate.a = LIGHT_ALPHA * flicker


func _place_all(map: Node2D, tile_map: TileMap, area_rect: Rect2):
	_tile_map = tile_map
	_rng.seed = SEED
	_load_props()

	for cell in tile_map.get_used_cells(MapPainter.LAYER_PLATEAU):
		_top_cells[cell] = true
	for cell in tile_map.get_used_cells(MapPainter.LAYER_ROAD):
		_road_cells[cell] = true
	_find_build_cells(map)

#	Only where the camera can go
	var road_list: Array = []
	for cell in _road_cells:
		if area_rect.has_point(tile_map.map_to_local(cell)) && !_top_cells.has(cell):
			road_list.append(cell)
	var around_list: Array = []
	for cell in _top_cells:
		if area_rect.has_point(tile_map.map_to_local(cell)) && !_build_cells.has(cell):
			around_list.append(cell)
	road_list.sort()
	around_list.sort()

	_place_lane_torches(map, area_rect)
	for scene in SCENES:
		_place_scene(scene, around_list)
	_place_minimums(road_list)
	_place_random(LONE_PROPS, "around", around_list, LONE_PROP_COUNT)
	_place_random(_get_names_for_place("wall"), "wall", road_list, road_list.size() / ROAD_CELLS_PER_WALL_PROP)
	_place_random(_get_names_for_place("road"), "road", road_list, road_list.size() / ROAD_CELLS_PER_PROP)


func _load_props():
	var json: JSON = load(PROPS_PATH)
	for sheet in json.data["sheets"]:
		for prop in sheet["props"]:
			if prop.get("skip", false):
				continue
			var texture_path: String = PROPS_DIR.path_join("%s.png" % prop["name"])
			if !ResourceLoader.exists(texture_path):
				continue
			var entry: Dictionary = prop.duplicate()
			entry["texture"] = load(texture_path)
			_props[prop["name"]] = entry


func _get_names_for_place(place: String) -> Array[String]:
	var names: Array[String] = []
	for prop_name in _props:
		if _props[prop_name]["place"] == place && prop_name != LANE_TORCH:
			names.append(prop_name)

	return names

# The same torches along every creep lane, mirrored:
# - lanes come in pairs which merge into one road, each the
#   mirror image of the other across the shared stretch. One
#   lane of a pair gets torches at points along its path, the
#   other gets their mirror images.
# - on the big map, lanes left of the portal mirror those on
#   its right
# Every torch then goes on the nearest wall spot.
# NOTE: the paths are read from the scene, they may not be
# ready (in their group) yet
func _place_lane_torches(map: Node2D, area_rect: Rect2):
	var path_container: Node = map.get_parent().get_node_or_null("PathContainer")
	if path_container == null || !_props.has(LANE_TORCH):
		return

	var lane_list: Array = []
	for node in path_container.get_children():
		var path: WavePath = node as WavePath
		if path != null && !path.is_air && path.curve.point_count > 1:
			lane_list.append(path)
	if lane_list.is_empty():
		return

#	Ladder maps: one road, every path is the same. Torches
#	along it, spread out.
	if Globals.uses_ladder_map():
		_torch_offsets = _make_torch_offsets()
		var spiral: Curve2D = lane_list[0].curve
		var spiral_length: float = spiral.get_baked_length()
		for i in range(SPIRAL_TORCH_COUNT):
			var spot: Vector2 = _find_torch_spot(spiral.sample_baked(spiral_length * (i + 0.5) / SPIRAL_TORCH_COUNT), area_rect)
			if spot != Vector2.INF && area_rect.has_point(spot):
				_add_prop(_get_placement(LANE_TORCH, spot, "wall", false))

		return

	var last_curve: Curve2D = lane_list[0].curve
	var portal: Vector2 = last_curve.get_point_position(last_curve.point_count - 1)
	_torch_offsets = _make_torch_offsets()

	var right_torches: Array[Vector2] = []
	var done: Dictionary = {}
	for path in lane_list:
		if done.has(path) || path.curve.get_point_position(0).x < portal.x:
			continue
		done[path] = true

		var lane_points: Array[Vector2] = []
		var length: float = path.curve.get_baked_length()
		for fraction in LANE_TORCH_FRACTIONS:
			var lane_point: Vector2 = path.curve.sample_baked(length * fraction)
			lane_points.append(lane_point)
			var spot: Vector2 = _find_torch_spot(lane_point, area_rect)
			if spot != Vector2.INF:
				right_torches.append(spot)

		var partner: Array = _find_partner_lane(path, lane_list, portal)
		if partner.is_empty():
			continue
		done[partner[0]] = true
#		NOTE: the same points along the partner's path, not the
#		mirror images of the torches: the mirror image of a wall
#		face we see is a face we don't see
		for lane_point in lane_points:
			var spot: Vector2 = _find_torch_spot(_reflect(lane_point, partner[1], partner[2]), area_rect)
			if spot != Vector2.INF:
				right_torches.append(spot)

	var all_torches: Array[Vector2] = right_torches.duplicate()
	for torch in right_torches:
		var spot: Vector2 = _find_torch_spot(Vector2(2 * portal.x - torch.x, torch.y), area_rect)
		if spot != Vector2.INF:
			all_torches.append(spot)

	for torch in all_torches:
		if !area_rect.has_point(torch):
			continue
		var placement: Dictionary = _get_placement(LANE_TORCH, torch, "wall", false)
		if !placement.is_empty():
			_add_prop(placement)


# The other lane of a pair, on the same side of the portal,
# which shares part of the road with this one, and the line
# they're mirrored across: [lane, point on the line, line
# direction], or empty
func _find_partner_lane(path: WavePath, lane_list: Array, portal: Vector2) -> Array:
	var curve: Curve2D = path.curve
	for other in lane_list:
		if other == path || other.curve.get_point_position(0).x < portal.x:
			continue
		var shared: Array[Vector2] = []
		for i in range(1, curve.point_count - 1):
			var point: Vector2 = curve.get_point_position(i)
			if other.curve.get_closest_point(point).distance_to(point) < 12:
				shared.append(point)
		if shared.size() >= 2:
#			The first shared stretch is where they merge
			return [other, shared[0], (shared[1] - shared[0]).normalized()]

	return []


# Mirror image of point across the line, in the isometric
# view: points move along the direction which is
# perpendicular to the line on the ground
func _reflect(point: Vector2, line_point: Vector2, line_direction: Vector2) -> Vector2:
	var across: Vector2 = Vector2(line_direction.x, -line_direction.y)
	var v: Vector2 = point - line_point
#	v = a * line_direction + b * across
	var det: float = line_direction.x * across.y - line_direction.y * across.x
	var a: float = (v.x * across.y - v.y * across.x) / det
	var b: float = (line_direction.x * v.y - line_direction.y * v.x) / det

	return line_point + a * line_direction - b * across


var _torch_offsets: Array[Vector2] = []


# Search offsets around a spot, closest first
func _make_torch_offsets() -> Array[Vector2]:
	var offsets: Array[Vector2] = []
	for dx in range(-TORCH_SEARCH_RADIUS, TORCH_SEARCH_RADIUS + 1, 12):
		for dy in range(-TORCH_SEARCH_RADIUS, TORCH_SEARCH_RADIUS + 1, 6):
			if Vector2(dx, dy).length() <= TORCH_SEARCH_RADIUS:
				offsets.append(Vector2(dx, dy))
	offsets.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		if !is_equal_approx(a.length(), b.length()):
			return a.length() < b.length()
		if a.x != b.x:
			return a.x < b.x
		return a.y < b.y)

	return offsets


# The wall spot for a torch closest to pos, or INF
# NOTE: on the small map the mirror images of the torches are
# far outside of where the camera can go (area_rect) and have
# no wall spot. Skipping those saves a slow search through
# every offset.
func _find_torch_spot(pos: Vector2, area_rect: Rect2) -> Vector2:
	if !area_rect.grow(TORCH_SEARCH_RADIUS).has_point(pos):
		return Vector2.INF

	for offset in _torch_offsets:
		var spot: Vector2 = pos + offset
		if !_get_placement(LANE_TORCH, spot, "wall", false).is_empty():
			return spot

	return Vector2.INF


# Cells with a build area, and the cells next to them, so
# props don't crowd the towers
func _find_build_cells(map: Node2D):
	var areas: Array = map.find_children("*", "BuildableArea", true, false)
	for cell in _top_cells:
		var center: Vector2 = _tile_map.map_to_local(cell)
		var is_build: bool = false
		for area in areas:
			var area_layer: TileMapLayer = area as TileMapLayer
			for offset in [Vector2.ZERO, Vector2(64, 0), Vector2(-64, 0), Vector2(0, 32), Vector2(0, -32)]:
				var global_pos: Vector2 = _tile_map.to_global(center + offset)
				if area_layer.get_cell_source_id(area_layer.local_to_map(area_layer.to_local(global_pos))) != -1:
					is_build = true
		if is_build:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					_build_cells[cell + Vector2i(dx, dy)] = true


# Places a whole scene, or nothing if no spot fits all of it.
# Scenes are sometimes mirrored, for variety.
func _place_scene(scene: Array, around_list: Array):
	if around_list.is_empty():
		return

	for attempt in range(ATTEMPTS_PER_SCENE):
		var center: Vector2 = _random_point_in_cell(around_list[_rng.randi() % around_list.size()])
		var mirror: float = -1.0 if _rng.randf() < 0.5 else 1.0

		var far_from_scenes: bool = true
		for other in _scene_centers:
			if center.distance_to(other) < SCENE_DISTANCE:
				far_from_scenes = false
		if !far_from_scenes:
			continue

		var placements: Array = []
		for member in scene:
			var offset: Vector2 = member[1] * Vector2(mirror, 1)
			var placement: Dictionary = _get_placement(member[0], center + offset, "around", false)
			if placement.is_empty():
				break
			placements.append(placement)
		if placements.size() < scene.size():
			continue

		for placement in placements:
			_add_prop(placement)
		_scene_centers.append(center)

		return


func _place_random(names: Array[String], place: String, cell_list: Array, count: int):
	if names.is_empty() || cell_list.is_empty():
		return

	var placed: int = 0
	var attempts: int = count * ATTEMPTS_PER_PROP
	while placed < count && attempts > 0:
		attempts -= 1
		var prop_name: String = names[_rng.randi() % names.size()]
		var pos: Vector2 = _random_point_in_cell(cell_list[_rng.randi() % cell_list.size()])
		var placement: Dictionary = _get_placement(prop_name, pos, place, true)
		if !placement.is_empty():
			_add_prop(placement)
			placed += 1


# Wall and road props that must be on the map a few times
# (like the torches), before the random ones take the space
func _place_minimums(road_list: Array):
	for prop_name in _props:
		var prop: Dictionary = _props[prop_name]
		var count: int = prop.get("min", 0)
		if prop["place"] == "around":
			continue
		var attempts: int = count * ATTEMPTS_PER_PROP * 4
		while count > 0 && attempts > 0 && !road_list.is_empty():
			attempts -= 1
			var pos: Vector2 = _random_point_in_cell(road_list[_rng.randi() % road_list.size()])
			var placement: Dictionary = _get_placement(prop_name, pos, prop["place"], true)
			if !placement.is_empty():
				_add_prop(placement)
				count -= 1


func _random_point_in_cell(cell: Vector2i) -> Vector2:
	var center: Vector2 = _tile_map.map_to_local(cell)
	var step_x: Vector2 = _tile_map.map_to_local(cell + Vector2i(1, 0)) - center
	var step_y: Vector2 = _tile_map.map_to_local(cell + Vector2i(0, 1)) - center

	return center + step_x * _rng.randf_range(-0.5, 0.5) + step_y * _rng.randf_range(-0.5, 0.5)


# Where and how the prop goes if its base is at pos, or an
# empty dictionary if it doesn't fit there. Loose props
# (check_limits) also keep to their max count and stay away
# from copies of themselves.
func _get_placement(prop_name: String, pos: Vector2, place: String, check_limits: bool) -> Dictionary:
	if !_props.has(prop_name):
		return {}

	var prop: Dictionary = _props[prop_name]
	var texture: Texture2D = prop["texture"]
	var scale: float = prop["size"] * SIZE_SCALE / float(maxi(texture.get_width(), texture.get_height()))
	var size: Vector2 = texture.get_size() * scale
	var raise: float = prop.get("raise", 0.0)
	var rect: Rect2 = Rect2(pos - Vector2(size.x / 2, size.y + raise), size)

	if check_limits:
		var positions: Array = _placed_positions.get(prop_name, [])
		if positions.size() >= prop.get("max", 1000):
			return {}
		for other_pos in positions:
			if pos.distance_to(other_pos) < SAME_PROP_DISTANCE:
				return {}
		for center in _scene_centers:
			if pos.distance_to(center) < SCENE_DISTANCE / 3:
				return {}

	var fits: bool
	match place:
		"road": fits = _fits_road(rect)
		"wall": fits = _fits_wall(pos, size)
		_: fits = _fits_around(rect)
	if !fits:
		return {}
	for other in _placed_rects:
		if other.grow(SPACING).intersects(rect):
			return {}

#	Props hung on a wall face their wall: drawn for a "/" wall
#	(the torch's plate on the left, sticking out to the
#	right), mirrored for "\" walls
	var flip: bool = _rng.randf() < 0.5
	if place == "wall" && raise > 0.0:
		flip = !_wall_is_on_left(pos)

	return {"name": prop_name, "pos": pos, "place": place, "rect": rect, "scale": scale, "flip": flip}


func _add_prop(placement: Dictionary):
	var prop_name: String = placement["name"]
	var prop: Dictionary = _props[prop_name]
	var texture: Texture2D = prop["texture"]
	var scale: float = placement["scale"]
	var raise: float = prop.get("raise", 0.0)
	var place: String = placement["place"]

	_placed_rects.append(placement["rect"])
	var positions: Array = _placed_positions.get(prop_name, [])
	positions.append(placement["pos"])
	_placed_positions[prop_name] = positions

	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2(scale, scale)
	sprite.flip_h = placement["flip"]
	sprite.position = placement["pos"]
	sprite.offset = Vector2(0, -(texture.get_height() / 2.0 + raise / scale))
#	Props lying flat on a wall face, like webs, are slanted
#	with the wall: its edges run at half a pixel up per pixel
#	sideways. Vertical lines stay vertical.
	if place == "wall" && prop.get("flat", false):
		var slant: float = atan(0.5)
		if _wall_is_on_left(placement["pos"]):
			slant = -slant
		sprite.rotation = slant
		sprite.skew = -slant
		sprite.scale = Vector2(scale / cos(slant), scale)
	match place:
#		NOTE: flat road props are always under the creeps
		"road": sprite.z_index = 9
#		NOTE: sorted with the creeps and walls on the road
		"wall": sprite.z_index = 10
#		NOTE: on plateau tops, like towers
		_: sprite.z_index = 20
	add_child(sprite)

	if place != "road" && raise == 0.0:
		_add_shadow(sprite, texture.get_width())
	if prop.has("light"):
		_add_light(sprite, Color(prop["light"]), texture.get_size(), raise / scale)


# Flat clutter: all of it on open road, no wall in front
func _fits_road(rect: Rect2) -> bool:
	for point in _sample_points(rect, 4, 3):
		if !_is_open_road(point):
			return false

	return true


# Standing on open road, with a wall right behind it
# NOTE: the sides are checked a bit lower, walls run at a
# slant, so one side is always closer to the wall
func _fits_wall(pos: Vector2, size: Vector2) -> bool:
	for dx in [-0.4, 0.0, 0.4]:
		var side: float = size.x * dx
		if !_is_open_road(pos + Vector2(side, absf(side) * 0.5 + 2)):
			return false

	for w in range(int(PLATEAU_HEIGHT) + 4, int(PLATEAU_HEIGHT + WALL_FOOT_RANGE), 4):
		if _is_top(pos - Vector2(0, w)):
			return true

	return false


# True if the wall behind pos runs from bottom left to top
# right ("/"), so it's on the left of things hung on it: its
# foot is further away a bit to the right
func _wall_is_on_left(pos: Vector2) -> bool:
	return _get_wall_distance(pos + Vector2(16, 0)) > _get_wall_distance(pos - Vector2(16, 0))


# How far up the nearest plateau top is
func _get_wall_distance(pos: Vector2) -> float:
	for w in range(0, int(PLATEAU_HEIGHT * 2), 2):
		if _is_top(pos - Vector2(0, w)):
			return w

	return PLATEAU_HEIGHT * 2


# All of it on plateau tops which aren't build areas, a bit
# away from the edge
func _fits_around(rect: Rect2) -> bool:
	var grown: Rect2 = rect.grow_individual(10, 0, 10, 24)
	for point in _sample_points(grown, 5, 5):
		var cell: Vector2i = _tile_map.local_to_map(point)
		if !_top_cells.has(cell) || _build_cells.has(cell):
			return false

	return true


func _sample_points(rect: Rect2, columns: int, rows: int) -> Array[Vector2]:
	var points: Array[Vector2] = []
	for i in range(columns):
		for j in range(rows):
			points.append(rect.position + rect.size * Vector2(i / float(columns - 1), j / float(rows - 1)))

	return points


func _is_top(point: Vector2) -> bool:
	return _top_cells.has(_tile_map.local_to_map(point))


# Road ground that isn't hidden by a plateau or a wall
func _is_open_road(point: Vector2) -> bool:
	if !_road_cells.has(_tile_map.local_to_map(point)):
		return false
	for w in range(0, int(PLATEAU_HEIGHT) + 12, 12):
		if _is_top(point - Vector2(0, w)):
			return false

	return true


func _add_shadow(sprite: Sprite2D, width: float):
	if _shadow_texture == null:
		_shadow_texture = _make_radial_texture(Color(0, 0, 0, 0.55))
	var shadow: Sprite2D = Sprite2D.new()
	shadow.texture = _shadow_texture
	shadow.show_behind_parent = true
	shadow.scale = Vector2(width * 0.75, width * 0.3) / _shadow_texture.get_width()
	sprite.add_child(shadow)


func _add_light(sprite: Sprite2D, color: Color, texture_size: Vector2, raise: float):
	if _glow_texture == null:
		_glow_texture = _make_radial_texture(Color(1, 1, 1, 1))
	var glow: Sprite2D = Sprite2D.new()
	glow.texture = _glow_texture
	var material: CanvasItemMaterial = CanvasItemMaterial.new()
	material.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	glow.material = material
	glow.modulate = Color(color.r, color.g, color.b, LIGHT_ALPHA)
	var glow_size: float = maxf(texture_size.x, texture_size.y) * 2.2
	glow.scale = Vector2(glow_size, glow_size * 0.75) / _glow_texture.get_width()
	glow.position = Vector2(0, -texture_size.y * 0.6 - raise)
	sprite.add_child(glow)
	_lights.append([glow, _rng.randf() * TAU])


static func _make_radial_texture(color: Color) -> Texture2D:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, color)
	gradient.set_color(1, Color(color.r, color.g, color.b, 0))
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64

	return texture
