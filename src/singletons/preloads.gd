extends Node


# Stores preloaded resources, such as scenes and textures.
# Need to preload scenes here instead of directly in scripts
# to prevent cyclic references. Note that not all of these
# scenes cause cyclic references.
#
# Scenes which only the game needs are not loaded at boot, to
# start the game faster. They load in the background once the
# title screen is up (start_background_loads()), or when first
# used, whichever comes first.


const title_screen_scene: PackedScene = preload("res://src/ui/title_screen/title_screen.tscn")
const item_button_scene: PackedScene = preload("res://src/ui/buttons/item_button.tscn")
const tower_button_scene: PackedScene = preload("res://src/ui/buttons/tower_button.tscn")
const empty_slot_button_scene: PackedScene = preload("res://src/ui/buttons/empty_unit_button.tscn")
const outline_shader: Material = preload("res://resources/shaders/glowing_outline.material")
const fallback_buff_icon: Texture = preload("res://resources/icons/generic_icons/egg.tres")
const builder_button_scene: PackedScene = preload("res://src/ui/buttons/builder_button.tscn")
const ability_button_scene: PackedScene = preload("res://src/ui/buttons/ability_button.tscn")
const inventory_slot_button_scene: PackedScene = preload("res://src/ui/buttons/inventory_slot_button.tscn")
const main_font: Font = preload("res://assets/fonts/YouTDSerif-Regular.ttf")


const element_icons: Dictionary = {
	Element.enm.ICE: preload("res://resources/icons/elements/ice.tres"),
	Element.enm.NATURE: preload("res://resources/icons/elements/nature.tres"),
	Element.enm.ASTRAL: preload("res://resources/icons/elements/astral.tres"),
	Element.enm.DARKNESS: preload("res://resources/icons/elements/darkness.tres"),
	Element.enm.FIRE: preload("res://resources/icons/elements/fire.tres"),
	Element.enm.IRON: preload("res://resources/icons/elements/iron.tres"),
	Element.enm.STORM: preload("res://resources/icons/elements/storm.tres"),
}


# Game scenes, loaded in the background
const GAME_SCENE_PATHS: Dictionary = {
	"floating_text_scene": "res://src/ui/hud/floating_text.tscn",
	"projectile_scene": "res://src/projectiles/projectile.tscn",
	"aura_scene": "res://src/buffs/aura.tscn",
	"buff_range_area_scene": "res://src/buffs/buff_range_area.tscn",
	"corpse_scene": "res://src/creeps/creep_corpse.tscn",
	"blood_pool_scene": "res://src/creeps/creep_blood_pool.tscn",
	"flying_item_scene": "res://src/ui/hud/flying_item.tscn",
	"autocast_button_scene": "res://src/ui/buttons/autocast_button.tscn",
	"autocast_scene": "res://src/towers/autocast.tscn",
	"placeholder_effect_scene": "res://src/effects/placeholder.tscn",
	"range_indicator_scene": "res://src/towers/range_indicator.tscn",
	"player_scene": "res://src/player/player.tscn",
	"team_scene": "res://src/player/team.tscn",
	"tower_preview_scene": "res://src/towers/tower_preview.tscn",
	"tower_scene": "res://src/towers/tower.tscn",
	"buff_display_scene": "res://src/ui/unit_menu/buff_display.tscn",
}

const CREEP_SCENE_PATHS: Dictionary = {
	"OrcChampion": "res://src/creeps/instances/orc/orc_champion_creep.tscn",
	"OrcAir": "res://src/creeps/instances/orc/orc_air_creep.tscn",
	"OrcBoss": "res://src/creeps/instances/orc/orc_boss_creep.tscn",
	"OrcMass": "res://src/creeps/instances/orc/orc_mass_creep.tscn",
	"OrcNormal": "res://src/creeps/instances/orc/orc_normal_creep.tscn",
	
	"ChallengeBoss": "res://src/creeps/instances/challenge/challenge_boss_creep.tscn",
	"ChallengeMass": "res://src/creeps/instances/challenge/challenge_mass_creep.tscn",
}

var floating_text_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["floating_text_scene"])
var projectile_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["projectile_scene"])
var aura_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["aura_scene"])
var buff_range_area_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["buff_range_area_scene"])
var corpse_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["corpse_scene"])
var blood_pool_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["blood_pool_scene"])
var flying_item_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["flying_item_scene"])
var autocast_button_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["autocast_button_scene"])
var autocast_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["autocast_scene"])
var placeholder_effect_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["placeholder_effect_scene"])
var range_indicator_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["range_indicator_scene"])
var player_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["player_scene"])
var team_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["team_scene"])
var tower_preview_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["tower_preview_scene"])
var tower_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["tower_scene"])
var buff_display_scene: PackedScene:
	get: return _get_game_scene(GAME_SCENE_PATHS["buff_display_scene"])
var creep_scenes: Dictionary:
	get: return _get_creep_scenes()

var _creep_scenes: Dictionary = {}


# Starts loading the game scenes in the background
func start_background_loads():
	var path_list: Array = GAME_SCENE_PATHS.values() + CREEP_SCENE_PATHS.values()
	for path in path_list:
		if ResourceLoader.load_threaded_get_status(path) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE && !ResourceLoader.has_cached(path):
			ResourceLoader.load_threaded_request(path)


# NOTE: load() gets the scene from the cache once it's loaded,
# and waits for it if it's loading in the background
func _get_game_scene(path: String) -> PackedScene:
	return load(path)


func _get_creep_scenes() -> Dictionary:
	if _creep_scenes.is_empty():
		for creep_name in CREEP_SCENE_PATHS:
			_creep_scenes[creep_name] = load(CREEP_SCENE_PATHS[creep_name])

	return _creep_scenes
