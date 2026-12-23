class_name Boons


# Boons of Roguelike mode: after every boss wave each player
# picks 1 of 3, and it helps only that player's towers. Boons
# can be picked more than once, they stack.
#
# Every offered boon has a tier: Common, Rare, Epic or
# Legendary. Rarer tiers get more likely later in the run, see
# get_tier_odds(). A picked boon is stored as a key
# "<boon id>@<tier>".
#
# Balance: a boon which helps all towers all the time is worth
# about +6% damage at Common, +12% Rare, +20% Epic and +35%
# Legendary. Boons which only help sometimes (one element,
# bosses, the end of the path) get bigger numbers, Cursed boons
# get more and a drawback.
#
# Fields:
# "mods": tower modifications per tier, for all towers or, with
#   "element", only for towers of that element
# "values": named amounts per tier, added up over all picks,
#   see RoguelikeRun.get_total()
# "display": the numbers in "text", per tier
# "min_tier", "max_tier": tiers it can come in
# "cursed": has a drawback, shown on the card
# "coop": only offered with a teammate
# "build_together": only offered in Build together

enum Tier {
	COMMON,
	RARE,
	EPIC,
	LEGENDARY,
}

const TIER_NAMES: Array[String] = ["Common", "Rare", "Epic", "Legendary"]
const TIER_COLORS: Array[Color] = [Color(0.8, 0.82, 0.86), Color(0.35, 0.65, 1.0), Color(0.75, 0.4, 1.0), Color(1.0, 0.6, 0.15)]
const CURSED_COLOR: Color = Color(0.9, 0.2, 0.2)

# Odds per offered card: Common, Rare, Epic, Legendary. They go
# from the first to the last between these waves.
const ODDS_FIRST: Array[float] = [0.68, 0.24, 0.06, 0.02]
const ODDS_LAST: Array[float] = [0.35, 0.35, 0.22, 0.08]
const ODDS_FIRST_WAVE: int = 8
const ODDS_LAST_WAVE: int = 120
# A Legendary card is sure to come if none was offered in this
# many boss waves
const LEGENDARY_PITY: int = 10

const ICON_DIR: String = "res://resources/icons/roguelike/"
const FALLBACK_ICON: String = "res://resources/icons/roguelike/roguelike_mode.tres"
const CHAIN_CRIT_RADIUS: float = 500.0
const BOUNCE_RADIUS: float = 450.0
const EXPLOSION_RADIUS: float = 250.0
const BUDDY_RADIUS: float = 400.0
# Bodyguard: the last part of the path, as a share of it
const BODYGUARD_PATH_PART: float = 0.25
const LUCKY_SEVEN_EVERY: int = 7
const JACKPOT_CHANCE: float = 0.01

const MASTERY_VALUES: Array = [0.10, 0.20, 0.35, 0.60]
const MASTERY_DISPLAY: Array = [[10], [20], [35], [60]]


static func _mastery(element_name: String, element: Element.enm) -> Dictionary:
	return {
		"name": "%s Mastery" % element_name,
		"text": "+%%s%%%% damage for your %s towers" % element_name,
		"element": element,
		"mods": {ModificationType.enm.MOD_DAMAGE_BASE_PERC: MASTERY_VALUES, ModificationType.enm.MOD_SPELL_DAMAGE_DEALT: MASTERY_VALUES},
		"display": MASTERY_DISPLAY,
	}


