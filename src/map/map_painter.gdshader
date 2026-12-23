shader_type canvas_item;

// Paints the map from the map textures (art/map/painted/) and
// a layout texture with one texel per tile cell, see
// MapPainter. Every pixel finds what it shows: the top of a
// plateau, a wall face, the road or the wilds, by stepping down
// from plateau height until it hits a plateau block.
//
// Used for the background behind everything. The tile map's
// plateau and wall tiles show a copy of it, see
// map_painter_tiles.gdshader.

// Layout texture: R = plateau top cell, G = road cell
uniform sampler2D layout_map : filter_nearest;
uniform sampler2D layout_smooth : filter_linear;
// Cell coords of the layout texture's first texel
uniform vec2 layout_origin;
uniform vec2 layout_size;
// map_to_local() of cell (0, 0), and the cell steps
uniform vec2 grid_origin = vec2(128.0, 64.0);
uniform vec2 step_x = vec2(128.0, 64.0);
uniform vec2 step_y = vec2(-128.0, 64.0);
// Inverse of the cell steps, columns of the matrix
uniform vec2 to_cell_x;
uniform vec2 to_cell_y;
// Screen height of a plateau above the road
uniform float plateau_height = 128.0;

uniform sampler2D plateau_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D plateau_worn_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D road_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D wall_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D wall_top_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D wilds_texture : filter_linear_mipmap, repeat_enable;
uniform sampler2D noise_texture : filter_linear, repeat_enable;

// Cells covered by one repeat of a ground texture
uniform float cells_per_texture = 4.0;
// Overall brightness of the painting
uniform float exposure = 1.3;
// Screen pixels covered by one repeat of the wall texture
uniform float wall_texture_size = 460.0;
// Width of the wall top edge, in cells
uniform float wall_top_width = 0.09;
// Lighting of the two visible wall faces
uniform float wall_light_x = 0.6;
uniform float wall_light_y = 0.82;
// Shadow on the road next to walls
uniform float road_shadow = 0.45;

varying vec2 world_position;

// Stepping down plateau_height moves one cell back in x and y,
// crossing at most two cell borders, a few more for safety
const int MAX_CELLS_CROSSED = 4;
// Screen length of a cell's side
const float CELL_EDGE = 143.0;


void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}


// Continuous cell coordinates of a world position; cell
// centers are whole numbers
vec2 to_cell(vec2 p) {
	return mat2(to_cell_x, to_cell_y) * (p - grid_origin);
}


vec4 layout_at(vec2 cell) {
	vec2 index = round(cell) - layout_origin;
	if (index.x < 0.0 || index.y < 0.0 || index.x >= layout_size.x || index.y >= layout_size.y) {
		return vec4(0.0);
	}
	return texelFetch(layout_map, ivec2(index), 0);
}


float is_top(vec2 cell) {
	return layout_at(cell).r;
}


// Smooth amount of a layout channel, for soft transitions
vec4 layout_smooth_at(vec2 cell) {
	vec2 uv = (cell - layout_origin + 0.5) / layout_size;
	return texture(layout_smooth, uv);
}


vec3 ground_texture(sampler2D tex, vec2 cell) {
	return texture(tex, cell / cells_per_texture).rgb;
}


vec3 paint_top(vec2 cell) {
	vec3 color = ground_texture(plateau_texture, cell);
	float noise = texture(noise_texture, cell / 23.0).r;
	color = mix(color, ground_texture(plateau_worn_texture, cell), smoothstep(0.55, 0.7, noise));

//	Wall top edge along every side without a neighbouring top
	vec2 center = round(cell);
	vec2 local = cell - center;
	float edge = 1.0;
	float along = 0.0;
	if (is_top(center + vec2(1.0, 0.0)) < 0.5 && 0.5 - local.x < edge) { edge = 0.5 - local.x; along = cell.y; }
	if (is_top(center - vec2(1.0, 0.0)) < 0.5 && 0.5 + local.x < edge) { edge = 0.5 + local.x; along = cell.y; }
	if (is_top(center + vec2(0.0, 1.0)) < 0.5 && 0.5 - local.y < edge) { edge = 0.5 - local.y; along = cell.x; }
	if (is_top(center - vec2(0.0, 1.0)) < 0.5 && 0.5 + local.y < edge) { edge = 0.5 + local.y; along = cell.x; }
	if (edge < wall_top_width) {
		vec3 top = texture(wall_top_texture, vec2(along / cells_per_texture, edge / cells_per_texture * 3.0)).rgb;
//		Slightly lighter outer edge catches the light
		color = top * mix(1.15, 0.95, edge / wall_top_width);
	}
	return color;
}


