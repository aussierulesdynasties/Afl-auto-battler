// A floodlight seen from the ground at night (Oval3DTowers): a bright core with a soft halo
// round it, added over the finished picture (after the broadcast film), always facing the camera. The stands and the roof
// still hide it where they stand in front (depth test kept).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled;

uniform float strength = 1.0;     // 0 off .. 1 a night game
uniform float core = 0.12;        // the core's radius, a share of the quad's half width
uniform float brightness = 1.0;   // the core's brightness, added over the finished picture
uniform float halo_amount = 0.45; // the soft light round it, in the night air
uniform float halo_power = 2.5;   // how fast the halo falls off (lower = wider)
uniform vec3 tint = vec3(0.96, 0.98, 1.0);
uniform float cone = 0.0;         // in rain the halo widens below the head, a cone of light falling into the haze

void vertex() {
	// Face the camera, keeping the quad's size.
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(
			vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
			vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
			vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float r = length(d);
	float c = 1.0 - smoothstep(core * 0.6, core, r);
	// below the head (UV.y grows downward) the halo spreads sideways with depth, fading out before the quad's sides and
	// foot (spread out to them, it ended in straight edges: hard pale rectangles in the rain sky, 11 Dec 2026)
	float rh = length(vec2(d.x / (1.0 + cone * 2.0 * max(d.y, 0.0)), d.y));
	float edge = (1.0 - smoothstep(0.55, 1.0, abs(d.x))) * (1.0 - smoothstep(0.55, 1.0, abs(d.y)));
	float halo = pow(max(0.0, 1.0 - rh), halo_power) * halo_amount * mix(1.0, edge, cone);
	ALBEDO = tint * (c * brightness + halo) * strength;
	ALPHA = 1.0;
}
