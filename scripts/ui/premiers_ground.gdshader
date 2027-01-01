shader_type spatial;
// The premiers' ground (SeasonPoster): the turf laid in every colour of the club, in the pattern of its
// guernsey, with a line of gold leaf wherever two colours meet, brightest round the huddle.
render_mode specular_disabled;
#include "res://scripts/ui/gold_foil.gdshaderinc"

uniform int design = 0;
uniform vec4 base : source_color = vec4(1.0);
uniform vec4 pattern : source_color = vec4(1.0);
uniform vec4 pattern2 : source_color = vec4(1.0);
uniform vec2 huddle = vec2(0.0);
// The gold line's width and how far apart the mown bands are (m).
const float LINE = 0.13;
const float BAND = 5.2;

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

// Which colour a place (m, from the middle of the poster, down is plus) is in: 0, 1 or 2.
int colour_at(vec2 p) {
	float x = abs(p.x);
	float v = p.y + x * 0.62;      // along a V, its point down
	if (design == 1) {             // stripes
		return int(mod(floor((p.x + 1.05) / 2.1), 2.0) != 0.0);
	} else if (design == 2) {      // hoops
		return int(mod(floor((p.y + 15.0) / 1.9), 2.0) != 0.0);
	} else if (design == 3) {      // sash
		float s = p.x * 0.86 + (p.y + 3.6) * 0.51;
		return int(abs(s) < 2.7);
	} else if (design == 4) {      // yoke
		return int(v < 0.2);
	} else if (design == 5) {      // chevrons
		float c = v + 9.4;
		return int(c > 0.0 && c < 11.4 && mod(c, 3.8) < 1.9);
	} else if (design == 6) {      // panels
		return x < 3.0 ? 1 : (p.x < 0.0 ? 2 : 0);
	} else if (design == 7) {      // one V, its second colour inside it
		return v > 1.6 ? 0 : (v > -2.4 ? 1 : (v > -6.4 ? 2 : 0));
	} else if (design == 8) {      // sides
		float s = x - (5.0 + 0.16 * p.y);
		return s > 0.9 ? 1 : (s > 0.0 ? 2 : 0);
	} else if (design == 9) {      // hoops low on it
		float c = p.y + 5.2;
		return c < 0.0 ? 0 : int(mod(floor(c / 1.9) + 1.0, 3.0));
	} else if (design == 10) {     // two halves
		return v < -0.6 ? 1 : (v < 0.7 ? 2 : 0);
	} else if (design == 11) {     // wings
		return int(length(vec2(p.x, (p.y - 3.5) * 0.62)) > 6.2 && p.y < 3.5);
	} else if (design == 12) {     // two hoops
		float c = p.y + 4.6;
		return c > 0.0 && c < 3.2 ? 1 : (c > 4.6 && c < 7.8 ? 2 : 0);
	}
	float r = x - 5.6;             // plain: its trim down both sides
	return r > 0.0 && r < 1.3 ? 1 : 0;
}

void fragment() {
	vec2 p = at.xz;
	// Four looks at each pixel, so that no edge is stepped.
	vec2 px = fwidth(p) * 0.25;
	vec3 c = vec3(0.0);
	float seam = 0.0;
	for (int k = 0; k < 4; k++) {
		vec2 q = p + px * (k == 0 ? vec2(-1.5, -0.5) : (k == 1 ? vec2(0.5, -1.5) : (k == 2 ? vec2(1.5, 0.5) : vec2(-0.5, 1.5))));
		int own = colour_at(q);
		c += 0.25 * (own == 0 ? base.rgb : (own == 1 ? pattern.rgb : pattern2.rgb));
		float met = 0.0;
		for (int i = 0; i < 8; i++) {
			float a = float(i) * 0.785398;
			met = max(met, float(colour_at(q + vec2(cos(a), sin(a)) * LINE) != own));
		}
		seam += 0.25 * met;
	}
	float band = step(0.5, fract((p.y + 1.2) / (BAND * 2.0)));
	float nap = (foil_hash(floor(p * 46.0)) - 0.5) * 0.05 + (foil_hash(floor(p * 17.0)) - 0.5) * 0.02;
	c *= 1.0 - 0.06 * band + nap;
	float glow = exp(-dot(p - huddle, p - huddle) / 62.0);
	c *= 0.74 + 0.62 * glow;
	vec3 leaf = gold_leaf(dot(p, vec2(0.115, 0.16)), foil_hash(floor(p * 38.0)));
	ALBEDO = mix(c, clamp((leaf + vec3(0.08, 0.07, 0.03)) * vec3(0.88, 1.22, 1.7), 0.0, 1.0), seam);
	ROUGHNESS = 1.0;
}
