class_name RoguelikeRun extends RefCounted


# Roguelike mode state of one player: boons and the merchant.
# - after every boss wave the player gets an offer of boons and
#   picks 1 (offers wait in a queue, the game goes on)
# - the merchant visits every MERCHANT_EVERY waves (fewer with
#   Black Market): one rare item, rerolling the item stash, and
#   boon rerolls, for gold. The wares stay until the next visit.
#
# What the boons do lives here too; Tower, Unit, Creep and a few
# actions call the hooks below.
#
# Everything here runs in the synced game logic, through
# wave_finished, ActionRoguelike and the game objects, so all
# clients agree.

signal changed()

# Challenge waves (bosses) come every 8 waves, see Wave
const BOON_EVERY: int = 8
const MERCHANT_EVERY: int = 24
const OFFER_SIZE: int = 3
const MAX_DISCOUNT: float = 0.5
const EXPLOSION_EFFECT: String = "res://src/effects/projectile_explosion_fire.tscn"

enum Ware {
	RARE_ITEM,
	REROLL_ITEMS,
	BOON_REROLL,
}

const WARE_NAMES: Dictionary = {
	Ware.RARE_ITEM: "Rare item",
	Ware.REROLL_ITEMS: "Reroll items",
	Ware.BOON_REROLL: "Boon reroll",
}

const WARE_TEXTS: Dictionary = {
	Ware.RARE_ITEM: "One rare item, only one per visit. Costs more each visit you buy one.",
	Ware.REROLL_ITEMS: "Every regular item in your item stash becomes a new random item of the same rarity. Costs more each time.",
	Ware.BOON_REROLL: "Reroll a boon offer once, when you choose your next boon. Costs more each time.",
}

# How much dearer a ware gets every time it is bought
const WARE_PRICE_GROWTH: Dictionary = {
	Ware.RARE_ITEM: 1.25,
	Ware.REROLL_ITEMS: 1.5,
	Ware.BOON_REROLL: 1.5,
}

const WARE_ICONS: Dictionary = {
	Ware.RARE_ITEM: "res://resources/icons/roguelike/rare_item.tres",
	Ware.REROLL_ITEMS: "res://resources/icons/roguelike/reroll_items.tres",
	Ware.BOON_REROLL: "res://resources/icons/roguelike/reroll_boons.tres",
}

# Bosses alive in the game, for Overtime
static var _bosses_alive: int = 0

var _player: Player
# Picked boons as keys (see Boons), in order; a boon can be in
# it more than once
var _boon_list: Array[String] = []
# Boon id -> how many times it was picked
var _boon_counts: Dictionary = {}
# "<boon id>.<value name>" -> the boon's values added up
var _totals: Dictionary = {}
# Waiting offers, each an Array of boon keys, and the boss wave
# each came from
var _offer_list: Array = []
var _offer_levels: Array[int] = []
# Boss wave level -> id of the boon picked after it, for High Five
var _picks_by_level: Dictionary = {}
# Level of the last boss wave, rerolled offers use its odds
var _last_boss_level: int = 0
var _boss_waves_without_legendary: int = 0
var _wishing_offers: int = 0
var _boon_rerolls: int = 0
var _free_builds: int = 0
# Lives to come back with, one per Phoenix
var _phoenix_lives: Array[float] = []
var _waves_without_loss: int = 0
var _lives_at_last_wave: float = -1.0
var _freeze_bt: CbStun = null
# Wave of the merchant's last visit, 0 before the first one
var _merchant_level: int = 0
var _rare_item_id: int = 0
var _rare_item_bought: bool = false
# Ware -> how many times it was bought in this run
var _times_bought: Dictionary = {}
# The Strategist worker: the offer after the current one,
# rolled ahead so it can be shown
var _next_offer: Array = []
# The Rerolling Rogue worker: the merchant skips every other
# visit
var _merchant_visits: int = 0
var _merchant_closed: bool = false
# The last wave that was finished, for the countdowns, see
# get_waves_until_boon()
var _last_finished_level: int = 0


