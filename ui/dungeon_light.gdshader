shader_type canvas_item;
// Torchlight. A rectangle covering the whole screen, drawn over the dungeon
// and under the HUD, that is clear around the player and dark further away.
// It only darkens: it never reads the picture underneath, so it is cheap.

uniform vec2 light_at = vec2(0.5, 0.5);        // where the player is, 0..1 across the screen
uniform float radius = 0.42;                   // of the screen's height; fully lit inside about 60% of this
uniform float darkness : hint_range(0.0, 1.0) = 0.45;   // how dark the far corners get
uniform vec3 shade : source_color = vec3(0.02, 0.02, 0.07);
uniform float aspect = 1.7778;                 // screen width / height, so the light is a circle
uniform float steps = 6.0;                     // the falloff is cut into this many bands, like pixel art shading

void fragment() {
	vec2 from_light = (UV - light_at) * vec2(aspect, 1.0);
	// two slow sine waves of different speeds make an uneven flicker
	float flicker = 1.0 + 0.025 * sin(TIME * 9.0) + 0.015 * sin(TIME * 23.0);
	float distance_out = length(from_light) / (radius * flicker);
	float dark = smoothstep(0.6, 1.7, distance_out);
	// a checkerboard nudge before rounding blends neighbouring bands with a dither pattern
	float checker = mod(floor(FRAGCOORD.x) + floor(FRAGCOORD.y), 2.0);
	dark = floor(dark * steps + 0.25 + checker * 0.5) / steps;
	COLOR = vec4(shade, clamp(dark, 0.0, 1.0) * darkness);
}
