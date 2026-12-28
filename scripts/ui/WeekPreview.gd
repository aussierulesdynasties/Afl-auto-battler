class_name WeekPreview
extends RefCounted
## This week: what the match rests on, from the side as arranged now - who meets whom and
## where, the two sides line by line, the assistant's report, our own news and the papers'
## tips. Facts, never a verdict. One builder for every place it shows: the match preview, its
## own step between Play match and the setup (director, 2026-11-07), and Team selection's week
## column beside the oval on a wide screen (our own news only). The report opens over `host`.

## The control the report opens over.
var host: Control
## false on Team selection (director, 2026-11-11: "the assistant report doesnt
## need to live here. put the unselected players there"): only our own news;
## the rest stays on the match preview.
var with_report := true
## The report while it is open over host.
var _overlay: Control
## The names to colour, built by _names.
var _name_index := {}
## The club, opponent and list size _name_index was built for.
var _name_key := ""

## A guernsey on the board of the two clubs: on a phone, in a low PC window, on a PC.
const CREST := 64.0
const CREST_LOW := 52.0
const CREST_PC := 84.0
## The room between the two clubs for which match it is and where: on a phone, on a PC.
const HEAD_W := 100.0
const HEAD_W_PC := 208.0
## The room for a side's place and word at its end of a line: on a phone and in a low PC window, on a PC.
const END_W := 68.0
const END_W_PC := 84.0
## A PC window lower than this sets the page tighter.
const LOW := 600.0
## A PC window narrower than this has no room for a third column.
const THREE_COLUMNS := 900.0
## What stands over and under the columns of a PC page besides the board and Continue: the window's edge,
## the title and the air between them.
const AROUND := 92.0
## What the team sheet says of a man, shorter, where half a column is narrow.
const SHORT_NOTES := {"first game this season": "First game", "banned for the season": "Season ban"}


## A preview over `on`.
func _init(on: Control) -> void:
	host = on


## The page itself, filled.
func page() -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "WeekPage"
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill(v)
	return v


## Fills `v`: on a phone one column, on a PC the board of the two clubs over columns.
func fill(v: VBoxContainer) -> void:
	var nxt := _upcoming()
	if not with_report or nxt.is_empty():
		v.add_theme_constant_override("separation", UiKit.Space.ROOM if _roomy() else UiKit.Space.COLUMN)
		var own := _notes_box()
		if own != null:
			v.add_child(own)
		return
	v.add_theme_constant_override("separation", UiKit.GAP)
	var code := str(nxt["code"])
	v.add_child(_club_sides(code, nxt))
	if _roomy():
		_fill_wide(v, code)
		return
	var rows := GameState.my_head_to_head(code)
	v.add_child(_lines_head(rows))
	v.add_child(_head_to_head(rows, code))
	v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	v.add_child(_report_link(code))
	var notes := _notes_box()
	if notes != null:
		v.add_child(UiKit.section("Our side"))
		v.add_child(notes)
	var tips := _tips_view()
	if tips != null:
		v.add_child(tips)


## Under the board on a PC window: the two sides line by line at the left; at the right the tips, our own
## news and the way to the report. A week with more news than fits under the tips has it, and the report, in
## a column of its own. The lines and the tips share the page's height, so at 1280x720 and at 960x540 it
## is one page: nothing scrolls and no half stands empty.
func _fill_wide(v: VBoxContainer, code: String) -> void:
	var low := UiKit.hbox(UiKit.Space.BROAD)
	low.name = "WeekLow"
	low.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(low)
	var rows := GameState.my_head_to_head(code)
	var lines := _column("WeekLines", 1.5)
	lines.add_child(_lines_head(rows))
	lines.add_child(_head_to_head(rows, code))
	low.add_child(lines)
	var papers := _column("WeekPapers", 1.0)
	low.add_child(papers)
	var rest := papers
	var notes := _notes_box()
	var tips := _tips_view()
	if tips != null and notes != null and not _holds(tips, notes):
		# More news: each tip on one line first, then a column for the news.
		tips.free()
		tips = _tips_view(true)
		if not _holds(tips, notes) and UiKit.view_width(host) >= THREE_COLUMNS:
			tips.free()
			tips = _tips_view()
			rest = _column("WeekRest", 0.9)
			low.add_child(rest)
	if tips != null:
		papers.add_child(tips)
	if notes != null:
		rest.add_child(UiKit.section("Our side"))
		rest.add_child(notes)
	rest.add_child(UiKit.spacer(UiKit.Space.SNUG))
	rest.add_child(_report_link(code))


