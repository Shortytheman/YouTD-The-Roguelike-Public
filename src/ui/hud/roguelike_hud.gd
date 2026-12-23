class_name RoguelikeHud extends Control


# Roguelike mode in the game: the boon picker, the merchant and
# two buttons on the left (boons you have, merchant). Only for
# the local player; choices go out as ActionRoguelike through
# EventBus, so all clients apply them.
#
# NOTE: UI is created programmatically. Cards and buttons have
# fixed sizes, nothing moves on hover.

const SIDE_BUTTON_SIZE: Vector2 = Vector2(76, 76)
# NOTE: three cards fit next to the open Wave panel
const BOON_CARD_SIZE: Vector2 = Vector2(244, 400)
const WARE_CARD_SIZE: Vector2 = Vector2(244, 400)
const BOON_ICON_SIZE: Vector2 = Vector2(110, 110)
const WARE_ICON_SIZE: Vector2 = Vector2(96, 96)
const BORDER: Color = Color(0.55, 0.45, 0.2)
const BORDER_HOVER: Color = Color(1.0, 0.8, 0.25)
const CARD_BACKGROUND: Color = Color(0.07, 0.08, 0.11, 0.96)
const CARD_BACKGROUND_HOVER: Color = Color(0.16, 0.17, 0.23, 0.98)
# Darkens the map behind an open boon, merchant or "Your run"
# panel. The game goes on, so it stays light.
const DIMMER_COLOR: Color = Color(0, 0, 0, 0.35)
const TEXT_COLOR: Color = Color(0.85, 0.87, 0.92)

var _player: Player
var _run: RoguelikeRun
var _boons_button: Button
# The column of side buttons, kept under the zoom panel
var _side_column: VBoxContainer
const SIDE_COLUMN_GAP: float = 20
var _boons_badge: Label
var _merchant_button: Button
var _dimmer: ColorRect
var _boon_panel: PanelContainer
var _boon_title: Label
var _boon_cards: HBoxContainer
var _reroll_button: Button
var _merchant_panel: PanelContainer
var _ware_cards: HBoxContainer
var _merchant_gold_label: Label
var _countdown_label: Label
# Boons, relics and ascensions of this run, opened with the
# Boons button when no boon is waiting
var _owned_panel: PanelContainer
var _owned_label: RichTextLabel
var _owned_countdown_label: Label
var _owned_boons_title: Label
var _owned_boon_grid: GridContainer
const OWNED_PANEL_SIZE: Vector2 = Vector2(1140, 560)
const OWNED_ICON_SIZE: int = 54
const OWNED_COLUMNS: int = 3
const OWNED_ENTRY_WIDTH: float = 360


# A boon in the "Your run" list: icon and name, the boon's text
# as a rich tooltip
class OwnedBoonEntry extends HBoxContainer:
	func _make_custom_tooltip(for_text: String) -> Object:
		return Utils.make_rich_text_tooltip(for_text)
# Offer which was hidden with "Later"; a new one shows again
var _hidden_offer: Array = []
# The last offer that played its sound
var _announced_offer: Array = []
var _last_merchant_level: int = 0
# A new visit opens the shop, but not over a boon offer: then it
# opens after the boon is chosen or left for later
var _merchant_is_waiting: bool = false
var _gold_refresh_timer: float = 0.0


#########################
###       Public      ###
#########################

static func make(player: Player) -> RoguelikeHud:
	var hud: RoguelikeHud = RoguelikeHud.new()
	hud._player = player
	hud._run = player.get_roguelike()

	return hud


#########################
###     Built-in      ###
#########################

func _ready():
	name = "RoguelikeHud"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_dimmer = ColorRect.new()
	_dimmer.color = DIMMER_COLOR
	_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dimmer.hide()
	add_child(_dimmer)

	_create_side_buttons()
	_create_boon_panel()
	_create_merchant_panel()
	_create_owned_panel()

	for panel in _get_panel_list():
		UiFade.add_to(panel)
		panel.visibility_changed.connect(_update_dimmer)
	ButtonSounds.add_window(_owned_panel)

	_run.changed.connect(_update)
	_update()


func _process(delta: float):
	_place_side_column()