func _init(player: Player):
	_player = player
#	NOTE: players are made at the start of a game
	_bosses_alive = 0


#########################
###       Public      ###
#########################

func on_wave_finished(level: int):
	_last_finished_level = maxi(_last_finished_level, level)

#	The last wave ends the game: no boon or merchant after it
	if !Globals.game_is_neverending() && level >= Globals.get_wave_count():
		return

	var team: Team = _player.get_team()

	var tomes: int = int(get_total("bookworm", "tomes"))
	if tomes > 0:
		_player.add_tomes(tomes)

#	Snowball counts waves without lost lives, before Pact of
#	Blood takes its share
	var lives: float = team.get_lives_percent()
	if _lives_at_last_wave >= 0 && lives < _lives_at_last_wave - 0.001:
		_waves_without_loss = 0
	else:
		_waves_without_loss += 1
	var drain: float = get_total("pact_of_blood", "drain")
	if drain > 0:
		team.modify_lives(-drain)
	_lives_at_last_wave = team.get_lives_percent()

#	The Strategist shows the first offer before its boss wave
	if reveals_next_offer() && _next_offer.is_empty() && level % BOON_EVERY != 0:
		_next_offer = _make_offer(true)

	if level % BOON_EVERY == 0:
		_last_boss_level = level
		var goose: float = get_total("golden_goose", "rate")
		if goose > 0:
			_player.modify_interest_rate(goose)
		_offer_list.append(_take_next_offer())
		_offer_levels.append(level)
		Messages.add_normal(_player, "[color=GOLD]Boss wave beaten: choose a boon![/color]")

		for i in range(int(get_total("chaos_theory", "extra"))):
			var chaos_key: String = _roll_random_key()
			if !chaos_key.is_empty():
				Messages.add_normal(_player, "Chaos Theory gives you: [color=GOLD]%s[/color]" % Boons.get_display_name(chaos_key))
				_gain_boon(chaos_key)

	if level - _merchant_level >= get_merchant_interval():
		_merchant_level = level
		_merchant_visits += 1
		_merchant_closed = _player.get_builder().get_merchant_skips() && _merchant_visits % 2 == 0
		if _merchant_closed:
			Messages.add_normal(_player, "[color=GRAY]The merchant passes you by this time.[/color]")
		_rare_item_id = ItemDropCalc.get_random_item_at_or_below_rarity_bounded(Rarity.enm.RARE, 0, level)
		_rare_item_bought = false
		Messages.add_normal(_player, "[color=GOLD]The merchant is here![/color]")

	recalculate_dynamic()
	changed.emit()


# Gambler's Coin: the wave's income after the coin flip
func modify_income(income: int) -> int:
	var win: float = get_total("gamblers_coin", "win")
	var lose: float = get_total("gamblers_coin", "lose")
	if win == 0 && lose == 0:
		return income

	if Globals.synced_rng.randf() < 0.5:
		Messages.add_normal(_player, "Gambler's Coin: [color=GOLD]heads, +%d%% income![/color]" % roundi(win * 100))
		return roundi(income * (1.0 + win))
	else:
		Messages.add_normal(_player, "Gambler's Coin: [color=RED]tails, -%d%% income[/color]" % roundi(lose * 100))
		return roundi(income * maxf(0.0, 1.0 - lose))


func get_boon_list() -> Array[String]:
	return _boon_list


func get_boon_count(boon_id: String) -> int:
	return _boon_counts.get(boon_id, 0)


# A boon's values added up over all picks of it
func get_total(boon_id: String, value_name: String) -> float:
	return _totals.get(boon_id + "." + value_name, 0.0)


# The offer to choose from now, empty if none is waiting
func get_current_offer() -> Array:
	if _offer_list.is_empty():
		return []

	return _offer_list[0]