static var BOONS: Dictionary = {
	"fire_mastery": _mastery("Fire", Element.enm.FIRE),
	"ice_mastery": _mastery("Ice", Element.enm.ICE),
	"nature_mastery": _mastery("Nature", Element.enm.NATURE),
	"storm_mastery": _mastery("Storm", Element.enm.STORM),
	"astral_mastery": _mastery("Astral", Element.enm.ASTRAL),
	"darkness_mastery": _mastery("Darkness", Element.enm.DARKNESS),
	"iron_mastery": _mastery("Iron", Element.enm.IRON),
	"quick_hands": {
		"name": "Quick Hands",
		"text": "+%s%% attack speed for your towers",
		"mods": {ModificationType.enm.MOD_ATTACKSPEED: [0.08, 0.15, 0.25, 0.40]},
		"display": [[8], [15], [25], [40]],
	},
	"eagle_eye": {
		"name": "Eagle Eye",
		"text": "+%s%% crit chance and +%s%% crit damage for your towers",
		"mods": {ModificationType.enm.MOD_ATK_CRIT_CHANCE: [0.03, 0.06, 0.10, 0.15], ModificationType.enm.MOD_SPELL_CRIT_CHANCE: [0.03, 0.06, 0.10, 0.15], ModificationType.enm.MOD_ATK_CRIT_DAMAGE: [0.10, 0.20, 0.35, 0.60], ModificationType.enm.MOD_SPELL_CRIT_DAMAGE: [0.10, 0.20, 0.35, 0.60]},
		"display": [[3, 10], [6, 20], [10, 35], [15, 60]],
	},
	"interest": {
		"name": "Interest",
		"text": "+%s%% interest on your gold each wave",
		"values": {"rate": [0.02, 0.04, 0.07, 0.12]},
		"display": [[2], [4], [7], [12]],
	},
	"extra_pocket": {
		"name": "Extra Pocket",
		"text": "+%s item slot(s) on all your towers (at most 6)",
		"values": {"slots": [0, 0, 1, 2]},
		"display": [[0], [0], [1], [2]],
		"min_tier": Tier.EPIC,
	},
	"chain_crits": {
		"name": "Chain Crits",
		"text": "+%s%% crit chance, and attack crits also hit a second creep nearby for %s%% of the damage",
		"mods": {ModificationType.enm.MOD_ATK_CRIT_CHANCE: [0.02, 0.04, 0.06, 0.10]},
		"values": {"ratio": [0.40, 0.75, 1.20, 2.00]},
		"display": [[2, 40], [4, 75], [6, 120], [10, 200]],
	},
	"long_reach": {
		"name": "Long Reach",
		"text": "+%s attack range for your towers",
		"values": {"range": [50.0, 100.0, 175.0, 300.0]},
		"display": [[50], [100], [175], [300]],
	},
	"arcane_font": {
		"name": "Arcane Font",
		"text": "+%s%% spell damage and +%s%% mana regeneration for your towers",
		"mods": {ModificationType.enm.MOD_SPELL_DAMAGE_DEALT: [0.10, 0.20, 0.35, 0.60], ModificationType.enm.MOD_MANA_REGEN_PERC: [0.15, 0.30, 0.50, 1.00]},
		"display": [[10, 15], [20, 30], [35, 50], [60, 100]],
	},
	"treasure_hunter": {
		"name": "Treasure Hunter",
		"text": "+%s%% item chance and +%s%% item quality for your towers",
		"mods": {ModificationType.enm.MOD_ITEM_CHANCE_ON_KILL: [0.10, 0.20, 0.35, 0.60], ModificationType.enm.MOD_ITEM_QUALITY_ON_KILL: [0.05, 0.10, 0.20, 0.35]},
		"display": [[10, 5], [20, 10], [35, 20], [60, 35]],
	},
	"bounty": {
		"name": "Bounty",
		"text": "+%s%% gold from kills",
		"mods": {ModificationType.enm.MOD_BOUNTY_RECEIVED: [0.10, 0.20, 0.35, 0.60]},
		"display": [[10], [20], [35], [60]],
	},
	"scholar": {
		"name": "Scholar",
		"text": "+%s%% experience for your towers",
		"mods": {ModificationType.enm.MOD_EXP_RECEIVED: [0.15, 0.30, 0.50, 1.00]},
		"display": [[15], [30], [50], [100]],
	},
	"bulwark": {
		"name": "Bulwark",
		"text": "+%s%% portal lives for your team",
		"values": {"lives": [10.0, 20.0, 35.0, 60.0]},
		"display": [[10], [20], [35], [60]],
	},

#	Small twists
	"lucky_seven": {
		"name": "Lucky Seven",
		"text": "Every 7th attack of each tower deals %sx damage",
		"values": {"bonus": [0.5, 1.0, 1.5, 2.5]},
		"display": [[1.5], [2], [2.5], [3.5]],
	},
	"recycler": {
		"name": "Recycler",
		"text": "Selling a tower gives back %s%% more of its cost (never more than it cost)",
		"values": {"refund": [0.10, 0.20, 0.30, 0.50]},
		"display": [[10], [20], [30], [50]],
	},
	"hoarder": {
		"name": "Hoarder",
		"text": "+1%% damage for every %s gold you hold, at most +%s%% (updated every wave)",
		"values": {"per_gold": [0, 0.01, 0.0133, 0.02], "max": [0, 0.15, 0.25, 0.40]},
		"display": [[0, 0], [100, 15], [75, 25], [50, 40]],
		"min_tier": Tier.RARE,
	},
	"overtime": {
		"name": "Overtime",
		"text": "+%s%% attack speed for your towers while a boss is alive",
		"values": {"attack_speed": [0.15, 0.30, 0.50, 0.80]},
		"display": [[15], [30], [50], [80]],
	},
	"bookworm": {
		"name": "Bookworm",
		"text": "+%s knowledge tomes every wave",
		"values": {"tomes": [1, 2, 3, 5]},
		"display": [[1], [2], [3], [5]],
	},
	"snack_break": {
		"name": "Snack Break",
		"text": "+%s food cap (more towers)",
		"values": {"food": [2, 3, 5, 8]},
		"display": [[2], [3], [5], [8]],
	},
	"mana_battery": {
		"name": "Mana Battery",
		"text": "+%s%% max mana and +%s%% mana regeneration for your towers",
		"mods": {ModificationType.enm.MOD_MANA_PERC: [0.20, 0.40, 0.70, 1.20], ModificationType.enm.MOD_MANA_REGEN_PERC: [0.10, 0.20, 0.35, 0.60]},
		"display": [[20, 10], [40, 20], [70, 35], [120, 60]],
	},
	"snowball": {
		"name": "Snowball",
		"text": "+%s%% damage for every wave in a row without losing lives, at most +%s%%",
		"values": {"per_wave": [0, 0.01, 0.015, 0.025], "max": [0, 0.15, 0.25, 0.40]},
		"display": [[0, 0], [1, 15], [1.5, 25], [2.5, 40]],
		"min_tier": Tier.RARE,
	},
	"comeback_kid": {
		"name": "Comeback Kid",
		"text": "+%s%% damage for every 1%% of lives your team has lost, at most +%s%%",
		"values": {"per_life": [0.002, 0.004, 0.006, 0.010], "max": [0.10, 0.20, 0.30, 0.50]},
		"display": [[0.2, 10], [0.4, 20], [0.6, 30], [1, 50]],
	},
	"jackpot": {
		"name": "Jackpot",
		"text": "Every kill has a 1%% chance to drop %s gold",
		"values": {"gold": [25, 50, 100, 200]},
		"display": [[25], [50], [100], [200]],
	},

#	Changes how you play
	"bouncy_castle": {
		"name": "Bouncy Castle",
		"text": "Every attack also bounces to another creep for %s%% of the damage",
		"values": {"ratio": [0, 0.25, 0.40, 0.65]},
		"display": [[0], [25], [40], [65]],
		"min_tier": Tier.RARE,
	},
	"executioner": {
		"name": "Executioner",
		"text": "Your attacks kill creeps below %s%% health at once (not bosses)",
		"values": {"threshold": [0, 0.04, 0.07, 0.12]},
		"display": [[0], [4], [7], [12]],
		"min_tier": Tier.RARE,
	},
	"pinata": {
		"name": "Piñata",
		"text": "Bosses your towers kill drop %s extra items for sure, rolled like normal drops (item quality counts)",
		"values": {"rolls": [1, 2, 3, 5]},
		"display": [[1], [2], [3], [5]],
	},
	"black_market": {
		"name": "Black Market",
		"text": "The merchant comes every %s waves instead of 24, and everything costs %s%% less",
		"values": {"discount": [0, 0.10, 0.20, 0.30]},
		"interval": [24, 20, 16, 12],
		"display": [[0, 0], [20, 10], [16, 20], [12, 30]],
		"min_tier": Tier.RARE,
	},
	"time_warp": {
		"name": "Time Warp",
		"text": "Creeps of your waves move %s%% slower",
		"values": {"slow": [0, 0.05, 0.08, 0.12]},
		"display": [[0], [5], [8], [12]],
		"min_tier": Tier.RARE,
	},
	"pyromaniac": {
		"name": "Pyromaniac",
		"text": "Creeps your Fire towers kill explode for %s%% of their max health",
		"values": {"ratio": [0, 0.10, 0.15, 0.25]},
		"display": [[0], [10], [15], [25]],
		"min_tier": Tier.RARE,
	},
	"frozen_solid": {
		"name": "Frozen Solid",
		"text": "Attack crits of your Ice towers freeze the creep for %s seconds (half on bosses)",
		"values": {"duration": [0, 0.4, 0.7, 1.0]},
		"display": [[0], [0.4], [0.7], [1]],
		"min_tier": Tier.RARE,
	},
	"party_time": {
		"name": "Party Time",
		"text": "All towers you have now gain %s levels",
		"values": {"levels": [1, 2, 3, 5]},
		"display": [[1], [2], [3], [5]],
	},
	"gamblers_coin": {
		"name": "Gambler's Coin",
		"text": "Every wave a coin flip: +%s%% or -%s%% income",
		"values": {"win": [0.30, 0.60, 1.00, 1.60], "lose": [0.15, 0.25, 0.40, 0.60]},
		"display": [[30, 15], [60, 25], [100, 40], [160, 60]],
	},
	"magpie": {
		"name": "Magpie",
		"text": "Items your towers find have a %s%% chance to be one rarity higher",
		"values": {"chance": [0, 0.10, 0.15, 0.25]},
		"display": [[0], [10], [15], [25]],
		"min_tier": Tier.RARE,
	},

#	Makes the run
	"chain_reaction": {
		"name": "Chain Reaction",
		"text": "Every creep your towers kill explodes for %s%% of its max health, and the explosions can kill more",
		"values": {"ratio": [0, 0, 0.06, 0.10]},
		"display": [[0], [0], [6], [10]],
		"min_tier": Tier.EPIC,
	},
	"phoenix": {
		"name": "Phoenix",
		"text": "Once, when your team would lose, it comes back with %s%% lives",
		"values": {"lives": [0, 0, 30.0, 50.0]},
		"display": [[0], [0], [30], [50]],
		"min_tier": Tier.EPIC,
	},
	"avatar": {
		"name": "Avatar",
		"text": "Your tower with the most damage gets +%s%% damage and grows (updated every wave)",
		"values": {"damage": [0, 0, 0.60, 1.00]},
		"display": [[0], [0], [60], [100]],
		"min_tier": Tier.EPIC,
	},
	"master_builder": {
		"name": "Master Builder",
		"text": "Your next %s towers cost no gold",
		"values": {"builds": [0, 1, 2, 4]},
		"display": [[0], [1], [2], [4]],
		"min_tier": Tier.RARE,
	},
	"wishing_well": {
		"name": "Wishing Well",
		"text": "Your next %s boon offers are all Epic or better",
		"values": {"offers": [0, 0, 2, 3]},
		"display": [[0], [0], [2], [3]],
		"min_tier": Tier.EPIC,
	},
	"dragons_hoard": {
		"name": "Dragon's Hoard",
		"text": "+%s%% damage for every item in your stash, at most +%s%% (updated every wave)",
		"values": {"per_item": [0, 0.01, 0.015, 0.025], "max": [0, 0.15, 0.25, 0.40]},
		"display": [[0, 0], [1, 15], [1.5, 25], [2.5, 40]],
		"min_tier": Tier.RARE,
	},
	"golden_goose": {
		"name": "Golden Goose",
		"text": "+%s%% interest for every boss wave you beat from now on",
		"values": {"rate": [0, 0.003, 0.005, 0.010]},
		"display": [[0], [0.3], [0.5], [1]],
		"min_tier": Tier.RARE,
	},
	"copycat": {
		"name": "Copycat",
		"text": "Copies a random boon you have: %s",
		"display": [[""], [""], ["a Common or Rare one"], ["any of them"]],
		"min_tier": Tier.EPIC,
	},

#	Cursed: more power, with a drawback
	"pact_of_blood": {
		"name": "Pact of Blood",
		"text": "+%s%% damage for your towers, but your team loses %s%% lives every wave",
		"mods": {ModificationType.enm.MOD_DAMAGE_BASE_PERC: [0, 0.25, 0.40, 0.70]},
		"values": {"drain": [0, 0.5, 0.5, 0.5]},
		"display": [[0, 0], [25, 0.5], [40, 0.5], [70, 0.5]],
		"min_tier": Tier.RARE,
		"cursed": true,
	},
	"fools_gold": {
		"name": "Fool's Gold",
		"text": "+%s%% gold from kills, but the merchant won't trade with you",
		"mods": {ModificationType.enm.MOD_BOUNTY_RECEIVED: [0, 0.40, 0.60, 1.00]},
		"values": {"banned": [0, 1, 1, 1]},
		"display": [[0], [40], [60], [100]],
		"min_tier": Tier.RARE,
		"cursed": true,
	},
	"glass_cannon": {
		"name": "Glass Cannon",
		"text": "+%s%% damage for your towers, but your team loses %s%% lives now",
		"mods": {ModificationType.enm.MOD_DAMAGE_BASE_PERC: [0, 0.20, 0.35, 0.55]},
		"values": {"lives": [0, 25.0, 25.0, 25.0]},
		"display": [[0, 0], [20, 25], [35, 25], [55, 25]],
		"min_tier": Tier.RARE,
		"cursed": true,
	},
	"hungry_towers": {
		"name": "Hungry Towers",
		"text": "+%s%% damage for your towers, but -%s food cap",
		"mods": {ModificationType.enm.MOD_DAMAGE_BASE_PERC: [0, 0.15, 0.25, 0.40]},
		"values": {"food": [0, 5, 5, 5]},
		"display": [[0, 0], [15, 5], [25, 5], [40, 5]],
		"min_tier": Tier.RARE,
		"cursed": true,
	},
	"chaos_theory": {
		"name": "Chaos Theory",
		"text": "Every boss wave you also get a random boon, but your offers have one card less",
		"values": {"extra": [0, 0, 1, 0]},
		"display": [[], [], [], []],
		"min_tier": Tier.EPIC,
		"max_tier": Tier.EPIC,
		"cursed": true,
	},

#	Co-op
	"high_five": {
		"name": "High Five",
		"text": "When you and a teammate pick the same boon after the same boss wave, you both get it once more",
		"values": {"on": [0, 1, 0, 0]},
		"display": [[], [], [], []],
		"min_tier": Tier.RARE,
		"max_tier": Tier.RARE,
		"coop": true,
	},
	"buddy_system": {
		"name": "Buddy System",
		"text": "+%s%% attack speed for your towers near a teammate's tower (updated every wave)",
		"values": {"attack_speed": [0, 0.08, 0.15, 0.25]},
		"display": [[0], [8], [15], [25]],
		"min_tier": Tier.RARE,
		"coop": true,
		"build_together": true,
	},
	"shared_wealth": {
		"name": "Shared Wealth",
		"text": "You also get %s%% of the gold your teammates get from kills",
		"values": {"share": [0.05, 0.10, 0.15, 0.25]},
		"display": [[5], [10], [15], [25]],
		"coop": true,
	},
	"bodyguard": {
		"name": "Bodyguard",
		"text": "+%s%% damage against creeps in the last quarter of their path",
		"values": {"damage": [0.10, 0.20, 0.35, 0.60]},
		"display": [[10], [20], [35], [60]],
	},

#	Relics: an item for one tower which changes how it works
	"relic_splitshot_quiver": Relics.make_boon(9001),
	"relic_aura_lens": Relics.make_boon(9002),
	"relic_long_barrel": Relics.make_boon(9003),
	"relic_shrapnel_core": Relics.make_boon(9004),
	"relic_ricochet_shard": Relics.make_boon(9005),
	"relic_heavy_caliber": Relics.make_boon(9006),
	"relic_hair_trigger": Relics.make_boon(9007),
	"relic_wild_magic_gem": Relics.make_boon(9008),
	"relic_crit_prism": Relics.make_boon(9009),
}

