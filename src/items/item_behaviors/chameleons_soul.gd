extends ItemBehavior


# A hybrid tower gets the bonus of both of its elements


const _ELEMENT_MODS: Dictionary = {
	Element.enm.ASTRAL: [ModificationType.enm.MOD_EXP_RECEIVED, 1.00],
	Element.enm.DARKNESS: [ModificationType.enm.MOD_SPELL_DAMAGE_DEALT, 0.45],
	Element.enm.NATURE: [ModificationType.enm.MOD_ATK_CRIT_CHANCE, 0.10],
	Element.enm.FIRE: [ModificationType.enm.MOD_DAMAGE_ADD_PERC, 0.40],
	Element.enm.ICE: [ModificationType.enm.MOD_BUFF_DURATION, 0.50],
	Element.enm.STORM: [ModificationType.enm.MOD_ATTACKSPEED, 0.25],
	Element.enm.IRON: [ModificationType.enm.MOD_ITEM_CHANCE_ON_KILL, 0.30],
}


func on_drop():
	_apply(item.get_carrier(), -1.0)


func on_pickup():
	_apply(item.get_carrier(), 1.0)


func _apply(tower: Tower, sign_value: float):
	for element in HybridTowers.get_elements(tower.get_id()):
		if !_ELEMENT_MODS.has(element):
			continue

		var mod: Array = _ELEMENT_MODS[element]
		tower.modify_property(mod[0], mod[1] * sign_value)