## Whether the column beside the lines holds `tips` with `notes`, our news, and the way to the report
## under them in the height a PC page has.
func _holds(tips: Control, notes: Control) -> bool:
	var width := (UiKit.view_width(host) - 3.0 * UiKit.Space.BROAD) / 2.5
	var room := UiKit.view_height(host) - AROUND - _crest_size() - UiKit.Space.WIDE - (44.0 if _low() else 52.0)
	var under := UiKit.section_height() + UiKit.Space.ROOM + UiKit.Space.SNUG + 48.0 * UiKit.text_scale + 4.0 * UiKit.GAP
	return tips.get_combined_minimum_size().y + under + _notes_tall(notes, width) <= room


## How tall our news stands in a column `width` wide: a paragraph before it is laid out doesn't know.
func _notes_tall(notes: Control, width: float) -> float:
	var fs := UiKit.px(UiKit.BODY)
	var tall := 0.0
	for said: String in notes.get_meta("said"):
		# A fifth more for the air between two lines of a paragraph.
		tall += 1.2 * UiKit.FONT.get_multiline_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, width - UiKit.Space.LOOSE, fs).y
		tall += UiKit.Space.CLOSE
	var sheet := notes.get_node_or_null("TeamChanges") as Control
	return tall + (sheet.get_combined_minimum_size().y if sheet != null else 0.0)


## A column of the PC page, `share` wide beside the others.
func _column(node_name: String, share: float) -> VBoxContainer:
	var c := UiKit.vbox(UiKit.GAP)
	c.name = node_name
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = share
	return c


## True on a wide or tall screen (ScreenLayout.roomy).
func _roomy() -> bool:
	return ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host))


## True in a PC window with little height.
func _low() -> bool:
	return _roomy() and UiKit.view_height(host) < LOW


## True in a PC window with the height for larger type.
func _large() -> bool:
	return _roomy() and UiKit.view_height(host) >= LOW


## The match the page is about: "code", the opponent, and where. In the finals, which
## GameState.my_next_opponent leaves out, "final" is what it is called and "ground" where.
func _upcoming() -> Dictionary:
	var nxt := GameState.my_next_opponent()
	if not nxt.is_empty() or GameState.season == null:
		return nxt
	var m := MatchKickoff.upcoming_match()
	if m.is_empty():
		return {}
	return {"code": m["away"] if str(m["home"]) == GameState.my_club else m["home"],
			"final": str(m["label"]), "ground": str(m.get("venue", ""))}


# ---------------------------------------------------------------------------
# The two clubs
# ---------------------------------------------------------------------------
## The match as a board: each club's colours fill its half, with its guernsey, its name and a bar
## of its ink along the foot, ours at the left as on the hub; between them which match it is and
## where. The bars under it are in the same two inks.
func _club_sides(opp: String, nxt: Dictionary) -> PanelContainer:
	var band := PanelContainer.new()
	band.name = "WeekClubs"
	band.add_theme_stylebox_override("panel", UiKit.style(Color.TRANSPARENT, 0, UiKit.RADIUS))
	band.clip_contents = true
	band.mouse_filter = Control.MOUSE_FILTER_PASS
	band.add_child(ClubDuel.new().setup(GameState.my_club, opp, 0.45))
	var halves := UiKit.hbox(0)
	band.add_child(halves)
	var inks: Array = UiKit.club_ink_pair(GameState.my_club, opp)
	var full := _roomy() and _full_names_fit([GameState.my_club, opp])
	halves.add_child(_club_side("mine", GameState.my_club, inks[0], full))
	halves.add_child(_club_side("theirs", opp, inks[1], full))
	var mid := CenterContainer.new()
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid.add_child(_heading(nxt))
	band.add_child(mid)
	return band


## The size of a club's name on the board.
func _name_size() -> int:
	return UiKit.TITLE if _low() or not _roomy() else UiKit.RATING


