class_name MapScenery


# What MapProps builds the land around the roads from:
# - PLACES: spots laid out by hand, like a goblin camp or a
#   graveyard, each on its own clearing
# - THEMES: which trees and undergrowth a kind of land has, and
#   the color of its ground
# - MAP_LOOKS: the theme and the places of each map, by its name
#   in MapLadder
#
# A place is a list of [prop, x, y] or [prop, x, y, scale], in
# screen pixels from its middle. Things further down on screen
# (bigger y) are in front. The first ESSENTIAL_COUNT props are
# what makes the place, it's only built where they all fit.
# "clearing" = radius of its bare ground, in cells.

const ESSENTIAL_COUNT: int = 4

const PLACES: Dictionary = {
	"goblin_camp": {"clearing": 2.6, "smoke": true, "props": [
		["campfire", 0, 10], ["goblin_hut", -330, -110], ["goblin_hut", 320, -130, 0.95], ["cooking_pot", 170, 50],
		["goblin_hut", 10, -230, 0.85], ["firewood", -150, 70], ["skull_pole", -170, -130], ["skull_pole", 480, 10],
		["weapon_rack", -480, 40], ["bones", 60, 120], ["barrel", 230, 130], ["crates", -300, 90], ["skull_pile", 380, 70, 0.8]]},
	"raider_camp": {"clearing": 2.6, "smoke": true, "props": [
		["campfire", 0, 20], ["tent", -300, -90], ["tent", 290, -110], ["weapon_rack", -130, -140],
		["tent", 60, -230, 0.9], ["firewood", 140, 80], ["crates", -410, 60], ["barrel", -310, 80], ["barrel", 420, 30],
		["helmet", -100, 110], ["broken_shield", 250, 110], ["palisade", -560, -120], ["palisade", 530, -140]]},
	"outpost": {"clearing": 2.3, "props": [
		["watchtower", 0, -110], ["palisade", -260, -60], ["palisade", 270, -80], ["brazier", -90, 50],
		["palisade", -450, 30], ["palisade", 460, 20], ["weapon_rack", 170, 50], ["crates", -240, 80], ["barrel", -150, 100],
		["signpost", 60, 130], ["arrows", 300, 110]]},
	"hamlet": {"clearing": 2.7, "props": [
		["well", 0, 10], ["ruined_hut", -340, -120], ["ruined_hut", 330, -150], ["haystack", -180, 70],
		["broken_cart", 230, 90], ["haystack", -330, 80, 0.85], ["grain_sack", 90, 100], ["barrel", -110, -110], ["crates", 130, -130],
		["firewood", 460, 30], ["signpost", -480, 40], ["fence", 420, 100], ["leafy_tree", 120, -240]]},
	"farm": {"clearing": 2.2, "props": [
		["ruined_hut", 0, -150], ["haystack", -250, 0], ["haystack", -130, 60, 0.85], ["broken_cart", 220, 20],
		["haystack", -340, 80, 0.8], ["grain_sack", 60, 40], ["grain_sack", 110, 80], ["barrel", 180, -110],
		["fence", -400, -40], ["fence", 390, -60], ["broken_wheel", 320, 110], ["leafy_tree", -260, -170], ["flowers", 0, 110]]},
	"graveyard": {"clearing": 2.5, "props": [
		["statue", 0, -170], ["gravestones", -190, -80], ["gravestones", 190, -90], ["gravestones", -130, 30],
		["gravestones", 130, 20], ["gravestones", -330, 10], ["gravestones", 330, 0], ["gravestones", -20, 120], ["dead_tree", -420, -130],
		["dead_tree", 430, -110, 0.9], ["candles", -60, -110], ["candles", 60, -110], ["candles", 210, 60], ["weeds", -230, 100], ["bones", 260, 130]]},
	"crypt": {"clearing": 2.3, "props": [
		["archway", 0, -140], ["altar", 0, 10], ["statue", -220, -80], ["statue", 220, -80],
		["candles", -110, 50], ["candles", 110, 50], ["gravestones", -330, 60], ["gravestones", 330, 60], ["skull_pile", -180, 110],
		["dead_tree", -440, -60, 0.9], ["ferns", 430, -30]]},
	"ruins": {"clearing": 2.4, "props": [
		["archway", 0, -170], ["fallen_pillar", -230, -40], ["fallen_pillar", 230, 40], ["statue", 200, -150],
		["statue", -210, -170], ["rubble", -80, 40], ["rubble", 100, -40], ["rocks", -380, 70], ["ferns", -300, 90],
		["cobblestones", 20, 90], ["ferns", 390, -20], ["thorn_bush", 400, 110], ["cobblestones", -140, 120]]},
	"temple": {"clearing": 2.8, "props": [
		["archway", 0, -230, 1.25], ["statue", -180, -130], ["statue", 180, -130], ["altar", 0, -30],
		["brazier", -180, 0], ["brazier", 180, 0], ["statue", -340, -30], ["statue", 340, -30], ["brazier", -300, 110],
		["brazier", 300, 110], ["fallen_pillar", 480, 60], ["fallen_pillar", -500, 50], ["rubble", -80, 110], ["cobblestones", 90, 120]]},
	"standing_stones": {"clearing": 2.1, "fireflies": "#4dff7a", "props": [
		["obelisk", 0, -150], ["obelisk", -230, -50], ["obelisk", 230, -50], ["altar", 0, 20],
		["obelisk", -150, 90, 0.85], ["obelisk", 160, 90, 0.85], ["ferns", -320, 50], ["mushrooms_small", 80, 80], ["ferns", 330, 70]]},
	"ritual": {"clearing": 2.2, "props": [
		["altar", 0, 0], ["brazier", -190, -70], ["brazier", 190, -70], ["archway", 0, -170],
		["candles", -120, 70], ["candles", 0, 100], ["candles", 120, 70], ["skull_pole", -300, 20], ["skull_pole", 300, 20],
		["skull_pile", -220, 100, 0.8], ["skull_pile", 230, 110, 0.8], ["bones", 90, 140], ["crystals", 330, -100], ["crystals", -340, -90]]},
	"witch_hut": {"clearing": 2.0, "smoke": true, "fireflies": "#7dff4a", "props": [
		["ruined_hut", 0, -140], ["cooking_pot", 30, 30], ["dark_tree", -300, -90], ["glow_mushrooms", -160, 20],
		["dark_tree", 310, -70, 0.9], ["skull_pole", 180, 10], ["glow_mushrooms", 250, 90, 0.8], ["candles", -70, 60], ["slime_eggs", 130, 100],
		["horned_skull", -30, 120], ["mushrooms_small", -240, 90], ["firewood", -150, 110]]},
	"mushroom_grove": {"clearing": 1.4, "fireflies": "#3fd8ff", "props": [
		["glow_mushrooms", 0, 0, 1.2], ["dark_tree", -210, -90], ["hollow_log", 200, 0], ["glow_mushrooms", 110, 80, 0.8],
		["dark_tree", 170, -160, 0.9], ["glow_mushrooms", -130, 60, 0.7], ["mushrooms_small", 50, 90], ["mushrooms_small", -60, 100],
		["stump", -280, 60], ["ferns", 300, 90], ["ferns", -20, -110]]},
	"crystal_field": {"clearing": 1.6, "fireflies": "#b46bff", "props": [
		["crystals", 0, -40, 1.3], ["crystals", -170, 30], ["rocks", 170, -40], ["crystals", 120, 80, 0.8],
		["rocks", -120, -110], ["boulder", 280, 50], ["rocks", -300, 20], ["crystals", -60, 110, 0.65], ["rubble", 40, 140]]},
	"mine": {"clearing": 2.4, "props": [
		["mine_entrance", 0, -90, 1.15], ["crates", -230, 40], ["broken_cart", 230, 60], ["barrel", -310, 60],
		["cliff_tall", 215, -170], ["cliff_tall", -225, -165, 0.9], ["cliff_wide", 20, -230, 1.1], ["anvil", 100, 90], ["firewood", -400, -30],
		["crystals", 400, 20, 0.8], ["rubble", 160, 0], ["barrel", -270, 100], ["signpost", 330, 120]]},
	"battlefield": {"clearing": 2.7, "props": [
		["broken_cart", 0, -60], ["palisade", -300, -120], ["palisade", 310, -140], ["skull_pile", -170, 30],
		["weapon_rack", 190, -50], ["rib_cage", 90, 60], ["arrows", -60, 40], ["arrows", 260, 50], ["broken_shield", -250, 90],
		["broken_sword", 0, 100], ["helmet", 160, 110], ["broken_wheel", 130, -10], ["bones", -110, 110], ["horned_skull", 330, 100],
		["dead_tree", -580, -50, 0.9], ["broken_sword", -380, 60], ["skull_pole", 470, 0]]},
	"boneyard": {"clearing": 2.3, "props": [
		["rib_cage", 0, -30, 1.7], ["skull_pile", -200, -40], ["skull_pile", 200, -60], ["dead_tree", -330, -90],
		["rib_cage", 220, 60, 1.2], ["horned_skull", -80, 60], ["bones", 90, 90], ["bones", -200, 70], ["skull_pole", 60, -140],
		["skull_pole", 370, -20], ["horned_skull", 330, 110], ["bones", 0, 140], ["dead_tree", 360, -150, 0.8]]},
	"spider_nest": {"clearing": 1.6, "props": [
		["dead_tree", 0, -110], ["spider_eggs", -110, 0, 1.2], ["spider_eggs", 110, 10], ["dead_tree", -270, -40, 0.85],
		["egg_nest", 10, 70], ["egg_cracked", -190, 70], ["spider_eggs", 210, 80, 0.8], ["bones", -80, 120], ["thorn_bush", 290, -20], ["rib_cage", 110, 130]]},
	"serpent_nest": {"clearing": 1.7, "fireflies": "#7dff4a", "props": [
		["egg_nest", 0, 0, 1.3], ["slime_eggs", -150, -20], ["slime_eggs", 150, -30], ["hollow_log", -70, -140],
		["egg_nest", 190, 70], ["egg_cracked", -110, 80], ["slime", 40, 110], ["egg_cracked", 90, 60, 0.8], ["thorn_bush", -300, 0], ["ferns", 300, -40], ["rib_cage", -210, 110]]},
	"lumber_camp": {"clearing": 2.3, "props": [
		["firewood", 60, -40, 1.2], ["firewood", 200, -80], ["tent", -350, -70], ["campfire", -130, 60, 0.8],
		["stump", 90, 100], ["hollow_log", -140, -50, 0.85], ["broken_cart", 380, 70], ["stump", -310, 90],
		["barrel", -240, -140]]},
	"traveler_camp": {"clearing": 1.8, "smoke": true, "props": [
		["campfire", 0, 20, 0.9], ["broken_cart", 220, -40], ["tent", -230, -70], ["signpost", 130, -120],
		["crates", 100, 80], ["grain_sack", -90, 90], ["barrel", 330, 40], ["hollow_log", -170, 60, 0.8], ["well", -30, -190]]},
	"pond": {"clearing": 1.2, "fireflies": "#c8e878", "props": [
		["pond", 0, 150, 1.15], ["leafy_tree", -330, -60], ["reeds", 260, 60], ["boulder", -310, 90, 0.7],
		["bush", 350, -10], ["flowers", -210, 190], ["flowers", 250, 170], ["leafy_tree", 210, -130, 0.9], ["grass_tuft", 330, 110],
		["reeds", -240, 20, 0.9], ["hollow_log", 0, -110, 0.9], ["grass_tuft", -380, 150]]},
	"overgrown_tower": {"clearing": 1.9, "props": [
		["ruined_tower", 0, -40], ["broken_wall", 290, 50], ["bush", -170, 0], ["rubble", 60, 70],
		["broken_corner", -330, -70], ["bush", 160, -80], ["cobblestones", -80, 80], ["ferns", -240, 90], ["fallen_pillar", 60, 150, 0.8],
		["grass_tuft", 170, 120], ["bush", 420, -20, 0.9], ["grass_tuft", -130, 140]]},
	"chapel": {"clearing": 2.4, "props": [
		["broken_corner", -200, -100, 1.35], ["altar", 0, 0], ["broken_wall", 230, -110, 1.1], ["candles", -110, 40],
		["candles", 110, 30], ["fallen_pillar", 260, 80, 0.9], ["statue", -20, -160], ["rubble", -260, 90], ["bush", -420, 0],
		["gravestones", 420, 10], ["cobblestones", 60, 110], ["grass_tuft", -90, 130], ["bush", 390, 120, 0.8]]},
	"gargoyle_court": {"clearing": 2.6, "props": [
		["gargoyle", -260, -70], ["gargoyle", 260, -70], ["archway", 0, -190, 1.2], ["brazier", -120, -10],
		["brazier", 120, -10], ["gargoyle", -400, 70, 0.9], ["gargoyle", 400, 70, 0.9], ["broken_wall", -600, -130], ["broken_corner", 610, -140],
		["cobblestones", 0, 60], ["rubble", -190, 110], ["bush", 250, 110, 0.8], ["grass_tuft", 60, 130]]},
	"cliffs": {"clearing": 0, "props": [
		["cliff_wide", 0, -40, 1.3], ["cliff_tall", -250, -110, 1.2], ["cliff_tall", 260, -120], ["boulder", -120, 60],
		["rocks", 200, 50, 1.2], ["pine_small", 380, -20], ["pine_small", -400, 0], ["bush", 60, 80], ["rubble", -270, 80], ["grass_tuft", 310, 100]]},
	"rock_field": {"clearing": 1.3, "props": [
		["cliff_wide", 0, -30], ["rocks", -230, -20, 1.3], ["rocks", 170, -60, 1.4], ["boulder", -80, 70],
		["rocks", 90, 70], ["rubble", -190, 90], ["cobblestones", 0, 120], ["thorn_bush", 270, 40], ["dead_tree", -290, -80, 0.8]]},

#	Other layouts of the same kinds of places
	"goblin_camp_2": {"clearing": 2.5, "smoke": true, "props": [
		["goblin_hut", 40, -180, 1.25], ["skull_pole", -150, -110, 1.15], ["skull_pole", 230, -90, 1.15], ["campfire", 40, 60],
		["goblin_hut", -380, 0, 0.8], ["goblin_hut", 420, 20, 0.8], ["cooking_pot", -130, 30], ["weapon_rack", 210, 60], ["skull_pile", -230, 100, 0.8],
		["crates", 330, 110], ["bones", -50, 130]]},
	"goblin_camp_3": {"clearing": 2.8, "smoke": true, "props": [
		["cooking_pot", 0, 0, 1.2], ["goblin_hut", -230, -160, 0.95], ["goblin_hut", 220, -170], ["goblin_hut", -430, 0, 0.9],
		["goblin_hut", 430, -10, 0.9], ["campfire", -170, 60, 0.9], ["firewood", 170, 50], ["rib_cage", 60, 100], ["skull_pole", 0, -190],
		["barrel", 300, 100], ["barrel", 340, 80]]},
	"mine_2": {"clearing": 2.3, "props": [
		["mine_entrance", 170, -120, 1.05], ["cliff_wide", -190, -190, 1.25], ["broken_cart", -40, -10, 0.85], ["campfire", -170, 90, 0.8],
		["tent", -420, 10], ["crates", 150, 60], ["firewood", -290, 120], ["rubble", 270, 70], ["rubble", 330, 40], ["barrel", 0, 110], ["cliff_tall", 400, -160, 0.8]]},
	"pond_2": {"clearing": 0.8, "fireflies": "#9fe8c8", "props": [
		["pond", 0, 90, 1.35], ["dead_tree", 270, -60, 0.9], ["boulder", -330, 40], ["reeds", -240, -40],
		["reeds", 290, 90], ["stump", -140, -100], ["ferns", 180, 170], ["boulder", 340, 40, 0.7], ["mushrooms_small", -300, 130], ["reeds", -60, -70, 0.9]]},
	"graveyard_2": {"clearing": 2.6, "props": [
		["statue", 0, -140, 1.2], ["gravestones", -240, -110], ["gravestones", 240, -110], ["fence", -390, -190],
		["fence", 390, -190], ["gravestones", -240, 10], ["gravestones", 240, 10], ["gravestones", -120, 90], ["gravestones", 120, 90], ["gravestones", -400, 70], ["gravestones", 400, 60],
		["candles", -50, -60], ["candles", 60, -60], ["thorn_bush", -540, -20]]},
	"boneyard_2": {"clearing": 2.2, "props": [
		["skull_pile", 0, -60, 1.5], ["rib_cage", -210, 0, 1.6], ["rib_cage", 230, -20, 1.4], ["skull_pole", -120, -160],
		["skull_pole", 130, -160], ["horned_skull", 0, 60, 1.3], ["bones", -110, 100], ["bones", 120, 90], ["thorn_bush", -370, -60], ["dead_tree", 390, -90]]},
	"battlefield_2": {"clearing": 2.5, "props": [
		["watchtower", -190, -160], ["palisade", 60, -170], ["palisade", 290, -110], ["skull_pile", 60, 0],
		["broken_cart", 320, 80], ["rib_cage", -120, 40], ["broken_shield", -10, 90], ["arrows", 180, 30], ["arrows", -270, 60],
		["helmet", 120, 120], ["broken_sword", -190, 120], ["skull_pole", -390, -20], ["dead_tree", 580, -60, 0.9]]},
	"hamlet_2": {"clearing": 2.6, "props": [
		["ruined_hut", -230, -160, 1.05], ["well", 190, -60], ["fence", 380, -150], ["haystack", -60, 40],
		["ruined_hut", 480, 0, 0.9], ["fence", -470, -60], ["crates", -330, 40], ["barrel", -280, 80], ["grain_sack", 40, 90],
		["leafy_tree", 60, -230], ["broken_wheel", 260, 90], ["flowers", -170, 120], ["bush", -500, 50]]},
	"farm_2": {"clearing": 2.3, "props": [
		["broken_cart", -210, -20], ["fence", -250, -170], ["fence", 30, -190], ["haystack", 60, -70, 1.1],
		["haystack", 200, -20], ["haystack", 90, 50, 0.9], ["ruined_hut", 390, -150], ["grain_sack", -90, 70], ["grain_sack", -40, 100],
		["autumn_tree", -440, -90], ["flowers", 270, 110], ["barrel", 310, 60]]},
	"outpost_2": {"clearing": 2.4, "props": [
		["watchtower", -250, -140], ["watchtower", 250, -150], ["palisade", 0, -170], ["brazier", -100, 0],
		["brazier", 100, 0], ["palisade", -450, -50], ["palisade", 450, -60], ["tent", 250, 90, 0.85], ["weapon_rack", -270, 60],
		["crates", 0, 100], ["arrows", -120, 120]]},
	"gargoyle_court_2": {"clearing": 2.3, "props": [
		["ruined_tower", 0, -170, 0.95], ["gargoyle", -250, -20, 1.1], ["gargoyle", 250, -20, 1.1], ["brazier", -120, 30],
		["brazier", 120, 30], ["broken_wall", -470, -150], ["broken_corner", 480, -160], ["fallen_pillar", 0, 175, 0.9], ["rubble", -140, 110],
		["cobblestones", 170, 110], ["ferns", -440, 100]]},
	"ruins_2": {"clearing": 2.4, "props": [
		["broken_corner", 0, -180, 1.4], ["broken_wall", -330, -40, 1.1], ["fallen_pillar", 210, -30], ["statue", -110, -50],
		["broken_corner", 380, -120], ["fallen_pillar", -110, 90, 0.9], ["rubble", 80, 60], ["cobblestones", 180, 100], ["bush", -400, 70],
		["grass_tuft", 0, 130], ["leafy_tree", 480, 20, 0.9]]},
}

