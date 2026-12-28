class_name UiKit
extends RefCounted
## Shared, touch-friendly widgets: the game's visual language in one place.
## The rules behind it are in CLAUDE.md. In short:
##  - Colour belongs to clubs, state (good / bad), selection and the primary
##    action. Ordinary text is TEXT or MUTED; emphasis is weight and size.
##  - Surfaces are flat and step apart at a glance: page, panel, card, control.
##    A panel or a card has no border; a button is a solid face lighter than any
##    of them; an option you pick is an outline, the picked one ticked.
##  - Sentence case. The game's own sign-writer face (ARD Signwriter, drawn
##    for the game after old ground scoreboards): Regular and Bold for reading,
##    the Display cut, with its painted drop shade, for scores and headings.

## The regular sign-writer face, for reading.
const FONT := preload("res://assets/fonts/ARDSignwriter-Regular.ttf")
## The bold sign-writer face.
const BOLD := preload("res://assets/fonts/ARDSignwriter-Bold.ttf")
## The display cut, for scores, figures and headings.
const DISPLAY := preload("res://assets/fonts/ARDSignwriter-Display.ttf")
## The sign-writer's drop shade under display type: down and right, as a share
## of the font size (the drawn shade layer sits at +30, -30 per 1000).
const SHADE := 0.03

## Shared palette: the dark ground, the game's only one (light mode removed,
## director 2026-11-26). Static vars rather than constants so a capture tool can
## try a value; apply_palette() puts them back.
const AUTO_COLOUR := Color(-1, -1, -1, -1)
## The game's colours before a club shades them, each written once. The five
## surfaces are one elevation scale (row V4), lowest first: INK (inputs, wells,
## number plates, the hub's foot), BG (the page), PANEL (a group), PANEL_ALT (a
## card in a group), SURFACE (a picked option). Each step is a clear one, about
## 1.15:1 over the last (it was 1.07:1, so panels sank into the page; 23 Dec
## 2026). KEY is a button's face, lighter than any surface it sits on. elevation()
## is the scale in order; tests/run_contrast_tests.gd fails a step out of order
## and any text token or club ink under 4.5:1 on any step.
const BASE := {"INK": Color("0c0b0a"), "BG": Color("121110"), "PANEL": Color("211f1c"),
		"PANEL_ALT": Color("2d2b26"), "SURFACE": Color("3a3831"), "KEY": Color("44423a"),
		"LINE": Color("4e493d"), "OUTLINE": Color("787166"),
		"TEXT": Color("f4f1ea"), "MUTED": Color("c4bfb4"), "FAINT": Color("8b8579"),
		"HEAD": Color("e8cf9c"), "GOOD": Color("8cc49a"), "BAD": Color("eb8e7c"),
		"ACCENT": Color("c8412b")}
static var INK: Color = BASE["INK"]             # step 0: inputs, wells, plates, the hub's foot
static var BG: Color = BASE["BG"]               # step 1: the page
static var PANEL: Color = BASE["PANEL"]         # step 2: a grouped surface
static var PANEL_ALT: Color = BASE["PANEL_ALT"] # step 3: a card on a panel or the page
## Step 4, the surface of a picked option: it reads on every step under it.
static var SURFACE: Color = BASE["SURFACE"]
## A button's face: the lightest flat thing on a screen but its words.
static var KEY: Color = BASE["KEY"]
## The names of the five surfaces, lowest step first.
const ELEVATION := ["INK", "BG", "PANEL", "PANEL_ALT", "SURFACE"]
static var LINE: Color = BASE["LINE"]     # rules and the edges of rows
static var TEXT: Color = BASE["TEXT"]
## The line under a name, metadata: 10:1 on the page, 6:1 on the lightest surface
## (a step brighter than b4afa4, 23 Dec 2026).
static var MUTED: Color = BASE["MUTED"]
static var FAINT: Color = BASE["FAINT"]   # disabled: quiet, but it can still be read
static var EMPH: Color = BASE["TEXT"]     # emphasis is weight, not a colour
## Section headings and titles: a shade off the body text so a heading never
## blends into the copy under it (director, 2026-11-12: "titles of sections tend
## to blend with the body text and nothing stands out").
static var HEAD: Color = BASE["HEAD"]
static var GOOD: Color = BASE["GOOD"]     # a genuinely good state, never decoration
static var BAD: Color = BASE["BAD"]
static var ACCENT: Color = BASE["ACCENT"] # the primary action, and nothing else
## A Legend's Football DNA, in text only (director, #2344 sign-off, 2026-11-29:
## "a restrained Legend ink"): a pale violet no state or action uses.
const LEGEND_INK := Color("cdb8e6")


## The dark palette, as boot and every capture tool start from, on your
## club's ground (shade_ground) when a club is yours.
static func apply_palette() -> void:
	TEXT = BASE["TEXT"]
	MUTED = BASE["MUTED"]
	FAINT = BASE["FAINT"]
	EMPH = TEXT
	HEAD = BASE["HEAD"]
	GOOD = BASE["GOOD"]
	BAD = BASE["BAD"]
	ACCENT = BASE["ACCENT"]
	shade_ground()


## The share of your club's first colour's saturation the ground takes (shade_ground).
const CLUB_GROUND := 0.9
## A club whose ground takes a smaller share: Hawthorn's dark brown at 0.9 read as
## oxblood, "not really evoking hawthorn vibes"; at a third it is a dark brown
## (director 2026-12-06, "C: a third": page 180f0b, panel 221712).
## Richmond's yellow at 0.9 turned every panel olive; at a fifth its page is the
## guernsey's black, warm, and the yellow lives in its lines, names and buttons
## (23 Dec 2026).
const CLUB_GROUND_SHARE := {"HAW": 0.3, "RIC": 0.2}
## How much of the page's colour each step keeps. The page is the club's own deep
## shade; what sits on it greys as it lightens, so a card parts from the page by
## colour as well as by light, and words on it stay easy to read.
const STEP_SHARE := {"INK": 1.0, "BG": 1.0, "PANEL": 0.69, "PANEL_ALT": 0.58, "SURFACE": 0.49,
		"KEY": 0.46, "LINE": 0.42, "OUTLINE": 0.24}
## A club whose ground takes another of its colours: the Bulldogs are a blue
## guernsey with a red and a white hoop, and their data lists the red first.
const GROUND_SLOT := {"WBD": 1}
## AFL navy, the ground when no club is yours and no career is saved: 071124.
const NAVY_HUE := 262.0 / 360.0
## AFL navy's saturation on the ground.
const NAVY_SAT := 0.6
## The club whose shade the ground wears now ("" for AFL navy).
static var ground_club := ""


## Your club's ground (director 2026-11-26, "B: strong club shade"): the page
## takes the hue of your club's first colour at CLUB_GROUND of its strength, and
## each step over it its STEP_SHARE of that, all keeping their own lightness, so
## text reads on them as on the plain ground. Fremantle's page is a deep purple, a
## navy club's navy, a red club's a deep wine; Collingwood and Essendon (a black
## first colour, no hue) stay black. Before a club is yours (the title screen, the
## club chooser) the ground is the club of your saved career (director
## 2026-11-27, "C: last save's club"), and AFL navy when there is no save.
## GameState.my_club and DraftScene's club_override call this when the club
## changes, so the next screen built wears it.
## Puts the surfaces and rules back to their base colours first, and sets the
## window's clear colour to the page.
static func shade_ground() -> void:
	ground_club = ""
	var code := my_club()
	if code == "":
		code = _saved_club()
	var hue := NAVY_HUE
	var sat := NAVY_SAT
	if code != "" and GameDB.clubs.has(code):
		var first: Color = GameDB.club_colours(code)[int(GROUND_SLOT.get(code, 0))]
		hue = first.ok_hsl_h
		sat = float(CLUB_GROUND_SHARE.get(code, CLUB_GROUND)) * clampf(first.ok_hsl_s, 0.0, 1.0)
		ground_club = code
	INK = _shaded("INK", hue, sat)
	BG = _shaded("BG", hue, sat)
	PANEL = _shaded("PANEL", hue, sat)
	PANEL_ALT = _shaded("PANEL_ALT", hue, sat)
	SURFACE = _shaded("SURFACE", hue, sat)
	KEY = _shaded("KEY", hue, sat)
	LINE = _shaded("LINE", hue, sat)
	OUTLINE = _shaded("OUTLINE", hue, sat)
	RenderingServer.set_default_clear_color(BG)


## The base colour `key` in `hue` at its STEP_SHARE of `sat`, its lightness kept.
static func _shaded(key: String, hue: float, sat: float) -> Color:
	var plain: Color = BASE[key]
	return Color.from_ok_hsl(hue, sat * float(STEP_SHARE[key]), plain.ok_hsl_l)


## The club of the career saved on this device, or "" with no save.
static func _saved_club() -> String:
	var gs = Engine.get_main_loop().root.get_node_or_null("GameState") if Engine.get_main_loop() is SceneTree else null
	if gs == null or not gs.has_saved_career():
		return ""
	return str((gs.saved_career_meta() as Dictionary).get("club", ""))


## The elevation scale as colours, lowest step first (ELEVATION names them).
static func elevation() -> Array:
	return [INK, BG, PANEL, PANEL_ALT, SURFACE]


## Text size (row 118, P-04): Standard, Larger or Largest, from Settings. Every
## size a screen asks for passes through px(), here and in set_font_size, so the
## setting grows the game's words in this one place; pictures, the ground and the
## spacing stay as they are. Screens still ask by role (NAME, FINE...); px() is
## what the role renders at. Larger and Largest follow Android's own font-size
## steps (1.15 and 1.3).
const TEXT_SIZES := [["standard", "Standard"], ["larger", "Larger"], ["largest", "Largest"]]
## How much each text size setting grows the words.
const TEXT_SCALE := {"standard": 1.0, "larger": 1.15, "largest": 1.3}
static var text_scale := 1.0
static var _text_size := "standard"


## Sets the text size by key (Standard when the key is unknown) and its scale.
static func apply_text_size(key: String) -> void:
	_text_size = key if TEXT_SCALE.has(key) else "standard"
	text_scale = float(TEXT_SCALE[_text_size])


## The text size key in use.
static func text_size() -> String:
	return _text_size


## The smallest any words render at Standard (director, 2026-11-25: "13"): a
## size asked for under it (TINY, the 12s still on some screens) renders at it.
const MIN_TEXT := 14.0


## A type size as it renders at the chosen text size, never under MIN_TEXT.
static func px(fs: float) -> int:
	return roundi((maxf(fs, MIN_TEXT) if fs > 0.0 else fs) * text_scale)


## The one way a font size reaches a control outside UiKit's own builders:
## `fs` is the role (NAME, FINE...), and the control gets it at the text size.
## `scaled` is for a size read back from a control that already has it (a
## button's words redrawn over it), so it is not grown twice. `node` is a
## Control or a Window (a button's drop-down menu is a PopupMenu).
static func set_font_size(node: Object, fs: int, key := "font_size", scaled := false) -> void:
	assert(node is Control or node is Window, "set_font_size takes a Control or a Window")
	node.call("add_theme_font_size_override", key, fs if scaled else px(fs))


## The WCAG contrast ratio of two colours (1 to 21).
static func contrast(a: Color, b: Color) -> float:
	var la := _relative_luminance(a)
	var lb := _relative_luminance(b)
	return (maxf(la, lb) + 0.05) / (minf(la, lb) + 0.05)


## A colour's relative luminance, as the contrast ratio uses it.
static func _relative_luminance(c: Color) -> float:
	var ch := func(v: float) -> float:
		return v / 12.92 if v <= 0.03928 else pow((v + 0.055) / 1.055, 2.4)
	return 0.2126 * ch.call(c.r) + 0.7152 * ch.call(c.g) + 0.0722 * ch.call(c.b)


## The colour that carries a club's atmosphere on `surface` (a wash, a line, a big
## figure): the hand-picked ink its name wears (CLUB_INKS), so a row's wash and the
## name in it are one colour (Gold Coast was red in one and gold in the other). A
## club with none takes its most vivid colour that reads at 3:1 (never a white
## trim), else score_colour.
static func club_vivid(code: String, surface := AUTO_COLOUR) -> Color:
	if surface == AUTO_COLOUR:
		surface = BG
	if CLUB_INKS.has(code):
		return club_ink(code, surface)
	var best := Color(0, 0, 0, 0)
	var best_s := 0.18
	for c in GameDB.club_colours(code):
		var col: Color = c
		if col.s > best_s and contrast(col, surface) >= 3.0:
			best_s = col.s
			best = col
	return best if best.a > 0.0 else score_colour(code, surface)


## A club's colour for a live score on `surface` (the panel by default): the
## club's accent (third colour), else its second colour, else its first,
## whichever is the first to read at 4.5:1; plain text (TEXT) when none of them
## does. A club's own colour stays wherever it can be read (Sydney's black
## accent cannot be, on a dark panel).
static func score_colour(code: String, surface := AUTO_COLOUR) -> Color:
	if surface == AUTO_COLOUR:
		surface = PANEL
	var cols: Array = GameDB.club_colours(code)
	for i in [2, 1, 0]:
		if contrast(cols[i], surface) >= 4.5:
			return cols[i]
	return TEXT


## The least saturation a real colour needs to count for a club's line
## (club_code_colour) and to make a club more than black and white (club_is_black).
const CODE_MIN_SAT := 0.25
## A club's name in a line of words, and its line under a name on a Season stats
## list: one colour for a club wherever it is named. It is the hand-picked ink its
## bars, headlines and players wear (CLUB_INKS), lifted along its own hue until it
## reads at 4.5:1 on every surface the line can sit on (`surfaces`, a card by
## default). It used to be worked out apart from that ink, so Melbourne was red in a
## headline and blue in the line under it (readability pass, 23 Dec 2026).
## A club with no picked ink (a created one) takes its strongest real colour, never
## white and never the pitch tint (director, 2026-11-06).
## From its real colours (GameDB.club_marker_colours: primary, secondary, and
## the third only where it is a real club colour), white and greys left out,
## the most saturated one that reads at 4.5:1 on every surface the line can
## sit on (`surfaces`, a card by default); when none does, the most saturated one lightened, its hue kept,
## until it reads (a readable red is allowed here, unlike club_name_colour).
## A club with no colour but black and white (Collingwood, club_is_black)
## reads plain white (TEXT) here, never its black lightened to a grey (director
## 2026-11-07, "white"); its headings are a black tag instead (club_title).
static func club_code_colour(code: String, surfaces: Array = []) -> Color:
	if surfaces.is_empty():
		surfaces = [PANEL_ALT]
	if club_is_black(code):
		return TEXT
	if CLUB_INKS.has(code):
		var ink := Color(str((CLUB_INKS[code] as Array)[0]))
		for on in surfaces:
			ink = _lift_on(ink, on)
		return ink
	var real: Array = GameDB.club_marker_colours(code)
	var best := Color(0, 0, 0, 0)
	for c in real:
		var col: Color = c
		if col.s >= CODE_MIN_SAT and min_contrast(col, surfaces) >= 4.5 and (best.a == 0.0 or col.s > best.s):
			best = col
	if best.a > 0.0:
		return best
	# Lighten the most saturated real colour that is not white: a Forge club
	# whose colours are all pale must never fall back to its white.
	var base := Color(0, 0, 0, 0)
	for c in real:
		var col: Color = c
		if col.v > 0.9 and col.s < 0.15:
			continue
		if base.a == 0.0 or col.s > base.s:
			base = col
	if base.a == 0.0:
		base = Color.BLACK
	# Lighten keeping the hue: value up to full first, then saturation down.
	var h := base.h
	var s := base.s
	var v := base.v
	var out := Color.from_hsv(h, s, v)
	while min_contrast(out, surfaces) < 4.5 and (v < 1.0 or s > 0.0):
		if v < 1.0:
			v = minf(1.0, v + 0.005)
		else:
			s = maxf(0.0, s - 0.005)
		out = Color.from_hsv(h, s, v)
	return out


## A club whose real colours are black and white only (Collingwood): its
## strongest real colour is its black, and no text reads in black on the dark
## page. Such a club's name or heading is a black tag with white text on it
## (club_title), never its black lightened to a grey (director 2026-11-07,
## "fix Pies").
static func club_is_black(code: String) -> bool:
	var real: Array = GameDB.club_marker_colours(code)
	var dark := false
	for c in real:
		var col: Color = c
		if col.s >= CODE_MIN_SAT:
			return false
		if col.v < 0.3:
			dark = true
	return dark


## The black a black-and-white club wears (its darkest real colour).
static func club_black(code: String) -> Color:
	var out := Color.BLACK
	var first := true
	for c in GameDB.club_marker_colours(code):
		var col: Color = c
		if first or col.v < out.v:
			out = col
			first = false
	return out


## A club's name or a section's heading in the club's strongest real colour,
## bold: its ink on `surface`, or for a black-and-white club (club_is_black) a
## black tag with white text and a light rim, so the black reads on the dark
## page. The tag hugs its words; its text is the child named "Text".
static func club_title(text: String, fs: int, code: String, surface := AUTO_COLOUR) -> Control:
	if surface == AUTO_COLOUR:
		surface = PANEL
	if not club_is_black(code):
		return lbl(text, fs, club_ink(code, surface), true)
	var tag := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = club_black(code)
	sb.border_color = TEXT
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = Space.ROOM
	sb.content_margin_right = Space.ROOM
	sb.content_margin_top = Space.SLIM
	sb.content_margin_bottom = Space.TIGHT
	tag.add_theme_stylebox_override("panel", sb)
	tag.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := lbl(text, fs, TEXT, true)
	l.name = "Text"
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	tag.add_child(l)
	return tag


## The lowest contrast `c` has against any of `surfaces`.
static func min_contrast(c: Color, surfaces: Array) -> float:
	var lo := INF
	for sf in surfaces:
		lo = minf(lo, contrast(c, sf))
	return lo

## Type scale for a phone: 13, 14, 16, 18, 20, 28, each a size you can tell from
## the next at a glance. It was 13, 14, 15 and 16, which carried nearly every word
## in the game within 3 px, so nothing led (readability pass, 23 Dec 2026). Pick
## from these before inventing a size.
const H1 := 28      # screen title / the one big fact on a screen
## A heading's size in the reading face; section() draws its own, larger.
const H2 := 20      # a heading
## Body text's size.
const BODY := 16
## Secondary lines' size.
const SMALL := 14   # secondary lines
## Stamps and fine print; it renders at MIN_TEXT.
const TINY := 11    # stamps and fine print only; renders at MIN_TEXT (14)

