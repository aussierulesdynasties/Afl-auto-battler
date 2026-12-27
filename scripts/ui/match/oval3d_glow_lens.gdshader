// A roof floodlight's glow seen from the ground at night (Oval3DTowers, the roof lamps): oval3d_glow's core and halo,
// but hidden the way light in a lens is. The whole glow shows while its lamp's middle is in sight, and none when it is
// hidden; beyond that only what stands more than near_m nearer the camera than the lamp hides it (faded over fade_m),
// so a truss in front reads dark against the glow while the roof round and behind the lamp does not cut it. A per-pixel
// depth test cut the glow off in a straight line where the quad met the roof just above the lamps (13 Dec), an edge no
// night photo shows.
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, depth_test_disabled, cull_disabled, fog_disabled, shadows_disabled;

uniform float strength = 1.0;     // 0 off .. 1 a night game
uniform float core = 0.12;        // the core's radius, a share of the quad's half width
uniform float brightness = 1.0;   // the core's brightness, added over the finished picture
uniform float halo_amount = 0.45; // the soft light round it, in the night air
uniform float halo_power = 2.5;   // how fast the halo falls off (lower = wider)
uniform vec3 tint = vec3(0.96, 0.98, 1.0);
uniform float near_m = 1.0;       // nearer than the lamp by more than this hides the glow
uniform float fade_m = 2.0;       // ... faded in over this
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;

varying vec4 mid_clip;
varying float mid_z;

void vertex() {
	// Face the camera, keeping the quad's size.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
	vec4 mid = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	mid_clip = PROJECTION_MATRIX * mid;
	mid_z = -mid.z;
}

// How far from the camera the nearest surface is at a screen point (view-space distance along the view axis).
float scene_z(vec2 uv, mat4 inv_proj) {
	float d = texture(depth_tex, uv).r;
	vec4 v = inv_proj * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float c = 1.0 - smoothstep(core * 0.6, core, r);
	float halo = pow(max(0.0, 1.0 - r), halo_power) * halo_amount;
	vec2 uv = mid_clip.xy / mid_clip.w * 0.5 + 0.5;
	bool on = all(greaterThanEqual(uv, vec2(0.0))) && all(lessThanEqual(uv, vec2(1.0)));
	float seen = on && scene_z(uv, INV_PROJECTION_MATRIX) > mid_z - 0.25 ? 1.0 : 0.0;
	seen *= smoothstep(mid_z - near_m - fade_m, mid_z - near_m, scene_z(SCREEN_UV, INV_PROJECTION_MATRIX));
	ALBEDO = tint * (c * brightness + halo) * strength * seen;
	ALPHA = 1.0;
}
