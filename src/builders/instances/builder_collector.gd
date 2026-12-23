extends Builder


# Towers deal more damage for every different item in the item
# stash


const DAMAGE_PER_ITEM: float = 0.01
const MAX_DAMAGE: float = 0.4


func _init():
	_item_slots_bonus = -1


func _get_tower_buff() -> BuffType:
	var collector_bt: BuffType = BuffType.new("collector_bt", 0, 0, true, self)
	collector_bt.add_periodic_event(collector_bt_periodic, 1.0)

	return collector_bt


# NOTE: buff.user_real is the bonus given to the tower so far
func collector_bt_periodic(event: Event):
	var buff: Buff = event.get_buff()
	var tower: Tower = buff.get_buffed_unit()
	var bonus: float = get_damage_bonus(tower.get_player())
	if bonus != buff.user_real:
		tower.modify_property(ModificationType.enm.MOD_DAMAGE_ADD_PERC, bonus - buff.user_real)
		buff.user_real = bonus


static func get_damage_bonus(player: Player) -> float:
	var id_list: Array = []
	for item in player.get_item_stash().get_item_list():
		if !id_list.has(item.get_id()):
			id_list.append(item.get_id())

	return minf(id_list.size() * DAMAGE_PER_ITEM, MAX_DAMAGE)