#	Nothing to choose or buy once the game is won or lost
	if _player.get_team().finished_the_game():
		visible = false

		return

	if !_merchant_panel.visible:
		return

#	Gold changes all the time, keep the buy buttons current
	_gold_refresh_timer -= delta
	if _gold_refresh_timer <= 0:
		_gold_refresh_timer = 0.25
		_update_merchant()


# Closes the open panel. A boon offer can be opened again with the
# Boons button.
func close_panels():
	_merchant_is_waiting = false
	if _boon_panel.visible:
		_hidden_offer = _run.get_current_offer()
	for panel in _get_panel_list():
		panel.hide()


#########################
###      Private      ###
#########################

func _get_panel_list() -> Array[PanelContainer]:
	return [_boon_panel, _merchant_panel, _owned_panel]


func _update_dimmer():
	_dimmer.visible = _get_panel_list().any(func(panel: PanelContainer) -> bool: return panel.visible)


# Just under the zoom panel (and its Auto dropdown), so they
# never overlap
func _place_side_column():
	var zoom_panel: Control = get_tree().get_first_node_in_group(ZoomPanel.GROUP)
	if zoom_panel == null || _side_column == null:
		return

	var bottom: float = zoom_panel.get_global_rect().end.y + SIDE_COLUMN_GAP
	_side_column.global_position = Vector2(_side_column.global_position.x, bottom)


func _create_side_buttons():
	var column: VBoxContainer = VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	column.position = Vector2(12, 400)
	add_child(column)
	_side_column = column

	_boons_button = _make_icon_button(load("res://resources/icons/roguelike/roguelike_mode.tres"))
	_boons_button.pressed.connect(_on_boons_button_pressed)
	_boons_button.mouse_entered.connect(_on_boons_button_mouse_entered)
	column.add_child(_boons_button)

#	"Boon in 3" / "Merchant in 11" under the Boons button
	_countdown_label = Label.new()
	_countdown_label.add_theme_font_size_override("font_size", 22)
	_countdown_label.add_theme_color_override("font_color", TEXT_COLOR)
	_countdown_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_countdown_label.add_theme_constant_override("outline_size", 5)
	_countdown_label.tooltip_text = "Waves to finish until your next boon and the merchant's next visit"
	_countdown_label.mouse_filter = Control.MOUSE_FILTER_PASS
	column.add_child(_countdown_label)

	_boons_badge = Label.new()
	_boons_badge.text = "!"
	_boons_badge.add_theme_font_size_override("font_size", 30)
	_boons_badge.add_theme_color_override("font_color", Color.GOLD)
	_boons_badge.add_theme_color_override("font_outline_color", Color.BLACK)
	_boons_badge.add_theme_constant_override("outline_size", 8)
	_boons_badge.position = Vector2(SIDE_BUTTON_SIZE.x - 18, -8)
	_boons_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boons_button.add_child(_boons_badge)

	_merchant_button = _make_icon_button(load("res://art/portraits/merchant.png"))
	_merchant_button.pressed.connect(_on_merchant_button_pressed)
	_merchant_button.mouse_entered.connect(func(): ButtonTooltip.show_tooltip(_merchant_button, "[color=GOLD]Merchant[/color]\nRare item, item rerolls and boon rerolls, for gold. Visits every %d waves." % RoguelikeRun.MERCHANT_EVERY))
	column.add_child(_merchant_button)


func _make_icon_button(texture: Texture2D) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = SIDE_BUTTON_SIZE
#	NOTE: the countdown text can be wider than the buttons
	button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	button.focus_mode = Control.FOCUS_NONE
	button.icon = texture
	button.expand_icon = true
	button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.add_theme_stylebox_override("normal", _make_style(BORDER, 2, 4))
	button.add_theme_stylebox_override("hover", _make_style(BORDER_HOVER, 2, 4))
	button.add_theme_stylebox_override("pressed", _make_style(BORDER_HOVER, 2, 4))

	return button


