class_name SetupLanGame extends Node


# Handles logic for creating and joining LAN matches.


const SERVER_PEER_ID: int = 1


var _current_match_config: MatchConfig = null


@export var _title_screen: TitleScreen
@export var _lan_connect_menu: LanConnectMenu
@export var _lan_lobby_menu: LanLobbyMenu

var _peer_id_to_player_name_map: Dictionary = {}
# Map of {peer_id -> Array of unlocked unique tower families}.
# Only filled on host.
var _peer_id_to_unlock_map: Dictionary = {}
# Map of {peer_id -> unlocked Build together map count}. Only
# filled on host.
var _peer_id_to_map_count: Dictionary = {}


#########################
###     Built-in      ###
#########################

func _ready():
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	_lan_lobby_menu.config_changed.connect(_on_lobby_config_changed)


#########################
###      Private      ###
#########################

func _update_player_list_in_lobby_menu():
	var peer_id_list: Array = multiplayer.get_peers()
	var local_peer_id: int = multiplayer.get_unique_id()
	peer_id_list.append(local_peer_id)

	var player_list: Array[String] = []

	for peer_id in peer_id_list:
		var fallback_string: String = "Player %d" % peer_id
		var player_name: String = _peer_id_to_player_name_map.get(peer_id, fallback_string)
		player_list.append(player_name)

	_lan_lobby_menu.set_player_list(player_list)


# All peers (including the host itself) call this f-n to
# tell the host their player names and unlocked towers. The
# host later passes this info to all peers.
@rpc("any_peer", "call_local", "reliable")
func _give_local_player_name_to_host(player_name: String, unlocked_unique_families: Array, unlocked_map_count: int):
	var peer_id: int = multiplayer.get_remote_sender_id()
	_peer_id_to_player_name_map[peer_id] = player_name
	_peer_id_to_unlock_map[peer_id] = unlocked_unique_families
	_peer_id_to_map_count[peer_id] = unlocked_map_count
	_update_team_map_unlocks()

	_receive_player_name_map_from_host.rpc(_peer_id_to_player_name_map)


@rpc("authority", "call_local", "reliable")
func _receive_player_name_map_from_host(player_name_map: Dictionary):
	_peer_id_to_player_name_map = player_name_map

#	NOTE: need to update displayed player list to show
#	updated player names
	_update_player_list_in_lobby_menu()


@rpc("authority", "call_local", "reliable")
func _receive_match_config_from_host(match_config_bytes: PackedByteArray):
	_current_match_config = MatchConfig.convert_from_bytes(match_config_bytes)
	_lan_lobby_menu.display_match_config(_current_match_config)


func _connect_to_lobby(address: String) -> bool:
#	NOTE: a connection left over from an earlier game would
#	block the new one
	Utils.close_multiplayer_peer(multiplayer)
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var create_client_result: Error = peer.create_client(address, Constants.SERVER_PORT)

	if create_client_result != OK:
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), tr("SETUP_LAN_ERROR_FAILED_CLIENT").format({ERROR = error_string(create_client_result)}))

		return false

	peer.get_host().compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.set_multiplayer_peer(peer)
	
	return true


# Signals are ignored when the current MultiplayerPeer is not
# the LAN one, for example the offline peer in singleplayer.
func _multiplayer_peer_is_enet() -> bool:
	var multiplayer_peer: MultiplayerPeer = multiplayer.get_multiplayer_peer()
	var peer_is_enet: bool = multiplayer_peer is ENetMultiplayerPeer

	return peer_is_enet


func _determine_host_address() -> String:
	var address: String = ""

	if OS.has_feature("windows"):
		if OS.has_environment("COMPUTERNAME"):
			address = IP.resolve_hostname(OS.get_environment("COMPUTERNAME"), IP.Type.TYPE_IPV4)
	elif OS.has_feature("x11"):
		if OS.has_environment("HOSTNAME"):
			address = IP.resolve_hostname(OS.get_environment("HOSTNAME"), IP.Type.TYPE_IPV4)
	elif OS.has_feature("OSX"):
		if OS.has_environment("HOSTNAME"):
			address = IP.resolve_hostname(OS.get_environment("HOSTNAME"), IP.Type.TYPE_IPV4)

	if !address.is_empty():
		return address
	else:
		return "UNKNOWN"


