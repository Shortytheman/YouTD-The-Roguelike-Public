extends TowerBehavior


# Unique hybrid tower, Ice + Iron: every kill and every 3rd hit
# stores an ice block. Every 10 seconds it fires all stored blocks at creeps
# in range. Slowed creeps in range have more item chance.


var loot_bt: BuffType
var multiboard: MultiboardValues

const MAX_BLOCKS: int = 30
const VOLLEY_PERIOD: float = 10.0
const BLOCK_RATIO: float = 1.5
const ITEM_CHANCE: float = 0.3
# Hits store ice blocks too, one for this many hits
const HITS_PER_BLOCK: int = 3


func load_triggers(triggers: BuffType):
	triggers.add_event_on_kill(on_kill)
	triggers.add_event_on_damage(on_damage)
	triggers.add_periodic_event(volley, VOLLEY_PERIOD)
	triggers.add_periodic_event(mark_slowed, 0.5)


func tower_init():
	loot_bt = BuffType.new("vault_loot_bt", 1.0, 0, false, self)
	var loot_mod: Modifier = Modifier.new()
	loot_mod.add_modification(ModificationType.enm.MOD_ITEM_CHANCE_ON_DEATH, ITEM_CHANCE, ITEM_CHANCE * HybridTowerHelpers.SUPPORT_GROWTH)
	loot_bt.set_buff_modifier(loot_mod)
	loot_bt.set_hidden()

	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Ice blocks")


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "%d/%d" % [tower.user_int, MAX_BLOCKS])

	return multiboard


func on_kill(_event: Event):
	tower.user_int = mini(tower.user_int + 1, MAX_BLOCKS)


func volley(_event: Event):
	var creeps: Array[Unit] = HybridTowerHelpers.creeps_in_range(tower, tower.get_range())
	if creeps.is_empty() || tower.user_int == 0:
		return

	CombatLog.log_ability(tower, null, "Cold Storage")
	var damage: float = tower.get_current_attack_damage_with_bonus() * BLOCK_RATIO
	for i in range(tower.user_int):
		var target: Unit = creeps[Globals.synced_rng.randi_range(0, creeps.size() - 1)]
		if !Utils.unit_is_valid(target):
			continue
		Effect.create_simple_at_unit("res://src/effects/frost_armor_damage.tscn", target)
		HybridTowerHelpers.spell(tower, target, damage)
	tower.user_int = 0


func mark_slowed(_event: Event):
	for creep in HybridTowerHelpers.creeps_in_range(tower, tower.get_range()):
		if HybridTowerHelpers.is_slowed(creep):
			loot_bt.apply_custom_timed(tower, creep, HybridTowerHelpers.growth(tower), 1.0)


func on_damage(event: Event):
	if !event.is_main_target():
		return

	tower.user_int2 += 1
	if tower.user_int2 % HITS_PER_BLOCK == 0:
		tower.user_int = mini(tower.user_int + 1, MAX_BLOCKS)