func get_waiting_offer_count() -> int:
	return _offer_list.size()


func get_boon_rerolls() -> int:
	return _boon_rerolls


func get_item_slot_bonus() -> int:
	return int(get_total("extra_pocket", "slots"))


func get_range_bonus() -> float:
	return get_total("long_reach", "range")


func get_free_builds() -> int:
	return _free_builds


func use_free_build():
	_free_builds = maxi(0, _free_builds - 1)
	changed.emit()


func add_free_build():
	_free_builds += 1
	changed.emit()


# How many more waves to finish until the next boon, or -1 if
# there is none before the game ends
func get_waves_until_boon() -> int:
	var next_level: int = (_last_finished_level / BOON_EVERY + 1) * BOON_EVERY

	return _waves_until(next_level)


# Same for the merchant's next visit
func get_waves_until_merchant() -> int:
	var next_level: int = _merchant_level + get_merchant_interval()
	while next_level <= _last_finished_level:
		next_level += get_merchant_interval()

	return _waves_until(next_level)


func _waves_until(level: int) -> int:
#	No boon or merchant after the last wave, see on_wave_finished()
	if !Globals.game_is_neverending() && level >= Globals.get_wave_count():
		return -1

	return level - _last_finished_level


func merchant_has_visited() -> bool:
	return _merchant_level > 0


func get_merchant_level() -> int:
	return _merchant_level


# Black Market brings the merchant more often
func get_merchant_interval() -> int:
	var interval: int = MERCHANT_EVERY
	for key in _boon_list:
		if Boons.get_id(key) == "black_market":
			interval = mini(interval, Boons.BOONS["black_market"]["interval"][Boons.get_tier(key)])

	return interval


func is_banned_by_merchant() -> bool:
	return get_total("fools_gold", "banned") > 0


func get_rare_item_id() -> int:
	return _rare_item_id


func is_ware_available(ware: Ware) -> bool:
	if !merchant_has_visited() || is_banned_by_merchant() || _merchant_closed:
		return false
	if ware == Ware.RARE_ITEM:
		return _rare_item_id != 0 && !_rare_item_bought

	return true


# Prices grow with the wave, and every purchase of a ware makes
# that ware dearer for the rest of the run
func get_ware_price(ware: Ware) -> int:
	var price: float = 0.0
	match ware:
		Ware.RARE_ITEM: price = 100 + 5 * _merchant_level
		Ware.REROLL_ITEMS: price = 30 + 2 * _merchant_level
		Ware.BOON_REROLL: price = 50 + 3 * _merchant_level
	price *= pow(WARE_PRICE_GROWTH[ware], _times_bought.get(ware, 0))
	var discount: float = minf(get_total("black_market", "discount"), MAX_DISCOUNT)

	return roundi(price * (1.0 - discount))


func get_times_bought(ware: Ware) -> int:
	return _times_bought.get(ware, 0)


func pick_boon(key: String):
	if !get_current_offer().has(key):
		return

	var level: int = _offer_levels[0]
	_offer_list.pop_front()
	_offer_levels.pop_front()
	_gain_boon(key)

#	High Five: the same boon as a teammate after the same boss
#	wave
	var boon_id: String = Boons.get_id(key)
	for teammate in _player.get_team().get_players():
		if teammate == _player:
			continue
		var teammate_run: RoguelikeRun = teammate.get_roguelike()
		var high_five: bool = get_boon_count("high_five") > 0 || teammate_run.get_boon_count("high_five") > 0
		if high_five && teammate_run._picks_by_level.get(level, "") == boon_id:
			Messages.add_normal(_player, "[color=GOLD]High Five! You both get %s once more.[/color]" % Boons.get_display_name(key))
			Messages.add_normal(teammate, "[color=GOLD]High Five! You both get %s once more.[/color]" % Boons.get_display_name(key))
			_gain_boon(key)
			teammate_run._gain_boon(Boons.make_key(boon_id, teammate_run._get_tier_picked_at(level)))
	_picks_by_level[level] = boon_id

	changed.emit()