#########################
###     Callbacks     ###
#########################

func _on_connected_to_server():
	if !_multiplayer_peer_is_enet():
		return

	var local_player_name: String = Settings.get_setting(Settings.PLAYER_NAME)
	_give_local_player_name_to_host.rpc_id(SERVER_PEER_ID, local_player_name, Progression.get_unlocked_unique_families(), Progression.get_unlocked_map_count())


func _on_peer_connected(peer_id: int):
	if !_multiplayer_peer_is_enet():
		return

# 	When a new peer connects, host(server) will tell the
# 	newly connected peer the names of all of the players.
	if multiplayer.is_server():
		_receive_player_name_map_from_host.rpc_id(peer_id, _peer_id_to_player_name_map)
		var match_config_bytes: PackedByteArray = _current_match_config.convert_to_bytes()
		_receive_match_config_from_host.rpc_id(peer_id, match_config_bytes)
	
	_update_player_list_in_lobby_menu()


func _on_peer_disconnected(_id: int):
	if !_multiplayer_peer_is_enet():
		return

	if multiplayer.is_server():
		_peer_id_to_map_count.erase(_id)
		_update_team_map_unlocks()

	_update_player_list_in_lobby_menu()


# "Create" goes straight to the lobby, where the host chooses
# the settings. The last singleplayer settings are the start.
func _on_lan_connect_menu_create_pressed():
	var difficulty: Difficulty.enm = Difficulty.from_string(Settings.get_setting(Settings.CACHED_GAME_DIFFICULTY))
	var game_mode: GameMode.enm = GameMode.from_string(Settings.get_setting(Settings.CACHED_GAME_MODE))
	var game_length: int = Settings.get_setting(Settings.CACHED_GAME_LENGTH)
	if !Progression.get_unlocked_wave_counts().has(game_length):
		game_length = Constants.WAVE_COUNT_TRIAL
	_current_match_config = MatchConfig.new(game_mode, difficulty, game_length, TeamMode.enm.TWO_PLAYERS_PER_TEAM)

#	NOTE: the team mode can still change in the lobby, so room
#	for the most players. Start checks the real limit.
	var client_count_max: int = TeamMode.get_player_count_max(TeamMode.enm.TWO_PLAYERS_PER_TEAM) - 1

#	NOTE: a server left over from an earlier game would still
#	have the port
	Utils.close_multiplayer_peer(multiplayer)
	var peer: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var create_server_result: Error = peer.create_server(Constants.SERVER_PORT, client_count_max)
	if create_server_result != OK:
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), tr("SETUP_LAN_ERROR_FAILED_SERVER").format({ERROR = error_string(create_server_result)}))

		return

	peer.get_host().compress(ENetConnection.COMPRESS_RANGE_CODER)
	multiplayer.set_multiplayer_peer(peer)

	_title_screen.switch_to_tab(TitleScreen.Tab.LAN_LOBBY)
	_lan_lobby_menu.set_editable(true)
	_lan_lobby_menu.display_match_config(_current_match_config)
	var host_address: String = _determine_host_address()
	_lan_lobby_menu.set_host_address(host_address)
	_lan_lobby_menu.set_host_address_visible(true)
	_lan_lobby_menu.set_start_button_visible(true)
	_peer_id_to_map_count.clear()

	var local_player_name: String = Settings.get_setting(Settings.PLAYER_NAME)
	_give_local_player_name_to_host.rpc_id(SERVER_PEER_ID, local_player_name, Progression.get_unlocked_unique_families(), Progression.get_unlocked_map_count())

	_update_player_list_in_lobby_menu()


func _on_lan_lobby_menu_start_pressed():
	var is_host: bool = multiplayer.is_server()
	if !is_host:
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), tr("SETUP_LAN_ERROR_ONLY_HOST_CAN_START"))

		return

	var player_count: int = multiplayer.get_peers().size() + 1
	var player_count_max: int = TeamMode.get_player_count_max(_current_match_config.get_team_mode())
