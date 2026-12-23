class_name TowerMiniDetails extends TabContainer


# Displays tower stats inside unit menu


var _tower: Tower = null

@export var _dmg_left_label: RichTextLabel
@export var _dmg_right_label: RichTextLabel
@export var _oils_label: RichTextLabel


#########################
###       Public      ###
#########################

func set_tower(tower: Tower):
	_tower = tower
	_update_autooil_buttons()


#########################
###     Built-in      ###
#########################

func _ready():
	_add_autooil_buttons()
	EventBus.autooil_changed.connect(_update_autooil_buttons)
	_make_side_tabs.call_deferred()
#	The stats are one table with names, see _get_stats_text()
	_dmg_right_label.hide()


#########################
###     Side tabs     ###
#########################

const SIDE_TAB_WIDTH: int = 78
const SIDE_TAB_NAMES: Array[String] = ["Stats", "Oils", "Autooil"]
const STAT_NAME_COLOR: String = "b9bdc9"

var _side_tab_buttons: Array[Button] = []


# The tabs run down the left side of the box instead of across
# the top: the tab bar is hidden, a column of buttons is put
# next to this container (both go into a new row where this
# container was) and switches the tabs. The row keeps this
# container's width, so the panel doesn't grow.
func _make_side_tabs():
	var parent: Node = get_parent()
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "TowerMiniDetailsRow"
	row.size_flags_vertical = size_flags_vertical
	row.custom_minimum_size = custom_minimum_size
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	parent.move_child(row, get_index())
	reparent(row, false)

	tabs_visible = false
#	Size the box by all tabs, so switching tabs doesn't resize it
	use_hidden_tabs_for_min_size = true
	custom_minimum_size.x = maxf(0, custom_minimum_size.x - SIDE_TAB_WIDTH - 6)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size.x = SIDE_TAB_WIDTH
	column.add_theme_constant_override("separation", 6)
	row.add_child(column)
	row.move_child(column, 0)
	var group: ButtonGroup = ButtonGroup.new()
	for i in range(get_tab_count()):
		var button: Button = Button.new()
		button.text = SIDE_TAB_NAMES[i] if i < SIDE_TAB_NAMES.size() else get_tab_title(i)
		button.toggle_mode = true
		button.button_group = group
		button.focus_mode = Control.FOCUS_NONE
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_color_override("font_pressed_color", Color.GOLD)
		button.add_theme_color_override("font_hover_pressed_color", Color.GOLD)
		button.tooltip_text = get_tab_tooltip(i)
		button.pressed.connect(func(): current_tab = i)
		column.add_child(button)
		_side_tab_buttons.append(button)
	tab_changed.connect(_update_side_tabs)
	_update_side_tabs(current_tab)

#	NOTE: the tabs always end where the box ends, also if the
#	box gets taller than the row, for example when its contents
#	grow
	resized.connect(func(): column.custom_minimum_size.y = size.y)
	column.custom_minimum_size.y = size.y

#	The row shows and hides with this container (the unit menu
#	hides it for creeps)
	visibility_changed.connect(func(): row.visible = visible)
	row.visible = visible


func _update_side_tabs(tab: int):
	for i in range(_side_tab_buttons.size()):
		_side_tab_buttons[i].set_pressed_no_signal(i == tab)


#########################
###      Autooil      ###
#########################

const AUTOOIL_COLUMNS: int = 4
const AUTOOIL_OFF_COLOR: Color = Color(0.3, 0.3, 0.3)
const AUTOOIL_ON_BORDER: Color = Color(1.0, 0.8, 0.2)

# Oil type -> button
var _autooil_buttons: Dictionary = {}


