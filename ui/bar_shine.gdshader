shader_type canvas_item;
// A soft glint that slides along a HUD bar every few seconds. It only
// brightens pixels the bar's own image already drew, so the empty part of the
// bar and the space around it stay as they are.

uniform float period = 4.0;
uniform float width : hint_range(0.01, 0.5) = 0.08;
uniform float strength : hint_range(0.0, 1.0) = 0.45;
uniform float offset = 0.0;                    // 0..1, so several bars don't glint together

void fragment() {
	vec4 tex = texture(TEXTURE, UV) * COLOR;
	float glint_at = fract(TIME / period + offset) * 1.6 - 0.3;
	float glint = 1.0 - smoothstep(0.0, width, abs(UV.x - UV.y * 0.15 - glint_at));
	COLOR = vec4(tex.rgb + glint * strength * tex.a, tex.a);
}
