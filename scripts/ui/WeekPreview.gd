class_name WeekPreview
extends RefCounted
## This week: what the match rests on, from the side as arranged now - the
## round, you and them, the Assistant's report, line
## against line in the middle and the ruck, your synergies, your own news and the
## team sheet. Facts, never a verdict. One builder for every place it shows: the
## match preview, its own step between Play match and the setup (director,
## 2026-11-07), and Team selection's week column beside the oval on a wide screen.
## The report and the synergy guide open over `host`.

## The control the report and the synergy guide open over.
var host: Control
## A synergy completed from the guide changed the side: (note, side before).
var side_changed := Callable()
## false on Team selection (director, 2026-11-11: "the assistant report doesnt
## need to live here. put the unselected players there"): no round heading,
## report or line against line; they stay on the match preview.
var with_report := true
## The open report or synergy guide.
var _overlay: Control          # the report or the synergy guide, open over host
## The names to colour, built by _names.
var _name_index := {}
## The club, opponent and list size _name_index was built for.
var _name_key := ""


## A preview over on; changed is called when the synergy guide changes the side.
func _init(on: Control, changed := Callable()) -> void:
	host = on
	side_changed = changed


## This week: what the choice rests on, from the side as arranged now.
func page() -> Control:
	var v := UiKit.vbox(_gap())
	v.name = "WeekPage"
	fill(v)
	return v


## Line against line (your half moves with your selection), your lines, the
## synergies your side has, your own news, their key forwards. Facts, never a
## verdict. How they play is in the assistant's report.
func fill(v: VBoxContainer) -> void:
	var nxt := GameState.my_next_opponent()
	if with_report:
		# The page's own spacing (a window that left the PC layout drops its 20).
		v.add_theme_constant_override("separation", _gap())
	if with_report and not nxt.is_empty() and _roomy():
		_fill_wide(v, str(nxt["code"]), nxt)
		return
	if not with_report:
		pass
	elif nxt.is_empty():
		v.add_child(_strength_line())
	else:
		var code := str(nxt["code"])
		v.add_child(_heading(nxt))
		# Who plays whom: you and them, each club's ink and guernsey (director,
		# 2026-11-07: the key forwards and defenders here are cut, "It's pointless").
		v.add_child(_club_sides(code))
		v.add_child(_rule())
		v.add_child(_report_link(code))
		var lines := UiKit.vbox(UiKit.Space.WIDER)
		lines.name = "HeadToHead"
		v.add_child(lines)
		# The overall team rank, then every line, each side's league rank beside
		# its word (director, 2026-11-07: "show every line and overall team rank too").
		for row in GameState.my_head_to_head(code):
			lines.add_child(_h2h_row(row, code))
	if with_report:
		var tips := _tips_view()
		if tips != null:
			v.add_child(_rule())
			v.add_child(tips)
	v.add_child(_synergy_view())
	var notes := _notes_box()
	if notes != null:
		# Your own news is not a synergy: a rule sets it apart, no heading.
		v.add_child(_rule())
		v.add_child(notes)


