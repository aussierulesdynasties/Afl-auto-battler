shader_type spatial;
// The ground of a season's poster (SeasonPoster): mown turf in the club's colour, seen from straight
// above, a light band and a dark one in turn, with a fine nap.
render_mode specular_disabled;

uniform vec4 grass : source_color = vec4(0.5, 0.45, 0.75, 1.0);
// How wide a mown band is (m), and how much darker every second one is.
const float BAND = 5.2;
const float DARKER = 0.05;

varying vec3 at;

float speck(vec2 p) {
	return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float band = step(0.5, fract((at.z + 1.2) / (BAND * 2.0)));
	float nap = (speck(at.xz * 46.0) - 0.5) * 0.05 + (speck(at.xz * 17.0) - 0.5) * 0.02;
	ALBEDO = grass.rgb * (1.0 - DARKER * band + nap);
	ROUGHNESS = 1.0;
}
