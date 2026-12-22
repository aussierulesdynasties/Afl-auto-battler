// PROTOTYPE: the 3D footballer's kit. The pipeline packs the same smooth region fields the
// sprite masks use (kit_<region>): COLOR = guernsey, shorts, sock, boot; UV2.x = hair. Each
// region draws where its field passes 0.5, per pixel, so a hem or armhole is a clean curve.
// The club's guernsey design and the number come from the guernsey coordinates the sprites'
// design pass renders (ard_body._store_guernsey_coords): UV = (across from the wearer's right,
// up from the hem), UV2.y = front 1 / back 0. The design and number functions below are
// copied unchanged from assets/vignette/figure.gdshader, so a club wears the same guernsey
// in 3D as in the vignettes; change them there first and copy them back.
// On the socks UV.y is where the sock band sits (0..1, 17 to 11 cm below the knee).
shader_type spatial;

// His own skin and hair (Appearance.SKIN, HAIR), per figure (Oval3D._dress).
instance uniform vec4 skin : source_color = vec4(0.76, 0.57, 0.45, 1.0);
instance uniform vec4 hair : source_color = vec4(0.15, 0.10, 0.07, 1.0);
// The scalp under his style (Oval3D.SCALP): 0 hair colour (the body's own painted crop, no
// look), 1 bare skin (bald, and under a style's shell: the shell has its own hairline),
// 2 clippered (buzz: the skin through the hair), 3 under a style on the MetaHuman (bare at the
// forehead's hairline, hair colour behind it), 4 clippered on the MetaHuman (bare at the
// forehead's hairline, clippered behind it: a buzz or undercut's sides start where hair grows).
instance uniform int scalp = 0;
const float BUZZ_COVER = 0.55;
// A clippered cut's hairline on the MetaHuman (4): how far forward his scalp faces (UV2.y) where
// the clippered hair fades into his forehead's skin.
const float HAIRLINE_FROM = 0.45;
const float HAIRLINE_TO = 0.6;
uniform vec4 shorts : source_color;
uniform vec4 boot : source_color = vec4(0.06, 0.06, 0.07, 1.0);
// The club's kit (GameDB.club_guernsey) as the vignettes' figure material takes it, one kit.
uniform vec4 kit_base[1];
uniform vec4 kit_pattern[1];
uniform vec4 kit_pattern2[1];
uniform vec4 kit_pattern3[1];
uniform float kit_design[1];
// The digits 0-9, one layer each (R fill, G outline), padded and with mipmaps (Oval3D.digits_3d):
// from the main camera a number is about a dozen pixels tall, and a digit read off one sheet with no
// mipmaps came out as scattered texels that changed every frame (a 35 read as 56).
uniform sampler2DArray digits_arr : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kit_atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform ivec2 kit_grid = ivec2(1, 1);
// A current guernsey's picture (tools/kits/guernsey3d/edges.py): each channel is how far a dot lies
// inside one of the club's colours, 0.5 on that colour's edge, so an edge is drawn sharp at any size.
// kit_colours: those colours (data/kits_today.csv), alpha 0 where the club has fewer than four.
uniform sampler2D kit_edges : filter_linear_mipmap, repeat_disable;
uniform vec4 kit_colours[4] : source_color;
const float EDGE_REACH = 20.0;   // dots from the edge to a channel's 0 or 1 (edges.py's REACH)
const float MARK_REACH = 8.0;    // in a club mark a channel is the colour's share of the dot, times this (edges.py)
// How far either side of the seam (Oval3D._kit_edges) the front and back pictures are split by the seam itself (m).
const float SEAM_M = 0.015;
// A current guernsey's collar and armhole bindings (data/kits_today.csv), kit_trim metres wide
// (x the collar, y the armholes), measured from the guernsey's own edges (kit_edge). Alpha 0: none.
uniform vec4 kit_collar : source_color = vec4(0.0);
uniform vec4 kit_arms : source_color = vec4(0.0);
uniform vec2 kit_trim = vec2(0.02, 0.02);
// A collar that stops short of the front's middle: how far down the picture (0-1) it ends at the neck's edge (x) and at its
// own outer edge (y), and the bend between them (z, 1 straight). x 0: it runs all the way round.
uniform vec3 kit_collar_end = vec3(0.0);
// A second colour along the collar's inside, kit_lip_m metres wide. Alpha 0: none.
uniform vec4 kit_lip : source_color = vec4(0.0);
uniform float kit_lip_m = 0.0;
// The guernsey's folds, off a loose one draped on this body (tools/kits/guernsey3d/folds_drape.py, folds_bake.py): across, the way round
// him from the front's middle; down, from FOLDS_TOP to FOLDS_LOW metres up. Red the slope round, green the slope up.
uniform sampler2D kit_folds : hint_default_white, filter_linear_mipmap, repeat_enable;
uniform float kit_fold_depth = 0.0;
const float FOLDS_TOP = 1.44;
const float FOLDS_LOW = 0.86;
const float FOLDS_SLOPE = 0.8;
// A current guernsey's number: its fill and its edge, as on the club's 2026 match backs
// (data/kits_today.csv). Alpha 0: the fill picked by the colour under it, the edge that colour.
uniform vec4 kit_number : source_color = vec4(0.0);
uniform vec4 kit_number_edge : source_color = vec4(0.0);
// Oval3D._kit_edges, per vertex of the guernsey, the shorts and the skin round the neck and
// armholes: x metres inside the neck's drawn edge (negative outside it), y the same for the
// nearer armhole, z metres above the hem line (level across the front), w 1 on the guernsey, 0.5
// on the shorts, 0.3 on that skin (0 unmeasured). The drawn edges are the mesh's stepped edges
// smoothed, so they run as clean curves; the skin in the steps wears the guernsey. kit_fore: metres in front of the body's middle.
varying vec4 kit_edge;
varying float kit_fore;
// 1 + the point's place in the club's flat pattern (CUSTOM3, Oval3D.club_body); 0 where there is none.
varying vec2 kit_uw;
varying vec3 kit_g;  // on that skin, the nearest guernsey corner's pattern coordinates
const float HEM_SHADOW = 0.35;     // how much the guernsey's hem darkens the shorts just under it
const float HEM_SHADOW_M = 0.015;  // and how far down (1.5 cm)
// A wet day (Oval3DTurf.apply sets oval_wet, 0 dry .. 1 raining): soaked cloth's colour and sheen,
// wet hair's colour, and how much smoother wet skin reads.
global uniform float oval_wet;
const float WET_CLOTH = 0.8;
const float WET_CLOTH_ROUGH = 0.55;
const float WET_HAIR = 0.75;
const float WET_SKIN_ROUGH = 0.7;
// The player's own number (0-99), per figure; -1 for none.
instance uniform int number = -1;
// Not a footballer (the cheer squad, Oval3DBanner): long trousers in this colour from the shorts
// down, and plain shoes; alpha 0 (every player) leaves the kit as it is.
instance uniform vec4 trousers : source_color = vec4(0.0);
varying float leg_h;  // the body's height here, metres from his feet (as drawn, standing)
// The trainer's AFL vest (Oval3DCrew.TRAINER_VEST, row 202): its back print, placed by the vest's
// own print coordinates (metres: g.x = 0.5 + x across him, g.y = height - 1 m; build_crew.py
// print_uv) where 2025 broadcasts have it: a white sponsor patch 7 cm under the collar, his
// one-digit number 20 cm under it, "TRAINER" 37 cm under it, in condensed capitals
// (tools/oval3d/crew/make_vest_print.py: the word in the mask's top half, digits 0-9 below).
uniform bool vest_back = false;
uniform sampler2D vest_print : filter_linear_mipmap, repeat_disable;
uniform vec4 vest_ink : source_color = vec4(0.06, 0.06, 0.1, 1.0);
const vec4 VEST_PATCH = vec4(0.375, 0.45, 0.625, 0.53);   // x0, y0, x1, y1 (25 x 8 cm)
const vec4 VEST_NUMBER = vec4(0.465, 0.26, 0.535, 0.40);  // 7 x 14 cm
const vec4 VEST_WORD = vec4(0.345, 0.125, 0.655, 0.23);   // 31 x 10.5 cm

