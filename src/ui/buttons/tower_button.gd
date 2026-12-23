class_name TowerButton
extends Button

var _tower_id: int = 1
var _tooltip_is_enabled: bool = true
# Badge with the teammate's portrait on towers from a
# teammate's stash (share towers)
var _teammate_badge: PanelContainer = null
# Frame in both element colors for hybrid towers
var _hybrid_frame: HybridFrame = null

@export var _disabled_lock: TextureRect
@export var _tier_icon: TextureRect
@export var _freshness_timer: Timer
@export var _freshness_indicator: FreshnessIndicator
@export var _rarity_background: RarityBackground
@export var _counter_label: Label

@export var _tooltip_location: ButtonTooltip.Location
@export var _show_freshness: bool = true

const TEAMMATE_BADGE_SIZE: Vector2 = Vector2(42, 42)


#########################
###     Built-in      ###
#########################

func _ready():
	set_locked(false)

	if _show_freshness:
		_freshness_timer.start()
		
		if !visible:
			_freshness_timer.pause()
		
		_freshness_indicator.show()
		
		var game_mode_is_build: bool = Globals.get_game_mode() == GameMode.enm.BUILD
		if game_mode_is_build:
			_freshness_indicator.hide()


#########################
###       Public      ###
#########################

func hide_freshness_indicator():
	if is_inside_tree():
		_freshness_indicator.visible = false
	else:
		_show_freshness = false


func set_tooltip_is_enabled(value: bool):
	_tooltip_is_enabled = value


func get_tower_id() -> int:
	return _tower_id


# NOTE: must be called after button is added to parent
func set_tower_id(tower_id: int):
	_tower_id = tower_id

	var rarity: Rarity.enm = TowerProperties.get_rarity(tower_id)
	_rarity_background.set_rarity(rarity)
	
	var tower_icon: Texture2D = TowerProperties.get_icon(tower_id)
	set_button_icon(tower_icon)
	
	var tier_icon: Texture2D = UnitIcons.get_tower_tier_icon(tower_id)
	_tier_icon.texture = tier_icon

#	Hybrid towers get a frame in both element colors
	if _hybrid_frame != null:
		_hybrid_frame.queue_free()
		_hybrid_frame = null
	var elements: Array[Element.enm] = HybridTowers.get_elements(tower_id)
	if elements.size() > 1:
		_hybrid_frame = HybridFrame.make(elements)
		add_child(_hybrid_frame)
#		Over the icon, under the badges and the lock
		move_child(_hybrid_frame, _rarity_background.get_index() + 1)


func set_tier_visible(value: bool):
	_tier_icon.visible = value


func set_locked(value: bool):
	_disabled_lock.visible = value
	disabled = value


# Blacks out the icon for towers which are not unlocked yet
# in roguelike progression. Unlike set_locked(), the button
# stays clickable.
func set_not_unlocked(value: bool):
	Blackout.apply(self, value)
	_tier_icon.modulate = Color.BLACK if value else Color.WHITE


# Marks the tower as one from this teammate's stash (costs
# more to build), or clears the mark with null
func set_teammate(teammate: Player):
	if teammate == null:
		if _teammate_badge != null:
			_teammate_badge.visible = false

		return

	if _teammate_badge == null:
		_teammate_badge = PanelContainer.new()
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(0.05, 0.05, 0.08)
		style.border_color = Color(0.4, 0.8, 1.0)
		style.set_border_width_all(3)
		style.set_corner_radius_all(24)
		style.set_content_margin_all(1)
		_teammate_badge.add_theme_stylebox_override("panel", style)
		_teammate_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var portrait: TextureRect = TextureRect.new()
		portrait.name = "Portrait"
		portrait.custom_minimum_size = TEAMMATE_BADGE_SIZE
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_teammate_badge.add_child(portrait)
		add_child(_teammate_badge)
#		Top right corner, or top left when the tier icon is there
		var on_left: bool = _tier_icon.visible
		_teammate_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if on_left else Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 2)

	var portrait_rect: TextureRect = _teammate_badge.get_node("Portrait")
	portrait_rect.texture = load(BuilderProperties.get_icon_path(teammate.get_builder().get_id()))
	_teammate_badge.visible = true


func set_count(count: int):
	_counter_label.text = str(count)
	_counter_label.visible = count > 1


#########################
###     Callbacks     ###
#########################

func _on_mouse_entered():
	if !_tooltip_is_enabled:
		return
	
	var local_player: Player = PlayerManager.get_local_player()
	var tooltip: String = RichTexts.get_tower_text(_tower_id, local_player)
	ButtonTooltip.show_tooltip(self, tooltip, _tooltip_location)
	
	_freshness_indicator.hide()


#########################
###       Static      ###
#########################

static func make():
	var tower_button: TowerButton = Preloads.tower_button_scene.instantiate()
	return tower_button


# Pause freshness timer while button is not visible
func _on_visibility_changed():
	if _freshness_timer.is_stopped():
		return
	
	_freshness_timer.set_paused(!visible)


func _on_freshness_timer_timeout():
	_freshness_indicator.hide()
