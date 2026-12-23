class_name RecordsPanel extends PanelContainer


# Shows the achievements of the active profile: which game
# lengths were won on which difficulty and with which
# workers, the best infinite run and unlocked towers.
#
# NOTE: UI is created programmatically. The panel has a
# fixed size and scrolls, so it never changes size when the
# profile changes.

const PANEL_SIZE: Vector2 = Vector2(760, 640)
const WIN_MODES: Array[int] = [Constants.WAVE_COUNT_TRIAL, Constants.WAVE_COUNT_FULL, Constants.WAVE_COUNT_LONG, Constants.WAVE_COUNT_EPIC]

var _label: RichTextLabel


func _ready():
	custom_minimum_size = PANEL_SIZE

	var vbox: VBoxContainer = VBoxContainer.new()
	add_child(vbox)

	var title: Label = Label.new()
	title.text = "Records"
	title.theme_type_variation = &"LabelLarge"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	_label = RichTextLabel.new()
	_label.bbcode_enabled = true
	_label.fit_content = false
	_label.scroll_active = true
	_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_label)

	update_records()
	Progression.changed.connect(update_records)


func update_records():
	var text: String = ""

	text += "[color=GOLD]Victories[/color]\n"
	text += _get_victory_table()
	text += " \n"

	var record_list: Array = Progression.get_all_infinite_records()
	var active_profile: String = Progression.get_active_profile_name()
	var best_wave: int = 0
	for record in record_list:
		if record.get("profile", "") == active_profile:
			best_wave = maxi(best_wave, int(record.get("wave", 0)))
	if Progression.is_wave_count_unlocked(Constants.WAVE_COUNT_INFINITE):
		text += "[color=GOLD]Best infinite run:[/color] %s\n \n" % ("wave %d" % best_wave if best_wave > 0 else "none yet")
		text += "[color=GOLD]Endless milestones[/color] (unlocks in the infinite mode)\n%s\n \n" % RoguelikeRewards.get_endless_overview(6, best_wave)

	var hero_line: Array[int] = Progression.get_hero_line()
	text += "[color=GOLD]Workers unlocked:[/color] %d / %d\n" % [Progression.get_hero_unlock_count(), hero_line.size()]
	text += "[color=GOLD]Paragon points:[/color] %d\n \n" % Progression.get_paragon_points()

	text += "[color=GOLD]Unlocked unique towers[/color]\n"
	text += _get_unlocked_towers_text()

	_label.text = text


#########################
###      Private      ###
#########################

func _get_victory_table() -> String:
	var difficulty_list: Array = Difficulty.enm.values()
	var text: String = "[table=%d]" % (difficulty_list.size() + 1)

	text += "[cell][color=GRAY]Mode[/color]     [/cell]"
	for difficulty in difficulty_list:
		text += "[cell]%s   [/cell]" % Difficulty.convert_to_colored_string(difficulty)

	for wave_count in WIN_MODES:
		text += "[cell]%s     [/cell]" % MatchConfig.get_game_length_display_string(wave_count)

		for difficulty in difficulty_list:
			var record: Dictionary = Progression.get_win_record(wave_count, difficulty)
			var count: int = record["count"]
			var cell_text: String = "[color=GOLD]%dx[/color]" % count if count > 0 else "[color=GRAY]-[/color]"
			text += "[cell]%s[/cell]" % cell_text

	text += "[/table]\n"

#	Workers which won each mode, on any difficulty
	for wave_count in WIN_MODES:
		var builder_names: Array[String] = []
		for difficulty in difficulty_list:
			for builder_id in Progression.get_win_record(wave_count, difficulty)["builders"]:
				var builder_name: String = BuilderProperties.get_display_name(builder_id)
				if !builder_names.has(builder_name):
					builder_names.append(builder_name)

		if !builder_names.is_empty():
			text += "%s won with: %s\n" % [MatchConfig.get_game_length_display_string(wave_count), ", ".join(builder_names)]

	return text


func _get_unlocked_towers_text() -> String:
	var text: String = ""

	for element in Element.get_list():
		var unlocked_names: Array[String] = []
		var total: int = 0

		for tower_id in TowerProperties.get_tower_id_list():
			var is_first_tier_unique: bool = TowerProperties.get_rarity(tower_id) == Rarity.enm.UNIQUE && TowerProperties.get_tier(tower_id) == 1
			if !is_first_tier_unique || TowerProperties.get_element(tower_id) != element || HybridTowers.is_hybrid(tower_id):
				continue

			total += 1
			if Progression.is_family_unlocked(TowerProperties.get_family(tower_id)):
				unlocked_names.append(TowerProperties.get_display_name(tower_id))

		unlocked_names.sort()
		text += "%s %d/%d: %s\n" % [Element.convert_to_colored_string(element), unlocked_names.size(), total, ", ".join(unlocked_names)]

#	Unique hybrids get their own line
	var hybrid_names: Array[String] = []
	var hybrid_total: int = 0
	for tower_id in HybridTowers.get_first_tier_list():
		if TowerProperties.get_rarity(tower_id) != Rarity.enm.UNIQUE:
			continue

		hybrid_total += 1
		if Progression.is_family_unlocked(TowerProperties.get_family(tower_id)):
			hybrid_names.append(TowerProperties.get_display_name(tower_id))
	hybrid_names.sort()
	text += "Hybrids %d/%d: %s\n" % [hybrid_names.size(), hybrid_total, ", ".join(hybrid_names)]

	return text
