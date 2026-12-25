shader_type canvas_item;

// The title painting, gently alive: the fire flickers and shimmers,
// lightning jumps on the storm tower, the crypt and the obelisk
// glow, and mist drifts through the valley. Places are given as a
// share of the painting. Nothing moves as a whole.

uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D painting : source_color, filter_linear, repeat_disable;
uniform vec2 rect_size = vec2(2560.0, 1440.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float clouds(vec2 p) {
	return noise(p) * 0.55 + noise(p * 2.1 + 7.3) * 0.3 + noise(p * 4.3 + 1.7) * 0.15;
}

// 1 in the middle of an ellipse, 0 at its edge
float spot(vec2 uv, vec2 center, vec2 radius) {
	return smoothstep(1.0, 0.0, length((uv - center) / radius));
}

// The painting is shown almost twice its size. Four reads with
// smooth weights look softer and cleaner than one.
vec4 read_smooth(sampler2D tex, vec2 uv, vec2 pixel) {
	vec2 p = uv / pixel - 0.5;
	vec2 i = floor(p);
	vec2 f = p - i;
	vec2 w0 = f * (-0.5 + f * (1.0 - 0.5 * f));
	vec2 w1 = 1.0 + f * f * (-2.5 + 1.5 * f);
	vec2 w2 = f * (0.5 + f * (2.0 - 1.5 * f));
	vec2 w3 = f * f * (-0.5 + 0.5 * f);
	vec2 w12 = w1 + w2;
	vec2 t0 = (i - 0.5) * pixel;
	vec2 t3 = (i + 2.5) * pixel;
	vec2 t12 = (i + 0.5 + w2 / w12) * pixel;
	vec4 sum = texture(tex, vec2(t12.x, t0.y)) * w12.x * w0.y;
	sum += texture(tex, vec2(t0.x, t12.y)) * w0.x * w12.y;
	sum += texture(tex, t12) * w12.x * w12.y;
	sum += texture(tex, vec2(t3.x, t12.y)) * w3.x * w12.y;
	sum += texture(tex, vec2(t12.x, t3.y)) * w12.x * w3.y;
	float total = w12.x * w0.y + w0.x * w12.y + w12.x * w12.y + w3.x * w12.y + w12.x * w3.y;
	return clamp(sum / total, 0.0, 1.0);
}

void fragment() {
//	The painting covers the screen and is centered, whatever the
//	screen's shape is
	vec2 picture = vec2(textureSize(painting, 0));
	float scale = max(rect_size.x / picture.x, rect_size.y / picture.y);
	vec2 uv = (UV - 0.5) * rect_size / (picture * scale) + 0.5;

//	Hot air over the flames
	float flame = spot(uv, vec2(0.222, 0.575), vec2(0.06, 0.13)) * strength;
	vec2 heat = vec2(noise(vec2(uv.x * 90.0, uv.y * 60.0 + TIME * 3.2)) - 0.5, noise(vec2(uv.x * 80.0 + 9.0, uv.y * 50.0 + TIME * 2.6)) - 0.5);
	vec4 color = read_smooth(painting, uv + heat * flame * vec2(0.0035, 0.006), 1.0 / picture);
	float bright = max(color.r, max(color.g, color.b));

//	Fire: the flames and the warm light around them
	float flicker = noise(vec2(TIME * 5.0, 1.0)) * 0.65 + noise(vec2(TIME * 11.0, 4.0)) * 0.35 - 0.5;
	float fire_light = spot(uv, vec2(0.222, 0.62), vec2(0.17, 0.30));
	color.rgb *= 1.0 + flicker * 0.55 * fire_light * strength;

//	Crypt and obelisk: slow glow, only on what already shines
	float crypt = spot(uv, vec2(0.672, 0.62), vec2(0.085, 0.17));
	float violet = clamp((color.b - color.g) * 3.0, 0.0, 1.0);
	color.rgb *= 1.0 + sin(TIME * 1.57) * 0.20 * crypt * violet * strength;
	float obelisk = spot(uv, vec2(0.436, 0.51), vec2(0.055, 0.15));
	color.rgb *= 1.0 + sin(TIME * 1.05 + 1.0) * 0.16 * obelisk * bright * strength;

//	Ice and the tree's heart
	float ice = spot(uv, vec2(0.096, 0.69), vec2(0.09, 0.20));
	color.rgb *= 1.0 + sin(TIME * 0.9 + 2.0) * 0.07 * ice * strength;

//	Storm tower: a constant shiver, and now and then a flash
	float storm = spot(uv, vec2(0.913, 0.62), vec2(0.12, 0.34));
	float blue = smoothstep(0.30, 0.85, color.b);
	color.rgb *= 1.0 + (noise(vec2(TIME * 14.0, 8.0)) - 0.5) * 0.24 * storm * blue * strength;
	color.rgb += vec3(0.50, 0.68, 1.0) * flash * storm * (0.05 + 0.45 * blue) * strength;

//	Mist, thickest where the valley is
	float valley = smoothstep(0.30, 0.42, uv.y) * smoothstep(0.66, 0.46, uv.y) * smoothstep(0.24, 0.46, uv.x) * smoothstep(0.80, 0.62, uv.x);
	float mist = clouds(vec2(uv.x * 7.0 - TIME * 0.045, uv.y * 12.0)) * clouds(vec2(uv.x * 4.0 + TIME * 0.03, uv.y * 7.0 + 3.0));
	color.rgb = mix(color.rgb, vec3(0.36, 0.43, 0.50), smoothstep(0.10, 0.55, mist) * valley * 0.42 * strength);

	COLOR = vec4(color.rgb, 1.0);
}
