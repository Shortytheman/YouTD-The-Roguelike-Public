class_name RunEndPanel extends PanelContainer


# Shown in game when the local player's run ends, either as
# a victory (with the unlocked rewards) or as a defeat (with
# a summary of the run).
#
# If a banner image exists for the result, it is shown as the
# title, otherwise the title is text. See BANNER_PATHS.
#
# NOTE: UI is created programmatically. The panel has a fixed
# size and text scrolls inside it.

# The camera ignores zoom and drag while a panel is in this group
const GROUP: String = "run_end_panel"
# The panel grows with its content from PANEL_MIN_SIZE up to
# the screen height minus SCREEN_MARGIN. Only past that does
# the text scroll.
const PANEL_MIN_SIZE: Vector2 = Vector2(780, 480)
const SCREEN_MARGIN: float = 60
# Over the HUD buttons (z_index 1-2), under the HUD tooltips
# (ButtonTooltip.Z_INDEX)
const Z_INDEX: int = 10
# The game behind the panel, see GameScene._show_run_end_panel()
const DIMMER_COLOR: Color = Color(0, 0, 0, 0.55)
const ICON_SIZE: Vector2 = Vector2(72, 72)
const BANNER_SIZE: Vector2 = Vector2(640, 160)

enum Result {
	VICTORY,
	DEFEAT,
	INFINITE_OVER,
}

const BANNER_PATHS: Dictionary = {
	Result.VICTORY: "res://art/hud/banner_victory.png",
	Result.DEFEAT: "res://art/hud/banner_defeat.png",
	Result.INFINITE_OVER: "res://art/hud/banner_defeat.png",
}

const TITLES: Dictionary = {
	Result.VICTORY: "Victory!",
	Result.DEFEAT: "Defeat",
	Result.INFINITE_OVER: "Run over",
}

const TITLE_COLORS: Dictionary = {
	Result.VICTORY: Color.GOLD,
	Result.DEFEAT: Color(0.9, 0.3, 0.25),
	Result.INFINITE_OVER: Color(0.6, 0.8, 1.0),
}

var _icon_title: Label
# NOTE: wraps, long infinite runs can unlock many things
var _icon_row: HFlowContainer
var _text_label: RichTextLabel
var _play_again_button: Button = null
# The "Run stats" button switches the text between the summary
# and the stats, see add_run_stats()
var _stats_button: Button
var _summary_text: String = ""
var _stats_text: String = ""
const TOP_TOWER_COUNT: int = 5
const WORST_WAVE_COUNT: int = 5


#########################
###       Public      ###
#########################

# summary is the result of RoguelikeRewards.grant_for_win()
static func make_victory(summary: Dictionary) -> RunEndPanel:
	var panel: RunEndPanel = RunEndPanel.new()
	panel._build(Result.VICTORY)

	for family_id in summary["main_towers"] + summary["random_towers"]:
		panel._add_icon(TowerProperties.get_icon(family_id), _get_tower_tooltip(family_id, "New tower"))

	for family_id in summary.get("hybrids", []):
		panel._add_icon(TowerProperties.get_icon(family_id), "[color=GOLD]New hybrid tower:[/color] %s (%s)" % [TowerProperties.get_display_name(family_id), HybridTowers.get_elements_colored_string(family_id)])

	for builder_id in summary["heroes"]:
		panel._add_icon(load(BuilderProperties.get_icon_path(builder_id)), _get_builder_tooltip(builder_id, "New worker"))

#	A newly unlocked map, as its picture (wider than the icons)
	var new_map: int = summary.get("new_map", -1)
	if new_map != -1:
		panel._add_icon(MapPreview.get_texture(new_map), "[color=GOLD]New map:[/color] %s" % MapLadder.get_display_name(new_map))
		panel._icon_row.get_child(-1).custom_minimum_size = Vector2(ICON_SIZE.y * 1.8, ICON_SIZE.y)

	if panel._icon_row.get_child_count() > 0:
		panel._set_icon_title("Unlocked")

	panel._text_label.text = RoguelikeRewards.summary_to_text(summary, false)

	return panel


