shader_type canvas_item;
// Over a season's poster (SeasonPoster): the picture falls away to its edges, darkest along the foot where the
// words stand, with a little grain.
uniform vec4 shade : source_color = vec4(0.03, 0.03, 0.06, 1.0);
uniform float foot = 0.72;

float grain(vec2 p) {
	return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5453);
}

void fragment() {
	vec2 q = (UV - vec2(0.5, 0.42)) * vec2(1.0, 1.25);
	float edge = smoothstep(0.38, 0.95, length(q)) * 0.55;
	float low = smoothstep(0.66, 0.97, UV.y) * foot;
	float a = 1.0 - (1.0 - edge) * (1.0 - low);
	float g = (grain(floor(UV * vec2(1080.0, 1620.0))) - 0.5) * 0.05;
	COLOR = vec4(shade.rgb + max(g, 0.0), clamp(a + abs(g), 0.0, 1.0));
}
