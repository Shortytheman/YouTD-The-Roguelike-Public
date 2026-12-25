class_name LanConnectMenu extends PanelContainer


signal join_pressed()
signal cancel_pressed()
signal create_pressed()


const WINDOW_SIZE: Vector2 = Vector2(1400, 660)

var _address_edit: LineEdit


#########################
###     Built-in      ###
#########################

# Two cards side by side: open a lobby, or join someone else's
func _ready():
	var frame: MenuFrame = MenuFrame.create(self, "Multiplayer", WINDOW_SIZE)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	columns.add_theme_constant_override("separation", 32)
	frame.body.add_child(columns)

	var host_box: VBoxContainer = _make_card(columns, "Host a game", "Open a lobby and choose the settings. The lobby shows your address. Give it to the others.")
	var create_button: Button = MenuFrame.make_button("Create", &"ButtonPrimary")
	create_button.pressed.connect(_on_create_button_pressed)
	host_box.add_child(create_button)

	var join_box: VBoxContainer = _make_card(columns, "Join a game", "Type the address the host sees in the lobby.")
	_address_edit = LineEdit.new()
	_address_edit.custom_minimum_size.y = 56
	_address_edit.add_theme_font_size_override("font_size", MenuFrame.FONT_BODY)
	_address_edit.text = Settings.get_setting(Settings.CACHED_LAN_ADDRESS)
	_address_edit.placeholder_text = "192.168.1.20"
	_address_edit.text_submitted.connect(func(_text: String): _on_join_button_pressed())
	join_box.add_child(_address_edit)
	var join_button: Button = MenuFrame.make_button("Join")
	join_button.pressed.connect(_on_join_button_pressed)
	join_box.add_child(join_button)

	var hint: Label = MenuFrame.make_label("Not on the same network? Install Tailscale or ZeroTier on both computers and use the address it gives the host.", MenuFrame.FONT_SMALL, MenuFrame.COLOR_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.custom_minimum_size.y = 52
	hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frame.body.add_child(hint)

	frame.add_back(func(): cancel_pressed.emit())


# Returns the box for the card's controls, at its bottom
func _make_card(columns: HBoxContainer, title: String, text: String) -> VBoxContainer:
	var card: PanelContainer = MenuFrame.make_card(28)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(card)
	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	card.add_child(vbox)
	vbox.add_child(MenuFrame.make_section_title(title))
	var label: Label = MenuFrame.make_label(text)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(label)

	return vbox


#########################
###       Public      ###
#########################

func get_entered_address() -> String:
	return _address_edit.text.strip_edges()


#########################
###     Callbacks     ###
#########################

func _on_create_button_pressed():
	create_pressed.emit()


func _on_join_button_pressed():
	Settings.set_setting(Settings.CACHED_LAN_ADDRESS, _address_edit.text.strip_edges())
	Settings.flush()
	join_pressed.emit()
