class_name TitleScreen extends Node

# Main menu for the game. Opens when the game starts.


enum Tab {
	MAIN,
	CONFIGURE_SINGLEPLAYER,
	LAN_CONNECT_MENU,
	LAN_LOBBY,
	PROFILE,
	ENCYCLOPEDIA,
	SETTINGS,
	CREDITS,
#	NOTE: order of tabs must match order of children in
#	TabContainer, new tabs go at the end.
	WORKERS,
	SCOREBOARD,
	PARAGON,
#	NOTE: added in _ready(), see _add_patch_notes() and
#	_add_continue_run()
	PATCH_NOTES,
	CONTINUE_RUN,
}

@export var _tab_container: TabContainer
@export var _configure_singleplayer_menu: ConfigureSinglePlayerMenu
@export var _spacer_before_quit_button: Control
@export var _quit_button: Button
@export var _notification_panel: NotificationPanel
@export var _progress_title: Label
@export var _progress_stats: GridContainer
@export var _title_logo: TextureRect

# The logo is big on the main menu, and smaller above the other
# menus, which reach higher up the screen. Half width, height.
const LOGO_SIZE_MAIN: Vector2 = Vector2(290, 330)
const LOGO_SIZE_OTHER: Vector2 = Vector2(220, 215)
# The Patch notes button in the bottom left corner
const PATCH_NOTES_MARGIN: float = 24
const PATCH_NOTES_BUTTON_SIZE: Vector2 = Vector2(260, 52)

# Seconds after the menu shows, when it has settled
const ENCYCLOPEDIA_PREPARE_DELAY: float = 0.7

var _patch_notes_button: Button
# Above Start, only while the profile has a saved run
var _continue_button: Button
var _tutorial_button: Button
const START_BUTTON_HEIGHT: float = 96
# The next start_game() is the tutorial
var _tutorial_pending: bool = false


#########################
###     Built-in      ###
#########################

func _ready():
	print(" \n")
	print("The messages about Basis universal can be ignored: \"Basis universal cannot unpack level 1.\".")
	print(" \n")
	
#	NOTE: show quit button only on pc platform because quit
#	function is not needed on web
	_quit_button.visible = OS.has_feature("pc")
	_spacer_before_quit_button.visible = OS.has_feature("pc")

	_update_progress_card()
	Progression.changed.connect(_update_progress_card)

	_add_patch_notes()
	_add_continue_run()

	_tab_container.tab_changed.connect(_update_logo_size)
	_update_logo_size(_tab_container.current_tab)

#	NOTE: the game scene loads while the player is in the menu
	LoadingScreen.preload_game_scene()
	Preloads.start_background_loads()
	_prepare_encyclopedia()

	for tab in _tab_container.get_children():
		UiFade.add_to(tab)
	
#	The last unlocks stay until something new is unlocked
	var last_unlocks_text: String = Progression.get_last_unlocks_text()
	var notification_list: Array[String] = Globals.get_title_screen_notification_list()

	if !notification_list.is_empty() && notification_list[0] != last_unlocks_text:
		var notification_text: String = notification_list[0]

		_notification_panel.display_text(notification_text)
		_notification_panel.show()

	Globals.clear_title_screen_notification_list()
	_notification_panel.set_persistent_text(last_unlocks_text)
		

# Esc and right click go back, like the menus' own Back, Cancel
# and Close buttons
func _input(event: InputEvent):
	var right_click: bool = event is InputEventMouseButton && event.pressed && event.button_index == MOUSE_BUTTON_RIGHT
#	Right click in a text field opens its Paste menu
	if right_click && get_viewport().gui_get_hovered_control() is LineEdit:
		return
	if !right_click && !event.is_action_pressed("ui_cancel"):
		return
	if _tab_container.current_tab == Tab.MAIN:
		return

	get_viewport().set_input_as_handled()
	_go_back()


#########################
###       Public      ###
#########################

func _go_back():
	match _tab_container.current_tab:
		Tab.LAN_LOBBY: $UI/TabContainer/LanLobbyMenu.back_pressed.emit()
		_: switch_to_tab(Tab.MAIN)


