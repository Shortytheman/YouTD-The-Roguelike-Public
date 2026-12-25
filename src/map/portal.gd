class_name Portal extends Node2D


# The portal where creeps leave the map, from the art in
# art/map/portal/:
# - a rune ring lying flat on the ground
# - a vortex spinning inside it, drawn additive so it glows
# - a slow pulse of light and a few rising sparks
#
# Both images are drawn seen from above, so they're squashed
# to the isometric view. Rotation happens inside the squash, so
# the vortex spins flat on the ground.
#
# NOTE: purely visual.

const RING_PATH: String = "res://art/map/portal/portal_ring_keyed.png"
const VORTEX_PATH: String = "res://art/map/portal/portal_vortex.png"
# Width of the ring on screen
const SIZE: float = 780.0
const SPIN_SPEED: float = 0.6
const PULSE_SPEED: float = 1.7

# Width of the ring on screen, SIZE unless the map sets another
# (meta "portal_size" on the old portal)
var _size: float = SIZE
var _vortex: Sprite2D
var _time: float = 0.0


# Replaces the old portal effect with this one, if the art is
# there
static func replace(old_portal: Node2D) -> bool:
	if !ResourceLoader.exists(RING_PATH) || !ResourceLoader.exists(VORTEX_PATH):
		return false

	var portal: Portal = Portal.new()
	portal.position = old_portal.position
	portal._size = old_portal.get_meta("portal_size", SIZE)
	portal.z_index = 1
	old_portal.add_sibling(portal)
	old_portal.queue_free()

	return true


func _ready():
	var ring_texture: Texture2D = load(RING_PATH)
	var vortex_texture: Texture2D = load(VORTEX_PATH)

	var flat: Node2D = Node2D.new()
	flat.scale = Vector2(1.0, 0.5)
	add_child(flat)

	var additive: CanvasItemMaterial = CanvasItemMaterial.new()
	additive.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_vortex = Sprite2D.new()
	_vortex.texture = vortex_texture
	_vortex.material = additive
	_vortex.scale = Vector2.ONE * _size * 0.78 / vortex_texture.get_width()
	flat.add_child(_vortex)

#	The ring is made of stones lying on the ground
	var shadow: Sprite2D = Sprite2D.new()
	shadow.texture = ring_texture
	shadow.modulate = Color(0, 0, 0, 0.5)
	shadow.scale = Vector2.ONE * _size * 1.02 / ring_texture.get_width()
	shadow.position = Vector2(0, _size * 0.022)
	flat.add_child(shadow)

	var ring: Sprite2D = Sprite2D.new()
	ring.texture = ring_texture
	ring.scale = Vector2.ONE * _size / ring_texture.get_width()
	flat.add_child(ring)

	var sparks: CPUParticles2D = CPUParticles2D.new()
	sparks.amount = 18
	sparks.lifetime = 2.2
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	sparks.emission_sphere_radius = _size * 0.25
	sparks.direction = Vector2.UP
	sparks.spread = 15.0
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = 30.0
	sparks.initial_velocity_max = 70.0
	sparks.scale_amount_min = 3.0
	sparks.scale_amount_max = 6.0
	sparks.color = Color(0.75, 0.55, 1.0, 0.8)
	var fade: Gradient = Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0.9))
	fade.set_color(1, Color(1, 1, 1, 0))
	sparks.color_ramp = fade
	sparks.material = additive
	add_child(sparks)


func _process(delta: float):
	_time += delta
	_vortex.rotation -= SPIN_SPEED * delta
	var pulse: float = 0.8 + 0.2 * sin(_time * PULSE_SPEED)
	_vortex.modulate = Color(pulse, pulse, pulse)
