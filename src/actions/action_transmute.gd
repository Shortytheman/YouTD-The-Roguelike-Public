class_name ActionTransmute


static func make() -> Action:
	var action: Action = Action.new({
		Action.Field.TYPE: Action.Type.TRANSMUTE,
		})

	return action


static func execute(_action: Dictionary, player: Player):
	var horadric_stash: ItemContainer = player.get_horadric_stash()
	var item_list: Array[Item] = horadric_stash.get_item_list()
	var current_recipe: HoradricCube.Recipe = HoradricCube.get_current_recipe(player, item_list)
	var can_transmute: bool = current_recipe != HoradricCube.Recipe.NONE
	
	if !can_transmute:
		Utils.add_ui_error(player, Utils.tr("MESSAGE_NOT_VALID_RECIPE"))

		return

	var result_item_id_list: Array[int] = HoradricCube.get_result_item_for_recipe(player, current_recipe, item_list)
	var generated_items: bool = !result_item_id_list.is_empty()

	if !generated_items:
		Utils.add_ui_error(player, Utils.tr("MESSAGE_TRANSMUTE_FAILED"))
		
		return

	var result_list: Array[Item] = Utils.item_id_list_to_item_list(result_item_id_list, player)

#	Tinkerer: sometimes one ingredient is not used up
	var kept_item: Item = null
	var keep_chance: float = player.get_builder().get_transmute_keep_chance()
	if keep_chance > 0 && item_list.size() > 1 && Utils.rand_chance(Globals.synced_rng, keep_chance):
		kept_item = item_list[Globals.synced_rng.randi_range(0, item_list.size() - 1)]
		Messages.add_normal(player, "[color=GOLD]Tinkerer: %s was not used up![/color]" % kept_item.get_display_name())

	for item in item_list:
		if item != kept_item:
			horadric_stash.remove_item(item)

	for item in result_list:
		horadric_stash.add_item(item)
