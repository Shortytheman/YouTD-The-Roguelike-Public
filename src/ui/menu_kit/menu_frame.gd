class_name MenuFrame extends VBoxContainer


# The one layout all menu windows share: a gold title with an
# ornament on top, the menu's content in the middle, and a row of
# buttons at the bottom. Back is always bottom left, the main
# action always bottom right. Usage, in a menu's _ready():
#
#	var frame: MenuFrame = MenuFrame.create(self, "Paragon", MenuFrame.SIZE_L)
#	frame.body.add_child(...)
#	frame.add_back(func(): close_pressed.emit())
#	frame.add_main("Start", _on_start_pressed)
#
# The window's size is fixed, so nothing moves when its content
# changes.

# NOTE: at the Large interface size the screen is 2226x1252, all
# sizes have to fit in that
const SIZE_S: Vector2 = Vector2(820, 0)
const SIZE_M: Vector2 = Vector2(1400, 960)
const SIZE_L: Vector2 = Vector2(2000, 1160)

const COLOR_TITLE: Color = Color("e8c36a")
const COLOR_TEXT: Color = Color("e6e1d6")
const COLOR_MUTED: Color = Color("a9b0be")
const COLOR_OFF: Color = Color("6f7888")
const COLOR_GOOD: Color = Color("7cc46b")
const COLOR_DANGER: Color = Color("e58a7b")
const COLOR_BRONZE: Color = Color("8a6a3c")

# The inside of a window, see tools/ui_art/make_ui.py
const COLOR_WINDOW: Color = Color("111722")
const COLOR_CARD: Color = Color("0f1622")
const SCROLL_FADE_HEIGHT: float = 48

const FONT_SECTION: int = 32
const FONT_CARD_TITLE: int = 28
const FONT_BODY: int = 26
const FONT_SMALL: int = 22

const BUTTON_HEIGHT: float = 60
const HEADING_HEIGHT: float = 48
const BUTTON_WIDTH: float = 190
const MAIN_BUTTON_WIDTH: float = 280
const BUTTON_FONT: int = 28

var body: VBoxContainer
var _title_label: Label
var _footer: HBoxContainer
var _footer_gap: Control


#########################
###       Public      ###
#########################

static func create(panel: PanelContainer, title: String, size: Vector2) -> MenuFrame:
	panel.theme_type_variation = &"MenuWindow"
	panel.custom_minimum_size = size
	var frame: MenuFrame = MenuFrame.new()
	frame._build(title)
	panel.add_child(frame)

	return frame


func set_title(text: String):
	_title_label.text = text


func add_back(on_pressed: Callable) -> Button:
	var button: Button = MenuFrame.make_button("Back", &"", BUTTON_WIDTH)
	button.pressed.connect(on_pressed)
	_footer.add_child(button)
	_footer.move_child(button, 0)

	return button


# Buttons that throw something away, next to Back
func add_danger(text: String, on_pressed: Callable) -> Button:
	var button: Button = MenuFrame.make_button(text, &"ButtonDanger", BUTTON_WIDTH)
	button.pressed.connect(on_pressed)
	_footer.add_child(button)
	_footer.move_child(button, _footer_gap.get_index())

	return button


func add_main(text: String, on_pressed: Callable) -> Button:
	var button: Button = MenuFrame.make_button(text, &"ButtonPrimary", MAIN_BUTTON_WIDTH)
	button.pressed.connect(on_pressed)
	_footer.add_child(button)

	return button


static func make_button(text: String, variation: StringName = &"", min_width: float = 0, height: float = BUTTON_HEIGHT) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.theme_type_variation = variation
	button.custom_minimum_size = Vector2(min_width, height)
	button.add_theme_font_size_override("font_size", BUTTON_FONT)

	return button


static func make_label(text: String, font_size: int = FONT_BODY, color: Color = COLOR_TEXT) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE

	return label


# A quiet box for content inside a window
static func make_card(padding: float = 20) -> PanelContainer:
	var card: PanelContainer = PanelContainer.new()
	card.add_theme_stylebox_override("panel", MenuFrame.make_card_style(false, padding))

	return card