# The Encyclopedia's buttons are made in the background while the
# player is in the menu, so that it opens right away
func _prepare_encyclopedia():
	await get_tree().create_timer(ENCYCLOPEDIA_PREPARE_DELAY).timeout
	if is_inside_tree():
		$UI/TabContainer/EncyclopediaMenu.prepare()


# The progress side of the main menu: the active profile and
# what it has unlocked
func _update_progress_card():
	_progress_title.text = Progression.get_active_profile_name()
	_notification_panel.set_persistent_text(Progression.get_last_unlocks_text())

	var total_wins: int = 0
	for wave_count in Constants.WAVE_COUNT_LIST:
		total_wins += Progression.get_win_count(wave_count)
	var longest_unlocked: int = 0
	for wave_count in Constants.WAVE_COUNT_LIST:
		if wave_count > 0 && Progression.is_wave_count_unlocked(wave_count):
			longest_unlocked = maxi(longest_unlocked, wave_count)
	var stat_list: Array = [
		["Wins", str(total_wins)],
		["Workers", "%d / %d" % [Progression.get_hero_unlock_count(), Progression.get_hero_line().size()]],
		["Unique towers", str(Progression.get_unlocked_unique_families().size())],
		["Paragon points", str(Progression.get_paragon_points())],
		["Longest run unlocked", "%d waves" % longest_unlocked],
	]

	for child in _progress_stats.get_children():
		child.queue_free()
	for stat in stat_list:
		var name_label: Label = Label.new()
		name_label.text = stat[0]
		name_label.add_theme_font_size_override("font_size", 26)
		name_label.add_theme_color_override("font_color", Color(0.75, 0.75, 0.75))
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_progress_stats.add_child(name_label)
		var value_label: Label = Label.new()
		value_label.text = stat[1]
		value_label.add_theme_font_size_override("font_size", 26)
		value_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_progress_stats.add_child(value_label)


# The patch notes menu as the last tab, and the button that
# opens it in the bottom left corner, shown on the main menu
func _add_patch_notes():
	var menu: PatchNotesMenu = PatchNotesMenu.new()
	menu.hide()
	_tab_container.add_child(menu)
	menu.close_pressed.connect(_on_generic_tab_cancel_pressed)

	_patch_notes_button = Button.new()
	_patch_notes_button.text = "Patch notes  v%s" % PatchNotesMenu.get_current_version()
	_patch_notes_button.focus_mode = Control.FOCUS_NONE
	_patch_notes_button.custom_minimum_size = PATCH_NOTES_BUTTON_SIZE
	_patch_notes_button.add_theme_font_size_override("font_size", 26)
	_patch_notes_button.pressed.connect(func(): switch_to_tab(Tab.PATCH_NOTES))
	_title_logo.get_parent().add_child(_patch_notes_button)
	_patch_notes_button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, int(PATCH_NOTES_MARGIN))
	_patch_notes_button.visible = _tab_container.current_tab == Tab.MAIN
	_tab_container.tab_changed.connect(func(tab: int): _patch_notes_button.visible = tab == Tab.MAIN)


# Continue run: a button above Start and the menu with the
# saved run, see SavedRun
func _add_continue_run():
	var menu: ContinueRunMenu = ContinueRunMenu.new()
	menu.hide()
	_tab_container.add_child(menu)
	menu.close_pressed.connect(_on_generic_tab_cancel_pressed)
	menu.save_deleted.connect(_update_continue_button)
	menu.continue_pressed.connect(func(data: Dictionary): SavedRun.start(self, data))

	var start_button: Button = $UI/TabContainer/MainTab/Columns/Play/SingleplayerButton
	_continue_button = Button.new()
	_continue_button.text = "Continue run"
	_continue_button.focus_mode = Control.FOCUS_NONE
	_continue_button.custom_minimum_size = start_button.custom_minimum_size
	_continue_button.add_theme_font_size_override("font_size", start_button.get_theme_font_size("font_size"))
	_continue_button.add_theme_color_override("font_color", Color.GOLD)
	_continue_button.pressed.connect(func(): switch_to_tab(Tab.CONTINUE_RUN))
	start_button.get_parent().add_child(_continue_button)
	start_button.get_parent().move_child(_continue_button, start_button.get_index())

	_update_continue_button()
