class_name Builder extends Node


# Base class for builder instances. Defines functions which
# should be overriden in subclasses. Some of these functions
# will be called once after builder is selected. Other
# functions will be called multiple times during gameplay,
# as callbacks.


var _id: int
var _tower_buff: BuffType
var _creep_buff: BuffType
var _tower_modifier: Modifier
var _creep_modifier: Modifier

var _allow_adjacent_towers: bool = true
var _tower_lvl_bonus: int = 0
var _range_bonus: float = 0.0
var _item_slots_bonus: int = 0
var _adds_extra_recipes: bool = false

# Roguelike workers, see docs/workers.md
var _interest_cap_multiplier: float = 1.0
var _build_cost_multiplier: float = 1.0
var _research_cost_multiplier: float = 1.0
var _transmute_keep_chance: float = 0.0
var _aura_range_multiplier: float = 1.0
var _boon_offer_bonus: int = 0
var _starting_boon_rerolls: int = 0
# The merchant skips every other visit
var _merchant_skips: bool = false
# Every player on the team sees their next boon offer
var _reveals_next_boon_offer: bool = false
var _ascension_choice_bonus: int = 0
# 0 = towers ascend at max level
var _ascension_level: int = 0
# Damage and spell damage lost by towers until they ascend
var _unascended_penalty: float = 0.0
# Tower rolls come from every element, see TowerDistribution
var _scrambles_towers: bool = false


#########################
###     Built-in      ###
#########################

func _ready():
	_tower_buff = _get_tower_buff()
	_creep_buff = _get_creep_buff()
	_tower_modifier = _get_tower_modifier()
	_creep_modifier = _get_creep_modifier()
	
	var builder_name: String = BuilderProperties.get_display_name(_id)

	if _tower_buff != null:
		_tower_buff.set_buff_tooltip("DEBUG Buff from builder %s" % builder_name)
		_tower_buff.set_hidden()
	
	if _creep_buff != null:
		_creep_buff.set_buff_tooltip("DEBUG Buff from builder %s" % builder_name)
		_creep_buff.set_hidden()


#########################
###       Public      ###
#########################

func get_id() -> int:
	return _id


func get_display_name() -> String:
	var display_name: String = BuilderProperties.get_display_name(_id)

	return display_name


func get_allow_adjacent_towers() -> bool:
	return _allow_adjacent_towers


func get_tower_lvl_bonus() -> int:
	return _tower_lvl_bonus


func get_range_bonus() -> float:
	return _range_bonus


func get_item_slots_bonus() -> int:
	return _item_slots_bonus


func get_adds_extra_recipes() -> bool:
	return _adds_extra_recipes


func get_interest_cap_multiplier() -> float:
	return _interest_cap_multiplier


func get_build_cost_multiplier() -> float:
	return _build_cost_multiplier


func get_research_cost_multiplier() -> float:
	return _research_cost_multiplier


func get_transmute_keep_chance() -> float:
	return _transmute_keep_chance


func get_aura_range_multiplier() -> float:
	return _aura_range_multiplier


func get_boon_offer_bonus() -> int:
	return _boon_offer_bonus


func get_starting_boon_rerolls() -> int:
	return _starting_boon_rerolls


func get_merchant_skips() -> bool:
	return _merchant_skips


func get_reveals_next_boon_offer() -> bool:
	return _reveals_next_boon_offer


func get_ascension_choice_bonus() -> int:
	return _ascension_choice_bonus


func get_ascension_level() -> int:
	return _ascension_level


func get_unascended_penalty() -> float:
	return _unascended_penalty


func get_scrambles_towers() -> bool:
	return _scrambles_towers


func apply_effects(unit: Unit):
	var buff: BuffType
	var modifier: Modifier

	if unit is Tower:
		buff = _tower_buff
		modifier = _tower_modifier
	elif unit is Creep:
		buff = _creep_buff
		modifier = _creep_modifier
	else:
		buff = null
		modifier = null

	if buff != null:
		buff.apply_to_unit_permanent(unit, unit, unit.get_level())

	if modifier != null:
		unit.add_modifier(modifier)


#########################
###  Override methods ###
#########################

func apply_to_player(_player: Player):
	pass


func apply_wave_finished_effect(_player: Player):
	pass


func _get_tower_buff() -> BuffType:
	return null


func _get_creep_buff() -> BuffType:
	return null


# NOTE: if your builder needs to modify unit stats, use
# modifiers instead of buffs. This way, modifiers will be
# affected by unit leveling up. Modifiers applied via buffs
# will NOT be affected by level ups.
func _get_tower_modifier() -> Modifier:
	return null


func _get_creep_modifier() -> Modifier:
	return null


#########################
###       Static      ###
#########################


static func create_instance(id: int) -> Builder:
	var script_path: String = BuilderProperties.get_script_path(id)
	var builder_script = load(script_path)
	var builder_instance: Builder = builder_script.new()
	builder_instance._id = id

	return builder_instance
