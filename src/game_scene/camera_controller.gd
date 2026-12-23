class_name CameraController extends Node


# Controls camera movement and zoom level based on player input.


signal camera_moved(shift_vector)
signal camera_zoomed(zoom_value)


const MOVE_SPEED_BASE: float = 1500.0
const ZOOM_MIN: float = 0.3
const ZOOM_MAX: float = 1.4
# Zoom where one mouse wheel step changes zoom by
# ZOOM_SPEED_FOR_MOUSEWHEEL, steps are smaller when zoomed out
const ZOOM_STEP_REFERENCE: float = 1.1
const ZOOM_SPEED_FOR_TOUCHPAD_WINDOWS: float = 1.0
const ZOOM_SPEED_FOR_TOUCHPAD_MAC: float = 0.1
const ZOOM_SPEED_FOR_MOUSEWHEEL: float = 0.1
# Zoom of the zoom buttons 1-5 (see ZoomPanel), from far out to
# close up. Level 4 is the zoom the game starts with.
const ZOOM_LEVELS: Array[float] = [0.35, 0.55, 0.75, 1.0, 1.3]
const SLOW_SCROLL_MARGIN: float = 0.010
const FAST_SCROLL_MARGIN: float = 0.002
const SLOW_SCROLL_MULTIPLIER: float = 0.5
# Intro when a run starts: the camera follows the creep path from
# where the creeps come in to where they leave, then goes to the
# player's spot. Two clicks within INTRO_SKIP_WINDOW_MSEC skip
# it, so one stray click doesn't. See prepare_intro().
const INTRO_HOLD: float = 0.8
# Zoom level while following the path
const INTRO_PATH_ZOOM_LEVEL: int = 2
# Canvas pixels per second along the path, and the limits for
# the time it takes
const INTRO_PATH_SPEED: float = 2200
const INTRO_PATH_DURATION_MIN: float = 3.0
const INTRO_PATH_DURATION_MAX: float = 7.0
# The camera looks at the average of the path this far behind
# and ahead, so it rounds the corners instead of snapping
const INTRO_PATH_SMOOTHING: float = 500
# From the end of the path to the player's spot
const INTRO_HOME_DURATION: float = 1.5
# Without a path: the whole map, then down to the player's spot
const INTRO_OVERVIEW_DURATION: float = 2.4
const INTRO_SKIP_WINDOW_MSEC: int = 3000
const INTRO_SKIP_HINT: String = "Click again to skip the intro"
# Jump to the action (the Action button and F): a short flight
# to where the player's towers are shooting at creeps. Zooms in
# to this level if the camera is further out.
const JUMP_DURATION: float = 0.45
const JUMP_ZOOM_LEVEL: int = 4
const JUMP_KEY: Key = KEY_F


var _current_zoom_value: float = 1.0
var _camera_limits_size: Vector2 = Vector2.ZERO
var _drag_origin: Vector2 = Vector2.INF
# Left button drag: press on the map (not on a unit) and move
# the mouse to move the camera, like with the middle button.
# A short press stays a normal click.
const LEFT_DRAG_DISTANCE_MIN: float = 12.0
var _left_drag_pressed: bool = false
var _left_drag_active: bool = false
var _left_press_position: Vector2 = Vector2.ZERO
# NOTE: the viewport's mouse position is not always updated
# while a button is held, so the position comes from events
var _last_mouse_position: Vector2 = Vector2.ZERO
var _keyboard_enabled: bool = true
var _any_input_enabled: bool = true
var _zoom_speed_for_touchpad: float
# The intro or a jump to the action, see _fly_to()
var _flight_tween: Tween = null
var _intro_is_playing: bool = false
# The player's spot, where the intro ends and where a jump to
# the action goes when there are no creeps
var _home_position: Vector2 = Vector2.ZERO
var _intro_end_zoom: float = 1.0
# The creep path in canvas coordinates, and the distance along
# it to each point
var _intro_path: PackedVector2Array = []
var _intro_path_distances: PackedFloat32Array = []
# When the last click during the intro was, see _input()
var _intro_last_click_msec: int = -INTRO_SKIP_WINDOW_MSEC

@export var _camera: Camera2D
@export var _mouse_state: MouseState
@export var _select_unit: SelectUnit


