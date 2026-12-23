class_name CreepMiniDetails extends TabContainer


# Displays creep stats inside unit menu

var _creep: Creep = null

@export var _stats_left_label: RichTextLabel
@export var _stats_right_label: RichTextLabel
@export var _dmg_left_label: RichTextLabel
@export var _dmg_right_label: RichTextLabel

const ROWS: int = 3
const COLUMNS: int = 3

var _stats_label_list: Array[RichTextLabel] = []
var _dmg_label_list: Array[RichTextLabel] = []


#########################
###     Built-in      ###
#########################

func _ready():
	_stats_label_list = _make_columns(_stats_left_label, _stats_right_label)
	_dmg_label_list = _make_columns(_dmg_left_label, _dmg_right_label)


#########################
###       Public      ###
#########################

func set_creep(creep: Creep):
	_creep = creep


#########################
###      Private      ###
#########################

# NOTE: this code consumes a lot of frametime so it needs to
# be called sparingly. That's why it's not called every
# frame in _process().
func _update_labels():
	if _creep == null:
		return
	
#	NOTE: the stats go in columns of ROWS lines so they fit
#	in the creep menu, which is shorter than the tower menu
	var stats_lines: Array = Array(_get_stats_left_text().split("\n", false)) + Array(_get_stats_right_text().split("\n", false))
	_fill_columns(_stats_label_list, stats_lines)
	var dmg_lines: Array = Array(_get_dmg_left_text().split("\n", false)) + Array(_get_dmg_right_text().split("\n", false))
	_fill_columns(_dmg_label_list, dmg_lines)


func _fill_columns(label_list: Array[RichTextLabel], lines: Array):
	for i in range(label_list.size()):
		var column: Array = lines.slice(i * ROWS, (i + 1) * ROWS)
		label_list[i].clear()
		label_list[i].append_text("\n".join(PackedStringArray(column)))


func _make_columns(left: RichTextLabel, right: RichTextLabel) -> Array[RichTextLabel]:
	var list: Array[RichTextLabel] = [left, right]
	while list.size() < COLUMNS:
		var label: RichTextLabel = left.duplicate()
		left.get_parent().add_child(label)
		list.append(label)
	for label in list:
		label.clear()

	return list


func _get_stats_left_text() -> String:
	var slow_amount: float = _creep.get_prop_move_speed() - 1.0
	var slow_amount_string: String = Utils.format_percent(slow_amount, 0)

	var overall_armor: float = _creep.get_overall_armor()
	var overall_armor_string: String = Utils.format_float(overall_armor, 1)

	var exp_ratio: float = _creep.get_prop_exp_granted()
	var exp_ratio_string: String = Utils.format_percent(exp_ratio, 0)

	var item_drop_ratio: float = _creep.get_item_drop_ratio_on_death()
	var item_drop_ratio_string: String = Utils.format_percent(item_drop_ratio, 0)
	
	var item_quality_ratio: float = _creep.get_item_quality_ratio_on_death()
	var item_quality_ratio_string: String = Utils.format_percent(item_quality_ratio, 0)

	var text: String = "" \
	+ "[hint=%s][img=24 color=6495ed]res://resources/icons/generic_icons/barefoot.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_SPEED")), slow_amount_string] \
	+ "[hint=%s][img=24 color=d2b48c]res://resources/icons/generic_icons/abdominal_armor.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_ARMOR")), overall_armor_string] \
	+ "[hint=%s][img=24 color=9630f0]res://resources/icons/generic_icons/moebius_trefoil.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_DETAILS_EXP_RAT")), exp_ratio_string] \
	+ "[hint=%s][img=24 color=bcde35]res://resources/icons/generic_icons/polar_star.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_DETAILS_DROP_RAT")), item_drop_ratio_string] \
	+ "[hint=%s][img=24 color=bcde35]res://resources/icons/generic_icons/gold_bar.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_DETAILS_QUALITY_RAT")), item_quality_ratio_string] \
	+ ""
	
	return text


