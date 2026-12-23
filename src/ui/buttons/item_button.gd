class_name ItemButton
extends Button


signal right_clicked()
signal shift_right_clicked()
signal ctrl_right_clicked()
signal horadric_lock_changed()


var _item: Item = null
var _tooltip_location: ButtonTooltip.Location = ButtonTooltip.Location.TOP
var _show_charges: bool = false
var _horadric_lock_display_is_enabled: bool = false


@export var _rarity_background: RarityBackground
@export var _time_indicator: TimeIndicator
@export var _auto_mode_indicator: AutoModeIndicator
@export var _freshness_indicator: FreshnessIndicator
@export var _charges_label: Label
@export var _lock_indicator: TextureRect

# The rarity's color along the border, like on tower icons
var _rarity_edge: RarityEdge = RarityEdge.new()
# "NEW" in the top right corner of items the player hasn't
# hovered yet, with the sparkles of the freshness indicator
var _new_label: Label = Label.new()

const NEW_COLOR: Color = Color(1.0, 0.82, 0.15)


#########################
###     Built-in      ###
#########################

func _ready():
#	NOTE: right above the rarity background, under the
#	indicators and labels
	add_child(_rarity_edge)
	move_child(_rarity_edge, _rarity_background.get_index() + 1)

	_new_label.text = "NEW"
	_new_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_new_label.add_theme_font_size_override("font_size", 16)
	_new_label.add_theme_color_override("font_color", Color(0.12, 0.08, 0.0))
	var badge: StyleBoxFlat = StyleBoxFlat.new()
	badge.bg_color = NEW_COLOR
	badge.border_color = Color(0.2, 0.12, 0.0)
	badge.set_border_width_all(1)
	badge.set_corner_radius_all(4)
	badge.content_margin_left = 4
	badge.content_margin_right = 4
	badge.content_margin_top = 0
	badge.content_margin_bottom = 0
	_new_label.add_theme_stylebox_override("normal", badge)
	_new_label.anchor_left = 1.0
	_new_label.anchor_right = 1.0
	_new_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_new_label.offset_left = -2
	_new_label.offset_right = -2
	_new_label.offset_top = 2
	_new_label.visible = false
	add_child(_new_label)

	_set_item_internal(null)

#	NOTE: react on mouse press instead of release, so that
#	items can be picked up and dragged while the button is
#	held. See MoveItem._input().
	action_mode = BaseButton.ACTION_MODE_BUTTON_PRESS


func _gui_input(event):
	if _item == null:
		return

	var pressed_right_click: bool = event.is_action_released("right_click")
	var pressed_shift: bool = Input.is_action_pressed("shift")
	var pressed_ctrl: bool = Input.is_action_pressed("ctrl")
	var shift_right_click: bool = pressed_shift && pressed_right_click
	var ctrl_right_click: bool = pressed_ctrl && pressed_right_click

	if shift_right_click:
		shift_right_clicked.emit()
	elif ctrl_right_click:
		ctrl_right_clicked.emit()
	elif pressed_right_click:
		right_clicked.emit()


#########################
###       Public      ###
#########################

# NOTE: button becomes transparent if item is null
func set_item(item: Item):
	var item_changed: bool = item != _item

	if item_changed:
		_set_item_internal(item)


func setup_button_for_encyclopedia(item_id: int):
	_setup_button_appearance(item_id)

#	NOTE: need to change module because _ready() sets it to
#	TRANSPARENT when item is null. Item is null for buttons
#	in Encyclopedia.
	modulate = Color.WHITE
	
#	NOTE: can't use set_horadric_lock_visible() here because
#	it can only be used before _ready()
	_lock_indicator.visible = false
	
	custom_minimum_size = Vector2(120, 120)


# NOTE: need this because ItemButtons should display
# horadric lock only when they are in item stash. Not in
# tower inventory or horadric stash.
func set_horadric_lock_visible(value: bool):
	_horadric_lock_display_is_enabled = value


func set_cooldown_indicator_visible(value: bool):
	_time_indicator.visible = value


func set_auto_mode_indicator_visible(value: bool):
	_auto_mode_indicator.visible = value


func set_charges_visible(value: bool):
	_show_charges = value


func get_item() -> Item:
	return _item


func set_tooltip_location(value: ButtonTooltip.Location):
	_tooltip_location = value


#########################
###      Private      ###
#########################

func _setup_button_appearance(item_id: int):
	var item_icon: Texture2D = ItemProperties.get_icon(item_id)
	set_button_icon(item_icon)
	
	_rarity_background.set_item(item_id)
	_rarity_edge.set_item(item_id)


# NOTE: need this sub f-n to be able to set initial item to
# null. set_item() only executes if item changed and
# null->null is detected as no change.
func _set_item_internal(item: Item):
	var prev_item: Item = _item

	_item = item

	var button_color: Color
	if item != null:
		button_color = Color.WHITE
	else:
		button_color = Color.TRANSPARENT
	modulate = button_color

	if item != null:
		var item_id: int = _item.get_id()
		_setup_button_appearance(item_id)

	var autocast: Autocast
	if item != null:
		autocast = _item.get_autocast()
	else:
		autocast = null

	_time_indicator.set_autocast(autocast)
	_auto_mode_indicator.set_autocast(autocast)

	if prev_item != null:
		prev_item.charges_changed.disconnect(_on_item_charges_changed)
		prev_item.horadric_lock_changed.disconnect(_on_item_horadric_lock_changed)
		prev_item.freshness_changed.disconnect(_on_item_freshness_changed)

	if item != null:
		_item.charges_changed.connect(_on_item_charges_changed)
		_on_item_charges_changed()

		_item.horadric_lock_changed.connect(_on_item_horadric_lock_changed)
		_on_item_horadric_lock_changed()
		
		_item.freshness_changed.connect(_on_item_freshness_changed)
		_on_item_freshness_changed()


#########################
###     Callbacks     ###
#########################

func _on_mouse_entered():
	if _item == null:
		return

	var tooltip: String = RichTexts.get_item_text(_item)
	ButtonTooltip.show_tooltip(self, tooltip, _tooltip_location)

	_item.set_is_fresh(false)


func _on_item_charges_changed():
	if _item == null:
		return
	
	var charges_count: int = _item.get_charges()
	var charges_text: String = str(charges_count)
	_charges_label.set_text(charges_text)

	var charges_should_be_visible: bool = _item.uses_charges() && _show_charges
	_charges_label.set_visible(charges_should_be_visible)


func _on_item_horadric_lock_changed():
	if _item == null:
		return
	
	var horadric_lock_is_enabled: bool = _item.get_horadric_lock_is_enabled()
	_lock_indicator.visible = _horadric_lock_display_is_enabled && horadric_lock_is_enabled

	horadric_lock_changed.emit()


func _on_item_freshness_changed():
	if _item == null:
		return
	
	var item_is_fresh: bool = _item.get_is_fresh()
	_freshness_indicator.visible = item_is_fresh
	_new_label.visible = item_is_fresh


#########################
###       Static      ###
#########################

static func make() -> ItemButton:
	var item_button: ItemButton = Preloads.item_button_scene.instantiate()

	return item_button
