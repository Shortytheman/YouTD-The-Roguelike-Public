class_name SharingOptions extends VBoxContainer


# "Play together" options for Co-op games: three cards which
# can be turned on and off, alone or together:
# - share towers: teammates' towers in your tower stash
# - share items: put items into your teammate's towers
# - build together: one big map built on together
# The host picks them in the lobby (editable), and the other
# players see them (read only).
#
# NOTE: UI is created programmatically in _ready().

signal changed()

# Flag, title, description, icon
const OPTIONS: Array = [
	[MatchConfig.SHARE_TOWERS, "Share towers", "Your teammate's towers show up in your tower stash. They cost more to build.", "res://resources/icons/hud/tower_stash.tres"],
	[MatchConfig.SHARE_ITEMS, "Share items", "Put items into your teammate's towers, for free.", "res://resources/icons/hud/item_stash.tres"],
	[MatchConfig.SHARE_BUILD, "Build together", "One big map with lots of room, built on together.", "res://resources/icons/hud/research_elements.tres"],
]

var _editable: bool = true
var _available: bool = true
# Flag -> OptionCard
var _cards: Dictionary = {}
var _hint_label: Label


#########################
###     Built-in      ###
#########################

func _ready():
	add_theme_constant_override("separation", 8)

	var title: Label = Label.new()
	title.text = "Play together"
	title.add_theme_color_override("font_color", Color.GOLD)
	title.add_theme_font_size_override("font_size", 28)
	add_child(title)

	_hint_label = Label.new()
	_hint_label.add_theme_font_size_override("font_size", 22)
	_hint_label.add_theme_color_override("font_color", Color(0.7, 0.72, 0.78))
	add_child(_hint_label)

	for option in OPTIONS:
		var card: OptionCard = OptionCard.new(option[1], option[2], option[3])
		card.toggled.connect(func(_is_on: bool): changed.emit())
		add_child(card)
		_cards[option[0]] = card

	_update()


#########################
###       Public      ###
#########################

func set_editable(value: bool):
	_editable = value
	_update()


func get_flags() -> int:
	var flags: int = 0
	for flag in _cards:
		if _cards[flag].is_on():
			flags |= flag

	return flags


func set_flags(flags: int):
	for flag in _cards:
		_cards[flag].set_on((flags & flag) != 0)


# Sharing is between teammates, so only in Co-op
func set_available(value: bool):
	_available = value
	_update()


#########################
###      Private      ###
#########################

func _update():
	if _hint_label == null:
		return

	if !_available:
		_hint_label.text = "Choose Co-op to play together."
	elif _editable:
		_hint_label.text = "Click to turn on, pick any you like."
	else:
		_hint_label.text = "Chosen by the host."

	for flag in _cards:
		_cards[flag].set_editable(_editable)
		_cards[flag].set_available(_available)
