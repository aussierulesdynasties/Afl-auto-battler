shader_type spatial;
// The premiers' word on the turf in gold leaf (SeasonPoster): the sun and the men's shadows fall on it.
render_mode cull_disabled, specular_disabled;
#include "res://scripts/ui/gold_foil.gdshaderinc"

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float fleck = foil_hash(floor(at.xz * 38.0));
	float t = dot(at.xz, vec2(0.115, 0.16)) + 0.02 * sin(at.x * 2.1 + at.z * 1.3);
	vec3 leaf = gold_leaf(t, fleck);
	// The low sun is warm already: less red in the leaf, or it reads as copper.
	ALBEDO = clamp((leaf + vec3(0.08, 0.07, 0.03)) * vec3(0.88, 1.22, 1.7), 0.0, 1.0);
	ROUGHNESS = 1.0;
}
