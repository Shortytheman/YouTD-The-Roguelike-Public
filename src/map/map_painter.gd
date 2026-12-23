class_name MapPainter extends Node2D


# Replaces the look of the map with our own painting (see
# map_painter.gdshader), keeping the tile map for its shapes:
# - builds a layout texture from the tile map: which cells are
#   plateau tops and which are road
# - draws the painting behind everything
# - paints the tile map's plateau and wall tiles with the same
#   painting, so they still hide creeps behind them. The screen
#   is copied right after the painting is drawn and the tiles
#   show that copy (map_painter_tiles.gdshader), so every pixel
#   is painted once however many tiles overlap there.
#
# The textures come from art/map/painted/, made by
# tools/map_art/prepare_map_textures.gd.

const SHADER: Shader = preload("res://src/map/map_painter.gdshader")
const TILES_SHADER: Shader = preload("res://src/map/map_painter_tiles.gdshader")
const TEXTURE_DIR: String = "res://art/map/painted"
const TEXTURE_NAMES: Array[String] = ["plateau", "plateau_worn", "road", "wall", "wall_top", "wilds"]

const LAYER_ROAD: int = 0
const LAYER_ROAD_TALL: int = 1
const LAYER_PLATEAU: int = 2
# Margin of the layout and the background around the map, in
# cells
const MARGIN: int = 12

var _rect: Rect2


# Paints the map. Does nothing if the textures aren't there,
# then the map keeps its tiles.
static func paint_map(map: Node2D, tile_map: TileMap):
	if !ResourceLoader.exists(TEXTURE_DIR.path_join("plateau.png")):
		return

	var material: ShaderMaterial = _make_material(tile_map)

	var painter: MapPainter = MapPainter.new()
	painter.name = "MapPainter"
	painter.z_index = -10
	painter.material = material
	painter._rect = _get_world_rect(tile_map)
	map.add_child(painter)
	map.move_child(painter, 0)

#	NOTE: drawn right after the painting, before any units, so
#	the tiles show the painting and not the creeps behind them
	var screen_copy: BackBufferCopy = BackBufferCopy.new()
	screen_copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
	painter.add_child(screen_copy)

	var tile_material: ShaderMaterial = ShaderMaterial.new()
	tile_material.shader = TILES_SHADER
	tile_map.material = tile_material
#	The flat road layer is below all units, so it hides nothing
#	and would only paint over the painting again. See-through
#	layers are skipped by the shader.
	tile_map.set_layer_modulate(LAYER_ROAD, Color.TRANSPARENT)


func _draw():
	draw_rect(_rect, Color.WHITE)


static func _make_material(tile_map: TileMap) -> ShaderMaterial:
	var used: Rect2i = tile_map.get_used_rect().grow(MARGIN)
	var layout: Image = Image.create(used.size.x, used.size.y, false, Image.FORMAT_RGBA8)
#	The land around a ladder map goes on beyond its tiles. The
#	classic maps have open ground there.
	var outside: float = 1.0 if Globals.uses_ladder_map() else 0.0
	layout.fill(Color(outside, 0, 0, 1))
	for cell in tile_map.get_used_cells(LAYER_ROAD):
		var c: Color = layout.get_pixelv(cell - used.position)
		c.g = 1.0
		c.r = 0.0
		layout.set_pixelv(cell - used.position, c)
	for cell in tile_map.get_used_cells(LAYER_PLATEAU):
		var c: Color = layout.get_pixelv(cell - used.position)
		c.r = 1.0
		layout.set_pixelv(cell - used.position, c)
#	B = a plateau top is near enough that the cell can show a
#	wall: stepping up plateau height moves one cell back in x
#	and y, so the shader only searches for walls on these cells
	for cell in tile_map.get_used_cells(LAYER_PLATEAU):
		for dx in range(-1, 3):
			for dy in range(-1, 3):
				var index: Vector2i = cell - used.position + Vector2i(dx, dy)
				if Rect2i(Vector2i.ZERO, used.size).has_point(index):
					var c: Color = layout.get_pixelv(index)
					c.b = 1.0
					layout.set_pixelv(index, c)
	var layout_texture: ImageTexture = ImageTexture.create_from_image(layout)

	var noise: FastNoiseLite = FastNoiseLite.new()
	noise.frequency = 0.02
	var noise_texture: NoiseTexture2D = NoiseTexture2D.new()
	noise_texture.width = 256
	noise_texture.height = 256
	noise_texture.seamless = true
	noise_texture.noise = noise

	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = SHADER
	material.set_shader_parameter("outside", outside)
	material.set_shader_parameter("layout_map", layout_texture)
	material.set_shader_parameter("layout_smooth", layout_texture)
	material.set_shader_parameter("layout_origin", Vector2(used.position))
	material.set_shader_parameter("layout_size", Vector2(used.size))
	var origin: Vector2 = tile_map.map_to_local(Vector2i.ZERO)
	material.set_shader_parameter("grid_origin", origin)
	material.set_shader_parameter("step_x", tile_map.map_to_local(Vector2i(1, 0)) - origin)
	material.set_shader_parameter("step_y", tile_map.map_to_local(Vector2i(0, 1)) - origin)
	var basis: Transform2D = Transform2D(tile_map.map_to_local(Vector2i(1, 0)) - origin, tile_map.map_to_local(Vector2i(0, 1)) - origin, Vector2.ZERO).affine_inverse()
	material.set_shader_parameter("to_cell_x", basis.x)
	material.set_shader_parameter("to_cell_y", basis.y)
	material.set_shader_parameter("plateau_height", float(Constants.TILE_SIZE.y))
	material.set_shader_parameter("noise_texture", noise_texture)
	for name in TEXTURE_NAMES:
		material.set_shader_parameter(name + "_texture", load(TEXTURE_DIR.path_join(name + ".png")))

	return material


# The whole layout area in world coordinates
static func _get_world_rect(tile_map: TileMap) -> Rect2:
	var used: Rect2i = tile_map.get_used_rect().grow(MARGIN)
	var rect: Rect2 = Rect2(tile_map.map_to_local(used.position), Vector2.ZERO)
	for corner in [Vector2i(used.end.x, used.position.y), Vector2i(used.position.x, used.end.y), used.end]:
		rect = rect.expand(tile_map.map_to_local(corner))

	return rect
