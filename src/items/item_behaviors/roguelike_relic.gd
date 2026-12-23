extends ItemBehavior


# Relics of Roguelike mode, see Relics


func on_pickup():
	Relics.apply_to_tower(item.get_carrier(), item.get_id(), 1)


func on_drop():
	Relics.apply_to_tower(item.get_carrier(), item.get_id(), -1)
