// The sky's light as the stands' own shape lets it through (tools: the Cycles sky-light bake, fec7e660 15 Dec 2026): a 2 m
// grid over the bowl holding, for each of the six facings (+x, -x, up, down, +z, -z), the light an open white face turned
// that way gets there from the sky and the day sun's bounce (1 = the open sky on a face turned up), square-rooted, a byte
// each, / sky_light_max. A face reads it one metre out along its normal, its facings weighted by the normal's squared
// parts (an ambient cube). Where it is on (Oval3DTurf), it takes the place of the renderer's sky light (AO 0) and the
// sky_fix / grass_view terms, times sky_light_k (the engine's light on an open white face turned up, for the look).
// SKY_LIGHT_OFF: how far out along the normal a face reads (m); the seats read 1.5 m (their 2 m cells mix the rows)
#ifndef SKY_LIGHT_OFF
#define SKY_LIGHT_OFF 1.0
#endif
uniform bool use_sky_light = false;
uniform sampler3D sky_light_a : filter_linear, repeat_disable;   // +x, -x, up
uniform sampler3D sky_light_b : filter_linear, repeat_disable;   // down, +z, -z
uniform vec3 sky_light_at = vec3(0.0);
uniform vec3 sky_light_size = vec3(1.0);
uniform float sky_light_max = 4.0;
uniform vec3 sky_light_k = vec3(0.0);
// The light's colour (fec7e660 15 Dec, SKL3, one file per sun): the grid holds the green; its colour per facing (R/G, B/G, from
// the bake: the sky's light and the day sun's bounce, the grass's green and the seats' and walls' own colours in it) sits in three
// 8 m volumes, +x -x, up down, +z -z, two bytes a facing over sky_light_c_range; a face takes each facing's colour by its
// normal's squared parts, as the light. The seats' own colour comes in their instance numbers (oval3d_seat_light).
uniform sampler3D sky_light_c0 : hint_default_white, filter_linear, repeat_disable;
uniform sampler3D sky_light_c1 : hint_default_white, filter_linear, repeat_disable;
uniform sampler3D sky_light_c2 : hint_default_white, filter_linear, repeat_disable;
uniform vec3 sky_light_c_size = vec3(1.0);
uniform vec2 sky_light_c_range = vec2(0.0, 1.0);
// The day sun's share of each facing's light (SKL4, 43fdc94f 05:30 + 10:30 rulings), at the colour cell: +x -x up, down +z -z,
// 0-1. The light read is the pack's x (1 - share x (1 - sky_light_sun)): sky_light_sun = the engine sun's strength now over the
// bake's, 0..1, so 1 by day keeps the pack as it is and 0 (night, rain) leaves the sky's part alone; a twilight match fades
// from one to the other as its sun goes down, with no step. Without a share file sky_light_sun has no effect.
uniform bool sky_light_has_share = false;
uniform sampler3D sky_light_s0 : hint_default_black, filter_linear, repeat_disable;
uniform sampler3D sky_light_s1 : hint_default_black, filter_linear, repeat_disable;
uniform float sky_light_sun = 1.0;

vec3 sky_light_tint(vec3 wp, vec3 wn) {
	vec3 q = clamp((wp + wn * SKY_LIGHT_OFF - sky_light_at) / sky_light_c_size, vec3(0.0), vec3(1.0)).xzy;
	vec4 a = texture(sky_light_c0, q);
	vec4 b = texture(sky_light_c1, q);
	vec4 c = texture(sky_light_c2, q);
	vec3 d2 = wn * wn;
	vec2 t = d2.x * (wn.x > 0.0 ? a.rg : a.ba) + d2.y * (wn.y > 0.0 ? b.rg : b.ba) + d2.z * (wn.z > 0.0 ? c.rg : c.ba);
	t = sky_light_c_range.x + t * (sky_light_c_range.y - sky_light_c_range.x);
	return vec3(t.x, 1.0, t.y);
}

// < 0 when the point is outside the grid
float sky_light_read(vec3 wp, vec3 wn, vec3 dir) {
	vec3 q = (wp + wn * SKY_LIGHT_OFF - sky_light_at) / sky_light_size;
	if (any(lessThan(q, vec3(0.0))) || any(greaterThan(q, vec3(1.0)))) {
		return -1.0;
	}
	vec3 A = texture(sky_light_a, q.xzy).rgb;
	vec3 B = texture(sky_light_b, q.xzy).rgb;
	A = A * A * sky_light_max;
	B = B * B * sky_light_max;
	if (sky_light_has_share && sky_light_sun < 1.0) {
		vec3 qc = clamp((wp + wn * SKY_LIGHT_OFF - sky_light_at) / sky_light_c_size, vec3(0.0), vec3(1.0)).xzy;
		float off = 1.0 - clamp(sky_light_sun, 0.0, 1.0);
		A *= 1.0 - texture(sky_light_s0, qc).rgb * off;
		B *= 1.0 - texture(sky_light_s1, qc).rgb * off;
	}
	vec3 d2 = dir * dir;
	return d2.x * (dir.x > 0.0 ? A.r : A.g) + d2.y * (dir.y > 0.0 ? A.b : B.r) + d2.z * (dir.z > 0.0 ? B.g : B.b);
}