## A guernsey's size on the board.
func _crest_size() -> float:
	return CREST_LOW if _low() else (CREST_PC if _roomy() else CREST)


## True when a PC's board has room for both clubs' full names: both are said in full, or neither.
func _full_names_fit(codes: Array) -> bool:
	var room := (UiKit.view_width(host) - 2.0 * UiKit.Space.BROAD - HEAD_W_PC * UiKit.text_scale) / 2.0
	room -= _crest_size() + UiKit.Space.COLUMN + UiKit.Space.PAD
	for code: String in codes:
		if UiKit.DISPLAY.get_string_size(GameDB.club_name(code), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(_name_size())).x > room:
			return false
	return true


## One club's half of the board (`side` "mine" or "theirs"), clear of the middle: on a phone its
## name under its guernsey, on a PC beside it with the guernsey toward the middle; `full`: by its
## whole name.
func _club_side(side: String, code: String, ink: Color, full: bool) -> VBoxContainer:
	var half := UiKit.vbox(0)
	half.name = "ClubSide_" + side
	half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	half.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := MarginContainer.new()
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var clear := roundi((HEAD_W_PC if _roomy() else HEAD_W) * UiKit.text_scale / 2.0)
	pad.add_theme_constant_override("margin_left", UiKit.Space.PAD if side == "mine" else clear)
	pad.add_theme_constant_override("margin_right", clear if side == "mine" else UiKit.Space.PAD)
	pad.add_theme_constant_override("margin_top", UiKit.Space.CLOSE if _low() else UiKit.Space.ROOM)
	pad.add_theme_constant_override("margin_bottom", UiKit.Space.CLOSE)
	half.add_child(pad)
	var crest := UiKit.club_marker(code, _crest_size())
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crest.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var nm := UiKit.fit_line(PackedStringArray([GameDB.club_name(code) if full else GameDB.club_short(code)]), _name_size(), Color.WHITE)
	nm.name = "ClubName"
	nm.add_theme_font_override("font", UiKit.DISPLAY)
	ClubDuel.on_colour(nm)
	nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var content: BoxContainer = UiKit.hbox(UiKit.Space.COLUMN) if _roomy() else UiKit.vbox(UiKit.Space.SLIM)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(crest)
	content.add_child(nm)
	if not _roomy():
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	elif side == "mine":
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		content.move_child(nm, 0)
	pad.add_child(content)
	var bar := ColorRect.new()
	bar.name = "ClubBar"
	bar.color = ink
	bar.custom_minimum_size = Vector2(0, 4)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	half.add_child(bar)
	return half


## Which match it is over where it is played: "Round 5" and "Away"; Gather Round names the event
## and the host ground (rule 2.38: at home only for a club at its own ground), a final its ground.
func _heading(nxt: Dictionary) -> VBoxContainer:
	var what := str(nxt.get("final", ""))
	var where := ""
	if what != "":
		where = GameDB.ground_shown(str(nxt["ground"]))
	else:
		what = GameState.season.round_name(GameState.season.round_index)
		where = "At home" if str(nxt["venue"]) == "home" else "Away"
		if nxt.has("event"):
			where = "%s at %s" % [str(nxt["event"]), GameDB.ground_shown(str(nxt["ground"]))]
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "WeekHeading"
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.custom_minimum_size.x = (HEAD_W_PC - UiKit.Space.WIDE if _roomy() else HEAD_W - UiKit.GAP) * UiKit.text_scale
	var name_l := UiKit.heading(what, UiKit.HEADING if _low() or not _roomy() else UiKit.TITLE)
	name_l.name = "WeekRound"
	var where_l := UiKit.lbl(where, UiKit.BODY, Color.WHITE, true)
	where_l.name = "WeekWhere"
	for l: Label in [name_l, where_l]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ClubDuel.on_colour(l)
		v.add_child(l)
	name_l.add_theme_color_override("font_color", UiKit.HEAD)
	return v


# ---------------------------------------------------------------------------
# Line by line
# ---------------------------------------------------------------------------
## The heading over the comparison; what its places are out of stands beside it.
func _lines_head(rows: Array) -> Control:
	var of := int((rows[0] as Dictionary).get("n", 0)) if not rows.is_empty() else 0
	return UiKit.section_row("Line by line", "Rank out of %d clubs" % of if of > 0 else "", "Rank of %d" % of if of > 0 else "")