func _make_style(border: Color, border_width: int, margin: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = CARD_BACKGROUND
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(margin)

	return style


func _make_panel() -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.theme_type_variation = &"MainPanelContainer"
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.visible = false
	add_child(panel)

	return panel


func _make_title(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_color_override("font_color", Color.GOLD)
	label.add_theme_font_size_override("font_size", 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

	return label


func _make_card_button(card_size: Vector2, border: Color = BORDER, border_hover: Color = BORDER_HOVER, glow: bool = false) -> Button:
	var card: Button = Button.new()
	card.custom_minimum_size = card_size
	card.focus_mode = Control.FOCUS_NONE
	var normal: StyleBoxFlat = _make_style(border, 3, 10)
	var hover: StyleBoxFlat = _make_style(border_hover, 3, 10)
#	The card under the mouse lights up, its size stays the same
	hover.bg_color = CARD_BACKGROUND_HOVER
	hover.shadow_color = Color(border_hover, 0.55)
	hover.shadow_size = 16
	if glow:
		normal.shadow_color = Color(border, 0.6)
		normal.shadow_size = 14
	card.add_theme_stylebox_override("normal", normal)
	card.add_theme_stylebox_override("hover", hover)
	card.add_theme_stylebox_override("pressed", hover)
	card.add_theme_stylebox_override("disabled", _make_style(Color(0.3, 0.3, 0.33), 2, 10))

	return card


# Icon, name and text in a card, centered
func _fill_card(card: Control, icon: Texture2D, icon_size: Vector2, title: String, text: String, bottom: String = "", bottom_color: Color = Color.GOLD, top: String = "", top_color: Color = Color.GOLD):
	var box: VBoxContainer = VBoxContainer.new()
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 10
	box.offset_top = 12
	box.offset_right = -10
	box.offset_bottom = -10
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(box)

	if !top.is_empty():
		var top_label: Label = Label.new()
		top_label.text = top
		top_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		top_label.add_theme_color_override("font_color", top_color)
		top_label.add_theme_font_size_override("font_size", 20)
		top_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(top_label)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = icon
	icon_rect.custom_minimum_size = icon_size
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(icon_rect)

	var title_label: Label = Label.new()
	title_label.text = title
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_color_override("font_color", Color.GOLD)
	title_label.add_theme_font_size_override("font_size", 25)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(title_label)

	var text_label: Label = Label.new()
	text_label.text = text
	text_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	text_label.add_theme_color_override("font_color", TEXT_COLOR)
	text_label.add_theme_font_size_override("font_size", 22)
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(text_label)

	if !bottom.is_empty():
		var bottom_label: Label = Label.new()
		bottom_label.text = bottom
		bottom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		bottom_label.add_theme_color_override("font_color", bottom_color)
		bottom_label.add_theme_font_size_override("font_size", 23)
		bottom_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(bottom_label)


func _create_boon_panel():
	_boon_panel = _make_panel()

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_boon_panel.add_child(box)

	_boon_title = _make_title("Choose a boon")
	box.add_child(_boon_title)

	_boon_cards = HBoxContainer.new()
	_boon_cards.add_theme_constant_override("separation", 14)
#	Fewer than 3 boons stay in the middle of the panel
	_boon_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_boon_cards)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)

	_reroll_button = Button.new()
	_reroll_button.focus_mode = Control.FOCUS_NONE
	_reroll_button.custom_minimum_size = Vector2(190, 0)
	_reroll_button.pressed.connect(func(): EventBus.player_requested_roguelike_choice.emit("reroll_boons"))
	buttons.add_child(_reroll_button)

	var later_button: Button = Button.new()
	later_button.text = "Later"
	later_button.focus_mode = Control.FOCUS_NONE
	later_button.custom_minimum_size = Vector2(120, 0)
	later_button.pressed.connect(_on_later_pressed)
	buttons.add_child(later_button)


func _create_merchant_panel():
	_merchant_panel = _make_panel()

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_merchant_panel.add_child(box)

	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	box.add_child(header)

	var portrait: TextureRect = TextureRect.new()
	portrait.texture = load("res://art/portraits/merchant.png")
	portrait.custom_minimum_size = Vector2(110, 110)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	header.add_child(portrait)

	var header_text: VBoxContainer = VBoxContainer.new()
	header_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_text)

	var title: Label = _make_title("Merchant")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	header_text.add_child(title)

	var greeting: Label = Label.new()
	greeting.text = "\"Shiny things for shiny coins! Wares stay until my next visit.\""
	greeting.add_theme_color_override("font_color", TEXT_COLOR)
	greeting.add_theme_font_size_override("font_size", 23)
	greeting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
