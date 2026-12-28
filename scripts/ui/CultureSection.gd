class_name CultureSection
extends RefCounted
## Your club's culture, under the leaders in the Captaincy panel (TODO row 100:
## the old Culture sheet moved here). Three strands in words, each on a card of its
## own: what it does for you now and what moves it; then the dated reasons from the
## career behind them. No numbers, no meters: each effect is one football line
## (Culture.effect_line).
##
## Layout: three words about us, and how we got here (director, 2026-10-13).

## Under the title, what culture touches, an icon and a few words each (StakeIcons.OF), and
## what it costs (P-63), true to the effects in data/culture_effects.json: Standards and
## Togetherness cut both ways.
const TOUCHES := [["legs", "How quickly legs recover"], ["role", "Ball won at stoppages"],
		["morale", "How a missed game is taken"], ["contract", "Who stays and who joins"],
		["development", "How fast young players come on"]]
## What it costs, under them.
const COST_LINE := "Let standards slip or the group split and it costs you."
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


## The section, ready to sit under the captaincy spots. `wide` stands the strands
## side by side and the reasons two to a row. Returns a VBox named CaptaincyCulture.
static func build(wide: bool) -> VBoxContainer:
	var club: String = _gs().my_club
	var data := strands(club)
	var sec := UiKit.vbox(UiKit.Space.ROOM)
	sec.name = "CaptaincyCulture"
	sec.add_child(UiKit.spacer(UiKit.Space.HAIR))
	var title := UiKit.section("%s culture" % _short(club))
	title.name = "CultureTitle"
	sec.add_child(title)
	# What it buys and what it costs (P-63).
	sec.add_child(_trade_off(wide))
	var cards: BoxContainer = UiKit.hbox(UiKit.GAP) if wide else UiKit.vbox(UiKit.GAP)
	for d in data:
		cards.add_child(_strand_card(d, club))
	sec.add_child(cards)
	sec.add_child(UiKit.spacer(UiKit.Space.HAIR))
	var how := UiKit.section("How we got here")
	how.name = "CultureHowWeGotHere"
	sec.add_child(how)
	sec.add_child(_dated_list(data, wide))
	return sec


## What culture touches, two abreast on a phone and in one row on a PC, then what it costs.
static func _trade_off(wide: bool) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "CultureTradeOff"
	var grid := GridContainer.new()
	grid.columns = TOUCHES.size() if wide else 2
	grid.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for t in TOUCHES:
		var one := UiParts.stake(str(t[0]), str(t[1]), "", UiKit.label_ink())
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(one)
	v.add_child(grid)
	v.add_child(UiKit.lbl(COST_LINE, UiKit.BODY, UiKit.TEXT))
	return v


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


# --- the section ---------------------------------------------------------

## The room a strand's emblem and name take, so its words start in one place with or
## without the emblem.
const TAG_W := 96.0


## The card for strand d: its emblem over its name, the words for it now beside them
## with what that does for you (bold, only while its band does something), and under
## both what moves it.
static func _strand_card(d: Dictionary, club: String) -> PanelContainer:
	var card := PanelContainer.new()
	card.name = "Strand_" + str(d["id"])
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.add_theme_stylebox_override("panel", UiKit.card_box(Color.TRANSPARENT, UiKit.Space.ROOM))
	var v := UiKit.vbox(UiKit.GAP)
	card.add_child(v)
	var row := UiKit.hbox(UiKit.Space.ROOM)
	v.add_child(row)
	var icon := _icon(str(d["id"]), club)
	var name := UiKit.line(str(d["label"]), UiKit.SECONDARY, UiKit.label_ink(), true)
	name.custom_minimum_size.x = TAG_W
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if icon != null:
		# The emblem sits over the name, in the name's own column, so the
		# words keep the width and the place they have without it. The name is
		# centred under it (director, 2026-10-14: "centre the text beneath the
		# emblem so it doesnt look odd"): one centre line for the two.
		var tag := UiKit.vbox(UiKit.Space.SLIM)
		tag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		tag.add_child(icon)
		tag.add_child(name)
		row.add_child(tag)
	else:
		row.add_child(name)
	var cell := UiKit.vbox(UiKit.Space.THIN)
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var words := UiKit.heading(str(d["words"]), UiKit.SECTION_HEAD)
	words.name = "StrandWords"
	cell.add_child(words)
	var effect := Culture.effect_line(str(d["id"]), int(d["t"]))
	if effect != "":
		var does := UiKit.lbl(effect, UiKit.BODY, UiKit.TEXT, true)
		does.name = "StrandEffect"
		cell.add_child(does)
	row.add_child(cell)
	var moves := UiKit.lbl(Culture.moves_line(str(d["id"])), UiKit.SECONDARY, UiKit.TEXT)
	moves.name = "StrandMoves"
	v.add_child(moves)
	return card