## Type roles (STYLE-02 prep): what a piece of text is. Screens use these rather
## than a number, so the game's sizes are set here, once. The face is lbl's: BOLD
## when it's asked for, else FONT; headings and figures (RATING, SCORE, NUMBER)
## are DISPLAY.
const TITLE := H1           # a screen's title, the one big fact
## A heading (H2).
const HEADING := H2         # a heading
## A section's heading, in the display cut (section()).
const SECTION_HEAD := 22
## A name leading a row, and a main button's text.
const NAME := 18            # a player or club name leading a row; button text
## The line under a name.
const SECONDARY := 14       # the line under it (14, not 13: the sign face thins out under 14)
## Stamps and fine print, at the readability floor.
const FINE := 14            # stamps and fine print (14 px is the readability floor, screen lint rule)
## A note under a call in the match's panes.
const NOTE := SECONDARY     # a note under a call in the match's panes: read mid-match, so above the floor (6.Q18)
## A rating as a figure, in the display face.
const RATING := 34          # a rating as a figure (DISPLAY)
## A match score as a figure, in the display face.
const SCORE := 26           # a match score as a figure (DISPLAY)
## A score in a list row, in the display face.
const NUMBER := 24          # a score in a list row, a number on a plate (DISPLAY)
## The one figure a screen is about.
const HERO := 52            # the one figure a screen is about (your ladder position)
## A bare glyph button's size.
const GLYPH := 26           # a bare glyph button ("‹")
## The width of the role tag column in a player row.
const ROLE_COL := 72        # the role tag column in a player row (fits "RUCK/MID")
## Every size a screen may use. tests/run_career_ui_tests.gd fails a literal size
## outside this set (docs/VISUAL_STYLE_GUIDE.md §2.3).
const SIZES := [TINY, FINE, SMALL, SECONDARY, BODY, NAME, H2, SECTION_HEAD, NUMBER, SCORE, H1, GLYPH, RATING, HERO,
		SHEET_TITLE, HEADING_MAX]

## One family at every size, ARD Signwriter down to FINE (director, 2026-10-10,
## audit §9.1 A/B: Signwriter over Barlow for the small sizes).

## Spacing and corners.
const GAP := 8          # between rows
## The space between sections.
const SECTION := 18     # between sections
## The corner radius of panels and buttons; nothing is rounder.
const RADIUS := 6       # panels and buttons; nothing rounder

## Every spacing the screens use, by name, so a screen can't drift off the set
## (director, 2026-11-25: "A: name the sizes in use"). GAP and SECTION above are
## two of them; 0 stays 0. Smallest to largest:
class Space:
	## Minus 2 units: draws two lines together.
	const TUCK := -2     # draws two lines together
	## 1 unit.
	const HAIR := 1
	## 2 units.
	const SLIM := 2
	## 3 units.
	const THIN := 3
	## 4 units.
	const TIGHT := 4
	## 5 units.
	const SNUG := 5
	## 6 units.
	const CLOSE := 6
	## 7 units.
	const NEAT := 7
	# 8 is GAP
	## 9 units.
	const EASY := 9
	## 10 units.
	const ROOM := 10
	## 12 units.
	const PAD := 12
	## 14 units.
	const LOOSE := 14
	## 15 units.
	const OPEN := 15
	## 16 units.
	const COLUMN := 16
	# 18 is SECTION
	## 20 units.
	const WIDE := 20
	## 22 units.
	const WIDER := 22
	## 24 units.
	const GUTTER := 24
	## 28 units.
	const SPREAD := 28
	## 32 units.
	const BROAD := 32
	## 40 units.
	const APART := 40

## Each position's full word ("Midfield").
const ROLE_LABEL := {"RUCK": "Ruck", "MID": "Midfield", "DEF": "Defence", "FWD": "Forward"}
## Each position's colour on its role tag.
const ROLE_COLOUR := {
	"DEF": Color("8db9c0"), "MID": Color("9bc69d"),
	"RUCK": Color("d8c176"), "FWD": Color("dfaa94"),
}


## Control.size can still be zero inside _ready(). The viewport already has
## the device-independent size supplied by ScreenLayout.
static func view_width(node: Node) -> float:
	var vp := node.get_viewport()
	return vp.get_visible_rect().size.x if vp != null else 1280.0


## The engine's own theme, for what no screen dresses itself: the game's face on any
## words left plain, and a tooltip as a small panel of the kit's instead of a grey box.
static func dress_engine() -> void:
	var t := ThemeDB.get_default_theme()
	t.default_font = FONT
	t.set_font_size("font_size", "TooltipLabel", px(SECONDARY))
	t.set_color("font_color", "TooltipLabel", TEXT)
	t.set_color("font_shadow_color", "TooltipLabel", Color.TRANSPARENT)
	var tip := style(PANEL_ALT, GAP, 4)
	tip.set_border_width_all(1)
	tip.border_color = OUTLINE
	t.set_stylebox("panel", "TooltipPanel", tip)


## The visible height of the node's viewport, 720 with no viewport.
static func view_height(node: Node) -> float:
	var vp := node.get_viewport()
	return vp.get_visible_rect().size.y if vp != null else 720.0


## True when a phone's on-screen keyboard is the likely cause of a resize: a
## text field has focus (on the screen or on a sheet over it) and the width is
## the one the screen was built for, or ScreenLayout saw the window keep its
## width in pixels (a keyboard takes height, never width). A screen skips its
## rebuild then: freeing the focused field hides the keyboard, the window
## grows back, the rebuild runs again, and the screen shifts in a loop.
## Every screen that rebuilds on a resize asks this first.
static func keyboard_resize(node: Node, built_width := -1.0) -> bool:
	var vp := node.get_viewport()
	if vp == null:
		return false
	var owner := vp.gui_get_focus_owner()
	if not (owner is LineEdit or owner is TextEdit):
		return false
	if built_width >= 0.0 and absf(view_width(node) - built_width) < 1.0:
		return true
	var layout := node.get_node_or_null("/root/ScreenLayout")
	return layout != null and bool(layout.keyboard_up)


## Anchors `c` to fill its parent and returns it.
static func full_rect(c: Control) -> Control:
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	return c


## A column with `sep` between its children.
static func vbox(sep := GAP) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


## A row with `sep` between its children.
static func hbox(sep := GAP) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


## A scrolling list. Swiping the list does the real work; the scrollbar is the
## fast way down a long one, so its touch area is a finger wide (the engine's
## own rail is 8 units).
const SCROLL_RAIL := 20       # the touch area, in units
## The width of the thumb you see.
const SCROLL_THUMB := 6       # the line you see inside it
## The thumb's width under the pointer or while held.
const SCROLL_THUMB_HOT := 10  # the same line, fatter, under the pointer or held
## The thumb's shortest length, a fingertip.
const SCROLL_THUMB_MIN := 48  # never shorter than a fingertip

## Wraps `child` in a scroll that moves up and down only, with the wide thumb rail, a 12 unit
## deadzone, buttons that let a swipe reach the scroll, and a soft edge at its foot while there
## is more below. `ground` is the colour behind the page, found when it isn't given.
static func scroll(child: Control, ground := AUTO_COLOUR) -> ScrollContainer:
	var s := Page.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.follow_focus = true
	s.scroll_deadzone = 12
	style_scrollbar(s.get_v_scroll_bar())
	child.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(child)
	_let_drags_through(s)
	_ease_out(s, ground)
	return s


## A scrolling page. Its soft edge depends on where its foot stands on the screen, so it is drawn
## again when the page moves, not only when it scrolls or changes size.
##
## A page can fit at its full width and not once the bar has taken its lane, because a line wraps.
## The bar then comes and goes for ever inside one frame, and the game hangs. A page that has
## turned MOST_TURNS times in a frame keeps the lane, and stands still.
class Page extends ScrollContainer:
	const MOST_TURNS := 6
	## The frame the bar last came or went in, and how often it has in that frame.
	var _frame := -1
	var _turns := 0

	func _init() -> void:
		set_notify_transform(true)
		get_v_scroll_bar().visibility_changed.connect(_on_bar_turned)

	func _notification(what: int) -> void:
		if what == NOTIFICATION_TRANSFORM_CHANGED:
			get_v_scroll_bar().queue_redraw()

	func _on_bar_turned() -> void:
		var now := Engine.get_process_frames()
		_turns = _turns + 1 if now == _frame else 1
		_frame = now
		if _turns >= MOST_TURNS and vertical_scroll_mode == SCROLL_MODE_AUTO:
			vertical_scroll_mode = SCROLL_MODE_RESERVE


## How tall the soft edge at the foot of a page is.
const SOFT_FOOT := 36.0


## How strongly the soft edge at the foot of a page shows now, 0 to 1: full while more than its
## own height is below, thinning as the end comes into view and gone at the end, so it never sits
## on the last row (director, 2026-11-07: "the bottom row is faded by the UI effect"). A page that
## runs to the foot of the screen has none.
static func soft_foot(s: ScrollContainer) -> float:
	var bar := s.get_v_scroll_bar()
	var below := bar.max_value - bar.page - bar.value
	if below < 1.0 or s.get_global_rect().end.y > s.get_viewport_rect().size.y - Space.COLUMN:
		return 0.0
	return minf(1.0, below / SOFT_FOOT)


## How tall the soft edge at the top of a scrolled page is.
const SOFT_HEAD := 20.0


## Eases a page that goes on under the buttons below it out into its ground, so no line is sliced
## in half there, and one scrolled up under its title the same way at the top. A sheet has no soft
## top: its ground is painted lighter there. The scroll bar draws it: it is over the page and takes
## no room in it.
static func _ease_out(s: ScrollContainer, ground: Color) -> void:
	var bar := s.get_v_scroll_bar()
	bar.draw.connect(func() -> void:
		var ink := _ground_of(s) if ground == AUTO_COLOUR else ground
		if bar.value > 0.0 and ink == BG:
			var lid := Color(ink, minf(1.0, bar.value / SOFT_HEAD))
			var from := -bar.position
			bar.draw_polygon(PackedVector2Array([from, Vector2(0.0, from.y), Vector2(0.0, from.y + SOFT_HEAD), Vector2(from.x, from.y + SOFT_HEAD)]),
					PackedColorArray([lid, lid, Color(ink, 0.0), Color(ink, 0.0)]))
		var strength := soft_foot(s)
		if strength <= 0.0:
			return
		var clear := Color(ink, 0.0)
		ink.a = strength
		var left := -bar.position.x
		var foot := s.size.y - bar.position.y
		var top := foot - minf(SOFT_FOOT, s.size.y / 4.0)
		bar.draw_polygon(PackedVector2Array([Vector2(left, top), Vector2(0.0, top), Vector2(0.0, foot), Vector2(left, foot)]),
				PackedColorArray([clear, clear, ink, ink])))


## The colour behind `c`: the nearest solid panel it stands in, or the page's ground.
static func _ground_of(c: Control) -> Color:
	var n := c.get_parent()
	while n != null:
		if n is PanelContainer or n is Panel:
			var sb := (n as Control).get_theme_stylebox("panel") as StyleBoxFlat
			if sb != null and sb.draw_center and sb.bg_color.a > 0.9:
				return sb.bg_color
		n = n.get_parent()
	return BG