// His skin's own detail, from the MetaHuman body's maps (assets/oval3d/skin): pores, knuckles,
// veins, tendons, the shading of muscle. UV3 (CUSTOM0.xy, mh_to_glb_morph.py's uv_skin) holds
// the MetaHuman's own coordinates: u 0..1 the head, 1..2 the body. The colour is his skin times
// the map over the map's average (linear, over its skin pixels: the grey
// underwear panels left out), so the tone stays his.
// The normal maps are DirectX (green down the image): green is flipped for Godot's OpenGL
// convention. The mesh's tangents are built on these coordinates (mh_to_glb_morph.py v6).
uniform sampler2D skin_body_col : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin_body_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin_body_srmf : filter_linear_mipmap, repeat_disable;
uniform sampler2D skin_head_col : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin_head_nrm : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D skin_head_srmf : filter_linear_mipmap, repeat_disable;
const vec3 BODY_MEAN = vec3(0.2715, 0.1044, 0.0605);
const vec3 HEAD_MEAN = vec3(0.2555, 0.1074, 0.0594);
#include "res://scripts/ui/match/oval3d_skin_light.gdshaderinc"
varying vec2 skin_uv;

const vec2 NUMBER_ACROSS = vec2(0.24, 0.76);   // about 26 cm for two digits
const vec2 NUMBER_UP = vec2(0.485, 0.875);     // where 2026 match backs carry it: from 14% to 58% of the guernsey seen above the shorts
// The same spot on a picture kit, whose coordinates are the photo's own pixels (row 189 the shoulder line, 2310 px a metre).
const vec2 NUMBER_ACROSS_PIC = vec2(0.3525, 0.6525);
const vec2 NUMBER_UP_PIC = vec2(0.5425, 0.818);
// A digit's glyph (64 x 96 px) inside its padded layer (96 x 128 px, Oval3D.digits_3d): its share
// of the layer, and where it starts.
const vec2 DIGIT_CELL = vec2(64.0 / 96.0, 96.0 / 128.0);
const vec2 DIGIT_PAD = vec2(16.0 / 96.0, 16.0 / 128.0);
// The digits' mipmap is picked one level finer than the pixel's own footprint: crisper strokes on
// a number a dozen pixels tall, still steady as he runs (the plain footprint blurred a 23 into an 11).
const float DIGIT_SHARPEN = 0.5;

// Hair colour under a style, in the shade its own strands sit in (scalp 3).
const float UNDER_STYLE_SHADE = 0.6;
// How much of its green skin facing the ground gives back (see the bounce, fragment()).
const float GROUND_GREEN_CUT = 0.72;

float region(float f) {
	float aa = max(fwidth(f), 1e-3);
	return smoothstep(0.5 - aa, 0.5 + aa, f);
}

// 1 where x is past edge, 0 before it, anti-aliased over a pixel.
float over(float x, float edge) {
	float w = max(fwidth(x), 1e-4);
	return clamp((x - edge) / w + 0.5, 0.0, 1.0);
}

