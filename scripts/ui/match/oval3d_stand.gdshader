// A ground model's surfaces in a match (Oval3DTurf.light_stands): the model's own colour, roughness
// and metal, lit as before by the sun, the sky and its reflections, with one change (director,
// 2026-11-21: roof undersides "grey, a faint green tint"). The sky's light map has sunlit grass
// below the horizon, as the centre square sees it; a stand's face turned down sees seats and
// concrete. amb_* is the difference between the sky's light with that grass greyed and with it as
// it is, for a face turned straight down, half down, level, half up and straight up: added to the
// sky's own light it greys what a face took from the grass. A face turned up changes by nothing.
// A model's occlusion map (Optus's bronze) dims the sky's light, the correction included.
// A face turned down sees the open grass only past the seats and concrete below it: a ground's grass_view grid
// (tools/grounds/bake_grass_view.gd) holds the share it sees, and the rest of that grass's light becomes the stands'
// own (occ_*: the sky's light with the stands' band in place of the grass, less the face's light as drawn; 13 Dec
// 2026, the Warne slab's underside read 6x its photo against the beam beside it).
shader_type spatial;
render_mode cull_disabled;
#include "res://scripts/ui/match/oval3d_sky_light.gdshaderinc"

uniform sampler2D albedo_tex : source_color, hint_default_white, filter_linear_mipmap, repeat_enable;
uniform bool use_vcol = false;   // the model paints with its vertex colours (Adelaide)
uniform float scissor = 0.0;   // > 0: an alpha-cut sheet (a rail's mesh), cut where the paint's alpha is under it (Board 2, 15 Dec)
uniform vec4 albedo_col : source_color = vec4(1.0);
uniform float grey_out = 0.0;   // takes this share of the colour toward grey (a shut roof over its own lamps)
// a roof's olive underside (soffit) seen from above it, as a sliver along the rails: grey, as the roof's steel reads
// (C2, the cloud's air view of the shut roof: an olive band along each rail)
uniform bool soffit = false;
// A roof's ribbed steel sheet seen from below (GroundModels.RIBS): ribs running front to back (radial from the ground's
// centre in the model's own frame), rib_pitch metres apart at rib_r metres out, shading the sheet by rib_shade of its
// colour peak to peak in a sine across each rib (photo R2, 2022, the Warne roof: 150 mm, 8-9%). Faded out where a rib is
// under ~2 px on screen, so a far roof stays a flat sheet instead of shimmering. rib_pitch 0: no ribs.
uniform float rib_pitch = 0.0;
uniform float rib_r = 105.0;
uniform float rib_shade = 0.0;
varying vec3 model_pos;
uniform float roughness_v = 0.85;
// The model's occlusion map, when it has one (glTF occlusion, red): it dims the sky's light and not the sun's.
uniform bool use_ao = false;
uniform sampler2D ao_tex : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float metallic_v = 0.0;
// The model's own specular (BaseMaterial3D.metallic_specular): leaves (GroundModels._leaf_look) take 0, so the sky's
// sheen does not lie over them as a grey-blue felt (Marvel's planters, round 18j: halving their colour moved the
// render 2-5 levels, the rest was the sky's reflection). Others keep the renderer's 0.5.
uniform float specular_v = 0.5;
// A sheet of many materials' images (tools/grounds/atlas_glb.py): UV2.x picks the tile ((tile + 0.5) / 256), UV2.y is 1
// where the tile repeats. atlas_rect is each tile's place on the sheet; atlas_avg its mean colour (linear) and, in w, the
// deepest mip that stays inside its border, past which the tile fades to its mean as its own mips would.
uniform bool atlas = false;
uniform vec4 atlas_rect[128];
uniform vec4 atlas_avg[128];
uniform vec3 uv_scale = vec3(1.0);
uniform vec3 uv_offset = vec3(0.0);
uniform vec3 amb_down = vec3(0.0);
uniform vec3 amb_low = vec3(0.0);
uniform vec3 amb_level = vec3(0.0);
uniform vec3 amb_high = vec3(0.0);
uniform vec3 amb_up = vec3(0.0);
uniform bool use_grass_view = false;
uniform sampler3D grass_view : hint_default_white, filter_linear, repeat_disable;
uniform vec3 grass_view_at = vec3(0.0);     // the grid's corner in the world (metres)
uniform vec3 grass_view_size = vec3(1.0);   // and its size
uniform vec3 occ_down = vec3(0.0);   // for a face turned straight down, with none of the grass in view
uniform vec3 occ_low = vec3(0.0);    // and half down
uniform vec3 occ_level = vec3(0.0);  // and level (the mirrored light's direction only)
// The sky's reflections are not scaled by the ambient energy as its light is: amb_* x this.
uniform float ref_scale = 1.0;
// A light tower's lamp face by day (Oval3DTowers): 70 m up, it sees the far stands and the city below it far more than
// the grass, so its scattered light takes the stands' grey at the sky's own energy, as the renderer lights it (amb_* x
// ref_scale); at the ambient energy only 40% of the green went and the MCG's white heads read sage (the director's f32,
// 16 Dec 2026). The faces in GroundModels.FULL_FIX too.
uniform bool full_fix = false;
uniform float sheen_k = 1.0;   // PROBE_SHEEN_OFF (fec7e660 15 Dec, mwt only): the grid/seat-file mirrored term x this
uniform float paint_pass = 0.0;   // PROBE_PAINTPASS (fec7e660 15 Dec, mwt only): 1 = draw the diffuse paint only (light = lit / this)
// A translucent roof membrane's underside (the Gabba's PTFE, a material named "membrane_lit*"): the sun
// shining through it, as its own light, with no grey correction (Oval3DTurf._light_stands sets it from the sun).
uniform vec3 through = vec3(0.0);
// A seating bowl's surfaces under a translucent roof (Oval3DTurf.ROOF_FILL): the light the lit membrane above gives off,
// higher than roof_from in the world (the tiers the roof covers).
uniform vec3 roof_fill = vec3(0.0);
uniform float roof_from = 1e6;
// How far that glow follows the fabric's tilt to the sun (Oval3DTurf.THROUGH_TILT; 0 the same all over): the sun comes
// through as it falls on the fabric's top, so a pillow's crest square to the sun passes the most and its flanks less.
// sun_to is the way to the sun in the world; a level panel keeps the plain glow.
uniform vec3 sun_to = vec3(0.0, 1.0, 0.0);
uniform float through_tilt = 0.0;
// After dark the floodlit field lights a membrane's underside from below (Oval3DTurf.UNDER_NIGHT; 0 by day): each face
// takes it as it turns to under_from (a point under the field's middle), so the pillows show by their tilt to the bowl.
uniform vec3 under_light = vec3(0.0);
uniform vec3 under_from = vec3(0.0);
// A material's own light after dark (GroundModels.NIGHT_GLOW, linear): floodlight heads, LED strips. None by day.
uniform vec3 night_glow = vec3(0.0);
// Letters lit after dark on a picture of a sign (GroundModels.NIGHT_SIGNS): its bright parts glow in their own colour.
uniform float sign_glow = 0.0;
// A shut roof's top in daylight (Oval3DTurf._roof_top): the day's sun on the faces seen turned up (NORMAL faces the
// camera on either side here, cull_disabled), which the roof's own lamps below leave unlit; faces seen from below
// (its underside) take none of it.
uniform vec3 top_light = vec3(0.0);
// Glass (a material named *glass*, or a sheet of glass, Oval3DTurf.light_stands): it mirrors the sky it faces, as
// the seen sky draws it (Oval3DTurf._glass_sky: its zenith and horizon, the clouds' share, the ground below), by
// Fresnel: little face-on, most of it at a glancing angle; what is behind the pane (its texture) shows through the
// rest. Its own sky, not the renderer's light map: a shut roof hides the sky from the bowl but not from the glass
// outside, and the light map's sky is the light's, not the one seen (Marvel's Stadium Square, 2026-11-30: the
// photo's glass is pale with the sky's reflections where ours read flat dark navy).
// Rain on it (Oval3DTurf._light_stands: 1 out in the rain, 0 dry or under a shut roof). Soaked paving and roofs go a good
// deal darker and mirror the sky in a thin film; walls darken a little where the rain runs down them.
uniform float wet = 0.0;
uniform bool glass = false;
// Clear glass with open sky behind it (Oval3DTurf.CLEAR_GLASS: a balustrade against the gap under a roof): in place of
// its own paint it shows the sky on along the view, this share of it, under the same reflection.
uniform vec3 clear = vec3(0.0);
// A wet square's mirror (Oval3DMirror): the square drawn again by the match camera turned over under the paving, at
// mirror_y in the world. The film of water on the paving at that height shows it in place of the sky's plain colour.
// The mirror's own camera stands under the paving, and draws nothing that is under it.
uniform bool mirror = false;
uniform sampler2D mirror_tex : filter_linear, repeat_disable;
uniform float mirror_y = 0.0;
// A ground's front glass (Oval3DMirror `GLASS`): one wide picture of what faces it, taken from the glass looking out.
// Glass within facing_reach of where it was taken (facing_at) shows the part of it each mirrored ray points at
// (facing_to: a direction to its place in the picture), and mirrors a fifth of it head-on, not plain glass's
// twentieth: the real panes are coated, and show about a quarter of the sky's brightness (Marvel's Stadium Square,
// the 2025 day photo: the sky 0.40 0.56 0.70, the same sky in the glass 0.09 0.17 0.22).
uniform bool facing = false;
uniform sampler2D facing_tex : filter_linear, repeat_disable;
uniform mat4 facing_to;
uniform vec3 facing_at;
uniform float facing_reach = 0.0;
// Glass outside a ground whose roof moves (Oval3DTurf.light_stands, its "outside" meta): the city's offices and flats,
// whose windows light after dark (oval_night, 0 by day .. 1 at night).
uniform bool lit_windows = false;
uniform int faces = 0;   // a sheet drawn twice (GroundModels.SHELL "both"): 1 its front face only, 2 its back only
// 3 (GroundModels.FRONT_ONLY): its front face only, but both cast its shadow (the MCG clear band's top: seen through from below, its sun shadow as before)
// 4 (GroundModels.NO_SHADOW): both faces drawn, no sun shadow cast (the MCG's white steel over the roof)
uniform float windows_from = 0.0;   // no office windows inside this many metres of the centre (the stadium's own glass)
global uniform float oval_night;
// A paint warmed against the day's blue sky light (GroundModels.night_tint) is taken back to its grey under the night
// lamps; a room behind the glass (GroundModels.LIT_ROOMS) is lit after dark, its own paint as the room seen through.
uniform vec3 night_tint = vec3(1.0);
uniform float lit_room = 0.0;
uniform float lamps = 0.0;   // a room's own lamps, on in every look (GroundModels.DAY_LAMPS; Board 2, 15 Dec)
uniform float day_window = 0.0;   // a window to the outside seen from indoors: the daylight in it, gone after dark (GroundModels.DAY_WINDOWS; under 0, only from level or below)
uniform vec3 field_glass = vec3(0.0);   // glass leaning out over the field: the lit grass it mirrors by day (GroundModels.FIELD_GLASS)
uniform vec3 field_glass_lean = vec3(0.0);   // its lean under the height z and over it (GroundModels.FIELD_GLASS_LEAN)
uniform vec2 field_glass_fence = vec2(86.0, 76.5);   // the grass's half length and half width, to the fence
uniform float open_deck = 0.0;   // an open steel deck from under: the daylight between its bars (GroundModels.OPEN_DECKS)
uniform vec4 refl_zenith : source_color = vec4(0.22, 0.43, 0.78, 1.0);
uniform vec4 refl_horizon : source_color = vec4(0.68, 0.78, 0.88, 1.0);
uniform vec4 refl_ground : source_color = vec4(0.3, 0.3, 0.28, 1.0);
uniform vec4 refl_cloud : source_color = vec4(1.0);
uniform float refl_cover = 0.0;
uniform float refl_energy = 1.0;
uniform float refl_curve = 0.7;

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

