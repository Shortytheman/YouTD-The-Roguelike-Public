class_name Tower
extends Unit


signal items_changed()
# Attack or aura range changed, for example from a relic or a boon
signal range_changed()
# A hybrid gained a stack of Attunement
signal attunement_changed()


enum AttackStyle {
	NORMAL,
	SPLASH,
	BOUNCE,
}

const ELEMENT_TO_EXPLOSION_ART: Dictionary = {
	Element.enm.ICE: "res://src/effects/projectile_explosion_ice.tscn",
	Element.enm.NATURE: "res://src/effects/projectile_explosion_nature.tscn",
	Element.enm.FIRE: "res://src/effects/projectile_explosion_fire.tscn",
	Element.enm.ASTRAL: "res://src/effects/projectile_explosion_astral.tscn",
	Element.enm.DARKNESS: "res://src/effects/projectile_explosion_darkness.tscn",
	Element.enm.IRON: "res://src/effects/projectile_explosion_iron.tscn",
	Element.enm.STORM: "res://src/effects/projectile_explosion_storm.tscn",
	Element.enm.NONE: "res://src/effects/projectile_explosion_storm.tscn",
}


const TOWER_SELECTION_VISUAL_SIZE: int = 128
# The selection area is at least this high, see _ready()
# The selection area, see _make_selection_polygon()
const SELECTION_TILE_TOP: float = -96.0
const SELECTION_BAND_HEIGHT: float = 24.0
const SELECTION_MARGIN: float = 8.0
const SELECTION_MIN_HALF_WIDTH: float = 30.0
# The diamond of the tower's tile, in the selection area's
# coordinates, see is_canvas_point_on_platform()
const PLATFORM_CENTER_Y: float = 6.0
const PLATFORM_HALF_SIZE: Vector2 = Vector2(102, 50)
# Seconds between updates of the outlines on towers which a
# selected tower's aura affects
const AURA_HIGHLIGHT_UPDATE_PERIOD: float = 0.5
const ATTACK_OBJECT_DIR: String = "res://src/projectiles/projectile_visuals/towers"
static var TARGET_TYPE_GROUND_ONLY: TargetType = TargetType.new(TargetType.CREEPS + TargetType.SIZE_MASS + TargetType.SIZE_NORMAL + TargetType.SIZE_CHAMPION + TargetType.SIZE_BOSS)
static var TARGET_TYPE_AIR_ONLY: TargetType = TargetType.new(TargetType.CREEPS + TargetType.SIZE_AIR)

@export var _id: int = 0
var _splash_map: Dictionary = {}
var _bounce_count_max: int = 0
# Hybrids: bounces and splash before Attunement, see
# _apply_attunement_spread()
var _base_bounce_count_max: int = 0
var _base_splash_map: Dictionary = {}
var _bounce_damage_multiplier: float = 0.0
var _attack_style: AttackStyle = AttackStyle.NORMAL
# NOTE: _target_list must be an untyped Array because it may
# contain invalid instances.
var _target_list: Array = []
var _target_count_from_tower: int = 1
var _target_count_from_item: int = 0
var _default_projectile_type: ProjectileType
var _boon_bounce_pt: ProjectileType
# How many boon bounces landed, for tests
var _boon_bounce_hits: int = 0
# Bonuses from relics (Long Barrel, Aura Lens), see Relics
var _relic_range_bonus: float = 0.0
var _relic_aura_range_bonus: float = 0.0
var _range_data_list: Array[RangeData] = []
# See _find_attack_object_path()
var _attack_object_path: String = ""
var _current_attack_cooldown: float = 0.0
var _was_ordered_to_stop_attack: bool = false
var _was_ordered_to_change_target: bool = false
var _new_target_from_order: Unit
var _item_container: TowerItemContainer
# NOTE: preceding tower reference is used only during
# Tower._ready() and TowerBehavior.init(). It becomes null
# forever after that and it is also always null for first
# tier towers.
var _temp_preceding_tower: Tower = null
# This attack type determines which targets will be picked
# for attacking.
var _attack_target_type: TargetType = TargetType.new(TargetType.CREEPS)
var _range_indicator_list: Array[RangeIndicator] = []
# Towers outlined because this tower's aura affects them -> color
var _aura_highlight_map: Dictionary = {}
var _aura_highlight_timer: Timer = null
var _tower_behavior: TowerBehavior = null
var _sprite: Sprite2D = null
var _hide_attack_projectiles: bool = false
var _current_crit_count: int = 0
var _current_crit_damage: float = 0
var _transform_is_allowed: bool = true
var _is_in_combat: bool = false
# Hybrid towers grow stronger every wave they stay on the map,
# see _on_team_level_changed()
var _attunement: int = 0
# Permanent bonuses picked when ascending, see Ascension
var _ascension_list: Array[int] = []
# Holds the attunement and ascension bonuses
var _growth_modifier: Modifier = null


@export var _mana_bar: ProgressBar
@export var _tower_selection_area: Area2D
@export var _visual: Node2D
@export var _range_indicator_parent: Node2D
@export var _sprite_parent: Node2D


#########################
###     Built-in      ###
#########################

func _ready():
	super()

# 	NOTE: see explanation of z_index setup in map.gd
	z_index = 20

	_set_visual_node(_visual)
	var outline_thickness: float = 6.0
	_setup_unit_sprite(_sprite, _sprite_parent, outline_thickness)

#	NOTE: set z to this value to position tower on 2nd floor
	var tower_z: float = Constants.TILE_SIZE_WC3
	set_z(tower_z)
#	NOTE: need to adjust y position of selection visual
# 	because it's placed at ground position in Unit.gd but
# 	needs to be at visual position for towers (which is 2nd
# 	floor).
	_selection_indicator.position.y -= Constants.TILE_SIZE.y

#	Hybrid towers glow in both of their element colors
	var elements: Array[Element.enm] = HybridTowers.get_elements(_id)
	if elements.size() > 1:
#		NOTE: on the visual node, which is where the tower stands
		var hybrid_aura: HybridAura = HybridAura.make(elements)
		_visual.add_child(hybrid_aura)
		_visual.move_child(hybrid_aura, 0)

	var base_mana: int = TowerProperties.get_mana(_id)
	set_base_mana(base_mana)
	set_mana(0)

	var base_mana_regen: int = TowerProperties.get_mana_regen(_id)
	set_base_mana_regen(base_mana_regen)

	var inventory_capacity: int = get_inventory_capacity()
	_item_container = TowerItemContainer.new(inventory_capacity, self)
	_item_container.set_player(get_player())
	add_child(_item_container)
	_item_container.items_changed.connect(_on_item_container_items_changed)

	GroupManager.add("towers", self, get_uid())

	mana_changed.connect(_on_mana_changed)
	_on_mana_changed()
	_mana_bar.visible = get_base_mana() > 0

	var missile_speed: int = TowerProperties.get_missile_speed(get_id())
	_attack_object_path = _find_attack_object_path()
	_default_projectile_type = ProjectileType.create_interpolate(_attack_object_path, missile_speed, self)
	_default_projectile_type.set_event_on_interpolation_finished(_on_projectile_target_hit)
	_boon_bounce_pt = ProjectileType.create_interpolate(_attack_object_path, missile_speed, self)
	_boon_bounce_pt.set_event_on_interpolation_finished(_on_boon_bounce_hit)
	var explosion_art: String = ELEMENT_TO_EXPLOSION_ART[get_element()]
	_default_projectile_type.set_explosion_art(explosion_art)

	var missile_uses_lightning_visual: bool = TowerProperties.get_missile_use_lightning_visual(get_id())
#	NOTE: a tower's own attack object is shown instead of the
#	lightning (only the look changes, the projectile flies the
#	same)
	if missile_uses_lightning_visual && !_has_attack_object():
		_default_projectile_type.switch_to_lightning_visual()