// 1 on alternate bands of a coordinate (count bands across 0..1).
float bands(float x, float count) {
	float t = abs(fract(x * count * 0.5) - 0.5) * 2.0;   // triangle wave, 0..1
	float w = max(fwidth(x * count), 1e-4);
	return clamp((t - 0.5) / w + 0.5, 0.0, 1.0);
}

// Pattern weights on the guernsey: x = pattern colour, y = second pattern colour.
// g = (across 0..1 from the wearer's right, up 0..1 from the hem, front 1 / back 0).
vec2 design_core(int d, vec3 g) {
	if (d == 1) {          // stripes
		return vec2(bands(g.x, 7.0), 0.0);
	} else if (d == 2) {   // hoops
		return vec2(bands(g.y, 9.0), 0.0);
	} else if (d == 3) {   // sash: wearer's left shoulder to right hip
		float off = g.x - (0.14 + 0.72 * g.y);
		return vec2(over(0.11, abs(off)), 0.0);
	} else if (d == 4) {   // yoke: across the shoulders, to a V at the chest
		return vec2(over(g.y, 0.62 + 0.8 * abs(g.x - 0.5)), 0.0);
	} else if (d == 5) {   // band: three hoops round the middle, the centre one in the second colour
		float inside = over(g.y, 0.40) * over(0.64, g.y);
		float centre = over(g.y, 0.48) * over(0.56, g.y);
		return vec2(inside - centre, centre);
	} else if (d == 6) {   // chevrons on the front
		float c = g.y - 0.9 * abs(g.x - 0.5);
		float on = over(c, 0.38) * over(0.86, c) * g.z;
		return vec2(bands(c, 6.0) * on, 0.0);
	} else if (d == 7) {   // panels: wearer's right third, middle third, left third, on the front
		float mid = over(g.x, 0.36) * over(0.64, g.x);
		float right = over(0.36, g.x);
		return vec2(mid, right) * g.z;   // the back plain, as St Kilda's is
	} else if (d == 8) {   // chevron: a deep V from the shoulders, pattern colour outside, second colour inside
		float c = g.y - 2.0 * abs(g.x - 0.5);
		float band = over(c, 0.44) * over(0.76, c);
		float inside = over(c, 0.60);
		return vec2(band * (1.0 - inside), band * inside) * g.z;
	} else if (d == 9) {   // sides: panels down each side, widening to the hem
		return vec2(over(abs(g.x - 0.5), 0.33 - 0.06 * (1.0 - g.y)), 0.0);
	} else if (d == 10) {  // tiers: the top in the pattern colour, a band below it, the base under that
		float top = over(g.y, 0.62);
		float band = over(g.y, 0.52) * over(0.62, g.y);
		return vec2(top, band);
	} else if (d == 11) {  // shoulders: panels over each shoulder, from beside the neck to the armpit
		return vec2(over(g.y, 1.18 - 2.27 * abs(g.x - 0.5)), 0.0);
	} else if (d == 12) {  // map: Tasmania on the chest in the pattern colour, a T on it in the second colour
		float a = (g.x - 0.5) / 0.17;          // -1..1 across the map, west on the wearer's right
		float b = (g.y - 0.47) / 0.35;         // 0 at the southern tip, 1 along the north coast
		float lean = 0.12 * (1.0 - b);         // the south tip sits east of centre
		float half_w = 1.0 - pow(1.0 - clamp(b, 0.0, 1.0), 2.6);   // full and blunt, not a shield
		float land = over(half_w, abs(a - lean)) * over(b, 0.0) * over(1.0 - 0.06 * a, b) * g.z;
		float bar = over(b, 0.62) * over(0.80, b) * over(0.55, abs(a));
		float stem = over(b, 0.22) * over(0.80, b) * over(0.17, abs(a));
		float t = max(bar, stem) * land;
		return vec2(land - t, t);
	} else if (d == 13) {  // suit (the coach): the jacket open at the collar on the shirt (pattern), a tie (second colour)
		float open = over(g.y, 0.58 + 1.9 * abs(g.x - 0.5)) * g.z;
		float tie = open * over(0.028, abs(g.x - 0.5)) * over(0.93, g.y);
		return vec2(open - tie, tie);
	} else if (d == 14) {  // lowhoops (Adelaide): plain top, hoops below the chest - pattern, second, base, repeating
		float f = mod((0.57 - g.y) / 0.071, 3.0);
		float low = over(0.57, g.y);
		return vec2(over(f, 0.0) * over(1.0, f), over(f, 1.0) * over(2.0, f)) * low;
	} else if (d == 15) {  // giants (GWS): the top in the pattern colour, a G on the front below it in the second
		float top = over(g.y, 0.56);
		float dx = (g.x - 0.5) / 0.26;     // + towards the wearer's left
		float dy = (0.27 - g.y) / 0.20;    // + down
		float r = length(vec2(dx, dy));
		float ring = over(r, 0.55) * over(1.0, r);
		float ang = atan(dy, dx);
		float gap = over(ang, -0.70) * over(0.17, ang);
		float bar = over(dx, 0.0) * over(1.0, dx) * over(dy, -0.05) * over(0.25, dy);
		float mark = clamp(ring * (1.0 - gap) + bar, 0.0, 1.0) * g.z;
		return vec2(top, mark * (1.0 - top));
	} else if (d == 16) {  // wings (West Coast): the top in the pattern colour, its lower edge arching up in the middle
		float t = clamp(abs(g.x - 0.5) / 0.36, 0.0, 1.0);
		float arch = sqrt(1.0 - t * t);   // a broad round arch, nearly armpit to armpit
		return vec2(over(g.y, 0.40 + 0.32 * arch), 0.0);
	} else if (d == 17) {  // twohoops (Western Bulldogs): a pattern-colour hoop over a second-colour hoop, below the chest
		return vec2(over(g.y, 0.38) * over(0.47, g.y), over(g.y, 0.25) * over(0.34, g.y));
	}
	return vec2(0.0);
}

