extends SceneTree


# Checks the Build together maps (MapLadder): roads that aren't
# next to each other on the path must be at least LAP_STEP
# cells apart, and prints each road's length (shorter = harder).
#
# Run with the project:
#   godot --headless --path <project> --script res://tools/map_art/check_map_ladder.gd


func _initialize():
	var lap_step: int = MapTogether.LAP_STEP
	for index in range(MapLadder.get_count()):
		var vertices: Array[Vector2i] = MapLadder.get_vertices(index)
		var closest: int = 1000
		for i in range(vertices.size() - 1):
			for j in range(i + 2, vertices.size() - 1):
				closest = mini(closest, _distance(vertices[i], vertices[i + 1], vertices[j], vertices[j + 1]))
#		NOTE: map 1's spiral (played since before the ladder) gets
#		closer near its middle room
		var ok: String = "OK" if closest >= lap_step else "TOO CLOSE"
		print("MAP %2d %-20s length %3d closest %3d %s" % [index + 1, MapLadder.get_display_name(index), MapLadder.get_road_length(index), closest, ok])
	quit()


# Smallest Chebyshev distance between two axis aligned segments
func _distance(a1: Vector2i, a2: Vector2i, b1: Vector2i, b2: Vector2i) -> int:
	var a: Rect2i = Rect2i(a1, Vector2i.ZERO).expand(a2)
	var b: Rect2i = Rect2i(b1, Vector2i.ZERO).expand(b2)
	var dx: int = maxi(0, maxi(b.position.x - a.end.x, a.position.x - b.end.x))
	var dy: int = maxi(0, maxi(b.position.y - a.end.y, a.position.y - b.end.y))

	return maxi(dx, dy)
