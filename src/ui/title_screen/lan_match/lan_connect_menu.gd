class_name LanConnectMenu extends PanelContainer


signal join_pressed()
signal cancel_pressed()
signal create_pressed()


@export var _address_edit: LineEdit


#########################
###     Built-in      ###
#########################

func _ready():
	_address_edit.text = Settings.get_setting(Settings.CACHED_LAN_ADDRESS)
	_address_edit.placeholder_text = "192.168.1.20"
	_address_edit.text_submitted.connect(func(_text: String): _on_join_button_pressed())

	var hint: Label = Label.new()
	hint.text = "To join, type the host's IP address. The host sees it at the top of the lobby after pressing Create.\n\nNot on the same network? Install Tailscale or ZeroTier on both computers and use the address it gives the host."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hint.add_theme_color_override("font_color", Color(0.78, 0.8, 0.85))
	$VBoxContainer.add_child(hint)
	$VBoxContainer.move_child(hint, $VBoxContainer/CancelButton.get_index())


#########################
###       Public      ###
#########################

func get_entered_address() -> String:
	return _address_edit.text.strip_edges()


#########################
###     Callbacks     ###
#########################

func _on_cancel_button_pressed():
	cancel_pressed.emit()


func _on_create_button_pressed():
	create_pressed.emit()


func _on_join_button_pressed():
	Settings.set_setting(Settings.CACHED_LAN_ADDRESS, _address_edit.text.strip_edges())
	Settings.flush()
	join_pressed.emit()