# info is the result of RoguelikeRewards.get_defeat_info()
static func make_defeat(info: Dictionary) -> RunEndPanel:
	var is_infinite: bool = info["wave_count"] == Constants.WAVE_COUNT_INFINITE
	var result: Result = Result.INFINITE_OVER if is_infinite else Result.DEFEAT

	var panel: RunEndPanel = RunEndPanel.new()
	panel._build(result)

	var builder_id: int = info["builder_id"]
	panel._add_icon(load(BuilderProperties.get_icon_path(builder_id)), _get_builder_tooltip(builder_id, "Your worker"))

	var top_tower_id: int = info["top_tower_id"]
	if top_tower_id != 0:
		panel._add_icon(TowerProperties.get_icon(top_tower_id), _get_tower_tooltip(top_tower_id, "Best tower"))

	panel._set_icon_title("Your run")

#	Infinite mode milestones reached in this run
	var endless_list: Array = info.get("endless_summaries", [])
	for summary in endless_list:
		for family_id in summary["main_towers"] + summary["random_towers"] + summary.get("hybrids", []):
			panel._add_icon(TowerProperties.get_icon(family_id), _get_tower_tooltip(family_id, "Unlocked at wave %d" % summary["endless_wave"]))
		for hero_id in summary["heroes"]:
			panel._add_icon(load(BuilderProperties.get_icon_path(hero_id)), _get_builder_tooltip(hero_id, "Unlocked at wave %d" % summary["endless_wave"]))
	if !endless_list.is_empty():
		panel._set_icon_title("Your run and its unlocks")

	panel._text_label.text = RoguelikeRewards.defeat_info_to_text(info)
	if !endless_list.is_empty():
		var waves: Array = endless_list.map(func(summary: Dictionary) -> String: return str(summary["endless_wave"]))
		panel._text_label.text += "\n \n[color=GOLD]Endless milestones reached:[/color] waves %s" % ", ".join(waves)

	return panel


# Adds the "Run stats" button, which shows how the run went:
# time, damage, gold, the best towers, the biggest hit and the
# waves where lives were lost
func add_run_stats(player: Player):
	_stats_text = get_run_stats_text(player)
	_stats_button.show()


static func get_run_stats_text(player: Player) -> String:
	var team: Team = player.get_team()
	var text: String = ""

	var seconds: int = floori(Utils.get_time())
	var time_string: String = "%d:%02d:%02d" % [seconds / 3600, (seconds / 60) % 60, seconds % 60]

	var towers: Array[Tower] = []
	for tower in Utils.get_tower_list():
		if tower.get_player() == player:
			towers.append(tower)
	towers.sort_custom(func(a: Tower, b: Tower) -> bool: return a.get_total_damage() > b.get_total_damage())

	var biggest_hit: float = 0
	var biggest_hit_tower: String = ""
	var kills: int = 0
	for tower in towers:
		kills += tower.get_kills()
		if tower.get_best_hit() > biggest_hit:
			biggest_hit = tower.get_best_hit()
			biggest_hit_tower = tower.get_display_name()

	var leaks: Dictionary = team.get_leaks()
	var lives_lost: float = 0
	for level in leaks:
		lives_lost += leaks[level]["lives"]

	text += "[table=2]"
	var rows: Array = [
		["Time played", time_string],
		["Waves", "%d of %s" % [team.get_level(), "Infinite" if Globals.game_is_neverending() else str(Globals.get_wave_count())]],
		["Score", TowerDetails.int_format(floorf(player.get_score()))],
		["Total damage", TowerDetails.int_format(floorf(player.get_total_damage()))],
		["Kills", TowerDetails.int_format(kills)],
		["Gold farmed", TowerDetails.int_format(floorf(player.get_gold_farmed()))],
		["Towers built", str(towers.size())],
		["Lives lost", "%s%%" % Utils.format_float_trimmed(lives_lost, 1)],
	]
	if biggest_hit > 0:
		rows.append(["Biggest hit", "%s (%s)" % [TowerDetails.int_format(floorf(biggest_hit)), biggest_hit_tower]])
	if player.get_roguelike() != null && Globals.get_roguelike_mode():
		rows.append(["Boons taken", str(player.get_roguelike().get_boon_list().size())])
	for row in rows:
		text += "[cell][color=GRAY]%s[/color]   [/cell][cell]%s[/cell]" % row
	text += "[/table]\n \n"

	if !towers.is_empty():
		text += "[color=GOLD]Best towers[/color]\n[table=4]"
		text += "[cell][color=GRAY]Tower[/color]   [/cell][cell][color=GRAY]Damage[/color]   [/cell][cell][color=GRAY]Kills[/color]   [/cell][cell][color=GRAY]Best hit[/color][/cell]"
		for tower in towers.slice(0, TOP_TOWER_COUNT):
			text += "[cell]%s   [/cell][cell]%s   [/cell][cell]%d   [/cell][cell]%s[/cell]" % [tower.get_display_name(), TowerDetails.int_format(floorf(tower.get_total_damage())), tower.get_kills(), TowerDetails.int_format(floorf(tower.get_best_hit()))]
		text += "[/table]\n \n"

	text += "[color=GOLD]Where lives were lost[/color]\n"
	if leaks.is_empty():
		text += "Nowhere, no creep reached the portal!"
	else:
		var levels: Array = leaks.keys()
		levels.sort_custom(func(a: int, b: int) -> bool: return leaks[a]["lives"] > leaks[b]["lives"])
		var lines: Array[String] = []
		for level in levels.slice(0, WORST_WAVE_COUNT):
			var creeps: Dictionary = leaks[level]["creeps"]
			var creep_parts: Array = creeps.keys().map(func(size_name: String) -> String: return "%d %s" % [creeps[size_name], size_name])
			lines.append("Wave %d: [color=RED]-%s%%[/color] (%s)" % [level, Utils.format_float_trimmed(leaks[level]["lives"], 1), ", ".join(creep_parts)])
		text += "\n".join(lines)

	return text


