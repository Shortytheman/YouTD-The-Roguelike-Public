class_name RarityEdge extends TextureRect


# A glow in the rarity's color along the border of a button,
# over the icon. Tower icons have this glow drawn into them (see
# tools/icon_art/make_unit_icons.gd), item buttons get it from
# this, a little fainter so it doesn't take over the item's
# picture.


# Same shape as the tower icons' edge: starts this fraction of
# the way to the border
const GLOW_START: float = 0.72
# Tower icons use 0.7
const GLOW_STRENGTH: float = 0.3
const TEXTURE_SIZE: int = 64

# Rarity (or "relic") -> texture, made once
static var _texture_map: Dictionary = {}


func _init():
	set_anchors_preset(Control.PRESET_FULL_RECT)
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_rarity(rarity: Rarity.enm):
	if !_texture_map.has(rarity):
		_texture_map[rarity] = RarityEdge._make_texture(Rarity.get_color(rarity))

	texture = _texture_map[rarity]


# The item's rarity, or the relic color for relics
func set_item(item_id: int):
	if !Relics.is_relic(item_id):
		set_rarity(ItemProperties.get_rarity(item_id))

		return

	if !_texture_map.has("relic"):
		_texture_map["relic"] = RarityEdge._make_texture(Relics.RELIC_COLOR)
	texture = _texture_map["relic"]


static func _make_texture(color: Color) -> Texture2D:
	var image: Image = Image.create_empty(TEXTURE_SIZE, TEXTURE_SIZE, false, Image.FORMAT_RGBA8)
	var half: float = TEXTURE_SIZE / 2.0
	for y in range(TEXTURE_SIZE):
		for x in range(TEXTURE_SIZE):
			var edge_distance: float = maxf(absf(x + 0.5 - half), absf(y + 0.5 - half)) / half
			var strength: float = smoothstep(GLOW_START, 1.0, edge_distance) * GLOW_STRENGTH
			image.set_pixel(x, y, Color(color, strength))

	return ImageTexture.create_from_image(image)
