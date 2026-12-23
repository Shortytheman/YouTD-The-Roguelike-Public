extends TowerBehavior


# Unique hybrid tower, Fire + Iron: every hit and kill heats it
# up (more damage), the heat cools down over time. At full heat it
# overheats and attacks much faster for a while. Creeps it hits
# drop better items if they die soon after.


var heat_bt: BuffType
var overheat_bt: BuffType
var loot_bt: BuffType

const DAMAGE_PER_HEAT: float = 0.02
const HEAT_PER_HIT: int = 1
const HEAT_PER_KILL: int = 5
const MAX_HEAT: int = 100
const OVERHEAT_DURATION: float = 5.0
const OVERHEAT_SPEED: float = 2.0
# While overheated, hits splash this part of their damage
const OVERHEAT_SPLASH_RATIO: float = 0.5
const OVERHEAT_SPLASH_RANGE: float = 250
const ITEM_QUALITY: float = 0.2


func load_triggers(triggers: BuffType):
	triggers.add_event_on_kill(on_kill)
	triggers.add_event_on_damage(on_damage)
	triggers.add_periodic_event(cool_down, 1.0)


func tower_init():
	heat_bt = BuffType.new("forge_heat_bt", 999, 0, true, self)
	var heat_mod: Modifier = Modifier.new()
	heat_mod.add_modification(ModificationType.enm.MOD_DAMAGE_ADD_PERC, 0, DAMAGE_PER_HEAT)
	heat_bt.set_buff_modifier(heat_mod)
	heat_bt.set_buff_icon("res://resources/icons/generic_icons/flame.tres")
	heat_bt.set_buff_tooltip("Heat\nMore damage for every point of heat.")

	overheat_bt = BuffType.new("forge_overheat_bt", OVERHEAT_DURATION, 0, true, self)
	var overheat_mod: Modifier = Modifier.new()
	overheat_mod.add_modification(ModificationType.enm.MOD_ATTACKSPEED, OVERHEAT_SPEED, OVERHEAT_SPEED * HybridTowerHelpers.SUPPORT_GROWTH)
	overheat_bt.set_buff_modifier(overheat_mod)
	overheat_bt.set_buff_icon("res://resources/icons/generic_icons/burning_meteor.tres")
	overheat_bt.set_buff_tooltip("Overheat\nAttacks three times as fast.")

	loot_bt = BuffType.new("forge_loot_bt", 1.0, 0, false, self)
	var loot_mod: Modifier = Modifier.new()
	loot_mod.add_modification(ModificationType.enm.MOD_ITEM_QUALITY_ON_DEATH, ITEM_QUALITY, ITEM_QUALITY * HybridTowerHelpers.SUPPORT_GROWTH)
	loot_bt.set_buff_modifier(loot_mod)
	loot_bt.set_hidden()


func on_kill(_event: Event):
	_add_heat(HEAT_PER_KILL)


func _add_heat(amount: int):
	if tower.get_buff_of_type(overheat_bt) != null:
		return

	tower.user_int = mini(tower.user_int + amount, MAX_HEAT)
	if tower.user_int >= MAX_HEAT:
		CombatLog.log_ability(tower, null, "Overheat")
		tower.user_int = 0
		overheat_bt.apply(tower, tower, HybridTowerHelpers.growth(tower))
		Effect.create_simple_at_unit("res://src/effects/firelord_death_explode.tscn", tower)
	_update_heat()


func on_damage(event: Event):
	loot_bt.apply(tower, event.get_target(), HybridTowerHelpers.growth(tower))
	if !event.is_main_target():
		return

	_add_heat(HEAT_PER_HIT)
#	Overheated hits splash molten metal around the target
	var target: Unit = event.get_target()
	if tower.get_buff_of_type(overheat_bt) != null:
		Effect.create_simple_at_unit("res://src/effects/projectile_explosion_fire.tscn", target)
		HybridTowerHelpers.damage_around(tower, target.get_position_wc3_2d(), OVERHEAT_SPLASH_RANGE, event.damage * OVERHEAT_SPLASH_RATIO)


func cool_down(_event: Event):
	if tower.user_int > 0:
		tower.user_int -= 1
		_update_heat()


func _update_heat():
	var buff: Buff = tower.get_buff_of_type(heat_bt)
	if tower.user_int == 0:
		if buff != null:
			buff.remove_buff()

		return

	buff = heat_bt.apply(tower, tower, tower.user_int)
	if buff != null:
		buff.set_displayed_stacks(tower.user_int)