#########################
###      Private      ###
#########################

func _on_stats_button_pressed():
	var showing_stats: bool = _stats_button.text != "Run stats"
	if showing_stats:
		_text_label.text = _summary_text
		_stats_button.text = "Run stats"
	else:
		_summary_text = _text_label.text
		_text_label.text = _stats_text
		_stats_button.text = "Summary"


func _build(result: Result):
	theme = preload("res://resources/theme/wc3_theme.tres")
	theme_type_variation = &"MainPanelContainer"
	custom_minimum_size = PANEL_MIN_SIZE
	z_index = Z_INDEX
	mouse_filter = Control.MOUSE_FILTER_STOP

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	add_child(vbox)

	var banner_path: String = BANNER_PATHS[result]
	if ResourceLoader.exists(banner_path):
		var banner: TextureRect = TextureRect.new()
		banner.texture = load(banner_path)
		banner.custom_minimum_size = BANNER_SIZE
		banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		vbox.add_child(banner)
	else:
		var title: Label = Label.new()
		title.text = TITLES[result]
		title.theme_type_variation = &"LabelLarge"
		title.add_theme_color_override("font_color", TITLE_COLORS[result])
		title.add_theme_font_size_override("font_size", 56)
		title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		vbox.add_child(title)

#	Says what the icons are, see _set_icon_title()
	_icon_title = Label.new()
	_icon_title.add_theme_color_override("font_color", Color.GOLD)
	_icon_title.add_theme_font_size_override("font_size", 22)
	_icon_title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_icon_title.hide()
	vbox.add_child(_icon_title)

	_icon_row = HFlowContainer.new()
	_icon_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_icon_row.custom_minimum_size = Vector2(0, ICON_SIZE.y)
	_icon_row.add_theme_constant_override("h_separation", 10)
	_icon_row.add_theme_constant_override("v_separation", 10)
	vbox.add_child(_icon_row)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
#	Fits its text, see _fit_to_screen()
	_text_label.fit_content = true
	_text_label.scroll_active = false
	_text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(_text_label)

	var button_row: HBoxContainer = HBoxContainer.new()
	button_row.alignment = BoxContainer.ALIGNMENT_END
	button_row.add_theme_constant_override("separation", 10)
	vbox.add_child(button_row)

	_stats_button = Button.new()
	_stats_button.text = "Run stats"
	_stats_button.focus_mode = Control.FOCUS_NONE
	_stats_button.hide()
	_stats_button.pressed.connect(_on_stats_button_pressed)
	button_row.add_child(_stats_button)
