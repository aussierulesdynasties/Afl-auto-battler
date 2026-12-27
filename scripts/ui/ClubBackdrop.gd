class_name ClubBackdrop
extends Control
## Behind a screen of yours (director, 2026-10-08: club colour as the
## atmosphere, the ground's texture instead of flat charcoal): the page
## colour, broad mown-turf bands barely lighter than it, and a wash of your
## club's colour from the top that fades away before the content needs the
## contrast. Drawn once; never takes a tap.

## Wide diagonal guernsey stripes of the club's own colours (director,
## 2026-10-11: "Sweep"). Each stripe is an opaque colour built in OKLCH: the
## club colour's hue and as much of its chroma as fits, with only its
## lightness capped so the muted grey type (UiKit.MUTED) keeps 4.5:1 wherever it
## sits (see stripe_top, tools/visual/measure_backdrop.gd). Blending a light
## colour over the dark page shifted its hue (gold went olive); this doesn't.
## The stripes sit behind the title only (director, 2026-11-25: "A · title
## only"): full colour down to STOP_Y - STOP_FADE, faded out by STOP_Y, the
## plain page below. The turf bands stop there too.
const STOP_Y := 64.0
## How far above STOP_Y the stripes start to fade (px).
const STOP_FADE := 16.0
## The share of the stripe colour mixed into the page colour at the foot.
const FOOT_MIX := 0.30        # how much of the stripe is left at the foot of the page
## The brightest relative luminance a stripe may have: MUTED keeps 5.7:1 on it.
## 0.034 until 23 Dec 2026: a red stripe was a maroon and a teal one near black.
const TOP_LUM := 0.05
## The least luminance of a black club's stripe, so it stands off the black page.
const BLACK_LUM := 0.14
## How far a yellow club's second stripe sinks from its first toward the page.
const DEEPER := 0.6
## How long the stripes take to slide in (s).
const SLIDE_SECS := 0.6       # the stripes sweep in from off-screen, eased out

## Set by a capture tool to record the stripes' slide value at every update.
static var trace := false
static var trail: Array = []

## A stripe's width, used to push the stripes off screen before the slide.
const SW := 150.0             # a stripe's width across the page
## How far a stripe leans across for each px down.
const LEAN := 0.55
## The gold trim's width across the page: a broad line, a gap and a fine line (px).
const TRIM_W := 16.0
## How far after the title's last letter the trim stands at rest (px).
const TRIM_AFTER := 36.0
## The least clear air between the trim and any words on the title bar (px).
const TRIM_AIR := 14.0
## The least of that air it settles for before it runs faint behind the words instead (px).
const TRIM_AIR_LEAST := 5.0
## How strongly it shows where it has to run behind a word.
const TRIM_FAINT := 0.18
## How much less it takes at a time where the words on a bar leave no gap that wide.
const TRIM_AIR_STEP := 3.0
## The drift's starting speed (px a second).
const DRIFT_PX_PER_SEC := 8.0 # the slow drift after the slide: this fast at first, easing to a stop
## How long the drift takes to ease to a stop (s).
const DRIFT_SECS := 12.0      # (so 48 px in all; a stripe is 150 px wide)
## The shares of that drift tried, longest first, until the trim never crosses a word on its way (_mind).
const DRIFT_SHARES: Array[float] = [1.0, 0.75, 0.5, 0.25, 0.0]

