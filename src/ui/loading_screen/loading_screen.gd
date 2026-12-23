class_name LoadingScreen extends CanvasLayer


# Shown from pressing Start until the game is ready: a picture
# with a loading bar at the bottom. It takes over switching from
# the title screen to the game scene, so that it can update the
# bar between the steps.
#
# The game scene is loaded in the background while the title
# screen is open (see preload_game_scene()), so loading it at
# boot doesn't slow down starting the game. If Start is pressed
# before it's done, the bar shows how far that is.
#
# NOTE: building the game scene blocks the game, so the screen
# can't be redrawn while a step runs. The bar moves in steps
# between them and creeps on while the game waits for the first
# timeslot.


# The loading picture, as PNG or JPG. Until it's there, the
# title screen's picture with the logo is shown.
# The game is ready and the screen starts fading out. The game
# scene starts its intro camera on this.
signal fade_started()

const ART_PATHS: Array[String] = ["res://art/title/loading_screen.png", "res://art/title/loading_screen.jpg"]
const FALLBACK_ART_PATH: String = "res://art/title/title_background.png"
const LOGO_PATH: String = "res://art/title/title_logo_keyed.png"
const GAME_SCENE_PATH: String = "res://src/game_scene/game_scene.tscn"
const LAYER: int = 128
const BAR_WIDTH_RATIO: float = 0.6
const BAR_HEIGHT: int = 30
const BAR_BOTTOM_MARGIN: int = 90
const FILL_COLOR_LEFT: Color = Color(0.85, 0.45, 0.1)
const FILL_COLOR_RIGHT: Color = Color(1.0, 0.82, 0.3)
const BORDER_COLOR: Color = Color(0.78, 0.62, 0.32)
const STEP_TIME: float = 0.25
const FADE_TIME: float = 0.35
# While waiting for the first timeslot, the bar creeps this far
# towards the end, never all the way
const WAIT_CREEP: float = 0.1
const WAIT_CREEP_TIME: float = 1.5

const TIP_LIST: Array[String] = [
	"Hold Shift while you build to place the same tower again.",
	"Press F to jump to where your towers are shooting.",
	"Hover the armor type in the Wave panel to see which attacks beat it.",
	"Gold you keep earns interest after every wave.",
	"Choose a boon after every boss wave. The merchant visits every 24 waves.",
	"Hybrid towers count for both of their elements.",
	"A tower at max level can ascend with the star next to its level.",
	"The Horadric Cube in the item stash merges items into better ones.",
	"Autooil sends new oils of one type straight to a tower.",
	"Winning a run with your newest worker unlocks new workers.",
	"Keys 1, 2 and 3 change the game speed.",
	"Oils stay on a tower for good, items can be moved to another tower.",
]

var _root: Control
var _bar: ProgressBar
var _stage_label: Label
var _bar_tween: Tween = null

# NOTE: kept once loaded, so the next game starts right away
static var _game_scene_scene: PackedScene = null


#########################
###       Static      ###
#########################

# Starts loading the game scene in the background, if it isn't
# loaded or loading already
static func preload_game_scene():
	if _game_scene_scene != null:
		return

	if ResourceLoader.load_threaded_get_status(GAME_SCENE_PATH) == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(GAME_SCENE_PATH, "PackedScene")


# Shows the loading screen and switches to the game scene
static func load_game(tree: SceneTree):
	var loading_screen: LoadingScreen = LoadingScreen.new()
	tree.root.add_child(loading_screen)
	loading_screen._load_game()


#########################
###     Built-in      ###
#########################

func _init():
	layer = LAYER
	name = "LoadingScreen"

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
#	NOTE: block clicks on the game below until it's ready
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_root)

	var black: ColorRect = ColorRect.new()
	black.color = Color.BLACK
	black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(black)

	var art_path: String = FALLBACK_ART_PATH
	for path in ART_PATHS:
		if ResourceLoader.exists(path):
			art_path = path
	var art: TextureRect = TextureRect.new()
	art.texture = load(art_path)
	art.set_anchors_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_root.add_child(art)

#	Darkens the bottom so the bar stands out on any picture
	var shade_gradient: Gradient = Gradient.new()
	shade_gradient.set_color(0, Color(0, 0, 0, 0))
	shade_gradient.set_color(1, Color(0, 0, 0, 0.8))
	var shade_texture: GradientTexture2D = GradientTexture2D.new()
	shade_texture.gradient = shade_gradient
	shade_texture.fill_from = Vector2(0, 0)
	shade_texture.fill_to = Vector2(0, 1)
	var shade: TextureRect = TextureRect.new()
	shade.texture = shade_texture
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_left = 0
	shade.anchor_right = 1
	shade.anchor_top = 0.6
	shade.anchor_bottom = 1
	_root.add_child(shade)

