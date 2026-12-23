extends Builder


# Every WAVES_PER_GIFT waves, a random element that isn't at
# max gets a free level


const WAVES_PER_GIFT: int = 10


func _init():
	_research_cost_multiplier = 1.25


func apply_wave_finished_effect(player: Player):
	var level: int = player.get_team().get_level()
	if level % WAVES_PER_GIFT != 0:
		return

	var element_list: Array = Element.get_list().filter(func(element: Element.enm) -> bool: return player.get_element_level(element) < player.get_max_element_level())
	if element_list.is_empty():
		return

	var element: Element.enm = element_list[Globals.synced_rng.randi_range(0, element_list.size() - 1)]
	player.add_free_element_level(element)
	Messages.add_normal(player, "The Wanderer found a free level of %s." % Element.convert_to_colored_string(element))
