class_name TitleBackground extends TextureRect


# The painting behind the title menu. It lives a little: see
# title_background.gdshader, plus embers over the fire. Stands
# still when visual effects are turned off in the settings, and
# is calmer behind an open window.

const FIRE_POSITION: Vector2 = Vector2(0.222, 0.60)
const FLASH_PAUSE_MIN: float = 5.0
const FLASH_PAUSE_MAX: float = 11.0
const CALM_STRENGTH: float = 0.5

var _embers: CPUParticles2D
var _flash_tween: Tween
var _is_calm: bool = false
var _strength: float = -1


#########################
###     Built-in      ###
#########################

func _ready():
	material = ShaderMaterial.new()
	material.shader = preload("res://src/ui/title_screen/title_background.gdshader")
	material.set_shader_parameter("painting", texture)
	stretch_mode = TextureRect.STRETCH_SCALE
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE

	_embers = _make_embers()
	add_child(_embers)
	resized.connect(_on_resized)
	_on_resized()
	_update_strength()
	Settings.changed.connect(_update_strength)
	_flash_later()


#########################
###       Public      ###
#########################

func set_calm(value: bool):
	_is_calm = value
	_update_strength()


#########################
###      Private      ###
#########################

func _update_strength():
	var strength: float = 0.0
	if Settings.get_bool_setting(Settings.ENABLE_VFX):
		strength = CALM_STRENGTH if _is_calm else 1.0
	if strength == _strength:
		return

	_strength = strength
	material.set_shader_parameter("strength", strength)
	_embers.emitting = strength > 0


func _on_resized():
	if size.x <= 0 || texture == null:
		return

	material.set_shader_parameter("rect_size", size)
#	Same place in the painting as the shader's
	var picture: Vector2 = texture.get_size()
	var picture_scale: float = maxf(size.x / picture.x, size.y / picture.y)
	_embers.position = size / 2 + (FIRE_POSITION - Vector2(0.5, 0.5)) * picture * picture_scale


func _make_embers() -> CPUParticles2D:
	var embers: CPUParticles2D = CPUParticles2D.new()
	embers.amount = 14
	embers.lifetime = 4.0
	embers.lifetime_randomness = 0.4
	embers.preprocess = 4.0
	embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	embers.emission_rect_extents = Vector2(70, 14)
	embers.direction = Vector2(0.15, -1)
	embers.spread = 16
	embers.gravity = Vector2(6, -14)
	embers.initial_velocity_min = 40
	embers.initial_velocity_max = 95
	embers.scale_amount_min = 0.05
	embers.scale_amount_max = 0.13
	embers.texture = preload("res://art/ui/shapes/soft_dot.png")
	var colors: Gradient = Gradient.new()
	colors.set_color(0, Color(1.0, 0.75, 0.35, 0.0))
	colors.set_color(1, Color(0.8, 0.15, 0.05, 0.0))
	colors.add_point(0.15, Color(1.0, 0.72, 0.32, 0.95))
	colors.add_point(0.6, Color(1.0, 0.42, 0.12, 0.7))
	embers.color_ramp = colors
	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	embers.material = additive

	return embers


# Two short flashes on the storm tower, every few seconds
func _flash_later():
	_flash_tween = create_tween()
	_flash_tween.tween_interval(randf_range(FLASH_PAUSE_MIN, FLASH_PAUSE_MAX))
	_flash_tween.tween_method(_set_flash, 0.0, 0.8, 0.06)
	_flash_tween.tween_method(_set_flash, 0.8, 0.1, 0.08)
	_flash_tween.tween_method(_set_flash, 0.1, 1.0, 0.05)
	_flash_tween.tween_method(_set_flash, 1.0, 0.0, 0.25)
	_flash_tween.tween_callback(_flash_later)


func _set_flash(value: float):
	material.set_shader_parameter("flash", value)