# The next new offer. With the Strategist on the team, it was
# rolled at the last boss wave and shown since then.
func _take_next_offer() -> Array:
	if !reveals_next_offer():
		return _make_offer(true)

	var offer: Array = _next_offer if !_next_offer.is_empty() else _make_offer(true)
	_next_offer = _make_offer(true)

	return offer


# True if someone on the team plays the Strategist
func reveals_next_offer() -> bool:
	for teammate in _player.get_team().get_players():
		if teammate.get_builder() != null && teammate.get_builder().get_reveals_next_boon_offer():
			return true

	return false


# The offer after the waiting ones, see _take_next_offer()
# NOTE: only rolled in on_wave_finished(), never here, which
# the UI calls
func get_next_offer() -> Array:
	return _next_offer


func add_boon_rerolls(count: int):
	_boon_rerolls += count
	changed.emit()


func reroll_offer():
	if _offer_list.is_empty() || _boon_rerolls <= 0:
		return

	_boon_rerolls -= 1
	_offer_list[0] = _make_offer(false)
	changed.emit()


func buy(ware: Ware):
	if is_banned_by_merchant():
		Utils.add_ui_error(_player, "The merchant won't trade with you (Fool's Gold)")

		return
	if !is_ware_available(ware):
		return

	var price: int = get_ware_price(ware)
	if _player.get_gold() < price:
		Utils.add_ui_error(_player, "Not enough gold")

		return
	if ware == Ware.RARE_ITEM && !_player.get_item_stash().have_item_space():
		Utils.add_ui_error(_player, "No room in the item stash")

		return

	_player.spend_gold(price)
	_times_bought[ware] = get_times_bought(ware) + 1

	match ware:
		Ware.RARE_ITEM:
			_rare_item_bought = true
			var item: Item = Item.make(_rare_item_id, _player)
			_player.get_item_stash().add_item(item)
		Ware.REROLL_ITEMS:
			_reroll_item_stash()
		Ware.BOON_REROLL:
			_boon_rerolls += 1

	changed.emit()


#########################
###   Game hooks      ###
#########################

# Called when a tower of this player attacks. Lucky Seven:
# extra crit ratio for every 7th attack of each tower.
func get_attack_crit_bonus(tower: Tower) -> float:
	var bonus: float = get_total("lucky_seven", "bonus")
	if bonus == 0:
		return 0.0

	var count: int = tower.get_meta("roguelike_attacks", 0) + 1
	tower.set_meta("roguelike_attacks", count)
	if count % Boons.LUCKY_SEVEN_EVERY == 0:
		return bonus

	return 0.0


# Bodyguard: more damage near the end of the path
func modify_attack_damage(target: Unit, damage: float) -> float:
	var bodyguard: float = get_total("bodyguard", "damage")
	var creep: Creep = target as Creep
	if bodyguard > 0 && creep != null && creep.get_path_progress() >= 1.0 - Boons.BODYGUARD_PATH_PART:
		return damage * (1.0 + bodyguard)

	return damage


# After a tower of this player hit a creep with an attack
func after_attack_hit(tower: Tower, target: Unit, damage: float, crit_ratio: float, crit_count: int, is_main_target: bool):
#	NOTE: the target may have died from this hit; the extra hits
#	still fly on from where it was
	if !is_main_target || !is_instance_valid(target):
		return

	var creep: Creep = target as Creep
	if creep == null:
		return