# 	Carry over some properties and all items from preceding
# 	tower
	if _temp_preceding_tower != null:
		get_player().transfer_autooils(_temp_preceding_tower, self)
		
		var preceding_item_list: Array = _temp_preceding_tower.get_items()
		var preceding_oil_list: Array = _temp_preceding_tower.get_oils()

		for oil_item in preceding_oil_list:
			_temp_preceding_tower.get_item_container().remove_item(oil_item)
			_item_container.add_item(oil_item)

#		Remove items from preceding tower
#		NOTE: need to use drop() and pickup() for consistent
#		logic, instead of directly manipulating item
#		containers.
		for item in preceding_item_list:
			item.drop()

#		NOTE: must set level and experience after removing
#		items from preceding tower and before adding items
#		to new tower. This is to correctly handle items
#		which grant experience while carried.
		set_level(_temp_preceding_tower._level)
		_experience_centi = _temp_preceding_tower._experience_centi
		_level_exp_offset_centi = _temp_preceding_tower._level_exp_offset_centi

#		Add items to new tower
#		NOTE: for upgrade case, inventory will always be
#		same size or bigger but for transform case inventory
#		may be smaller. Handle transform case by returning
#		any extra items to stash.
		for item in preceding_item_list:
			if have_item_space():
				item.pickup(self)
			else:
				item.fly_to_stash(0.0)

		_kill_count = _temp_preceding_tower._kill_count
		_best_hit = _temp_preceding_tower._best_hit
		_damage_dealt_total = _temp_preceding_tower._damage_dealt_total
		_damage_dealt_to_wave_map = _temp_preceding_tower._damage_dealt_to_wave_map
		_attack_damage_dealt = _temp_preceding_tower._attack_damage_dealt
		_spell_damage_dealt = _temp_preceding_tower._spell_damage_dealt
		_attack_damage_dealt_to_wave_map = _temp_preceding_tower._attack_damage_dealt_to_wave_map
		_spell_damage_dealt_to_wave_map = _temp_preceding_tower._spell_damage_dealt_to_wave_map
		
#		Transition all buff groups from preceding tower
		_buff_groups = _temp_preceding_tower._buff_groups.duplicate()

#		Attunement and ascension bonuses stay through upgrades
#		and transforms
		if HybridTowers.is_hybrid(_id):
			_attunement = _temp_preceding_tower._attunement
		_ascension_list = _temp_preceding_tower._ascension_list.duplicate()
	else:
#		NOTE: only apply tower exp and lvl bonus if tower is
#		"fresh". When tower is transformed or upgraded, it
#		inherits level of preceding tower
#		and these bonuses can't be applied.
		var exp_from_bonuses: float = _calculate_exp_from_bonuses()
		var lvl_from_bonuses: int = Experience.get_level_at_exp(exp_from_bonuses, get_player())
		set_level(lvl_from_bonuses)
		_experience_centi = roundi(exp_from_bonuses * 100.0)

	var wisdom_modifier: Modifier = get_player().get_wisdom_modifier()
	add_modifier(wisdom_modifier)

	var paragon_modifier: Modifier = get_player().get_paragon_modifier()
	add_modifier(paragon_modifier)

	if Globals.get_roguelike_mode():
		var roguelike: RoguelikeRun = get_player().get_roguelike()
		for boon_key in roguelike.get_boon_list():
			Boons.apply_to_tower(self, boon_key)
		roguelike.recalculate_dynamic()

#	NOTE: some stats have an innate level-based modifier
	var innate_modifier: Modifier = Modifier.new()
	innate_modifier.add_modification(ModificationType.enm.MOD_ATK_CRIT_CHANCE, 0, Constants.INNATE_MOD_ATK_CRIT_CHANCE_LEVEL_ADD)
	innate_modifier.add_modification(ModificationType.enm.MOD_ATK_CRIT_DAMAGE, 0, Constants.INNATE_MOD_ATK_CRIT_DAMAGE_LEVEL_ADD)
	innate_modifier.add_modification(ModificationType.enm.MOD_SPELL_CRIT_DAMAGE, 0, Constants.INNATE_MOD_SPELL_CRIT_CHANCE_LEVEL_ADD)
	innate_modifier.add_modification(ModificationType.enm.MOD_SPELL_CRIT_DAMAGE, 0, Constants.INNATE_MOD_SPELL_CRIT_DAMAGE_LEVEL_ADD)
	innate_modifier.add_modification(ModificationType.enm.MOD_DAMAGE_BASE_PERC, 0, Constants.INNATE_MOD_DAMAGE_BASE_PERC_LEVEL_ADD)
	innate_modifier.add_modification(ModificationType.enm.MOD_ATTACKSPEED, 0, Constants.INNATE_MOD_ATTACKSPEED_LEVEL_ADD)
	add_modifier(innate_modifier)

	var tower_id: int = get_id()

	var multishot_count: int = TowerProperties.get_multishot(tower_id)
	set_target_count(multishot_count)

	var bounce_attack_values: Array = TowerProperties.get_bounce_attack(tower_id)
	var splash_attack_values: Dictionary = TowerProperties.get_splash_attack(tower_id)
	if !bounce_attack_values.is_empty():
		_attack_style = AttackStyle.BOUNCE
		_bounce_count_max = bounce_attack_values[0]
		_bounce_damage_multiplier = bounce_attack_values[1]
	elif !splash_attack_values.is_empty():
		_attack_style = AttackStyle.SPLASH
		_splash_map = splash_attack_values

	var attack_target_type: TargetType = TowerProperties.get_attack_target_type(tower_id)
	_attack_target_type = attack_target_type

	var specials_modifier = TowerProperties.get_specials_modifier(tower_id)
	add_modifier(specials_modifier)

	_tower_behavior.init(self, _temp_preceding_tower)

	if HybridTowers.is_hybrid(_id):
		get_player().get_team().level_changed.connect(_on_team_level_changed)
		_base_bounce_count_max = _bounce_count_max
		_base_splash_map = _splash_map.duplicate()
		_apply_attunement_spread()
	_refresh_growth_modifier()

#	NOTE: add aura range indicators to "visual" for correct
#	positioning on y axis.
	var range_data_list: Array[RangeData] = TowerProperties.get_range_data_list(get_id())
	_range_data_list = range_data_list
	_range_indicator_list = Utils.setup_range_indicators(range_data_list, _range_indicator_parent, get_player())
	refresh_range()

#	Hide all range indicators by default, they get shown
#	when mousing over ability
	for range_indicator in _range_indicator_list:
		range_indicator.visible = false

	_setup_selection_signals(_tower_selection_area)

#	NOTE: the height is to the top of the drawn tower, so
#	effects over its head (like the stun stars) sit on it and
#	not over the empty space at the top of its image
	var sprite_dimensions: Vector2 = Utils.get_sprite_dimensions(_sprite)
	sprite_dimensions.y = Utils.get_sprite_visible_height(_sprite)
	_set_unit_dimensions(sprite_dimensions)

#	The selection area reaches up to the top of tall towers, so
#	hovering, clicking and dropping items on any part of the
#	drawn tower works. Above the tile it is only as wide as
#	what's drawn, so a tall tower doesn't cover the towers
#	behind it.
	var selection_polygon: CollisionPolygon2D = _tower_selection_area.get_node_or_null("CollisionPolygon2D")
	if selection_polygon != null:
		selection_polygon.polygon = _make_selection_polygon()

#	NOTE: we want size of selection visual to be the same
#	for all towers. That's why we're not using sprite
#	dimensions here like for creeps.
	_set_selection_size(TOWER_SELECTION_VISUAL_SIZE)

#	Reset preceding tower var to avoid having dangling
#	reference
#	NOTE: need to reset this reference at this point and not
#	any earlier because it's used in previous operations.
	_temp_preceding_tower = null
	

# NOTE: need to do attack timing without Timer because Timer
# doesn't handle short durations well (<0.5s)
func update(delta: float):
	super.update(delta)

	if is_stunned():
		return