# NOTE: the border is drawn inside the padding, so a selected
# card is exactly as big as the others
static func make_card_style(is_selected: bool, padding: float = 16, hovered: bool = false) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("1b2232") if is_selected else COLOR_CARD
	style.border_color = COLOR_TITLE if is_selected else Color("3a465a")
	if hovered:
		style.bg_color = style.bg_color.lightened(0.05)
		style.border_color = COLOR_TITLE if is_selected else COLOR_BRONZE
	style.set_border_width_all(3 if is_selected else 2)
	style.set_corner_radius_all(6)
	style.set_content_margin_all(padding)

	return style


static func make_section_title(text: String) -> Label:
	return make_label(text, FONT_SECTION, COLOR_TITLE)


# A section title as high as a row with a button in it, so the
# titles of columns next to each other are level
static func make_heading_row(text: String) -> Label:
	var label: Label = make_section_title(text)
	label.custom_minimum_size.y = HEADING_HEIGHT
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER

	return label


# A worker's picture with a thin bronze frame
static func make_portrait(size: Vector2) -> TextureRect:
	var portrait: TextureRect = make_picture(null, size)
	var frame: Panel = Panel.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = COLOR_BRONZE
	style.set_border_width_all(2)
	frame.add_theme_stylebox_override("panel", style)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.add_child(frame)
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	return portrait


# A picture that keeps its shape inside a fixed box
static func make_picture(texture: Texture2D, size: Vector2) -> TextureRect:
	var picture: TextureRect = TextureRect.new()
	picture.texture = texture
	picture.custom_minimum_size = size
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE

	return picture


# A long text that scrolls, in lines short enough to read well
static func make_text_page(text: String, width: float) -> Control:
	var center: HBoxContainer = HBoxContainer.new()
	center.alignment = BoxContainer.ALIGNMENT_CENTER
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.scroll_active = true
	label.custom_minimum_size = Vector2(width, 0)
	label.add_theme_font_size_override("normal_font_size", FONT_BODY)
	label.add_theme_font_size_override("bold_font_size", FONT_BODY)
	label.add_theme_color_override("default_color", COLOR_TEXT)
	label.add_theme_constant_override("line_separation", 4)
	label.text = text
	var holder: Control = add_scroll_fade(label)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	center.add_child(holder)

	return center


# Text scrolling under the bottom edge fades out instead of being
# cut through the middle of a line. "color" is what's behind it.
static func add_scroll_fade(scroll: Control, color: Color = COLOR_WINDOW) -> Control:
	var holder: Control = Control.new()
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	holder.custom_minimum_size = scroll.custom_minimum_size
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.add_child(scroll)

	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, Color(color, 0))
	gradient.set_color(1, color)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.fill_to = Vector2(0, 1)
	texture.width = 4
	texture.height = 64
	var fade: TextureRect = TextureRect.new()
	fade.texture = texture
	fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fade)
	fade.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	fade.offset_top = -SCROLL_FADE_HEIGHT
#	the scroll bar stays clear
	fade.offset_right = -24

	return holder


#########################
###      Private      ###
#########################

func _build(title: String):
	add_theme_constant_override("separation", 0)
	size_flags_vertical = Control.SIZE_EXPAND_FILL

	_title_label = Label.new()
	_title_label.text = title
	_title_label.theme_type_variation = &"MenuTitle"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_title_label)

	var ornament: TextureRect = TextureRect.new()
	ornament.texture = preload("res://art/ui/menu/ornament.png")
	ornament.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	ornament.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ornament)

	add_child(_make_gap(24))

	body = VBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 16)
	add_child(body)

	add_child(_make_gap(24))

	_footer = HBoxContainer.new()
	_footer.add_theme_constant_override("separation", 24)
	add_child(_footer)
	_footer_gap = Control.new()
	_footer_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_footer.add_child(_footer_gap)


func _make_gap(height: float) -> Control:
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(0, height)

	return gap
