extends RefCounted


# Shared helpers for the tower art tools.


# "res://src/towers/tower_sprites/tiny_shrub_1.tscn" -> "tiny_shrub"
static func get_family_slug(sprite_path: String) -> String:
	var base_name: String = sprite_path.get_file().get_basename()
	var last_underscore: int = base_name.rfind("_")
	if last_underscore == -1:
		return base_name

	return base_name.substr(0, last_underscore)


# How magenta a pixel is (min(red, blue) - green) when it's
# pure background, and when it's fully the tower. In between
# is partly transparent. JPG noise keeps the background a bit
# below 1.
const MAGENTA_FULL: float = 0.85
const MAGENTA_NONE: float = 0.12
# How far (in pixels) frames of an animation are searched
# to line up their foundations
const FOUNDATION_SEARCH: int = 45
# Distance counted when an outline point has no match
const OUTLINE_MISSING: int = 1000
# Above the platform's side corners its outline narrows. When
# it is this many pixels narrower than the widest row so
# far, the corners have been found.
const PLATFORM_NARROWING: int = 12
# How far (part of a cell) cut-off effects fade out, see
# soften_straight_cuts()
const CUT_FADE: float = 0.3
# remove_background(): how different from the background a
# pixel must be to show at all, and to be fully opaque
const BACKGROUND_NOISE: float = 0.1
const BACKGROUND_SOLID: float = 0.45
const BACKGROUND_CHANNEL_NOISE: float = 0.06
# A border color covering at least this part of the border is
# a background, see get_background_colors()
const BACKGROUND_SHARE: float = 0.12
# Cuts at a grid column: within this many pixels of it. Every
# cut: at least this part of a cell long
const CUT_GRID_TOLERANCE: int = 6
const CUT_MIN_RUN: float = 0.25
# Vertical cuts are short: thin beams and bolts hitting the
# side of a frame
const CUT_MIN_RUN_VERTICAL: float = 0.06
# Empty this many pixels past the last glow pixel of a cut
const CUT_EDGE_GAP: int = 3
const CUT_WOBBLE: int = 2
# A frame is mirrored back when it differs from the mirrored
# idle frame less than this part of how much it differs from
# the idle frame (and differs at least this much from it)
const MIRRORED_FRAME_RATIO: float = 0.75
const MIRRORED_MIN_DIFFERENCE: float = 0.15


# Colors of each element's glows, smoke and mist, compared to
# their green: Vector3(most red, most blue, least blue), INF
# or 0 for no limit. A pixel with a pink or purple tint is
# then made just transparent enough to fit, because image
# generators tint glows and mist with the magenta behind
# them. Ice and storm mist is light blue or grey (never
# greener than blue), nature glows are green, fire and iron
# glows are orange or yellow. Astral and darkness have real
# purple glows, so they aren't limited.
# A hybrid tower ("fire+ice", see HybridTowers) gets the looser
# limit of its two elements, so the colors of both stay. Then
# the general rule still removes the magenta tint. A pair with
# astral or darkness isn't limited at all.
const ELEMENT_TINT_LIMITS: Dictionary = {
	"ice": Vector3(0.9, INF, 1.0),
	"storm": Vector3(0.9, INF, 1.0),
	"nature": Vector3(1.0, 1.0, 0.0),
	"fire": Vector3(INF, 1.0, 0.0),
	"iron": Vector3(INF, 1.0, 0.0),
}


# Image files that already have transparency don't need the
# magenta removed (for example frames cut out by
# split_tower_sheets.gd)
static func is_keyed(img: Image) -> bool:
	return img.detect_alpha() != Image.ALPHA_NONE


# Makes a solid magenta background transparent, with soft
# edges, and removes the magenta tint from edge pixels.
# "element" picks the glow colors, see ELEMENT_TINT_LIMITS.
static func remove_magenta(img: Image, trim: bool = true, element: String = "") -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var limits: Vector3 = ELEMENT_TINT_LIMITS.get(element, Vector3(INF, INF, 0.0))
	var has_limits: bool = ELEMENT_TINT_LIMITS.has(element)
	if element.contains("+"):
		var parts: PackedStringArray = element.split("+")
		has_limits = ELEMENT_TINT_LIMITS.has(parts[0]) && ELEMENT_TINT_LIMITS.has(parts[1])
		if has_limits:
			var a: Vector3 = ELEMENT_TINT_LIMITS[parts[0]]
			var b: Vector3 = ELEMENT_TINT_LIMITS[parts[1]]
			limits = Vector3(maxf(a.x, b.x), maxf(a.y, b.y), minf(a.z, b.z))

	for y in range(h):
		for x in range(w):
			var c: Color = img.get_pixel(x, y)