## The match preview on a PC window (director, 2026-11-27, his pick "B: matchups
## across the top"): the round, you and them and the report on one line; overall
## and every line side by side across the page; the tips under them on the left,
## the synergies and your own news on the right. One page at 1920 and at 960:
## nothing scrolls.
func _fill_wide(v: VBoxContainer, code: String, nxt: Dictionary) -> void:
	var short := UiKit.view_height(host) < 600.0
	var top := UiKit.hbox(UiKit.Space.ROOM)
	top.name = "WeekTop"
	v.add_child(top)
	v.add_theme_constant_override("separation", UiKit.GAP if short else 20)
	var heading := _heading(nxt)
	# As tall as the report link at the other end, so the two read on one line.
	heading.custom_minimum_size = Vector2(0, 48)
	(heading.get_child(0) as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(heading)
	# You and them in the middle, never wider than 520: the heading and the
	# report share the rest equally, so the two clubs sit centred.
	var sides := _club_sides(code)
	sides.custom_minimum_size = Vector2(minf(520.0, (UiKit.view_width(host) - 64.0) * 0.46), 0)
	sides.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(sides)
	var right := UiKit.hbox(0)
	right.alignment = BoxContainer.ALIGNMENT_END
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right.add_child(_report_link(code))
	top.add_child(right)
	var lines := UiKit.hbox(24)
	lines.name = "HeadToHead"
	v.add_child(lines)
	for row in GameState.my_head_to_head(code):
		lines.add_child(_h2h_col(row, code, UiKit.Space.CLOSE if short else UiKit.Space.ROOM))
	v.add_child(_rule())
	var low := UiKit.hbox(40)
	low.name = "WeekLow"
	v.add_child(low)
	var tips := _tips_view(true, short)
	if tips != null:
		tips.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tips.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		low.add_child(tips)
	var rest := UiKit.vbox(_gap())
	rest.name = "WeekRest"
	rest.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# At 960 the tips take two fifths, so the synergy sentences keep their width.
	rest.size_flags_stretch_ratio = 1.5 if short else 1.0
	rest.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	low.add_child(rest)
	rest.add_child(_synergy_view())
	var notes := _notes_box()
	if notes != null:
		rest.add_child(_rule())
		rest.add_child(notes)


## The round and where, one phrase; the opponent is named once, under "Them".
func _heading(nxt: Dictionary) -> HBoxContainer:
	var heading := UiKit.hbox(UiKit.Space.CLOSE)
	heading.name = "WeekHeading"
	# Gather Round names the event and the host ground (rule 2.38): "at home"
	# only for a club at its own ground.
	var where := ("at home" if str(nxt["venue"]) == "home" else "away")
	if nxt.has("event"):
		where = "%s at %s" % [str(nxt["event"]), GameDB.ground_shown(str(nxt["ground"]))]
	heading.add_child(UiKit.line("%s, %s" % [GameState.season.round_name(GameState.season.round_index), where],
			UiKit.TITLE, UiKit.TEXT, true))
	return heading


## What your assistant has seen of them - said there, and only there.
func _report_link(code: String) -> Button:
	var report := _link_btn("Assistant's report ›")
	report.name = "AssistantReport"
	report.pressed.connect(show_report.bind(code))
	return report


## What the week says about your own people, set apart from the facts above;
## null when there is nothing to say.
func _notes_box() -> VBoxContainer:
	var notes := UiKit.vbox(UiKit.GAP)
	notes.name = "WeekNotes"
	var own := GameState.my_week_notes()
	# A key player already on the team sheet's outs is said there, once.
	var sheet_outs := {}
	for o in GameState.week_changes()["outs"]:
		sheet_outs[str(o["id"])] = true
	for f in own:
		if sheet_outs.has(str(f.get("player_id", ""))):
			continue
		# Only an injury is bad news; a milestone is a marked row of its own.
		var bad := str(f.get("key", "")) == "own_injury"
		notes.add_child(_note_row(para(str(f["text"]), UiKit.SECONDARY, UiKit.BAD if bad else UiKit.TEXT),
				UiKit.BAD if bad else Color(UiKit.TEXT, 0.45)))
	_backing_lines(notes)
	# The team sheet: who is in and out since your last match, and why.
	var changes := GameState.week_changes_text()
	if changes != "":
		var ch := para(changes, UiKit.SECONDARY, UiKit.TEXT)
		ch.name = "TeamChanges"
		notes.add_child(ch)
	if notes.get_child_count() > 0:
		return notes
	notes.free()
	return null


## One spacing scale for the week: 8 inside a block, 16 between blocks.
const GAP := 16


## 16 between blocks on a phone; a PC window shows the side and the week
## together with no scroll, so it spaces them closer (and clicks smaller targets).
func _gap() -> int:
	return 10 if _roomy() else GAP


## True on a wide or tall screen (ScreenLayout.roomy).
func _roomy() -> bool:
	return ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host))
## Near-white for the facts a coach reads closely (TEXT is the full white).
const SOFT := Color("d6d2c8")


## A quiet way in: words with a chevron, left-aligned, thumb-high (48), no surface.
func _link_btn(text: String) -> Button:
	var b := UiKit.text_action(text, UiKit.NAME)
	b.custom_minimum_size = Vector2(0, 48)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.add_theme_color_override("font_color", SOFT)
	var flush := StyleBoxEmpty.new()
	for state in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
		b.add_theme_stylebox_override(state, flush)
	return b


