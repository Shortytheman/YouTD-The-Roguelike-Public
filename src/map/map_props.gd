class_name MapProps extends Node2D


# Builds the land around the roads, from the map's theme in
# MapScenery and the props in data/map_props.json:
# - stone near the roads where the towers stand, natural ground
#   further away (painted by MapPainter from the images made
#   here)
# - places laid out by hand on their own clearings, with
#   footpaths between them
# - woods and undergrowth around those, small things on open
#   ground
# - torches spread evenly along every wall, banners and the like
#   halfway between them, webs in the corners
# - small heaps of things on the road, under the creeps
# Props with a "light" get a flickering glow.
#
# Nothing stands on the lanes next to the road, where players
# build, or covers them. Further away the paving fades into
# natural ground. Towers can be built there too in some maps:
# props there turn see-through while placing a tower and make
# way for it once it's built.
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
const LIGHT_ALPHA: float = 0.45
# All props this much bigger than their size in props.json
const SIZE_SCALE: float = 1.4

# What a plateau cell is
enum Zone {
#	The lanes players build on. No props but flat ones.
	STONE,
#	Natural ground
	WILD,
}
# Lanes next to the road, one cell is one tower wide
const STONE_CELLS: int = 2
# How paved the ground is by cells from the road, soft from
# stone to nature
const PAVED_AMOUNTS: Array[float] = [1.0, 1.0, 1.0, 0.78, 0.56, 0.38, 0.22, 0.1]
# Trees only stand this far from the road, and get thicker up to
# the second distance
const WOODS_START: float = 3.0
const WOODS_FULL: float = 9.0
# Props on ground which can be built on, while placing a tower
const BUILDING_ALPHA: float = 0.35
const CLEAR_TIME: float = 0.4
# Props are placed this far outside of what the camera shows
const VIEW_MARGIN: float = 450.0

# One place per this many cells of natural ground
const CELLS_PER_PLACE: int = 190
const MAX_PLACES: int = 14
const PLACE_CANDIDATES: int = 260
const PLACE_DISTANCE: float = 1350.0
const PLACE_MIN_DISTANCE: float = 1150.0
# So many places of one kind in a map, each layout as often as
# the map's list has it
const MAX_OF_KIND: int = 3
# Small things of a place which are sometimes missing. All the
# rest has to be there, half a pair looks like a mistake.
const MISSING_CHANCE: float = 0.3
const LOOSE: Array[String] = ["cobblestones", "rubble", "bones", "grass_tuft", "ferns", "bush", "weeds", "mushrooms_small", "flowers", "barrel", "crates", "grain_sack", "broken_wheel", "helmet", "arrows", "broken_sword", "broken_shield", "thorn_bush", "stump"]
# Turned to the middle of their place
const FACING: Array[String] = ["gargoyle"]
# Footpaths join places closer than this
const PATH_MAX_LENGTH: float = 4200.0
# Texels of the bare ground image per cell
const DIRT_SCALE: int = 4

const TORCH: String = "torch"
const BANNER: String = "banner"
# From a torch, in cells
const BANNER_DISTANCE: float = 1.0
# One torch in so many has banners
const BANNER_TORCHES: int = 3
# Between two torches
const BARE_CHANCE: float = 0.4
const WEBS: Array[String] = ["cobweb_spider", "web_strands"]
# Cells of wall per torch
const CELLS_PER_TORCH: float = 6.5
# Nothing hangs closer than this to the end of a wall, in cells
const WALL_END_MARGIN: float = 0.7
const ROAD_CELLS_PER_HEAP: int = 45
const SWAYING: Array[String] = ["dark_tree", "dead_tree", "leafy_tree", "autumn_tree", "pine_tall", "pine_small", "bush", "ferns", "thorn_bush", "weeds", "grass_tuft", "flowers", "reeds"]
# Trees take much less ground than their crowns are wide
const TREES: Array[String] = ["dark_tree", "dead_tree", "leafy_tree", "autumn_tree", "pine_tall", "pine_small"]
# Green things that take the color of dead land
const PLANTS: Array[String] = ["bush", "grass_tuft", "boulder", "ferns", "thorn_bush", "weeds"]
# A shadow for each prop in the shape of its base, all in one
# picture. Made by tools/map_art/make_shadows.py.
const SHADOWS_TEXTURE: Texture2D = preload("res://art/map/shadows/props.png")
const SHADOWS_PATH: String = "res://data/map_prop_shadows.json"
# How far from the foot of a wall the lowest point of a prop is,
# part of the width of its base. Enough for all of the base to be
# in front of the wall, which runs at an angle.
const WALL_DISTANCE: float = 0.58
# Nothing stands on the portal's ring
const PORTAL_DISTANCE: float = 500.0
const LAMP: String = "lamp_post"
const LAMP_DISTANCE: float = 900.0
const SWAY_SHADER: Shader = preload("res://src/map/map_sway.gdshader")

var _tile_map: TileMap
var _theme: Dictionary = {}
var _top_cells: Dictionary = {}
var _road_cells: Dictionary = {}
var _build_cells: Dictionary = {}
# Plateau cell -> Zone, and -> cells to the nearest road
var _zones: Dictionary = {}
var _road_distance: Dictionary = {}
# Natural ground in and around the camera's area
var _land: Array[Vector2i] = []
var _view: Rect2
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
# Feet of the placed props by grid square: [pos, radius]
var _feet: Dictionary = {}
var _wall_rects: Array[Rect2] = []
var _lamps: Array[Vector2] = []
# Areas on screen of places and lamps, nothing grows in front of
# them: [rect, y of the feet]
var _keep_visible: Array = []
# [name, center] of each place
var _places: Array = []
var _props: Dictionary = {}
# See SHADOWS_PATH
var _prop_shadows: Dictionary = {}
var _lights: Array = []
var _time: float = 0.0
var _dirt: Image
var _dirt_origin: Vector2i

var _wild_layer: Node2D
# Props in the way of a tower far from the road
var _build_layer: Node2D
var _shadows: PropShadows
var _sway_material: ShaderMaterial

static var _shadow_texture: Texture2D = null
static var _glow_texture: Texture2D = null


# All shadows of the plateau tops in one node, two pictures in
# all
class PropShadows extends Node2D:
	var texture: Texture2D