## The stripes' shader: two club colours fading to the foot, a club's gold as a bright
## trim between them, faded out by stop_y.
const SHADER := """
shader_type canvas_item;
// Antialiased guernsey stripes, so they move by fractions of a pixel. Two
// stripe colours, each fading at the foot; a club's gold is a trim, a broad line
// and a fine one, at full brightness along the leading edge of every second stripe.
uniform vec2 area = vec2(390.0, 844.0);
uniform float offset = 0.0;
uniform float sw = 150.0;
uniform float run = 464.0;
uniform vec4 top_a : source_color;
uniform vec4 top_b : source_color;
uniform vec4 foot_a : source_color;
uniform vec4 foot_b : source_color;
uniform vec4 trim : source_color = vec4(0.0);
uniform float stop_y = 64.0;
uniform float stop_fade = 16.0;

void fragment() {
	vec2 p = UV * area;
	float u = (p.x + run * p.y / area.y - offset) / sw;
	float k = floor(u);
	float f = fract(u);
	float cosine = area.y / sqrt(area.y * area.y + run * run);
	float t = min(f, 1.0 - f) * sw * cosine;   // pixels from the nearest stripe edge
	bool even = mod(k, 2.0) < 1.0;
	float g = clamp(p.y / area.y, 0.0, 1.0);
	vec3 a = mix(top_a, foot_a, g).rgb;
	vec3 b = mix(top_b, foot_b, g).rgb;
	vec3 col = mix(even ? b : a, even ? a : b, clamp(0.5 + t, 0.0, 1.0));
	// Pixels past the leading edge of a first-colour stripe: 6 of gold, a gap, 2 of gold.
	float past = (even ? f : f - 1.0) * sw * cosine;
	float broad = clamp(past + 0.5, 0.0, 1.0) * clamp(6.5 - past, 0.0, 1.0);
	float fine = clamp(1.5 - abs(past - 11.0), 0.0, 1.0);
	col = mix(col, trim.rgb, max(broad, fine) * trim.a);
	// Only stripes from the page's left onward exist, so the slide enters from
	// off screen instead of shifting a pattern that already covers it.
	float cover = clamp(0.5 + (u + 2.0) * sw * cosine, 0.0, 1.0);
	// Behind the title only: gone by stop_y.
	cover *= 1.0 - smoothstep(stop_y - stop_fade, stop_y, p.y);
	COLOR = vec4(col, cover);
}
"""

## The club whose colours make the stripes ("" for none).
var _club := ""
## How far the slide has come, 0 to 1; setting it moves the stripes.
var _settle := 1.0:        # 0 arriving -> 1 at rest: the slide (live())
	set(v):
		_settle = v
		_sync()
## How far the drift has carried the stripes (px); setting it moves them.
var _drift := 0.0:         # px the slow drift has carried the stripes
	set(v):
		_drift = v
		_sync()
## The club's gold, drawn as a bright trim between its stripes; clear for a club without one.
var _trim := Color(0, 0, 0, 0)
## How far the stripes stand from their plain place so the trim clears the title (px, _mind).
var _phase := 0.0
## How far the drift will have carried the stripes when they come to rest (px).
var _rest := 0.0
## Whether the stripes drift at all (live(), not under Reduced motion).
var _drifts := false
## The rect the stripe shader draws on (null with no club).
var _stripes: ColorRect = null
## True while the turf bands are still rolling in with the slide.
var _rolling := false


## Fills the parent, ignores touches and, for a club, adds the stripes with their colours; returns self.
func setup(club: String) -> ClubBackdrop:
	_club = club
	name = "ClubBackdrop"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(_resized)
	if club != "":
		_stripes = ColorRect.new()
		_stripes.name = "Stripes"
		_stripes.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_stripes.set_anchors_preset(Control.PRESET_FULL_RECT)
		var sh := Shader.new()
		sh.code = SHADER
		var mat := ShaderMaterial.new()
		mat.shader = sh
		_stripes.material = mat
		add_child(_stripes)
		var cols := _colours()
		var lab := func(c: Color) -> Color:
			return _from_oklab(_to_oklab(UiKit.BG).lerp(_to_oklab(c), FOOT_MIX))
		var b: Color = cols[1] if cols.size() > 1 else cols[0]
		mat.set_shader_parameter("top_a", cols[0])
		mat.set_shader_parameter("top_b", b)
		mat.set_shader_parameter("foot_a", lab.call(cols[0]))
		mat.set_shader_parameter("foot_b", lab.call(b))
		mat.set_shader_parameter("trim", _trim)
		mat.set_shader_parameter("stop_y", STOP_Y)
		mat.set_shader_parameter("stop_fade", STOP_FADE)
		_resized()
	return self


## Redraws the page and moves the stripes to the new size.
func _resized() -> void:
	queue_redraw()
	_sync()


