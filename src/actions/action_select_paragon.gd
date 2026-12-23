class_name ActionSelectParagon


# Applies the player's paragon bonuses at the start of a
# run. Sent once by each client, right after selecting the
# builder, so that every client applies the bonuses of every
# player in the same way.


# NOTE: paragon_ranks must be a map of {bonus_id => rank}
static func make(paragon_ranks: Dictionary) -> Action:
	var action: Action = Action.new({
		Action.Field.TYPE: Action.Type.SELECT_PARAGON,
		Action.Field.PARAGON_RANKS: paragon_ranks,
		})

	return action


static func execute(action: Dictionary, player: Player):
	if player.get_paragon_ranks_applied():
		return

	var paragon_ranks: Dictionary = ParagonBonuses.sanitize_ranks(action[Action.Field.PARAGON_RANKS])

	var paragon_modifier: Modifier = ParagonBonuses.generate_modifier(paragon_ranks)
	player.set_paragon_modifier(paragon_modifier, paragon_ranks)
	ParagonBonuses.apply_start_bonuses(player, paragon_ranks)