#	NOTE: without a width, the wrapped text makes the panel
#	much too tall when it opens
	greeting.custom_minimum_size.x = WARE_CARD_SIZE.x * 2.5
	header_text.add_child(greeting)

	_merchant_gold_label = Label.new()
	_merchant_gold_label.add_theme_color_override("font_color", Color.GOLD)
	_merchant_gold_label.add_theme_font_size_override("font_size", 23)
	header_text.add_child(_merchant_gold_label)

	_ware_cards = HBoxContainer.new()
	_ware_cards.add_theme_constant_override("separation", 14)
	_ware_cards.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(_ware_cards)

	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE_BUTTON")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(120, 0)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(_merchant_panel.hide)
	box.add_child(close_button)


func _create_owned_panel():
	_owned_panel = _make_panel()

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	_owned_panel.add_child(box)

	box.add_child(_make_title("Your run"))

	_owned_countdown_label = Label.new()
	_owned_countdown_label.add_theme_color_override("font_color", Color.GOLD)
	_owned_countdown_label.add_theme_font_size_override("font_size", 23)
	_owned_countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_owned_countdown_label)

#	NOTE: fixed size, a long run's list scrolls
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = OWNED_PANEL_SIZE
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)

	var content: VBoxContainer = VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 10)
	scroll.add_child(content)

	_owned_boons_title = Label.new()
	_owned_boons_title.add_theme_color_override("font_color", Color.GOLD)
	_owned_boons_title.add_theme_font_size_override("font_size", 22)
	content.add_child(_owned_boons_title)

#	Boons side by side: icon and name, the text on hover
	_owned_boon_grid = GridContainer.new()
	_owned_boon_grid.columns = OWNED_COLUMNS
	_owned_boon_grid.add_theme_constant_override("h_separation", 12)
	_owned_boon_grid.add_theme_constant_override("v_separation", 6)
	content.add_child(_owned_boon_grid)

	_owned_label = RichTextLabel.new()
	_owned_label.bbcode_enabled = true
	_owned_label.fit_content = true
	_owned_label.scroll_active = false
	_owned_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(_owned_label)

#	Room under the last line, so it isn't cut off at the end
	var bottom_space: Control = Control.new()
	bottom_space.custom_minimum_size = Vector2(0, 16)
	content.add_child(bottom_space)

	var close_button: Button = Button.new()
	close_button.text = tr("CLOSE_BUTTON")
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.custom_minimum_size = Vector2(120, 0)
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_button.pressed.connect(_owned_panel.hide)
	box.add_child(close_button)


# Fills the "Your run" list: countdowns, the boons side by side
# (best tier first, the same boon once with its count), then the
# relics and ascended towers
func _refresh_owned():
	_owned_countdown_label.text = _get_countdown_text(false)

	var key_counts: Dictionary = {}
	for key in _run.get_boon_list():
		key_counts[key] = key_counts.get(key, 0) + 1
	var keys: Array = key_counts.keys()
	keys.sort_custom(
		func(a: String, b: String) -> bool:
			if Boons.get_tier(a) != Boons.get_tier(b):
				return Boons.get_tier(a) > Boons.get_tier(b)
			return Boons.get_display_name(a) < Boons.get_display_name(b)
	)

	_owned_boons_title.text = "Boons (%d)" % _run.get_boon_list().size() if !keys.is_empty() else "Boons: none yet. You choose one after every boss wave."
	for child in _owned_boon_grid.get_children():
		_owned_boon_grid.remove_child(child)
		child.queue_free()
	for key in keys:
		_owned_boon_grid.add_child(_make_owned_boon_entry(key, key_counts[key]))

	_owned_label.text = _get_owned_text()


