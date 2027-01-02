// The match's own turf (assets/oval3d/turf) as a season's poster is laid on it: cut grass seen from straight
// above, mown one way and back in bands.
uniform sampler2D blades_tex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D blades_n : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D patches_tex : filter_linear_mipmap, repeat_enable;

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
	return 1.0 + (mix(near, wide, 0.3) * 2.0 - 1.0) * 0.7;
}

vec3 blade_normal(vec2 p) {
	return texture(blades_n, tile_at(p)).rgb;
}