#			Treat the pixel as the real color mixed with magenta:
#			the more magenta, the more transparent. This keeps
#			see-through mist and glows, without the purple tint.
			var magenta: float = minf(c.r, c.b) - c.g
			var alpha: float = clampf((MAGENTA_FULL - magenta) / (MAGENTA_FULL - MAGENTA_NONE), 0.0, 1.0)

#			A tinted pixel (also a solid one) is the element's
#			glow color with magenta showing through. Unmixed with
#			alpha a, red is (r - (1 - a)) / a, so red <= limit *
#			green means a <= 1 - r + limit * g. Same for blue,
#			and blue >= limit * green means a >= 1 - b + limit * g.
#			The unmixed color never has a magenta tint either:
#			min(red, blue) <= green, which is a <= 1 - magenta.
			if magenta > 0.02 && has_limits:
				var start_alpha: float = alpha
				alpha = minf(alpha, 1.0 - magenta)
				if limits.x != INF:
					alpha = minf(alpha, 1.0 - c.r + limits.x * c.g)
				if limits.y != INF:
					alpha = minf(alpha, 1.0 - c.b + limits.y * c.g)
#				NOTE: the least blue wins over the other limits, so
#				grey smoke stays grey instead of turning green
				if limits.z > 0.0:
					alpha = maxf(alpha, minf(start_alpha, 1.0 - c.b + limits.z * c.g))
				alpha = clampf(alpha, 0.0, 1.0)

			if alpha <= 0.01:
				c = Color(0, 0, 0, 0)
			elif alpha < 1.0:
				var background: float = 1.0 - alpha
				c.r = clampf((c.r - background) / alpha, 0, 1)
				c.g = clampf(c.g / alpha, 0, 1)
				c.b = clampf((c.b - background) / alpha, 0, 1)
				c.a = alpha
			else:
				c.a = 1.0
			img.set_pixel(x, y, c)

#	Second pass: remove pink fringe near transparent edges
	var src: Image = img.duplicate()
	for y in range(h):
		for x in range(w):
			var c: Color = src.get_pixel(x, y)
			if c.a <= 0.0:
				continue

			var magenta: float = minf(c.r, c.b) - c.g
			if magenta <= 0.02:
				continue

			var near_edge: bool = false
			for offset in [Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3)]:
				var n: Vector2i = Vector2i(clampi(x + offset.x, 0, w - 1), clampi(y + offset.y, 0, h - 1))
				if src.get_pixelv(n).a < 0.5:
					near_edge = true
					break

			if near_edge:
				c.r -= magenta
				c.b -= magenta
				c.a *= clampf(1.0 - magenta * 1.5, 0.0, 1.0)
				img.set_pixel(x, y, c)

	if !trim:
		return img

	var used: Rect2i = img.get_used_rect()
	if used.size.x == 0 || used.size.y == 0:
		return img

	return img.get_region(used)


# Splits a 2x2 animation sheet on a magenta background into 4
# frames (top-left, top-right, bottom-left, bottom-right).
# The frames are aligned on the tower's foundation, so that
# the tower doesn't jitter if the image generator drew it at
# slightly different spots in each quarter. All returned
# frames have the same size.
static func split_animation_frames(sheet: Image, element: String = "") -> Array:
	var keyed: Image = sheet
	if is_keyed(sheet):
		keyed.convert(Image.FORMAT_RGBA8)
	else:
		keyed = remove_magenta(sheet, false, element)
	var half: Vector2i = keyed.get_size() / 2
	var quarter_list: Array[Rect2i] = [
		Rect2i(Vector2i(0, 0), half),
		Rect2i(Vector2i(half.x, 0), half),
		Rect2i(Vector2i(0, half.y), half),
		Rect2i(half, half),
	]

	var frames: Array = []
	for quarter in quarter_list:
		var quarter_image: Image = keyed.get_region(quarter)
		soften_straight_cuts(quarter_image, Vector2(quarter_image.get_size()))
		frames.append(quarter_image)