#	Sprite -> its shadow's Rect2
	var rects: Dictionary = {}
#	Sprite -> [part of SHADOWS_TEXTURE, middle, scale]
	var bases: Dictionary = {}

	func _draw():
		for sprite in rects:
			draw_texture_rect(texture, rects[sprite], false)
		for sprite in bases:
			var base: Array = bases[sprite]
			var size: Vector2 = base[0].size
			draw_set_transform(base[1], 0, base[2])
			draw_texture_rect_region(SHADOWS_TEXTURE, Rect2(-size / 2, size), base[0])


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


#########################
###       Public      ###
#########################

# Shows the ground behind the props while placing a tower
func set_building(value: bool):
	var tween: Tween = create_tween()
	tween.tween_property(_build_layer, "modulate:a", BUILDING_ALPHA if value else 1.0, 0.2)


# Removes the props where a tower now stands, and those in front
# of it. pos is the middle of the tower's tile.
func clear_for_tower(pos: Vector2):
	var tower_rect: Rect2 = Rect2(pos - Vector2(100, 190), Vector2(200, 230))
	for sprite in _build_layer.get_children():
		if sprite.has_meta("cleared"):
			continue
		var is_on_tile: bool = _ground_distance(sprite.position, pos) < 150.0 + sprite.get_meta("foot")
		var is_in_front: bool = sprite.position.y > pos.y && tower_rect.intersects(sprite.get_transform() * sprite.get_rect())
		if !is_on_tile && !is_in_front:
			continue
		sprite.set_meta("cleared", true)
		_shadows.rects.erase(sprite)
		_shadows.bases.erase(sprite)
		_shadows.queue_redraw()
		_lights = _lights.filter(func(light: Array) -> bool: return light[0].get_parent() != sprite)
		var tween: Tween = sprite.create_tween()
		tween.tween_property(sprite, "modulate:a", 0.0, CLEAR_TIME)
		tween.tween_callback(sprite.queue_free)


#########################
###   Ground and cells  #
#########################

func _place_all(map: Node2D, tile_map: TileMap, area_rect: Rect2):
	_tile_map = tile_map
	_rng.seed = SEED + Globals.get_map_index() * 7919
	_view = area_rect.grow(VIEW_MARGIN)
	_theme = MapScenery.get_theme()
	_load_props()
	_make_layers()

	for cell in tile_map.get_used_cells(MapPainter.LAYER_PLATEAU):
		_top_cells[cell] = true
	for cell in tile_map.get_used_cells(MapPainter.LAYER_ROAD):
		_road_cells[cell] = true
	_find_build_cells(map)
	_find_zones()

	_make_dirt_image()
	_place_places(area_rect)
	_draw_footpaths()
	_grow_land()
	_place_on_stone(area_rect)
	_dress_walls(area_rect)
	_place_road_heaps(area_rect)
	_paint_ground(map)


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


func _make_layers():
#	NOTE: on plateau tops, like towers. The shadows are just
#	below, so no shadow falls on another prop.
	_prop_shadows = JSON.parse_string(FileAccess.get_file_as_string(SHADOWS_PATH))
	_shadows = PropShadows.new()
	if _shadow_texture == null:
		_shadow_texture = _make_radial_texture(Color(0, 0, 0, 0.6))
	_shadows.texture = _shadow_texture
	_shadows.z_index = 19
	add_child(_shadows)
	_wild_layer = Node2D.new()
	_wild_layer.y_sort_enabled = true
	add_child(_wild_layer)
	_build_layer = Node2D.new()
	_build_layer.y_sort_enabled = true
	add_child(_build_layer)
	_sway_material = ShaderMaterial.new()
	_sway_material.shader = SWAY_SHADER


func _find_build_cells(map: Node2D):
	var areas: Array = map.find_children("*", "BuildableArea", true, false)
	for cell in _top_cells:
		var center: Vector2 = _tile_map.map_to_local(cell)
		for area in areas:
			var area_layer: TileMapLayer = area as TileMapLayer
			for offset in [Vector2.ZERO, Vector2(64, 0), Vector2(-64, 0), Vector2(0, 32), Vector2(0, -32)]:
				var global_pos: Vector2 = _tile_map.to_global(center + offset)
				if area_layer.get_cell_source_id(area_layer.local_to_map(area_layer.to_local(global_pos))) != -1:
					_build_cells[cell] = true


func _find_zones():
#	Cells to the nearest road, spreading out from the roads
	var current: Array[Vector2i] = []
	for cell in _road_cells:
		if !_top_cells.has(cell):
			current.append(cell)
#	The classic maps have no road tiles behind walls: open cells
#	next to the road count as road
	var seen: Dictionary = {}
	for i in range(2):
		for cell in current.duplicate():
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var other: Vector2i = cell + Vector2i(dx, dy)
					if !_top_cells.has(other) && !_road_cells.has(other) && !seen.has(other):
						seen[other] = true
						current.append(other)
	var distance: int = 0
	while !current.is_empty():
		distance += 1
		var next: Array[Vector2i] = []
		for cell in current:
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var other: Vector2i = cell + Vector2i(dx, dy)
					if _top_cells.has(other) && !_road_distance.has(other):
						_road_distance[other] = distance
						next.append(other)
		current = next

	for cell in _top_cells:
		var road_distance: int = _road_distance.get(cell, 1000)
		var zone: Zone = Zone.STONE if road_distance <= STONE_CELLS else Zone.WILD
		_zones[cell] = zone
		if zone == Zone.WILD && _view.has_point(_tile_map.map_to_local(cell)):
			_land.append(cell)
	_land.sort()


func _make_dirt_image():
	var used: Rect2i = _tile_map.get_used_rect().grow(MapPainter.MARGIN)
	_dirt_origin = used.position
	_dirt = Image.create(used.size.x * DIRT_SCALE, used.size.y * DIRT_SCALE, false, Image.FORMAT_L8)


# Pixel of the bare ground image at a position
func _to_dirt_pixel(pos: Vector2) -> Vector2:
	return (_to_cell(pos) - Vector2(_dirt_origin) + Vector2(0.5, 0.5)) * DIRT_SCALE


