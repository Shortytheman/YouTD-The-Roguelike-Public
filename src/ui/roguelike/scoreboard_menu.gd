class_name ScoreboardMenu extends PanelContainer


# Shows the best infinite mode runs of all profiles on this
# computer.
#
# NOTE: UI is created programmatically in _ready().

signal close_pressed()

const COLUMN_LIST: Array[String] = ["#", "Profile", "Wave", "Score", "Worker", "Difficulty", "Mode", "Players", "Date"]
const MAX_ROWS: int = 20

var _grid: GridContainer
var _status_label: Label


#########################
###     Built-in      ###
#########################

func _ready():
	theme_type_variation = &"MainPanelContainer"

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	add_child(vbox)

	var title: Label = Label.new()
	title.text = "Scoreboard - Infinite"
	title.theme_type_variation = &"LabelLarge"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	_status_label = Label.new()
	_status_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(_status_label)

#	NOTE: fixed size so that the menu doesn't change size
#	when the number of records changes
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(1100, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vbox.add_child(scroll)

	_grid = GridContainer.new()
	_grid.columns = COLUMN_LIST.size()
	_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_grid.add_theme_constant_override("h_separation", 24)
	_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_grid)

	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE_BUTTON")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(func(): close_pressed.emit())
	vbox.add_child(close_button)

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
		_add_cell(column_name, Color.GOLD)

	var record_list: Array = Progression.get_all_infinite_records()
	var active_profile: String = Progression.get_active_profile_name()

	for i in range(0, mini(record_list.size(), MAX_ROWS)):
		var record: Dictionary = record_list[i]
		var is_active_profile: bool = record.get("profile", "") == active_profile
		var color: Color = Color.WHITE if is_active_profile else Color.LIGHT_GRAY

		_add_cell(str(i + 1), color)
		_add_cell(str(record.get("profile", "")), color)
		_add_cell(str(int(record.get("wave", 0))), Color.GOLD)
		_add_cell(TowerDetails.int_format(floorf(float(record.get("score", 0)))), color)
		_add_cell(str(record.get("builder", "")), color)
		_add_cell(str(record.get("difficulty", "")).capitalize(), color)
		_add_cell(str(record.get("game_mode", "")).capitalize(), color)
		_add_cell(str(int(record.get("player_count", 1))), color)
		_add_cell(str(record.get("date", "")), color)

	if !Progression.is_wave_count_unlocked(Constants.WAVE_COUNT_INFINITE):
		_status_label.text = "Infinite mode is locked. Win the 360-wave mode to unlock it."
	elif record_list.is_empty():
		_status_label.text = "No infinite runs yet. How far can you get?"
	else:
		_status_label.text = "Best infinite runs on this computer."


func _add_cell(text: String, color: Color):
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", color)
	_grid.add_child(label)


func _on_visibility_changed():
	if visible:
		_update_records()