#	NOTE: reduce current tracked cooldown to overall
#	cooldown if overall cooldown is smaller. This handles
#	cases where tower's attack speed was significantly
#	reduced and then returns to normal.
# 
#	For example, let's say tower's attack speed gets reduced
#	by some debuff so much that the attack cooldown becomes
#	100 seconds. The debuff expires after 10 seconds and
#	tower would be doing nothing for 90 seconds. Instead of
#	that, we recalculate the cooldown so that tower can
#	start attacking normally again.
	var attack_speed: float = get_current_attack_speed()
	if _current_attack_cooldown > attack_speed:
		_current_attack_cooldown = attack_speed

	if _current_attack_cooldown > 0.0:
		_current_attack_cooldown -= delta

	if _current_attack_cooldown <= 0.0:
#		NOTE: need to update target list even if tower is
#		not attacking, to have targets for offensive
#		abilities and items.
		_update_target_list()
		
		var attack_enabled: bool = get_attack_enabled()

		var should_reset_attack_cooldown: bool
		if attack_enabled:
			should_reset_attack_cooldown = _try_to_attack()
		else:
			should_reset_attack_cooldown = true

# 		NOTE: important to add, not set! So that if game is
# 		lagging, all of the attacks fire instead of skipping.
		if should_reset_attack_cooldown:
			_current_attack_cooldown += attack_speed


#########################
###       Public      ###
#########################

# Sends the tower back to level RESET_LEVEL and keeps the
# picked bonus forever, see Ascension. It keeps its experience,
# the level counts up again from what it gains after this.
func ascend(bonus: Ascension.Bonus):
	_ascension_list.append(bonus)
	restart_level_count(Ascension.RESET_LEVEL)
	_refresh_growth_modifier()
	get_player().display_big_floating_text("Ascended!", self, Color.GOLD)
	SFX.sfx_at_unit(SfxPaths.LEVEL_UP, self)


# The Ascendant worker ascends towers at a lower level
func can_ascend() -> bool:
	var ascension_level: int = get_player().get_builder().get_ascension_level()
	if ascension_level > 0:
		return get_level() >= ascension_level

	return reached_max_level()


func get_ascension_list() -> Array[int]:
	return _ascension_list


func get_attunement() -> int:
	return _attunement


func set_transform_is_allowed(value: bool):
	_transform_is_allowed = value


func get_transform_is_allowed() -> bool:
	return _transform_is_allowed


# NOTE: resetAttackCrits() in JASS
func reset_attack_crits():
	_current_crit_count = 0
	_current_crit_damage = 0.0


func set_range_indicator_visible(ability_name_english: String, value: bool):
	for range_indicator in _range_indicator_list:
		var name_match: bool = range_indicator.ability_name_english == ability_name_english
		
		if name_match:
#			NOTE: attack and aura ranges stay while the tower is
#			selected
			range_indicator.visible = value || (is_selected() && _is_shown_when_selected(range_indicator))


# Attack and aura ranges are shown while the tower is selected,
# other ability ranges when their ability is hovered
func _is_shown_when_selected(range_indicator: RangeIndicator) -> bool:
	if range_indicator.ability_name_english == Constants.TOWER_ATTACK_ABILITY_NAME_ENGLISH:
		return true
	for aura in get_aura_list():
		if aura.get_name_english() == range_indicator.ability_name_english:
			return true

	return false


# Outlines the towers which this tower's auras affect, each in
# the color of its aura's range circle. Clears the outlines
# when the tower isn't selected.
func _update_aura_highlights():
	var new_highlight_map: Dictionary = {}
	if is_selected() && is_inside_tree():
		for aura in get_aura_list():
			var color: Color = Color.WHITE
			for range_indicator in _range_indicator_list:
				if range_indicator.ability_name_english == aura.get_name_english():
					color = range_indicator.color
			color.a = 1.0
			for unit in aura.get_affected_units():
				if unit is Tower && unit != self:
					new_highlight_map[unit] = color

	for unit in _aura_highlight_map:
		if is_instance_valid(unit) && !new_highlight_map.has(unit):
			unit.set_aura_highlight(Color.TRANSPARENT)
	for unit in new_highlight_map:
		unit.set_aura_highlight(new_highlight_map[unit])
	_aura_highlight_map = new_highlight_map


func on_tower_details() -> MultiboardValues:
	return _tower_behavior.on_tower_details()


func remove_from_game():
	_tower_behavior.on_destruct()

#	Clear the outlines this tower's auras put on other towers
	for unit in _aura_highlight_map:
		if is_instance_valid(unit):
			unit.set_aura_highlight(Color.TRANSPARENT)
	_aura_highlight_map.clear()

	super()


func force_attack_target(forced_target: Creep):
	var type_ok: bool = _attack_target_type.match(forced_target)
	if !type_ok:
		return

#	NOTE: if tower can attack 1 target, then we simply stop
#	attacking current target. If tower can attack multiple
#	targets, then we substitute one of the targets with the
#	forced target. Note that if the forced target is out of
#	range, we add it anyway and the tower will later
#	automatically remove out of range forced target find a
#	new valid target before next attack.
	if !_target_list.is_empty():
		_remove_target(_target_list[0])

	_add_target(forced_target)


# NOTE: tower.orderStop() in JASS
func order_stop():
	_was_ordered_to_stop_attack = true


# Forces tower to attack a particular target. Works only if
# called during ATTACK event callback.
# NOTE: tower.issueTargetOrder() in JASS
func issue_target_order(target: Unit):
	if !Utils.unit_is_valid(target):
		return

	_was_ordered_to_change_target = true
	_new_target_from_order = target


#########################
###      Private      ###
#########################

func _calculate_exp_from_bonuses() -> float:
	var player = get_player()
	var builder: Builder = player.get_builder()
	
	var tower_lvl_bonus: int = builder.get_tower_lvl_bonus()
	var tower_exp_bonus: float = player.get_tower_exp_bonus()
	
	var current_lvl: int = Experience.get_level_at_exp(tower_exp_bonus, player)
	var experience_for_current_level: int = Experience.get_exp_for_level(current_lvl)
	var increased_lvl: int = min(current_lvl + tower_lvl_bonus, player.get_max_tower_level())
	var experience_for_increased_level: int = Experience.get_exp_for_level(increased_lvl)
	
	var added_exp: float = float(experience_for_increased_level - experience_for_current_level)
	
	return tower_exp_bonus + added_exp


func _get_attack_ability_description() -> String:
	var tower_id: int = get_id()

	var base_attack_range: int = floor(get_base_range())
	var bonus_attack_range: int = floor(get_range() - base_attack_range)
	var attack_type: AttackType.enm = TowerProperties.get_attack_type(tower_id)
	var damage_dealt_string: String = AttackType.get_rich_text_for_damage_dealt(attack_type)
	var attack_type_string: String = AttackType.convert_to_colored_string(attack_type)
	
	var attack_range_str: String = "%s" % base_attack_range
	if bonus_attack_range != 0:
		attack_range_str += " + %s" % bonus_attack_range
	
	var text: String = tr("TOWER_ATTACK_ABILITY_TEXT").format({ATTACK_TYPE = attack_type_string, RANGE = attack_range_str, DAMAGE_TO_TEXT = damage_dealt_string})

	return text


func _do_damage_from_projectile(projectile: Projectile, target: Unit, damage: float, is_main_target: bool):
	if !Utils.unit_is_valid(target):
		return

	var crit_count: int = projectile.get_tower_crit_count()
	var crit_ratio: float = projectile.get_tower_crit_ratio()
	var emit_damage_event: bool = true

	var roguelike: RoguelikeRun = get_player().get_roguelike()
	damage = roguelike.modify_attack_damage(target, damage)

	do_attack_damage(target, damage, crit_ratio, crit_count, is_main_target, emit_damage_event)

	roguelike.after_attack_hit(self, target, damage, crit_ratio, crit_count, is_main_target)
	Relics.after_attack_hit(self, target, damage, is_main_target)


