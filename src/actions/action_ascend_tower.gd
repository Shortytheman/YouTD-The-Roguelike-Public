class_name ActionAscendTower


# Ascends a tower at max level with one of its choices, see
# Ascension


static func make(tower_unit_id_arg: int, bonus: Ascension.Bonus) -> Action:
	var action: Action = Action.new({
		Action.Field.TYPE: Action.Type.ASCEND_TOWER,
		Action.Field.UID: tower_unit_id_arg,
		Action.Field.CLICKED_INDEX: bonus,
		})

	return action


static func execute(action: Dictionary, player: Player):
	var tower_uid: int = action[Action.Field.UID]
	var bonus: int = action[Action.Field.CLICKED_INDEX]

	var tower: Tower = GroupManager.get_by_uid("towers", tower_uid) as Tower
	if tower == null || tower.get_player() != player:
		return

	if !tower.can_ascend():
		Utils.add_ui_error(player, "The tower must be at max level to ascend.")

		return

#	NOTE: only one of the offered choices
	if !Ascension.get_choices(tower).has(bonus):
		return

	tower.ascend(bonus as Ascension.Bonus)