#	Chain Crits and Bouncy Castle: one more creep nearby. The
#	extra hits have no crit, so they don't chain again.
	var chain_ratio: float = get_total("chain_crits", "ratio")
	if crit_count > 0 && chain_ratio > 0:
		var other: Unit = _find_other_creep(tower, creep, Boons.CHAIN_CRIT_RADIUS)
		if other != null:
			tower.fire_boon_bounce(creep, other, damage * crit_ratio * chain_ratio)
	var bounce_ratio: float = get_total("bouncy_castle", "ratio")
	if bounce_ratio > 0:
		var other: Unit = _find_other_creep(tower, creep, Boons.BOUNCE_RADIUS)
		if other != null:
			tower.fire_boon_bounce(creep, other, damage * bounce_ratio)

	if !Utils.unit_is_valid(creep) || creep.get_health() <= 0:
		return

	var freeze: float = get_total("frozen_solid", "duration")
	if freeze > 0 && crit_count > 0 && tower.has_element(Element.enm.ICE):
		if _is_boss(creep):
			freeze /= 2
		_get_freeze_bt().apply_only_timed(tower, creep, freeze)

	var threshold: float = get_total("executioner", "threshold")
	if threshold > 0 && !_is_boss(creep) && creep.get_health_ratio() < threshold:
		tower.kill_instantly(creep)


# A tower of this player killed a creep
func on_kill(tower: Tower, creep: Creep):
	var jackpot: float = get_total("jackpot", "gold")
	if jackpot > 0 && Utils.rand_chance(Globals.synced_rng, Boons.JACKPOT_CHANCE):
		_player.give_gold(jackpot, creep, true, true)

	var rolls: int = int(get_total("pinata", "rolls"))
	if rolls > 0 && _is_boss(creep):
		for i in range(rolls):
			creep.drop_item(tower, true)
		Messages.add_normal(_player, "[color=GOLD]Piñata![/color] %s killed the boss, which dropped %d extra %s." % [tower.get_display_name(), rolls, "item" if rolls == 1 else "items"])

	var explosion: float = get_total("chain_reaction", "ratio")
	if tower.has_element(Element.enm.FIRE):
		explosion += get_total("pyromaniac", "ratio")
	if explosion > 0:
		var center: Vector2 = creep.get_position_wc3_2d()
		Effect.create_simple(EXPLOSION_EFFECT, center)
		tower.do_spell_damage_aoe(center, Boons.EXPLOSION_RADIUS, creep.get_overall_health() * explosion, 1.0, 0.0)


# Magpie: an item found by this player's tower may be one
# rarity higher
func maybe_upgrade_item(item_id: int, creep: Creep) -> int:
	var chance: float = get_total("magpie", "chance")
	if chance == 0 || item_id == 0 || ItemProperties.get_type(item_id) != ItemType.enm.REGULAR:
		return item_id
	if !Utils.rand_chance(Globals.synced_rng, chance):
		return item_id

	var rarity: int = ItemProperties.get_rarity(item_id)
	if rarity >= Rarity.enm.UNIQUE:
		return item_id
	var better: int = ItemDropCalc.get_random_item_at_rarity_bounded(rarity + 1, 0, creep.get_spawn_level())

	return better if better != 0 else item_id


# Recycler: extra gold when selling, up to the tower's cost
func get_sell_bonus(tower_id: int, sell_price: int) -> int:
	var refund: float = get_total("recycler", "refund")
	if refund == 0:
		return 0
	var cost: int = TowerProperties.get_cost(tower_id)

	return clampi(roundi(cost * refund), 0, maxi(0, cost - sell_price))


# Time Warp: creeps of this player's waves are slower
func on_creep_spawned(creep: Creep):
	var slow: float = get_total("time_warp", "slow")
	if slow > 0:
		creep.modify_property(ModificationType.enm.MOD_MOVESPEED, -slow)


# Phoenix: lives to come back with, or -1
func use_phoenix() -> float:
	if _phoenix_lives.is_empty():
		return -1.0

	return _phoenix_lives.pop_front()