func _make_owned_boon_entry(key: String, count: int) -> Control:
	var tier: Boons.Tier = Boons.get_tier(key)
	var tier_color: Color = Boons.TIER_COLORS[tier]
	var entry: OwnedBoonEntry = OwnedBoonEntry.new()
	entry.custom_minimum_size = Vector2(OWNED_ENTRY_WIDTH, OWNED_ICON_SIZE)
	entry.add_theme_constant_override("separation", 8)
	entry.mouse_filter = Control.MOUSE_FILTER_STOP
	entry.tooltip_text = "[color=#%s]%s (%s)[/color]%s\n%s" % [tier_color.to_html(false), Boons.get_display_name(key), Boons.TIER_NAMES[tier], " x%d" % count if count > 1 else "", Boons.get_text(key)]

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.texture = Boons.get_icon(key)
	icon_rect.custom_minimum_size = Vector2(OWNED_ICON_SIZE, OWNED_ICON_SIZE)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.add_child(icon_rect)

#	The tier under the name: the same boon can be owned in more
#	than one tier
	var text_box: VBoxContainer = VBoxContainer.new()
	text_box.add_theme_constant_override("separation", -4)
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	text_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	entry.add_child(text_box)
	var name_color: Color = Boons.CURSED_COLOR if Boons.is_cursed(key) else tier_color
	var name_text: String = Boons.get_display_name(key) + (" x%d" % count if count > 1 else "")
	for line in [[name_text, name_color, 23], [Boons.TIER_NAMES[tier], tier_color.darkened(0.2), 19]]:
		var label: Label = Label.new()
		label.text = line[0]
		label.add_theme_color_override("font_color", line[1])
		label.add_theme_font_size_override("font_size", line[2])
		label.clip_text = true
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_box.add_child(label)

	return entry


# The relics and which towers have them, and the ascended towers
func _get_owned_text() -> String:
	var text: String = ""

#	Relics in the stash and in towers
	var relic_lines: Array[String] = []
	for item in _player.get_item_stash().get_item_list():
		if Relics.is_relic(item.get_id()):
			relic_lines.append("%s - in your item stash" % _get_relic_name(item.get_id()))
	var ascended_lines: Array[String] = []
	for tower in Utils.get_tower_list():
		if tower.get_player() != _player:
			continue
		for item in tower.get_item_container().get_item_list():
			if Relics.is_relic(item.get_id()):
				relic_lines.append("%s - on %s" % [_get_relic_name(item.get_id()), tower.get_display_name()])
		var ascensions: Array[int] = tower.get_ascension_list()
		if !ascensions.is_empty():
			ascended_lines.append("[b]%s[/b] (ascended %d %s)\n%s" % [tower.get_display_name(), ascensions.size(), "time" if ascensions.size() == 1 else "times", Ascension.get_summary(ascensions)])

	text += " \n[b][color=GOLD]Relics[/color][/b]\n"
	text += "\n".join(relic_lines) + "\n" if !relic_lines.is_empty() else "No relics yet. Some boons give one.\n"

	text += " \n[b][color=GOLD]Ascended towers[/color][/b]\n"
	text += "\n".join(ascended_lines) + "\n" if !ascended_lines.is_empty() else "No ascended towers yet. A tower at max level can ascend with the star next to its level.\n"

	return text


func _get_relic_name(item_id: int) -> String:
	return "[color=#%s]%s[/color]" % [Relics.RELIC_COLOR.to_html(false), ItemProperties.get_display_name(item_id)]


# "Boon in 3 waves, Merchant in 11 waves", or short ("Boon in
# 3") one per line for under the Boons button
func _get_countdown_text(short: bool) -> String:
	var parts: Array[String] = []
	for entry in [["Boon", _run.get_waves_until_boon()], ["Merchant", _run.get_waves_until_merchant()]]:
		var waves: int = entry[1]
		if waves <= 0:
			continue
		if short:
			parts.append("%s in %d" % [entry[0], waves])
		else:
			parts.append("%s in %d %s" % [entry[0], waves, "wave" if waves == 1 else "waves"])

	return "\n".join(parts) if short else ", ".join(parts)


func _update():
	_countdown_label.text = _get_countdown_text(true)
	if _owned_panel.visible:
		_refresh_owned()
	_update_boons()
	_update_merchant()
	_show_waiting_merchant()
#	Prices go up after buying, show the new ones
	if _run.merchant_has_visited() && _ware_cards.get_child_count() > 0:
		_rebuild_wares()


