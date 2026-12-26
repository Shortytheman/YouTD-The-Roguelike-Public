extends Node


# Automated LAN smoke test. Does nothing unless the game is
# launched with "--lan-test=host" or "--lan-test=client"
# after "--" on the command line. Example:
#
#   godot --path . -- --lan-test=host
#   godot --path . -- --lan-test=client
#
# Host creates a LAN lobby, client joins 127.0.0.1, host
# starts the match. Both sides then select a builder, build
# towers via regular network actions and keep starting
# waves. Prints a summary and quits after the test duration.
# Desyncs are reported by GameHost in the log.

const DEFAULT_DURATION_SEC: float = 180.0
const TOWERS_TO_BUILD: int = 8
const STRESS_TOWER_COUNT: int = 80

var _role: String = ""
var _duration_sec: float = DEFAULT_DURATION_SEC
# Host and client test: "--lan-test-team=coop" and
# "--lan-test-share=<MatchConfig.SHARE_* flags>"
var _coop: bool = false
var _share_flags: int = 0
var _shot_creeps_together: bool = false
# "--lan-test-map=<index>": Build together map, unlocked in
# memory for the test
var _map_index: int = 0
# "--lan-test-roguelike": Roguelike mode, boons are picked as
# they come
var _roguelike: bool = false
var _screenshot_base: String = ""


func _ready():
	var args: Dictionary = _parse_user_args()
	_role = args.get("lan-test", "")

	if _role == "ui":
		_run_ui_test()

		return

	if _role == "map":
		_run_map_screenshots()

		return

	if _role == "reroll":
		_run_reroll_test()

		return

	if _role == "ability_tooltips":
		_run_ability_tooltip_test()

		return

	if _role == "target_arrow":
		_run_target_arrow_test()

		return

	if _role == "stress":
		_run_stress_test(float(args.get("lan-test-duration", "90")), int(args.get("lan-test-speed", "1")))

		return

	if _role == "hellbat":
		_run_hell_bat_test()

		return

	if _role == "newtowers":
		_run_new_towers_test()

		return

	if _role == "hud_extras":
		_run_hud_extras_test()

		return

	if _role == "newtowers_art":
		_run_new_towers_art_test()

		return

	if _role == "seeker":
		_run_seeker_oil_test()

		return

	if _role == "keys":
		_run_keys_test()

		return

	if _role == "late":
		_run_late_game_test(float(args.get("lan-test-duration", "60")), int(args.get("lan-test-speed", "1")))

		return

	if _role == "infinite":
		_run_infinite_test()

		return

	if _role == "win":
		_run_win_test()

		return

	if _role == "roguelike":
		_run_roguelike_test()

		return

	if _role == "bounce":
		_run_bounce_test()

		return

	if _role == "combat_boons":
		_run_combat_boons_test()

		return

	if _role == "banners":
		_run_banner_test()

		return

	if _role == "relics":
		_run_relic_test()

		return

	if _role == "autosend":
		_run_autosend_test()

		return

	if _role == "hellbat_art":
		_run_hell_bat_art_test()

		return

	if _role == "hybrid":
		_run_hybrid_test()

		return
	if _role == "workers":
		_run_workers_test()

		return
	if _role == "creep_art":
		_run_creep_art_test()

		return

	if _role == "creep_check":
		_run_creep_check()

		return

	if _role == "tutorial":
		_run_tutorial_test()

		return

	if _role == "save":
		_run_save_test()

		return

	if _role == "qol":
		_run_qol_test()

		return

	if _role == "sounds":
		_run_sounds_test()

		return

	if _role == "patch_notes":
		_run_patch_notes_test()

		return

	if _role == "creep_menu":
		_run_creep_menu_test()

		return

	if _role == "stash_new":
		_run_stash_new_test()

		return

	if _role == "feedback":
		_run_feedback_test()

		return

	if _role == "creep_show":
		_run_creep_show()

		return
	if _role == "benchmark":
		_run_benchmark_test(_parse_user_args().get("lan-test-towers", ""))

		return
	if _role == "worker_screens":
		_run_worker_screens_test()

		return
	if _role == "selection":
		_run_selection_test()

		return
	if _role == "ranges":
		_run_ranges_test()

		return

	if _role == "display":
		_run_display_test()

		return

	if _role == "items":
		_run_item_drag_test()

		return

	if _role == "tower_art":
		_run_tower_art_test(float(args.get("lan-test-duration", "60")))

		return

	if _role == "titles":
		_run_title_pictures()

		return

	if _role == "screenshot":
		_run_screenshot(args.get("lan-test-screenshot-path", "user://screenshot.png"))

		return

	if _role == "ux_review":
		_run_ux_review()

		return

	if _role != "host" && _role != "client":
		queue_free()

		return

	if args.has("lan-test-duration"):
		_duration_sec = float(args["lan-test-duration"])
	_coop = args.get("lan-test-team", "") == "coop"
	_share_flags = int(args.get("lan-test-share", "0"))
	_map_index = int(args.get("lan-test-map", "0"))
	_roguelike = args.has("lan-test-roguelike")
	if _map_index > 0:
		Progression._get_active()[Progression.KEY_UNLOCKED_MAP_COUNT] = _map_index + 1
	if _share_flags != 0:
#		NOTE: on both test instances, so dev commands stay synced
		ProjectSettings.set_setting("application/config/enable_dev_commands", true)

#	NOTE: extra unlock is applied in memory only, so that
#	the test doesn't modify the progression save file
	if args.has("lan-test-extra-unlock"):
		var family_id: int = int(args["lan-test-extra-unlock"])
		Progression._unlocked_unique_families.append(family_id)
		_log("extra unlock (not saved): %d" % family_id)

#	NOTE: test runs use a separate save file, so changing
#	heroes here doesn't affect the real profile
	if args.has("lan-test-builder"):
		var builder_id: int = int(args["lan-test-builder"])
		var index: int = Progression.get_hero_line().find(builder_id)
		Progression.unlock_next_heroes(index + 1 - Progression.get_hero_unlock_count())
		Progression.set_selected_builder(builder_id)
		_log("selected builder: %d" % builder_id)

#	Format: "--lan-test-paragon=start_gold:5,damage:10".
#	Applied in memory only, so the other test instance
#	doesn't load these ranks from the shared test save file.
	if args.has("lan-test-paragon"):
		var ranks: Dictionary = {}
		for pair in str(args["lan-test-paragon"]).split(","):
			var parts: PackedStringArray = pair.split(":")
			ranks[parts[0]] = int(parts[1])
		Progression._get_active()[Progression.KEY_PARAGON_RANKS] = ParagonBonuses.sanitize_ranks(ranks)
		_log("paragon ranks (not saved): %s" % str(ranks))

	_log("starting as %s, duration %ds" % [_role, _duration_sec])
	_run()


func _run():
	var setup: SetupLanGame = await _wait_for_node_of_type(SetupLanGame)

	if _role == "host":
		await _run_host_lobby(setup)
	else:
		await _run_client_lobby(setup)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	_log("game scene loaded")
	await _play(game_scene)


func _run_host_lobby(setup: SetupLanGame):
	setup._on_lan_connect_menu_create_pressed()
	var team_mode: TeamMode.enm = TeamMode.enm.TWO_PLAYERS_PER_TEAM if _coop else TeamMode.enm.ONE_PLAYER_PER_TEAM
	setup._current_match_config = MatchConfig.new(GameMode.enm.BUILD, Difficulty.enm.BEGINNER, Constants.WAVE_COUNT_FULL, team_mode, _share_flags)
	setup._current_match_config.set_map_index(_map_index)
	setup._current_match_config.set_roguelike_mode(_roguelike)
	_log("lobby created, waiting for client")

	while multiplayer.get_peers().is_empty():
		await get_tree().create_timer(0.2).timeout

	_log("client connected, starting match")
	await get_tree().create_timer(1.0).timeout
	setup._on_lan_lobby_menu_start_pressed()


func _run_client_lobby(setup: SetupLanGame):
	while true:
		var ok: bool = setup._connect_to_lobby("127.0.0.1")
		if ok:
			break
		await get_tree().create_timer(1.0).timeout

	_log("connecting to 127.0.0.1")


func _play(game_scene: GameScene):
	var game_client: GameClient = game_scene._game_client
	if Globals.is_shared(MatchConfig.SHARE_TOWERS):
#		The host's stash misses one tower, only the client has
#		it, and the host gets gold to build it. Done on both
#		instances before any action.
		var host_player: Player = PlayerManager.get_player_list().filter(func(p): return p.get_peer_id() == 1).front()
		while host_player.get_tower_stash().get_towers().is_empty():
			await get_tree().process_frame
		host_player.get_tower_stash()._tower_map.erase(_shared_test_tower())
		host_player.get_tower_stash().changed.emit()
		host_player.add_gold(5000)

	await game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
#	NOTE: builder is selected automatically by GameScene,
#	using the worker selected in the title screen
	var expected_builder: int = Progression.get_selected_builder()
	await get_tree().create_timer(2.0).timeout

	var builder_ok: bool = player.get_builder().get_id() == expected_builder
	_log("builder check: %s (expected %d) %s" % [player.get_builder().get_display_name(), expected_builder, "OK" if builder_ok else "FAIL"])
	for p in PlayerManager.get_player_list():
		_log("player %d builder: %s gold: %d tomes: %d food cap: %d paragon: %s" % [p.get_id(), p.get_builder().get_display_name(), p.get_gold(), p.get_tomes(), p.get_food_cap(), str(p.get_paragon_ranks())])

	_check_unlocked_towers(player)

	var build_space: BuildSpace = game_scene._build_space
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, build_space, player)
	var tower_id_list: Array = _find_cheap_towers()
	_log("found %d build positions, %d cheap towers" % [position_list.size(), tower_id_list.size()])

	var built_count: int = 0
	for i in range(0, mini(position_list.size(), tower_id_list.size())):
		if built_count >= TOWERS_TO_BUILD:
			break

		var tower_id: int = tower_id_list[i]
		var pos: Vector2 = position_list[i]
		if !ActionBuildTower.verify(player, build_space, tower_id, pos):
			continue

		game_client.add_action(ActionBuildTower.make(tower_id, pos))
		built_count += 1
		await get_tree().create_timer(0.3).timeout

	_log("requested %d towers" % built_count)

	if Globals.is_shared(MatchConfig.SHARE_BUILD):
		await _test_build_together(game_scene, player)
	if Globals.is_shared(MatchConfig.SHARE_ITEMS):
		await _test_item_sharing(game_client, player)
	if Globals.is_shared(MatchConfig.SHARE_TOWERS):
		await _test_tower_sharing(game_client, player, game_scene, _shared_test_tower(), position_list)

#	Vote ready so that the first wave starts without waiting
#	for the pre-game timer
	await get_tree().create_timer(1.0).timeout
	game_client.add_action(ActionChat.make(ChatCommands.READY[0]))

	var start_time: float = Time.get_ticks_msec() / 1000.0
	while Time.get_ticks_msec() / 1000.0 - start_time < _duration_sec:
		await get_tree().create_timer(5.0).timeout

		var team: Team = player.get_team()
		if !team.get_wave_is_in_progress() && !team.get_start_wave_action_is_on_cooldown() && !team.finished_the_game():
			game_client.add_action(ActionStartNextWave.make())

		_log("tick=%d wave=%d gold=%d towers=%d lives=%d%%" % [game_client.get_current_tick(), team.get_level(), player.get_gold(), _count_towers(player), team.get_lives_percent()])
		if Globals.get_roguelike_mode() && !player.get_roguelike().get_current_offer().is_empty():
			EventBus.player_requested_roguelike_choice.emit("boon:" + player.get_roguelike().get_current_offer()[0])
		if Globals.is_shared(MatchConfig.SHARE_BUILD) && _role == "host" && !Utils.get_creep_list().is_empty() && !_shot_creeps_together:
			_shot_creeps_together = true
			game_scene._camera_controller._current_zoom_value = 1.0
			game_scene._camera_controller.update_zoom()
			game_scene._camera.position_smoothing_enabled = false
			var limits: Rect2 = Utils.get_polygon_bounding_box(game_scene._map.get_camera_limits()).grow(-600)
			for frame in range(120):
				var inside: Array = Utils.get_creep_list().filter(func(c): return c.get_size() != CreepSize.enm.AIR && limits.has_point(c.global_position))
				if !inside.is_empty():
					game_scene._camera.position = inside[0].global_position
					if frame > 10:
						break
				await get_tree().process_frame
			await _save_screenshot(OS.get_user_data_dir().path_join("test_build_together_creeps.png"))

	if Globals.get_roguelike_mode():
		for each_player in PlayerManager.get_player_list():
			_log("boons of player %d: %s" % [each_player.get_id(), each_player.get_roguelike().get_boon_list()])
		_test_coop_boons(player)
	_log("DONE tick=%d wave=%d" % [game_client.get_current_tick(), player.get_team().get_level()])

#	The host goes back to the title screen like a player, and
#	hosts again: the port must be free
	if _role == "host":
		game_scene._quit_to_title()
		var setup: SetupLanGame = await _wait_for_node_of_type(SetupLanGame)
		await get_tree().create_timer(0.5).timeout
		_check("connection closed after quitting to title", !(multiplayer.multiplayer_peer is ENetMultiplayerPeer))
		setup._on_lan_connect_menu_create_pressed()
		await get_tree().create_timer(0.5).timeout
		var hosting: bool = multiplayer.multiplayer_peer is ENetMultiplayerPeer && multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
		_check("can host a new LAN game after the first one", hosting)
		Utils.close_multiplayer_peer(multiplayer)
		get_tree().quit()

		return

#	NOTE: remove objects before quitting, same as the game
#	does when quitting to title. Otherwise creeps react to
#	being freed while the tree is shutting down.
	game_scene._cleanup_all_objects()
	get_tree().quit()


# Tests profiles and roguelike menus on the title screen.
# Run with "--lan-test=ui".
func _run_ui_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().process_frame

	var original_profile: String = Progression.get_active_profile_name()

	_check("create profile", Progression.create_profile("Testa"))
	_check("new profile is active", Progression.get_active_profile_name() == "Testa")
	_check("new profile has starter towers", Progression.get_unlocked_unique_families().size() == Progression.STARTER_UNIQUE_FAMILIES.size())
	_check("new profile has 1 hero", Progression.get_hero_unlock_count() == 1)

	Progression.unlock_family(23)
	Progression.unlock_next_heroes(1)
	Progression.set_selected_builder(2)

	Progression.switch_profile(original_profile)
	_check("original doesn't have Testa unlock", !Progression.is_family_unlocked(23))

	Progression.switch_profile("Testa")
	_check("Testa keeps unlock", Progression.is_family_unlocked(23))
	_check("Testa keeps hero", Progression.get_selected_builder() == 2)
	_check("player name follows profile", Settings.get_setting(Settings.PLAYER_NAME) == "Testa")

	Progression.unlock_next_heroes(-5)
	_check("negative unlock doesn't remove heroes", Progression.get_hero_unlock_count() == 2)

	Progression.reset_active_profile()
	_check("reset removes unlock", !Progression.is_family_unlocked(23))
	_check("reset removes heroes", Progression.get_hero_unlock_count() == 1)
	_check("reset selects first hero", Progression.get_selected_builder() == Progression.get_hero_line()[0])

	_check("rename profile", Progression.rename_active_profile("Testb"))
	_check("delete profile", Progression.delete_profile("Testb"))
	_check("back to original profile", Progression.get_active_profile_name() == original_profile)
	if Progression.get_profile_name_list().size() == 1:
		_check("can't delete last profile", !Progression.delete_profile(original_profile))

	for tab in [TitleScreen.Tab.WORKERS, TitleScreen.Tab.ENCYCLOPEDIA, TitleScreen.Tab.PROFILE, TitleScreen.Tab.CONFIGURE_SINGLEPLAYER, TitleScreen.Tab.MAIN]:
		title_screen.switch_to_tab(tab)
		await get_tree().create_timer(0.3).timeout
		_log("opened tab %s" % TitleScreen.Tab.keys()[tab])

	var encyclopedia: EncyclopediaTowers = _find_node_of_type(title_screen, EncyclopediaTowers)
	while !encyclopedia.is_built():
		await get_tree().process_frame
	var locked_ok: bool = true
	var locked_count: int = 0
	for button in encyclopedia._button_list:
		var is_unlocked: bool = Progression.is_tower_unlocked_locally(button.get_tower_id())
		var blackout_label: Node = button.get_node_or_null(Blackout.LABEL_NAME)
		var shows_blackout: bool = blackout_label != null && blackout_label.visible
		if shows_blackout == is_unlocked:
			locked_ok = false
		if !is_unlocked:
			locked_count += 1
			if button.tooltip_text != "???":
				locked_ok = false
	_check("encyclopedia blacks out %d locked towers" % locked_count, locked_ok)

#	Encyclopedia filters are wide toggles which fill their row,
#	and still filter
	_screenshot_base = OS.get_user_data_dir().path_join("test_ui")
	title_screen.switch_to_tab(TitleScreen.Tab.ENCYCLOPEDIA)
	await get_tree().create_timer(0.5).timeout
	var generic_tab: EncyclopediaGenericTab = encyclopedia._generic_tab
	var fire_check: CheckBox = generic_tab._fire_check
	var element_row: HBoxContainer = generic_tab._element_filter_container
	var row_used: float = 0
	for check in generic_tab._element_check_map.values():
		row_used += check.size.x
	_check("element filters fill their row (%d of %d)" % [row_used, element_row.size.x], row_used > element_row.size.x * 0.9 && fire_check.text == "Fire")
	var shown_before: int = encyclopedia._button_list.filter(func(b): return b.visible).size()
	await _click_control(fire_check)
	await get_tree().create_timer(0.3).timeout
	var shown_fire: int = encyclopedia._button_list.filter(func(b): return b.visible).size()
	_check("clicking Fire filters the towers (%d -> %d)" % [shown_before, shown_fire], fire_check.button_pressed && shown_fire < shown_before && shown_fire > 0)
	await _save_screenshot(_screenshot_base + "_encyclopedia_towers.png")
	await _click_control(fire_check)
	var encyclopedia_menu: EncyclopediaMenu = _find_node_of_type(title_screen, EncyclopediaMenu)
	encyclopedia_menu.current_tab = 1
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(_screenshot_base + "_encyclopedia_items.png")
	encyclopedia_menu.current_tab = 0
#	Settings has the Graphics option, Quality or Performance
	title_screen.switch_to_tab(TitleScreen.Tab.SETTINGS)
	await get_tree().create_timer(0.3).timeout
	var settings_menu: SettingsMenu = _find_node_of_type(title_screen, SettingsMenu)
	var graphics_combo: OptionButton = settings_menu._graphics_combo
	_check("settings have a Graphics option (%s)" % [graphics_combo.get_item_text(1) if graphics_combo.item_count > 1 else "-"], graphics_combo.is_visible_in_tree() && graphics_combo.item_count == 2 && graphics_combo.get_item_text(1) == "Performance")
	await _save_screenshot(_screenshot_base + "_settings.png")
	graphics_combo.select(1)
	graphics_combo.item_selected.emit(1)
	settings_menu._on_apply_button_pressed()
	_check("Performance graphics can be chosen", Settings.is_performance_mode())
	graphics_combo.select(0)
	graphics_combo.item_selected.emit(0)
	settings_menu._on_apply_button_pressed()
	_check("Quality graphics can be chosen back", !Settings.is_performance_mode())

	title_screen.switch_to_tab(TitleScreen.Tab.MAIN)
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(_screenshot_base + "_main_menu.png")
	var logo: TextureRect = title_screen._main_menu.logo
	var logo_rect: Rect2 = logo.get_global_rect()
	var buttons_rect: Rect2 = title_screen._main_menu.start_button.get_parent().get_global_rect()
	var main_screen: Rect2 = logo.get_viewport_rect()
	_check("title logo is above the buttons, all on the screen (%s, %s)" % [logo_rect, buttons_rect], logo_rect.end.y < buttons_rect.position.y && main_screen.encloses(logo_rect) && main_screen.encloses(buttons_rect))

	var workers: WorkersMenu = _find_node_of_type(title_screen, WorkersMenu)
	_check("workers menu shows first hero", workers._browser.name_label_map[1].text == BuilderProperties.get_display_name(1))
	_check("workers menu hides locked hero", workers._browser.name_label_map[21].text == "???")

	var portrait_ok: bool = true
	for builder_id in Progression.get_hero_line():
		var icon_path: String = BuilderProperties.get_icon_path(builder_id)
		var texture: Texture2D = load(icon_path)
		if !icon_path.begins_with("res://art/portraits/") || texture == null || texture.get_size() != Vector2(256, 256):
			portrait_ok = false
			_log("bad portrait for worker %d: %s" % [builder_id, icon_path])
	_check("all workers have 256x256 portraits", portrait_ok)

#	The worker picker tags the newest workers, which unlock
#	new ones
	Progression.unlock_next_heroes(2)
	title_screen.switch_to_tab(TitleScreen.Tab.CONFIGURE_SINGLEPLAYER)
	var picker_button: SelectedWorkerButton = _find_node_of_type(title_screen._configure_singleplayer_menu, SelectedWorkerButton)
	picker_button._open_picker()
	await get_tree().create_timer(0.5).timeout
	var newest_heroes: Array[int] = Progression.get_newest_heroes()
	var tags_ok: bool = Progression.get_hero_line().all(func(id): return picker_button._browser.tag_map[id].visible == newest_heroes.has(id))
	var hint_ok: bool = newest_heroes.all(func(id): return picker_button._browser.hint_label.tooltip_text.contains(BuilderProperties.get_display_name(id)))
	_check("worker picker tags the newest workers (%s): %s" % [newest_heroes, picker_button._browser.hint_label.tooltip_text], newest_heroes.size() == 2 && tags_ok && hint_ok)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_worker_picker.png"))
	picker_button._picker.hide()
	Progression.reset_active_profile()

#	Hovering heroes must never change the size of the menu
	title_screen.switch_to_tab(TitleScreen.Tab.WORKERS)
	Progression.unlock_next_heroes(100)
	await get_tree().create_timer(0.3).timeout
	var menu_size: Vector2 = workers.size
	var size_is_stable: bool = true
	for builder_id in Progression.get_hero_line():
		workers._browser.show_info(builder_id)
		await get_tree().process_frame
		await get_tree().process_frame
		if workers.size != menu_size:
			size_is_stable = false
			_log("menu size changed on hero %d: %s -> %s" % [builder_id, menu_size, workers.size])
	_check("workers menu doesn't change size on hover", size_is_stable)
	Progression.reset_active_profile()

#	Wave modes: only unlocked game lengths can be selected
	var config_panel: MatchConfigPanel = _find_node_of_type(title_screen, MatchConfigPanel)
	_check("only 80 waves unlocked at start", config_panel._game_length_combo.item_count == 1 && config_panel.get_game_length() == Constants.WAVE_COUNT_TRIAL)
	for wave_count in Constants.WAVE_COUNT_LIST:
		Progression.unlock_wave_count(wave_count)
	await get_tree().process_frame
	_check("all game lengths selectable after unlock", config_panel._game_length_combo.item_count == Constants.WAVE_COUNT_LIST.size())
	config_panel.set_game_length(Constants.WAVE_COUNT_INFINITE)
	config_panel.set_difficulty(Difficulty.enm.HARD)
	config_panel.set_game_length(Constants.WAVE_COUNT_EPIC)
	config_panel.set_game_length(Constants.WAVE_COUNT_INFINITE)
	_check("infinite can be selected", config_panel.get_game_length() == Constants.WAVE_COUNT_INFINITE)
	_check("infinite is always Medium and the difficulty can't be changed", config_panel.get_difficulty() == Difficulty.enm.MEDIUM && config_panel._difficulty_combo.disabled && config_panel._difficulty_combo.get_selected() == Difficulty.enm.MEDIUM)
	config_panel.set_game_length(Constants.WAVE_COUNT_EPIC)
	_check("leaving infinite gives the difficulty back (%d, disabled %s, length %d)" % [config_panel.get_difficulty(), config_panel._difficulty_combo.disabled, config_panel.get_game_length()], config_panel.get_difficulty() == Difficulty.enm.HARD && !config_panel._difficulty_combo.disabled)
	config_panel.set_game_length(Constants.WAVE_COUNT_INFINITE)
	_check("next mode after 360 is infinite", Progression.get_next_wave_count(Constants.WAVE_COUNT_EPIC) == Constants.WAVE_COUNT_INFINITE)
	_check("nothing after infinite", Progression.get_next_wave_count(Constants.WAVE_COUNT_INFINITE) == 0)

#	Scoreboard: records are sorted by wave, best first
	Progression.add_infinite_record({"wave": 120, "score": 5000, "builder": "Blademaster"})
	Progression.add_infinite_record({"wave": 210, "score": 9000, "builder": "Farseer"})
	var record_list: Array = Progression.get_all_infinite_records()
	_check("scoreboard sorted by wave", record_list.size() == 2 && int(record_list[0]["wave"]) == 210)
	var scoreboard: ScoreboardMenu = _find_node_of_type(title_screen, ScoreboardMenu)
	title_screen.switch_to_tab(TitleScreen.Tab.SCOREBOARD)
	await get_tree().create_timer(0.3).timeout
	_check("scoreboard shows rows", scoreboard._grid.get_child_count() == ScoreboardMenu.COLUMN_LIST.size() * 3)
	Progression.reset_active_profile()

#	Paragon: buying ranks, rising costs, refunds
	Progression.reset_active_profile()
	Progression.add_paragon_points(25)
	for i in range(0, 12):
		Progression.buy_paragon_rank("damage")
	_check("bought 12 damage ranks", Progression.get_paragon_rank("damage") == 12)
	_check("ranks 11-12 cost 2 points each", Progression.get_paragon_points() == 25 - (10 * 1 + 2 * 2))
	var paragon_menu: ParagonMenu = _find_node_of_type(title_screen, ParagonMenu)
	title_screen.switch_to_tab(TitleScreen.Tab.PARAGON)
	await get_tree().create_timer(0.3).timeout
	var paragon_size: Vector2 = paragon_menu.size
	await _save_screenshot(OS.get_user_data_dir().path_join("test_paragon_menu.png"))
	_check("paragon menu fits on the screen", get_viewport().get_visible_rect().encloses(paragon_menu.get_global_rect()))
	while Progression.buy_paragon_rank("start_gold"):
		await get_tree().process_frame
	await get_tree().process_frame
	_check("paragon menu doesn't change size when buying", paragon_menu.size == paragon_size)
	_check("buying stops when out of points", Progression.get_paragon_points() >= 0 && Progression.get_paragon_points() < ParagonBonuses.get_rank_cost(Progression.get_paragon_rank("start_gold")))
	Progression.reset_paragon_ranks()
	_check("reset refunds all points", Progression.get_paragon_points() == 25 && Progression.get_paragon_ranks().is_empty())
	Progression.add_paragon_points(1000)
	while Progression.buy_paragon_rank("food_cap"):
		pass
	_check("ranks stop at max", Progression.get_paragon_rank("food_cap") == ParagonBonuses.get_max_rank("food_cap"))
	var modifier: Modifier = ParagonBonuses.generate_modifier({"damage": 10})
	_check("paragon modifier generated", modifier.get_modification_list().size() == 1)
	Progression.reset_active_profile()

	_print_health_curve()

	_log("UI TEST DONE")
	get_tree().quit()


# Plays a singleplayer infinite mode game at high speed.
# Checks that waves keep being generated past the first
# batch and that the run is recorded on the scoreboard.
# Run with "--lan-test=infinite".
func _run_infinite_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().process_frame

	Progression.reset_active_profile()
	Progression.unlock_wave_count(Constants.WAVE_COUNT_INFINITE)

	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_INFINITE, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 12345, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	var game_client: GameClient = game_scene._game_client
	await game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	_check("game is infinite", Globals.game_is_neverending())

	var player: Player = PlayerManager.get_local_player()
	var team: Team = player.get_team()
	Globals.set_update_ticks_per_physics_tick(20)

#	NOTE: bot doesn't build a defense, so give it lots of
#	lives to keep the game going long enough to test wave
#	generation
	team._lives = 1000000.0
	game_client.add_action(ActionChat.make(ChatCommands.READY[0]))

	var start_time: float = Time.get_ticks_msec() / 1000.0
	while Time.get_ticks_msec() / 1000.0 - start_time < _duration_sec && !team.finished_the_game():
		if !team.get_wave_is_in_progress() && !team.get_start_wave_action_is_on_cooldown():
			game_client.add_action(ActionStartNextWave.make())
		await get_tree().create_timer(0.5).timeout

	var generated_count: int = player._wave_spawner._wave_list.size()
	_log("reached wave %d, generated %d waves, lives %d%%" % [team.get_level(), generated_count, team.get_lives_percent()])
	_check("reached wave 25+", team.get_level() >= 25)
	_check("waves generated beyond first batch", generated_count > Constants.INFINITE_WAVE_GENERATE_AHEAD)
	_check("no final wave in infinite", !team.finished_the_game() || team.get_lives_percent() <= 0)

#	Infinite milestones: wave 160 counts as a win and unlocks,
#	then every 40 waves more
	var milestone_ok: bool = RoguelikeRewards.get_endless_reward(159).is_empty() && !RoguelikeRewards.get_endless_reward(160).is_empty() && RoguelikeRewards.get_endless_reward(180).is_empty() && !RoguelikeRewards.get_endless_reward(200).is_empty() && !RoguelikeRewards.get_endless_reward(400).is_empty()
	_check("endless milestones at 160, then every 40 waves", milestone_ok)
	var auto_waves: Array = team.get_endless_summaries().map(func(summary: Dictionary) -> int: return summary["endless_wave"])
	_check("milestones are granted during the run, with overlapping bonus waves (reached %d: %s)" % [team.get_level(), auto_waves], team.get_level() < 245 || auto_waves == [160, 200, 240])
	if team.get_level() >= 170:
		_check("wave 160 counted as an infinite win", Progression.get_win_count(Constants.WAVE_COUNT_INFINITE) == 1)
	var unlocked_before: int = Progression.get_unlocked_unique_families().size()
	var wins_before: int = Progression.get_win_count(Constants.WAVE_COUNT_INFINITE)
	team._grant_roguelike_rewards(1000)
	var unlocked_after: int = Progression.get_unlocked_unique_families().size()
	_check("a later milestone unlocks more towers (%d -> %d) and is no extra win" % [unlocked_before, unlocked_after], unlocked_after > unlocked_before && Progression.get_win_count(Constants.WAVE_COUNT_INFINITE) == wins_before)
	var over_panel: RunEndPanel = RunEndPanel.make_defeat(RoguelikeRewards.get_defeat_info(player))
	_check("the run over panel shows the unlocks (%d icons)" % over_panel._icon_row.get_child_count(), over_panel._icon_row.get_child_count() > 2 && over_panel._text_label.text.contains("Infinite milestones"))
	game_scene._hud.add_child(over_panel)
	over_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_endless_over.png"))
	over_panel.queue_free()
	_log(RoguelikeRewards.get_endless_overview(6, 200))

	game_scene._finish_run_on_quit()
	var record_list: Array = Progression.get_all_infinite_records()
	_check("infinite run recorded", !record_list.is_empty() && int(record_list[0]["wave"]) == team.get_level())

	game_scene._cleanup_all_objects()
	_log("INFINITE TEST DONE")
	get_tree().quit()


# Moves an item between item stash and a tower with real
# mouse events, both by drag and drop and by clicking. Must
# be run without --headless. Run with "--lan-test=items".
func _run_item_drag_test():
	_screenshot_base = OS.get_user_data_dir().path_join("test_items")
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout

	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.5).timeout

	_log("window on screen %d of %d, main screen is %d" % [get_window().current_screen, DisplayServer.get_screen_count(), DisplayServer.get_primary_screen()])
	var player: Player = PlayerManager.get_local_player()
	var item_stash: ItemContainer = player.get_item_stash()

#	Place a tower in the middle of the player's build area
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower_canvas_pos: Vector2 = position_list[position_list.size() / 2]
	var tower: Tower = _place_tower(1, player, tower_canvas_pos)
	var tower_container: ItemContainer = tower.get_item_container()
	game_scene._camera.position = tower_canvas_pos
#	NOTE: wait for camera smoothing to settle before using
#	screen positions of world objects
	await get_tree().create_timer(1.5).timeout
	await _save_screenshot(_screenshot_base + "_tower_placed.png")

#	A stunned tower shows the stun animation over its head
	tower.add_stun()
	await get_tree().create_timer(0.5).timeout
	var stun_effect: Node2D = game_scene.get_node("World/EffectsContainer").get_effect(tower._stun_effect_id)
	_check("stunned tower shows the stun animation", stun_effect != null && stun_effect.is_visible_in_tree())
	await _save_screenshot(_screenshot_base + "_tower_stunned.png")
	tower.remove_stun()

#	A selected tower shows its attack and aura ranges, and
#	outlines the towers its aura affects
	const WOLVES_DEN_ID: int = 471
#	One build cell over, diagonally, inside the den's aura
	var den_pos: Vector2 = tower_canvas_pos + Vector2(Constants.TILE_SIZE.x / 2, -Constants.TILE_SIZE.y / 2)
	var den: Tower = _place_tower(WOLVES_DEN_ID, player, den_pos)
	await get_tree().create_timer(1.0).timeout
	game_scene._select_unit.set_selected_unit(den)
	await get_tree().create_timer(1.0).timeout
	var shown_ranges: int = den._range_indicator_list.filter(func(r): return r.is_visible_in_tree()).size()
	_check("selected aura tower shows attack and aura ranges (%d shown)" % shown_ranges, shown_ranges >= 2)
	_check("aura outlines the tower it affects", tower._aura_highlight_color.a > 0)
	await _save_screenshot(_screenshot_base + "_aura_selected.png")
	game_scene._select_unit.set_selected_unit(null)
	await get_tree().create_timer(0.3).timeout
	_check("outlines and ranges go away when deselected", tower._aura_highlight_color.a == 0 && den._range_indicator_list.filter(func(r): return r.is_visible_in_tree()).is_empty())
	den.remove_from_game()
	await get_tree().create_timer(0.3).timeout

#	While placing an aura tower, the towers its aura would
#	reach light up
	var tower_preview: TowerPreview = game_scene.get_node("World/TowerPreview")
	tower_preview.set_tower(WOLVES_DEN_ID)
	tower_preview.set_process(false)
	tower_preview.show()
	tower_preview.position = VectorUtils.snap_canvas_pos_to_buildable_pos(den_pos)
	tower_preview._update_aura_highlights()
	await get_tree().create_timer(0.5).timeout
	_check("build preview outlines the tower its aura would reach", tower._aura_highlight_color.a > 0)
	await _save_screenshot(_screenshot_base + "_aura_preview.png")
	tower_preview.position = VectorUtils.snap_canvas_pos_to_buildable_pos(tower_canvas_pos + Vector2(Constants.TILE_SIZE.x * 8, 0))
	tower_preview._update_aura_highlights()
	_check("outline goes away when the preview moves out of range", tower._aura_highlight_color.a == 0)
	tower_preview.position = VectorUtils.snap_canvas_pos_to_buildable_pos(den_pos)
	tower_preview._update_aura_highlights()
	tower_preview.hide()
	_check("outline goes away when building is cancelled", tower._aura_highlight_color.a == 0)
	tower_preview.set_process(true)

#	Attack animation, if this tower has animated art
	if tower._sprite is AnimatedTowerSprite:
		var animated_sprite: AnimatedTowerSprite = tower._sprite
		tower.attack.emit(Event.new(null))
		await get_tree().process_frame
		var shows_attack_frame: bool = animated_sprite.texture == animated_sprite.frames[1]
		await _save_screenshot(_screenshot_base + "_tower_attack.png")
		await get_tree().create_timer(0.6).timeout
		var back_to_idle: bool = animated_sprite.texture == animated_sprite.frames[0]
		_check("tower plays attack animation (%d frames) and returns to idle" % animated_sprite.frames.size(), shows_attack_frame && back_to_idle)

	var regular_type_string: String = ItemType.convert_to_string(ItemType.enm.REGULAR)
	var item_id: int = ItemProperties.get_id_list_by_filter(ItemProperties.CsvProperty.TYPE, regular_type_string)[0]
	var item: Item = Item.make(item_id, player)
	item_stash.add_item(item)

	var hud: HUD = game_scene._hud

#	Tooltips show right away on hover (the gold in the top bar)
	var gold_status: Control = null
	for node in hud.find_children("*", "Control", true, false):
		if node.name.to_lower().contains("gold") && node.is_visible_in_tree() && !node.tooltip_text.is_empty():
			gold_status = node
	_check("tooltip delay is 0", is_zero_approx(ProjectSettings.get_setting("gui/timers/tooltip_delay_sec")))
	if gold_status != null:
		await _send_mouse(_control_center_screen(gold_status), null)
		await get_tree().create_timer(0.1).timeout
		await _save_screenshot(_screenshot_base + "_gold_tooltip.png")

#	Hovering the worker portrait in the shield shows the worker
	var portrait_hover: Control = hud._top_bar.get_node("PortraitHover")
	var worker_name: String = BuilderProperties.get_display_name(player.get_builder().get_id())
	_check("worker portrait tooltip names %s" % worker_name, portrait_hover.tooltip_text.contains(worker_name))
	await _send_mouse(_control_center_screen(portrait_hover), null)
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(_screenshot_base + "_worker_tooltip.png")

#	Losing lives flashes the screen edges red
	var flash: LifeLossFlash = hud.get_node("LifeLossFlash")
	player.get_team().modify_lives(-5)
	await get_tree().process_frame
	_check("losing lives flashes the screen (strength %.2f)" % flash.get_strength(), flash.visible && flash.get_strength() > 0.4)
	await _save_screenshot(_screenshot_base + "_life_flash.png")
	await get_tree().create_timer(1.0).timeout
	_check("the flash fades out", !flash.visible)
	player.get_team().modify_lives(5)

	await _click_control(hud._item_stash_button)
	await get_tree().create_timer(0.3).timeout

	var get_tower_screen_pos: Callable = func() -> Vector2:
		return _canvas_to_screen(get_viewport().get_canvas_transform() * tower_canvas_pos)

#	1. Drag from item stash to tower in the world
	var stash_button: Control = _find_item_button(hud._item_stash_menu, item)
	await _drag(_control_center_screen(stash_button), get_tower_screen_pos.call())
	await get_tree().create_timer(0.5).timeout
	_check("drag item from stash onto tower", tower_container.has(item) && !item_stash.has(item))
	_check("mouse is free after drag", game_scene._mouse_state.get_state() == MouseState.enm.NONE)

#	2. Drag from tower inventory back to an empty stash slot
	game_scene._select_unit.set_selected_unit(tower)
	await get_tree().create_timer(0.5).timeout
	var tower_item_button: Control = _find_item_button(hud._unit_menu, item)
	var empty_slot: Control = _find_empty_slot(hud._item_stash_menu)
	if tower_item_button != null && empty_slot != null:
		await _drag(_control_center_screen(tower_item_button), _control_center_screen(empty_slot))
		await get_tree().create_timer(0.5).timeout
	_check("drag item from tower back to stash", item_stash.has(item) && !tower_container.has(item))

#	3. Drag onto empty ground returns the item
	game_scene._select_unit.set_selected_unit(null)
	await get_tree().create_timer(0.3).timeout
	stash_button = _find_item_button(hud._item_stash_menu, item)
	var empty_ground: Vector2 = _canvas_to_screen(Vector2(get_viewport().get_visible_rect().size.x * 0.15, get_viewport().get_visible_rect().size.y * 0.75))
	await _drag(_control_center_screen(stash_button), empty_ground)
	await get_tree().create_timer(0.5).timeout
	_check("drag onto nothing returns item to stash", item_stash.has(item) && game_scene._mouse_state.get_state() == MouseState.enm.NONE)

#	Left button drag on the map moves the camera, a click
#	still deselects, a drag starting on a tower doesn't move
	game_scene._select_unit.set_selected_unit(tower)
	await get_tree().create_timer(0.3).timeout
	var camera_before: Vector2 = game_scene._camera.get_screen_center_position()
	await _drag(empty_ground, empty_ground + _canvas_to_screen(Vector2(300, 100)) - _canvas_to_screen(Vector2.ZERO))
	await get_tree().create_timer(1.0).timeout
	var camera_moved_by: Vector2 = game_scene._camera.get_screen_center_position() - camera_before
	_check("left drag on map moves the camera (%s)" % camera_moved_by, camera_moved_by.length() > 100)
	_check("left drag keeps the tower selected", game_scene._select_unit.get_selected_unit() == tower)

#	Zoomed out, the map must stay under the mouse: the camera
#	moves the drag distance divided by the zoom
	var camera_controller: CameraController = game_scene._camera_controller
	camera_controller._current_zoom_value = 0.5
	camera_controller.update_zoom()
	await get_tree().create_timer(1.0).timeout
	camera_before = game_scene._camera.get_screen_center_position()
	await _drag(empty_ground, empty_ground + _canvas_to_screen(Vector2(200, 0)) - _canvas_to_screen(Vector2.ZERO))
	await get_tree().create_timer(1.0).timeout
	var zoomed_out_move: Vector2 = game_scene._camera.get_screen_center_position() - camera_before
	var expected_move: float = 200.0 / game_scene._camera.zoom.x
	_check("zoomed out drag moves the camera %.0f, expected %.0f" % [absf(zoomed_out_move.x), expected_move], absf(absf(zoomed_out_move.x) - expected_move) < expected_move * 0.15)
	camera_controller._current_zoom_value = 1.0
	camera_controller.update_zoom()
	game_scene._camera.position = tower_canvas_pos
	await get_tree().create_timer(1.5).timeout
	camera_before = game_scene._camera.get_screen_center_position()
#	NOTE: wait until the tower is hovered, hovering is found by
#	physics picking a few frames after the mouse moves
	await _send_mouse(get_tower_screen_pos.call(), null)
	for i in range(180):
		if game_scene._select_unit.get_hovered_unit() == tower:
			break
		await get_tree().physics_frame
	await _drag(get_tower_screen_pos.call(), get_tower_screen_pos.call() + Vector2(200, 0))
	await get_tree().create_timer(1.0).timeout
	_check("left drag starting on a tower doesn't move the camera", game_scene._camera.get_screen_center_position().distance_to(camera_before) < 5)
	await _mouse_click_at(empty_ground)
	await get_tree().create_timer(0.3).timeout
	_check("left click on map still deselects", game_scene._select_unit.get_selected_unit() == null)
	game_scene._camera.position = tower_canvas_pos
	await get_tree().create_timer(1.5).timeout

#	4. Click on item, then click on tower still works
	stash_button = _find_item_button(hud._item_stash_menu, item)
	await _mouse_click_at(_control_center_screen(stash_button))
	_check("click picks up item", game_scene._mouse_state.get_state() == MouseState.enm.MOVE_ITEM)
#	The cursor shows the item's icon inside its rarity frame
	var cursor_image: Image = game_scene._move_item._get_item_cursor_icon(item).get_image()
#	An empty frame is flat in the middle, an icon has detail
	var center: Vector2i = cursor_image.get_size() / 2
	var luminance_list: Array[float] = []
	for dy in range(-6, 7, 2):
		for dx in range(-6, 7, 2):
			luminance_list.append(cursor_image.get_pixelv(center + Vector2i(dx, dy)).get_luminance())
	var spread: float = luminance_list.max() - luminance_list.min()
	_check("held item cursor shows the item's icon (detail %.2f)" % spread, spread > 0.1)
	cursor_image.save_png(_screenshot_base + "_held_item_cursor.png")
	await _mouse_click_at(get_tower_screen_pos.call())
	await get_tree().create_timer(0.5).timeout
	_check("click on tower drops item into tower", tower_container.has(item))

#	Drag and drop between chosen slots, with the tower's
#	inventory open
	game_scene._select_unit.set_selected_unit(tower)
	await get_tree().create_timer(0.5).timeout
	var stash_menu: ItemStashMenu = hud._item_stash_menu
	var get_stash_slot: Callable = func(index: int) -> Control:
		return stash_menu._background_grid.get_child(index)

#	From the tower's inventory to a chosen stash slot
	var tower_button: Control = _find_item_button(hud._unit_menu, item)
	if tower_button != null:
		await _drag(_control_center_screen(tower_button), _control_center_screen(get_stash_slot.call(14)))
		await get_tree().create_timer(0.5).timeout
	_check("drag item from tower inventory to stash slot 14", item_stash.get_item_at_index(14) == item)

#	Within the stash, to another chosen slot
	stash_button = _find_item_button(stash_menu, item)
	if stash_button != null:
		await _drag(_control_center_screen(stash_button), _control_center_screen(get_stash_slot.call(3)))
		await get_tree().create_timer(0.5).timeout
	_check("drag item within stash to slot 3", item_stash.get_item_at_index(3) == item && item_stash.get_item_at_index(14) == null)

#	From the stash onto the open tower inventory
	stash_button = _find_item_button(stash_menu, item)
	var tower_slot: Control = null
	for panel in hud._unit_menu.find_children("*", "ItemContainerPanel", true, false):
		if panel.is_visible_in_tree():
			tower_slot = panel._item_grid.get_child(2)
	if stash_button != null && tower_slot != null:
		await _drag(_control_center_screen(stash_button), _control_center_screen(tower_slot))
		await get_tree().create_timer(0.5).timeout
	_check("drag item from stash onto open tower inventory (slot found: %s)" % (tower_slot != null), tower_container.has(item))
	_check("mouse is free after inventory drags", game_scene._mouse_state.get_state() == MouseState.enm.NONE)
	await _save_screenshot(_screenshot_base + "_inventory_drag.png")
	game_scene._select_unit.set_selected_unit(null)

#	A full stash grows more rows. Items moved in it must land
#	where they are dropped and nothing else may move.
	var filler_id: int = ItemDropCalc.get_item_list_bounded(Rarity.enm.COMMON, 0, 1000).front()
	while item_stash.get_highest_index() < 70:
		item_stash.add_item(Item.make(filler_id, player))
	await get_tree().create_timer(0.5).timeout
	var layout_before: Array = range(0, 80).map(func(i: int): return item_stash.get_item_at_index(i))
	var moved: Item = item_stash.get_item_at_index(2)
	stash_menu._item_scroll_container.scroll_vertical = 100000
	await get_tree().create_timer(0.3).timeout
	var far_slot: Control = null
	for i in range(item_stash.get_highest_index() + 1, stash_menu._background_grid.get_child_count()):
		var slot: Control = get_stash_slot.call(i)
		if _is_control_on_screen_in(slot, stash_menu._item_scroll_container):
			far_slot = slot
			break
	var far_index: int = far_slot.get_index() if far_slot != null else -1
	var moved_button: Control = _find_item_button(stash_menu, moved)
	_log("stash grown to %d slots, moving item 2 to %d (button on screen: %s)" % [stash_menu._background_grid.get_child_count(), far_index, moved_button != null and _is_control_on_screen_in(moved_button, stash_menu._item_scroll_container)])
	stash_menu._item_scroll_container.scroll_vertical = 0
	await get_tree().create_timer(0.3).timeout
	moved_button = _find_item_button(stash_menu, moved)
	await _mouse_click_at(_control_center_screen(moved_button))
	await get_tree().create_timer(0.2).timeout
	stash_menu._item_scroll_container.scroll_vertical = 100000
	await get_tree().create_timer(0.3).timeout
	if far_slot != null:
		await _mouse_click_at(_control_center_screen(far_slot))
	await get_tree().create_timer(0.5).timeout
	var layout_after: Array = range(0, 80).map(func(i: int): return item_stash.get_item_at_index(i))
	var others_kept: bool = true
	for i in range(0, 80):
		if i != 2 && i != far_index && layout_before[i] != layout_after[i]:
			others_kept = false
	_check("in a grown stash an item moves to the clicked slot %d (now at %d)" % [far_index, item_stash.get_item_index(moved)], far_index != -1 && item_stash.get_item_index(moved) == far_index)
	_check("moving an item in a grown stash leaves the other items in place", others_kept)
	await _save_screenshot(_screenshot_base + "_grown_stash.png")

#	And dragged, while the stash is scrolled down
	layout_before = range(0, 80).map(func(i: int): return item_stash.get_item_at_index(i))
	var drag_target: int = far_index + 2
	moved_button = _find_item_button(stash_menu, moved)
	if moved_button != null && drag_target < stash_menu._background_grid.get_child_count():
		await _drag(_control_center_screen(moved_button), _control_center_screen(get_stash_slot.call(drag_target)))
		await get_tree().create_timer(0.5).timeout
	layout_after = range(0, 80).map(func(i: int): return item_stash.get_item_at_index(i))
	others_kept = true
	for i in range(0, 80):
		if i != far_index && i != drag_target && layout_before[i] != layout_after[i]:
			others_kept = false
	_check("dragging in a scrolled grown stash moves only that item (to %d, now at %d)" % [drag_target, item_stash.get_item_index(moved)], others_kept && item_stash.get_item_index(moved) == drag_target)
	stash_menu._item_scroll_container.scroll_vertical = 0

#	5. Drag a tower from the tower stash into the world
	player.add_gold(100000)
	player.add_tomes(1000)
#	Towers in the stash are locked until their element is
#	researched, so research a few levels like a player would
	for i in range(0, 3):
		game_scene._game_client.add_action(ActionResearchElement.make(Element.enm.ICE))
		await get_tree().create_timer(0.3).timeout
	await _click_control(hud._tower_stash_button)
	await get_tree().create_timer(0.5).timeout
	var tower_stash_button: Control = null
	for node in hud._tower_stash_menu.find_children("*", "TowerButton", true, false):
		if node.is_visible_in_tree() && !node.disabled && tower_stash_button == null:
			tower_stash_button = node
	var build_canvas_pos: Vector2 = position_list[0]
	var get_build_screen_pos: Callable = func() -> Vector2:
		return _canvas_to_screen(get_viewport().get_canvas_transform() * build_canvas_pos)
	game_scene._camera.position = build_canvas_pos
	await get_tree().create_timer(1.5).timeout

	var tower_count_before: int = Utils.get_tower_list().size()
	if tower_stash_button != null:
		await _drag(_control_center_screen(tower_stash_button), get_build_screen_pos.call())
		await get_tree().create_timer(1.0).timeout
	var built_tower: Tower = Utils.get_tower_at_canvas_pos(build_canvas_pos)
	_check("drag tower from stash into world builds it", built_tower != null && Utils.get_tower_list().size() == tower_count_before + 1)
	_check("not building anymore after drag", game_scene._mouse_state.get_state() == MouseState.enm.NONE)

#	6. Dragging a tower onto a menu doesn't build anything
	var tower_count_after_build: int = Utils.get_tower_list().size()
	if tower_stash_button != null:
		await _drag(_control_center_screen(tower_stash_button), _control_center_screen(hud._tower_stash_menu) + Vector2(0, 40))
		await get_tree().create_timer(1.0).timeout
	_check("drag tower onto menu builds nothing", Utils.get_tower_list().size() == tower_count_after_build && game_scene._mouse_state.get_state() == MouseState.enm.NONE)

#	Upgrade button highlight
	await _click_control(hud._tower_stash_button)
	if built_tower != null:
		game_scene._select_unit.set_selected_unit(built_tower)
		await get_tree().create_timer(0.5).timeout
		var upgrade_button: Button = hud._unit_menu._upgrade_button
		var upgrade_id: int = TowerProperties.get_upgrade_id_for_tower(built_tower.get_id())
		var can_upgrade: bool = upgrade_id != -1 && TowerProperties.requirements_are_satisfied(upgrade_id, player)
		var is_highlighted: bool = upgrade_button.modulate != Color.WHITE
		_check("upgrade button highlighted when upgrade is possible (%s)" % can_upgrade, is_highlighted == can_upgrade)

#		Research more and skip ahead to a later wave so the
#		upgrade becomes possible. Upgrades also require a wave
#		level.
		player.get_team()._level = 60
		var element: Element.enm = TowerProperties.get_element(built_tower.get_id())
		for i in range(0, 12):
			game_scene._game_client.add_action(ActionResearchElement.make(element))
			await get_tree().create_timer(0.2).timeout
		await get_tree().create_timer(0.5).timeout
		can_upgrade = upgrade_id != -1 && TowerProperties.requirements_are_satisfied(upgrade_id, player)
		is_highlighted = upgrade_button.modulate != Color.WHITE
		_check("upgrade button is green when upgrade is possible (%s)" % can_upgrade, can_upgrade && is_highlighted)
		await _save_screenshot(_screenshot_base + "_tower_panel.png")
#		The stats box's side tabs: Dmg, Oils and Auto
		var mini_details: TowerMiniDetails = game_scene._hud._unit_menu._tower_mini_details
		_check("tower stats have 3 side tabs", mini_details._side_tab_buttons.size() == 3 && !mini_details.tabs_visible)
		var unit_menu: Control = game_scene._hud._unit_menu
		var tab_column: Control = mini_details._side_tab_buttons[0].get_parent()
		var last_tab: Control = mini_details._side_tab_buttons[-1]
		var tabs_rect: Rect2 = Rect2(mini_details._side_tab_buttons[0].get_global_rect().position, last_tab.get_global_rect().end - mini_details._side_tab_buttons[0].get_global_rect().position)
		var box_rect: Rect2 = mini_details.get_global_rect()
		_check("side tabs line up with the stats box (tabs %s, box %s, column %s)" % [tabs_rect, box_rect, tab_column.get_global_rect()], absf(tabs_rect.position.y - box_rect.position.y) <= 1 && absf(tabs_rect.end.y - box_rect.end.y) <= 1)
		var abilities_panel: Control = unit_menu._ability_grid.get_parent().get_parent()
		var grid_rect: Rect2 = (unit_menu._ability_grid.get_child(0) as Control).get_global_rect()
		var abilities_rect: Rect2 = abilities_panel.get_global_rect()
		var space_over: float = grid_rect.position.y - abilities_rect.position.y
		var space_under: float = abilities_rect.end.y - grid_rect.end.y
		_check("abilities have even space over and under (%d, %d)" % [space_over, space_under], absf(space_over - space_under) <= 4)
		var items_rect: Rect2 = unit_menu._tower_inventory_outer_panel.get_global_rect()
		_log("boxes: abilities %s, items %s, stats %s, tabs %s" % [abilities_rect, items_rect, box_rect, tabs_rect])
		var main_rect: Rect2 = (unit_menu.get_node("HBoxContainer/VBoxContainer/MarginContainer2/HBoxContainer/PanelContainer") as Control).get_global_rect()
		_check("stats box lines up with the main panel (main %s, stats %s)" % [main_rect, box_rect], absf(main_rect.position.y - box_rect.position.y) <= 1 && absf(main_rect.end.y - box_rect.end.y) <= 1)
		var box_size: Vector2 = mini_details.get_parent().size
		var menu_size: Vector2 = unit_menu.size
		for tab in [1, 2]:
			await _click_control(mini_details._side_tab_buttons[tab])
			await get_tree().create_timer(0.3).timeout
			_check("side tab %d opens its tab" % tab, mini_details.current_tab == tab)
			_check("side tab %d keeps the box size (%s -> %s, menu %s -> %s)" % [tab, box_size, mini_details.get_parent().size, menu_size, unit_menu.size], mini_details.get_parent().size == box_size && unit_menu.size == menu_size)
			await _save_screenshot(_screenshot_base + "_tower_panel_tab%d.png" % tab)
		await _click_control(mini_details._side_tab_buttons[0])

#	Defeat screen
	player.get_team()._do_game_lose()
	await get_tree().create_timer(0.5).timeout
	var defeat_panel: RunEndPanel = _find_node_of_type(get_tree().root, RunEndPanel)
	_check("defeat screen shown", defeat_panel != null && defeat_panel._text_label.text.contains("portal fell"))
	_check("defeat screen is centered", defeat_panel != null && _is_centered(defeat_panel))
	await _save_screenshot(_screenshot_base + "_defeat.png")

	game_scene._cleanup_all_objects()
	_log("ITEM TEST DONE")
	get_tree().quit()


func _find_item_button(root: Node, item: Item) -> Control:
	for node in root.find_children("*", "ItemButton", true, false):
		if node.is_visible_in_tree() && node.get_item() == item:
			return node

	return null


func _find_empty_slot(root: Node) -> Control:
	for node in root.find_children("*", "EmptyUnitButton", true, false):
		if node.is_visible_in_tree():
			return node

	return null


func _control_center_screen(control: Control) -> Vector2:
	return _canvas_to_screen(control.get_global_transform_with_canvas() * (control.size / 2))


func _canvas_to_screen(viewport_pos: Vector2) -> Vector2:
	return get_viewport().get_screen_transform() * viewport_pos


func _send_mouse(pos: Vector2, button_pressed: Variant):
	var event: InputEvent
	if button_pressed == null:
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) else 0
		event = motion
	else:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = button_pressed
		event = click
	event.position = pos
	event.global_position = pos
	Input.parse_input_event(event)
	await get_tree().process_frame
	await get_tree().process_frame


# Press at from, move in steps to to, release at to
func _drag(from: Vector2, to: Vector2):
	await _send_mouse(from, null)
	await _send_mouse(from, true)
	for i in range(1, 6):
		await _send_mouse(from.lerp(to, i / 5.0), null)
	await _send_mouse(to, false)


func _mouse_click_at(pos: Vector2):
	await _send_mouse(pos, null)
#	NOTE: hovering over units is detected by physics areas,
#	which update on physics frames, so wait for those before
#	clicking
	await get_tree().physics_frame
	await get_tree().physics_frame
	await _send_mouse(pos, true)
	await _send_mouse(pos, false)
	await get_tree().create_timer(0.2).timeout


# Switches between display modes and checks that the window
# fits the screen. Must be run without --headless. Run with
# "--lan-test=display".
func _run_display_test():
	await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout

#	Windowed size for common screens: 16:9 and inside 80%
	var screen_list: Array[Vector2i] = [Vector2i(1366, 728), Vector2i(1920, 1040), Vector2i(2560, 1400), Vector2i(3840, 2120), Vector2i(3440, 1400), Vector2i(1280, 680)]
	for available in screen_list:
		var window_size: Vector2i = Settings.get_windowed_size(available)
		var fits: bool = window_size.x <= available.x && window_size.y <= available.y
		var is_16_9: bool = absf(float(window_size.x) / window_size.y - 16.0 / 9.0) < 0.01
		_check("windowed size for screen %s is %s (fits, 16:9)" % [available, window_size], fits && is_16_9)

	var window: Window = get_window()
	var screen: int = window.current_screen
	var usable_rect: Rect2i = DisplayServer.screen_get_usable_rect(screen)
	var screen_rect: Rect2i = Rect2i(DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen))
	_log("screen %d: size %s, usable %s" % [screen, screen_rect, usable_rect])

#	Switch through all modes like the settings menu does,
#	including going from fullscreen straight to borderless
	var mode_order: Array[DisplayMode.enm] = [DisplayMode.enm.FULLSCREEN, DisplayMode.enm.BORDERLESS, DisplayMode.enm.WINDOWED, DisplayMode.enm.FULLSCREEN, DisplayMode.enm.WINDOWED, DisplayMode.enm.BORDERLESS, DisplayMode.enm.WINDOWED]
	for display_mode in mode_order:
		Settings.set_setting(Settings.DISPLAY_MODE, display_mode)
		Settings.flush()
		await get_tree().create_timer(1.0).timeout

		var window_rect: Rect2i = Rect2i(window.position, window.size)
		var mode_name: String = DisplayMode.enm.keys()[display_mode]
		_log("%s: window mode %d borderless %s rect %s" % [mode_name, window.mode, window.borderless, window_rect])

		match display_mode:
			DisplayMode.enm.FULLSCREEN:
				_check("fullscreen is exclusive fullscreen", window.mode == Window.MODE_EXCLUSIVE_FULLSCREEN)
			DisplayMode.enm.BORDERLESS:
				_check("borderless covers the whole screen", window.mode == Window.MODE_WINDOWED && window.borderless && window_rect.encloses(screen_rect))
			DisplayMode.enm.WINDOWED:
				var inside: bool = usable_rect.encloses(window_rect)
				_check("windowed fits inside the screen with a border", window.mode == Window.MODE_WINDOWED && !window.borderless && inside && window.size.x < usable_rect.size.x)

#	Changing another setting must not reset the window size
	window.size = Vector2i(1200, 700)
	await get_tree().create_timer(0.5).timeout
	Settings.set_setting(Settings.ENABLE_SFX, false)
	Settings.flush()
	await get_tree().create_timer(0.5).timeout
	_check("saving other settings keeps the window size", window.size == Vector2i(1200, 700))

#	NOTE: put the test settings back, other tests click and drag
#	with the real mouse and expect the fullscreen window
	Settings.set_setting(Settings.ENABLE_SFX, true)
	Settings.set_setting(Settings.DISPLAY_MODE, DisplayMode.enm.FULLSCREEN)
	Settings.flush()

	_log("DISPLAY TEST DONE")
	get_tree().quit()


# Starts a singleplayer game and saves screenshots of the
# HUD. Must be run without --headless. Run with
# "--lan-test=screenshot --lan-test-screenshot-path=<path>".
# Pictures of every title screen menu with example progress, for
# working on how they look. Run with "--lan-test=titles", the
# pictures are saved as title_XX_name.png in the user folder.
# "--lan-test-size=0" or 2 is the Small or Large interface.
var _title_shot_index: int = 0

func _title_shot(shot_name: String):
	await get_tree().create_timer(0.45).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("title_%02d_%s.png" % [_title_shot_index, shot_name]))
	_title_shot_index += 1


func _run_title_pictures():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	Progression.reset_active_profile()
	SavedRun.delete()
	Settings.set_setting(Settings.INTERFACE_SIZE, int(_parse_user_args().get("lan-test-size", "1")))
	Settings.flush()
	await get_tree().create_timer(1.2).timeout
	await _title_shot("main_new_player")
	for tab in [TitleScreen.Tab.SCOREBOARD, TitleScreen.Tab.PROFILE]:
		title_screen.switch_to_tab(tab)
		await _title_shot("new_player_%s" % TitleScreen.Tab.keys()[tab].to_lower())
	title_screen.switch_to_tab(TitleScreen.Tab.MAIN)

#	A profile that has played for a while
	Progression.add_paragon_points(30)
	for i in range(0, 8):
		Progression.buy_paragon_rank("damage")
	Progression.buy_paragon_rank("start_gold")
	for i in range(0, 3):
		Progression.add_win(Constants.WAVE_COUNT_TRIAL, Difficulty.enm.EASY, 1)
	Progression.add_win(Constants.WAVE_COUNT_TRIAL, Difficulty.enm.HARD, 5)
	Progression.unlock_family(372)
	Progression.unlock_next_heroes(9)
	Progression.set_selected_builder(5)
	for wave_count in Constants.WAVE_COUNT_LIST:
		Progression.unlock_wave_count(wave_count)
	for i in range(0, 5):
		Progression.unlock_map_after(i)
	for i in range(0, 6):
		Progression.add_infinite_record({"wave": 412 - i * 37, "score": 1845220 - i * 211000, "builder": BuilderProperties.get_display_name(i + 1), "difficulty": "medium", "game_mode": "random_with_upgrades", "player_count": 1 + i % 2, "date": "2026-12-%02d" % (22 - i)})
	Progression.set_last_unlocks_text("[color=GOLD]Last unlocks[/color]\nNew workers unlocked:\n    %s\nNew map unlocked: Crooked Stair" % BuilderProperties.get_display_name(9))
	var save_file: FileAccess = FileAccess.open(SavedRun._get_path(), FileAccess.WRITE)
	save_file.store_string(JSON.stringify({"version": SavedRun.VERSION, "profile": Progression.get_active_profile_name(), "wave_count": 120, "finished_level": 46, "builder_id": 5, "difficulty": "medium", "game_mode": "random_with_upgrades", "roguelike_mode": true, "map_index": 3, "element_levels": {"0": 4, "2": 7, "5": 2}, "lives": 83.5, "towers": range(0, 21)}))
	save_file.close()
	Progression.changed.emit()
	await _title_shot("main")
#	How buttons look under the mouse and held down
	var main_menu: MainMenu = title_screen._main_menu
	for hovered in [main_menu.continue_button, main_menu.start_button, main_menu.patch_notes_button]:
		await _hover_control(hovered)
		await _title_shot("main_hover")
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.position = get_viewport().get_screen_transform() * main_menu.start_button.get_global_rect().get_center()
	press.global_position = press.position
	press.pressed = true
	Input.parse_input_event(press)
	await _title_shot("main_pressed")
#	NOTE: let go outside the button, so it isn't clicked
	var release: InputEventMouseButton = press.duplicate()
	release.pressed = false
	release.position = Vector2(2, 2)
	release.global_position = release.position
	Input.parse_input_event(release)

	var tab_list: Array = [TitleScreen.Tab.CONTINUE_RUN, TitleScreen.Tab.WORKERS, TitleScreen.Tab.PARAGON, TitleScreen.Tab.SCOREBOARD, TitleScreen.Tab.PROFILE, TitleScreen.Tab.SETTINGS, TitleScreen.Tab.CREDITS, TitleScreen.Tab.PATCH_NOTES, TitleScreen.Tab.LAN_CONNECT_MENU, TitleScreen.Tab.ENCYCLOPEDIA, TitleScreen.Tab.CONFIGURE_SINGLEPLAYER]
	for tab in tab_list:
		title_screen.switch_to_tab(tab)
		await _title_shot(TitleScreen.Tab.keys()[tab].to_lower())
#	The run setup is still open: its popups
	var setup_menu: ConfigureSinglePlayerMenu = _find_node_of_type(title_screen, ConfigureSinglePlayerMenu)
	setup_menu._map_picker._open_popup()
	await _title_shot("map_picker")
	setup_menu._map_picker._popup.hide()
	setup_menu._worker_button._open_picker()
	await _title_shot("worker_picker")
	setup_menu._worker_button._browser.inspect(9)
	await _hover_control(setup_menu._worker_button._picker_select_button)
	await _title_shot("worker_picker_other")
	setup_menu._worker_button._picker.hide()
	setup_menu._on_start_button_pressed()
	await _title_shot("confirm")
	var popup: ConfirmPopup = _find_node_of_type(get_tree().root, ConfirmPopup)
	if popup != null:
		popup._close()

	title_screen.switch_to_tab(TitleScreen.Tab.LAN_LOBBY)
	var lobby_menu: LanLobbyMenu = _find_node_of_type(title_screen, LanLobbyMenu)
	lobby_menu.set_editable(true)
	lobby_menu.set_player_list([Settings.get_setting(Settings.PLAYER_NAME), "Rasmus"] as Array[String])
	lobby_menu.display_match_config(MatchConfig.new(GameMode.enm.RANDOM_WITH_UPGRADES, Difficulty.enm.EASY, Constants.WAVE_COUNT_TRIAL, TeamMode.enm.TWO_PLAYERS_PER_TEAM, MatchConfig.SHARE_TOWERS | MatchConfig.SHARE_ITEMS))
	lobby_menu.set_host_address_visible(true)
	lobby_menu.set_host_address("192.168.1.20")
	await _title_shot("lobby")

	SavedRun.delete()
	_check("%d pictures of the title screen" % _title_shot_index, _title_shot_index == 24)
	get_tree().quit()


func _run_screenshot(path: String):
	_screenshot_base = path.get_basename()
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(path.get_basename() + "_title.png")

#	Some example progress so menus have content
	Progression.reset_active_profile()
	Progression.add_paragon_points(30)
	for i in range(0, 12):
		Progression.buy_paragon_rank("damage")
	Progression.buy_paragon_rank("start_gold")
	Progression.add_win(Constants.WAVE_COUNT_TRIAL, Difficulty.enm.EASY, 1)
	Progression.add_win(Constants.WAVE_COUNT_TRIAL, Difficulty.enm.HARD, 5)
	Progression.unlock_family(372)
	Progression.unlock_next_heroes(4)
	Progression.set_selected_builder(5)

	for tab in [TitleScreen.Tab.PROFILE, TitleScreen.Tab.PARAGON, TitleScreen.Tab.SETTINGS, TitleScreen.Tab.CREDITS]:
		title_screen.switch_to_tab(tab)
		await get_tree().create_timer(0.5).timeout
		await _save_screenshot(path.get_basename() + "_%s.png" % TitleScreen.Tab.keys()[tab].to_lower())

	title_screen.switch_to_tab(TitleScreen.Tab.CONFIGURE_SINGLEPLAYER)
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(path.get_basename() + "_singleplayer.png")

#	LAN lobby, as the host: everything on one page. Co-op with
#	two Play together options on
	title_screen.switch_to_tab(TitleScreen.Tab.LAN_LOBBY)
	var lobby_menu: LanLobbyMenu = _find_node_of_type(title_screen, LanLobbyMenu)
	lobby_menu.set_editable(true)
	lobby_menu.set_player_list([Settings.get_setting(Settings.PLAYER_NAME), "Rasmus"] as Array[String])
	var lobby_config: MatchConfig = MatchConfig.new(GameMode.enm.BUILD, Difficulty.enm.EASY, Constants.WAVE_COUNT_TRIAL, TeamMode.enm.TWO_PLAYERS_PER_TEAM, MatchConfig.SHARE_TOWERS | MatchConfig.SHARE_ITEMS)
	lobby_menu.display_match_config(lobby_config)
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(path.get_basename() + "_lobby.png")
	_check("lobby keeps the chosen sharing", lobby_menu.get_match_config().get_share_flags() == MatchConfig.SHARE_TOWERS | MatchConfig.SHARE_ITEMS)

	var sent_config: MatchConfig = MatchConfig.new(GameMode.enm.BUILD, Difficulty.enm.HARD, 120, TeamMode.enm.TWO_PLAYERS_PER_TEAM, MatchConfig.SHARE_BUILD)
	sent_config.set_map_index(4)
	sent_config.set_roguelike_mode(true)
	var received_config: MatchConfig = MatchConfig.convert_from_bytes(sent_config.convert_to_bytes())
	_check("match config keeps map and roguelike mode over LAN", received_config.get_map_index() == 4 && received_config.get_roguelike_mode())

#	Build together map picker: 6 maps unlocked here, the
#	teammate has 5
	Progression._get_active()[Progression.KEY_UNLOCKED_MAP_COUNT] = 6
	var build_config: MatchConfig = MatchConfig.new(GameMode.enm.BUILD, Difficulty.enm.EASY, Constants.WAVE_COUNT_TRIAL, TeamMode.enm.TWO_PLAYERS_PER_TEAM, MatchConfig.SHARE_BUILD | MatchConfig.SHARE_ITEMS)
	build_config.set_map_index(2)
	lobby_menu.display_match_config(build_config)
	lobby_menu.set_team_map_unlocks(5, {5: "Rasmus", 6: "Rasmus"})
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(path.get_basename() + "_lobby_map.png")
	lobby_menu._map_picker._open_popup()
	await get_tree().create_timer(0.8).timeout
	await _save_screenshot(path.get_basename() + "_map_picker.png")
	lobby_menu._map_picker._popup.hide()
	Progression.reset_active_profile()

	var worker_button: SelectedWorkerButton = _find_node_of_type(title_screen._configure_singleplayer_menu, SelectedWorkerButton)
	worker_button._open_picker()
	await get_tree().create_timer(0.5).timeout
	var picker_size: Vector2 = worker_button._picker.size
	var picker_size_stable: bool = true
	for builder_id in Progression.get_hero_line():
		worker_button._browser.show_info(builder_id)
		await get_tree().process_frame
		if worker_button._picker.size != picker_size:
			picker_size_stable = false
	_check("worker picker doesn't change size on hover", picker_size_stable)
#	Clicking a worker shows it, hovering others changes nothing,
#	Select picks it
	Progression.unlock_next_heroes(5)
	worker_button._update_state()
	worker_button._browser.button_map[3].pressed.emit()
	await get_tree().process_frame
	var shows_clicked: bool = worker_button._browser._name_label.text.contains(BuilderProperties.get_display_name(3))
	var locked_id: int = Progression.get_hero_line().back()
	worker_button._browser.button_map[locked_id].mouse_entered.emit()
	await get_tree().process_frame
	var still_shows: bool = worker_button._browser._name_label.text.contains(BuilderProperties.get_display_name(3))
	_check("clicking a worker shows it, hovering a locked one changes nothing", shows_clicked && still_shows && worker_button._browser.inspect_frame_map[3].visible)
	await _save_screenshot(path.get_basename() + "_worker_picker.png")
	_check("selected worker not picked before Select", Progression.get_selected_builder() != 3)
	worker_button._picker_select_button.pressed.emit()
	_check("Select picks the shown worker", Progression.get_selected_builder() == 3 && !worker_button._picker.visible)

	Progression.reset_active_profile()

#	Choose a worker other than the default through the picker,
#	like a player would
	const NAGA_ID: int = 17
	Progression.unlock_next_heroes(NAGA_ID - 1)
	worker_button._browser.inspect(NAGA_ID)
	worker_button._on_picker_select_pressed()
	var naga_portrait_path: String = BuilderProperties.get_icon_path(NAGA_ID)

	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	var first_frame_bar: TopBar = _find_node_of_type(game_scene, TopBar)
	_check("shield shows chosen worker on first frame (no griffin)", first_frame_bar._portrait != null && first_frame_bar._portrait.resource_path == naga_portrait_path)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(2.0).timeout
	await _save_screenshot(path)
	_check("player plays the chosen worker", PlayerManager.get_local_player().get_builder().get_id() == NAGA_ID)
	_check("shield shows chosen worker after game start", first_frame_bar._portrait.resource_path == naga_portrait_path)

	await _test_top_bar_clicks(game_scene)
	await _test_game_menu_buttons(game_scene)
	await _test_tab_cycles_status(game_scene)
	var wave_button: BaseButton = _find_node_of_type(game_scene, TopBar)._status_button_group.get_buttons()[0]
	wave_button.button_pressed = true
	await get_tree().create_timer(0.5).timeout
	_test_wave_table_tooltips(game_scene, "before start")
	await _send_mouse(_canvas_to_screen(_wave_tooltip_spot), null)
	await get_tree().create_timer(1.0).timeout
	await _save_screenshot(_screenshot_base + "_wave_tooltip.png")
#	Again after the game started, the table is rebuilt then
	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	await get_tree().create_timer(3.0).timeout
	_test_wave_table_tooltips(game_scene, "after start")
	var size_cell: Vector2 = game_scene._hud._top_left_menu._wave_status._label.get_global_transform_with_canvas() * Vector2(80, 50)
	await _send_mouse(_canvas_to_screen(size_cell), null)
	await get_tree().create_timer(1.0).timeout
	await _save_screenshot(_screenshot_base + "_wave_tooltip_started.png")
	var tooltip_windows: Array = game_scene._hud._top_left_menu._wave_status._label.find_children("*", "PopupPanel", true, false).filter(func(w): return w.visible)
	_check("no tooltip on the wave table's size column", tooltip_windows.is_empty())
	wave_button.button_pressed = false

	var top_bar: TopBar = _find_node_of_type(game_scene, TopBar)
	if top_bar != null:
		var status_buttons: Array[BaseButton] = top_bar._status_button_group.get_buttons()
		var top_left_menu: TopLeftMenu = game_scene._hud._top_left_menu

		status_buttons[1].button_pressed = true
		await get_tree().create_timer(0.3).timeout
		_check("game button opens game status", top_left_menu.visible && top_left_menu.get_node("TabContainer").current_tab == 1)
		await _save_screenshot(path.get_basename() + "_game_tab.png")

		status_buttons[1].button_pressed = false
		await get_tree().create_timer(0.3).timeout
		_check("clicking game button again closes the menu", !top_left_menu.visible)
		await _save_screenshot(path.get_basename() + "_closed.png")

		game_scene._hud._tower_stash_button.button_pressed = true
		await get_tree().create_timer(0.3).timeout
		await _save_screenshot(path.get_basename() + "_towers.png")

#	Victory screen
	PlayerManager.get_local_player().get_team()._do_game_win()
	await get_tree().create_timer(1.0).timeout
	_check("victory screen shown", _find_node_of_type(get_tree().root, RunEndPanel) != null)
	var victory_panel: RunEndPanel = _find_node_of_type(get_tree().root, RunEndPanel)
	_check("victory screen is centered", victory_panel != null && _is_centered(victory_panel))
	await _save_screenshot(path.get_basename() + "_victory.png")

	game_scene._cleanup_all_objects()
	get_tree().quit()


# Right-clicking a creep shows the bouncing arrow over its head.
# Run with "--lan-test=target_arrow".
func _run_target_arrow_test():
	_screenshot_base = OS.get_user_data_dir().path_join("test_target_arrow")
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	game_scene._game_client.add_action(ActionChat.make(ChatCommands.READY[0]))

	var creep: Creep = null
	for i in range(40):
		await get_tree().create_timer(0.5).timeout
		var creep_list: Array = Utils.get_creep_list()
		if !creep_list.is_empty():
			creep = creep_list[0]
			break
	_check("a creep spawned", creep != null)
	if creep == null:
		get_tree().quit()
		return

	game_scene._camera.position = creep.get_visual_position()
	await get_tree().create_timer(2.0).timeout
#	NOTE: the creep keeps walking, so the mouse follows it
	var creep_screen: Vector2
	for i in range(60):
		creep_screen = _canvas_to_screen(get_viewport().get_canvas_transform() * (creep.get_visual_position() - Vector2(0, 30)))
		await _send_mouse(creep_screen, null)
		await get_tree().physics_frame
		if game_scene._select_unit.get_hovered_unit() == creep:
			break
	_check("creep is hovered under the mouse", game_scene._select_unit.get_hovered_unit() == creep)

#	NOTE: press and release in the same frame, before the creep
#	walks out from under the mouse
	for pressed in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_RIGHT
		click.pressed = pressed
		click.position = creep_screen
		click.global_position = creep_screen
		Input.parse_input_event(click)
	Input.flush_buffered_events()
	await get_tree().create_timer(0.5).timeout

	var player: Player = PlayerManager.get_local_player()
	var arrow: Node2D = game_scene.get_node("World/EffectsContainer").get_effect(player._focus_target_effect_id)
	_check("right-click shows the target arrow", arrow != null && arrow.is_visible_in_tree())
	if arrow != null:
		_log("arrow global pos %s creep pos %s offset %s scale %s parent %s" % [arrow.global_position, creep.get_visual_position(), arrow.offset, arrow.global_scale, arrow.get_parent().get_path()])
	await _save_screenshot(_screenshot_base + ".png")

#	Firestorm Cell's explosion on the creep is colored like fire
	var effect: int = Effect.create_scaled("res://src/effects/doom_death.tscn", Vector3(creep.get_x(), creep.get_y(), 0), 0, 0.8)
	Effect.set_z_index(effect, Effect.Z_INDEX_BELOW_CREEPS)
	var effect_node: Node2D = game_scene.get_node("World/EffectsContainer").get_effect(effect)
	_check("firestorm explosion shows, tinted orange", effect_node.is_visible_in_tree() && effect_node.modulate.r > effect_node.modulate.b + 0.3)
	await get_tree().create_timer(0.2).timeout
	await _save_screenshot(_screenshot_base + "_firestorm.png")

	game_scene._cleanup_all_objects()
	_log("TARGET ARROW TEST DONE")
	get_tree().quit()


# Hovers every ability, aura and autocast button of every tower
# family's first tier and checks that a tooltip with text shows.
# Run with "--lan-test=ability_tooltips".
func _run_ability_tooltip_test():
	_screenshot_base = OS.get_user_data_dir().path_join("test_ability_tooltips")
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var unit_menu: UnitMenu = game_scene._hud._unit_menu
	var tooltip: ButtonTooltip = game_scene._hud._button_tooltip_bottom
	var shown_families: Array = []
	var checked: int = 0
	var empty_list: Array = []
	var shot_unique_icons: bool = false
	for tower_id in TowerProperties.get_tower_id_list():
		var family: int = TowerProperties.get_family(tower_id)
		if shown_families.has(family):
			continue
		shown_families.append(family)
		var tower: Tower = _place_tower(tower_id, player, position_list[0])
		await get_tree().process_frame
		game_scene._select_unit.set_selected_unit(tower)
		await get_tree().process_frame
		for button in unit_menu._ability_grid.get_children():
			if !(button is AbilityButton || button is AutocastButton):
				continue
			button.mouse_entered.emit()
			await get_tree().process_frame
			checked += 1
			var text: String = tooltip._label.get_parsed_text().strip_edges() if tooltip.visible else ""
			if text.is_empty():
				empty_list.append("%s: %s" % [TowerProperties.get_display_name(tower_id), button.get_class()])
				if empty_list.size() == 1:
					await _save_screenshot(_screenshot_base + "_first_empty.png")
#			One screenshot of a tower with unique ability icons
			if !shot_unique_icons && button is AbilityButton && button._icon_path.contains("ability_unique"):
				shot_unique_icons = true
				await get_tree().create_timer(0.3).timeout
				await _save_screenshot(_screenshot_base + "_unique_icon.png")
			button.mouse_exited.emit()
		game_scene._select_unit.set_selected_unit(null)
		tower.remove_from_game()
		await get_tree().process_frame

#	Every tower's abilities fit in one row, and the tower panel
#	has the same size for every tower
	var most_buttons: int = 0
	var most_buttons_tower: String = ""
	var panel_sizes: Dictionary = {}
	var row_overflow: Array = []
	for tower_id in TowerProperties.get_tower_id_list():
		var tower: Tower = _place_tower(tower_id, player, position_list[0])
		await get_tree().process_frame
		game_scene._select_unit.set_selected_unit(tower)
		await get_tree().process_frame
		await get_tree().process_frame
		var button_count: int = unit_menu._ability_grid.get_children().filter(func(b): return b is AbilityButton || b is AutocastButton).size()
		if button_count > most_buttons:
			most_buttons = button_count
			most_buttons_tower = TowerProperties.get_display_name(tower_id)
		if unit_menu._ability_grid.get_child_count() > unit_menu._ability_grid.columns:
			row_overflow.append(TowerProperties.get_display_name(tower_id))
#		The main panel and the stats box beside it
		var main_panel: Control = unit_menu.get_node("HBoxContainer/VBoxContainer/MarginContainer2/HBoxContainer/PanelContainer")
		var panel_size: String = "%s %s" % [main_panel.size, unit_menu._tower_mini_details.size]
		if !panel_sizes.has(panel_size):
			panel_sizes[panel_size] = []
		panel_sizes[panel_size].append(TowerProperties.get_display_name(tower_id))
		game_scene._select_unit.set_selected_unit(null)
		tower.remove_from_game()
		await get_tree().process_frame
	_log("most ability buttons: %d (%s), row has %d" % [most_buttons, most_buttons_tower, unit_menu._ability_grid.columns])
	_check("every tower's abilities fit in one row (%s)" % ", ".join(row_overflow.slice(0, 5)), row_overflow.is_empty())
	var size_text: Array = panel_sizes.keys().map(func(k): return "%s: %d towers, e.g. %s" % [k, panel_sizes[k].size(), panel_sizes[k][0]])
	_check("tower panel has the same size for every tower (%s)" % "; ".join(size_text), panel_sizes.size() == 1)

#	The Steam Engine's buttons hovered with the real mouse
	const STEAM_ENGINE_ID: int = 391
	var engine: Tower = _place_tower(STEAM_ENGINE_ID, player, position_list[0])
	await get_tree().process_frame
	game_scene._select_unit.set_selected_unit(engine)
	await get_tree().create_timer(0.5).timeout
	var index: int = 0
	for button in unit_menu._ability_grid.get_children():
		if !(button is AbilityButton || button is AutocastButton):
			continue
		await _send_mouse(_control_center_screen(button), null)
		await get_tree().create_timer(1.0).timeout
		var popups: Array = get_tree().root.find_children("*", "PopupPanel", true, false).filter(func(w): return w.visible)
		if !popups.is_empty() || !tooltip.visible:
			empty_list.append("Steam Engine button %d with the real mouse (extra popup or no tooltip)" % index)
		index += 1
	_log("EMPTY TOOLTIPS: %s" % str(empty_list))
	_check("all %d ability tooltips have text, no empty popups (%d bad)" % [checked, empty_list.size()], empty_list.is_empty())

	game_scene._cleanup_all_objects()
	_log("ABILITY TOOLTIP TEST DONE")
	get_tree().quit()


# Each starting reroll in random mode gives one tower less, in
# singleplayer too. Run with "--lan-test=reroll".
func _run_reroll_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.RANDOM_WITH_UPGRADES, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

#	A loading screen with a bar covers the switch to the game
	var start_msec: int = Time.get_ticks_msec()
	var loading_screen: LoadingScreen = get_tree().root.get_node_or_null("LoadingScreen")
	_check("loading screen shows after Start", loading_screen != null && loading_screen.visible)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	_screenshot_base = OS.get_user_data_dir().path_join("test_loading")
	await _save_screenshot(_screenshot_base + "_screen.png")
	_check("loading bar has moved on (%.2f)" % (loading_screen.get_progress() if is_instance_valid(loading_screen) else 1.0), !is_instance_valid(loading_screen) || loading_screen.get_progress() >= 0.35)
	while is_instance_valid(loading_screen) && Time.get_ticks_msec() - start_msec < 20000:
		await get_tree().process_frame
	_check("loading screen goes away when the game is ready (%d ms)" % (Time.get_ticks_msec() - start_msec), !is_instance_valid(loading_screen) && get_tree().current_scene == game_scene && !_find_node_of_type(get_tree().root, TitleScreen))
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	player.add_tomes(100)
	player.research_element(Element.enm.NATURE)
	var counts: Array[int] = []
	for i in range(3):
		game_scene._game_client.add_action(ActionRollTowers.make())
		await get_tree().create_timer(1.0).timeout
		var count: int = 0
		for tower_count in player.get_tower_stash().get_towers().values():
			count += tower_count
		counts.append(count)
	_check("each reroll gives one tower less (%s)" % str(counts), counts == [6, 5, 4])

	game_scene._cleanup_all_objects()
	_log("REROLL TEST DONE")
	get_tree().quit()


# Clicks the center of a control with real mouse events, so
# that the click goes through normal input handling. This
# catches cases where another control blocks the click.
func _click_control(control: Control):
	var center_canvas: Vector2 = control.get_global_transform_with_canvas() * (control.size / 2)
	var center_screen: Vector2 = get_viewport().get_screen_transform() * center_canvas

	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = center_screen
	motion.global_position = center_screen
	Input.parse_input_event(motion)
	await get_tree().process_frame

	for pressed in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = center_screen
		click.global_position = center_screen
		Input.parse_input_event(click)
		await get_tree().process_frame

	await get_tree().create_timer(0.2).timeout


# Clicks all buttons in the top bar with real mouse events
# and checks that menus open and close as expected
func _test_top_bar_clicks(game_scene: GameScene):
	var hud: HUD = game_scene._hud
	var top_bar: TopBar = _find_node_of_type(game_scene, TopBar)
	var status_buttons: Array[BaseButton] = top_bar._status_button_group.get_buttons()
	var top_left_menu: TopLeftMenu = hud._top_left_menu
	var elements_button: Button = hud._tower_stash_button.button_group.get_buttons()[0]

	await _click_control(status_buttons[1])
	_check("click Game opens game status", top_left_menu.visible && top_left_menu.get_node("TabContainer").current_tab == 1)
	await _click_control(status_buttons[0])
	_check("click Wave switches to wave status", top_left_menu.visible && top_left_menu.get_node("TabContainer").current_tab == 0)
	await _click_control(status_buttons[0])
	_check("click Wave again closes status", !top_left_menu.visible)

	await _click_control(elements_button)
	_check("click Elements opens elements", hud._elements_menu.visible)
	await _click_control(hud._tower_stash_button)
	_check("click Towers opens towers and closes elements", hud._tower_stash_menu.visible && !hud._elements_menu.visible)
	await _click_control(hud._item_stash_button)
	_check("click Items opens items and closes towers", hud._item_stash_menu.visible && !hud._tower_stash_menu.visible)
	await _click_control(hud._item_stash_button)
	_check("click Items again closes items", !hud._item_stash_menu.visible)

#	Hovering an element shows its tooltip below the menu
	await _click_control(elements_button)
	var element_buttons: Array = hud._elements_menu.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() && b.size.x > 40)
	if !element_buttons.is_empty():
		await _hover_control(element_buttons[1])
		await get_tree().create_timer(0.3).timeout
		var tooltip: Control = hud._button_tooltip_top
		var overlaps: bool = tooltip.get_global_rect().intersects(hud._elements_menu.get_global_rect())
		_check("element tooltip shown below elements menu", tooltip.visible && !overlaps)
		await _save_screenshot(_screenshot_base + "_elements_tooltip.png")
	await _click_control(elements_button)


# Checks every spot of the wave table: there are tooltips (the
# armor column), and none of them are empty
var _wave_tooltip_spot: Vector2


func _test_wave_table_tooltips(game_scene: GameScene, when: String):
	var label: RichTextLabel = game_scene._hud._top_left_menu._wave_status._label
	var tooltip_count: int = 0
	var empty_count: int = 0
	for y in range(0, int(label.size.y), 4):
		for x in range(0, int(label.size.x), 6):
			var tooltip: String = label.get_tooltip(Vector2(x, y))
			if tooltip.is_empty():
				continue
			tooltip_count += 1
			if tooltip.replace("\"", "").strip_edges().is_empty():
				empty_count += 1
	_check("wave table %s has tooltips (%d spots) and none are empty (%d)" % [when, tooltip_count, empty_count], tooltip_count > 0 && empty_count == 0)
	_wave_tooltip_spot = Vector2(-1, -1)
	for y in range(0, int(label.size.y), 4):
		for x in range(0, int(label.size.x), 6):
			if !label.get_tooltip(Vector2(x, y)).is_empty() && _wave_tooltip_spot.x < 0:
				_wave_tooltip_spot = label.get_global_transform_with_canvas() * Vector2(x + 3, y + 2)


# Space closes all windows, Esc always opens the game menu, and
# "Restart run" starts a new run with the same settings. Run
# with "--lan-test=keys".
func _run_sounds_test():
	var sound_list: Array = [SfxPaths.BUTTON_CLICK, SfxPaths.WINDOW_OPEN, SfxPaths.WINDOW_CLOSE, SfxPaths.TOWER_ATTACK]
#	NOTE: challenge mass monsters have no sound yet
	for size in [CreepSize.enm.MASS, CreepSize.enm.NORMAL, CreepSize.enm.CHAMPION, CreepSize.enm.AIR, CreepSize.enm.BOSS, CreepSize.enm.CHALLENGE_BOSS]:
		sound_list.append(SfxPaths.CREEP_DEATH_MAP[size])
	for sfx_path in sound_list:
		_check("%s is in the game" % sfx_path.get_file(), SFX._get_sfx(sfx_path).get_length() > 0)
	var sound_file_list: Array = Array(ResourceLoader.list_directory("res://assets/sfx")).filter(func(file: String) -> bool: return file.ends_with(".ogg"))
	_check("no other sounds are in the game: %s" % [sound_file_list], sound_file_list.size() == sound_list.size())

	var played: Array[String] = []
	SFX.played.connect(func(sfx_path: String): played.append(sfx_path.get_file().get_basename()))
	var expect: Callable = func(description: String, expected: Array):
		await get_tree().create_timer(0.35).timeout
		_check("%s plays %s (%s)" % [description, expected, played], played == expected)
		played.clear()

	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	played.clear()
	var settings_menu: SettingsMenu = _find_node_of_type(title_screen, SettingsMenu)
	settings_menu._interface_size_button_medium.pressed.emit()
	await expect.call("a button", ["click"])

#	Volume
	var bus: int = AudioServer.get_bus_index(SFX.BUS_NAME)
	settings_menu._sfx_volume.value = 0.5
	await expect.call("moving the volume slider", ["click"])
	_check("the slider sets the volume (%.1f dB)" % AudioServer.get_bus_volume_db(bus), absf(AudioServer.get_bus_volume_db(bus) - linear_to_db(0.5)) < 0.1)
	_check("the volume is saved", is_equal_approx(Settings.get_setting(Settings.SFX_VOLUME), 0.5))
	_check("tests are silent", AudioServer.is_bus_mute(bus))
	settings_menu._sfx_volume.value = 0.8
	await get_tree().create_timer(0.3).timeout

	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, true)
	played.clear()
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	await expect.call("starting a run", [])

	var hud: HUD = game_scene._hud
	var player: Player = PlayerManager.get_local_player()
	hud._tower_stash_button.set_pressed(true)
	await expect.call("opening a window", ["window_open"])
	hud._item_stash_button.set_pressed(true)
	await expect.call("switching to another window", ["window_open"])
	hud.close_all_windows()
	await expect.call("closing it", ["window_close"])
	await _press_key(KEY_ESCAPE)
	await expect.call("the game menu, while paused", ["window_open"])
	_check("the sound runs while the game is paused", SFX.can_process())
	await _press_key(KEY_ESCAPE)
	await expect.call("closing the game menu", ["window_close"])

	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	game_scene._build_tower._build_tower(1, position_list[0])
	await expect.call("building", [])
	Utils.add_ui_error(player, "Test")
	await expect.call("an error", [])

#	Many towers at once
	for i in 20:
		SFX.sfx_at_pos(SfxPaths.LEVEL_UP, position_list[0])
	await expect.call("20 level ups at once", [])

#	Waves
	var team: Team = player.get_team()
	var boss_level: int = 0
	var normal_level: int = 0
	for level in range(1, 25):
		if player.wave_has_boss(level):
			boss_level = level if boss_level == 0 else boss_level
		elif normal_level == 0:
			normal_level = level
	team._level = normal_level
	team._start_wave()
	await expect.call("wave %d" % normal_level, [])
	team._level = boss_level
	team._start_wave()
	await expect.call("boss wave %d" % boss_level, [])

#	Boons and the merchant
	var roguelike_hud: RoguelikeHud = _find_node_of_type(game_scene, RoguelikeHud)
	player._on_wave_spawner_wave_finished(8)
	await expect.call("a boon offer", [])
	roguelike_hud._boon_cards.get_child(0).pressed.emit()
	await expect.call("choosing a boon", ["click"])
	player.get_roguelike()._merchant_level = -100
	player._on_wave_spawner_wave_finished(9)
	await expect.call("the merchant", [])
	player.add_gold(100000)
	await get_tree().create_timer(0.3).timeout
	played.clear()
	for card in roguelike_hud._ware_cards.get_children():
		if !card.disabled:
			card.pressed.emit()
			break
	await expect.call("buying", ["click"])

#	A fight: the towers attack, hit and kill
	roguelike_hud.close_panels()
	for i in range(1, mini(8, position_list.size() / 3)):
		_place_tower(1, player, position_list[i * 3])
	await get_tree().create_timer(6.0).timeout
	var count_map: Dictionary = {}
	for sound in played:
		count_map[sound] = count_map.get(sound, 0) + 1
	_check("towers can be heard, 6 seconds: %s" % count_map, count_map.has("tower_attack"))
	_check("monsters can be heard when they die", count_map.keys().any(func(sound: String) -> bool: return sound.begins_with("death_")))
	_check("hits are silent", count_map.keys().all(func(sound: String) -> bool: return sound == "tower_attack" || sound.begins_with("death_")))

#	Every kind of monster has its own sound
	for tower in Utils.get_tower_list():
		tower.remove_from_game()
	for creep in Utils.get_creep_list():
		creep.remove_from_game()
	await get_tree().create_timer(0.5).timeout
	played.clear()
	var creep_path: Path2D = Utils.find_creep_path(player, false)
	var killer: Tower = _place_tower(1, player, position_list[0])
	for size in SfxPaths.CREEP_DEATH_MAP:
		var creep: Creep = _spawn_test_creep(creep_path, player, size, 1.0e6)
		await get_tree().create_timer(0.2).timeout
		played.clear()
		killer.kill_instantly(creep)
		await get_tree().create_timer(0.3).timeout
		var death_list: Array = played.filter(func(sound: String) -> bool: return sound != "tower_attack")
		var death_path: String = SfxPaths.CREEP_DEATH_MAP[size]
		var expected: Array = [death_path.get_file().get_basename()] if sound_list.has(death_path) else []
		_check("%s dies with %s (%s)" % [CreepSize.convert_to_string(size), expected, death_list], death_list == expected)
	played.clear()
	team.play_portal_damage_sfx()
	await get_tree().create_timer(0.1).timeout
	_check("lost lives are silent: %s" % [played], played.is_empty())
	SFX.play_sfx(SfxPaths.VICTORY)
	SFX.play_sfx(SfxPaths.DEFEAT)
	_check("winning and losing are silent: %s" % [played], played.is_empty())

	_log("SOUNDS TEST DONE")
	get_tree().quit()


func _run_keys_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var hud: HUD = game_scene._hud
	var player: Player = PlayerManager.get_local_player()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower: Tower = _place_tower(1, player, position_list[0])
	await get_tree().process_frame

#	Space: a window open, the status panel open, a tower
#	selected -> all closed
	hud._tower_stash_menu.show()
	hud._top_bar.cycle_status_menu()
	game_scene._select_unit.set_selected_unit(tower)
	await get_tree().process_frame
	await _press_key(KEY_SPACE)
	_check("Space closes all windows (open: %s)" % [hud.any_window_is_open()], !hud.any_window_is_open() && !hud._top_left_menu.visible)
	_check("Space deselects the tower", game_scene._select_unit.get_selected_unit() == null)
	_check("Space doesn't open the menu", !game_scene._game_menu.visible)

#	Esc with a window open still opens the menu, and closes it
	hud._tower_stash_menu.show()
	game_scene._select_unit.set_selected_unit(tower)
	await get_tree().process_frame
	await _press_key(KEY_ESCAPE)
	_check("Esc opens the menu even with a window open", game_scene._game_menu.visible && get_tree().paused)
	await _press_key(KEY_ESCAPE)
	_check("Esc closes the menu again", !game_scene._game_menu.visible && !get_tree().paused)

#	Esc while placing a tower opens the menu and stops placing
	game_scene._build_tower.start(1, player)
	await get_tree().process_frame
	await _press_key(KEY_ESCAPE)
	_check("Esc while building opens the menu and stops building", game_scene._game_menu.visible && game_scene._mouse_state.get_state() == MouseState.enm.NONE)
	await _press_key(KEY_ESCAPE)

#	Restart run: a new game with the same settings
	var old_seed: int = Globals.get_origin_seed()
	await _press_key(KEY_ESCAPE)
	var restart_button: Button = game_scene._game_menu._restart_button
	_check("Restart run button is in the menu", restart_button.is_visible_in_tree())
	await _save_screenshot(OS.get_user_data_dir().path_join("test_keys_menu.png"))
	var old_scene_id: int = game_scene.get_instance_id()
#	NOTE: Restart asks with a popup, see ConfirmPopup
	restart_button.pressed.emit()
	await get_tree().process_frame
	var restart_popup: ConfirmPopup = _find_node_of_type(get_tree().root, ConfirmPopup)
	restart_popup._yes_button.pressed.emit()
#	NOTE: wait for the new game scene, the old one is freed first
	var start_msec: int = Time.get_ticks_msec()
	var new_scene: Node = null
	while new_scene == null && Time.get_ticks_msec() - start_msec < 20000:
		await get_tree().process_frame
		var current: Node = get_tree().current_scene
		if current is GameScene && current.get_instance_id() != old_scene_id:
			new_scene = current
	_check("Restart run starts a new game (%.1fs)" % ((Time.get_ticks_msec() - start_msec) / 1000.0), new_scene != null)
#	NOTE: the loading screen is gone once the new game is ready
	while get_tree().root.get_node_or_null("LoadingScreen") != null && Time.get_ticks_msec() - start_msec < 30000:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	_check("the new run has the same settings and a new seed", Globals.get_game_mode() == GameMode.enm.BUILD && Globals.get_difficulty() == Difficulty.enm.BEGINNER && Globals.get_wave_count() == Constants.WAVE_COUNT_TRIAL && Globals.get_origin_seed() != old_seed)
	_check("the new run starts fresh (wave %d, %d towers)" % [PlayerManager.get_local_player().get_team().get_level(), Utils.get_tower_list().size()], PlayerManager.get_local_player().get_team().get_level() <= 1 && Utils.get_tower_list().is_empty())
	_check("the game isn't paused after restarting", !get_tree().paused)

	(new_scene as GameScene)._cleanup_all_objects()
	_log("KEYS TEST DONE")
	get_tree().quit()


# Seeker's Oil also goes to the towers around the one it's put
# on, and only once. Run with "--lan-test=seeker".
func _run_seeker_oil_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var center: Vector2 = position_list[position_list.size() / 2]
#	A 5x5 block of towers, one build cell apart along both
#	directions of the map grid
	var step_a: Vector2 = Vector2(Constants.TILE_SIZE.x / 2, -Constants.TILE_SIZE.y / 2)
	var step_b: Vector2 = Vector2(Constants.TILE_SIZE.x / 2, Constants.TILE_SIZE.y / 2)
	var tower_grid: Dictionary = {}
	for i in range(-2, 3):
		for j in range(-2, 3):
			tower_grid[Vector2i(i, j)] = _place_tower(1, player, center + step_a * i + step_b * j)
	await get_tree().process_frame

#	NOTE: the same way autooil and the seeker code put oils on
#	towers
	var middle: Tower = tower_grid[Vector2i.ZERO]
	var oil: Item = Item.create(player, SeekersOil.SEEKER_OIL_ID, middle.get_position_wc3())
	oil.pickup(middle)
	await get_tree().create_timer(0.5).timeout

	var wrong: Array = []
	var rows: Array = []
	for j in range(-2, 3):
		var row: String = ""
		for i in range(-2, 3):
			var count: int = tower_grid[Vector2i(i, j)].get_oils().size()
			row += str(count)
#			NOTE: by distance, placing snaps some towers a little
#			closer than a whole grid step
			var tower_distance: float = tower_grid[Vector2i(i, j)].get_position_wc3_2d().distance_to(tower_grid[Vector2i.ZERO].get_position_wc3_2d())
			var expected: int = 1 if tower_distance <= SeekersOil.SEEKER_OIL_RANGE + Constants.RANGE_CHECK_BONUS_FOR_TOWERS else 0
			if absi(i) <= 1 && absi(j) <= 1 && expected == 0:
				wrong.append("neighbor %s out of reach" % Vector2i(i, j))
			if count != expected:
				wrong.append("%s has %d" % [Vector2i(i, j), count])
		rows.append(row)
	_log("oils per tower, 5x5 around the oiled tower: %s" % " / ".join(rows))
	var distances: Array = []
	for cell in [Vector2i(0, 2), Vector2i(0, -2), Vector2i(2, 0), Vector2i(1, 1), Vector2i(0, 1)]:
		distances.append("%s %.0f" % [cell, tower_grid[cell].get_position_wc3_2d().distance_to(middle.get_position_wc3_2d())])
	_log("distances from the oiled tower: %s (oil reaches %.0f)" % [", ".join(distances), SeekersOil.SEEKER_OIL_RANGE + Constants.RANGE_CHECK_BONUS_FOR_TOWERS])
	_check("one Seeker's Oil goes to the tower and the towers around it, once each (%s)" % ", ".join(wrong), wrong.is_empty())

#	Extra damage against each kind of monster counts for that
#	kind only
	var wrong_bonus: Array = []
	for category in CreepCategory.enm.values():
		var category_name: String = CreepCategory.enm.keys()[category]
		var mod_type: ModificationType.enm = ModificationType.enm["MOD_DMG_TO_" + category_name]
		middle.modify_property(mod_type, 0.5)
		for other in CreepCategory.enm.values():
			if !is_equal_approx(middle.get_damage_to_category(other), 1.5 if other == category else 1.0):
				wrong_bonus.append("%s for %s" % [category_name, CreepCategory.enm.keys()[other]])
		for size in CreepSize.enm.values():
			if !is_equal_approx(middle.get_damage_to_size(size), 1.0):
				wrong_bonus.append("%s for %s" % [category_name, CreepSize.enm.keys()[size]])
		middle.modify_property(mod_type, -0.5)
	_check("extra damage against a kind of monster works on that kind only (%s)" % ", ".join(wrong_bonus), wrong_bonus.is_empty())

	game_scene._cleanup_all_objects()
	_log("SEEKER TEST DONE")
	get_tree().quit()


# The Hell Bat: normal damage, more while Engulfing Darkness is
# active, and it fights without errors. Run with
# "--lan-test=hellbat".
func _run_hell_bat_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	player.get_team()._lives = 1.0e9
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	const HELL_BAT_IDS: Array[int] = [259, 260, 261]
	_check("the Hell Bat family is in the game (%s)" % ", ".join(HELL_BAT_IDS.map(func(id): return TowerProperties.get_display_name(id))), HELL_BAT_IDS.all(func(id): return TowerProperties.get_tower_id_list().has(id)))

	var tower: Tower = _place_tower(259, player, position_list[position_list.size() / 2])
	await get_tree().process_frame
	_check("Hell Bat has its abilities and Engulfing Darkness", TowerProperties.get_ability_id_list(259).size() == 2 && tower.get_autocast_list().size() == 1)

	var behavior: TowerBehavior = tower._tower_behavior
	var event: Event = Event.new(null)
	event.damage = 100.0
	behavior.on_damage(event)
	var normal_damage: float = event.damage
	behavior.on_autocast(Event.new(null))
	var engulfed_event: Event = Event.new(null)
	engulfed_event.damage = 100.0
	behavior.on_damage(engulfed_event)
	_check("normally 100%% attack damage, 150%% while engulfed (%.0f, %.0f)" % [normal_damage, engulfed_event.damage], is_equal_approx(normal_damage, 100.0) && is_equal_approx(engulfed_event.damage, 150.0))

#	A real fight: creeps walk past the Hell Bat
	game_scene._select_unit.set_selected_unit(tower)
	player.get_team().set_waves_paused(true)
	var creep_path: Path2D = Utils.find_creep_path(player, false)
	var creep_scene: PackedScene = Preloads.creep_scenes["OrcMass"]
#	NOTE: starts with full mana, it would take 30 seconds to
#	have enough for Engulfing Darkness
	tower.set_mana(tower.get_overall_mana())
	var mana_before: float = tower.get_mana()
	var start_msec: int = Time.get_ticks_msec()
	var used_darkness: bool = false
	while Time.get_ticks_msec() - start_msec < 20000:
		if Utils.get_creep_list().size() < 30:
			var creep: Creep = creep_scene.instantiate()
			creep.set_properties(creep_path, player, CreepSize.enm.MASS, ArmorType.enm.HEL, CreepCategory.enm.ORC, 1.0e7, 10.0, 20)
			creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, 0))
			Utils.add_object_to_world(creep)
		await get_tree().create_timer(0.25).timeout
		if behavior.is_engulfed() && tower.get_mana() < mana_before:
			used_darkness = true
	_log("Hell Bat dealt %.0f damage in 20 seconds" % tower.get_total_damage())
	_check("Hell Bat fights and casts Engulfing Darkness by itself", tower.get_total_damage() > 0 && used_darkness)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_hell_bat.png"))

	game_scene._cleanup_all_objects()
	_log("HELL BAT TEST DONE")
	get_tree().quit()


# Places each of the new towers next to the creep path, lets
# creeps walk past it and checks that its ability works
func _run_new_towers_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	player.get_team()._lives = 1.0e9
	player.get_team().set_waves_paused(true)
	var creep_path: Path2D = Utils.find_creep_path(player, false)

#	Build spots sorted by how close they are to the creep path
	var path_points: Array[Vector2] = []
	for i in creep_path.get_curve().get_point_count():
		path_points.append(creep_path.get_curve().get_point_position(i))
	var distance_to_path: Callable = func(pos: Vector2) -> float:
		var best: float = INF
		for i in range(1, path_points.size()):
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(pos, path_points[i - 1], path_points[i])
			best = minf(best, pos.distance_to(closest))
		return best
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	position_list.sort_custom(func(a: Vector2, b: Vector2) -> bool: return distance_to_path.call(a) < distance_to_path.call(b))
	var spot: Vector2 = position_list[0]
#	Creeps start on the path a bit before the towers
	_test_creep_start_index = maxi(0, _closest_path_index(path_points, spot) - 2)

#	Zoom buttons on the left: each one zooms to its level
	var zoom_panel: ZoomPanel = _find_node_of_type(game_scene, ZoomPanel)
	var zoom_ok: bool = zoom_panel != null
	if zoom_ok:
		for level in [1, 5, 4]:
			zoom_panel._button_list[level - 1].pressed.emit()
			await get_tree().process_frame
			var expected: float = CameraController.ZOOM_LEVELS[level - 1] / Settings.get_interface_size()
			zoom_ok = zoom_ok && is_equal_approx(game_scene._camera.zoom.x, expected) && game_scene._camera_controller.get_zoom_level() == level
		zoom_panel._set_hovered(true)
		await _save_screenshot(OS.get_user_data_dir().path_join("test_zoom_panel.png"))
		zoom_panel._set_hovered(false)
	_check("zoom buttons 1-5 set the zoom", zoom_ok)

	var new_tower_ids: Array[int] = []
	for id in range(701, 726):
		new_tower_ids.append(id)
	_check("all 25 new towers are in the game", new_tower_ids.all(func(id): return TowerProperties.get_tower_id_list().has(id)))
	var names_ok: bool = true
	for id in new_tower_ids:
		var tower_name: String = TowerProperties.get_display_name(id)
		if tower_name.is_empty() || tower_name == tower_name.to_upper():
			names_ok = false
			_log("missing name text for tower %d (%s)" % [id, tower_name])
	_check("all new towers have names", names_ok)

#	Every tier can be built and has its behavior
	var all_made: bool = true
	for id in new_tower_ids:
		var tier_tower: Tower = _place_tower(id, player, spot)
		await get_tree().process_frame
		if tier_tower._tower_behavior == null:
			all_made = false
			_log("tower %d has no behavior" % id)
		tier_tower.remove_from_game()
		await get_tree().process_frame
	_check("every tier of the new towers can be built", all_made)

	var tower: Tower
	var behavior: TowerBehavior

#	Tide Caller: pulls a creep back and slows it
	tower = _place_tower(704, player, spot)
	await get_tree().process_frame
	behavior = tower._tower_behavior
	var tide_creep: Creep = _spawn_test_creep(creep_path, player, CreepSize.enm.NORMAL, 1.0e7)
	await get_tree().process_frame
	tide_creep.set_position_wc3_2d(VectorUtils.canvas_to_wc3_2d(_closest_path_point(path_points, spot)))
	tide_creep._current_path_index = _closest_path_index(path_points, spot)
	await get_tree().process_frame
	var tide_before: Vector2 = tide_creep.get_position_wc3_2d()
	behavior.periodic(Event.new(null))
	var pulled: float = tide_creep.get_position_wc3_2d().distance_to(tide_before)
	_check("Tide Caller pulls creeps back and slows them (pulled %.0f)" % pulled, pulled > 100 && tide_creep.get_buff_of_type(behavior.tide_bt) != null)
	await _new_tower_fight(player, creep_path, 6.0, CreepSize.enm.MASS, 1.0e7, Callable())
	_check("Tide Caller deals damage (%.0f)" % tower.get_total_damage(), tower.get_total_damage() > 0)
	await _clear_test_objects(game_scene)

#	Plague Doctor: stacks plague, and plague spreads on death
	tower = _place_tower(708, player, spot)
	await get_tree().process_frame
	behavior = tower._tower_behavior
	var max_plague: Array = [0]
	await _new_tower_fight(player, creep_path, 8.0, CreepSize.enm.MASS, 1.0e7, func():
		for creep in Utils.get_creep_list():
			var buff: Buff = creep.get_buff_of_type(behavior.plague_bt)
			if buff != null:
				max_plague[0] = maxi(max_plague[0], buff.get_level())
	)
	_check("Plague Doctor stacks Plague (%d stacks) and it deals damage (%.0f spell)" % [max_plague[0], tower.get_total_damage_by_type(Unit.DamageSource.Spell)], max_plague[0] >= 2 && tower.get_total_damage_by_type(Unit.DamageSource.Spell) > 0)
	await _clear_test_objects(game_scene)
	tower = _place_tower(708, player, spot)
	await get_tree().process_frame
	behavior = tower._tower_behavior
	var sick_creep: Creep = _spawn_test_creep(creep_path, player, CreepSize.enm.MASS, 1.0e7)
	var next_creep: Creep = _spawn_test_creep(creep_path, player, CreepSize.enm.MASS, 1.0e7)
	await get_tree().process_frame
	behavior.add_plague(sick_creep, 5)
	tower.kill_instantly(sick_creep)
	await get_tree().process_frame
	var spread_buff: Buff = next_creep.get_buff_of_type(behavior.plague_bt)
	_check("Plague spreads to nearby creeps when a creep dies (%d stacks)" % (spread_buff.get_level() if spread_buff != null else 0), spread_buff != null && spread_buff.get_level() >= 5)
	await _clear_test_objects(game_scene)

#	Gambler's Shrine: kills win gold and tomes
	tower = _place_tower(712, player, spot)
	await get_tree().process_frame
	behavior = tower._tower_behavior
	var gold_before: float = player.get_gold()
	var tomes_before: int = player.get_tomes()
	var prize_creep: Creep = _spawn_test_creep(creep_path, player, CreepSize.enm.MASS, 1.0e7)
	await get_tree().process_frame
	for i in 300:
		behavior.on_kill(Event.new(prize_creep))
	_check("Gambler's Shrine wins gold and tomes on kills (+%.0f gold, +%d tomes)" % [player.get_gold() - gold_before, player.get_tomes() - tomes_before], player.get_gold() > gold_before && player.get_tomes() > tomes_before)
	await _clear_test_objects(game_scene)

#	Thornwarden: thorns hurt on every attack hit
	tower = _place_tower(715, player, spot)
	await get_tree().process_frame
	await _new_tower_fight(player, creep_path, 8.0, CreepSize.enm.MASS, 1.0e7, Callable())
	_check("Thornwarden thorns deal spell damage (%.0f attack, %.0f spell)" % [tower.get_total_damage_by_type(), tower.get_total_damage_by_type(Unit.DamageSource.Spell)], tower.get_total_damage_by_type(Unit.DamageSource.Spell) > 0)
	await _clear_test_objects(game_scene)

#	Stormforge Anvil: crits fire chain lightning
	tower = _place_tower(718, player, spot)
	await get_tree().process_frame
	tower.modify_property(ModificationType.enm.MOD_ATK_CRIT_CHANCE, 1.0)
#	NOTE: always fire the lightning, its normal chance can
#	miss every crit in a short fight
	tower._tower_behavior._stats.chance = 1.0
	_check("Stormforge Anvil has its aura", TowerProperties.get_aura_id_list(718).size() == 1)
	await _new_tower_fight(player, creep_path, 10.0, CreepSize.enm.MASS, 1.0e7, Callable())
	_check("Stormforge Anvil crits fire chain lightning (%.0f spell)" % tower.get_total_damage_by_type(Unit.DamageSource.Spell), tower.get_total_damage_by_type(Unit.DamageSource.Spell) > 0)
	await _clear_test_objects(game_scene)

#	Ember Cradle: grows every wave
	tower = _place_tower(719, player, spot)
	await get_tree().process_frame
	var damage_bonus_before: float = tower.get_damage_add_percent()
	player.wave_finished.emit(1)
	player.wave_finished.emit(2)
	_check("Ember Cradle grows 2%% per clean wave (+%.2f)" % (tower.get_damage_add_percent() - damage_bonus_before), is_equal_approx(tower.user_real, 0.04) && is_equal_approx(tower.get_damage_add_percent() - damage_bonus_before, 0.04))
	await _new_tower_fight(player, creep_path, 5.0, CreepSize.enm.MASS, 1.0e7, Callable())
	_check("Ember Cradle deals damage (%.0f)" % tower.get_total_damage(), tower.get_total_damage() > 0)
	await _clear_test_objects(game_scene)

#	Frostheart Colossus: chill stacks, then shatter
	tower = _place_tower(720, player, spot)
	await get_tree().process_frame
	await _new_tower_fight(player, creep_path, 20.0, CreepSize.enm.NORMAL, 1.0e8, Callable())
	_check("Frostheart Colossus shatters frozen creeps (%.0f spell)" % tower.get_total_damage_by_type(Unit.DamageSource.Spell), tower.get_total_damage_by_type(Unit.DamageSource.Spell) > 0)
	await _clear_test_objects(game_scene)

#	Grove Heart: buffs towers for each Nature tower around
	tower = _place_tower(721, player, spot)
	var nature_towers: Array[Tower] = []
	var spots_near_grove: Array[Vector2] = position_list.duplicate()
	spots_near_grove.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.distance_to(spot) < b.distance_to(spot))
	for i in range(1, 4):
		nature_towers.append(_place_tower(713, player, spots_near_grove[i]))
	await get_tree().process_frame
	behavior = tower._tower_behavior
	var nature_count: int = behavior._count_nature_towers()
	behavior.periodic(Event.new(null))
	var grove_buff: Buff = nature_towers[0].get_buff_of_type(behavior.grove_bt)
#	NOTE: the buff's level is the bonus in BONUS_UNIT steps
	var expected_grove_level: int = roundi(nature_count * (behavior.BONUS_PER_NATURE_TOWER + behavior.BONUS_PER_NATURE_TOWER_ADD * tower.get_level()) / behavior.BONUS_UNIT)
	_check("Grove Heart counts Nature towers and buffs towers nearby (%d towers, buff level %d, expected %d)" % [nature_count, grove_buff.get_level() if grove_buff != null else 0, expected_grove_level], nature_count >= 1 && grove_buff != null && grove_buff.get_level() == expected_grove_level)
	await _clear_test_objects(game_scene)

#	Starfall Observatory: meteors on the biggest creep
	tower = _place_tower(722, player, spot)
	await get_tree().process_frame
	await _new_tower_fight(player, creep_path, 8.0, CreepSize.enm.NORMAL, 1.0e7, Callable())
	_check("Starfall Observatory drops meteors (%.0f spell)" % tower.get_total_damage_by_type(Unit.DamageSource.Spell), tower.get_total_damage_by_type(Unit.DamageSource.Spell) > 0)
	await _clear_test_objects(game_scene)

#	Soul Reaper: souls from kills, reap on champions
	tower = _place_tower(723, player, spot)
	await get_tree().process_frame
	var damage_before_souls: float = tower.get_damage_add_percent()
	var most_souls: Array = [0]
	await _new_tower_fight(player, creep_path, 8.0, CreepSize.enm.MASS, 500.0, func(): most_souls[0] = maxi(most_souls[0], tower.user_int))
	_check("Soul Reaper gains Souls from kills (%d souls, +%.2f damage)" % [tower.user_int, tower.get_damage_add_percent() - damage_before_souls], most_souls[0] > 0 && tower.get_damage_add_percent() > damage_before_souls)
#	NOTE: reaping is a 25% chance per attack, so attack a
#	champion until it happens
	var reap_behavior: TowerBehavior = tower._tower_behavior
	var champion: Creep = _spawn_test_creep(creep_path, player, CreepSize.enm.CHAMPION, 1.0e9)
	await get_tree().process_frame
	reap_behavior._set_souls(10)
	for i in 100:
		reap_behavior.on_attack(Event.new(champion))
		if tower.user_int == 0:
			break
	_check("Soul Reaper reaps champions (%.0f spell)" % tower.get_total_damage_by_type(Unit.DamageSource.Spell), tower.get_total_damage_by_type(Unit.DamageSource.Spell) > 0)
	await _clear_test_objects(game_scene)

#	Siege Breaker: cracks armor
	tower = _place_tower(724, player, spot)
	await get_tree().process_frame
	behavior = tower._tower_behavior
	var most_cracks: Array = [0, 0.0]
	await _new_tower_fight(player, creep_path, 12.0, CreepSize.enm.NORMAL, 1.0e7, func():
		for creep in Utils.get_creep_list():
			var buff: Buff = creep.get_buff_of_type(behavior.cracked_bt)
#			NOTE: the crack count is in user_int, the buff's
#			level is the armor removed
			if buff != null && buff.user_int > most_cracks[0]:
				most_cracks[0] = buff.user_int
				most_cracks[1] = creep.get_overall_armor()
	)
	_check("Siege Breaker cracks armor (%d cracks, armor %.1f)" % [most_cracks[0], most_cracks[1]], most_cracks[0] >= 2)
	await _clear_test_objects(game_scene)

#	Tempest Spire: every 5th attack is a Thunderclap
	tower = _place_tower(725, player, spot)
	await get_tree().process_frame
	await _new_tower_fight(player, creep_path, 12.0, CreepSize.enm.MASS, 1.0e7, Callable())
	_check("Tempest Spire Thunderclaps (%.0f attack, %.0f spell)" % [tower.get_total_damage_by_type(), tower.get_total_damage_by_type(Unit.DamageSource.Spell)], tower.get_total_damage_by_type(Unit.DamageSource.Spell) > 0)

	await _save_screenshot(OS.get_user_data_dir().path_join("test_new_towers.png"))
	game_scene._cleanup_all_objects()
	_log("NEW TOWERS TEST DONE")
	get_tree().quit()


# Screenshots of each new tower shooting at a creep on its left
# and on its right, saved as test_new_tower_art_<tower>_<side>.png
func _run_new_towers_art_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	player.get_team()._lives = 1.0e9
	player.get_team().set_waves_paused(true)
	var creep_path: Path2D = Utils.find_creep_path(player, false)
	var path_points: PackedVector2Array = creep_path.get_curve().get_baked_points()

#	A build spot with the path both on its left and its right
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var spot: Vector2 = Vector2.ZERO
	var pins: Array = []
	var best_spot_score: float = INF
	for pos in position_list:
		var tower_pos_canvas: Vector2 = VectorUtils.snap_canvas_pos_to_buildable_pos(pos) + Vector2(0, Constants.TILE_SIZE.y)
		var left: Variant = _pick_pin_point(path_points, tower_pos_canvas, -1)
		var right: Variant = _pick_pin_point(path_points, tower_pos_canvas, 1)
		if left == null || right == null:
			continue
#		Prefer creeps level with the tower on both sides
		var spot_score: float = absf(left.y - tower_pos_canvas.y) + absf(right.y - tower_pos_canvas.y)
		if spot_score < best_spot_score:
			best_spot_score = spot_score
			spot = pos
			pins = [["left", left], ["right", right]]
	_check("found a spot with the path on both sides", !pins.is_empty())
	if pins.is_empty():
		get_tree().quit()

		return

	const TOWER_IDS: Array[int] = [704, 708, 712, 715, 718, 719, 720, 721, 722, 723, 724, 725]
	var shots: int = 0
	for tower_id in TOWER_IDS:
		var tower: Tower = _place_tower(tower_id, player, spot)
		game_scene._camera.position = tower.get_visual_position() + Vector2(0, -60)
		await get_tree().create_timer(0.3).timeout
		var slug: String = TowerProperties.get_sprite_path(tower_id).get_file().get_basename().rsplit("_", true, 1)[0]
		for pin in pins:
			var creep: Creep = _spawn_test_creep(creep_path, player, CreepSize.enm.NORMAL, 1.0e9)
			var pin_wc3: Vector2 = VectorUtils.canvas_to_wc3_2d(pin[1])
			var start_msec: int = Time.get_ticks_msec()
			var shot: bool = false
			while Time.get_ticks_msec() - start_msec < 8000:
				creep.set_position_wc3_2d(pin_wc3)
				await get_tree().process_frame
				if _has_object_mid_flight(game_scene, tower, creep):
					shot = true
					break
			await _save_screenshot(OS.get_user_data_dir().path_join("test_new_tower_art_%s_%s.png" % [slug, pin[0]]))
			if shot:
				shots += 1
			else:
				_log("%s: no attack object in flight to the %s" % [slug, pin[0]])
			creep.remove_from_game()
			for child in game_scene._object_container.get_children():
				if child is Projectile:
					child.remove_from_game()
			await get_tree().create_timer(0.5).timeout
		tower.remove_from_game()
		await get_tree().process_frame
	_check("every new tower shot both ways (%d of %d)" % [shots, TOWER_IDS.size() * 2], shots == TOWER_IDS.size() * 2)

	_log("NEW TOWERS ART TEST DONE")
	get_tree().quit()


# A path point on one side of the tower (side -1 is left, 1 is
# right), close enough to attack, preferring level with it.
# Returns null if there is none.
func _pick_pin_point(path_points: PackedVector2Array, tower_pos: Vector2, side: int) -> Variant:
	var best: Variant = null
	var best_score: float = -INF
	for point in path_points:
		var offset: Vector2 = point - tower_pos
		if offset.x * side < 220 || offset.length() > 520:
			continue
		var score: float = -absf(offset.y) - absf(absf(offset.x) - 380)
		if score > best_score:
			best_score = score
			best = point

	return best


# True if the tower's attack object is flying, away from both
# the tower and the creep, so it shows in a screenshot
func _has_object_mid_flight(game_scene: GameScene, tower: Tower, creep: Creep) -> bool:
	for child in game_scene._object_container.get_children():
		var projectile: Projectile = child as Projectile
		if projectile == null || projectile.get_target() != creep:
			continue
		var pos: Vector2 = projectile._visual_node.global_position
		if pos.distance_to(tower.get_visual_position()) > 110 && pos.distance_to(creep.get_visual_position()) > 90:
			return true

	return false


# The event log (item drops, towers reaching level 25) and
# giving an oil to the selected tower by clicking its icon. Run
# with "--lan-test=hud_extras".
func _run_hud_extras_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower: Tower = _place_tower(1, player, position_list[position_list.size() / 2])
	await get_tree().process_frame

#	Event log: a rare item and a tower reaching level 25 are
#	logged, a common oil isn't
	var event_log: EventLog = _find_node_of_type(game_scene, EventLog)
	var oil_ids: Array = ItemProperties.get_item_id_list().filter(func(id): return ItemProperties.get_type(id) == ItemType.enm.OIL)
	var common_oil: int = oil_ids.filter(func(id): return ItemProperties.get_rarity(id) == Rarity.enm.COMMON)[0]
	var rare_item: int = ItemProperties.get_item_id_list().filter(func(id): return ItemProperties.get_type(id) == ItemType.enm.REGULAR && ItemProperties.get_rarity(id) == Rarity.enm.RARE)[0]
	EventBus.player_received_item_drop.emit(player, common_oil)
	EventBus.player_received_item_drop.emit(player, rare_item)
	tower.add_exp_flat(Experience.get_exp_for_level(Constants.TOWER_MAX_LEVEL_BASE))
	await get_tree().create_timer(0.3).timeout
	_check("event log shows the rare item and the level 25 tower, not the common oil (%d entries)" % (event_log.get_entry_count() if event_log != null else -1), event_log != null && event_log.get_entry_count() == 2 && event_log.visible)
	for i in 6:
		EventBus.player_received_item_drop.emit(player, rare_item)
	_check("event log keeps the last %d entries" % EventLog.MAX_ENTRIES, event_log != null && event_log.get_entry_count() == EventLog.MAX_ENTRIES)
#	Every entry stays on one line, also a long name
	var long_name_item: int = ItemProperties.get_item_id_list().reduce(func(longest, id): return id if ItemProperties.get_display_name(id).length() > ItemProperties.get_display_name(longest).length() else longest)
	EventBus.player_received_item_drop.emit(player, long_name_item)
	tower.add_exp_flat(1.0)
	event_log.add_entry(TowerProperties.get_icon_path(tower.get_id()), "Ancient Thornwarden of the Long Name", EventLog.MAX_LEVEL_COLOR, "Lv 25")
	await get_tree().create_timer(0.3).timeout
	var row_heights: Array = event_log.get_children().map(func(row): return roundi(row.size.y))
	_check("every event log entry is one line (%s: %s)" % [ItemProperties.get_display_name(long_name_item), row_heights], row_heights.all(func(h): return h <= EventLog.ROW_HEIGHT + 1))
	await _save_screenshot(OS.get_user_data_dir().path_join("test_event_log.png"))

#	An oil in the stash, picked up and given to the selected
#	tower by clicking the tower's icon in the unit menu
	game_scene._select_unit.set_selected_unit(tower)
	await get_tree().create_timer(0.3).timeout
	var oil: Item = Item.create(player, common_oil, tower.get_position_wc3())
	oil.fly_to_stash(0.0)
	await get_tree().create_timer(Item.FLY_DURATION + 0.5).timeout
	var stash: ItemContainer = player.get_item_stash()
	var oils_before: int = tower.get_oils().size()
	EventBus.player_clicked_in_item_container.emit(stash, stash.get_item_index(oil))
	await get_tree().process_frame
	var unit_menu: UnitMenu = game_scene._hud._unit_menu
	unit_menu._tower_button.pressed.emit()
	await get_tree().create_timer(0.5).timeout
	var menu_right: float = unit_menu.get_global_rect().end.x
	var log_left: float = event_log.get_global_rect().position.x if event_log != null else 0.0
	_check("event log doesn't cover the unit menu (menu ends at %.0f, log starts at %.0f)" % [menu_right, log_left], log_left > menu_right)
	_check("clicking the selected tower's icon gives it the oil (%d -> %d oils)" % [oils_before, tower.get_oils().size()], tower.get_oils().size() == oils_before + 1 && !stash.get_item_list().has(oil))

#	The same by dragging: release the oil over the icon
	var oil2: Item = Item.create(player, common_oil, tower.get_position_wc3())
	oil2.fly_to_stash(0.0)
	await get_tree().create_timer(Item.FLY_DURATION + 0.5).timeout
	EventBus.player_clicked_in_item_container.emit(stash, stash.get_item_index(oil2))
	await get_tree().process_frame
	var move_item: MoveItem = _find_node_of_type(game_scene, MoveItem)
	move_item._finish_drag(unit_menu._tower_button.get_global_rect().get_center())
	await get_tree().create_timer(0.5).timeout
	_check("dropping a dragged oil on the icon gives it to the tower (%d oils)" % tower.get_oils().size(), tower.get_oils().size() == oils_before + 2)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_tower_icon_oil.png"))

	game_scene._cleanup_all_objects()
	_log("HUD EXTRAS TEST DONE")
	get_tree().quit()


# Path point where creeps spawned by _spawn_test_creep() start
var _test_creep_start_index: int = 0


func _spawn_test_creep(creep_path: Path2D, player: Player, size: CreepSize.enm, health: float) -> Creep:
	var creep_scene: PackedScene = Preloads.creep_scenes["OrcAir" if size == CreepSize.enm.AIR else "OrcMass"]
	var creep: Creep = creep_scene.instantiate()
	creep.set_properties(creep_path, player, size, ArmorType.enm.HEL, CreepCategory.enm.ORC, health, 0.0, 20)
	creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, _test_creep_start_index))
	creep._current_path_index = _test_creep_start_index + 1
	Utils.add_object_to_world(creep)

	return creep


# Keeps creeps walking down the path for a while. poll is called
# 4 times per second.
func _new_tower_fight(player: Player, creep_path: Path2D, seconds: float, size: CreepSize.enm, health: float, poll: Callable):
	var start_msec: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - start_msec < seconds * 1000:
		if Utils.get_creep_list().size() < 20:
			_spawn_test_creep(creep_path, player, size, health)
		await get_tree().create_timer(0.25).timeout
		if poll.is_valid():
			poll.call()


# NOTE: removes only towers and creeps, removing everything
# with _cleanup_all_objects() leaves new creeps standing still
func _clear_test_objects(_game_scene: GameScene):
	for tower in Utils.get_tower_list():
		tower.remove_from_game()
	for creep in Utils.get_creep_list():
		creep.remove_from_game()
	await get_tree().process_frame
	await get_tree().process_frame


func _closest_path_index(path_points: Array[Vector2], pos: Vector2) -> int:
	var best: int = 1
	for i in range(1, path_points.size()):
		if pos.distance_to(path_points[i]) < pos.distance_to(path_points[best]):
			best = i

	return best


func _closest_path_point(path_points: Array[Vector2], pos: Vector2) -> Vector2:
	return path_points[_closest_path_index(path_points, pos)]


func _press_key(keycode: Key):
	for pressed in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = keycode
		key.physical_keycode = keycode
		key.pressed = pressed
		Input.parse_input_event(key)
		await get_tree().process_frame
	await get_tree().process_frame


# Tab cycles the status menu: closed -> Wave -> Game -> closed
func _test_tab_cycles_status(game_scene: GameScene):
	var top_left_menu: TopLeftMenu = game_scene._hud._top_left_menu
	var buttons: Array[BaseButton] = _find_node_of_type(game_scene, TopBar)._status_button_group.get_buttons()
	for button in buttons:
		button.button_pressed = false
	await get_tree().process_frame
	var states: Array[String] = []
	for i in range(3):
		for pressed in [true, false]:
			var key: InputEventKey = InputEventKey.new()
			key.physical_keycode = KEY_TAB
			key.pressed = pressed
			Input.parse_input_event(key)
			await get_tree().process_frame
		await get_tree().create_timer(0.2).timeout
		var state: String = "closed"
		if top_left_menu.visible:
			state = "wave" if top_left_menu.get_node("TabContainer").current_tab == 0 else "game"
		states.append(state)
	_check("Tab cycles status menu wave, game, closed (%s)" % ", ".join(states), states == ["wave", "game", "closed"])


# Opens the game menu (Escape) and checks that the whole of every
# button reacts to the mouse, not only parts of it, then closes
# the menu
func _test_game_menu_buttons(game_scene: GameScene):
	game_scene._toggle_game_menu()
	await get_tree().create_timer(0.3).timeout
	var buttons: Array = game_scene._game_menu.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree())
	for button in buttons:
		var missed: int = 0
		var rect: Rect2 = button.get_global_rect()
#		NOTE: a tooltip pops up under the mouse during the sweep
#		and would hide the button, so tooltips are off meanwhile
		var tooltip: String = button.tooltip_text
		button.tooltip_text = ""
		for fx in [0.1, 0.3, 0.5, 0.7, 0.9]:
			for fy in [0.2, 0.5, 0.8]:
				await _send_mouse(_canvas_to_screen(rect.position + rect.size * Vector2(fx, fy)), null)
				var hovered: Control = get_viewport().gui_get_hovered_control()
				if hovered != button:
					missed += 1
					_log("%s: point (%.1f, %.1f) hits %s" % [button.name, fx, fy, hovered.get_path() if hovered != null else "nothing"])
		button.tooltip_text = tooltip
		_check("whole game menu button %s reacts to the mouse (%d of 15 points missed)" % [button.name, missed], missed == 0)
	game_scene._toggle_game_menu()
	await get_tree().create_timer(0.3).timeout


func _hover_control(control: Control):
	var center_canvas: Vector2 = control.get_global_transform_with_canvas() * (control.size / 2)
	var center_screen: Vector2 = get_viewport().get_screen_transform() * center_canvas
	for offset in [Vector2(-3, 0), Vector2.ZERO]:
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = center_screen + offset
		motion.global_position = center_screen + offset
		Input.parse_input_event(motion)
		await get_tree().process_frame


func _save_screenshot(path: String):
	await RenderingServer.frame_post_draw
	var image: Image = get_viewport().get_texture().get_image()
	image.save_png(path)
	_log("saved screenshot %s %s" % [path, image.get_size()])


# Wins an 80 wave singleplayer game and checks rewards.
# Run with "--lan-test=win".
func _run_win_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().process_frame

	Progression.reset_active_profile()
	var families_before: int = Progression.get_unlocked_unique_families().size()

	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 777, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)

#	Taita (ice unique) dealt the most damage, so ice is the
#	main element, even though the common tower dealt more
#	damage than... nothing. Common tower id 1 is not ice.
	const TAITA_ID: int = 215
	var taita: Tower = _place_tower(TAITA_ID, player, position_list[0])
	taita._damage_dealt_total = 1000000.0
	var common: Tower = _place_tower(1, player, position_list[1])
	common._damage_dealt_total = 5000000.0
	await get_tree().process_frame

#	Wave panel: hint tags must never show up as raw text,
#	whatever specials the waves have. Show all waves at once
#	so that all kinds of specials are included.
	var wave_status: WaveStatus = _find_node_of_type(game_scene, WaveStatus)
	var all_waves: Array[Wave] = []
	all_waves.assign(player._wave_spawner._wave_list)
	wave_status._show_wave_list(all_waves)
	var wave_text: String = wave_status._label.get_parsed_text()
	var special_count: int = 0
	for wave in all_waves:
		special_count += wave.get_specials().size()
	var has_raw_tags: bool = wave_text.contains("[hint") || wave_text.contains("[/hint]") || wave_text.contains("[cell]") || wave_text.contains("[lb]")
	_check("wave panel shows %d waves with %d specials without raw tags" % [all_waves.size(), special_count], !has_raw_tags && all_waves.size() > 0)
	var tricky_label: RichTextLabel = RichTextLabel.new()
	tricky_label.bbcode_enabled = true
	add_child(tricky_label)
	tricky_label.append_text("[hint=%s]X[/hint]" % Utils.quote_bbcode_param("the attacker's \"best\" [lb]chance[/b]\nline two"))
	_check("hint with apostrophe, quotes and brackets parses", tricky_label.get_parsed_text() == "X")
	tricky_label.queue_free()

#	Portal damage: final wave creeps hurt like their normal
#	counterparts, other challenge waves don't hurt at all
	var test_creep: Creep = Creep.new()
	test_creep._player = player
	test_creep.set_base_health(1000)
	test_creep._size = CreepSize.enm.CHALLENGE_BOSS
	test_creep._spawn_level = Globals.get_wave_count()
	var final_boss_damage: float = test_creep.get_damage_to_portal()
	test_creep._size = CreepSize.enm.BOSS
	test_creep._spawn_level = 30
	var normal_boss_damage: float = test_creep.get_damage_to_portal()
	test_creep._size = CreepSize.enm.CHALLENGE_MASS
	test_creep._spawn_level = Globals.get_wave_count()
	var final_mass_damage: float = test_creep.get_damage_to_portal()
	test_creep._size = CreepSize.enm.CHALLENGE_BOSS
	test_creep._spawn_level = 40
	var challenge_damage: float = test_creep.get_damage_to_portal()
	test_creep.free()
	_log("portal damage: final boss %.1f%%, normal boss %.1f%%, final mass %.1f%%, challenge %.1f%%" % [final_boss_damage, normal_boss_damage, final_mass_damage, challenge_damage])
	_check("final boss leak costs lives like a normal boss, not instant loss", final_boss_damage == normal_boss_damage && final_boss_damage < 100.0 && final_boss_damage > 0.0)
	_check("final wave challenge mass costs lives like mass", final_mass_damage > 0.0 && final_mass_damage < normal_boss_damage)
	_check("other challenge waves cost no lives", challenge_damage == 0.0)

	var main_element: int = RoguelikeRewards.determine_main_element(player)
	_check("main element is ice (top unique, not top tower)", main_element == Element.enm.ICE)
	var most_damage: Tower = RoguelikeRewards.get_top_tower(player, false)
	var defeat_info: Dictionary = RoguelikeRewards.get_defeat_info(player)
	var all_damage: Array = Utils.get_tower_list().filter(func(tower: Tower) -> bool: return tower.get_player() == player).map(func(tower: Tower) -> float: return tower.get_total_damage())
	_check("the run's best tower is the one with the most damage (%s, %.0f of %s)" % [TowerProperties.get_display_name(defeat_info["top_tower_id"]), most_damage.get_total_damage(), all_damage], defeat_info["top_tower_id"] == most_damage.get_id() && most_damage.get_total_damage() == all_damage.max() && most_damage.get_rarity() != Rarity.enm.UNIQUE)

#	NOTE: lambdas can't reassign outer variables, so
#	capture the summary into an array
	var captured: Array = []
	EventBus.roguelike_rewards_granted.connect(func(s: Dictionary): captured.append(s))
	player.get_team()._do_game_win()
	await get_tree().create_timer(0.5).timeout
	var summary: Dictionary = captured[0] if !captured.is_empty() else {}

	_log("rewards: %s" % str(summary))
	_check("1 ice tower unlocked", summary.get("main_towers", []).size() == 1 && TowerProperties.get_element(summary["main_towers"][0]) == Element.enm.ICE)
	_check("1 random tower unlocked", summary.get("random_towers", []).size() == 1)
	_check("2 new families in profile", Progression.get_unlocked_unique_families().size() == families_before + 2)
	_check("second worker unlocked", Progression.get_hero_unlock_count() == 2 && summary.get("heroes", []) == [2])
	_check("120 mode unlocked", Progression.is_wave_count_unlocked(Constants.WAVE_COUNT_FULL))
	_check("win counted", Progression.get_win_count(Constants.WAVE_COUNT_TRIAL) == 1)
	_check("no paragon points yet", Progression.get_paragon_points() == 0)
	_check("victory panel shown", _find_node_of_type(get_tree().root, RunEndPanel) != null)
	var zoom_before: float = game_scene._camera_controller._current_zoom_value
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	game_scene._camera_controller._unhandled_input(wheel)
	_check("no scroll zoom under the victory screen", game_scene._camera_controller._current_zoom_value == zoom_before)
	var victory_panel: RunEndPanel = _find_node_of_type(get_tree().root, RunEndPanel)
	_check("the victory icons have an \"Unlocked\" title", victory_panel != null && victory_panel._icon_title.visible && victory_panel._icon_title.text == "Unlocked")
	var victory_text: String = victory_panel._text_label.text
	_check("the victory text doesn't list the unlocks again", !victory_text.contains("New towers") && !victory_text.contains("New workers"))
	var first_tooltip: String = victory_panel._icon_row.get_child(0).tooltip_text
	_check("hovering a tower icon shows its tooltip", first_tooltip.contains(TowerProperties.get_display_name(summary["main_towers"][0])))

#	A victory with a new map, with a tooltip showing, for the screenshot
	victory_panel.queue_free()
	var map_summary: Dictionary = summary.duplicate()
	map_summary["new_map"] = 1
	var map_panel: RunEndPanel = RunEndPanel.make_victory(map_summary)
	victory_panel.get_parent().add_child(map_panel)
	var map_icon: Control = map_panel._icon_row.get_child(-1)
	_check("the new map is one of the unlocks, with a tooltip", map_panel._icon_row.get_child_count() == 4 && map_icon.tooltip_text.contains(MapLadder.get_display_name(1)))
	await get_tree().create_timer(0.3).timeout
#	The real hover tooltip, from a mouse move sent to the game
#	(the OS cursor doesn't move)
	for icon_index in [0, 2, 3]:
		var icon: Control = map_panel._icon_row.get_child(icon_index)
		for offset in [Vector2(-4, 0), Vector2.ZERO]:
			var motion: InputEventMouseMotion = InputEventMouseMotion.new()
			motion.position = get_viewport().get_final_transform() * (icon.get_global_transform_with_canvas() * (icon.size / 2 + offset))
			motion.global_position = motion.position
			get_viewport().push_input(motion)
			await get_tree().process_frame
		await get_tree().create_timer(1.2).timeout
		await _save_screenshot(OS.get_user_data_dir().path_join("test_victory_tooltip_%d.png" % icon_index))
	map_panel.queue_free()

#	Only a win with one of the newest workers unlocks more.
#	Now 2 are unlocked and the 2nd is the newest.
	var hero_line: Array[int] = Progression.get_hero_line()
	var old_worker_summary: Dictionary = RoguelikeRewards.grant_for_win(Constants.WAVE_COUNT_TRIAL, Element.enm.ICE, Globals.local_rng, hero_line[0])
	_check("a win with an older worker unlocks no worker", Progression.get_hero_unlock_count() == 2 && old_worker_summary["heroes"].is_empty() && old_worker_summary["heroes_needed"] == [hero_line[1]])
	_check("the rewards say which worker is needed", RoguelikeRewards.summary_to_text(old_worker_summary).contains(BuilderProperties.get_display_name(hero_line[1])))
	var newest_summary: Dictionary = RoguelikeRewards.grant_for_win(Constants.WAVE_COUNT_FULL, Element.enm.ICE, Globals.local_rng, hero_line[1])
	_check("a win with the newest worker unlocks 2 more", Progression.get_hero_unlock_count() == 4 && Progression.get_newest_heroes() == [hero_line[2], hero_line[3]])
	var second_summary: Dictionary = RoguelikeRewards.grant_for_win(Constants.WAVE_COUNT_TRIAL, Element.enm.ICE, Globals.local_rng, hero_line[2])
	_check("either of the 2 newest unlocks the next", Progression.get_hero_unlock_count() == 5 && Progression.get_newest_heroes() == [hero_line[4]] && !Progression.can_unlock_heroes_with(hero_line[3]))

#	Main element fully unlocked: its reward becomes a random
#	tower, so winning 80 gives 2 random towers
	for family_id in Progression.get_locked_unique_families(Element.enm.NATURE):
		Progression.unlock_family(family_id)
	var nature_summary: Dictionary = RoguelikeRewards.grant_for_win(Constants.WAVE_COUNT_TRIAL, Element.enm.NATURE, Globals.local_rng)
	_check("nature maxed: 0 nature towers, 2 random towers", nature_summary["main_towers"].is_empty() && nature_summary["random_towers"].size() == 2)

#	Nothing left to unlock: rewards turn into paragon points
	for family_id in Progression.get_locked_unique_families():
		Progression.unlock_family(family_id)
	Progression.unlock_next_heroes(100)
	var points_before: int = Progression.get_paragon_points()
	var maxed_summary: Dictionary = RoguelikeRewards.grant_for_win(Constants.WAVE_COUNT_EPIC, Element.enm.ICE, Globals.local_rng)
	var expected_points: int = (2 + 3 + 3) * RoguelikeRewards.POINTS_PER_MISSED_REWARD[Constants.WAVE_COUNT_EPIC]
	_check("maxed profile gets %d paragon points" % expected_points, maxed_summary["paragon_points"] == expected_points && Progression.get_paragon_points() == points_before + expected_points)
	_check("winning 360 unlocks infinite", Progression.is_wave_count_unlocked(Constants.WAVE_COUNT_INFINITE))

	Progression.reset_active_profile()
	game_scene._cleanup_all_objects()
	_log("WIN TEST DONE")
	get_tree().quit()


func _place_tower(tower_id: int, player: Player, pos: Vector2) -> Tower:
	var tower: Tower = Tower.make(tower_id, player)
	var build_position_canvas: Vector2 = VectorUtils.snap_canvas_pos_to_buildable_pos(pos)
	build_position_canvas.y += Constants.TILE_SIZE.y
	tower.set_position_wc3_2d(VectorUtils.canvas_to_wc3_2d(build_position_canvas))
	Utils.add_object_to_world(tower)

	return tower


# Prints creep health in infinite mode compared to normal
# modes, to help tune difficulty
func _print_health_curve():
	var original_wave_count: int = Globals._wave_count
	_log("health curve (normal armor, beginner):")
	for level in [80, 120, 160, 200, 220, 240, 250, 260, 270, 280, 300, 360]:
		Globals._wave_count = Constants.WAVE_COUNT_EPIC
		var normal_hp: float = Wave._calculate_base_hp(level, Difficulty.enm.BEGINNER, ArmorType.enm.LUA)
		Globals._wave_count = Constants.WAVE_COUNT_INFINITE
		var infinite_hp: float = Wave._calculate_base_hp(level, Difficulty.enm.BEGINNER, ArmorType.enm.LUA)
		_log("  wave %3d: normal %12.0f  infinite %14.0f  (x%.1f)" % [level, normal_hp, infinite_hp, infinite_hp / normal_hp])
	Globals._wave_count = original_wave_count


func _check(description: String, condition: bool):
	_log("%s: %s" % ["OK" if condition else "FAIL", description])


# Checks that every player's tower stash only contains
# unique towers which that player has unlocked.
func _check_unlocked_towers(local_player: Player):
	for player in PlayerManager.get_player_list():
		var unique_count: int = 0
		var bad_list: Array = []
		for tower_id in player.get_tower_stash().get_towers().keys():
			if TowerProperties.get_rarity(tower_id) != Rarity.enm.UNIQUE:
				continue

			unique_count += 1
			if !player.is_tower_unlocked(tower_id):
				bad_list.append(tower_id)

		var who: String = "local" if player == local_player else "remote"
		var result: String = "OK" if bad_list.is_empty() else "FAIL %s" % str(bad_list)
		_log("unlock check %s player: %d unique towers in stash, %s" % [who, unique_count, result])


func _find_build_positions(map: Map, build_space: BuildSpace, player: Player) -> Array[Vector2]:
	var result: Array[Vector2] = []
	var area: BuildableArea = map._get_buildable_area(player)
#	Build together: the build area is the first player's, the
#	others build from the other end of it
	var build_together: bool = Globals.is_shared(MatchConfig.SHARE_BUILD)
	if build_together:
		area = map._get_buildable_area(player.get_team().get_players()[0])
	if area == null:
		return result

	var cells: Array[Vector2i] = area.get_used_cells()
	cells.sort()
	if build_together && player != player.get_team().get_players()[0]:
		cells.reverse()

	for cell in cells:
		var pos: Vector2 = area.to_global(area.map_to_local(cell))
		if !build_space.can_build_at_pos(player, pos):
			continue

		var too_close: bool = false
		for other in result:
			if other.distance_to(pos) < Constants.TILE_SIZE.x:
				too_close = true
				break

		if !too_close:
			result.append(pos)

	return result


func _find_cheap_towers() -> Array:
	var result: Array = []
	for tower_id in TowerProperties.get_tower_id_list():
		if TowerProperties.get_tier(tower_id) == 1:
			result.append(tower_id)

	result.sort_custom(func(a, b): return TowerProperties.get_cost(a) < TowerProperties.get_cost(b))

	return result


func _count_towers(player: Player) -> int:
	var count: int = 0
	for tower in get_tree().get_nodes_in_group("towers"):
		if tower is Tower && tower.get_player() == player:
			count += 1

	return count


func _wait_for_node_of_type(type: Variant) -> Node:
	while true:
		var found: Node = _find_node_of_type(get_tree().root, type)
#		NOTE: wait until the whole scene is ready, not just the
#		found node, so that sibling menus are set up
		var scene_is_ready: bool = get_tree().current_scene != null && get_tree().current_scene.is_node_ready()
		if found != null && scene_is_ready:
			return found

		await get_tree().create_timer(0.2).timeout

	return null


func _find_node_of_type(node: Node, type: Variant) -> Node:
	if is_instance_of(node, type):
		return node

	for child in node.get_children():
		var found: Node = _find_node_of_type(child, type)
		if found != null:
			return found

	return null


func _find_nodes_of_type(node: Node, type: Variant) -> Array:
	var result: Array = []
	if is_instance_of(node, type):
		result.append(node)
	for child in node.get_children():
		result.append_array(_find_nodes_of_type(child, type))

	return result


func _parse_user_args() -> Dictionary:
	var result: Dictionary = {}
	for arg in OS.get_cmdline_user_args():
		var parts: PackedStringArray = arg.lstrip("-").split("=", true, 1)
		result[parts[0]] = parts[1] if parts.size() > 1 else ""

	return result


func _log(text: String):
	print("[lan-test %s] %s" % [_role, text])


func _is_centered(control: Control) -> bool:
	var screen_center: Vector2 = get_viewport().get_visible_rect().size / 2
	var control_center: Vector2 = control.get_global_rect().get_center()
	var distance: float = control_center.distance_to(screen_center)
	_log("panel center %s, screen center %s" % [control_center, screen_center])

	return distance < 2.0


# Builds all towers with animated art next to each other,
# saves screenshots of every animation frame, then plays
# waves so the attacks can be watched. Run with
# "--lan-test=tower_art --lan-test-duration=<seconds>".
func _run_tower_art_test(duration_sec: float):
	_screenshot_base = OS.get_user_data_dir().path_join("test_tower_art")
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout

	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	var game_client: GameClient = game_scene._game_client
	await game_client.received_first_timeslot
	await get_tree().create_timer(1.5).timeout

	var player: Player = PlayerManager.get_local_player()

#	Tier 1 of every tower family with animated art
	var tower_id_list: Array = []
	for tower_id in TowerProperties.get_tower_id_list():
		if TowerProperties.get_tier(tower_id) != 1:
			continue
		var sprite_scene: PackedScene = load(TowerProperties.get_sprite_path(tower_id))
		var sprite: Node = sprite_scene.instantiate()
		if sprite is AnimatedTowerSprite:
			tower_id_list.append(tower_id)
		sprite.free()
	_log("towers with animated art: %d" % tower_id_list.size())

#	Next to each other, in the middle of the build area
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var center: Vector2 = position_list[position_list.size() / 2]
	position_list.sort_custom(func(a, b): return a.distance_to(center) < b.distance_to(center))

	var tower_list: Array[Tower] = []
	var used_positions: Array[Vector2] = []
	for pos in position_list:
		if tower_list.size() == tower_id_list.size():
			break
		var too_close: bool = used_positions.any(func(other): return other.distance_to(pos) < Constants.TILE_SIZE.x * 1.2)
		if too_close:
			continue
		used_positions.append(pos)
		tower_list.append(_place_tower(tower_id_list[tower_list.size()], player, pos))

	game_scene._camera.position = center
	await get_tree().create_timer(1.5).timeout

#	One screenshot per frame, all towers showing the same frame
	var frame_count: int = 0
	for tower in tower_list:
		if tower._sprite is AnimatedTowerSprite:
			frame_count = maxi(frame_count, tower._sprite.frames.size())

	for frame_index in range(frame_count):
		for tower in tower_list:
			var sprite: AnimatedTowerSprite = tower._sprite as AnimatedTowerSprite
			if sprite != null && frame_index < sprite.frames.size():
				sprite.texture = sprite.frames[frame_index]
		await _save_screenshot(_screenshot_base + "_frame%d.png" % (frame_index + 1))

	for tower in tower_list:
		var sprite: AnimatedTowerSprite = tower._sprite as AnimatedTowerSprite
		if sprite != null:
			sprite.texture = sprite.frames[0]

#	All towers face a target on their left: towers drawn
#	attacking to the right are mirrored
	var flip_ok: bool = true
	for tower in tower_list:
		var sprite: AnimatedTowerSprite = tower._sprite as AnimatedTowerSprite
		if sprite == null:
			continue
		sprite.face_towards(tower.get_visual_position() + Vector2(-300, 0))
		flip_ok = flip_ok && sprite.facing != 0 && sprite.flip_h == (sprite.facing == 1)
	_check("all towers turn to face a target on their left", flip_ok)
	await _save_screenshot(_screenshot_base + "_facing_left.png")
	for tower in tower_list:
		var sprite: AnimatedTowerSprite = tower._sprite as AnimatedTowerSprite
		if sprite != null:
			sprite.face_towards(tower.get_visual_position() + Vector2(300, 0))

#	Level up text, next to a tower that only gains exp
	if tower_list.size() >= 2:
		tower_list[0].add_exp_flat(1.0)
		tower_list[1].add_exp_flat(Experience.get_exp_for_level(2))
		await get_tree().create_timer(0.8).timeout
		await _save_screenshot(_screenshot_base + "_level_up.png")

#	Autooil buttons: sharpness to tower A, then to tower B
#	(which turns it off for A), then off on B
	var tower_a: Tower = tower_list[0]
	var tower_b: Tower = tower_list[1]
	EventBus.player_requested_autooil.emit(tower_a, "sharpness")
	await get_tree().create_timer(0.5).timeout
	var on_a: bool = player.get_autooil_tower_for_type("sharpness") == tower_a
	EventBus.player_requested_autooil.emit(tower_b, "sharpness")
	await get_tree().create_timer(0.5).timeout
	var moved_to_b: bool = player.get_autooil_tower_for_type("sharpness") == tower_b
	EventBus.player_requested_autooil.emit(tower_b, "magic")
	await get_tree().create_timer(0.5).timeout
	game_scene._select_unit.set_selected_unit(tower_b)
	var mini_details: TowerMiniDetails = game_scene._hud._unit_menu._tower_mini_details
	mini_details.current_tab = mini_details.get_tab_count() - 1
	await get_tree().create_timer(0.5).timeout
	var button_lit: bool = mini_details._autooil_buttons["sharpness"].modulate == Color.WHITE
	var other_dim: bool = mini_details._autooil_buttons["lore"].modulate != Color.WHITE
	await _save_screenshot(_screenshot_base + "_autooil.png")
	var sharpness_tooltip: String = mini_details._autooil_buttons["sharpness"].tooltip_text
	_log("autooil tooltip: %s" % sharpness_tooltip.replace("\n", " | "))
	_check("autooil tooltip says what the oils give", sharpness_tooltip.contains("damage"))
	EventBus.player_requested_autooil.emit(tower_b, "sharpness")
	await get_tree().create_timer(0.5).timeout
	var turned_off: bool = player.get_autooil_tower_for_type("sharpness") == null
	_check("autooil: on for A, moves to B, button lit on B, off again", on_a && moved_to_b && button_lit && other_dim && turned_off)
	game_scene._select_unit.set_selected_unit(null)

#	Every attacking tower has its own attack object
	var without_object: Array = []
	for tower in tower_list:
		if TowerProperties.get_attack_enabled(tower.get_id()) && !tower._has_attack_object() && !TowerProperties.get_missile_use_lightning_visual(tower.get_id()):
			without_object.append(tower.get_display_name())
	_check("attacking towers have an attack object (without: %s)" % str(without_object), without_object.is_empty())

#	Attack objects flying in 8 directions, at game scale: one
#	row each of "point", "spin" and "loop" objects
	var showcase: Node2D = Node2D.new()
	tower_list[0].get_parent().add_child(showcase)
	showcase.z_index = 100
	var samples: Array = [
		["fire", "burning_watchtower", "forest_archer", "lich_king", "zeus", "small_pocket_rocket", "chaos_warlock", "sniper"],
		["spin", "abominable_snowman", "cold_troll", "witch_doctor", "glaive_master", "bomb_turret", "coconut_sapling", "village_witch"],
		["loop", "dreadlord", "mister_fireflies", "shadow", "portal_to_swine_purgatory", "haunted_rubble", "phantom", "drake_whisperer"],
	]
	var moving: Array = []
	var camera_center: Vector2 = game_scene._camera.get_screen_center_position()
	for row in range(samples.size()):
		var slugs: Array = samples[row].slice(1)
		if row == 0:
			slugs = ["broken_fire_pit"] + slugs
		for i in range(slugs.size()):
			var path: String = Tower.ATTACK_OBJECT_DIR.path_join(slugs[i] + ".tscn")
			if !ResourceLoader.exists(path):
				continue
			var visual: Node2D = load(path).instantiate()
			showcase.add_child(visual)
			var direction: Vector2 = Vector2.RIGHT.rotated(TAU * i / 8.0)
			var start: Vector2 = camera_center + Vector2((i - 3.5) * 150, (row - 1) * 170)
			moving.append([visual, start, direction])
	for step in range(30):
		for entry in moving:
			entry[0].position = entry[1] + entry[2] * (step - 15) * 2.0
		await get_tree().process_frame
	await _save_screenshot(_screenshot_base + "_objects.png")
	showcase.queue_free()

#	Play waves so the towers attack creeps
	game_client.add_action(ActionChat.make(ChatCommands.READY[0]))
	var start_time: float = Time.get_ticks_msec() / 1000.0
	var screenshot_count: int = 0
	while Time.get_ticks_msec() / 1000.0 - start_time < duration_sec:
		await get_tree().create_timer(0.25).timeout

		var team: Team = player.get_team()
		if !team.get_wave_is_in_progress() && !team.get_start_wave_action_is_on_cooldown() && !team.finished_the_game():
			game_client.add_action(ActionStartNextWave.make())

#		A few screenshots while towers are attacking
		var attacking: bool = tower_list.any(func(t): return t._sprite is AnimatedTowerSprite && t._sprite._playing)
		if attacking && screenshot_count < 6:
			screenshot_count += 1
			await _save_screenshot(_screenshot_base + "_live%d.png" % screenshot_count)
			await get_tree().create_timer(1.0).timeout

	_log("DONE")
	game_scene._cleanup_all_objects()
	get_tree().quit()


# Measures how heavy the game is: an infinite game with many
# towers of all tiers around the path, waves started back to
# back, logging frame rate, frame time, memory and object
# counts. Run with
# "--lan-test=stress --lan-test-duration=<seconds> --lan-test-speed=<1-3>".
func _run_stress_test(duration_sec: float, speed: int):
#	NOTE: no V-Sync, to see how much room there is above the
#	monitor's refresh rate
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().process_frame

	Progression.reset_active_profile()
	Progression.unlock_wave_count(Constants.WAVE_COUNT_INFINITE)
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_INFINITE, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 12345, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	var game_client: GameClient = game_scene._game_client
	await game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var team: Team = player.get_team()
	team._lives = 1000000.0

	var tower_id_list: Array = TowerProperties.get_tower_id_list().duplicate()
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(tower_id_list.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var swap: Variant = tower_id_list[i]
		tower_id_list[i] = tower_id_list[j]
		tower_id_list[j] = swap

	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower_count: int = mini(STRESS_TOWER_COUNT, mini(position_list.size(), tower_id_list.size()))
	for i in range(tower_count):
		_place_tower(tower_id_list[i], player, position_list[i])
	_log("placed %d towers" % tower_count)

	Globals.set_update_ticks_per_physics_tick(speed)
	game_client.add_action(ActionChat.make(ChatCommands.READY[0]))

	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	var hitch_done: bool = false
	var fps_list: Array[float] = []
	var start_time: float = Time.get_ticks_msec() / 1000.0
	var next_log: float = 5.0
	while Time.get_ticks_msec() / 1000.0 - start_time < duration_sec:
		await get_tree().create_timer(0.25).timeout
		if !team.get_wave_is_in_progress() && !team.get_start_wave_action_is_on_cooldown():
			game_client.add_action(ActionStartNextWave.make())

		var elapsed: float = Time.get_ticks_msec() / 1000.0 - start_time
#		A long frame halfway, like coming back to the game after
#		alt-tab, to check that the game recovers from it
		if _parse_user_args().has("lan-test-hitch") && !hitch_done && elapsed >= duration_sec / 2:
			hitch_done = true
			_log("HITCH: freezing for 1.5 seconds")
			OS.delay_msec(1500)
		fps_list.append(Engine.get_frames_per_second())
		if elapsed >= next_log:
			next_log += 5.0
			var viewport_rid: RID = get_viewport().get_viewport_rid()
			var effect_count: int = game_scene.get_node("World/EffectsContainer").get_child_count()
			var floating_text_count: int = get_tree().root.find_children("*", "FloatingText", true, false).size()
			_log("t=%3ds wave %d fps %d physics %.1fms frame %.1fms gpu %.1fms cpu render %.1fms draw calls %d creeps %d projectiles %d effects %d texts %d memory %dMB video %dMB" % [elapsed, team.get_level(), Engine.get_frames_per_second(), Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PROCESS) * 1000, RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid), RenderingServer.viewport_get_measured_render_time_cpu(viewport_rid), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Utils.get_creep_list().size(), get_tree().get_nodes_in_group("projectiles").size(), effect_count, floating_text_count, Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576])

	fps_list.sort()
	_log("STRESS DONE: fps lowest %d, 5%% low %d, median %d" % [fps_list[0], fps_list[fps_list.size() / 20], fps_list[fps_list.size() / 2]])
	game_scene._cleanup_all_objects()
	get_tree().quit()


# Late game load: unique towers with huge damage, crits and
# multicrit and full inventories, and a stream of creeps with
# enough health to keep them all busy. Logs frame times and how
# many things are on screen, to find what slows the game down
# late in a run. Run with "--lan-test=late", optionally with
# "--lan-test-duration=60", "--lan-test-speed=1",
# "--lan-test-attack-speed=3" (+300% on every tower),
# "--lan-test-performance" (Performance graphics) and
# "--lan-test-probe" (shows where the time goes).
const LATE_TOWER_IDS: Array[int] = [141, 266]
const LATE_TOWER_COUNT: int = 24
const LATE_CREEP_TARGET: int = 140
const LATE_CREEP_HEALTH: float = 1.0e15

func _run_late_game_test(duration_sec: float, speed: int):
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().process_frame

	var graphics: Settings.GraphicsQuality = Settings.GraphicsQuality.PERFORMANCE if _parse_user_args().has("lan-test-performance") else Settings.GraphicsQuality.QUALITY
	Settings.set_setting(Settings.GRAPHICS_QUALITY, graphics)
	Progression.reset_active_profile()
	Progression.unlock_wave_count(Constants.WAVE_COUNT_INFINITE)
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_INFINITE, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 12345, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	var game_client: GameClient = game_scene._game_client
	await game_client.received_first_timeslot
#	With a fixed number of ticks the test ticks the game itself
	var fixed_tick_count: int = int(_parse_user_args().get("lan-test-ticks", "0"))
	if fixed_tick_count > 0:
		game_client.set_physics_process(false)
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var team: Team = player.get_team()
	team._lives = 1.0e12
#	Extra attack speed on top, 3.0 is +300%. Shadow makes
#	orbs on attack, so this makes a lot more of them.
	var attack_speed_bonus: float = float(_parse_user_args().get("lan-test-attack-speed", "0"))

#	Towers: the unique damage dealers, maxed out
	var regular_items: Array = ItemProperties.get_item_id_list().filter(func(id): return ItemProperties.get_type(id) == ItemType.enm.REGULAR)
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = 11
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower_count: int = mini(LATE_TOWER_COUNT, position_list.size())
	var tower_list: Array[Tower] = []
	for i in range(tower_count):
		var tower: Tower = _place_tower(LATE_TOWER_IDS[i % LATE_TOWER_IDS.size()], player, position_list[i])
		tower_list.append(tower)
	await get_tree().process_frame
	for tower in tower_list:
		tower.set_level(25)
		tower.modify_property(ModificationType.enm.MOD_DAMAGE_ADD_PERC, 500.0)
		tower.modify_property(ModificationType.enm.MOD_ATK_CRIT_CHANCE, 0.9)
		tower.modify_property(ModificationType.enm.MOD_ATK_CRIT_DAMAGE, 20.0)
		tower.modify_property(ModificationType.enm.MOD_MULTICRIT_COUNT, 10.0)
		tower.modify_property(ModificationType.enm.MOD_ATTACKSPEED, attack_speed_bonus)
		var container: ItemContainer = tower.get_item_container()
		while container.have_item_space():
			var item: Item = Item.make(regular_items[rng.randi_range(0, regular_items.size() - 1)], player)
			container.add_item(item)
	_log("placed %d towers (gatling gun and shadow), level 25, huge damage and multicrit, full inventories, +%d%% attack speed, graphics %s" % [tower_count, attack_speed_bonus * 100, "performance" if Settings.is_performance_mode() else "quality"])

	Globals.set_update_ticks_per_physics_tick(speed)
	team.set_waves_paused(true)
	var creep_path: Path2D = Utils.find_creep_path(player, false)
	var creep_scene: PackedScene = Preloads.creep_scenes["OrcMass"]

	if fixed_tick_count > 0:
		await _run_late_game_ticks(fixed_tick_count, game_client, player, creep_scene, creep_path)
		game_scene._cleanup_all_objects()
		get_tree().quit()

		return

	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
#	NOTE: the probe slows the game down a little, so it's only on
#	with "--lan-test-probe"
	PerfProbe.enabled = _parse_user_args().has("lan-test-probe")
	var frame_ms_list: Array[float] = []
	var start_time: float = Time.get_ticks_msec() / 1000.0
	var next_log: float = 5.0
	var last_frame_usec: int = Time.get_ticks_usec()
	var start_tick: int = game_client.get_current_tick()
	while Time.get_ticks_msec() / 1000.0 - start_time < duration_sec:
		await get_tree().process_frame
		var now_usec: int = Time.get_ticks_usec()
		frame_ms_list.append((now_usec - last_frame_usec) / 1000.0)
		last_frame_usec = now_usec

#		Keep the screen full of creeps
		var creep_count: int = Utils.get_creep_list().size()
		for i in range(mini(4, LATE_CREEP_TARGET - creep_count)):
			var creep: Creep = creep_scene.instantiate()
			creep.set_properties(creep_path, player, CreepSize.enm.MASS, ArmorType.enm.HEL, CreepCategory.enm.ORC, LATE_CREEP_HEALTH, 50.0, 200)
			creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, 0))
			Utils.add_object_to_world(creep)

		var elapsed: float = Time.get_ticks_msec() / 1000.0 - start_time
		if elapsed >= next_log:
			next_log += 5.0
			var recent: Array[float] = frame_ms_list.slice(-300)
			recent.sort()
			var viewport_rid: RID = get_viewport().get_viewport_rid()
			var effect_count: int = game_scene.get_node("World/EffectsContainer").get_child_count()
			var floating_text_count: int = player._floating_text_container.get_child_count()
			for line in PerfProbe.take_report(25):
				_log("    " + line)
			var timer_owners: Dictionary = {}
			var stopped_timers: int = 0
			for timer in get_tree().get_nodes_in_group("manual_timers"):
				var key: String = PerfProbe.get_key_for(timer.get_parent()) if timer.get_parent() != null else "none"
				timer_owners[key] = timer_owners.get(key, 0) + 1
				if timer.is_stopped():
					stopped_timers += 1
			var owner_keys: Array = timer_owners.keys()
			owner_keys.sort_custom(func(x, y): return timer_owners[x] > timer_owners[y])
			_log("    timers %d (%d stopped): %s" % [get_tree().get_nodes_in_group("manual_timers").size(), stopped_timers, ", ".join(owner_keys.slice(0, 6).map(func(k): return "%s %d" % [k, timer_owners[k]]))])
			_log("t=%3ds fps %d frame median %.1fms worst %.1fms process %.1fms physics %.1fms gpu %.1fms draw calls %d nodes %d creeps %d projectiles %d effects %d texts %d" % [elapsed, Engine.get_frames_per_second(), recent[recent.size() / 2], recent[-1], Performance.get_monitor(Performance.TIME_PROCESS) * 1000, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000, RenderingServer.viewport_get_measured_render_time_gpu(viewport_rid), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Utils.get_creep_list().size(), get_tree().get_nodes_in_group("projectiles").size(), effect_count, floating_text_count])

	if PerfProbe.enabled:
#		Which nodes run code every frame
		var processing: Dictionary = {}
		for node in get_tree().root.find_children("*", "", true, false):
			if node.is_processing() || node.is_physics_processing():
				var key: String = PerfProbe.get_key_for(node)
				processing[key] = processing.get(key, 0) + 1
		var keys: Array = processing.keys()
		keys.sort_custom(func(x, y): return processing[x] > processing[y])
		_log("processing every frame: " + ", ".join(keys.slice(0, 20).map(func(k): return "%s %d" % [k, processing[k]])))
	await _save_screenshot(OS.get_user_data_dir().path_join("test_late_game.png"))
	frame_ms_list = frame_ms_list.slice(frame_ms_list.size() / 5)
	frame_ms_list.sort()
	var count: int = frame_ms_list.size()
	_log("game speed: %.2fx on average" % ((game_client.get_current_tick() - start_tick) / duration_sec / GameClient.TICKS_PER_SECOND))
	_log("LATE DONE: frames %d, median %.1fms (%d fps), 95%% %.1fms, 99%% %.1fms, worst %.1fms" % [count, frame_ms_list[count / 2], roundi(1000.0 / frame_ms_list[count / 2]), frame_ms_list[count * 95 / 100], frame_ms_list[count * 99 / 100], frame_ms_list[-1]])
	game_scene._cleanup_all_objects()
	get_tree().quit()


# Runs a fixed number of game ticks from the same seed, then
# prints the time per tick and a fingerprint of the game state.
# An optimization which doesn't change the gameplay gives the
# same fingerprint as before. Run in a window, with
# "--lan-test=late --lan-test-ticks=450".
func _run_late_game_ticks(tick_count: int, game_client: GameClient, player: Player, creep_scene: PackedScene, creep_path: Path2D):
	PerfProbe.enabled = _parse_user_args().has("lan-test-probe")
	var usec_list: Array[int] = []
	var fingerprint: int = 0
	for tick in range(tick_count):
		var missing: int = LATE_CREEP_TARGET - Utils.get_creep_list().size()
		for i in range(mini(4, missing)):
			var creep: Creep = creep_scene.instantiate()
			creep.set_properties(creep_path, player, CreepSize.enm.MASS, ArmorType.enm.HEL, CreepCategory.enm.ORC, LATE_CREEP_HEALTH, 50.0, 200)
			creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, 0))
			Utils.add_object_to_world(creep)

		var start_usec: int = Time.get_ticks_usec()
		game_client._update_state()
		game_client._current_tick += 1
		usec_list.append(Time.get_ticks_usec() - start_usec)

		var state: Array = [fingerprint, Globals.synced_rng.state, player.get_total_damage()]
		for creep in Utils.get_creep_list():
			state.append(creep.get_health())
			state.append(creep.get_mana())
			state.append(creep.get_position_wc3())
			state.append(creep.get_unit_facing())
		for projectile in get_tree().get_nodes_in_group("projectiles"):
			state.append(projectile.get_position_wc3())
			state.append(projectile.get_direction())
		for tower in Utils.get_tower_list():
			state.append(tower.get_mana())
			state.append(tower.get_exp())
		fingerprint = hash(state)
		if (tick + 1) % 150 == 0:
			var recent: Array[int] = usec_list.slice(-150)
			_log("tick %d: %.1fms per tick, projectiles %d, fingerprint %d, damage %.0f" % [tick + 1, recent.reduce(func(sum, value): return sum + value, 0) / 150000.0, get_tree().get_nodes_in_group("projectiles").size(), fingerprint, player.get_total_damage()])
			for line in PerfProbe.take_report(14):
				_log("    " + line)

		await get_tree().process_frame


# Screenshots of the map at a few places, zoomed out and in, to
# check the map painting. Run with "--lan-test=map".
func _run_map_screenshots():
	_screenshot_base = OS.get_user_data_dir().path_join("test_map")
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().process_frame
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map)

	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	game_scene._hud.visible = false

	var camera: Camera2D = game_scene._camera
	camera.position_smoothing_enabled = false
	var player: Player = PlayerManager.get_local_player()
	var build_center: Vector2 = camera.get_screen_center_position()
	var spots: Dictionary = {
		"portal": Vector2(-3200, 2560),
		"base": build_center,
		"lane": Vector2(2555, -2374).lerp(Vector2(-3200, 2560), 0.35),
	}
	for spot in spots:
		for zoom in [0.5, 1.0]:
			camera.zoom = Vector2(zoom, zoom)
			camera.position = spots[spot]
			for i in range(3):
				await get_tree().process_frame
			await _save_screenshot(_screenshot_base + "_%s_%s.png" % [spot, "far" if zoom < 1 else "near"])

#	Fully zoomed out and in, the way the player zooms
	var camera_controller: CameraController = game_scene._camera_controller
	for zoom_value in [CameraController.ZOOM_MIN, CameraController.ZOOM_MAX]:
		camera_controller._current_zoom_value = zoom_value
		camera_controller.update_zoom()
		camera.position = spots["base"]
		await get_tree().create_timer(0.5).timeout
		await _save_screenshot(_screenshot_base + "_zoom_%s.png" % ("out" if zoom_value < 1 else "in"))
	camera_controller._current_zoom_value = 1.0
	camera_controller.update_zoom()

#	Close-ups of two wall torches, they must face their wall
	var torch_count: int = 0
	var prop_counts: Dictionary = {}
	for prop in game_scene.find_children("*", "Sprite2D", true, false):
		if prop.texture != null && prop.texture.resource_path.contains("art/map/props/"):
			var prop_name: String = prop.texture.resource_path.get_file().get_basename()
			prop_counts[prop_name] = prop_counts.get(prop_name, 0) + 1
	_log("props on the map: %s" % [prop_counts])
	var torch_positions: Array = []
	for prop in game_scene.find_children("*", "Sprite2D", true, false):
		if prop.texture != null && prop.texture.resource_path.ends_with("props/torch.png"):
			torch_positions.append(prop.position.round())
	_log("torches: %s" % [torch_positions])
	if !torch_positions.is_empty():
		var torch_center: Vector2 = Vector2.ZERO
		for torch_pos in torch_positions:
			torch_center += torch_pos / torch_positions.size()
		camera_controller._current_zoom_value = CameraController.ZOOM_MIN
		camera_controller.update_zoom()
		camera.position = torch_center
		await get_tree().create_timer(0.6).timeout
		await _save_screenshot(_screenshot_base + "_torches_all.png")
	for prop in game_scene.find_children("*", "Sprite2D", true, false):
		if torch_count >= 6 || prop.texture == null || !prop.texture.resource_path.ends_with("props/torch.png"):
			continue
		torch_count += 1
		camera_controller._current_zoom_value = CameraController.ZOOM_MAX
		camera_controller.update_zoom()
		camera.position = prop.global_position
		await get_tree().create_timer(0.5).timeout
		await _save_screenshot(_screenshot_base + "_torch%d.png" % torch_count)
	camera_controller._current_zoom_value = 1.0
	camera_controller.update_zoom()

#	Close-ups of the spider webs, they must lie on the wall face
	var web_count: int = 0
	for prop in game_scene.find_children("*", "Sprite2D", true, false):
		if web_count >= 2 || prop.texture == null || !prop.texture.resource_path.ends_with("props/cobweb_spider.png"):
			continue
		web_count += 1
		camera_controller._current_zoom_value = CameraController.ZOOM_MAX
		camera_controller.update_zoom()
		camera.position = prop.global_position
		await get_tree().create_timer(0.5).timeout
		await _save_screenshot(_screenshot_base + "_web%d.png" % web_count)
	camera_controller._current_zoom_value = 1.0
	camera_controller.update_zoom()

#	Where the old map had a plank walkway over a wall, the wall
#	must be straight
	var main_tile_map: TileMap = game_scene._map.get_node("MainTileMap")
	camera.position = main_tile_map.map_to_local(Vector2i(12, -15))
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(_screenshot_base + "_plank_wall.png")

#	Close-ups of the prop scenes (camps, graveyard, ruins)
	var map_props: MapProps = game_scene.find_children("MapProps", "MapProps", true, false).front() if !game_scene.find_children("MapProps", "MapProps", true, false).is_empty() else null
	if map_props != null:
		_log("places on the map: %s" % [map_props._places.map(func(place): return place[0])])
		for i in range(map_props._places.size()):
			camera.position = map_props._places[i][1]
			await get_tree().create_timer(0.5).timeout
			await _save_screenshot(_screenshot_base + "_scene%d.png" % (i + 1))

#	One effect of every type, in a grid, mid-animation
	var effect_samples: Array[String] = ["projectile_explosion_fire", "firelord_death_explode", "cloud_of_fog_cycle", "warstomp_caster", "voodoo_aura", "replenish_mana", "holy_bolt", "monsoon_bolt", "cyclone_target", "shackle", "roots", "raise_skeleton", "stun_visual", "purge_buff_target", "blood_splatter", "immolation_damage", "frost_armor_damage", "death_coil", "build_tower", "charm_target"]
	var sample_colors: Array[Color] = [Color(1.0, 0.55, 0.25), Color(0.5, 0.85, 1.0), Color(0.6, 1.0, 0.45), Color(0.9, 0.55, 1.0)]
	camera.zoom = Vector2.ONE
	camera.position = spots["base"]
	for i in range(3):
		await get_tree().process_frame
	var view_center: Vector2 = camera.get_screen_center_position()
	for i in range(effect_samples.size()):
		var pos: Vector2 = view_center + Vector2((i % 5 - 2) * 230, (i / 5 - 1.5) * 150)
		var effect_id: int = Effect.create_simple("res://src/effects/%s.tscn" % effect_samples[i], pos)
		Effect.set_color(effect_id, sample_colors[i % sample_colors.size()])
	await get_tree().create_timer(0.25).timeout
	await _save_screenshot(_screenshot_base + "_effects.png")

#	One creep of every kind in a row on the road, spawned like
#	the creep spawner does, screenshot at normal and close zoom
	var lineup_player: Player = PlayerManager.get_local_player()
	var ground_path: WavePath = Utils.find_creep_path(lineup_player, false)
	var air_path: WavePath = Utils.find_creep_path(lineup_player, true)
	var lineup_sizes: Array[CreepSize.enm] = [CreepSize.enm.MASS, CreepSize.enm.NORMAL, CreepSize.enm.CHAMPION, CreepSize.enm.BOSS, CreepSize.enm.AIR, CreepSize.enm.CHALLENGE_MASS, CreepSize.enm.CHALLENGE_BOSS]
	var lineup_start: Vector2 = Utils.get_path_point_wc3(ground_path, 1)
	var lineup_creeps: Array[Creep] = []
	for i in range(lineup_sizes.size()):
		var creep_size: CreepSize.enm = lineup_sizes[i]
		var scene_name: String = Wave.get_scene_name_for_creep_type(creep_size, CreepCategory.enm.ORC)
		var creep: Creep = Preloads.creep_scenes[scene_name].instantiate()
		var creep_path: WavePath = air_path if creep_size == CreepSize.enm.AIR else ground_path
		creep.set_properties(creep_path, lineup_player, creep_size, ArmorType.enm.HEL, CreepCategory.enm.ORC, 1000000.0, 0.0, 1)
		creep.set_position_wc3_2d(lineup_start + Vector2(i * 170, -i * 170))
		Utils.add_object_to_world(creep)
		lineup_creeps.append(creep)
	await get_tree().create_timer(1.0).timeout
	var lineup_center: Vector2 = Vector2.ZERO
	for creep in lineup_creeps:
		lineup_center += creep.global_position / lineup_creeps.size()
	for zoom_value in [1.0, 1.4]:
		camera_controller._current_zoom_value = zoom_value
		camera_controller.update_zoom()
		camera.position = lineup_center
		await get_tree().create_timer(0.4).timeout
		await _save_screenshot(_screenshot_base + "_creep_lineup_%s.png" % ("near" if zoom_value > 1 else "normal"))
	for creep in lineup_creeps:
		_log("lineup %s: %s" % [CreepSize.convert_to_string(creep.get_size()), creep.get_scene_file_path().get_file()])
		creep.queue_free()
	camera_controller._current_zoom_value = 1.0
	camera_controller.update_zoom()

#	Creeps walking along the walls: they must be hidden behind
#	plateaus in front of them and drawn over the road
	camera.zoom = Vector2.ONE
	game_scene._game_client.add_action(ActionChat.make(ChatCommands.READY[0]))
	var shot_count: int = 0
	var start_time: float = Time.get_ticks_msec() / 1000.0
	while shot_count < 4 && Time.get_ticks_msec() / 1000.0 - start_time < 60.0:
		await get_tree().create_timer(1.5).timeout
		var creep_list: Array[Creep] = Utils.get_creep_list()
		if creep_list.is_empty():
			continue
		camera.position = creep_list[0].global_position
		for i in range(3):
			await get_tree().process_frame
		shot_count += 1
		await _save_screenshot(_screenshot_base + "_creeps%d.png" % shot_count)

	_log("MAP DONE")
	get_tree().quit()


# Co-op with item sharing: the host gives an item to the
# client's tower. Both instances check that it arrived and now
# belongs to the client.
func _test_item_sharing(game_client: GameClient, player: Player):
	await get_tree().create_timer(3.0).timeout
	var teammate: Player = null
	for p in player.get_team().get_players():
		if p != player:
			teammate = p
	_check("co-op: teammate on the same team", teammate != null)
	if teammate == null:
		return

	const ITEM_ID: int = 1
	if _role == "host":
		game_client.add_action(ActionChat.make("/ci %d" % ITEM_ID))
		await get_tree().create_timer(2.0).timeout
		var item: Item = player.get_item_stash().get_item_list().filter(func(i): return i.get_id() == ITEM_ID).front()
		var teammate_tower: Tower = Utils.get_tower_list().filter(func(t): return t.get_player() == teammate).front()
		var can_give: bool = ActionMoveItem.verify(player, item, player.get_item_stash(), teammate_tower.get_item_container(), -1)
		_check("item sharing: can give an item to the teammate's tower", can_give)
		game_client.add_action(ActionMoveItem.make(item.get_uid(), player.get_item_stash().get_uid(), teammate_tower.get_item_container().get_uid()))

	var item_arrived: Callable = func() -> bool: return Utils.get_tower_list().any(func(t): return t.get_player() == teammate && t.get_item_container().get_item_list().any(func(i): return i.get_id() == ITEM_ID))
	if _role == "client":
		item_arrived = func() -> bool: return Utils.get_tower_list().any(func(t): return t.get_player() == player && t.get_item_container().get_item_list().any(func(i): return i.get_id() == ITEM_ID))
	await _wait_until(item_arrived, 20.0)
	var given: Array = Utils.get_tower_list().filter(func(t): return t.get_player() == teammate && t.get_item_container().get_item_list().any(func(i): return i.get_id() == ITEM_ID))
	if _role == "client":
		given = Utils.get_tower_list().filter(func(t): return t.get_player() == player && t.get_item_container().get_item_list().any(func(i): return i.get_id() == ITEM_ID))
	var owner_ok: bool = !given.is_empty() && given[0].get_item_container().get_item_list().all(func(i): return i.get_player() == given[0].get_player())
	_check("item sharing: the item is in the teammate's tower and belongs to them", !given.is_empty() && owner_ok)


# Co-op with tower sharing: the host builds a tower only the
# client has. It must cost 50% more gold. Checked on both.
func _test_tower_sharing(game_client: GameClient, player: Player, game_scene: GameScene, tower_id: int, position_list: Array[Vector2]):
	var host_player: Player = PlayerManager.get_player_list().filter(func(p): return p.get_peer_id() == 1).front()
	var expected_cost: float = ceilf(TowerProperties.get_cost(tower_id) * 1.5)
	_check("tower sharing: the teammate's tower shows up for the host", TowerSharing.is_from_teammate(host_player, tower_id) && TowerSharing.get_visible_towers(host_player).has(tower_id))
	_check("tower sharing: it costs 50%% more (%d)" % expected_cost, TowerSharing.get_build_cost(host_player, tower_id) == expected_cost)
	var gold_before: float = host_player.get_gold()
	var count_before: int = Utils.get_tower_list().filter(func(t): return t.get_player() == host_player && t.get_id() == tower_id).size()
	if _role == "host":
		var pos: Vector2 = position_list.filter(func(p): return game_scene._build_space.can_build_at_pos(player, p)).back()
		_check("tower sharing: the host can build it", ActionBuildTower.verify(player, game_scene._build_space, tower_id, pos))
		game_client.add_action(ActionBuildTower.make(tower_id, pos))
		await get_tree().create_timer(0.3).timeout
		var stash_menu: TowerStashMenu = game_scene._hud._tower_stash_menu
		await _click_control(game_scene._hud._tower_stash_button)
		await get_tree().create_timer(0.5).timeout
#		Show the shared tower's element
		for element_button in stash_menu._element_filter.get_children():
			if element_button.element == TowerProperties.get_element(tower_id):
				element_button.button_pressed = true
		stash_menu._update_button_visibility()
		await get_tree().create_timer(0.5).timeout
		var marked: bool = stash_menu._button_list.any(func(b): return b._teammate_badge != null && b._teammate_badge.visible)
		_check("tower sharing: the host's stash marks teammate towers", marked || !TowerSharing.get_visible_towers(player).values().any(func(v): return v[1] != player))
		await _save_screenshot(OS.get_user_data_dir().path_join("test_tower_sharing_stash.png"))
	await _wait_until(func() -> bool: return Utils.get_tower_list().any(func(t): return t.get_player() == host_player && t.get_id() == tower_id), 20.0)
	await get_tree().create_timer(0.5).timeout
	var count_after: int = Utils.get_tower_list().filter(func(t): return t.get_player() == host_player && t.get_id() == tower_id).size()
	var spent: float = gold_before - host_player.get_gold()
	_check("tower sharing: the host has the tower", count_after >= 1)
	if _role == "host":
		_check("tower sharing: the host built it for %d gold (spent %d)" % [expected_cost, spent], count_after == count_before + 1 && is_equal_approx(spent, expected_cost))
	_log("host gold after sharing: %d" % host_player.get_gold())


# A cheap tower the client has, which the test doesn't build
# otherwise
func _shared_test_tower() -> int:
	var client_player: Player = PlayerManager.get_player_list().filter(func(p): return p.get_peer_id() != 1).front()
	var cheap: Array = _find_cheap_towers().slice(TOWERS_TO_BUILD)

	return cheap.filter(func(id): return client_player.get_tower_stash().get_towers().has(id)).front()


# Waits until check returns true, at most timeout seconds. For
# the client, which sees the host's actions some time later.
func _wait_until(check: Callable, timeout: float) -> bool:
	var start: float = Time.get_ticks_msec() / 1000.0
	while !check.call():
		if Time.get_ticks_msec() / 1000.0 - start > timeout:
			return false
		await get_tree().create_timer(0.25).timeout

	return true


# Build together: the spiral map, one shared build area, waves
# spawned by the host with creeps for both players
func _test_build_together(game_scene: GameScene, player: Player):
	_check("build together: playing map %d (%s)" % [_map_index + 1, MapLadder.get_display_name(_map_index)], Globals.get_map_index() == _map_index)
	var team_players: Array[Player] = player.get_team().get_players()
	var map_cells: Array[Vector2i] = game_scene._map.get_buildable_cells(team_players[0])
	_check("build together: one shared build area (%d cells)" % map_cells.size(), map_cells.size() > 400 && player.get_team().get_allow_shared_build_space())
	var camera_controller: CameraController = game_scene._camera_controller
	camera_controller._current_zoom_value = CameraController.ZOOM_MIN
	camera_controller.update_zoom()
	var portal: Node2D = game_scene.find_children("*", "Portal", true, false).front() if !game_scene.find_children("*", "Portal", true, false).is_empty() else null
	if portal != null:
		game_scene._camera.position = portal.global_position
#	The ground path, drawn as a line: creeps walk along it
	var path_line: Line2D = Line2D.new()
	path_line.width = 14
	path_line.default_color = Color(0, 1, 0, 1)
	path_line.z_index = 200
	for path in game_scene.get_node("World/PathContainer").get_children():
		if path is WavePath && !path.is_air:
			path_line.points = path.curve.get_baked_points()
			break
	game_scene.get_node("World").add_child(path_line)
	await get_tree().create_timer(1.0).timeout
	if _role == "host":
		await _save_screenshot(OS.get_user_data_dir().path_join("test_build_together_map%d.png" % (_map_index + 1)))
	if _role == "host":
		var curve: Curve2D = null
		for path in game_scene.get_node("World/PathContainer").get_children():
			if path is WavePath && !path.is_air:
				curve = path.curve
		camera_controller._current_zoom_value = 1.0
		camera_controller.update_zoom()
		game_scene._camera.position_smoothing_enabled = false
		game_scene._camera.position = (curve.get_point_position(1) + curve.get_point_position(2)) / 2
		await get_tree().create_timer(0.5).timeout
		await _save_screenshot(OS.get_user_data_dir().path_join("test_build_together_road.png"))
		game_scene._camera.position = (curve.get_point_position(2) + curve.get_point_position(3)) / 2
		await get_tree().create_timer(0.5).timeout
		await _save_screenshot(OS.get_user_data_dir().path_join("test_build_together_road2.png"))
	path_line.queue_free()
	camera_controller._current_zoom_value = 1.0
	camera_controller.update_zoom()
	if _role == "host" && portal != null:
		game_scene._camera.position = portal.global_position
		await get_tree().create_timer(1.0).timeout
		await _save_screenshot(OS.get_user_data_dir().path_join("test_build_together_portal.png"))


# Roguelike mode: boons after boss waves change the towers, the
# merchant sells a rare item, item and boon rerolls. Saves
# screenshots of the boon picker and the merchant in the user
# folder. Run with "--lan-test=roguelike".
func _run_roguelike_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, true)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var run: RoguelikeRun = player.get_roguelike()
	var roguelike_hud: RoguelikeHud = _find_node_of_type(game_scene, RoguelikeHud)
	_check("roguelike HUD is shown", roguelike_hud != null)

	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower: Tower = _place_tower(1, player, position_list[position_list.size() / 2])
	await get_tree().process_frame
	var attack_speed_before: float = tower.get_attack_speed_modifier()
	var range_before: float = tower.get_range()
	var slots_before: int = tower.get_item_container().get_capacity()

#	A boss wave: an offer of 3 different boons
	player._on_wave_spawner_wave_finished(8)
	await get_tree().create_timer(0.5).timeout
	var offer: Array = run.get_current_offer()
	_check("boss wave gives an offer of 3 different boons (%s)" % [offer], offer.size() == 3 && Boons.get_id(offer[0]) != Boons.get_id(offer[1]) && Boons.get_id(offer[1]) != Boons.get_id(offer[2]) && Boons.get_id(offer[0]) != Boons.get_id(offer[2]))
	_check("boon picker is shown", roguelike_hud._boon_panel.visible)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_roguelike_boons.png"))

#	Known offers, picked through the HUD like a player
	for boon_id in ["quick_hands@0", "long_reach@0", "extra_pocket@2"]:
		run._offer_list[0] = [boon_id, "bounty@0", "scholar@0"]
		run.changed.emit()
		roguelike_hud._on_boon_card_pressed(boon_id)
		await get_tree().create_timer(0.6).timeout
		if boon_id != "extra_pocket@2":
			player._on_wave_spawner_wave_finished(8)
	_check("picked boons are kept (%s)" % [run.get_boon_list()], Array(run.get_boon_list()) == ["quick_hands@0", "long_reach@0", "extra_pocket@2"])
	_check("Quick Hands: more attack speed (%.2f -> %.2f)" % [attack_speed_before, tower.get_attack_speed_modifier()], tower.get_attack_speed_modifier() > attack_speed_before + 0.07)
	_check("Long Reach: more range (%.0f -> %.0f)" % [range_before, tower.get_range()], is_equal_approx(tower.get_range(), range_before + Boons.get_value("long_reach@0", "range")))
	_check("Extra Pocket: one more item slot (%d -> %d)" % [slots_before, tower.get_item_container().get_capacity()], tower.get_item_container().get_capacity() == slots_before + 1)
	var new_tower: Tower = _place_tower(1, player, position_list[position_list.size() / 2 + 6])
	await get_tree().process_frame
	_check("new towers get the boons too", is_equal_approx(new_tower.get_attack_speed_modifier(), tower.get_attack_speed_modifier()) && new_tower.get_item_container().get_capacity() == slots_before + 1)
	_check("no boon waiting after picking", run.get_current_offer().is_empty() && !roguelike_hud._boon_panel.visible)

#	Tiers: rolled with the odds, a Legendary at least every
#	LEGENDARY_PITY boss waves, stronger texts for rarer tiers
	var tier_counts: Array[int] = [0, 0, 0, 0]
	var longest_without_legendary: int = 0
	var without_legendary: int = 0
	run._last_boss_level = 8
	for i in range(400):
		var has_legendary: bool = false
		for key in run._make_offer(true):
			tier_counts[Boons.get_tier(key)] += 1
			has_legendary = has_legendary || Boons.get_tier(key) == Boons.Tier.LEGENDARY
			if !Boons.is_valid_key(key):
				_check("offered boon key is valid (%s)" % key, false)
		without_legendary = 0 if has_legendary else without_legendary + 1
		longest_without_legendary = maxi(longest_without_legendary, without_legendary)
	_log("tiers offered at wave 8 (C/R/E/L): %s, longest run without a Legendary: %d" % [tier_counts, longest_without_legendary])
	_check("wave 8 offers are mostly Common, with some Legendaries", tier_counts[0] > tier_counts[1] && tier_counts[1] > tier_counts[2] && tier_counts[3] > 0)
	_check("a Legendary comes at least every %d boss waves" % Boons.LEGENDARY_PITY, longest_without_legendary < Boons.LEGENDARY_PITY)
	_log("Fire Mastery: %s / %s / %s / %s" % [Boons.get_text("fire_mastery@0"), Boons.get_text("fire_mastery@1"), Boons.get_text("fire_mastery@2"), Boons.get_text("fire_mastery@3")])
	_check("Extra Pocket is Epic or better", !Boons.is_valid_key("extra_pocket@1") && Boons.is_valid_key("extra_pocket@2"))

#	A screenshot with one card of each tier
	run._offer_list.append(["bounty@0", "eagle_eye@2", "chain_crits@3"])
	run.changed.emit()
	await get_tree().create_timer(0.4).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_roguelike_tiers.png"))
	run._offer_list.clear()
	run.changed.emit()

#	The merchant
	player.add_gold(5000)
	player._on_wave_spawner_wave_finished(24)
	await get_tree().create_timer(0.6).timeout
	_check("wave 24: the boon offer comes first, without the merchant over it", roguelike_hud._boon_panel.visible && !roguelike_hud._merchant_panel.visible)
	roguelike_hud._on_later_pressed()
	await get_tree().create_timer(0.3).timeout
	_check("merchant visits on wave 24", run.merchant_has_visited() && roguelike_hud._merchant_panel.visible && !roguelike_hud._boon_panel.visible && roguelike_hud._merchant_button.visible)
	_check("merchant has a rare item", run.get_rare_item_id() != 0 && ItemProperties.get_rarity(run.get_rare_item_id()) == Rarity.enm.RARE)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_roguelike_merchant.png"))

	var stash: ItemContainer = player.get_item_stash()
	var gold_before: float = player.get_gold()
	EventBus.player_requested_roguelike_choice.emit("buy:%d" % RoguelikeRun.Ware.RARE_ITEM)
	await get_tree().create_timer(0.6).timeout
	_check("rare item bought: in the stash, gold paid", stash.get_item_count() == 1 && player.get_gold() < gold_before)
	EventBus.player_requested_roguelike_choice.emit("buy:%d" % RoguelikeRun.Ware.RARE_ITEM)
	await get_tree().create_timer(0.6).timeout
	_check("only one rare item per visit", stash.get_item_count() == 1)

	var item_id_before: int = stash.get_item_list()[0].get_id()
	var rerolled: bool = false
	for i in range(5):
		EventBus.player_requested_roguelike_choice.emit("buy:%d" % RoguelikeRun.Ware.REROLL_ITEMS)
		await get_tree().create_timer(0.4).timeout
		var item_id: int = stash.get_item_list()[0].get_id()
		_check("item reroll keeps the rarity", ItemProperties.get_rarity(item_id) == Rarity.enm.RARE && stash.get_item_count() == 1)
		rerolled = rerolled || item_id != item_id_before
	_check("item reroll gives other items", rerolled)

	EventBus.player_requested_roguelike_choice.emit("buy:%d" % RoguelikeRun.Ware.BOON_REROLL)
	await get_tree().create_timer(0.6).timeout
	_check("boon reroll bought", run.get_boon_rerolls() == 1)
	player._on_wave_spawner_wave_finished(16)
	await get_tree().create_timer(0.4).timeout
	var offer_before: Array = run.get_current_offer().duplicate()
	roguelike_hud._reroll_button.pressed.emit()
	await get_tree().create_timer(0.6).timeout
	_check("boon reroll gives a new offer and is used up", run.get_boon_rerolls() == 0 && run.get_current_offer().size() == 3 && run.get_current_offer() != offer_before)
	roguelike_hud._merchant_panel.hide()
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_roguelike_reroll.png"))
	roguelike_hud._on_boons_button_mouse_entered()
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_roguelike_tooltip.png"))

#	Cursed and new boons on cards
	run._offer_list.push_front(["pact_of_blood@3", "chain_reaction@2", "lucky_seven@1"])
	run._offer_levels.push_front(16)
	run.changed.emit()
	await get_tree().create_timer(0.4).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_roguelike_cursed.png"))
	run._offer_list.clear()
	run._offer_levels.clear()
	run.changed.emit()

	_check("co-op boons aren't offered alone", !run._available_ids().has("high_five") && !run._available_ids().has("shared_wealth"))

#	Every boon at its best tier, then waves with all of them: no
#	errors, and the simple ones do what they say
	var level_before: int = tower.get_level()
	var food_cap_before: int = player.get_food_cap()
	for boon_id in Boons.ID_LIST:
		run._gain_boon(Boons.make_key(boon_id, Boons.get_max_tier(boon_id)))
		_check("text of %s" % boon_id, !Boons.get_text(Boons.make_key(boon_id, Boons.get_max_tier(boon_id))).contains("%s"))
	await get_tree().create_timer(0.5).timeout
	_check("Party Time: tower levels (%d -> %d)" % [level_before, tower.get_level()], tower.get_level() >= mini(level_before + 5, Constants.TOWER_MAX_LEVEL_BASE))
	_check("Master Builder: free towers (%d)" % run.get_free_builds(), run.get_free_builds() >= 4 && TowerSharing.get_build_cost(player, 1) == 0)
	_check("Recycler: more gold for selling", run.get_sell_bonus(1, 0) > 0)
	_check("Snack Break and Hungry Towers: food cap (%d -> %d)" % [food_cap_before, player.get_food_cap()], player.get_food_cap() == food_cap_before + 8 - 5)
	_check("Black Market: merchant every 12 waves, 30% cheaper", run.get_merchant_interval() == 12 && is_equal_approx(run.get_total("black_market", "discount"), 0.3))
	_check("Fool's Gold: the merchant won't trade", !run.is_ware_available(RoguelikeRun.Ware.BOON_REROLL))
	var lucky_list: Array = []
	for i in range(Boons.LUCKY_SEVEN_EVERY):
		lucky_list.append(run.get_attack_crit_bonus(new_tower))
	_check("Lucky Seven: one of 7 attacks gets the bonus (%s)" % [lucky_list], lucky_list.count(2.5) == 1 && lucky_list.count(0.0) == 6)
	_check("Avatar: the top tower grows", tower._sprite_parent.scale.x > 1.0 || new_tower._sprite_parent.scale.x > 1.0)

	var team: Team = player.get_team()
	team.modify_lives(-10000)
	await get_tree().process_frame
	_check("Phoenix: the team comes back (%.0f%% lives)" % team.get_lives_percent(), !team.finished_the_game() && team.get_lives_percent() > 0)

	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	for i in range(8):
		await get_tree().create_timer(4.0).timeout
		if !team.get_wave_is_in_progress() && !team.finished_the_game():
			game_scene._game_client.add_action(ActionStartNextWave.make())
	_log("waves with every boon: wave %d, %d kills by the first tower, lives %.0f%%" % [team.get_level(), tower._kill_count, team.get_lives_percent()])
	_check("waves with every boon run", team.get_level() >= 2)

	game_scene._cleanup_all_objects()
	_log("ROGUELIKE TEST DONE")
	get_tree().quit()


# Bouncy Castle: the extra hit flies from the hit creep to
# another one and lands. Saves a close-up screenshot in the user
# folder. Run with "--lan-test=bounce".
func _run_bounce_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	var map_index: int = int(_parse_user_args().get("lan-test-map", "-1"))
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, map_index, true)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var run: RoguelikeRun = player.get_roguelike()
	run._gain_boon("bouncy_castle@3")
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower_list: Array[Tower] = []
	for i in range(4):
		tower_list.append(_place_tower(1, player, position_list[position_list.size() * (i + 1) / 5]))
	await get_tree().process_frame

	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	var team: Team = player.get_team()
	var shot: bool = false
	game_scene._camera.position_smoothing_enabled = false
	game_scene._camera_controller._current_zoom_value = 1.0
	game_scene._camera_controller.update_zoom()
	for i in range(40):
#		A bounce in the air: gold and bigger than other shots
		for frame in range(60):
			await get_tree().process_frame
			if shot:
				continue
			for projectile in _find_nodes_of_type(game_scene, Projectile):
				if projectile.scale.x > 1.3 && projectile.visible:
					shot = true
					game_scene._camera.position = projectile.global_position
					await get_tree().process_frame
					await _save_screenshot(OS.get_user_data_dir().path_join("test_bounce.png"))
					break
		if !team.get_wave_is_in_progress() && !team.finished_the_game():
			game_scene._game_client.add_action(ActionStartNextWave.make())

	var total_hits: int = 0
	var total_attacks: int = 0
	for tower in tower_list:
		total_hits += tower._boon_bounce_hits
		total_attacks += tower.get_meta("roguelike_attacks", 0)
	_log("bounces landed: %d, wave %d, kills %d" % [total_hits, team.get_level(), tower_list.reduce(func(sum, tower): return sum + tower._kill_count, 0)])
	_check("Bouncy Castle bounces land on other creeps (%d)" % total_hits, total_hits > 0)

	game_scene._cleanup_all_objects()
	_log("BOUNCE TEST DONE")
	get_tree().quit()


# Every combat boon against real creeps of a running wave. Each
# boon gets a fresh RoguelikeRun, so they don't mix. Run with
# "--lan-test=combat_boons".
func _run_combat_boons_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, true)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var team: Team = player.get_team()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower: Tower = _place_tower(1, player, position_list[position_list.size() / 2])
	var fire_tower: Tower = _place_tower(_first_tower_of_element(Element.enm.FIRE), player, position_list[position_list.size() / 3])
	var ice_tower: Tower = _place_tower(_first_tower_of_element(Element.enm.ICE), player, position_list[position_list.size() * 2 / 3])
	await get_tree().process_frame

	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	while _alive_creeps().size() < 6:
		await get_tree().create_timer(0.5).timeout
	_log("wave running, %d creeps" % _alive_creeps().size())

#	Executioner: a creep below the threshold dies at once
	var run: RoguelikeRun = RoguelikeRun.new(player)
	run._gain_boon("executioner@3")
	var creep: Creep = _alive_creeps()[0]
	creep.set_health(creep.get_overall_health() * 0.05)
	run.after_attack_hit(tower, creep, 1.0, 1.0, 0, true)
	await get_tree().process_frame
	_check("Executioner kills a creep at 5% health", !is_instance_valid(creep) || !creep.is_inside_tree())
	creep = _alive_creeps()[0]
	run.after_attack_hit(tower, creep, 1.0, 1.0, 0, true)
	_check("Executioner leaves a healthy creep alone", is_instance_valid(creep) && creep.get_health() > 0)

#	Chain Crits: a crit sends a bounce to another creep, a normal
#	hit doesn't
	run = RoguelikeRun.new(player)
	run._gain_boon("chain_crits@3")
	var pair: Array = _creep_pair()
	var hits_before: int = tower._boon_bounce_hits
	run.after_attack_hit(tower, pair[0], 10.0, 1.0, 0, true)
	await get_tree().create_timer(1.5).timeout
	_check("Chain Crits: no bounce without a crit", tower._boon_bounce_hits == hits_before)
	pair = _creep_pair()
	run.after_attack_hit(tower, pair[0], 10.0, 1.5, 1, true)
	await get_tree().create_timer(1.5).timeout
	_check("Chain Crits: a crit bounces to another creep (%d)" % (tower._boon_bounce_hits - hits_before), tower._boon_bounce_hits == hits_before + 1)

#	Frozen Solid: an Ice tower's crit stuns, other towers' don't
	run = RoguelikeRun.new(player)
	run._gain_boon("frozen_solid@3")
	creep = _alive_creeps()[0]
	run.after_attack_hit(tower, creep, 1.0, 1.5, 1, true)
	_check("Frozen Solid: not for other elements", !creep.is_stunned())
	run.after_attack_hit(ice_tower, creep, 1.0, 1.5, 1, true)
	_check("Frozen Solid: an Ice crit freezes the creep", creep.is_stunned())

#	Bodyguard: more damage at the end of the path only
	run = RoguelikeRun.new(player)
	run._gain_boon("bodyguard@3")
	creep = _alive_creeps()[0]
	var path_index: int = creep._current_path_index
	creep._current_path_index = 0
	var early: float = run.modify_attack_damage(creep, 100.0)
	creep._current_path_index = creep._path.get_curve().get_point_count() - 1
	var late: float = run.modify_attack_damage(creep, 100.0)
	creep._current_path_index = path_index
	_check("Bodyguard: %.0f damage early, %.0f at the end" % [early, late], is_equal_approx(early, 100.0) && is_equal_approx(late, 160.0))

#	Time Warp: the creep gets slower
	run = RoguelikeRun.new(player)
	run._gain_boon("time_warp@3")
	creep = _alive_creeps()[0]
	var speed_before: float = creep.get_current_movespeed()
	run.on_creep_spawned(creep)
	_check("Time Warp: %.0f -> %.0f speed" % [speed_before, creep.get_current_movespeed()], creep.get_current_movespeed() < speed_before * 0.92)

#	Pyromaniac: a Fire tower's kill hurts a creep next to it,
#	another tower's kill doesn't
	run = RoguelikeRun.new(player)
	run._gain_boon("pyromaniac@3")
	pair = _creep_pair()
	pair[1].set_position_wc3_2d(pair[0].get_position_wc3_2d() + Vector2(60, 0))
	var health_before: float = pair[1].get_health()
	run.on_kill(tower, pair[0])
	_check("Pyromaniac: not for other elements", is_equal_approx(pair[1].get_health(), health_before))
	run.on_kill(fire_tower, pair[0])
	_check("Pyromaniac: a Fire kill explodes (%.0f -> %.0f)" % [health_before, pair[1].get_health()], pair[1].get_health() < health_before)

#	Jackpot: some kills drop gold
	run = RoguelikeRun.new(player)
	run._gain_boon("jackpot@3")
	creep = _alive_creeps()[0]
	var gold_before: float = player.get_gold()
	for i in range(500):
		run.on_kill(tower, creep)
	var jackpots: int = roundi((player.get_gold() - gold_before) / 200.0)
	_check("Jackpot: about 1%% of kills (%d of 500)" % jackpots, jackpots >= 1 && jackpots <= 15)

#	Pinata: a boss drops extra items, other creeps don't
	run = RoguelikeRun.new(player)
	run._gain_boon("pinata@3")
	creep = _alive_creeps()[0]
	var drops_before: int = _find_nodes_of_type(game_scene, ItemDrop).size()
	run.on_kill(tower, creep)
	await get_tree().process_frame
	_check("Pinata: no items from a normal creep", _find_nodes_of_type(game_scene, ItemDrop).size() == drops_before)
	var size_before: CreepSize.enm = creep._size
	creep._size = CreepSize.enm.BOSS
	run.on_kill(tower, creep)
	creep._size = size_before
	await get_tree().process_frame
	var pinata_drops: int = _find_nodes_of_type(game_scene, ItemDrop).size() - drops_before
	_check("Pinata: a boss drops items (%d of 5 rolls)" % pinata_drops, pinata_drops >= 1)

#	Magpie: some items come one rarity higher
	run = RoguelikeRun.new(player)
	run._gain_boon("magpie@3")
	var common_item: int = ItemDropCalc.get_random_item_at_rarity_bounded(Rarity.enm.COMMON, 0, 10)
	var upgraded: int = 0
	for i in range(400):
		if ItemProperties.get_rarity(run.maybe_upgrade_item(common_item, creep)) > Rarity.enm.COMMON:
			upgraded += 1
	_check("Magpie: about 25%% upgraded (%d of 400)" % upgraded, upgraded >= 60 && upgraded <= 140)

#	Overtime: faster while a boss is alive, counted from spawns
	run = RoguelikeRun.new(player)
	run._gain_boon("overtime@3")
	run.recalculate_dynamic()
	var speed_no_boss: float = tower.get_attack_speed_modifier()
	creep = _alive_creeps()[0]
	creep._size = CreepSize.enm.BOSS
	RoguelikeRun.on_any_creep_spawned(creep)
	run.recalculate_dynamic()
	var speed_boss: float = tower.get_attack_speed_modifier()
	tower.kill_instantly(creep)
	await get_tree().create_timer(0.5).timeout
	run.recalculate_dynamic()
	_check("Overtime: %.2f -> %.2f with a boss -> %.2f when it dies" % [speed_no_boss, speed_boss, tower.get_attack_speed_modifier()], speed_boss > speed_no_boss + 0.7 && absf(tower.get_attack_speed_modifier() - speed_no_boss) < 0.05 && RoguelikeRun._bosses_alive == 0)

#	Damage which changes with the game: Snowball, Comeback Kid,
#	Hoarder, Dragon's Hoard
	for boon_check in [["snowball@3", "waves"], ["comeback_kid@3", "lives"], ["hoarder@3", "gold"], ["dragons_hoard@3", "items"]]:
		run = RoguelikeRun.new(player)
		run._gain_boon(boon_check[0])
		run.recalculate_dynamic()
		var damage_before: float = tower.get_current_attack_damage_with_bonus(false)
		match boon_check[1]:
			"waves": run._waves_without_loss = 10
			"lives": team.modify_lives(-40)
			"gold": player.add_gold(3000)
			"items":
				for i in range(6):
					player.get_item_stash().add_item(Item.make(common_item, player))
		run.recalculate_dynamic()
		var damage_after: float = tower.get_current_attack_damage_with_bonus(false)
		if boon_check[1] == "lives":
			team.modify_lives(40)
		_check("%s: damage %.0f -> %.0f" % [Boons.get_display_name(boon_check[0]), damage_before, damage_after], damage_after > damage_before * 1.1)
	run = RoguelikeRun.new(player)
	run.recalculate_dynamic()

#	Each wave: Pact of Blood takes lives, Golden Goose adds
#	interest on boss waves, Gambler's Coin flips
	run = RoguelikeRun.new(player)
	run._gain_boon("pact_of_blood@3")
	var lives_before: float = team.get_lives_percent()
	run.on_wave_finished(3)
	_check("Pact of Blood: -0.5%% lives a wave (%.1f -> %.1f)" % [lives_before, team.get_lives_percent()], is_equal_approx(team.get_lives_percent(), lives_before - 0.5))
	run = RoguelikeRun.new(player)
	run._gain_boon("golden_goose@3")
	var rate_before: float = player._interest_rate
	run.on_wave_finished(8)
	_check("Golden Goose: +1% interest on a boss wave", is_equal_approx(player._interest_rate, rate_before + 0.01))
	run = RoguelikeRun.new(player)
	run._gain_boon("gamblers_coin@3")
	var incomes: Dictionary = {}
	for i in range(40):
		incomes[run.modify_income(100)] = true
	_check("Gambler's Coin: both sides come up (%s)" % [incomes.keys()], incomes.has(260) && incomes.has(40))

#	Offers: Wishing Well, Chaos Theory, Copycat
	run = RoguelikeRun.new(player)
	run._gain_boon("wishing_well@3")
	run.on_wave_finished(8)
	_check("Wishing Well: the offer is all Epic or better (%s)" % [run.get_current_offer()], run.get_current_offer().all(func(key: String) -> bool: return Boons.get_tier(key) >= Boons.Tier.EPIC))
	run = RoguelikeRun.new(player)
	run._gain_boon("chaos_theory@2")
	run.on_wave_finished(8)
	_check("Chaos Theory: 2 cards and a free boon (%s, %s)" % [run.get_current_offer(), run.get_boon_list()], run.get_current_offer().size() == 2 && run.get_boon_list().size() == 2)
	run = RoguelikeRun.new(player)
	run._gain_boon("bounty@1")
	run._gain_boon("copycat@3")
	_check("Copycat: copies a boon (%s)" % [run.get_boon_list()], run.get_boon_count("bounty") == 2)

#	Merchant: rarer, and rerolls get dearer every time
	run = RoguelikeRun.new(player)
	player.add_gold(100000)
	run.on_wave_finished(15)
	_check("Merchant: not there on wave 15 any more", !run.merchant_has_visited())
	run.on_wave_finished(24)
	_check("Merchant: comes on wave 24", run.merchant_has_visited())
	var prices: Array = []
	for i in range(4):
		prices.append(run.get_ware_price(RoguelikeRun.Ware.BOON_REROLL))
		run.buy(RoguelikeRun.Ware.BOON_REROLL)
	_check("Merchant: every boon reroll costs more (%s)" % [prices], prices[1] > prices[0] && prices[2] > prices[1] && prices[3] > prices[2] && run.get_boon_rerolls() == 4)

#	Chain Reaction on the player's run, because the kills its
#	explosions make go through it: creeps in a row, only the
#	first in reach of the killed one
	player.get_roguelike()._gain_boon("chain_reaction@3")
	var row: Array = _alive_creeps().slice(0, 4)
	if row.size() == 4:
		var center: Vector2 = row[0].get_position_wc3_2d()
		for i in range(1, 4):
			row[i].set_position_wc3_2d(center + Vector2(200 * i, 0))
			row[i].set_health(1.0)
		player.get_roguelike().on_kill(tower, row[0])
		await get_tree().process_frame
		var dead: int = row.slice(1).filter(func(other) -> bool: return !is_instance_valid(other) || other.get_health() <= 0).size()
		_check("Chain Reaction: explosions chain along the row (%d of 3 died)" % dead, dead == 3)
	else:
		_check("Chain Reaction: enough creeps for the test", false)

	game_scene._cleanup_all_objects()
	_log("COMBAT BOONS TEST DONE")
	get_tree().quit()


func _alive_creeps() -> Array:
	return Utils.get_creep_list().filter(func(creep: Creep) -> bool: return is_instance_valid(creep) && creep.get_health() > 0 && creep.get_size() != CreepSize.enm.AIR)


# Two creeps, the second close to the first
func _creep_pair() -> Array:
	var creep_list: Array = _alive_creeps()
	creep_list[1].set_position_wc3_2d(creep_list[0].get_position_wc3_2d() + Vector2(100, 0))

	return [creep_list[0], creep_list[1]]


func _first_tower_of_element(element: Element.enm) -> int:
	var id_list: Array = TowerProperties.get_tower_id_list()
	id_list.sort()
	for tower_id in id_list:
		if TowerProperties.get_element(tower_id) == element:
			return tower_id

	return 1


# The co-op boons with a real teammate, after the game: only
# checked on this client, nothing is sent
func _test_coop_boons(player: Player):
	var mate_list: Array = player.get_team().get_players().filter(func(other: Player) -> bool: return other != player)
	if mate_list.is_empty():
		return
	var mate: Player = mate_list[0]
	var run: RoguelikeRun = player.get_roguelike()
	var mate_run: RoguelikeRun = mate.get_roguelike()

#	Shared Wealth: a share of the teammate's kill gold
	mate_run._gain_boon("shared_wealth@3")
	var mate_gold: float = mate.get_gold()
	RoguelikeRun.share_bounty(player, 100, null)
	_check("Shared Wealth: the teammate gets 25 of 100 gold (%.0f)" % (mate.get_gold() - mate_gold), is_equal_approx(mate.get_gold() - mate_gold, 25.0))

#	High Five: both pick the same boon after the same boss wave
	mate_run._gain_boon("high_five@1")
	var count_before: int = run.get_boon_count("bounty")
	var mate_count_before: int = mate_run.get_boon_count("bounty")
	run._offer_list.push_front(["bounty@1", "scholar@0", "bulwark@0"])
	run._offer_levels.push_front(800)
	mate_run._offer_list.push_front(["bounty@1", "scholar@0", "bulwark@0"])
	mate_run._offer_levels.push_front(800)
	run.pick_boon("bounty@1")
	mate_run.pick_boon("bounty@1")
	_check("High Five: both get the boon twice (%d, %d)" % [run.get_boon_count("bounty") - count_before, mate_run.get_boon_count("bounty") - mate_count_before], run.get_boon_count("bounty") == count_before + 2 && mate_run.get_boon_count("bounty") == mate_count_before + 2)

#	Buddy System: towers next to a teammate's tower attack faster
	var tower_list: Array = Utils.get_tower_list().filter(func(tower: Tower) -> bool: return tower.get_player() == player)
	var near: Tower = null
	for tower in tower_list:
		if run._is_near_teammate_tower(tower):
			near = tower
			break
	if near == null:
		_log("Buddy System: no tower next to a teammate's tower, not checked")
		return
	run.recalculate_dynamic()
	var speed_before: float = near.get_attack_speed_modifier()
	run._gain_boon("buddy_system@3")
	_check("Buddy System: %.2f -> %.2f attack speed next to a teammate" % [speed_before, near.get_attack_speed_modifier()], near.get_attack_speed_modifier() > speed_before + 0.2)


# Singleplayer on the map from --lan-test-map (-1: classic):
# checks the game is on that map and saves close-ups of the wall
# banners in the user folder. Run with "--lan-test=banners".
func _run_banner_test():
	_map_index = int(_parse_user_args().get("lan-test-map", "-1"))
	Progression._get_active()[Progression.KEY_UNLOCKED_MAP_COUNT] = MapLadder.get_count()
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().process_frame
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, _map_index, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	game_scene._hud.visible = false

	_check("singleplayer on map %d: ladder map %s" % [_map_index, Globals.uses_ladder_map()], Globals.uses_ladder_map() == (_map_index >= 0))

#	Air creeps: by the middle of the road, not straight to the
#	portal
	if Globals.uses_ladder_map():
		for path in game_scene.get_node("World/PathContainer").get_children():
			if path is WavePath && path.is_air:
				var points: PackedVector2Array = path.curve.get_baked_points()
				var start: Vector2 = path.curve.get_point_position(0)
				var end: Vector2 = path.curve.get_point_position(path.curve.get_point_count() - 1)
				var detour: float = 0.0
				for point in points:
					detour = maxf(detour, Geometry2D.get_closest_point_to_segment(point, start, end).distance_to(point))
				_check("map %d: air path has %d points and goes %.0f off the straight line" % [_map_index, path.curve.get_point_count(), detour], path.curve.get_point_count() == 3 && detour > 400)
				break

#	Zoomed all the way out, panned to where the creeps come in:
#	the spawn point is on screen and the plateau fills the view
	if Globals.uses_ladder_map():
		var ground_path: WavePath = null
		for path in game_scene.get_node("World/PathContainer").get_children():
			if path is WavePath && !path.is_air:
				ground_path = path
				break
		var spawn_point: Vector2 = ground_path.to_global(ground_path.curve.get_point_position(0))
		game_scene._camera_controller._current_zoom_value = CameraController.ZOOM_MIN
		game_scene._camera_controller.update_zoom()
		var zoom_camera: Camera2D = game_scene._camera
		zoom_camera.position_smoothing_enabled = false
		zoom_camera.position = spawn_point
		for frame in range(3):
			await get_tree().process_frame
		var view: Rect2 = Rect2(zoom_camera.get_screen_center_position() - get_viewport().get_visible_rect().size / zoom_camera.zoom / 2, get_viewport().get_visible_rect().size / zoom_camera.zoom)
		_check("map %d: zoomed out (%.2f), the spawn point is on screen" % [_map_index, zoom_camera.zoom.x], view.grow(-100).has_point(spawn_point))
		await _save_screenshot(OS.get_user_data_dir().path_join("test_zoom_out_map%d.png" % _map_index))

	var map_props: MapProps = _find_node_of_type(game_scene, MapProps)
	await _check_props_off_build_area(game_scene, map_props)
	var banner_texture: Texture2D = map_props._props["banner"]["texture"]
	var banner_list: Array = map_props.get_children().filter(func(node) -> bool: return node is Sprite2D && node.texture == banner_texture)
	_log("map %d: %d banners" % [_map_index, banner_list.size()])
	var camera: Camera2D = game_scene._camera
	camera.position_smoothing_enabled = false
	camera.zoom = Vector2(1.6, 1.6)
	for i in range(mini(banner_list.size(), 2)):
		camera.position = banner_list[i].global_position + Vector2(0, -60)
		for frame in range(3):
			await get_tree().process_frame
		await _save_screenshot(OS.get_user_data_dir().path_join("test_banner_map%d_%d.png" % [_map_index, i]))

	game_scene._cleanup_all_objects()
	_log("BANNER TEST DONE")
	get_tree().quit()


# Relics: the boons give the items, the items change the tower
# carrying them and undo it when taken out, and they never drop
# by themselves. Saves a screenshot of a relic boon offer and an
# item tooltip in the user folder. Run with "--lan-test=relics".
func _run_relic_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	Progression.reset_active_profile()
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, true)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var run: RoguelikeRun = player.get_roguelike()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower: Tower = _place_tower(1, player, position_list[position_list.size() / 2])
	await get_tree().process_frame

#	Never as random items
	var found_relics: Array = []
	for rarity in range(Rarity.enm.size()):
		for item_id in ItemDropCalc.get_item_list_bounded(rarity, 0, 1000):
			if Relics.is_relic(item_id):
				found_relics.append(item_id)
	_check("relics never drop or come from the cube (%s)" % [found_relics], found_relics.is_empty())

#	A boon offer with relics
	var roguelike_hud: RoguelikeHud = _find_node_of_type(game_scene, RoguelikeHud)
	run._offer_list.push_front(["relic_splitshot_quiver@2", "relic_heavy_caliber@1", "relic_crit_prism@3"])
	run._offer_levels.push_front(8)
	run.changed.emit()
	await get_tree().create_timer(0.4).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_relic_offer.png"))
	roguelike_hud._on_boon_card_pressed("relic_splitshot_quiver@2")
	await get_tree().create_timer(0.6).timeout
	var stash_ids: Array = player.get_item_stash().get_item_list().map(func(item: Item) -> int: return item.get_id())
	_check("the boon puts the relic in the stash (%s)" % [stash_ids], stash_ids.has(9001))
	for relic_id in [9004, 9009]:
		player.get_item_stash().add_item(Item.make(relic_id, player))
	player.get_item_stash().add_item(Item.make(ItemDropCalc.get_random_item_at_rarity_bounded(Rarity.enm.UNIQUE, 0, 1000), player))
	game_scene._hud._item_stash_menu.show()
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_relic_stash.png"))
	game_scene._hud._item_stash_menu.hide()

#	Each relic in a tower and out again
	for relic_check in [[9001, "targets"], [9002, "aura range"], [9003, "range and circle"], [9004, "splash"], [9005, "ricochet"], [9006, "damage and speed"], [9007, "speed and damage"], [9008, "trigger chance and spell damage"], [9009, "multicrit and crits"]]:
		var before: Array = _relic_tower_stats(tower)
		var relic: Item = Item.create(player, relic_check[0], tower.get_position_wc3())
		relic.pickup(tower)
		await get_tree().process_frame
		var with_relic: Array = _relic_tower_stats(tower)
		relic.drop()
		await get_tree().process_frame
		var after: Array = _relic_tower_stats(tower)
		var changed: bool = with_relic != before
		_check("%s: %s %s -> %s, back to %s" % [ItemProperties.get_display_name(relic_check[0]), relic_check[1], before, with_relic, after], changed && after == before)

#	Aura Lens on a tower with an aura: the aura and its circle
#	reach further
	var aura_tower_id: int = 0
	var tower_id_list: Array = TowerProperties.get_tower_id_list()
	tower_id_list.sort()
	for tower_id in tower_id_list:
		var aura_ids: Array = TowerProperties.get_aura_id_list(tower_id)
		if !aura_ids.is_empty() && !AuraProperties.get_is_hidden(aura_ids[0]):
			aura_tower_id = tower_id
			break
	var aura_tower: Tower = _place_tower(aura_tower_id, player, position_list[position_list.size() / 3])
	await get_tree().process_frame
	var aura: Aura = aura_tower.get_aura_list()[0]
	var aura_circle: RangeIndicator = aura_tower._range_indicator_list.filter(func(indicator: RangeIndicator) -> bool: return indicator.ability_name_english == aura.get_name_english())[0]
	var aura_before: Array = [roundi(aura.get_range()), roundi(aura_circle.radius)]
	var lens: Item = Item.create(player, 9002, aura_tower.get_position_wc3())
	lens.pickup(aura_tower)
	await get_tree().process_frame
	var aura_with: Array = [roundi(aura.get_range()), roundi(aura_circle.radius)]
	_check("Aura Lens on %s: aura range and circle %s -> %s" % [TowerProperties.get_display_name(aura_tower_id), aura_before, aura_with], aura_with[0] == aura_before[0] + 150 && aura_with[1] > aura_before[1])

#	Long Reach (boon) moves the attack circle too
	var circle_before: float = tower._range_indicator_list[0].radius
	run._gain_boon("long_reach@3")
	_check("Long Reach: the attack circle grows (%.0f -> %.0f)" % [circle_before, tower._range_indicator_list[0].radius], tower._range_indicator_list[0].radius > circle_before)

#	Shrapnel Core and Ricochet Shard on real creeps
	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	while _alive_creeps().size() < 4:
		await get_tree().create_timer(0.5).timeout
	tower.set_meta("relic_splash", 0.35)
	var pair: Array = _creep_pair()
	var health_before: float = pair[1].get_health()
	Relics.after_attack_hit(tower, pair[0], 100.0, true)
	_check("Shrapnel Core: the creep next to the target is hit (%.0f -> %.0f)" % [health_before, pair[1].get_health()], pair[1].get_health() < health_before)
	tower.set_meta("relic_splash", 0.0)
	tower.set_meta("relic_ricochet", 2)
	var creep_list: Array = _alive_creeps()
	for i in range(1, 3):
		creep_list[i].set_position_wc3_2d(creep_list[0].get_position_wc3_2d() + Vector2(150 * i, 0))
	var hits_before: int = tower._boon_bounce_hits
	Relics.after_attack_hit(tower, creep_list[0], 100.0, true)
	await get_tree().create_timer(1.5).timeout
	_check("Ricochet Shard: 2 ricochets land (%d)" % (tower._boon_bounce_hits - hits_before), tower._boon_bounce_hits - hits_before == 2)
	tower.set_meta("relic_ricochet", 0)

#	With the tower selected, putting in Long Barrel updates the
#	attack tooltip right away
	var fresh_tower: Tower = _place_tower(1, player, position_list[position_list.size() * 2 / 3])
	await get_tree().process_frame
	game_scene._hud.set_menu_unit(fresh_tower)
	await get_tree().process_frame
	var barrel: Item = Item.create(player, 9003, fresh_tower.get_position_wc3())
	barrel.pickup(fresh_tower)
	await get_tree().process_frame
	var unit_menu: UnitMenu = game_scene._hud._unit_menu
	var attack_button: AbilityButton = unit_menu._ability_grid.get_children().filter(func(button) -> bool: return button is AbilityButton && !button.is_queued_for_deletion() && button.get_ability_name_english() == Constants.TOWER_ATTACK_ABILITY_NAME_ENGLISH)[0]
	var range_bonus: int = roundi(fresh_tower.get_range() - fresh_tower.get_base_range())
	_check("Long Barrel: the selected tower's attack tooltip shows the range at once (+ %d with Long Reach)" % range_bonus, range_bonus >= 250 && attack_button._tooltip_text.contains("[color=GOLD]%d[/color]" % range_bonus))
	game_scene._hud.set_menu_unit(null)

#	Four attack relics in one tower, in real attacks
	run._gain_boon("extra_pocket@3")
	run._gain_boon("extra_pocket@3")
	for relic_id in [9001, 9003, 9004, 9005]:
		Item.create(player, relic_id, tower.get_position_wc3()).pickup(tower)
	await get_tree().process_frame
	_check("four relics fit in the tower (%d items)" % tower.get_item_container().get_item_count(), tower.get_item_container().get_item_count() == 4)
#	A fresh group of creeps, so there is something to ricochet to
	while _alive_creeps().size() < 4:
		if !player.get_team().get_wave_is_in_progress():
			game_scene._game_client.add_action(ActionStartNextWave.make())
		await get_tree().create_timer(0.5).timeout
	var real_hits: int = tower._boon_bounce_hits
	var damage_before: float = tower.get_total_damage()
	for i in range(20):
		await get_tree().create_timer(1.0).timeout
		if !player.get_team().get_wave_is_in_progress():
			game_scene._game_client.add_action(ActionStartNextWave.make())
	_check("relics in real attacks: %d ricochets, %.0f damage" % [tower._boon_bounce_hits - real_hits, tower.get_total_damage() - damage_before], tower._boon_bounce_hits > real_hits && tower.get_total_damage() > damage_before)

#	A selected tower lights up when hovered, like other towers,
#	and goes back to its selection color
	tower.set_selected(true)
	tower.set_hovered(true)
	var hover_color: Color = tower.get_selection_outline().material.get_shader_parameter("line_color")
	tower.set_hovered(false)
	var back_color: Color = tower.get_selection_outline().material.get_shader_parameter("line_color")
	_check("a selected tower lights up white when hovered (%s), green again after (%s)" % [hover_color, back_color], hover_color == Color.WHITE && back_color == Color.GREEN && tower.get_selection_outline().visible)
	tower.set_selected(false)

#	No boon or merchant after the last wave
	var offers_before: int = run.get_waiting_offer_count()
	run.on_wave_finished(Globals.get_wave_count())
	_check("no boon after the last wave (%d)" % Globals.get_wave_count(), run.get_waiting_offer_count() == offers_before)

	game_scene._cleanup_all_objects()
	_log("RELIC TEST DONE")
	get_tree().quit()


func _relic_tower_stats(tower: Tower) -> Array:
	var circle: float = tower._range_indicator_list[0].radius if !tower._range_indicator_list.is_empty() else 0.0

	return [tower.get_target_count(), roundi(tower.get_range()), roundi(circle), roundi(tower.get_relic_aura_range_bonus()), snappedf(tower.get_damage_add_percent(), 0.01), snappedf(tower.get_attack_speed_modifier(), 0.01), tower.get_prop_multicrit_count(), snappedf(tower.get_prop_atk_crit_chance(), 0.01), snappedf(tower.get_prop_trigger_chances(), 0.01), snappedf(tower.get_prop_spell_damage_dealt(), 0.01), tower.get_meta("relic_splash", 0.0), tower.get_meta("relic_ricochet", 0)]


# The "Auto" dropdown under the zoom buttons sends the next wave
# by itself, takes effect between waves too, and Off stops it.
# Saves a screenshot with the dropdown open in the user folder.
# Run with "--lan-test=autosend".
func _run_autosend_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var team: Team = PlayerManager.get_local_player().get_team()
	var zoom_panel: ZoomPanel = _find_node_of_type(game_scene, ZoomPanel)
	var dropdown: OptionButton = zoom_panel._autospawn_button
	_check("the Auto dropdown starts at Off with Off and 1-15s (%d items)" % dropdown.item_count, dropdown.get_selected_id() == 0 && dropdown.item_count == 16 && dropdown.get_item_text(15) == "15s")

#	Picked before the game starts: the first wave still waits
#	for the start button
	dropdown.select(dropdown.get_item_index(3))
	dropdown.item_selected.emit(dropdown.get_item_index(3))
	await get_tree().create_timer(1.5).timeout
	_check("picking 3s sets the team's autospawn (%.0f)" % team.get_autospawn_time(), team.get_autospawn_time() == 3 && team.get_level() == 1 && team.get_next_wave_timer().is_stopped())

	zoom_panel._set_hovered(true)
	dropdown.show_popup()
	await get_tree().create_timer(0.4).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_autosend_dropdown.png"))
	dropdown.get_popup().hide()
	zoom_panel._set_hovered(false)

#	The element icons, for a look
	game_scene._hud._elements_menu.show()
	await get_tree().create_timer(0.4).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_elements_menu.png"))
	game_scene._hud._elements_menu.hide()

#	The game only starts with a tower built
	var player: Player = PlayerManager.get_local_player()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	_place_tower(1, player, position_list[position_list.size() / 2])
	await get_tree().process_frame
	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	var start_msec: int = Time.get_ticks_msec()
	while team.get_level() < 3 && Time.get_ticks_msec() - start_msec < 60000:
		await get_tree().create_timer(0.25).timeout
	_check("waves 2 and 3 are sent by themselves (level %d after %.1fs)" % [team.get_level(), (Time.get_ticks_msec() - start_msec) / 1000.0], team.get_level() >= 3)

#	Off: the next wave doesn't come
	dropdown.item_selected.emit(dropdown.get_item_index(0))
	await get_tree().create_timer(1.0).timeout
	var level_at_off: int = team.get_level()
	await get_tree().create_timer(8.0).timeout
	_check("Off stops it (level %d -> %d)" % [level_at_off, team.get_level()], team.get_autospawn_time() <= 0 && team.get_level() == level_at_off && team.get_next_wave_timer().is_stopped())

#	Picked again between waves: counts down right away
	dropdown.item_selected.emit(dropdown.get_item_index(2))
	await get_tree().create_timer(4.0).timeout
	_check("picking 2s between waves sends the next one (level %d -> %d)" % [level_at_off, team.get_level()], team.get_level() == level_at_off + 1)

#	The chat command changes the dropdown too
	game_scene._game_client.add_action(ActionChat.make("/autospawn 20"))
	await get_tree().create_timer(2.5).timeout
	_check("the chat command shows in the dropdown (%s)" % dropdown.text, dropdown.get_selected_id() == 20)
	game_scene._game_client.add_action(ActionChat.make("/autospawn off"))
	await get_tree().create_timer(2.5).timeout
	_check("and Off from chat too (%s)" % dropdown.text, dropdown.get_selected_id() == 0)

	game_scene._cleanup_all_objects()
	_log("AUTOSEND TEST DONE")
	get_tree().quit()


# The Hell Bat with its own art: the tower, what it shoots, the
# bats of Bat Swarm and the Engulfing Darkness buff icon. Saves
# screenshots in the user folder. Run with "--lan-test=hellbat_art".
func _run_hell_bat_art_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout

	var player: Player = PlayerManager.get_local_player()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower: Tower = _place_tower(259, player, position_list[position_list.size() / 2])
	await get_tree().process_frame
	var sprite: Node = tower.find_children("*", "Sprite2D", true, false).front()
	_check("the Hell Bat uses its new art (%s)" % sprite.texture.resource_path, sprite.texture.resource_path.contains("hell_bat_frame1"))
	_check("Bat Swarm uses the bats", tower._tower_behavior.swarm_st.data.swarm.effect_path.contains("hell_bat_swarm") && ResourceLoader.exists("res://src/effects/hell_bat_swarm.tscn"))

#	Engulfing Darkness: its own icon, not tinted
	tower._tower_behavior.darkness_bt.apply(tower, tower, 0)
	var darkness: Buff = tower.get_buff_of_type(tower._tower_behavior.darkness_bt)
	_check("Engulfing Darkness has its own icon (%s)" % darkness.get_buff_icon(), darkness.get_buff_icon().contains("engulfing_darkness") && ResourceLoader.exists(darkness.get_buff_icon()) && darkness.get_buff_icon_color() == Color.WHITE)

	game_scene._hud.visible = false
	var camera: Camera2D = game_scene._camera
	camera.position_smoothing_enabled = false
	camera.zoom = Vector2(1.4, 1.4)
	camera.position = tower.global_position + Vector2(0, -60)
	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	while _alive_creeps().size() < 3:
		await get_tree().create_timer(0.5).timeout

#	Bat Swarm right away, at the nearest creep
	var creep: Creep = _alive_creeps().front()
	tower._tower_behavior.swarm_st.target_cast_from_caster(tower, creep, 100, 1.0)
	camera.position = tower.global_position
	camera.zoom = Vector2(0.8, 0.8)
	await get_tree().create_timer(0.9).timeout
	var bat_count: int = game_scene.get_node("World/EffectsContainer").get_children().filter(func(node: Node) -> bool: return node.scene_file_path.ends_with("hell_bat_swarm.tscn")).size()
	_check("Bat Swarm shows bats (%d)" % bat_count, bat_count > 0)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_hell_bat_swarm.png"))

	camera.position = tower.global_position + Vector2(0, -60)
	camera.zoom = Vector2(1.4, 1.4)
	for i in range(3):
		await get_tree().create_timer(1.3).timeout
		await _save_screenshot(OS.get_user_data_dir().path_join("test_hell_bat_%d.png" % i))

	game_scene._cleanup_all_objects()
	_log("HELL BAT TEST DONE")
	get_tree().quit()


# Challenge creeps walking down the path, the camera following
# them: saves screenshots test_creep_art_<creep>_<n>.png in the
# user folder, to check that they face where they walk and stay
# on the ground. Run with "--lan-test=creep_art".
func _run_creep_art_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var creep_path: Path2D = Utils.find_creep_path(player, false)

	game_scene._hud.visible = false
	var camera: Camera2D = game_scene._camera
	camera.position_smoothing_enabled = false
	camera.zoom = Vector2(1.2, 1.2)

	for creep_name in ["ChallengeMass", "ChallengeBoss"]:
		var size: CreepSize.enm = CreepSize.enm.CHALLENGE_MASS if creep_name == "ChallengeMass" else CreepSize.enm.CHALLENGE_BOSS
		var creep_list: Array[Creep] = []
		for i in range(3):
			var creep: Creep = Preloads.creep_scenes[creep_name].instantiate()
			creep.set_properties(creep_path, player, size, ArmorType.enm.HEL, CreepCategory.enm.ORC, 1.0e12, 0.0, 20)
			creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, 0))
			creep._current_path_index = 1
			Utils.add_object_to_world(creep)
			creep_list.append(creep)
			await get_tree().create_timer(1.2).timeout

		var leader: Creep = creep_list.front()
		for shot in range(16):
			if !is_instance_valid(leader):
				break
			camera.position = leader.global_position + Vector2(-120, -60)
			await get_tree().create_timer(0.3 if shot % 4 != 0 else 2.5).timeout
			camera.position = leader.global_position + Vector2(-120, -60)
			await get_tree().process_frame
			await _save_screenshot(OS.get_user_data_dir().path_join("test_creep_art_%s_%02d.png" % [creep_name.to_lower(), shot]))

		for creep in creep_list:
			if is_instance_valid(creep):
				creep.remove_from_game()
		await get_tree().process_frame

#		One creep on every part of the path, so every direction
#		is seen
		for index in range(creep_path.curve.point_count - 1):
			var creep: Creep = Preloads.creep_scenes[creep_name].instantiate()
			creep.set_properties(creep_path, player, size, ArmorType.enm.HEL, CreepCategory.enm.ORC, 1.0e12, 0.0, 20)
			creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, index))
			creep._current_path_index = index + 1
			Utils.add_object_to_world(creep)
			await get_tree().create_timer(1.0).timeout
			if is_instance_valid(creep):
				camera.position = creep.global_position + Vector2(0, -60)
				await get_tree().process_frame
				await _save_screenshot(OS.get_user_data_dir().path_join("test_creep_art_%s_path%02d.png" % [creep_name.to_lower(), index]))
				creep.remove_from_game()

	_log("CREEP ART TEST DONE")
	get_tree().quit()


# Not a test: keeps sending challenge beetles and golems that
# can't die along the path, to watch them walk. Pan the camera as
# usual; close the window to stop. Run with "--lan-test=creep_show".
func _run_creep_show():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var ground_path: Path2D = Utils.find_creep_path(player, false)
	var air_path: Path2D = Utils.find_creep_path(player, true)

#	Every creep kind in turn, air creeps on the air path
	var kinds: Array = [
		["OrcMass", CreepSize.enm.MASS],
		["OrcNormal", CreepSize.enm.NORMAL],
		["OrcChampion", CreepSize.enm.CHAMPION],
		["OrcAir", CreepSize.enm.AIR],
		["OrcBoss", CreepSize.enm.BOSS],
		["ChallengeMass", CreepSize.enm.CHALLENGE_MASS],
		["ChallengeBoss", CreepSize.enm.CHALLENGE_BOSS],
	]
	var camera: Camera2D = game_scene._camera
	camera.position_smoothing_enabled = false
	var count: int = 0
	while true:
		var kind: Array = kinds[count % kinds.size()]
		var creep_path: Path2D = air_path if kind[1] == CreepSize.enm.AIR && air_path != null else ground_path
		var creep: Creep = Preloads.creep_scenes[kind[0]].instantiate()
		creep.set_properties(creep_path, player, kind[1], ArmorType.enm.HEL, CreepCategory.enm.ORC, 1.0e12, 0.0, 20)
		creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, 0))
		creep._current_path_index = 1
		Utils.add_object_to_world(creep)
		count += 1
		await get_tree().create_timer(1.5).timeout

#		A few pictures of the first creeps on the road
		if count >= 7 && count <= 9:
			var leader: Creep = Utils.get_creep_list().front()
			camera.position = Utils.get_creep_list()[mini(2, Utils.get_creep_list().size() - 1)].global_position
			await get_tree().process_frame
			await _save_screenshot(OS.get_user_data_dir().path_join("test_creep_show_%d.png" % count))


# Close-ups of every ground creep kind walking, dying and lying
# dead, zoomed in, to check feet, shadows and deaths. Saves
# test_creep_check_<kind>_<walk|dying|dead>.png in the user
# folder. Run with "--lan-test=creep_check".
func _run_creep_check():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var creep_path: Path2D = Utils.find_creep_path(player, false)
	game_scene._hud.visible = false
	var camera: Camera2D = game_scene._camera
	camera.position_smoothing_enabled = false
	game_scene._camera_controller.set_zoom_level(5)

#	A tower to kill the creeps with, so they die the normal way
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var stash_towers: Array = player.get_tower_stash().get_towers().keys()
	game_scene._build_tower.start(stash_towers[0], player)
	await get_tree().process_frame
	game_scene._build_tower.try_to_finish(player, position_list[0])
	await get_tree().create_timer(0.5).timeout
	var killer: Tower = Utils.get_tower_list().front()

	var kinds: Array = [
		["mass", "OrcMass", CreepSize.enm.MASS],
		["normal", "OrcNormal", CreepSize.enm.NORMAL],
		["champion", "OrcChampion", CreepSize.enm.CHAMPION],
		["air", "OrcAir", CreepSize.enm.AIR],
		["boss", "OrcBoss", CreepSize.enm.BOSS],
		["challenge_mass", "ChallengeMass", CreepSize.enm.CHALLENGE_MASS],
		["challenge_boss", "ChallengeBoss", CreepSize.enm.CHALLENGE_BOSS],
	]
	for kind in kinds:
		var creep: Creep = Preloads.creep_scenes[kind[1]].instantiate()
		creep.set_properties(creep_path, player, kind[2], ArmorType.enm.HEL, CreepCategory.enm.ORC, 1.0e12, 0.0, 20)
		creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, 0))
		creep._current_path_index = 1
		Utils.add_object_to_world(creep)
		await get_tree().create_timer(3.0).timeout

		camera.position = creep.get_visual_position() + Vector2(0, -60)
		await get_tree().create_timer(0.3).timeout
		camera.position = creep.get_visual_position() + Vector2(0, -60)
		await get_tree().process_frame
		await _save_screenshot(OS.get_user_data_dir().path_join("test_creep_check_%s_walk.png" % kind[0]))

#		NOTE: the ground, air creeps fall down there
		var death_position: Vector2 = creep.position
		killer.kill_instantly(creep)
		camera.position = death_position + Vector2(0, -60)
		if kind[0] == "air":
			await get_tree().create_timer(0.3).timeout
			await _save_screenshot(OS.get_user_data_dir().path_join("test_creep_check_air_falling.png"))
		await get_tree().create_timer(0.7).timeout
		await _save_screenshot(OS.get_user_data_dir().path_join("test_creep_check_%s_dying.png" % kind[0]))
		await get_tree().create_timer(1.6).timeout
		await _save_screenshot(OS.get_user_data_dir().path_join("test_creep_check_%s_dead.png" % kind[0]))

	_log("done")
	get_tree().quit()


# The tutorial goes step by step as the player does each thing,
# and ends after wave 8. Saves screenshots in the user folder.
# Run with "--lan-test=tutorial".
func _run_tutorial_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	title_screen._start_tutorial()
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var guide: TutorialGuide = _find_node_of_type(get_tree().root, TutorialGuide)
	_check("the tutorial starts", Globals.is_tutorial() && guide != null && guide.get_step() == 0)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_tutorial_0.png"))

	guide._next_button.pressed.emit()
	await get_tree().process_frame
	_check("Next goes to the elements step", guide.get_step() == 1 && guide._frame_target == game_scene._hud._elements_button)
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_tutorial_1.png"))

	_check("the tutorial plays Random with upgrades", Globals.get_game_mode() == GameMode.enm.RANDOM_WITH_UPGRADES)
	player.research_element(Element.enm.NATURE)
	await get_tree().process_frame
	_check("researching goes to the roll step", guide.get_step() == 2)
	hud_open_elements(game_scene)
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_tutorial_roll.png"))

	game_scene._on_player_requested_to_roll_towers()
	var roll_msec: int = Time.get_ticks_msec()
	while guide.get_step() == 2 && Time.get_ticks_msec() - roll_msec < 3000:
		await get_tree().process_frame
	_check("rolling goes to the build step (%d towers in the stash)" % player.get_tower_stash().get_towers().size(), guide.get_step() == 3)
	game_scene._hud.close_all_windows()

	var stash_towers: Array = player.get_tower_stash().get_towers().keys()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	game_scene._build_tower.start(stash_towers[0], player)
	await get_tree().process_frame
	game_scene._build_tower.try_to_finish(player, position_list[0])
	var build_msec: int = Time.get_ticks_msec()
	while guide.get_step() == 3 && Time.get_ticks_msec() - build_msec < 3000:
		await get_tree().process_frame
	_check("building goes to the start step (%d towers)" % Utils.get_tower_list().size(), guide.get_step() == 4)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_tutorial_3.png"))

	game_scene._start_game()
	await get_tree().create_timer(0.5).timeout
	_check("starting goes to the waves step", guide.get_step() == 5)
	guide._next_button.pressed.emit()
	await get_tree().process_frame
	_check("then wave 1", guide.get_step() == 6)
	player.wave_finished.emit(1)
	await get_tree().process_frame
	_check("wave 1 done goes to new towers", guide.get_step() == 7)
	guide._next_button.pressed.emit()
	await get_tree().process_frame
	_check("then items", guide.get_step() == 8)
	var item_ids: Array = ItemProperties.get_item_id_list().filter(func(id: int) -> bool: return ItemProperties.get_type(id) == ItemType.enm.REGULAR)
	Utils.get_tower_list()[0].get_item_container().add_item(Item.make(item_ids[0], player))
	await get_tree().create_timer(0.2).timeout
	_check("an item on a tower goes to levels and upgrades", guide.get_step() == 9 && guide._next_button.visible)
	guide._next_button.pressed.emit()
	await get_tree().process_frame
	_check("Next goes to the bosses step", guide.get_step() == 10)

	player.get_team().modify_lives(-95)
	_check("the tutorial can't be lost", player.get_team().get_lives_percent() >= TutorialGuide.MIN_LIVES)

	player._on_wave_spawner_wave_finished(8)
	await get_tree().create_timer(0.3).timeout
	var roguelike_hud: RoguelikeHud = game_scene._hud._roguelike_hud
	_check("wave 8 goes to the boon step, with an offer open", guide.get_step() == 11 && roguelike_hud._boon_panel.visible)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_tutorial_boon.png"))
	roguelike_hud._on_boon_card_pressed(player.get_roguelike().get_current_offer()[0])
	await get_tree().create_timer(0.5).timeout
	_check("choosing a boon goes to the merchant step", guide.get_step() == 12 && guide._frame_target == roguelike_hud._boons_button)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_tutorial_merchant.png"))
	guide._next_button.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	_check("then the tutorial is done", guide._done_panel != null && guide._done_panel.visible)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_tutorial_done.png"))
	_check("no Save run in the tutorial", !SavedRun.can_save())

	_log("done")
	get_tree().quit()


func hud_open_elements(game_scene: GameScene):
	game_scene._hud._elements_button.button_pressed = true


# Save run and Continue run: towers, items, gold, elements,
# lives, boons and the wave come back. Saves screenshots in the
# user folder. Run with "--lan-test=save".
func _run_save_test():
	SavedRun.delete()
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	_check("no Continue run without a save", !title_screen._main_menu.continue_button.visible)
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1234, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, true)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()

#	A run with some progress
	player.add_gold(500)
	player.add_tomes(20)
	player.research_element(Element.enm.FIRE)
	player.research_element(Element.enm.FIRE)
	player.get_team().modify_lives(-23)
	player.get_roguelike()._gain_boon(player.get_roguelike()._roll_random_key())
	var stash_towers: Array = player.get_tower_stash().get_towers().keys()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	for i in 2:
		game_scene._build_tower.start(stash_towers[i], player)
		await get_tree().process_frame
		game_scene._build_tower.try_to_finish(player, position_list[i * 3])
		await get_tree().create_timer(0.4).timeout
	var towers: Array[Tower] = Utils.get_tower_list()
	_check("built 2 towers", towers.size() == 2)
	towers[0].add_exp(500)
	var item_ids: Array = ItemProperties.get_item_id_list().filter(func(id: int) -> bool: return ItemProperties.get_type(id) == ItemType.enm.REGULAR)
	towers[0].get_item_container().add_item(Item.make(item_ids[0], player))
	player.get_item_stash().add_item(Item.make(item_ids[1], player), 4)
	player.get_team().restore_level(6)
	await get_tree().process_frame

	var before: Dictionary = {
		"gold": player.get_gold(),
		"tomes": player.get_tomes(),
		"fire": player.get_element_level(Element.enm.FIRE),
		"lives": player.get_team().get_lives_percent(),
		"boons": Array(player.get_roguelike().get_boon_list()),
		"tower_ids": towers.map(func(t: Tower) -> int: return t.get_id()),
		"level0": towers[0].get_level(),
		"items0": towers[0].get_items().map(func(i: Item) -> int: return i.get_id()),
		"pos0": towers[0].get_position_wc3_2d(),
		"stash_item": player.get_item_stash().get_item_at_index(4).get_id(),
	}

	var next_wave: int = SavedRun.save(player)
	_check("saved, wave 7 is next (%d)" % next_wave, next_wave == 7 && SavedRun.exists())

#	Back to the title screen, Continue run is there
	EventBus.player_requested_quit_to_title.emit()
	title_screen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(1.0).timeout
	_check("Continue run on the main menu", title_screen._main_menu.continue_button.is_visible_in_tree())
	title_screen._main_menu.continue_button.pressed.emit()
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_save_continue_menu.png"))
	var menu: ContinueRunMenu = _find_node_of_type(title_screen, ContinueRunMenu)
	_check("the overview shows the wave and worker", menu._wave_label.text.contains("Wave 7") && menu._worker_label.text == BuilderProperties.get_display_name(int(menu._data["builder_id"])))

	menu.continue_pressed.emit(menu._data)
	game_scene = await _wait_for_node_of_type(GameScene)
	await game_scene.saved_run_restored
	await get_tree().create_timer(1.0).timeout
	player = PlayerManager.get_local_player()
	towers = Utils.get_tower_list()
	towers.sort_custom(func(a: Tower, b: Tower) -> bool: return before["tower_ids"].find(a.get_id()) < before["tower_ids"].find(b.get_id()))
	_check("gold back (%s vs %s)" % [player.get_gold(), before["gold"]], is_equal_approx(player.get_gold(), before["gold"]))
	_check("tomes back", player.get_tomes() == before["tomes"])
	_check("elements back", player.get_element_level(Element.enm.FIRE) == before["fire"])
	_check("lives back", is_equal_approx(player.get_team().get_lives_percent(), before["lives"]))
	_check("boons back (%s)" % [player.get_roguelike().get_boon_list()], Array(player.get_roguelike().get_boon_list()) == before["boons"])
	_check("towers back (%s)" % [towers.map(func(t: Tower) -> int: return t.get_id())], towers.map(func(t: Tower) -> int: return t.get_id()) == before["tower_ids"])
	_check("tower level and place back", towers.size() == 2 && towers[0].get_level() == before["level0"] && towers[0].get_position_wc3_2d().distance_to(before["pos0"]) < 1)
	_check("tower items back", towers.size() == 2 && towers[0].get_items().map(func(i: Item) -> int: return i.get_id()) == before["items0"])
	_check("stash item back in its slot", player.get_item_stash().get_item_at_index(4) != null && player.get_item_stash().get_item_at_index(4).get_id() == before["stash_item"])
	_check("wave 7 is next", player.get_team().get_level() == 7 && player.get_team().get_last_finished_level() == 6)
	_check("the build spots are taken", !game_scene._build_space.can_build_at_pos(player, position_list[0]))
	await _save_screenshot(OS.get_user_data_dir().path_join("test_save_continued.png"))

#	Starting the game sends wave 7
	game_scene._start_game()
	await get_tree().create_timer(4.0).timeout
	var creeps: Array[Creep] = Utils.get_creep_list()
	_check("wave 7 starts (level %d, %d creeps, wave %s)" % [player.get_team().get_level(), creeps.size(), creeps[0].get_spawn_level() if !creeps.is_empty() else -1], player.get_team().get_level() == 7 && !creeps.is_empty() && creeps[0].get_spawn_level() == 7)

#	The save stays until the run ends
	_check("save kept while playing", SavedRun.exists())
	SavedRun.delete_if_current_run()
	_check("deleted when the run ends", !SavedRun.exists())

	_log("done")
	get_tree().quit()


# Quality of life: hotkey letters on the top bar, E opens the
# Elements menu, the damage numbers setting, click to confirm on
# Restart and Quit, the Boons button's run list and countdowns.
# Saves screenshots in the user folder. Run with
# "--lan-test=qol".
func _run_qol_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, true)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var hud: HUD = game_scene._hud
	var player: Player = PlayerManager.get_local_player()

#	E opens the Elements menu
	var key: InputEventKey = InputEventKey.new()
	key.physical_keycode = KEY_E
	key.pressed = true
	Input.parse_input_event(key)
	await get_tree().process_frame
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	await get_tree().create_timer(0.3).timeout
	_check("E opens the Elements menu", hud._elements_menu.visible)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_qol_top_bar.png"))
	hud.close_all_windows()

#	Countdowns: wave 5 finished, boon after wave 8
	var run: RoguelikeRun = player.get_roguelike()
	run._last_finished_level = 5
	run.changed.emit()
	await get_tree().process_frame
	var roguelike_hud: RoguelikeHud = _find_node_of_type(hud, RoguelikeHud)
	_check("boon countdown", run.get_waves_until_boon() == 3 && roguelike_hud._countdown_label.text.contains("Boon in 3"))
	_check("merchant countdown", run.get_waves_until_merchant() == RoguelikeRun.MERCHANT_EVERY - 5)

#	The Boons button with no offer opens the run list
#	A long run: 45 boons (about a 360 wave run)
	for i in 45:
		var boon_key: String = run._roll_random_key()
		if !boon_key.is_empty():
			run._gain_boon(boon_key)
	roguelike_hud._boons_button.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	var screen_height: float = get_viewport().get_visible_rect().size.y
	_check("Boons button opens the run list (%d entries)" % roguelike_hud._owned_boon_grid.get_child_count(), roguelike_hud._owned_panel.visible && roguelike_hud._owned_boon_grid.get_child_count() > 10)
	_check("the run list fits on the screen", roguelike_hud._owned_panel.get_global_rect().end.y <= screen_height)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_qol_owned.png"))
	roguelike_hud._owned_panel.hide()

#	Shift-click keeps building the same tower
	var stash_towers: Array = player.get_tower_stash().get_towers().keys()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	if !stash_towers.is_empty() && position_list.size() >= 2:
		var tower_id: int = stash_towers.filter(func(id: int) -> bool: return TowerProperties.get_cost(id) <= player.get_gold() / 2).front()
		game_scene._build_tower.start(tower_id, player)
		await get_tree().process_frame
		Input.action_press("shift")
		game_scene._build_tower.try_to_finish(player, position_list[0])
		Input.action_release("shift")
		await get_tree().create_timer(0.5).timeout
		_check("shift-click keeps the tower on the cursor", game_scene._mouse_state.get_state() == MouseState.enm.BUILD_TOWER)
		game_scene._build_tower.try_to_finish(player, position_list[1])
		await get_tree().create_timer(0.5).timeout
		_check("a normal click builds the second one and stops", game_scene._mouse_state.get_state() == MouseState.enm.NONE && Utils.get_tower_list().size() == 2)
	else:
		_check("shift-click test has towers and room", false)

#	Damage numbers off: no floating damage text
	Settings.set_setting(Settings.SHOW_DAMAGE_NUMBERS, false)
	_check("damage numbers setting off", !Settings.get_bool_setting(Settings.SHOW_DAMAGE_NUMBERS))
	Settings.set_setting(Settings.SHOW_DAMAGE_NUMBERS, true)

#	Run end panel: Run stats shows towers and where lives were
#	lost
	player.get_team().record_leak(7, 4.0, "Champion")
	player.get_team().record_leak(7, 1.0, "Normal")
	player.get_team().record_leak(12, 2.0, "Boss")
	var end_panel: RunEndPanel = RunEndPanel.make_defeat(RoguelikeRewards.get_defeat_info(player))
	game_scene._show_run_end_panel(end_panel)
	await get_tree().create_timer(0.3).timeout
	end_panel._stats_button.pressed.emit()
	await get_tree().create_timer(0.3).timeout
	var stats_text: String = end_panel._text_label.get_parsed_text()
	_check("run stats show where lives were lost", stats_text.contains("Wave 7") && stats_text.contains("1 Normal") && stats_text.contains("Best towers"))
	await _save_screenshot(OS.get_user_data_dir().path_join("test_qol_run_stats.png"))
	end_panel._stats_button.pressed.emit()
	await get_tree().process_frame
	_check("Summary goes back", end_panel._text_label.get_parsed_text().contains("portal"))
	end_panel.queue_free()
	await get_tree().process_frame

#	Quit and Restart ask with a popup, the menu stays as it is
	EventBus.player_requested_game_menu.emit()
	await get_tree().create_timer(0.3).timeout
	var game_menu: Node = game_scene._game_menu
	var quit_button: Button = game_menu._quit_button
	var menu_size: Vector2 = game_menu.size
	var quit_text: String = quit_button.text
	var quitted: Array = [false]
	game_menu.quit_pressed.connect(func(): quitted[0] = true)
	quit_button.pressed.emit()
	await get_tree().process_frame
	var popup: ConfirmPopup = _find_node_of_type(get_tree().root, ConfirmPopup)
	_check("Quit opens a popup", popup != null && !quitted[0] && quit_button.text == quit_text && game_menu.size == menu_size)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_qol_confirm.png"))
	popup._no_button.pressed.emit()
	await get_tree().process_frame
	_check("No closes it and nothing happens", _find_node_of_type(get_tree().root, ConfirmPopup) == null && !quitted[0] && game_menu.visible)

	_log("done")
	get_tree().quit()


# The Patch notes button on the main menu opens the notes and
# Close goes back. Saves screenshots in the user folder. Run
# with "--lan-test=patch_notes".
func _run_patch_notes_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(1.0).timeout
	var button: Button = title_screen._main_menu.patch_notes_button
	_check("patch notes button on the main menu", button != null && button.visible)
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	_check("button in the column on the left, on the screen", button.get_global_rect().end.x < screen_size.x / 3 && button.get_global_rect().end.y <= screen_size.y)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_patch_notes_button.png"))

	button.pressed.emit()
	await get_tree().create_timer(0.5).timeout
	var menu: PatchNotesMenu = _find_node_of_type(title_screen, PatchNotesMenu)
	_check("patch notes open", menu != null && menu.is_visible_in_tree() && !button.is_visible_in_tree())
	_check("patch notes fit on the screen", menu.get_global_rect().end.y <= screen_size.y && menu.get_global_rect().position.y >= 0)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_patch_notes_menu.png"))

	menu.close_pressed.emit()
	await get_tree().create_timer(0.3).timeout
	_check("close goes back to the main menu", button.visible && !menu.is_visible_in_tree())
	_log("done")
	get_tree().quit()


# Playtester feedback: the intro camera, rarity gems that show
# up as the stash gets items, HUD tooltips over the end of
# game panel, bold numbers and jump to the action. Saves
# screenshots in the user folder. Run with
# "--lan-test=feedback --intro-camera".
func _run_feedback_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	var camera_controller: CameraController = game_scene._camera_controller

	var path_start: Vector2 = camera_controller._intro_path[0] if !camera_controller._intro_path.is_empty() else Vector2.INF
	_check("intro waits where the creeps come in", camera_controller.is_intro_playing() && camera_controller.get_zoom_level() == CameraController.INTRO_PATH_ZOOM_LEVEL && game_scene._camera.position.distance_to(path_start) < CameraController.INTRO_PATH_SMOOTHING)
	var loading_screen: LoadingScreen = _find_node_of_type(get_tree().root, LoadingScreen)
	if loading_screen != null:
		await loading_screen.fade_started
	await get_tree().create_timer(0.6).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_feedback_intro_0.png"))

	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	camera_controller._input(click)
	await get_tree().create_timer(1.6).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_feedback_intro_1.png"))
	_check("one click doesn't skip the intro", camera_controller.is_intro_playing())
	await get_tree().create_timer(1.6).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_feedback_intro_2.png"))
	camera_controller._input(click)
	_check("two clicks more than 3 s apart don't skip it", camera_controller.is_intro_playing())
	await get_tree().create_timer(0.5).timeout
	camera_controller._input(click)
	_check("two clicks within 3 s skip the intro to the player's spot", !camera_controller.is_intro_playing() && game_scene._camera.position.distance_to(camera_controller._home_position) < 1 && camera_controller.get_zoom_level() == 4)

#	NOTE: the first timeslot came during the intro
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var hud: HUD = game_scene._hud

#	Rarity gems: none at first, then one per rarity that came in
	var item_rarity_filter: RarityFilter = hud._item_stash_menu._rarity_filter
	_check("no rarity gems in an empty stash", !item_rarity_filter.is_gem_shown(Rarity.enm.COMMON) && !item_rarity_filter.is_gem_shown(Rarity.enm.UNCOMMON))
	hud._item_stash_menu.show()
	var item_by_rarity: Dictionary = {}
	for item_id in ItemProperties.get_item_id_list():
		var rarity: Rarity.enm = ItemProperties.get_rarity(item_id)
		if !item_by_rarity.has(rarity) && ItemProperties.get_type(item_id) == ItemType.enm.REGULAR:
			item_by_rarity[rarity] = item_id
	player.get_item_stash().add_item(Item.make(item_by_rarity[Rarity.enm.UNCOMMON], player))
	await get_tree().create_timer(0.1).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_feedback_gem_pop.png"))
	await get_tree().create_timer(0.6).timeout
	_check("uncommon gem shows after an uncommon item", item_rarity_filter.is_gem_shown(Rarity.enm.UNCOMMON) && !item_rarity_filter.is_gem_shown(Rarity.enm.RARE))
	var slot_count: int = hud._item_stash_menu._item_grid.get_child_count()
	_check("stash starts with %d slots" % slot_count, slot_count == ItemStashMenu.MIN_ROW_COUNT * ItemStashMenu.COLUMN_COUNT)
	for i in 20:
		player.get_item_stash().add_item(Item.make(item_by_rarity[Rarity.enm.RARE], player))
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_feedback_stash_grown.png"))
	_check("stash grows to keep a free row", hud._item_stash_menu._item_grid.get_child_count() == 5 * ItemStashMenu.COLUMN_COUNT)
#	Filter by rare, then the stash empties: the uncommon gem
#	goes, the selected rare one stays until another is picked
	var rare_gem: Button = null
	for button in item_rarity_filter._get_gem_button_list():
		if button.rarity_list[0] == Rarity.enm.RARE:
			rare_gem = button
	rare_gem.button_pressed = true
	for item in player.get_item_stash().get_item_list():
		player.get_item_stash().remove_item(item)
	await get_tree().create_timer(0.3).timeout
	_check("stash shrinks back when emptied", hud._item_stash_menu._item_grid.get_child_count() == ItemStashMenu.MIN_ROW_COUNT * ItemStashMenu.COLUMN_COUNT)
	_check("gem leaves with its last item", !item_rarity_filter.is_gem_shown(Rarity.enm.UNCOMMON))
	_check("the selected gem stays while selected", item_rarity_filter.is_gem_shown(Rarity.enm.RARE))
	item_rarity_filter._get_button_list()[0].button_pressed = true
	await get_tree().create_timer(0.3).timeout
	_check("and goes once another filter is picked", !item_rarity_filter.is_gem_shown(Rarity.enm.RARE))
	hud._item_stash_menu.hide()

#	HUD tooltips go over the end of game panel
	var panel: RunEndPanel = RunEndPanel.make_defeat(RoguelikeRewards.get_defeat_info(player))
	game_scene._show_run_end_panel(panel)
	await get_tree().create_timer(0.3).timeout
	var tooltip_button: Button = hud._item_stash_button.get_child(0) if hud._item_stash_button.get_child(0) is Button else _find_node_of_type(hud, Button)
	ButtonTooltip.show_tooltip(tooltip_button, RichTexts.get_tower_text(515, player), ButtonTooltip.Location.BOTTOM)
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_feedback_tooltip_over_panel.png"))
	_check("tooltip draws over the end panel", hud._button_tooltip_bottom.z_index > panel.z_index && hud._button_tooltip_bottom.visible)
	ButtonTooltip._tooltip_instance_bottom._clear_current_button()
	panel.queue_free()
	await get_tree().create_timer(0.3).timeout

#	Jump to the action: creeps walking, zoomed out, camera home
	var creep_path: Path2D = Utils.find_creep_path(player, false)
	for i in 4:
		var creep: Creep = Preloads.creep_scenes["ChallengeMass"].instantiate()
		creep.set_properties(creep_path, player, CreepSize.enm.CHALLENGE_MASS, ArmorType.enm.HEL, CreepCategory.enm.ORC, 1.0e12, 0.0, 20)
		creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, 0))
		creep._current_path_index = 1
		Utils.add_object_to_world(creep)
		await get_tree().create_timer(0.8).timeout
	await get_tree().create_timer(3.0).timeout
	camera_controller.set_zoom_level(1)
	game_scene._camera.position = camera_controller._home_position
	await get_tree().create_timer(0.3).timeout
	var target_creep: Creep = camera_controller._get_action_creep()
	camera_controller.jump_to_action()
	await get_tree().create_timer(CameraController.JUMP_DURATION + 0.2).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_feedback_jump.png"))
	_check("jump goes to the leading creep and zooms in", target_creep != null && camera_controller.get_zoom_level() == CameraController.JUMP_ZOOM_LEVEL && game_scene._camera.position.distance_to(camera_controller._flight_target_position) < 1)

	_log("done")
	get_tree().quit()


# Hybrid towers (docs/hybrid_towers.md): both elements count,
# both are needed, uniques unlock by element pairs, and every
# hybrid tower of batch 1 fights without script errors. Saves
# a screenshot in the user folder. Run with "--lan-test=hybrid".
func _run_hybrid_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()

	var hybrid_list: Array[int] = []
	for tower_id in TowerProperties.get_tower_id_list():
		if HybridTowers.is_hybrid(tower_id):
			hybrid_list.append(tower_id)
	hybrid_list.sort()
	_check("all 21 pairs have their 3 hybrid towers (%d)" % hybrid_list.size(), hybrid_list.size() == 63)
	_check("Steam Vent is Fire + Ice", HybridTowers.get_elements(1001) == [Element.enm.FIRE, Element.enm.ICE])
	_check("element levels needed: purple 10, its tier 2 13, unique 15 (%d, %d, %d)" % [TowerProperties.get_required_element_level(1001), TowerProperties.get_required_element_level(1002), TowerProperties.get_required_element_level(1003)], TowerProperties.get_required_element_level(1001) == 10 && TowerProperties.get_required_element_level(1002) == 13 && TowerProperties.get_required_element_level(1003) == 15)

#	Both elements are needed
	var levels: Dictionary = player._element_level_map
	levels[Element.enm.FIRE] = 10
	levels[Element.enm.ICE] = 9
	var one_short: bool = TowerProperties.element_level_foo(1001, player)
	levels[Element.enm.ICE] = 10
	_check("Steam Vent needs Fire 10 AND Ice 10", !one_short && TowerProperties.element_level_foo(1001, player) && !TowerProperties.element_level_foo(1002, player))
	levels[Element.enm.FIRE] = 0
	levels[Element.enm.ICE] = 0

#	Kept out of the normal rolls and random unlocks
	var in_groups: bool = false
	for element in Element.get_list():
		for rarity in Rarity.get_list():
			for tower_id in TowerDistribution._tower_groups_all_tiers[element][rarity]:
				if HybridTowers.is_hybrid(tower_id):
					in_groups = true
	_check("hybrids are not in the normal tower rolls", !in_groups)
	var locked_hybrid: bool = Progression.get_locked_unique_families().any(func(family_id: int) -> bool: return HybridTowers.is_hybrid_family(family_id))
	_check("hybrid uniques are not in the random unlocks", !locked_hybrid)
	var to_unlock: int = HybridTowers.get_family_to_unlock({Element.enm.FIRE: 10, Element.enm.ICE: 12, Element.enm.ASTRAL: 9}, [])
	_check("a win with Fire 10 + Ice 12 unlocks The Boiling Glacier (%d)" % to_unlock, to_unlock == 1003)
	var many: Dictionary = {Element.enm.FIRE: 15, Element.enm.ICE: 13, Element.enm.STORM: 14, Element.enm.IRON: 12, Element.enm.NATURE: 11}
	var top_pair: int = HybridTowers.get_family_to_unlock(many, [])
	var next_pair: int = HybridTowers.get_family_to_unlock(many, [top_pair])
	_check("with many elements high, a win unlocks only the top pair: Fire + Storm, then Fire + Ice (%d, %d)" % [top_pair, next_pair], top_pair == 1024 && next_pair == 1003)

#	Winning with Fire and Ice at 10 unlocks their unique hybrid
#	and lists it among the unlocks
	Progression.reset_active_profile()
	levels[Element.enm.FIRE] = 10
	levels[Element.enm.ICE] = 11
	var captured: Array = []
	var capture: Callable = func(summary: Dictionary): captured.append(summary)
	EventBus.roguelike_rewards_granted.connect(capture)
	player.get_team()._grant_roguelike_rewards()
	EventBus.roguelike_rewards_granted.disconnect(capture)
	var win_summary: Dictionary = captured[0] if !captured.is_empty() else {}
	_check("a win with Fire 10 + Ice 11 unlocks The Boiling Glacier (%s)" % [win_summary.get("hybrids", [])], win_summary.get("hybrids", []) == [1003] && Progression.is_family_unlocked(1003) && RoguelikeRewards.summary_to_text(win_summary).contains("The Boiling Glacier"))
	Progression.reset_active_profile()
	levels[Element.enm.FIRE] = 0
	levels[Element.enm.ICE] = 0

#	Build all of them near the road
	var path: WavePath = null
	for node in game_scene.get_node("World/PathContainer").get_children():
		if node is WavePath && !node.is_air:
			path = node
			break
	var road: PackedVector2Array = path.curve.get_baked_points()
	var positions: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var distance_to_road: Callable = func(pos: Vector2) -> float:
		var wc3: Vector2 = VectorUtils.canvas_to_wc3_2d(pos)
		var best: float = 1e9
		for i in range(0, road.size(), 4):
			best = minf(best, wc3.distance_to(path.to_global(road[i])))
		return best
	positions.sort_custom(func(a: Vector2, b: Vector2) -> bool: return distance_to_road.call(a) < distance_to_road.call(b))
	var towers: Array[Tower] = []
	var used: Array[Vector2] = []
	for tower_id in hybrid_list:
		for pos in positions:
			if used.any(func(other: Vector2) -> bool: return other.distance_to(pos) < 130):
				continue
			used.append(pos)
			towers.append(_place_tower(tower_id, player, pos))
			break
	await get_tree().process_frame

	var ice_tower: Tower = towers[0]
	_check("a Fire + Ice hybrid counts as Ice and as Fire", ice_tower.has_element(Element.enm.ICE) && ice_tower.has_element(Element.enm.FIRE) && TargetType.new(TargetType.TOWERS + TargetType.ELEMENT_ICE).match(ice_tower) && TargetType.new(TargetType.TOWERS + TargetType.ELEMENT_FIRE).match(ice_tower))
	var tooltip: String = RichTexts.get_tower_text(1001, player)
	_check("the tooltip names both elements", tooltip.contains(Element.get_display_string(Element.enm.FIRE)) && tooltip.contains(Element.get_display_string(Element.enm.ICE)))

#	Each tower fights its own tough creeps, held still within
#	its range, so the towers near the start of the road don't
#	take every kill
	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	await get_tree().create_timer(0.5).timeout
	for creep in _alive_creeps():
		creep.remove_from_game()
	var silent: Array = []
	var most_poison_stacks: int = 0
	for tower in towers:
		var spot: Vector2 = tower.get_position_wc3_2d() + Vector2(250, 0)
		var creeps: Array[Creep] = []
		for i in range(3):
			creeps.append(_spawn_test_creep(path, player, CreepSize.enm.NORMAL, 1.0e8))
		var start_msec: int = Time.get_ticks_msec()
		while Time.get_ticks_msec() - start_msec < (5000 if tower.get_id() == 1030 else 2500):
			for i in creeps.size():
				if is_instance_valid(creeps[i]):
					creeps[i].set_position_wc3_2d(spot + Vector2(0, 60 * i))
			await get_tree().process_frame
		if tower._damage_dealt_total <= 0:
			silent.append(tower.get_display_name())
		if tower.get_id() == 1030:
			for creep in creeps:
				var poison: Buff = creep.get_buff_of_type(tower._tower_behavior.poison_bt) if is_instance_valid(creep) else null
				if poison != null:
					most_poison_stacks = maxi(most_poison_stacks, poison.get_level())
		for creep in creeps:
			if is_instance_valid(creep):
				creep.remove_from_game()
	_check("every hybrid tower deals damage (silent: %s)" % [silent], silent.is_empty())
	_check("Thunderbird poison stacks on creeps (most stacks: %d)" % most_poison_stacks, most_poison_stacks >= 2)

#	Star Reliquary: weak creeps dying in its range light a star
	var reliquary: Tower = towers[hybrid_list.find(1016)]
	for i in range(12):
		var weak: Creep = _spawn_test_creep(path, player, CreepSize.enm.MASS, 1.0)
		var wait_msec: int = Time.get_ticks_msec()
		while is_instance_valid(weak) && weak.is_inside_tree() && Time.get_ticks_msec() - wait_msec < 4000:
			weak.set_position_wc3_2d(reliquary.get_position_wc3_2d() + Vector2(200, 0))
			await get_tree().process_frame
		if is_instance_valid(weak):
			weak.remove_from_game()
	var dynamo: Tower = towers[hybrid_list.find(1009)]
	_check("Star Reliquary lights a star from kills in its range (%d kills, %d stars)" % [reliquary.user_int, reliquary._tower_behavior.get_stars()], reliquary._tower_behavior.get_stars() >= 1)
	await get_tree().create_timer(1.2).timeout
	var starred: Tower = null
	for other in towers:
		if other != reliquary && other.get_position_wc3_2d().distance_to(reliquary.get_position_wc3_2d()) < 400:
			starred = other
			break
	var star_buff: Buff = starred.get_buff_of_type(reliquary._tower_behavior.star_bt) if starred != null else null
	_check("Soul Stars give towers nearby attack and spell damage (%s)" % (star_buff.get_level() if star_buff != null else "no buff"), star_buff != null && star_buff.get_level() >= 1)
	_check("Dynamo Foundry gathers charge (%d)" % dynamo.user_int, dynamo.user_int > 0)

#	The tower stash: hybrids have a frame in both element colors
	for element in Element.get_list():
		levels[element] = 15
	for panel in get_tree().root.find_children("*", "RunEndPanel", true, false):
		panel.queue_free()
	var stash: Control = game_scene._hud._tower_stash_menu
	stash.show()
	await get_tree().create_timer(0.5).timeout
	for scroll in stash.find_children("*", "ScrollContainer", true, false):
		scroll.scroll_vertical = 100000
	await get_tree().create_timer(0.3).timeout
	var framed: int = stash.find_children("*", "HybridFrame", true, false).size()
	_check("hybrid icons in the tower stash have the two-color frame (%d)" % framed, framed > 0)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_hybrid_stash.png"))
	stash.hide()
	var auras: int = towers.filter(func(tower: Tower) -> bool: return !tower.find_children("*", "HybridAura", true, false).is_empty()).size()
	_check("every hybrid tower has the glowing ring (%d of %d)" % [auras, towers.size()], auras == towers.size())

	var camera: Camera2D = game_scene._camera
	camera.position_smoothing_enabled = false
	camera.zoom = Vector2(0.9, 0.9)
	camera.position = towers[0].global_position
	game_scene._hud.visible = false
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_hybrid_towers.png"))
	game_scene._hud.visible = true

#	Damage tags: abilities that deal damage say which kind
	var stormforged_text: String = RichTexts.get_aura_text_long(109)
	var focus_text: String = RichTexts.get_ability_text_long(780)
	var hellfire_text: String = RichTexts.get_ability_text_long(809)
	_check("Stormforged says it deals spell damage", stormforged_text.contains("Spell damage[/color]"))
	_check("Hellfire's burn says it deals spell damage", hellfire_text.contains("Spell damage[/color]"))
	_check("Focus, which only raises damage, has no damage tag", !focus_text.contains("Scales with"))

#	Attunement: a stack every wave, damage grows with it
	var attuned: Tower = towers[0]
	var damage_before: float = attuned.get_damage_add_percent()
	var attunement_before: int = attuned.get_attunement()
	attuned.get_player().get_team().level_changed.emit()
	attuned.get_player().get_team().level_changed.emit()
	_check("a hybrid gains Attunement every wave (%d -> %d)" % [attunement_before, attuned.get_attunement()], attuned.get_attunement() == attunement_before + 2)
	_check("ability damage grows with level (x%.2f at level 10)" % HybridTowerHelpers.level_scale(_level_to(attuned, 10)), is_equal_approx(HybridTowerHelpers.level_scale(attuned), 1.3))
	_check("Attunement adds damage (%.2f -> %.2f)" % [damage_before, attuned.get_damage_add_percent()], attuned.get_damage_add_percent() > damage_before)

#	Support hybrids grow their support: the Rainmaker gets no
#	damage from Attunement but more targets, auras grow
	var rainmaker: Tower = towers[hybrid_list.find(1028)]
	var rain_damage: float = rainmaker.get_damage_add_percent()
	var rain_targets: int = rainmaker.get_target_count()
	for i in range(15):
		rainmaker.get_player().get_team().level_changed.emit()
	_check("Rainmaker: Attunement gives no damage (%.2f -> %.2f)" % [rain_damage, rainmaker.get_damage_add_percent()], is_equal_approx(rainmaker.get_damage_add_percent(), rain_damage))
	_check("Rainmaker: 15 waves of Attunement give 1 more target (%d -> %d)" % [rain_targets, rainmaker.get_target_count()], rainmaker.get_target_count() == rain_targets + 1)
	if hybrid_list.has(1013):
		var mire: Tower = towers[hybrid_list.find(1013)]
		_check("Blight Mire: 15 waves of Attunement give 1 more projectile (%d stacks, %d projectiles)" % [mire.get_attunement(), mire.get_target_count()], mire.get_attunement() >= 15 && mire.get_target_count() == 1 + mire.get_attunement() / 15)
		_check("Blight Mire: the Attunement text shows the projectiles", HybridTowers.get_attunement_text(mire).contains("more projectile every 15 waves"))
	if hybrid_list.has(1007):
		var tesla: Tower = towers[hybrid_list.find(1007)]
		_check("Tesla Coil: Attunement gives more bounces (%d stacks, %d bounces)" % [tesla.get_attunement(), tesla.get_bounce_count_max()], tesla.get_bounce_count_max() == 3 + HybridTowers.get_extra_bounces(tesla.get_attunement()) && tesla.get_bounce_count_max() > 3)
		_check("Tesla Coil: the tower tooltip says it bounces more", RichTexts.get_tower_specials_and_extra_text(1007).contains("more bounce every 15 waves"))
	if hybrid_list.has(1025):
		var cannon: Tower = towers[hybrid_list.find(1025)]
		var biggest_splash: float = cannon.get_splash_map().keys().max()
		_check("Frost Cannon: Attunement gives a bigger splash (%d stacks, radius %.0f)" % [cannon.get_attunement(), biggest_splash], biggest_splash > 200)
	_check("Rainmaker: the growth tooltip talks about Soaked", RichTexts.get_tower_specials_and_extra_text(1028).contains("Soaked"))
	_check("Sun Prism: the tooltip says its aura grows", RichTexts.get_tower_specials_and_extra_text(1019).contains("auras and debuffs"))

#	Levels always improve a hybrid: every one has an ability
#	with a Level Bonus
	var no_level_bonus: Array = []
	for tower_id in hybrid_list:
		var has_bonus: bool = TowerProperties.get_ability_id_list(tower_id).any(func(ability_id: int) -> bool: return RichTexts.get_ability_text_long(ability_id).contains("Level Bonus"))
		if !has_bonus:
			no_level_bonus.append(TowerProperties.get_display_name(tower_id))
	_check("every hybrid improves with levels (without a Level Bonus: %s)" % [no_level_bonus], no_level_bonus.is_empty())
	_check("Rimeroot's chance grows with level", RichTexts.get_ability_text_long(825).contains("root chance"))

#	The ability buttons on a built tower show them too
	var wings_button: AbilityButton = AbilityButton.make_from_ability_id(797)
	_check("Thunder Wings' button tooltip has its Level Bonus and what it scales with", wings_button._tooltip_text.contains("Level Bonus") && wings_button._tooltip_text.contains("Spell damage[/color], [color=ORANGE]Attack damage"))
	wings_button.free()

#	Level Bonus in the ability texts, Attunement as an ability
	var hellfire_bonus: String = RichTexts.get_ability_text_long(809)
	_check("Hellfire's text has a Level Bonus for its curse and its burn", hellfire_bonus.contains("Level Bonus") && hellfire_bonus.contains("stronger curse") && hellfire_bonus.contains("ability damage"))
	var attunement_data: Array = rainmaker.get_ability_button_data_list().filter(func(data: AbilityButton.Data) -> bool: return data.name_english == "Attunement")
	_check("Rainmaker has an Attunement ability with its current stacks (%s)" % (attunement_data[0].description_long.get_slice("Now:", 1).strip_edges() if !attunement_data.is_empty() else "none"), !attunement_data.is_empty() && attunement_data[0].description_long.contains("Soaked") && attunement_data[0].description_long.contains("%d stacks" % rainmaker.get_attunement()))
	game_scene._select_unit.set_selected_unit(rainmaker)
	await get_tree().create_timer(0.3).timeout
	for button in game_scene._hud.find_children("*", "AbilityButton", true, false):
		if button.is_visible_in_tree() && button._ability_name_english == "Attunement":
			await _send_mouse(_control_center_screen(button), null)
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_attunement_tooltip.png"))
	game_scene._select_unit.set_selected_unit(null)

#	Ascension: max level, pick a bonus, back to level 1, the
#	bonus stays through an upgrade
	var ascender: Tower = towers[hybrid_list.find(1019)]
	_level_to(ascender, ascender.get_max_level())
	_check("a max level tower can ascend", ascender.can_ascend())
	var choices: Array = Ascension.get_choices(ascender)
	_check("ascending offers %d different bonuses (%s)" % [Ascension.CHOICE_COUNT, choices], choices.size() == Ascension.CHOICE_COUNT && choices.duplicate().filter(func(bonus) -> bool: return choices.count(bonus) == 1).size() == choices.size())
	var unit_menu: UnitMenu = game_scene._hud.find_children("*", "UnitMenu", true, false)[0]
	game_scene._select_unit.set_selected_unit(ascender)
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_ascend_button.png"))
	_check("the Ascend button shows at max level", unit_menu._ascend_button.visible)
	unit_menu._on_ascend_button_pressed()
	await get_tree().process_frame
	await _save_screenshot(OS.get_user_data_dir().path_join("test_ascend_choices.png"))
	unit_menu._ascend_popup.hide()
	var exp_before_ascending: float = ascender.get_exp()
	EventBus.player_requested_ascend.emit(ascender, choices[0])
	var wait_msec: int = Time.get_ticks_msec()
	while ascender.get_ascension_list().is_empty() && Time.get_ticks_msec() - wait_msec < 3000:
		await get_tree().process_frame
	_check("ascending sends the tower to level %d and keeps the bonus (level %d, %s)" % [Ascension.RESET_LEVEL, ascender.get_level(), ascender.get_ascension_list()], ascender.get_level() == Ascension.RESET_LEVEL && ascender.get_ascension_list() == [choices[0]])
	_check("ascending keeps the experience (%.0f -> %.0f)" % [exp_before_ascending, ascender.get_exp()], is_equal_approx(ascender.get_exp(), exp_before_ascending))
	ascender.add_exp_flat(Experience.get_exp_for_level(5) - Experience.get_exp_for_level(Ascension.RESET_LEVEL))
	_check("after ascending it levels up again from level 1 (now %d)" % ascender.get_level(), ascender.get_level() == 5)
	for i in range(6):
		ascender.ascend(Ascension.get_choices(ascender)[i % 3])
	game_scene._select_unit.set_selected_unit(ascender)
	await get_tree().create_timer(0.3).timeout
	var star_count: int = unit_menu._ascension_stars.get_children().filter(func(star: Node) -> bool: return !star.is_queued_for_deletion()).size()
	_check("7 ascensions show 1 gold and 2 red stars on the level circle (%d stars)" % star_count, star_count == 3)
	_check("hovering the level circle lists the ascensions", unit_menu._level_label.tooltip_text.contains("Ascended 7 times"))
	await _send_mouse(_control_center_screen(unit_menu._level_label), null)
	await get_tree().create_timer(1.0).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_level_tooltip.png"))

#	The Menu button in the top bar opens the game menu, like Esc
	var menu_was_open: bool = game_scene._game_menu.visible
	game_scene._hud._top_bar._menu_button.pressed.emit()
	await get_tree().process_frame
	_check("the Menu button opens the game menu", !menu_was_open && game_scene._game_menu.visible)
	game_scene._hud._top_bar._menu_button.pressed.emit()
	await get_tree().process_frame

#	Losing shows Play again
	var defeat_panel: RunEndPanel = RunEndPanel.make_defeat(RoguelikeRewards.get_defeat_info(player))
	_check("the defeat panel has Play again", defeat_panel._play_again_button != null)
	game_scene._hud.add_child(defeat_panel)
	await get_tree().create_timer(0.3).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_defeat_panel.png"))
	defeat_panel.queue_free()
	var circle_rect: Rect2 = unit_menu._level_label.get_global_rect().grow(40)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_ascension_stars.png"))
	_check("the Ascend button hides after ascending", !(func(): unit_menu._update_ascend_button(); return unit_menu._ascend_button.visible).call())

	game_scene._cleanup_all_objects()
	_log("HYBRID TEST DONE")
	get_tree().quit()


# Damage benchmark: every hybrid (and some original carries to
# compare with) alone at level 25 with 40 waves of Attunement
# and full mana, against 1 creep and against 8 creeps near it.
# Logs the damage per game second. Creeps can't die, so growth
# from kills isn't counted. Run with "--lan-test=benchmark",
# optionally "--lan-test-towers=303,1012" for a few towers.
const BENCHMARK_REFERENCE_IDS: Array[int] = [303, 990, 266, 215, 317, 213, 319, 139, 195, 251, 467, 261, 557]
const BENCHMARK_LEVEL: int = 25
const BENCHMARK_ATTUNEMENT: int = 40
const BENCHMARK_WARMUP: float = 4.0
const BENCHMARK_DURATION: float = 30.0
const BENCHMARK_SPEED: int = 3
const BENCHMARK_CREEP_LEASH: float = 450
const BENCHMARK_KILLS: int = 1000
# 22 oils: damage, attack speed, crit, spell, mana and the
# unique ones
const BENCHMARK_OILS: Array[int] = [1003, 1003, 1003, 1003, 1012, 1012, 1012, 1012, 1009, 1009, 1009, 1009, 1015, 1015, 1015, 1015, 1006, 1006, 1022, 1022, 1023, 1024]
# Plain stat items, half attack and half spell: Claws of Ursus,
# Thunder Gloves, Phoenix Egg, Spear of the Malphai, Enchanted
# Gear, Lucky Dice
const BENCHMARK_ITEMS: Array[int] = [76, 101, 32, 258, 237, 48]
# Single target, a mass wave and a boss
const BENCHMARK_SCENARIOS: Array = [
	{"count": 1, "size": CreepSize.enm.NORMAL},
	{"count": 15, "size": CreepSize.enm.MASS},
	{"count": 1, "size": CreepSize.enm.BOSS},
]

func _run_benchmark_test(tower_arg: String):
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	player.get_team()._lives = 1.0e12
	Globals.set_update_ticks_per_physics_tick(BENCHMARK_SPEED)
#	No waves, the benchmark spawns its own creeps
	player.get_team().set_waves_paused(true)

	var tower_list: Array[int] = []
	if !tower_arg.is_empty():
		for id_string in tower_arg.split(","):
			tower_list.append(id_string.to_int())
	else:
		tower_list.append_array(BENCHMARK_REFERENCE_IDS)
		for tower_id in TowerProperties.get_tower_id_list():
			if HybridTowers.is_hybrid(tower_id) || (tower_id >= 719 && tower_id <= 725):
				tower_list.append(tower_id)

#	The tower stands at the build spot closest to the middle of
#	the ground path, the creeps stay near the path point closest
#	to it
	var path: WavePath = null
	for node in game_scene.get_node("World/PathContainer").get_children():
		if node is WavePath && !node.is_air:
			path = node
			break
	var curve: Curve2D = path.get_curve()
	var middle_index: int = curve.point_count / 2
	var middle: Vector2 = Utils.get_path_point_wc3(path, middle_index)
	var positions: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	positions.sort_custom(func(a: Vector2, b: Vector2) -> bool: return VectorUtils.canvas_to_wc3_2d(a).distance_to(middle) < VectorUtils.canvas_to_wc3_2d(b).distance_to(middle))
	var build_pos: Vector2 = positions[0]

	_log("BENCHMARK level %d, Attunement %d, %d kills, %d oils + %d items, %ds per scenario" % [BENCHMARK_LEVEL, BENCHMARK_ATTUNEMENT, BENCHMARK_KILLS, BENCHMARK_OILS.size(), BENCHMARK_ITEMS.size(), BENCHMARK_DURATION])
	for tower_id in tower_list:
		await _clear_test_objects(game_scene)
		var tower: Tower = _place_tower(tower_id, player, build_pos)
		await get_tree().process_frame
		var tower_pos: Vector2 = tower.get_position_wc3_2d()
		var spawn_index: int = 0
		for i in range(curve.point_count):
			if Utils.get_path_point_wc3(path, i).distance_to(tower_pos) < Utils.get_path_point_wc3(path, spawn_index).distance_to(tower_pos):
				spawn_index = i
		_test_creep_start_index = maxi(spawn_index - 1, 0)

#		"After a while": the tower has killed many creeps, which
#		grows the towers that grow with kills
		for i in range(BENCHMARK_KILLS):
			var victim: Creep = _spawn_test_creep(path, player, CreepSize.enm.NORMAL, 10.0)
			victim.set_position_wc3_2d(tower_pos + Vector2(150, 0).rotated(i * 0.7))
			tower.kill_instantly(victim)
			if i % 50 == 49:
				await get_tree().process_frame
		await get_tree().create_timer(0.5).timeout
		for creep in Utils.get_creep_list():
			creep.remove_from_game()

		_level_to(tower, BENCHMARK_LEVEL)
		if HybridTowers.is_hybrid(tower_id):
			for i in range(BENCHMARK_ATTUNEMENT):
				tower._on_team_level_changed()
		var container: ItemContainer = tower.get_item_container()
		for oil_id in BENCHMARK_OILS:
			container.add_item(Item.make(oil_id, player))
		for item_id in BENCHMARK_ITEMS:
			if container.have_item_space():
				container.add_item(Item.make(item_id, player))
		await get_tree().process_frame

		var results: Array[float] = []
		for scenario in BENCHMARK_SCENARIOS:
			for creep in Utils.get_creep_list():
				creep.remove_from_game()
			await get_tree().process_frame
			tower.set_mana(tower.get_overall_mana())
			var keep_creeps_near: Callable = func():
				var creeps: Array = Utils.get_creep_list()
				for creep in creeps:
					if creep.get_position_wc3_2d().distance_to(tower_pos) > BENCHMARK_CREEP_LEASH:
						creep.set_position_wc3_2d(Utils.get_path_point_wc3(path, _test_creep_start_index))
						creep._current_path_index = _test_creep_start_index + 1
				for i in range(scenario["count"] - creeps.size()):
					_spawn_test_creep(path, player, scenario["size"], 1.0e14)

			var start_time: float = Utils.get_time()
			var start_damage: float = 0
			var measuring: bool = false
			while Utils.get_time() - start_time < BENCHMARK_WARMUP + BENCHMARK_DURATION:
				keep_creeps_near.call()
				if !measuring && Utils.get_time() - start_time >= BENCHMARK_WARMUP:
					measuring = true
					start_damage = tower.get_total_damage()
				await get_tree().create_timer(0.1).timeout
			results.append((tower.get_total_damage() - start_damage) / BENCHMARK_DURATION)

		_log("BENCH %d|%s|%s|%d|%.0f|%.0f|%.0f|avg %.0f|lvl %d" % [tower_id, TowerProperties.get_display_name(tower_id), Rarity.convert_to_string(TowerProperties.get_rarity(tower_id)), TowerProperties.get_cost(tower_id), results[0], results[1], results[2], (results[0] + results[1] + results[2]) / 3.0, tower.get_level()])

	_log("BENCHMARK DONE")
	get_tree().quit()


# Gives the tower the experience to be at the level
func _level_to(tower: Tower, level: int) -> Tower:
	tower._change_experience(Experience.get_exp_for_level(level) - tower.get_level_exp())

	return tower


# True if the control's center is inside the scroll container's
# visible area
func _is_control_on_screen_in(control: Control, scroll: ScrollContainer) -> bool:
	return scroll.get_global_rect().has_point(control.get_global_rect().get_center())


# The roguelike workers 22-33: each one's effect, by swapping
# the player's worker
func _run_workers_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, true)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var team: Team = player.get_team()
	var run: RoguelikeRun = player.get_roguelike()
	var levels: Dictionary = player._element_level_map
	var original_builder: Builder = player._builder

	var use_worker: Callable = func(builder_id: int) -> Builder:
		var builder: Builder = Builder.create_instance(builder_id)
		player.add_child(builder)
		player._builder = builder
		return builder

	_check("the 12 new workers come last in the unlock line", Progression.get_hero_line().slice(-12) == range(22, 34))
	for builder_id in range(22, 34):
		_check("worker %d has a name, a description and a 256x256 portrait" % builder_id, !BuilderProperties.get_display_name(builder_id).begins_with("WRK_") && BuilderProperties.get_description(builder_id).contains("CONS") && load(BuilderProperties.get_icon_path(builder_id)).get_size() == Vector2(256, 256))

	var tower_id: int = 1001
	var base_cost: float = TowerSharing.get_build_cost(player, tower_id)
	var base_research: int = player.get_research_cost(Element.enm.FIRE)

#	Miser
	use_worker.call(22)
	_check("Miser: towers cost 10% more", is_equal_approx(TowerSharing.get_build_cost(player, tower_id), ceilf(base_cost * 1.1)))

#	Tinkerer
	var tinkerer: Builder = use_worker.call(23)
	_check("Tinkerer: 25% keep chance", tinkerer.get_transmute_keep_chance() == 0.25)

#	Wanderer
	use_worker.call(24)
	_check("Wanderer: research costs 25%% more (%d -> %d)" % [base_research, player.get_research_cost(Element.enm.FIRE)], player.get_research_cost(Element.enm.FIRE) == ceili(base_research * 1.25))
	var total_before: int = levels.values().reduce(func(a, b): return a + b, 0)
	var real_level: int = team._level
	team._level = 10
	player._builder.apply_wave_finished_effect(player)
	_check("Wanderer: a free element level at wave 10", levels.values().reduce(func(a, b): return a + b, 0) == total_before + 1)
	team._level = 11
	player._builder.apply_wave_finished_effect(player)
	_check("Wanderer: nothing at wave 11", levels.values().reduce(func(a, b): return a + b, 0) == total_before + 1)
	for element in Element.get_list():
		levels[element] = 0

#	Collector
	use_worker.call(25)
	var filler_list: Array[int] = ItemDropCalc.get_item_list_bounded(Rarity.enm.COMMON, 0, 1000)
	for i in range(3):
		player.get_item_stash().add_item(Item.make(filler_list[i], player))
	player.get_item_stash().add_item(Item.make(filler_list[0], player))
	_check("Collector: +1% damage per different item", is_equal_approx(load("res://src/builders/instances/builder_collector.gd").get_damage_bonus(player), 0.03 + 0.01 * _count_other_item_ids(player, filler_list.slice(0, 3))))

#	Choirmaster
	var choir: Builder = use_worker.call(26)
	_check("Choirmaster: auras 25% bigger", choir.get_aura_range_multiplier() == 1.25)

#	Strategist: the next offer is rolled ahead, and becomes the
#	offer at the boss wave, with 1 choice less
	use_worker.call(27)
	_check("Strategist: the team sees the next offer", run.reveals_next_offer())
	run.on_wave_finished(1)
	var next_offer: Array = run.get_next_offer().duplicate()
	_check("Strategist: the next offer is known before the boss wave (%s)" % [next_offer], next_offer.size() == RoguelikeRun.OFFER_SIZE - 1)
	run.on_wave_finished(RoguelikeRun.BOON_EVERY)
	_check("Strategist: the boss wave offers what was shown", run.get_current_offer() == next_offer && !run.get_next_offer().is_empty())
	run._offer_list.clear()
	run._offer_levels.clear()

#	Rerolling Rogue
	use_worker.call(28)
	var rerolls_before: int = run.get_boon_rerolls()
	player._builder.apply_to_player(player)
	_check("Rogue: 3 boon rerolls", run.get_boon_rerolls() == rerolls_before + 3)
	var closed_list: Array[bool] = []
	for visit in range(3):
		run.on_wave_finished(run.get_merchant_level() + run.get_merchant_interval())
		closed_list.append(!run.is_ware_available(RoguelikeRun.Ware.REROLL_ITEMS))
	run._offer_list.clear()
	run._offer_levels.clear()
	_check("Rogue: the merchant skips every other visit (%s)" % [closed_list], closed_list == [false, true, false])

#	Quartermaster: a free build every 5 waves in Build mode
	use_worker.call(29)
	var free_before: int = run.get_free_builds()
	team._level = 5
	player._builder.apply_wave_finished_effect(player)
	team._level = 6
	player._builder.apply_wave_finished_effect(player)
	_check("Quartermaster: one free build at wave 5", run.get_free_builds() == free_before + 1)

#	Fortune Teller
	use_worker.call(30)
	_check("Fortune Teller: 4 boons offered", run._make_offer(false).size() == RoguelikeRun.OFFER_SIZE + 1)

#	Ascendant
	use_worker.call(31)
	var positions: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower: Tower = _place_tower(1, player, positions[0])
	await get_tree().process_frame
	var damage_unascended: float = tower.get_damage_add_percent()
	_level_to(tower, 19)
	var at_19: bool = tower.can_ascend()
	_level_to(tower, 20)
	_check("Ascendant: towers ascend at level 20 (not 19)", !at_19 && tower.can_ascend())
	_check("Ascendant: 4 bonuses offered", Ascension.get_choices(tower).size() == 4)
	tower.ascend(Ascension.get_choices(tower)[0])
	_check("Ascendant: -30%% damage until ascended (%.2f -> %.2f)" % [damage_unascended, tower.get_damage_add_percent()], tower.get_damage_add_percent() >= damage_unascended + 0.29)

#	Scrambler
	use_worker.call(32)
	levels[Element.enm.FIRE] = 6
	_check("Scrambler: every element rolls at the highest level +2 (%d)" % player.get_element_level_for_towers(Element.enm.ICE), player.get_element_level_for_towers(Element.enm.ICE) == 8)
	_check("Scrambler: research costs 50% more", player.get_research_cost(Element.enm.ICE) == ceili((Player.STARTING_ELEMENT_COST + 0) * 1.5))
	levels[Element.enm.FIRE] = 0

#	Last Defender
	use_worker.call(33)
	player._builder.apply_to_player(player)
	_check("Last Defender: 1%% lives (%.1f)" % team.get_lives_percent(), is_equal_approx(team.get_lives_percent(), 1.0))
	team.modify_lives(99)

	team._level = real_level
	player._builder = original_builder
	game_scene._cleanup_all_objects()
	_log("WORKERS TEST DONE")
	get_tree().quit()


func _count_other_item_ids(player: Player, known: Array) -> int:
	var id_list: Array = []
	for item in player.get_item_stash().get_item_list():
		if !known.has(item.get_id()) && !id_list.has(item.get_id()):
			id_list.append(item.get_id())

	return id_list.size()


# Every worker in the worker picker and the Workers menu: the
# info fits and the buttons are on screen. Saves a screenshot
# of the picker for every worker.
func _run_worker_screens_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var original_profile: String = Progression.get_active_profile_name()
	Progression.create_profile("Workers test")
	Progression.unlock_next_heroes(100)
	var screen: Rect2 = get_viewport().get_visible_rect()
	var shot_dir: String = OS.get_user_data_dir().path_join("worker_screens")
	DirAccess.make_dir_recursive_absolute(shot_dir)

	title_screen.switch_to_tab(TitleScreen.Tab.CONFIGURE_SINGLEPLAYER)
	var menu: Node = title_screen._configure_singleplayer_menu
	var picker_button: SelectedWorkerButton = menu._worker_button
	await get_tree().create_timer(0.3).timeout
	picker_button._open_picker()
	await get_tree().create_timer(0.5).timeout

	var bad_list: Array = []
	for builder_id in Progression.get_hero_line():
		picker_button._browser.inspect(builder_id)
		await get_tree().process_frame
		await get_tree().process_frame
		var info: RichTextLabel = picker_button._browser.info_label
		var select_rect: Rect2 = picker_button._picker_select_button.get_global_rect()
		var picker_rect: Rect2 = Rect2(picker_button._picker.position, picker_button._picker.size)
		var on_screen: bool = screen.encloses(picker_rect) && picker_rect.encloses(select_rect)
		var info_fits: bool = info.get_content_height() <= info.size.y + 1 || info.scroll_active
		if !on_screen || !info_fits:
			bad_list.append("%d (picker %s, info %d/%d)" % [builder_id, picker_rect, info.get_content_height(), info.size.y])
		await _save_screenshot(shot_dir.path_join("picker_%02d_%s.png" % [builder_id, BuilderProperties.get_short_name(builder_id)]))
	_check("worker picker: every worker's info fits and Select is on screen (bad: %s)" % [bad_list], bad_list.is_empty())

	picker_button._browser.inspect(25)
	await get_tree().process_frame
	_check("every unlocked worker can be selected", !picker_button._picker_select_button.disabled)
	picker_button._picker.hide()

#	The Workers menu
	title_screen.switch_to_tab(TitleScreen.Tab.WORKERS)
	await get_tree().create_timer(0.3).timeout
	var workers: WorkersMenu = _find_node_of_type(title_screen, WorkersMenu)
	bad_list.clear()
	for builder_id in Progression.get_hero_line():
		workers._browser.show_info(builder_id)
		await get_tree().process_frame
		await get_tree().process_frame
		var info_fits: bool = workers._browser.info_label.get_content_height() <= workers._browser.info_label.size.y + 1
		if !screen.encloses(workers.get_global_rect()) || !info_fits:
			bad_list.append("%d (menu %s, screen %s, info %d/%d)" % [builder_id, workers.get_global_rect(), screen, workers._browser.info_label.get_content_height(), workers._browser.info_label.size.y])
		if builder_id >= 22:
			await _save_screenshot(shot_dir.path_join("workers_menu_%02d.png" % builder_id))
	_check("Workers menu: every worker's info fits without scrolling, on screen (bad: %s)" % [bad_list], bad_list.is_empty())

	Progression.switch_profile(original_profile)
	Progression.delete_profile("Workers test")
	_log("WORKER SCREENS TEST DONE")
	get_tree().quit()


# Tall towers: the selection area follows what's drawn, so it
# doesn't cover the towers behind. Draws the areas and saves a
# screenshot.
func _run_selection_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, {peer_id: Progression.get_unlocked_unique_families()}, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var positions: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var tower_list: Array[Tower] = []
	var used: Array[Vector2] = []
	for tower_id in [437, 1, 1063, 1048, 1001, 216]:
		for pos in positions:
			if used.any(func(other: Vector2) -> bool: return other.distance_to(pos) < 130 || other.distance_to(pos) > 600):
				continue
			used.append(pos)
			tower_list.append(_place_tower(tower_id, player, pos))
			break
	await get_tree().create_timer(0.5).timeout

	var widths: Array = []
	for tower in tower_list:
		var polygon: CollisionPolygon2D = tower._tower_selection_area.get_node("CollisionPolygon2D")
		var outline: Line2D = Line2D.new()
		outline.points = polygon.polygon
		outline.closed = true
		outline.width = 3
		outline.default_color = Color.MAGENTA
		polygon.get_parent().add_child(outline)
		var top_points: Array = Array(polygon.polygon).filter(func(point: Vector2) -> bool: return point.y < Tower.SELECTION_TILE_TOP - 40)
		var top_width: float = 0.0 if top_points.is_empty() else top_points.map(func(p: Vector2) -> float: return p.x).max() - top_points.map(func(p: Vector2) -> float: return p.x).min()
		widths.append("%s %.0f" % [tower.get_display_name(), top_width])
	var crystal_polygon: PackedVector2Array = tower_list[0]._tower_selection_area.get_node("CollisionPolygon2D").polygon
	var crystal_top: float = Array(crystal_polygon).map(func(p: Vector2) -> float: return p.y).min()
	_check("Ebonfrost's selection area reaches its top (%.0f) but is narrower above the tile (%s)" % [crystal_top, widths], crystal_top < Tower.SELECTION_TILE_TOP && Geometry2D.triangulate_polygon(crystal_polygon).size() > 0)
	game_scene._camera.position_smoothing_enabled = false
	game_scene._camera.position = tower_list[0].global_position
	game_scene._camera.zoom = Vector2(1.2, 1.2)
	game_scene._hud.visible = false
	await get_tree().create_timer(0.5).timeout
	await _save_screenshot(OS.get_user_data_dir().path_join("test_selection_areas.png"))
	game_scene._cleanup_all_objects()
	_log("SELECTION TEST DONE")
	get_tree().quit()


# Range circles of selected towers next to walls, for a look:
# saves a screenshot per tower
func _run_ranges_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, {peer_id: Progression.get_unlocked_unique_families()}, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	await game_scene._game_client.received_first_timeslot
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var positions: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	game_scene._camera.position_smoothing_enabled = false
	var index: int = 0
	for tower_id in [200, 1054, 47]:
		var tower: Tower = _place_tower(tower_id, player, positions[index * 7])
		index += 1
		await get_tree().process_frame
		game_scene._select_unit.set_selected_unit(tower)
		game_scene._camera.position = tower.global_position
		game_scene._camera.zoom = Vector2(0.6, 0.6)
		await get_tree().create_timer(0.6).timeout
		await _save_screenshot(OS.get_user_data_dir().path_join("test_ranges_%d.png" % tower_id))
	game_scene._cleanup_all_objects()
	_log("RANGES TEST DONE")
	get_tree().quit()


# New items go after the last item, not into gaps, and stay
# marked NEW until hovered or put on a tower
func _run_stash_new_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var stash: ItemContainer = player.get_item_stash()
	var hud: HUD = game_scene._hud
	hud._item_stash_menu.show()

	var ids: Array = []
	for item_id in ItemProperties.get_item_id_list():
		if ItemProperties.get_type(item_id) == ItemType.enm.REGULAR && !ids.has(ItemProperties.get_rarity(item_id)):
			ids.append(item_id)
	var items: Array = []
	for i in 5:
		var item: Item = Item.make(ids[i % ids.size()], player)
		item.set_is_fresh(false)
		stash.add_item(item)
		items.append(item)
	stash.remove_item(items[1])
	items[1].queue_free()
	var added: Item = Item.make(ids[0], player)
	stash.add_item(added)
	_check("new item goes after the last item, not into the gap (index %d)" % stash.get_item_index(added), stash.get_item_index(added) == 5 && stash.get_item_at_index(1) == null)

	await get_tree().create_timer(10.0).timeout
	var button: ItemButton = _find_item_button(hud._item_stash_menu, added)
	_check("new item still marked NEW after 10 s", added.get_is_fresh() && button != null && button._new_label.visible)
	await _save_screenshot(OS.get_user_data_dir().path_join("test_stash_new.png"))
	button._on_mouse_entered()
	_check("hovering removes NEW", !added.get_is_fresh() && !button._new_label.visible)

	_log("done")
	get_tree().quit()


# The unit menu of a selected creep: every stat must be on
# screen, none cut off at the bottom
func _run_creep_menu_test():
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await get_tree().create_timer(0.5).timeout
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 1, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, false)
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var player: Player = PlayerManager.get_local_player()
	var creep_path: Path2D = Utils.find_creep_path(player, false)
	var creep: Creep = Preloads.creep_scenes["OrcChampion"].instantiate()
	creep.set_properties(creep_path, player, CreepSize.enm.CHAMPION, ArmorType.enm.HEL, CreepCategory.enm.ORC, 1.0e9, 0.0, 20)
	creep.set_position_wc3_2d(Utils.get_path_point_wc3(creep_path, 0))
	creep._current_path_index = 1
	Utils.add_object_to_world(creep)
	await get_tree().create_timer(0.5).timeout
	game_scene._select_unit.set_selected_unit(creep)
	await get_tree().create_timer(1.5).timeout
	var details: CreepMiniDetails = game_scene._hud._unit_menu._creep_mini_details
	for i in 2:
		details.current_tab = i
		await get_tree().create_timer(1.2).timeout
		var fits: bool = true
		for label in details._stats_label_list + details._dmg_label_list:
			if label.is_visible_in_tree() && label.get_content_height() > label.size.y + 1:
				fits = false
				_log("label content %d > %d" % [label.get_content_height(), label.size.y])
		_check("creep stats tab %d fits" % i, fits)
		await _save_screenshot(OS.get_user_data_dir().path_join("test_creep_menu_%d.png" % i))
	_log("done")
	get_tree().quit()


#########################
###    UX review      ###
#########################

# UX review walk-through: every title tab, a roguelike run,
# every in-game window, tooltips, the boon/merchant/run end
# panels, and frame times around each step. Saves numbered
# screenshots as user://ux_review_NN_<name>.png and prints
# "UXT" lines with timings. Run with "--lan-test=ux_review".
var _ux_shot_index: int = 0


func _ux_shot(shot_name: String):
	await _save_screenshot(OS.get_user_data_dir().path_join("ux_review_%02d_%s.png" % [_ux_shot_index, shot_name]))
	_ux_shot_index += 1


# Time from the call until the change is on screen, plus the
# longest of the next few frames (layout and first draw)
func _ux_time(label: String, action: Callable) -> float:
	var t0: int = Time.get_ticks_usec()
	action.call()
	await RenderingServer.frame_post_draw
	var first_ms: float = (Time.get_ticks_usec() - t0) / 1000.0
	var worst_ms: float = 0.0
	var last: int = Time.get_ticks_usec()
	for i in 5:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		worst_ms = maxf(worst_ms, (now - last) / 1000.0)
		last = now
	_log("UXT %s: first frame %.1f ms, worst of next 5 %.1f ms" % [label, first_ms, worst_ms])
	return first_ms


func _ux_sample_frames(label: String, seconds: float) -> Dictionary:
	var deltas: Array[float] = []
	var start: int = Time.get_ticks_usec()
	var last: int = start
	while (Time.get_ticks_usec() - start) / 1000000.0 < seconds:
		await get_tree().process_frame
		var now: int = Time.get_ticks_usec()
		deltas.append((now - last) / 1000.0)
		last = now
	deltas.sort()
	var total: float = 0.0
	for d in deltas:
		total += d
	var avg: float = total / maxf(1, deltas.size())
	var p99: float = deltas[int(deltas.size() * 0.99)] if !deltas.is_empty() else 0.0
	var worst: float = deltas.back() if !deltas.is_empty() else 0.0
	var over_33: int = deltas.filter(func(d: float) -> bool: return d > 33.4).size()
	_log("UXT frames %s: %d frames, avg %.1f ms (%.0f fps), p99 %.1f ms, worst %.1f ms, %d frames > 33 ms, objects %d, nodes %d" % [label, deltas.size(), avg, 1000.0 / maxf(avg, 0.01), p99, worst, over_33, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
	return {"avg": avg, "p99": p99, "worst": worst}


func _run_ux_review():
	var boot_ms: int = Time.get_ticks_msec()
	var title_screen: TitleScreen = await _wait_for_node_of_type(TitleScreen)
	await RenderingServer.frame_post_draw
	_log("UXT boot to title screen: %d ms (engine ticks)" % (Time.get_ticks_msec() - boot_ms + 0))
	_log("UXT viewport %s, window %s" % [get_viewport().get_visible_rect().size, DisplayServer.window_get_size()])
	await get_tree().create_timer(1.0).timeout
	Progression.reset_active_profile()

#	The parts don't depend on each other, so they can run at the
#	same time: "--lan-test-part=title" (or hud, waves, panels).
#	Without a part all of them run. "--lan-test-size=0" or 2 is
#	the Small or Large interface.
	var args: Dictionary = _parse_user_args()
	var part: String = args.get("lan-test-part", "")
	Settings.set_setting(Settings.INTERFACE_SIZE, int(args.get("lan-test-size", "1")))
	Settings.flush()
	await get_tree().create_timer(0.3).timeout

	if part == "" || part == "title":
		await _ux_title(title_screen)
	if part != "title":
		var game_scene: GameScene = await _ux_start_game(title_screen)
		if part == "" || part == "hud":
			await _ux_hud(game_scene)
		if part == "" || part == "waves":
			await _ux_waves(game_scene)
		if part == "" || part == "panels":
			await _ux_panels(game_scene)
		var quit_t0: int = Time.get_ticks_msec()
		game_scene._finish_run_on_quit()
		game_scene._cleanup_all_objects()
		_log("UXT cleanup: %d ms" % (Time.get_ticks_msec() - quit_t0))

	Progression.reset_active_profile()
	_log("UX REVIEW DONE")
	get_tree().quit()


func _ux_title(title_screen: TitleScreen):
	await _ux_sample_frames("title idle", 2.0)
	await _ux_shot("title_main")

#	Every title tab, timed
	var tab_list: Array = [TitleScreen.Tab.CONFIGURE_SINGLEPLAYER, TitleScreen.Tab.LAN_CONNECT_MENU, TitleScreen.Tab.PROFILE, TitleScreen.Tab.ENCYCLOPEDIA, TitleScreen.Tab.SETTINGS, TitleScreen.Tab.CREDITS, TitleScreen.Tab.WORKERS, TitleScreen.Tab.SCOREBOARD, TitleScreen.Tab.PARAGON, TitleScreen.Tab.PATCH_NOTES]
	for tab in tab_list:
		await _ux_time("open title tab %s" % TitleScreen.Tab.keys()[tab], func(): title_screen.switch_to_tab(tab))
		await get_tree().create_timer(0.3).timeout
		await _ux_shot("title_%s" % TitleScreen.Tab.keys()[tab].to_lower())
		await _ux_time("back to MAIN from %s" % TitleScreen.Tab.keys()[tab], func(): title_screen.switch_to_tab(TitleScreen.Tab.MAIN))
#	Second open of the encyclopedia (cached?)
	await _ux_time("open title tab ENCYCLOPEDIA again", func(): title_screen.switch_to_tab(TitleScreen.Tab.ENCYCLOPEDIA))

#	Does Esc go back from a sub menu?
	title_screen.switch_to_tab(TitleScreen.Tab.SETTINGS)
	await get_tree().create_timer(0.3).timeout
	await _press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.3).timeout
	_log("UXT Esc on title Settings tab -> current tab %s" % TitleScreen.Tab.keys()[title_screen._tab_container.current_tab])
	title_screen.switch_to_tab(TitleScreen.Tab.ENCYCLOPEDIA)
	await get_tree().create_timer(0.3).timeout
	var mouse_back: InputEventMouseButton = InputEventMouseButton.new()
	mouse_back.button_index = MOUSE_BUTTON_RIGHT
	for pressed in [true, false]:
		mouse_back.pressed = pressed
		Input.parse_input_event(mouse_back.duplicate())
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	_log("UXT right click on title Encyclopedia tab -> current tab %s" % TitleScreen.Tab.keys()[title_screen._tab_container.current_tab])
	title_screen.switch_to_tab(TitleScreen.Tab.MAIN)
	await get_tree().create_timer(0.3).timeout

#	Hover the Tutorial and Start buttons
	var start_button: Button = title_screen._main_menu.start_button
	if start_button.is_visible_in_tree():
		await _hover_control(start_button)
		await get_tree().create_timer(0.8).timeout
		await _ux_shot("title_hover_start")


# Starts a roguelike run, timed
func _ux_start_game(title_screen: TitleScreen) -> GameScene:
	var peer_id: int = multiplayer.get_unique_id()
	var peer_unlock_map: Dictionary = {peer_id: Progression.get_unlocked_unique_families()}
	var load_start: int = Time.get_ticks_msec()
	title_screen.start_game(PlayerMode.enm.SINGLEPLAYER, Constants.WAVE_COUNT_TRIAL, GameMode.enm.BUILD, Difficulty.enm.BEGINNER, TeamMode.enm.ONE_PLAYER_PER_TEAM, 7, Globals.ConnectionType.ENET, [peer_id], {}, peer_unlock_map, 0, -1, true)
	await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	await _ux_shot("loading_screen")
	var game_scene: GameScene = await _wait_for_node_of_type(GameScene)
	_log("UXT start -> GameScene node: %d ms" % (Time.get_ticks_msec() - load_start))
	await game_scene._game_client.received_first_timeslot
	_log("UXT start -> first timeslot: %d ms" % (Time.get_ticks_msec() - load_start))
	while !game_scene._ui_input_is_enabled:
		await get_tree().process_frame
	_log("UXT start -> input enabled: %d ms" % (Time.get_ticks_msec() - load_start))
	var loading_screen: LoadingScreen = _find_node_of_type(get_tree().root, LoadingScreen)
	while loading_screen != null && is_instance_valid(loading_screen) && loading_screen.visible && Time.get_ticks_msec() - load_start < 20000:
		await get_tree().process_frame
	_log("UXT start -> loading screen gone: %d ms" % (Time.get_ticks_msec() - load_start))
	await get_tree().create_timer(1.0).timeout
	await _ux_sample_frames("game idle before wave 1", 3.0)
	await _ux_shot("hud_first_view")

	return game_scene


func _ux_hud(game_scene: GameScene):
	var hud: HUD = game_scene._hud
	var player: Player = PlayerManager.get_local_player()

#	Each top bar window: first open, close, second open
	var window_map: Dictionary = {
		"elements": [hud._elements_button, hud._elements_menu],
		"tower_stash": [hud._tower_stash_button, hud._tower_stash_menu],
		"item_stash": [hud._item_stash_button, hud._item_stash_menu],
	}
	for window_name in window_map.keys():
		var button: BaseButton = window_map[window_name][0]
		var window: Control = window_map[window_name][1]
		hud.close_all_windows()
		await get_tree().process_frame
		await _ux_time("first open %s" % window_name, func(): button.set_pressed(true))
		_log("UXT %s visible %s, rect %s" % [window_name, window.visible, window.get_global_rect()])
		await get_tree().create_timer(0.3).timeout
		await _ux_shot("window_%s" % window_name)
		await _ux_time("close %s" % window_name, func(): button.set_pressed(false))
		await _ux_time("second open %s" % window_name, func(): button.set_pressed(true))
		button.set_pressed(false)
		await get_tree().process_frame

#	Hover a tower in the tower stash: how fast is the tooltip
	hud._tower_stash_button.set_pressed(true)
	await get_tree().create_timer(0.3).timeout
	var tower_buttons: Array = _find_nodes_of_type(hud._tower_stash_menu, TowerButton).filter(func(b): return b.is_visible_in_tree())
	_log("UXT tower stash shows %d tower buttons" % tower_buttons.size())
	if !tower_buttons.is_empty():
		var t0: int = Time.get_ticks_usec()
		await _hover_control(tower_buttons[0])
		var frames: int = 0
		while !hud._button_tooltip_top.visible && !hud._button_tooltip_bottom.visible && frames < 120:
			await get_tree().process_frame
			frames += 1
		_log("UXT tower tooltip after %d frames, %.1f ms" % [frames, (Time.get_ticks_usec() - t0) / 1000.0])
		await get_tree().create_timer(0.3).timeout
		await _ux_shot("tooltip_tower_stash")
	hud.close_all_windows()

#	Hover the gold and lives in the top bar
	await _hover_control(hud._top_bar)
	await get_tree().create_timer(1.0).timeout
	await _ux_shot("hover_top_bar")

#	Build a defense and select a tower
	var stash_towers: Array = player.get_tower_stash().get_towers().keys()
	var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
	var built: Array[Tower] = []
	for i in mini(10, position_list.size() / 3):
		if stash_towers.is_empty():
			break
		var tower_id: int = stash_towers[i % stash_towers.size()]
		built.append(_place_tower(tower_id, player, position_list[i * 3]))
	await get_tree().create_timer(0.5).timeout
	_log("UXT built %d towers" % built.size())
	if !built.is_empty():
		await _ux_time("select tower (unit menu)", func(): game_scene._select_unit.set_selected_unit(built[0]))
		await get_tree().create_timer(0.3).timeout
		await _ux_shot("unit_menu_tower")
		await _ux_time("tower details", func(): hud._on_unit_menu_details_pressed())
		await get_tree().create_timer(0.3).timeout
		await _ux_shot("tower_details")
		hud._on_unit_menu_details_pressed()

#	Esc with a window open: does it close the window or open the
#	game menu?
	hud._tower_stash_button.set_pressed(true)
	await get_tree().create_timer(0.3).timeout
	var esc_t0: int = Time.get_ticks_usec()
	await _press_key(KEY_ESCAPE)
	await RenderingServer.frame_post_draw
	_log("UXT Esc with tower stash open: game menu visible %s, stash visible %s, paused %s (%.1f ms)" % [game_scene._game_menu.visible, hud._tower_stash_menu.visible, get_tree().paused, (Time.get_ticks_usec() - esc_t0) / 1000.0])
	await get_tree().create_timer(0.3).timeout
	await _ux_shot("game_menu_over_stash")
	var game_menu: Node = game_scene._game_menu
	await _ux_time("game menu -> settings", func(): game_menu._on_settings_button_pressed())
	await get_tree().create_timer(0.3).timeout
	await _ux_shot("game_menu_settings")
	game_menu._on_settings_menu_cancel_pressed()
	await _ux_time("game menu -> encyclopedia (first)", func(): game_menu._on_encyclopedia_button_pressed())
	await get_tree().create_timer(0.3).timeout
	await _ux_shot("game_menu_encyclopedia")
	game_menu._on_encyclopedia_menu_close_pressed()
	await _press_key(KEY_ESCAPE)
	await get_tree().create_timer(0.3).timeout
	_log("UXT second Esc: game menu visible %s, stash visible %s, paused %s" % [game_scene._game_menu.visible, hud._tower_stash_menu.visible, get_tree().paused])
	hud.close_all_windows()
	game_scene._select_unit.set_selected_unit(null)

#	Tab cycles status panels
	for i in 2:
		await _ux_time("Tab status menu %d" % i, func(): hud.cycle_status_menu())
		await get_tree().create_timer(0.3).timeout
		await _ux_shot("status_menu_%d" % i)
	hud.close_all_windows()


# Waves at normal speed, then fastest. Lives kept up so the run
# lasts.
func _ux_waves(game_scene: GameScene):
	var player: Player = PlayerManager.get_local_player()
	var team: Team = player.get_team()
	team._lives = 1000000.0
#	Run alone, the waves part has no towers yet, and Start game
#	needs one
	if Utils.get_tower_list().is_empty():
		var stash_towers: Array = player.get_tower_stash().get_towers().keys()
		var position_list: Array[Vector2] = _find_build_positions(game_scene._map, game_scene._build_space, player)
		for i in mini(10, position_list.size() / 3):
			if !stash_towers.is_empty():
				_place_tower(stash_towers[i % stash_towers.size()], player, position_list[i * 3])
		await get_tree().create_timer(0.5).timeout
	game_scene._hud._top_left_menu._wave_status._start_game_button.pressed.emit()
	await get_tree().create_timer(6.0).timeout
	await _ux_shot("wave1_normal_speed")
	await _ux_sample_frames("wave 1 normal speed", 8.0)
	var creep_list: Array = Utils.get_creep_list() if Utils.has_method("get_creep_list") else []
	if !creep_list.is_empty():
		await _ux_time("select creep", func(): game_scene._select_unit.set_selected_unit(creep_list[0]))
		await get_tree().create_timer(0.3).timeout
		await _ux_shot("unit_menu_creep")
		game_scene._select_unit.set_selected_unit(null)
	Globals.set_update_ticks_per_physics_tick(Constants.GAME_SPEED_FASTEST)
	var wave_start: int = Time.get_ticks_msec()
	var shot_waves: Dictionary = {}
	while Time.get_ticks_msec() - wave_start < 40000 && team.get_level() < 12:
		if !team.get_wave_is_in_progress() && !team.get_start_wave_action_is_on_cooldown():
			game_scene._game_client.add_action(ActionStartNextWave.make())
		await _ux_sample_frames("fastest speed, wave %d" % team.get_level(), 4.0)
		if team.get_level() >= 5 && !shot_waves.has(5):
			shot_waves[5] = true
			await _ux_shot("wave5_fastest")
	Globals.set_update_ticks_per_physics_tick(Constants.GAME_SPEED_NORMAL)


func _ux_panels(game_scene: GameScene):
	var hud: HUD = game_scene._hud
	var player: Player = PlayerManager.get_local_player()

#	Boon offer and merchant, as after a boss wave
	var roguelike_hud: RoguelikeHud = _find_node_of_type(hud, RoguelikeHud)
	if roguelike_hud != null:
		await _ux_time("boon offer", func(): player._on_wave_spawner_wave_finished(8))
		await get_tree().create_timer(0.5).timeout
		await _ux_shot("boon_offer")
		var cards: Array = roguelike_hud._boon_cards.get_children()
		if !cards.is_empty():
			await _hover_control(cards[0])
			await get_tree().create_timer(0.5).timeout
			await _ux_shot("boon_offer_hover")
		var offer: Array = player.get_roguelike().get_current_offer()
		if !offer.is_empty():
			roguelike_hud._on_boon_card_pressed(offer[0])
		await get_tree().create_timer(0.5).timeout
		player.add_gold(3000)
		await _ux_time("merchant", func(): player._on_wave_spawner_wave_finished(24))
		await get_tree().create_timer(0.3).timeout
		roguelike_hud._on_later_pressed()
		await get_tree().create_timer(0.5).timeout
		await _ux_shot("merchant")
		roguelike_hud._merchant_panel.hide()
		await _ux_time("boons list", func(): roguelike_hud._boons_button.pressed.emit())
		await get_tree().create_timer(0.3).timeout
		await _ux_shot("boons_list")
		roguelike_hud._owned_panel.hide()

#	Run end panel
	var end_panel: RunEndPanel = RunEndPanel.make_defeat(RoguelikeRewards.get_defeat_info(player))
	await _ux_time("run end panel", func(): game_scene._show_run_end_panel(end_panel))
	await get_tree().create_timer(0.5).timeout
	await _ux_shot("run_end")
	end_panel.queue_free()


# Trees, houses and the like never stand on the two lanes next
# to the road or cover them, and make way for towers elsewhere
func _check_props_off_build_area(game_scene: GameScene, map_props: MapProps):
	var on_build_area: Array = []
	var sprites: Array = map_props._wild_layer.get_children() + map_props._build_layer.get_children()
	for sprite in sprites:
		var rect: Rect2 = sprite.get_global_transform() * sprite.get_rect()
		for i in range(5):
			for j in range(5):
				var point: Vector2 = rect.position + rect.size * Vector2(0.08 + i * 0.21, 0.05 + j * 0.225)
				if map_props._road_distance.get(map_props._tile_map.local_to_map(point), 1000) <= 2:
					on_build_area.append([sprite.texture.resource_path.get_file(), sprite.position.round()])
	_check("scenery: %d props, %d points of them on the lanes next to the road %s" % [sprites.size(), on_build_area.size(), on_build_area.slice(0, 3)], sprites.size() > 100 && on_build_area.is_empty())

	if map_props._build_layer.get_child_count() == 0:
		_log("scenery: no props on ground that can be built on")
		return
	var in_way: Sprite2D = map_props._build_layer.get_child(0)
	var count: int = map_props._build_layer.get_child_count()
	map_props.set_building(true)
	await get_tree().create_timer(0.4).timeout
	_check("scenery: see-through while placing (%.2f)" % map_props._build_layer.modulate.a, map_props._build_layer.modulate.a < 0.5)
	map_props.set_building(false)
	map_props.clear_for_tower(in_way.position)
	await get_tree().create_timer(0.8).timeout
	_check("scenery: %d of %d props made way for a tower" % [count - map_props._build_layer.get_child_count(), count], !is_instance_valid(in_way) && map_props._build_layer.get_child_count() > count - 30 && map_props._build_layer.modulate.a > 0.95)
