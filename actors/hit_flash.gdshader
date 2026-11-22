shader_type canvas_item;
// The shader on every character sprite (player, enemies, bosses). It does five
// separate things, each switched by its own uniform, in this order:
//   recolour  ->  dye  ->  glow  ->  shimmer  ->  flash  ->  dissolve
// With every uniform at its default the sprite is drawn exactly as its texture.

// Flash: blends the sprite towards one flat colour. White for a hit, red for a wind-up.
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Glow: a lasting blend towards glow_color by its alpha. Unlike a tint (which
// multiplies and so cannot brighten black art) this shows on any sprite.
uniform vec4 glow_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
// Recolour: hue_shift turns every colour round the colour wheel (0 to 1 is one
// full turn), saturation below 1 washes it out. The player's chosen look uses these.
uniform float hue_shift = 0.0;
uniform float saturation = 1.0;
// Dye: repaints cloth and leather in dye_color, keeping light and shade, and
// leaves skin alone. Gear uses it on one layer of the hero (body or feet).
uniform float dye : hint_range(0.0, 1.0) = 0.0;
uniform vec4 dye_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
// Shimmer: a bright band that keeps travelling across the sprite. Elites use it.
uniform float shimmer : hint_range(0.0, 1.0) = 0.0;
uniform vec3 shimmer_color : source_color = vec3(1.0, 0.92, 0.55);
// Dissolve: 0 draws everything, 1 nothing. In between, art pixels vanish one by
// one in a random order, each glowing for a moment before it goes. Death uses it.
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform vec3 ember_color : source_color = vec3(1.0, 0.75, 0.3);

varying vec4 tint;

vec3 recolour(vec3 colour) {
	// a rotation around the grey axis of the colour cube
	const vec3 axis = vec3(0.57735);
	float angle = hue_shift * 6.2831853;
	vec3 turned = colour * cos(angle) + cross(axis, colour) * sin(angle) + axis * dot(axis, colour) * (1.0 - cos(angle));
	float grey = dot(turned, vec3(0.299, 0.587, 0.114));
	return mix(vec3(grey), turned, saturation);
}

// A fixed pseudo-random number from 0 to 1 for a position: the same position
// always gives the same number, which is what a shader needs instead of randf().
float random_at(vec2 where) {
	return fract(sin(dot(where, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	// which pixel of the art this is: UV runs 0..1 over the texture, and
	// TEXTURE_PIXEL_SIZE is the size of one of its pixels in UV
	vec2 art_pixel = floor(UV / TEXTURE_PIXEL_SIZE);

	vec3 lit = recolour(tex.rgb);
	// the two skin colours of the art, and the black outline, stay as they are
	float skin = step(distance(tex.rgb, vec3(0.973, 0.816, 0.722)), 0.06) + step(distance(tex.rgb, vec3(0.847, 0.627, 0.471)), 0.06);
	float brightness = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	float dyed = dye * (1.0 - min(skin, 1.0)) * step(0.12, brightness);
	lit = mix(lit, dye_color.rgb * min(brightness * 1.5 + 0.1, 1.0), dyed);
	lit = mix(lit, glow_color.rgb, glow_color.a);

	// a diagonal band, a few art pixels wide, moving with TIME
	float band = sin((art_pixel.x + art_pixel.y) * 0.45 - TIME * 5.0);
	lit += shimmer_color * shimmer * smoothstep(0.9, 1.0, band);

	lit = mix(lit, flash_color.rgb, amount);

	float order = random_at(art_pixel);          // this pixel's turn to vanish
	if (order < dissolve) {
		discard;
	}
	if (dissolve > 0.0 && order < dissolve + 0.15) {
		lit = ember_color;                       // about to go: glow
	}
	COLOR = vec4(lit, tex.a) * tint;
}
