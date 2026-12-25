class_name RecordsPanel extends VBoxContainer


# Shows the achievements of the active profile: which game
# lengths were won on which difficulty and with which
# workers, the best infinite run and unlocked towers.
#
# NOTE: UI is created programmatically. The panel fills the menu
# and scrolls, so it never changes size when the profile changes.

const WIN_MODES: Array[int] = [Constants.WAVE_COUNT_TRIAL, Constants.WAVE_COUNT_FULL, Constants.WAVE_COUNT_LONG, Constants.WAVE_COUNT_EPIC]
const FONT_SIZE: int = 24
const ROW_HEIGHT: float = 38
const NAME_WIDTH: float = 260
const CHECK_WIDTH: float = 28
const MILESTONE_COUNT: int = 6

var _content: VBoxContainer


func _ready():
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var card: PanelContainer = MenuFrame.make_card(24)
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(card)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	card.add_child(MenuFrame.add_scroll_fade(scroll, MenuFrame.COLOR_CARD))

	var margin: MarginContainer = MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_right", 24)
#	The last line can be scrolled out from under the fade
	margin.add_theme_constant_override("margin_bottom", 32)
	scroll.add_child(margin)
	_content = VBoxContainer.new()
	_content.add_theme_constant_override("separation", 4)
	margin.add_child(_content)

	update_records()
	Progression.changed.connect(update_records)


func update_records():
	for child in _content.get_children():
		_content.remove_child(child)
		child.queue_free()

	_add_heading("Victories")
	_add_victories()

	var active_profile: String = Progression.get_active_profile_name()
	var best_wave: int = 0
	for record in Progression.get_all_infinite_records():
		if record.get("profile", "") == active_profile:
			best_wave = maxi(best_wave, int(record.get("wave", 0)))
	var infinite_is_unlocked: bool = Progression.is_wave_count_unlocked(Constants.WAVE_COUNT_INFINITE)

	_add_heading("Progress")
	_add_row("Workers", "%d of %d unlocked" % [Progression.get_hero_unlock_count(), Progression.get_hero_line().size()])
	_add_row("Paragon points", "%d to spend" % Progression.get_paragon_points())
	if infinite_is_unlocked:
		_add_row("Best infinite run", "Wave %d" % best_wave if best_wave > 0 else "None yet")

		_add_heading("Infinite milestones")
		_add_milestones(best_wave)

	_add_heading("Unique towers")
	_add_unlocked_towers()


#########################
###      Private      ###
#########################

func _add_heading(text: String):
	if _content.get_child_count() > 0:
		var gap: Control = Control.new()
		gap.custom_minimum_size.y = 16
		_content.add_child(gap)
	_content.add_child(MenuFrame.make_label(text, MenuFrame.FONT_CARD_TITLE, MenuFrame.COLOR_TITLE))


# A name in a quiet color, and next to it what it's about. Long
# texts wrap in their own column.
func _add_row(row_name: String, text: String, name_color: Color = MenuFrame.COLOR_MUTED, text_color: Color = MenuFrame.COLOR_TEXT) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	_content.add_child(row)
	var name_label: Label = MenuFrame.make_label(row_name, FONT_SIZE, name_color)
	name_label.custom_minimum_size.x = NAME_WIDTH
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	name_label.size_flags_vertical = Control.SIZE_FILL
	row.add_child(name_label)
	var text_label: Label = MenuFrame.make_label(text, FONT_SIZE, text_color)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_label)

	return row


# How often each game length was won on each difficulty
func _add_victories():
	var difficulty_list: Array = Difficulty.enm.values()
	var grid: GridContainer = GridContainer.new()
	grid.columns = difficulty_list.size() + 1
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 0)
	_content.add_child(grid)

	_add_victory_cell(grid, "", MenuFrame.COLOR_MUTED, true)
	for difficulty in difficulty_list:
		_add_victory_cell(grid, Difficulty.get_display_string(difficulty), MenuFrame.COLOR_MUTED)
	for wave_count in WIN_MODES:
		_add_victory_cell(grid, MatchConfig.get_game_length_display_string(wave_count), MenuFrame.COLOR_TEXT, true)
		for difficulty in difficulty_list:
			var count: int = Progression.get_win_record(wave_count, difficulty)["count"]
			_add_victory_cell(grid, "%d" % count if count > 0 else "-", MenuFrame.COLOR_TITLE if count > 0 else MenuFrame.COLOR_OFF)

#	Workers which won each length, on any difficulty
	for wave_count in WIN_MODES:
		var builder_names: Array[String] = []
		for difficulty in difficulty_list:
			for builder_id in Progression.get_win_record(wave_count, difficulty)["builders"]:
				var builder_name: String = BuilderProperties.get_display_name(builder_id)
				if !builder_names.has(builder_name):
					builder_names.append(builder_name)

		if !builder_names.is_empty():
			_add_row("%s won with" % MatchConfig.get_game_length_display_string(wave_count), ", ".join(builder_names))


func _add_victory_cell(grid: GridContainer, text: String, color: Color, is_name: bool = false):
	var label: Label = MenuFrame.make_label(text, FONT_SIZE, color)
	label.custom_minimum_size = Vector2(NAME_WIDTH if is_name else 0.0, ROW_HEIGHT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if !is_name:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_child(label)


func _add_milestones(best_wave: int):
	for line in RoguelikeRewards.get_endless_line_list(MILESTONE_COUNT):
		var is_reached: bool = best_wave >= line["level"]
		var row: HBoxContainer = _add_row("Wave %d" % line["level"], line["text"], MenuFrame.COLOR_GOOD if is_reached else MenuFrame.COLOR_MUTED)
#		A green check in a column of its own
		var check: TextureRect = MenuFrame.make_picture(preload("res://art/ui/menu/check.png") if is_reached else null, Vector2(CHECK_WIDTH, 24))
		row.add_child(check)
		row.move_child(check, 0)
		row.get_child(1).custom_minimum_size.x = NAME_WIDTH - CHECK_WIDTH - 16
	_add_row("", "And so on, every %d waves" % RoguelikeRewards.ENDLESS_MILESTONE_EVERY, MenuFrame.COLOR_MUTED, MenuFrame.COLOR_MUTED)


func _add_unlocked_towers():
	for element in Element.get_list():
		var family_list: Array = []
		for tower_id in TowerProperties.get_tower_id_list():
			var is_first_tier_unique: bool = TowerProperties.get_rarity(tower_id) == Rarity.enm.UNIQUE && TowerProperties.get_tier(tower_id) == 1
			if is_first_tier_unique && TowerProperties.get_element(tower_id) == element && !HybridTowers.is_hybrid(tower_id):
				family_list.append(tower_id)
		_add_tower_row(Element.get_display_string(element), family_list, Element.get_color(element))

#	Unique hybrids get their own line
	_add_tower_row("Hybrids", HybridTowers.get_first_tier_list().filter(func(tower_id: int) -> bool: return TowerProperties.get_rarity(tower_id) == Rarity.enm.UNIQUE), MenuFrame.COLOR_MUTED)


func _add_tower_row(row_name: String, tower_list: Array, color: Color):
	var name_list: Array = tower_list.filter(func(tower_id: int) -> bool: return Progression.is_family_unlocked(TowerProperties.get_family(tower_id))).map(func(tower_id: int) -> String: return TowerProperties.get_display_name(tower_id))
	name_list.sort()
	_add_row("%s  %d/%d" % [row_name, name_list.size(), tower_list.size()], ", ".join(name_list) if !name_list.is_empty() else "None yet", color, MenuFrame.COLOR_TEXT if !name_list.is_empty() else MenuFrame.COLOR_OFF)
