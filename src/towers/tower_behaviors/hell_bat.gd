extends TowerBehavior


# NOTE: [ORIGINAL_GAME_DEVIATION] The original tower was
# strong at night and weak during the day. This game has no
# day and night, so the tower is in the middle all the time
# ("dusk"): its abilities are halfway between the original
# night and day values. Engulfing Darkness gives the night
# values for 5 seconds, like it made it night in the
# original.


var darkness_bt: BuffType
var swarm_st: SpellType


func get_tier_stats() -> Dictionary:
	return {
		1: {swarm_damage = 400, swarm_damage_add = 10, swarm_damage_darkness = 600, swarm_damage_darkness_add = 15, attack_damage_add = 0.003, attack_damage_darkness_add = 0.004},
		2: {swarm_damage = 1100, swarm_damage_add = 30, swarm_damage_darkness = 1650, swarm_damage_darkness_add = 45, attack_damage_add = 0.0045, attack_damage_darkness_add = 0.006},
		3: {swarm_damage = 1800, swarm_damage_add = 60, swarm_damage_darkness = 2700, swarm_damage_darkness_add = 90, attack_damage_add = 0.006, attack_damage_darkness_add = 0.008},
	}

const ON_ATTACK_CHANCE: float = 0.15
const ON_ATTACK_CHANCE_ADD: float = 0.002
const ENGULFING_DARKNESS_DURATION: float = 5.0
const ATTACK_DAMAGE: float = 1.0
const ATTACK_DAMAGE_DARKNESS: float = 1.5
const SWARM_START_RADIUS: float = 100
const SWARM_END_RADIUS: float = 300


func load_triggers(triggers: BuffType):
	triggers.add_event_on_attack(on_attack)
	triggers.add_event_on_damage(on_damage)


func tower_init():
	darkness_bt = BuffType.new("darkness_bt", ENGULFING_DARKNESS_DURATION, 0, true, self)
	darkness_bt.set_buff_icon("res://art/icons/ability_unique/engulfing_darkness.png")
#	A painted icon, not tinted with the element color
	darkness_bt.set_buff_icon_color(Color.WHITE)
	darkness_bt.set_buff_tooltip(tr("E2YG"))

#	NOTE: setting damage to "1.0" here because value for
#	actual damage is passed when spell is casted as
#	"damage_ratio"
	swarm_st = SpellType.new(SpellType.Name.CARRION_SWARM, 3.0, self)
	swarm_st.data.swarm.damage = 1.0
	swarm_st.data.swarm.start_radius = SWARM_START_RADIUS
	swarm_st.data.swarm.end_radius = SWARM_END_RADIUS
	swarm_st.data.swarm.travel_distance = 1200
	swarm_st.data.swarm.effect_path = "res://src/effects/hell_bat_swarm.tscn"


func on_attack(event: Event):
	var level: int = tower.get_level()
	var target: Unit = event.get_target()
	var chance: float = ON_ATTACK_CHANCE + ON_ATTACK_CHANCE_ADD * level

	if !tower.calc_chance(chance):
		return

	CombatLog.log_ability(tower, target, "Bat Swarm")

	var damage_ratio: int
	if is_engulfed():
		damage_ratio = _stats.swarm_damage_darkness + _stats.swarm_damage_darkness_add * level
	else:
		damage_ratio = _stats.swarm_damage + _stats.swarm_damage_add * level

	swarm_st.target_cast_from_caster(tower, target, damage_ratio, tower.calc_spell_crit_no_bonus())


func on_damage(event: Event):
	var level: int = tower.get_level()
	var damage_ratio: float
	if is_engulfed():
		damage_ratio = ATTACK_DAMAGE_DARKNESS + _stats.attack_damage_darkness_add * level
	else:
		damage_ratio = ATTACK_DAMAGE + _stats.attack_damage_add * level

	event.damage *= damage_ratio


func on_autocast(_event: Event):
	darkness_bt.apply(tower, tower, tower.get_level())


# Engulfing Darkness is active
func is_engulfed() -> bool:
	return tower.get_buff_of_type(darkness_bt) != null
