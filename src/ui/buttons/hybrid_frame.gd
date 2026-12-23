class_name HybridFrame extends Control


# A frame around the icon of a hybrid tower, one element's
# color on the left fading into the other's on the right, so
# hybrids stand out in the stash and the encyclopedia. See
# HybridTowers.

const INSET: float = 3.0
# [width, alpha]: a soft glow inside a bright line
const LAYERS: Array = [[9.0, 0.3], [3.0, 1.0]]
const POINTS_PER_SIDE: int = 12

var _color_a: Color
var _color_b: Color


static func make(elements: Array[Element.enm]) -> HybridFrame:
	var frame: HybridFrame = HybridFrame.new()
	frame._color_a = Element.get_color(elements[0])
	frame._color_b = Element.get_color(elements[1])
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	return frame


func _ready():
	resized.connect(queue_redraw)


func _draw():
	var rect: Rect2 = Rect2(Vector2.ONE * INSET, size - Vector2.ONE * INSET * 2)
	var corners: Array = [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y), rect.position]
	var points: PackedVector2Array = PackedVector2Array()
	for side in range(4):
		for i in range(POINTS_PER_SIDE):
			points.append(corners[side].lerp(corners[side + 1], float(i) / POINTS_PER_SIDE))
	points.append(rect.position)

	for layer in LAYERS:
		var colors: PackedColorArray = PackedColorArray()
		for point in points:
			var color: Color = _color_a.lerp(_color_b, clampf((point.x - rect.position.x) / maxf(rect.size.x, 1.0), 0.0, 1.0))
			color.a = layer[1]
			colors.append(color)
		draw_polyline_colors(points, colors, layer[0], true)