## Every culture event of the strands in data under its year, the newest year first: which
## strand it moved and which way, then what happened. Two to a row when `wide`.
static func _dated_list(data: Array, wide: bool) -> VBoxContainer:
	var items := []
	for d in data:
		# One row per event, in its own year (not a repeat folded into the newest).
		for r in Culture.reasons(_gs().relations, _gs().my_club, str(d["id"])):
			items.append({"y": int(r.get("y", 0)), "up": int(r.get("d", 0)) > 0, "id": str(d["id"]),
					"label": str(d["label"]), "text": Culture.event_text(str(d["label"]), r)})
	var order := range(items.size())
	order.sort_custom(func(a, b): return int(items[a]["y"]) > int(items[b]["y"]) \
			or (int(items[a]["y"]) == int(items[b]["y"]) and a < b))
	var v := UiKit.vbox(UiKit.Space.PAD)
	v.name = "CultureReasons"
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if items.is_empty():
		v.add_child(UiKit.lbl("Nothing has moved it yet.", UiKit.BODY, UiKit.TEXT))
	var year := -1
	var grid: GridContainer = null
	for i in order:
		var it: Dictionary = items[i]
		if int(it["y"]) != year:
			year = int(it["y"])
			var yr := UiKit.subhead(str(year))
			yr.name = "CultureYear_%d" % year
			v.add_child(yr)
			grid = GridContainer.new()
			grid.columns = 2 if wide else 1
			grid.add_theme_constant_override("h_separation", UiKit.Space.WIDER)
			grid.add_theme_constant_override("v_separation", UiKit.Space.PAD)
			v.add_child(grid)
		grid.add_child(_event(it))
	return v


## One event: an arrow for the way it moved, the strand it moved in bold, and what happened
## under it. The arrow is green or red for Standards and Togetherness; Ambition is neither good
## nor bad, so its arrow is plain.
static func _event(it: Dictionary) -> HBoxContainer:
	var up := bool(it["up"])
	var moved := "%s %s" % [it["label"], "rose" if up else "fell"]
	var ink := UiKit.TEXT if str(it["id"]) == "ambition" else (UiKit.GOOD if up else UiKit.BAD)
	var row := UiKit.hbox(UiKit.GAP)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var mark := UiKit.line("▲" if up else "▼", UiKit.BODY, ink, true)
	mark.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(mark)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	words.add_child(UiKit.line(moved, UiKit.BODY, UiKit.TEXT, true))
	words.add_child(UiKit.lbl(_plain_case(str(it["text"]).trim_suffix(" %s." % moved)), UiKit.BODY, UiKit.TEXT))
	return row


## A reason with a group of players named in it as a sentence names them: the event is written
## with a capital on every word ("A Group Of Senior Players").
static func _plain_case(text: String) -> String:
	for kind in Factions.kinds():
		var group := str(Factions.kind_cfg(str(kind)).get("group_word", ""))
		var at := text.findn(group) if group != "" else -1
		if at < 0:
			continue
		var from := at + group.length()
		text = text.substr(0, at + 1) + group.substr(1) + text.substr(from).to_lower()
	return text