## The two sides line by line as one drawing: the overall team rank first, then every line, each
## side's league rank beside its word (director, 2026-11-07: "show every line and overall team
## rank too"). On a PC the lines share the height the page has.
func _head_to_head(rows: Array, opp: String) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.TIGHT if _low() else UiKit.Space.PAD)
	v.name = "HeadToHead"
	if _roomy():
		v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var inks: Array = UiKit.club_ink_pair(GameState.my_club, opp)
	for row: Dictionary in rows:
		v.add_child(_h2h_row(row, inks))
	return v


## One line: our place and word at the left end, theirs at the right, and between them what is
## compared over two bars that meet in the middle, each in its club's ink and as long as the
## place is high: a whole half for the league's best, a sliver for its last.
func _h2h_row(row: Dictionary, inks: Array) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.PAD)
	h.name = "H2H_" + str(row["key"])
	h.set_meta("plain", str(row["text"]))
	if _roomy():
		h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var mid := UiKit.vbox(UiKit.Space.TIGHT)
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var what := UiKit.line(str(row["label"]), UiKit.NAME if _large() else UiKit.BODY, UiKit.TEXT, true)
	what.name = "What"
	what.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(what)
	var bar := MatchStatsView.DuelBar.new()
	bar.name = "Bar"
	var n := maxf(1.0, float(row["n"]))
	bar.set_shares((n + 1.0 - float(row["mine_rank"])) / n, (n + 1.0 - float(row["theirs_rank"])) / n, inks)
	bar.custom_minimum_size.y = (14.0 if str(row["key"]) == "overall" else 8.0) + (4.0 if _large() else 0.0)
	mid.add_child(bar)
	h.add_child(_h2h_end(row, "mine", inks[0]))
	h.add_child(mid)
	h.add_child(_h2h_end(row, "theirs", inks[1]))
	return h


## One side's end of a line: its place in the league, painted, over its word in the club's ink
## (the overall row has no word).
func _h2h_end(row: Dictionary, side: String, ink: Color) -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.custom_minimum_size.x = ceilf((END_W_PC if _large() else END_W) * UiKit.text_scale)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var turn := HORIZONTAL_ALIGNMENT_LEFT if side == "mine" else HORIZONTAL_ALIGNMENT_RIGHT
	var place := UiKit.figure(GameState.ordinal(int(row[side + "_rank"])), UiKit.RATING if _large() else UiKit.NUMBER)
	place.name = "H2H_" + side
	place.horizontal_alignment = turn
	v.add_child(place)
	if row.has(side + "_word"):
		var word := str(row[side + "_word"])
		var w := UiKit.line(word.left(1).to_upper() + word.substr(1), UiKit.BODY if _large() else UiKit.SECONDARY,
				UiKit.club_name_colour(ink), true)
		w.name = "H2HWord_" + side
		w.horizontal_alignment = turn
		v.add_child(w)
	return v


