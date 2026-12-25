class_name EncyclopediaMenu extends PanelContainer


# All towers and items, one tab each. The tab buttons are in the
# same row as the tab's search field.

signal close_pressed()

const TAB_NAMES: Array[String] = ["Towers", "Items"]
const TAB_WIDTH: float = 200
const TAB_HEIGHT: float = 56

@onready var _towers_tab: EncyclopediaTowers = $ENCYCLOPEDIA_TAB_TOWERS
@onready var _items_tab: EncyclopediaItems = $ENCYCLOPEDIA_TAB_ITEMS

var current_tab: int = 0:
	set(value):
		current_tab = value
		_towers_tab.visible = value == 0
		_items_tab.visible = value == 1


func _ready():
	var frame: MenuFrame = MenuFrame.create(self, "Encyclopedia", MenuFrame.SIZE_L)
	for tab in [_towers_tab, _items_tab]:
		tab.reparent(frame.body, false)
		tab.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_add_tab_buttons(_towers_tab._generic_tab, 0)
	_add_tab_buttons(_items_tab._generic_tab, 1)
	frame.add_back(func(): close_pressed.emit())


# NOTE: each tab has its own pair, at the same place, so the
# buttons don't seem to move when the tab changes
func _add_tab_buttons(generic_tab: EncyclopediaGenericTab, shown_tab: int):
	for i in range(TAB_NAMES.size()):
		var button: Button = MenuFrame.make_button(TAB_NAMES[i], &"", TAB_WIDTH, TAB_HEIGHT)
		if i == shown_tab:
			button.add_theme_stylebox_override("normal", preload("res://resources/theme/menu/button_pressed.tres"))
			button.add_theme_stylebox_override("hover", preload("res://resources/theme/menu/button_pressed.tres"))
			button.add_theme_color_override("font_color", MenuFrame.COLOR_TITLE)
		button.pressed.connect(func(): current_tab = i)
		generic_tab.add_tab_button(button, i)


# Makes the buttons of both tabs ahead of time, a few per frame,
# so that the encyclopedia is ready when it's opened. Used by the
# title screen.
func prepare():
	await _towers_tab.build()
	if is_inside_tree():
		_items_tab.build()
