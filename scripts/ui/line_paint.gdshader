shader_type spatial;
// A season's result painted on the turf (SeasonPoster): lime sprayed on grass, so the blades show through it
// and its edges are ragged, and it has gone where the ground has.
render_mode cull_disabled, specular_disabled;
#include "res://scripts/ui/poster_grass.gdshaderinc"

uniform vec4 lime : source_color = vec4(0.93, 0.91, 0.87, 1.0);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float held = blades(p);
	ALBEDO = lime.rgb * mix(1.0, held, 0.35);
	ALPHA = mix(0.6, 0.98, smoothstep(0.4, 0.85, held)) * (1.0 - 0.6 * bare(p));
	ROUGHNESS = 1.0;
}
