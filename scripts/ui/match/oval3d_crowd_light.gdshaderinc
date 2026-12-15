// A supporter lit by his seat's probe (fec7e660 15 Dec 2026, 43fdc94f's ruling 2 "a crowd member gets the same light as
// its seat"; mwt only): the light an open white face gets at his sitting spot (Cycles: the sky and the day sun's bounce,
// 1 = the open sky on a face turned up) for five facings in the seat's frame (front, back, up, down, and the sides' mean),
// and the sun's share of it (the tint, as the stands and seats: oval3d_sky_light.gdshaderinc), from both seat files
// (oval3d_seat_probe.gdshaderinc). Oval3DCrowd packs his seat's index into his instance numbers beside what they already
// hold, as whole numbers above the old ones' fractions:
//   x = his time offset (to 1/256) + k's low 16 bits
//   y = side + 4 x zone (under 16) + 16 x (k's bits above 16)
//   z = his seat's turn byte + his seed (to 1/65536)
//   w = his body or idle pick (to 1/256) + 1 (he has a seat's light)
// Every number stays a whole one under 2^24 with its fraction, so a float32 holds it exactly (the Mobile test: fec7e660 15
// Dec). Where it is on, it takes the place of the renderer's sky light (AO 0), as for the seats.
#include "res://scripts/ui/match/oval3d_seat_probe.gdshaderinc"
uniform bool use_crowd_light = false;
// the seat template's front in its own frame (the seat file's), turned with him
uniform vec3 seat_front = vec3(0.0, 0.0, 1.0);
uniform vec3 sky_light_tint_sky = vec3(1.0);
uniform vec3 sky_light_tint_sun = vec3(1.0);
// The supporters' paint under the bake (fec7e660 15 Dec; 43fdc94f 20:12 "match its stand/turf ratio"): their clothes, skin and
// hair were set under the old flat light, about twice the open sky's, as the seat paints were (GroundModels' 15 Dec re-fits).
// Under the bake their albedo is x crowd_paint_bake (Oval3DCrowd.PAINT_BAKE, fitted at the game's main camera to the 2024
// Essendon v Hawthorn photo's crowd / sunlit turf), each channel at most 1. Off the bake (every other ground) unchanged.
uniform float crowd_paint_bake = 1.0;
// The crowd node's basis now (Oval3DCrowd._set_turn): the seats' fronts are packed in its frame and turned into the world here,
// so they follow the ground's half turn at a change of ends.
uniform mat3 crowd_turn = mat3(1.0);
vec3 crowd_front(float turn_byte) {
	float yaw = turn_byte * (6.28318530718 / 256.0);
	vec3 f = crowd_turn * vec3(sin(yaw), 0.0, cos(yaw));
	return normalize(vec3(f.x, 0.0, f.z));
}
vec3 crowd_paint(vec3 c) {
	return use_crowd_light ? min(c * crowd_paint_bake, vec3(1.0)) : c;
}

// The instance numbers as they were before the light was packed into them.
vec4 crowd_ic(vec4 c) {
	if (!use_crowd_light) {
		return c;
	}
	return vec4(fract(c.x), c.y - 16.0 * floor(c.y / 16.0), fract(c.z), fract(c.w));
}

// His seat's index k in his instance numbers (Oval3DCrowd._pack_light): x's whole part k's low 16 bits, y's above its 16
// the rest; w's whole part 1 when he has one.
int crowd_seat(vec4 c) {
	return int(floor(c.x) + 65536.0 * floor(c.y / 16.0) + 0.5);
}

// Vertex to fragment in ONE flat varying (main's people shader uses 31 of the 32 the renderer allows; four made 33: the wiring
// run 15 Dec 03:02): front + 256 up + 65536 back, down + 256 side + 65536 share, his seat's turn byte (z's whole part: Oval3DCrowd
// puts his SEAT's front there, since he himself is turned up to 0.3 rad from it and leans). Whole numbers under 2^24, so a float
// carries them exactly, and the split below uses only steps of 256 (exact). Both seat files mixed by the sun's strength s
// (oval3d_seat_probe): each facing sky + s x (day - sky); the sun's share the mix's own (each file's share weighted by its part
// of the mixed light).
vec4 crowd_pass(vec4 c) {
	if (!use_crowd_light || floor(c.w) < 0.5) {
		return vec4(0.0, 0.0, floor(c.z), 0.0);
	}
	int k = crowd_seat(c);
	float s = clamp(seat_light_sun, 0.0, 1.0);
	vec4 a = seat_texel(false, k, 2), a2 = seat_texel(false, k, 3);
	vec4 b = seat_texel(true, k, 2), b2 = seat_texel(true, k, 3);
	vec4 la = seat_dec4(a), lb = seat_dec4(b);
	float sa = seat_dec(a2.x), sb = seat_dec(b2.x);
	vec4 e = seat_enc4(mix(lb, la, s));          // front, back, up, down
	float es = seat_enc4(vec4(mix(sb, sa, s))).x;  // side
	float wa = s * (la.x + la.y + la.z + la.w + sa);
	float wb = (1.0 - s) * (lb.x + lb.y + lb.z + lb.w + sb);
	float sh = (wa + wb) > 0.0 ? floor((a2.y * wa + b2.y * wb) / (wa + wb) + 0.5) : a2.y;
	return vec4(e.x + 256.0 * e.z + 65536.0 * e.y, e.w + 256.0 * es + 65536.0 * sh, floor(c.z), 0.0);
}
vec3 crowd_bytes3(float x) {
	float h = floor(x / 256.0);
	return vec3(x - 256.0 * h, h - 256.0 * floor(h / 256.0), floor(x / 65536.0));
}

// The light on him: albedo a, world normal n and reflection r, n.v, roughness, specular; pl from crowd_pass.
vec3 crowd_light(vec3 a, vec3 n, vec3 r, float nv, float rough, float spec, vec4 pl) {
	vec3 fa = crowd_bytes3(pl.x);   // front, up, back
	vec3 fb = crowd_bytes3(pl.y);   // down, side, share
	vec3 f = crowd_front(pl.z), u = vec3(0.0, 1.0, 0.0);
	float lf = seat_dec(fa.x), lb = seat_dec(fa.z), lu = seat_dec(fa.y), ld = seat_dec(fb.x), ls = seat_dec(fb.y);
	vec3 kt = seat_light_k * mix(sky_light_tint_sky, sky_light_tint_sun, clamp(fb.z / 255.0, 0.0, 1.0));
	float f0 = 0.08 * spec;
	float fr = f0 + (max(1.0 - rough, f0) - f0) * pow(1.0 - clamp(nv, 0.0, 1.0), 5.0);
	return a * kt * seat_cube(n, f, u, lf, lb, lu, ld, ls, ls) + fr * kt * seat_cube(r, f, u, lf, lb, lu, ld, ls, ls) * (1.0 - rough * 0.6);
}