## Hand the stripes' place to the shader: a float, so any fraction of a pixel.
func _sync() -> void:
	if _stripes == null:
		return
	var w := maxf(size.x, 1.0)
	var h := maxf(size.y, 1.0)
	var run := h * LEAN   # how far a stripe leans across
	# Off to the right at the start (a page-width and the lean away), in place
	# once the slide is done, then drifting on left.
	var offset := (1.0 - _settle) * (w + run + SW * 3.0) - _drift - _phase
	var mat := _stripes.material as ShaderMaterial
	mat.set_shader_parameter("area", Vector2(w, h))
	mat.set_shader_parameter("run", run)
	mat.set_shader_parameter("offset", offset)
	# The turf bands roll into place with the slide (redrawn only while it runs).
	if _settle < 1.0 or _rolling:
		_rolling = _settle < 1.0
		queue_redraw()


## Living (director, 2026-10-11; "keep a slow drift"): the stripes sweep in from
## fully off screen over SLIDE_SECS, a pure ease-out, then keep drifting left
## at DRIFT_PX_PER_SEC, easing to a stop over DRIFT_SECS, and hold still. It is
## one tween that sets a shader offset: no _draw, antialiased edges (sub-pixel
## smooth), and once it ends nothing runs. Off under Reduced motion.
func live() -> ClubBackdrop:
	if not UiKit.motion_on():
		_settle = 1.0
		return self
	_settle = 0.0
	_drifts = true
	_rest = DRIFT_PX_PER_SEC * DRIFT_SECS * 0.5
	tree_entered.connect(func() -> void:
		Feel.moved.append("slide")
		Feel.moved.append("drift")
		var tw := create_tween()
		tw.tween_method(_at, 0.0, SLIDE_SECS + DRIFT_SECS, SLIDE_SECS + DRIFT_SECS),
		CONNECT_ONE_SHOT)
	if is_inside_tree():
		tree_entered.emit()
	return self


## The stripes at `t` seconds after arriving.
func _at(t: float) -> void:
	var k := clampf(t / SLIDE_SECS, 0.0, 1.0)
	var d := clampf((t - SLIDE_SECS) / DRIFT_SECS, 0.0, 1.0)
	_drift = _rest * (1.0 - (1.0 - d) * (1.0 - d))
	_settle = 1.0 - pow(1.0 - k, 3.0)
	if trace:
		trail.append(snappedf(_settle, 0.001))


## Draws the page colour and the mown-turf bands above STOP_Y, rolled by the slide.
func _draw() -> void:
	var w := size.x
	var h := minf(size.y, STOP_Y)
	draw_rect(Rect2(Vector2.ZERO, size), UiKit.BG)
	# Mown turf: wide bands across the top, a breath lighter in turn, under the stripes.
	var band := 64.0
	var roll := (1.0 - _settle) * band * 2.0
	var i := -2
	while float(i) * band + roll < h:
		if i % 2 == 0:
			var y0 := float(i) * band + roll
			draw_rect(Rect2(0, y0, w, minf(band, h - y0)), Color(1, 1, 1, 0.018))
		i += 1


## The two stripe colours: the club's own first and second (the home colour in the
## club data first), each as the stripe it makes at the top of the page. A yellow has
## no dark shade but a brown, so it is never a stripe: it is the bright trim (_trim),
## as on a guernsey, and the club's other colour makes both stripes, one deeper.
func _colours() -> Array:
	var out: Array = []
	_trim = Color(0, 0, 0, 0)
	for c in GameDB.club_marker_colours(_club):
		if _is_gold(c) and _trim.a == 0.0:
			_trim = Color(c, 1.0)
	var own: Array = GameDB.club_colours(_club)
	# A white or a silver has no dark shade, only grey: it runs between the stripes as a fine
	# trim, the way a gold does, never as a stripe.
	if _trim.a == 0.0:
		for c in own:
			if _is_pale(c):
				_trim = Color(c, PALE_TRIM)
				break
	for i in own.size():
		if _is_pale(own[i]):
			continue
		if _is_gold(own[i]) or (_trim.a > 0.0 and i > 1):
			continue
		var col := stripe_top(own[i])
		var dup := false
		for o in out:
			if ClubDuel._diff(col, o) < 0.12:
				dup = true
		if not dup:
			out.append(col)
		if out.size() == 2:
			break
	if _trim.a > 0.0 and out.size() == 1:
		out[0] = lifted(out[0], BLACK_LUM)
		out.append((out[0] as Color).lerp(UiKit.BG, DEEPER))
	if out.is_empty():
		out.append(UiKit.BG.lightened(0.06))
	return out


