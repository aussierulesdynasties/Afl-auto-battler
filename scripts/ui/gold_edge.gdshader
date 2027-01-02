shader_type canvas_item;
// The premiers' poster's gold edge, as on a footy card (SeasonPoster): flat foil round the picture, a hairline
// cut in it, and nothing inside it. Sizes are the poster's own pixels.
#include "res://scripts/ui/gold_foil.gdshaderinc"

uniform vec2 whole = vec2(1080.0, 1620.0);
uniform float edge = 34.0;
uniform float cut = 24.0;

void fragment() {
	vec2 p = UV * whole;
	vec2 to = min(p, whole - p);
	float d = min(to.x, to.y);
	vec3 c = gold_leaf(dot(p, vec2(0.00062, 0.00052)));
	c *= 1.0 - 0.5 * step(cut, d) * step(d, cut + 2.0);
	COLOR = vec4(c, step(d, edge));
}