## A secondary action: an outline, thumb-high (52), across the sheet. The same
## on every club - the accent is for the one primary action, and this sheet has none.
func _outline_btn(text: String) -> Button:
	var b := UiKit.btn(text, UiKit.NAME)
	b.custom_minimum_size = Vector2(0, 48 if _roomy() else 52)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiKit.style(Color.TRANSPARENT, UiKit.GAP, UiKit.RADIUS, SOFT)
	sb.set_border_width_all(2)
	b.add_theme_stylebox_override("normal", sb)
	var down := sb.duplicate() as StyleBoxFlat
	down.bg_color = UiKit.SURFACE
	for state in ["hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(state, down)
	return b



## "Midfield: yours below par, theirs good." as the line's name over two
## columns that match the header above: yours under your club's colour, theirs
## under theirs. "Even, both average" stays one line.
func _h2h_row(row: Dictionary, opp: String) -> Control:
	var one := UiKit.vbox(UiKit.Space.TIGHT)
	one.name = "H2H_" + str(row["key"])
	one.set_meta("plain", str(row["text"]))
	one.add_child(UiKit.lbl(str(row["label"]), UiKit.NAME, UiKit.TEXT, true))
	var cols := UiKit.hbox(GAP)
	for side in _h2h_sides(opp):
		cols.add_child(_h2h_side(row, side))
	one.add_child(cols)
	return one


## One line on a PC window: its name over yours, then theirs under it, so five
## stand side by side across the page (Preview B, director 2026-11-27).
func _h2h_col(row: Dictionary, opp: String, step: int) -> Control:
	var one := UiKit.vbox(UiKit.Space.CLOSE)
	one.name = "H2H_" + str(row["key"])
	one.set_meta("plain", str(row["text"]))
	one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	one.add_child(UiKit.lbl(str(row["label"]), UiKit.NAME, UiKit.TEXT, true))
	var stack := UiKit.vbox(step)
	for side in _h2h_sides(opp):
		stack.add_child(_h2h_side(row, side))
	one.add_child(stack)
	return one


## ["Yours", "mine", your ink] and ["Theirs", "theirs", their ink].
func _h2h_sides(opp: String) -> Array:
	var inks: Array = UiKit.club_ink_pair(GameState.my_club, opp)
	return [["Yours", "mine", inks[0]], ["Theirs", "theirs", inks[1]]]


## One side of a line: a bar in the club's colour over its word (a line) and its
## league rank, "Yours good · 5th".
func _h2h_side(row: Dictionary, side: Array) -> Control:
	var said := "%s %s" % [side[0], Almanac.ordinal(int(row[side[1] + "_rank"]))]
	if row.has(side[1] + "_word"):
		said = "%s %s · %s" % [side[0], str(row[side[1] + "_word"]),
				Almanac.ordinal(int(row[side[1] + "_rank"]))]
	var c := UiKit.vbox(UiKit.Space.TIGHT)
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bar := ColorRect.new()
	bar.color = side[2]
	bar.custom_minimum_size = Vector2(0, 3)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(bar)
	var l := UiKit.lbl(said, UiKit.SECONDARY, UiKit.club_name_colour(side[2]), true)
	l.name = "H2H_" + str(side[1])
	c.add_child(l)
	return c


## The papers' tips for this match (Tipping, director 2026-11-21): who each
## journalist tips to win and by how much, under one line of how the panel
## splits. Each pick in its club's colour beside its guernsey. null with no
## match to tip. On a PC window (`wide`) the picks are one column as wide as the
## widest, so it ends at the column's edge; `one_line` (a short PC window) puts
## each journalist's outlet beside the name instead of under it.
func _tips_view(wide := false, one_line := false) -> Control:
	var m := MatchKickoff.upcoming_match()
	var tips := GameState.match_tips(m)
	if tips.is_empty():
		return null
	var h := str(m["home"])
	var a := str(m["away"])
	var opp := a if h == GameState.my_club else h
	var inks: Array = UiKit.club_ink_pair(GameState.my_club, opp)
	var ink := {GameState.my_club: inks[0], opp: inks[1]}
	var box := UiKit.vbox(UiKit.GAP)
	box.name = "Tips"
	var title := UiKit.lbl("The tips", UiKit.NAME, UiKit.TEXT, true)
	title.name = "TipsTitle"
	if wide:
		# As tall as the Synergies link beside it, so the two headings share a line.
		title.custom_minimum_size = Vector2(0, 48)
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(title)
	var names := {h: GameDB.club_name(h), a: GameDB.club_name(a)}
	var t := Tipping.tally(tips, h, a)
	var lead := h if int(t[h]) > int(t[a]) else a
	var head := UiKit.lbl(Tipping.headline(tips, names), UiKit.HEADING,
			UiKit.club_name_colour(ink[lead]), true)
	head.name = "TipsHeadline"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(head)
	var rows := UiKit.vbox(UiKit.Space.CLOSE)
	rows.name = "TipsPanel"
	box.add_child(rows)
	var pick_w := 132.0
	if wide:
		pick_w = 0.0
		for tip in tips:
			pick_w = maxf(pick_w, UiKit.BOLD.get_string_size(_tip_said(tip), HORIZONTAL_ALIGNMENT_LEFT, -1,
					UiKit.px(UiKit.SECONDARY)).x)
		pick_w = ceilf(pick_w) + 2.0
	for tip in tips:
		var pick := str(tip["pick"])
		var row := UiKit.hbox(UiKit.Space.ROOM)
		row.name = "Tip_" + str(tip["journalist"])
		row.set_meta("pick", pick)
		row.set_meta("margin", int(tip["margin"]))
		var who: BoxContainer = UiKit.hbox(UiKit.GAP) if one_line else UiKit.vbox(0)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if one_line:
			who.add_child(UiKit.line(str(tip["name"]), UiKit.SECONDARY, UiKit.TEXT, true))
			who.add_child(UiKit.line(str(tip["outlet"]), UiKit.FINE, Color(SOFT, 0.8)))
		else:
			who.add_child(UiKit.lbl(str(tip["name"]), UiKit.SECONDARY, UiKit.TEXT, true))
			who.add_child(UiKit.lbl(str(tip["outlet"]), UiKit.FINE, Color(SOFT, 0.8)))
		row.add_child(who)
		# The pick's guernsey, so two clubs in like colours (Eagles, Tigers)
		# still read apart at a glance.
		var crest := _crest_tile(pick, 20.0)
		crest.name = "TipCrest"
		crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(crest)
		var said := UiKit.lbl(_tip_said(tip), UiKit.SECONDARY, UiKit.club_name_colour(ink[pick]), true)
		said.name = "TipPick"
		said.custom_minimum_size = Vector2(pick_w, 0)
		said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(said)
		rows.add_child(row)
	return box


## "Demons by 13": the pick and the margin.
func _tip_said(tip: Dictionary) -> String:
	return "%s by %d" % [GameDB.club_short(str(tip["pick"])), int(tip["margin"])]


## A fact about your own people with a short bar in `ink` at its left: its own
## row, never a stray line under the buttons.
func _note_row(body: Control, ink: Color) -> Control:
	var row := UiKit.hbox(UiKit.GAP)
	var bar := ColorRect.new()
	bar.color = ink
	bar.custom_minimum_size = Vector2(4, 0)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar)
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(body)
	return row


