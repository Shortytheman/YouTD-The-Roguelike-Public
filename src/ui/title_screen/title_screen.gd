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
@export var _notification_panel: NotificationPanel
@export var _main_menu: MainMenu
@export var _background: TitleBackground
@export var _dim: ColorRect

# Behind an open window the painting is darker
const DIM_ALPHA: float = 0.55
const DIM_DURATION: float = 0.14

# Seconds after the menu shows, when it has settled
const ENCYCLOPEDIA_PREPARE_DELAY: float = 0.7

var _dim_tween: Tween
# The next start_game() is the tutorial
var _tutorial_pending: bool = false


#########################
###     Built-in      ###
#########################

func _ready():
	print(" \n")
	print("The messages about Basis universal can be ignored: \"Basis universal cannot unpack level 1.\".")
	print(" \n")

	_main_menu.tab_requested.connect(switch_to_tab)
	_main_menu.tutorial_requested.connect(_start_tutorial)
	_add_patch_notes()
	_add_continue_run()

	_dim.modulate.a = 0
	UiFade.add_to(_main_menu)
	_tab_container.tab_changed.connect(_on_tab_changed)

#	NOTE: the game scene loads while the player is in the menu
	LoadingScreen.preload_game_scene()
	Preloads.start_background_loads()
	_prepare_encyclopedia()

	for tab in _tab_container.get_children():
		UiFade.add_to(tab)
	
#	NOTE: the main menu shows the last unlocks itself
	var last_unlocks_text: String = Progression.get_last_unlocks_text()
	var notification_list: Array[String] = Globals.get_title_screen_notification_list()

	if !notification_list.is_empty() && notification_list[0] != last_unlocks_text:
		var notification_text: String = notification_list[0]

		_notification_panel.display_text(notification_text)
		_notification_panel.show()

	Globals.clear_title_screen_notification_list()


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


func _add_patch_notes():
	var menu: PatchNotesMenu = PatchNotesMenu.new()
	menu.hide()
	_tab_container.add_child(menu)
	menu.close_pressed.connect(_on_generic_tab_cancel_pressed)


# The menu with the saved run, see SavedRun
func _add_continue_run():
	var menu: ContinueRunMenu = ContinueRunMenu.new()
	menu.hide()
	_tab_container.add_child(menu)
	menu.close_pressed.connect(_on_generic_tab_cancel_pressed)
	menu.continue_pressed.connect(func(data: Dictionary): SavedRun.start(self, data))


func _start_tutorial():
	_tutorial_pending = true
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, TutorialGuide.GAME_MODE, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, randi(), Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1)


# The main menu is laid over the painting. Every other menu is a
# window in the middle, over a darker and calmer painting.
func _on_tab_changed(tab: int):
	var is_main: bool = tab == Tab.MAIN
	_main_menu.visible = is_main
	_background.set_calm(!is_main)

	if _dim_tween != null:
		_dim_tween.kill()
	_dim_tween = create_tween()
	_dim_tween.tween_property(_dim, "modulate:a", 0.0 if is_main else DIM_ALPHA, DIM_DURATION)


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


func _on_profile_menu_close_pressed():
	_tab_container.current_tab = Tab.MAIN


func _on_encyclopedia_menu_close_pressed() -> void:
	switch_to_tab(TitleScreen.Tab.MAIN)
