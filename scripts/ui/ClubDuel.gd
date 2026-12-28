class_name ClubDuel
extends Control
## Two clubs meeting (director, 2026-10-08: club colour as the atmosphere):
## each club's colour fills its side, darker toward the foot, the two meeting
## on a diagonal under a soft light, mown-turf bands across both and a fade
## at the foot so white type reads on any club. The backdrop of the match
## poster on the hub and the scoreboard in a match. Never takes a tap.

## The two clubs' colours, left and right (duel_colours).
var _cols := [Color.BLACK, Color.BLACK]
## The same two before they were deepened for white type.
var _inks := [Color.BLACK, Color.BLACK]
## The share of the height, from the top, with no type on it: a yellow keeps its own colour there.
var _open := 0.0
## How dark the foot of the backdrop fades.
var _fade := 0.55
## How far the backdrop has settled after arriving.
var _settle := 1.0   # 0 arriving -> 1 at rest (live())

## How far right of the middle the two clubs meet (px): a poster that runs on to the screen's edges
## has more room on one side.
var _aside := 0.0
## Whether something else stands behind, and only a line of each club's colour is drawn (quiet).
var _quiet := false
## Whether a gold line runs along the head and the foot: a final.
var _gold := false

static var _glow: GradientTexture2D


## `left` and `right` are club codes. `fade` darkens the foot (0..1); `open` is the share of
## the height, from the top, that carries no type (the match poster's guernseys).
func setup(left: String, right: String, fade := 0.55, open := 0.0) -> ClubDuel:
	_inks = UiKit.club_ink_pair(left, right)
	_cols = duel_colours(left, right)
	_fade = fade
	_open = open
	name = "ClubDuel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
	return self


## Moves where the two clubs meet `px` right of the middle.
func aside(px: float) -> void:
	_aside = px
	queue_redraw()


## Dresses the backdrop for a final: a gold line along its head and its foot.
func gold() -> void:
	_gold = true
	queue_redraw()


## Leaves what stands behind to be seen: no colours, light or fade, only a line in each club's
## colour along the foot of its own side.
func quiet(on: bool) -> void:
	_quiet = on
	queue_redraw()


## Living, on match day (director, 2026-10-11): on arrival the light slides
## in to where the two clubs meet and the turf rolls across, over a few
## seconds; then it holds still and draws nothing more (UiKit.drift).
func live() -> ClubDuel:
	UiKit.drift(self, func(t: float) -> void:
		_settle = t
		queue_redraw())
	return self


## The two colours a pairing shows: the same two inks the screens' names and
## bars use (UiKit.club_ink_pair: the away side takes its second when the two
## are alike), deepened until the white type on the band reads. One source of
## club colour for the banner and the blocks under it (director, 2026-10-13).
static func duel_colours(left: String, right: String) -> Array:
	var inks := UiKit.club_ink_pair(left, right)
	return [_banner(inks[0]), _banner(inks[1])]


## The luminance a yellow is brought down to first, as an amber.
const AMBER_LUM := 0.42


## An ink deepened until white type over this band colour (darkened a quarter
## at the top, as _halves does) has 3.5:1 or better. A yellow only darkens to an olive,
## so it goes to amber first.
static func _banner(ink: Color) -> Color:
	var out := ClubBackdrop.shade(ink, AMBER_LUM) if UiKit.is_yellow(ink) else ink
	var guard := 0
	while guard < 12 and UiKit.contrast(out.darkened(0.25), Color.WHITE) < 3.5:
		out = out.darkened(0.1)
		guard += 1
	return out


## How far apart two colours are: the sum of their channel gaps.
static func _diff(a: Color, b: Color) -> float:
	return absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b)


## A colour dark enough to vanish on the page is lifted until it shows.
static func _show(c: Color) -> Color:
	var out := c
	var guard := 0
	while out.get_luminance() < 0.16 and guard < 6:
		out = out.lightened(0.18)
		guard += 1
	return out