# Places where people live or come by, with a lamp by the way
const LAMP_PLACES: Array[String] = ["hamlet", "farm", "mine", "outpost", "chapel", "graveyard", "lumber_camp", "traveler_camp", "raider_camp"]

# "trees" stand in woods, "bushes" under and around them,
# "details" are small things on open ground. "road" and "wall"
# are what lies on and along the road. Listed twice = twice as
# often. "woods" = how much of the land is wooded, 0 to 1.
# "plants" = color of bushes and moss in dry or dead land.
const THEMES: Dictionary = {
	"dark_forest": {
		"trees": ["pine_tall", "pine_tall", "pine_small", "dark_tree"], "bushes": ["ferns", "ferns", "bush", "stump", "hollow_log", "pine_small"],
		"details": ["grass_tuft", "grass_tuft", "mushrooms_small", "ferns"], "road": ["cobblestones", "puddle", "bones", "coins"], "wall": ["weeds", "mushrooms_small", "ivy", "ivy", "rubble"],
		"woods": 0.58, "tint": Color(0.72, 0.9, 0.84), "saturation": 0.6},
	"swamp": {
		"trees": ["dark_tree", "dark_tree", "dead_tree", "leafy_tree"], "bushes": ["reeds", "ferns", "bush", "hollow_log", "thorn_bush"],
		"details": ["grass_tuft", "grass_tuft", "reeds", "mushrooms_small", "weeds"], "road": ["slime", "puddle", "bones", "rib_cage"], "wall": ["slime_eggs", "egg_nest", "egg_cracked", "cobweb_spider", "ivy", "weeds"],
		"woods": 0.45, "tint": Color(0.74, 0.92, 0.62), "saturation": 0.65},
	"goblin_land": {
		"trees": ["autumn_tree", "dead_tree", "pine_small", "autumn_tree"], "bushes": ["thorn_bush", "stump", "rocks", "bush"],
		"details": ["weeds", "grass_tuft", "grass_tuft", "bones", "cobblestones"], "road": ["bones", "arrows", "broken_shield", "horned_skull", "broken_wheel"], "wall": ["banner", "crates", "barrel", "skull_pile", "weeds", "rubble"],
		"woods": 0.4, "tint": Color(1.0, 0.92, 0.72), "saturation": 0.75},
	"bone_land": {
		"trees": ["dead_tree", "dead_tree", "rocks", "dead_tree"], "bushes": ["thorn_bush", "rocks", "stump"],
		"details": ["bones", "weeds", "cobblestones", "horned_skull", "weeds"], "road": ["bones", "rib_cage", "horned_skull", "arrows"], "wall": ["skull_pile", "chains", "cobweb_spider", "rubble", "candles", "banner"],
		"woods": 0.3, "tint": Color(0.92, 0.86, 0.8), "saturation": 0.4, "plants": Color(1.0, 0.76, 0.8)},
	"graves": {
		"trees": ["pine_tall", "dead_tree", "dark_tree", "pine_tall"], "bushes": ["thorn_bush", "ferns", "bush"],
		"details": ["weeds", "grass_tuft", "grass_tuft", "cobblestones"], "road": ["bones", "cobblestones", "puddle", "helmet"], "wall": ["candles", "candles", "ivy", "cobweb_spider", "skull_pile", "weeds"],
		"woods": 0.4, "tint": Color(0.72, 0.84, 0.95), "saturation": 0.45},
	"old_road": {
		"trees": ["leafy_tree", "leafy_tree", "autumn_tree", "pine_small"], "bushes": ["bush", "bush", "ferns", "stump", "boulder", "hollow_log"],
		"details": ["grass_tuft", "grass_tuft", "flowers", "flowers", "mushrooms_small"], "road": ["broken_wheel", "grain_sack", "coins", "cobblestones", "puddle"], "wall": ["ivy", "ivy", "weeds", "barrel", "crates", "banner"],
		"woods": 0.48, "tint": Color(1.0, 1.0, 0.78), "saturation": 0.85},
	"rocky": {
		"trees": ["pine_small", "pine_small", "cliff_tall", "pine_tall", "rocks"], "bushes": ["rocks", "boulder", "bush", "rubble"],
		"details": ["cobblestones", "grass_tuft", "weeds", "grass_tuft"], "road": ["cobblestones", "coins", "broken_wheel", "bones"], "wall": ["rubble", "rubble", "crates", "barrel", "cobweb_spider", "chains"],
		"woods": 0.42, "tint": Color(0.9, 0.93, 0.92), "saturation": 0.5},
	"war": {
		"trees": ["dead_tree", "autumn_tree", "dead_tree", "stump"], "bushes": ["thorn_bush", "stump", "rocks", "bush"],
		"details": ["weeds", "grass_tuft", "arrows", "broken_sword", "cobblestones"], "road": ["arrows", "broken_shield", "broken_sword", "helmet", "bones"], "wall": ["banner", "banner", "skull_pile", "crates", "rubble", "chains"],
		"woods": 0.3, "tint": Color(1.0, 0.84, 0.7), "saturation": 0.55, "plants": Color(1.0, 0.76, 0.7)},
	"fallen_kingdom": {
		"trees": ["pine_tall", "leafy_tree", "pine_tall", "pine_small"], "bushes": ["bush", "ferns", "thorn_bush", "boulder"],
		"details": ["grass_tuft", "grass_tuft", "weeds", "cobblestones"], "road": ["cobblestones", "helmet", "coins", "broken_sword"], "wall": ["banner", "banner", "candles", "ivy", "rubble", "chains"],
		"woods": 0.4, "tint": Color(0.84, 0.95, 0.88), "saturation": 0.6},
}

