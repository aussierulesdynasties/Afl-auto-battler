shader_type canvas_item;
// The premiers' word, pressed in the same foil as the edge (SeasonPoster).
#include "res://scripts/ui/gold_foil.gdshaderinc"

varying vec2 at;

void vertex() {
	at = VERTEX;
}

void fragment() {
	COLOR = vec4(gold_leaf(dot(at, vec2(0.0013, 0.0011)) + 0.12), COLOR.a);
}
