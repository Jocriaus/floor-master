shader_type canvas_item;
// A highlight that sweeps diagonally across a sprite every few seconds, then
// rests. On coins, potions, relics-for-sale and weapon icons it says "take me".

uniform float period = 2.4;                    // seconds from one sweep to the next
uniform float width : hint_range(0.02, 0.5) = 0.16;
uniform float strength : hint_range(0.0, 1.0) = 0.65;

varying vec4 tint;
varying float phase;

void vertex() {
	tint = COLOR;
	// MODEL_MATRIX[3].xy is where this sprite is in the world. Using it to shift
	// the timing means a row of coins glints one after another, not all at once.
	phase = fract((MODEL_MATRIX[3].x + MODEL_MATRIX[3].y) * 0.0137);
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float cycle = fract(TIME / period + phase);        // 0..1 over one period
	// the band crosses during the first 30% of the cycle and is off-screen for the rest
	float band_at = cycle / 0.3 * 1.6 - 0.3;
	float along = (UV.x + UV.y) * 0.5;                 // 0 at the top left, 1 at the bottom right
	float band = 1.0 - smoothstep(0.0, width, abs(along - band_at));
	COLOR = vec4(tex.rgb + band * strength, tex.a) * tint;
}