#	The logo only goes on the title screen's picture, a picture
#	made for loading is shown as it is
	if art_path == FALLBACK_ART_PATH:
		var logo: TextureRect = TextureRect.new()
		logo.texture = load(LOGO_PATH)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		logo.anchor_left = 0.3
		logo.anchor_right = 0.7
		logo.anchor_top = 0.04
		logo.anchor_bottom = 0.3
		_root.add_child(logo)

	var bottom: VBoxContainer = VBoxContainer.new()
	bottom.anchor_left = (1.0 - BAR_WIDTH_RATIO) / 2
	bottom.anchor_right = 1.0 - (1.0 - BAR_WIDTH_RATIO) / 2
	bottom.anchor_top = 1
	bottom.anchor_bottom = 1
	bottom.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bottom.offset_bottom = -BAR_BOTTOM_MARGIN
	bottom.add_theme_constant_override("separation", 12)
	_root.add_child(bottom)

	_stage_label = Label.new()
	_stage_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_label.add_theme_font_size_override("font_size", 30)
	_stage_label.add_theme_color_override("font_color", Color(0.95, 0.88, 0.7))
	_stage_label.add_theme_color_override("font_outline_color", Color.BLACK)
	_stage_label.add_theme_constant_override("outline_size", 6)
	bottom.add_child(_stage_label)

	_bar = ProgressBar.new()
	_bar.custom_minimum_size.y = BAR_HEIGHT
	_bar.max_value = 1.0
	_bar.step = 0.0
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", _make_bar_background())
	_bar.add_theme_stylebox_override("fill", _make_bar_fill())
	bottom.add_child(_bar)

	var tip: Label = Label.new()
	tip.text = "Tip: " + TIP_LIST.pick_random()
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.add_theme_font_size_override("font_size", 26)
	tip.add_theme_color_override("font_outline_color", Color.BLACK)
	tip.add_theme_constant_override("outline_size", 6)
	bottom.add_child(tip)


#########################
###       Public      ###
#########################

func get_progress() -> float:
	return _bar.value


#########################
###      Private      ###
#########################

func _load_game():
	var tree: SceneTree = get_tree()

	_set_step(0.02, "Preparing the battlefield")
#	NOTE: wait until the loading screen is on screen before the
#	steps which block the game
	await RenderingServer.frame_post_draw

#	NOTE: the old scene is freed completely before the new one
#	is made. When restarting a run, the old game scene's nodes
#	are still connected to global signals until they're freed,
#	and the new game would call them.
	var old_scene: Node = tree.current_scene
	if old_scene != null:
		tree.root.remove_child(old_scene)
		old_scene.queue_free()
		await tree.process_frame

#	Wait for the background load, the bar shows its progress
	preload_game_scene()
	while _game_scene_scene == null:
		var progress: Array = []
		var status: ResourceLoader.ThreadLoadStatus = ResourceLoader.load_threaded_get_status(GAME_SCENE_PATH, progress)
		match status:
			ResourceLoader.THREAD_LOAD_LOADED:
				_game_scene_scene = ResourceLoader.load_threaded_get(GAME_SCENE_PATH)
			ResourceLoader.THREAD_LOAD_IN_PROGRESS:
				_bar.value = lerpf(0.02, 0.3, progress[0])
				await tree.process_frame
			_:
				push_error("Loading the game scene in the background failed, loading it now")
				_game_scene_scene = load(GAME_SCENE_PATH)

	var game_scene: Node = _game_scene_scene.instantiate()

	_set_step(0.35, "Building the map")
	await RenderingServer.frame_post_draw

	tree.root.add_child(game_scene)
	tree.current_scene = game_scene
#	NOTE: if the game closes before it's ready, for example when
#	a multiplayer game fails to connect, don't stay on top of
#	the title screen
	game_scene.tree_exiting.connect(queue_free)

	_set_step(0.85, "Opening the portal")
	_animate_to(0.85 + WAIT_CREEP, WAIT_CREEP_TIME)
	await EventBus.received_first_timeslot

	_stage_label.text = "Ready"
	_animate_to(1.0, STEP_TIME)
	await _bar_tween.finished
	fade_started.emit()
	var fade: Tween = create_tween()
	fade.tween_property(_root, "modulate:a", 0.0, FADE_TIME)
	await fade.finished
	queue_free()


# Puts the bar at the start of a step right away, so it shows
# while the step blocks the game
func _set_step(progress: float, text: String):
	if _bar_tween != null:
		_bar_tween.kill()
	_bar.value = progress
	_stage_label.text = text


func _animate_to(progress: float, duration: float):
	if _bar_tween != null:
		_bar_tween.kill()
	_bar_tween = create_tween()
	_bar_tween.tween_property(_bar, "value", progress, duration).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _make_bar_background() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.05, 0.07, 0.9)
	style.border_color = BORDER_COLOR
	style.set_border_width_all(2)
	style.set_corner_radius_all(6)
	style.shadow_color = Color(0, 0, 0, 0.6)
	style.shadow_size = 6

	return style


func _make_bar_fill() -> StyleBoxTexture:
	var gradient: Gradient = Gradient.new()
	gradient.set_color(0, FILL_COLOR_LEFT)
	gradient.set_color(1, FILL_COLOR_RIGHT)
	var texture: GradientTexture2D = GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 256
	texture.height = 4
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	style.content_margin_left = 3
	style.content_margin_right = 3
	style.expand_margin_left = -3
	style.expand_margin_right = -3
	style.expand_margin_top = -3
	style.expand_margin_bottom = -3

	return style
