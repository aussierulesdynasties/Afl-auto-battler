// The night's backdrop (Oval3DTurf._windows): the flat night colour with the city's glow over the horizon
// (oval3d_city_glow.gdshaderinc), on a sphere round the camera behind everything (at the far plane). Drawn with the
// solid things, not the see-through ones: the match film (Oval3D._film) redraws the picture as it stood before them.
// Shown only while the night's flat colour is the background; as the light goes, the sky draws the same glow.
shader_type spatial;
// It writes its (far) depth, or the background colour is drawn over it after the solid pass; seen from inside, a
// sphere's faces all face away, so culling none costs nothing (culling the front ones, with the ground turned for a
// change of ends, drew none: the in-game check of 1 Dec).
render_mode unshaded, depth_draw_always, cull_disabled, fog_disabled, shadows_disabled;

#include "res://scripts/ui/match/oval3d_city_glow.gdshaderinc"

uniform vec4 backdrop : source_color = vec4(0.0, 0.0, 0.0, 1.0);   // the environment's night colour

varying vec3 dir;

void vertex() {
	dir = normalize(VERTEX);
	vec3 v = (VIEW_MATRIX * vec4(dir, 0.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	// The web build (Compatibility) keeps reversed depth in -1..+1: its far plane is -1. At 0 the sphere stood just in
	// front of the camera and painted the backdrop over the whole night match (13 Dec 2026).
	POSITION.z = -POSITION.w * (1.0 - 1e-6);
#else
	POSITION.z = POSITION.w * 1e-6;   // the far plane (reversed depth): behind every building and hill
#endif
}

void fragment() {
	ALBEDO = backdrop.rgb + city_glow(normalize(dir));
}