# Shared Wealth: teammates of the player who got a kill's gold
# get a share
static func share_bounty(owner: Player, amount: float, creep: Unit):
	for teammate in owner.get_team().get_players():
		if teammate == owner:
			continue
		var share: float = teammate.get_roguelike().get_total("shared_wealth", "share")
		if share > 0:
			teammate.give_gold(amount * share, creep, false, false)


# Overtime: counts bosses in the game, all players' towers
# change when the first comes or the last goes
static func on_any_creep_spawned(creep: Creep):
	if !_is_boss(creep):
		return

	_bosses_alive += 1
	creep.tree_exited.connect(_on_boss_gone)
	if _bosses_alive == 1:
		_recalculate_all()


static func _on_boss_gone():
	_bosses_alive = maxi(0, _bosses_alive - 1)
#	NOTE: bosses are also gone when the game is closed
	if _bosses_alive == 0 && Utils.is_inside_tree():
		_recalculate_all()


static func _recalculate_all():
	for player in PlayerManager.get_player_list():
		player.get_roguelike().recalculate_dynamic()


static func _is_boss(creep: Creep) -> bool:
	var size: CreepSize.enm = creep.get_size_including_challenge_sizes()

	return size == CreepSize.enm.BOSS || size == CreepSize.enm.CHALLENGE_BOSS


# Boons which change with the game: Hoarder, Snowball, Comeback
# Kid, Dragon's Hoard, Avatar, Overtime, Buddy System. One extra
# modifier per tower, made again when something changes.
func recalculate_dynamic():
	var damage: float = 0.0
	damage += minf(_player.get_gold() / 100.0 * get_total("hoarder", "per_gold"), get_total("hoarder", "max"))
	damage += minf(_waves_without_loss * get_total("snowball", "per_wave"), get_total("snowball", "max"))
	var lives_lost: float = clampf(100.0 - _player.get_team().get_lives_percent(), 0.0, 100.0)
	damage += minf(lives_lost * get_total("comeback_kid", "per_life"), get_total("comeback_kid", "max"))
	damage += minf(_player.get_item_stash().get_item_count() * get_total("dragons_hoard", "per_item"), get_total("dragons_hoard", "max"))

	var attack_speed: float = get_total("overtime", "attack_speed") if _bosses_alive > 0 else 0.0
	var buddy: float = get_total("buddy_system", "attack_speed")
	var avatar: float = get_total("avatar", "damage")

	var tower_list: Array[Tower] = _get_tower_list()
	var top_tower: Tower = null
	if avatar > 0:
		for tower in tower_list:
			if top_tower == null || tower.get_total_damage() > top_tower.get_total_damage():
				top_tower = tower

	for tower in tower_list:
		var tower_damage: float = damage
		var tower_attack_speed: float = attack_speed
		if tower == top_tower:
			tower_damage += avatar
		if buddy > 0 && _is_near_teammate_tower(tower):
			tower_attack_speed += buddy
		if avatar > 0:
			tower.set_avatar_look(tower == top_tower)

		if tower.has_meta("roguelike_dynamic"):
			tower.remove_modifier(tower.get_meta("roguelike_dynamic"))
			tower.remove_meta("roguelike_dynamic")
		if tower_damage == 0 && tower_attack_speed == 0:
			continue
		var modifier: Modifier = Modifier.new()
		modifier.add_modification(ModificationType.enm.MOD_DAMAGE_BASE_PERC, tower_damage, 0.0)
		modifier.add_modification(ModificationType.enm.MOD_ATTACKSPEED, tower_attack_speed, 0.0)
		tower.add_modifier(modifier)
		tower.set_meta("roguelike_dynamic", modifier)


#########################
###      Private      ###
#########################

func _gain_boon(key: String):
	var boon_id: String = Boons.get_id(key)
	var boon: Dictionary = Boons.BOONS[boon_id]
	_boon_list.append(key)
	_boon_counts[boon_id] = get_boon_count(boon_id) + 1
	var values: Dictionary = boon.get("values", {})
	for value_name in values:
		var total_key: String = boon_id + "." + value_name
		_totals[total_key] = _totals.get(total_key, 0.0) + Boons.get_value(key, value_name)

