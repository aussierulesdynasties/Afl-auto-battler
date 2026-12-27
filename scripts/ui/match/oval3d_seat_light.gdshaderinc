// The seats lit as the stands they sit in (Oval3DTurf._seats_as_stands): oval3d_stand.gdshader's light, the sky's
// light with the grass's bounce greyed where the stands are in view (amb_*) and, under a slab, the grass a face
// turned down cannot see (grass_view, occ_*), on one flat colour. Only that: a seat has no texture, atlas, glass,
// mirror, wet film or windows, and 55,000 of them at the MCG made the whole stand shader cost 0.95 ms a frame
// (RTX 4070 SUPER, photo 01's spot at 3008x2000; 13 Dec 2026). Every uniform keeps the stand shader's name, so
// _light_stands sets both alike.
#define SKY_LIGHT_OFF 1.5
#include "res://scripts/ui/match/oval3d_sky_light.gdshaderinc"
#include "res://scripts/ui/match/oval3d_seat_probe.gdshaderinc"
// the seat template's front (out over the pan, away from the backrest), in its own frame
uniform vec3 seat_front = vec3(0.0, 0.0, 1.0);
// the seat's light (seat_blend): front + 256 back, up + 256 down, right + 256 left, 2 + R/G byte + 256 B/G byte
varying flat vec4 seat_c;
varying flat vec3 seat_f;
varying flat vec3 seat_u;
uniform vec4 albedo_col : source_color = vec4(1.0);
uniform float roughness_v = 1.0;
uniform float specular_v = 0.5;
uniform vec3 amb_down = vec3(0.0);
uniform vec3 amb_low = vec3(0.0);
uniform vec3 amb_level = vec3(0.0);
uniform vec3 amb_high = vec3(0.0);
uniform vec3 amb_up = vec3(0.0);
uniform bool use_grass_view = false;
uniform sampler3D grass_view : hint_default_white, filter_linear, repeat_disable;
uniform vec3 grass_view_at = vec3(0.0);
uniform vec3 grass_view_size = vec3(1.0);
uniform vec3 occ_down = vec3(0.0);
uniform vec3 occ_low = vec3(0.0);
uniform vec3 occ_level = vec3(0.0);
uniform float ref_scale = 1.0;
// The grass's green taken out at the sky's own energy, as the renderer lights the seat (amb_* x ref_scale), as the stand
// shader's full_fix: the seats in GroundModels.FULL_FIX.
uniform bool full_fix = false;
uniform float sheen_k = 1.0;   // PROBE_SHEEN_OFF (fec7e660 15 Dec, mwt only): the grid/seat-file mirrored term x this
uniform float paint_pass = 0.0;   // PROBE_PAINTPASS (fec7e660 15 Dec, mwt only): 1 = draw the diffuse paint only (light = lit / this)
// decode check (film tool PROBE_DECODEQ, fec7e660 15 Dec): 1-6 draws only kt x that facing's decoded light (front back up down
// right left), no albedo, no renderer light, so one pixel of the seat is its instance numbers as the shader reads them
uniform int seat_light_debug = 0;
// Moulded seats (fec7e660 17 Dec, moulded seats): mould > 0 shades each seat across its own shell (seat_lo-seat_hi, in the
// template's frame): a bright sheen over the top of the shell, the sides falling into near-black gaps, the foot in the
// row's shadow, and on a backrest the folded pan's lip shadow just above crease_y (the pan's top), so back and pan
// read as two stacked shells; the normal bends with the roll so the light moves across the shell. hue_mix 1 gives
// the seat hue_to (linear, luminance 1) at its own brightness. 0 = one flat colour (the other grounds).
uniform float mould = 0.0;
uniform vec3 seat_lo = vec3(-0.5);
uniform vec3 seat_hi = vec3(0.5);
uniform vec3 hue_to = vec3(1.0);
uniform float hue_mix = 0.0;
uniform float crease_y = -1e6;
varying vec3 seat_p;
varying vec3 seat_vx;
varying vec3 seat_vy;

vec3 sky_fix(float y) {
	if (y < -0.5) {
		return mix(amb_low, amb_down, (-y - 0.5) * 2.0);
	} else if (y < 0.0) {
		return mix(amb_level, amb_low, -y * 2.0);
	} else if (y < 0.5) {
		return mix(amb_level, amb_high, y * 2.0);
	}
	return mix(amb_high, amb_up, (y - 0.5) * 2.0);
}

