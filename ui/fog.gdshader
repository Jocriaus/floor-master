shader_type canvas_item;
// Slow fog drifting over the title screen's background, darker towards the
// edges. The fog is "value noise": random numbers on a coarse grid, blended
// smoothly in between, two layers of it moving at different speeds.

uniform vec3 colour : source_color = vec3(0.45, 0.5, 0.7);
uniform float strength : hint_range(0.0, 1.0) = 0.22;
uniform float scale = 4.0;                     // how many fog "cells" fit across the screen's height
uniform vec2 drift = vec2(0.03, 0.012);        // screen heights per second
uniform float edge_dark : hint_range(0.0, 1.0) = 0.55;
uniform float aspect = 1.7778;

float random_at(vec2 where) {
	return fract(sin(dot(where, vec2(127.1, 311.7))) * 43758.5453);
}

// Smooth noise: the four random corner values of the grid cell around `p`, blended.
float noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);                 // ease the blend so cell edges don't show
	float a = random_at(cell);
	float b = random_at(cell + vec2(1.0, 0.0));
	float c = random_at(cell + vec2(0.0, 1.0));
	float d = random_at(cell + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = UV * vec2(aspect, 1.0) * scale;
	float fog = noise(p + TIME * drift * scale) * 0.6 + noise(p * 2.1 - TIME * drift.yx * scale * 1.7) * 0.4;
	float edge = smoothstep(0.35, 0.95, distance(UV, vec2(0.5)) * 1.25);
	// fog adds light in the middle, the vignette adds dark at the edges; one colour and alpha does both
	vec3 result = mix(colour, vec3(0.0), edge);
	float alpha = mix(fog * strength, edge_dark, edge);
	COLOR = vec4(result, alpha);
}
