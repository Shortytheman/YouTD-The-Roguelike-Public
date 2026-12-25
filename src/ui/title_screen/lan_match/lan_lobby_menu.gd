class_name LanLobbyMenu extends PanelContainer


# Menu for an open LAN lobby, before the game begins. Everything
# about the match is chosen here, on one page: game settings
# and Play together on the left; map, worker and
# players on the right. The host can change the settings, the
# other players see them.


signal start_pressed()
signal back_pressed()
# The host changed a setting, see get_match_config()
signal config_changed()


const WINDOW_SIZE: Vector2 = Vector2(1400, 1160)
const MAP_CARD_HEIGHT: float = 424
const PLAYER_ROW_HEIGHT: float = 50

@export var _match_config_panel: MatchConfigPanel

var _player_list: GridContainer
var _host_address_container: HBoxContainer
var _host_address_line_edit: LineEdit
var _start_button: Button
var _worker_button: SelectedWorkerButton
var _sharing_options: SharingOptions
var _map_picker: MapPicker
var _map_hint: VBoxContainer


#########################
###     Built-in      ###
#########################

func _ready():
	var frame: MenuFrame = MenuFrame.create(self, "Match lobby", WINDOW_SIZE)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 48)
	frame.body.add_child(columns)

	var left_column: VBoxContainer = _make_column(columns)
	left_column.add_child(MenuFrame.make_heading_row("Settings"))
	_match_config_panel.reparent(left_column, false)
	_sharing_options = SharingOptions.new()
	_sharing_options.changed.connect(_on_sharing_changed)
	left_column.add_child(_sharing_options)

	var right_column: VBoxContainer = _make_column(columns)
	_map_picker = MapPicker.new(MAP_CARD_HEIGHT)
	_map_picker.map_selected.connect(func(_map_index: int): config_changed.emit())
	right_column.add_child(_map_picker)