## How strongly a white or a silver shows as a trim: it is the brightest thing on the bar.
const PALE_TRIM := 0.75


## Whether `c` is a white or a silver.
static func _is_pale(c: Color) -> bool:
	return c.ok_hsl_s < 0.15 and c.ok_hsl_l > 0.7


## Called by the title bar each time it is laid out (UiKit.top_bar): the page's stripes
## stand so their gold trim is clear of the words on `bar`.
static func mind(bar: Control) -> void:
	var at := bar.get_parent()
	while at != null:
		var bd := at.get_node_or_null("ClubBackdrop") as ClubBackdrop
		if bd != null:
			bd._mind(bar)
			return
		at = at.get_parent()


## Stands the trim just after the title, or as soon past that as clears every other word on the
## bar and the buttons with a face of their own; closer to them in a narrow window, and behind
## such a button before behind a word. Where nothing clears (a title wider than two stripes) it
## stays after the title, faint.
func _mind(bar: Control) -> void:
	if _trim.a == 0.0 or not is_inside_tree():
		return
	var words: Array[Vector2] = []
	var faces: Array[Vector2] = []
	var title := Rect2()
	for n in bar.find_children("*", "Control", true, false):
		var c := n as Control
		if not (c is Label or c is Button) or not c.is_visible_in_tree():
			continue
		# A tab is words on the bar, not a face: nothing stands between it and the trim.
		if c is Button and not (c as Button).flat and not c.has_meta("tab"):
			var from := c.global_position.x - global_position.x
			faces.append(Vector2(from, from + c.size.x))
			continue
		var said := str(c.get("text"))
		var w := minf(c.size.x, c.get_theme_font("font").get_string_size(said,
				HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x)
		var left := c.global_position.x - global_position.x
		if c is Button or (c as Label).horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER:
			left += (c.size.x - w) / 2.0
		words.append(Vector2(left, left + w))
		if c is Label and title.size.x == 0.0:
			title = Rect2(left, c.global_position.y - global_position.y, w, c.size.y)
	if title.size.x == 0.0:
		return
	# `edge` is where the trim's first line meets the top of the page at rest; over the
	# title's height it leans from `edge - LEAN * bottom` to `edge - LEAN * top`.
	var edge := title.end.x + TRIM_AFTER + LEAN * title.end.y
	faces.append_array(words)
	var pick := -1.0
	for spots: Array[Vector2] in [faces, words]:
		for share in DRIFT_SHARES if _drifts else [0.0]:
			_rest = DRIFT_PX_PER_SEC * DRIFT_SECS * 0.5 * share
			pick = _first_clear(edge, title, spots)
			if pick >= 0.0:
				break
		if pick >= 0.0:
			break
	(_stripes.material as ShaderMaterial).set_shader_parameter("trim",
			_trim if pick >= 0.0 else Color(_trim, _trim.a * TRIM_FAINT))
	_phase = -fposmod((pick if pick >= 0.0 else edge) + _rest, SW * 2.0)
	_sync()


## The first place from `edge` on where the trim is clear of `spots` (left and right ends), with
## as much air as they leave; -1 when it always runs behind one.
func _first_clear(edge: float, title: Rect2, spots: Array[Vector2]) -> float:
	var air := TRIM_AIR
	while air >= TRIM_AIR_LEAST:
		for step in range(0, int(SW * 2.0), 4):
			if _clear(edge + step, title, spots, air):
				return edge + step
		air -= TRIM_AIR_STEP
	return -1.0


## True when no trim runs behind `spots`, or within `air` of one, with the first line coming to rest
## at `edge` along the top, nor on its drift there from the right.
func _clear(edge: float, title: Rect2, spots: Array[Vector2], air: float) -> bool:
	for w in spots:
		var x := fposmod(edge, SW * 2.0) - SW * 2.0
		while x < size.x + SW:
			if x - LEAN * title.position.y + TRIM_W + _rest + air > w.x and x - LEAN * title.end.y - air < w.y:
				return false
			x += SW * 2.0
	return true


## OKLCH <-> sRGB (Ottosson's OKLab).
static func _to_oklab(c: Color) -> Vector3:
	var f := func(v: float) -> float:
		return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)
	var r: float = f.call(c.r)
	var g: float = f.call(c.g)
	var b: float = f.call(c.b)
	var l := pow(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b, 1.0 / 3.0)
	var m := pow(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b, 1.0 / 3.0)
	var s := pow(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b, 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s,
			1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s,
			0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s)