# ---------------------------------------------------------------------------
# The tips
# ---------------------------------------------------------------------------
## The papers' tips for this match (Tipping, director 2026-11-21): how the panel splits, then who
## each journalist tips to win and by how much, a row each, the pick beside its guernsey in its
## club's ink; on a PC the rows share the height the page has. `brief`: a row is one line. null with no
## match to tip.
func _tips_view(brief := false) -> Control:
	var m := MatchKickoff.upcoming_match()
	var tips := GameState.match_tips(m)
	if tips.is_empty():
		return null
	var h := str(m["home"])
	var a := str(m["away"])
	var opp := a if h == GameState.my_club else h
	var inks: Array = UiKit.club_ink_pair(GameState.my_club, opp)
	var ink := {GameState.my_club: inks[0], opp: inks[1]}
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "Tips"
	var title := UiKit.section("The tips")
	title.name = "TipsTitle"
	box.add_child(title)
	var t := Tipping.tally(tips, h, a)
	var lead := h if int(t[h]) > int(t[a]) else a
	var head := UiKit.fit_line(PackedStringArray([Tipping.headline(tips, {h: GameDB.club_name(h), a: GameDB.club_name(a)}),
			Tipping.headline(tips, {h: GameDB.club_short(h), a: GameDB.club_short(a)})]), UiKit.NAME, UiKit.club_name_colour(ink[lead]), true)
	head.name = "TipsHeadline"
	box.add_child(head)
	brief = brief or _low()
	var fs := UiKit.NAME if _large() and not brief else UiKit.BODY
	var rows := UiKit.vbox(UiKit.Space.SLIM if _low() else UiKit.Space.TIGHT)
	rows.name = "TipsPanel"
	box.add_child(rows)
	if _roomy():
		box.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The picks are one column, as wide as the widest.
	var pick_w := 0.0
	for tip in tips:
		pick_w = maxf(pick_w, UiKit.BOLD.get_string_size(_tip_said(tip), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)
	for tip in tips:
		if rows.get_child_count() > 0:
			rows.add_child(UiKit.rule())
		rows.add_child(_tip_row(tip, ink, ceilf(pick_w) + 1.0, fs, brief))
	return box


## One journalist's tip at type size `fs`: who and for which paper, then the club picked and by how much.
## `brief`: his paper beside his name, where there is room for it, instead of under it.
func _tip_row(tip: Dictionary, ink: Dictionary, pick_w: float, fs: int, brief: bool) -> HBoxContainer:
	var pick := str(tip["pick"])
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "Tip_" + str(tip["journalist"])
	row.set_meta("pick", pick)
	row.set_meta("margin", int(tip["margin"]))
	if _roomy():
		row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var who: BoxContainer = UiKit.hbox(UiKit.GAP) if brief else UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(UiKit.line(str(tip["name"]), fs, UiKit.TEXT, true))
	var paper := UiKit.fit_line(PackedStringArray([str(tip["outlet"]), ""]), UiKit.SECONDARY, UiKit.MUTED)
	paper.name = "TipOutlet"
	who.add_child(paper)
	row.add_child(who)
	# The pick's guernsey, so two clubs in like colours (Eagles, Tigers) read apart at a glance.
	var crest := UiKit.club_marker(pick, 20.0 if _low() else (34.0 if fs == UiKit.NAME else 26.0))
	crest.name = "TipCrest"
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)
	var said := UiKit.line(_tip_said(tip), fs, UiKit.club_name_colour(ink[pick]), true)
	said.name = "TipPick"
	said.custom_minimum_size.x = pick_w
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(said)
	return row


## "Demons by 13": the pick and the margin.
func _tip_said(tip: Dictionary) -> String:
	return "%s by %d" % [GameDB.club_short(str(tip["pick"])), int(tip["margin"])]


# ---------------------------------------------------------------------------
# Our own news
# ---------------------------------------------------------------------------
## What the week says about our own people, a point each: who is hurt, who reaches a milestone,
## what was promised, and the team sheet's ins and outs (on the preview as a table). Its sentences are its
## "said". null when there is nothing to say.
func _notes_box() -> VBoxContainer:
	var notes := UiKit.vbox(UiKit.Space.CLOSE)
	notes.name = "WeekNotes"
	var said := PackedStringArray()
	# A key player already on the team sheet's outs is said there, once.
	var sheet_outs := {}
	for o in GameState.week_changes()["outs"]:
		sheet_outs[str(o["id"])] = true
	for f in GameState.my_week_notes():
		if sheet_outs.has(str(f.get("player_id", ""))):
			continue
		# Only an injury is bad news; a milestone is a fact like any other.
		var bad := str(f.get("key", "")) == "own_injury"
		var words := _para(str(f["text"]), UiKit.BAD if bad else UiKit.TEXT)
		notes.add_child(UiParts.point(words, UiKit.BAD if bad else UiKit.label_ink()))
		said.append(str(f["text"]))
	# What we have promised: one line for each run a player was given, said as a fact (Backing).
	# Not part of the outs: a promise to a player who is out still stands, and the line says it waits.
	for f in GameState.backing_notes():
		var promise := _para(str(f["text"]))
		promise.name = "Backing_" + str(f["player_id"])
		notes.add_child(UiParts.point(promise))
		said.append(str(f["text"]))
	# The team sheet: who is in and who is out since our last match, and why.
	var changes := GameState.week_changes_text()
	if changes != "" and with_report:
		notes.add_child(_team_sheet(changes))
	elif changes != "":
		var sheet := UiKit.vbox(UiKit.Space.CLOSE)
		sheet.name = "TeamChanges"
		sheet.set_meta("plain", changes)
		var cut := changes.find("Outs: ")
		for part: String in [changes.left(cut).strip_edges() if cut > 0 else changes, changes.substr(cut) if cut > 0 else ""]:
			if part != "":
				sheet.add_child(UiParts.point(_para(part)))
		notes.add_child(sheet)
	if notes.get_child_count() > 0:
		notes.set_meta("said", said)
		return notes
	notes.free()
	return null