#	Relic boons give their item
	if boon.has("relic"):
		var relic: Item = Item.make(boon["relic"], _player)
		_player.get_item_stash().add_item(relic)
		Messages.add_normal(_player, "[color=#%s]%s[/color] is in your item stash." % [Relics.RELIC_COLOR.to_html(false), ItemProperties.get_display_name(boon["relic"])])

	var team: Team = _player.get_team()
	match boon_id:
		"interest":
			_player.modify_interest_rate(Boons.get_value(key, "rate"))
		"bulwark":
			team.modify_lives(Boons.get_value(key, "lives"))
		"snack_break":
			_player.modify_food_cap(int(Boons.get_value(key, "food")))
		"hungry_towers":
			_player.modify_food_cap(-int(Boons.get_value(key, "food")))
		"glass_cannon":
#			NOTE: hurts, but doesn't end the game by itself
			var loss: float = minf(Boons.get_value(key, "lives"), team.get_lives_percent() - 1.0)
			team.modify_lives(-maxf(loss, 0.0))
		"party_time":
			for tower in _get_tower_list():
				_add_tower_levels(tower, int(Boons.get_value(key, "levels")))
		"master_builder":
			_free_builds += int(Boons.get_value(key, "builds"))
		"wishing_well":
			_wishing_offers += int(Boons.get_value(key, "offers"))
		"phoenix":
			_phoenix_lives.append(Boons.get_value(key, "lives"))
		"copycat":
			var copy_list: Array = _boon_list.filter(func(other: String) -> bool: return Boons.get_id(other) != "copycat" && (Boons.get_tier(key) == Boons.Tier.LEGENDARY || Boons.get_tier(other) <= Boons.Tier.RARE))
			if !copy_list.is_empty():
				var copy: String = Utils.pick_random(Globals.synced_rng, copy_list)
				Messages.add_normal(_player, "Copycat copies: [color=GOLD]%s[/color]" % Boons.get_display_name(copy))
				_gain_boon(copy)

	for tower in _get_tower_list():
		Boons.apply_to_tower(tower, key)
		if boon_id == "extra_pocket":
			tower.update_inventory_capacity()
		if boon_id == "long_reach":
			tower.refresh_range()

	recalculate_dynamic()


func _get_tier_picked_at(level: int) -> Boons.Tier:
	var boon_id: String = _picks_by_level.get(level, "")
	for i in range(_boon_list.size() - 1, -1, -1):
		if Boons.get_id(_boon_list[i]) == boon_id:
			return Boons.get_tier(_boon_list[i])

	return Boons.Tier.COMMON


func _get_tower_list() -> Array[Tower]:
	var tower_list: Array[Tower] = Utils.get_tower_list()

	return tower_list.filter(func(tower: Tower) -> bool: return tower.get_player() == _player)


func _available_ids() -> Array:
	var team_size: int = _player.get_team().get_players().size()
	var id_list: Array = Boons.ID_LIST.duplicate()

	return id_list.filter(func(boon_id: String) -> bool:
		var boon: Dictionary = Boons.BOONS[boon_id]
		if boon.get("coop", false) && team_size < 2:
			return false
		if boon.get("build_together", false) && !Globals.is_shared(MatchConfig.SHARE_BUILD):
			return false
#		Extra item slots stop at the most a tower can have
		if boon_id == "extra_pocket" && get_item_slot_bonus() >= Constants.INVENTORY_CAPACITY_MAX:
			return false

		return true
	)