#	Shift every frame so its foundation lands where the
#	first frame's foundation is
	var first_outline: Dictionary = _get_foundation_outline(frames[0])
	var shifts: Array = []
	var union: Rect2i = Rect2i()
	for i in range(frames.size()):
		var shift: Vector2i = Vector2i.ZERO if i == 0 else _match_foundation(first_outline, _get_foundation_outline(frames[i]))
		shifts.append(shift)
		var used: Rect2i = frames[i].get_used_rect()
		if used.size == Vector2i.ZERO:
			continue
		var shifted: Rect2i = Rect2i(used.position + shift, used.size)
		union = shifted if union.size == Vector2i.ZERO else union.merge(shifted)

	var result: Array = []
	for i in range(frames.size()):
		var canvas: Image = Image.create(union.size.x, union.size.y, false, Image.FORMAT_RGBA8)
		canvas.fill(Color(0, 0, 0, 0))
		var frame: Image = frames[i]
		canvas.blend_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), shifts[i] - union.position)
		result.append(canvas)

	return result


# Outline of the solid part of a frame (without effects,
# unless skip_effects is false): for
# every column the lowest solid pixel, and for every row the
# leftmost and rightmost solid pixel (-1 where there's none)
static func _get_foundation_outline(frame: Image, skip_effects: bool = true) -> Dictionary:
	var w: int = frame.get_width()
	var h: int = frame.get_height()
	var bottom: PackedInt32Array = PackedInt32Array()
	bottom.resize(w)
	bottom.fill(-1)
	var left: PackedInt32Array = PackedInt32Array()
	left.resize(h)
	left.fill(-1)
	var right: PackedInt32Array = PackedInt32Array()
	right.resize(h)
	right.fill(-1)

	for y in range(h):
		for x in range(w):
			var c: Color = frame.get_pixel(x, y)
			if c.a < 0.5 || (skip_effects && _is_effect(c)):
				continue
			bottom[x] = y
			if left[y] == -1:
				left[y] = x
			right[y] = x

	return {"bottom": bottom, "left": left, "right": right}


# Finds the shift that puts the foundation outline of a frame
# on top of the reference outline. Uses the bottom edge, and
# the left and right edges of the lowest rows (the
# foundation). Takes the median difference, so an effect
# covering part of the outline is outvoted by the rest.
static func _match_foundation(reference: Dictionary, frame: Dictionary, search: int = FOUNDATION_SEARCH) -> Vector2i:
	var ref_bottom: PackedInt32Array = reference["bottom"]
	var lowest: int = -1
	for y in ref_bottom:
		lowest = maxi(lowest, y)
	if lowest == -1:
		return Vector2i.ZERO

#	Rows of the foundation: the lowest part of the reference
	var highest: int = ref_bottom.size()
	for y in ref_bottom:
		if y != -1:
			highest = mini(highest, y)
	var band_top: int = lowest - maxi(8, (lowest - highest) * 3 / 10)

	var best: Vector2i = Vector2i.ZERO
	var best_cost: float = INF
#	Coarse, then fine around the best
	for pass_settings in [[Vector2i.ZERO, search, 2], [null, 2, 1]]:
		var center: Vector2i = best if pass_settings[0] == null else pass_settings[0]
		var radius: int = pass_settings[1]
		var step: int = pass_settings[2]
		for dy in range(-radius, radius + 1, step):
			for dx in range(-radius, radius + 1, step):
				var shift: Vector2i = center + Vector2i(dx, dy)
				var cost: float = _outline_cost(reference, frame, shift, band_top)
				if cost < best_cost:
					best_cost = cost
					best = shift

	return best


