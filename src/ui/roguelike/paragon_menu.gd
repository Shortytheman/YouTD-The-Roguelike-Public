class_name ParagonMenu extends PanelContainer


# Lets the player spend paragon points on permanent start
# bonuses. Points are earned by winning runs when there is
# nothing left to unlock.
#
# NOTE: UI is created programmatically in _ready(). All
# labels have fixed sizes so the menu never changes size
# when values change.

signal close_pressed()

const COLUMN_WIDTH: int = 360
const ROW_HEIGHT: int = 128
const DESCRIPTION_HEIGHT: int = 50

var _points_label: Label
var _rank_label_map: Dictionary = {}
var _text_label_map: Dictionary = {}
var _buy_button_map: Dictionary = {}
var _progress_bar_map: Dictionary = {}
var _reset_button: Button


#########################
###     Built-in      ###
#########################

func _ready():
	theme_type_variation = &"MainPanelContainer"

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	var title: Label = Label.new()
	title.text = "Paragon"
	title.theme_type_variation = &"LabelLarge"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	_points_label = Label.new()
	_points_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_points_label.add_theme_color_override("font_color", Color.GOLD)
	vbox.add_child(_points_label)

	var hint: Label = Label.new()
	hint.text = _get_points_hint()
#	NOTE: wraps inside the menu, so the text doesn't widen it
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.size_flags_horizontal = Control.SIZE_FILL
	hint.add_theme_color_override("font_color", Color.LIGHT_GRAY)
	vbox.add_child(hint)

	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 16)
	vbox.add_child(columns)

	for category in ParagonBonuses.Category.values():
		columns.add_child(_make_column(category))

	var button_row: HBoxContainer = HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_END
	button_row.add_theme_constant_override("separation", 10)
	vbox.add_child(button_row)

	_reset_button = Button.new()
	_reset_button.text = "Reset all (refund points)"
	_reset_button.focus_mode = Control.FOCUS_NONE
	_reset_button.pressed.connect(Progression.reset_paragon_ranks)
	button_row.add_child(_reset_button)

	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE_BUTTON")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(func(): close_pressed.emit())
	button_row.add_child(close_button)

	_update_state()
	Progression.changed.connect(_update_state)
	visibility_changed.connect(_on_visibility_changed)


#########################
###      Private      ###
#########################

func _make_column(category: ParagonBonuses.Category) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	column.add_theme_constant_override("separation", 8)

	var header: Label = Label.new()
	header.text = ParagonBonuses.CATEGORY_NAMES[category]
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", Color.GOLD)
	column.add_child(header)

	for bonus_id in ParagonBonuses.get_bonus_ids_for_category(category):
		column.add_child(_make_row(bonus_id))

	return column


func _make_row(bonus_id: String) -> PanelContainer:
	var row: PanelContainer = PanelContainer.new()
	row.custom_minimum_size = Vector2(COLUMN_WIDTH, ROW_HEIGHT)

	var margin: MarginContainer = MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	row.add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

#	Top line: name and rank
	var top: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top)

	var name_label: Label = Label.new()
	name_label.text = ParagonBonuses.BONUSES[bonus_id]["name"]
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.add_theme_color_override("font_color", Color.GOLD)
	top.add_child(name_label)

	var rank_label: Label = Label.new()
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(rank_label)

#	Middle: what the bonus gives, on its own full-width line
	var text_label: Label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(0, DESCRIPTION_HEIGHT)
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	text_label.add_theme_font_size_override("font_size", 22)
	vbox.add_child(text_label)

#	Bottom: progress towards max rank and the buy button
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 10)
	vbox.add_child(bottom)

	var progress_bar: ProgressBar = ProgressBar.new()
	progress_bar.show_percentage = false
	progress_bar.max_value = ParagonBonuses.get_max_rank(bonus_id)
	progress_bar.custom_minimum_size = Vector2(0, 14)
	progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(progress_bar)

	var buy_button: Button = Button.new()
	buy_button.custom_minimum_size = Vector2(120, 38)
	buy_button.focus_mode = Control.FOCUS_NONE
	buy_button.pressed.connect(func(): Progression.buy_paragon_rank(bonus_id))
	bottom.add_child(buy_button)

	_rank_label_map[bonus_id] = rank_label
	_text_label_map[bonus_id] = text_label
	_buy_button_map[bonus_id] = buy_button
	_progress_bar_map[bonus_id] = progress_bar

	return row


func _update_state():
	var points: int = Progression.get_paragon_points()
	_points_label.text = "Paragon points: %d" % points

	var any_ranks: bool = false

	for bonus_id in ParagonBonuses.BONUSES.keys():
		var rank: int = Progression.get_paragon_rank(bonus_id)
		var max_rank: int = ParagonBonuses.get_max_rank(bonus_id)
		var is_max_rank: bool = rank >= max_rank
		var cost: int = ParagonBonuses.get_rank_cost(rank)

		_rank_label_map[bonus_id].text = "%d / %d" % [rank, max_rank]
		_progress_bar_map[bonus_id].value = rank

#		Show the current total, or the bonus per rank if nothing
#		is bought yet
		var text_label: Label = _text_label_map[bonus_id]
		if rank > 0:
			text_label.text = ParagonBonuses.get_bonus_text(bonus_id, rank)
			text_label.add_theme_color_override("font_color", Color.WHITE)
		else:
			text_label.text = ParagonBonuses.get_bonus_text(bonus_id, 1) + " per rank"
			text_label.add_theme_color_override("font_color", Color.GRAY)

		var buy_button: Button = _buy_button_map[bonus_id]
		buy_button.text = "Maxed" if is_max_rank else "Buy (%d)" % cost
		buy_button.disabled = is_max_rank || cost > points
		if !is_max_rank && cost > points:
			buy_button.text = "Need %d" % cost
			buy_button.tooltip_text = "Costs %d paragon %s, you have %d" % [cost, "point" if cost == 1 else "points", points]
		else:
			buy_button.tooltip_text = ""
		buy_button.modulate.a = 0.5 if buy_button.disabled else 1.0

		if rank > 0:
			any_ranks = true

	_reset_button.disabled = !any_ranks


func _on_visibility_changed():
	if visible:
		_update_state()


# How paragon points are earned, see RoguelikeRewards.grant_for_win()
func _get_points_hint() -> String:
	var points: Dictionary = RoguelikeRewards.POINTS_PER_MISSED_REWARD
	var per_length: Array[String] = []
	for wave_count in points:
		per_length.append("%d (%d waves)" % [points[wave_count], wave_count])

	return "A win reward you have already unlocked turns into paragon points: once every worker is unlocked, a win gives points instead of new workers, and once every unique tower is unlocked, points instead of towers. Points per reward: %s, %d per endless milestone. Bonuses apply at the start of every run." % [", ".join(per_length), RoguelikeRewards.ENDLESS_POINTS_PER_MISSED]