## A swipe that starts on a button must scroll the page, not stop at the button:
## every button inside a scrolling page lets the drag reach the page (a tap
## still presses it). Buttons are set as they arrive, so a row built later is
## covered too. (My list rows were plain buttons and swallowed the swipe.)
static func _let_drags_through(s: ScrollContainer) -> void:
	var pass_on := func(n: Node) -> void:
		if n is BaseButton and is_instance_valid(s) and s.is_ancestor_of(n) 				and (n as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_PASS
	s.tree_entered.connect(func() -> void:
		var tree := s.get_tree()
		if not tree.node_added.is_connected(pass_on):
			tree.node_added.connect(pass_on)
		_pass_buttons(s))
	s.tree_exiting.connect(func() -> void:
		var tree := s.get_tree()
		if tree != null and tree.node_added.is_connected(pass_on):
			tree.node_added.disconnect(pass_on))


## Lets every button already under `node` pass a drag on to the scroll.
static func _pass_buttons(node: Node) -> void:
	for c in node.get_children():
		if c is BaseButton and (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			(c as Control).mouse_filter = Control.MOUSE_FILTER_PASS
		_pass_buttons(c)


## Where the player is on a scrolled page, for a screen that rebuilds itself
## (a move, a resize) and puts them back. Ask this, never scroll_vertical, when
## you are about to rebuild: a page still waiting to be put back reports the
## place it was asked to hold, so a second rebuild before the first has settled
## (a browser reports its size more than once) cannot read 0 and send the
## player to the top of the page.
static func scroll_place(sc: ScrollContainer) -> int:
	if sc == null or not is_instance_valid(sc):
		return 0
	return int(sc.get_meta("scroll_place", sc.scroll_vertical))


## Put a rebuilt page back at `value` once it is laid out and tall enough,
## holding the place until then. The player's own scroll (wheel, drag, bar) ends
## the hold.
static func restore_scroll(sc: ScrollContainer, value: int) -> void:
	if sc == null or not is_instance_valid(sc):
		return
	if value <= 0:
		sc.remove_meta("scroll_place")
		return
	sc.set_meta("scroll_place", value)
	var bar := sc.get_v_scroll_bar()
	var release := func(ev: InputEvent) -> void:
		if is_instance_valid(sc) and (ev is InputEventMouseButton or ev is InputEventScreenTouch or ev is InputEventScreenDrag):
			sc.remove_meta("scroll_place")
	sc.gui_input.connect(release)
	bar.gui_input.connect(release)
	var loop := Engine.get_main_loop() as SceneTree
	var held := 0
	for i in range(90):
		if not is_instance_valid(sc) or not sc.has_meta("scroll_place"):
			return
		sc.scroll_vertical = value
		# Laid out (the bar knows its page) and at the place: hold it a few
		# frames more, as the rows above settle, then let go.
		if bar.page > 0.0 and sc.scroll_vertical >= value:
			held += 1
			if held >= 4:
				break
		else:
			held = 0
		await loop.process_frame
	if is_instance_valid(sc):
		sc.remove_meta("scroll_place")


## Every page that scrolls up and down under `root`, in order, with where the
## player is on it; give the list back to restore_places after a rebuild.
static func scroll_places(root: Node) -> Array:
	var places := []
	for sc in _vertical_scrolls(root):
		places.append(scroll_place(sc))
	return places


## Puts each scroll under `root` back at its place from scroll_places, in order.
static func restore_places(root: Node, places: Array) -> void:
	var scrolls := _vertical_scrolls(root)
	for i in range(mini(scrolls.size(), places.size())):
		restore_scroll(scrolls[i], int(places[i]))


## Every scroll under `node` that moves up and down, in tree order, skipping
## rows clear() has left hidden for a frame.
static func _vertical_scrolls(node: Node) -> Array:
	var out := []
	# clear() keeps the row under the pointer a frame longer, hidden: not a page.
	if str(node.name).begins_with("Leaving_"):
		return out
	if node is ScrollContainer and (node as ScrollContainer).vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED:
		out.append(node)
	for c in node.get_children():
		out.append_array(_vertical_scrolls(c))
	return out


## A slim thumb in a wide touch area, flat like everything else: no track, the
## thumb picks up when it is touched, and it is never too short to grab. `rail` is the
## touch area's width and `clear` the room between the thumb and its right edge.
static func style_scrollbar(bar: ScrollBar, rail := SCROLL_RAIL, clear := 0) -> void:
	# The container sets aside the bar's style width, not its custom size, so
	# the rail is reserved through the (invisible) track.
	var track := StyleBoxEmpty.new()
	track.content_margin_left = rail
	bar.add_theme_stylebox_override("scroll", track)
	bar.add_theme_stylebox_override("grabber", _thumb(Color(MUTED, 0.55), SCROLL_THUMB, rail, clear))
	bar.add_theme_stylebox_override("grabber_highlight", _thumb(Color(MUTED, 0.85), SCROLL_THUMB_HOT, rail, clear))
	bar.add_theme_stylebox_override("grabber_pressed", _thumb(TEXT, SCROLL_THUMB_HOT, rail, clear))


## The thumb's look in `colour` and `width`, `clear` of the right edge of a rail `rail` wide.
static func _thumb(colour: Color, width: int, rail: int, clear: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = colour
	sb.set_corner_radius_all(width / 2)
	# The thumb is at the right edge; the rest of the rail is touch area.
	sb.expand_margin_left = -(rail - width - clear)
	sb.expand_margin_right = -clear
	sb.content_margin_top = SCROLL_THUMB_MIN / 2.0
	sb.content_margin_bottom = SCROLL_THUMB_MIN / 2.0
	return sb


## A flat box in `bg` with `pad` inside, corners no rounder than RADIUS and a
## 1 unit border in `border` (LINE by default).
static func style(bg: Color, pad := Space.PAD, radius := RADIUS, border := AUTO_COLOUR) -> StyleBoxFlat:
	if border == AUTO_COLOUR:
		border = LINE
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(mini(radius, RADIUS))
	sb.set_content_margin_all(pad)
	sb.border_color = border
	sb.set_border_width_all(1)
	return sb


## A flat surface that groups related things: no border, small corners.
static func panel(colour := AUTO_COLOUR, pad := Space.LOOSE, radius := RADIUS) -> PanelContainer:
	if colour == AUTO_COLOUR:
		colour = PANEL
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := style(colour, pad, radius)
	sb.set_border_width_all(0)
	p.add_theme_stylebox_override("panel", sb)
	return p


## Box styles more than one screen draws, made here once so the copies can't
## drift apart (row 168, batch 4 tidy-up: nothing on screen changes).

## A list row with a rule under it; lit, it is the row under a finger.
static func line_row(lit: bool) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(1, 1, 1, 0.04) if lit else Color.TRANSPARENT
	sb.border_color = LINE
	sb.border_width_bottom = 1
	return sb


## The shade a table row takes under a pointer.
static func row_hover(alpha := 0.05, radius := 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(TEXT, alpha)
	sb.set_corner_radius_all(radius)
	return sb


## How much of a club's colour a marked row of a table carries.
const ROW_WASH := 0.26


## A see-through wash of `colour` for a marked row, over whatever the table sits on. A
## yellow over the dark is an olive, so its row is lit in the text's own off-white.
static func row_wash(colour: Color, share := ROW_WASH) -> Color:
	return Color(TEXT, share * 0.6) if is_yellow(colour) else Color(colour, share)


## Your club's row in a table: a wash of your colour across all of it.
static func mark_your_row(sb: StyleBoxFlat, code: String) -> void:
	sb.bg_color = row_wash(club_vivid(code), 0.34)


## A small tag over the ground (Replay, the Bench tab and drawer): the page's dark
## under a thin edge, the ground showing through unless it is solid.
static func ground_tag(edge: Color, solid := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = BG if solid else Color(BG, 0.92)
	sb.border_color = edge
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	return sb


## A thin rule between sections, where spacing alone is not enough.
static func rule() -> ColorRect:
	var r := ColorRect.new()
	r.color = LINE
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A section heading: sentence case, in the display cut and the heading ink, so it
## can't be taken for the words under it. With something above it in its column it
## stands clear of it (SectionLabel): the space opens the part, no rule does.
static func section(text: String) -> Label:
	var l := SectionLabel.new()
	l.text = text
	l.add_theme_font_override("font", DISPLAY)
	set_font_size(l, SECTION_HEAD)
	l.add_theme_color_override("font_color", HEAD)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	shade(l, SECTION_HEAD)
	return l


## How deep one line of section() stands, without the rule's clear space over it.
static func section_height() -> float:
	return ceilf(DISPLAY.get_height(px(SECTION_HEAD)))


## A small heading inside a section ("Calls so far"): body size, bold, heading ink.
static func subhead(text: String) -> Label:
	return lbl(text, BODY, HEAD, true)


## section()'s label. A heading that follows something in its column stands clear of it,
## so a long page breaks into parts at a glance; the first thing in a panel, a sheet or
## a column needs no room over it and gets none.
class SectionLabel extends Label:
	## The clear space over the heading, on top of its column's own gap.
	const AIR := 14.0
	var _ruled := false

	func _notification(what: int) -> void:
		if what == NOTIFICATION_ENTER_TREE:
			_ruled = _follows()
			var box := StyleBoxEmpty.new()
			box.content_margin_top = AIR if _ruled else 0.0
			add_theme_stylebox_override("normal", box)

	## Whether something stands over this heading in the column it opens.
	func _follows() -> bool:
		return follows(self)

	## Whether something stands over `at` in the column it opens. A row of tabs has a rule
	## of its own, so the first heading under one (under_tabs) needs no other.
	static func follows(at: Node) -> bool:
		var n := at
		while not n.has_meta("under_tabs"):
			var up := n.get_parent()
			if not (up is VBoxContainer or up is MarginContainer):
				return false
			if up is VBoxContainer and n.get_index() > 0:
				var over := up.get_child(n.get_index() - 1)
				return not (over is ColorRect or over is HSeparator or over.has_meta("tabs"))
			n = up
		return false


## A section heading with something said beside it ("Ruck  3 players"), on its line, the
## rule over both: a count stands next to what it counts, never at the page's far side. The
## words are the child named "Side"; a heading over a list whose right-hand column they name
## ("Honour roll    Finished") turns them to the right itself.
static func section_row(text: String, side: String, shorter := "") -> VBoxContainer:
	var v := vbox(0)
	var h := hbox(Space.COLUMN)
	var head := section(text)
	head.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(head)
	var says := PackedStringArray([side])
	if shorter != "":
		says.append(shorter)
	if side != "":
		says.append("")
	var s := fit_line(says, SECONDARY, MUTED)
	s.name = "Side"
	s.size_flags_vertical = Control.SIZE_SHRINK_END
	# Both stand on one line: the smaller type hangs less below it.
	var foot := StyleBoxEmpty.new()
	foot.content_margin_bottom = maxf(0.0, roundf(DISPLAY.get_descent(px(SECTION_HEAD)) - FONT.get_descent(px(SECONDARY))))
	s.add_theme_stylebox_override("normal", foot)
	h.add_child(s)
	_whole_first(h, head)
	var top := SectionRule.new()
	v.add_child(top)
	v.add_child(h)
	return v


## Keeps `head` whole in the row `h`: what stands at its right gives way first.
static func _whole_first(h: Control, head: Label) -> void:
	var whole := func() -> void:
		var w := head.get_theme_font("font").get_string_size(head.text, HORIZONTAL_ALIGNMENT_LEFT, -1, head.get_theme_font_size("font_size")).x
		head.custom_minimum_size.x = minf(ceilf(w) + 1.0, maxf(0.0, h.size.x))
	h.resized.connect(whole)
	head.theme_changed.connect(whole)


## The clear space over a section_row: SectionLabel's, on its own. The first thing in its
## column needs none.
class SectionRule extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if what == NOTIFICATION_ENTER_TREE:
			custom_minimum_size.y = SectionLabel.AIR if _follows() else 0.0

	func _follows() -> bool:
		var row: Node = self if get_parent() is Container else get_parent()
		while row.get_index() == 0 and row.get_parent() is HBoxContainer:
			row = row.get_parent()
		return SectionLabel.follows(row)


## Clubs whose data order is not the colour a supporter names first. The data
## lists the Bulldogs' red before their blue and Essendon's black before its
## red; every other club's first colour is the one. -1 = no hue at all
## (Collingwood: black and white), so its ink is plain TEXT. Used only to
## compute an ink for a club with none picked (a created club).
const INK_SLOT := {"WBD": 1, "ESS": 1, "COL": -1}

## Each club's two hand-picked inks on the dark page (director, 2026-10-13:
## "hand-picked, clash swap"). Both are the club's real guernsey colours,
## lifted along their own hue just far enough to read as text (4.5:1 on the
## page and on a panel); nothing is computed. The first is the colour a
## supporter names (Brisbane's gold, Melbourne's red, Hawthorn's brown), the
## second another real colour of the guernsey, shown by the away side when the
## two first inks look alike (a clash guernsey): see club_ink_pair. Where the
## guernsey has no second colour that reads, the second is plain white
## (Collingwood is white either way: no hue at all).
const CLUB_INKS := {
	"ADE": ["#FFC83A", "#F0455C"],  # gold, then red (director 2026-10-14: "why is there no yellow for the crows?"); a gold 14 from West Coast's
	"BRL": ["#F7CE8A", "#4D90E0"],  # gold, then blue
	"CAR": ["#6B7CF2", "#F1EEE6"],  # navy lifted to blue, then white
	"CANB": ["#4FA0F0", "#AA8B5C"],  # ocean blue lifted, then bronze lifted
	"COL": ["#F1EEE6", "#F1EEE6"],  # black and white: plain text
	"ESS": ["#F6646E", "#F1EEE6"],  # red, a shade lighter than the pick (#EE5A66), which lifted to read on a card came within 8 of Melbourne's; then white
	"FRE": ["#B48AF0", "#F1EEE6"],  # purple, then white
	"GCS": ["#FF6A3D", "#FFDD00"],  # red, then gold
	"GEE": ["#98C4F0", "#F1EEE6"],  # navy lifted to sky, then white
	"GWS": ["#F47920", "#C9C9C4"],  # orange, then silver
	"HAW": ["#C08A55", "#FBBF15"],  # brown, then gold
	"MEL": ["#F03C4A", "#6C93E6"],  # red, then navy lifted to blue
	"NTH": ["#3F82F5", "#C4D1E5"],  # royal blue, then pale blue
	"PAD": ["#14B4D6", "#C0C0C0"],  # teal, then silver
	"RIC": ["#FFE12E", "#F1EEE6"],  # yellow, then white
	"STK": ["#F5427A", "#F1EEE6"],  # red, then white
	"SYD": ["#F04A3C", "#F1EEE6"],  # red, then white
	"TAS": ["#49B068", "#E8D44D"],  # green (a shade darker, so it is never read as GOOD: INK_CLASH), then yellow
	"WBD": ["#5A8FE8", "#F0455C"],  # blue, then red
	"WCE": ["#F2A900", "#6B9AF5"],  # gold, then blue lifted
}

## Two inks this far apart (CIE76, in Lab) are "alike" and the away side takes
## its second. 25 is a clear difference at a glance on a phone, two names side
## by side; 8 is the least any two clubs' first inks differ on their own.
const INK_CLASH := 25.0


## The club's primary identity colour as text on `surface` (a card by default, so it
## reads there, on a panel and on the page): the first of its two
## hand-picked inks (CLUB_INKS). A single-club screen shows this one; a screen
## with two sides uses club_ink_pair. A created club has
## no picked ink: its colour is lifted (or deepened) along its own hue only as
## far as it takes to read at 4.5:1. A name or a bar that is the club's; never
## body text and never a rating (those stay TEXT, not GOOD/BAD).
static func club_ink(code: String, surface := AUTO_COLOUR) -> Color:
	return _ink(code, 0, surface)


## The club's second hand-picked ink (its clash guernsey), same rules.
static func club_ink_second(code: String, surface := AUTO_COLOUR) -> Color:
	return _ink(code, 1, surface)


## `colour` along its own hue, lightened (or darkened on a light ground) only
## as far as it takes to read at 4.5:1. A colour with no hue (black, white)
## stays a grey: no hue is invented for it.
static func readable_ink(colour: Color, surface := AUTO_COLOUR) -> Color:
	if surface == AUTO_COLOUR:
		surface = PANEL
	var dark_ground := _relative_luminance(surface) < 0.4
	var grey := colour.s < 0.25
	var sat := 0.0 if grey else colour.s
	var val := colour.v
	for i in 24:
		var cand := Color.from_hsv(colour.h, sat, val)
		if contrast(cand, surface) >= 4.5:
			return cand
		if dark_ground:
			val = minf(1.0, val + 0.05)
			if not grey:
				sat = maxf(0.6, sat - 0.02)
		else:
			val = maxf(0.0, val - 0.05)
	return TEXT


## The club-tinted surfaces text sits on, each a base colour with this share of
## a club's colour mixed in (row 109, director 6.Q18: club ink reaches 4.5:1 on
## them). "story": the news lead panel; "card": a card in its colour;
## "row": one row of a list, lighter, so a page of them stays calm;
## "sheet": the top of a sheet's wash (modal_box), its strongest point.
const TINT_SHARE := {"story": 0.22, "card": 0.18, "row": 0.09, "sheet": 0.30}


## The colour of a club-tinted surface of `kind` (TINT_SHARE) in `tint`. Text
## in a club's colour on it takes club_ink(code, tinted(kind, tint)). A yellow
## mixed into the dark turns olive on black and khaki on navy, so it lifts the
## surface in the surface's own hue instead (Richmond, West Coast; 23 Dec 2026):
## the club's yellow stays pure in the edge and the words.
static func tinted(kind: String, tint: Color) -> Color:
	var base := PANEL_ALT if kind in ["card", "row"] else PANEL
	var share := float(TINT_SHARE[kind])
	if is_yellow(tint):
		return Color.from_ok_hsl(base.ok_hsl_h, base.ok_hsl_s, minf(1.0, base.ok_hsl_l + share * YELLOW_LIFT))
	return base.lerp(Color(tint, 1.0), share)


## How far a yellow lifts a surface (tinted), a share of the tint in OKHSL lightness.
const YELLOW_LIFT := 0.35


## True for a gold or a yellow: a colour with no dark shade of its own, only olive.
static func is_yellow(c: Color) -> bool:
	return c.s > 0.4 and c.h > 0.10 and c.h < 0.19


## `colour` unchanged when it reads at 4.5:1 on `surface`; else brightened along
## its own hue to full value, then paled toward white a step at a time, and
## the first step that reads is kept (a blue stays a blue, only lighter).
static func _lift_on(colour: Color, surface: Color) -> Color:
	if contrast(colour, surface) >= 4.5:
		return colour
	var h := colour.h
	var sat := colour.s
	var val := colour.v
	for i in 80:
		if val < 1.0:
			val = minf(1.0, val + 0.04)
		else:
			sat = maxf(0.0, sat - 0.02)
		var cand := Color.from_hsv(h, sat, val)
		if contrast(cand, surface) >= 4.5:
			return cand
	return TEXT


## A club's readable ink on `surface` (a card by default): its hand-picked ink
## from CLUB_INKS lifted until it reads; else its colour in INK_SLOT's slot (the
## other slot when `which` is 1), lightened on a dark surface or darkened on a
## light one until it reads at 4.5:1. TEXT when none does.
static func _ink(code: String, which: int, surface) -> Color:
	if CLUB_INKS.has(code):
		var picked := Color(str((CLUB_INKS[code] as Array)[which]))
		# On a club-tinted surface the hand-picked ink is lifted along its own
		# hue only as far as it takes to read there. With no surface named it
		# reads on a card, the lightest face most words stand on: lifted for a
		# panel only, Carlton's blue on its own cards was 3.9:1.
		if surface == AUTO_COLOUR:
			surface = PANEL_ALT
		return _lift_on(picked, surface)
	if surface == AUTO_COLOUR:
		surface = PANEL_ALT
	var slot := int(INK_SLOT.get(code, 0))
	if which == 1:
		slot = 1 if slot == 0 else 0
	if slot < 0:
		return TEXT
	var cols: Array = GameDB.club_colours(code)
	var pick: Color = cols[slot]
	if pick.s < 0.25:
		# A custom club whose colour is black or white: its most saturated.
		pick = Color(0, 0, 0, 0)
		var best_s := 0.25
		for c in cols:
			var col: Color = c
			if col.s > best_s:
				best_s = col.s
				pick = col
		if pick.a == 0.0:
			return TEXT
	var dark_ground := _relative_luminance(surface) < 0.4
	var h := pick.h
	var sat := pick.s
	var val := pick.v
	for i in 24:
		var cand := Color.from_hsv(h, sat, val)
		if contrast(cand, surface) >= 4.5:
			return cand
		if dark_ground:
			val = minf(1.0, val + 0.05)
			sat = maxf(0.6, sat - 0.02)
		else:
			val = maxf(0.0, val - 0.05)
	return TEXT


## CIE76 colour distance, in Lab: the perceptual gap between two colours.
static func colour_distance(a: Color, b: Color) -> float:
	return _lab(a).distance_to(_lab(b))


## A colour in CIE Lab.
static func _lab(c: Color) -> Vector3:
	var r := _lin(c.r)
	var g := _lin(c.g)
	var b := _lin(c.b)
	var x := (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
	var y := 0.2126 * r + 0.7152 * g + 0.0722 * b
	var z := (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883
	var fx := _lab_f(x)
	var fy := _lab_f(y)
	var fz := _lab_f(z)
	return Vector3(116.0 * fy - 16.0, 500.0 * (fx - fy), 200.0 * (fy - fz))


## A colour channel made linear.
static func _lin(v: float) -> float:
	return v / 12.92 if v <= 0.04045 else pow((v + 0.055) / 1.055, 2.4)


## The Lab curve applied to one value.
static func _lab_f(t: float) -> float:
	return pow(t, 1.0 / 3.0) if t > 0.008856 else 7.787 * t + 16.0 / 116.0


## The two inks for a screen where both clubs appear (director, 2026-10-13: a
## clash swap). The home side keeps its first ink; the away side keeps its first
## too unless that looks like the home's (INK_CLASH), when it shows its second,
## like an away guernsey. If the second is no better, the farther of the two.
static func club_ink_pair(home: String, away: String) -> Array:
	var h := club_ink(home)
	var a := club_ink(away)
	if colour_distance(h, a) < INK_CLASH:
		var a2 := club_ink_second(away)
		if colour_distance(h, a2) > colour_distance(h, a):
			a = a2
	return [h, a]


## A name in the club's colour is for colours that are not red: a red name
## beside the red action button reads as a warning (director, 2026-10-13: "red
## bar and crest, name in white"). Red clubs carry the red in the bar and the
## crest only; their name is plain bold TEXT.
static func club_name_colour(ink: Color) -> Color:
	var deg := ink.h * 360.0
	if ink.s > 0.45 and (deg <= 18.0 or deg >= 335.0):
		return TEXT
	return ink


## A section's own club, at a glance (director 2026-10-13, for every screen with
## two sides or a club's section): the club's guernsey and its name in bold,
## in the club's readable colour (white for a red club, whose red is in the bar
## and guernsey), with `right` (a column heading, say) at the end. Pass `ink`
## from club_ink_pair on a screen with two sides. The heading row only; pair it
## with club_section_body for the bar.
static func club_heading(code: String, right: Control = null, fs := NAME, marker := 22.0, ink := Color(0, 0, 0, 0), plain_name := false, show_name := true) -> HBoxContainer:
	if ink.a == 0.0:
		ink = club_ink(code)
	var h := hbox(Space.CLOSE)
	h.add_child(club_marker(code, marker))
	if show_name:
		# plain_name: white text, the club's colour kept for the bar and the
		# crest (a vote list, where a tinted name could pass for a button).
		var n := ellipsis(GameDB.club_name(code), fs, TEXT if plain_name else club_name_colour(ink), true)
		n.name = "ClubName"
		h.add_child(n)
	if right != null:
		h.add_child(right)
	return h


## `content` on a face tinted in the club's ink (the same `ink` as its heading), so a
## club's section reads as that club's down its whole length. `pad` is its clear space.
static func club_section_body(code: String, content: Control, ink := Color(0, 0, 0, 0), pad := Space.ROOM) -> PanelContainer:
	var wrap := card(club_ink(code) if ink.a == 0.0 else ink, pad)
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_child(content)
	return wrap


## A figure sits next to the name it belongs to (director, 2026-10-14: "having all
## this space between divorces the number from the source and harms readability").
## In a row of `name` then `fig`, the name takes a column `name_w` wide (it ellipsises
## beyond that) instead of stretching, and the figure starts right after it.
static func near_figure(name_label: Label, fig: Label, name_w := 200.0, fig_w := 0.0) -> void:
	name_label.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	name_label.custom_minimum_size.x = name_w
	fig.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if fig_w > 0.0:
		fig.custom_minimum_size.x = fig_w


## `content` held to a readable width, centred, on a wide screen; the whole width
## on a phone. The column follows its own width, so a window resize needs no rebuild.
static func reading_column(content: Control, max_w := 900.0) -> MarginContainer:
	var m := MarginContainer.new()
	m.name = "ReadingColumn"
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(content)
	m.resized.connect(func():
		var side := int(maxf(0.0, (m.size.x - max_w) * 0.5))
		m.add_theme_constant_override("margin_left", side)
		m.add_theme_constant_override("margin_right", side))
	return m


## Emphasis roles: weight and size before colour. A person's or thing's name
## leading a row is bold TEXT (NAME); what is said about him sits under it in
## full TEXT at SECONDARY, never grey, so no line is overlooked.
static func emphasis(text: String, fs := NAME) -> Label:
	return ellipsis(text, fs, TEXT, true)


## The line under a name: full TEXT at `fs`, cut with an ellipsis.
static func detail(text: String, fs := SECONDARY) -> Label:
	return ellipsis(text, fs, TEXT)


## An empty control `px` tall.
static func spacer(px := Space.CLOSE) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, px)
	return c


## Remove immediately from layout; freeing at frame end avoids deleting the
## button currently emitting pressed. No duplicate rows during a refresh.
static func clear(container: Node) -> void:
	# A tap that rebuilds the list it sits in (drafting a player, say) must still
	# reach the ScrollContainer around the list. Taking the tapped row out of the
	# tree mid-tap ends the event there: the scroll never hears the release,
	# stays mid-drag, and every later mouse move drags the list back to where
	# the tap began. So the row under the pointer leaves at the end of the
	# frame instead, renamed so its replacement can take its name.
	# It is hidden after the tap too, not during it: hiding the button that is
	# still holding the press sends it a second release, so its `pressed` ran
	# again inside the first (bug bash 2026-11-25, M-3: Auto-pick then a tap on
	# a spot raised engine errors and could lose the oval).
	var under: Control = null
	if container.is_inside_tree():
		under = container.get_viewport().gui_get_hovered_control()
	for child in container.get_children():
		_drop(child, under)


## One child out of its container, as clear() takes them all: a screen that
## changes one card in place (Team selection) drops only that card.
static func drop(child: Node) -> void:
	var under: Control = null
	if child.is_inside_tree():
		under = child.get_viewport().gui_get_hovered_control()
	_drop(child, under)


## Takes `child` out of its container and frees it. The one under the pointer
## (`under`) is renamed, hidden at the end of the frame and freed instead.
static func _drop(child: Node, under: Control) -> void:
	if under != null and child is CanvasItem and (child == under or child.is_ancestor_of(under)):
		child.name = "Leaving_%d" % child.get_instance_id()
		(child as CanvasItem).hide.call_deferred()
		child.queue_free()
		return
	if child.get_parent() != null:
		child.get_parent().remove_child(child)
	child.queue_free()


## The air between two lines of a paragraph, the same whether it is one colour (a Label's own
## default) or has names in their clubs' ink (NameInk).
const LINE_AIR := 3


## A wrapping label in `color` (TEXT by default), bold or regular, at the text size.
static func lbl(text: String, fs := 16, color := AUTO_COLOUR, bold := false) -> Label:
	if color == AUTO_COLOUR:
		color = TEXT
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", BOLD if bold else FONT)
	set_font_size(l, fs)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## A player's or club's name leading a row: it never truncates. It wraps to a
## second line before anything else in the row gives way, and only a name that
## needs a third line is cut (none does at 360 wide; the career_ui suite checks).
static func name_label(text: String, fs := NAME, color := AUTO_COLOUR, bold := true) -> Label:
	var l := lbl(text, fs, color, bold)
	l.name = "Name"
	l.max_lines_visible = 2
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.tooltip_text = text
	return l


## Unwrapped metadata in horizontal rows must keep its intrinsic width.
## A wrapped label's minimum width is only one pixel, which can otherwise
## turn a cap value or club name into a column of single letters.
static func line(text: String, fs := 16, color := AUTO_COLOUR, bold := false) -> Label:
	if color == AUTO_COLOUR:
		color = TEXT
	var l := lbl(text, fs, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	return l


## A one-line label that fills its row and ends in an ellipsis when cut; the
## full text shows on hover.
static func ellipsis(text: String, fs := 16, color := AUTO_COLOUR, bold := false) -> Label:
	if color == AUTO_COLOUR:
		color = TEXT
	var l := lbl(text, fs, color, bold)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.tooltip_text = text
	return l


## A one-line label that says the longest of its `choices` (longest first) that fits
## the room it is given, so a line is shortened on purpose and never cut mid-word; only
## when even the shortest does not fit does that one end in "…".
class FitLine extends Label:
	## The least its type is set at, as a share of its own size.
	const LEAST := 0.8
	## What it may say, longest first.
	var choices := PackedStringArray()
	## Its own type size, and the smaller one it is set at now (0: none).
	var _full := 0
	var _small := 0

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED:
			_choose()

	## Takes the longest choice that fits. Where even the shortest is a little too long,
	## its type is set smaller, to LEAST of its size and never under FINE.
	func _choose() -> void:
		if choices.is_empty():
			return
		if size.x <= 1.0:
			# No room at all beside its neighbours: nothing, where nothing is a choice.
			if choices[-1] == "" and get_parent_control() != null and get_parent_control().size.x > 1.0 and text != "":
				text = ""
			return
		var now := get_theme_font_size("font_size")
		if now != _small:
			_full = now
		var fs := _full
		var at := -1
		# A Label trims to whole pixels.
		var room := floorf(size.x)
		for i in choices.size():
			if _wide(choices[i]) <= room:
				at = i
				break
		var said := choices[at]
		if at == -1:
			var least := maxi(ceili(_full * LEAST), mini(_full, UiKit.FINE))
			fs = clampi(floori(_full * room / maxf(1.0, _wide(said))), least, _full)
			# Letters are not in exact proportion at every size: down until the words fit.
			while fs > least and _wide(said, fs) > room:
				fs -= 1
		_small = fs if fs != _full else 0
		if fs != now:
			UiKit.set_font_size(self, fs, "font_size", true)
		if text != said:
			text = said

	## How wide these words are at type size `fs`; 0, its own.
	func _wide(words: String, fs := 0) -> float:
		return get_theme_font("font").get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, fs if fs > 0 else _full).x


## A FitLine of `choices`, longest first; the longest is its tooltip.
static func fit_line(choices: PackedStringArray, fs := BODY, color := AUTO_COLOUR, bold := false) -> FitLine:
	var l := FitLine.new()
	l.choices = choices
	l.text = choices[0]
	l.tooltip_text = choices[0]
	l.add_theme_font_override("font", BOLD if bold else FONT)
	set_font_size(l, fs)
	l.add_theme_color_override("font_color", TEXT if color == AUTO_COLOUR else color)
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A person's name on one line, whole where it fits, else "A. Brayshaw", else "Brayshaw".
static func person_line(full: String, fs := NAME, color := AUTO_COLOUR, bold := true) -> FitLine:
	return fit_line(name_forms(full), fs, color, bold)


## The ways a person's name may be shortened, longest first: a surname is never cut.
static func name_forms(full: String) -> PackedStringArray:
	var forms := PackedStringArray([full])
	var bits := full.split(" ", false)
	if bits.size() > 1:
		var surname := " ".join(bits.slice(1))
		forms.append("%s. %s" % [bits[0].left(1), surname])
		forms.append(surname)
	return forms


## A run of facts on one line ("Ruck · 25 · 199 cm"): where they don't all fit the last
## ones go, whole, so the most important come first.
static func facts_line(bits: PackedStringArray, fs := SECONDARY, color := AUTO_COLOUR) -> FitLine:
	var choices := PackedStringArray()
	for n in range(bits.size(), 0, -1):
		choices.append(" · ".join(bits.slice(0, n)))
	return fit_line(choices if not choices.is_empty() else PackedStringArray([""]), fs, color)


## A sheet's title: what this board over the page is, or whose it is.
const SHEET_TITLE := 26


## A sheet's title, first in its body.
static func sheet_title(text: String) -> Label:
	return heading(text, SHEET_TITLE)


## A person's name as the title of his own sheet, in `ink` (TEXT by default): the
## display cut at a sheet title's size, so whose sheet it is leads everything in it.
static func person_title(text: String, ink := AUTO_COLOUR) -> Label:
	var l := heading(text, SHEET_TITLE)
	l.add_theme_color_override("font_color", TEXT if ink == AUTO_COLOUR else ink)
	return l


## The largest a heading is set.
const HEADING_MAX := 34


## A heading in the display face and the heading colour, with its drop shade,
## no larger than HEADING_MAX.
static func heading(text: String, fs := H1) -> Label:
	var l := lbl(text, mini(fs, HEADING_MAX), HEAD, true)
	l.add_theme_font_override("font", DISPLAY)
	shade(l, mini(fs, HEADING_MAX))
	return l


## A centred heading at the largest size.
static func title(text: String) -> Label:
	var l := heading(text, HEADING_MAX)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Big numbers - a score, a rating - in the scoreboard face.
static func figure(text: String, fs := 30, color := AUTO_COLOUR) -> Label:
	if color == AUTO_COLOUR:
		color = TEXT
	var l := line(text, fs, color)
	l.add_theme_font_override("font", DISPLAY)
	shade(l, fs)
	return l


## The one number a row or a header is about (a rating, a place on the ladder, a
## score), painted on a dark plate like a number hung on a ground's scoreboard, with
## what it is under it: the eye finds the figure before it reads the row. `lit` turns
## the plate to paint (dark figure on cream) for the few numbers that stand above the
## rest (lit_rating). The figure is the child named "Value", the word under it
## "Caption". set_plate changes one in place.
static func plate(value: String, caption := "", lit := false, fs := NUMBER, ink := AUTO_COLOUR) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = "Plate"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.custom_minimum_size.x = px(PLATE_W)
	var v := vbox(Space.TUCK)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var f := figure(value, fs)
	f.name = "Value"
	f.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(f)
	if caption != "":
		var c := line(caption, FINE, MUTED)
		c.name = "Caption"
		c.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(c)
	p.add_child(v)
	set_plate(p, value, lit, ink)
	return p


## The narrowest a plate is, so a column of them lines up.
const PLATE_W := 48


## Changes a plate's figure, whether it is lit, and the figure's ink (TEXT by default).
static func set_plate(p: PanelContainer, value: String, lit := false, ink := AUTO_COLOUR) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = TEXT if lit else INK
	sb.set_corner_radius_all(4)
	sb.content_margin_left = Space.CLOSE
	sb.content_margin_right = Space.CLOSE
	sb.content_margin_top = Space.THIN
	sb.content_margin_bottom = Space.TIGHT
	p.add_theme_stylebox_override("panel", sb)
	var f := p.find_child("Value", true, false) as Label
	f.text = value
	f.add_theme_color_override("font_color", _LABEL_DARK if lit else (TEXT if ink == AUTO_COLOUR else ink))
	f.add_theme_color_override("font_shadow_color", Color.TRANSPARENT if lit else Color(0, 0, 0, 0.8))
	var c := p.find_child("Caption", true, false) as Label
	if c != null:
		c.add_theme_color_override("font_color", Color("4a463d") if lit else MUTED)


## The rating from which a player's plate is lit: the best handful in the league.
const LIT_RATING := 90


## Whether `rating` is one of the few that light their plate.
static func lit_rating(rating: float) -> bool:
	return rating >= float(LIT_RATING)


## How full something is (0 to 1), as a bar in a dark track: a cap, a rating, his
## legs. `ink` is TEXT unless it is a club's or a state's. `mark`, from 0 to 1, stands a
## line in the track: the pass mark, the cap.
static func meter(share: float, ink := AUTO_COLOUR, h := 8.0, mark := -1.0) -> Control:
	var c := Meter.new()
	c.share = clampf(share, 0.0, 1.0)
	c.mark = mark
	c.ink = TEXT if ink == AUTO_COLOUR else ink
	c.custom_minimum_size = Vector2(24, h)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## meter()'s bar.
class Meter extends Control:
	## How full it is, 0 to 1.
	var share := 0.0:
		set(v):
			share = v
			queue_redraw()
	## The fill's colour.
	var ink := Color.WHITE:
		set(v):
			ink = v
			queue_redraw()

	## Where a line stands across the track, 0 to 1 (under 0 is none).
	var mark := -1.0:
		set(v):
			mark = v
			queue_redraw()

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), UiKit.INK)
		if share > 0.0:
			draw_rect(Rect2(0, 0, maxf(2.0, size.x * share), size.y), ink)
		if mark >= 0.0:
			var x := roundf((size.x - 2.0) * mark)
			draw_rect(Rect2(x - 1.0, -3.0, 4.0, size.y + 6.0), UiKit.INK)
			draw_rect(Rect2(x, -3.0, 2.0, size.y + 6.0), UiKit.TEXT)


## A card: one thing in a list (a player, an offer), a step up from what it sits on,
## its whole face tinted with `edge` (your club's ink by default; plain when
## transparent). No strip down its side: the face says whose it is.
static func card(edge := AUTO_COLOUR, pad := Space.ROOM) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", card_box(edge, pad))
	return p


## card()'s box, for a button or a row that wears it.
static func card_box(edge := AUTO_COLOUR, pad := Space.ROOM, bg := AUTO_COLOUR) -> StyleBoxFlat:
	if edge == AUTO_COLOUR:
		edge = label_ink()
	var plain := bg == AUTO_COLOUR or bg == PANEL_ALT
	var face := tinted("card", edge) if plain and edge.a > 0.0 else (PANEL_ALT if plain else bg)
	var sb := style(face, pad, RADIUS)
	sb.set_border_width_all(0)
	return sb


## The mark at the end of a row that opens something.
static func chevron(ink := AUTO_COLOUR) -> Label:
	var l := line("›", NUMBER, MUTED if ink == AUTO_COLOUR else ink, true)
	l.name = "Chevron"
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Motion (director, 2026-10-08: big type and motion). Short and quiet: a
## headline fades up, a number counts to itself, a screen eases in. Never in
## a headless run (tests and tools), so what a check reads is final at once,
## and never with Reduced motion on (Settings): the one switch for every
## moving thing, the goal shake included.
static func motion_on() -> bool:
	return (DisplayServer.get_name() != "headless" or Feel.test_motion) and not Feel.reduced


## The motion tokens (menu juice, 2026-11-04): every duration, ease and stagger
## in one place, so a screen's timing is a choice from this list, never a
## literal. Routine UI stays under 0.4 s; only a milestone runs longer.
class Motion:
	const DUR_FAST := 0.18       ## exits, sheet rise, the screen fade
	const DUR_BASE := 0.32       ## entrances, reveal
	const DUR_COUNT := 0.7       ## count_up
	const DUR_HERO := 0.5        ## land
	const DUR_BAR := 0.45        ## fill_bar
	const DUR_MILESTONE := 0.9   ## the premiership and award reveals only (not built yet)
	const RISE := 6.0            ## px a sheet rises as it comes in
	const STAGGER := 0.04        ## s per row
	const LAND_FROM := 1.22      ## the one overshoot: Verdict, the cup
	const DUR_LAND_FADE := 0.12  ## land(hidden): the fade up as it lands
	## How long a pressed button takes to shrink.
	const PRESS_IN := 0.05
	## How long it stays shrunk.
	const PRESS_HOLD := 0.08
	## How long it takes to spring back.
	const PRESS_OUT := 0.12
	## How far it shrinks.
	const PRESS_SCALE := 0.96
	## Ease in: entering, player-triggered. Settle: counts and bars. Out:
	## leaving. Pulse: attention. Stamp: land only. Never linear.
	const TRANS_IN := Tween.TRANS_CUBIC
	## The ease that goes with TRANS_IN.
	const EASE_IN := Tween.EASE_OUT
	## The curve for counts and bars.
	const TRANS_SETTLE := Tween.TRANS_QUART
	## The ease that goes with TRANS_SETTLE.
	const EASE_SETTLE := Tween.EASE_OUT
	## The curve for leaving.
	const TRANS_OUT := Tween.TRANS_CUBIC
	## The ease that goes with TRANS_OUT.
	const EASE_OUT := Tween.EASE_IN
	## The curve for drawing attention.
	const TRANS_PULSE := Tween.TRANS_SINE
	## The curve for land, with its overshoot.
	const TRANS_STAMP := Tween.TRANS_BACK
	## The ease that goes with TRANS_STAMP.
	const EASE_STAMP := Tween.EASE_OUT


## One running tween per node and kind ("mod": modulate, "scale", "text"): a
## second call stops the first, so two never fight over a property.
static func _own(c: Node, kind: String) -> Tween:
	var key := "_motion_" + kind
	if c.has_meta(key):
		var old: Variant = c.get_meta(key)
		if old is Tween and (old as Tween).is_valid():
			(old as Tween).kill()
	var tw := c.create_tween()
	c.set_meta(key, tw)
	return tw


## Fade `c` up from nothing, `delay` seconds after it is shown.
static func reveal(c: Control, delay := 0.0) -> void:
	if not motion_on() or c == null:
		return
	c.modulate = Color(1, 1, 1, 0.0)
	var run := func() -> void:
		if not is_instance_valid(c):
			return
		Feel.moved.append("reveal")
		var tw := _own(c, "mod")
		if delay > 0.0:
			tw.tween_interval(delay)
		tw.tween_property(c, "modulate:a", 1.0, Motion.DUR_BASE) \
				.set_trans(Motion.TRANS_IN).set_ease(Motion.EASE_IN)
	var start := func() -> void:
		_in_view(c, run)
	if c.is_inside_tree():
		start.call()
	else:
		c.tree_entered.connect(start, CONNECT_ONE_SHOT)


## Count `l` up to `to` (its text set by `say` for each value on the way),
## ending exactly on the real figure.
static func count_up(l: Label, to: int, say: Callable, dur := Motion.DUR_COUNT, from := 0) -> void:
	l.text = str(say.call(to))
	if not motion_on() or to == from:
		return
	var run := func() -> void:
		if not is_instance_valid(l):
			return
		Feel.moved.append("count_up")
		var tw := _own(l, "text")
		tw.tween_method(func(v: float): l.text = str(say.call(roundi(v))), float(from), float(to), dur) \
				.set_trans(Motion.TRANS_SETTLE).set_ease(Motion.EASE_SETTLE)
		# A second call that stops this one still leaves the true figure first.
		tw.tween_callback(func(): l.text = str(say.call(to)))
	var start := func() -> void:
		# Under the dots it waits, showing the figure it will count from.
		if _in_view(l, run):
			l.text = str(say.call(from))
	if l.is_inside_tree():
		start.call()
	else:
		l.tree_entered.connect(start, CONNECT_ONE_SHOT)


## Run `f` once `c` is in full view: at once, or, while the dots between
## screens (ScreenTransition) are up, as soon as they have gone, so a count or
## a fade on an arriving screen plays where it is seen, not under the dots.
## True when it waits.
static func _in_view(c: Node, f: Callable) -> bool:
	var wipe: Node = c.get_tree().root.get_node_or_null("ScreenTransition") if c.is_inside_tree() else null
	if wipe == null or not bool(wipe.call("covering")):
		f.call()
		return false
	# Held weakly: a screen replaced under the dots is freed before they go,
	# and a lambda holding it would log an error when called.
	var ref: WeakRef = weakref(c)
	var go := func() -> void:
		if ref.get_ref() != null:
			f.call()
	wipe.connect("cleared", go, CONNECT_ONE_SHOT)
	return true


## A big moment lands (director, 2026-10-11: result, draft pick, ladder,
## premiership): `c` drops into place with weight, the sting sounds and a
## phone gives one firm buzz, `delay` seconds after it is shown. Then it
## stops. Without motion only the sound and the buzz come. `sound` false for
## a second thing landing on the same moment. `hidden`: `c` is invisible from
## this call until its beat and fades up as it lands, so it never sits on screen
## at rest and then pops (the full-time verdict, director 2026-11-25). Without it
## (the hub's result sheet, whose text is solid from frame 0) only scale moves.
static func land(c: Control, delay := 0.0, sound := true, hidden := false) -> void:
	if c == null:
		return
	var hid := hidden and motion_on()
	if hid:
		c.modulate.a = 0.0
	var hit := func() -> void:
		if sound:
			Feel.press("land")
		if not is_instance_valid(c):
			return
		if not motion_on():
			if hid:
				c.modulate.a = 1.0
			return
		# The pivot reads the size, so it waits for the first layout. A wrapping
		# label waits in its container at 1 px wide, not 0.
		if c.size.x <= 1.0 and c.is_inside_tree():
			await c.get_tree().process_frame
			if not is_instance_valid(c):
				return
			if not motion_on():
				if hid:
					c.modulate.a = 1.0
				return
		Feel.moved.append("land")
		c.pivot_offset = _pivot(c)
		c.scale = Vector2(Motion.LAND_FROM, Motion.LAND_FROM)
		_own(c, "scale").tween_property(c, "scale", Vector2.ONE, Motion.DUR_HERO) \
				.set_trans(Motion.TRANS_STAMP).set_ease(Motion.EASE_STAMP)
		if hid:
			_own(c, "mod").tween_property(c, "modulate:a", 1.0, Motion.DUR_LAND_FADE) \
					.set_trans(Motion.TRANS_IN).set_ease(Motion.EASE_IN)
	_after(c, delay if motion_on() else 0.0, hit)


## Something that genuinely needs the coach (a call the match broke, a
## question still unanswered) brightens twice, gently, and then holds still.
## Never decoration, never a loop.
static func attention(c: CanvasItem, delay := 0.45) -> void:
	if c == null or not motion_on():
		return
	_after(c, delay, func() -> void:
		if not is_instance_valid(c):
			return
		Feel.moved.append("attention")
		var tw := _own(c, "mod")
		for i in range(2):
			tw.tween_property(c, "modulate", Color(1.55, 1.55, 1.55), 0.32).set_trans(Motion.TRANS_PULSE)
			tw.tween_property(c, "modulate", Color.WHITE, 0.55).set_trans(Motion.TRANS_PULSE))


## A sheet comes in (menu juice, 2026-11-04; director: no fade): the cover and
## the panel are solid from frame 0, so the screen behind never shows through,
## and the panel rises RISE px over DUR_FAST on the plain-Control wrapper
## modal_box builds (`box["rise"]`; a Container would put it straight back). No
## scale, no alpha and no slide from the side. Its buttons work from frame 0:
## every node here lets a touch through to them.
static func sheet_in(box: Dictionary) -> void:
	var overlay: Control = box.get("overlay")
	if not motion_on() or overlay == null:
		return
	var rise: Control = box.get("rise")
	if rise == null:
		return
	rise.position.y = Motion.RISE
	_after(overlay, 0.0, func() -> void:
		if not is_instance_valid(overlay):
			return
		Feel.moved.append("sheet_in")
		if is_instance_valid(rise):
			_own(rise, "pos").tween_property(rise, "position:y", 0.0, Motion.DUR_FAST) \
					.set_trans(Motion.TRANS_IN).set_ease(Motion.EASE_IN))


## A bar fills (menu juice, 2026-11-04): `fill` is the bar's coloured part,
## anchored left, its width the anchor_right. It runs from `from` to `to` (both
## 0..1) over DUR_BAR and ends on `to`; without motion it is there at once.
static func fill_bar(fill: Control, from: float, to: float) -> void:
	if fill == null:
		return
	fill.anchor_right = clampf(to, 0.0, 1.0)
	if not motion_on() or is_equal_approx(from, to):
		return
	fill.anchor_right = clampf(from, 0.0, 1.0)
	var run := func() -> void:
		if not is_instance_valid(fill):
			return
		Feel.moved.append("fill_bar")
		_own(fill, "bar").tween_property(fill, "anchor_right", clampf(to, 0.0, 1.0), Motion.DUR_BAR) \
				.set_trans(Motion.TRANS_SETTLE).set_ease(Motion.EASE_SETTLE)
	# Where it is seen: after the dots between screens, as count_up waits.
	_after(fill, 0.0, func() -> void: _in_view(fill, run))


## Living backgrounds (director, 2026-10-11): `apply(t)` is called with t going
## 0 -> 1 over `secs` (eased out), then never again. One continuous tween read
## from the clock every frame, so it is smooth at any frame rate (the director,
## 2026-10-13: "this light is jittery": it used to step six times a second from a
## Timer, which showed as jumps). A slow settle on arrival, not a loop: the
## screen draws nothing once it's still (low_processor_mode). Without motion it
## is called once with 1. `hz` is no longer used.
static func drift(n: CanvasItem, apply: Callable, secs := 12.0, _hz := 6.0) -> void:
	if not motion_on():
		apply.call(1.0)
		return
	apply.call(0.0)
	_after(n, 0.0, func() -> void:
		if not is_instance_valid(n):
			return
		Feel.moved.append("drift")
		var holder := Node.new()
		holder.name = "Drift"
		n.add_child(holder)
		var tw := holder.create_tween()
		tw.tween_method(func(e: float) -> void: apply.call(drift_at(e, secs)), 0.0, secs, secs)
		tw.finished.connect(holder.queue_free))


## The eased-out position of a drift `elapsed` seconds in: 0 -> 1, a pure
## function of time, so frame rate cannot change it.
static func drift_at(elapsed: float, secs: float) -> float:
	var k := clampf(elapsed / maxf(0.001, secs), 0.0, 1.0)
	return 1.0 - pow(1.0 - k, 3.0)


## Run `f` once `c` is on screen, `delay` seconds later. The wait is a tween on
## `c` itself, so it ends with `c`: a scene left inside the delay (Continue at
## full time) never calls `f` with its freed nodes ("Lambda capture was freed"),
## as a tree-wide timer outliving the scene did.
static func _after(c: CanvasItem, delay: float, f: Callable) -> void:
	var run := func() -> void:
		if not is_instance_valid(c) or not c.is_inside_tree():
			return
		if delay > 0.0:
			var wait := c.create_tween()
			wait.tween_interval(delay)
			wait.tween_callback(f)
		else:
			f.call()
	if c.is_inside_tree():
		run.call()
	else:
		c.tree_entered.connect(run, CONNECT_ONE_SHOT)


## Where a label grows from: its text's own edge, so a punch doesn't slide it.
static func _pivot(c: Control) -> Vector2:
	var x := c.size.x / 2.0
	if c is Label:
		match (c as Label).horizontal_alignment:
			HORIZONTAL_ALIGNMENT_LEFT:
				x = 0.0
			HORIZONTAL_ALIGNMENT_RIGHT:
				x = c.size.x
	return Vector2(x, c.size.y / 2.0)


## Every button answers a finger (director, 2026-10-11): it presses in, and on
## a real press (not a touch that became a scroll) it sounds and buzzes by its
## kind: "main" a boot through the ball (the primary action), "soft" a lighter
## one, "tick" a stud on concrete (a choice, a tab), "end" the siren (the end
## of a flow). Wired once; a repaint only changes the kind.
static func feel(b: BaseButton, kind: String) -> void:
	b.set_meta("feel", kind)
	if b.has_meta("feel_wired"):
		return
	b.set_meta("feel_wired", true)
	b.button_down.connect(func() -> void: _press_in(b))
	b.pressed.connect(func() -> void: Feel.press(str(b.get_meta("feel", "soft"))))


## Shrinks a pressed button a little and springs it back, when motion is on.
static func _press_in(b: Control) -> void:
	if not motion_on() or not is_instance_valid(b):
		return
	Feel.moved.append("press")
	b.pivot_offset = b.size / 2.0
	var tw := b.create_tween()
	tw.tween_property(b, "scale", Vector2(Motion.PRESS_SCALE, Motion.PRESS_SCALE), Motion.PRESS_IN).set_ease(Tween.EASE_OUT)
	tw.tween_interval(Motion.PRESS_HOLD)
	tw.tween_property(b, "scale", Vector2.ONE, Motion.PRESS_OUT).set_trans(Motion.TRANS_STAMP).set_ease(Motion.EASE_STAMP)


## The painted drop shade under display type.
static func shade(l: Label, fs: int) -> void:
	var off := maxi(1, roundi(fs * SHADE))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.add_theme_constant_override("shadow_offset_x", off)
	l.add_theme_constant_override("shadow_offset_y", off)


## A centred muted line at body size.
static func subtitle(text: String) -> Label:
	var l := lbl(text, BODY, MUTED)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Button hierarchy (docs/VISUAL_STYLE_GUIDE.md §2.2, §3): the primary action is
## the one button filled in your club's colour (the accent with no club), one
## per screen; a secondary button is a solid flat face (KEY) lighter than any
## surface it sits on, so it can't be read as a card or as an option of a set
## (those are outlines); danger is BAD's outline over a faint tint of it; disabled
## sinks into the page. Every button is at least 44 px tall for a thumb.
static func style_button(b: Button, fs := 16, primary := false, danger := false) -> void:
	b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, 44)
	# Let a parent ScrollContainer see touch drags and cancel the button's
	# pending press via NOTIFICATION_SCROLL_BEGIN instead of making a pick.
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", BOLD)
	set_font_size(b, fs)
	var ink := BAD if danger else TEXT
	b.add_theme_color_override("font_color", ink)
	b.add_theme_color_override("font_hover_color", ink)
	b.add_theme_color_override("font_pressed_color", ink)
	b.add_theme_color_override("font_focus_color", ink)
	b.add_theme_color_override("font_disabled_color", FAINT)
	var sb: StyleBoxFlat
	var lead := team_button()
	if primary:
		sb = style(lead, GAP, RADIUS)
		sb.set_border_width_all(0)
		for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(k, primary_label(lead))
	elif danger:
		sb = style(BG.lerp(BAD, 0.14), GAP, RADIUS, BAD)
	else:
		sb = style(KEY, GAP, RADIUS)
		sb.set_border_width_all(0)
	b.add_theme_stylebox_override("normal", sb)
	var hover := sb.duplicate() as StyleBoxFlat
	hover.bg_color = lead.lightened(0.08) if primary else sb.bg_color.lightened(0.07)
	b.add_theme_stylebox_override("hover", hover)
	var pressed := sb.duplicate() as StyleBoxFlat
	pressed.bg_color = lead.darkened(0.12) if primary else sb.bg_color.darkened(0.18)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	var off := style(Color(BG, OUTLINE_WELL), GAP, RADIUS, LINE)
	b.add_theme_stylebox_override("disabled", off)
	b.add_theme_stylebox_override("focus", focus_ring())
	feel(b, "main" if primary else "soft")


## The keyboard's place on a control (Tab on PC): a 2 px TEXT ring over the
## control's own look. Godot draws it only for the keyboard
## (gui/common/show_focus_state_on_pointer_event), so a tap or a click shows none.
## Buttons, tabs, text links and choices all wear this one ring.
static func focus_ring() -> StyleBoxFlat:
	var ring := style(Color.TRANSPARENT, 0, RADIUS, TEXT)
	ring.set_border_width_all(2)
	return ring


## An option's outline and the dark well inside it: the outline stands 3:1 off
## the page and a panel, so the shape you tap shows; the well hides a club wash
## behind the words.
static var OUTLINE: Color = BASE["OUTLINE"]
## How opaque the page colour in the well is.
const OUTLINE_WELL := 0.72


## The hub's foot (STYLE-01): the club's screens as words on one ink bar under
## a 2 px rule in your club's colour, not a pile of boxes. Each word keeps a
## 44 px thumb target; a press lights the surface behind it.
static func nav_bar(row: Control) -> PanelContainer:
	var bar := PanelContainer.new()
	bar.name = "NavBar"
	var sb := style(INK, 0, 0)
	sb.set_border_width_all(0)
	sb.border_width_top = 2
	sb.border_color = team_wash()
	sb.corner_radius_bottom_left = RADIUS
	sb.corner_radius_bottom_right = RADIUS
	sb.content_margin_top = Space.SLIM
	bar.add_theme_stylebox_override("panel", sb)
	for b in row.get_children():
		if b is Button:
			nav_word(b)
			nav_icon(b)
	bar.add_child(row)
	return bar


## How big a navigation icon is drawn above its word (row V7).
const NAV_ICON := 20


## The icon above a word on the hub's foot (row V7; director 2026-11-04: "one
## icon with its word on each button"), in the word's own ink. A word with no
## icon keeps its button as it was.
static func nav_icon(b: Button) -> void:
	var size := px(NAV_ICON)
	var tex := NavIcons.texture(b.text, size, TEXT, b)
	if tex == null:
		return
	b.icon = tex
	# The icon is drawn at 3x: shown smaller it needs its mipmaps, or its edges step.
	b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.expand_icon = false
	b.add_theme_constant_override("icon_max_width", size)
	b.add_theme_constant_override("h_separation", Space.SLIM)
	# The icon sits at the top of the button and the word is centred below it,
	# which leaves the pair high on the bar (5 px over the icon, 10 px under the
	# word at 390 px): 3 px more above centres it.
	for state in ["normal", "hover", "disabled", "pressed", "hover_pressed"]:
		var sb := b.get_theme_stylebox(state).duplicate() as StyleBox
		sb.content_margin_top += roundi(3.0 * text_scale)
		b.add_theme_stylebox_override(state, sb)
	for s in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color", "icon_hover_pressed_color"]:
		b.add_theme_color_override(s, Color.WHITE)


## A word on the hub's foot: no surface at rest, the quiet surface while pressed.
static func nav_word(b: Button) -> void:
	var flat := style(Color.TRANSPARENT, Space.TIGHT, 0)
	flat.set_border_width_all(0)
	for state in ["normal", "hover", "disabled"]:
		b.add_theme_stylebox_override(state, flat)
	var lit := style(SURFACE, Space.TIGHT, 0)
	lit.set_border_width_all(0)
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)


## The chosen one of a set (a plan, a filter, a tab-like toggle): TEXT ink, a 2 px
## TEXT outline on the lifted surface and a ticked corner (ChoiceTick). The rest are
## 1 px outlines over a dark well: every option you can tap is an outline, and
## nothing but an option is, so a set can't be read as a row of buttons. Never the
## club colour, so a chosen option can't be mistaken for the primary action.
static func _choice_box(on: bool) -> StyleBoxFlat:
	var sb := style(SURFACE if on else Color(BG, OUTLINE_WELL), GAP, RADIUS, TEXT if on else OUTLINE)
	sb.set_border_width_all(2 if on else 1)
	return sb


## The club whose colours the screens wear: yours, or during the League
## redraft the club you have chosen to draft for, which DraftScene sets here
## because GameState.my_club stays empty until the season starts (director
## 2026-11-10: the board takes the club's colour as soon as it is chosen).
## Only colour reads it; nothing about the career does.
static var club_override := ""


## Your club's code, or club_override when you have none yet.
static func my_club() -> String:
	var gs = Engine.get_main_loop().root.get_node_or_null("GameState") if Engine.get_main_loop() is SceneTree else null
	var club := str(gs.my_club) if gs != null else ""
	return club if club != "" else club_override


## Your club's colour for what you act on: its most vivid colour that shows, a pale
## one when that is all the hue it has (Richmond's yellow), or the accent when it has
## none (a black-and-white club) or there is no club yet.
static func team_colour() -> Color:
	var club := my_club()
	if club == "" or not GameDB.clubs.has(club):
		return ACCENT
	# The most vivid of its colours that is neither near black nor near white
	# (Melbourne's red, not its navy), lifted until it shows on the page.
	var best := Color(0, 0, 0, 0)
	var pale := Color(0, 0, 0, 0)
	for c in GameDB.club_marker_colours(club):
		var col: Color = c
		if col.s < 0.3:
			continue
		if col.get_luminance() > 0.7:
			pale = col
		elif best.a == 0.0 or col.s * col.v > best.s * best.v:
			best = col
	if best.a == 0.0:
		best = pale
	return ClubBackdrop.lifted(best) if best.a > 0.0 else ACCENT


## The ink a label takes when it owns the controls or the line beside it (STYLE-03,
## row 6.34): a call's heading over its choices, a "Gain:" / "Consequence:" marker. Your
## club's readable ink; plain TEXT for a club with no hue or before a club exists.
## Club red is fine here (director, 2026-11-04). `surface`: the face it stands on, where
## that is lighter than a card (a choice that is on: SURFACE).
static func label_ink(surface := AUTO_COLOUR) -> Color:
	var club := my_club()
	if club == "" or not GameDB.clubs.has(club):
		return TEXT
	return club_ink(club, surface)


## The wash of your club's colour from the top of a sheet: team_colour, but a
## black-and-white club (club_is_black) washes in its black lifted to a
## neutral grey, never the accent's red-brown (director 2026-11-07, "fix now").
static func team_wash() -> Color:
	var club := my_club()
	if club != "" and GameDB.clubs.has(club) and club_is_black(club):
		return ClubBackdrop.lifted(club_black(club))
	return team_colour()


## Any club's wash, as team_wash is yours: its most vivid colour, or a black-and-white
## club's black lifted to a neutral grey.
static func club_wash(code: String) -> Color:
	if club_is_black(code):
		return ClubBackdrop.lifted(club_black(code))
	return club_vivid(code)


## The luminance a black-and-white club's black is lifted to on its primary button (team_button).
const BLACK_CLUB_BUTTON_LUM := 0.38
## The fill a guernsey number stands on (UiParts.guernsey), from its club's `ink`: the ink
## itself for a yellow or a white (dark figures on it, as on the guernsey), any other
## deepened along its own hue until white figures read on it.
static func plate_fill(ink: Color) -> Color:
	var key := ink.to_html(false)
	if not _plate_fills.has(key):
		var out := Color(ink, 1.0)
		# St Kilda's name ink is its red lifted so far that a solid block of it is pink.
		for on in [PANEL_ALT, PANEL, BG]:
			if CLUB_INKS.has("STK") and out.is_equal_approx(club_ink("STK", on)):
				out = Color(GameDB.club_marker_colours("STK")[0], 1.0)
				break
		if not is_yellow(out) and out.ok_hsl_s > 0.2:
			var guard := 0
			while contrast(Color.WHITE, out) < PLATE_FLOOR and guard < 200:
				out = _oklch_step(out, -0.01)
				guard += 1
		_plate_fills[key] = out
	return _plate_fills[key]


## The contrast white figures reach on plate_fill.
const PLATE_FLOOR := 5.5
static var _plate_fills := {}


## Your club's colour on a primary button: team_colour, but a black-and-white
## club's button is its black lifted to a mid grey that stands clear of the
## quiet SURFACE buttons beside it, never the accent's red (director
## 2026-11-08, "Grey buttons too").
## Either way it passes through primary_fill, so it shows on the page.
static func team_button() -> Color:
	var club := my_club()
	if club != "" and GameDB.clubs.has(club) and club_is_black(club):
		return primary_fill(ClubBackdrop.lifted(club_black(club), BLACK_CLUB_BUTTON_LUM))
	return primary_fill(team_colour())


## The floors a primary button's fill is held to (row V4, ruling V-R2): 3:1
## against the page and a panel, so the button's shape shows (Carlton's navy
## was 1.4:1 on the page), and 4.5:1 under its label.
const FILL_FLOOR := 3.0
## The contrast a primary button's label must reach on its fill.
const LABEL_FLOOR := 4.5
## The near-black label on a light fill.
const _LABEL_DARK := Color("161512")


## `c` as a primary button's fill on the dark ground: unchanged when it already
## meets both floors; else moved along its own hue (OKLCH lightness only;
## chroma only shrinks to stay inside sRGB) just far enough: lighter until it
## stands 3:1 off the page and a panel, darker until it is INK_CLASH clear of
## BAD, then lighter or darker until its label (primary_label) reads at 4.5:1.
## tests/run_contrast_tests.gd walks every club through it.
static func primary_fill(c: Color) -> Color:
	var out := c
	var grounds := [BG, PANEL]
	var guard := 0
	while min_contrast(out, grounds) < FILL_FLOOR and guard < 200:
		out = _oklch_step(out, 0.005)
		guard += 1
	# Clear of BAD (ruling V-R2): darker, away from BAD's pale red, while the
	# fill still stands off the page; Hawthorn's brown ink was 19 from BAD.
	guard = 0
	while colour_distance(out, BAD) < INK_CLASH and guard < 200:
		var deeper := _oklch_step(out, -0.005)
		out = deeper if min_contrast(deeper, grounds) >= FILL_FLOOR else _oklch_step(out, 0.005)
		guard += 1
	guard = 0
	while contrast(primary_label(out), out) < LABEL_FLOOR and guard < 200:
		var darker := _oklch_step(out, -0.005)
		# Darker suits a white label, unless that sinks the fill into the page.
		if primary_label(out) == Color.WHITE and min_contrast(darker, grounds) >= FILL_FLOOR:
			out = darker
		else:
			out = _oklch_step(out, 0.005)
		guard += 1
	return out


## The label on a primary fill: white where white reads at 4.5:1, else
## whichever of white and near-black reads better (near-black on the Giants'
## orange, where white was 2.8:1).
static func primary_label(fill: Color) -> Color:
	var white := contrast(Color.WHITE, fill)
	if white >= LABEL_FLOOR or white >= contrast(_LABEL_DARK, fill):
		return Color.WHITE
	return _LABEL_DARK


## `c` one step lighter (or darker) in OKLCH, hue kept.
static func _oklch_step(c: Color, dl: float) -> Color:
	var lab: Vector3 = ClubBackdrop._to_oklab(c)
	var chroma := Vector2(lab.y, lab.z).length()
	var hue := atan2(lab.z, lab.y)
	var l := clampf(lab.x + dl, 0.0, 1.0)
	while chroma > 0.0:
		var col: Color = ClubBackdrop._from_oklab(Vector3(l, chroma * cos(hue), chroma * sin(hue)))
		if col.a > 0.0:
			return col
		chroma -= 0.004
	return ClubBackdrop._from_oklab(Vector3(l, 0.0, 0.0))


## Match day's sheet wash: the opponent's colour, the atmosphere you play
## into, while your club's colour stays on what you act on. When theirs
## looks too like yours (Melbourne v Essendon), their other colour; when that
## is grey too, a plain warm wash.
static func opponent_wash(opp: String) -> Color:
	if not GameDB.clubs.has(opp):
		return team_colour()
	var mine := team_colour()
	var best := Color(0, 0, 0, 0)
	for c in GameDB.club_marker_colours(opp):
		var col := ClubDuel._show(c)
		if col.get_luminance() > 0.7 or col.s < 0.25 or ClubDuel._diff(col, mine) < 0.45:
			continue
		if best.a == 0.0 or col.s * col.v > best.s * best.v:
			best = col
	return best if best.a > 0.0 else TEXT


## Type that reads on `bg`: white, or near-black on a light colour.
static func ink_on(bg: Color) -> Color:
	return Color("161512") if bg.get_luminance() > 0.6 else Color.WHITE


## A button with the secondary look, or the primary one when `primary`.
static func btn(text: String, fs := 16, primary := false) -> Button:
	var b := Button.new()
	b.text = text
	style_button(b, fs, primary)
	return b


## A key that stands on a tinted card (btn's look), with a fine line round it: a card's tint can
## come within a shade of the key's own fill. Gives `b` back.
static func edged(b: Button) -> Button:
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := b.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		sb.set_border_width_all(1)
		sb.border_color = OUTLINE
		b.add_theme_stylebox_override(state, sb)
	return b


## A destructive or risky action: outline and text in BAD.
static func danger_btn(text: String, fs := 16) -> Button:
	var b := Button.new()
	b.text = text
	style_button(b, fs, false, true)
	return b


## Mark a secondary button as the current choice of a set (a speed, a
## quarter, a filter): the same look as paint_choice.
static func set_selected(b: Button, on: bool) -> void:
	paint_choice(b, on)


## Tabs are text with a thick rule in your club's ink under the current one: no boxes.
static func tab(text: String, active: bool) -> Button:
	var b := btn(text, BODY)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	paint_tab(b, active)
	return b


## The underline look: a 4 px rule in your club's ink under the current one, a 1 px
## LINE rule under the rest; no surface, no box.
static func paint_tab(b: Button, active: bool) -> void:
	b.set_meta("tab", true)
	var sb := style(Color.TRANSPARENT, Space.CLOSE, 0, label_ink() if active else LINE)
	sb.set_border_width_all(0)
	sb.border_width_bottom = 4 if active else 1
	# The largest text gives its words the room, so four tabs still stand across a small phone.
	var side := Space.CLOSE if text_scale > 1.2 else Space.ROOM
	sb.content_margin_left = side
	sb.content_margin_right = side
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_stylebox_override("focus", focus_ring())
	b.add_theme_color_override("font_color", TEXT if active else MUTED)
	b.add_theme_color_override("font_hover_color", TEXT)
	b.add_theme_color_override("font_pressed_color", TEXT)
	feel(b, "tick")


## A short choice as one line of text (audit §8 Phase 1: the idiom for two
## to five short options): [key, label] side by side, each as wide as its
## words, the current one underlined. Buttons are named "<node_name>_<key>";
## on_pick(key) runs after the row repaints. Long labels or long lists want
## choice_grid() or a sheet. The row remembers its current button in meta
## "current" so strip() can scroll to it.
static func segmented(node_name: String, options: Array, current: String,
		on_pick: Callable = Callable()) -> HBoxContainer:
	var row := hbox(0)
	row.name = node_name
	row.set_meta("tabs", true)
	var state := {"current": current}
	var buttons := {}
	var paint := func() -> void:
		for k in buttons:
			paint_tab(buttons[k], str(k) == str(state["current"]))
			if str(k) == str(state["current"]):
				row.set_meta("current", buttons[k])
	for o in options:
		var key := str(o[0])
		var b := btn(str(o[1]), BODY)
		b.name = "%s_%s" % [node_name, key]
		b.custom_minimum_size = Vector2(0, 44)
		b.pressed.connect(func():
			state["current"] = key
			paint.call()
			if on_pick.is_valid():
				on_pick.call(key))
		buttons[key] = b
		row.add_child(b)
	paint.call()
	return row


## A row that may run past the screen's edge scrolls sideways, no scrollbar,
## opening on the row's current button when it has one. A row with room to spare takes the whole
## width, so its tabs share it and their rule runs to both edges.
static func strip(row: Control, height := 46.0) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	sc.custom_minimum_size.y = height
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(row)
	if row.has_meta("tabs"):
		sc.set_meta("tabs", true)
	if row.has_meta("current"):
		sc.call_deferred("ensure_control_visible", row.get_meta("current"))
	return sc


## Marks a page that a row of tabs opens, one of several standing in the same place: its
## first heading draws no rule, the tabs' own being right over it.
static func under_tabs(page: Control) -> void:
	page.set_meta("under_tabs", true)


## A secondary action said as words (guide §3): no surface, TEXT ink, thumb-high,
## the words underlined in your club's ink so they read as something to tap and not
## as a bold line (a "›" at the end says it already, so those have none). "Change",
## "Undo", "Assistant's report ›".
static func text_action(text: String, fs := NAME) -> Button:
	var b := btn(text, fs)
	b.flat = true
	b.custom_minimum_size = Vector2(0, 44)
	var sb := style(Color.TRANSPARENT, GAP, 0)
	sb.set_border_width_all(0)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, sb)
	b.add_theme_stylebox_override("focus", focus_ring())
	b.add_theme_color_override("font_color", TEXT)
	b.add_theme_color_override("font_hover_color", TEXT)
	b.add_theme_color_override("font_pressed_color", MUTED)
	b.draw.connect(func() -> void: _underline(b))
	return b


## The underline of a text_action, as long as its words and where they sit.
static func _underline(b: Button) -> void:
	if b.text == "" or b.text.contains("›") or b.text.contains("‹") or b.disabled or b.icon != null \
			or b.autowrap_mode != TextServer.AUTOWRAP_OFF:
		return
	var face := b.get_theme_font("font")
	var fs := b.get_theme_font_size("font_size")
	var sb := b.get_theme_stylebox("normal")
	var left := sb.get_margin(SIDE_LEFT)
	var room := b.size.x - left - sb.get_margin(SIDE_RIGHT)
	var w := minf(room, face.get_string_size(b.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	var x := left
	if b.alignment == HORIZONTAL_ALIGNMENT_CENTER:
		x += (room - w) / 2.0
	elif b.alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		x += room - w
	var y := roundf(b.size.y / 2.0 + face.get_height(fs) / 2.0 - face.get_descent(fs) + 3.0)
	b.draw_rect(Rect2(roundf(x), y, roundf(w), 1.0), Color(label_ink(), 0.75))


## A section heading that is the way in: the title at the left, where it
## leads ("Season stats ›") in MUTED at the right, the whole row one tap.
static func section_link(title: String, leads_to: String, node_name: String, shorter := "›") -> Button:
	var b := text_action("", NAME)
	b.name = node_name
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.tooltip_text = leads_to
	var h := hbox(GAP)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	# One line each (lbl wraps by default; a wrapped word here would grow the
	# row taller than its button): where it leads gives way first, to `shorter`.
	var t := section(title)
	t.name = "SectionTitle"
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(t)
	var to := fit_line(PackedStringArray([leads_to, shorter]), BODY, MUTED)
	to.name = "SectionLeadsTo"
	to.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(to)
	_whole_first(h, t)
	for n in [h, t, to]:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	# Under a rule its words stand as clear of it as any heading's.
	var top := SectionRule.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.tree_entered.connect(func() -> void:
		h.offset_top = top.custom_minimum_size.y
		b.custom_minimum_size.y = maxf(b.custom_minimum_size.y, section_height() + h.offset_top))
	b.add_child(top)
	return b


## An option's text in a grid or a drop-down.
const CHOICE := SECONDARY


## One tap picks one: [key, label] options in a grid, the chosen one
## outlined and ticked. Buttons are named "<node_name>_<key>". on_pick(key) runs after
## the grid repaints. Short lists only; a long list wants its own sheet.
## `strong` keys stand out by type alone: bold in TEXT ink, the rest in the
## regular face (the stats a player's position is rated on, pre-season meetings).
static func choice_grid(node_name: String, options: Array, current: String, columns: int,
		on_pick: Callable = Callable(), strong: Array = []) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", Space.CLOSE)
	grid.add_theme_constant_override("v_separation", Space.CLOSE)
	var state := {"current": current}
	var buttons := {}
	var paint := func() -> void:
		for k in buttons:
			paint_choice(buttons[k], str(k) == str(state["current"]), strong.has(str(k)))
	for o in options:
		var key := str(o[0])
		var b := btn(str(o[1]), CHOICE)
		b.name = "%s_%s" % [node_name, key]
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# A name on a choice ("Marcus Bontempelli") wraps rather than cuts.
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if not strong.is_empty() and not strong.has(key):
			b.add_theme_font_override("font", FONT)
		b.pressed.connect(func():
			state["current"] = key
			paint.call()
			if on_pick.is_valid():
				on_pick.call(key))
		buttons[key] = b
		grid.add_child(b)
	paint.call()
	return grid


## A choice's look: the chosen one outlined in full text, the rest quiet.
## `strong`: an option that stands out (choice_grid's strong keys) keeps TEXT ink.
static func paint_choice(b: Button, on: bool, strong := false) -> void:
	var sb := _choice_box(on)
	for s in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(s, sb)
	b.add_theme_stylebox_override("focus", focus_ring())
	b.add_theme_color_override("font_color", TEXT if on or strong else MUTED)
	b.add_theme_color_override("font_hover_color", TEXT)
	b.add_theme_color_override("font_pressed_color", TEXT)
	var tick := b.get_node_or_null("ChoiceTick") as Control
	if tick == null and on:
		tick = ChoiceTick.new()
		b.add_child(tick)
	if tick != null:
		tick.visible = on
	feel(b, "tick")


## The ticked corner of the option you picked: the choice reads without comparing
## outlines, and without colour.
class ChoiceTick extends Control:
	## The corner's two sides.
	const SIDE := 18.0

	func _init() -> void:
		name = "ChoiceTick"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		offset_left = -SIDE
		offset_bottom = SIDE

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(2, 0), Vector2(SIDE - 4, 0), Vector2(SIDE, 4),
				Vector2(SIDE, SIDE - 2)]), UiKit.TEXT)
		draw_polyline(PackedVector2Array([Vector2(SIDE - 9.5, 5.5), Vector2(SIDE - 7.0, 8.0),
				Vector2(SIDE - 3.0, 3.0)]), UiKit.INK, 1.6, true)