#########################
###     Built-in      ###
#########################

func _exit_tree():
	if Input.mouse_mode == Input.MOUSE_MODE_CONFINED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ready():
	if OS.get_name() == "macOS":
		_zoom_speed_for_touchpad = ZOOM_SPEED_FOR_TOUCHPAD_MAC
	else:
		_zoom_speed_for_touchpad = ZOOM_SPEED_FOR_TOUCHPAD_WINDOWS

#	NOTE: runs while the game is paused too, so the mouse is
#	let go when the display mode is changed from the game menu
	process_mode = Node.PROCESS_MODE_ALWAYS


func _input(event: InputEvent):
	if event is InputEventMouse:
		_last_mouse_position = (event as InputEventMouse).position

#	Two clicks close together skip the intro. The first one
#	says so.
	var mouse_button: InputEventMouseButton = event as InputEventMouseButton
	var is_click: bool = mouse_button != null && mouse_button.pressed && (mouse_button.button_index == MOUSE_BUTTON_LEFT || mouse_button.button_index == MOUSE_BUTTON_RIGHT)
	if _intro_is_playing && is_click:
		var now: int = Time.get_ticks_msec()
		if now - _intro_last_click_msec <= INTRO_SKIP_WINDOW_MSEC:
			_finish_flight()
		else:
			_intro_last_click_msec = now
			Messages.add_normal(null, INTRO_SKIP_HINT)


func _process(delta):
	var game_window: Window = get_window()
	var game_has_focus: bool = game_window.has_focus()
	var mouse_scroll_is_enabled: bool = Settings.get_bool_setting(Settings.ENABLE_MOUSE_SCROLL)
#	NOTE: edge scrolling only in fullscreen, like in Warcraft
#	3. In windowed and borderless (windowed fullscreen) mode
#	the mouse should be free to leave the game, for example to
#	another monitor.
	var is_fullscreen: bool = game_window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN || game_window.mode == Window.MODE_FULLSCREEN
	var can_scroll: bool = _any_input_enabled && !get_tree().paused
#	NOTE: never in test runs, they must not take the
#	developer's mouse
	var should_do_mouse_scroll: bool = mouse_scroll_is_enabled && game_has_focus && is_fullscreen && !Globals.is_test_run()

#	In fullscreen, keep the mouse inside the game so it can
#	reach the edges on every monitor setup. Let go of it
#	in windowed mode and when alt-tabbed.
	if should_do_mouse_scroll && Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
		Input.mouse_mode = Input.MOUSE_MODE_CONFINED
	elif !should_do_mouse_scroll && Input.mouse_mode == Input.MOUSE_MODE_CONFINED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if !can_scroll || _intro_is_playing:
		return

	var speed_from_mouse: float = _get_cam_speed_from_setting(Settings.MOUSE_SCROLL)
	var speed_from_keyboard: float = _get_cam_speed_from_setting(Settings.KEYBOARD_SCROLL)

	var mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var screen_size: Vector2 = _camera.get_viewport_rect().size

	var mouse_ratio: Vector2 = mouse_pos / screen_size

	var move_direction_from_mouse: Vector2 = Vector2.ZERO
	if mouse_ratio.x < SLOW_SCROLL_MARGIN:
		move_direction_from_mouse += Vector2.LEFT
	if mouse_ratio.x > 1.0 - SLOW_SCROLL_MARGIN:
		move_direction_from_mouse += Vector2.RIGHT
	if mouse_ratio.y < SLOW_SCROLL_MARGIN:
		move_direction_from_mouse += Vector2.UP
	if mouse_ratio.y > 1.0 - SLOW_SCROLL_MARGIN:
		move_direction_from_mouse += Vector2.DOWN
		
	var mouse_scroll_at_fast_speed: bool = false
	if mouse_ratio.x < FAST_SCROLL_MARGIN:
		mouse_scroll_at_fast_speed = true
	if mouse_ratio.y < FAST_SCROLL_MARGIN:
		mouse_scroll_at_fast_speed = true
	if mouse_ratio.y > 1.0 - FAST_SCROLL_MARGIN:
		mouse_scroll_at_fast_speed = true
	if mouse_ratio.x > 1.0 - FAST_SCROLL_MARGIN:
		mouse_scroll_at_fast_speed = true

	var move_direction_from_keyboard: Vector2 = Vector2.ZERO
	if Input.is_action_pressed("ui_left"):
		move_direction_from_keyboard += Vector2.LEFT
	if Input.is_action_pressed("ui_right"):
		move_direction_from_keyboard += Vector2.RIGHT
	if Input.is_action_pressed("ui_up"):
		move_direction_from_keyboard += Vector2.UP
	if Input.is_action_pressed("ui_down"):
		move_direction_from_keyboard += Vector2.DOWN
	
	if !_keyboard_enabled:
		move_direction_from_keyboard = Vector2.ZERO

