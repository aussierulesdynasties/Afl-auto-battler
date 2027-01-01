extends RefCounted
## The money and deal pieces the off-season, the budget and the staff pages are made of:
## a bar of money against its limit, an answer drawn as a band of zones, a player as the card
## a deal hangs on, a figure over its word, and the rules' own Gain and Consequence sentences
## as the lines UiParts.stakes() draws. Loaded by path (Deal), as PagedRows is.


## What there is to know about a man, on as few lines as it needs: a dot between two facts
## that share a line, never at the start of one. "26 years old" is said as "26" where that
## saves a line. Named "Detail".
class Facts extends Label:
	## The facts, the most important first.
	var bits: Array = []

	func _init(the_bits: Array, fs: int, ink: Color) -> void:
		bits = the_bits.map(func(b): return str(b)).filter(func(b): return b != "")
		name = "Detail"
		text = " · ".join(PackedStringArray(bits))
		autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_theme_font_override("font", UiKit.FONT)
		UiKit.set_font_size(self, fs)
		add_theme_color_override("font_color", ink)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _notification(what: int) -> void:
		if (what == NOTIFICATION_RESIZED or what == NOTIFICATION_THEME_CHANGED) and size.x > 1.0:
			var full := _lines(bits)
			var short := _lines(bits.map(func(b): return str(b).replace(" years old", "")))
			var said := short if short.count("\n") < full.count("\n") else full
			if text != said:
				text = said

	## `these` a line at a time, as many to each as fit.
	func _lines(these: Array) -> String:
		var font := get_theme_font("font")
		var fs := get_theme_font_size("font_size")
		var out: PackedStringArray = []
		var line := ""
		for b in these:
			var more := str(b) if line == "" else line + " · " + str(b)
			if line != "" and font.get_string_size(more, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > size.x:
				out.append(line)
				more = str(b)
			line = more
		out.append(line)
		return "\n".join(out)


## What each colour of a bar stands for, [[words, colour], ...], on a line under it.
static func bar_key(parts: Array) -> HFlowContainer:
	var key := HFlowContainer.new()
	key.name = "BarKey"
	key.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	key.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	for p in parts:
		var one := UiKit.hbox(UiKit.Space.CLOSE)
		var chip := ColorRect.new()
		chip.color = p[1]
		chip.custom_minimum_size = Vector2(10, 10)
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_child(chip)
		one.add_child(UiKit.line(str(p[0]), UiKit.SECONDARY, UiKit.MUTED))
		key.add_child(one)
	return key


## A bar of money: what it goes on, left to right, against a limit marked across it. What
## runs past the limit is drawn in BAD.
class MoneyBar extends Control:
	## What the money goes on: [[amount, colour], ...], left to right.
	var parts: Array = []
	## The limit, 0 for none.
	var cap := 0
	## How far the limit's mark stands out over and under the bar.
	const OVER := 3.0

	func _init(the_parts: Array, the_cap: int, h := 12.0) -> void:
		parts = the_parts
		cap = the_cap
		custom_minimum_size = Vector2(60, h + 2.0 * OVER)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var total := 0.0
		for p in parts:
			total += float(p[0])
		var full := maxf(float(cap), total)
		if full <= 0.0:
			return
		# A little clear past the limit, so its mark reads as a line across the bar.
		var unit := (size.x - 6.0) / full
		var h := size.y - 2.0 * OVER
		draw_rect(Rect2(0, OVER, size.x, h), UiKit.INK)
		var line := float(cap) * unit if cap > 0 else size.x
		var x := 0.0
		for p in parts:
			var end := x + float(p[0]) * unit
			# A hair between two parts, so they read apart whatever their colours.
			var from := x + (1.0 if x > 0.0 else 0.0)
			if from < minf(end, line):
				draw_rect(Rect2(from, OVER, minf(end, line) - from, h), p[1])
			if end > line:
				draw_rect(Rect2(maxf(from, line), OVER, end - maxf(from, line), h), UiKit.BAD)
			x = end
		if cap > 0:
			draw_rect(Rect2(roundf(line) - 1.0, 0, 2, size.y), UiKit.TEXT)


## A band of zones with a word in each and a pointer standing over it: where an answer lies. It
## is never so narrow that a zone cuts its word.
class Gauge extends Control:
	## The zones, left to right: [[words, colour, share of the width], ...].
	var zones: Array = []
	## Where the pointer stands, 0 to 1 across the band.
	var pointer := 0.0
	## The room over the band for the pointer.
	const HEAD := 12.0

	func _init(the_zones: Array, the_pointer: float) -> void:
		zones = the_zones
		pointer = the_pointer
		var least := 200.0
		for z in zones:
			if float(z[2]) > 0.0:
				least = maxf(least, (UiKit.mark_w(str(z[0]), UiKit.FINE) + 2.0 * UiKit.Space.THIN) / float(z[2]))
		custom_minimum_size = Vector2(ceilf(least), HEAD + UiKit.px(UiKit.FINE) + UiKit.Space.NEAT)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var h := size.y - HEAD
		var fs := UiKit.px(UiKit.FINE)
		var font: Font = UiKit.BOLD
		var base := HEAD + (h + font.get_ascent(fs) - font.get_descent(fs)) / 2.0
		var x := 0.0
		for z in zones:
			var end := x + float(z[2]) * size.x
			var from := roundf(x) + (1.0 if x > 0.0 else 0.0)
			var w := roundf(end) - from
			draw_rect(Rect2(from, HEAD, w, h), z[1])
			var said := str(z[0])
			var tw := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var pad := minf(float(UiKit.Space.CLOSE), maxf(0.0, (w - tw) / 2.0))
			draw_string(font, Vector2(from + pad, base), said, HORIZONTAL_ALIGNMENT_LEFT, w if tw > w else -1.0, fs, UiKit.TEXT)
			x = end
		var at := clampf(roundf(pointer * size.x), 8.0, size.x - 8.0)
		draw_colored_polygon(PackedVector2Array([Vector2(at - 8.0, 0), Vector2(at + 8.0, 0), Vector2(at, HEAD)]), UiKit.TEXT)


## An offer drawn against what he takes: under the line that insults him, short of his
## lowest, and from his lowest up. The zones keep their widths, so each word fits; the
## pointer moves through them as the offer does.
class OfferGauge extends Gauge:
	## Where the two inner lines stand, as shares of the width.
	const AT := [0.24, 0.62]

	func _init(insult: int, lowest: int, ask: int, offer: int) -> void:
		super([["Insulted", UiKit.BAD.darkened(0.45), AT[0]], ["Says no", UiKit.KEY, AT[1] - AT[0]],
				["Signs", UiKit.GOOD.darkened(0.45), 1.0 - AT[1]]], share_of(insult, lowest, ask, offer))

	## Where an offer stands along the band.
	static func share_of(insult: int, lowest: int, ask: int, offer: int) -> float:
		if offer < insult:
			var low := float(insult) * 0.75
			return clampf((float(offer) - low) / maxf(1.0, float(insult) - low), 0.0, 1.0) * AT[0]
		if offer < lowest:
			return lerpf(AT[0], AT[1], float(offer - insult) / maxf(1.0, float(lowest - insult)))
		var top := maxf(float(maxi(ask, lowest)) * 1.12, float(offer) * 1.01)
		return lerpf(AT[1], 1.0, clampf(float(offer - lowest) / maxf(1.0, top - float(lowest)), 0.0, 1.0))


## The cross on something a tap takes out.
class Cross extends Control:
	func _init() -> void:
		custom_minimum_size = Vector2(20, 20)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var c := size / 2.0
		for k in [Vector2(1, 1), Vector2(1, -1)]:
			draw_line(c - k * 5.5, c + k * 5.5, UiKit.TEXT, 2.0, true)


## How far up a short ladder a thing is, drawn as blocks: `lit` of `of` of them in `ink`.
class Steps extends Control:
	## How many are lit; a part of one fills that much of its block.
	var lit := 1.0
	## How many there are.
	var of := 4
	## The lit blocks' colour.
	var ink := Color.WHITE
	## A block's size.
	var block := Vector2(9, 9)
	## True when the blocks share the width it is given: a bar in that many parts.
	var across := false
	## Between two blocks.
	const BETWEEN := 2.0

	func _init(how_many: float, out_of: int, the_ink: Color, size_of := Vector2(9, 9)) -> void:
		name = "Steps"
		lit = how_many
		of = out_of
		ink = the_ink
		block = size_of
		custom_minimum_size = Vector2(of * block.x + (of - 1) * BETWEEN, block.y)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var wide := (size.x - (of - 1) * BETWEEN) / of if across else block.x
		for i in of:
			var at := Vector2(i * (wide + BETWEEN), 0)
			# The ones not lit show on every ground, a near-black club's too.
			draw_rect(Rect2(at, Vector2(wide, block.y)), UiKit.INK)
			draw_rect(Rect2(at + Vector2(0.5, 0.5), Vector2(wide - 1.0, block.y - 1.0)), Color(UiKit.TEXT, 0.3), false, 1.0)
			var share := clampf(lit - i, 0.0, 1.0)
			if share > 0.0:
				draw_rect(Rect2(at, Vector2(wide * share, block.y)), ink)


## A thin line between two things on one face.
static func hairline() -> ColorRect:
	var r := ColorRect.new()
	r.color = UiKit.LINE
	r.custom_minimum_size.y = 1
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The colour of an answer's mark: yes or no.
static func mark(yes: bool) -> Color:
	return UiKit.GOOD if yes else UiKit.BAD


## A row over a hairline. With a `share` its first part is drawn in `ink`: how much of the most it is.
class ShareRow extends MarginContainer:
	## 0 to 1.
	var share := 0.0
	## The drawn part's colour.
	var ink := Color.TRANSPARENT
	## How tall the drawn part is.
	var thick := 3.0

	func _init(the_share := 0.0, the_ink := UiKit.AUTO_COLOUR) -> void:
		share = the_share
		ink = UiKit.label_ink() if the_ink == UiKit.AUTO_COLOUR else the_ink
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		draw_rect(Rect2(0, size.y - 1.0, size.x, 1), UiKit.LINE)
		if share > 0.0:
			draw_rect(Rect2(0, size.y - thick, roundf(size.x * clampf(share, 0.0, 1.0)), thick), ink)


## Holds one control at its left, no wider than `most`: on a wide window what belongs together
## stays together, with the spare room after it.
class Capped extends Container:
	## The widest it lets what it holds be.
	var most := 0.0

	func _init(held: Control, widest: float) -> void:
		most = widest
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_child(held)

	func _get_minimum_size() -> Vector2:
		return (get_child(0) as Control).get_combined_minimum_size() if get_child_count() > 0 else Vector2.ZERO

	func _notification(what: int) -> void:
		if what == NOTIFICATION_SORT_CHILDREN and get_child_count() > 0:
			var held := get_child(0) as Control
			fit_child_in_rect(held, Rect2(0.0, 0.0, minf(size.x, maxf(most, held.get_combined_minimum_size().x)), size.y))


## A figure over its word, both from the left: what a man is on, what he wants. The parts
## are "Value" and "Caption".
static func pay(value: String, caption: String, ink := UiKit.AUTO_COLOUR, fs := UiKit.H2) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.TUCK)
	v.name = "Pay"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var f := UiKit.figure(value, fs, ink)
	f.name = "Value"
	v.add_child(f)
	var c := UiKit.line(caption, UiKit.FINE, UiKit.MUTED)
	c.name = "Caption"
	v.add_child(c)
	return v


