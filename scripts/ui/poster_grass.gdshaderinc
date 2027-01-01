// The match's own turf (assets/oval3d/turf) as a season's poster is laid on it: cut grass seen from straight
// above, mown one way and back in bands, thin and muddy where a hard year has worn it.
uniform sampler2D blades_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blades_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patches_tex : filter_linear_mipmap, repeat_enable;
// How worn the ground is, 0 to 1.
uniform float worn = 0.0;

// How wide a mown band is (m), and how many metres the grass tile covers.
const float MOWN = 3.4;
const float TILE = 4.0;

// Which way the grass of a band leans: 1 or -1.
float mown(vec2 p) {
	float m = fract((p.y + 0.6) / (MOWN * 2.0));
	return smoothstep(0.0, 0.012, m) * smoothstep(0.5, 0.488, m) * 2.0 - 1.0;
}

// Where a place is on the grass tile, turned over from band to band.
vec2 tile_at(vec2 p) {
	return vec2(p.x, p.y * (fract((p.y + 0.6) / (MOWN * 2.0)) < 0.5 ? 1.0 : -1.0)) / TILE;
}

// The grass's own light and dark about 1: the tile is drawn against the match's green, so only how light it
// is counts here.
float blades(vec2 p) {
	vec2 q = tile_at(p);
	float near = dot(texture(blades_tex, q).rgb, vec3(0.3, 0.5, 0.2));
	float wide = dot(texture(blades_tex, q.yx * 0.43 + 0.31).rgb, vec3(0.3, 0.5, 0.2));
	return 1.0 + (mix(near, wide, 0.3) * 2.0 - 1.0) * 1.15;
}

vec3 blade_normal(vec2 p) {
	return texture(blades_n, tile_at(p)).rgb;
}

// How thin the grass is at a place, 0 to 1: in drifts, broken up by the blades still standing.
float bare(vec2 p) {
	float a = texture(patches_tex, p / 27.0 + 0.17).r;
	float b = texture(patches_tex, p / 7.3 + 0.53).r;
	float c = texture(patches_tex, p / 1.7).r;
	float n = a * 0.5 + b * 0.3 + c * 0.2 - 0.12 * (blades(p) - 1.0);
	return smoothstep(0.74 - 0.27 * worn, 0.98 - 0.27 * worn, n) * step(0.001, worn);
}
