class_name ScoreboardMenu extends PanelContainer


# Shows the best infinite mode runs of all profiles on this
# computer.
#
# NOTE: UI is created programmatically in _ready().

signal close_pressed()

const COLUMN_LIST: Array[String] = ["#", "Profile", "Wave", "Score", "Worker", "Difficulty", "Mode", "Players", "Date"]
# Numbers are lined up on the right
const NUMBER_COLUMNS: Array[int] = [0, 2, 3, 7]
const DATE_COLUMN: int = 8
const MAX_ROWS: int = 20
const ROW_HEIGHT: float = 50
const PORTRAIT_SIZE: Vector2 = Vector2(40, 40)
const STRIPE_COLOR: Color = Color(1, 1, 1, 0.035)

const WINDOW_SIZE: Vector2 = Vector2(1720, 960)

var _grid: GridContainer
var _status_label: Label
# The table, and the text instead of it while there are no runs
var _list: Control
var _empty_label: Label


#########################
###     Built-in      ###
#########################

func _ready():
	var frame: MenuFrame = MenuFrame.create(self, "Scoreboard", WINDOW_SIZE)

	_status_label = MenuFrame.make_label("", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
	_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	frame.body.add_child(_status_label)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_list = MenuFrame.add_scroll_fade(scroll)
	frame.body.add_child(_list)

	_empty_label = MenuFrame.make_label("No infinite runs yet.", MenuFrame.FONT_BODY, MenuFrame.COLOR_MUTED)
	_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_empty_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	frame.body.add_child(_empty_label)

	_grid = GridContainer.new()
	_grid.columns = COLUMN_LIST.size()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 0)
	_grid.add_theme_constant_override("v_separation", 0)
	_grid.draw.connect(_draw_stripes)
	scroll.add_child(_grid)

	frame.add_back(func(): close_pressed.emit())

	_update_records()
	Progression.changed.connect(_update_records)
	visibility_changed.connect(_on_visibility_changed)


#########################
###      Private      ###
#########################

func _update_records():
	for child in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()

	for column_name in COLUMN_LIST:
		_add_cell(column_name, MenuFrame.COLOR_MUTED)

	var record_list: Array = Progression.get_all_infinite_records()
	var active_profile: String = Progression.get_active_profile_name()

	for i in range(0, mini(record_list.size(), MAX_ROWS)):
		var record: Dictionary = record_list[i]
		var is_active_profile: bool = record.get("profile", "") == active_profile
		var worker_name: String = str(record.get("builder", ""))

		_add_cell(str(i + 1), MenuFrame.COLOR_MUTED)
		_add_cell(str(record.get("profile", "")), MenuFrame.COLOR_TEXT if is_active_profile else MenuFrame.COLOR_MUTED)
		_add_cell(str(int(record.get("wave", 0))), MenuFrame.COLOR_TITLE)
		_add_cell(_get_score_text(float(record.get("score", 0))), MenuFrame.COLOR_TEXT)
		_add_cell(worker_name, MenuFrame.COLOR_TEXT, _get_worker_picture(worker_name))
		_add_cell(str(record.get("difficulty", "")).capitalize(), MenuFrame.COLOR_TEXT)
		_add_cell(_get_mode_text(str(record.get("game_mode", ""))), MenuFrame.COLOR_TEXT)
		_add_cell(str(int(record.get("player_count", 1))), MenuFrame.COLOR_TEXT)
		_add_cell(str(record.get("date", "")), MenuFrame.COLOR_MUTED)
	_grid.queue_redraw()

	if !Progression.is_wave_count_unlocked(Constants.WAVE_COUNT_INFINITE):
		_status_label.text = "Infinite mode is locked. Win the 360-wave mode to unlock it."
	elif record_list.is_empty():
		_status_label.text = "Your best infinite runs are listed here. How far can you get?"
	else:
		_status_label.text = "Best infinite runs on this computer."
	_list.visible = !record_list.is_empty()
	_empty_label.visible = record_list.is_empty()


# Old records can have a mode that isn't known any more
func _get_mode_text(mode_string: String) -> String:
	for mode in GameMode.enm.values():
		if GameMode.convert_to_string(mode) == mode_string:
			return GameMode.convert_to_display_string(mode)

	return mode_string.capitalize()


# 790K, 1.85M, 12.40G: always the same kind of number
func _get_score_text(score: float) -> String:
	for unit in [[1e15, "Q"], [1e12, "T"], [1e9, "G"], [1e6, "M"]]:
		if score >= unit[0]:
			return "%.2f%s" % [score / unit[0], unit[1]]

	return "%dK" % floori(score / 1000) if score >= 1000 else "%d" % floori(score)


func _get_worker_picture(worker_name: String) -> Texture2D:
	for builder_id in Progression.get_hero_line():
		if BuilderProperties.get_display_name(builder_id) == worker_name:
			return load(BuilderProperties.get_icon_path(builder_id))

	return null


func _add_cell(text: String, color: Color, picture: Texture2D = null):
	var column: int = _grid.get_child_count() % COLUMN_LIST.size()
	var cell: MarginContainer = MarginContainer.new()
	cell.custom_minimum_size.y = ROW_HEIGHT
	cell.add_theme_constant_override("margin_left", 28 if column == DATE_COLUMN else 14)
	cell.add_theme_constant_override("margin_right", 14)
	if !NUMBER_COLUMNS.has(column):
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_child(cell)

	var box: HBoxContainer = HBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	cell.add_child(box)
	if picture != null:
		box.add_child(MenuFrame.make_picture(picture, PORTRAIT_SIZE))
	var label: Label = MenuFrame.make_label(text, 24, color)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if NUMBER_COLUMNS.has(column):
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(label)


# Every other row is a little lighter, and a line under the
# column names
func _draw_stripes():
	var row_count: int = _grid.get_child_count() / COLUMN_LIST.size()
	for row in range(1, row_count):
		var y: float = _grid.get_child(row * COLUMN_LIST.size()).position.y
		if row % 2 == 1:
			_grid.draw_rect(Rect2(0, y, _grid.size.x, ROW_HEIGHT), STRIPE_COLOR)
	_grid.draw_rect(Rect2(0, ROW_HEIGHT - 2, _grid.size.x, 2), Color(0.62, 0.44, 0.24, 0.45))


func _on_visibility_changed():
	if visible:
		_update_records()