# One button per oil type, with the icon of its best oil, in a
# grid that fills the Auto tab. A lit button means new oils of that
# type go to this tower. Each oil type goes to one tower, so
# turning it on here turns it off on the tower that had it.
func _add_autooil_buttons():
#	Own tab after "Oils", which keeps the list of applied oils
	var autooil_tab: VBoxContainer = VBoxContainer.new()
	autooil_tab.name = "Autooil"
	add_child(autooil_tab)
	set_tab_tooltip(get_tab_count() - 1, "Autooil: choose oil types that go straight to this tower when they drop")

	var title: Label = Label.new()
	title.text = "New oils go to this tower"
	title.add_theme_font_size_override("font_size", 20)
#	NOTE: clip so a long title can't widen the box
	title.clip_text = true
	autooil_tab.add_child(title)

	var grid: GridContainer = GridContainer.new()
	grid.columns = AUTOOIL_COLUMNS
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	autooil_tab.add_child(grid)

#	NOTE: in the order the oil types are defined, weakest to
#	strongest, so the three best (Tears of the Gods, Pure Aether
#	and Wizard's Soul) are together in the last row.
#	AutoOil.get_oil_type_list() is alphabetical.
	for oil_type in AutoOil.OIL_TYPE_MAP.keys():
		var oil_list: Array = AutoOil.OIL_TYPE_MAP[oil_type]
		var best_oil: int = oil_list.back()
		var button: TextureButton = TextureButton.new()
		button.texture_normal = ItemProperties.get_icon(best_oil)
		button.ignore_texture_size = true
		button.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.size_flags_vertical = Control.SIZE_EXPAND_FILL
		button.focus_mode = Control.FOCUS_NONE
		button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		button.pressed.connect(func(): EventBus.player_requested_autooil.emit(_tower, oil_type))
		var frame: PanelContainer = PanelContainer.new()
		frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
		frame.add_child(button)
		grid.add_child(frame)
		_autooil_buttons[oil_type] = button

	_update_autooil_buttons()


func _update_autooil_buttons():
#	NOTE: no tower before one is selected (and no players yet
#	when the menu is created)
	if _tower == null:
		return

	var player: Player = PlayerManager.get_local_player()
	for oil_type in _autooil_buttons:
		var button: TextureButton = _autooil_buttons[oil_type]
		var oil_name: String = ItemProperties.get_display_name(AutoOil.OIL_TYPE_MAP[oil_type].back()).get_slice(" (", 0)
		var assigned: Tower = null
		if player != null:
			assigned = player.get_autooil_tower_for_type(oil_type)
		var is_on: bool = _tower != null && assigned == _tower
		button.modulate = Color.WHITE if is_on else AUTOOIL_OFF_COLOR
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(1.0, 0.8, 0.2, 0.15) if is_on else Color(0, 0, 0, 0.3)
		style.set_border_width_all(3 if is_on else 1)
		style.border_color = AUTOOIL_ON_BORDER if is_on else Color(1, 1, 1, 0.12)
		style.set_corner_radius_all(4)
		style.set_content_margin_all(5)
		button.get_parent().add_theme_stylebox_override("panel", style)
		var state: String
		if is_on:
			state = "On: new %s oils go to this tower. Click to turn off." % oil_type
		elif assigned != null:
			state = "Off. New %s oils go to %s. Click to send them here instead." % [oil_type, assigned.get_display_name()]
		else:
			state = "Off. Click to send new %s oils to this tower." % oil_type
		button.tooltip_text = "%s\n%s\n%s" % [oil_name, _get_oil_type_effects(oil_type), state]


# What the oils of a type give a tower, one line per oil
# (common to rare), for example
# "Oil of Sharpness: +4% base damage (+0.16%/lvl)"
func _get_oil_type_effects(oil_type: String) -> String:
	var text: String = ""
	for oil in AutoOil.OIL_TYPE_MAP[oil_type]:
		var effects: String = ItemProperties.get_specials_modifier(oil).get_tooltip_text().strip_edges().replace("\n", ", ")
		text += "%s: %s\n" % [ItemProperties.get_display_name(oil), effects]

	return text


#########################
###      Private      ###
#########################