## A drop-down that fills its row, its text cut with an ellipsis and its menu at the name size.
static func option() -> OptionButton:
	var b := OptionButton.new()
	style_button(b, CHOICE)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.fit_to_longest_item = false
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	# Its list is a small sheet: rows a thumb tall, a tick by the one picked.
	var list := b.get_popup()
	list.add_theme_font_override("font", FONT)
	list.add_theme_font_size_override("font_size", px(NAME))
	list.add_theme_constant_override("v_separation", Space.WIDER)
	list.add_theme_constant_override("item_start_padding", Space.ROOM)
	list.add_theme_constant_override("item_end_padding", Space.ROOM)
	list.add_theme_stylebox_override("panel", style(PANEL_ALT, Space.CLOSE, RADIUS, OUTLINE))
	var lit := style(SURFACE, 0, 4, SURFACE)
	list.add_theme_stylebox_override("hover", lit)
	list.add_theme_color_override("font_color", TEXT)
	list.add_theme_color_override("font_hover_color", TEXT)
	list.add_theme_icon_override("radio_checked", _pick_mark(true))
	list.add_theme_icon_override("radio_unchecked", _pick_mark(false))
	return b


## The mark before a row of a drop-down's list: a tick by the one picked, and the same
## room left empty before the rest, so their words line up.
static func _pick_mark(on: bool) -> Texture2D:
	var img := Image.new()
	img.load_svg_from_string("<svg xmlns='http://www.w3.org/2000/svg' width='16' height='16'>%s</svg>" % (
			"<path d='M2.5 8.5 6.5 12.5 13.5 4' fill='none' stroke='#%s' stroke-width='2.4'/>" % TEXT.to_html(false) if on else ""))
	return ImageTexture.create_from_image(img)