# Position to cells with fractions, cell centers are whole
func _to_cell(pos: Vector2) -> Vector2:
	var local: Vector2 = pos - _tile_map.map_to_local(Vector2i.ZERO)

	return Vector2(local.x / 256.0 + local.y / 128.0, local.y / 128.0 - local.x / 256.0)


func _from_cell(cell: Vector2) -> Vector2:
	return _tile_map.map_to_local(Vector2i.ZERO) + Vector2((cell.x - cell.y) * 128.0, (cell.x + cell.y) * 64.0)


# A soft round spot of bare ground, radius in cells
func _stamp_dirt(pos: Vector2, radius: float, strength: float):
	var center: Vector2 = _to_dirt_pixel(pos)
	var reach: float = radius * DIRT_SCALE
	for x in range(maxi(0, int(center.x - reach)), mini(_dirt.get_width(), int(center.x + reach) + 2)):
		for y in range(maxi(0, int(center.y - reach)), mini(_dirt.get_height(), int(center.y + reach) + 2)):
			var amount: float = strength * smoothstep(1.0, 0.45, Vector2(x + 0.5, y + 0.5).distance_to(center) / reach)
			if amount > _dirt.get_pixel(x, y).r:
				_dirt.set_pixel(x, y, Color(amount, amount, amount))


func _get_dirt(pos: Vector2) -> float:
	var pixel: Vector2i = Vector2i(_to_dirt_pixel(pos))
	if !Rect2i(Vector2i.ZERO, _dirt.get_size()).has_point(pixel):
		return 0.0

	return _dirt.get_pixelv(pixel).r


