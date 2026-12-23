class_name Relics


# Relics: items which don't drop anywhere, only given by relic
# boons in Roguelike mode. Each changes how the tower carrying it
# works, so towers which are weak alone can become good.
#
# The items are rows in data/item_properties.csv (ids from
# FIRST_ID, author "roguelike") with the behavior script
# roguelike_relic.gd. Plain modifications are in the CSV
# specials, the rest is done here and in that script.

const FIRST_ID: int = 9001
const LAST_ID: int = 9099
const SPLASH_RADIUS: float = 200.0
const RICOCHET_RADIUS: float = 450.0
# Relics have their own color instead of their rarity's
const RELIC_COLOR: Color = Color(0.95, 0.3, 0.25)

# Item id -> relic. "boon_tier" is the tier of the boon which
# gives it, as a Boons.Tier (1 Rare, 2 Epic, 3 Legendary).
const RELICS: Dictionary = {
	9001: {"key": "splitshot_quiver", "boon_tier": 2, "targets": 1},
	9002: {"key": "aura_lens", "boon_tier": 1, "aura_range": 150.0},
	9003: {"key": "long_barrel", "boon_tier": 1, "range": 250.0},
	9004: {"key": "shrapnel_core", "boon_tier": 2, "splash": 0.35},
	9005: {"key": "ricochet_shard", "boon_tier": 2, "ricochet": 2},
	9006: {"key": "heavy_caliber", "boon_tier": 1},
	9007: {"key": "hair_trigger", "boon_tier": 1},
	9008: {"key": "wild_magic_gem", "boon_tier": 2},
	9009: {"key": "crit_prism", "boon_tier": 3},
}


static func is_relic(item_id: int) -> bool:
	return item_id >= FIRST_ID && item_id <= LAST_ID


# The color an item is shown in: its rarity's, or red for relics
static func get_item_color(item_id: int) -> Color:
	if is_relic(item_id):
		return RELIC_COLOR

	return Rarity.get_color(ItemProperties.get_rarity(item_id))


static func get_item_id(relic_key: String) -> int:
	for item_id in RELICS:
		if RELICS[item_id]["key"] == relic_key:
			return item_id

	return 0


# The boon which gives the relic, for Boons.BOONS. Its name and
# text come from the item, see Boons.get_display_name().
# NOTE: Boons.BOONS is made before the item data is loaded, so
# no ItemProperties here.
static func make_boon(item_id: int) -> Dictionary:
	var relic: Dictionary = RELICS[item_id]

	return {
		"name": "",
		"text": "",
		"relic": item_id,
		"display": [[], [], [], []],
		"min_tier": relic["boon_tier"],
		"max_tier": relic["boon_tier"],
	}


# Called when a carried relic changes on a tower, value is +1 on
# pickup and -1 on drop
static func apply_to_tower(tower: Tower, item_id: int, value: int):
	var relic: Dictionary = RELICS.get(item_id, {})
	if relic.has("targets"):
		tower.set_target_count_from_item(tower.get_target_count_from_item() + relic["targets"] * value)
	if relic.has("range"):
		tower.add_relic_range_bonus(relic["range"] * value)
	if relic.has("aura_range"):
		tower.add_relic_aura_range_bonus(relic["aura_range"] * value)
	if relic.has("splash"):
		tower.set_meta("relic_splash", tower.get_meta("relic_splash", 0.0) + relic["splash"] * value)
	if relic.has("ricochet"):
		tower.set_meta("relic_ricochet", tower.get_meta("relic_ricochet", 0) + relic["ricochet"] * value)


# After a tower's attack hit its main target: Shrapnel Core
# splash and Ricochet Shard bounces. The extra hits have no crit
# and don't trigger anything again.
static func after_attack_hit(tower: Tower, target: Unit, damage: float, is_main_target: bool):
	if !is_main_target || !is_instance_valid(target):
		return

	var splash: float = tower.get_meta("relic_splash", 0.0)
	if splash > 0:
		var center: Vector2 = target.get_position_wc3_2d()
		Effect.create_simple(Tower.ELEMENT_TO_EXPLOSION_ART[tower.get_element()], center)
		for creep in Utils.get_units_in_range(tower, TargetType.new(TargetType.CREEPS), center, SPLASH_RADIUS):
			if creep != target && creep.get_health() > 0:
				tower.do_attack_damage(creep, damage * splash, 1.0, 0)

	var ricochet: int = tower.get_meta("relic_ricochet", 0)
	var from: Unit = target
	var visited: Array = [target]
	for i in range(ricochet):
		var next: Unit = null
		for creep in Utils.get_units_in_range(tower, TargetType.new(TargetType.CREEPS), from.get_position_wc3_2d(), RICOCHET_RADIUS):
			if !visited.has(creep) && creep.get_health() > 0:
				next = creep
				break
		if next == null:
			break
		tower.fire_boon_bounce(from, next, damage * 0.5)
		visited.append(next)
		from = next
