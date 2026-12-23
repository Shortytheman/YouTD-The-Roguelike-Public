class_name HybridAura extends Node2D


# A softly glowing ring under a hybrid tower, in the colors of
# its two elements, slowly turning and pulsing, so hybrids can
# be told apart at a glance (see HybridTowers). Drawn like the
# selection circle: flat on the ground under the tower.
#
# NOTE: only a visual, the same on every client doesn't matter

const RADIUS: float = 118.0
const POINT_COUNT: int = 64
const TURN_SPEED: float = 0.35
const PULSE_SPEED: float = 1.6
# [width, alpha]: a wide faint glow under a thin bright line
const LAYERS: Array = [[36.0, 0.22], [18.0, 0.45], [6.0, 1.0]]
# A faint glow on the ground inside the ring
const FILL_ALPHA: float = 0.12
const REDRAW_PERIOD: float = 0.05

var _color_a: Color
var _color_b: Color
var _time: float = 0.0
var _since_redraw: float = 0.0


static func make(elements: Array[Element.enm]) -> HybridAura:
	var aura: HybridAura = HybridAura.new()
	aura._color_a = Element.get_color(elements[0])
	aura._color_b = Element.get_color(elements[1])
	aura.z_index = -1

	return aura


func _ready():
	transform = Transform2D().scaled(Vector2(1, 0.5))


func _process(delta: float):
	_time += delta
	_since_redraw += delta
	if _since_redraw >= REDRAW_PERIOD:
		_since_redraw = 0.0
		queue_redraw()


func _draw():
	var turn: float = _time * TURN_SPEED
	var pulse: float = 0.75 + 0.25 * sin(_time * PULSE_SPEED)
	var points: PackedVector2Array = PackedVector2Array()
	var mix: PackedFloat32Array = PackedFloat32Array()
	for i in range(POINT_COUNT + 1):
		var angle: float = TAU * i / POINT_COUNT
		points.append(Vector2(cos(angle), sin(angle)) * RADIUS)
#		One element's color on one side, the other's on the
#		other side, blending in between
		mix.append(0.5 + 0.5 * sin(angle + turn))

	var fill: Color = _color_a.lerp(_color_b, 0.5)
	fill.a = FILL_ALPHA * pulse
	draw_circle(Vector2.ZERO, RADIUS, fill)

	for layer in LAYERS:
		var colors: PackedColorArray = PackedColorArray()
		for i in points.size():
			var color: Color = _color_a.lerp(_color_b, mix[i])
			color.a = layer[1] * pulse
			colors.append(color)
		draw_polyline_colors(points, colors, layer[0], true)
