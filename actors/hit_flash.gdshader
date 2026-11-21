shader_type canvas_item;
// Blends a sprite towards one flat colour. Used for the white flash when something is hit.

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// A lasting glow: the art is blended towards glow_color by its alpha. Unlike a
// tint (which multiplies and so cannot brighten black art) this shows on any sprite.
uniform vec4 glow_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);

// Recolours the art: hue_shift turns every colour round the colour wheel
// (0 to 1 is one full turn), saturation below 1 washes it out. The player's
// chosen look uses these.
uniform float hue_shift = 0.0;
uniform float saturation = 1.0;

varying vec4 tint;

vec3 recolour(vec3 colour) {
	// a rotation around the grey axis of the colour cube
	const vec3 axis = vec3(0.57735);
	float angle = hue_shift * 6.2831853;
	vec3 turned = colour * cos(angle) + cross(axis, colour) * sin(angle) + axis * dot(axis, colour) * (1.0 - cos(angle));
	float grey = dot(turned, vec3(0.299, 0.587, 0.114));
	return mix(vec3(grey), turned, saturation);
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	vec3 lit = mix(recolour(tex.rgb), glow_color.rgb, glow_color.a);
	COLOR = vec4(mix(lit, flash_color.rgb, amount), tex.a) * tint;
}
