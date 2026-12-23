extends SceneTree


# The new effect art (art/effects/) is drawn in white and grey,
# so effects get their color from the scene's modulate. This
# gives every effect scene in src/effects/ that has no color
# yet (white modulate) the color of what it is: fire orange,
# frost blue, holy gold and so on. Effects already tinted are
# left alone. Effects that should be white (smoke, dust) get no
# entry.
#
# Run with the project:
#   godot --headless --path <project> --script res://tools/effect_art/tint_effects.gd

const EFFECTS_PATH: String = "res://tools/effect_art/effects.json"

const FIRE: Color = Color(1.0, 0.55, 0.2)
const FLAME: Color = Color(1.0, 0.65, 0.25)
const FROST: Color = Color(0.55, 0.85, 1.0)
const LIGHTNING: Color = Color(0.6, 0.8, 1.0)
const HOLY: Color = Color(1.0, 0.92, 0.6)
const GOLD: Color = Color(1.0, 0.85, 0.35)
const HEAL: Color = Color(0.55, 1.0, 0.55)
const NATURE: Color = Color(0.5, 0.95, 0.4)
const POISON: Color = Color(0.6, 1.0, 0.3)
const ARCANE: Color = Color(0.75, 0.55, 1.0)
const SHADOW: Color = Color(0.65, 0.4, 0.9)
const UNDEAD: Color = Color(0.6, 1.0, 0.75)
const BLOOD: Color = Color(1.0, 0.35, 0.3)
const MANA: Color = Color(0.5, 0.65, 1.0)
const DUST: Color = Color(1.0, 0.88, 0.65)
const WIND: Color = Color(0.7, 1.0, 0.95)
const PINK: Color = Color(1.0, 0.6, 0.9)

# Effect type (effects.json) -> color
const TYPE_COLORS: Dictionary = {
	"explosion": FIRE,
	"flames": FLAME,
	"frost": FROST,
	"lightning_strike": LIGHTNING,
	"light_beam": HOLY,
	"rising_sparkles": HEAL,
	"ground_aura": ARCANE,
	"orb": MANA,
	"purge": MANA,
	"charm": ARCANE,
	"chains": ARCANE,
	"spirit": UNDEAD,
	"shockwave": DUST,
	"splash": BLOOD,
	"vortex": WIND,
	"roots": NATURE,
}

# Effect name -> color, over its type's color. Null keeps it white.
const EFFECT_COLORS: Dictionary = {
	"freezing_breath_purple": SHADOW,
	"frost_armor_damage_purple": SHADOW,
	"holy_bolt_green": HEAL,
	"level_up": GOLD,
	"upgrade_tower": GOLD,
	"avatar_caster": GOLD,
	"apply_potion": PINK,
	"replenish_mana": MANA,
	"moonwell_target": MANA,
	"mana_burn_target": SHADOW,
	"death_and_decay": POISON,
	"flower_aura": NATURE,
	"voodoo_aura": BLOOD,
	"vampiric_aura": BLOOD,
	"silence_area": SHADOW,
	"death_coil": UNDEAD,
	"banshee_missile": UNDEAD,
	"faerie_dragon_missile": PINK,
	"keeper_grove_missile": NATURE,
	"ancient_protector_missile": NATURE,
	"frost_bolt_missile": FROST,
	"ziggurat_frost_missile": FROST,
	"mortar_missile": FIRE,
	"wisp_explode": WIND,
	"naga_death": FROST,
	"ne_death": ARCANE,
	"ne_cancel_death": ARCANE,
	"starfall_target": HOLY,
	"crypt_fiend_eggsack": POISON,
	"chimaera_acid": POISON,
	"projectile_explosion_astral": GOLD,
	"projectile_explosion_darkness": SHADOW,
	"projectile_explosion_fire": FIRE,
	"projectile_explosion_ice": FROST,
	"projectile_explosion_iron": DUST,
	"projectile_explosion_storm": LIGHTNING,
	"arcane_tower_attack": ARCANE,
	"arcane_tower_attack_flat": ARCANE,
	"impale_hit_target": DUST,
	"stampede_missile_death": DUST,
	# White on purpose
	"cloud_of_fog_cycle": null,
	"cloud_of_fog_small": null,
	"impale_target_dust": null,
	"build_tower": null,
	"glaive": null,
	"quillspray": null,
	"placeholder": null,
}


func _initialize():
	var effects: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(EFFECTS_PATH))["effects"]
	var tinted: int = 0
	for effect_name in effects:
		var color: Variant = TYPE_COLORS.get(effects[effect_name], null)
		if EFFECT_COLORS.has(effect_name):
			color = EFFECT_COLORS[effect_name]
		if color == null:
			continue
		if _tint_scene("res://src/effects/%s.tscn" % effect_name, color):
			tinted += 1
	print("TINTED %d EFFECTS" % tinted)
	quit()


# Sets the modulate of the scene's root sprite if it has none,
# by editing the scene text so nothing else in it changes
func _tint_scene(path: String, color: Color) -> bool:
	if !FileAccess.file_exists(path):
		return false
	var text: String = FileAccess.get_file_as_string(path)
	var windows_line_ends: bool = text.contains("\r\n")
	text = text.replace("\r\n", "\n")
	var root_regex: RegEx = RegEx.create_from_string("(\\[node name=\"[^\"]+\" type=\"AnimatedSprite2D\"[^\\]]*\\]\\n)((?:[^\\[\\n][^\\n]*\\n)*)")
	var root_match: RegExMatch = root_regex.search(text)
	if root_match == null:
		return false
	var properties: String = root_match.get_string(2)
	var modulate_match: RegExMatch = RegEx.create_from_string("^modulate = Color\\(([^)]*)\\)\\n").search(properties)
	var alpha: float = 1.0
	if modulate_match != null:
		var parts: PackedStringArray = modulate_match.get_string(1).split(",")
		var is_white: bool = parts[0].to_float() > 0.95 && parts[1].to_float() > 0.95 && parts[2].to_float() > 0.95
		if !is_white:
			return false
		alpha = parts[3].to_float()
		properties = properties.replace(modulate_match.get_string(0), "")
	var line: String = "modulate = Color(%s, %s, %s, %s)\n" % [color.r, color.g, color.b, alpha]
	text = text.replace(root_match.get_string(0), root_match.get_string(1) + line + properties)
	if windows_line_ends:
		text = text.replace("\n", "\r\n")
	FileAccess.open(path, FileAccess.WRITE).store_string(text)

	return true
