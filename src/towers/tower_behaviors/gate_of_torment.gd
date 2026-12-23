extends TowerBehavior


# Unique hybrid tower, Darkness + Fire: creeps dying in its
# range explode, hurting the creeps around them. Every
# explosion adds a soul, which makes the next ones stronger.


var multiboard: MultiboardValues

const EXPLOSION_HEALTH_RATIO: float = 0.08
const EXPLOSION_RANGE: float = 250
const BONUS_PER_SOUL: float = 0.01
const MAX_SOULS: int = 100


func tower_init():
	multiboard = MultiboardValues.new(1)
	multiboard.set_key(0, "Damned souls")


func on_create(_preceding: Tower):
	HybridTowerHelpers.listen_to_deaths_in_range(tower, on_creep_death)


func on_destruct():
	HybridTowerHelpers.stop_listening(tower)


func on_tower_details() -> MultiboardValues:
	multiboard.set_value(0, "%d/%d" % [tower.user_int, MAX_SOULS])

	return multiboard


func on_creep_death(creep: Unit):
	var damage: float = creep.get_overall_health() * EXPLOSION_HEALTH_RATIO * (1.0 + BONUS_PER_SOUL * tower.user_int)
	var center: Vector2 = creep.get_position_wc3_2d()
	Effect.create_simple("res://src/effects/projectile_explosion_darkness.tscn", center)
	for other in HybridTowerHelpers.creeps_near(tower, center, EXPLOSION_RANGE):
		if other != creep:
			HybridTowerHelpers.spell(tower, other, damage)
	tower.user_int = mini(tower.user_int + 1, MAX_SOULS)
