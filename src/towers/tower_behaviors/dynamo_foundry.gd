extends TowerBehavior


# Unique hybrid tower, Storm + Iron: every attack adds a
# charge. At full charge it discharges into every creep in
# range, more for every item it carries, and the creeps it
# kills have better item quality.


var loot_bt: BuffType
var multiboard: MultiboardValues

const CHARGES_TO_DISCHARGE: int = 60
const DISCHARGE_RATIO: float = 3.0
const RATIO_PER_ITEM: float = 0.15
const ITEM_QUALITY: float = 0.25
# Lightning drawn to at most this many creeps, the rest are
# still hit
const MAX_DRAWN_ARCS: int = 12


func load_triggers(triggers: BuffType):
	triggers.add_event_on_attack(on_attack)


func tower_init():
	loot_bt = BuffType.new("dynamo_loot_bt", 1.0, 0, false, self)
	var loot_mod: Modifier = Modifier.new()
	loot_mod.add_modification(ModificationType.enm.MOD_ITEM_QUALITY_ON_DEATH, ITEM_QUALITY, ITEM_QUALITY * HybridTowerHelpers.SUPPORT_GROWTH)
	loot_bt.set_buff_modifier(loot_mod)
	loot_bt.set_hidden()

	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Charge")


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "%d/%d" % [tower.user_int, CHARGES_TO_DISCHARGE])

	return multiboard


func on_attack(_event: Event):
	tower.user_int += 1
	if tower.user_int < CHARGES_TO_DISCHARGE:
		return
	tower.user_int = 0

	var creeps: Array[Unit] = HybridTowerHelpers.creeps_in_range(tower, tower.get_range())
	if creeps.is_empty():
		return

	CombatLog.log_ability(tower, null, "Discharge")
	var ratio: float = DISCHARGE_RATIO * (1.0 + RATIO_PER_ITEM * tower.get_item_count())
	var damage: float = tower.get_current_attack_damage_with_bonus() * ratio
	for i in creeps.size():
		var creep: Unit = creeps[i]
		if i < MAX_DRAWN_ARCS:
			var lightning: InterpolatedSprite = InterpolatedSprite.create_from_unit_to_unit(InterpolatedSprite.LIGHTNING, tower, creep)
			lightning.set_lifetime(0.4)
		loot_bt.apply(tower, creep, HybridTowerHelpers.growth(tower))
		HybridTowerHelpers.spell(tower, creep, damage)
