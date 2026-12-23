class_name RarityFilter extends VBoxContainer


signal filter_changed()


# The gem of a rarity only shows while the stash has something
# of that rarity, see show_rarities(). A gem showing up pops
# in, like an item dropping into the stash, and fades out when
# the last of its rarity leaves. The selected gem stays until
# another filter is picked, so it doesn't vanish under the
# mouse. Hidden gems keep their space so the other filters
# don't move.
const REVEAL_DURATION: float = 0.45
const REVEAL_SCALE: float = 1.6
const REVEAL_FLASH: Color = Color(2.2, 2.2, 2.2)
const HIDE_DURATION: float = 0.25

# The rarities in the stash, from the last show_rarities()
var _present_rarities: Array = []
# The first show_rarities() call shows what's already there
# without the pop
var _first_update_done: bool = false


# NOTE: need to create a new ButtonGroup here so that
# RarityFilter can be used in multiple scenes without
# conflicts.
func _ready():
	var button_group: ButtonGroup = ButtonGroup.new()

	for button in _get_button_list():
		button.set_button_group(button_group)

	for button in _get_gem_button_list():
		_set_gem_shown(button, false)


#########################
###       Public      ###
#########################

func get_filter() -> Array[Rarity.enm]:
	var buttons = get_children()

	for button in buttons:
		if button.button_pressed:
			var rarity_list: Array[Rarity.enm] = button.rarity_list

			return rarity_list

	var fallback_rarity_list: Array[Rarity.enm] = [Rarity.enm.COMMON]

	return fallback_rarity_list


# Shows the gems of the rarities in the stash and hides the
# others
func show_rarities(rarity_list: Array):
	_present_rarities = rarity_list.duplicate()
	_update_gems(_first_update_done)
	_first_update_done = true


func is_gem_shown(rarity: Rarity.enm) -> bool:
	for button in _get_gem_button_list():
		if button.rarity_list[0] == rarity:
			return !button.disabled

	return false


#########################
###      Private      ###
#########################

func _update_gems(animate: bool):
	for button in _get_gem_button_list():
		var rarity: Rarity.enm = button.rarity_list[0]
		var is_present: bool = _present_rarities.has(rarity)
		var is_shown: bool = !button.disabled

		if is_present && !is_shown:
			_set_gem_shown(button, true)
			if animate:
				_play_reveal(button)
		elif !is_present && is_shown && !button.button_pressed:
			_set_gem_shown(button, false)
			if animate:
				_play_hide(button)


func _get_button_list() -> Array[Button]:
	var list: Array[Button] = []
	for child in get_children():
		if child is Button:
			list.append(child)

	return list


# The buttons for a single rarity, not the "All" one
func _get_gem_button_list() -> Array[Button]:
	var list: Array[Button] = []
	for button in _get_button_list():
		if button.rarity_list.size() == 1:
			list.append(button)

	return list


func _set_gem_shown(button: Button, shown: bool):
	_kill_tween(button)
	button.scale = Vector2.ONE
	button.modulate = Color.WHITE if shown else Color.TRANSPARENT
	button.mouse_filter = Control.MOUSE_FILTER_STOP if shown else Control.MOUSE_FILTER_IGNORE
	button.disabled = !shown


func _play_reveal(button: Button):
	button.pivot_offset = button.size / 2
	button.scale = Vector2.ONE * REVEAL_SCALE
	button.modulate = REVEAL_FLASH

	var tween: Tween = button.create_tween().set_parallel()
	tween.tween_property(button, "scale", Vector2.ONE, REVEAL_DURATION).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(button, "modulate", Color.WHITE, REVEAL_DURATION * 1.6)
	button.set_meta("tween", tween)


func _play_hide(button: Button):
	button.modulate = Color.WHITE
	var tween: Tween = button.create_tween()
	tween.tween_property(button, "modulate:a", 0.0, HIDE_DURATION)
	button.set_meta("tween", tween)


func _kill_tween(button: Button):
	if !button.has_meta("tween"):
		return
	var tween: Tween = button.get_meta("tween")
	if tween != null && tween.is_valid():
		tween.kill()


#########################
###     Callbacks     ###
#########################

func _on_filter_button_pressed(_value):
#	A selected gem whose rarity is gone can go now
	_update_gems(true)
	filter_changed.emit()
