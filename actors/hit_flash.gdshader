shader_type canvas_item;
// Blends a sprite towards one flat colour. Used for the white flash when something is hit.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// A lasting glow: the art is blended towards glow_color by its alpha. Unlike a
// tint (which multiplies and so cannot brighten black art) this shows on any sprite.
uniform vec4 glow_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 lit = mix(tex.rgb, glow_color.rgb, glow_color.a);
	COLOR = vec4(mix(lit, flash_color.rgb, amount), tex.a) * tint;
}
