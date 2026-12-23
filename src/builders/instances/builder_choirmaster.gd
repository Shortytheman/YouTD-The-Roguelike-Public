extends Builder


func _init():
	_aura_range_multiplier = 1.25


func _get_tower_modifier() -> Modifier:
	var mod: Modifier = Modifier.new()
	mod.add_modification(ModificationType.enm.MOD_DAMAGE_ADD_PERC, -0.10, 0.0)

	return mod