# NOTE: fixed order, so all clients pick the same random boons
const ID_LIST: Array[String] = ["fire_mastery", "ice_mastery", "nature_mastery", "storm_mastery", "astral_mastery", "darkness_mastery", "iron_mastery", "quick_hands", "eagle_eye", "interest", "extra_pocket", "chain_crits", "long_reach", "arcane_font", "treasure_hunter", "bounty", "scholar", "bulwark", "lucky_seven", "recycler", "hoarder", "overtime", "bookworm", "snack_break", "mana_battery", "snowball", "comeback_kid", "jackpot", "bouncy_castle", "executioner", "pinata", "black_market", "time_warp", "pyromaniac", "frozen_solid", "party_time", "gamblers_coin", "magpie", "chain_reaction", "phoenix", "avatar", "master_builder", "wishing_well", "dragons_hoard", "golden_goose", "copycat", "pact_of_blood", "fools_gold", "glass_cannon", "hungry_towers", "chaos_theory", "high_five", "buddy_system", "shared_wealth", "bodyguard", "relic_splitshot_quiver", "relic_aura_lens", "relic_long_barrel", "relic_shrapnel_core", "relic_ricochet_shard", "relic_heavy_caliber", "relic_hair_trigger", "relic_wild_magic_gem", "relic_crit_prism"]