func _update_boons():
	var offer: Array = _run.get_current_offer()
	var waiting: int = _run.get_waiting_offer_count()
	_boons_badge.visible = waiting > 0

	if offer.is_empty():
		_boon_panel.hide()

		return

	var more: int = waiting - 1
	_boon_title.text = "Boss beaten! Choose a boon" + (" (%d more waiting)" % more if more > 0 else "")
	var next_offer: Array = _run.get_next_offer()
	if !next_offer.is_empty():
		_boon_title.text += "\nNext offer: " + ", ".join(next_offer.map(func(key: String) -> String: return Boons.get_display_name(key)))
	_reroll_button.text = "Reroll (%d)" % _run.get_boon_rerolls()
	_reroll_button.disabled = _run.get_boon_rerolls() <= 0

	for child in _boon_cards.get_children():
		_boon_cards.remove_child(child)
		child.queue_free()
	for key in offer:
		var tier: Boons.Tier = Boons.get_tier(key)
		var tier_color: Color = Boons.TIER_COLORS[tier]
		var tier_text: String = Boons.TIER_NAMES[tier].to_upper()
		var frame_color: Color = tier_color
#		Cursed: red frame, the tier still in its color on top
		if Boons.is_cursed(key):
			frame_color = Boons.CURSED_COLOR
			tier_text = "CURSED " + tier_text
		var card: Button = _make_card_button(BOON_CARD_SIZE, frame_color.darkened(0.25), frame_color.lightened(0.3), tier == Boons.Tier.LEGENDARY || Boons.is_cursed(key))
		var owned: int = _run.get_boon_count(Boons.get_id(key))
		var owned_text: String = "You have %d" % owned if owned > 0 else ""
		_fill_card(card, Boons.get_icon(key), BOON_ICON_SIZE, Boons.get_display_name(key), Boons.get_text(key), owned_text, Color(0.6, 0.85, 1.0), tier_text, tier_color)
		card.pressed.connect(_on_boon_card_pressed.bind(key))
		_boon_cards.add_child(card)

	if offer != _hidden_offer:
		_show_centered(_boon_panel, 110)
		if offer != _announced_offer:
			_announced_offer = offer.duplicate()
			SFX.play_sfx(SfxPaths.BOON_OFFER)


func _update_merchant():
	_merchant_button.visible = _run.merchant_has_visited()
	if !_run.merchant_has_visited():
		_merchant_panel.hide()

		return

#	A new visit: the shop opens by itself once
	if _run.get_merchant_level() != _last_merchant_level:
		_last_merchant_level = _run.get_merchant_level()
		_merchant_is_waiting = true
		_rebuild_wares()

		return

	_merchant_gold_label.text = "Your gold: %s" % TowerDetails.int_format(floori(_player.get_gold()))
	var ware_index: int = 0
	for card in _ware_cards.get_children():
		var ware: RoguelikeRun.Ware = ware_index as RoguelikeRun.Ware
		card.disabled = !_run.is_ware_available(ware) || _player.get_gold() < _run.get_ware_price(ware)
		ware_index += 1


func _rebuild_wares():
	for child in _ware_cards.get_children():
		_ware_cards.remove_child(child)
		child.queue_free()

	for ware in [RoguelikeRun.Ware.RARE_ITEM, RoguelikeRun.Ware.REROLL_ITEMS, RoguelikeRun.Ware.BOON_REROLL]:
		var card: Button = _make_card_button(WARE_CARD_SIZE)
		var icon: Texture2D = load(RoguelikeRun.WARE_ICONS[ware])
		var title: String = RoguelikeRun.WARE_NAMES[ware]
		var text: String = RoguelikeRun.WARE_TEXTS[ware]
		if ware == RoguelikeRun.Ware.RARE_ITEM && _run.get_rare_item_id() != 0:
			icon = ItemProperties.get_icon(_run.get_rare_item_id())
			title = ItemProperties.get_display_name(_run.get_rare_item_id())
		_fill_card(card, icon, WARE_ICON_SIZE, title, text, "%d gold" % _run.get_ware_price(ware))
		card.pressed.connect(_on_ware_card_pressed.bind(ware))
		_ware_cards.add_child(card)

	_update_merchant()


