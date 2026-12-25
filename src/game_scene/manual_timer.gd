class_name ManualTimer extends Node

# ManualTimer must be used instead of native Timer for
# everything except UI. ManualTimer ensures multiplayer
# determinism because it is updated inside the game client
# tick. ManualTimer has the same API as native Timer.


signal timeout()

var _uid: int = 0

# NOTE: need all of these getsets to have same API as native
# Timer
var time_left: float: get = get_time_left
@export var wait_time: float = 1.0: get = get_wait_time, set = set_wait_time
@export var one_shot: bool = false: get = is_one_shot, set = set_one_shot
@export var autostart: bool = false: get = has_autostart, set = set_autostart
var _stopped: bool = true
var paused: bool: get = is_paused, set = set_paused
# NOTE: update() uses these directly, going through the getters
# above is slow and there are over a thousand timers late in a
# run
var _time_left: float = 0.0
var _paused: bool = false


#########################
###     Built-in      ###
#########################

func _ready():
	_uid = UidMaxTracker.get_uid_max_and_increment(UidMaxTracker.Type.MANUAL_TIMER)

	add_to_group("manual_timers")

	if autostart:
		start()


#########################
###       Public      ###
#########################

func set_autostart(value: bool):
	autostart = value


func has_autostart() -> bool:
	return autostart


func set_wait_time(value: float):
	wait_time = value


func get_wait_time() -> float:
	return wait_time


func set_one_shot(value: bool):
	one_shot = value


func is_one_shot() -> bool:
	return one_shot


func set_paused(value: bool):
	_paused = value


func is_paused() -> bool:
	return _paused


func start(new_wait_time: float = wait_time):
	wait_time = new_wait_time
	_time_left = new_wait_time
	_stopped = false


func stop():
	_time_left = wait_time
	_stopped = true


func update(delta: float):
	if _stopped || _paused:
		return

	_time_left -= delta

#	NOTE: floats can be off from 0 by a small amount, this is
#	the amount that is_zero_approx() uses
	if _time_left >= 0.00001:
		return

	if is_zero_approx(_time_left):
		_time_left = 0

	if one_shot:
		_stopped = true
	else:
		_time_left = wait_time

	timeout.emit()


func is_stopped() -> bool:
	return _stopped


func get_time_left() -> float:
	return _time_left


func get_uid() -> int:
	return _uid
