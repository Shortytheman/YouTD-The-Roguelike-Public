extends Builder


func _init():
	_boon_offer_bonus = 1


func _get_creep_modifier() -> Modifier:
	var mod: Modifier = Modifier.new()
	mod.add_modification(ModificationType.enm.MOD_HP_PERC, 0.20, 0.0)

	return mod
