extends Builder


# Towers roll from every element, as if each were at the
# highest element level, see Player.get_element_level_for_towers()


func _init():
	_scrambles_towers = true
	_research_cost_multiplier = 1.5
