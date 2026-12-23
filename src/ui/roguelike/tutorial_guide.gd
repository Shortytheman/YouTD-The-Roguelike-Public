class_name TutorialGuide extends Control


# The tutorial: a guided run of 8 waves and a boon, started with the
# Tutorial button on the title screen. A box at the top tells
# the player what to do and a gold frame points at the button
# for it. A step ends when the player has done it (or with Next
# for steps that only explain), then the next one shows. The
# tutorial can't be lost and doesn't count for unlocks, see
# Globals.is_tutorial().
#
# NOTE: UI is created programmatically.

const BOX_WIDTH: float = 760
const BOX_TOP: float = 130
const FRAME_COLOR: Color = Color.GOLD
const FRAME_MARGIN: float = 6
const LAST_WAVE: int = 8
# Lives never go below this in the tutorial
const MIN_LIVES: float = 25

# The tutorial plays Random with upgrades, the mode most people
# play, see TitleScreen._start_tutorial()
const GAME_MODE: GameMode.enm = GameMode.enm.RANDOM_WITH_UPGRADES
# The items step moves on by itself after this wave, in case no
# item has dropped yet
const ITEM_STEP_LAST_WAVE: int = 5

enum Wait {
	NEXT,
	RESEARCH,
	ROLL,
	BUILD,
	START,
	WAVE_FINISHED,
	ITEM_ON_TOWER,
	BOON,
}

# [title, text, what ends the step, wave for WAVE_FINISHED,
# what to point at]
var _steps: Array = [
	["Welcome!", "Creeps walk along the road to your portal. Every creep that gets through costs lives. Build towers next to the road to stop them.\n \nThis tutorial takes about 5 minutes and 8 waves.", Wait.NEXT, 0, ""],
	["Elements", "You don't pick your towers here: you get random towers of the elements you research. Open the [color=GOLD]Elements[/color] menu (or press [color=GOLD]E[/color]) and research any element. It costs knowledge tomes, the blue books at the top.", Wait.RESEARCH, 0, "elements"],
	["Roll your towers", "Now press [color=GOLD]Roll towers[/color], the dice at the start of the Elements menu, to get your starting towers. Don't like them? You can roll again a few times, until you build your first tower.", Wait.ROLL, 0, "roll"],
	["Build a tower", "Open your [color=GOLD]Towers[/color] (or press [color=GOLD]T[/color]) and drag a tower onto the stone floor next to the road. Hover a tower to see what it does.\n \nTip: hold [color=GOLD]Shift[/color] while you build to place another one of the same.", Wait.BUILD, 0, "towers"],
	["Send the first wave", "Press [color=GOLD]Start game[/color] (or [color=GOLD]N[/color]) to send the first wave. You can also wait, it starts by itself after a while.", Wait.START, 0, "start"],
	["Waves and armor", "The [color=GOLD]Wave[/color] panel shows the next waves: how many creeps, their race, their [color=GOLD]armor[/color] and specials.\n \nEvery tower has an attack type, and each attack type deals more damage to some armor types and less to others. Hover the attack type in a tower's tooltip to see which.", Wait.NEXT, 0, "wave"],
	["Wave 1", "Let your towers handle the first wave. Use the zoom buttons on the left, or press [color=GOLD]F[/color] to jump to where your towers are shooting.", Wait.WAVE_FINISHED, 1, "action"],
	["New towers every wave", "After each wave you get new random towers of your elements, look in your [color=GOLD]Towers[/color]. You also get gold, knowledge tomes and interest on the gold you keep.\n \nHigher element levels give you better towers, so keep researching.", Wait.NEXT, 0, "towers"],
	["Items", "Creeps drop items. They fly to your [color=GOLD]Items[/color] stash (or press [color=GOLD]I[/color]). Drag an item onto a tower to give it to that tower. Oils are used up and stay on the tower for good.\n \nSend the next waves with [color=GOLD]Next wave (N)[/color] until an item drops.", Wait.ITEM_ON_TOWER, ITEM_STEP_LAST_WAVE, "items"],
	["Levels and upgrades", "Towers get experience from their kills (the green +exp) and level up, which makes them stronger.\n \nLater in the run, a tower can be [color=GOLD]upgraded[/color] into its stronger version: click it and use the green Upgrade button (or [color=GOLD]U[/color]). It lights up once the wave and your element level are high enough.", Wait.NEXT, 0, ""],
	["Bosses and challenges", "Some waves have champions and bosses, they are much tougher. Every 8th wave is a [color=GOLD]challenge[/color]: a challenge boss or a swarm, with its own armor.\n \nPlay on and beat wave 8.", Wait.WAVE_FINISHED, LAST_WAVE, "wave"],
	["Choose a boon", "After every boss wave you choose a [color=GOLD]boon[/color], a bonus for all your towers that lasts the whole run. Rarer boons are stronger, and cursed ones have a downside.\n \nPick one of the cards.", Wait.BOON, 0, "boons"],
	["Your run and the merchant", "This button shows the boons and relics you have, and how many waves are left until the next one.\n \nThe [color=GOLD]merchant[/color] visits every 24 waves and sells items and rerolls for gold. After a run, spend [color=GOLD]Paragon[/color] points in the main menu on lasting bonuses.", Wait.NEXT, 0, "boons"],
]

