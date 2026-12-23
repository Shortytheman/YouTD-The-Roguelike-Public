extends SceneTree


# Writes data/tower_damage_kinds.json: for every tower behavior
# script, which kinds of ability damage it deals, "attack"
# and/or "spell". RichTexts uses it to tag ability texts with
# [Attack damage] or [Spell damage].
#
# Run after adding or changing tower behaviors:
# godot --headless --path . --script res://tools/damage_tags/make_damage_kinds.gd


const BEHAVIOR_DIR: String = "res://src/towers/tower_behaviors"
const OUTPUT_PATH: String = "res://data/tower_damage_kinds.json"

const ATTACK_PATTERNS: Array[String] = [
	r"\.do_attack_damage(_aoe_unit)?\(",
	r"\.do_custom_attack_damage\(",
]
const SPELL_PATTERNS: Array[String] = [
	r"\.do_spell_damage(_aoe|_aoe_unit|_pb_aoe)?\(",
	r"SpellType\.new\(",
	r"HybridTowerHelpers\.(spell|damage_around|add_dot|add_stacking_dot)\(",
	r"\bspell\(caster,",
]


func _init():
	var result: Dictionary = {}
	var attack_regex_list: Array = ATTACK_PATTERNS.map(_compile)
	var spell_regex_list: Array = SPELL_PATTERNS.map(_compile)

	var file_list: Array = Array(DirAccess.get_files_at(BEHAVIOR_DIR))
	file_list.sort()
	for file_name in file_list:
		if !file_name.ends_with(".gd"):
			continue

		var source: String = FileAccess.get_file_as_string(BEHAVIOR_DIR.path_join(file_name))
		var kinds: Array[String] = []
		if attack_regex_list.any(func(regex: RegEx) -> bool: return regex.search(source) != null):
			kinds.append("attack")
		if spell_regex_list.any(func(regex: RegEx) -> bool: return regex.search(source) != null):
			kinds.append("spell")
		if !kinds.is_empty():
			result[file_name.get_basename()] = kinds

	var file: FileAccess = FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(result, "\t", true) + "\n")
	file.close()
	print("Wrote %d tower scripts to %s" % [result.size(), OUTPUT_PATH])
	quit()


func _compile(pattern: String) -> RegEx:
	return RegEx.create_from_string(pattern)
