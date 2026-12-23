extends TowerBehavior


# Unique hybrid tower, Nature + Darkness: applies Rot like the
# Blight Mire and deals more damage for every Rot stack on its
# target. A creep dying in its range leaves a corpse flower that
# rots the creeps walking past it.


const BlightMire = preload("res://src/towers/tower_behaviors/blight_mire.gd")

var rot_bt: BuffType

const DAMAGE_PER_STACK: float = 0.06
const FLOWER_DURATION: float = 4.0
const FLOWER_RADIUS: float = 150
const FLOWER_STACKS: int = 3

# Each flower: {pos, time_left, rotted}
var _flowers: Array = []

func load_triggers(triggers: BuffType):
	triggers.add_event_on_damage(on_damage)
	triggers.add_periodic_event(check_flowers, 0.25)


func tower_init():
	rot_bt = BlightMire.make_rot_type(self, "bloom_rot_bt")

func on_damage(event: Event):
	var target: Unit = event.get_target()
	var buff: Buff = target.get_buff_of_type(rot_bt)
	var stacks: int = buff.get_level() if buff != null else 0
	event.damage *= 1.0 + HybridTowerHelpers.grow(tower, DAMAGE_PER_STACK) * stacks
	BlightMire.add_rot(rot_bt, tower, target, 1)


func on_create(_preceding: Tower):
	HybridTowerHelpers.listen_to_deaths_in_range(tower, on_creep_death)


func on_destruct():
	HybridTowerHelpers.stop_listening(tower)


func on_creep_death(creep: Unit):
	Effect.create_simple("res://src/effects/flower_aura.tscn", creep.get_position_wc3_2d())
	_flowers.append({"pos": creep.get_position_wc3_2d(), "time_left": FLOWER_DURATION, "rotted": []})


func check_flowers(_event: Event):
	for flower in _flowers.duplicate():
		flower["time_left"] -= 0.25
		for creep in HybridTowerHelpers.creeps_near(tower, flower["pos"], FLOWER_RADIUS):
			if flower["rotted"].has(creep):
				continue
			flower["rotted"].append(creep)
			BlightMire.add_rot(rot_bt, tower, creep, FLOWER_STACKS)
		if flower["time_left"] <= 0:
			_flowers.erase(flower)