// The designs clubs wore in earlier seasons (Legacy mode, each copied from the club's
// home guernsey that year; docs/research/era_guernseys). x, y = the pattern colours as
// design_core's, z = a third pattern colour. g.x runs from the wearer's right, so on
// the front it is left to right as you look at him, and on the back right to left.
vec3 design(int d, vec3 g) {
	if (d < 18) {
		return vec3(design_core(d, g), 0.0);
	}
	float front = g.z;
	float back = 1.0 - g.z;
	float ax = abs(g.x - 0.5);
	if (d == 18) {         // anchor (Fremantle 1995-2010): white anchor arms from the armpits to a point
		// at the stomach and a shank up to the collar; green above on the wearer's right,
		// red on his left. The back: green and red across the shoulders.
		float arm = 0.47 + 0.36 * pow(clamp(ax / 0.46, 0.0, 1.0), 1.4);
		float upper = over(g.y, arm + 0.075);
		float arms = over(g.y, arm) * (1.0 - upper);
		float shank = over(0.022 + 0.05 * clamp((0.66 - g.y) / 0.12, 0.0, 1.0), ax) * upper;
		float colour = upper * (1.0 - shank) * front + over(g.y, 0.84) * back;
		float right = over(0.5, g.x);
		return vec3((arms + shank) * front, colour * right, colour * (1.0 - right));
	} else if (d == 19) {  // power97 (Port Adelaide 1997-2009): teal top, black below; claw slashes
		// rising to the wearer's left shoulder, black through the teal and white through the black.
		// The back: teal across the shoulders, white to mid-back, black below.
		float v = 1.0 - g.y;
		float top = over(g.y, 0.63);
		float f = 1.18 * (g.x - 0.38) - (v - 0.55);
		float w = clamp(f / 0.35, 0.0, 1.0) * 0.55;
		float t = abs(fract((v + 1.7 * g.x) * 4.3) - 0.5) * 2.0;
		float claw = over(w, 1.0 - t) * mix(1.0, over(g.x, 0.45), top);
		vec2 f_cols = vec2(top * (1.0 - claw), (1.0 - top) * claw);
		vec2 b_cols = vec2(over(g.y, 0.86), over(g.y, 0.45) * over(0.86, g.y));
		return vec3(f_cols * front + b_cols * back, 0.0);
	} else if (d == 20) {  // eagles00 (West Coast 2000-15): navy on the wearer's right, a white strip,
		// gold on his left; the back navy, its lower third gold, white and navy.
		vec2 f_cols = vec2(over(g.x, 0.48), over(g.x, 0.38) * over(0.48, g.x));
		float low = over(0.38, g.y);
		vec2 b_cols = vec2(over(g.x, 0.60), over(g.x, 0.48) * over(0.60, g.x)) * low;
		return vec3(f_cols * front + b_cols * back, 0.0);
	} else if (d == 21) {  // swans90 (Sydney 1990-91): white, a red yoke on the front with the Opera
		// House sails hanging from it on the wearer's right, red down each side, a red back yoke.
		float sail = 0.0;
		for (int i = 0; i < 3; i++) {
			sail = max(sail, clamp(1.0 - abs(g.x - (0.20 + 0.10 * float(i))) / 0.05, 0.0, 1.0));
		}
		float yoke = over(g.y, 0.72 - 0.17 * sail) * front + over(g.y, 0.84) * back;
		return vec3(max(yoke, over(ax, 0.42)), 0.0, 0.0);
	} else if (d == 22) {  // giants12 (GWS 2012-20): orange top; charcoal below, cut on the wearer's
		// right by a white G with its bar. The back orange, charcoal down the sides.
		float v = 1.0 - g.y;
		float low = over(v, 0.38);
		float white = low * over(0.48 - 1.2 * (v - 0.38), g.x);
		white *= 1.0 - over(v, 0.50) * over(0.57, v) * over(g.x, 0.06);
		vec2 f_cols = vec2(low - white, white);
		vec2 b_cols = vec2(over(ax, 0.42) * over(0.65, g.y), 0.0);
		return vec3(f_cols * front + b_cols * back, 0.0);
	} else if (d == 23) {  // saints97 (St Kilda 1997-2001): a black cross on the front, a white panel
		// under its arms to a V; the back black above, red below.
		float bottom = 0.22 + 0.36 * ax;
		float bar = over(0.06, ax) * over(g.y, bottom);
		float black = max(bar, over(g.y, 0.52) * over(0.70, g.y));
		float white = over(g.y, bottom) * over(0.52, g.y) * (1.0 - bar);
		return vec3(black * front + over(g.y, 0.42) * back, white * front, 0.0);
	} else if (d == 24) {  // lions10 (Brisbane Lions 2010-13): the top in the pattern colour to mid-chest;
		// on the back only across the shoulders.
		return vec3(over(g.y, 0.42) * front + over(g.y, 0.86) * back, 0.0, 0.0);
	} else if (d == 25) {  // dogs90 (Footscray 1990-96): a wide pattern hoop round the middle, edged
		// in the second colour.
		float hoop = over(g.y, 0.392) * over(0.540, g.y);
		float edge = over(g.y, 0.349) * over(0.392, g.y) + over(g.y, 0.540) * over(0.578, g.y);
		return vec3(hoop, edge, 0.0);
	} else if (d == 26) {  // dogs97 (Western Bulldogs 1997-2011): a pattern hoop across the chest edged
		// in the second colour; the back in the pattern colour above it.
		float hoop = over(g.y, 0.590) * over(0.705, g.y) * front + over(g.y, 0.590) * back;
		float edge = over(g.y, 0.572) * over(0.590, g.y) + over(g.y, 0.705) * over(0.723, g.y) * front;
		return vec3(hoop, edge, 0.0);
	} else if (d == 27) {  // crows06 (Adelaide 2006-09): the low hoops, cut on the front by base-colour
		// panels down each side that sweep in towards the hem.
		float side = over(ax, 0.36 + 0.14 * clamp((g.y - 0.2) / 0.37, 0.0, 1.0));
		float k = 0.36 - 0.9 * (0.2 - g.y);
		float sweep = over(0.035, abs(ax - k));
		float cut = mix(sweep, side, over(g.y, 0.2)) * front;
		return vec3(design_core(14, g) * (1.0 - cut), 0.0);
	}
	return vec3(0.0);
}