#	NOTE: keep different ways of moving the camera
#	exclusive. Do not allow moving by keyboard and moving by
#	scroll at the same time.
	var move_direction: Vector2 = Vector2.ZERO
	var move_speed: float = 0.0
	if move_direction_from_keyboard != Vector2.ZERO:
		move_direction = move_direction_from_keyboard
		move_speed = speed_from_keyboard
	elif move_direction_from_mouse != Vector2.ZERO && should_do_mouse_scroll:
		move_direction = move_direction_from_mouse
		move_speed = speed_from_mouse

		if !mouse_scroll_at_fast_speed:
			move_speed *= SLOW_SCROLL_MULTIPLIER

#	NOTE: normalize direction vector so that camera moves at
#	the same speed in all directions
	move_direction = move_direction.normalized()
	
	var current_mouse_pos: Vector2 = get_viewport().get_mouse_position()
	var drag_started: bool = Input.is_action_just_pressed("middle_click")

	if _left_drag_pressed:
		current_mouse_pos = _last_mouse_position
	if _left_drag_pressed && !Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_left_drag_pressed = false
		_left_drag_active = false
	if _left_drag_pressed && !_left_drag_active && current_mouse_pos.distance_to(_left_press_position) >= LEFT_DRAG_DISTANCE_MIN:
		_left_drag_active = true
#		NOTE: from the press position, so the map stays
#		under the mouse
		_drag_origin = _left_press_position

	var drag_in_progress: bool = Input.is_action_pressed("middle_click") || _left_drag_active
	
#	When drag starts, remember position which was clicked.
	if drag_started:
		_drag_origin = current_mouse_pos
	
#	While dragging, move the camera based on offset between
#	drag origin and current mouse position. Constantly
#	update drag origin so that new offsets can be
#	recalculated.
	var move_offset_from_drag: Vector2 = Vector2.ZERO
	if drag_in_progress && current_mouse_pos != _drag_origin:
#		NOTE: mouse moves in screen pixels, the camera in world
#		pixels: divide by zoom so the map stays under the mouse
#		at every zoom
		move_offset_from_drag = (_drag_origin - current_mouse_pos) / _camera.zoom
		_drag_origin = current_mouse_pos

#	NOTE: keep different ways of moving the camera
#	exclusive. Do not allow moving by keyboard/scroll during
#	drag.
	if drag_in_progress:
		_camera.position = _camera.get_screen_center_position() + move_offset_from_drag
	elif move_direction != Vector2.ZERO:
		var zoom_ratio = sqrt(_camera.zoom.x)
		var shift_vector: Vector2 = move_direction * delta * move_speed * zoom_ratio
		_camera.position = _camera.get_screen_center_position() + shift_vector
		
		camera_moved.emit(shift_vector)


# NOTE: player inputs modify zoom_multiplier variable
# instead of directly modifying zoom because zoom needs to
# also be divided by interface size. See update_zoom().
func _unhandled_input(event: InputEvent):
	if !_any_input_enabled || get_tree().paused:
		return
#	No zooming or jumping during the intro, see _input()
	if _intro_is_playing:
		return
#	The victory or defeat screen is up: no zooming or dragging
#	the map behind it
	if get_tree().get_first_node_in_group(RunEndPanel.GROUP) != null:
		return

	var key_event: InputEventKey = event as InputEventKey
	if key_event != null && key_event.pressed && !key_event.echo && key_event.physical_keycode == JUMP_KEY && !key_event.ctrl_pressed && !key_event.alt_pressed:
		jump_to_action()
		get_viewport().set_input_as_handled()

		return

	_process_left_drag_input(event)

	var new_zoom_value: float = _calculate_new_zoom_value(event)
	var zoom_multiplier_changed: bool = new_zoom_value != _current_zoom_value

	if zoom_multiplier_changed:
