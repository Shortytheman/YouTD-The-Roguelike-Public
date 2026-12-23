class_name MapLadder


# The 16 "Build together" maps. Map 1 is open from the start;
# winning a map in multiplayer with at least its challenge
# (game length and difficulty) unlocks the next one, per
# profile. Later maps have shorter roads with fewer laps past
# the towers, so they're harder.
#
# Layouts are a list of moves from where the road enters, "R24"
# = 24 cells right (x + 1), "D" down (y + 1), "L" left, "U" up.
# The portal is where the road ends. "spiral:<side>" is a
# spiral around the portal in the middle. Roads that run side
# by side are at least MapTogether.LAP_STEP apart, see
# tools/map_art/check_map_ladder.gd.

const MAPS: Array = [
	{"name": "Whispering Spiral", "layout": "spiral:24", "waves": 80, "difficulty": Difficulty.enm.EASY},
	{"name": "Serpent's Coil", "layout": "R26 D7 L26 D7 R26 D7 L26", "waves": 80, "difficulty": Difficulty.enm.MEDIUM},
	{"name": "Goblin Switchbacks", "layout": "D24 R7 U24 R7 D24 R7 U22", "waves": 120, "difficulty": Difficulty.enm.EASY},
	{"name": "Bone Hook", "layout": "R21 D21 L21 U14 R14 D7 L7", "waves": 80, "difficulty": Difficulty.enm.HARD},
	{"name": "Ogre's Maze", "layout": "R22 D7 L22 D7 R22 D9 L14", "waves": 120, "difficulty": Difficulty.enm.MEDIUM},
	{"name": "Crooked Stair", "layout": "R12 D9 R12 D9 R12 D9 R12 D9 R10", "waves": 240, "difficulty": Difficulty.enm.EASY},
	{"name": "Demon's Fork", "layout": "R18 D18 L11 U11 L7 D18", "waves": 80, "difficulty": Difficulty.enm.EXTREME},
	{"name": "Graveyard Loop", "layout": "D20 R20 U20 L13 D10", "waves": 120, "difficulty": Difficulty.enm.HARD},
	{"name": "The Winding Pass", "layout": "R18 D18 L18 U11 R11 D4", "waves": 240, "difficulty": Difficulty.enm.MEDIUM},
	{"name": "Kobold Tunnels", "layout": "R20 D7 L20 D7 R20 D6", "waves": 360, "difficulty": Difficulty.enm.EASY},
	{"name": "Gargoyle Cliffs", "layout": "R10 D10 R10 D10 R10 D10 R6", "waves": 120, "difficulty": Difficulty.enm.EXTREME},
	{"name": "Broken Bridge", "layout": "R24 D8 L16 D8 R10", "waves": 240, "difficulty": Difficulty.enm.HARD},
	{"name": "Witch's Hollow", "layout": "D18 R18 U11 L7", "waves": 360, "difficulty": Difficulty.enm.MEDIUM},
	{"name": "The Narrow Way", "layout": "R14 D14 R14 D10", "waves": 240, "difficulty": Difficulty.enm.EXTREME},
	{"name": "Last Stand", "layout": "R22 D12 L12", "waves": 360, "difficulty": Difficulty.enm.HARD},
	{"name": "Throne of Ruin", "layout": "R18 D18", "waves": 360, "difficulty": Difficulty.enm.EXTREME},
]

const DIRECTIONS: Dictionary = {"R": Vector2i(1, 0), "D": Vector2i(0, 1), "L": Vector2i(-1, 0), "U": Vector2i(0, -1)}


static func get_count() -> int:
	return MAPS.size()


static func get_display_name(index: int) -> String:
	return MAPS[index]["name"]


# The challenge which unlocks the next map, as text
static func get_challenge_text(index: int) -> String:
	var map: Dictionary = MAPS[index]

	return "Win %d waves on %s" % [map["waves"], Difficulty.get_display_string(map["difficulty"])]


# True if a won game of this length and difficulty completes
# the map's challenge
static func is_challenge_met(index: int, wave_count: int, difficulty: Difficulty.enm) -> bool:
	if index < 0 || index >= MAPS.size():
		return false
	var map: Dictionary = MAPS[index]

	return wave_count >= map["waves"] && difficulty >= map["difficulty"]


# Corners of the road's middle line, from where it enters to
# the portal (always at (0, 0))
static func get_vertices(index: int) -> Array[Vector2i]:
	var layout: String = MAPS[clampi(index, 0, MAPS.size() - 1)]["layout"]
	if layout.begins_with("spiral:"):
		return _get_spiral_vertices(layout.get_slice(":", 1).to_int())

	var vertices: Array[Vector2i] = [Vector2i.ZERO]
	for move in layout.split(" ", false):
		var direction: Vector2i = DIRECTIONS[move.left(1)]
		vertices.append(vertices.back() + direction * move.substr(1).to_int())

#	The portal is at the end
	var end: Vector2i = vertices.back()
	for i in range(vertices.size()):
		vertices[i] -= end

	return vertices


# A spiral around the middle: three full sides, then two of each
# shorter length, one lap step shorter each time
static func _get_spiral_vertices(side: int) -> Array[Vector2i]:
	var lap_step: int = MapTogether.LAP_STEP
	var lengths: Array[int] = [side, side, side]
	var length: int = side - lap_step
	while length >= lap_step:
		lengths.append(length)
		lengths.append(length)
		length -= lap_step

	var vertices: Array[Vector2i] = []
	var position: Vector2i = Vector2i(-side / 2, -side / 2)
	vertices.append(position)
	var directions: Array[Vector2i] = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]
	for i in range(lengths.size()):
		position += directions[i % 4] * lengths[i]
		vertices.append(position)

#	The last two stretches end exactly in the middle, where the
#	portal is: first in line with it, then to it
	var next: Vector2i = directions[lengths.size() % 4]
	if next.x == 0:
		vertices.append(Vector2i(position.x, 0))
	else:
		vertices.append(Vector2i(0, position.y))
	vertices.append(Vector2i.ZERO)

	return vertices


# Length of the road in cells
static func get_road_length(index: int) -> int:
	var vertices: Array[Vector2i] = get_vertices(index)
	var length: int = 0
	for i in range(vertices.size() - 1):
		var step: Vector2i = vertices[i + 1] - vertices[i]
		length += absi(step.x) + absi(step.y)

	return length