# NOTE: this f-n does some unnecessary work in some cases
# but it's simpler this way.
# NOTE: arg needs to be untyped because it may be an invalid
# instance.
func _target_is_valid(target) -> bool:
#	NOTE: return early here, so that if unit instance is
#	invalid, we don't call f-ns on it - that would cause
#	errors
	var unit_is_valid: bool = Utils.unit_is_valid(target)
	if !unit_is_valid:
		return false

# 	NOTE: need to extend attack range by "tower radius".
# 	This is how it works in the original game.
	var attack_range: float = get_range() + Constants.RANGE_CHECK_BONUS_FOR_TOWERS
	attack_range = Utils.apply_unit_range_extension(attack_range, _attack_target_type)
	
	var in_range = VectorUtils.in_range(get_position_wc3_2d(), target.get_position_wc3_2d(), attack_range)

	var target_is_immune: bool = target.is_immune()
	var attack_type_is_arcane: bool = get_attack_type() == AttackType.enm.ARCANE
	var target_is_immune_to_attack_type: bool = target_is_immune && attack_type_is_arcane

	var target_is_valid: bool = in_range && !target_is_immune_to_attack_type

	return target_is_valid


# NOTE: towers without their own attack object get the plain
# projectile, colored by the tower's element
func _make_projectile(from_pos_base: Vector3, target: Unit) -> Projectile:
	var z_arc: float = TowerProperties.get_missile_arc(get_id())
	var from_pos: Vector3 = from_pos_base + Projectile.UNIT_Z_OFFSET
	var projectile: Projectile = Projectile.create_linear_interpolation_from_point_to_unit(_default_projectile_type, self, 0, 0, from_pos, target, z_arc, true)

	if _hide_attack_projectiles:
		projectile.hide()

	if _has_attack_object():
		return projectile

	projectile.modulate = _get_element_color()

	return projectile


func _get_element_color() -> Color:
	match get_element():
		Element.enm.ICE: return Color.LIGHT_BLUE
		Element.enm.NATURE: return Color.FOREST_GREEN
		Element.enm.FIRE: return Color.TOMATO
		Element.enm.ASTRAL: return Color.GOLD
		Element.enm.DARKNESS: return Color.PURPLE
		Element.enm.IRON: return Color.SLATE_GRAY
		Element.enm.STORM: return Color.TEAL

	return Color.PINK


# Bouncy Castle and Chain Crits boons: an extra hit which flies
# from one creep to another, looking like the tower's attack.
# It deals its damage when it lands.
func fire_boon_bounce(from_unit: Unit, target: Unit, damage: float):
	var projectile: Projectile = Projectile.create_linear_interpolation_from_unit_to_unit(_boon_bounce_pt, self, 0, 0, from_unit, target, 0.0, true)
	projectile.user_real = damage
#	Gold and a bit bigger, so it stands out from normal attacks
	projectile.modulate = Color(1.0, 0.85, 0.3)
	projectile.scale = Vector2.ONE * 1.4


func _on_boon_bounce_hit(projectile: Projectile, target: Unit):
	if !Utils.unit_is_valid(target):
		return

	_boon_bounce_hits += 1
	do_attack_damage(target, projectile.user_real, 1.0, 0)


func _try_to_attack() -> bool:
# 	NOTE: have to do this weird stuff instead of just
# 	iterating over target list because attacks can modify
# 	the target list by killing creeps (and not just the
# 	current target)
	var attack_count: int = 0
	var already_attacked_list: Array = []

	while attack_count < get_target_count():
		var target: Creep = null

		for the_target in _target_list:
#			NOTE: need to check for unit validy here because
#			targets during multishot attacks may become
#			invalid. For example, if a previously attacked
#			creep has a debuff which makes it explode and it
#			kills another target nearby.
			if !Utils.unit_is_valid(the_target):
				continue

			var already_attacked: bool = already_attacked_list.has(the_target)

			if !already_attacked:
				target = the_target

				break

		if !Utils.unit_is_valid(target):
			break

		var original_target: Unit = target

		var target_is_first: bool = attack_count == 0
		target = _attack_target(target, target_is_first)
		already_attacked_list.append(target)

#		NOTE: manually swap targets if target was changed
#		via issue_target_order() during _attack_target().
		var was_ordered_to_change_target: bool = original_target != target

		if was_ordered_to_change_target:
			var new_target_is_valid: bool = Utils.unit_is_valid(target)

			if new_target_is_valid:
				_remove_target(original_target)
				_add_target(target)

		attack_count += 1

#		NOTE: handlers for attack event (inside
#		_attack_target) may order the tower to stop
#		attacking or switch to a different target. Process
#		the orders here. This part is to stop attacking if
#		tower has multishot.
		if _was_ordered_to_stop_attack:
			_was_ordered_to_stop_attack = false

			break

	var attack_success: bool = attack_count > 0

	return attack_success


# NOTE: returns the target which was actually attacked. May
# be different from input target if tower was ordered to
# switch to new target.
func _attack_target(target: Unit, target_is_first: bool) -> Unit:
#	NOTE: need to generate crit number here early instead of
#	right before dealing damage, so that for attacks like
#	splash damage and bounce attacks all of the damage dealt
#	has the same crit values. Also so that attack and damage
#	event handlers have access to crit count.
# 
# 	NOTE: these variables need to be member vars instead of
# 	local vars because some ATTACK callbacks in tower
# 	scripts need to modify them.
	_current_crit_count = _generate_crit_count(0.0, 0.0)
	_current_crit_damage = _calc_attack_multicrit_from_crit_count(_current_crit_count, 0.0)

#	NOTE: emit attack event only for the "first" target so
#	that if the tower has multishot ability, the attack
#	event is emitted only once per series of attacks. This
#	is the way it works in original game.
	if target_is_first:
		var attack_event: Event = Event.new(target)
		attack_event._number_of_crits = _current_crit_count
		attack.emit(attack_event)

#	NOTE: process crit bonuses after attack event so that if
#	any attack event handlers added crit bonuses, we apply
#	these bonuses to current attack.
	_current_crit_count += _bonus_crit_count_for_next_attack
	_bonus_crit_count_for_next_attack = 0

	_current_crit_damage += _bonus_crit_ratio_for_next_attack
	_bonus_crit_ratio_for_next_attack = 0.0

#	Lucky Seven boon
	_current_crit_damage += get_player().get_roguelike().get_attack_crit_bonus(self)

#	NOTE: handlers for attack event may order the tower to
#	stop attacking or switch to a different target. Process
#	the orders here.
	if _was_ordered_to_stop_attack:
		return target

	if _was_ordered_to_change_target:
		_was_ordered_to_change_target = false

		var new_target_is_valid: bool = Utils.unit_is_valid(_new_target_from_order)
		if new_target_is_valid:
			target = _new_target_from_order

	var attacked_event: Event = Event.new(self)
	attacked_event._number_of_crits = _current_crit_count
	target.attacked.emit(attacked_event)

	var tower_pos: Vector3 = get_position_wc3()
	var projectile: Projectile = _make_projectile(tower_pos, target)
	projectile.set_tower_crit_count(_current_crit_count)
	projectile.set_tower_crit_ratio(_current_crit_damage)

#	NOTE: need to save some variables to be used later when
#	projectile reaches target
	if _attack_style == AttackStyle.BOUNCE:
		var randomize_damage: bool = true
		var damage: float = get_current_attack_damage_with_bonus(randomize_damage)
		var current_bounce_index: int = 0

		projectile.user_real = damage
		projectile.user_int = current_bounce_index
	elif _attack_style == AttackStyle.NORMAL:
		if target_is_first:
			projectile.user_int2 = 1
		else:
			projectile.user_int2 = 0

	var element: Element.enm = get_element()
	var sfx_path: String = SfxPaths.TOWER_ATTACK_MAP[element]
	var random_pitch: float = Globals.local_rng.randf_range(1.0, 1.1)
	SFX.sfx_at_unit(sfx_path, self, 0.0, random_pitch)

	return target


