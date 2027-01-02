shader_type spatial;
// The ground of a season's poster (SeasonPoster): the match's turf in the club's colour, with the centre
// circle marked on it.
render_mode specular_disabled;
#include "res://scripts/ui/poster_grass.gdshaderinc"

uniform vec4 grass : source_color = vec4(0.5, 0.45, 0.75, 1.0);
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
	// The lines: lime on the grass.
	float d = length(p - circle);
	float line = max(smoothstep(0.1, 0.06, abs(d - 6.6)), smoothstep(0.1, 0.06, abs(d - 2.0)));
	line *= smoothstep(0.55, 0.95, b + 0.12);
	ALBEDO = mix(c, vec3(0.78, 0.76, 0.72), line * 0.72);
	NORMAL_MAP = blade_normal(p);
	NORMAL_MAP_DEPTH = 0.4;
	ROUGHNESS = 1.0;
}