#		The player's own zoom wins over a jump in progress
		if _flight_tween != null && _flight_tween.is_valid():
			_flight_tween.kill()
		_current_zoom_value = new_zoom_value
		camera_zoomed.emit(_current_zoom_value)
		update_zoom()


#########################
###       Public      ###
#########################

func set_camera_limits(camera_limits_polygon: Polygon2D):
	var camera_limits_rect: Rect2 = Utils.get_polygon_bounding_box(camera_limits_polygon)
	_camera_limits_size = camera_limits_rect.size
	_camera.limit_bottom = int(camera_limits_rect.end.y)
	_camera.limit_top = int(camera_limits_rect.position.y)
	_camera.limit_left = int(camera_limits_rect.position.x)
	_camera.limit_right = int(camera_limits_rect.end.x)


# Enables/disables moving camera with keyboard
func set_keyboard_enabled(value: bool):
	_keyboard_enabled = value


# Enables/disables performing any input on camera
func set_any_input_enabled(value: bool):
	_any_input_enabled = value


# Zooms to one of ZOOM_LEVELS, 1 is the farthest out
func set_zoom_level(level: int):
	_current_zoom_value = ZOOM_LEVELS[clampi(level, 1, ZOOM_LEVELS.size()) - 1]
	camera_zoomed.emit(_current_zoom_value)
	update_zoom()


# The player's spot, see _home_position
func set_home_position(pos: Vector2):
	_home_position = pos


# Puts the camera where the creeps come in, path_points being
# the creep path in canvas coordinates. Without a path, over
# the whole map. Then start_intro_flight() starts moving. The
# intro ends at the player's spot, at the current zoom.
func prepare_intro(path_points: PackedVector2Array):
	_intro_end_zoom = _current_zoom_value
	_intro_path = path_points
	_intro_path_distances.clear()
	var total: float = 0
	for i in _intro_path.size():
		if i > 0:
			total += _intro_path[i - 1].distance_to(_intro_path[i])
		_intro_path_distances.append(total)

	if _has_intro_path():
		_camera.position = _get_intro_path_position(0)
		_set_flight_zoom(ZOOM_LEVELS[INTRO_PATH_ZOOM_LEVEL - 1])
	else:
		var map_rect: Rect2 = Rect2(_camera.limit_left, _camera.limit_top, _camera.limit_right - _camera.limit_left, _camera.limit_bottom - _camera.limit_top)
		_camera.position = map_rect.get_center()
		_set_flight_zoom(ZOOM_LEVELS[0])

	_flight_target_position = _home_position
	_flight_target_zoom = _intro_end_zoom
	_intro_is_playing = true