func _update_target_list():	
# 	NOTE: need to extend attack range by "tower radius".
# 	This is how it works in the original game.
	var attack_range: float = get_range() + Constants.RANGE_CHECK_BONUS_FOR_TOWERS

#	NOTE: get_units_in_range() is one of the most expensive
#	calls in the gameplay logic. Call it here once right
#	before attacking and no more.
	var creeps_in_range: Array = Utils.get_units_in_range(self, _attack_target_type, get_position_wc3_2d(), attack_range)

# 	NOTE: need to consider tower to be in combat if there
# 	are *any* creeps in attack range, even if the tower is
# 	not able to attack for whatever reason. This is so that
# 	towers use their offensive abilities and items as
# 	expected.
	_is_in_combat = !creeps_in_range.is_empty()

#	Remove targets that have become invalid. Targets can
#	become invalid for multiple reasons: moving out of
#	range, dying and other.
	var removed_target_list: Array = []

	for target in _target_list:
		var target_is_valid: bool = _target_is_valid(target)

		if !target_is_valid:
			removed_target_list.append(target)

	for target in removed_target_list:
		_remove_target(target)

# 	Remove targets if target list size is too large. For
# 	example, if a tower ability temporarily increased target
# 	count to 3 and then it went back down to 1.
	while _target_list.size() > get_target_count():
		var target = _target_list.back()
		_remove_target(target)

#	NOTE: no room for new targets, so no need to sort the
#	creeps in range. Sorting every creep in range on every
#	attack was slow with fast towers and many creeps.
	if _target_list.size() >= get_target_count():
		return

# 	Add new targets that have entered into range
	for target in _target_list:
		creeps_in_range.erase(target)

#	NOTE: most towers have one target, finding it is a lot
#	faster than sorting all creeps in range
	if get_target_count() - _target_list.size() == 1:
		while !creeps_in_range.is_empty():
			var first_target: Creep = Utils.get_first_creep_for_targeting(creeps_in_range, get_position_wc3_2d())
			if _target_is_valid(first_target):
				_add_target(first_target)

				return

			creeps_in_range.erase(first_target)

		return

	Utils.sort_creep_list_for_targeting(creeps_in_range, get_position_wc3_2d())

	while creeps_in_range.size() > 0 && _target_list.size() < get_target_count():
		var new_target: Creep = creeps_in_range.pop_front()
		var target_is_valid: bool = _target_is_valid(new_target)

		if target_is_valid:
			_add_target(new_target)


func _add_target(target: Creep):
	if _target_list.has(target):
		return

	_target_list.append(target)
	target.tree_exited.connect(_on_target_tree_exited.bind(target))


# NOTE: arg needs to be untyped because it may be an invalid
# instance.
func _remove_target(target):
	if !_target_list.has(target):
		return

	if is_instance_valid(target):
		target.tree_exited.disconnect(_on_target_tree_exited)

	_target_list.erase(target)


func _get_next_bounce_target(bounce_pos: Vector3, visited_list: Array[Unit]) -> Creep:
	var bounce_pos_2d: Vector2 = Vector2(bounce_pos.x, bounce_pos.y)
	var creep_list: Array = Utils.get_units_in_range(self, _attack_target_type, bounce_pos_2d, Constants.BOUNCE_ATTACK_RANGE)

	for visited_creep in visited_list:
		if !Utils.unit_is_valid(visited_creep):
			continue

		creep_list.erase(visited_creep)

	Utils.sort_unit_list_by_distance(creep_list, bounce_pos_2d)

	if !creep_list.is_empty():
		var next_target = creep_list[0]

		return next_target
	else:
		return null


# True if the point is on the tower's platform, the diamond of
# its tile. The platform wins over a tall tower in front, see
# SelectUnit.update_hovered_unit().
func is_canvas_point_on_platform(canvas_pos: Vector2) -> bool:
	var local: Vector2 = _tower_selection_area.to_local(canvas_pos)

	return absf(local.x) / PLATFORM_HALF_SIZE.x + absf(local.y - PLATFORM_CENTER_Y) / PLATFORM_HALF_SIZE.y <= 1.0


# The tile, full width up to SELECTION_TILE_TOP, then the
# outline of the drawn tower going up, in bands
func _make_selection_polygon() -> PackedVector2Array:
	var right_side: Array[Vector2] = [Vector2(102, 6), Vector2(102, SELECTION_TILE_TOP)]
	var left_side: Array[Vector2] = [Vector2(-102, 6), Vector2(-102, SELECTION_TILE_TOP)]
	for band in Utils.get_sprite_silhouette(_sprite, SELECTION_TILE_TOP, SELECTION_BAND_HEIGHT):
		var band_top: float = band[0]
		var band_bottom: float = band[1]
		var center: float = (band[2] + band[3]) / 2.0
		var half_width: float = maxf((band[3] - band[2]) / 2.0 + SELECTION_MARGIN, SELECTION_MIN_HALF_WIDTH)
		var left: float = clampf(center - half_width, -102, 102 - 2 * SELECTION_MIN_HALF_WIDTH)
		var right: float = clampf(center + half_width, left + 2 * SELECTION_MIN_HALF_WIDTH, 102)
		right_side.append_array([Vector2(right, band_bottom), Vector2(right, band_top)])
		left_side.append_array([Vector2(left, band_bottom), Vector2(left, band_top)])

	left_side.reverse()
	var point_list: Array[Vector2] = [Vector2(0, 56)]
	point_list.append_array(right_side)
	point_list.append_array(left_side)

#	NOTE: repeated points and points in the middle of a straight
#	edge break the collision shape, leave them out
	var polygon: PackedVector2Array = PackedVector2Array()
	for i in range(point_list.size()):
		var point: Vector2 = point_list[i]
		var prev: Vector2 = polygon[polygon.size() - 1] if !polygon.is_empty() else point_list.back()
		var next: Vector2 = point_list[(i + 1) % point_list.size()]
		var repeated: bool = point.is_equal_approx(prev)
		var on_straight_edge: bool = is_zero_approx((point - prev).cross(next - point))
		if !repeated && !on_straight_edge:
			polygon.append(point)

	return polygon


# Replaces the modifier with the current attunement and
# ascension bonuses
func _refresh_growth_modifier():
	if _growth_modifier != null:
		remove_modifier(_growth_modifier)

	_growth_modifier = Ascension.make_modifier(_ascension_list)
#	The Ascendant worker: towers are weaker until they ascend
	var unascended_penalty: float = get_player().get_builder().get_unascended_penalty()
	if _ascension_list.is_empty() && unascended_penalty > 0:
		_growth_modifier.add_modification(ModificationType.enm.MOD_DAMAGE_ADD_PERC, -unascended_penalty, 0)
		_growth_modifier.add_modification(ModificationType.enm.MOD_SPELL_DAMAGE_DEALT, -unascended_penalty, 0)
#	Support hybrids grow their support instead, in their behavior
	if _attunement > 0 && !HybridTowers.is_support(_id):
		var bonus: float = _attunement * HybridTowers.get_attunement_per_wave(_id)
		_growth_modifier.add_modification(ModificationType.enm.MOD_DAMAGE_ADD_PERC, bonus, 0)
		_growth_modifier.add_modification(ModificationType.enm.MOD_SPELL_DAMAGE_DEALT, bonus, 0)
	add_modifier(_growth_modifier)


#########################
###     Callbacks     ###
#########################

# Hybrids that spread their attacks spread them further with
# Attunement: more projectiles, bounces or a bigger splash
func _apply_attunement_spread():
	if HybridTowers.has_multishot_spread(_id):
		set_target_count(HybridTowers.get_projectile_count(TowerProperties.get_multishot(_id), _attunement))
	elif _attack_style == AttackStyle.BOUNCE:
		_bounce_count_max = _base_bounce_count_max + HybridTowers.get_extra_bounces(_attunement)
	elif _attack_style == AttackStyle.SPLASH:
		var scale: float = 1.0 + HybridTowers.get_splash_bonus(_attunement)