#	Build together: one map for one team of two
	if (_current_match_config.get_share_flags() & MatchConfig.SHARE_BUILD) != 0:
		player_count_max = 2
	if player_count > player_count_max:
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), "Too many players for these settings: %d, at most %d." % [player_count, player_count_max])

		return

#	Build together: every player must have unlocked the map
	if (_current_match_config.get_share_flags() & MatchConfig.SHARE_BUILD) != 0:
		var map_index: int = _current_match_config.get_map_index()
		var peer_id_list: Array = Array(multiplayer.get_peers())
		peer_id_list.append(multiplayer.get_unique_id())
		for peer_id in peer_id_list:
			if _peer_id_to_map_count.get(peer_id, 1) <= map_index:
				Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), "%s hasn't unlocked %s yet." % [_peer_id_to_player_name_map.get(peer_id, "A player"), MapLadder.get_display_name(map_index)])

				return

	var difficulty: Difficulty.enm = _current_match_config.get_difficulty()
	var game_length: int = _current_match_config.get_game_length()
	var game_mode: GameMode.enm = _current_match_config.get_game_mode()
	var team_mode: TeamMode.enm = _current_match_config.get_team_mode()
	var origin_seed: int = randi()

#	NOTE: build the authoritative peer list on the host (peer
#	1) and pass it to all clients.
	var peer_id_list: Array = [1]
	peer_id_list.append_array(multiplayer.get_peers())
	peer_id_list.sort()

	_title_screen.start_game.rpc(PlayerMode.enm.MULTIPLAYER, game_length, game_mode, difficulty, team_mode, origin_seed, Globals.ConnectionType.ENET, peer_id_list, _peer_id_to_player_name_map, _peer_id_to_unlock_map, _current_match_config.get_share_flags(), _current_match_config.get_map_index(), _current_match_config.get_roguelike_mode())


func _on_lan_connect_menu_join_pressed():
	var address: String = _lan_connect_menu.get_entered_address()
	
	if address.is_empty():
		Utils.show_popup_message(self, tr("GENERIC_ERROR_TITLE"), tr("SETUP_LAN_ERROR_MISSING_ADDRESS"))
		
		return
	
	_connect_to_lobby(address)
	
	_title_screen.switch_to_tab(TitleScreen.Tab.LAN_LOBBY)

	_lan_lobby_menu.set_host_address_visible(false)
	_lan_lobby_menu.set_start_button_visible(false)
	_lan_lobby_menu.set_editable(false)


# NOTE: both server and clients need to close the
# connection when leaving lobby menu
func _on_lan_lobby_menu_back_pressed():
	multiplayer.multiplayer_peer.close()


# Host: the Build together maps every player in the lobby has
# unlocked. If the chosen map isn't one of them any more, the
# last one they all have is chosen instead.
func _update_team_map_unlocks():
	if !multiplayer.is_server() || _current_match_config == null:
		return

	var team_count: int = MapLadder.get_count()
	var missing_names: Dictionary = {}
	for peer_id in _peer_id_to_map_count:
		var count: int = _peer_id_to_map_count[peer_id]
		team_count = mini(team_count, count)
		for map_index in range(count, MapLadder.get_count()):
			if !missing_names.has(map_index):
				missing_names[map_index] = _peer_id_to_player_name_map.get(peer_id, "a player")
	team_count = maxi(team_count, 1)
	_lan_lobby_menu.set_team_map_unlocks(team_count, missing_names)

	if _current_match_config.get_map_index() >= team_count:
		_current_match_config.set_map_index(team_count - 1)
		_receive_match_config_from_host.rpc(_current_match_config.convert_to_bytes())


# Host changed a setting: everyone in the lobby sees it
func _on_lobby_config_changed():
	if !multiplayer.is_server() || _current_match_config == null:
		return

	_current_match_config = _lan_lobby_menu.get_match_config()
	_receive_match_config_from_host.rpc(_current_match_config.convert_to_bytes())
	_update_team_map_unlocks()
