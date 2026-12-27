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
// How much brighter a clear night's sky is drawn than its colours (Oval3DTurf.NIGHT_SKY_CLEAR); a wet night's cloud
// keeps its own.
uniform float clear_gain = 1.0;
// A ground's own clear night (Oval3DTurf.NIGHT_SKY_FIT), fitted to its night photo: the share of the city's glow drawn
// (its rise from the top of the sky to the skyline), an even light added in its place (linear), and a tint on the
// whole. A wet night's cloud keeps its own.
uniform float glow_share = 1.0;
uniform vec3 lift = vec3(0.0);
uniform vec3 sky_tint = vec3(1.0);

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
	float clear = 1.0 - oval_wet;
	vec3 c = backdrop.rgb + city_glow(normalize(dir)) * mix(1.0, glow_share, clear) + lift * clear;
	// Dithered by one step of the 3D buffer (the mobile renderer's 10 bits over 0..2): the night's sky is stored before
	// the night's exposure (about 3.9x), only a few steps above black, so undithered its red rose in hard bands, one
	// step a jump of 12 on screen (MCG at photo 05's level, 12 Dec 2026). One step wide, the least that breaks the bands:
	// two steps added a speckle over the film's grain (jury w8).
	float n = fract(52.9829189 * fract(dot(FRAGCOORD.xy, vec2(0.06711056, 0.00583715))));
	ALBEDO = c * mix(vec3(1.0), sky_tint, clear) * mix(clear_gain, 1.0, oval_wet) + (n - 0.5) * (1.0 / 1023.0);
}
