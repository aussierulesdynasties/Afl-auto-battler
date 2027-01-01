class_name PhoneKit
extends RefCounted
## What the coach's phone is drawn with (TODO row 153; the drawing the director approved 2027-01-01,
## after "Make it look like an actual phone OS"): its own plain face, round pictures, app icons and
## speech bubbles. Used inside the phone and nowhere else: the game's screens keep UiKit's look.
## An invented phone: no real maker's icons or layout.

## The phone's own face (SIL Open Font License, assets/fonts/Figtree-OFL.txt).
const FACE := preload("res://assets/fonts/Figtree-Variable.ttf")
## The page, a card on it, a line between rows, his bubble and yours.
const PAGE := Color("0c0c0f")
const CARD := Color("1c1c20")
const RULE := Color("2c2c32")
const HIS := Color("2a2a31")
const MINE := Color("1f7f63")
## The ink, the quieter ink, a link's and a reply's.
const INK := Color("f5f5f7")
const QUIET := Color("a3a3ab")
const LINK := Color("6ba1ff")
const PICK := Color("7fe3c0")
const BADGE := Color("e02d2d")
## Social's own colour: its tick, and the tab you are on.
const SOCIAL := Color("ff7a4d")
## The widest a bubble gets, as a share of the screen.
const BUBBLE := 0.7
## The pictures of people without a guernsey: one colour each, kept by who it is.
const FACES := [Color("7a4fd0"), Color("b34a70"), Color("2f6fb5"), Color("36724a"), Color("9a6220"), Color("3a7f8c"), Color("8a4f3a")]
## Line icons (Lucide, assets/ui/icons/LICENSE-lucide.txt).
const ICONS := {
	"texts": '<path d="M7.9 20A9 9 0 1 0 4 16.1L2 22Z" />',
	"search": '<circle cx="11" cy="11" r="8" /> <path d="m21 21-4.3-4.3" />',
	"handset": '<rect width="14" height="20" x="5" y="2" rx="2.5" /> <path d="M12 18h.01" />',
	"back": '<path d="m15 18-6-6 6-6" />',
	"wifi": '<path d="M12 20h.01" /> <path d="M2 8.82a15 15 0 0 1 20 0" /> <path d="M5 12.859a10 10 0 0 1 14 0" /> <path d="M8.5 16.429a5 5 0 0 1 7 0" />',
	"at": '<circle cx="12" cy="12" r="4" /> <path d="M16 8v5a3 3 0 0 0 6 0v-1a10 10 0 1 0-4 8" />',
	"heart": '<path d="M19 14c1.49-1.46 3-3.21 3-5.5A5.5 5.5 0 0 0 16.5 3c-1.76 0-3 .5-4.5 2-1.5-1.5-2.74-2-4.5-2A5.5 5.5 0 0 0 2 8.5c0 2.3 1.5 4.05 3 5.5l7 7Z" />',
	"share": '<path d="m2 9 3-3 3 3" /> <path d="M13 18H7a2 2 0 0 1-2-2V6" /> <path d="m22 15-3 3-3-3" /> <path d="M11 6h6a2 2 0 0 1 2 2v10" />',
	"answer": '<path d="M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z" />',
	"tick": '<path d="M20 6 9 17l-5-5" />',
	"signal": '<path d="M4 20v-4" /> <path d="M9.5 20v-8" /> <path d="M15 20V8" /> <path d="M20.5 20V4" />',
	"battery": '<rect width="17" height="11" x="2" y="6.5" rx="2.5" /> <path d="M22 10.5v3" /> <path d="M5.5 10v4M8.5 10v4M11.5 10v4" />',
}

static var _weights := {}
static var _icons := {}


## The face at a weight (300 to 900).
static func face(weight: int) -> Font:
	if not _weights.has(weight):
		var v := FontVariation.new()
		v.base_font = FACE
		v.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): weight}
		_weights[weight] = v
	return _weights[weight]


## Words in the phone's face. `wraps`: they take the width there is and run on.
static func words(text: String, fs: int, colour := INK, weight := 400, wraps := true) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", face(weight))
	UiKit.set_font_size(l, fs)
	l.add_theme_color_override("font_color", colour)
	l.add_theme_constant_override("line_spacing", 1)
	if wraps:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A flat shape with round corners; `pad` is left, top, right, bottom.
