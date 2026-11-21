shader_type canvas_item;
// A red glow creeping in from the edges of the screen. The HUD raises
// `strength` when the player's health is low.

uniform float strength : hint_range(0.0, 1.0) = 0.0;
uniform vec4 glow : source_color = vec4(0.75, 0.05, 0.05, 1.0);

void fragment() {
	float from_centre = distance(UV, vec2(0.5));
	COLOR = vec4(glow.rgb, smoothstep(0.38, 0.78, from_centre) * strength);
}