## Who a deal is about: his number in his club's ink, his name (a tap anywhere on the line
## opens his profile), the facts of him under it, and his rating and potential on their
## plates (unless the caller puts them elsewhere). `detail` is what kind of player he is,
## how old, then any more to know about him (Facts). `pot` is his potential in words ("" for
## none). `ground` is the face it stands on, PANEL_ALT by default. The name is
## "PlayerName_<id>", the line under it "Detail".
static func who(p: Dictionary, club: String, detail: Array, pot := "", with_plates := true, ground := UiKit.AUTO_COLOUR) -> HBoxContainer:
	var id := str(p.get("id", ""))
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "Who"
	var on := UiKit.PANEL_ALT if ground == UiKit.AUTO_COLOUR else ground
	h.add_child(UiParts.guernsey(int(p.get("num", 0)), UiKit.MUTED if club == "" else UiKit.club_ink(club, on)))
	var words := UiKit.vbox(0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(words)
	var n := UiKit.person_line(GameDB.player_display_name(p))
	n.name = "PlayerName_" + id
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(n)
	if not detail.is_empty():
		words.add_child(Facts.new(detail, UiKit.SECONDARY, UiKit.MUTED if ground == UiKit.AUTO_COLOUR else UiKit.TEXT))
	if with_plates:
		h.add_child(plates(p, pot))
	NameLink.tappable(h, id)
	return h


## A rating on one small line over its bar, for many side by side: what it is, its figure, and
## how much of 100 it is in `ink`.
static func rating_line(what: String, value: int, ink: Color) -> ShareRow:
	return share_line(what, str(value), float(value) / 100.0, ink)


## A figure on one small line over its bar: what it is, the figure, and `share` of the bar in `ink`.
static func share_line(what: String, value: String, share: float, ink: Color) -> ShareRow:
	var r := ShareRow.new(share, ink)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.add_theme_constant_override("margin_bottom", UiKit.Space.SNUG)
	var h := UiKit.hbox(UiKit.Space.TIGHT)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(h)
	var n := UiKit.ellipsis(what, UiKit.SECONDARY, UiKit.TEXT)
	n.name = "Name"
	n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(n)
	var v := UiKit.line(value, UiKit.SECONDARY, UiKit.TEXT, true)
	v.name = "Value"
	h.add_child(v)
	return r


## His rating on its plate, and his potential in words beside it: a rival's is a range, set
## smaller so both plates still fit beside his name, on a plate as tall as the other.
static func plates(p: Dictionary, pot := "") -> HBoxContainer:
	var both := UiParts.rating_plates(int(Rating.ovr(p)))
	if pot != "":
		var t := UiKit.plate(pot, "POT", false, UiKit.NUMBER if pot.length() < 4 else UiKit.H2, UiKit.MUTED)
		t.name = "RowPot"
		t.size_flags_vertical = Control.SIZE_FILL
		(t.get_child(0) as BoxContainer).alignment = BoxContainer.ALIGNMENT_END
		both.add_child(t)
	return both


## A player as the card a deal hangs on: his club's edge, who he is, his top three. The
## caller adds the money, his answer and the buttons to its column, which is "Card".
static func man_card(p: Dictionary, club: String, detail: Array, pot := "") -> PanelContainer:
	var edge := UiKit.MUTED if club == "" else UiKit.club_ink(club, UiKit.PANEL_ALT)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", UiKit.card_box(edge, UiKit.Space.ROOM, UiKit.tinted("row", edge)))
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "Card"
	card.add_child(v)
	v.add_child(who(p, club, detail, pot))
	v.add_child(PlayerSheet.top_three(p, UiKit.SECONDARY, true))
	return card


## The foot of a card: figures at the left, what can be done at the right, on one line
## where it fits and on two at a larger text size.
static func card_foot(figures: Array, actions: Control) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.name = "CardFoot"
	f.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	f.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for one in figures:
		f.add_child(one)
	if actions != null:
		actions.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		f.add_child(actions)
	return f


## Their answer in words, as `verdict` gives it. Where the gauge stands on "Wants a change"
## (`one_change`) it says so too, never that they said no.
static func answer_words(verdict: Dictionary, one_change: bool) -> String:
	var said := str(verdict["reason"])
	return said.replace(" said no: ", " want a change: ") if one_change and not bool(verdict["ok"]) else said


## What a club we are dealing with thinks of the coach, and what that means for a trade with it
## (ClubTies): null when it has no view of him. One that isn't trading with us this off-season says
## that first, and why (Raids).
static func club_view(club: String) -> Label:
	var shut := Raids.shut(GameState, club)
	var said := ClubTies.trade_line(GameState, club, shut)
	if shut:
		said = ("%s %s" % [Raids.refusal(GameState, club, []), said]).strip_edges()
	if said == "":
		return null
	var l := UiKit.lbl(said, UiKit.SECONDARY, UiKit.TEXT, shut)
	l.name = "TradeClubView"
	return l


## Another club's answer to a trade they weighed (GameState.evaluate_trade's `verdict`), drawn
## in the offer gauge's own terms: no, yes with one change (`one_change`, when there is one
## that would do it), or yes. Within "Says no" the pointer stands near the line when their
## words say it is close. No value of theirs is shown: only their answer.
static func trade_gauge(verdict: Dictionary, one_change: bool) -> Control:
	var at := 0.15
	if bool(verdict["ok"]):
		at = 0.85
	elif one_change:
		at = 0.5
	elif str(verdict.get("code", "")) == "trade_value_close":
		at = 0.26
	# The longest words have the widest zone.
	var g := Gauge.new([["Says no", UiKit.BAD.darkened(0.45), 0.3], ["Wants a change", UiKit.KEY, 0.4],
			["Says yes", UiKit.GOOD.darkened(0.45), 0.3]], at)
	g.name = "TradeGauge"
	return g


## Every other club to deal with, `across` to a row: its guernsey, its name and where it is
## in its cycle, `current` ticked. `on_pick` is called with the club's code. With `says`, a
## call that takes a club's code, each says that under its name instead (words, or a line made
## already), and the rows share out the height they are given. The grid is `node`, a club
## "<node>_<code>".
static func club_choice(current: String, across: int, on_pick: Callable, says := Callable(), node := "TradeClubChoice") -> GridContainer:
	var grid := GridContainer.new()
	grid.name = node
	grid.columns = across
	var gap := UiKit.Space.CLOSE if UiKit.text_scale < 1.2 else UiKit.Space.TIGHT
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", gap)
	var more := says.is_valid()
	if more:
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for code in GameDB.active_clubs(GameState.season_year):
		if code == GameState.my_club:
			continue
		var b := UiParts.RowButton.new()
		b.name = "%s_%s" % [node, code]
		b.dress(UiKit.club_ink(code, UiKit.PANEL_ALT), UiKit.PANEL_ALT, UiKit.GAP)
		b.least = 50.0 if across < 3 else 60.0
		if more:
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if code == current:
			UiKit.paint_choice(b, true)
		if more:
			# Six rows of them stand in a low window.
			b.inset(UiKit.Space.ROOM, UiKit.GAP, UiKit.Space.TIGHT)
		b.row.add_theme_constant_override("separation", UiKit.Space.PAD if more else UiKit.GAP)
		b.row.add_child(UiKit.club_marker(code, 40.0 if more else 30.0 if across < 3 else 46.0))
		var v := UiKit.vbox(UiKit.Space.HAIR if more else 0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.row.add_child(v)
		v.add_child(UiKit.fit_line([GameDB.club_name(code), GameDB.club_short(code)], UiKit.NAME if more else UiKit.BODY, UiKit.TEXT, true))
		if more:
			var said: Variant = says.call(code)
			v.add_child(said if said is Control else UiKit.lbl(str(said), UiKit.SECONDARY, UiKit.TEXT))
		else:
			v.add_child(UiKit.ellipsis(TeamRating.category(GameState.club_phase(code)), UiKit.SECONDARY, UiKit.TEXT))
		NewsFront._ignore_mouse(b.row)
		b.pressed.connect(on_pick.bind(code))
		grid.add_child(b)
	return grid


## A small picture of what a line is about (StakeIcons), `side` px across at the normal text.
static func icon(what: String, side: int, ink: Color) -> TextureRect:
	var t := TextureRect.new()
	t.name = "Icon"
	t.texture = StakeIcons.texture(what, UiKit.px(side), ink, UiParts.STAKE_STROKE)
	t.custom_minimum_size = Vector2.ONE * float(UiKit.px(side))
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## UiParts.stakes() with each of its lines named: `gain` and `cost` are
## [[icon, words, when, node name], ...].
static func named_stakes(gain: Array, cost: Array, beside := true) -> BoxContainer:
	var box := UiParts.stakes(gain, cost, beside)
	for side in [["Gain", gain], ["Cost", cost]]:
		for i in (side[1] as Array).size():
			box.get_node(str(side[0])).get_child(i + 1).name = str(side[1][i][3])
	return box


## A choice's two sides from the rules' own sentences: `gain` and `cost` are
## [[sentence, node name], ...]. The first line a sentence makes carries its name.
static func stakes(gain: Array, cost: Array, beside := true) -> BoxContainer:
	var sides := []
	var names := []
	for side in [gain, cost]:
		var lines := []
		var called := []
		for s in side:
			var made := stake_lines(str(s[0]))
			for i in made.size():
				called.append(str(s[1]) if i == 0 else "")
			lines.append_array(made)
		sides.append(lines)
		names.append(called)
	var box := UiParts.stakes(sides[0], sides[1], beside)
	for k in 2:
		var col := box.get_node("Gain" if k == 0 else "Cost")
		for i in (names[k] as Array).size():
			if names[k][i] != "":
				col.get_child(i + 1).name = names[k][i]
	return box


## A rule's own sentence ("Gain: ...", "Consequence: ...") as lines for UiParts.stakes():
## [[icon, words, when], ...]. Every fact in it is kept: what moves is said first, and what
## that hangs on ("if he signs", "30% chance") goes under it.
static func stake_lines(sentence: String) -> Array:
	var t := sentence.strip_edges()
	for mark in ["Gain: ", "Consequence: ", "Cost: "]:
		t = t.trim_prefix(mark)
	var out := []
	for s in t.trim_suffix(".").split(". ", false):
		out.append_array(_facts_of(s))
	return out


## One sentence's lines (stake_lines).
static func _facts_of(s: String) -> Array:
	var words := s
	var when := ""
	var low := s.to_lower()
	if low.begins_with("none: "):
		return [[icon_for(s), "None", s.substr(6)]]
	var odds := RegEx.create_from_string("^([0-9]+%) chance (?:that )?(.+)$").search(s)
	var kept := RegEx.create_from_string("^(\\S+) (of his remaining contract) \\(([0-9]+%)\\) (.+)$").search(s)
	if odds != null:
		when = odds.get_string(1) + " chance"
		words = odds.get_string(2)
	elif kept != null:
		return [["money", "%s %s" % [kept.get_string(1), kept.get_string(4)], "%s %s" % [kept.get_string(3), kept.get_string(2)]]]
	elif (low.begins_with("if ") or low.begins_with("once ") or low.begins_with("only ")) and s.contains(", "):
		when = s.get_slice(", ", 0)
		words = s.substr(when.length() + 2)
	elif s.contains(": "):
		# "he's insulted: it uses 2 of ..." says why first; "nothing stays on your cap: his
		# contract is up" says it last.
		var a := s.get_slice(": ", 0)
		var b := s.substr(a.length() + 2)
		when = a if low.begins_with("he's ") else b
		words = b if low.begins_with("he's ") else a
	elif s.contains(", so "):
		when = s.get_slice(", so ", 0)
		words = s.substr(when.length() + 5)
	elif low.contains(" if "):
		words = s.substr(0, low.find(" if "))
		when = s.substr(low.find(" if ") + 1)
	# Two things in one sentence are two lines: [what joins them, what the second starts with].
	var parts := [words]
	for join in [[", and ", ""], [" and you can't ", "you can't "], [" and his ", "his "]]:
		var cut := words.find(str(join[0]))
		if cut >= 0:
			parts = [words.substr(0, cut), str(join[1]) + words.substr(cut + str(join[0]).length())]
			break
	var out := []
	for w in parts:
		out.append(_fact(str(w), when))
	return out


## One thing that moves, its icon found from its words: a figure in brackets, or after a
## comma, says more about it and joins what it hangs on.
static func _fact(words: String, when: String) -> Array:
	var said := words
	var more := ""
	if said.ends_with(")") and said.contains(" ("):
		more = said.substr(said.find(" (") + 2).trim_suffix(")")
		said = said.substr(0, said.find(" ("))
	elif said.contains(", "):
		more = said.substr(said.find(", ") + 2)
		said = said.substr(0, said.find(", "))
	var under := when if more == "" else (more if when == "" else "%s (%s)" % [when, more])
	return [icon_for(said), said.left(1).to_upper() + said.substr(1), under.left(1).to_lower() + under.substr(1)]


## The icon for what a sentence is about (StakeIcons.OF).
static func icon_for(words: String) -> String:
	var t := words.to_lower()
	var down := t.contains("lower") or t.contains("drops") or t.contains("falls") or t.contains(" fall ") or t.contains(" down")
	for row in [["morale", "morale"], ["loyalty", "loyalty"], ["opinion", "opinion"], ["legs", "legs"], ["tires", "legs"],
			["injur", "injury"], ["first-round pick", "pick"], ["draft", "pick"], ["respect", "respect"], ["authority", "authority"],
			["list spot", "contract"], ["sign", "contract"], ["release", "contract"], ["offers left", "contract"],
			["one more season", "contract"], ["says yes", "contract"], ["retires", "leaves"], ["asks for a trade", "leaves"],
			["ask for a trade", "leaves"], ["$", "money"], ["promise", "promise"], ["cap", "money"],
			["develop", "development"], ["board", "board"]]:
		if t.contains(row[0]):
			var what := str(row[1])
			return what + "-" if down and StakeIcons.OF.has(what + "-") else what
	return "other"


## The amounts of money named in a sentence, in order ("$12.4m signed of a $19.6m cap"):
## a drawing of it is made from what it says.
static func amounts(text: String) -> Array:
	var out := []
	for m in RegEx.create_from_string("\\$([0-9.]+)([km])").search_all(text):
		out.append(roundi(float(m.get_string(1)) * (1000000.0 if m.get_string(2) == "m" else 1000.0)))
	return out
