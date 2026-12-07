// A mirror camera's picture, copied for the materials that show it (Oval3DMirror): the renderer cannot read a picture
// while it draws into it, and the mirror's own camera draws the same materials.
shader_type canvas_item;
render_mode unshaded, blend_disabled;

// The film of water on paving is never glass-flat: what it mirrors smears upright, as lights streak on a wet road.
// The smear's reach up and down, as a share of the picture's height (0: a plain copy).
uniform float blur = 0.0;

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb;
	if (blur > 0.0) {
		float sum = 1.0;
		for (int i = 1; i <= 6; i++) {
			float f = float(i) / 6.0;
			float w = exp(-2.5 * f * f);
			c += (texture(TEXTURE, UV + vec2(0.0, f * blur)).rgb + texture(TEXTURE, UV - vec2(0.0, f * blur)).rgb) * w;
			sum += 2.0 * w;
		}
		c /= sum;
	}
	COLOR = vec4(c, 1.0);
}