static func make_key(boon_id: String, tier: Tier) -> String:
	return "%s@%d" % [boon_id, tier]


static func get_id(key: String) -> String:
	return key.get_slice("@", 0)


static func get_tier(key: String) -> Tier:
	return clampi(key.get_slice("@", 1).to_int(), Tier.COMMON, Tier.LEGENDARY) as Tier


static func is_valid_key(key: String) -> bool:
	if key.count("@") != 1 || !BOONS.has(get_id(key)):
		return false
	var tier_string: String = key.get_slice("@", 1)

	return tier_string.is_valid_int() && can_have_tier(get_id(key), get_tier(key))


static func get_min_tier(boon_id: String) -> Tier:
	return BOONS[boon_id].get("min_tier", Tier.COMMON)


static func get_max_tier(boon_id: String) -> Tier:
	return BOONS[boon_id].get("max_tier", Tier.LEGENDARY)


static func can_have_tier(boon_id: String, tier: Tier) -> bool:
	return tier >= get_min_tier(boon_id) && tier <= get_max_tier(boon_id)


static func is_cursed(key: String) -> bool:
	return BOONS[get_id(key)].get("cursed", false)


static func get_display_name(key: String) -> String:
	var relic_id: int = BOONS[get_id(key)].get("relic", 0)
	if relic_id != 0:
		return "Relic: %s" % ItemProperties.get_display_name(relic_id)

	return BOONS[get_id(key)]["name"]