## The team sheet since our last match as a table: who comes in at the left and, level with him, the man he
## comes in for with why he is out. `plain` is the same in sentences.
func _team_sheet(plain: String) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "TeamChanges"
	v.set_meta("plain", plain)
	var changes := GameState.week_changes()
	var out := {}
	for o: Dictionary in changes["outs"]:
		out[str(o["id"])] = str(o["why"])
	v.add_child(_pair(_sheet_head("In" if not (changes["ins"] as Array).is_empty() else ""), _sheet_head("Out" if not out.is_empty() else "")))
	for i: Dictionary in changes["ins"]:
		var place := str(i["for"])
		v.add_child(_pair(_sheet_man(str(i["id"]), str(i["note"])), _sheet_man(place if out.has(place) else "", str(out.get(place, "")))))
		out.erase(place)
	for id: String in out:
		v.add_child(_pair(_sheet_man("", ""), _sheet_man(id, str(out[id]))))
	return v


## Two halves of a row of the team sheet.
func _pair(left: Control, right: Control) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	for c: Control in [left, right]:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(c)
	return h


## A heading over one half of the team sheet.
func _sheet_head(word: String) -> Label:
	return UiKit.line(word, UiKit.SECONDARY, UiKit.HEAD, true)


## A man on the team sheet: his guernsey number, his name and, under it, what is said of him ("Debut",
## "Injured, 3 wks"). Nothing for no `id`.
func _sheet_man(id: String, note: String) -> Control:
	if id == "":
		return UiKit.spacer(0)
	var p := GameState.list_player(id)
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.add_child(UiParts.guernsey(int(p.get("num", 0)), UiKit.club_ink(GameState.my_club)))
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	who.add_child(UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY, UiKit.TEXT, true))
	if note != "":
		var says := note.left(1).to_upper() + note.substr(1)
		who.add_child(UiKit.fit_line(PackedStringArray([says, SHORT_NOTES.get(note, says)]), UiKit.SECONDARY, UiKit.TEXT))
	h.add_child(who)
	return h


## Words over as many lines as they need, players' names in their clubs' inks. Beside the oval on
## Team selection they are a size smaller: the players not picked need the room.
func _para(text: String, colour := UiKit.AUTO_COLOUR, bold := false) -> Control:
	return NameInk.label(text, _names(), UiKit.BODY if with_report else UiKit.SECONDARY, colour, bold)


## Our players and this week's opponent's, by name, so a name in a sentence
## wears his club's colour (NameInk). Built from the lists, never from the text.
func _names() -> Dictionary:
	var opp := str(_upcoming().get("code", ""))
	var key := "%s|%s|%d" % [GameState.my_club, opp, GameState.my_list.size()]
	if key != _name_key:
		_name_key = key
		var codes := [GameState.my_club]
		if opp != "" and opp != GameState.my_club:
			codes.append(opp)
		if GameState.season != null and GameState.season.lists.has(GameState.my_club):
			_name_index = NameInk.from_lists(GameState.season.lists, codes)
		else:
			_name_index = NameInk.from_squads([GameState.my_list], [GameState.my_club])
	return _name_index


# ---------------------------------------------------------------------------
# The assistant's report
# ---------------------------------------------------------------------------
## The way to what our assistant has seen of them, said there and only there.
func _report_link(code: String) -> Button:
	var b := UiParts.link_row("Assistant's report", "How they play and who matters", "",
			UiKit.club_ink_pair(GameState.my_club, code)[1])
	b.name = "AssistantReport"
	b.pressed.connect(show_report.bind(code))
	return b