## A thin rule between the facts above and the report below.
func _rule() -> Control:
	var r := ColorRect.new()
	r.name = "SheetRule"
	r.color = Color(UiKit.TEXT, 0.14)
	r.custom_minimum_size = Vector2(0, 1)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## A guernsey on a light tile, so a dark club (Carlton's navy) still reads on
## the dark page: 30 px of crest on a 36 px tile.
func _crest_tile(code: String, crest := 30.0) -> Control:
	var tile := PanelContainer.new()
	tile.name = "CrestTile"
	tile.add_theme_stylebox_override("panel", UiKit.style(Color("e8e4da"), UiKit.Space.THIN, UiKit.RADIUS))
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	tile.add_child(UiKit.club_marker(code, crest))
	return tile


## You and them, your club on the left (marked "You") and theirs on the right
## ("Them"). One rule for both sides: the club's readable colour as a bar over its
## half and on its name (a red club's name stays plain, as everywhere: red is the
## bar and the crest), the crest on a light tile. Facts, not buttons.
func _club_sides(opp: String) -> Control:
	var cols := UiKit.hbox(GAP)
	cols.name = "WeekClubs"
	var inks: Array = UiKit.club_ink_pair(GameState.my_club, opp)
	var at := 0
	for side in ["mine", "theirs"]:
		var code: String = GameState.my_club if side == "mine" else opp
		var col := UiKit.vbox(UiKit.Space.CLOSE)
		col.name = "ClubSide_" + side
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.size_flags_stretch_ratio = 1.0
		var bar := ColorRect.new()
		bar.name = "ClubBar"
		bar.color = inks[at]
		bar.custom_minimum_size = Vector2(0, 4)
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(bar)
		var head := UiKit.hbox(UiKit.GAP)
		head.name = "ClubHead"
		head.add_child(_crest_tile(code))
		var who := UiKit.vbox(0)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var mark := UiKit.line("You" if side == "mine" else "Them", UiKit.SECONDARY,
				UiKit.TEXT if side == "mine" else SOFT, side == "mine")
		mark.name = "SideMark"
		who.add_child(mark)
		# The whole name, over two lines if it needs them (Greater Western Sydney).
		var nm := UiKit.lbl(GameDB.club_name(code), UiKit.NAME, UiKit.club_name_colour(inks[at]), true)
		nm.name = "ClubName"
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		who.add_child(nm)
		head.add_child(who)
		col.add_child(head)
		cols.add_child(col)
		at += 1
	return cols