#	Another profile has its own save
	Progression.changed.connect(_update_continue_button)

#	Tutorial, under Multiplayer, see TutorialGuide
	var multiplayer_button: Button = $UI/TabContainer/MainTab/Columns/Play/MultiplayerButton
	var tutorial_button: Button = Button.new()
	tutorial_button.text = "Tutorial"
	tutorial_button.focus_mode = Control.FOCUS_NONE
	tutorial_button.tooltip_text = "A guided first run: elements, building, waves, armor, items and upgrades. About 5 minutes."
	tutorial_button.pressed.connect(_start_tutorial)
	_tutorial_button = tutorial_button
#	Looks like Settings and Credits
	var settings_button: Button = $UI/TabContainer/MainTab/Columns/Play/SettingsButton
	tutorial_button.custom_minimum_size = settings_button.custom_minimum_size
	tutorial_button.theme_type_variation = settings_button.theme_type_variation
	if settings_button.has_theme_font_size_override("font_size"):
		tutorial_button.add_theme_font_size_override("font_size", settings_button.get_theme_font_size("font_size"))
	multiplayer_button.get_parent().add_child(tutorial_button)
	multiplayer_button.get_parent().move_child(tutorial_button, multiplayer_button.get_index() + 1)

#	Start is the biggest button of the column
	start_button.custom_minimum_size.y = START_BUTTON_HEIGHT
	start_button.add_theme_font_size_override("font_size", 60)
	start_button.add_theme_color_override("font_color", Color.GOLD)
	multiplayer_button.add_theme_font_size_override("font_size", 40)
	_continue_button.add_theme_font_size_override("font_size", 44)
	_update_tutorial_highlight()
	Progression.changed.connect(_update_tutorial_highlight)


# New players see where to begin: the Tutorial button is gold on
# profiles without a win
func _update_tutorial_highlight():
	var is_new: bool = Constants.WAVE_COUNT_LIST.all(func(wave_count: int) -> bool: return Progression.get_win_count(wave_count) == 0) && !SavedRun.exists()
	_tutorial_button.text = "New? Start here: Tutorial" if is_new else "Tutorial"
	if is_new:
		_tutorial_button.add_theme_color_override("font_color", Color.LIME_GREEN)
	else:
		_tutorial_button.remove_theme_color_override("font_color")


func _start_tutorial():
	_tutorial_pending = true
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, TutorialGuide.GAME_MODE, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, randi(), Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1)


func _update_continue_button():
	if _continue_button != null:
		_continue_button.visible = SavedRun.exists()


func _update_logo_size(tab: int):
	var logo_size: Vector2 = LOGO_SIZE_MAIN if tab == Tab.MAIN else LOGO_SIZE_OTHER
	_title_logo.offset_left = -logo_size.x
	_title_logo.offset_right = logo_size.x
	_title_logo.offset_bottom = _title_logo.offset_top + logo_size.y


func switch_to_tab(tab: TitleScreen.Tab):
	_tab_container.current_tab = tab


# NOTE: every run has the roguelike parts (boons and merchant).
# Only runs saved without them, before v1.6.0, continue with
# roguelike_mode off.
#
# NOTE: this function transitions the game from title screen to game scene. Can be called either by client itself or the host if the game is in multiplayer mode.
@rpc("any_peer", "call_local", "reliable")
func start_game(player_mode: PlayerMode.enm, wave_count: int, game_mode: GameMode.enm, difficulty: Difficulty.enm, team_mode: TeamMode.enm, origin_seed: int, connection_type: Globals.ConnectionType, peer_id_list: Array, player_name_map: Dictionary, peer_unlock_map: Dictionary, share_flags: int = 0, map_index: int = -1, roguelike_mode: bool = true):
#	NOTE: save game settings into globals so that GameScene
#	can access them
	Globals._player_mode = player_mode
	Globals._difficulty = difficulty
	Globals._wave_count = wave_count
	Globals._game_mode = game_mode
	Globals._team_mode = team_mode
	Globals._share_flags = share_flags if team_mode == TeamMode.enm.TWO_PLAYERS_PER_TEAM else 0
	Globals._map_index = map_index
	Globals._roguelike_mode = roguelike_mode
	Globals._origin_seed = origin_seed
	Globals._tutorial_mode = _tutorial_pending
	_tutorial_pending = false
	Globals._connection_type = connection_type
