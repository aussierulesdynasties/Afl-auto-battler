shader_type canvas_item;
// Light crossing a gold premiers' poster (SeasonPosterFrame): a soft bar of it, slanted, over the whole
// card, and much brighter where the card is gold. `at` carries it from one corner to the other.

uniform float at = -1.0;
uniform float tall = 1.5;

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float across = (UV.x + UV.y * tall * 0.45) / (1.0 + tall * 0.45);
	float d = across - at;
	float bar = exp(-d * d * 90.0) + 0.45 * exp(-(d + 0.16) * (d + 0.16) * 900.0);
	// Gold: a lot more red than blue, and bright.
	float gold = smoothstep(0.22, 0.5, c.r - c.b) * smoothstep(0.35, 0.75, c.g);
	vec3 rainbow = 0.5 + 0.5 * cos(6.2832 * (d * 3.0 + UV.y * 0.6) + vec3(0.0, 2.1, 4.2));
	vec3 light = mix(vec3(1.0, 0.95, 0.82), rainbow, 0.35);
	COLOR = vec4(c.rgb + light * bar * (0.2 + 0.85 * gold), c.a);
}