#		NOTE: a new dictionary, the first one can be shared
#		with TowerProperties
		var new_map: Dictionary = {}
		for splash_range in _base_splash_map.keys():
			new_map[splash_range * scale] = _base_splash_map[splash_range]
		_splash_map = new_map


func get_bounce_count_max() -> int:
	return _bounce_count_max


func get_splash_map() -> Dictionary:
	return _splash_map


func _on_team_level_changed():
	_attunement += 1
	_apply_attunement_spread()
	_refresh_growth_modifier()
	if _tower_behavior.has_method("on_attunement_changed"):
		_tower_behavior.on_attunement_changed()
	attunement_changed.emit()


func _on_selected_changed():
	var selected: bool = is_selected()
	_range_indicator_parent.visible = selected
	for range_indicator in _range_indicator_list:
		range_indicator.visible = selected && _is_shown_when_selected(range_indicator)

#	Aura targets change as towers are built, sold and moved, so
#	the highlights are updated while selected
	if selected && !get_aura_list().is_empty():
		if _aura_highlight_timer == null:
			_aura_highlight_timer = Timer.new()
			_aura_highlight_timer.wait_time = AURA_HIGHLIGHT_UPDATE_PERIOD
			_aura_highlight_timer.timeout.connect(_update_aura_highlights)
			add_child(_aura_highlight_timer)
		_aura_highlight_timer.start()
	elif _aura_highlight_timer != null:
		_aura_highlight_timer.stop()
	_update_aura_highlights()


func _on_target_tree_exited(target: Creep):
	_remove_target(target)


func _on_item_container_items_changed():
	items_changed.emit()


func _on_mana_changed():
	var mana_ratio: float = get_mana_ratio()
	_mana_bar.ratio = mana_ratio


func _on_projectile_target_hit(projectile: Projectile, target: Unit):
	match _attack_style:
		AttackStyle.NORMAL:
			_on_projectile_target_hit_normal(projectile, target)
		AttackStyle.SPLASH:
			_on_projectile_target_hit_splash(projectile, target)
		AttackStyle.BOUNCE:
			_on_projectile_target_hit_bounce(projectile, target)


# NOTE: only the first target is considered to be the "main
# target" in case of multishot. This is how it works in
# original game.
func _on_projectile_target_hit_normal(projectile: Projectile, target: Unit):
	var randomize_damage: bool = true
	var damage: float = get_current_attack_damage_with_bonus(randomize_damage)
	var target_is_first: bool = projectile.user_int2 == 1
	var is_main_target: bool = target_is_first
	
	_do_damage_from_projectile(projectile, target, damage, is_main_target)


func _on_projectile_target_hit_splash(projectile: Projectile, main_target: Unit):
	if _splash_map.is_empty():
		return

	var randomize_damage: bool = true
	var damage: float = get_current_attack_damage_with_bonus(randomize_damage)
	var is_main_target: bool = true

	_do_damage_from_projectile(projectile, main_target, damage, is_main_target)

	var splash_pos: Vector2
	if main_target != null:
		splash_pos = main_target.get_position_wc3_2d()
	else:
		splash_pos = projectile.get_position_wc3_2d()

#	Process splash ranges from closest to furthers,
#	so that strongest damage is applied
	var splash_range_list: Array = _splash_map.keys()
	splash_range_list.sort()

	var splash_range_max: float = splash_range_list.back()

	var creep_list: Array = Utils.get_units_in_range(self, _attack_target_type, splash_pos, splash_range_max)

	if main_target != null:
		creep_list.erase(main_target)

	for neighbor in creep_list:
#		NOTE: need to check validity because splash attack
#		may trigger an exploding creep ability which will
#		kill other splash attack targets before they are
#		processed.
		if !Utils.unit_is_valid(neighbor):
			continue

		var neighbor_pos: Vector2 = neighbor.get_position_wc3_2d()
		var distance: float = splash_pos.distance_to(neighbor_pos)

		for splash_range in splash_range_list:
			var creep_is_in_range: bool = distance < splash_range

			if creep_is_in_range:
				var splash_damage_ratio: float = _splash_map[splash_range]
				var splash_damage: float = damage * splash_damage_ratio
				var splash_is_main_target: bool = false
				_do_damage_from_projectile(projectile, neighbor, splash_damage, splash_is_main_target)

				break


func _on_projectile_target_hit_bounce(projectile: Projectile, current_target: Unit):
	var current_damage: float = projectile.user_real
	var current_bounce_index: int = projectile.user_int
	var bounce_visited_list: Array[Unit] = projectile.get_tower_bounce_visited_list()
	if current_target != null:
		bounce_visited_list.append(current_target)

	var is_first_bounce: bool = current_bounce_index == 0
	var is_main_target: bool = is_first_bounce

	var bounce_pos: Vector3
	if current_target != null:
		bounce_pos = current_target.get_position_wc3()
	else:
		bounce_pos = projectile.get_position_wc3()

	_do_damage_from_projectile(projectile, current_target, current_damage, is_main_target)

# 	Launch projectile for next bounce, if bounce isn't over
	var bounce_end: bool = current_bounce_index == _bounce_count_max - 1

	if bounce_end:
		return

	var next_damage: float = current_damage * (1.0 - _bounce_damage_multiplier)

	var next_target: Creep = _get_next_bounce_target(bounce_pos, bounce_visited_list)

	if !Utils.unit_is_valid(next_target):
		return

	var next_projectile: Projectile = _make_projectile(bounce_pos, next_target)
	next_projectile.user_real = next_damage
	next_projectile.user_int = current_bounce_index + 1
	next_projectile._tower_bounce_visited_list = bounce_visited_list
#	NOTE: save crit count in projectile so that it can be
#	used when projectile reaches the target to calculate
#	damage
	next_projectile.set_tower_crit_count(projectile.get_tower_crit_count())
	next_projectile.set_tower_crit_ratio(projectile.get_tower_crit_ratio())


#########################
### Setters / Getters ###
#########################

# Makes all future attack projectiles invisible. Useful in
# rare cases.
func hide_attack_projectiles():
	_hide_attack_projectiles = true


# This f-n changes how many targets the tower can attack at
# the same time. Note that the default value of this
# property is loaded from tower properties CSV when tower is
# created. After that, if this f-n is called from tower
# script the original value is overwritten.
func set_target_count(count: int):
	_target_count_from_tower = count


func set_target_count_from_item(count: int):
	_target_count_from_item = count


func get_target_count_from_item() -> int:
	return _target_count_from_item


# NOTE: tower.getTargetCount() in JASS
func get_target_count() -> int:
	return _target_count_from_tower + _target_count_from_item


# Tower is attacking while it has valid targets in range.
# NOTE: for towers which don't attack, the target list is
# always empty, so treat such towers as always attacking.
# This is to ensure that items with offensive autocasts
# still get triggered when equipped on such towers.
func is_in_combat() -> bool:
	return _is_in_combat


# NOTE: tower.countFreeSlots() in JASS
func count_free_slots() -> int:
	var item_count: int = _item_container.get_item_count()
	var capacity: int = _item_container.get_capacity()
	var free_slots = capacity - item_count

	return free_slots


# NOTE: tower.haveItemSpace() in JASS
func have_item_space() -> bool:
	return _item_container.have_item_space()


func get_oils() -> Array[Item]:
	return _item_container.get_oil_list()


func get_items() -> Array[Item]:
	return _item_container.get_item_list()


func get_item_count() -> int:
	return _item_container.get_item_count()


# NOTE: slot_number starts at 1 instead of 0
# NOTE: tower.getHeldItem() in JASS
func get_held_item(slot_number: int) -> Item:
	var slot_index: int = slot_number - 1
	return _item_container.get_item_at_index(slot_index)


func get_item_tower_details() -> Array[MultiboardValues]:
	var out: Array[MultiboardValues] = []

	var item_list: Array[Item] = _item_container.get_item_list()
	
	for item in item_list:
		var board: MultiboardValues = item.on_tower_details()

		if board != null:
			out.append(board)

	return out


