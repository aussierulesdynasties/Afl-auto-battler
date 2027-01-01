shader_type spatial;
// The ground of a season's poster (SeasonPoster): the match's turf in the club's colour, with the centre
// circle marked on it, and its earth showing through after a hard year.
render_mode specular_disabled;
#include "res://scripts/ui/poster_grass.gdshaderinc"

uniform vec4 grass : source_color = vec4(0.5, 0.45, 0.75, 1.0);
uniform vec4 straw : source_color = vec4(0.62, 0.56, 0.42, 1.0);
uniform vec4 earth : source_color = vec4(0.40, 0.31, 0.23, 1.0);
uniform vec2 circle = vec2(0.0, -4.6);

varying vec3 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = at.xz;
	float b = blades(p);
	float broad = texture(patches_tex, p / 31.0).r - 0.5;
	vec3 c = grass.rgb * b * (1.0 + 0.11 * mown(p) + 0.3 * broad);
	float mud = bare(p);
	// Thin grass first goes to straw, then shows the earth under it.
	c = mix(c, mix(grass.rgb, straw.rgb, 0.75) * b, smoothstep(0.0, 0.45, mud) * 0.8);
	c = mix(c, earth.rgb * mix(1.0, b, 0.6), smoothstep(0.45, 1.0, mud) * 0.8);
	// The lines: lime on the grass, worn with it.
	float d = length(p - circle);
	float line = max(smoothstep(0.1, 0.06, abs(d - 6.6)), smoothstep(0.1, 0.06, abs(d - 2.0)));
	line *= smoothstep(0.55, 0.95, b + 0.12) * (1.0 - 0.8 * mud);
	ALBEDO = mix(c, vec3(0.78, 0.76, 0.72), line * 0.72);
	NORMAL_MAP = blade_normal(p);
	NORMAL_MAP_DEPTH = 0.4;
	ROUGHNESS = 1.0;
}
