class_name ActionAutooil


# Turns autooil of one oil type on or off for a tower: new
# oils of that type are then put on the tower when they drop.
# Each oil type goes to one tower, turning it on for a tower
# turns it off for the tower that had it.


static func make(tower_uid: int, oil_type: String) -> Action:
	var action: Action = Action.new({
		Action.Field.TYPE: Action.Type.AUTOOIL,
		Action.Field.UID: tower_uid,
		Action.Field.OIL_TYPE: oil_type,
		})

	return action


static func execute(action: Dictionary, player: Player):
	var tower: Tower = GroupManager.get_by_uid("towers", action[Action.Field.UID]) as Tower
	var oil_type: String = action[Action.Field.OIL_TYPE]
	if tower == null || tower.get_player() != player || !AutoOil.get_oil_type_is_valid(oil_type):
		return

	if player.get_autooil_tower_for_type(oil_type) == tower:
		player.set_autooil_for_tower(oil_type, null)
	else:
		player.set_autooil_for_tower(oil_type, tower)

	EventBus.autooil_changed.emit()
