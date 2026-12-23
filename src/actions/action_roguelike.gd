class_name ActionRoguelike


# Roguelike mode choices of a player, see RoguelikeRun:
# - "boon:<boon id>": pick a boon from the current offer
# - "reroll_boons": reroll the current offer, uses a reroll
# - "buy:<RoguelikeRun.Ware>": buy from the merchant


static func make(choice: String) -> Action:
	var action: Action = Action.new({
		Action.Field.TYPE: Action.Type.ROGUELIKE,
		Action.Field.ROGUELIKE_CHOICE: choice,
		})

	return action


static func execute(action: Dictionary, player: Player):
	if !Globals.get_roguelike_mode():
		return

	var choice: String = str(action[Action.Field.ROGUELIKE_CHOICE])
	var roguelike: RoguelikeRun = player.get_roguelike()

	if choice.begins_with("boon:"):
		roguelike.pick_boon(choice.trim_prefix("boon:"))
	elif choice == "reroll_boons":
		roguelike.reroll_offer()
	elif choice.begins_with("buy:"):
		var ware: int = choice.trim_prefix("buy:").to_int()
		if RoguelikeRun.WARE_NAMES.has(ware):
			roguelike.buy(ware as RoguelikeRun.Ware)
