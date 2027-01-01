shader_type canvas_item;
// The premiers' poster's gold edge, as on a footy card (SeasonPoster): gold leaf round the picture with a
// raised lip, and nothing inside it. Sizes are the poster's own pixels.
#include "res://scripts/ui/gold_foil.gdshaderinc"

uniform vec2 whole = vec2(1080.0, 1620.0);
uniform float edge = 34.0;
uniform float line = 5.0;
uniform float gap = 9.0;

void fragment() {
	vec2 p = UV * whole;
	vec2 to = min(p, whole - p);
	float d = min(to.x, to.y);
	float t = dot(p, vec2(0.00115, 0.0016));
	vec3 c = gold_leaf(t, foil_hash(floor(p / 2.0)));
	// The lip: lit from the top left, dark at the bottom right.
	float lit = (to.x < to.y ? sign(whole.x * 0.5 - p.x) : sign(whole.y * 0.5 - p.y));
	c *= 1.0 + 0.28 * lit * (1.0 - smoothstep(0.0, 7.0, d)) - 0.28 * lit * smoothstep(edge - 7.0, edge, d);
	float inner = step(edge + gap, d) * step(d, edge + gap + line);
	float on = max(step(d, edge), inner);
	float shade = smoothstep(edge + 16.0, edge, d) * 0.35;
	COLOR = vec4(mix(vec3(0.0), sqrt(clamp(c, 0.0, 1.0)), on), max(on, shade));
}