vec3 occ_at(float y) {
	if (y < -0.5) {
		return mix(occ_low, occ_down, (-y - 0.5) * 2.0);
	}
	if (y < 0.0) {
		return mix(occ_level, occ_low, -y * 2.0);
	}
	return occ_level * max(1.0 - y * 2.0, 0.0);
}

// Seat k's light (INSTANCE_CUSTOM: x its index, w 2 when it has one) from both files (oval3d_seat_probe), mixed by the sun's
// strength s: each facing's light sky + s x (day - sky), and its colour the mix's own (each file's R/G and B/G weighted by
// that file's share of the mixed light, its six facings summed), handed on as the bytes the fragment reads.
vec4 seat_blend(int k) {
	float s = clamp(seat_light_sun, 0.0, 1.0);
	vec4 a0 = seat_texel(false, k, 0), a1 = seat_texel(false, k, 1);
	vec4 b0 = seat_texel(true, k, 0), b1 = seat_texel(true, k, 1);
	vec4 la = seat_dec4(a0), lb = seat_dec4(b0);
	vec4 ma = seat_dec4(a1), mb = seat_dec4(b1);
	vec4 e0 = seat_enc4(mix(lb, la, s));
	vec4 e1 = seat_enc4(vec4(mix(mb.xy, ma.xy, s), 0.0, 0.0));
	float wa = s * (la.x + la.y + la.z + la.w + ma.x + ma.y);
	float wb = (1.0 - s) * (lb.x + lb.y + lb.z + lb.w + mb.x + mb.y);
	vec2 c = (wa + wb) > 0.0 ? (a1.zw * wa + b1.zw * wb) / (wa + wb) : a1.zw;   // R/G and B/G bytes are linear in the ratio
	c = clamp(floor(c + 0.5), 0.0, 255.0);
	return vec4(e0.x + 256.0 * e0.y, e0.z + 256.0 * e0.w, e1.x + 256.0 * e1.y, 2.0 + c.x + 256.0 * c.y);
}

