class_name HUD extends Control


@export var _error_message_container: VBoxContainer
@export var _normal_message_container: VBoxContainer
@export var _game_over_label: RichTextLabel
@export var _elements_menu: ElementsMenu
@export var _tower_stash_menu: TowerStashMenu
@export var _item_stash_menu: ItemStashMenu
@export var _tower_stash_button: MenuExpandingButton
@export var _item_stash_button: MenuExpandingButton
@export var _top_left_menu: TopLeftMenu
@export var _unit_menu: UnitMenu
@export var _chat_line_edit: LineEdit
@export var _desync_indicator: PanelContainer
@export var _button_tooltip_top: ButtonTooltip
@export var _button_tooltip_bottom: ButtonTooltip
@export var _tower_details: TowerDetails
@export var _creep_details: CreepDetails
@export var _ping_label: Label
@export var _players_are_lagging_indicator: MarginContainer
@export var _lagging_player_list_label: Label
@export var _quit_button: Button
@export var _drop_players_button: Button
@export var _multiplayer_pause_indicator: Control

var _top_bar: TopBar = null
# In the top bar, see _setup_top_bar()
var _elements_button: MenuExpandingButton = null
var _roguelike_hud: RoguelikeHud = null

# Tower and creep details, over the zoom panel and the badges in
# the stash menus
const DETAILS_Z_INDEX: int = 3
const TOME_PULSE_SPEED: float = 4.0
const TOME_PULSE_COLOR: Color = Color(1.7, 1.5, 0.8)

@onready var _window_list: Array = [_tower_details, _creep_details, _elements_menu, _tower_stash_menu, _item_stash_menu]


#########################
###     Built-in      ###
#########################

func _ready():
	if OS.is_debug_build() && Config.dev_controls_enabled():
		$DevControls.call_deferred("create_instance")
	
	EventBus.item_started_flying_to_item_stash.connect(_on_item_started_flying_to_item_stash)

	ButtonTooltip.setup_tooltip_instances(_button_tooltip_top, _button_tooltip_bottom)

	_setup_top_bar()

	for details in [_tower_details, _creep_details]:
		details.z_index = DETAILS_Z_INDEX
	for window in _window_list:
		UiFade.add_to(window)
	for menu in [_elements_menu, _tower_stash_menu, _item_stash_menu]:
		ButtonSounds.add_window(menu)

#	Red glow from the screen edges when lives are lost. Drawn
#	behind the other HUD elements, over the game.
	var life_loss_flash: LifeLossFlash = LifeLossFlash.new()
	life_loss_flash.name = "LifeLossFlash"
	add_child(life_loss_flash)
	move_child(life_loss_flash, 0)


# Saves whether the Wave panel was open, see TopBar
func _exit_tree():
	if !Globals.is_test_run():
		Settings.flush()


func _process(_delta: float):
	_update_tome_hint()


#########################
###      Private      ###
#########################

# The Elements button glows while there are many knowledge tomes
# to spend, instead of a message after every wave
func _update_tome_hint():
	var local_player: Player = PlayerManager.get_local_player()
	if local_player == null || _elements_button == null:
		return

	var should_glow: bool = local_player.has_too_many_tomes() && !_elements_menu.visible
	if should_glow:
		var pulse: float = (sin(Time.get_ticks_msec() / 1000.0 * TOME_PULSE_SPEED) + 1.0) / 2.0
		_elements_button.modulate = Color.WHITE.lerp(TOME_PULSE_COLOR, pulse)
	else:
		_elements_button.modulate = Color.WHITE


# Moves the status menu buttons, player resources and the
# Elements/Towers/Items buttons into the top bar, and moves
# the menus which they open below the bar.
#
# NOTE: elements are moved at runtime instead of in the
# scene file so that their original scripts, signals and
# node references keep working unchanged.
func _setup_top_bar():
	var top_bar: TopBar = TopBar.new()
	_top_bar = top_bar
	add_child(top_bar)

#	Show the local player's worker in the shield. The worker
#	from the profile is shown right away, so that the shield's
#	griffin is never visible, then it is updated from the
#	game once the worker is selected over the network.
	top_bar.set_worker(Progression.get_builder_for_run(Globals.get_roguelike_mode()))
#	NOTE: a method, not a lambda, so that it's disconnected when
#	the HUD is freed (restarting a run)
	EventBus.player_selected_builder.connect(_on_player_selected_builder)
#	Draw the bar behind all other HUD elements
	move_child(top_bar, 0)
	var band_bottom: float = TopBar.get_band_bottom()

#	Left half: Wave/Game buttons, then lives and gold next to
#	the crest
	top_bar.add_status_buttons(_top_left_menu)
	top_bar.add_left_spacer()

	var resource_display: PlayerResourceDisplay = %PlayerResourceDisplay
	top_bar.adopt_resource(resource_display._lives_status, preload("res://art/hud/resource_lives.png"), true)
	top_bar.adopt_resource(resource_display._gold_status, preload("res://art/hud/resource_gold.png"), true)