## The colour for an OKLab triple, or alpha 0 if it is outside sRGB.
static func _from_oklab(v: Vector3) -> Color:
	var l := pow(v.x + 0.3963377774 * v.y + 0.2158037573 * v.z, 3.0)
	var m := pow(v.x - 0.1055613458 * v.y - 0.0638541728 * v.z, 3.0)
	var s := pow(v.x - 0.0894841775 * v.y - 1.2914855480 * v.z, 3.0)
	var lin := [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
			-1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
			-0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s]
	var out := []
	for x in lin:
		if x < -0.0005 or x > 1.0005:
			return Color(0, 0, 0, 0)
		var xc := clampf(x, 0.0, 1.0)
		out.append(12.92 * xc if xc <= 0.0031308 else 1.055 * pow(xc, 1.0 / 2.4) - 0.055)
	return Color(out[0], out[1], out[2])


## The colour's relative luminance (WCAG).
static func _rel_lum(c: Color) -> float:
	var ch := func(v: float) -> float:
		return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * ch.call(c.r) + 0.7152 * ch.call(c.g) + 0.0722 * ch.call(c.b)


## A colour dark enough to vanish on the page, lifted until it shows with its
## hue kept (OKLCH; chroma only shrinks to stay inside sRGB). Mixing toward
## white instead turned Brisbane's maroon into magenta pink.
static func lifted(c: Color, min_lum := 0.16) -> Color:
	if c.get_luminance() >= min_lum:
		return c
	var lab := _to_oklab(c)
	var chroma := Vector2(lab.y, lab.z).length()
	var hue := atan2(lab.z, lab.y)
	var l := lab.x
	while l < 1.0:
		l += 0.01
		var cc := chroma
		while cc >= 0.0:
			var col := _from_oklab(Vector3(l, cc * cos(hue), cc * sin(hue)))
			if col.a > 0.0:
				if col.get_luminance() >= min_lum:
					return col
				break
			cc -= 0.004
	return c


## The club colour as a stripe: at its brightest the page can carry (TOP_LUM).
static func stripe_top(c: Color) -> Color:
	return shade(c, TOP_LUM)


## The brightest shade of `c` no lighter than `most` (relative luminance): its OKLCH hue
## and chroma kept (chroma only shrinks to stay inside sRGB; a yellow leans to amber, as
## any darker shade of its own hue is an olive), its lightness lowered until it fits. A
## colour already darker than that keeps its own lightness, but never darker than the page.
static func shade(c: Color, most: float) -> Color:
	var lab := _to_oklab(c)
	var chroma := Vector2(lab.y, lab.z).length()
	var hue := atan2(lab.z, lab.y)
	if chroma > 0.08 and hue > deg_to_rad(75.0) and hue < deg_to_rad(120.0):
		hue = deg_to_rad(75.0)
	var floor_l := _to_oklab(UiKit.BG).x + 0.02
	var l := lab.x
	var guard := 0
	while guard < 90:
		var cc := chroma
		var col := Color(0, 0, 0, 0)
		while cc >= 0.0:
			col = _from_oklab(Vector3(l, cc * cos(hue), cc * sin(hue)))
			if col.a > 0.0:
				break
			cc -= 0.004
		if col.a > 0.0 and _rel_lum(col) <= most:
			return col
		l -= 0.01
		guard += 1
		if l < floor_l:
			break
	return UiKit.BG.lightened(0.04)


## True for a bright gold or yellow (by OKLab hue, chroma and lightness).
static func _is_gold(c: Color) -> bool:
	var lab := _to_oklab(c)
	var chroma := Vector2(lab.y, lab.z).length()
	var hue := atan2(lab.z, lab.y)
	return chroma > 0.08 and hue > deg_to_rad(72.0) and hue < deg_to_rad(120.0) and lab.x > 0.7
