class_name ParagonMenu extends PanelContainer


# Lets the player spend paragon points on permanent start
# bonuses. Points are earned by winning runs when there is
# nothing left to unlock.
#
# NOTE: UI is created programmatically in _ready(). All
# labels have fixed sizes so the menu never changes size
# when values change.

signal close_pressed()

const COLUMN_WIDTH: int = 454
const ROW_HEIGHT: int = 164
const DESCRIPTION_HEIGHT: int = 56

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
	var frame: MenuFrame = MenuFrame.create(self, "Paragon", MenuFrame.SIZE_L)

	_points_label = MenuFrame.make_section_title("")
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.body.add_child(_points_label)

	var hint: Label = MenuFrame.make_label("Bonuses for every run. Grey: what one rank gives. Green: what you have now.", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
	hint.tooltip_text = _get_points_hint()
	hint.mouse_filter = Control.MOUSE_FILTER_STOP
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.body.add_child(hint)

	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 24)
	frame.body.add_child(columns)
	for category in ParagonBonuses.Category.values():
		columns.add_child(_make_column(category))

	frame.add_back(func(): close_pressed.emit())
	_reset_button = frame.add_danger("Reset and refund", Progression.reset_paragon_ranks)

	_update_state()
	Progression.changed.connect(_update_state)
	visibility_changed.connect(_on_visibility_changed)


#########################
###      Private      ###
#########################

func _make_column(category: ParagonBonuses.Category) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.custom_minimum_size = Vector2(COLUMN_WIDTH, 0)
	column.add_theme_constant_override("separation", 10)

	var header: Label = MenuFrame.make_label(ParagonBonuses.CATEGORY_NAMES[category], MenuFrame.FONT_CARD_TITLE, MenuFrame.COLOR_TITLE)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(header)

	for bonus_id in ParagonBonuses.get_bonus_ids_for_category(category):
		column.add_child(_make_row(bonus_id))

	return column


func _make_row(bonus_id: String) -> PanelContainer:
	var row: PanelContainer = MenuFrame.make_card(14)
	row.custom_minimum_size = Vector2(COLUMN_WIDTH, ROW_HEIGHT)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	row.add_child(vbox)

#	Top line: name and rank
	var top: HBoxContainer = HBoxContainer.new()
	vbox.add_child(top)

	var name_label: Label = MenuFrame.make_label(ParagonBonuses.BONUSES[bonus_id]["name"])
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(name_label)

	var rank_label: Label = MenuFrame.make_label("", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top.add_child(rank_label)

#	Middle: what the bonus gives, on its own full-width line
	var text_label: Label = Label.new()
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(0, DESCRIPTION_HEIGHT)
	text_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	text_label.add_theme_font_size_override("font_size", MenuFrame.FONT_SMALL)
	text_label.add_theme_constant_override("line_spacing", -2)
	vbox.add_child(text_label)

#	Bottom: progress towards max rank and the buy button
	var bottom: HBoxContainer = HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 16)
	vbox.add_child(bottom)

	var progress_bar: ProgressBar = ProgressBar.new()
	progress_bar.show_percentage = false
	progress_bar.max_value = ParagonBonuses.get_max_rank(bonus_id)
	progress_bar.custom_minimum_size = Vector2(0, 14)
	progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(progress_bar)

	var buy_button: Button = MenuFrame.make_button("", &"", 144, 46)
	buy_button.add_theme_font_size_override("font_size", MenuFrame.FONT_SMALL)
	buy_button.pressed.connect(func(): Progression.buy_paragon_rank(bonus_id))
	bottom.add_child(buy_button)

	_rank_label_map[bonus_id] = rank_label
	_text_label_map[bonus_id] = text_label
	_buy_button_map[bonus_id] = buy_button
	_progress_bar_map[bonus_id] = progress_bar

	return row


func _update_state():
	var points: int = Progression.get_paragon_points()
	_points_label.text = "%d paragon %s" % [points, "point" if points == 1 else "points"]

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
			text_label.add_theme_color_override("font_color", MenuFrame.COLOR_GOOD)
		else:
			text_label.text = ParagonBonuses.get_bonus_text(bonus_id, 1)
			text_label.add_theme_color_override("font_color", MenuFrame.COLOR_MUTED)

		var buy_button: Button = _buy_button_map[bonus_id]
		buy_button.text = "Maxed" if is_max_rank else "%d %s" % [cost, "point" if cost == 1 else "points"]
		buy_button.disabled = is_max_rank || cost > points
		if !is_max_rank && cost > points:
			buy_button.tooltip_text = "Costs %d paragon %s, you have %d" % [cost, "point" if cost == 1 else "points", points]
		else:
			buy_button.tooltip_text = ""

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
