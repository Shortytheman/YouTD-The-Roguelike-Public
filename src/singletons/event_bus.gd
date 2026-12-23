extends Node

# Class for global events. Emitters can use this to emit
# global events. Subscribers can connect to global signals.
# EventBus is useful for cases where connecting signals
# normally would require a long chain of connections.


signal received_first_timeslot()
signal player_selected_builder()
signal player_requested_quit_to_title()
# A new run with the same settings, see GameScene
signal player_requested_restart_run()
# The Menu button in the top bar, the same as Esc
signal player_requested_game_menu()
signal player_requested_transmute()
signal player_requested_return_from_horadric_cube()
signal player_requested_autofill(recipe: HoradricCube.Recipe, rarity_filter: Array)
signal player_requested_to_research_element(element: Element.enm)
# Roguelike mode, see ActionRoguelike
signal player_requested_roguelike_choice(choice: String)
# Seconds, 0 = off
signal player_requested_autospawn_time(time: int)
# Ascend a tower at max level, see ActionAscendTower
signal player_requested_ascend(tower: Tower, bonus: Ascension.Bonus)
signal player_requested_to_build_tower(tower_id: int)
signal player_requested_to_upgrade_tower(tower: Tower)
signal player_requested_to_sell_tower(tower: Tower)
signal player_requested_to_clear_combatlog()
signal player_requested_to_sort_item_stash()
signal player_clicked_autocast(autocast: Autocast)
signal player_right_clicked_autocast(autocast: Autocast)
signal player_shift_right_clicked_item(item: Item)
signal player_right_clicked_item(item: Item)
signal player_clicked_in_item_container(item_container: ItemContainer, clicked_index: int)
signal player_clicked_tower_buff_group(tower: Tower, buff_group: int)
signal item_flew_to_item_stash(item: Item)
signal player_requested_to_roll_towers()
signal player_requested_start_game()
# Emitted on the local client when the local team loses lives,
# with the amount lost (percent of full lives)
signal local_team_lost_lives(amount: float)
# Emitted on the local client when the local team wins a
# run and roguelike rewards were granted
signal roguelike_rewards_granted(summary: Dictionary)
# Emitted on the local client when the local team loses a
# run. info is the result of RoguelikeRewards.get_defeat_info()
signal local_run_lost(info: Dictionary)
signal player_requested_next_wave()
signal player_started_build_process()
signal player_stopped_build_process()
signal mouse_entered_unit(unit: Unit)
signal mouse_exited_unit(unit: Unit)
signal item_started_flying_to_item_stash(item: Item, canvas_pos: Vector2)
signal host_requested_drop_lagging_players()

# NOTE: signals for triggering tutorials
signal item_dropped()
# For the event log (EventLog): an item dropped for a player,
# and a tower reached level 25
signal player_received_item_drop(player: Player, item_id: int)
signal tower_reached_max_level(tower: Tower)
# The tower icon in the selected unit's menu was clicked
signal player_clicked_selected_tower_icon(tower: Tower)
signal portal_received_damage()
signal built_a_tower()
signal unit_leveled_up()
signal autooil_changed()
signal player_requested_autooil(tower: Tower, oil_type: String)