# Each map: a theme, its own places and sometimes other trees or
# colors, so no two maps look the same. The first places get the
# best spots.
const CLASSIC_LOOK: Dictionary = {"theme": "old_road", "trees": ["leafy_tree", "autumn_tree", "leafy_tree"], "places": ["hamlet", "traveler_camp", "pond", "farm", "overgrown_tower", "outpost", "farm_2", "lumber_camp", "hamlet_2", "pond_2", "chapel", "ruins_2"]}
const MAP_LOOKS: Dictionary = {
	"Whispering Spiral": {"theme": "dark_forest", "places": ["mushroom_grove", "standing_stones", "witch_hut", "pond_2", "overgrown_tower", "mushroom_grove", "traveler_camp", "lumber_camp", "ruins_2", "pond"]},
	"Serpent's Coil": {"theme": "swamp", "places": ["serpent_nest", "pond", "spider_nest", "pond_2", "serpent_nest", "boneyard", "overgrown_tower", "mushroom_grove", "witch_hut", "ruins"]},
	"Goblin Switchbacks": {"theme": "goblin_land", "places": ["goblin_camp_3", "outpost", "goblin_camp", "boneyard", "lumber_camp", "goblin_camp_2", "raider_camp", "rock_field", "battlefield_2", "boneyard_2"]},
	"Bone Hook": {"theme": "bone_land", "places": ["boneyard_2", "crypt", "boneyard", "battlefield", "spider_nest", "rock_field", "graveyard_2", "ritual", "ruins_2"]},
	"Ogre's Maze": {"theme": "goblin_land", "places": ["goblin_camp_2", "cliffs", "boneyard_2", "goblin_camp", "mine_2", "rock_field", "outpost_2", "pond_2", "goblin_camp_3", "lumber_camp"],
		"trees": ["pine_small", "dead_tree", "pine_tall", "leafy_tree"], "bushes": ["rocks", "bush", "stump", "boulder"], "woods": 0.46, "tint": Color(0.86, 0.94, 0.7), "saturation": 0.6},
	"Crooked Stair": {"theme": "old_road", "places": ["farm_2", "pond", "hamlet", "traveler_camp", "farm", "hamlet_2", "lumber_camp", "chapel", "overgrown_tower", "outpost", "pond_2", "ruins_2", "standing_stones", "cliffs"],
		"trees": ["leafy_tree", "leafy_tree", "pine_small", "leafy_tree", "autumn_tree"], "woods": 0.36},
	"Demon's Fork": {"theme": "bone_land", "places": ["ritual", "standing_stones", "crypt", "gargoyle_court_2", "battlefield_2", "boneyard_2", "spider_nest", "battlefield", "rock_field", "boneyard"],
		"trees": ["dead_tree", "dark_tree", "dead_tree", "rocks"], "tint": Color(1.05, 0.72, 0.64), "saturation": 0.5},
	"Graveyard Loop": {"theme": "graves", "places": ["graveyard", "chapel", "graveyard_2", "crypt", "ritual", "overgrown_tower", "ruins_2", "gargoyle_court_2", "ruins"]},
	"The Winding Pass": {"theme": "old_road", "places": ["pond", "traveler_camp", "cliffs", "farm", "overgrown_tower", "lumber_camp", "hamlet_2", "ruins", "pond_2", "farm_2"],
		"trees": ["pine_tall", "leafy_tree", "pine_small", "leafy_tree"], "bushes": ["bush", "ferns", "boulder", "flowers", "hollow_log"], "tint": Color(0.84, 1.0, 0.74), "saturation": 0.8},
	"Kobold Tunnels": {"theme": "rocky", "places": ["mine", "crystal_field", "mine_2", "cliffs", "outpost", "traveler_camp", "rock_field", "lumber_camp", "pond_2"]},
	"Gargoyle Cliffs": {"theme": "fallen_kingdom", "places": ["gargoyle_court", "chapel", "gargoyle_court_2", "cliffs", "temple", "overgrown_tower", "crypt", "ruins_2", "graveyard_2", "standing_stones", "ruins", "traveler_camp", "outpost_2"]},
	"Broken Bridge": {"theme": "war", "places": ["battlefield", "raider_camp", "hamlet", "outpost_2", "battlefield_2", "traveler_camp", "overgrown_tower", "goblin_camp", "farm_2", "boneyard"]},
	"Witch's Hollow": {"theme": "swamp", "places": ["witch_hut", "mushroom_grove", "standing_stones", "pond_2", "ritual", "witch_hut", "spider_nest", "graveyard", "serpent_nest", "overgrown_tower"],
		"trees": ["dark_tree", "pine_tall", "dark_tree", "dead_tree"], "tint": Color(0.76, 0.78, 0.94), "saturation": 0.5, "woods": 0.52},
	"The Narrow Way": {"theme": "rocky", "places": ["cliffs", "pond", "crystal_field", "mine_2", "outpost_2", "rock_field", "cliffs", "lumber_camp", "overgrown_tower", "pond_2", "traveler_camp"],
		"trees": ["pine_tall", "pine_tall", "pine_small", "cliff_tall", "pine_tall"], "woods": 0.56, "tint": Color(0.76, 0.92, 1.0), "saturation": 0.5},
	"Last Stand": {"theme": "war", "places": ["outpost_2", "battlefield_2", "raider_camp", "boneyard_2", "battlefield", "ruins_2", "graveyard_2", "chapel", "overgrown_tower", "hamlet"],
		"trees": ["dead_tree", "stump", "dead_tree", "dead_tree"], "tint": Color(0.86, 0.83, 0.84), "saturation": 0.3},
	"Throne of Ruin": {"theme": "fallen_kingdom", "places": ["temple", "ruins", "pond", "gargoyle_court_2", "chapel", "ruins_2", "graveyard", "overgrown_tower", "farm", "outpost_2"],
		"trees": ["leafy_tree", "autumn_tree", "leafy_tree", "pine_tall"], "tint": Color(1.0, 0.98, 0.76), "saturation": 0.75, "woods": 0.46},
}


# The look of the map being played: its theme with the map's own
# changes
static func get_theme() -> Dictionary:
	var look: Dictionary = CLASSIC_LOOK
	if Globals.uses_ladder_map():
		var map_name: String = MapLadder.get_display_name(clampi(Globals.get_map_index(), 0, MapLadder.get_count() - 1))
		look = MAP_LOOKS.get(map_name, CLASSIC_LOOK)
	var theme: Dictionary = THEMES[look["theme"]].duplicate()
	theme.merge(look, true)

	return theme


# "goblin_camp_2" is a goblin_camp
static func get_kind(place_name: String) -> String:
	return place_name.trim_suffix("_2").trim_suffix("_3")
