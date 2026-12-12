// The seats lit as the stands they sit in (Oval3DTurf._seats_as_stands): oval3d_stand.gdshader's light, the sky's
// light with the grass's bounce greyed where the stands are in view (amb_*) and, under a slab, the grass a face
// turned down cannot see (grass_view, occ_*), on one flat colour. Only that: a seat has no texture, atlas, glass,
// mirror, wet film or windows, and 55,000 of them at the MCG made the whole stand shader cost 0.95 ms a frame
// (RTX 4070 SUPER, photo 01's spot at 3008x2000; 13 Dec 2026). Every uniform keeps the stand shader's name, so
// _light_stands sets both alike.
uniform vec4 albedo_col : source_color = vec4(1.0);
uniform float roughness_v = 1.0;
uniform float specular_v = 0.5;
uniform vec3 amb_down = vec3(0.0);
uniform vec3 amb_low = vec3(0.0);
uniform vec3 amb_level = vec3(0.0);
uniform vec3 amb_high = vec3(0.0);
uniform vec3 amb_up = vec3(0.0);
uniform bool use_grass_view = false;
uniform sampler3D grass_view : hint_default_white, filter_linear, repeat_disable;
uniform vec3 grass_view_at = vec3(0.0);
uniform vec3 grass_view_size = vec3(1.0);
uniform vec3 occ_down = vec3(0.0);
uniform vec3 occ_low = vec3(0.0);
uniform vec3 occ_level = vec3(0.0);
uniform float ref_scale = 1.0;

vec3 sky_fix(float y) {
	if (y < -0.5) {
		return mix(amb_low, amb_down, (-y - 0.5) * 2.0);
	} else if (y < 0.0) {
		return mix(amb_level, amb_low, -y * 2.0);
	} else if (y < 0.5) {
		return mix(amb_level, amb_high, y * 2.0);
	}
	return mix(amb_high, amb_up, (y - 0.5) * 2.0);
}

vec3 occ_at(float y) {
	if (y < -0.5) {
		return mix(occ_low, occ_down, (-y - 0.5) * 2.0);
	}
	if (y < 0.0) {
		return mix(occ_level, occ_low, -y * 2.0);
	}
	return occ_level * max(1.0 - y * 2.0, 0.0);
}

void fragment() {
	vec3 a = albedo_col.rgb;
	ALBEDO = a;
	ROUGHNESS = roughness_v;
	SPECULAR = specular_v;
	vec3 v = normalize(-VERTEX);
	float n_y = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float r_y = (INV_VIEW_MATRIX * vec4(reflect(-v, NORMAL), 0.0)).y;
	vec3 fix = a * sky_fix(n_y);
	float nv = clamp(dot(NORMAL, v), 0.0, 1.0);
	vec3 f = vec3(0.04) + (vec3(max(1.0 - roughness_v, 0.04)) - vec3(0.04)) * pow(1.0 - nv, 5.0);
	fix += f * sky_fix(r_y) * ref_scale * (1.0 - roughness_v * 0.6);
	float down_k = smoothstep(0.8, 0.97, -n_y);
	if (use_grass_view && down_k > 0.0) {
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec3 q = ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz + wn * 0.5 - grass_view_at) / grass_view_size;
		float hid = 0.0;
		if (all(greaterThanEqual(q, vec3(0.0))) && all(lessThanEqual(q, vec3(1.0)))) {
			hid = 1.0 - texture(grass_view, q.xzy).r;
		}
		fix += a * occ_at(n_y) * hid * down_k;
		fix += f * (occ_at(r_y) + sky_fix(r_y) * (1.0 - ref_scale)) * hid * down_k * (1.0 - roughness_v * 0.6);
	}
	EMISSION = fix;
}
