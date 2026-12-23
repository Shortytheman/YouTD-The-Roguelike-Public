shader_type canvas_item;

// Trees and plants moving a little in the wind: the top the
// most, the foot not at all. Each at its own time, by where it
// stands. See MapProps.

// How far the top moves, in the picture's pixels
uniform float amount = 5.0;


void vertex() {
	vec2 place = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xy;
	float height = 1.0 - UV.y;
	float wind = sin(TIME * 1.1 + place.x * 0.004 + place.y * 0.006) + 0.4 * sin(TIME * 2.7 + place.x * 0.02);
	VERTEX.x += wind * amount * height * height;
}
