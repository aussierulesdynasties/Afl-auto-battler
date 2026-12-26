// The land round a ground, seen from its own street (GroundModels.DETAILED_LAND): the painted map (0.7 to 1 m a pixel) with the
// grain the map is too coarse to hold, picked by the map's own colour: grass clumps on green, stones on asphalt, pavers and
// their joints on paving. The grain (tools/grounds/land_detail.py; 0.5 leaves the map as it is) fades out by its mipmaps, so from the
// air the land keeps the map's colours. Lit as the plain ring: rough, no sheen, no shadows received. Looks only.
shader_type spatial;
render_mode shadows_disabled;

uniform sampler2D map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint = vec3(1.0);
// the nearest 640 m traced sharp (tools/grounds/near_land.py), laid over the map where its alpha says so; near_scale: the map's width over its width, 0 = none
uniform sampler2D near_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float near_scale = 0.0;
// a hill standing over the ground goes dark with the sky after sunset: land this many metres up and more; 0 = none (GroundModels.DARK_HILLS)
uniform float hills_from = 0.0;
global uniform float oval_night;

varying vec2 xz;
varying float up;

void vertex() {
	xz = VERTEX.xz;
	up = VERTEX.y;
}

void fragment() {
	vec4 broad = texture(grain, xz / 83.0);
	// the map's soft pixel edges wander a little, as a lawn's edge does
	vec2 at = UV + (broad.ra - 0.5) * 0.0004;
	vec3 c = texture(map, at).rgb;
	if (near_scale > 0.0) {
		vec4 n = texture(near_map, (UV - 0.5) * near_scale + 0.5 + (broad.ra - 0.5) * 0.0006);
		c = mix(c, n.rgb, n.a);
	}
	float top = max(c.r, max(c.g, c.b));
	float low = min(c.r, min(c.g, c.b));
	float lum = dot(c, vec3(0.2126, 0.7152, 0.0722));
	float water = smoothstep(0.0, 0.02, min(c.g, c.b) - c.r * 1.25);
	float green = smoothstep(0.04, 0.16, (c.g - max(c.r, c.b)) / max(top, 0.001)) * (1.0 - water);
	float paving = smoothstep(0.15, 0.24, lum) * (1.0 - green) * (1.0 - water);
	float road = (1.0 - paving) * (1.0 - green) * (1.0 - water) * (1.0 - smoothstep(0.12, 0.3, (top - low) / max(top, 0.001)));
	float earth = max(0.0, 1.0 - green - paving - road - water);
	float g = (texture(grain, xz / 6.3).r - 0.5) * (green + earth * 0.8);
	g += (texture(grain, xz / 4.1).g - 0.5) * road;
	g += (texture(grain, xz / 4.8).b - 0.5) * paving;
	g += (broad.a - 0.5) * (green + earth) * 0.8;
	ALBEDO = c * tint * (1.0 + 2.0 * g);
	if (hills_from > 0.0) {
		ALBEDO *= 1.0 - 0.95 * clamp(oval_night, 0.0, 1.0) * smoothstep(hills_from, hills_from * 3.0, up);
	}
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
