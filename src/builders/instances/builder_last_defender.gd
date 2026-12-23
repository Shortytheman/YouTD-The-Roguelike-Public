extends Builder


func apply_to_player(player: Player):
	var team: Team = player.get_team()
	team.modify_lives(1 - team.get_lives_percent())


func _get_tower_modifier() -> Modifier:
	var mod: Modifier = Modifier.new()
	mod.add_modification(ModificationType.enm.MOD_ATTACKSPEED, 0.25, 0.0)
	mod.add_modification(ModificationType.enm.MOD_ITEM_CHANCE_ON_KILL, 0.50, 0.0)
	mod.add_modification(ModificationType.enm.MOD_ITEM_QUALITY_ON_KILL, 0.50, 0.0)

	return mod