# Median distance between the outlines, when the frame is
# moved by "shift"
static func _outline_cost(reference: Dictionary, frame: Dictionary, shift: Vector2i, band_top: int) -> float:
	var diffs: Array[int] = []

	var ref_bottom: PackedInt32Array = reference["bottom"]
	var frame_bottom: PackedInt32Array = frame["bottom"]
	for x in range(ref_bottom.size()):
		if ref_bottom[x] == -1:
			continue
		var fx: int = x - shift.x
		if fx < 0 || fx >= frame_bottom.size() || frame_bottom[fx] == -1:
			diffs.append(OUTLINE_MISSING)
			continue
		diffs.append(absi(ref_bottom[x] - (frame_bottom[fx] + shift.y)))

	for side in ["left", "right"]:
		var ref_side: PackedInt32Array = reference[side]
		var frame_side: PackedInt32Array = frame[side]
		for y in range(maxi(0, band_top), ref_side.size()):
			if ref_side[y] == -1:
				continue
			var fy: int = y - shift.y
			if fy < 0 || fy >= frame_side.size() || frame_side[fy] == -1:
				diffs.append(OUTLINE_MISSING)
				continue
			diffs.append(absi(ref_side[y] - (frame_side[fy] + shift.x)))

	if diffs.is_empty():
		return INF

	diffs.sort()

	return diffs[diffs.size() / 2] + diffs.reduce(func(sum, d): return sum + mini(d, OUTLINE_MISSING), 0) / float(diffs.size() * (OUTLINE_MISSING + 1))


# Attack effects (mist, breath, glows) are see-through, or
# bright and colorful, unlike the stone of the foundation
static func _is_effect(c: Color) -> bool:
	if c.a <= 0.05:
		return false
	if c.a < 0.9:
		return true

	var brightness: float = (c.r + c.g + c.b) / 3.0
	var saturation: float = maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))

	return brightness > 0.55 && saturation > 0.15


# Finds the stone platform the subject stands on: returns its
# left and right corners (x) and its lowest point (y), as
# Vector3i(left, right, bottom). Going up from the platform's
# lowest corner, its outline gets wider until the side
# corners, then narrower (the top face). The widest rows
# before it narrows are the side corners.
static func get_platform(img: Image) -> Vector3i:
#	NOTE: effects aren't skipped, frosty or glowing platform
#	edges would be skipped too. This is the idle frame, so
#	there are hardly any effects.
	var outline: Dictionary = _get_foundation_outline(img, false)
	var bottom_list: PackedInt32Array = outline["bottom"]
	var left_list: PackedInt32Array = outline["left"]
	var right_list: PackedInt32Array = outline["right"]

	var bottom: int = -1
	for y in bottom_list:
		bottom = maxi(bottom, y)
	if bottom == -1:
		return Vector3i(0, img.get_width() - 1, img.get_height() - 1)

	var left: int = img.get_width()
	var right: int = -1
	var best_width: int = 0
	for y in range(bottom, -1, -1):
		if left_list[y] == -1:
			continue
		var width: int = right_list[y] - left_list[y]
		if width > best_width:
			best_width = width
			left = left_list[y]
			right = right_list[y]
		elif width < best_width - PLATFORM_NARROWING:
			break

	return Vector3i(left, right, bottom)


# Image generators cut effects off in a straight line at the
# border of a grid cell (a breath or smoke that just stops),
# and splitting a sheet into frames cuts whatever crosses the
# frame border. Real edges in isometric art are diagonal or
# curved, so only long, straight, sharp edges are treated as
# cuts: content that ends in a horizontal or vertical line
# (at least CUT_MIN_RUN of a cell long), with empty space right
# past it. Those fade out towards the line, with rounded ends,
# so they look like they end on purpose. Nothing else is
# touched.
#
# Vertical cuts are only searched at the frame borders and at
# "vertical_lines" (the sheet's grid columns): buildings and
# light pillars have straight vertical sides. Horizontal cuts
# anywhere, the generator's rows aren't always even.
static func soften_straight_cuts(image: Image, cell_size: Vector2, vertical_lines: Array = []):
	var w: int = image.get_width()
	var h: int = image.get_height()
	var fade: float = maxf(1.0, minf(cell_size.x, cell_size.y) * CUT_FADE)

	var data: PackedByteArray = image.get_data()
	var alpha: PackedByteArray = PackedByteArray()
	alpha.resize(w * h)
	for i in range(w * h):
		alpha[i] = data[i * 4 + 3]