#	Without Build together the map is always the usual one. As
#	big as the map picker, so nothing below it moves.
	_map_hint = VBoxContainer.new()
	_map_hint.add_theme_constant_override("separation", 12)
	_map_hint.add_child(MenuFrame.make_heading_row("Map"))
	var map_card: PanelContainer = MenuFrame.make_card(10)
	map_card.custom_minimum_size.y = MAP_CARD_HEIGHT
	_map_hint.add_child(map_card)
	var map_box: VBoxContainer = VBoxContainer.new()
	map_box.add_theme_constant_override("separation", 6)
	map_card.add_child(map_box)
	var map_name: Label = MenuFrame.make_label("Classic", MenuFrame.FONT_CARD_TITLE, MenuFrame.COLOR_TITLE)
	map_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_box.add_child(map_name)
	var map_picture: TextureRect = MenuFrame.make_picture(MapPreview.get_texture(-1), Vector2.ZERO)
	map_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	map_picture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_box.add_child(map_picture)
	var map_text: Label = MenuFrame.make_label("The usual map. Turn on Build together to choose one.", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
	map_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	map_box.add_child(map_text)
	right_column.add_child(_map_hint)

	right_column.add_child(MenuFrame.make_heading_row("Worker"))
	_worker_button = SelectedWorkerButton.add_to_container(right_column, right_column.get_child_count())
	_make_player_section(right_column)

	frame.add_back(func(): back_pressed.emit())
	_start_button = frame.add_main("Start", func(): start_pressed.emit())

	_match_config_panel.changed.connect(_on_match_config_panel_changed)

	set_editable(false)
	_update_availability()


#########################
###       Public      ###
#########################

# NOTE: the host comes first in the list
func set_player_list(player_list: Array[String]):
	for child in _player_list.get_children():
		child.queue_free()

	_player_list.columns = 1 if player_list.size() <= 2 else 2
	for i in range(0, player_list.size()):
		var row: PanelContainer = MenuFrame.make_card(8)
		row.custom_minimum_size.y = PLAYER_ROW_HEIGHT
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_player_list.add_child(row)
		var box: HBoxContainer = HBoxContainer.new()
		row.add_child(box)
		var name_label: Label = MenuFrame.make_label("  " + player_list[i])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		box.add_child(name_label)
		if i == 0:
			box.add_child(MenuFrame.make_label("Host  ", MenuFrame.FONT_SMALL, MenuFrame.COLOR_TITLE))


# Shows the match config chosen by the host
func display_match_config(match_config: MatchConfig):
	_match_config_panel.set_difficulty(match_config.get_difficulty())
	_match_config_panel.set_game_mode(match_config.get_game_mode())
	_match_config_panel.set_game_length(match_config.get_game_length())
	_match_config_panel.set_team_mode(match_config.get_team_mode())
	_sharing_options.set_flags(match_config.get_share_flags())
	_map_picker.set_selected(match_config.get_map_index())
	_update_availability()


# The match config as chosen in this menu, by the host
func get_match_config() -> MatchConfig:
	var config: MatchConfig = MatchConfig.new(_match_config_panel.get_game_mode(), _match_config_panel.get_difficulty(), _match_config_panel.get_game_length(), _match_config_panel.get_team_mode(), _sharing_options.get_flags())
	config.set_map_index(_map_picker.get_selected())

	return config


# Only the host changes the settings
func set_editable(value: bool):
	_match_config_panel.set_disabled(!value)
	_sharing_options.set_editable(value)
	_map_picker.set_editable(value)


func set_host_address(value: String):
	_host_address_line_edit.text = value


func set_host_address_visible(value: bool):
	_host_address_container.visible = value


func set_start_button_visible(value: bool):
	_start_button.visible = value


func set_team_map_unlocks(team_count: int, missing_names: Dictionary):
	_map_picker.set_team_unlocks(team_count, missing_names)


#########################
###      Private      ###
#########################

func _make_column(columns: HBoxContainer) -> VBoxContainer:
	var column: VBoxContainer = VBoxContainer.new()
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = 1.0
	column.add_theme_constant_override("separation", 12)
	columns.add_child(column)

	return column


# The players, with the host's address for others to join
func _make_player_section(column: VBoxContainer):
	var header: HBoxContainer = HBoxContainer.new()
	column.add_child(header)
	var title: Label = MenuFrame.make_heading_row("Players")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)

	_host_address_container = HBoxContainer.new()
	_host_address_container.add_theme_constant_override("separation", 12)
	_host_address_container.visible = false
	header.add_child(_host_address_container)
	_host_address_container.add_child(MenuFrame.make_label("Your address", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED))
	_host_address_line_edit = LineEdit.new()
	_host_address_line_edit.editable = false
	_host_address_line_edit.custom_minimum_size = Vector2(230, 0)
	_host_address_line_edit.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_host_address_line_edit.tooltip_text = "Others type this address to join"
	_host_address_line_edit.add_theme_color_override("font_uneditable_color", MenuFrame.COLOR_TEXT)
	_host_address_container.add_child(_host_address_line_edit)

#	NOTE: up to 8 players, more than two get two columns and
#	scroll, so the window never grows
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	column.add_child(scroll)
	_player_list = GridContainer.new()
	_player_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_player_list.add_theme_constant_override("h_separation", 8)
	_player_list.add_theme_constant_override("v_separation", 8)
	scroll.add_child(_player_list)


func _update_availability():
	var is_coop: bool = _match_config_panel.get_team_mode() == TeamMode.enm.TWO_PLAYERS_PER_TEAM
	_sharing_options.set_available(is_coop)
	var build_together: bool = (_sharing_options.get_flags() & MatchConfig.SHARE_BUILD) != 0
	_map_picker.visible = build_together
	_map_hint.visible = !build_together


#########################
###     Callbacks     ###
#########################

func _on_match_config_panel_changed():
	_update_availability()
	config_changed.emit()


func _on_sharing_changed():
	_update_availability()
	config_changed.emit()
