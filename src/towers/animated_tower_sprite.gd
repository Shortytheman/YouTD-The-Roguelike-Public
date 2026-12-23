class_name AnimatedTowerSprite extends Sprite2D


# Tower sprite with an attack animation. Shows the first
# frame normally, and plays the remaining frames every time
# the tower attacks.
#
# Sprite scenes with this script are made by
# tools/tower_art/import_tower_sprites.gd.
#
# NOTE: purely visual, doesn't affect the synced game state.

@export var frames: Array[Texture2D] = []
@export var frame_duration: float = 0.08
# Which way the tower attacks in its art: 1 is right, -1 is
# left, 0 is symmetric. The sprite is mirrored to face its
# target. The platform is symmetric, so it looks the same
# mirrored.
@export var facing: int = 0

var _frame_index: int = 0
var _base_offset_x: float = 0.0
var _time_in_frame: float = 0.0
var _playing: bool = false


func _ready():
	set_process(false)
	_base_offset_x = offset.x

	if !frames.is_empty():
		texture = frames[0]

#	NOTE: the tower also duplicates this sprite to draw the
#	selection outline, so both copies find the tower and
#	animate together
	var tower: Tower = _find_tower()
	if tower != null && !tower.attack.is_connected(_on_tower_attack):
		tower.attack.connect(_on_tower_attack)


func _process(delta: float):
	_time_in_frame += delta
	if _time_in_frame < frame_duration:
		return

	_time_in_frame = 0.0
	_frame_index += 1

	if _frame_index >= frames.size():
		_frame_index = 0
		_playing = false
		set_process(false)

	texture = frames[_frame_index]


func play_attack():
	if frames.size() < 2:
		return

#	Restart from the first attack frame, also if the
#	animation is already playing (fast attacking towers)
	_frame_index = 1
	_time_in_frame = 0.0
	_playing = true
	texture = frames[_frame_index]
	set_process(true)


func _find_tower() -> Tower:
	var node: Node = get_parent()
	while node != null:
		if node is Tower:
			return node
		node = node.get_parent()

	return null


func _on_tower_attack(event: Event):
	var target: Unit = event.get_target()
	if target != null:
		face_towards(target.get_visual_position())

	play_attack()


# Mirrors the sprite so the tower faces "target_pos". Keeps
# facing that way until a target is on the other side.
func face_towards(target_pos: Vector2):
	if facing == 0:
		return

	var target_dir: float = signf(target_pos.x - global_position.x)
	if target_dir == 0:
		return

	flip_h = target_dir != facing
#	NOTE: the offset centers the platform. Mirroring the
#	texture moves the platform, so mirror the offset too.
	offset.x = -_base_offset_x if flip_h else _base_offset_x
