// Gold foil as it is pressed on a footy card: one flat gold, with the light lying across it in clean bars.

// How far along the foil's light a place is, as 0 to 1, `t` running 0 to 1 from one turn of it to the next.
vec3 gold_leaf(float t) {
	const vec3 DEEP = vec3(0.60, 0.40, 0.13);
	const vec3 GOLD = vec3(0.86, 0.65, 0.28);
	const vec3 PALE = vec3(1.0, 0.91, 0.66);
	float w = fract(t);
	float soft = fwidth(t) * 1.5 + 0.004;
	vec3 c = mix(GOLD, DEEP, smoothstep(0.55, 1.0, w) * 0.55);
	c = mix(c, PALE, smoothstep(0.16 - soft, 0.16 + soft, w) * (1.0 - smoothstep(0.34 - soft, 0.34 + soft, w)) * 0.85);
	c = mix(c, PALE, smoothstep(0.385 - soft, 0.385 + soft, w) * (1.0 - smoothstep(0.41 - soft, 0.41 + soft, w)) * 0.85);
	return c;
}
