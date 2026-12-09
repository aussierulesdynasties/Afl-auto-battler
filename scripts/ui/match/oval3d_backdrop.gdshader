// A ground's surroundings (GroundModels.backdrop): the walls and roofs of the houses, flats and
// towers, as the background scene painted them in Blender. Each building's own colour (its vertex
// colour) tints the texture's plain wall; where the texture's alpha marks glass or a window frame,
// the texture shows as it is and shines (roughness 0.8 on the wall to 0.13 on the glass).
shader_type spatial;
// No shadows: the surroundings lie past the shadow map's reach, where receiving reads blue-grey.
render_mode shadows_disabled;

uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
// After dark (Oval3DTurf sets it, 0 by day .. 1 at night): a share of the windows lit, warm and cool white, one
// window to about 3 m across and a 3.4 m storey.
global uniform float oval_night;
const float WINDOW_GLOW = 0.55;
varying vec3 wpos;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec4 t = texture(tex, UV);
	ALBEDO = mix(COLOR.rgb * t.rgb, t.rgb, t.a);
	ROUGHNESS = mix(0.8, 0.13, t.a);
	if (oval_night > 0.0) {
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		// cells along each wall's own face, so an angled wall's windows stay square
		float along = dot(wpos.xz, normalize(vec2(-wn.z, wn.x) + vec2(1e-4)));
		vec2 c = floor(vec2(along, wpos.y) / vec2(3.0, 3.4));
		// dusk (pc14): a few offices on, each fully lit and most of them warm
		float on = step(1.0 - 0.38 * min(oval_night * 1.6, 1.0), hash(c + vec2(3.1, 7.7)));
		vec3 col = mix(vec3(1.0, 0.78, 0.5), vec3(0.86, 0.9, 1.0), step(mix(1.0, 0.55, oval_night * oval_night), hash(c + vec2(1.7, 0.3))));
		float wall = 1.0 - smoothstep(0.3, 0.7, abs(wn.y));   // walls, not roofs
		float dusk_gain = 1.0 + 4.0 * oval_night * (1.0 - oval_night);
		EMISSION = col * on * step(0.5, t.a) * sqrt(oval_night) * dusk_gain * WINDOW_GLOW * wall;
	}
}