var _game_scene: GameScene
var _player: Player
var _step: int = -1
var _box: PanelContainer
var _title_label: Label
var _text_label: RichTextLabel
var _next_button: Button
var _frame: Panel
var _frame_target: Control = null
var _wave_finished_level: int = 0
var _done_panel: PanelContainer


#########################
###       Public      ###
#########################

static func make(game_scene: GameScene) -> TutorialGuide:
	var guide: TutorialGuide = TutorialGuide.new()
	guide._game_scene = game_scene

	return guide


func get_step() -> int:
	return _step


#########################
###     Built-in      ###
#########################

func _ready():
	name = "TutorialGuide"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = ButtonTooltip.Z_INDEX - 1

	_frame = Panel.new()
	var frame_style: StyleBoxFlat = StyleBoxFlat.new()
	frame_style.draw_center = false
	frame_style.border_color = FRAME_COLOR
	frame_style.set_border_width_all(4)
	frame_style.set_corner_radius_all(10)
	frame_style.shadow_color = Color(FRAME_COLOR, 0.5)
	frame_style.shadow_size = 10
	_frame.add_theme_stylebox_override("panel", frame_style)
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.hide()
	add_child(_frame)

	_box = PanelContainer.new()
	_box.theme_type_variation = &"MainPanelContainer"
	_box.custom_minimum_size = Vector2(BOX_WIDTH, 0)
	_box.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_box)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_box.add_child(vbox)

	_title_label = Label.new()
	_title_label.add_theme_color_override("font_color", Color.GOLD)
	_title_label.add_theme_font_size_override("font_size", 32)
	vbox.add_child(_title_label)

	_text_label = RichTextLabel.new()
	_text_label.bbcode_enabled = true
	_text_label.fit_content = true
	_text_label.scroll_active = false
	_text_label.add_theme_font_size_override("normal_font_size", 25)
	_text_label.add_theme_font_size_override("bold_font_size", 25)
	vbox.add_child(_text_label)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 10)
	vbox.add_child(buttons)

	var skip_button: Button = Button.new()
	skip_button.text = "Skip tutorial"
	skip_button.focus_mode = Control.FOCUS_NONE
	skip_button.add_theme_font_size_override("font_size", 22)
	skip_button.pressed.connect(_on_skip_pressed.bind(skip_button))
	buttons.add_child(skip_button)

	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	buttons.add_child(spacer)

	_next_button = Button.new()
	_next_button.text = "Next"
	_next_button.focus_mode = Control.FOCUS_NONE
	_next_button.custom_minimum_size = Vector2(110, 0)
	_next_button.add_theme_color_override("font_color", Color.GOLD)
	_next_button.pressed.connect(_next_step)
	buttons.add_child(_next_button)

	_player = PlayerManager.get_local_player()
	_player.element_level_changed.connect(func(_element = null): _on_event(Wait.RESEARCH))
	_player.wave_finished.connect(_on_wave_finished)
	_player.get_team().started_first_wave.connect(func(): _on_event(Wait.START))
	EventBus.built_a_tower.connect(func(): _on_event(Wait.BUILD))
	_player.rolled_starting_towers.connect(func(): _on_event(Wait.ROLL))
	EventBus.local_team_lost_lives.connect(_on_lives_lost)

	_next_step()


func _process(_delta: float):
#	Under the boon cards while they are open
	var top: float = BOX_TOP
	var roguelike_hud: RoguelikeHud = _game_scene._hud._roguelike_hud
	if roguelike_hud != null && roguelike_hud._boon_panel.visible:
		top = roguelike_hud._boon_panel.get_global_rect().end.y + 20
	_box.position = Vector2(roundf((size.x - _box.size.x) / 2), top)