#	factors_all fades everything, factors_glow only glows and
#	mist (for cuts at the bottom of a cell, next to the platform)
	var factors_all: PackedFloat32Array = PackedFloat32Array()
	factors_all.resize(w * h)
	factors_all.fill(1.0)
	var factors_glow: PackedFloat32Array = factors_all.duplicate()
	var found: bool = false

#	[vertical, position, side]: content on "side" of the line
#	(1: higher x/y, -1: lower) ends at "position"
	var line_list: Array = []
	for offset in range(CUT_GRID_TOLERANCE + 1):
		line_list.append([true, offset, 1])
		line_list.append([true, w - 1 - offset, -1])
	for x in vertical_lines:
		for offset in range(-CUT_GRID_TOLERANCE, CUT_GRID_TOLERANCE + 1):
			line_list.append([true, int(x) + offset, 1])
			line_list.append([true, int(x) + offset, -1])
	for y in range(h):
		line_list.append([false, y, 1])
		line_list.append([false, y, -1])

	for line in line_list:
		var vertical: bool = line[0]
		var line_pos: int = line[1]
		var side: int = line[2]
		var size_along: int = h if vertical else w
		var size_across: int = w if vertical else h
		if line_pos < 0 || line_pos >= size_across:
			continue
		var min_run: int = maxi(8, int(cell_size.y * CUT_MIN_RUN_VERTICAL if vertical else cell_size.x * CUT_MIN_RUN))
#		NOTE: something crossing a line has content on both sides,
#		so it is never seen as a cut. Only content that ends
#		right at the line is faded. At the bottom of a cell only
#		glows fade, the platform is close by.
		var fade_all: bool = vertical || side == 1
		var outside: int = line_pos - side * CUT_EDGE_GAP

		var marks: PackedByteArray = PackedByteArray()
		marks.resize(size_along)
		var run: int = 0
		var longest: int = 0
		for along in range(size_along):
#			NOTE: JPG makes a straight cut wobble by a pixel or two,
#			so content up to CUT_WOBBLE pixels from the line counts.
#			Only for vertical cuts, nearly flat edges (a wing) would
#			count as horizontal cuts.
			var is_cut: bool = false
			for j in range((CUT_WOBBLE if vertical else 0) + 1):
				var inside: int = line_pos + side * j
				if inside < 0 || inside >= size_across:
					break
				var inside_index: int = (along * w + inside) if vertical else (inside * w + along)
				if alpha[inside_index] > 76:
					is_cut = true
					break
			if is_cut && outside >= 0 && outside < size_across:
				var outside_index: int = (along * w + outside) if vertical else (outside * w + along)
				is_cut = alpha[outside_index] <= 12
			marks[along] = 1 if is_cut else 0
			run = run + 1 if is_cut else 0
			longest = maxi(longest, run)
		if longest < min_run:
			continue
		_remove_short_runs(marks, min_run)
		found = true

#		Fade by the distance to the cut, which rounds its ends
		var along_distance: PackedFloat32Array = _distance_to_marks(marks)
		for along in range(size_along):
			if along_distance[along] >= fade:
				continue
			for i in range(int(fade) + 1):
				var across: int = line_pos + side * i
				if across < 0 || across >= size_across:
					break
				var distance: float = Vector2(i, along_distance[along]).length()
				if distance >= fade:
					continue
				var index: int = (along * w + across) if vertical else (across * w + along)
				var value: float = smoothstep(0.0, 1.0, distance / fade)
#				NOTE: written directly, packed arrays are copied when
#				changed through another variable
				if fade_all:
					factors_all[index] = minf(factors_all[index], value)
				else:
					factors_glow[index] = minf(factors_glow[index], value)

	if !found:
		return

	for i in range(w * h):
		var factor: float = factors_all[i]
		if factors_glow[i] < factor:
			var c: Color = Color8(data[i * 4], data[i * 4 + 1], data[i * 4 + 2], data[i * 4 + 3])
			if _is_glow(c):
				factor = factors_glow[i]
		if factor < 1.0:
			data[i * 4 + 3] = int(data[i * 4 + 3] * factor)
	image.set_data(w, h, false, Image.FORMAT_RGBA8, data)