func start_intro_flight():
#	Skipped already
	if !_intro_is_playing:
		return

	if !_has_intro_path():
		_fly_to(_home_position, _intro_end_zoom, INTRO_OVERVIEW_DURATION, INTRO_HOLD)

		return

	var length: float = _intro_path_distances[-1]
	var path_duration: float = clampf(length / INTRO_PATH_SPEED, INTRO_PATH_DURATION_MIN, INTRO_PATH_DURATION_MAX)

	_flight_tween = create_tween()
	_flight_tween.tween_interval(INTRO_HOLD)
	_flight_tween.tween_method(
		func(distance: float): _camera.position = _get_intro_path_position(distance),
		0.0, length, path_duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
#	Then to the player's spot, zooming to the normal zoom
	_flight_tween.tween_callback(_fly_to.bind(_home_position, _intro_end_zoom, INTRO_HOME_DURATION, 0.0))


func is_intro_playing() -> bool:
	return _intro_is_playing


# Flies to where the local player's towers are shooting at
# creeps: the creep furthest along its path that is in range of
# one of the player's towers. Without such a creep, the creep
# of the player's team furthest along, and without creeps, the
# player's spot.
func jump_to_action():
	if _intro_is_playing:
		_finish_flight()

	var target: Vector2 = _home_position
	var creep: Creep = _get_action_creep()
	if creep != null:
		target = creep.get_visual_position()

	var target_zoom: float = maxf(_current_zoom_value, ZOOM_LEVELS[JUMP_ZOOM_LEVEL - 1])
#	NOTE: the camera may stand outside its limits (dragged
#	against the edge), then the screen center is what's shown
	_camera.position = _camera.get_screen_center_position()
	_fly_to(target, target_zoom, JUMP_DURATION, 0.0)


# The zoom level closest to the current zoom
func get_zoom_level() -> int:
	var closest: int = 0
	for i in ZOOM_LEVELS.size():
		if absf(ZOOM_LEVELS[i] - _current_zoom_value) < absf(ZOOM_LEVELS[closest] - _current_zoom_value):
			closest = i

	return closest + 1


# NOTE: need to divide zoom by interface size because
# interface size is implemented by changing Window's
# content_scale_factor, which also affects how camera
# renders.
func update_zoom():
	var interface_size: float = Settings.get_interface_size()
#	A small map (Build together) can't be zoomed out further
#	than it fills the screen, so nothing outside it shows
	_current_zoom_value = maxf(_current_zoom_value, _get_map_zoom_min())
	_camera.zoom = Vector2.ONE * _current_zoom_value / interface_size


#########################
###      Private      ###
#########################

# Gets modified zoom multiplier after applying player input
func _calculate_new_zoom_value(event: InputEvent) -> float:
	var zoom_change: float

	if event is InputEventMagnifyGesture && Config.enable_zoom_by_touchpad():
		zoom_change = -(event.factor - 1.0) * _zoom_speed_for_touchpad
	elif event is InputEventMouseButton && Config.enable_zoom_by_mousewheel():
#		Make zoom change slower as the camera gets more zoomed in
		var slow_down_multiplier: float = _current_zoom_value / ZOOM_STEP_REFERENCE
		var zoom_change_direction: int
		match event.get_button_index():
			MOUSE_BUTTON_WHEEL_DOWN:
				zoom_change_direction = -1
			MOUSE_BUTTON_WHEEL_UP:
				zoom_change_direction = 1
			_:
				zoom_change_direction = 0

		zoom_change = zoom_change_direction * ZOOM_SPEED_FOR_MOUSEWHEEL * slow_down_multiplier
	else:
		zoom_change = 0.0

	var new_zoom: float = _current_zoom_value + zoom_change
	new_zoom = clampf(new_zoom, ZOOM_MIN, ZOOM_MAX)

	return new_zoom


# NOTE: setting value is in range of [0.0, 1.0]
# Convert to actual speed.
func _get_cam_speed_from_setting(setting: String) -> float:
	var setting_value: float = Settings.get_setting(setting) as float
	var speed_ratio: float = 1.0 + 2.0 * setting_value
	var speed: float = MOVE_SPEED_BASE * speed_ratio

#	Faster when zoomed out, so the camera moves over the
#	screen at the same speed at every zoom (the movement is
#	also multiplied by sqrt(zoom))
	speed /= pow(_current_zoom_value, 1.5)

	return speed


func _get_viewport_scale_factor() -> float: 
	var factor = min(
		(float(get_viewport().size.x) / get_viewport().get_visible_rect().size.x),
		(float(get_viewport().size.y) / get_viewport().get_visible_rect().size.y))
	
	return factor


# Starts a left button drag when the map is pressed where
# there is no unit and nothing else is going on (building,
# moving an item, casting). After a drag, the release is not
# a click, so it doesn't deselect the selected unit.
# NOTE: presses on the UI don't get here, the UI handles them
func _process_left_drag_input(event: InputEvent):
	var mouse_button: InputEventMouseButton = event as InputEventMouseButton
	if mouse_button == null || mouse_button.button_index != MOUSE_BUTTON_LEFT:
		return

	if mouse_button.pressed:
		var nothing_going_on: bool = _mouse_state.get_state() == MouseState.enm.NONE
		var pressed_on_unit: bool = _select_unit.get_hovered_unit() != null
		_left_drag_pressed = nothing_going_on && !pressed_on_unit
		_left_drag_active = false
		_left_press_position = mouse_button.position
		_last_mouse_position = mouse_button.position
	else:
		if _left_drag_active:
			get_viewport().set_input_as_handled()
		_left_drag_pressed = false
		_left_drag_active = false


var _flight_target_position: Vector2
var _flight_target_zoom: float


# Moves the camera to pos and zooms to zoom, starting after
# hold seconds. Zoom changes evenly in log scale, so the zoom
# in doesn't look like it speeds up at the end.
func _fly_to(pos: Vector2, zoom: float, duration: float, hold: float):
	if _flight_tween != null && _flight_tween.is_valid():
		_flight_tween.kill()

	_flight_target_position = pos
	_flight_target_zoom = zoom

	var start_zoom: float = _current_zoom_value

	_flight_tween = create_tween()
	if hold > 0:
		_flight_tween.tween_interval(hold)
	_flight_tween.tween_property(_camera, "position", pos, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flight_tween.parallel().tween_method(
		func(t: float): _set_flight_zoom(start_zoom * pow(zoom / start_zoom, t)),
		0.0, 1.0, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_flight_tween.finished.connect(_finish_flight)


func _has_intro_path() -> bool:
	return _intro_path.size() >= 2 && _intro_path_distances[-1] > 0


# Where the camera looks at this distance along the path:
# the average of a few points around it, see
# INTRO_PATH_SMOOTHING
func _get_intro_path_position(distance: float) -> Vector2:
	var sum: Vector2 = Vector2.ZERO
	var offsets: Array[float] = [-1.0, -0.5, 0.0, 0.5, 1.0]
	for offset in offsets:
		sum += _sample_intro_path(distance + offset * INTRO_PATH_SMOOTHING)

	return sum / offsets.size()


func _sample_intro_path(distance: float) -> Vector2:
	distance = clampf(distance, 0, _intro_path_distances[-1])
	for i in range(1, _intro_path.size()):
		if distance <= _intro_path_distances[i]:
			var segment: float = _intro_path_distances[i] - _intro_path_distances[i - 1]
			var weight: float = 0.0 if segment == 0 else (distance - _intro_path_distances[i - 1]) / segment

			return _intro_path[i - 1].lerp(_intro_path[i], weight)

	return _intro_path[-1]


func _finish_flight():
	if _flight_tween != null && _flight_tween.is_valid():
		_flight_tween.kill()
	_flight_tween = null

	_camera.position = _flight_target_position
	_set_flight_zoom(_flight_target_zoom)
	_intro_is_playing = false


func _set_flight_zoom(zoom: float):
	_current_zoom_value = zoom
	update_zoom()
	camera_zoomed.emit(_current_zoom_value)


func _get_action_creep() -> Creep:
	var local_player: Player = PlayerManager.get_local_player()
	if local_player == null:
		return null

	var creep_list: Array[Creep] = []
	for creep in Utils.get_creep_list():
		if is_instance_valid(creep) && creep.get_player() != null && creep.get_player().get_team() == local_player.get_team():
			creep_list.append(creep)

	var tower_list: Array[Tower] = []
	for tower in Utils.get_tower_list():
		if is_instance_valid(tower) && tower.get_player() == local_player:
			tower_list.append(tower)

	var best_in_range: Creep = null
	var best_any: Creep = null
	for creep in creep_list:
		var progress: float = creep.get_path_progress()
		if best_any == null || progress > best_any.get_path_progress():
			best_any = creep

		if best_in_range != null && progress <= best_in_range.get_path_progress():
			continue

		var creep_pos: Vector2 = creep.get_position_wc3_2d()
		for tower in tower_list:
			if tower.get_position_wc3_2d().distance_to(creep_pos) <= tower.get_range():
				best_in_range = creep

				break

	return best_in_range if best_in_range != null else best_any


# The smallest zoom at which the screen still fits inside the
# camera limits
func _get_map_zoom_min() -> float:
	if _camera_limits_size == Vector2.ZERO:
		return ZOOM_MIN
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	var interface_size: float = Settings.get_interface_size()
	var fit: float = maxf(screen_size.x * interface_size / _camera_limits_size.x, screen_size.y * interface_size / _camera_limits_size.y)

	return maxf(ZOOM_MIN, fit)