func get_log_name() -> String:
	return get_display_name()


func get_item_container() -> ItemContainer:
	return _item_container


func get_ability_button_data_list() -> Array[AbilityButton.Data]:
	var list: Array[AbilityButton.Data] = []

	var tower_id: int = get_id()

	var attack_enabled: bool = TowerProperties.get_attack_enabled(get_id())
	if attack_enabled:
		var attack_ability: AbilityButton.Data = AbilityButton.Data.new()
		var attack_description: String = _get_attack_ability_description()
		attack_ability.name_english = Constants.TOWER_ATTACK_ABILITY_NAME_ENGLISH
		attack_ability.ability_name = tr("TOWER_ATTACK_ABILITY_TITLE")
		attack_ability.icon = AttackType.get_icon_path(get_attack_type())
		attack_ability.description_long = attack_description
		list.append(attack_ability)

	var specials_description: String = RichTexts.get_tower_specials_text(tower_id)
	if !specials_description.is_empty():
		var specials: AbilityButton.Data = AbilityButton.Data.new()
		specials.ability_name = tr("TOWER_SPECIALS_TITLE")
		specials.icon = "res://resources/icons/rockets/rocket_04.tres"
		specials.description_long = specials_description
		list.append(specials)

	if _attack_style == AttackStyle.SPLASH:
		var splash_attack: AbilityButton.Data = AbilityButton.Data.new()
		splash_attack.ability_name = tr("TOWER_SPLASH_ATTACK_TITLE")
		splash_attack.icon = "res://resources/icons/rockets/rocket_05.tres"
		var splash_attack_text: String = RichTexts.get_tower_splash_attack_text(tower_id)
		splash_attack.description_long = splash_attack_text
		list.append(splash_attack)

	if _attack_style == AttackStyle.BOUNCE:
		var bounce_attack: AbilityButton.Data = AbilityButton.Data.new()
		bounce_attack.ability_name = tr("TOWER_BOUNCE_ATTACK_TITLE")
		bounce_attack.icon = "res://resources/icons/daggers/dagger_09.tres"
		var bounce_attack_text: String = RichTexts.get_tower_bounce_attack_text(tower_id)
		bounce_attack.description_long = bounce_attack_text
		list.append(bounce_attack)

#	NOTE: need to use _target_count_from_tower without
#	adding _target_count_from_item so that item's bonus is
#	not displayed in tower info.
	if _target_count_from_tower > 1:
		var multishot: AbilityButton.Data = AbilityButton.Data.new()
		multishot.ability_name = tr("TOWER_MULTISHOT_TITLE")
		multishot.icon = "res://resources/icons/spears/many_spears_01.tres"
		var multishot_tooltip: String = RichTexts.get_tower_multishot_text(tower_id)
		multishot.description_long = multishot_tooltip
		list.append(multishot)

#	Hybrids: Attunement, what this tower gains every wave
	if HybridTowers.is_hybrid(tower_id):
		var attunement: AbilityButton.Data = AbilityButton.Data.new()
		attunement.name_english = "Attunement"
		attunement.ability_name = "Attunement"
		attunement.icon = HybridTowers.ATTUNEMENT_ICON
		attunement.description_long = HybridTowers.get_attunement_text(self)
		list.append(attunement)

	return list


func get_current_target() -> Unit:
	if !_target_list.is_empty():
		var target: Unit = _target_list.front()

#		NOTE: need to check validity here because target may
#		be in list but become invalid because it just died
		if Utils.unit_is_valid(target):
			return target
		else:
			return null
	else:
		return null


# NOTE: this must be called once after the tower is created
# but before it's added to game scene
func set_id(id: int):
	_id = id


func get_id() -> int:
	return _id


func get_tier() -> int:
	return TowerProperties.get_tier(_id)

# NOTE: tower.getFamily() in JASS
func get_family() -> int:
	return TowerProperties.get_family(_id)


# NOTE: tower.getElement() in JASS
# NOTE: a hybrid tower's first element, use has_element() to
# check for an element
func get_element() -> Element.enm:
	return TowerProperties.get_element(_id)


# True for the tower's element, and for both elements of a
# hybrid tower (see HybridTowers)
func has_element(element: Element.enm) -> bool:
	return HybridTowers.has_element(_id, element)


# This is the base time between tower attacks, before
# applying modifications. Do not confuse this value with
# MOD_ATTACKSPEED.
# attack speed = time in seconds
# MOD_ATTACKSPEED = multiplier which reduces/increases the time
# NOTE: tower.getBaseAttackspeed() in JASS
func get_base_attack_speed() -> float:
	return TowerProperties.get_base_attack_speed(_id)

# This is the actual time between tower attacks, after
# applying modifications.
# Example: If the base attack speed is 2.0 seconds and the
# tower has 1.25 attack speed, then the real attack cooldown
# will be 2.0/1.25 == 1.6 seconds.
# NOTE: tower.getCurrentAttackSpeed() in JASS
func get_current_attack_speed() -> float:
	var attack_speed: float = get_base_attack_speed()
	var attack_speed_mod: float = get_attack_speed_modifier()
	var current_attack_speed: float = attack_speed / attack_speed_mod

	return current_attack_speed


func get_remaining_cooldown() -> float:
	return max(0, _current_attack_cooldown)

func get_damage_min() -> int:
	return TowerProperties.get_damage_min(_id)

func get_damage_max() -> int:
	return TowerProperties.get_damage_max(_id)

# Returns the base damage, without bonuses to base damage
# NOTE: tower.getBaseDamage() in JASS
func get_base_damage() -> int:
	return TowerProperties.get_base_damage(_id)


# NOTE: this value is sum of MOD_DAMAGE_ADD and bonus
# derived from MOD_DPS_ADD. Doesn't include
# MOD_DAMAGE_ADD_PERC.
func get_damage_add_overall() -> float:
	var damage_add: float = get_damage_add()
	var dps_bonus: float = get_dps_bonus()
	var base_attack_speed: float = get_base_attack_speed()
	var dps_mod: float = dps_bonus * base_attack_speed
	var result: float = damage_add + dps_mod

	return result


# Returns base damage, including bonuses to base damage
# NOTE: tower.getCurrentAttackDamageBase() in JASS
func get_current_attack_damage_base() -> float:
	var base_damage: float = get_base_damage()
	var base_bonus: float = get_base_damage_bonus()
	var base_bonus_percent: float = get_base_damage_bonus_percent()
	var base_damage_with_bonus: float = (base_damage + base_bonus) * base_bonus_percent

	return base_damage_with_bonus


# NOTE: by default this value is based on the average of
# tower's min and max damage. When tower is calculating
# attack damage, the randomize_damage arg is set to true so
# that this f-n returns random value between min and max.
# NOTE: tower.getCurrentAttackDamageWithBonus() in JASS
func get_current_attack_damage_with_bonus(randomize_damage: bool = false) -> float:
	var base_damage: float
	var damage_min: float = get_damage_min()
	var damage_max: float = get_damage_max()
	if randomize_damage:
		base_damage = Globals.synced_rng.randf_range(damage_min, damage_max)
	else:
		base_damage = floori((damage_min + damage_max) / 2)

	var base_bonus: float = get_base_damage_bonus()
	var base_bonus_percent: float = get_base_damage_bonus_percent()
	var damage_add_total: float = get_damage_add_overall()
	var damage_add_percent: float = get_damage_add_percent()

	var overall_base_damage: float = (base_damage + base_bonus) * base_bonus_percent
	var overall_damage: float = (overall_base_damage + damage_add_total) * damage_add_percent

	overall_damage = max(0, overall_damage)

	return overall_damage


# How much damage the tower deals with its attack per second on average (not counting in any crits). 
func get_overall_dps() -> float:
	var damage: float = get_current_attack_damage_with_bonus()
	var attack_speed: float = get_current_attack_speed()
	var dps: float = damage / attack_speed

	return dps


