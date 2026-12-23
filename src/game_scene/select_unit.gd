class_name SelectUnit extends Node

# Implements logic for hovering and selecting units. Needed
# because only one unit may be hovered or selected at a
# time.

signal selected_unit_changed(prev_unit: Unit)


var _units_under_mouse_list: Array[Unit] = []
var _hovered_unit: Unit = null
var _selected_unit: Unit = null

@export var _game_client: GameClient


#########################
###     Built-in      ###
#########################

func _ready():
	EventBus.mouse_entered_unit.connect(_on_mouse_entered_unit)
	EventBus.mouse_exited_unit.connect(_on_mouse_exited_unit)


# Overlapping units: moving onto or off a platform inside them
# changes which one is hovered, see update_hovered_unit()
func _input(event: InputEvent):
	if event is InputEventMouseMotion && _units_under_mouse_list.size() > 1 && _pick_hovered_unit() != _hovered_unit:
		update_hovered_unit()


#########################
###       Public      ###
#########################

func set_selected_unit(new_selected_unit: Unit):
	var old_selected_unit: Unit = _selected_unit

	if old_selected_unit != null:
		old_selected_unit.set_selected(false)
		old_selected_unit.tree_exited.disconnect(_on_selected_unit_tree_exited)

	if new_selected_unit != null:
		new_selected_unit.set_selected(true)

		if !new_selected_unit.tree_exited.is_connected(_on_selected_unit_tree_exited):
			new_selected_unit.tree_exited.connect(_on_selected_unit_tree_exited.bind(new_selected_unit))

	_selected_unit = new_selected_unit
	selected_unit_changed.emit(old_selected_unit)

# 	NOTE: this part syncs selection in multiplayer
	var unit_id: int
	if new_selected_unit != null:
		unit_id = new_selected_unit.get_uid()
	else:
		unit_id = -1
	var action: Action = ActionSelectUnit.make(unit_id)
	_game_client.add_action(action)


func get_selected_unit() -> Unit:
	return _selected_unit


func get_hovered_unit() -> Unit:
	return _hovered_unit


func update_hovered_unit():
	var old_hovered_unit: Unit = _hovered_unit

	if old_hovered_unit != null:
		old_hovered_unit.set_hovered(false)
		_hovered_unit = null

	var new_hovered_unit: Unit = _pick_hovered_unit()
	if new_hovered_unit != null:
		new_hovered_unit.set_hovered(true)
		_hovered_unit = new_hovered_unit


# The unit under the mouse that gets hovered: a tower whose
# platform is under the mouse, so small towers behind tall
# ones can be clicked and given items, otherwise the one in
# front (higher y)
func _pick_hovered_unit() -> Unit:
	if _units_under_mouse_list.is_empty():
		return null

	_units_under_mouse_list.sort_custom(func(a, b): return a.get_position_canvas().y > b.get_position_canvas().y)

	if _units_under_mouse_list.size() > 1:
		var mouse_pos: Vector2 = _units_under_mouse_list[0].get_global_mouse_position()
		for unit in _units_under_mouse_list:
			if unit is Tower && (unit as Tower).is_canvas_point_on_platform(mouse_pos):
				return unit

	return _units_under_mouse_list[0]


#########################
###     Callbacks     ###
#########################

func _on_mouse_entered_unit(unit: Unit):
	_units_under_mouse_list.append(unit)
	if !unit.tree_exited.is_connected(_on_hovered_unit_tree_exited):
		unit.tree_exited.connect(_on_hovered_unit_tree_exited.bind(unit))
	update_hovered_unit()


func _on_mouse_exited_unit(unit: Unit):
	_units_under_mouse_list.erase(unit)
	if unit.tree_exited.is_connected(_on_hovered_unit_tree_exited):
		unit.tree_exited.disconnect(_on_hovered_unit_tree_exited)
	update_hovered_unit()


# NOTE: Need this slot because "mouse_exited" signal doesn't
# get emitted when units exit the tree because of
# queue_free().
func _on_selected_unit_tree_exited(unit: Unit):
	var selected_unit_is_being_removed: bool = _selected_unit == unit
	if selected_unit_is_being_removed:
		set_selected_unit(null)


func _on_hovered_unit_tree_exited(unit: Unit):
	if _units_under_mouse_list.has(unit):
		_units_under_mouse_list.erase(unit)
		update_hovered_unit()
