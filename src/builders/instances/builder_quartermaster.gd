extends Builder


# Every WAVES_PER_TOWER waves an extra tower: a rolled one in
# the random modes, a free build in Build mode


const WAVES_PER_TOWER: int = 5


func apply_to_player(player: Player):
	player.modify_food_cap(-15)


func apply_wave_finished_effect(player: Player):
	var level: int = player.get_team().get_level()
	if level % WAVES_PER_TOWER != 0:
		return

	if Globals.game_mode_is_random():
		var tower_list: Array[int] = TowerDistribution.generate_random_towers_with_count(player, 1)
		player.get_tower_stash().add_towers(tower_list)
		for tower_id in tower_list:
			Messages.add_normal(player, "The Quartermaster brings you %s." % TowerProperties.get_display_name(tower_id))
	else:
		player.get_roguelike().add_free_build()
		Messages.add_normal(player, "The Quartermaster pays for your next tower.")