// The grass a face cannot see, for its direction: straight down to level, none from half up.
vec3 occ_at(float y) {
	if (y < -0.5) {
		return mix(occ_low, occ_down, (-y - 0.5) * 2.0);
	}
	if (y < 0.0) {
		return mix(occ_level, occ_low, -y * 2.0);
	}
	return occ_level * max(1.0 - y * 2.0, 0.0);
}

vec4 sheet(vec2 uv, vec2 pick) {
	int k = clamp(int(pick.x * 256.0), 0, 127);
	vec4 r = atlas_rect[k];
	vec4 info = atlas_avg[k];
	vec2 g = pick.y > 0.5 ? fract(uv) : clamp(uv, 0.0, 1.0);
	vec2 size = vec2(textureSize(albedo_tex, 0));
	vec2 dx = dFdx(uv) * r.zw;
	vec2 dy = dFdy(uv) * r.zw;
	float lod = log2(max(max(length(dx * size), length(dy * size)), 1e-6));
	float over = max(lod - info.w, 0.0);
	float shrink = exp2(-over);
	vec4 c = textureGrad(albedo_tex, r.xy + g * r.zw, dx * shrink, dy * shrink);
	c.rgb = mix(c.rgb, info.rgb, smoothstep(0.0, 2.0, over));
	return c;
}

