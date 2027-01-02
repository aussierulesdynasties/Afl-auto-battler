shader_type spatial;
// The premiers' ground (SeasonPoster): the turf in one colour of the club's jumper, brightest round the huddle.
render_mode specular_disabled, cull_disabled;
#include "res://scripts/ui/poster_grass.gdshaderinc"

uniform vec4 ink : source_color = vec4(1.0);
uniform vec2 huddle = vec2(0.0);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	// The blades show less in a light colour, or white looks dirty.
	float light = dot(ink.rgb, vec3(0.3, 0.6, 0.1));
	vec3 c = ink.rgb * mix(1.0, blades(p), mix(0.5, 0.16, smoothstep(0.05, 0.6, light))) * (1.0 + 0.07 * mown(p));
	c *= 0.86 + 0.34 * exp(-dot(p - huddle, p - huddle) / 70.0);
	ALBEDO = c;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ROUGHNESS = 1.0;
}