#	Right half: tomes and food next to the crest, then the
#	menu buttons
	top_bar.adopt_resource(resource_display._tomes_status, preload("res://art/hud/resource_tomes.png"), false)
	top_bar.adopt_resource(resource_display._food_status, preload("res://art/hud/resource_food.png"), false)
	top_bar.add_right_spacer()

	var elements_button: MenuExpandingButton = $MarginContainer7/MarginContainer4/VBoxContainer/ElementsMenuButton
	_elements_button = elements_button
#	E opens the Elements menu, like T and I (set in hud.tscn)
#	open the stashes
	var elements_key: InputEventKey = InputEventKey.new()
	elements_key.physical_keycode = KEY_E
	elements_button.shortcut = Shortcut.new()
	elements_button.shortcut.events = [elements_key]
#	NOTE: the tooltips already name the keys
	for button in [elements_button, _tower_stash_button, _item_stash_button]:
		button.shortcut_in_tooltip = false
	top_bar.adopt_menu_button(elements_button, "E")
	top_bar.adopt_menu_button(_tower_stash_button, "T")
	top_bar.adopt_menu_button(_item_stash_button, "I")

#	Only one of the Elements/Towers/Items menus can be open at
#	a time. Clicking the open one's button again closes it.
	var menu_button_group: ButtonGroup = ButtonGroup.new()
	menu_button_group.allow_unpress = true
	for button in [elements_button, _tower_stash_button, _item_stash_button]:
		button.button_group = menu_button_group

#	The top tooltip is shown next to the Towers/Items menus.
#	The Elements menu is at the same height, so while it is
#	open, move the tooltip below it to avoid overlapping.
	var tooltip_container: MarginContainer = _button_tooltip_top.get_parent()
	var update_tooltip_offset: Callable = func():
		var offset: int = 40
		if _elements_menu.visible:
			offset = int(_elements_menu.size.y) + 20
		tooltip_container.add_theme_constant_override("margin_top", offset)
	_elements_menu.visibility_changed.connect(update_tooltip_offset)
	_elements_menu.resized.connect(update_tooltip_offset)

#	NOTE: these layout containers overlap the bar. Make them
#	ignore the mouse so that clicks reach the bar's buttons.
#	Buttons and menus inside them still receive clicks.
	for container in [$MarginContainer2, $MarginContainer3, $MarginContainer3/VBoxContainer]:
		container.mouse_filter = Control.MOUSE_FILTER_IGNORE

#	NOTE: resource display keeps updating the moved labels in
#	_process(), which also runs while it is hidden
	resource_display.hide()

#	Move menus below the bar
	var status_menu_container: MarginContainer = $MarginContainer2
	status_menu_container.add_theme_constant_override("margin_top", int(band_bottom))
	status_menu_container.add_theme_constant_override("margin_left", 124)

	var center_container: MarginContainer = $MarginContainer3
	center_container.add_theme_constant_override("margin_top", int(TopBar.get_shield_bottom()) + 10)

	var right_container: MarginContainer = $MarginContainer7
	right_container.add_theme_constant_override("margin_top", int(band_bottom))
	for menu_container in [$MarginContainer7/MarginContainer3, $MarginContainer7/MarginContainer2]:
		menu_container.add_theme_constant_override("margin_top", 0)
		menu_container.add_theme_constant_override("margin_right", 110)


#########################
###       Public      ###
#########################

func set_multiplayer_pause_indicator_visible(value: bool):
	_multiplayer_pause_indicator.visible = value


func toggle_ping_indicator_visibility():
	_ping_label.visible = !_ping_label.visible


func set_waiting_for_lagging_players_indicator_visible(indicator_visible: bool):
	_players_are_lagging_indicator.visible = indicator_visible
	var is_host = multiplayer.is_server()
	_quit_button.visible = indicator_visible

	if (is_host):
		_drop_players_button.visible = indicator_visible

func set_waiting_for_lagging_players_indicator_player_list(lagging_player_list: Array):
	var lagging_player_list_text: String = ""
	
	for player_name in lagging_player_list:
		lagging_player_list_text += "%s\n" % player_name

	_lagging_player_list_label.text = lagging_player_list_text


func set_ping_time(ping_time_ms: float):
	_ping_label.text = tr("HUD_PING_DISPLAY").format({TIME_MS = ceil(ping_time_ms)})


func show_desync_indicator():
	_desync_indicator.show()


func start_editing_chat():
	_chat_line_edit.show()
	_chat_line_edit.grab_focus()


func finish_editing_chat():
	_chat_line_edit.clear()
	_chat_line_edit.hide()