// A picture kit's colour at guernsey coordinate g (see kit_atlas, kit_edges). A triangle over the side or
// shoulder seam runs from front (g.z 1) to back (0), so g.z can't say which side a pixel is on
// (behind the neck it picked the front's collar lining, in dots): there the side it sits on does.
vec3 kit_image(int cell, vec3 g, float fore, vec2 uw) {
	bool edges = kit_colours[0].a > 0.0;
	vec2 cells = vec2(float(kit_grid.x) * 2.0, float(kit_grid.y));
	vec2 dots = edges ? vec2(textureSize(kit_edges, 0)) : vec2(textureSize(kit_atlas, 0));
	vec2 at, dx, dy;
	if (uw.x > 0.5) {
		// The club's flat pattern (tools/kits/guernsey3d/unwrap.py): the cell holds every bit of the
		// cloth at its own pixels (x 0-2 across the cell's two squares, y 0-1), so nothing side-on stretches.
		vec2 p = uw - vec2(1.0);
		at = (vec2(float(cell % kit_grid.x) * 2.0, float(cell / kit_grid.x)) + p) / cells;
		dx = dFdx(p) / cells;
		dy = dFdy(p) / cells;
	} else {
		// Beside the seam the distance from it decides, not the triangles' corners: the seam runs clean.
		bool front = abs(fore) < SEAM_M ? fore > 0.0 : (g.z > 0.98 || (g.z > 0.02 && fore > 0.0));
		vec2 q = vec2(front ? g.x : 1.0 - g.x, 1.0 - g.y);
		vec2 inset = vec2(0.5) / (dots / cells);
		q = clamp(q, inset, vec2(1.0) - inset);
		at = (vec2(float(cell % kit_grid.x) * 2.0 + (front ? 0.0 : 1.0), float(cell / kit_grid.x)) + q) / cells;
		// The mip level comes from g itself: where a pixel block straddles the seam, the atlas
		// position jumps a whole cell, which would pick the smallest mip and leave a dot of mixed colour.
		dx = dFdx(g.xy) / cells;
		dy = dFdy(g.xy) / cells;
	}
	if (!edges) {
		return textureGrad(kit_atlas, at, dx, dy).rgb;
	}
	// Each colour covers the pixel by how far inside its edge the pixel's middle is, in pixels
	// (slope: dots a pixel, straight across the edge; never more than the pixel's own size in dots).
	vec4 pic = textureGrad(kit_edges, at, dx, dy);
	vec4 d = (pic - vec4(0.5)) * 2.0 * EDGE_REACH;
	float size = max(length(dx * dots), length(dy * dots));
	vec4 ddx = dFdx(d), ddy = dFdy(d);
	vec4 slope = clamp(sqrt(ddx * ddx + ddy * ddy), vec4(0.02), vec4(max(size, 0.02)));
	// In a club mark (the spare fourth channel) the channels already hold each colour's share.
	slope = mix(slope, vec4(MARK_REACH), kit_colours[3].a > 0.0 ? 0.0 : step(0.5, pic.a));
	vec4 share = clamp(d / slope + vec4(0.5), vec4(0.0), vec4(1.0));
	vec3 sum = vec3(0.0);
	vec3 deepest = kit_colours[0].rgb;
	float shares = 0.0, best = -1e6;
	for (int k = 0; k < 4; k++) {
		if (kit_colours[k].a > 0.0) {
			sum += kit_colours[k].rgb * share[k];
			shares += share[k];
			if (d[k] > best) {
				best = d[k];
				deepest = kit_colours[k].rgb;
			}
		}
	}
	// Where three colours meet, or a line is thinner than a pixel, the shares fall short of one: the
	// colour whose edge is nearest makes up the rest.
	return shares > 1.0 ? sum / shares : sum + deepest * (1.0 - shares);
}

