class_name TowerProjectileVisual extends Node2D


# Visual of a tower's attack object (made by
# tools/tower_art/import_projectiles.gd). Objects are drawn
# flying to the right and turn to where they fly, based on how
# they move on screen, so arcs are followed too:
# - "point": turns to face where it flies (arrows, fireballs,
#   beams). Flipped instead of upside down when flying left,
#   so light stays on top.
# - "spin": spins while flying (axes, rocks, potions)
# - "loop": a creature (bats, ghosts, moths), plays its frames
#   in a loop and faces left or right, tilting a little up and
#   down, never upside down
#
# NOTE: purely visual, doesn't affect the synced game state.

# Longest side of the object on screen, in game pixels. Small,
# so many projectiles at once don't clutter the screen.
const DISPLAY_SIZE: float = 58.0
const SPIN_SPEED: float = 9.0
const LOOP_FRAME_DURATION: float = 0.09
const LOOP_MAX_TILT: float = deg_to_rad(30)
# How fast the object turns to a new direction, higher is
# faster
const TURN_SPEED: float = 18.0

@export var kind: String = "point"
@export var frames: Array[Texture2D] = []
# Unique towers' objects are bigger, so they look more
# impactful (set by the import tool)
@export var size_scale: float = 1.0

var _sprite: Sprite2D
var _previous_position: Vector2
var _has_previous_position: bool = false
var _angle: float = 0.0
var _has_angle: bool = false
var _frame_index: int = 0
var _time_in_frame: float = 0.0


func _ready():
	_sprite = Sprite2D.new()
	add_child(_sprite)
	if frames.is_empty():
		return

	_sprite.texture = frames[0]
	var size: Vector2 = frames[0].get_size()
	var longest: float = maxf(size.x, size.y)
	if longest > 0:
		_sprite.scale = Vector2.ONE * DISPLAY_SIZE * size_scale / longest


func _process(delta: float):
	if kind == "loop" && frames.size() > 1:
		_time_in_frame += delta
		if _time_in_frame >= LOOP_FRAME_DURATION:
			_time_in_frame = 0.0
			_frame_index = (_frame_index + 1) % frames.size()
			_sprite.texture = frames[_frame_index]

	if kind == "spin":
		_sprite.rotation += SPIN_SPEED * delta
		return

	var direction: Vector2 = _follow_movement()
	if direction == Vector2.ZERO:
		return

	var target_angle: float = direction.angle()
	if !_has_angle:
		_angle = target_angle
		_has_angle = true
	else:
		_angle = lerp_angle(_angle, target_angle, minf(1.0, TURN_SPEED * delta))

	var flying_left: bool = cos(_angle) < 0
	match kind:
		"loop":
#			Mirror to face left, tilt only a little
			var tilt: float = atan2(sin(_angle), absf(cos(_angle)))
			tilt = clampf(tilt, -LOOP_MAX_TILT, LOOP_MAX_TILT)
			_sprite.flip_h = flying_left
			_sprite.rotation = -tilt if flying_left else tilt
		_:
			_sprite.rotation = _angle
			_sprite.flip_v = flying_left


# Returns how the visual moved on screen since the last frame
# (zero if it hasn't moved)
func _follow_movement() -> Vector2:
	var current: Vector2 = global_position
	var moved: Vector2 = Vector2.ZERO
	if _has_previous_position:
		moved = current - _previous_position
	_previous_position = current
	_has_previous_position = true

	if moved.length_squared() < 0.01:
		return Vector2.ZERO

	return moved