void vertex() {
	model_pos = VERTEX;
}

void fragment() {
	if ((faces == 1 && !FRONT_FACING) || (faces == 2 && FRONT_FACING) || (faces == 3 && !FRONT_FACING && !IN_SHADOW_PASS)
			|| (faces == 4 && IN_SHADOW_PASS)) {
		discard;
	}
	vec4 a = (atlas ? sheet(UV, UV2) : texture(albedo_tex, UV * uv_scale.xy + uv_offset.xy)) * albedo_col;
	if (scissor > 0.0 && a.a < scissor) {
		discard;
	}
	if (use_vcol) {
		a.rgb *= COLOR.rgb;
	}
	if (rib_pitch > 0.0) {
		float rs = atan(model_pos.x, -model_pos.z) * rib_r / rib_pitch;   // ribs counted round the ground
		float fade = 1.0 - smoothstep(0.25, 0.5, fwidth(rs));
		a.rgb *= 1.0 + 0.5 * rib_shade * fade * sin(6.2831853 * rs);
	}
	// A shut roof seen from above it (the aerial orbit: the trusses stand over the roof sheet) is outdoors: none of the
	// indoor greying or shade, and the day's sun on every face that sees the sky (round 19 orbit: shaded as from below,
	// the trusses read near-black from the helicopter, where the 27 Nov film and the photos show them pale steel).
	float wy = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y;
	bool mirror_cam = mirror && CAMERA_POSITION_WORLD.y < mirror_y;
	if (mirror_cam && wy < mirror_y + 0.05) {
		discard;
	}
	float above = step(0.001, grey_out) * step(wy + 2.0, CAMERA_POSITION_WORLD.y);
	float seen_over = step(wy + 2.0, CAMERA_POSITION_WORLD.y);
	a.rgb = mix(a.rgb, vec3(dot(a.rgb, vec3(0.3, 0.59, 0.11))), soffit ? max(grey_out, 0.85 * seen_over) : grey_out * (1.0 - above));
	float wn_y = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float wet_up = wet * smoothstep(0.5, 0.95, wn_y);
	a.rgb *= mix(1.0, 0.35, wet_up) * mix(1.0, 0.85, wet * (1.0 - smoothstep(0.5, 0.95, abs(wn_y))));
	a.rgb *= mix(vec3(1.0), night_tint, oval_night);
	ALBEDO = a.rgb;
	ROUGHNESS = roughness_v;
	float ao = use_ao ? texture(ao_tex, UV * uv_scale.xy + uv_offset.xy).r : 1.0;
	if (use_ao) {
		AO = ao;
	}
	METALLIC = metallic_v;
	SPECULAR = specular_v;
	vec3 v = normalize(-VERTEX);
	float n_y = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	float r_y = (INV_VIEW_MATRIX * vec4(reflect(-v, NORMAL), 0.0)).y;
	// The scattered light, for the face's direction (metal does not scatter).
	vec3 fix = a.rgb * sky_fix(n_y) * (full_fix && ref_scale > 0.0 ? ref_scale : 1.0) * (1.0 - metallic_v);
	// The mirrored light, for the direction it mirrors: a face seen at a low angle, or metal,
	// mirrors the grass below as much as it scatters it (Schlick's share, dulled by roughness).
	vec3 f0 = mix(vec3(0.04), a.rgb, metallic_v);
	float nv = clamp(dot(NORMAL, v), 0.0, 1.0);
	// Schlick with roughness, as the renderer's own sky reflection is weighted: a rough face at a grazing angle mirrors
	// far less than a smooth one. The plain Schlick share took out more green than the sky had put in, and a white
	// face seen edge-on (Optus's roof fascia from above) turned purple.
	// (Also Adelaide's big screen and its scoreboard's window frames, 2026-11-22.)
	vec3 f = f0 + (max(vec3(1.0 - roughness_v), f0) - f0) * pow(1.0 - nv, 5.0);
	fix += f * sky_fix(r_y) * ref_scale * (1.0 - roughness_v * 0.6);
	// the grid holds a straight-down view: a face tilted out toward the field sees past the seats below it (taken on a
	// tilted face it drew the Warne tier's beam 18% dark, R2 13 Dec 2026), so it fades in from 55 to 75 degrees down
	float down_k = smoothstep(0.8, 0.97, -n_y);
	if (use_grass_view && down_k > 0.0) {
		// the grid half a metre out from the face, on the side it is seen from
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		vec3 q = ((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz + wn * 0.5 - grass_view_at) / grass_view_size;
		float hid = 0.0;
		if (all(greaterThanEqual(q, vec3(0.0))) && all(lessThanEqual(q, vec3(1.0)))) {
			hid = 1.0 - texture(grass_view, q.xzy).r;   // the grid's slices run up the world's y
		}
		fix += a.rgb * occ_at(n_y) * hid * down_k * (1.0 - metallic_v);
		// and the mirrored light: an underside seen edge-on from the field mirrors far more than it scatters, and it
		// mirrors the grass's whole bounce (the Warne slab's soffit did not move with the scattered light alone)
		// (occ_* end at the stands' band from the face's light as it is drawn; the mirrored light has amb_* at ref_scale)
		fix += f * (occ_at(r_y) + sky_fix(r_y) * (1.0 - ref_scale)) * hid * down_k * (1.0 - roughness_v * 0.6);
	}
	if (use_sky_light) {
		vec3 swp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec3 swn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec3 swr = normalize((INV_VIEW_MATRIX * vec4(reflect(-v, NORMAL), 0.0)).xyz);
		float e = sky_light_read(swp, swn, swn);
		if (e >= 0.0) {
			AO = 0.0;   // the renderer's sky light off: the grid's takes its place
			vec3 kt = sky_light_k * sky_light_tint(swp, swn);
			fix = a.rgb * (1.0 - metallic_v) * kt * e + sheen_k * f * kt * max(sky_light_read(swp, swn, swr), 0.0) * (1.0 - roughness_v * 0.6);
		}
	}
	fix *= 1.0 - above;
	float top = mix(max(n_y, 0.0), clamp(0.35 + 0.65 * n_y, 0.0, 1.0), above);
	// the fabric's top faces away from the underside seen (NORMAL faces the camera)
	vec3 top_n = -normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	float thr = mix(1.0, max(dot(top_n, sun_to), 0.0) / max(sun_to.y, 0.15), through_tilt);
	vec3 under_to = normalize(under_from - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 under = under_light * max(dot(-top_n, under_to), 0.0);
	EMISSION = fix * ao + a.rgb * (through * thr + under) * step(n_y, 0.0) + a.rgb * top_light * top;
	EMISSION += a.rgb * roof_fill * ao * smoothstep(roof_from - 0.3, roof_from + 0.3, wy);
	if (wet_up > 0.0) {
		// the film of water: the sky it faces, by Schlick's share (water's 0.02 head-on)
		float fw = 0.02 + 0.98 * pow(1.0 - nv, 5.0);
		vec3 sky_w = mix(refl_horizon.rgb, refl_zenith.rgb, smoothstep(0.0, refl_curve, max(r_y, 0.0)));
		sky_w = mix(sky_w, refl_cloud.rgb, refl_cover * 0.6 * smoothstep(0.0, 0.15, r_y));
		// low over the ground the mirrored ray meets the buildings round a square, not the sky: the film mirrors their dark
		// (the sky to the horizon read as pale frost from the square, PC checks pc4-pc6); from above it shows the sky
		sky_w = mix(refl_ground.rgb, sky_w, smoothstep(0.15, 0.5, r_y));
		vec3 film_c = sky_w * refl_energy * 0.35;   // 0.8 read as a pale frosted film on the PC (pc3)
		if (mirror && !mirror_cam && abs(wy - mirror_y) < 0.3) {
			film_c = texture(mirror_tex, vec2(SCREEN_UV.x, 1.0 - SCREEN_UV.y)).rgb;
		}
		EMISSION += film_c * fw * wet_up;
	}
	if (glass) {
		float fr = 0.05 + 0.95 * pow(1.0 - nv, 5.0);
		vec3 gp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
		vec4 fp = facing_to * vec4((INV_VIEW_MATRIX * vec4(reflect(-v, NORMAL), 0.0)).xyz, 0.0);
		vec2 fuv = fp.xy / max(fp.w, 1e-4) * vec2(0.5, -0.5) + 0.5;
		vec2 fe = min(fuv, 1.0 - fuv);
		// none of it past the picture's edge or behind its camera; the plain sky takes over there
		float fk = (facing && distance(gp, facing_at) < facing_reach) ? step(1e-4, fp.w) * smoothstep(0.0, 0.06, min(fe.x, fe.y)) : 0.0;
		fr = mix(fr, 0.2 + 0.8 * pow(1.0 - nv, 5.0), fk);
		vec3 sky_c = mix(refl_horizon.rgb, refl_zenith.rgb, smoothstep(0.0, refl_curve, max(r_y, 0.0)));
		sky_c = mix(sky_c, refl_cloud.rgb, refl_cover * 0.6 * smoothstep(0.0, 0.15, r_y));
		vec3 seen = mix(refl_ground.rgb, sky_c, smoothstep(-0.03, 0.03, r_y));
		ALBEDO *= 1.0 - fr;
		vec3 mirrored = seen * refl_energy;
		if (fk > 0.0) {
			mirrored = mix(mirrored, texture(facing_tex, fuv).rgb, fk);
		}
		EMISSION = EMISSION * (1.0 - fr) + mirrored * fr;
		if (clear.g > 0.0) {
			float t_y = (INV_VIEW_MATRIX * vec4(-v, 0.0)).y;   // the view ray on past the pane
			vec3 sky_t = mix(refl_horizon.rgb, refl_zenith.rgb, smoothstep(0.0, refl_curve, max(t_y, 0.0)));
			sky_t = mix(sky_t, refl_cloud.rgb, refl_cover * 0.6 * smoothstep(0.0, 0.15, t_y));
			ALBEDO = vec3(0.0);
			EMISSION = sky_t * refl_energy * clear * (1.0 - fr) + mirrored * fr;
		}
		SPECULAR = 0.0;
	}
	vec3 wp = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (lit_windows && oval_night > 0.0 && length(wp.xz) > windows_from) {
		// the offices and flats round the ground after dark: a share of their windows lit, warm and cool white
		vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
		// cells run along each wall's own face, so a wall at any angle gets square windows, not slanted ones
		float along = dot(wp.xz, normalize(vec2(-wn.z, wn.x) + vec2(1e-4)));
		vec2 c = floor(vec2(along, wp.y) / vec2(3.0, 3.4));
		// a glass wall is all window; a tower drawn in render with its glass painted dark (pc14: the cream tower by the
		// square and one more stood black all night) lights only its dark glass, one floor's bay at a time (its texture's
		// tile: tools/grounds/marvel/landmarks.py facade_tex, a floor high and about 6 m along)
		float pane = 1.0;
		if (!glass) {
			// only up among a tower's floors (pc15: a dark prop at street level, the cow, a bench's side, a tree's crown,
			// lit up whole as a window): 22 m is above the square's tallest crown and its sculptures
			pane = (1.0 - smoothstep(0.12, 0.22, max(a.r, max(a.g, a.b)))) * step(22.0, wp.y);
			c = floor(UV);
		}
		float on = step(1.0 - 0.38 * min(oval_night * 1.6, 1.0), fract(sin(dot(c + vec2(3.1, 7.7), vec2(12.9898, 78.233))) * 43758.5453));
		// dusk (pc14): a few offices on, each fully lit and most of them warm, not every window half lit in pale patches
		vec3 col = mix(vec3(1.0, 0.78, 0.5), vec3(0.86, 0.9, 1.0),
				step(mix(1.0, 0.55, oval_night * oval_night), fract(sin(dot(c + vec2(1.7, 0.3), vec2(12.9898, 78.233))) * 43758.5453)));
		float wall = 1.0 - smoothstep(0.3, 0.7, abs(n_y));
		float dusk_gain = 1.0 + 4.0 * oval_night * (1.0 - oval_night);
		EMISSION += col * on * pane * wall * sqrt(oval_night) * dusk_gain * 0.55;
	}
	float room = max(lamps, lit_room * oval_night);   // a room's own lamps by day, the lit rooms after dark: the larger, never the sum
	if (room > 0.0) {
		EMISSION += a.rgb * vec3(1.0, 0.88, 0.7) * room;
	}
	if (day_window < 0.0) {   // only seen from level with it or from below: from above, the dark ground through it
		EMISSION -= a.rgb * day_window * (1.0 - oval_night) * smoothstep(-0.14, -0.06, (INV_VIEW_MATRIX * vec4(-v, 0.0)).y);
	} else {
		EMISSION += a.rgb * day_window * (1.0 - oval_night);
	}
	EMISSION += a.rgb * open_deck * step(n_y, -0.5) * (1.0 - oval_night);
	if (field_glass.g > 0.0) {
		vec3 to_glass = (INV_VIEW_MATRIX * vec4(-v, 0.0)).xyz;
		vec3 out_n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		out_n *= dot(out_n, to_glass) > 0.0 ? -1.0 : 1.0;
		// no two panes hang quite alike, so the mirrored grass breaks from pane to pane (the December 2025 photo)
		vec2 hang = fract(sin(vec2(floor(UV.x) + 3.1, floor(UV.x) + 7.7) * vec2(12.9898, 78.233)) * 43758.5453) - 0.5;
		out_n = normalize(out_n + vec3(0.0, 0.006 * hang.x - mix(field_glass_lean.x, field_glass_lean.y, step(field_glass_lean.z, wp.y)), 0.0)
				+ cross(out_n, vec3(0.0, 1.0, 0.0)) * 0.05 * hang.y);
		vec3 down = reflect(to_glass, out_n);
		vec2 lands = wp.xz + down.xz * wp.y / max(-down.y, 0.001);
		float on_grass = 1.0 - smoothstep(0.96, 1.0, length(lands / field_glass_fence));
		// the diamonds of the cut (Oval3DTurf.MOWING, 6.7 m bands), softened where they are finer than the picture
		vec2 band = vec2(lands.x + lands.y, lands.y - lands.x) * 0.7071 / 6.7;
		vec2 cut = smoothstep(-0.35, 0.35, sin(band * PI)) - 0.5;
		float mown = 1.0 + 0.3 * (cut.x + cut.y) / (1.0 + 2.0 * max(fwidth(band.x), fwidth(band.y)));
		float mirrored_field = on_grass * (1.0 - oval_night);
		mown *= mix(1.0, 0.6, wet);   // the rain's duller grass
		EMISSION = mix(EMISSION, field_glass * mown * (1.0 - 0.4 * smoothstep(0.022, 0.036, a.g)), mirrored_field);   // the mullions darker
		ALBEDO *= 1.0 - mirrored_field;
		SPECULAR *= 1.0 - mirrored_field;
	}
	EMISSION += night_glow * oval_night;
	EMISSION += a.rgb * smoothstep(0.35, 0.55, max(a.r, max(a.g, a.b))) * sign_glow * oval_night;
	if (paint_pass > 0.5) {   // the diffuse paint as drawn (texture, vertex colour, greying, wet, night tint); glass 0 (mirror, not paint x light)
		EMISSION = glass ? vec3(0.0) : a.rgb * (1.0 - metallic_v) * paint_pass;   // paint_pass = gain
		ALBEDO = vec3(0.0); SPECULAR = 0.0; ROUGHNESS = 1.0; METALLIC = 0.0; AO = 0.0;
	}
}
