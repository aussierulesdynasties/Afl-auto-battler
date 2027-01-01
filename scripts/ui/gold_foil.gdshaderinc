// Gold leaf as light runs over it: dark, gold, a bright edge, gold, dark, along `t`.

float foil_hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

// `t` runs 0 to 1 across one turn of the light; `grain` is the leaf's own fine fleck, 0 to 1.
vec3 gold_leaf(float t, float grain) {
	const vec3 DEEP = vec3(0.36, 0.17, 0.02);
	const vec3 GOLD = vec3(0.86, 0.50, 0.09);
	const vec3 PALE = vec3(1.0, 0.86, 0.48);
	float w = fract(t);
	vec3 c = mix(DEEP, GOLD, smoothstep(0.0, 0.3, w));
	c = mix(c, PALE, smoothstep(0.3, 0.46, w) * (1.0 - smoothstep(0.5, 0.58, w)));
	c = mix(c, DEEP, smoothstep(0.72, 1.0, w) * 0.999);
	return c * (0.9 + 0.2 * grain);
}
