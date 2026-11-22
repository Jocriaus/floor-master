shader_type canvas_item;
// Repaints the grey stone of a room for one floor of the dungeon. It is on the
// room's background, its door patches and the wall pieces drawn in front.
//
// The stone art is grey, so its brightness alone says where it is light and
// where it is dark. Each pixel's brightness picks a colour between `dark` and
// `light` (a gradient map), which keeps every crack and joint of the drawing.
// `flecks` then scatters small marks in a third colour over it: moss, frost,
// embers, gold. `glow` makes the marks pulse, for embers.

uniform vec4 dark : source_color = vec4(0.1, 0.1, 0.12, 1.0);
uniform vec4 light : source_color = vec4(0.8, 0.8, 0.85, 1.0);
uniform vec4 fleck : source_color = vec4(0.3, 0.6, 0.3, 1.0);
// The share of the surface that is marked, 0 to about 0.15.
uniform float flecks : hint_range(0.0, 0.3) = 0.0;
uniform float glow : hint_range(0.0, 1.0) = 0.0;

varying vec4 tint;

// A fixed pseudo-random number from 0 to 1 for a position.
float random_at(vec2 where) {
	return fract(sin(dot(where, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float brightness = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	vec3 stone = mix(dark.rgb, light.rgb, smoothstep(0.04, 0.8, brightness));

	// marks come in patches: a coarse random number says where a patch is, a
	// fine one breaks its edge up into single art pixels
	vec2 art_pixel = floor(UV / TEXTURE_PIXEL_SIZE);
	float patch = random_at(floor(art_pixel / 6.0));
	float grain = random_at(art_pixel);
	float marked = step(patch, flecks * 2.5) * step(grain, 0.45) + step(grain, flecks * 0.25);
	float pulse = 1.0 + glow * 0.5 * sin(TIME * 2.0 + patch * 40.0);
	// marks sit in the joints and shadows more than on the bright faces
	float strength = min(marked, 1.0) * mix(0.6, 0.25, brightness) * pulse;
	stone = mix(stone, fleck.rgb, clamp(strength, 0.0, 1.0));

	COLOR = vec4(stone, tex.a) * tint;
}
