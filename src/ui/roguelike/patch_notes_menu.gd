class_name PatchNotesMenu extends PanelContainer


# What changed in each update, newest first. Opened with the
# Patch notes button in the bottom left corner of the title
# screen.
#
# NOTE: UI is created programmatically in _ready(). To add an
# update, put a new entry at the top of NOTES: the version, a
# short title saying what it is about (no dates) and a list of
# short lines. Versions are major.minor.patch: a big feature
# bumps the middle number, smaller updates the last one. The
# game's current version is application/config/version in
# project.godot (bump it with the toolkit's export.py --bump);
# the top entry here should use the same version.

signal close_pressed()

const PANEL_SIZE: Vector2 = Vector2(1100, 600)
const TITLE_COLOR: Color = Color.GOLD
const VERSION_COLOR: Color = Color.WHITE

const NOTES: Array = [
	["1.9.0", "Living maps", [
		"Every map has its own land around the road: forests, camps, farms, graveyards, mines, ruins and more",
		"The paving by the road fades softly into nature",
		"Trees and the like turn see-through while you place a tower, and make way where you build",
		"The map picker shows real pictures of the maps, with the way in and the portal",
	]],
	["1.8.0", "New monsters", [
		"Seven new monsters, one for each kind of wave, each with its own way of moving and dying",
		"Flying monsters crash to the ground when they die",
		"New icons for them in the wave list",
		"New blood, explosion and fire effects",
	]],
	["1.7.0", "Sound", [
		"The game has sound: building, items, gold, waves, bosses, boons, the merchant, winning and losing",
		"Towers can be heard when they shoot, hit and kill, with deeper sounds for critical hits",
		"Settings: a sound volume, and everything fits on one page",
	]],
	["1.6.0", "Clearer and smoother", [
		"Boons, the merchant and relics are part of every run",
		"The Encyclopedia opens right away",
		"Bigger boon and merchant cards that light up under the mouse, and the merchant waits until you have chosen your boon",
		"The selected tower shows its stats with names, and Stat Details greys out everything that is at its default",
		"Settings: interface size, camera speed and a list of all controls. Changes apply right away",
		"The tutorial also covers boons and the merchant",
		"Easier to read messages, bigger speed buttons, and the Elements button glows while you have many unspent tomes",
		"Esc and right click go back in the main menu, and quitting a run asks if you want to save it",
		"The LAN menu remembers the last address and explains how to join",
	]],
	["1.5.3", "Easier to read event log", [
		"Every event log line is its own dark row with an edge in the item's rarity color",
		"Bigger text and icons with a dark outline, and every line fits on one line",
	]],
	["1.5.2", "Event log and credits", [
		"Event log in the bottom right corner: the last 5 item drops and towers that reach level 25. Common and uncommon oils are left out, they drop too often",
		"Give an item to the selected tower by clicking it or dropping it on the tower's icon at the bottom, easier than hitting the tower on the map",
		"The credits name the makers of YouTD 2 and YouTD and show the full licenses",
	]],
	["1.5.1", "Item stash", [
		"New items go after your last item instead of into a gap between old ones",
		"New items have a NEW badge until you hover them or put them on a tower",
		"Softer rarity glow on items",
		"The creep info panel shows all stats in three columns instead of cutting some off",
		"Creep art packed tighter: a smaller game and less graphics memory",
	]],
	["1.5.0", "New creeps", [
		"New creep art in a darker, more realistic style: mass, normal, champion, boss and both challenge creeps",
		"Smooth 8-frame walk cycles and real death animations, creeps fall where they die",
		"Creep shadows sit right under their feet",
		"Mass creeps are bright green so they are easy to spot",
		"Creep icons show the new creeps",
	]],
	["1.4.5", "Quality of life", [
		"Tutorial on the main menu: a guided Random with upgrades run of 8 waves that shows you elements, rolling and building towers, waves, armor, items and upgrades step by step",
		"Save run in the game menu, and Continue run on the main menu with an overview of your run. A wave in progress starts again when you continue",
		"Starting a new run while you have a saved one asks first, since it replaces the save",
		"Hotkeys on the buttons: (N)ext wave, and E, T and I in the corners of the Elements, Towers and Items buttons",
		"E opens the Elements menu",
		"Hold Shift when you build a tower to keep it on the cursor and build another one",
		"Restart run and Quit to menu ask \"are you sure?\" first, so a run can't end by accident",
		"The Boons button shows all your boons side by side, your relics and ascended towers when no boon is waiting",
		"Under the Boons button: how many waves until the next boon and the next merchant visit",
		"Damage numbers can be turned off in the settings",
		"Run stats on the victory and defeat screen: time, damage, kills, gold, best towers, biggest hit and the waves where you lost lives",
		"The tower's Auto tab is now called Autooil",
	]],
	["1.4.4", "Camera and stash", [
		"Patch notes button on the title screen",
		"Intro when a run starts: the camera follows the creep path, then goes to your spot. Click twice to skip it",
		"Action button under the zoom buttons (or F) jumps to where your towers are shooting",
		"Tower and item tooltips show on top of the victory and defeat screen, which now fits its text",
		"The item stash grows and shrinks with your items instead of always showing 6 rows",
		"Rarity filter gems only show for rarities that are in your stash",
		"Numbers and ability names in tooltips are bold",
		"Percentages without a needless decimal: 25%, not 25.0%",
		"Challenge creeps walk properly, with both legs moving",
	]],
	["1.4.3", "Balance and challenge creeps", [
		"Three balance rounds for towers, based on a damage benchmark",
		"Ability tooltips show what the ability scales with",
		"Challenge creeps (mass and boss) have their own art and icons",
		"Boon choices are centered on the screen",
	]],
	["1.4.2", "Ascension stars and Play again", [
		"Play again right after a run",
		"Menu button in the top bar",
		"Ascending keeps the tower's experience",
		"Ascensions show as red stars on the level circle, 5 of them become a gold star",
		"Hybrid towers spread their attacks further as Attunement builds up",
		"Star Reliquary: faster, more stars, attack and spell damage aura",
		"Piñata: clearer text and a message when it triggers",
		"Flying orc creeps show the flying creep icon",
		"The Paragon menu says how points are earned",
	]],
	["1.4.1", "Hybrid level bonuses", [
		"Ascend is a glowing star next to the level circle",
		"Every hybrid tower gets stronger with levels and Attunement, shown as Level Bonus in its tooltips",
		"Infinite runs are always on Medium difficulty",
		"Thunderbird Nest: stronger, with stacking poison",
		"Training Manual has its own icon",
	]],
	["1.4.0", "Ascension and new workers", [
		"Ascension: a tower at max level can go back to level 1 for a permanent bonus",
		"12 new workers for Roguelike mode, each with an upside and a downside",
		"Infinite mode gives unlocks every 40 waves after wave 160",
		"Art for all hybrid towers, and a balance pass",
		"Every ability has its own icon",
		"Clicking tall towers works on the whole tower",
	]],
	["1.3.0", "Hybrid towers", [
		"42 hybrid (two-element) towers: a purple and a unique tower for each of the 21 element pairs",
		"Auto dropdown under the zoom buttons sends the next wave by itself after 1-15 seconds",
		"New element icons",
		"New Hell Bat art",
	]],
	["1.2.1", "Relics", [
		"Relics: 9 boon items that change how a tower works",
		"Range circles grow with range boons and relics",
		"The victory screen shows your unlocks as icons, new maps too",
		"Build together maps can be played in singleplayer",
		"No boon after the last wave",
	]],
	["1.2.0", "Roguelike mode and co-op", [
		"Roguelike mode: pick 1 of 3 boons after every boss wave (Common to Legendary, some cursed, some co-op)",
		"The merchant comes every 24 waves",
		"Co-op Play together options: Share towers, Share items and Build together",
		"Build together: 16 maps to unlock, with a map picker",
		"The LAN lobby has all settings on one page",
		"Losing lives flashes the screen edges red",
		"Worker picker: click a worker to see it, Select to pick it",
	]],
	["1.1.0", "New unique towers", [
		"12 new unique tower families",
		"Only your newest workers unlock more workers",
		"Zoom buttons 1-5 on the left",
		"Hover the worker portrait in the top bar to see its abilities",
		"Stronger Thornwarden",
	]],
	["1.0.2", "Loading screen and performance", [
		"Loading screen, faster startup and new title art",
		"Esc opens the menu, Space closes windows, Restart run in the menu",
		"No more freezes late game with huge damage and multicrit, and a Graphics setting",
		"Rarity gems and frames, Tab status menu, range and aura outlines",
		"New icons, interface art and font",
	]],
	["1.0.1", "New art", [
		"New animated art for every tower: they turn to face their target and attack",
		"Every tower shoots its own projectile",
		"A painted map with props, torches and camps",
		"New creep art",
		"Autooil buttons in the tower's Auto tab instead of a chat command",
		"Edge scrolling in fullscreen, drag the map with left click, zoom further in and out",
		"Tooltips show right away",
	]],
	["1.0.0", "The roguelike", [
		"Start with only 1 unique tower per element and 1 worker, and unlock more towers, workers and game lengths by winning runs",
		"Profiles, workers, and game lengths 80, 120, 240, 360 and Infinite",
		"Paragon points and permanent bonuses",
		"Scoreboard for Infinite runs",
		"Drag and drop items, drag towers onto the map to build them",
		"New top bar",
		"Victory and defeat screens",
	]],
]


#########################
###     Built-in      ###
#########################

func _ready():
	theme_type_variation = &"MainPanelContainer"

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	add_child(vbox)

	var title: Label = Label.new()
	title.text = "Patch notes"
	title.theme_type_variation = &"LabelLarge"
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.scroll_active = true
	label.custom_minimum_size = PANEL_SIZE
	label.text = get_text()
	vbox.add_child(label)

	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE_BUTTON")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(func(): close_pressed.emit())
	vbox.add_child(close_button)


#########################
###       Public      ###
#########################

static func get_current_version() -> String:
	return Config.build_version()


static func get_text() -> String:
	var text: String = ""
	for entry in NOTES:
		text += "[b][color=%s]%s[/color]  [color=%s]%s[/color][/b]\n" % [VERSION_COLOR.to_html(), entry[0], TITLE_COLOR.to_html(), entry[1]]
#		NOTE: a list, so long lines wrap under their text, not
#		under the bullet
		text += "[ul]%s[/ul]\n" % "\n".join(entry[2])
		text += " \n"

	return text.trim_suffix(" \n")
