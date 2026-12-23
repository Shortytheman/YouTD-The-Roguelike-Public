class_name TowerPreview
extends Node2D


@export var _build_space: BuildSpace


const opaque_red := Color(1, 0, 0, 0.5)
const opaque_green := Color(0, 1, 0, 0.5)
const opaque_blue := Color(0, 0, 1, 0.5)

var _tower_id: int = 0
var _tower_sprite: Node2D = null
# Auras of the previewed tower which affect towers, as
# [TargetType, radius, color]
var _tower_aura_list: Array = []
# Towers outlined because the previewed tower's auras would
# reach them, mapped to the outline color
var _aura_highlight_map: Dictionary = {}
var _aura_highlight_pos: Vector2 = Vector2.INF

@export var _pedestal_up: Polygon2D
@export var _pedestal_right: Polygon2D
@export var _pedestal_down: Polygon2D
@export var _pedestal_left: Polygon2D
@export var _range_indicator_container: Node2D
@export var _transform_label: RichTextLabel
@export var _sprite_parent: Node2D


func set_tower(tower_id: int):
	if _tower_sprite != null:
		_sprite_parent.remove_child(_tower_sprite)
		_tower_sprite.queue_free()
		_tower_sprite = null
		
	for old_range_indicator in _range_indicator_container.get_children():
		old_range_indicator.queue_free()
	
	_tower_id = tower_id
	
	_tower_sprite = TowerSprites.get_sprite(tower_id)
	_sprite_parent.add_child(_tower_sprite)
	
	var range_data_list: Array[RangeData] = TowerProperties.get_range_data_list(tower_id)
	var local_player: Player = PlayerManager.get_local_player()
	var range_indicator_list: Array[RangeIndicator] = Utils.setup_range_indicators(range_data_list, _range_indicator_container, local_player)

	_tower_aura_list.clear()
	for aura_id in TowerProperties.get_aura_id_list(tower_id):
		var target_type: TargetType = AuraProperties.get_target_type(aura_id)
		if target_type == null || target_type.get_unit_type() != TargetType.UnitType.TOWERS:
			continue

		var aura_name_english: String = AuraProperties.get_name_english(aura_id)
		var radius: float = AuraProperties.get_aura_range(aura_id) * local_player.get_builder().get_aura_range_multiplier() + local_player.get_builder().get_range_bonus()
		var color: Color = Color.WHITE
		for range_indicator in range_indicator_list:
			if range_indicator.ability_name_english == aura_name_english:
				color = range_indicator.color
		color.a = 1.0
		_tower_aura_list.append([target_type, radius, color])

	_set_aura_highlights({})


func set_range_manual(radius: int, friendly: bool, is_attack: bool = false):
	for old_range_indicator in _range_indicator_container.get_children():
		old_range_indicator.queue_free()

	var target_type: TargetType
	if friendly:
		target_type = TargetType.new(TargetType.TOWERS)
	else:
		target_type = TargetType.new(TargetType.CREEPS)

	var range_data: RangeData = RangeData.new("", radius, target_type, is_attack)
	var range_data_list: Array[RangeData] = [range_data]
	
	var local_player: Player = PlayerManager.get_local_player()
	Utils.setup_range_indicators(range_data_list, _range_indicator_container, local_player)


func get_tower_id() -> int:
	return _tower_id


func _ready():
	visibility_changed.connect(_on_visibility_changed)


func _process(_delta: float):
	if !visible || _tower_sprite == null:
		return
	
	var mouse_pos: Vector2 = get_global_mouse_position()

# 	Show tower preview under map normally, but make it stick
# 	to tile position when mouse is hovered over a buildable
# 	tile.
	var new_position: Vector2 = VectorUtils.snap_canvas_pos_to_buildable_pos(mouse_pos)
	position = new_position

	if new_position != _aura_highlight_pos:
		_aura_highlight_pos = new_position
		_update_aura_highlights()

	var can_transform: bool = _build_space.can_transform_at_pos(mouse_pos)

	if can_transform:
		_sprite_parent.modulate = opaque_blue
	else:
		_sprite_parent.modulate = Color.WHITE
	
	_transform_label.visible = can_transform

	var local_player: Player = PlayerManager.get_local_player()
	var build_info: Array = _build_space.get_build_info_for_pos(local_player, mouse_pos)
	var polygon_list: Array = [
		_pedestal_up,
		_pedestal_right,
		_pedestal_down,
		_pedestal_left,
	]

	for i in range(0, 4):
		var quarter_tile_is_ok: bool = build_info[i]
		var pedestal: Polygon2D = polygon_list[i]

		if can_transform:
			pedestal.color = opaque_blue
		elif quarter_tile_is_ok:
			pedestal.color = Color(Color.GREEN, 0.5)
		else:
			pedestal.color = Color(Color.RED, 0.5)


# Outlines the towers which the previewed tower's auras would
# affect if it was built here, each in the color of its
# aura's range circle
func _update_aura_highlights():
	var new_highlight_map: Dictionary = {}
	if visible && !_tower_aura_list.is_empty():
		var local_player: Player = PlayerManager.get_local_player()
#		NOTE: same conversion as Utils.get_tower_at_canvas_pos()
		var center_wc3: Vector2 = VectorUtils.canvas_to_wc3_2d(position + Vector2(0, Constants.TILE_SIZE.y))
		var replaced_tower: Tower = Utils.get_tower_at_canvas_pos(position)

		for aura in _tower_aura_list:
			var target_type: TargetType = aura[0]
			var radius: float = Utils.apply_unit_range_extension(aura[1], target_type)
			var color: Color = aura[2]
			for node in get_tree().get_nodes_in_group("towers"):
				var tower: Tower = node as Tower
				if tower == null || tower == replaced_tower || tower.is_queued_for_deletion() || new_highlight_map.has(tower):
					continue
				if !target_type.match(tower):
					continue
				if target_type.player_towers_is_set() && tower.get_player() != local_player:
					continue
				if !VectorUtils.in_range(center_wc3, tower.get_position_wc3_2d(), radius):
					continue
				new_highlight_map[tower] = color

	_set_aura_highlights(new_highlight_map)


func _set_aura_highlights(new_highlight_map: Dictionary):
	for tower in _aura_highlight_map:
		if is_instance_valid(tower) && !new_highlight_map.has(tower):
			tower.set_aura_highlight(Color.TRANSPARENT)
	for tower in new_highlight_map:
		tower.set_aura_highlight(new_highlight_map[tower])
	_aura_highlight_map = new_highlight_map


func _on_visibility_changed():
	_aura_highlight_pos = Vector2.INF
	if !visible:
		_set_aura_highlights({})
