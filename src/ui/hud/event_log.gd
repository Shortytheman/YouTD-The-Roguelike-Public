class_name EventLog extends VBoxContainer


# Small log in the bottom right corner, above the game speed
# buttons, with the last few big things that happened to the
# local player: items that dropped and towers that reached
# level 25. Common and uncommon oils are left out, they drop
# too often.
#
# Every entry is one line on its own dark row, with an edge in
# the rarity color: icon, name in the rarity color (shortened
# with "..." if it doesn't fit), then the wave it happened in.
#
# NOTE: UI is created programmatically in make().

const MAX_ENTRIES: int = 5
# Narrow enough to stay right of the selected unit's menu at
# the bottom of the screen
const WIDTH: float = 365
# Above the game speed buttons in the bottom right corner
const MARGIN_RIGHT: float = 15
const MARGIN_BOTTOM: float = 98
const ROW_HEIGHT: float = 40
const FONT_SIZE: int = 22
const WAVE_FONT_SIZE: int = 20
const ICON_SIZE: float = 32
const OUTLINE_SIZE: int = 8
const EDGE_WIDTH: int = 4
const ROW_COLOR: Color = Color(0.03, 0.04, 0.07, 0.85)
const WAVE_COLOR: Color = Color(0.7, 0.7, 0.7)
# Older entries are drawn fainter
const NEWEST_ALPHA: float = 1.0
const OLDEST_ALPHA: float = 0.55
const MAX_LEVEL_COLOR: Color = Color.GOLD


#########################
###     Built-in      ###
#########################

func _ready():
	EventBus.player_received_item_drop.connect(_on_player_received_item_drop)
	EventBus.tower_reached_max_level.connect(_on_tower_reached_max_level)


#########################
###       Public      ###
#########################

static func make() -> EventLog:
	var event_log: EventLog = EventLog.new()
	event_log.mouse_filter = Control.MOUSE_FILTER_IGNORE
	event_log.add_theme_constant_override("separation", 3)

#	Grows up from the bottom right corner as entries are added
	event_log.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	event_log.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	event_log.grow_vertical = Control.GROW_DIRECTION_BEGIN
	event_log.offset_right = -MARGIN_RIGHT
	event_log.offset_bottom = -MARGIN_BOTTOM
	event_log.offset_left = event_log.offset_right - WIDTH
	event_log.offset_top = event_log.offset_bottom

	return event_log


# Adds a line at the bottom, removing the oldest line when
# there are too many. The name is drawn in "color", which is
# also the color of the row's edge. "extra_text" goes after the
# name and always shows in full.
func add_entry(icon_path: String, name_text: String, color: Color, extra_text: String = ""):
	var row: PanelContainer = PanelContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.custom_minimum_size = Vector2(WIDTH, ROW_HEIGHT)
	var row_style: StyleBoxFlat = StyleBoxFlat.new()
	row_style.bg_color = ROW_COLOR
	row_style.border_color = color
	row_style.border_width_left = EDGE_WIDTH
	row_style.set_corner_radius_all(3)
	row_style.content_margin_left = 8
	row_style.content_margin_right = 8
	row.add_theme_stylebox_override("panel", row_style)

	var line: HBoxContainer = HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 6)
	row.add_child(line)

	var icon: TextureRect = TextureRect.new()
	icon.texture = load(icon_path)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(icon)

#	NOTE: the name gives way when the line is too long, the
#	extra text and the wave always fit
	var name_label: Label = _make_label(name_text, color, FONT_SIZE)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(name_label)

	if !extra_text.is_empty():
		line.add_child(_make_label(extra_text, MAX_LEVEL_COLOR, FONT_SIZE))

	line.add_child(_make_label(_get_wave_text(), WAVE_COLOR, WAVE_FONT_SIZE))

	add_child(row)

	while get_child_count() > MAX_ENTRIES:
		var oldest: Node = get_child(0)
		remove_child(oldest)
		oldest.queue_free()

	var count: int = get_child_count()
	for i in count:
		var age: float = 0.0 if count == 1 else float(count - 1 - i) / (MAX_ENTRIES - 1)
		get_child(i).modulate.a = lerpf(NEWEST_ALPHA, OLDEST_ALPHA, age)


func get_entry_count() -> int:
	return get_child_count()


#########################
###      Private      ###
#########################

func _make_label(text: String, color: Color, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", Color.BLACK)
	label.add_theme_constant_override("outline_size", OUTLINE_SIZE)

	return label


# The wave it happened in
func _get_wave_text() -> String:
	var local_player: Player = PlayerManager.get_local_player()
	if local_player == null:
		return ""

	return "wave %d" % local_player.get_team().get_level()


#########################
###     Callbacks     ###
#########################

func _on_player_received_item_drop(player: Player, item_id: int):
	if player != PlayerManager.get_local_player():
		return

	var rarity: Rarity.enm = ItemProperties.get_rarity(item_id)
	var is_oil: bool = ItemProperties.get_type(item_id) == ItemType.enm.OIL
	var is_common_oil: bool = is_oil && rarity <= Rarity.enm.UNCOMMON
	if is_common_oil:
		return

	var item_name: String = ItemProperties.get_display_name(item_id)
	var icon_path: String = ItemProperties.get_icon_path(item_id)
	add_entry(icon_path, item_name, Rarity.get_color(rarity))


func _on_tower_reached_max_level(tower: Tower):
	if tower.get_player() != PlayerManager.get_local_player():
		return

	var icon_path: String = TowerProperties.get_icon_path(tower.get_id())
	add_entry(icon_path, tower.get_display_name(), MAX_LEVEL_COLOR, "Lv %d" % Constants.TOWER_MAX_LEVEL_BASE)
