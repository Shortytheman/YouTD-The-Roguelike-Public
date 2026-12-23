extends TowerBehavior


# Unique hybrid tower, Storm + Darkness: its chains grow
# stronger with every jump instead of weaker (see the tower
# table). A creep it kills releases more bolts of void.


const VOID_BOLTS: int = 2
const VOID_BOLT_RANGE: float = 500
const VOID_BOLT_RATIO: float = 1.0


func load_triggers(triggers: BuffType):
	triggers.add_event_on_kill(on_kill)


func on_kill(event: Event):
	var dead: Unit = event.get_target()
	var center: Vector2 = dead.get_position_wc3_2d()
	var nearby: Array[Unit] = HybridTowerHelpers.creeps_near(tower, center, VOID_BOLT_RANGE)
	nearby.erase(dead)
	Utils.sort_unit_list_by_distance(nearby, center)
	var damage: float = tower.get_current_attack_damage_with_bonus() * VOID_BOLT_RATIO
	for creep in nearby.slice(0, VOID_BOLTS):
		var lightning: InterpolatedSprite = InterpolatedSprite.create_from_unit_to_unit(InterpolatedSprite.LIGHTNING, dead, creep)
		lightning.modulate = Color.MEDIUM_PURPLE
		lightning.set_lifetime(0.3)
		HybridTowerHelpers.spell(tower, creep, damage)
