// One exact light probe per seat (fec7e660 15 Dec 2026, option A): the light an open white face gets at the seat (Cycles:
// the sky and the day sun's bounce, 1 = the open sky on a face turned up), for six facings in the seat's own frame: front
// (toward the ground), back, up, down, right, left. A byte each, square-rooted, / seat_light_max. The seat and the person
// sitting in it read the same probe, so a crowd member gets his seat's light. Where it is on it takes the place of the
// sky-light grid's read (oval3d_sky_light.gdshaderinc).
// Two files, blended (43fdc94f 10:30 ruling 2: one formula for every look, nothing steps at sunset): the day file (the sky
// and the day sun's bounce) and the sky-only file (night and rain), each a texture of SEAT_TEX_W texels a row, four a seat
// (Oval3DTurf.seat_tex): the seat's 8 bytes (front back up down; right left R/G B/G), then the person's 6 (front back up
// down; side, the sun's share) and 2 spare. A seat or person carries only his seat's index in his instance numbers; the
// vertex shader reads both files there and mixes their light by seat_light_sun (the engine sun's strength over the bake's,
// 0..1): sky + s x (day - sky), as the grid's pack x (1 - share x (1 - s)).
uniform bool use_seat_light = false;
uniform float seat_light_max = 4.0;
uniform vec3 seat_light_k = vec3(0.0);
uniform sampler2D seat_tex_day : filter_nearest, repeat_disable;
uniform sampler2D seat_tex_sky : filter_nearest, repeat_disable;
uniform float seat_light_sun = 1.0;
const int SEAT_TEX_W = 1024;

float seat_dec(float b) {
	float v = clamp(b, 0.0, 255.0) / 255.0;
	return v * v * seat_light_max;
}

vec4 seat_dec4(vec4 b) {
	vec4 v = clamp(b, 0.0, 255.0) / 255.0;
	return v * v * seat_light_max;
}

// a light back to its byte (square-rooted, / seat_light_max), a whole number
vec4 seat_enc4(vec4 l) {
	return floor(sqrt(clamp(l / seat_light_max, 0.0, 1.0)) * 255.0 + 0.5);
}

// the 4 bytes at texel j of seat k's four, from the day file (sky false) or the sky-only one, as whole numbers
vec4 seat_texel(bool sky, int k, int j) {
	int i = k * 4 + j;
	ivec2 p = ivec2(i % SEAT_TEX_W, i / SEAT_TEX_W);
	vec4 c = sky ? texelFetch(seat_tex_sky, p, 0) : texelFetch(seat_tex_day, p, 0);
	return floor(c * 255.0 + 0.5);
}

// The ambient cube: six facings (front, back, up, down, right, left) weighted by the direction's squared parts in the
// seat's frame (f front, u up; right = cross(u, f)).
float seat_cube(vec3 dir, vec3 f, vec3 u, float lf, float lb, float lu, float ld, float lr, float ll) {
	vec3 r = normalize(cross(u, f));
	vec3 d = vec3(dot(dir, f), dot(dir, u), dot(dir, r));
	vec3 d2 = d * d;
	return d2.x * (d.x > 0.0 ? lf : lb) + d2.y * (d.y > 0.0 ? lu : ld) + d2.z * (d.z > 0.0 ? lr : ll);
}