## A search box a thumb tall on the darkest surface, with a clear button.
static func search_field(text: String, placeholder := "Search players...") -> LineEdit:
	var field := LineEdit.new()
	field.text = text
	field.placeholder_text = placeholder
	field.custom_minimum_size = Vector2(0, 44)
	field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	field.add_theme_font_override("font", FONT)
	set_font_size(field, NAME)
	field.add_theme_color_override("font_color", TEXT)
	field.add_theme_color_override("font_placeholder_color", MUTED)
	field.add_theme_color_override("caret_color", TEXT)
	field.add_theme_stylebox_override("normal", style(INK, Space.ROOM, RADIUS, OUTLINE))
	field.add_theme_stylebox_override("focus", style(INK, Space.ROOM, RADIUS, TEXT))
	field.clear_button_enabled = true
	field.caret_blink = true
	return field


## A small bold tag on `colour`, its text in whatever reads on it.
static func chip(text: String, colour: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", style(colour, Space.TIGHT, 4, Color.TRANSPARENT))
	var l := line(text, FINE, readable_on(colour), true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## The mark before a weakness's name (Hothead), so it never rests on BAD alone.
const WEAKNESS_MARK := "- "


## A trait's name as a list shows it: a weakness carries its mark ("- Hothead").
static func trait_label(key: String) -> String:
	return (WEAKNESS_MARK if Traits.is_bad(key) else "") + Traits.label(key)


## A trait that is not DNA (PlayerDNA.other_traits) as a player's lists show it:
## its name alone, a weakness with its mark. Only his DNA show a tier (director
## 18 Dec 2026: "Basketball background, Bronze" read like a DNA tier, "Fix the
## Basketball line"). `p` is kept for the callers.
static func dna_label(_p: Dictionary, key: String) -> String:
	return trait_label(key)


## The ink for a player's trait line: BAD for a weakness, LEGEND_INK for a
## Legend Basketball background, else `plain`.
static func dna_ink(p: Dictionary, key: String, plain: Color) -> Color:
	var legend := key == "basketball" and Traits.basketball_tier(p) >= Traits.BASKETBALL_TIERS.size() - 1
	return BAD if Traits.is_bad(key) else (LEGEND_INK if legend else plain)


## Each tier's ink, so every tier reads apart (director 18 Dec 2026, "fix": Hall of
## Fame read the same as Bronze). Legend keeps LEGEND_INK. Each is 5.5:1 or more on
## the page, a panel and a club-red sheet. A dormant DNA is MUTED.
const DNA_TIER_INK := {"Bronze": Color("eea258"), "Silver": Color("a8bfe0"), "Gold": Color("e8c766"),
		"Hall of Fame": Color("6fd3d6"), "Legend": LEGEND_INK}


## The ink for DNA `d`'s tier: its tier's, or MUTED when dormant. `surface`: the face it
## stands on, where that is lighter than a card (the head of a player's page).
static func dna_tier_ink(d: Dictionary, surface := AUTO_COLOUR) -> Color:
	var ink: Color = MUTED if PlayerDNA.dormant(d) else DNA_TIER_INK.get(str(d.get("tier", "")), TEXT)
	return _lift_on(ink, PANEL_ALT if surface == AUTO_COLOUR else surface)


## His DNA (PlayerDNA) as the profile shows it: a "Football DNA" heading, then one row
## each, the name on the left and its tier on the right in its tier's ink (dna_tier_ink)
## with an edge in the same ink; a dormant one all in MUTED with "Dormant" for its tier. A tap on a row says how that DNA plays, in the
## director's words (TraitLink, PlayerDNA.WORDS). Empty (no children) for a man with none.
## `wake` adds, under each dormant row, what wakes it (PlayerDNA.wake_line): the profile's.
## A tier stands beside its DNA, one under the other, however wide the block is. `across`: how many
## stand side by side, what wakes the dormant ones in lines of their own under them all (_dna_wakes);
## `row_h`: how tall each is.
static func dna_block(p: Dictionary, fs := BODY, note_fs := SMALL, wake := false, across := 1, row_h := 40.0) -> VBoxContainer:
	var v := vbox(GAP)
	v.name = "DNA"
	var list := PlayerDNA.of(p)
	if list.is_empty():
		return v
	# "Football DNA is correct, DNA is just shorthand" (director 18 Dec 2026).
	v.add_child(section("Football DNA") if fs >= BODY else subhead("Football DNA"))
	var longest := 0.0
	for d in list:
		longest = maxf(longest, BOLD.get_string_size(PlayerDNA.name_of(d), HORIZONTAL_ALIGNMENT_LEFT, -1, px(fs)).x)
	var grid: GridContainer = null
	var asleep := list.filter(func(d): return not PlayerDNA.wake_parts(p, d).is_empty()) if wake and across > 1 else []
	if across > 1:
		if not asleep.is_empty():
			v.add_child(_wake_rule(p, asleep, note_fs))
		grid = GridContainer.new()
		grid.columns = across if asleep.is_empty() else 1
		grid.add_theme_constant_override("h_separation", GAP)
		grid.add_theme_constant_override("v_separation", Space.TIGHT)
		v.add_child(grid)
	for d in list:
		var off := PlayerDNA.dormant(d)
		var row := hbox(GAP)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.name = "DNA_" + PlayerDNA.name_of(d).replace(" ", "")
		row.custom_minimum_size.y = px(row_h)
		var n := lbl(PlayerDNA.name_of(d), fs, MUTED if off else TEXT, not off)
		if asleep.is_empty():
			n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			n.custom_maximum_size.x = ceilf(longest) + LOOSE_EDGE + Space.COLUMN
		else:
			n.custom_minimum_size.x = ceilf(longest) + LOOSE_EDGE + Space.TIGHT
		n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(n)
		var tier := line(PlayerDNA.tier_of(d), fs, dna_tier_ink(d), not off)
		tier.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(tier)
		if d in asleep:
			var stats := str(PlayerDNA.wake_parts(p, d)[0])
			var wakes := _dna_wake(d, stats.left(1).to_upper() + stats.substr(1), note_fs)
			wakes.add_theme_color_override("font_color", TEXT)
			wakes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			wakes.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(wakes)
		_edge_row(row, dna_tier_ink(d))
		TraitLink.tappable(row, PlayerDNA.key(d))
		if grid != null:
			grid.add_child(row)
			continue
		v.add_child(row)
		var w := PlayerDNA.wake_line(p, d) if wake else ""
		if w != "":
			v.add_child(_dna_wake(d, w, note_fs))
	# One alone keeps the size it has beside another.
	if grid != null and grid.columns > 1 and list.size() == 1:
		var beside := Control.new()
		beside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(beside)
	return v


## What wakes a dormant DNA, in `words`.
static func _dna_wake(d: Dictionary, words: String, fs: int) -> Label:
	var l := lbl(words, fs, MUTED)
	l.name = "DNAWake_" + PlayerDNA.name_of(d).replace(" ", "")
	return l


## The rule the dormant ones of a list share, over the stats each names for itself: the most of it
## that stands on one line.
static func _wake_rule(p: Dictionary, asleep: Array, fs: int) -> Label:
	var ranked := str(PlayerDNA.wake_parts(p, asleep[0])[1])
	if asleep.any(func(d): return str(PlayerDNA.wake_parts(p, d)[1]) != ranked):
		ranked = "his line"
	var says := fit_line(PackedStringArray([
			"A dormant one wakes when its stats rank in the top third of %s over his last 3 seasons, with 22 games played." % ranked,
			"A dormant one wakes when its stats rank in the top third of %s over 3 seasons and 22 games." % ranked,
			"Wakes in the top third of %s for these stats, over 3 seasons and 22 games." % ranked]), fs, MUTED)
	says.name = "DNAWakes"
	return says


## Paints an HBoxContainer as a card with an edge in `ink`: the two labels at its ends
## stand clear of its sides.
static func _edge_row(row: HBoxContainer, ink: Color) -> void:
	row.draw.connect(func() -> void:
		row.draw_rect(Rect2(Vector2.ZERO, row.size), tinted("row", ink)))
	for i in [0, row.get_child_count() - 1]:
		var box := StyleBoxEmpty.new()
		box.content_margin_top = Space.THIN
		box.content_margin_bottom = Space.THIN
		if i == 0:
			box.content_margin_left = LOOSE_EDGE
		else:
			box.content_margin_right = Space.ROOM
		(row.get_child(i) as Label).add_theme_stylebox_override("normal", box)


## Where the words start in a row with an edge: the edge, then Space.ROOM.
const LOOSE_EDGE := 14


## A player's DNA as quiet words ("Contested Bull, Legend  Engine, dormant"), then
## his traits that are not DNA (PlayerDNA.other_traits), Hothead
## in BAD with its mark, wrapping onto a second line when he carries many.
## Empty when he has none. Hover or tap says what each one does
## (TraitLink). `surface`: the face they stand on, a card by default.
static func trait_chips(p: Dictionary, surface := AUTO_COLOUR) -> HFlowContainer:
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", Space.ROOM)
	h.add_theme_constant_override("v_separation", Space.SLIM)
	h.name = "Traits"
	# His DNA first (director 18 Dec 2026: the DNA replace the old Football DNA).
	for d in PlayerDNA.of(p):
		var dl := line(PlayerDNA.label(d), SMALL, dna_tier_ink(d, surface))
		dl.name = "DNA_" + PlayerDNA.name_of(d).replace(" ", "")
		TraitLink.tappable(dl, PlayerDNA.key(d))
		h.add_child(dl)
	for t in PlayerDNA.other_traits(p):
		var l := line(dna_label(p, str(t)), SMALL,
				_lift_on(dna_ink(p, str(t), MUTED), PANEL_ALT if surface == AUTO_COLOUR else surface))
		TraitLink.tappable(l, str(t))
		h.add_child(l)
	return h


## A position tag: coloured text in a fixed-width column so names line up.
## The colour is the one piece of position information, so no box around it.
static func role_chip(role: String) -> PanelContainer:
	var primary := role.split("/")[0]
	var colour: Color = ROLE_COLOUR.get(primary, MUTED)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	# One column width whatever the tag, so names in a list share a left edge (guide §3).
	p.custom_minimum_size.x = px(ROLE_COL)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := line(role, FINE, colour, true)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	p.add_child(l)
	return p


## Near-black on a light colour, else white.
static func readable_on(bg: Color) -> Color:
	var lum := 0.299 * bg.r + 0.587 * bg.g + 0.114 * bg.b
	return Color(0.08, 0.08, 0.1) if lum > 0.55 else Color(1, 1, 1)


## `back_cb` (optional) gets first say on the back button: if it returns
## true it has handled the step back itself (e.g. closed an in-scene view),
## otherwise the router steps back as usual.
static func top_bar(title_text: String, back := true, right: Control = null,
		back_cb: Callable = Callable()) -> HBoxContainer:
	var h := hbox(Space.ROOM)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	if back:
		var b := btn("‹", 26)
		b.name = "TopBarBack"
		b.flat = true
		b.custom_minimum_size = Vector2(44, 44)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			b.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		b.pressed.connect(func():
			if back_cb.is_valid() and back_cb.call():
				return
			Router.back())
		h.add_child(b)
	# The screen's title in the scoreboard face (guide §2.3: TITLE is the
	# Display cut), one line, cut with an ellipsis only when it cannot fit.
	var t := heading(title_text, H1)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.tooltip_text = title_text
	var pad: Control = null
	h.add_child(t)
	if right != null:
		h.add_child(right)
	elif back:
		pad = Control.new()
		pad.custom_minimum_size = Vector2(44, 0)
		h.add_child(pad)
	# A phone's title starts beside the back arrow, where reading starts, and has
	# the bar's whole width for its words; a wide window's stands in the middle.
	var place := func() -> void:
		var wide := h.size.x >= TITLE_CENTRED
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if wide else HORIZONTAL_ALIGNMENT_LEFT
		if pad != null:
			pad.visible = wide
	h.resized.connect(place)
	place.call()
	h.sort_children.connect(func() -> void: _centre_title(h, t, t))
	# The page's gold trim stands clear of the bar's words (a club with a gold only).
	h.sort_children.connect(func() -> void: ClubBackdrop.mind(h), CONNECT_DEFERRED)
	return h


## The narrowest bar whose title is centred (top_bar).
const TITLE_CENTRED := 700.0


## Stands a wide bar's title (`title`, in `box`) in the middle of the page, not of the room the
## bar's buttons leave it, while its words stand clear of them there. What hangs on the title in
## its own margin (a career's year plates) counts as part of it.
static func _centre_title(bar: HBoxContainer, box: Control, title: Label) -> void:
	if title.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER:
		return
	var side := maxf(box.position.x, bar.size.x - box.position.x - box.size.x)
	var face := title.get_theme_stylebox("normal")
	var hung := face.get_margin(SIDE_RIGHT) - face.get_margin(SIDE_LEFT)
	var words := title.get_theme_font("font").get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT,
			-1, title.get_theme_font_size("font_size")).x
	var room := bar.size.x - side * 2.0 - absf(hung)
	if room >= words + Space.GUTTER * 2.0:
		bar.fit_child_in_rect(box, Rect2(side + maxf(-hung, 0.0), box.position.y, room, box.size.y))


## A club's marker: its own guernsey, front on (club marker A, director
## approved; GuernseyCrest). From 32 px the club's code is on the chest; under
## that the club's name beside it carries the code.
static func club_marker(code: String, size := 22.0) -> Control:
	var g := GameDB.club_guernsey(code)
	var cols := GameDB.club_colours(code)
	# The kit's own third colour when it names one (St Kilda's black panel,
	# Port's teal); otherwise a two-colour club's third colour is only a
	# pitch tint, so its trim is the second colour.
	var trim: Color = cols[1]
	if g.get("own_pattern2", false) or GameDB.club_marker_colours(code).size() > 2:
		trim = g["pattern2"]
	# The old flag's footprint (size less its 2 px of frame), so lists of clubs
	# - the ladder above all - keep their row heights.
	var crest := GuernseyCrest.make(g["base"], g["pattern"], trim, str(g["design"]), code, size - 2.0)
	if g.has("pattern3"):
		crest.third = g["pattern3"]
	crest.kit_cell = int(g.get("kit_cell", -1))
	return crest


## The same guernsey from colours alone (Club Forge shows a club before it
## exists): [primary, secondary, accent], its design and its code.
static func colour_marker(cols: Array, size := 22.0, design := "plain", code := "") -> Control:
	var p: Color = cols[0] if cols.size() > 0 else Color.WHITE
	var s: Color = cols[1] if cols.size() > 1 else p
	var a: Color = cols[2] if cols.size() > 2 else s
	return GuernseyCrest.make(p, s, a, design, code, size)


## A club's guernsey and short name (its code when `compact`); `shrink` lets
## the name be cut to fit; `bold` for a name that leads its row.
static func club_badge(code: String, fs := SECONDARY, compact := false, shrink := false, bold := false) -> HBoxContainer:
	var h := hbox(Space.CLOSE)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(club_marker(code))
	var name_text := code if compact else GameDB.club_short(code)
	if shrink:
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(fit_line(PackedStringArray([name_text]), fs, TEXT, bold))
	else:
		h.add_child(line(name_text, fs, TEXT, bold))
	return h


## A score as goals.behinds (total).
static func scoreline(goals: int, behinds: int) -> String:
	return "%d.%d (%d)" % [goals, behinds, goals * 6 + behinds]


## `text` with no score in it broken over two lines: "14.11 (95)" stays whole.
static func whole_scores(text: String) -> String:
	return RegEx.create_from_string("(\\d+\\.\\d+) (\\(\\d+\\))").sub(text, "$1\u00A0$2", true)


## GOOD for a win, BAD otherwise.
static func margin_colour(win: bool) -> Color:
	return GOOD if win else BAD


## A dimmer that actually covers its parent. Anchors set before add_child are
## ignored, which is how match controls stayed visible beside the full-time card.
static func cover(parent: Control, scrim := 0.78) -> ColorRect:
	var overlay := ColorRect.new()
	overlay.color = Color(0, 0, 0, scrim)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(overlay)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.offset_left = 0.0
	overlay.offset_top = 0.0
	overlay.offset_right = 0.0
	overlay.offset_bottom = 0.0
	return overlay


## The one line shown wherever a match would be played while there is no match
## engine (the dice were removed, director 2026-12-10; docs/TODO.md row 233).
static func no_match_engine(parent: Control) -> Control:
	var box := modal_box(parent, 420.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "NoMatchEngine"
	var line := lbl(MatchSim.NO_ENGINE_NOTE, BODY, TEXT)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(box["body"] as Control).add_child(line)
	var ok := btn("OK", NAME, true)
	ok.name = "NoMatchEngineOk"
	ok.custom_minimum_size = Vector2(0, 48)
	ok.pressed.connect(overlay.queue_free)
	(box["footer"] as Control).add_child(ok)
	return overlay


## How deep the fine line round a sheet is.
const SHEET_EDGE := 1
## How much of its club's ink that line takes.
const RIM_SHARE := 0.55


## The fine line round a sheet, or round a card that asks the coach something, in `ink`.
static func rim(sb: StyleBoxFlat, ink: Color) -> void:
	sb.set_border_width_all(SHEET_EDGE)
	sb.border_color = PANEL.lerp(Color(ink, 1.0), RIM_SHARE)


## How far down a sheet its title reaches (modal_box's wash).
const SHEET_WASH_TITLE := 52.0


## The sheet's wash `at` (0 to 1) of its way down, from `top` toward the bare sheet: further on where
## your club's ink or BAD would not read there (St Kilda's red on a red wash was 3.7:1).
static func _wash_under(top: Color, at: float) -> Color:
	var face := top.lerp(PANEL, at)
	for i in 12:
		if contrast(label_ink(), face) >= 4.5 and contrast(BAD, face) >= 4.5:
			break
		face = face.lerp(PANEL, 0.15)
	return face


## The colours of a sheet's wash in the colour `lead`, `h` deep: at the sheet's top edge, and
## where its title ends.
static func sheet_wash(lead: Color, h: float) -> PackedColorArray:
	var top := tinted("sheet", lead)
	return PackedColorArray([top, _wash_under(top, SHEET_WASH_TITLE / maxf(h, SHEET_WASH_TITLE))])


## A band across `on` from `y` to `to`, `from` fading into `into`.
static func _fade(on: CanvasItem, y: float, to: float, w: float, from: Color, into: Color) -> void:
	on.draw_polygon(PackedVector2Array([Vector2(0, y), Vector2(w, y), Vector2(w, to), Vector2(0, to)]),
			PackedColorArray([from, from, into, into]))


## Dialog that stays inside the viewport. Body scrolls; footer stays put.
## `wash` tints the top of the sheet; by default your club's colour (match
## day passes the opponent's, from `opponent_wash`; PANEL makes a plain sheet, no wash and no
## line round it). `scrim` is how much of the
## page behind it is dimmed (a sheet full of its own facts asks for more). What comes back:
## "body" and "footer" to fill, "outer" that holds both, the "shell" round them, the "overlay".
static func modal_box(parent: Control, max_w: float, prefer_h := 0.0, wash := AUTO_COLOUR, bottom := false, fill := false, scrim := 0.78) -> Dictionary:
	var overlay := cover(parent, scrim)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for edge in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + edge, 12)
	overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# bottom: the sheet sits at the foot of the screen (a bottom sheet), not centred.
	var center: Container = VBoxContainer.new() if bottom else CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(center)
	if bottom:
		var lift := Control.new()
		lift.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lift.size_flags_vertical = Control.SIZE_EXPAND_FILL
		center.add_child(lift)
	var shell := panel(PANEL, Space.COLUMN)
	# A fine line all round the sheet in its club's colour (yours, or the opponent's on
	# match day): it stands over the page, not a dimmer patch of it.
	var lead := team_wash() if wash == AUTO_COLOUR else wash
	var edge_box := shell.get_theme_stylebox("panel") as StyleBoxFlat
	var plain := wash == PANEL
	if not plain:
		rim(edge_box, label_ink() if wash == AUTO_COLOUR and my_club() != "" else primary_fill(lead))
	if bottom:
		shell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	# The sheet rises into place, which a Container would undo, so
	# the panel sits on a plain Control the CenterContainer places by its size.
	var rises := motion_on()
	if rises:
		var wrap := Control.new()
		wrap.name = "SheetRise"
		wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if bottom:
			wrap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		center.add_child(wrap)
		wrap.add_child(shell)
		var follow := func() -> void:
			if is_instance_valid(shell) and is_instance_valid(wrap):
				var m := shell.get_combined_minimum_size()
				shell.size = m
				wrap.custom_minimum_size = m
		shell.minimum_size_changed.connect(follow)
		follow.call()
	else:
		center.add_child(shell)
	# Not boring (director, 2026-10-08): a wash of your club's colour from the
	# top of every sheet: strongest behind the title, and under it never lighter than
	# what words in your club's ink read on.
	shell.draw.connect(func() -> void:
		if plain:
			return
		var w := shell.size.x
		var h := minf(shell.size.y * 0.5, 220.0)
		var y := float(SHEET_EDGE)
		var cols := sheet_wash(lead, h)
		if h <= SHEET_WASH_TITLE * 1.5:
			_fade(shell, y, h, w, cols[0], Color(cols[0], 0.0))
			return
		_fade(shell, y, SHEET_WASH_TITLE, w, cols[0], cols[1])
		_fade(shell, SHEET_WASH_TITLE, h, w, cols[1], Color(cols[1], 0.0)))
	var outer := vbox(GAP)
	shell.add_child(outer)
	var body := vbox(GAP)
	# The scroll bar has a lane of its own, the sheet's right margin, set aside whether it
	# shows or not: what the sheet holds is one width, as wide as its buttons, and no line
	# wraps because a bar came or went. (A bar that hid and came back in one frame left rows
	# the height of the wider page, printed over each other.)
	var sc := scroll(body)
	sc.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	style_scrollbar(sc.get_v_scroll_bar(), Space.COLUMN, Space.TIGHT)
	var lane := MarginContainer.new()
	lane.name = "SheetLane"
	lane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lane.add_theme_constant_override("margin_right", -Space.COLUMN)
	lane.add_child(sc)
	outer.add_child(lane)
	var footer := vbox(Space.CLOSE)
	footer.name = "SheetFoot"
	outer.add_child(footer)
	# A PC: a sheet's actions sit at its right, sized to their words, not as
	# bars across it (director, 2026-10-10: no phone UI on a PC).
	var pw := view_width(parent)
	if ScreenLayout.roomy(pw, view_height(parent)):
		footer.child_entered_tree.connect(func(c: Node) -> void:
			if c is Button:
				(c as Button).size_flags_horizontal = Control.SIZE_SHRINK_END
				(c as Button).custom_minimum_size.x = maxf((c as Button).custom_minimum_size.x, 240.0))
	# The sheet is as tall as what it holds (the director's PC playtest,
	# 2026-10-07: a three-paragraph help sheet filled the screen, its buttons
	# at the bottom of empty space). It scrolls only when that is more than
	# the screen, or than prefer_h when the caller caps it.
	var fit := func() -> void:
		if not is_instance_valid(shell):
			return
		var bounds := overlay.size
		if bounds.x < 40.0 or bounds.y < 40.0:
			bounds = Vector2(view_width(parent), view_height(parent))
		var w := minf(max_w, maxf(220.0, bounds.x - 24.0))
		var most := maxf(160.0, bounds.y - 24.0)
		if prefer_h > 0.0:
			most = minf(most, prefer_h)
		# Clear air over the buttons, given up before the sheet would have to scroll.
		outer.add_theme_constant_override("separation", Space.LOOSE)
		var chrome := shell.get_combined_minimum_size().y - sc.get_combined_minimum_size().y
		if body.get_combined_minimum_size().y > most - chrome:
			outer.add_theme_constant_override("separation", GAP)
			chrome = shell.get_combined_minimum_size().y - sc.get_combined_minimum_size().y
		var room := maxf(80.0, most - chrome)
		# fill: the sheet takes the screen's height (no dead band above it).
		sc.custom_minimum_size.y = room if fill else minf(body.get_combined_minimum_size().y, room)
		shell.custom_minimum_size = Vector2(w, 0.0)
	var refit := func() -> void:
		fit.call_deferred()
	fit.call()
	overlay.resized.connect(fit)
	body.minimum_size_changed.connect(refit)
	footer.minimum_size_changed.connect(refit)
	body.resized.connect(refit)
	var box := {"overlay": overlay, "body": body, "footer": footer, "shell": shell, "outer": outer}
	if rises:
		box["rise"] = shell
	sheet_in(box)
	return box


## An information sheet (help, a profile, a list) closes when you tap outside it,
## as Back does: a finger reaching for the top bar's back arrow under the dim
## lands on the backdrop, and used to do nothing (director, 2026-10-09: "back
## doesn't always work, I need to swipe"). Sheets that ask for a decision don't
## use this, so a stray tap never decides for you. on_close runs after it closes.
static func close_on_outside_tap(box: Dictionary, on_close := Callable()) -> void:
	var overlay: Control = box["overlay"]
	var down := [false]
	overlay.gui_input.connect(func(ev: InputEvent) -> void:
		# A finger arrives as a mouse click (touch is emulated as the mouse); the raw
		# touch also reaches the backdrop when a button inside takes the click, so
		# only the click counts.
		if not (ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
			return
		if ev.is_pressed():
			down[0] = true
			return
		# Pressed and let go on the backdrop itself, outside the sheet: a click on a
		# button inside can reach the backdrop too when the button is rebuilt under it.
		var shell: Control = box["shell"]
		var at := overlay.get_global_transform() * (ev as InputEventMouseButton).position
		if is_instance_valid(shell) and shell.get_global_rect().has_point(at):
			down[0] = false
			return
		if down[0] and is_instance_valid(overlay) and not overlay.is_queued_for_deletion():
			overlay.accept_event()
			overlay.queue_free()
			if on_close.is_valid():
				on_close.call()
		down[0] = false)


## Sets `margin` to `pad` plus the screen's safe insets on each side.
static func apply_insets(margin: MarginContainer, pad := 12) -> void:
	var safe := ScreenLayout.safe_insets()
	margin.add_theme_constant_override("margin_left", pad + ceili(safe.x))
	margin.add_theme_constant_override("margin_right", pad + ceili(safe.z))
	margin.add_theme_constant_override("margin_top", pad + ceili(safe.y))
	margin.add_theme_constant_override("margin_bottom", pad + ceili(safe.w))


## Shared ladder. Header and rows use one spec, so the numbers stay under their
## headings. Every club reads at full strength: its place, its guernsey and bold
## name behind an edge in its own ink, on rows shaded turn about so the eye can
## follow one across; your club's row is washed in your colour. Under the last
## finals spot runs a sand line that says so.
## `finalists`: where the finals line falls (Season.finalists(); 0 is the
## game league's top ten).
static func ladder_table(rows: Array, mine: String, width: float, limit := 0,
		full := false, finalists := 0) -> VBoxContainer:
	if finalists <= 0:
		finalists = Season.FINALISTS
	var v := vbox(0)
	v.name = "ClubLadder"
	var specs := ladder_specs(width, full)
	var shown := rows.size() if limit <= 0 else mini(limit, rows.size())
	# A fixed club column ends at the longest name it holds (plus a gutter), not
	# at LADDER_CLUB_W: the figures then start beside the names, not 100 px past
	# "Kangaroos" (critics, 2026-11-05). On a phone it takes what the figures
	# leave, so the table fills its panel.
	for spec in specs:
		if str(spec["key"]) == "club" and bool(spec.get("left", false)):
			var need := 0.0
			for i in range(shown):
				# The badge's name clips (ellipsis), so its own minimum is no
				# measure: the crest's room and the name's full width are.
				var probe := line(GameDB.club_short(str(rows[i]["code"])), BODY, TEXT, true)
				need = maxf(need, LADDER_NAME_INSET + probe.get_minimum_size().x)
				probe.free()
			var others := float(LADDER_END)
			for o in specs:
				if o != spec:
					others += float(o["w"]) + Space.TIGHT
			var room := minf(width - others - Space.TIGHT, need + LADDER_FILL)
			spec["w"] = int(minf(px(LADDER_CLUB_W), maxf(ceilf(need) + 12.0, room)))
			# The table, and so the finals line, ends at its last column.
			v.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	v.add_child(_ladder_header(specs))
	var tall := width < LADDER_TALL_UNDER
	var cut := finalists - 1
	for i in range(shown):
		v.add_child(_ladder_data_row(rows[i], i + 1, specs, mine, tall))
		if i == cut and (shown > finalists or limit == finalists):
			v.add_child(FinalsLine.new(finalists))
	return v


## Sets the height of a ladder's rows (ladder_table) so that all of it stands in `room`: never lower
## than a line of its type, never taller than a phone's row.
static func fit_ladder(table: Control, room: float) -> void:
	var rows := table.get_children().filter(func(c): return c is HBoxContainer).slice(1)
	for c in table.get_children():
		if not rows.has(c):
			room -= (c as Control).get_combined_minimum_size().y
	var least := ceilf(BOLD.get_height(px(BODY))) + (Space.THIN if text_scale <= 1.2 else Space.HAIR)
	for r: Control in rows:
		r.custom_minimum_size.y = clampf(floorf(room / rows.size()), least, float(LADDER_ROWS[0]) * text_scale)


## The widest a fixed club column on the ladder may be.
const LADDER_CLUB_W := 190.0
## The most room a club column takes past its longest name, so a figure is never
## far from the club it belongs to.
const LADDER_FILL := 64.0
## The clear end of a ladder row, past its last figure.
const LADDER_END := 8
## Under this width (a phone) the rows are a finger tall; over it they are close.
const LADDER_TALL_UNDER := 460.0
## A ladder row's height on a phone and on a wide screen.
const LADDER_ROWS := [36.0, 27.0]


## The line under the last club that would play finals, with what it means written on it.
class FinalsLine extends Control:
	## What the line says.
	var _word := ""

	func _init(count: int) -> void:
		name = "FinalsLine"
		_word = "Top %d play finals" % count
		custom_minimum_size = Vector2(0, UiKit.px(UiKit.FINE) + 4)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var fs := UiKit.px(UiKit.FINE)
		var w := UiKit.BOLD.get_string_size(_word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var y := roundf(size.y / 2.0)
		var x := roundf((size.x - w) / 2.0)
		draw_rect(Rect2(0, y - 1.0, x - 8.0, 2.0), UiKit.HEAD)
		draw_rect(Rect2(x + w + 8.0, y - 1.0, size.x - x - w - 8.0, 2.0), UiKit.HEAD)
		draw_string(UiKit.BOLD, Vector2(x, y + UiKit.BOLD.get_ascent(fs) / 2.0 - UiKit.BOLD.get_descent(fs) / 2.0),
				_word, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UiKit.HEAD)


## Where a club's name starts in its badge: the crest's 20 px and the 6 px gap.
const LADDER_NAME_INSET := 26


## The ladder's columns for `width`: position and club always, then won and lost
## (with played and drawn on a wide screen, W-L on a very narrow one), points for
## and against when `full` on a wide view, percentage (what splits clubs level on
## points) and points. Widths grow with the text size.
static func ladder_specs(width: float, full: bool) -> Array:
	# The club column stops at a name's width and the figures follow it, instead
	# of the record sitting a screen away from its club (director, 2026-10-14),
	# on a phone too (director, 2026-12-03: phones held to the 160 px row gap).
	var specs: Array = [
		{"key": "pos", "title": "#", "w": 30},
		{"key": "club", "title": "Club", "w": int(LADDER_CLUB_W), "left": true},
	]
	# What fits is judged in the text's own size: at Largest a phone's columns are
	# as wide as a small phone's.
	var room := width / text_scale
	if room >= 520.0:
		specs.append({"key": "p", "title": "P", "w": 32})
		specs.append({"key": "w", "title": "W", "w": 32})
		specs.append({"key": "l", "title": "L", "w": 32})
		specs.append({"key": "d", "title": "D", "w": 30})
	elif room >= 340.0:
		specs.append({"key": "w", "title": "W", "w": 30})
		specs.append({"key": "l", "title": "L", "w": 30})
	elif room >= 240.0:
		specs.append({"key": "rec", "title": "W-L", "w": 50})
	if full and ScreenLayout.wide_view(width, 0.0, 760.0, false):
		specs.append({"key": "pf", "title": "PF", "w": 46})
		specs.append({"key": "pa", "title": "PA", "w": 46})
	if room >= 300.0:
		specs.append({"key": "pct", "title": "%", "w": 46})
	specs.append({"key": "pts", "title": "Pts", "w": 38})
	# The figure columns hold text, so they widen with the text size (row 118).
	for spec in specs:
		if spec.has("w"):
			spec["w"] = px(int(spec["w"]))
	return specs


## The ladder's header row, the club heading set over the names, not the crests.
static func _ladder_header(specs: Array) -> HBoxContainer:
	var h := hbox(Space.TIGHT)
	for spec in specs:
		var expand: bool = bool(spec.get("expand", false))
		var head := _ladder_label(str(spec["title"]), int(spec.get("w", 0)),
				MUTED, FINE, false, expand)
		if str(spec["key"]) == "club":
			# Over the names, not the crests before them: the crest's 20 px plus
			# the badge's 6 px gap (club_badge, club_marker), as StatsLadder's.
			# A spacer, not a margin inside the label, so the label itself (and
			# its end) is where its word is; the spacer and the row's 4 px gap
			# make up the inset and the column keeps its width.
			head.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			var pad := Control.new()
			pad.custom_minimum_size.x = LADDER_NAME_INSET - h.get_theme_constant("separation")
			pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
			h.add_child(pad)
			if not expand:
				head.custom_minimum_size.x = maxf(0.0, head.custom_minimum_size.x - LADDER_NAME_INSET)
		h.add_child(head)
	h.add_child(_ladder_end())
	return h


## The clear end of a ladder row (LADDER_END), after its last figure.
static func _ladder_end() -> Control:
	var c := Control.new()
	c.custom_minimum_size.x = LADDER_END - Space.TIGHT
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## One club's ladder row: its edge and its shade are drawn behind its cells.
static func _ladder_data_row(r: Dictionary, pos: int, specs: Array, mine: String, tall := false) -> HBoxContainer:
	var h := hbox(Space.TIGHT)
	var code := str(r["code"])
	var is_mine: bool = code == mine
	h.custom_minimum_size.y = float(LADDER_ROWS[0 if tall else 1]) * text_scale
	var edge := club_ink(code)
	var shade_row := row_wash(edge) if is_mine else (Color(TEXT, 0.055) if pos % 2 == 1 else Color.TRANSPARENT)
	h.draw.connect(func() -> void:
		h.draw_rect(Rect2(Vector2.ZERO, h.size), shade_row))
	var col := TEXT
	for spec in specs:
		var key := str(spec["key"])
		var expand: bool = bool(spec.get("expand", false))
		var w := int(spec.get("w", 0))
		if key == "club":
			var cb := club_badge(code, BODY, false, true, true)
			if bool(spec.get("left", false)):
				cb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				cb.custom_minimum_size.x = w
			h.add_child(cb)
		elif key == "pos":
			h.add_child(_ladder_label(str(pos), w, col, BODY, true, false))
		elif key == "rec":
			h.add_child(_ladder_label("%d-%d" % [int(r["w"]), int(r["l"])], w, col, BODY, false, false))
		elif key == "pct":
			h.add_child(_ladder_label("%.0f" % float(r["pct"]), w, MUTED, BODY, false, false))
		elif key == "pts":
			h.add_child(_ladder_label(str(int(r["pts"])), w, col, BODY, true, false))
		else:
			h.add_child(_ladder_label(str(int(r.get(key, 0))), w, col, BODY, false, false))
	h.add_child(_ladder_end())
	return h


## A ladder cell: filling and left-aligned when `expand`, else `w` wide and right-aligned.
static func _ladder_label(text: String, w: int, col: Color, fs: int, bold: bool,
		expand: bool) -> Label:
	var l := ellipsis(text, fs, col, bold) if expand else line(text, fs, col, bold)
	# Figures and their headers end on one edge, as StatsLadder's do: a centred
	# "Pts" over a centred "0" ended 5 px off it.
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if expand else HORIZONTAL_ALIGNMENT_RIGHT
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if expand:
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		l.custom_minimum_size = Vector2(w, 0)
	return l


## How wide a bold marker is at a text size, so a "Gain" column lines up with
## a "Consequence" one beside the same lines.
static func mark_w(text: String, fs := SECONDARY) -> float:
	return ceilf(BOLD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px(fs)).x)


## The ink of a "Gain:" or "Consequence:" marker: what you get is GOOD, what it
## costs is BAD, on every option alike, so a list of offers can be read down its
## markers. (It was your club's ink, which put a red club's gains in red.) Any
## other marker takes the label ink.
static func stake_ink(marker: String) -> Color:
	if marker.begins_with("Gain"):
		return GOOD
	if marker.begins_with("Consequence") or marker.begins_with("Cost"):
		return BAD
	return label_ink()