func _get_stats_right_text() -> String:
	var overall_health_regen: float = _creep.get_overall_health_regen()
	var overall_health_regen_string: String = Utils.format_float(overall_health_regen, 1)

	var overall_mana_regen: float = _creep.get_overall_mana_regen()
	var overall_mana_regen_string: String = Utils.format_float(overall_mana_regen, 1)

	var text: String = "" \
	+ "[hint=%s][img=24 color=32cd32]res://resources/icons/generic_icons/rolling_energy.tres[/img] %s/s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_HEALTH_REGEN")), overall_health_regen_string] \
	+ "[hint=%s][img=24 color=31cde8]res://resources/icons/generic_icons/rolling_energy.tres[/img] %s/s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_MANA_REGEN")), overall_mana_regen_string] \
	+ ""
	
	return text


func _get_dmg_left_text() -> String:
	var attack_damage_received: float = _creep.get_prop_atk_damage_received()
	var attack_damage_received_string: String = Utils.format_percent(attack_damage_received, 0)

	var spell_damage_received: float = _creep.get_prop_spell_damage_received()
	var spell_damage_received_string: String = Utils.format_percent(spell_damage_received, 0)
	
	var dmg_from_ice: float = _creep.get_damage_from_element(Element.enm.ICE)
	var dmg_from_ice_string: String = Utils.format_percent(dmg_from_ice, 0)
	var dmg_from_nature: float = _creep.get_damage_from_element(Element.enm.NATURE)
	var dmg_from_nature_string: String = Utils.format_percent(dmg_from_nature, 0)

	var dmg_from_fire: float = _creep.get_damage_from_element(Element.enm.FIRE)
	var dmg_from_fire_string: String = Utils.format_percent(dmg_from_fire, 0)

	var dmg_from_astral: float = _creep.get_damage_from_element(Element.enm.ASTRAL)
	var dmg_from_astral_string: String = Utils.format_percent(dmg_from_astral, 0)

	var text: String = "" \
	+ "[hint=%s][img=24 color=eb4f34]res://resources/icons/generic_icons/hammer_drop.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_ATTACK_DAMAGE_RECEIVED")), attack_damage_received_string] \
	+ "[hint=%s][img=24 color=31e896]res://resources/icons/generic_icons/flame.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_SPELL_DAMAGE_RECEIVED")), spell_damage_received_string] \
	+ "[hint=%s][img=24 color=6495ed]res://resources/icons/generic_icons/azul_flake.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_DAMAGE_FROM_ICE")), dmg_from_ice_string] \
	+ "[hint=%s][img=24 color=32cd32]res://resources/icons/generic_icons/root_tip.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_DAMAGE_FROM_NATURE")), dmg_from_nature_string] \
	+ "[hint=%s][img=24 color=ff4500]res://resources/icons/generic_icons/flame.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_DAMAGE_FROM_FIRE")), dmg_from_fire_string] \
	+ "[hint=%s][img=24 color=66cdaa]res://resources/icons/generic_icons/star_swirl.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_DAMAGE_FROM_ASTRAL")), dmg_from_astral_string] \
	+ ""
	
	return text


func _get_dmg_right_text() -> String:
	var dmg_from_darkness: float = _creep.get_damage_from_element(Element.enm.DARKNESS)
	var dmg_from_darkness_string: String = Utils.format_percent(dmg_from_darkness, 0)

	var dmg_from_iron: float = _creep.get_damage_from_element(Element.enm.IRON)
	var dmg_from_iron_string: String = Utils.format_percent(dmg_from_iron, 0)

	var dmg_from_storm: float = _creep.get_damage_from_element(Element.enm.STORM)
	var dmg_from_storm_string: String = Utils.format_percent(dmg_from_storm, 0)

	var text: String = "" \
	+ "[hint=%s][img=24 color=9370db]res://resources/icons/generic_icons/animal_skull.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_DAMAGE_FROM_DARKNESS")), dmg_from_darkness_string] \
	+ "[hint=%s][img=24 color=d2b48c]res://resources/icons/generic_icons/pokecog.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_DAMAGE_FROM_IRON")), dmg_from_iron_string] \
	+ "[hint=%s][img=24 color=ffffe0]res://resources/icons/generic_icons/rolling_energy.tres[/img] %s[/hint]\n" % [Utils.quote_bbcode_param(tr("CREEP_MINI_DETAILS_DAMAGE_FROM_STORM")), dmg_from_storm_string] \
	+ ""
	
	return text


#########################
###     Callbacks     ###
#########################

func _on_update_timer_timeout() -> void:
	_update_labels()


func _on_visibility_changed() -> void:
	_update_labels()