#	Pushes the other buttons to the right
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button_row.add_child(spacer)

	var close_button: Button = Button.new()
	close_button.text = "Keep watching"
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.pressed.connect(queue_free)
	button_row.add_child(close_button)

	var title_button: Button = Button.new()
	title_button.text = "Return to menu"
	title_button.focus_mode = Control.FOCUS_NONE
	title_button.pressed.connect(func(): EventBus.player_requested_quit_to_title.emit())
	button_row.add_child(title_button)

#	A new run with the same settings, like Restart run in the
#	game menu. Single player only, like that one.
	if Globals.get_player_mode() == PlayerMode.enm.SINGLEPLAYER:
		var again_button: Button = Button.new()
		again_button.text = "Play again"
		again_button.focus_mode = Control.FOCUS_NONE
		again_button.pressed.connect(func(): EventBus.player_requested_restart_run.emit())
		button_row.add_child(again_button)
		_play_again_button = again_button


func _ready():
	add_to_group(GROUP)
	resized.connect(_center_on_screen)
	get_viewport().size_changed.connect(_center_on_screen)
	_center_on_screen.call_deferred()


# NOTE: anchors can't center the panel reliably because its
# parent is a CanvasLayer and the panel's size is only known
# after layout, so position it explicitly
func _center_on_screen():
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	var screen_size: Vector2 = get_viewport().get_visible_rect().size
	_fit_to_screen(screen_size)
	position = ((screen_size - size) / 2).round()


# Only when the panel would be taller than the screen (a very
# long infinite run) does the text get a fixed height and a
# scrollbar
func _fit_to_screen(screen_size: Vector2):
	var max_height: float = screen_size.y - SCREEN_MARGIN
	if !_text_label.fit_content || size.y <= max_height:
		return

	var text_height: float = _text_label.size.y - (size.y - max_height)
	_text_label.fit_content = false
	_text_label.scroll_active = true
	_text_label.custom_minimum_size = Vector2(0, maxf(80, text_height))
	size = Vector2(size.x, 0)


func _set_icon_title(text: String):
	_icon_title.text = text
	_icon_title.show()


static func _get_builder_tooltip(builder_id: int, heading: String) -> String:
	return "[color=GOLD]%s[/color]\n[b]%s[/b]\n%s" % [heading, BuilderProperties.get_display_name(builder_id), BuilderProperties.get_description(builder_id)]


static func _get_tower_tooltip(family_id: int, heading: String) -> String:
	return "[color=GOLD]%s:[/color] %s (%s)" % [heading, TowerProperties.get_display_name(family_id), Element.convert_to_colored_string(TowerProperties.get_element(family_id))]


func _add_icon(texture: Texture2D, tooltip: String):
	var icon_rect: RichTooltipIcon = RichTooltipIcon.new()
	icon_rect.texture = texture
	icon_rect.custom_minimum_size = ICON_SIZE
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.tooltip_text = tooltip
	_icon_row.add_child(icon_rect)


# An icon whose hover tooltip is rich text (colored element
# names, worker descriptions)
class RichTooltipIcon extends TextureRect:
	const TOOLTIP_WIDTH: float = 380
	const LONG_TEXT: int = 60


	func _make_custom_tooltip(for_text: String) -> Object:
		var label: RichTextLabel = RichTextLabel.new()
		label.bbcode_enabled = true
		label.fit_content = true
#		Short tooltips (tower and map names) fit their text,
#		long ones (worker descriptions) wrap
		label.text = for_text
		if label.get_parsed_text().length() > LONG_TEXT:
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size = Vector2(TOOLTIP_WIDTH, 0)
		else:
			var font: Font = label.get_theme_font("normal_font")
			var font_size: int = label.get_theme_font_size("normal_font_size")
			var widest: float = 0
			for line in label.get_parsed_text().split("\n"):
				widest = maxf(widest, font.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x)
			label.custom_minimum_size = Vector2(ceilf(widest) + 4, 0)

#		On a solid background so the panel behind doesn't show
#		through the theme's see-through tooltip
		var background: StyleBoxFlat = StyleBoxFlat.new()
		background.bg_color = Color(0.06, 0.07, 0.1)
		background.border_color = Color(0.75, 0.6, 0.3)
		background.set_border_width_all(1)
		background.set_corner_radius_all(3)
		background.set_content_margin_all(8)
		var box: PanelContainer = PanelContainer.new()
		box.add_theme_stylebox_override("panel", background)
		box.add_child(label)

		return box