## The synergies your 18 switch on - what the side is good at - any
## one it is a single player short of (a fact, never a suggested swap: the
## choice is yours). The full rules are one tap away on the block's own
## heading, a link like the assistant's report, so it reads as a lookup.
func _synergy_view() -> Control:
	var h := UiKit.vbox(UiKit.GAP)
	h.name = "Synergies"
	var rules := _link_btn("Synergies ›")
	rules.name = "SynergyRules"
	rules.pressed.connect(show_synergies)
	h.add_child(rules)
	var on: PackedStringArray = []
	var lit := {}
	for r in Traits.progress(GameState.my_squad().ground):
		if bool(r["active"]):
			on.append(Traits.with_effect(str(r["key"])))
			lit[Traits.label(str(r["key"]))] = UiKit.GOOD
	# One pattern for both lines, one colour: the lead-in, the name, what it does or needs.
	var l := TraitLink.line("Your side has: " + ", ".join(on) + "." if not on.is_empty()
			else "No synergies in this side.", UiKit.BODY, UiKit.TEXT, {}, lit)
	l.name = "SynergyLine"
	h.add_child(l)
	var short := Traits.short_words(GameState.my_squad().ground)
	if short != "":
		var s := TraitLink.line(short, UiKit.BODY, UiKit.TEXT)
		s.name = "SynergyShort"
		h.add_child(s)
	return h


## Every synergy: what it is, what it does and exactly what it needs, with
## the ones this side has marked On.
func show_synergies() -> void:
	close_overlay()
	var box := UiKit.modal_box(host, 560.0, 0.0)
	_overlay = box["overlay"]
	_overlay.name = "SynergyGuide"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.lbl("Synergies", UiKit.H1, UiKit.TEXT, true))
	v.add_child(para("Players' Football DNA combines when the right mix is on the ground together. A synergy is on while its players are out there: one going to the bench, or off hurt, switches it off until that player is back. " + Traits.SYNERGY_CAP_NOTE, 13, UiKit.MUTED))
	var active := {}
	for r in Traits.progress(GameState.my_squad().ground):
		active[str(r["key"])] = bool(r["active"])
	for key in Traits.SYNERGIES:
		var s: Dictionary = Traits.SYNERGIES[key]
		var row := UiKit.vbox(UiKit.Space.SLIM)
		row.name = "Synergy_" + str(key)
		v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		v.add_child(row)
		var head := UiKit.hbox(UiKit.GAP)
		row.add_child(head)
		var name_l := UiKit.lbl(str(s["label"]), UiKit.BODY, UiKit.TEXT, true)
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		head.add_child(name_l)
		if bool(active.get(key, false)):
			head.add_child(UiKit.line("On", UiKit.SECONDARY, UiKit.GOOD, true))
		row.add_child(para("%s %s" % [str(s.get("about", "")), str(s.get("does", ""))], 13, UiKit.TEXT))
		var req := para(Traits.requirement_text(str(key)), 13, UiKit.MUTED)
		req.name = "Requires"
		row.add_child(req)
		# Who in your 18 carries each trait it needs: the facts behind On.
		var who := PackedStringArray()
		for c in Traits.carriers(str(key), GameState.my_squad().ground):
			var names: Array = []
			for p in c[1]:
				names.append(GameDB.player_display_name(p))
			var plural := str(Traits.PLURALS.get(str(c[0]), Traits.label(str(c[0])) + "s"))
			who.append("%s in your side: %s." % [plural, ", ".join(names) if not names.is_empty() else "none"])
		var wl := para("\n".join(who), 13, UiKit.TEXT)
		wl.name = "Carriers"
		row.add_child(wl)
		if not bool(active.get(key, false)):
			row.add_child(_complete_button(str(key)))
	var close := _outline_btn("Close")
	close.pressed.connect(close_overlay)
	box["footer"].add_child(close)