static func shape(colour: Color, radius: int, pad := Vector4.ZERO, edge := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = colour
	s.set_corner_radius_all(radius)
	s.corner_detail = 12
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	if edge.a > 0.0:
		s.border_color = edge
		s.set_border_width_all(1)
	return s


## A panel wearing shape().
static func box(colour: Color, radius: int, pad := Vector4.ZERO, edge := Color(0, 0, 0, 0)) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", shape(colour, radius, pad, edge))
	return p


## A whole row or card you can tap, laid out like any other box: `inside` under an empty button.
static func tappable(inside: Control, radius: int, on_tap: Callable, called: String) -> PanelContainer:
	var hold := PanelContainer.new()
	hold.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	hold.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hold.add_child(inside)
	var b := Button.new()
	b.name = called
	b.flat = true
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	for state in ["pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, shape(Color(1, 1, 1, 0.08), radius))
	b.add_theme_stylebox_override("focus", shape(Color(0, 0, 0, 0), radius, Vector4.ZERO, INK))
	b.pressed.connect(on_tap)
	hold.add_child(b)
	return hold


## A line icon.
static func icon(what: String, px: int, colour := INK, stroke := 2.0) -> TextureRect:
	var r := TextureRect.new()
	r.texture = StakeIcons.draw("phone_" + what, str(ICONS[what]), px, colour, stroke)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.custom_minimum_size = Vector2(px, px)
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return r


## Something round, `px` across, with `inside` in the middle.
static func disc(colour: Color, px: float, inside: Control) -> PanelContainer:
	var d := box(colour, int(px / 2.0))
	d.custom_minimum_size = Vector2(px, px)
	d.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(inside)
	d.add_child(mid)
	return d


## True when a top bar has no room for its words beside the page's title: a narrow phone, or larger text.
static func tight() -> bool:
	return UiKit.view_width(Router) < 375.0 or UiKit.text_scale > 1.0 and UiKit.view_width(Router) < 600.0


## Puts a small picture on a top bar button, for when its word doesn't fit.
static func pictured(b: Button, icon: String, ink: Color) -> void:
	b.icon = StakeIcons.draw("phone_" + icon, str(ICONS[icon]), 22, ink)
	b.add_theme_constant_override("icon_max_width", 22)
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, StyleBoxEmpty.new())


## The way to the phone from one of the game's screens, for its top bar, with how many people have
## texted you since you last looked. Null with no club of your own.
static func entry() -> Button:
	if GameState.my_club == "" or GameState.is_sacked():
		return null
	var n := PhoneTexts.unread(GameState)
	var small := tight()
	var b := UiKit.btn("" if small else ("Phone" if n == 0 else "Phone · %d" % n), UiKit.SECONDARY)
	if small:
		pictured(b, "handset", UiKit.MUTED if n == 0 else UiKit.TEXT)
		if n > 0:
			var count := disc(BADGE, 18, words(str(n), UiKit.FINE, INK, 700, false))
			count.mouse_filter = Control.MOUSE_FILTER_IGNORE
			count.position = Vector2(26, 2)
			b.add_child(count)
	b.tooltip_text = "Phone"
	b.name = "OpenPhone"
	b.flat = true
	b.custom_minimum_size = Vector2(44 if small else 56, 44)
	b.add_theme_color_override("font_color", UiKit.MUTED if n == 0 else UiKit.TEXT)
	b.pressed.connect(func(): Router.go("phone"))
	return b


## Someone's picture: his club's guernsey for a coach, his initials for anyone else.
static func picture(who: String, name: String, club: String, px: float) -> PanelContainer:
	if club != "" and GameDB.clubs.has(club):
		return disc(Color("3b3b43"), px, UiKit.club_marker(club, px * 0.74))
	var letters := ""
	for part in name.split(" ", false):
		letters += part.left(1)
	var l := words(letters.left(2), UiKit.BODY if px > 40.0 else UiKit.FINE, INK, 600, false)
	return disc(FACES[absi(hash(who)) % FACES.size()], px, l)


## An app's icon: a soft square running from one colour to another, its sign in the middle.
static func app(what: String, from: Color, into: Color, px: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.custom_minimum_size = Vector2(px, px)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var face_box := StyleBoxTexture.new()
	face_box.texture = _square(from, into)
	p.add_theme_stylebox_override("panel", face_box)
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(icon(what, roundi(px * 0.56), INK, 2.2))
	p.add_child(mid)
	return p


## The icon's square, drawn once for each pair of colours.
static func _square(from: Color, into: Color) -> Texture2D:
	var key := from.to_html() + into.to_html()
	if not _icons.has(key):
		var svg := ('<svg xmlns="http://www.w3.org/2000/svg" width="96" height="96"><defs><linearGradient id="g" x1="0" y1="0" x2="1" y2="1">'
				+ '<stop offset="0" stop-color="#%s"/><stop offset="1" stop-color="#%s"/></linearGradient></defs>'
				+ '<rect width="96" height="96" rx="26" fill="url(#g)"/></svg>') % [from.to_html(false), into.to_html(false)]
		var img := Image.new()
		if img.load_svg_from_string(svg, 2.5) != OK:
			return null
		img.generate_mipmaps()
		_icons[key] = ImageTexture.create_from_image(img)
	return _icons[key]


## Messages' icon.
static func texts_app(px: int) -> PanelContainer:
	return app("texts", Color("2fbf75"), Color("11795a"), px)


## Social's icon.
static func social_app(px: int) -> PanelContainer:
	return app("at", Color("ff8a3d"), Color("d9306e"), px)


## The league's own picture on Social.
static func league_picture(px: float) -> PanelContainer:
	return disc(BADGE, px, words("ARD", UiKit.FINE, INK, 800, false))


## One message in its bubble: yours on the right, his on the left beside his picture, which the last
## of a run carries (`face` is null for the others). `wide` is the screen's width.
static func bubble(text: String, mine: bool, last: bool, face_of: Control, wide: float) -> HBoxContainer:
	var most := floorf(wide * BUBBLE)
	var pad := Vector4(14, 9, 14, 10)
	var b := box(MINE if mine else HIS, 19, pad)
	var l := words(text, UiKit.BODY)
	var need := face(400).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x
	l.custom_minimum_size.x = minf(most - pad.x - pad.z, ceilf(need) + 2.0)
	l.size_flags_horizontal = Control.SIZE_FILL
	b.add_child(l)
	if last:
		var s: StyleBoxFlat = b.get_theme_stylebox("panel")
		if mine:
			s.corner_radius_bottom_right = 5
		else:
			s.corner_radius_bottom_left = 5
	var row := UiKit.hbox(UiKit.Space.PAD)
	if mine:
		var push := Control.new()
		push.mouse_filter = Control.MOUSE_FILTER_IGNORE
		push.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(push)
	elif face_of != null:
		face_of.size_flags_vertical = Control.SIZE_SHRINK_END
		row.add_child(face_of)
	else:
		var gap := Control.new()
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		gap.custom_minimum_size.x = 30
		row.add_child(gap)
	row.add_child(b)
	return row
