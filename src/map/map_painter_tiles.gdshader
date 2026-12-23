shader_type canvas_item;

// For the tile map's plateau and wall tiles, so they still hide
// creeps behind them: shows the painting of the background
// (map_painter.gdshader) at the same screen pixel. The screen
// is copied right after the background is drawn, before any
// units, see MapPainter.

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;


void fragment() {
//	COLOR is the layer's modulate times the tile's pixel:
//	see-through tile pixels and layers stay see-through
	if (COLOR.a < 0.02) {
		discard;
	}
	COLOR = vec4(textureLod(screen_texture, SCREEN_UV, 0.0).rgb, 1.0);
}
