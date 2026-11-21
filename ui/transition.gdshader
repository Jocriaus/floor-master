shader_type canvas_item;
// The wipe between floors. The screen is divided into square cells; in each a
// black diamond grows from the centre until the cell is covered. Cells start
// one after another along the diagonal, so the black sweeps across the screen.

uniform float progress : hint_range(0.0, 1.0) = 0.0;     // 0 = clear, 1 = all black
uniform float cell = 20.0;                               // size of a cell in screen pixels
uniform vec2 screen = vec2(640.0, 360.0);
uniform vec3 colour : source_color = vec3(0.02, 0.02, 0.04);

void fragment() {
	vec2 pixel = FRAGCOORD.xy;
	vec2 in_cell = fract(pixel / cell) - 0.5;            // -0.5..0.5 from the cell's centre
	float diamond = abs(in_cell.x) + abs(in_cell.y);     // 0 at the centre, 1 at the corners
	// how far along the screen's diagonal this cell is: 0 top left, 1 bottom right
	vec2 which = floor(pixel / cell) * cell / screen;
	float delay = (which.x + which.y) * 0.5;
	// each cell's own progress, starting later the further along it is
	float local = clamp(progress * 2.0 - delay, 0.0, 1.0);
	float covered = local > 0.0 ? step(diamond, local * 1.02) : 0.0;
	COLOR = vec4(colour, covered);
}