# For every index, the distance to the nearest marked index
# (INF if nothing is marked)
static func _distance_to_marks(marks: PackedByteArray) -> PackedFloat32Array:
	var result: PackedFloat32Array = PackedFloat32Array()
	result.resize(marks.size())
	var last: float = -INF
	for i in range(marks.size()):
		if marks[i] == 1:
			last = i
		result[i] = i - last
	last = INF
	for i in range(marks.size() - 1, -1, -1):
		if marks[i] == 1:
			last = i
		result[i] = minf(result[i], last - i)

	return result


# Colored and bright, very bright white, or see-through:
# beams, fire, mist, smoke, sparks
static func _is_glow(c: Color) -> bool:
	var sum: float = c.r + c.g + c.b
	var saturation: float = maxf(c.r, maxf(c.g, c.b)) - minf(c.r, minf(c.g, c.b))

	return (sum >= 1.65 && saturation >= 0.15) || sum >= 2.7 || c.a < 0.85


# Image generators sometimes draw a frame mirrored (the tower
# facing the other way). Finds frames that look more like the
# mirrored idle frame than the idle frame and mirrors them
# back, around the platform's center. Returns the frames,
# all the same size, and prints which were fixed.
static func fix_mirrored_frames(frames: Array, name: String) -> Array:
	var idle: Image = frames[0]
	var platform: Vector3i = get_platform(idle)
	var center_x: float = (platform.x + platform.y) / 2.0

#	Pad all frames so the platform's center is the middle of
#	the image, then mirroring the whole image mirrors around
#	the platform and nothing is cut off
	var half_width: int = ceili(maxf(center_x + 1, idle.get_width() - center_x))
	var pad_left: int = half_width - roundi(center_x)
	var padded_width: int = half_width * 2
	var result: Array = []
	for frame in frames:
		var padded: Image = Image.create(padded_width, frame.get_height(), false, Image.FORMAT_RGBA8)
		padded.fill(Color(0, 0, 0, 0))
		padded.blit_rect(frame, Rect2i(Vector2i.ZERO, frame.get_size()), Vector2i(pad_left, 0))
		result.append(padded)

	var idle_mirrored: Image = result[0].duplicate()
	idle_mirrored.flip_x()
	for i in range(1, result.size()):
		var same: float = _shape_difference(result[0], result[i])
		var mirrored: float = _shape_difference(idle_mirrored, result[i])
		if mirrored < same * MIRRORED_FRAME_RATIO && same > MIRRORED_MIN_DIFFERENCE:
			result[i].flip_x()
			print("  %s: frame %d was drawn mirrored, mirrored it back" % [name, i + 1])

	return result


# How different the solid shapes of two images are, from 0
# (same) to 1 (no overlap)
static func _shape_difference(a: Image, b: Image) -> float:
	var both: int = 0
	var either: int = 0
	for y in range(0, a.get_height(), 3):
		for x in range(0, a.get_width(), 3):
			var in_a: bool = _is_solid(a.get_pixel(x, y))
			var in_b: bool = _is_solid(b.get_pixel(x, y))
			if in_a || in_b:
				either += 1
			if in_a && in_b:
				both += 1

	return 1.0 - float(both) / maxi(1, either)


static func _is_solid(c: Color) -> bool:
	return c.a > 0.5 && !_is_effect(c)



# Unmarks runs of marks shorter than "min_length" (noise, a
# single spark that happens to touch the grid line)
static func _remove_short_runs(marks: PackedByteArray, min_length: int):
	var run_start: int = -1
	for i in range(marks.size() + 1):
		var marked: bool = i < marks.size() && marks[i] == 1
		if marked && run_start == -1:
			run_start = i
		elif !marked && run_start != -1:
			if i - run_start < min_length:
				for j in range(run_start, i):
					marks[j] = 0
			run_start = -1


# The background color of a sheet: the most common color along
# its borders. Image generators don't always use the asked for
# pure magenta (sometimes a dark purple).
static func get_background_color(img: Image) -> Color:
	var counts: Dictionary = {}
	var w: int = img.get_width()
	var h: int = img.get_height()
	var border: Array[Vector2i] = []
	for x in range(0, w, 3):
		border.append(Vector2i(x, 2))
		border.append(Vector2i(x, h - 3))
	for y in range(0, h, 3):
		border.append(Vector2i(2, y))
		border.append(Vector2i(w - 3, y))

	var best_key: Vector3i = Vector3i.ZERO
	var best_count: int = 0
	var sums: Dictionary = {}
	for p in border:
		var c: Color = img.get_pixelv(p)
