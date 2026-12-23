extends Builder


func _init():
	_transmute_keep_chance = 0.25


func _get_tower_modifier() -> Modifier:
	var mod: Modifier = Modifier.new()
	mod.add_modification(ModificationType.enm.MOD_ITEM_CHANCE_ON_KILL, -0.10, 0.0)

	return mod