# How much damage the tower deals with its attack per second on average when 
# counting attack crits and multicrits.
func get_dps_with_crit() -> float:
	# Extra crit damage per successful crit:
	# if crit_damage = 1.5x, then extra = 0.5
	var extra_per_crit: float = get_prop_atk_crit_damage() - 1.0
	
	# Loop parameters
	var remaining_multicrits: int = get_prop_multicrit_count()      # M
	var current_crit_chance: float = get_prop_atk_crit_chance()     # initial p_1

	# Probability that the chain survives to stage k (P[crits ≥ k])
	var chain_prob_at_least_k: float = 1.0

	# Expected crit multiplier:
	# E[multiplier] = 1 + extra * Σ_{k=1..M} P(crits ≥ k)
	var expected_crit_multiplier: float = 1.0

	while remaining_multicrits > 0:
		# Compute effective crit probability for this stage, clamped to cap
		# and update chain -> probability of reaching at least this stage
		chain_prob_at_least_k *= clampf(current_crit_chance, 0.0, Constants.ATK_CRIT_CHANCE_CAP)

		# Add contribution of this stage
		expected_crit_multiplier += extra_per_crit * chain_prob_at_least_k

		# Prepare for next stage: diminish chance
		current_crit_chance *= Constants.ATK_MULTICRIT_DIMISHING
		remaining_multicrits -= 1

	var dps: float = get_overall_dps()
	var dps_with_crit: float = dps * expected_crit_multiplier
	
	return dps_with_crit


# How much damage the tower dealt in total
# NOTE: getOverallDamage() in JASS, renamed to avoid confusion
func get_total_damage() -> float:
	return _damage_dealt_total
	
func get_total_damage_by_type(damage_source: DamageSource = DamageSource.Attack) -> float:
	if damage_source == DamageSource.Attack:
		return _attack_damage_dealt
	if damage_source == DamageSource.Spell:
		return _spell_damage_dealt
	return 0.0

# How much damage the tower dealt in total, during last 5 waves
func get_total_damage_recent(use_damage_source: bool = false, damage_source: DamageSource = DamageSource.Attack) -> float:
	var total_damage_recent: float = 0
	
	var team: Team = _player.get_team()
	var current_wave_level: int = team.get_level()
	
	var damage_dealt_to_wave_map: Dictionary = _damage_dealt_to_wave_map
	if use_damage_source and damage_source == DamageSource.Attack:
		damage_dealt_to_wave_map = _attack_damage_dealt_to_wave_map
	if use_damage_source and damage_source == DamageSource.Spell:
		damage_dealt_to_wave_map = _spell_damage_dealt_to_wave_map
		
	for i in range(current_wave_level, current_wave_level - 5, -1):
		var damage_to_wave: float = damage_dealt_to_wave_map.get(i, 0)
		total_damage_recent += damage_to_wave
	
	return total_damage_recent

# How much kills the tower has in total
func get_kills() -> int:
	return _kill_count

# What was the max hit damage the tower dealt
func get_best_hit() -> float:
	return _best_hit

func get_base_range() -> float:
	return TowerProperties.get_range(_id)

# NOTE: tower.getRange() in JASS
func get_range() -> float:
	var original_range: float = get_base_range()
	var player: Player = get_player()
	var builder: Builder = player.get_builder()
	var builder_range_bonus: float = builder.get_range_bonus()
	var attack_range_bonus: float = player.get_attack_range_bonus()
	var boon_range_bonus: float = player.get_roguelike().get_range_bonus()
	var total_range: float = original_range + builder_range_bonus + attack_range_bonus + boon_range_bonus + _relic_range_bonus

	return total_range


# NOTE: tower.getRarity() in JASS
func get_rarity() -> Rarity.enm:
	return TowerProperties.get_rarity(_id)
	
func get_display_name() -> String:
	return TowerProperties.get_display_name(_id)

# NOTE: tower.getAttackType() in JASS
func get_attack_type() -> AttackType.enm:
	return TowerProperties.get_attack_type(_id)

# NOTE: tower.getGoldCost() in JASS
func get_gold_cost() -> int:
	return TowerProperties.get_cost(_id)

func get_inventory_capacity() -> int:
	var original_capacity: int = TowerProperties.get_inventory_capacity(_id)
	var builder: Builder = get_player().get_builder()
	var builder_item_slots_bonus: int = builder.get_item_slots_bonus()
	var boon_item_slots_bonus: int = get_player().get_roguelike().get_item_slot_bonus()
	var total_capacity: int = original_capacity + builder_item_slots_bonus + boon_item_slots_bonus
	total_capacity = clampi(total_capacity, 1, Constants.INVENTORY_CAPACITY_MAX)

	return total_capacity


func add_relic_range_bonus(value: float):
	_relic_range_bonus += value
	refresh_range()


func add_relic_aura_range_bonus(value: float):
	_relic_aura_range_bonus += value
	refresh_range()


func get_relic_aura_range_bonus() -> float:
	return _relic_aura_range_bonus


# The range circles follow bonuses which come after the tower is
# built: Long Reach (boon), Long Barrel and Aura Lens (relics)
func refresh_range():
	var attack_bonus: float = get_player().get_roguelike().get_range_bonus() + _relic_range_bonus
	for i in range(mini(_range_data_list.size(), _range_indicator_list.size())):
		var range_data: RangeData = _range_data_list[i]
		var radius: float = range_data.get_radius_with_builder_bonus(get_player())
		if !range_data.targets_creeps:
			radius += Constants.RANGE_CHECK_BONUS_FOR_TOWERS
		if range_data.is_attack_range:
			radius += attack_bonus
		elif range_data.affected_by_builder:
			radius += _relic_aura_range_bonus
		_range_indicator_list[i].set_radius(radius)

	range_changed.emit()


# Avatar boon: the chosen tower looks bigger
func set_avatar_look(value: bool):
	_sprite_parent.scale = Vector2.ONE * (1.4 if value else 1.0)


# Grows the item slots when the capacity went up, for example
# from a boon
func update_inventory_capacity():
	var capacity: int = get_inventory_capacity()
	if capacity > _item_container.get_capacity():
		_item_container.set_capacity(capacity)
		_item_container.items_changed.emit()


func get_attack_enabled() -> bool:
	return TowerProperties.get_attack_enabled(_id)


#########################
###       Static      ###
#########################

# Return new unique instance of the Tower by its ID. Get
# script for tower and attach to scene. Script name matches
# with scene name so this can be done automatically instead
# of having to do it by hand in scene editor.
static func make(id: int, player: Player, preceding_tower: Tower = null) -> Tower:
	var tower: Tower = Preloads.tower_scene.instantiate()
	var script_path: String = TowerProperties.get_script_path(id)
	var tower_behavior_script: Script = load(script_path)
	var tower_behavior: TowerBehavior = tower_behavior_script.new()
	tower._tower_behavior = tower_behavior
	tower.add_child(tower_behavior)
	var tower_sprite: Sprite2D = TowerSprites.get_sprite(id)
	var visual_node: Node2D = tower.get_node("Visual")
	var sprite_parent_node: Node2D = tower.get_node("Visual/SpriteParent")
	
	if visual_node == null:
		push_error("visual node is null")
		
		return null

	sprite_parent_node.add_child(tower_sprite)
	tower._sprite = tower_sprite
	
	tower._temp_preceding_tower = preceding_tower

	tower.set_id(id)
	tower.set_player(player)

	return tower


# Attack object made by tools/tower_art/import_projectiles.gd,
# or "" to use the plain projectile
func _find_attack_object_path() -> String:
	var sprite_name: String = TowerProperties.get_sprite_path(get_id()).get_file().get_basename()
	var family_slug: String = sprite_name.substr(0, sprite_name.rfind("_"))
	var path: String = ATTACK_OBJECT_DIR.path_join(family_slug + ".tscn")
	if !ResourceLoader.exists(path):
		return ""

	return path


func _has_attack_object() -> bool:
	return !_attack_object_path.is_empty()