// The road texture mixed with a copy turned 90 degrees, so ruts
// and stripes don't all run the same way
vec3 road_color(vec2 cell) {
	vec3 a = ground_texture(road_texture, cell);
	vec3 b = ground_texture(road_texture, vec2(-cell.y, cell.x) * 1.17);
	float noise = texture(noise_texture, cell / 11.0).r;
	return mix(a, b, smoothstep(0.35, 0.65, noise));
}


vec3 paint_ground(vec2 p) {
	vec2 cell = to_cell(p);
	float road = layout_smooth_at(cell).g;
	float noise = texture(noise_texture, cell / 7.0).r - 0.5;
	float road_amount = smoothstep(0.35, 0.6, road + noise * 0.35);
	vec3 color = mix(ground_texture(wilds_texture, cell), road_color(cell), road_amount);

//	Shadow at the foot of walls: the block on a ground cell has
//	its top cell one cell up-left
	float block = layout_smooth_at(cell - vec2(1.0)).r;
	color *= mix(1.0, road_shadow, smoothstep(0.05, 0.6, block));
	return color;
}


vec3 paint(vec2 p) {
//	Step down from plateau height: the first height at which the
//	pixel is inside a plateau block is what it shows. Stepping
//	down is a straight line through the cells, so it walks the
//	cells on that line and finds the exact height where it enters
//	a plateau cell.
	vec2 cell = to_cell(p);
	vec4 here = layout_at(cell);
	if (here.r > 0.5) {
		return paint_top(cell);
	}
//	No plateau near enough to show a wall here
	if (here.b < 0.5) {
		return paint_ground(p);
	}

	vec2 end = to_cell(p - vec2(0.0, plateau_height));
	vec2 direction = end - cell;
	vec2 center = round(cell);
	vec2 side = sign(direction);
	vec2 safe_direction = vec2(abs(direction.x) > 1e-6 ? direction.x : 1e-6, abs(direction.y) > 1e-6 ? direction.y : 1e-6);
//	Fraction of the way at which the next cell border in x and in
//	y is crossed, and the fraction between two borders
	vec2 next = (center + side * 0.5 - cell) / safe_direction;
	vec2 between = abs(1.0 / safe_direction);
	for (int i = 0; i < MAX_CELLS_CROSSED; i++) {
		bool x_face = next.x < next.y;
		float t = min(next.x, next.y);
		if (t > 1.0) {
			break;
		}
		if (x_face) {
			center.x += side.x;
			next.x += between.x;
		} else {
			center.y += side.y;
			next.y += between.y;
		}
		if (layout_at(center).r > 0.5) {
			vec2 inside = cell + direction * t;
			float along = x_face ? inside.y : inside.x;
			float height = plateau_height * (1.0 - t);
			vec3 color = texture(wall_texture, vec2(along * CELL_EDGE / wall_texture_size, (plateau_height - height) / wall_texture_size)).rgb;
			float light = x_face ? wall_light_x : wall_light_y;
//			Darker at the foot of the wall
			light *= mix(0.7, 1.0, smoothstep(0.0, 40.0, height));
			return color * light;
		}
	}

	return paint_ground(p);
}


void fragment() {
	vec3 color = paint(world_position);
	COLOR = vec4(color * exposure, 1.0);
}