void vertex() {
	seat_p = VERTEX;
	seat_vx = normalize((MODELVIEW_MATRIX * vec4(1.0, 0.0, 0.0, 0.0)).xyz);
	seat_vy = normalize((MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	seat_c = INSTANCE_CUSTOM;
	if (use_seat_light && INSTANCE_CUSTOM.w > 1.5) {
		seat_c = seat_blend(int(INSTANCE_CUSTOM.x + 0.5));
	}
	seat_f = normalize((MODEL_MATRIX * vec4(seat_front, 0.0)).xyz);
	seat_u = normalize((MODEL_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
}

void fragment() {
	vec3 a = albedo_col.rgb;
	if (mould > 0.0) {
		const vec3 LUM = vec3(0.2126, 0.7152, 0.0722);
		a = mix(a, hue_to * dot(a, LUM), hue_mix);
		a = mix(a, vec3(dot(a, LUM)), 0.7 * (1.0 - step(seat_lo.y - 0.005, seat_p.y)));   // the stand under a pan
		vec3 u = clamp((seat_p - seat_lo) / max(seat_hi - seat_lo, vec3(1e-4)), 0.0, 1.0);
		float sx = 2.0 * u.x - 1.0;
		float side = smoothstep(0.62, 1.0, abs(sx));
		float lip = smoothstep(0.86, 1.0, u.y);
		float sheen = smoothstep(0.6, 0.9, u.y) * (1.0 - 0.5 * smoothstep(0.96, 1.0, u.y)) * (1.0 - side);
		float crease = step(crease_y, seat_p.y) * (1.0 - smoothstep(crease_y + 0.01, crease_y + 0.06, seat_p.y));
		NORMAL = normalize(NORMAL + mould * (seat_vx * sign(sx) * side * 0.9 + seat_vy * lip * 0.8));
		float mk = mix(1.0, 0.12, mould * pow(side, 1.3))
				* mix(1.0, mix(0.3, 1.0, smoothstep(0.0, 0.2, u.y)), mould)
				* mix(1.0, 0.3, mould * crease);
		a *= mk * (1.0 + 1.1 * mould * sheen);
		a = min(mix(a, vec3(dot(a, LUM)), 0.2 * mould * sheen), vec3(1.0));
	}
	ALBEDO = a;
	ROUGHNESS = roughness_v;
	SPECULAR = specular_v;
	vec3 v = normalize(-VERTEX);
	float n_y = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float r_y = (INV_VIEW_MATRIX * vec4(reflect(-v, NORMAL), 0.0)).y;
	vec3 fix = a * sky_fix(n_y) * (full_fix && ref_scale > 0.0 ? ref_scale : 1.0);
	float nv = clamp(dot(NORMAL, v), 0.0, 1.0);
	vec3 f = vec3(0.04) + (vec3(max(1.0 - roughness_v, 0.04)) - vec3(0.04)) * pow(1.0 - nv, 5.0);
	vec3 fr = f * (1.0 - roughness_v * 0.6);
	if (mould > 0.0) {   // (17 Dec D5, fec7e660) the renderer's own reflection weight (mobile environment BRDF), not
		// Schlick: side-on, Schlick gave ~0.5 where the renderer reflects ~0.1, so the green taken out left purple-pink
		vec4 gr = roughness_v * vec4(-1.0, -0.0275, -0.572, 0.022) + vec4(1.0, 0.0425, 1.04, -0.04);
		vec2 ge = vec2(-1.04, 1.04) * (min(gr.x * gr.x, exp2(-9.28 * nv)) * gr.x + gr.y) + gr.zw;
		float f0 = 0.16 * specular_v * specular_v;
		fr = vec3(ge.x * f0 + ge.y * clamp(50.0 * f0, 0.0, 1.0));
	}
	fix += fr * sky_fix(r_y) * ref_scale;
	float down_k = smoothstep(0.8, 0.97, -n_y);
	if (use_grass_view && down_k > 0.0) {
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec3 q = ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz + wn * 0.5 - grass_view_at) / grass_view_size;
		float hid = 0.0;
		if (all(greaterThanEqual(q, vec3(0.0))) && all(lessThanEqual(q, vec3(1.0)))) {
			hid = 1.0 - texture(grass_view, q.xzy).r;
		}
		fix += a * occ_at(n_y) * hid * down_k;
		fix += fr * (occ_at(r_y) + sky_fix(r_y) * (1.0 - ref_scale)) * hid * down_k;
	}
	if (use_seat_light && seat_c.w > 1.5) {
		vec3 lo = mod(seat_c.xyz, 256.0);
		vec3 hi = floor(seat_c.xyz / 256.0);
		vec3 swn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 swr = normalize((INV_VIEW_MATRIX * vec4(reflect(-v, NORMAL), 0.0)).xyz);
		float lf = seat_dec(lo.x), lb = seat_dec(hi.x), lu = seat_dec(lo.y), ld = seat_dec(hi.y), lr = seat_dec(lo.z), ll = seat_dec(hi.z);
		float cw = seat_c.w - 2.0;
		vec2 ct = sky_light_c_range.x + vec2(mod(cw, 256.0), floor(cw / 256.0)) / 255.0 * (sky_light_c_range.y - sky_light_c_range.x);
		vec3 kt = seat_light_k * vec3(ct.x, 1.0, ct.y);
		AO = 0.0;
		fix = a * kt * seat_cube(swn, seat_f, seat_u, lf, lb, lu, ld, lr, ll)
				+ sheen_k * f * kt * seat_cube(swr, seat_f, seat_u, lf, lb, lu, ld, lr, ll) * (1.0 - roughness_v * 0.6);
		if (seat_light_debug > 0) {
			float l = seat_light_debug == 1 ? lf : (seat_light_debug == 2 ? lb : (seat_light_debug == 3 ? lu : (seat_light_debug == 4 ? ld : (seat_light_debug == 5 ? lr : ll))));
			ALBEDO = vec3(0.0);
			SPECULAR = 0.0;
			fix = kt * l;
		}
	} else if (use_sky_light) {
		vec3 swp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 swn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 swr = normalize((INV_VIEW_MATRIX * vec4(reflect(-v, NORMAL), 0.0)).xyz);
		float e = sky_light_read(swp, swn, swn);
		if (e >= 0.0) {
			AO = 0.0;
			vec3 kt = sky_light_k * sky_light_tint(swp, swn);
			fix = a * kt * e + sheen_k * f * kt * max(sky_light_read(swp, swn, swr), 0.0) * (1.0 - roughness_v * 0.6);
		}
	}
	EMISSION = fix;
	if (paint_pass > 0.5) {   // the seat's diffuse paint only
		EMISSION = a * paint_pass;   // paint_pass = gain
		ALBEDO = vec3(0.0); SPECULAR = 0.0; ROUGHNESS = 1.0; AO = 0.0;
	}
}
