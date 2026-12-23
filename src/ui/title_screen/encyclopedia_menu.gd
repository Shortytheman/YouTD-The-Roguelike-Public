class_name EncyclopediaMenu extends TabContainer


signal close_pressed()


const TAB_FONT_SIZE: int = 34

@onready var _towers_tab: EncyclopediaTowers = $ENCYCLOPEDIA_TAB_TOWERS
@onready var _items_tab: EncyclopediaItems = $ENCYCLOPEDIA_TAB_ITEMS


func _ready():
	add_theme_font_size_override("font_size", TAB_FONT_SIZE)


# Makes the buttons of both tabs ahead of time, a few per frame,
# so that the encyclopedia is ready when it's opened. Used by the
# title screen.
func prepare():
	await _towers_tab.build()
	if is_inside_tree():
		_items_tab.build()


func _on_towers_close_pressed() -> void:
	close_pressed.emit()


func _on_encyclopedia_tab_items_close_pressed() -> void:
	close_pressed.emit()
