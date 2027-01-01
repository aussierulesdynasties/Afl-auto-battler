shader_type spatial;
// The paper thrown over the premiers (SeasonPoster): each piece flat in its own colour, both sides.
render_mode cull_disabled, specular_disabled;

uniform vec4 ink : source_color = vec4(1.0);

void fragment() {
	ALBEDO = ink.rgb;
	ROUGHNESS = 1.0;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}