## The Assistant's report (director, 2026-10-07): how this week's opponent plays and who matters,
## each fact once (GameState.opponent_report). The line against line stays on the page, where it
## moves with our side.
func show_report(code: String) -> void:
	close_overlay()
	var ink: Color = UiKit.club_ink_pair(GameState.my_club, code)[1]
	var box := UiKit.modal_box(host, 620.0, 0.0, UiKit.opponent_wash(code))
	_overlay = box["overlay"]
	_overlay.name = "AssistantReportSheet"
	var v: VBoxContainer = box["body"]
	# Whose report it is stays over the page while the page scrolls.
	var whose := UiKit.hbox(UiKit.Space.PAD)
	whose.name = "ReportClub"
	var kit := UiKit.club_marker(code, 48.0)
	kit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	whose.add_child(kit)
	var names := UiKit.vbox(0)
	names.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	names.add_child(UiKit.sheet_title("Assistant's report"))
	names.add_child(UiKit.fit_line(PackedStringArray([GameDB.club_name(code), GameDB.club_short(code)]), UiKit.NAME,
			UiKit.club_name_colour(ink), true))
	whose.add_child(names)
	var outer: Node = box["outer"]
	outer.add_child(whose)
	outer.move_child(whose, 0)
	var parts := GameState.opponent_report(code)
	for i in parts.size():
		var part: Array = parts[i]
		var men := str(part[0]) == "Who matters"
		v.add_child(UiKit.section(str(part[0])) if i > 0 else UiKit.subhead(str(part[0])))
		for t in part[1]:
			v.add_child(_man_fact(str(t), code, ink) if men else _fact(str(t), ink))
	if parts.is_empty():
		v.add_child(UiKit.lbl("Too early to say much about them: they have barely played."))
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "ReportClose"
	close.pressed.connect(close_overlay)
	box["footer"].add_child(close)


## One fact of the report as a point in their ink: what it says first in bold, the rest under it.
func _fact(text: String, ink: Color) -> Control:
	var said := _first_sentence(text)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(_para(said[0], UiKit.TEXT, said[1] != ""))
	if said[1] != "":
		words.add_child(_para(said[1]))
	return UiParts.point(words, ink)


## A fact about one of their men as his row: his number, his name and under it what is said of him. The row
## opens his profile. A fact that names nobody is a point like any other.
func _man_fact(text: String, code: String, ink: Color) -> Control:
	var p := _man_in(text, code)
	if p.is_empty():
		return _fact(text, ink)
	var b := UiParts.player_row(p, code, "")
	var who := b.find_child("Who", true, false) as Control
	var says := UiKit.lbl(_less_his_name(text, GameDB.player_display_name(p)), UiKit.SECONDARY, UiKit.TEXT)
	says.name = "ManFact"
	says.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	who.add_child(says)
	b.pressed.connect(func() -> void: NameLink.open(host, str(p.get("id", ""))))
	return b


## `text` without the name it opens with, for a line under that name ("Is a tagger" as "A tagger").
func _less_his_name(text: String, called: String) -> String:
	if not text.begins_with(called + " "):
		return text
	var rest := text.substr(called.length() + 1).trim_prefix("is ")
	return rest.left(1).to_upper() + rest.substr(1)


## `text` as its first sentence and all that follows it ("" for a single sentence). An initial's
## full stop ("J. Smith") ends no sentence.
func _first_sentence(text: String) -> PackedStringArray:
	var at := text.find(". ")
	while at >= 0:
		var initial := at >= 1 and text[at - 1] == text[at - 1].to_upper() and (at == 1 or text[at - 2] == " ")
		if not initial:
			return PackedStringArray([text.left(at + 1), text.substr(at + 2)])
		at = text.find(". ", at + 1)
	return PackedStringArray([text, ""])


## The first of `code`'s players that `text` names, or {}.
func _man_in(text: String, code: String) -> Dictionary:
	var first := text.length()
	var man := {}
	for p: Dictionary in GameState.season.lists.get(code, []):
		var at := text.find(GameDB.player_display_name(p))
		if at >= 0 and at < first:
			first = at
			man = p
	return man


## Close the report; true if one was open (Back).
func close_overlay() -> bool:
	var was := _overlay != null and is_instance_valid(_overlay)
	if was:
		_overlay.queue_free()
	_overlay = null
	return was