## Draws the two halves split by a slant, the mown bands, the fade at the foot and a faint frame.
func _draw() -> void:
	var w := size.x
	var h := size.y
	var cut := w * 0.5 + _aside
	var slant := minf(h * 0.28, 40.0)
	if _quiet:
		draw_rect(Rect2(0.0, h - EDGE, cut, EDGE), _inks[0])
		draw_rect(Rect2(cut, h - EDGE, w - cut, EDGE), _inks[1])
		_gild(EDGE)
		return
	_half(0, cut, slant)
	_half(1, cut, slant)
	# Mown turf: broad diagonal bands, barely there.
	var band := 34.0
	var roll := (1.0 - _settle) * band * 4.0
	var i := -int(h / band) - 2 - 8
	while float(i) * band < w + h:
		if i % 2 == 0:
			var x := float(i) * band + roll
			draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + band, 0),
					Vector2(x + band - h * 0.6, h), Vector2(x - h * 0.6, h)]), Color(0, 0, 0, 0.07))
		i += 1
	draw_line(Vector2(cut + slant, 0), Vector2(cut - slant, h), Color(1, 1, 1, 0.55), 2.0, true)
	var gs := h * 1.6
	var gx := cut - (1.0 - _settle) * w * 0.32
	draw_texture_rect(_glow_tex(), Rect2(Vector2(gx - gs / 2.0, -gs * 0.45), Vector2(gs, gs)), false)
	if _fade > 0.0:
		var a := Color(0, 0, 0, 0.0)
		var b := Color(0, 0, 0, _fade)
		draw_polygon(PackedVector2Array([Vector2(0, h * 0.5), Vector2(w, h * 0.5), Vector2(w, h), Vector2(0, h)]),
				PackedColorArray([a, a, b, b]))
	draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, 0.10), false, 1.0)
	if _gold:
		# The final's name stands along the head, gold on dark whatever the two clubs' colours are.
		var lid := Color(0, 0, 0, HEAD_INK)
		var clear := Color(0, 0, 0, 0.0)
		draw_rect(Rect2(0.0, 0.0, w, h * 0.13), lid)
		draw_polygon(PackedVector2Array([Vector2(0, h * 0.13), Vector2(w, h * 0.13), Vector2(w, h * 0.34), Vector2(0, h * 0.34)]),
				PackedColorArray([lid, lid, clear, clear]))
	_gild()


## How dark a final's head is behind its name.
const HEAD_INK := 0.66
## How thick a final's gold lines are.
const GILT := 4.0
## How thick each club's line is along the foot when something else stands behind.
const EDGE := 6.0


## The gold line along the head, and along the foot `up` px off it (gold()).
func _gild(up := 0.0) -> void:
	if _gold:
		draw_rect(Rect2(0.0, 0.0, size.x, GILT), UiKit.HEAD)
		draw_rect(Rect2(0.0, size.y - GILT - up, size.x, GILT), UiKit.HEAD)


## Draws one half (0 left, 1 right), the split leaning `slant` px each side of `cut`,
## darkening from the top to the foot. A yellow keeps its own colour down to _open, then
## turns amber where the type is.
func _half(side: int, cut: float, slant: float) -> void:
	var c: Color = _cols[side]
	var stops := [[0.0, c.darkened(0.25)], [1.0, c.darkened(0.62)]]
	if _open > 0.0 and UiKit.is_yellow(_inks[side]):
		var gold: Color = (_inks[side] as Color).lerp(c, 0.2)
		var amber := c.darkened(0.2)
		stops = [[0.0, gold], [_open, gold.lerp(amber, 0.35)], [minf(0.95, _open + 0.2), amber], [1.0, amber.darkened(0.3)]]
	for i in stops.size() - 1:
		var y0: float = float(stops[i][0]) * size.y
		var y1: float = float(stops[i + 1][0]) * size.y
		var e0 := cut + slant - 2.0 * slant * float(stops[i][0])
		var e1 := cut + slant - 2.0 * slant * float(stops[i + 1][0])
		var far := 0.0 if side == 0 else size.x
		var a: Color = stops[i][1]
		var b: Color = stops[i + 1][1]
		draw_polygon(PackedVector2Array([Vector2(far, y0), Vector2(e0, y0), Vector2(e1, y1), Vector2(far, y1)]),
				PackedColorArray([a, a, b, b]))


## A soft light, white at the centre fading to nothing.
static func _glow_tex() -> GradientTexture2D:
	if _glow == null:
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 0.22))
		g.set_color(1, Color(1, 1, 1, 0.0))
		_glow = GradientTexture2D.new()
		_glow.gradient = g
		_glow.fill = GradientTexture2D.FILL_RADIAL
		_glow.fill_from = Vector2(0.5, 0.5)
		_glow.fill_to = Vector2(1.0, 0.5)
		_glow.width = 256
		_glow.height = 256
	return _glow


## A panel with this backdrop filling it edge to edge and `content` padded
## inside it by `pad`.
static func band(left: String, right: String, content: Control, pad := 12, fade := 0.45) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UiKit.style(Color(0, 0, 0, 0), 0, UiKit.RADIUS))
	p.clip_contents = true
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_child(ClubDuel.new().setup(left, right, fade))
	var m := MarginContainer.new()
	for e in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + e, pad)
	m.add_child(content)
	p.add_child(m)
	return p


## White type that reads on a club colour: a soft shadow under it.
static func on_colour(l: Label) -> void:
	l.add_theme_color_override("font_color", Color.WHITE)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_x", 0)
	l.add_theme_constant_override("shadow_offset_y", 2)
