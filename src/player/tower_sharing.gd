class_name TowerSharing


# Share towers (Co-op "Play together" option): a teammate's
# towers show up in your tower stash, and you can build them:
# - for 50% more gold (tomes and food cost the same)
# - if your teammate's research is enough for them
# - in random modes the tower is taken from their stash
# Your own stash is used first when both have a tower.
#
# NOTE: everything here only reads synced state, so it gives
# the same answer on every client.

const SHARED_GOLD_MULTIPLIER: float = 1.5


# Teammates whose towers this player can build
static func get_sharing_teammates(player: Player) -> Array[Player]:
	var result: Array[Player] = []
	if player == null || player.get_team() == null:
		return result
	for other in player.get_team().get_players():
		if Globals.can_share_with(player, other, MatchConfig.SHARE_TOWERS):
			result.append(other)

	return result


# Whose stash the tower would be built from: the player, a
# teammate, or null if nobody has it
static func get_source(player: Player, tower_id: int) -> Player:
	if player.get_tower_stash().has_tower(tower_id):
		return player
	for teammate in get_sharing_teammates(player):
		if teammate.get_tower_stash().has_tower(tower_id):
			return teammate

	return null


static func is_from_teammate(player: Player, tower_id: int) -> bool:
	var source: Player = get_source(player, tower_id)

	return source != null && source != player


static func get_build_cost(player: Player, tower_id: int) -> float:
#	Master Builder boon
	if player.get_roguelike().get_free_builds() > 0:
		return 0.0

	var cost: float = TowerProperties.get_cost(tower_id)
	cost = ceilf(cost * player.get_builder().get_build_cost_multiplier())
	if is_from_teammate(player, tower_id):
		cost = ceilf(cost * SHARED_GOLD_MULTIPLIER)

	return cost


# Research and wave requirements count for the stash owner
static func requirements_are_satisfied(player: Player, tower_id: int) -> bool:
	var source: Player = get_source(player, tower_id)
	if source == null:
		source = player

	return TowerProperties.requirements_are_satisfied(tower_id, source)


# The towers this player can see in the tower stash: tower id
# -> [count, owner]. The player's own come first.
static func get_visible_towers(player: Player) -> Dictionary:
	var result: Dictionary = {}
	var own: Dictionary = player.get_tower_stash().get_towers()
	for tower_id in own:
		result[tower_id] = [own[tower_id], player]
	for teammate in get_sharing_teammates(player):
		var theirs: Dictionary = teammate.get_tower_stash().get_towers()
		for tower_id in theirs:
			if !result.has(tower_id):
				result[tower_id] = [theirs[tower_id], teammate]

	return result