# Soft from cell to cell, like it's painted
func _get_paved_amount(pos: Vector2) -> float:
	var cell: Vector2 = _to_cell(pos)
	var base: Vector2 = cell.floor()
	var part: Vector2 = cell - base
	var amounts: Array[float] = []
	for offset in [Vector2.ZERO, Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
		var distance: int = _road_distance.get(Vector2i(base + offset), 1000)
		amounts.append(PAVED_AMOUNTS[distance] if distance < PAVED_AMOUNTS.size() else 0.0)

	return lerpf(lerpf(amounts[0], amounts[1], part.x), lerpf(amounts[2], amounts[3], part.x), part.y)


# Tells the painter where the ground is paved, wild or bare
func _paint_ground(map: Node2D):
	var painter: Node2D = map.get_node_or_null("MapPainter")
	if painter == null:
		return

	var used: Rect2i = _tile_map.get_used_rect().grow(MapPainter.MARGIN)
	var stone: Image = Image.create(used.size.x, used.size.y, false, Image.FORMAT_L8)
	for cell in _zones:
		var distance: int = _road_distance.get(cell, 1000)
		var amount: float = PAVED_AMOUNTS[distance] if distance < PAVED_AMOUNTS.size() else 0.0
		stone.set_pixelv(cell - used.position, Color(amount, amount, amount))
#	The roads count as paved, so the ground doesn't turn wild
#	towards them
	for cell in _road_cells:
		if !_top_cells.has(cell):
			stone.set_pixelv(cell - used.position, Color.WHITE)

	var material: ShaderMaterial = painter.material
	material.set_shader_parameter("has_zones", true)
	material.set_shader_parameter("stone_map", ImageTexture.create_from_image(stone))
	material.set_shader_parameter("dirt_map", ImageTexture.create_from_image(_dirt))
	var tint: Color = _theme["tint"]
	material.set_shader_parameter("wild_tint", Vector3(tint.r, tint.g, tint.b))
	material.set_shader_parameter("wild_saturation", _theme["saturation"])


#########################
###       Places      ###
#########################

func _place_places(area_rect: Rect2):
	if _land.is_empty():
		return

	var visible: Rect2 = area_rect.grow(-120)
	var count: int = clampi(_land.size() / CELLS_PER_PLACE, 2, MAX_PLACES)
	var names: Array = _theme["places"]
	var distance: float = PLACE_DISTANCE
	var index: int = 0
	var failed: int = 0
	while _places.size() < count && failed < names.size() * 2:
		var place_name: String = names[index % names.size()]
		var kind: String = MapScenery.get_kind(place_name)
		var layout_count: int = _places.filter(func(place: Array) -> bool: return place[0] == place_name).size()
		var kind_count: int = _places.filter(func(place: Array) -> bool: return MapScenery.get_kind(place[0]) == kind).size()
		if kind_count < MAX_OF_KIND && layout_count < names.count(place_name) && _place_place(place_name, visible, distance):
			failed = 0
		else:
			failed += 1
#			Closer together before giving up
			if failed == names.size():
				distance = PLACE_MIN_DISTANCE
		index += 1


# Finds the best of many random spots for a place: near the
# road, where players look
func _place_place(place_name: String, visible: Rect2, distance: float) -> bool:
	var place: Dictionary = MapScenery.PLACES[place_name]
	var clearing: float = place["clearing"]
	var best: Dictionary = {}
	var best_score: float = -INF
	for i in range(PLACE_CANDIDATES):
		var cell: Vector2i = _land[_rng.randi() % _land.size()]
		var center: Vector2 = _tile_map.map_to_local(cell)
		var mirror: float = -1.0 if _rng.randf() < 0.5 else 1.0
		if !visible.has_point(center) || _road_distance.get(cell, 0) < STONE_CELLS + 3:
			continue
		var closest: float = INF
		var same_closest: float = INF
		for other in _places:
			var other_distance: float = _ground_distance(center, other[1])
			closest = minf(closest, other_distance)
			if MapScenery.get_kind(other[0]) == MapScenery.get_kind(place_name):
				same_closest = minf(same_closest, other_distance)
		if closest < distance || same_closest < distance * 2.0:
			continue
		var score: float = -absf(_road_distance.get(cell, 0) - 7.0) * 0.6 + _rng.randf() * 1.5
		if score <= best_score:
			continue
		var placements: Array = _fit_place(place, center, mirror)
		if placements.is_empty():
			continue
		best = {"center": center, "placements": placements}
		best_score = score
	if best.is_empty():
		return false

	var center: Vector2 = best["center"]
	_places.append([place_name, center])
	for placement in best["placements"]:
		_add_prop(placement)
#		No tree right behind another one, they'd look like one
		var feet_y: float = -INF if TREES.has(placement["name"]) else placement["pos"].y
		_keep_visible.append([placement["rect"], feet_y])
		if clearing > 0 && !TREES.has(placement["name"]):
			_stamp_dirt(placement["pos"], 0.75, 0.75)
	_stamp_dirt(center + Vector2(0, 10), clearing, 1.0)
	if place.has("fireflies"):
		_add_fireflies(center, Color(place["fireflies"]))

	return true


# The place's props around center, or empty if it doesn't fit
func _fit_place(place: Dictionary, center: Vector2, mirror: float) -> Array:
	var placements: Array = []
	var members: Array = place["props"]
	for i in range(members.size()):
		var member: Array = members[i]
		var prop_name: String = _get_theme_plant(member[0])
		if !_props.has(prop_name):
			continue
		var is_loose: bool = LOOSE.has(prop_name)
		if i >= MapScenery.ESSENTIAL_COUNT && is_loose && _rng.randf() < MISSING_CHANCE:
			continue
		var pos: Vector2 = center + Vector2(member[1] * mirror + _rng.randf_range(-12, 12), member[2] + _rng.randf_range(-6, 6))
		var placement: Dictionary = _get_land_placement(prop_name, pos, member[3] if member.size() > 3 else 1.0)
		if !placement.is_empty() && _is_free(pos, _get_foot(placement) * 0.6):
			placement["flip"] = mirror < 0 if !FACING.has(prop_name) else pos.x < center.x
			placements.append(placement)
		elif !is_loose:
			return []

	return placements


# Trees and bushes of a place are of a kind that grows in this
# map
func _get_theme_plant(prop_name: String) -> String:
	if ["leafy_tree", "autumn_tree", "pine_small"].has(prop_name) && !_theme["trees"].has(prop_name):
		return _theme["trees"][0]
	if prop_name == "bush" && !_theme["bushes"].has(prop_name):
		return "thorn_bush"

	return prop_name


# Footpaths from place to place: each place is joined to the
# nearest one that is joined already. They stay on natural
# ground.
func _draw_footpaths():
	if _places.is_empty():
		return

	var joined: Array[Vector2] = [_places[0][1]]
	var left: Array[Vector2] = []
	for i in range(1, _places.size()):
		left.append(_places[i][1])
	while !left.is_empty():
		var best: Array = []
		var best_length: float = INF
		for from in joined:
			for to in left:
				var length: float = _ground_distance(from, to)
				if length < best_length:
					best = [from, to]
					best_length = length
		joined.append(best[1])
		left.erase(best[1])
		if best_length < PATH_MAX_LENGTH:
			_draw_footpath(best[0], best[1])

#	And from each place towards the paved ground, where the
#	garrison comes from
	for place in _places:
		var best_cell: Vector2i
		var best_length: float = PATH_MAX_LENGTH
		for cell in _road_distance:
			if _zones[cell] == Zone.STONE && _road_distance[cell] >= STONE_CELLS:
				var length: float = _ground_distance(place[1], _tile_map.map_to_local(cell))
				if length < best_length:
					best_length = length
					best_cell = cell
		if best_length < PATH_MAX_LENGTH:
			_draw_footpath(place[1], _tile_map.map_to_local(best_cell))
			if MapScenery.LAMP_PLACES.has(MapScenery.get_kind(place[0])):
				_place_lamp(place[1], _tile_map.map_to_local(best_cell))


# A lamp by the way to a place, outside of it and covering
# nothing
func _place_lamp(place_pos: Vector2, road_pos: Vector2):
	if !_props.has(LAMP):
		return
	var from: Vector2 = _to_cell(road_pos)
	var to: Vector2 = _to_cell(place_pos)
	var along: Vector2 = (to - from).normalized()
	for step in [1.6, 2.2, 1.1, 2.8]:
		for side in [1.0, -1.0]:
			var spot: Vector2 = _from_cell(from + along * step + along.orthogonal() * side * 0.75)
			var lamp: Dictionary = _get_land_placement(LAMP, spot, 1.0)
			if lamp.is_empty() || !_is_free(spot, 60.0) || _lamps.any(func(other: Vector2) -> bool: return _ground_distance(other, spot) < LAMP_DISTANCE):
				continue
			var rect: Rect2 = lamp["rect"].grow(12)
			if _keep_visible.any(func(other: Array) -> bool: return rect.intersects(other[0])):
				continue
#			The lantern hangs over the way
			lamp["flip"] = place_pos.x > spot.x
			_add_prop(lamp)
			_keep_visible.append([lamp["rect"].grow(6), spot.y - 400.0])
			return


func _draw_footpath(from: Vector2, to: Vector2):
	var a: Vector2 = _to_cell(from)
	var b: Vector2 = _to_cell(to)
	var length: float = a.distance_to(b)
	var side: Vector2 = (b - a).orthogonal().normalized()
	var bend: float = _rng.randf_range(-0.16, 0.16) * length
	var phase: float = _rng.randf() * TAU
	var steps: int = ceili(length * 2.5)
	for i in range(steps + 1):
		var t: float = i / float(steps)
		var offset: float = bend * sin(t * PI) + 0.35 * sin(t * length * 0.9 + phase) * sin(t * PI)
		var pos: Vector2 = _from_cell(a.lerp(b, t) + side * offset)
		var cell: Vector2i = _tile_map.local_to_map(pos)
		if _zones.get(cell, Zone.STONE) != Zone.STONE:
#			Uneven, and fading out towards the paving
			var paved: float = _get_paved_amount(pos)
			var width: float = 0.62 * (1.0 + 0.3 * sin(t * length * 1.7 + phase * 3.0)) * lerpf(1.0, 0.6, smoothstep(0.3, 0.9, paved))
			_stamp_dirt(pos, width, 0.72 * smoothstep(0.95, 0.35, paved))


#########################
###  Woods and ground  ##
#########################

# Trees in clumps, thicker further from the road, bushes under
# and around them, small things in the open
func _grow_land():
	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.seed = _rng.randi()
	noise.frequency = 0.09
	noise.fractal_octaves = 2
	var patches: FastNoiseLite = FastNoiseLite.new()
	patches.seed = _rng.randi()
	patches.frequency = 0.11
	var groves: FastNoiseLite = FastNoiseLite.new()
	groves.seed = _rng.randi()
	groves.frequency = 0.045
	var woods: float = _theme["woods"]
	for cell in _land:
		var distance: int = _road_distance.get(cell, 20)
		var density: float = noise.get_noise_2d(cell.x, cell.y) * 1.3 + 0.5
		density += woods - 0.5
		density += clampf((distance - 8) * 0.03, -0.1, 0.25)
		var woods_amount: float = smoothstep(WOODS_START, WOODS_FULL, distance)

		var pos: Vector2 = _random_point_in_cell(cell)
		if density > 0.5 && _rng.randf() < 0.85 * woods_amount:
#			Mostly one kind of tree per grove
			var trees: Array = _theme["trees"]
			var grove: int = int(absf(groves.get_noise_2d(cell.x, cell.y)) * 2.5 * trees.size()) % trees.size()
			_grow([trees[grove]] if _rng.randf() < 0.8 else trees, pos, 0.8, 1.2)
		if density > 0.36 && _rng.randf() < 0.5 * lerpf(0.4, 1.0, woods_amount):
			_grow(_theme["bushes"], _random_point_in_cell(cell), 0.7, 1.05)
#		Small things in patches of one kind, empty ground between
		if _rng.randf() < smoothstep(0.16, 0.42, patches.get_noise_2d(cell.x, cell.y)) * 0.9:
			var kinds: Array = _theme["details"]
			var kind: int = int(absf(patches.get_noise_2d(cell.x * 0.35 + 500.0, cell.y * 0.35)) * 3.0 * kinds.size()) % kinds.size()
			_grow([kinds[kind], kinds[kind], kinds[_rng.randi() % kinds.size()]], _random_point_in_cell(cell), 0.8, 1.15)


func _grow(names: Array, pos: Vector2, scale_min: float, scale_max: float):
	var prop_name: String = names[_rng.randi() % names.size()]
	if !_props.has(prop_name) || _get_dirt(pos) > 0.25:
		return
	var placement: Dictionary = _get_land_placement(prop_name, pos, _rng.randf_range(scale_min, scale_max))
	if placement.is_empty() || !_is_free(pos, _get_foot(placement)):
		return
#	Not in front of places or lamps, and only trees right behind
	var is_tree: bool = TREES.has(prop_name)
	for other in _keep_visible:
		var is_behind: bool = pos.y < other[1] - 50.0 && is_tree
		if !is_behind && other[0].grow(-8).intersects(placement["rect"]):
			return
	placement["flip"] = _rng.randf() < 0.5
	var shade: float = _rng.randf_range(0.82, 1.0)
	placement["tint"] = Color(shade, shade, shade)
	_add_prop(placement)


# Weeds and loose stones here and there on the paved ground,
# in small groups, flat enough to stand towers on
func _place_on_stone(area_rect: Rect2):
	var cells: Array = []
	for cell in _road_distance:
		if _zones[cell] != Zone.WILD && area_rect.has_point(_tile_map.map_to_local(cell)):
			cells.append(cell)
	cells.sort()
	for i in range(cells.size() / 26):
		var middle: Vector2 = _tile_map.map_to_local(cells[_rng.randi() % cells.size()])
		for j in range(_rng.randi_range(1, 3)):
			var prop_name: String = ["weeds", "grass_tuft", "cobblestones", "grass_tuft"][_rng.randi() % 4]
			var pos: Vector2 = middle + Vector2(_rng.randf_range(-90, 90), _rng.randf_range(-45, 45))
			var cell: Vector2i = _tile_map.local_to_map(pos)
			var above: Vector2i = _tile_map.local_to_map(pos - Vector2(0, 70))
			if _zones.get(cell, Zone.WILD) == Zone.WILD || !_top_cells.has(above) || !_top_cells.has(_tile_map.local_to_map(pos + Vector2(0, 30))):
				continue
			var placement: Dictionary = _make_placement(prop_name, pos, 0.75)
			placement["layer"] = "stone"
			placement["flip"] = _rng.randf() < 0.5
			_add_prop(placement)


func _random_point_in_cell(cell: Vector2i) -> Vector2:
	return _from_cell(Vector2(cell) + Vector2(_rng.randf_range(-0.5, 0.5), _rng.randf_range(-0.5, 0.5)))


# Distance on the ground, in pixels sideways on screen
func _ground_distance(a: Vector2, b: Vector2) -> float:
	return Vector2(a.x - b.x, (a.y - b.y) * 2.0).length()


func _make_placement(prop_name: String, pos: Vector2, size_factor: float) -> Dictionary:
	var prop: Dictionary = _props[prop_name]
	var texture: Texture2D = prop["texture"]
	var scale: float = prop["size"] * SIZE_SCALE * size_factor / float(maxi(texture.get_width(), texture.get_height()))
	var size: Vector2 = texture.get_size() * scale
	var raise: float = prop.get("raise", 0.0)
	if prop.has("hang_top"):
		raise = maxf(prop["hang_top"] - size.y, 4.0)
	var rect: Rect2 = Rect2(pos - Vector2(size.x / 2, size.y + raise), size)

	return {"name": prop_name, "pos": pos, "layer": "land", "rect": rect, "raise": raise, "scale": scale, "flip": false}


# A prop standing on natural ground, or empty if some of it
# would cover the lanes next to a road, or a road
func _get_land_placement(prop_name: String, pos: Vector2, size_factor: float) -> Dictionary:
	var placement: Dictionary = _make_placement(prop_name, pos, size_factor)
	var rect: Rect2 = placement["rect"].grow_individual(6, 6, 6, 16)
	var rows: int = ceili(rect.size.y / 30.0) + 1
	var columns: int = ceili(rect.size.x / 60.0) + 1
	for i in range(columns):
		for j in range(rows):
			var point: Vector2 = rect.position + rect.size * Vector2(i / float(columns - 1), j / float(rows - 1))
			if _zones.get(_tile_map.local_to_map(point), Zone.STONE) != Zone.WILD:
				return {}

	return placement


# How much ground the prop takes, a radius
func _get_foot(placement: Dictionary) -> float:
	var foot: float = placement["rect"].size.x * 0.42
#	The trunk of a tree is much smaller than its crown
	if TREES.has(placement["name"]):
		foot *= 0.62

	return foot


func _is_free(pos: Vector2, radius: float) -> bool:
	var square: Vector2i = Vector2i((pos / 256.0).floor())
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			for foot in _feet.get(square + Vector2i(dx, dy), []):
				if _ground_distance(pos, foot[0]) < radius + foot[1]:
					return false

	return true


#########################
###   Walls and road  ###
#########################

# Every straight stretch of wall we can see the face of, as
# [start, step, cells, is_left, has corner at start]: its foot
# runs from start, one step per cell. "Left" walls run "/" on
# screen (road on their right), the others "\". Also the outer
# edges of the map, nothing fits on those.
func _find_walls() -> Array:
	var walls: Array = []
	for is_left in [true, false]:
		var out: Vector2i = Vector2i(1, 0) if is_left else Vector2i(0, 1)
		var along: Vector2i = Vector2i(0, 1) if is_left else Vector2i(1, 0)
		var has_face: Callable = func(cell: Vector2i) -> bool:
			return _top_cells.has(cell) && !_top_cells.has(cell + out)
		var cells: Array = _top_cells.keys().filter(has_face)
		cells.sort()
		for cell in cells:
			if has_face.call(cell - along):
				continue
			var length: int = 1
			while has_face.call(cell + along * length):
				length += 1
			var center: Vector2 = _tile_map.map_to_local(cell)
			var start: Vector2 = center + Vector2(128.0 if is_left else -128.0, PLATEAU_HEIGHT)
			var step: Vector2 = Vector2(-128, 64) if is_left else Vector2(128, 64)
			var has_corner: bool = _top_cells.has(cell - along + out)
			walls.append([start, step, length, is_left, has_corner])

	return walls


func _dress_walls(area_rect: Rect2):
	var hanging: Array = []
	var standing: Array = []
	for prop_name in _theme["wall"]:
		if WEBS.has(prop_name) || !_props.has(prop_name):
			continue
		if _is_hanging(prop_name):
			hanging.append(prop_name)
		else:
			standing.append(prop_name)
	var web_chance: float = 0.75 if _theme["wall"].has(WEBS[0]) else 0.3

	var hang_index: int = 0
	var corner_webs: Dictionary = {}
	for wall in _find_walls():
		var length: float = wall[2]
#		Torches evenly along the wall
		var torch_count: int = maxi(1, roundi(length / CELLS_PER_TORCH)) if length >= 2.0 else 0
		for i in range(torch_count):
			_add_to_wall(TORCH, wall, length * (i + 0.5) / torch_count, area_rect)
#		One kind of thing per wall, in groups: banners on both
#		sides of a torch, ivy and chains between torches. Some
#		stretches stay bare.
		if !hanging.is_empty() && torch_count >= 1 && length >= 4.0:
			var prop_name: String = hanging[hang_index % hanging.size()]
			hang_index += 1
			var gap: float = length / torch_count
			if prop_name == BANNER:
				for i in range(_rng.randi() % mini(torch_count, BANNER_TORCHES), torch_count, BANNER_TORCHES):
					for side in [-1.0, 1.0]:
						_add_to_wall(prop_name, wall, gap * (i + 0.5) + side * BANNER_DISTANCE, area_rect)
			else:
				for i in range(1, torch_count):
					if _rng.randf() < BARE_CHANCE:
						continue
					var group: int = _rng.randi_range(2, 3)
					for j in range(group):
						_add_to_wall(prop_name, wall, gap * i + (j - (group - 1) / 2.0) * (0.55 if prop_name == "ivy" else 0.85), area_rect, _rng.randf_range(0.55, 1.0))
#		Webs only where two walls meet
#		(both walls get the same)
		if wall[4]:
			if !corner_webs.has(wall[0]):
				corner_webs[wall[0]] = "" if _rng.randf() > web_chance else (WEBS[0] if _rng.randf() < 0.4 else WEBS[1])
			if corner_webs[wall[0]] == WEBS[0]:
				_add_corner_web(wall, area_rect)
			elif corner_webs[wall[0]] != "":
				_add_to_wall(WEBS[1], wall, 0.42, area_rect)
#		Small heaps at the foot of the wall: next to a corner or
#		a torch, not just anywhere
		if standing.is_empty() || length < 3.0:
			continue
		var spots: Array[float] = []
		if wall[4]:
			spots.append(1.1)
		for i in range(torch_count):
			spots.append(length * (i + 0.5) / torch_count + 0.75)
		for spot in spots:
			if _rng.randf() > 0.5:
				continue
			var along: float = spot
			for i in range(_rng.randi_range(1, 3)):
				_add_to_wall(standing[_rng.randi() % standing.size()], wall, along, area_rect, _rng.randf_range(0.8, 1.0))
				along += _rng.randf_range(0.42, 0.6)


# Hangs a prop on a wall or stands it at its foot, along cells
# from the wall's start. Skipped where it doesn't fit.
func _add_to_wall(prop_name: String, wall: Array, along: float, area_rect: Rect2, size_factor: float = 1.0):
	if !_props.has(prop_name):
		return
	var is_web: bool = WEBS.has(prop_name)
	if !is_web && (along < WALL_END_MARGIN || along > wall[2] - WALL_END_MARGIN):
		return
	var is_hanging: bool = _is_hanging(prop_name)
	var pos: Vector2 = wall[0] + wall[1] * along + Vector2(0, 8)
	if !is_hanging:
		pos.y += _get_base_width(prop_name, size_factor) * WALL_DISTANCE
	if !area_rect.has_point(pos) || !_is_open_road(pos + Vector2(0, 4)):
		return
	if !is_hanging && _get_path_ends().any(func(end: Vector2) -> bool: return _ground_distance(pos, end) < PORTAL_DISTANCE):
		return

	var placement: Dictionary = _make_placement(prop_name, pos, size_factor)
	var rect: Rect2 = placement["rect"]
	for other in _wall_rects:
#		Ivy may hang over ivy
		var overlap: float = minf(34.0, minf(other.size.x, other.size.y) * 0.45) if prop_name == "ivy" else 8.0
		if other.grow(-overlap).intersects(rect):
			return
	_wall_rects.append(rect)
	placement["layer"] = "wall"
	if prop_name == "chains":
#		Dark iron on a dark wall
		placement["tint"] = Color(1.7, 1.7, 1.8)
	elif prop_name == "ivy":
		placement["tint"] = Color(0.78, 0.82, 0.8)
	placement["is_left"] = wall[3]
#	Props hung on a wall face their wall: drawn for a "/" wall
#	(the torch's plate on the left, sticking out to the
#	right), mirrored for "\" walls
	placement["flip"] = !wall[3] if is_hanging else _rng.randf() < 0.5
	if _props[prop_name].has("art_slant"):
		placement["flip"] = wall[3]
	_add_prop(placement)


# A big web across a corner, half of it on each wall
func _add_corner_web(wall: Array, area_rect: Rect2):
	if !_props.has(WEBS[0]) || !area_rect.has_point(wall[0]):
		return
	var texture: Texture2D = _props[WEBS[0]]["texture"]
	var size: Vector2 = texture.get_size()
	var is_left: bool = wall[3]
	var slant: float = -atan(0.5) if is_left else atan(0.5)
	var scale: float = 112.0 / size.y
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.region_enabled = true
	sprite.region_rect = Rect2(0 if is_left else size.x / 2, 0, size.x / 2, size.y)
	sprite.position = wall[0] + Vector2(0, 8)
	sprite.offset = Vector2(size.x * (-0.25 if is_left else 0.25), -size.y / 2 - 14 / scale)
	sprite.rotation = slant
	sprite.skew = -slant
	sprite.scale = Vector2(scale / cos(slant), scale)
	sprite.z_index = 10
	add_child(sprite)
	_wall_rects.append(Rect2(wall[0] + Vector2(-60 if is_left else 0, -120), Vector2(60, 150)))


# How wide the prop is where it stands on the ground
func _get_base_width(prop_name: String, size_factor: float) -> float:
	var placement: Dictionary = _make_placement(prop_name, Vector2.ZERO, size_factor)
	if !_prop_shadows.has(prop_name):
		return placement["rect"].size.x
	var base: Array = _prop_shadows[prop_name]["base"]

	return (base[1] - base[0]) * placement["scale"]


func _is_hanging(prop_name: String) -> bool:
	return _props[prop_name].has("raise") || _props[prop_name].has("hang_top")


# Two or three things that belong together, lying on the road
func _place_road_heaps(area_rect: Rect2):
	var cells: Array = []
	for cell in _road_cells:
		if !_top_cells.has(cell) && area_rect.has_point(_tile_map.map_to_local(cell)):
			cells.append(cell)
	cells.sort()
	var names: Array = _theme["road"]
	var keep_free: Array[Vector2] = _get_path_ends()
	var middles: Array[Vector2] = []
	for i in range(cells.size() / ROAD_CELLS_PER_HEAP * 3):
		if middles.size() >= cells.size() / ROAD_CELLS_PER_HEAP:
			break
		var middle: Vector2 = _random_point_in_cell(cells[_rng.randi() % cells.size()])
		if keep_free.any(func(other: Vector2) -> bool: return _ground_distance(middle, other) < 620):
			continue
		if middles.any(func(other: Vector2) -> bool: return _ground_distance(middle, other) < 650):
			continue
		var placed: bool = false
		for j in range(_rng.randi_range(1, 3)):
			var prop_name: String = names[_rng.randi() % names.size()]
			var pos: Vector2 = middle + Vector2(_rng.randf_range(-85, 85), _rng.randf_range(-40, 40)) * (1.0 if j > 0 else 0.0)
			var placement: Dictionary = _make_placement(prop_name, pos, _rng.randf_range(0.75, 0.95))
			if !_fits_road(placement["rect"]) || !_is_free(pos, _get_foot(placement)):
				continue
			placement["layer"] = "road"
			placement["flip"] = _rng.randf() < 0.5
			_add_prop(placement)
			placed = true
		if placed:
			middles.append(middle)


# Where the creeps come from, and the portals
func _get_path_ends() -> Array[Vector2]:
	var ends: Array[Vector2] = []
	for path in _tile_map.get_parent().get_parent().find_children("Ground*", "Path2D", true, false):
		var curve: Curve2D = path.curve
		if curve != null && curve.point_count > 1:
			ends.append(path.position + curve.get_point_position(0))
			ends.append(path.position + curve.get_point_position(curve.point_count - 1))

	return ends


# Flat clutter: all of it on open road, no wall in front
func _fits_road(rect: Rect2) -> bool:
	for i in range(4):
		for j in range(3):
			if !_is_open_road(rect.position + rect.size * Vector2(i / 3.0, j / 2.0)):
				return false

	return true


# Road ground that isn't hidden by a plateau or a wall
func _is_open_road(point: Vector2) -> bool:
	if !_road_cells.has(_tile_map.local_to_map(point)):
		return false
	for w in range(0, int(PLATEAU_HEIGHT), 12):
		if _top_cells.has(_tile_map.local_to_map(point - Vector2(0, w))):
			return false

	return true


#########################
###      Sprites      ###
#########################

func _add_prop(placement: Dictionary):
	var prop_name: String = placement["name"]
	var prop: Dictionary = _props[prop_name]
	var texture: Texture2D = prop["texture"]
	var scale: float = placement["scale"]
	var raise: float = placement["raise"]
	var pos: Vector2 = placement["pos"]
	var layer: String = placement["layer"]

	var square: Vector2i = Vector2i((pos / 256.0).floor())
	if !_feet.has(square):
		_feet[square] = []
	_feet[square].append([pos, _get_foot(placement)])
	if prop_name == LAMP:
		_lamps.append(pos)

	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.scale = Vector2(scale, scale)
	sprite.flip_h = placement["flip"]
	sprite.position = pos
	sprite.offset = Vector2(0, -(texture.get_height() / 2.0 + raise / scale))
	sprite.self_modulate = placement.get("tint", Color(prop.get("tint", "#ffffff")))
	if PLANTS.has(prop_name):
		sprite.self_modulate *= _theme.get("plants", Color.WHITE)
#	Props lying flat on a wall face, like webs, are slanted
#	with the wall: its edges run at half a pixel up per pixel
#	sideways. Vertical lines stay vertical.
	if layer == "wall" && (prop.get("flat", false) || prop.has("art_slant")):
		var slant: float = atan(0.5) - deg_to_rad(prop.get("art_slant", 0.0))
		if placement["is_left"]:
			slant = -slant
		sprite.rotation = slant
		sprite.skew = -slant
		sprite.scale = Vector2(scale / cos(slant), scale)
	match layer:
#		NOTE: flat road props are always under the creeps
		"road":
			sprite.z_index = 9
			add_child(sprite)
			_add_shadow_child(sprite, prop_name)
#		NOTE: sorted with the creeps and walls on the road
		"wall":
			sprite.z_index = 10
			add_child(sprite)
			_add_shadow_child(sprite, prop_name)
#		NOTE: below the build area's marking and the towers
		"stone":
			sprite.z_index = 11
			add_child(sprite)
			_add_shadow_child(sprite, prop_name)
#		NOTE: on plateau tops, like towers
		_:
			sprite.z_index = 20
			sprite.set_meta("foot", _get_foot(placement))
			var is_in_build_area: bool = _build_cells.has(_tile_map.local_to_map(pos)) || _build_cells.has(_tile_map.local_to_map(pos - Vector2(0, 128)))
			(_build_layer if is_in_build_area else _wild_layer).add_child(sprite)
			if TREES.has(prop_name):
#				Soft, from the crown
				var shadow_size: Vector2 = placement["rect"].size.x * Vector2(0.75, 0.34)
				_shadows.rects[sprite] = Rect2(pos - Vector2(shadow_size.x * 0.5, shadow_size.y * 0.62), shadow_size)
			if _prop_shadows.has(prop_name):
				var shadow_scale: float = scale * _prop_shadows["shrink"]
				_shadows.bases[sprite] = [_get_shadow_region(prop_name), pos + sprite.offset * scale, Vector2(-shadow_scale if sprite.flip_h else shadow_scale, shadow_scale)]
	if SWAYING.has(prop_name):
		sprite.material = _sway_material

	if prop.has("light"):
		_add_light(sprite, Color(prop["light"]), texture.get_size(), raise / scale)
	if ["campfire", "cooking_pot", "brazier"].has(prop_name):
		_add_smoke(sprite, texture.get_height(), Color(0.55, 0.75, 0.5) if prop_name == "cooking_pot" else Color(0.6, 0.6, 0.62))


func _get_shadow_region(prop_name: String) -> Rect2:
	var region: Array = _prop_shadows[prop_name]["region"]

	return Rect2(region[0], region[1], region[2], region[3])


func _add_shadow_child(sprite: Sprite2D, prop_name: String):
	if !_prop_shadows.has(prop_name):
		return
	var shadow: Sprite2D = Sprite2D.new()
	shadow.texture = SHADOWS_TEXTURE
	shadow.region_enabled = true
	shadow.region_rect = _get_shadow_region(prop_name)
	shadow.show_behind_parent = true
	shadow.position = sprite.offset
	shadow.scale = Vector2.ONE * float(_prop_shadows["shrink"])
	shadow.flip_h = sprite.flip_h
	sprite.add_child(shadow)


func _add_light(sprite: Sprite2D, color: Color, texture_size: Vector2, raise: float):
	if _glow_texture == null:
		_glow_texture = _make_radial_texture(Color(1, 1, 1, 1))
	var glow: Sprite2D = Sprite2D.new()
	glow.texture = _glow_texture
	glow.material = _get_additive()
	glow.modulate = Color(color.r, color.g, color.b, LIGHT_ALPHA)
	var glow_size: float = minf(maxf(texture_size.x, texture_size.y) * 2.6, 480.0)
	glow.scale = Vector2(glow_size, glow_size * 0.75) / _glow_texture.get_width()
	glow.position = Vector2(0, -texture_size.y * 0.6 - raise)
#	NOTE: above the plateau's tiles, which would cut the light of
#	a torch on a wall off at their edges
	if sprite.z_index == 10:
		glow.z_index = 1
	sprite.add_child(glow)
	_lights.append([glow, _rng.randf() * TAU])


# Thin smoke rising from a fire
func _add_smoke(sprite: Sprite2D, height: float, color: Color):
	var smoke: CPUParticles2D = _make_particles(9, 3.6)
	smoke.position = Vector2(0, -height * 0.8)
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 12.0
	smoke.direction = Vector2(0.25, -1)
	smoke.spread = 9.0
	smoke.initial_velocity_min = 45.0
	smoke.initial_velocity_max = 75.0
	smoke.scale_amount_min = 0.7
	smoke.scale_amount_max = 1.5
	var growth: Curve = Curve.new()
	growth.add_point(Vector2(0, 0.35))
	growth.add_point(Vector2(1, 1))
	smoke.scale_amount_curve = growth
	smoke.color_ramp = _make_fade(Color(color.r, color.g, color.b, 0.24))
	sprite.add_child(smoke)


# Small lights drifting around a grove
func _add_fireflies(center: Vector2, color: Color):
	var flies: CPUParticles2D = _make_particles(14, 6.0)
	flies.position = center + Vector2(0, -70)
	flies.z_index = 20
	flies.material = _get_additive()
	flies.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flies.emission_rect_extents = Vector2(330, 130)
	flies.direction = Vector2(1, 0)
	flies.spread = 180.0
	flies.initial_velocity_min = 8.0
	flies.initial_velocity_max = 26.0
	flies.scale_amount_min = 0.14
	flies.scale_amount_max = 0.3
	flies.color_ramp = _make_fade(Color(color.r, color.g, color.b, 0.95))
	add_child(flies)


func _make_particles(amount: int, lifetime: float) -> CPUParticles2D:
	if _glow_texture == null:
		_glow_texture = _make_radial_texture(Color(1, 1, 1, 1))
	var particles: CPUParticles2D = CPUParticles2D.new()
	particles.texture = _glow_texture
	particles.amount = amount
	particles.lifetime = lifetime
	particles.preprocess = lifetime
	particles.gravity = Vector2.ZERO
	particles.randomness = 0.5

	return particles


# See-through at both ends
static func _make_fade(color: Color) -> Gradient:
	var clear: Color = Color(color.r, color.g, color.b, 0)
	var fade: Gradient = Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.3, 0.6, 1.0])
	fade.colors = PackedColorArray([clear, color, color, clear])

	return fade


static var _additive: CanvasItemMaterial = null

static func _get_additive() -> CanvasItemMaterial:
	if _additive == null:
		_additive = CanvasItemMaterial.new()
		_additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	return _additive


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
