extends SceneTree


# Pictures of the maps without starting a game.
#
# Check pictures (the whole map, and with --near=1 its places
# and some walls as big as in the game), saved as map_00.png
# and so on:
#   godot --windowed --path <project> --script res://tools/map_art/render_maps.gd -- --out=<folder> [--maps=0,5,-1] [--near=1]
#
# Maps as in MapLadder, -1 = classic, -2 = classic for LAN.
#
# The pictures for the map picker, saved in art/map/previews/:
#   godot --windowed --path <project> --script res://tools/map_art/render_maps.gd -- --previews=1 [--maps=0,5,-1]

const SIZE: Vector2i = Vector2i(1920, 1080)
const PREVIEW_SIZE: Vector2i = Vector2i(720, 405)


func _initialize():
	_run.call_deferred()


func _run():
#	NOTE: loaded here because the autoloads aren't there yet when
#	this script is compiled
	var studio: GDScript = load("res://tools/map_art/map_studio.gd")
	if !studio.can_instantiate():
		quit(1)

		return
	var args: Dictionary = {}
	for arg in OS.get_cmdline_user_args():
		args[arg.get_slice("=", 0).trim_prefix("--")] = arg.get_slice("=", 1)
	var out: String = args.get("out", "user://maps")
	DirAccess.make_dir_recursive_absolute(out)
	var previews: bool = args.has("previews")
	var maps: Array = Array(args["maps"].split(",")).map(func(s): return int(s)) if args.has("maps") else range(-1 if previews else -2, 16)

	for map_index in maps:
		var start: int = Time.get_ticks_msec()
		var view: SubViewport = studio.make_view(map_index, SIZE)
		root.add_child(view)
		studio.finish(view)
		var load_time: int = Time.get_ticks_msec() - start
		if previews:
			await _take_preview(studio, view, map_index)
			view.queue_free()
			await process_frame
			continue
		var area: Rect2 = studio.get_camera_area(view)
		var name: String = "%s/map_%s" % [out, "%02d" % map_index if map_index >= 0 else "classic%d" % -map_index]
		studio.look_at(view, area)
#		Some time for smoke and sparks to build up
		for i in range(40):
			await process_frame
		view.get_texture().get_image().save_png(name + ".png")
		if args.has("near"):
			await _shoot_places(studio, view, name)
		print("MAP %d %s, loaded in %d ms, area %s" % [map_index, name.get_file(), load_time, area])
		view.queue_free()
		await process_frame
	quit()


func _shoot_places(studio: GDScript, view: SubViewport, name: String):
	var props: Node2D = studio.get_map(view).get_node("MapProps")
	var spots: Array = []
	for place in props._places:
		spots.append([place[0], place[1] + Vector2(0, -60)])
#	Walls by the road, and the portal
	var rects: Array = props._wall_rects
	for i in range(0, rects.size(), maxi(1, rects.size() / 5)):
		spots.append(["wall", rects[i].get_center()])
	for node in view.get_node("World/EffectsContainer").get_children():
		spots.append(["portal", node.position])
	for i in range(spots.size()):
		studio.look_at(view, Rect2(spots[i][1] - Vector2(800, 450), Vector2(1600, 900)))
		for frame in range(3):
			await process_frame
		var image: Image = view.get_texture().get_image()
		image.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		image.save_png("%s_%02d_%s.png" % [name, i, spots[i][0]])


# The road fills the picture, bright, with an arrow where the
# creeps come in and a bigger portal
func _take_preview(studio: GDScript, view: SubViewport, map_index: int):
	var map: Node2D = studio.get_map(view)
	var material: ShaderMaterial = map.get_node("MapPainter").material
	material.set_shader_parameter("road_light", 1.65)
	material.set_shader_parameter("road_shadow", 0.7)
	material.set_shader_parameter("exposure", 1.6)
	material.set_shader_parameter("cloud_shadow", 0.0)
#	The land a bit darker than the road
	material.set_shader_parameter("wild_tint", material.get_shader_parameter("wild_tint") * 0.8)
	for layer in ["_wild_layer", "_build_layer"]:
		map.get_node("MapProps").get(layer).modulate = Color(0.82, 0.82, 0.82)
	var path: Path2D = view.get_node("World/PathContainer/Ground0")
	var points: PackedVector2Array = path.curve.get_baked_points()
	var area: Rect2 = Rect2(points[0], Vector2.ZERO)
	for point in points:
		area = area.expand(point)
	area = area.grow_individual(620, 380, 620, 460)
#	The classic maps' creeps start far outside
	area = area.intersection(studio.get_camera_area(view).grow(700))
#	What the picture is wide, on the ground: arrow and portal are
#	the same size in every picture
	var width: float = maxf(area.size.x, area.size.y * PREVIEW_SIZE.x / PREVIEW_SIZE.y)
	_add_arrow(view, path.curve, area, width * 0.031)
	for node in view.get_node("World/EffectsContainer").get_children():
		node.scale = Vector2.ONE * maxf(1.0, width * 0.085 / 460.0)
#		The vortex is light added to the ground, too much on the
#		bright road
		var dark: Polygon2D = Polygon2D.new()
		var ring: PackedVector2Array = []
		for i in range(32):
			ring.append(Vector2.from_angle(i * TAU / 32) * Vector2(1.0, 0.5) * 230.0)
		dark.polygon = ring
		dark.color = Color(0.1, 0.05, 0.2)
		dark.show_behind_parent = true
		node.add_child(dark)
	studio.look_at(view, area)
	for i in range(30):
		await process_frame
	var image: Image = view.get_texture().get_image()
	image.resize(PREVIEW_SIZE.x, PREVIEW_SIZE.y, Image.INTERPOLATE_LANCZOS)
	image.convert(Image.FORMAT_RGB8)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/map/previews"))
	image.save_jpg(load("res://src/map/map_preview.gd").get_picture_path(map_index), 0.9)
	print("MAP %d preview" % map_index)


# Where the creeps come into the picture, flat on the ground: its
# sides run along the grid
func _add_arrow(view: SubViewport, curve: Curve2D, area: Rect2, size: float):
	var start: float = 0.0
	while start < curve.get_baked_length() && !area.grow(-size * 2.0).has_point(curve.sample_baked(start)):
		start += 40.0
	start += size
	var along: Vector2 = (curve.sample_baked(start + 60.0) - curve.sample_baked(start - 60.0)).normalized()
	var across: Vector2 = Vector2(-along.x, along.y)
	var entry: Polygon2D = Polygon2D.new()
	entry.polygon = PackedVector2Array([along * size * 1.5, -along * size * 0.9 + across * size, -along * size * 0.25, -along * size * 0.9 - across * size])
	entry.position = curve.sample_baked(start)
	entry.color = Color(1.0, 0.8, 0.3)
	entry.z_index = 50
	var outline: Line2D = Line2D.new()
	outline.points = entry.polygon
	outline.closed = true
	outline.width = size * 0.16
	outline.default_color = Color(0.12, 0.07, 0.02)
	entry.add_child(outline)
	view.get_node("World").add_child(entry)
