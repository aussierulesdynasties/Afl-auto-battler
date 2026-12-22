class_name CultureSection
extends RefCounted
## Your club's culture, under the leaders in the Captaincy panel (TODO row 100:
## the old Culture sheet moved here). Three strands in words, what each does for
## you now and what moves it, and the dated reasons from the career behind them.
## No numbers, no meters: each effect is one football line (Culture.effect_line).
##
## Layout: three words about us, and how we got here (director, 2026-10-13).

## Under the title, what culture touches and what it costs (P-63), true to the
## effects in data/culture_effects.json: Standards and Togetherness cut both ways.
const TRADE_OFF_LINE := "Culture tilts your list: how quickly legs recover, how much ball the group wins at stoppages and how players take a missed game, who stays and joins, and how fast young players come on. Let standards slip or the group split and it costs you."
## The strand emblems: a square this size, tinted this far towards the club's colour.
const ICON := 48.0
## How far the strand emblems are tinted toward the club's colour.
const ICON_TINT := 0.55
## Where the emblems live: <id>.png per strand (a test points this elsewhere).
static var icon_dir := "res://assets/ui/culture"

## The autoloads by node, as UiKit does (their names are not known when this compiles).
static func _gs():
	return Engine.get_main_loop().root.get_node("GameState")


## The club's short name.
static func _short(club: String) -> String:
	return str(Engine.get_main_loop().root.get_node("GameDB").club_short(club))


## The section, ready to sit under the captaincy spots. `wide` puts the dated
## reasons beside the strands. Returns a VBox named CaptaincyCulture.
static func build(wide: bool) -> VBoxContainer:
	var club: String = _gs().my_club
	var data := strands(club)
	var lead := _lead(club)
	var ink := _ink(club)
	var sec := UiKit.vbox(0)
	sec.name = "CaptaincyCulture"
	sec.add_child(UiKit.spacer(UiKit.SECTION))
	sec.add_child(_rule(lead))
	sec.add_child(UiKit.spacer(UiKit.Space.ROOM))
	var mark := UiKit.hbox(UiKit.GAP)
	mark.add_child(UiKit.club_marker(club, 28.0))
	var mark_name := UiKit.lbl("%s culture" % _short(club), 22, UiKit.TEXT, true)
	mark_name.name = "CultureTitle"
	mark_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mark.add_child(mark_name)
	sec.add_child(mark)
	sec.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	# What it costs and what it buys, in one line (P-63).
	var plain := UiKit.lbl(TRADE_OFF_LINE, UiKit.SECONDARY, UiKit.TEXT)
	plain.name = "CultureTradeOff"
	plain.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sec.add_child(plain)
	sec.add_child(UiKit.spacer(UiKit.Space.LOOSE))
	# The statement: three phrases as one, the strand's name small beside each.
	var statement := UiKit.vbox(UiKit.Space.SPREAD if wide else UiKit.Space.WIDE)
	for d in data:
		statement.add_child(_strand_row(d, club, ink, wide))
	var reasons := _dated_list(data, ink, lead)
	var how := UiKit.lbl("How we got here", UiKit.HEADING, UiKit.TEXT, true)
	how.name = "CultureHowWeGotHere"
	if wide:
		var cols := UiKit.hbox(UiKit.Space.APART)
		statement.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cols.add_child(statement)
		var right := UiKit.vbox(UiKit.Space.ROOM)
		right.custom_minimum_size.x = 320.0
		right.add_child(how)
		right.add_child(_rule(lead))
		right.add_child(reasons)
		cols.add_child(right)
		sec.add_child(cols)
	else:
		sec.add_child(statement)
		sec.add_child(UiKit.spacer(UiKit.Space.WIDER))
		sec.add_child(how)
		sec.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		sec.add_child(_rule(lead))
		sec.add_child(UiKit.spacer(UiKit.GAP))
		sec.add_child(reasons)
	return sec


## The strands as the section shows them: id, label, words, the reasons
## (grouped, newest first) and the newest one as a sentence.
static func strands(club: String) -> Array:
	var out := []
	for s in Culture.STRANDS:
		var id := str(s[0])
		var label := str(s[1])
		var t := Culture.value(_gs().relations, club, id)
		var reasons := Culture.grouped(_gs().relations, club, id)
		var words := Culture.words(id, t)
		if words == "":
			var latest := int(reasons[0]["latest"]) if not reasons.is_empty() else 0
			words = Culture.quiet_words(latest, not reasons.is_empty())
		out.append({"id": id, "label": label, "t": t, "words": words, "reasons": reasons,
				"recent": Culture.group_text(label, reasons[0]) if not reasons.is_empty() else ""})
	return out


# --- colour --------------------------------------------------------------

## The club's colour as type on the dark page: lifted until it reads at 4.5:1,
## and plain TEXT for a red club, so it can never be mistaken for BAD.
static func _ink(club: String) -> Color:
	var c := UiKit.club_vivid(club)
	var n := 0
	while UiKit.contrast(c, UiKit.BG) < 4.5 and n < 14:
		c = c.lerp(UiKit.TEXT, 0.12)
		n += 1
	if c.s > 0.35 and (c.h < 0.07 or c.h > 0.96):
		return UiKit.TEXT
	return c


## The club's colour as atmosphere: a rule, a wash.
static func _lead(_club: String) -> Color:
	return UiKit.team_colour()


