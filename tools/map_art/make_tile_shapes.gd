extends SceneTree


# Draws art/map/tile_shapes.png, the shapes of the map's tiles.
# The map painter paints over the tiles, so they are plain
# white: only their outline matters, it decides what hides
# creeps behind it. The build tile is the only one that is
# seen, tinted, while placing a tower.
#
# Run with the project, then import:
#   godot --headless --path <project> --script res://tools/map_art/make_tile_shapes.gd
#   godot --headless --path <project> --import

const OUT_PATH: String = "res://art/map/tile_shapes.png"
# One tile's picture. The tiles themselves are 256x128, the
# build tiles 128x64.
const CELL: int = 256
# Every edge is drawn from SAMPLES x SAMPLES points per pixel
const SAMPLES: int = 4

# In the order of the columns in the picture. The map scenes,
# buildable_area_tiles.tres and MapTogether use the numbers.
var SHAPES: Array = [
#	Floor: the top of a tile and the edge below it
	[Vector2(128, 107), Vector2(256, 171), Vector2(256, 192), Vector2(128, 256), Vector2(0, 192), Vector2(0, 171)],
#	Wall with the plateau on the left, and above
	[Vector2(96, 112), Vector2(128, 128), Vector2(256, 64), Vector2(256, 192), Vector2(128, 256), Vector2(96, 240)],
	[Vector2(160, 112), Vector2(128, 128), Vector2(0, 64), Vector2(0, 192), Vector2(128, 256), Vector2(160, 240)],
#	Build tile
	[Vector2(128, 89), Vector2(194, 122), Vector2(128, 155), Vector2(62, 122)],
#	Ground, only read by code
	[Vector2(128, 63), Vector2(256, 127), Vector2(128, 191), Vector2(0, 127)],
#	Wall with the plateau only diagonal
	[Vector2(0, 64), Vector2(128, 128), Vector2(256, 64), Vector2(256, 192), Vector2(128, 256), Vector2(0, 192)],
]


func _initialize():
	var image: Image = Image.create_empty(CELL * SHAPES.size(), CELL, false, Image.FORMAT_RGBA8)
	image.fill(Color(1, 1, 1, 0))
	for i in range(SHAPES.size()):
		var points: PackedVector2Array = PackedVector2Array(SHAPES[i])
		for y in range(CELL):
			for x in range(CELL):
				var hits: int = 0
				for s in range(SAMPLES * SAMPLES):
					var point: Vector2 = Vector2(x, y) + (Vector2(s % SAMPLES, floori(s / float(SAMPLES))) + Vector2(0.5, 0.5)) / SAMPLES
					if Geometry2D.is_point_in_polygon(point, points):
						hits += 1
				if hits > 0:
					image.set_pixel(i * CELL + x, y, Color(1, 1, 1, hits / float(SAMPLES * SAMPLES)))
	image.save_png(ProjectSettings.globalize_path(OUT_PATH))
	print("made %s" % OUT_PATH)

	quit()