// The number printed on the back: x = 1 where it's drawn (alpha), rgb its colour. gx, gy: how g.xy
// changes across a screen pixel (dFdx, dFdy, taken outside any branch), which picks the digits' mipmap.
// The digits are copied from figure.gdshader's; only how they are sampled differs (the vignettes
// draw them at one size, flat).
vec4 number_on_back(int n, vec3 g, vec3 base, bool mirrored, bool pic, vec2 gx, vec2 gy) {
	vec2 across = pic ? NUMBER_ACROSS_PIC : NUMBER_ACROSS;
	vec2 up = pic ? NUMBER_UP_PIC : NUMBER_UP;
	float sx = mirrored ? 1.0 : -1.0;
	float x = (across.y - g.x) / (across.y - across.x);   // from behind, left to right
	if (mirrored) {
		x = 1.0 - x;      // the frame is flipped on screen: flip the digits back
	}
	float y = (up.y - g.y) / (up.y - up.x);             // top down
	// Each digit's own coordinate (0-1 across its glyph), in its padded layer.
	float du = 2.0 * sx / (across.y - across.x) * DIGIT_CELL.x;
	float dv = -1.0 / (up.y - up.x) * DIGIT_CELL.y;
	vec2 grad_x = vec2(du * gx.x, dv * gx.y) * DIGIT_SHARPEN;
	vec2 grad_y = vec2(du * gy.x, dv * gy.y) * DIGIT_SHARPEN;
	float v = y * DIGIT_CELL.y + DIGIT_PAD.y;
	if (v < 0.0 || v > 1.0) {
		return vec4(0.0);
	}
	vec2 d = vec2(0.0);
	if (n >= 10) {
		// Both digits, each read with its padding: the pair joins smoothly however small it is drawn.
		float ul = 2.0 * x * DIGIT_CELL.x + DIGIT_PAD.x;
		float ur = (2.0 * x - 1.0) * DIGIT_CELL.x + DIGIT_PAD.x;
		if (ul >= 0.0 && ul <= 1.0) {
			d = max(d, textureGrad(digits_arr, vec3(ul, v, float(n / 10)), grad_x, grad_y).rg);
		}
		if (ur >= 0.0 && ur <= 1.0) {
			d = max(d, textureGrad(digits_arr, vec3(ur, v, float(n % 10)), grad_x, grad_y).rg);
		}
	} else {
		float u = (x - 0.25) * 2.0 * DIGIT_CELL.x + DIGIT_PAD.x;
		if (u >= 0.0 && u <= 1.0) {
			d = textureGrad(digits_arr, vec3(u, v, float(n)), grad_x, grad_y).rg;
		}
	}
	float lum = dot(base, vec3(0.299, 0.587, 0.114));
	vec3 ink = kit_number.a > 0.0 ? kit_number.rgb : (lum > 0.58 ? vec3(0.06, 0.06, 0.07) : vec3(1.0));
	// Edged in the guernsey's own colour, so it reads across stripes and panels (or the club's edge).
	vec3 edge = kit_number_edge.a > 0.0 ? kit_number_edge.rgb : base;
	// Filtered, the fill's share can pass the outline's by a hair: keep it inside.
	float fill = min(d.x, d.y) / max(d.y, 1e-4);
	return vec4(mix(edge, ink, fill), d.y * (1.0 - smoothstep(0.35, 0.6, g.z)));
}

// Skin round the armholes (kit_edge.w 0.3 to 0.39, Oval3D.TUCK) keeps its place on screen but gives way to cloth up to
// this many metres in front of it or behind it, so the shoulder moving under the guernsey never shows through.
const float TUCK_M = 0.05;
// The guernsey's inside and the armholes' rim (kit_edge.w 1.2, Oval3D.LINED) give way a little further still, so they
// stay behind that skin.
const float LINED_M = 0.06;

void vertex() {
	float tuck = CUSTOM1.w < 0.4 ? clamp((CUSTOM1.w - 0.3) / 0.09, 0.0, 1.0) : 0.0;
	vec4 seen = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	// The shorts over the hem line lie under the guernsey: a driving thigh pushed a corner of them through it.
	float under = abs(CUSTOM1.w - 0.5) < 0.05 ? smoothstep(0.0, 0.03, CUSTOM1.z) : 0.0;
	float give = CUSTOM1.w > 1.1 ? LINED_M : TUCK_M * max(tuck, under);
	vec4 back = PROJECTION_MATRIX * vec4(seen.xy, seen.z - give, 1.0);
	POSITION = PROJECTION_MATRIX * seen;
	POSITION.z = back.z / back.w * POSITION.w;
	leg_h = VERTEX.y;
	skin_uv = CUSTOM0.xy;
	kit_edge = CUSTOM1;
	kit_fore = CUSTOM2.x;
	kit_uw = CUSTOM3.xy;
	kit_g = CUSTOM2.yzw;
}

