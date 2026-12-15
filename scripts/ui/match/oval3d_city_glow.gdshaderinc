// The city's light on the night sky, looking along `dir` (world): a low warm glow over the horizon after dark, wider
// and brighter under rain cloud, which the streets light from below. Read by the sky (oval3d_sky.gdshader) as the
// light goes and by the night's backdrop (oval3d_city_glow.gdshader). oval_night: 0 by day .. 1 at night
// (Oval3DTurf._windows); oval_city: the ground's city, 1 in town, less in the country (Oval3DTurf.CITY_GLOW_AT).
global uniform float oval_night;
global uniform float oval_wet;
global uniform float oval_city;

vec3 city_glow(vec3 dir) {
	// Clear: a dim warm band low over the skyline under a near-black blue-grey sky; rain cloud: the whole sky a dull lit
	// neutral grey (a hair cool), brightest low, the towers' white light in the cloud (a grey-brown here read as a brown
	// sky over a rain game, 11 Dec 2026). Near neutral as drawn: the night's white balance (Oval3DTurf.BALANCE) warms it.
	float h = max(dir.y, 0.0);
	float spread = mix(0.14, 0.35, oval_wet);
	vec3 low = mix(vec3(0.03, 0.03, 0.026), vec3(0.039, 0.0435, 0.0395), oval_wet);
	vec3 high = mix(vec3(0.003, 0.004, 0.007), vec3(0.0137, 0.0153, 0.0139), oval_wet);
	return mix(high, low, exp(-h / spread)) * oval_night * oval_city;
}
