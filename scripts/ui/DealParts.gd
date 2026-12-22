extends RefCounted
## The money and deal pieces the off-season, the budget and the staff pages are made of:
## a bar of money against its limit, an offer drawn against what he takes, a player as the
## card a deal hangs on, a figure over its word, and the rules' own Gain and Consequence
## sentences as the lines UiParts.stakes() draws. Loaded by path (Deal), as PagedRows is.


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


## An offer drawn against what he takes: under the line that insults him, short of his
## lowest, and from his lowest up, each zone with its word in it; a mark at his ask and a
## pointer at the offer. The zones keep their widths, so each word fits; the pointer moves
## through them as the offer does.
class OfferGauge extends Control:
	## Under this he is insulted.
	var insult := 0
	## From this up he signs.
	var lowest := 0
	## What he asks.
	var ask := 0
	## What we offer.
	var offer := 0
	## Where the two inner lines stand, as shares of the width.
	const AT := [0.24, 0.62]

	func _init(the_insult: int, the_lowest: int, the_ask: int, the_offer: int) -> void:
		insult = the_insult
		lowest = the_lowest
		ask = the_ask
		offer = the_offer
		custom_minimum_size = Vector2(200, 12.0 + UiKit.px(UiKit.FINE) + UiKit.Space.NEAT)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Where an amount stands along the bar.
	func at(amount: int) -> float:
		var top := maxf(float(maxi(ask, lowest)) * 1.12, float(offer) * 1.01)
		if amount < insult:
			var low := float(insult) * 0.75
			return clampf((float(amount) - low) / maxf(1.0, float(insult) - low), 0.0, 1.0) * AT[0] * size.x
		if amount < lowest:
			return lerpf(AT[0], AT[1], float(amount - insult) / maxf(1.0, float(lowest - insult))) * size.x
		return lerpf(AT[1], 1.0, clampf(float(amount - lowest) / maxf(1.0, top - float(lowest)), 0.0, 1.0)) * size.x

	func _draw() -> void:
		var y := 12.0
		var h := size.y - y
		var a: float = roundf(AT[0] * size.x)
		var b: float = roundf(AT[1] * size.x)
		var zones := [[0.0, a - 1.0, UiKit.BAD.darkened(0.45), "Insulted"], [a, b - 1.0, UiKit.KEY, "Says no"],
				[b, size.x, UiKit.GOOD.darkened(0.45), "Signs"]]
		var fs := UiKit.px(UiKit.FINE)
		var font: Font = UiKit.BOLD
		for z in zones:
			var w := float(z[1]) - float(z[0])
			draw_rect(Rect2(z[0], y, w, h), z[2])
			var said := str(z[3])
			var tw := font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(font, Vector2(float(z[0]) + UiKit.Space.CLOSE, y + (h + font.get_ascent(fs) - font.get_descent(fs)) / 2.0),
					said, HORIZONTAL_ALIGNMENT_LEFT, w - UiKit.Space.CLOSE if tw > w else -1.0, fs, UiKit.TEXT)
		var mark := roundf(at(ask))
		draw_rect(Rect2(mark - 1.0, y, 2, h), Color(UiKit.TEXT, 0.55))
		var x := clampf(roundf(at(offer)), 6.0, size.x - 6.0)
		draw_rect(Rect2(x - 1.0, y - 3.0, 3, h + 3.0), UiKit.TEXT)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 6.5, 0), Vector2(x + 7.5, 0), Vector2(x + 0.5, y - 1.0)]), UiKit.TEXT)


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


## Who a deal is about, on one line: his number in his club's ink, his name (a tap anywhere
## on the line opens his profile), who he is under it, and his rating and potential on their
## plates (unless the caller puts them elsewhere). `pot` is his potential in words ("" for
## none). The name is "PlayerName_<id>", the line under it "Detail".
static func who(p: Dictionary, club: String, detail: Array, pot := "", with_plates := true) -> HBoxContainer:
	var id := str(p.get("id", ""))
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "Who"
	var ink := UiKit.MUTED if club == "" else UiKit.club_ink(club, UiKit.PANEL_ALT)
	h.add_child(UiParts.guernsey(int(p.get("num", 0)), ink))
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
		words.add_child(facts(detail))
	if with_plates:
		h.add_child(plates(p, pot))
	NameLink.tappable(h, id)
	return h


## Facts on one line with a dot between them ("Inside midfielder · 26 years old"), going on
## to a second line at a larger text size: none is dropped and none breaks in the middle.
static func facts(bits: Array, fs := UiKit.SECONDARY, ink := UiKit.AUTO_COLOUR) -> HFlowContainer:
	var f := HFlowContainer.new()
	f.name = "Detail"
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_theme_constant_override("h_separation", UiKit.Space.TIGHT)
	f.add_theme_constant_override("v_separation", UiKit.Space.TUCK)
	for i in bits.size():
		f.add_child(UiKit.line(("· " if i > 0 else "") + str(bits[i]), fs, UiKit.MUTED if ink == UiKit.AUTO_COLOUR else ink))
	return f


## His rating on its plate, and his potential in words beside it: a rival's is a range, set
## smaller so both plates still fit beside his name.
static func plates(p: Dictionary, pot := "") -> HBoxContainer:
	var both := UiParts.rating_plates(int(Rating.ovr(p)))
	if pot != "":
		var t := UiKit.plate(pot, "POT", false, UiKit.NUMBER if pot.length() < 4 else UiKit.H2, UiKit.MUTED)
		t.name = "RowPot"
		both.add_child(t)
	return both


## A player as the card a deal hangs on: his club's edge, who he is, his top three. The
## caller adds the money, his answer and the buttons to its column, which is "Card".
static func man_card(p: Dictionary, club: String, detail: Array, pot := "") -> PanelContainer:
	var edge := UiKit.MUTED if club == "" else UiKit.club_ink(club, UiKit.PANEL_ALT)
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", UiKit.card_box(edge, UiKit.Space.ROOM))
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
	f.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	f.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for one in figures:
		f.add_child(one)
	if actions != null:
		actions.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		f.add_child(actions)
	return f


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
	var down := t.contains("lower") or t.contains("drops") or t.contains("falls") or t.contains(" down")
	for row in [["morale", "morale"], ["loyalty", "loyalty"], ["opinion", "opinion"], ["legs", "legs"], ["tires", "legs"],
			["injur", "injury"], ["first-round pick", "pick"], ["draft", "pick"], ["respect", "respect"], ["authority", "authority"],
			["list spot", "contract"], ["sign", "contract"], ["release", "contract"], ["offers left", "contract"],
			["one more season", "contract"], ["says yes", "contract"], ["retires", "leaves"], ["$", "money"], ["cap", "money"],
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