# Different boons, each with its own rolled tier. A new offer
# (not a reroll) uses up Wishing Well offers and counts for the
# Legendary pity.
func _make_offer(is_new: bool) -> Array:
	var id_list: Array = _available_ids()
	var size: int = maxi(1, OFFER_SIZE + _player.get_builder().get_boon_offer_bonus() - int(get_total("chaos_theory", "extra")))
	var wishing: bool = _wishing_offers > 0
	var force_legendary: bool = is_new && _boss_waves_without_legendary + 1 >= Boons.LEGENDARY_PITY

	var has_legendary: bool = false
	var offer: Array = []
	for i in range(size):
		var tier: Boons.Tier = Boons.roll_tier(Globals.synced_rng, _last_boss_level)
		if wishing:
			tier = maxi(tier, Boons.Tier.EPIC) as Boons.Tier
		if force_legendary && i == 0:
			tier = Boons.Tier.LEGENDARY
		var candidates: Array = id_list.filter(func(boon_id: String) -> bool: return Boons.can_have_tier(boon_id, tier))
		if candidates.is_empty():
			continue
		var boon_id: String = Utils.pick_random(Globals.synced_rng, candidates)
		id_list.erase(boon_id)
		offer.append(Boons.make_key(boon_id, tier))
		has_legendary = has_legendary || tier == Boons.Tier.LEGENDARY

	if is_new:
		if wishing:
			_wishing_offers -= 1
		if has_legendary:
			_boss_waves_without_legendary = 0
		else:
			_boss_waves_without_legendary += 1

	return offer


func _roll_random_key() -> String:
	var tier: Boons.Tier = Boons.roll_tier(Globals.synced_rng, _last_boss_level)
	var candidates: Array = _available_ids().filter(func(boon_id: String) -> bool: return Boons.can_have_tier(boon_id, tier) && boon_id != "chaos_theory")
	if candidates.is_empty():
		return ""

	return Boons.make_key(Utils.pick_random(Globals.synced_rng, candidates), tier)


func _find_other_creep(tower: Tower, creep: Creep, radius: float) -> Unit:
	var creep_list: Array[Unit] = Utils.get_units_in_range(tower, TargetType.new(TargetType.CREEPS), creep.get_position_wc3_2d(), radius)
	for other in creep_list:
		if other != creep && other.get_health() > 0:
			return other

	return null


func _is_near_teammate_tower(tower: Tower) -> bool:
	for other in Utils.get_tower_list():
		var other_player: Player = other.get_player()
		if other_player != _player && other_player.get_team() == _player.get_team() && other.get_position_wc3_2d().distance_to(tower.get_position_wc3_2d()) <= Boons.BUDDY_RADIUS:
			return true

	return false


func _add_tower_levels(tower: Tower, levels: int):
	var target_level: int = mini(tower.get_level() + levels, Constants.TOWER_MAX_LEVEL_BASE)
	var exp_needed: float = Experience.get_exp_for_level(target_level) - tower.get_level_exp()
	if exp_needed > 0:
		tower.add_exp_flat(exp_needed)


func _get_freeze_bt() -> CbStun:
	if _freeze_bt == null:
		_freeze_bt = CbStun.new("roguelike_freeze_bt", 0, 0, false, _player)

	return _freeze_bt


# Regular items become random items of the same rarity; oils,
# consumables and relics stay
func _reroll_item_stash():
	var item_stash: ItemContainer = _player.get_item_stash()
	var level: int = maxi(_merchant_level, 1)
	for item in item_stash.get_item_list():
		var item_id: int = item.get_id()
		if ItemProperties.get_type(item_id) != ItemType.enm.REGULAR || Relics.is_relic(item_id):
			continue

		var rarity: Rarity.enm = ItemProperties.get_rarity(item_id)
		var new_item_id: int = ItemDropCalc.get_random_item_at_or_below_rarity_bounded(rarity, 0, level)
		if new_item_id == 0:
			continue

		var index: int = item_stash.get_item_index(item)
		item_stash.remove_item(item)
		item_stash.add_item(Item.make(new_item_id, _player), index)