#	A button in a closed menu: point at the button which opens
#	the menu instead
	var target: Control = _frame_target
	if target != null && is_instance_valid(target) && !target.is_visible_in_tree() && target == _game_scene._hud._elements_menu._roll_towers_button:
		target = _game_scene._hud._elements_button

	_frame.visible = target != null && is_instance_valid(target) && target.is_visible_in_tree()
	if _frame.visible:
		var rect: Rect2 = target.get_global_rect().grow(FRAME_MARGIN)
		_frame.global_position = rect.position
		_frame.size = rect.size
		_frame.modulate.a = 0.55 + 0.45 * sin(Time.get_ticks_msec() / 220.0)

	if _step < 0 || _step >= _steps.size():
		return

#	Steps that are checked every frame
	match _steps[_step][2]:
		Wait.BOON:
			if !_player.get_roguelike().get_boon_list().is_empty():
				_next_step()

				return
		Wait.ITEM_ON_TOWER:
#			Also moves on after a few waves without an item
			if _wave_finished_level >= _steps[_step][3]:
				_next_step()

				return
			for tower in _get_towers():
				if !tower.get_items().is_empty() || !tower.get_oils().is_empty():
					_next_step()

					return


#########################
###      Private      ###
#########################

func _next_step():
	_step += 1
	if _step >= _steps.size():
		_finish()

		return

	var step: Array = _steps[_step]
	_title_label.text = "%s   [%d/%d]" % [step[0], _step + 1, _steps.size()]
	_text_label.text = step[1]
	_next_button.visible = step[2] == Wait.NEXT
	_frame_target = _get_target(step[4])
#	Shrink to the new text, the box keeps its size otherwise
	_box.reset_size.call_deferred()

#	Already done, for example the first wave started by itself
	match step[2]:
		Wait.START:
#			NOTE: the countdown to the first wave stops when the
#			game starts
			if _game_scene._game_start_timer.is_stopped():
				_next_step.call_deferred()
		Wait.WAVE_FINISHED:
			if _wave_finished_level >= step[3]:
				_next_step.call_deferred()


func _on_event(event: Wait):
	if _step >= 0 && _step < _steps.size() && _steps[_step][2] == event:
		_next_step()


func _on_wave_finished(level: int):
	_wave_finished_level = maxi(_wave_finished_level, level)
	if _step >= 0 && _step < _steps.size() && _steps[_step][2] == Wait.WAVE_FINISHED && level >= _steps[_step][3]:
		_next_step()


# The tutorial can't be lost
func _on_lives_lost(_amount: float):
	var team: Team = _player.get_team()
	if team.get_lives_percent() < MIN_LIVES:
		team._lives = MIN_LIVES


func _get_towers() -> Array[Tower]:
	var list: Array[Tower] = []
	for tower in Utils.get_tower_list():
		if tower.get_player() == _player:
			list.append(tower)

	return list


func _get_target(target_name: String) -> Control:
	var hud: HUD = _game_scene._hud
	match target_name:
		"elements": return hud._elements_button
		"towers": return hud._tower_stash_button
		"items": return hud._item_stash_button
		"start": return hud._top_left_menu._wave_status._start_game_button
		"wave": return hud._top_bar._status_button_group.get_buttons()[0]
		"action": return get_tree().get_first_node_in_group(ZoomPanel.GROUP)
		"boons": return hud._roguelike_hud._boons_button if hud._roguelike_hud != null else null
		"roll": return hud._elements_menu._roll_towers_button

	return null


func _finish():
	_box.hide()
	_frame_target = null

	_done_panel = PanelContainer.new()
	_done_panel.theme_type_variation = &"MainPanelContainer"
	_done_panel.custom_minimum_size = Vector2(BOX_WIDTH, 0)
	_done_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_done_panel)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	_done_panel.add_child(vbox)

	var title: Label = Label.new()
	title.text = "Tutorial complete!"
	title.theme_type_variation = &"LabelLarge"
	title.add_theme_color_override("font_color", Color.GOLD)
	title.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vbox.add_child(title)

	var text: RichTextLabel = RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.text = "You know the basics. In a real run you start with a few towers and unlock more by winning.\n \nMore to find: the [color=GOLD]Horadric Cube[/color] in the item stash merges items, [color=GOLD]hybrid towers[/color] use two elements, and towers at max level can [color=GOLD]ascend[/color], and some boons give [color=GOLD]relics[/color]. The Encyclopedia has every tower and item."
	vbox.add_child(text)

	var menu_button: Button = Button.new()
	menu_button.text = "Back to the main menu"
	menu_button.focus_mode = Control.FOCUS_NONE
	menu_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_button.pressed.connect(func(): EventBus.player_requested_quit_to_title.emit())
	vbox.add_child(menu_button)

	await get_tree().process_frame
	_done_panel.position = ((size - _done_panel.size) / 2).round()


func _on_skip_pressed(button: Button):
	ConfirmPopup.ask(button, "Leave the tutorial?", func(): EventBus.player_requested_quit_to_title.emit())