#		NOTE: grouped in steps of 16, JPG noise varies a bit
		var key: Vector3i = Vector3i(c.r8 / 16, c.g8 / 16, c.b8 / 16)
		counts[key] = counts.get(key, 0) + 1
		sums[key] = sums.get(key, Vector3.ZERO) + Vector3(c.r, c.g, c.b)
		if counts[key] > best_count:
			best_count = counts[key]
			best_key = key

	var average: Vector3 = sums[best_key] / best_count

	return Color(average.x, average.y, average.z)


# Removes a solid background of any color: every pixel is
# taken as an object color mixed with the background, with the
# least opacity that explains its color. Glows over the
# background stay see-through. For pure magenta backgrounds
# remove_magenta() is better, it knows the element's glow
# colors.
static func remove_background(img: Image, background: Color) -> Image:
	img.convert(Image.FORMAT_RGBA8)
	var w: int = img.get_width()
	var h: int = img.get_height()
	var data: PackedByteArray = img.get_data()
	var bg: Array[float] = [background.r, background.g, background.b]

	for i in range(w * h):
		var c: Array[float] = [data[i * 4] / 255.0, data[i * 4 + 1] / 255.0, data[i * 4 + 2] / 255.0]
		var min_alpha: float = 0.0
		for k in range(3):
			var diff: float = c[k] - bg[k]
#			NOTE: small differences are JPG noise. Without this a
#			background channel near 0 turns every bit of noise
#			into a fully opaque pixel.
			if absf(diff) < BACKGROUND_CHANNEL_NOISE:
				continue
			if diff > 0:
				min_alpha = maxf(min_alpha, diff / maxf(0.25, 1.0 - bg[k]))
			else:
				min_alpha = maxf(min_alpha, -diff / maxf(0.25, bg[k]))

#		NOTE: colors close to the background (JPG noise) are
#		background, and object colors similar to the background
#		are still mostly opaque
		var alpha: float = smoothstep(BACKGROUND_NOISE, BACKGROUND_SOLID, min_alpha)
		if alpha <= 0.01:
			data[i * 4 + 3] = 0
			continue

		for k in range(3):
			var unmixed: float = clampf(bg[k] + (c[k] - bg[k]) / alpha, 0.0, 1.0)
			data[i * 4 + k] = int(unmixed * 255)
		data[i * 4 + 3] = int(alpha * 255)

	img.set_data(w, h, false, Image.FORMAT_RGBA8, data)

	return img


# True if the color is (close to) pure magenta
static func is_magenta(c: Color) -> bool:
	return c.r > 0.75 && c.b > 0.75 && c.g < 0.25


# Every color that covers at least BACKGROUND_SHARE of the
# sheet's border, most common first. Image generators sometimes
# mix backgrounds (magenta rows and dark purple rows).
static func get_background_colors(img: Image) -> Array[Color]:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var counts: Dictionary = {}
	var sums: Dictionary = {}
	var total: int = 0
	for p in _border_points(w, h):
		var c: Color = img.get_pixelv(p)
		var key: Vector3i = Vector3i(c.r8 / 16, c.g8 / 16, c.b8 / 16)
		counts[key] = counts.get(key, 0) + 1
		sums[key] = sums.get(key, Vector3.ZERO) + Vector3(c.r, c.g, c.b)
		total += 1

	var keys: Array = counts.keys()
	keys.sort_custom(func(a, b): return counts[a] > counts[b])
	var result: Array[Color] = []
	for key in keys:
		if counts[key] < total * BACKGROUND_SHARE:
			break
		var average: Vector3 = sums[key] / counts[key]
		result.append(Color(average.x, average.y, average.z))

	return result


static func _border_points(w: int, h: int) -> Array[Vector2i]:
	var points: Array[Vector2i] = []
	for x in range(0, w, 3):
		points.append(Vector2i(x, 2))
		points.append(Vector2i(x, h - 3))
	for y in range(0, h, 3):
		points.append(Vector2i(2, y))
		points.append(Vector2i(w - 3, y))

	return points
