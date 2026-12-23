class_name LifeLossFlash extends ColorRect


# Red glow from the screen edges when the local team loses
# lives. Stronger the more lives are lost at once, so a leaking
# boss hits harder than a single creep. Leaks close together
# add up instead of restarting the flash.
#
# NOTE: purely visual.

const FADE_TIME: float = 0.6
const STRENGTH_MIN: float = 0.45
# Lives lost (percent) for a full strength flash
const LIVES_FOR_FULL: float = 10.0

const SHADER_CODE: String = "
shader_type canvas_item;

uniform float strength = 0.0;
uniform vec4 glow_color : source_color = vec4(0.85, 0.02, 0.02, 1.0);

void fragment() {
//	Distance to the nearest edge, 0 at the edge
	vec2 d = min(UV, 1.0 - UV);
//	The glow reaches further in along the short side
	d.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float edge = min(d.x, d.y);
	float glow = 1.0 - smoothstep(0.0, 0.18, edge);
	COLOR = vec4(glow_color.rgb, glow * glow * 0.75 * strength);
}
"

var _strength: float = 0.0


func _ready():
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	color = Color.WHITE
	var shader: Shader = Shader.new()
	shader.code = SHADER_CODE
	var shader_material: ShaderMaterial = ShaderMaterial.new()
	shader_material.shader = shader
	material = shader_material
	visible = false

	EventBus.local_team_lost_lives.connect(_on_local_team_lost_lives)


func _process(delta: float):
	if _strength <= 0.0:
		return

	_strength = maxf(0.0, _strength - delta / FADE_TIME)
	_update()


func get_strength() -> float:
	return _strength


func _update():
	visible = _strength > 0.0
	(material as ShaderMaterial).set_shader_parameter("strength", _strength)


func _on_local_team_lost_lives(amount: float):
	var flash: float = clampf(STRENGTH_MIN + (1.0 - STRENGTH_MIN) * amount / LIVES_FOR_FULL, STRENGTH_MIN, 1.0)
	_strength = minf(1.0, maxf(_strength, flash) + flash * 0.25)
	_update()