static func get_text(key: String) -> String:
	var boon: Dictionary = BOONS[get_id(key)]
	if boon.has("relic"):
		return "Put it in a tower. %s" % ItemProperties.get_description(boon["relic"]).trim_prefix("Relic. ")
	var numbers: Array = boon["display"][get_tier(key)]
	if numbers.is_empty():
		return boon["text"]

	return boon["text"] % numbers


static func get_icon(key: String) -> Texture2D:
	var relic_id: int = BOONS[get_id(key)].get("relic", 0)
	if relic_id != 0:
		return ItemProperties.get_icon(relic_id)

	var path: String = ICON_DIR + get_id(key) + ".tres"
	if !ResourceLoader.exists(path):
		path = FALLBACK_ICON

	return load(path)


# A named amount for effects which aren't tower modifications
static func get_value(key: String, value_name: String) -> float:
	return BOONS[get_id(key)]["values"][value_name][get_tier(key)]


# Odds of each tier for one offered card after the boss wave
# of this level
static func get_tier_odds(level: int) -> Array[float]:
	var progress: float = clampf(float(level - ODDS_FIRST_WAVE) / (ODDS_LAST_WAVE - ODDS_FIRST_WAVE), 0.0, 1.0)
	var odds: Array[float] = []
	for tier in range(Tier.size()):
		odds.append(lerpf(ODDS_FIRST[tier], ODDS_LAST[tier], progress))

	return odds


static func roll_tier(rng: RandomNumberGenerator, level: int) -> Tier:
	var odds: Array[float] = get_tier_odds(level)
	var roll: float = rng.randf()
	for tier in range(Tier.LEGENDARY, Tier.COMMON, -1):
		if roll < odds[tier]:
			return tier as Tier
		roll -= odds[tier]

	return Tier.COMMON


# Adds the boon's modifications to a tower, if they are for it
static func apply_to_tower(tower: Tower, key: String):
	var boon: Dictionary = BOONS[get_id(key)]
	if !boon.has("mods"):
		return
	if boon.has("element") && !tower.has_element(boon["element"]):
		return

	var tier: Tier = get_tier(key)
	var modifier: Modifier = Modifier.new()
	var mods: Dictionary = boon["mods"]
	for mod_type in mods:
		modifier.add_modification(mod_type, mods[mod_type][tier], 0.0)
	tower.add_modifier(modifier)