## Complete a synergy in one tap (director, 2026-10-07): the fewest swaps
## from your available list, then Undo if you want your side back. Disabled,
## with the reason, when your list can't do it.
func _complete_button(key: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	var r: Dictionary = GameState.complete_synergy(key, GameState.current_side())
	var b := UiKit.btn("Complete %s" % str(Traits.SYNERGIES[key]["label"]).to_lower(), 14)
	b.name = "Complete_" + key
	b.custom_minimum_size = Vector2(0, 44)
	b.disabled = str(r["problem"]) != ""
	b.pressed.connect(func():
		var undo := GameState.current_side()
		var fresh: Dictionary = GameState.complete_synergy(key, GameState.current_side())
		var note := ""
		if str(fresh["problem"]) == "":
			GameState.set_selection(fresh["side"])
			note = str(fresh["note"])
		close_overlay()
		if side_changed.is_valid():
			side_changed.call(note, undo))
	v.add_child(b)
	if str(r["problem"]) != "":
		var why := para(str(r["problem"]), 12, UiKit.MUTED)
		why.name = "CompleteWhy_" + key
		v.add_child(why)
	return v


## Close the report or the synergy guide; true if one was open (Back).
func close_overlay() -> bool:
	var was := _overlay != null and is_instance_valid(_overlay)
	if was:
		_overlay.queue_free()
	_overlay = null
	return was



## The Assistant's report (director, 2026-10-07): how this week's opponent
## plays and who matters, each fact once (GameState.opponent_report). The
## line against line stays on the screen, where it moves with your side.
func show_report(code: String) -> void:
	close_overlay()
	var box := UiKit.modal_box(host, 560.0, 0.0)
	_overlay = box["overlay"]
	_overlay.name = "AssistantReportSheet"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.lbl("Assistant's report: %s" % GameDB.club_name(code), UiKit.H1, UiKit.TEXT, true))
	var parts := GameState.opponent_report(code)
	for part in parts:
		v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		v.add_child(UiKit.lbl(str(part[0]), UiKit.BODY, UiKit.TEXT, true))
		for t in part[1]:
			v.add_child(para(str(t), 14, UiKit.TEXT))
	if parts.is_empty():
		v.add_child(para("Too early to say much about them: they have barely played.", 14, UiKit.MUTED))
	var close := _outline_btn("Close")
	close.pressed.connect(close_overlay)
	box["footer"].add_child(close)



## What you have promised: one line for each run you have given a player,
## said as a fact (Backing). Not part of the team sheet's outs: a promise to a
## player who is out still stands, and the line says it waits.
func _backing_lines(v: VBoxContainer) -> void:
	for f in GameState.backing_notes():
		var l := para(str(f["text"]), 13, UiKit.TEXT)
		l.name = "Backing_" + str(f["player_id"])
		v.add_child(l)



## Your lines against the league, in words, when there is no opponent to
## set them against (a bye, the season over).
func _strength_line() -> Control:
	var l := para(GameState.my_line_standing_text(), 14, UiKit.TEXT)
	l.name = "LineStanding"
	return l



## A word-wrapped label of text with players' names in their clubs' colours.
func para(text: String, size: int, colour: Color) -> Control:
	var l := NameInk.label(text, _names(), size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## Your players and this week's opponent's, by name, so a name in a sentence
## wears his club's colour (NameInk). Built from the lists, never from the text.
func _names() -> Dictionary:
	var nxt := GameState.my_next_opponent()
	var opp := str(nxt.get("code", ""))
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