func _show_waiting_merchant():
	if _merchant_is_waiting && !_boon_panel.visible:
		_open_merchant()


# NOTE: a boon offer that is still open waits, like with Later
func _open_merchant():
	_merchant_is_waiting = false
	_hidden_offer = _run.get_current_offer()
	_show_centered(_merchant_panel, 150)
	SFX.play_sfx(SfxPaths.MERCHANT)


# Only one of the panels is open at a time
func _show_centered(panel: PanelContainer, top: float):
	if panel == _boon_panel && _merchant_panel.visible:
		_merchant_is_waiting = true
	for other_panel in _get_panel_list():
		if other_panel != panel:
			other_panel.hide()

	panel.show()
	panel.reset_size()
	var left: float = (size.x - panel.get_combined_minimum_size().x) / 2.0
	panel.position = Vector2(maxf(left, _get_status_panel_end() + 10), top)


# The right edge of the Wave or Game panel, 0 while both are
# closed. With the Large interface size it reaches the middle.
func _get_status_panel_end() -> float:
	var hud: HUD = get_parent() as HUD
	if hud == null || !hud._top_left_menu.visible:
		return 0

	return hud._top_left_menu.get_global_rect().end.x


#########################
###     Callbacks     ###
#########################

func _on_boon_card_pressed(key: String):
	SFX.play_sfx(SfxPaths.BOON_CHOSEN)
	EventBus.player_requested_roguelike_choice.emit("boon:" + key)


func _on_ware_card_pressed(ware: RoguelikeRun.Ware):
	SFX.play_sfx(SfxPaths.PICKUP_GOLD)
	EventBus.player_requested_roguelike_choice.emit("buy:%d" % ware)


func _on_later_pressed():
	_hidden_offer = _run.get_current_offer()
	_boon_panel.hide()
	_show_waiting_merchant()


# A waiting boon opens the picker, otherwise the list of what
# this run has
func _on_boons_button_pressed():
	if _run.get_current_offer().is_empty():
		if _owned_panel.visible:
			_owned_panel.hide()
		else:
			_refresh_owned()
#			Under the shield in the top bar
			_show_centered(_owned_panel, 135)

		return

	_owned_panel.hide()
	_hidden_offer = []
	_show_centered(_boon_panel, 110)


func _on_boons_button_mouse_entered():
	var text: String = "[color=GOLD]Boons[/color]\nAfter every boss wave (every %d waves) you choose a boon for your towers." % RoguelikeRun.BOON_EVERY
	if _run.get_waiting_offer_count() > 0:
		text += "\n[color=GOLD]A boon is waiting, click to choose.[/color]"
	else:
		text += "\n[color=GOLD]Click to see your boons, relics and ascended towers.[/color]"

	var key_counts: Dictionary = {}
	for key in _run.get_boon_list():
		key_counts[key] = key_counts.get(key, 0) + 1
	for key in key_counts:
		var tier: Boons.Tier = Boons.get_tier(key)
		var count: int = key_counts[key]
		text += "\n- [color=#%s]%s (%s)[/color]%s: %s" % [Boons.TIER_COLORS[tier].to_html(false), Boons.get_display_name(key), Boons.TIER_NAMES[tier], " x%d" % count if count > 1 else "", Boons.get_text(key)]
	if key_counts.is_empty():
		text += "\nNo boons yet."

#	The Strategist: the next offer is known
	var next_offer: Array = _run.get_next_offer()
	if !next_offer.is_empty():
		text += "\n \n[color=GOLD]Next offer (Strategist):[/color]"
		for key in next_offer:
			var tier: Boons.Tier = Boons.get_tier(key)
			text += "\n- [color=#%s]%s (%s)[/color]: %s" % [Boons.TIER_COLORS[tier].to_html(false), Boons.get_display_name(key), Boons.TIER_NAMES[tier], Boons.get_text(key)]

	ButtonTooltip.show_tooltip(_boons_button, text)


func _on_merchant_button_pressed():
	if _merchant_panel.visible:
		_merchant_panel.hide()
	else:
		_open_merchant()