## A club colour lifted until it reads against the page at `ratio`.
static func _lift(c: Color, ratio := 3.0) -> Color:
	var n := 0
	while UiKit.contrast(c, UiKit.BG) < ratio and n < 14:
		c = c.lerp(UiKit.TEXT, 0.12)
		n += 1
	return c


## A thin rule in a lifted shade of col, h pixels high, that takes no taps.
static func _rule(col: Color, h := 2) -> ColorRect:
	var r := ColorRect.new()
	r.color = _lift(col)
	r.custom_minimum_size = Vector2(0, h)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## The strand's emblem (a whistle, a handshake, a cup): a grey render the club's
## colour tints, over the strand's name. Null when the art is not there.
static func _icon(id: String, club: String) -> TextureRect:
	var path := "%s/%s.png" % [icon_dir, id]
	if not ResourceLoader.exists(path):
		return null
	var t := TextureRect.new()
	t.name = "StrandIcon"
	t.texture = load(path)
	t.custom_minimum_size = Vector2(ICON, ICON)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.modulate = emblem_tint(club)
	return t


## A light wash of the club's colour over the grey emblem, so the three carry
## the club: its hand-picked ink (UiKit.club_ink: the Bulldogs' blue), or its
## second ink when the first is red (Melbourne's navy), because a red emblem
## beside the words could read as a warning. A club with no ink but red and
## white stays plain.
static func emblem_tint(club: String) -> Color:
	var ink := UiKit.club_name_colour(UiKit.club_ink(club))
	if ink == UiKit.TEXT:
		ink = UiKit.club_name_colour(UiKit.club_ink_second(club))
	return Color.WHITE.lerp(ink, ICON_TINT)


## Under a strand's headline: what it does now (bold, only while its band does
## something) and what moves it.
static func _what_it_does(d: Dictionary, parent: Control) -> void:
	var effect := Culture.effect_line(str(d["id"]), int(d["t"]))
	if effect != "":
		var does := UiKit.lbl(effect, UiKit.SECONDARY, UiKit.TEXT, true)
		does.name = "StrandEffect"
		parent.add_child(does)
	var moves := UiKit.lbl(Culture.moves_line(str(d["id"])), UiKit.SECONDARY, UiKit.TEXT)
	moves.name = "StrandMoves"
	parent.add_child(moves)


# --- the section ---------------------------------------------------------

## The row for strand d: its emblem, its name and its words.
static func _strand_row(d: Dictionary, club: String, ink: Color, wide: bool) -> HBoxContainer:
	var row := UiKit.hbox(UiKit.Space.LOOSE)
	row.name = "Strand_" + str(d["id"])
	var icon := _icon(str(d["id"]), club)
	var name := UiKit.lbl(str(d["label"]), UiKit.SECONDARY, ink, true)
	name.custom_minimum_size.x = 104.0
	name.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if icon != null:
		# The emblem sits over the name, in the name's own column, so the
		# words keep the width and the place they have without it. The name is
		# centred under it (director, 2026-10-14: "centre the text beneath the
		# emblem so it doesnt look odd"): one centre line for the two.
		var tag := UiKit.vbox(UiKit.Space.TIGHT)
		tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_child(icon)
		tag.add_child(name)
		row.add_child(tag)
	else:
		row.add_child(name)
	var cell := UiKit.vbox(UiKit.Space.TIGHT)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var words := UiKit.heading(str(d["words"]), 28 if wide else 24)
	words.name = "StrandWords"
	cell.add_child(words)
	_what_it_does(d, cell)
	row.add_child(cell)
	return row


## Every culture event of the strands in data, one row each, newest year first.
static func _dated_list(data: Array, ink: Color, lead: Color) -> VBoxContainer:
	var items := []
	for d in data:
		# One row per event, in its own year (not a repeat folded into the newest).
		for r in Culture.reasons(_gs().relations, _gs().my_club, str(d["id"])):
			items.append({"y": int(r.get("y", 0)), "label": str(d["label"]), "text": Culture.event_text(str(d["label"]), r)})
	var order := range(items.size())
	order.sort_custom(func(a, b): return int(items[a]["y"]) > int(items[b]["y"]) \
			or (int(items[a]["y"]) == int(items[b]["y"]) and a < b))
	var v := UiKit.vbox(UiKit.Space.COLUMN)
	v.name = "CultureReasons"
	if items.is_empty():
		v.add_child(UiKit.lbl("Nothing has moved it yet.", UiKit.BODY, UiKit.TEXT))
	for i in order:
		var it: Dictionary = items[i]
		var row := UiKit.hbox(UiKit.Space.PAD)
		var tick := ColorRect.new()
		tick.color = _lift(lead)
		tick.custom_minimum_size = Vector2(3, 0)
		row.add_child(tick)
		var yr := UiKit.lbl(str(it["y"]), UiKit.NAME, UiKit.TEXT, true)
		yr.custom_minimum_size.x = 48.0
		yr.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(yr)
		var col := UiKit.vbox(UiKit.Space.SLIM)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(UiKit.lbl(str(it["label"]), UiKit.SECONDARY, ink, true))
		col.add_child(UiKit.lbl(str(it["text"]), UiKit.BODY, UiKit.TEXT))
		row.add_child(col)
		v.add_child(row)
	return v
