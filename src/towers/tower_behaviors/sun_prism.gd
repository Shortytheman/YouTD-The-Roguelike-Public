extends TowerBehavior


# Hybrid tower, Astral + Fire: each hit on the same creep deals
# more damage than the last (Focus). Towers nearby deal more
# damage (Radiance).


var radiance_bt: BuffType


func get_tier_stats() -> Dictionary:
	return {
		1: {max_focus = 7, radiance = 0.08},
		2: {max_focus = 10, radiance = 0.12},
	}

const FOCUS_PER_HIT: float = 0.06
const RADIANCE_RANGE: float = 400

var _focus_target: Unit = null
var _focus: int = 0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)
	triggers.add_periodic_event(radiate, 1.0)


func tower_init():
	radiance_bt = BuffType.new("sun_radiance_bt", 1.5, 0, true, self)
	var radiance_mod: Modifier = Modifier.new()
	radiance_mod.add_modification(ModificationType.enm.MOD_DAMAGE_ADD_PERC, _stats.radiance, _stats.radiance * HybridTowerHelpers.SUPPORT_GROWTH)
	radiance_bt.set_buff_modifier(radiance_mod)
	radiance_bt.set_buff_icon("res://resources/icons/generic_icons/polar_star.tres")
	radiance_bt.set_buff_tooltip("Radiance\nDeals more damage.")


func on_damage(event: Event):
	if !event.is_main_target():
		return

	var target: Unit = event.get_target()
	if target == _focus_target:
		_focus = mini(_focus + 1, _stats.max_focus)
	else:
		_focus_target = target
		_focus = 0
	event.damage *= 1.0 + HybridTowerHelpers.grow(tower, FOCUS_PER_HIT) * _focus


func radiate(_event: Event):
	HybridTowerHelpers.buff_towers_in_range(tower, radiance_bt, RADIANCE_RANGE, HybridTowerHelpers.growth(tower), 1.5)