# NOTE: this code consumes a lot of frametime so it needs to
# be called sparingly. That's why it's not called every
# frame in _process().
func _update_labels():
	if _tower == null:
		return
	
	_dmg_left_label.clear()
	_dmg_left_label.append_text(_get_stats_text())
	
	var oils_text: String = _get_tower_oils_text()
	_oils_label.clear()
	_oils_label.append_text(oils_text)


# The stats a player looks at most, one per line with its name.
# The Details window has all of them. Spell damage and mana only
# show for towers where they matter.
func _get_stats_text() -> String:
	var crit_text: String = "%s %s" % [Utils.format_percent(_tower.get_prop_atk_crit_chance(), 1), TowerDetails.multiplier_format(_tower.get_prop_atk_crit_damage())]
	var multicrit: int = _tower.get_prop_multicrit_count()

	var row_list: Array = [
		["DPS", TowerDetails.int_format(roundi(_tower.get_dps_with_crit())), "Damage per second, with crits"],
		["Damage", TowerDetails.int_format(roundi(_tower.get_current_attack_damage_with_bonus())), "Damage per attack, with all bonuses"],
		["Speed", "%ss" % Utils.format_float(_tower.get_current_attack_speed(), 2), "Attack speed: seconds between two attacks, lower is faster"],
		["Range", str(floori(_tower.get_range())), "Attack range"],
		["Crit", crit_text, "Attack crit chance and crit damage" + (". Up to %d crits per attack." % multicrit if multicrit > 1 else "")],
		["Kills", TowerDetails.int_format(_tower.get_kills()), "Creeps killed by this tower"],
	]
	if !is_equal_approx(_tower.get_prop_spell_damage_dealt(), 1.0) || !_tower.get_autocast_list().is_empty():
		row_list.append(["Spell dmg", Utils.format_percent(_tower.get_prop_spell_damage_dealt(), 0), "Damage of the tower's spells"])
	if _tower.get_overall_mana() > 0:
		row_list.append(["Mana/s", Utils.format_float(_tower.get_overall_mana_regen(), 1), "Mana gained per second"])

#	NOTE: the box has a fixed size, eight lines need a smaller font
	var font_size: int = 24 if row_list.size() <= 6 else 20
	var text: String = "[font_size=%d][table=2]" % font_size
	for row in row_list:
		var hint: String = Utils.quote_bbcode_param(row[2])
		text += "[cell padding=0,0,18,0][hint=%s][color=%s]%s[/color][/hint][/cell][cell expand=1][hint=%s]%s[/hint][/cell]" % [hint, STAT_NAME_COLOR, row[0], hint, row[1]]
	text += "[/table][/font_size]"

	return text


func _get_tower_oils_text() -> String:
	var oil_count_map: Dictionary = _get_oil_count_map()
	
	if oil_count_map.is_empty():
		return tr("TOWER_MINI_DETAILS_NO_OILS")

	var text: String = ""

	var oil_name_list: Array = oil_count_map.keys()
	oil_name_list.sort()

	for oil_name in oil_name_list:
		var count: int = oil_count_map[oil_name]

		text += "%s x %s\n" % [str(count), oil_name]

	return text


func _get_oil_count_map() -> Dictionary:
	var oil_list: Array[Item] = _tower.get_item_container().get_oil_list()

	var oil_count_map: Dictionary = {}

	for oil in oil_list:
		var oil_id: int = oil.get_id()
		var oil_name: String = ItemProperties.get_display_name(oil_id)
		var oil_rarity: Rarity.enm = ItemProperties.get_rarity(oil_id)
		var rarity_color: Color = Rarity.get_color(oil_rarity)
		var oil_name_colored: String = Utils.get_colored_string(oil_name, rarity_color)

		if !oil_count_map.has(oil_name_colored):
			oil_count_map[oil_name_colored] = 0

		oil_count_map[oil_name_colored] += 1

	return oil_count_map


#########################
###     Callbacks     ###
#########################

func _on_update_timer_timeout() -> void:
	_update_labels()


func _on_visibility_changed() -> void:
	_update_labels()
