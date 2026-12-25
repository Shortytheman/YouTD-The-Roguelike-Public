extends PanelContainer


# Who made what, and the licenses. The text is set in the scene.

signal close_pressed()

const TEXT_WIDTH: float = 1060

@export_multiline var _text: String


func _ready():
	var frame: MenuFrame = MenuFrame.create(self, "Credits", MenuFrame.SIZE_M)
	frame.body.add_child(MenuFrame.make_text_page(_text, TEXT_WIDTH))
	frame.add_back(func(): close_pressed.emit())
