shader_type canvas_item;
// The title: letters shaded from pale gold at the top to deep gold at the
// bottom, with a bright streak that passes over them every few seconds.
// A Label draws each letter twice when it has a shadow; the shadow is drawn in
// the shadow colour (black here), and is left alone.

uniform vec3 top : source_color = vec3(1.0, 0.93, 0.6);
uniform vec3 bottom : source_color = vec3(0.86, 0.52, 0.14);
uniform float top_y = 0.25;                    // where the letters start and end, 0..1 down the screen
uniform float bottom_y = 0.35;
uniform float period = 3.5;                    // seconds between streaks
uniform float bands = 4.0;                     // the gradient is cut into this many flat bands

void fragment() {
	float glyph = texture(TEXTURE, UV).a;
	if (COLOR.r + COLOR.g + COLOR.b < 0.2) {
		COLOR = vec4(COLOR.rgb, COLOR.a * glyph);            // the shadow
	} else {
		float down = clamp((SCREEN_UV.y - top_y) / (bottom_y - top_y), 0.0, 1.0);
		down = floor(down * bands) / (bands - 1.0);          // flat bands, as hand-shaded pixel art has
		vec3 gold = mix(top, bottom, clamp(down, 0.0, 1.0));
		// the streak: a slanted line moving left to right, off-screen most of the time
		float streak_at = fract(TIME / period) * 2.4 - 0.7;
		float streak = 1.0 - smoothstep(0.0, 0.035, abs(SCREEN_UV.x + SCREEN_UV.y * 0.25 - streak_at));
		COLOR = vec4(gold + streak * 0.6, COLOR.a * glyph);
	}
}