func enter_slash_into_chat():
	_chat_line_edit.text = "/"
	_chat_line_edit.caret_column = 1


# Tab key: closed -> Wave status -> Game status -> closed
func cycle_status_menu():
	if _top_bar != null:
		_top_bar.cycle_status_menu()


func editing_chat() -> bool:
	return _chat_line_edit.visible


func get_chat_edit_text() -> String:
	var text: String = _chat_line_edit.text

	return text


func add_chat_message(player: Player, message: String):
	var player_is_ignored: bool = player.get_chat_ignored()
	if player_is_ignored:
		print_verbose("Skipping chat message from ignored player %s: %s" % [player.get_player_name(), message])

		return

#	NOTE: don't need to sanitize player name here because it
#	already is sanitized.
	var player_color: Color = player.get_text_color()
	var player_name: String = player.get_player_name()

#	NOTE: chat message input field has a length limit but we
#	still need to limit the length here as well just in
#	case.
	message = message.substr(0, Constants.MAX_CHAT_MESSAGE_LENGTH)
	message = Utils.escape_bbcode(message)

	var complete_message: String = "[color=%s]%s:[/color] %s" % [player_color.to_html(), player_name, message]
	
	Messages.add_normal(null, complete_message)


# Set tower or creep which should be displayed in unit menus
# NOTE: the callback for set_pressed() which make tower menu
# or creep menu visible.
func set_menu_unit(unit: Unit):
	_unit_menu.set_unit(unit)
	_unit_menu.visible = unit != null
	
	var tower: Tower = unit as Tower
	var creep: Creep = unit as Creep
	_tower_details.set_tower(tower)
	_creep_details.set_creep(creep)

	if tower == null:
		_tower_details.hide()
	if creep == null:
		_creep_details.hide()


func connect_to_local_player(local_player: Player):
	local_player.rolled_starting_towers.connect(_on_local_player_rolled_towers)
	
	_item_stash_menu.connect_to_local_player(local_player)
	_tower_stash_menu.connect_to_local_player(local_player)
	_elements_menu.connect_to_local_player(local_player)
	_top_left_menu.connect_to_local_player(local_player)

	var local_team: Team = local_player.get_team()
	local_team.game_lose.connect(_on_local_game_lose)

#	Under the other HUD elements, so menus and tooltips stay
#	on top
	if Globals.get_roguelike_mode():
		_roguelike_hud = RoguelikeHud.make(local_player)
		add_child(_roguelike_hud)
		move_child(_roguelike_hud, 1)


func set_game_start_timer(timer: ManualTimer):
	_top_left_menu.set_game_start_timer(timer)


# Closes every window and the Wave/Game status panel. A boon
# offer waits, like with its Later button.
func close_all_windows():
	for window in _window_list:
		window.hide()

	if _roguelike_hud != null:
		_roguelike_hud.close_panels()

	if _top_bar != null:
		_top_bar.close_status_menu()


#########################
### Setters / Getters ###
#########################

func get_error_message_container() -> VBoxContainer:
	return _error_message_container


func get_normal_message_container() -> VBoxContainer:
	return _normal_message_container


func any_window_is_open() -> bool:
	for window in _window_list:
		if window.visible:
			return true
	
	return false


# Manually press status button for tower stash menu to
# switch to tower stash menu after rolling towers.
func _on_local_player_rolled_towers():
	_tower_stash_button.set_pressed(true)


func _on_item_started_flying_to_item_stash(item: Item, canvas_pos: Vector2):
	if !item.belongs_to_local_player():
		return

	var item_stash_button_pos: Vector2 = _item_stash_button.global_position + Vector2(45, 45)
	var item_id: int = item.get_id()

	var flying_item: FlyingItem = FlyingItem.create(item_id, canvas_pos, item_stash_button_pos)
	flying_item.visible = item.is_visible()
	add_child(flying_item)


func _on_unit_menu_details_pressed():
	var current_unit: Unit = _unit_menu.get_unit()
	
	if current_unit is Tower:
		_tower_details.visible = !_tower_details.visible
		_creep_details.visible = false
	
		_tower_details.update_text()
	elif current_unit is Creep:
		_tower_details.visible = false
		_creep_details.visible = !_creep_details.visible
	
		_creep_details.update_text()
	else:
		_tower_details.visible = false
		_creep_details.visible = false


func _on_player_selected_builder():
	var builder_id: int = PlayerManager.get_local_player().get_builder().get_id()
	_top_bar.set_worker(builder_id)


func _on_local_game_lose():
	_game_over_label.show()


func _on_quit_button_pressed():
	EventBus.player_requested_quit_to_title.emit()

func _on_drop_lagging_button_pressed():
	EventBus.host_requested_drop_lagging_players.emit()

