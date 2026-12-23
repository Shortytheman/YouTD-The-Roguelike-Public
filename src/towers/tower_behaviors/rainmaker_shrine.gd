extends TowerBehavior


# Hybrid tower, Storm + Nature: attacks several creeps at once
# (see the tower table) and soaks them: soaked creeps take more
# damage from Storm and Nature towers.
#
# A support tower, so it grows as one: levels and Attunement
# make Soaked stronger instead of its damage, and every
# WAVES_PER_TARGET waves of Attunement it attacks one more
# creep, see HybridTowers.SUPPORT_FAMILIES.


var soaked_bt: BuffType

const SOAKED_DURATION: float = 4.0
const STORM_DAMAGE: float = 0.2
# Soaked grows this much per tower level and per wave of
# Attunement
const SOAK_PER_STACK: float = 0.005
const WAVES_PER_TARGET: int = 15
const MAX_EXTRA_TARGETS: int = 3

var _base_target_count: int = 1


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)


func tower_init():
	soaked_bt = BuffType.new("rain_soaked_bt", SOAKED_DURATION, 0, false, self)
	var soaked_mod: Modifier = Modifier.new()
	soaked_mod.add_modification(ModificationType.enm.MOD_DMG_FROM_STORM, STORM_DAMAGE, SOAK_PER_STACK)
	soaked_mod.add_modification(ModificationType.enm.MOD_DMG_FROM_NATURE, STORM_DAMAGE, SOAK_PER_STACK)
	soaked_bt.set_buff_modifier(soaked_mod)
	soaked_bt.set_buff_icon("res://resources/icons/generic_icons/aquarius.tres")
	soaked_bt.set_buff_tooltip("Soaked\nTakes more damage from Storm and Nature towers.")

	_base_target_count = tower.get_target_count() - tower.get_target_count_from_item()
	on_attunement_changed()


# Called by Tower when it gains Attunement
func on_attunement_changed():
	var extra_targets: int = mini(tower.get_attunement() / WAVES_PER_TARGET, MAX_EXTRA_TARGETS)
	tower.set_target_count(_base_target_count + extra_targets)


func on_damage(event: Event):
	soaked_bt.apply(tower, event.get_target(), tower.get_level() + tower.get_attunement())


static func get_soak(level: int, attunement: int) -> float:
	return STORM_DAMAGE + SOAK_PER_STACK * (level + attunement)