void fragment() {
	// glTF stores a texture coordinate's V as 1 - v (Blender's exporter flips it): undo that.
	vec3 g = vec3(UV.x, 1.0 - UV.y, 1.0 - UV2.y);
	bool on_skin = kit_edge.w > 0.25 && kit_edge.w < 0.4;
	if (on_skin) {
		g = kit_g;
	}
	vec3 base = kit_base[0].rgb, pat = kit_pattern[0].rgb, pat2 = kit_pattern2[0].rgb;
	vec3 pat3 = kit_pattern3[0].rgb;
	int dn = int(round(kit_design[0]));
	vec3 jumper;
	if (dn >= 100) {
		jumper = kit_image(dn - 100, g, on_skin ? kit_fore : kit_g.y, kit_uw);
	} else {
		vec3 p = design(dn, g);
		jumper = base + (pat - base) * p.x + (pat2 - base) * p.y + (pat3 - base) * p.z;
	}
	vec2 g_dx = dFdx(g.xy), g_dy = dFdy(g.xy);
	if (vest_back) {
		// Read from behind, left to right: g.x falls (his right is on the viewer's right).
		vec2 pw = vec2((VEST_WORD.z - g.x) / (VEST_WORD.z - VEST_WORD.x), (VEST_WORD.w - g.y) / (VEST_WORD.w - VEST_WORD.y));
		vec2 pn = vec2((VEST_NUMBER.z - g.x) / (VEST_NUMBER.z - VEST_NUMBER.x), (VEST_NUMBER.w - g.y) / (VEST_NUMBER.w - VEST_NUMBER.y));
		vec2 sw = vec2(-1.0 / (VEST_WORD.z - VEST_WORD.x), -0.5 / (VEST_WORD.w - VEST_WORD.y));
		vec2 sn = vec2(-0.1 / (VEST_NUMBER.z - VEST_NUMBER.x), -0.5 / (VEST_NUMBER.w - VEST_NUMBER.y));
		float ink = 0.0;
		bool back = g.z < 0.5;
		if (back && all(greaterThanEqual(pw, vec2(0.0))) && all(lessThanEqual(pw, vec2(1.0)))) {
			ink = textureGrad(vest_print, pw * vec2(1.0, 0.5), g_dx * sw, g_dy * sw).r;
		}
		if (back && number >= 0 && all(greaterThanEqual(pn, vec2(0.0))) && all(lessThanEqual(pn, vec2(1.0)))) {
			vec2 at = vec2((float(number % 10) + pn.x) * 0.1, 0.5 + pn.y * 0.5);
			ink = textureGrad(vest_print, at, g_dx * sn, g_dy * sn).r;
		}
		jumper = mix(jumper, vest_ink.rgb, ink);
		// The patch, its edge a few millimetres soft.
		vec2 e = min(g.xy - VEST_PATCH.xy, VEST_PATCH.zw - g.xy);
		float aa = max(length(vec2(g_dx.x, g_dy.x)), length(vec2(g_dx.y, g_dy.y))) + 0.002;
		if (back) {
			jumper = mix(jumper, vec3(0.92, 0.92, 0.9), smoothstep(-aa, aa, min(e.x, e.y)));
		}
	} else if (number >= 0 && kit_edge.w < 1.1) {  // not on the cloth's inside (Oval3D.LINED)
		vec3 under = dn >= 100 ? jumper : base;
		vec4 num = number_on_back(number, g, under, false, dn >= 100, g_dx, g_dy);
		jumper = mix(jumper, num.rgb, num.a);
	}
	// The bindings, a set width in from the neck and the armholes.
	bool edged = kit_edge.w > 0.25;
	if (edged) {
		vec3 collar = mix(kit_collar.rgb, kit_lip.rgb, kit_lip.a * (1.0 - over(kit_edge.x, kit_lip_m)));
		float worn = kit_collar.a * (1.0 - over(kit_edge.x, kit_trim.x));
		if (kit_collar_end.x > 0.0) {
			float from_neck = clamp(kit_edge.x / kit_trim.x, 0.0, 1.0);
			float ends = mix(kit_collar_end.x, kit_collar_end.y, pow(from_neck, kit_collar_end.z));
			worn *= (on_skin ? kit_fore : kit_g.y) > 0.0 ? 1.0 - over(1.0 - g.y, ends) : 1.0;
		}
		jumper = mix(jumper, collar, worn);
		jumper = mix(jumper, kit_arms.rgb, kit_arms.a * (1.0 - over(kit_edge.y, kit_trim.y)));
	}
	// The sock: base colour, the band in the pattern colour (the sprites' maskA).
	float band = over(g.y, 0.0) * over(1.0, g.y);
	vec3 sock = mix(base, pat, band);
	bool on_body = skin_uv.x >= 1.0;
	vec2 suv = vec2(fract(skin_uv.x), skin_uv.y);
	vec3 s_col = on_body ? texture(skin_body_col, suv).rgb / BODY_MEAN : texture(skin_head_col, suv).rgb / HEAD_MEAN;
	vec3 s_nrm = on_body ? texture(skin_body_nrm, suv).rgb : texture(skin_head_nrm, suv).rgb;
	float s_rough = on_body ? texture(skin_body_srmf, suv).g : texture(skin_head_srmf, suv).g;
	// A body without the MetaHuman coordinates (player_average.glb) reads 0,0: plain skin.
	float has_maps = step(1e-4, skin_uv.x + skin_uv.y);
	// Green and blue never lift more than red: the map's grey shading (stubble, the eye sockets,
	// the knees) darkens his skin evenly instead of turning it olive; reds (lips, knuckles) stay.
	s_col.gb = min(s_col.gb, vec2(s_col.r));
	s_col = mix(vec3(1.0), s_col, has_maps);
	vec3 c = skin.rgb * s_col;
	// Bare scalp: on a body with skin maps (the MetaHuman) the mapped skin, so it matches the
	// forehead below it; flat skin on the plain body.
	vec3 bare_scalp = mix(skin.rgb, c, has_maps);
	// 3: under a style on the MetaHuman, bare at his forehead's hairline, his hair colour behind it
	// (UV2.y, Oval3D._mark_behind_hairline), so a gap between the style's locks reads as hair.
	float behind = scalp == 3 ? 1.0 - smoothstep(0.3, 0.55, UV2.y)
			: (scalp == 4 ? 1.0 - smoothstep(HAIRLINE_FROM, HAIRLINE_TO, UV2.y) : 1.0);
	vec3 clippered = mix(bare_scalp, hair.rgb, BUZZ_COVER);
	vec3 scalp_col = scalp == 1 ? bare_scalp : (scalp == 2 ? clippered
			: (scalp == 3 ? mix(bare_scalp, hair.rgb * UNDER_STYLE_SHADE, behind)
			: (scalp == 4 ? mix(bare_scalp, clippered, behind) : hair.rgb)));
	c = mix(c, scalp_col, region(UV2.x));
	// Where two kit regions meet, each field is about 0.5 and neither might pass it, which
	// leaves a hairline of skin between guernsey and shorts. So the lower garment is drawn
	// wherever the two together cover the body, and the upper one over it at its own edge.
	c = mix(c, boot.rgb, region(COLOR.a));
	c = mix(c, sock, region(COLOR.b + COLOR.a * step(0.02, COLOR.b)));
	// The guernsey's own surface is all guernsey: its edge is the mesh's edge (the region field
	// wanders a centimetre either side of it). The hem: the guernsey stops at a level line round
	// the body (the mesh's own hem dips and rises), and shades the shorts just under it.
	float top = region(COLOR.r);
	float bottom = region(COLOR.g + COLOR.r);
	float shade = 0.0;
	if (edged) {
		float below = 1.0 - over(kit_edge.z, 0.0);
		if (kit_edge.w > 0.75) {
			// Its open edge (the armholes, the neck) fades to the skin over the last pixel inside it:
			// the mesh edge alone draws a pixel staircase (no multisampling in the match view).
			// kit_g.x is 0 on the cut edge's own corners and 1 on every other corner.
			float dd = kit_g.x;
			// The rim ends under the skin: faded, it drew a pale hairline wherever the cloth stood off the shoulder.
			top = kit_edge.w > 1.1 ? 1.0 : smoothstep(0.0, max(fwidth(dd), 1e-5), dd);
			bottom = step(1.0, top);
		} else if (on_skin) {
			top = over(min(kit_edge.x, kit_edge.y), 0.0);
		}
		top *= 1.0 - below;
		shade = below * HEM_SHADOW * (1.0 - smoothstep(0.0, HEM_SHADOW_M, -kit_edge.z));
	}
	c = mix(c, shorts.rgb * (1.0 - shade), bottom);
	float legs = 0.0;
	if (trousers.a > 0.0) {
		// Trousers from the shorts' hem down; the shoes under them.
		legs = (1.0 - top) * (1.0 - smoothstep(0.80, 0.84, leg_h));
		vec3 denim = trousers.rgb * (0.92 + 0.08 * sin(leg_h * 140.0));
		c = mix(c, leg_h < 0.075 ? vec3(0.78, 0.78, 0.76) : denim, legs);
	}
	c = mix(c, jumper, top);
	// A wet day (rule 2.83, Oval3DTurf sets oval_wet): soaked cloth goes a shade darker and
	// holds a dull sheen; wet hair darkens; wet skin shines more. Looks only.
	float cloth = clamp(max(top, bottom) + region(COLOR.b + COLOR.a * step(0.02, COLOR.b)), 0.0, 1.0);
	c *= mix(1.0, mix(1.0, WET_CLOTH, cloth), oval_wet);
	c *= mix(1.0, mix(1.0, WET_HAIR, region(UV2.x) * (1.0 - cloth)), oval_wet);
	ALBEDO = c;
	// Where bare skin shows: its own bumps and sheen. Kit and hair keep the flat cloth.
	// (The kit as drawn: a guernsey cut past the body's old guernsey colours took the skin's sheen in patches.)
	// A bare scalp (bald, or under a style's own hairline) is skin like the rest of his face.
	float bare = (1.0 - region(UV2.x) * float(scalp != 1) * behind) * (1.0 - region(COLOR.a))
		* (1.0 - region(COLOR.b + COLOR.a * step(0.02, COLOR.b))) * (1.0 - max(top, bottom))
		* has_maps * (1.0 - legs);
	NORMAL_MAP = vec3(s_nrm.r, 1.0 - s_nrm.g, 1.0);
	NORMAL_MAP_DEPTH = bare;
	ROUGHNESS = mix(mix(0.82, WET_CLOTH_ROUGH, oval_wet), s_rough * mix(1.0, WET_SKIN_ROUGH, oval_wet), bare);
	if (kit_edge.w > 0.75 && kit_fold_depth > 0.0) {
		// The way up the cloth and the way round it, off how the pattern's height runs over the surface here.
		vec3 px = dFdx(VERTEX), py = dFdy(VERTEX);
		vec3 up = cross(py, NORMAL) * dFdx(g.y) + cross(NORMAL, px) * dFdy(g.y);
		up *= sign(dot(px, cross(py, NORMAL)));
		float len = length(up);
		if (len > 1e-9) {
			up /= len;
			vec2 at = vec2(atan((g.x - 0.5) / 1.15, kit_fore) / TAU, clamp((FOLDS_TOP - (0.9547 + g.y) / 1.1459) / (FOLDS_TOP - FOLDS_LOW), 0.01, 0.99));
			vec2 w = vec2(fwidth(g.x) * 0.9, fwidth(g.y) * 1.5);
			vec2 slope = (textureGrad(kit_folds, at, vec2(w.x, 0.0), vec2(0.0, w.y)).rg - 0.5) * 2.0 * FOLDS_SLOPE * kit_fold_depth;
			NORMAL = normalize(NORMAL - (cross(up, NORMAL) * slope.x + up * slope.y) * top);
		}
	}
	// Skin lets light through and stays warm in its own shade; without it a pale face's creases
	// (eyes, nostrils, jaw) took the cool fill light and read olive green. A little of his skin's
	// own colour, warmed, fills them.
	EMISSION = c * vec3(0.12, 0.05, 0.03) * bare;
	// The grass's bounce (rule 2.80) lights whatever faces down, green: under his brows, nose
	// and jaw that stained the skin. Skin facing the ground gives back less green, so the bounce
	// lights it as the sky does.
	vec3 wn = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz;
	float down = clamp(-wn.y * 1.5 + 0.2, 0.0, 1.0) * bare;
	ALBEDO *= mix(vec3(1.0), vec3(1.05, GROUND_GREEN_CUT, 0.95), down);
	// Soft skin light (oval3d_skin_light.gdshaderinc) on bare skin only: never on the guernsey or shorts.
	skin_wrap = bare * (1.0 - top) * (1.0 - bottom) * (1.0 - legs);
	spec_amt = 0.5;
}