#	NOTE: store the host-provided authoritative peer list so
#	that all clients set up the same player roster.
	Globals._game_peer_id_list = peer_id_list
	Globals._enet_peer_id_to_player_name = player_name_map
	Globals._peer_id_to_unlocked_unique_families = peer_unlock_map
#	NOTE: the loading screen switches to the game scene
	set_process_input(false)
	LoadingScreen.load_game(get_tree())


#########################
###     Callbacks     ###
#########################

func _on_quit_button_pressed():
	get_tree().quit()


func _on_singleplayer_button_pressed():
	_tab_container.current_tab = Tab.CONFIGURE_SINGLEPLAYER


func _on_workers_button_pressed():
	_tab_container.current_tab = Tab.WORKERS


func _on_scoreboard_button_pressed():
	_tab_container.current_tab = Tab.SCOREBOARD


func _on_paragon_button_pressed():
	_tab_container.current_tab = Tab.PARAGON


func _on_settings_button_pressed():
	_tab_container.current_tab = Tab.SETTINGS


func _on_credits_button_pressed():
	_tab_container.current_tab = Tab.CREDITS


func _on_configure_singleplayer_menu_start_button_pressed():
	var difficulty: Difficulty.enm = _configure_singleplayer_menu.get_difficulty()
	var game_length: int = _configure_singleplayer_menu.get_game_length()
	var game_mode: GameMode.enm = _configure_singleplayer_menu.get_game_mode()
	var team_mode: TeamMode.enm = TeamMode.enm.ONE_PLAYER_PER_TEAM
	var origin_seed: int = randi()

	var difficulty_string: String = Difficulty.convert_to_string(difficulty)
	var game_mode_string: String = GameMode.convert_to_string(game_mode)
	Settings.set_setting(Settings.CACHED_GAME_DIFFICULTY, difficulty_string)
	Settings.set_setting(Settings.CACHED_GAME_MODE, game_mode_string)
	Settings.set_setting(Settings.CACHED_GAME_LENGTH, game_length)
	Settings.set_setting(Settings.CACHED_MAP_INDEX, _configure_singleplayer_menu.get_map_index())
	Settings.flush()

	var peer_id_list: Array = [multiplayer.get_unique_id()]

	var peer_unlock_map: Dictionary = {multiplayer.get_unique_id(): Progression.get_unlocked_unique_families()}

	start_game(PlayerMode.enm.SINGLEPLAYER, game_length, game_mode, difficulty, team_mode, origin_seed, Globals.ConnectionType.ENET, peer_id_list, {}, peer_unlock_map, 0, _configure_singleplayer_menu.get_map_index())


func _on_generic_tab_cancel_pressed():
	switch_to_tab(TitleScreen.Tab.MAIN)


func _on_settings_menu_ok_pressed():
	switch_to_tab(TitleScreen.Tab.MAIN)


func _on_lan_lobby_menu_back_pressed():
	_tab_container.current_tab = Tab.LAN_CONNECT_MENU


func _on_profile_button_pressed():
	_tab_container.current_tab = Tab.PROFILE


func _on_profile_menu_close_pressed():
	_tab_container.current_tab = Tab.MAIN


func _on_multiplayer_button_pressed():
	_tab_container.current_tab = Tab.LAN_CONNECT_MENU


func _on_encyclopedia_button_pressed() -> void:
	_tab_container.current_tab = Tab.ENCYCLOPEDIA


func _on_encyclopedia_menu_close_pressed() -> void:
	switch_to_tab(TitleScreen.Tab.MAIN)
