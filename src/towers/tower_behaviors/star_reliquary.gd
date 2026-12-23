extends TowerBehavior


# Hybrid tower, Darkness + Astral: creeps killed in its range
# light stars above it. Every star gives towers nearby more
# attack and spell damage and makes its own attacks stronger. An upgrade keeps
# the stars.


var star_bt: BuffType
var multiboard: MultiboardValues


func get_tier_stats() -> Dictionary:
	return {
		1: {max_stars = 20},
		2: {max_stars = 30},
	}

const KILLS_PER_STAR: int = 5
# Attack damage and spell damage for towers nearby, per star
const DAMAGE_PER_STAR: float = 0.0075
const OWN_DAMAGE_PER_STAR: float = 0.0075
const STAR_RANGE: float = 450

func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)
	triggers.add_periodic_event(shine, 1.0)


func tower_init():
	star_bt = BuffType.new("reliquary_star_bt", 1.5, 0, true, self)
	var star_mod: Modifier = Modifier.new()
	star_mod.add_modification(ModificationType.enm.MOD_DAMAGE_ADD_PERC, 0, DAMAGE_PER_STAR)
	star_mod.add_modification(ModificationType.enm.MOD_SPELL_DAMAGE_DEALT, 0, DAMAGE_PER_STAR)
	star_bt.set_buff_modifier(star_mod)
	star_bt.set_buff_icon("res://resources/icons/generic_icons/polar_star.tres")
	star_bt.set_buff_tooltip("Soul Stars\nMore attack and spell damage for every star of a Star Reliquary nearby.")

	multiboard = MultiboardValues.new(2)
	multiboard.set_key(0, "Stars")
	multiboard.set_key(1, "Kills to next star")


# Stars carry over from the previous tier
func on_create(preceding: Tower):
	HybridTowerHelpers.listen_to_deaths_in_range(tower, on_creep_death)
	if preceding != null && preceding.get_family() == tower.get_family():
		tower.user_int = preceding.user_int


func on_destruct():
	HybridTowerHelpers.stop_listening(tower)


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "%d/%d" % [get_stars(), _stats.max_stars])
	multiboard.set_value(1, str(KILLS_PER_STAR - tower.user_int % KILLS_PER_STAR) if get_stars() < _stats.max_stars else "-")

	return multiboard


func get_stars() -> int:
	return mini(tower.user_int / KILLS_PER_STAR, _stats.max_stars)


func on_damage(event: Event):
	event.damage *= 1.0 + HybridTowerHelpers.grow(tower, OWN_DAMAGE_PER_STAR) * get_stars()


func on_creep_death(_creep: Unit):
	var stars_before: int = get_stars()
	tower.user_int += 1
	if get_stars() > stars_before:
		CombatLog.log_ability(tower, null, "Soul Star")
		Effect.create_simple_at_unit("res://src/effects/starfall_target.tscn", tower)


func shine(_event: Event):
	var stars: int = get_stars()
	if stars > 0:
#		NOTE: the buff level is the stars, grown by the tower's
#		level and Attunement like other support auras
		var level: int = roundi(HybridTowerHelpers.grow(tower, stars))
		HybridTowerHelpers.buff_towers_in_range(tower, star_bt, STAR_RANGE, level, 1.5)
