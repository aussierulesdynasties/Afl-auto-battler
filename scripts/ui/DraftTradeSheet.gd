class_name DraftTradeSheet
extends RefCounted
## Draft night's trade sheet (director 2026-10-25: "implement live trading of
## picks on draft night"). Picks only - this draft's and the next two drafts' -
## never players; the night waits while the sheet is open, there is no clock.
## Offers rivals have put to you for the pick you are on the clock with come
## first, on a page of their own with Accept and No thanks. The other page is
## your own deal: the club you are trading with, what you give and get as two
## boards side by side, their answer in words (never a value) where it is always
## in sight (over Make trade on a phone, under the club's name on a PC), and
## every pick to add from, a painted plate each under its draft. A PC shows the
## deal at the left and both clubs' picks at the right.

## The pieces the off-season's trade board is made of.
const Deal := preload("res://scripts/ui/DealParts.gd")
const Parts := preload("res://scripts/ui/DraftParts.gd")
## How wide the sheet is on a PC, and on a phone.
const WIDE_W := 1080.0
const PHONE_W := 560.0
## The rounds in words.
const ROUNDS := ["first", "second", "third", "fourth"]
## The same on a plate.
const ROUNDS_SHORT := ["1st", "2nd", "3rd", "4th"]

## The draft scene the sheet opens over.
var _scene: Control
## The draft being traded in.
var _draft: Draft
## Called after a trade is made.
var _on_change: Callable
## The sheet's overlay.
var _overlay: Control
## The sheet's column.
var _body: VBoxContainer
## The sheet's foot, which never scrolls.
var _foot: Container
## The club you are trading with.
var _club := ""
## The picks you give.
var _mine: Array = []
## The picks you get.
var _theirs: Array = []
## Whose picks a phone shows ("theirs" or "mine").
var _side := "theirs"
## True while your own deal is up though rivals' offers wait.
var _own_deal := false
## True while picking the club to trade with.
var _choosing := false
## The last trade's answer, shown at the top ("" for none).
var _notice := ""


## Open the sheet over `scene`. `on_change` runs after any trade or accepted
## offer, so the screen catches up (the pick on the clock may have moved).
static func open(scene: Control, draft: Draft, on_change: Callable) -> Control:
	var sheet := DraftTradeSheet.new()
	sheet._scene = scene
	sheet._draft = draft
	sheet._on_change = on_change
	sheet._club = sheet._first_rival()
	var box := UiKit.modal_box(scene, WIDE_W if sheet._wide() else PHONE_W * UiKit.text_scale, 0.0)
	sheet._overlay = box["overlay"]
	sheet._overlay.name = "TradeSheet"
	sheet._body = box["body"]
	sheet._foot = box["footer"]
	sheet._overlay.set_meta("sheet", sheet)   # keeps the sheet alive with its overlay
	sheet._build()
	return sheet._overlay


## Whether there is room for the deal and both clubs' picks side by side.
func _wide() -> bool:
	return ScreenLayout.roomy(UiKit.view_width(_scene), UiKit.view_height(_scene))


## Whether the deal's column is too narrow for two things side by side: beside both clubs'
## picks in a window the size of a phone on its side, at the largest text.
func _slim() -> bool:
	return _wide() and UiKit.text_scale > 1.2 and UiKit.view_width(_scene) < 900.0


## The club that last put an offer to you, else the next club on the clock
## after you with a pick to trade (a club still to join the league has none:
## Tasmania's are its own until it plays), else the first rival.
func _first_rival() -> String:
	var open := GameState.open_trade_offers()
	if not open.is_empty():
		return str(GameState.trade_offers[int(open[-1])]["club"])
	for i in range(int(_draft.pick_index), _draft.pick_sequence.size()):
		var code := str(_draft.pick_sequence[i])
		if code != GameState.my_club and not GameState.club_picks(code).is_empty():
			return code
	for code in GameDB.active_clubs(GameState.season_year):
		if code != GameState.my_club:
			return str(code)
	return ""


## Builds the sheet: the offers to you, your own deal, or the clubs to trade with.
func _build() -> void:
	if not is_instance_valid(_body):
		return
	UiKit.clear(_body)
	UiKit.clear(_foot)
	var wide := _wide()
	var top: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.Space.PAD)
	_body.add_child(top)
	var title := UiKit.sheet_title("Trade picks with" if _choosing else "Trade picks")
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	if _notice != "":
		var n := UiKit.lbl(_notice, UiKit.BODY, UiKit.TEXT, true)
		n.name = "TradeNotice"
		_body.add_child(n)
	var close := UiKit.btn("Back to the draft", UiKit.BODY)
	close.name = "TradeSheetClose"
	close.pressed.connect(func(): _overlay.queue_free())
	var rule := UiKit.lbl("Only picks change hands tonight, from this draft and the next two. The draft waits while we deal.",
			UiKit.SECONDARY, UiKit.MUTED)
	rule.name = "TradeSheetRule"
	Parts.hold(rule, ["Only picks change hands tonight, from this draft and the next two.", "The draft waits while we deal."])
	if _choosing:
		_club_sheet()
		UiParts.foot(_foot, null, [close], wide)
		return
	if not GameState.open_trade_offers().is_empty():
		# The narrowest phone's sheet has no room for the two in full at the largest text.
		var narrow := UiParts.one_column() and UiKit.view_width(_scene) < 380.0
		top.add_child(UiKit.segmented("TradePage", [["offers", "Offers for our pick" if not narrow else "Offers"], ["deal", "Our own deal"]],
				"deal" if _own_deal else "offers", func(key: String) -> void:
			_own_deal = key == "deal"
			_build()))
		if not _own_deal:
			_offers()
			UiParts.foot(_foot, rule, [close], wide)
			return
	var verdict := GameState.evaluate_trade(_club, _mine, _theirs)
	var go := UiKit.btn("Make trade", UiKit.NAME, true)
	go.name = "MakeTrade"
	go.disabled = not bool(verdict["ok"])
	go.pressed.connect(_make)
	if wide:
		var across := UiKit.hbox(UiKit.Space.GUTTER)
		_body.add_child(across)
		for part in [["", 1.6 if UiKit.view_width(_scene) < 1100.0 else 1.5], ["mine", 1.0], ["theirs", 1.0]]:
			var col := UiKit.vbox(UiKit.Space.PAD)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			col.size_flags_stretch_ratio = float(part[1])
			col.custom_minimum_size.x = 1.0
			across.add_child(col)
			if str(part[0]) != "":
				col.add_child(UiKit.section("Our picks" if str(part[0]) == "mine" else "Their picks"))
				_picks(col, str(part[0]))
				continue
			# Their answer stands under their name, over the boards: however long the deal gets,
			# it never goes under the sheet's foot.
			col.add_child(_partner())
			_answer(col, verdict)
			col.add_child(_boards(_mine, _theirs, _club, true))
		UiParts.foot(_foot, rule, [close, go], true)
		return
	_body.add_child(_partner())
	_body.add_child(_boards(_mine, _theirs, _club, true))
	_body.add_child(UiKit.segmented("TradeSide", [["theirs", "Their picks"], ["mine", "Our picks"]], _side,
			func(key: String) -> void:
		_side = key
		_build()))
	_picks(_body, _side)
	_body.add_child(rule)
	_answer(_foot, verdict)
	UiParts.foot(_foot, null, [close, go], false)


## Makes the deal on the boards, if they take it.
func _make() -> void:
	var r := GameState.make_trade(_club, _mine, _theirs)
	_notice = str(r["reason"])
	if bool(r["ok"]):
		_mine = []
		_theirs = []
		_changed()
	_build()


## Offers rivals have put to you tonight, each a card in that club's colours with the
## same two boards as your own deal, Accept and No thanks.
func _offers() -> void:
	var into: Container = _body
	var open := GameState.open_trade_offers()
	if _wide() and open.size() > 1:
		var grid := GridContainer.new()
		grid.columns = 2
		grid.add_theme_constant_override("h_separation", UiKit.Space.PAD)
		grid.add_theme_constant_override("v_separation", UiKit.Space.PAD)
		_body.add_child(grid)
		into = grid
	for i in open:
		var o: Dictionary = GameState.trade_offers[i]
		var club := str(o["club"])
		var card := UiParts.ask_card("%s want to deal" % GameDB.club_name(club), club)
		card.name = "Offer_%d" % i
		Parts.hold(card.find_child("AskTitle", true, false) as Label, ["want to deal"])
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.tooltip_text = GameState.trade_offer_text(i)
		into.add_child(card)
		var v := card.get_node("Words") as VBoxContainer
		v.add_child(_boards(o["take"], o["give"], club, false))
		var row := UiKit.hbox(UiKit.GAP)
		v.add_child(row)
		for b in [["No thanks", "OfferDecline_%d" % i, false], ["Accept", "OfferAccept_%d" % i, true]]:
			var btn := UiKit.btn(str(b[0]), UiKit.BODY)
			btn.name = str(b[1])
			btn.custom_minimum_size = Vector2(0, 48)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var accept: bool = b[2]
			btn.pressed.connect(func():
				if accept:
					var r := GameState.accept_trade_offer(i)
					_notice = str(r["reason"])
					if bool(r["ok"]):
						_changed()
						_prune()
				else:
					GameState.decline_trade_offer(i)
				_build())
			row.add_child(btn)


## Who we are dealing with, on their colours: where the club is in its cycle, what it
## wants from a deal, and the way to another club.
func _partner() -> PanelContainer:
	var ground := UiKit.tinted("card", UiKit.club_wash(_club))
	var card := PanelContainer.new()
	card.name = "TradePartner"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.club_ink(_club, ground), UiKit.Space.ROOM, ground))
	var v := UiKit.vbox(UiKit.Space.THIN)
	card.add_child(v)
	var top := UiKit.hbox(UiKit.Space.ROOM)
	v.add_child(top)
	top.add_child(UiKit.club_marker(_club, 34.0))
	var name := UiKit.fit_line(PackedStringArray(["Trading with %s" % GameDB.club_name(_club), "Trading with %s" % GameDB.club_short(_club)]),
			UiKit.SECTION_HEAD, UiKit.TEXT)
	name.name = "TradingWith"
	name.add_theme_font_override("font", UiKit.DISPLAY)
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var stance := {"rebuilding": "They guard their picks and want the future.",
			"building": "They weigh this draft and the next evenly.",
			"contending": "They would rather the player who helps now than a pick."}
	var phase := GameState.club_phase(_club)
	var cycle := UiKit.lbl("%s. %s" % [TeamRating.category(phase), str(stance.get(phase, ""))], UiKit.SECONDARY, UiKit.TEXT)
	cycle.name = "TradeClubPhase"
	Parts.hold(cycle, [Parts.tail(cycle.text)])
	cycle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cycle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var change := UiKit.btn("Change club", UiKit.SECONDARY)
	change.name = "TradeClub"
	change.custom_minimum_size = Vector2(0, 44)
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	Parts.lift(change, ground)
	change.pressed.connect(func():
		_choosing = true
		_build())
	if _wide() and not _slim():
		# One row: the name over what they want, the button at the end of both.
		var words := UiKit.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_child(name)
		words.add_child(cycle)
		top.add_child(words)
		top.add_child(change)
		return card
	top.add_child(name)
	var low := UiKit.hbox(UiKit.Space.ROOM)
	v.add_child(low)
	low.add_child(cycle)
	low.add_child(change)
	return card


## A deal as two boards side by side: what we give under our guernsey, what we get under
## theirs; one under the other at the largest text on a phone (_slim: on its side too), and
## beside both clubs' picks in the narrowest PC window. `edit`: the deal being built, where a
## tap on a pick takes it out.
func _boards(give: Array, take: Array, club: String, edit: bool) -> BoxContainer:
	var h := BoxContainer.new()
	h.name = "Deal"
	h.vertical = UiParts.one_column() or (edit and (_slim() or (_wide() and UiKit.view_width(_scene) < 830.0)))
	h.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	var none := ["Nothing yet. Add one of our picks below.", "Nothing yet. Add one of their picks below."]
	if _wide():   # there they stand beside the deal
		none = none.map(func(words): return str(words).replace(" below", ""))
	# Four or five picks a side in a low window, or in large text: a line each, so all are in view.
	# An offer's answers have to be too, in one as low as a phone on its side.
	var tall := UiKit.view_height(_scene)
	var low := _wide() and ((maxi(give.size(), take.size()) > 3 and (tall < 640.0 or UiKit.text_scale > 1.15))
			or (not edit and tall < 480.0))
	h.add_child(_board("We give", GameState.my_club, give, "GiveRow_" if edit else "", none[0], low))
	h.add_child(_board("We get", club, take, "GetRow_" if edit else "", none[1], low))
	# One width for every plate, so the words beside them start on one line: measured once they
	# stand in the sheet, whose type they have only then.
	h.ready.connect(func() -> void:
		var plates := h.find_children("Plate", "PanelContainer", true, false)
		var wide := 0.0
		for p: Control in plates:
			wide = maxf(wide, p.get_combined_minimum_size().x)
		for p: Control in plates:
			p.custom_minimum_size.x = wide)
	return h


## One side of a deal: its club's guernsey and colour over the picks that go, a line
## between each. `low`: each pick on one line.
func _board(title: String, club: String, ids: Array, prefix: String, none: String, low: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.custom_minimum_size.x = 1.0
	var sb := UiKit.style(UiKit.PANEL_ALT, UiKit.GAP, 4)
	sb.set_border_width_all(0)
	sb.border_width_top = UiKit.SHEET_EDGE
	sb.border_color = UiKit.club_ink(club, UiKit.PANEL_ALT)
	p.add_theme_stylebox_override("panel", sb)
	var v := UiKit.vbox(UiKit.Space.THIN if low else UiKit.Space.CLOSE)
	p.add_child(v)
	var head := UiKit.hbox(UiKit.Space.CLOSE)
	v.add_child(head)
	head.add_child(UiKit.club_marker(club, 24.0))
	var t := UiKit.line(title, UiKit.NAME, UiKit.TEXT, true)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(t)
	if ids.is_empty():
		v.add_child(Parts.sentence(none, UiKit.SECONDARY, UiKit.MUTED))
	for i in ids.size():
		if i > 0:
			v.add_child(Deal.hairline())
		v.add_child(_in_deal(str(ids[i]), prefix, ids, low))
	return p


## A pick on a board: its plate, when it is and whose it was (whose, else when, where it has
## one `low` line). With a `prefix` it is a button that takes it out of `ids`.
func _in_deal(id: String, prefix: String, ids: Array, low: bool) -> Control:
	var h := UiKit.hbox(UiKit.Space.CLOSE if low else UiKit.GAP)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pk := GameState.pick_asset(id)
	if pk.is_empty():
		h.add_child(UiKit.line("-", UiKit.BODY))
	else:
		var tonight := _tonight(pk)
		var when := "Round %d" % int(pk["round"]) if tonight else str(int(pk["year"]))
		var plate := Parts.line_plate(_figure(pk), when) if low else UiKit.plate(_figure(pk), when)
		plate.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(plate)
		var words := UiKit.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(words)
		var from_other := str(pk["origin"]) != str(pk["owner"])
		if not low or not from_other:
			words.add_child(UiKit.fit_line(PackedStringArray(["Tonight"] if tonight else ["%d draft" % int(pk["year"]), "Draft"]),
					UiKit.BODY, UiKit.TEXT, true))
		if from_other:
			words.add_child(_from(pk, true))
	if prefix == "":
		return h
	var holder := MarginContainer.new()
	holder.name = prefix + id.replace(":", "_")
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := UiParts.RowButton.new()
	b.name = "Remove"
	b.tooltip_text = "Take it out"
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, 0)
	if low:
		b.least = 28.0
	b.row.add_child(h)
	h.add_child(Deal.Cross.new())
	b.pressed.connect(func():
		ids.erase(id)
		_build())
	holder.add_child(b)
	return holder


## Their answer and what can be done about it: where it lies, drawn, why, and the change
## that would do it.
func _answer(into: Container, verdict: Dictionary) -> void:
	var empty := _mine.is_empty() or _theirs.is_empty()
	var yes := bool(verdict["ok"])
	var counter := {} if empty or yes else GameState.trade_counter(_club, _mine, _theirs)
	var said := UiKit.lbl("Put a pick on each side." if empty else str(verdict["reason"]), UiKit.BODY,
			UiKit.GOOD if yes and not empty else UiKit.TEXT)
	said.name = "TradeVerdict"
	if empty:
		into.add_child(said)
		return
	Parts.hold(said, [Parts.tail(said.text)])
	said.set_meta("code", str(verdict.get("code", "")))
	if verdict.has("in"):
		into.add_child(Deal.trade_gauge(verdict, not counter.is_empty()))
		into.add_child(said)
	else:
		into.add_child(UiParts.point(said, Deal.mark(yes)))   # a rule stops it, whatever they think of it
	if counter.is_empty():
		return
	var row := UiKit.hbox(UiKit.GAP)
	into.add_child(row)
	var ask := UiKit.lbl(str(counter["say"]), UiKit.BODY, UiKit.TEXT)
	ask.name = "TradeCounter"
	Parts.hold(ask, [Parts.tail(ask.text)])
	ask.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ask.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(ask)
	var apply := UiKit.btn("Make that change", UiKit.BODY)
	apply.name = "TradeCounterApply"
	apply.custom_minimum_size = Vector2(0, 44)
	apply.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	apply.pressed.connect(func():
		_mine = (counter["mine"] as Array).duplicate()
		_theirs = (counter["theirs"] as Array).duplicate()
		_build())
	row.add_child(apply)


## Every other club to trade with, with where it is in its cycle; four across where three take
## more height than a low window has.
func _club_sheet() -> void:
	var across := 2
	if _wide():
		across = 4 if UiKit.view_height(_scene) < 640.0 and UiKit.view_width(_scene) >= 900.0 else 3
	_body.add_child(Deal.club_choice(_club, across, func(code: String) -> void:
		if code != _club:
			_theirs = []
		_club = code
		_choosing = false
		_build()))


## A side's picks still to be used tonight and in its next two drafts, a plate each under
## its draft; a tap adds one or takes it out. Under them, how the club got the ones in the
## deal: once for all that came the same way.
func _picks(into: VBoxContainer, side: String) -> void:
	var ours := side == "mine"
	var code := GameState.my_club if ours else _club
	var chosen := _mine if ours else _theirs
	var picks := GameState.club_picks(code)
	if picks.is_empty():
		into.add_child(UiKit.lbl("%s have no picks left to trade." % GameDB.club_name(code), UiKit.BODY, UiKit.TEXT))
		return
	# As many across as "Round 2" has room for under a pick's number.
	var w := UiKit.view_width(_scene)
	var large := UiKit.text_scale > (1.0 if _wide() else 1.15)
	var across := 3 if (large and w < 1100.0) or (_wide() and w < 900.0) else 4
	var drafts := {}
	for pk in picks:
		(drafts.get_or_add(int(pk["year"]), []) as Array).append(pk)
	for year in drafts:
		var group := UiKit.vbox(UiKit.Space.THIN)
		into.add_child(group)
		group.add_child(UiKit.line("Tonight" if int(year) == GameState.season_year else str(year), UiKit.SECONDARY, UiKit.TEXT, true))
		var grid := GridContainer.new()
		grid.columns = across
		grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
		grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
		group.add_child(grid)
		for pk in drafts[year]:
			grid.add_child(_pick_button(pk, chosen, "Mine_" if ours else "Their_"))
		for i in range((drafts[year] as Array).size(), across):
			var gap := Control.new()   # a short row's plates stay the size of the rest
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(gap)
	var told := {}
	for pk in picks:
		if chosen.has(str(pk["id"])):
			(told.get_or_add(_story(pk), []) as Array).append(pk)
	for story in told:
		var v := UiKit.vbox(0)
		into.add_child(v)
		var which := UiKit.lbl(_named(told[story]), UiKit.SECONDARY, UiKit.TEXT, true)
		Parts.hold(which, [Parts.tail(which.text)])
		v.add_child(which)
		var how := Parts.sentence(str(story), UiKit.SECONDARY, UiKit.MUTED)
		how.name = "PickStory_" + str(told[story][0]["id"]).replace(":", "_")
		v.add_child(how)


## A pick as a plate to press: its number tonight over its round, or its round in a later
## draft, and whose it was when the club traded for it.
func _pick_button(pk: Dictionary, chosen: Array, prefix: String) -> UiParts.RowButton:
	var id := str(pk["id"])
	var b := UiParts.RowButton.new()
	b.name = prefix + id.replace(":", "_")
	b.dress(Color.TRANSPARENT, UiKit.PANEL_ALT, UiKit.Space.TIGHT)
	b.tooltip_text = "%s\n%s" % [pick_label(pk), _story(pk)]
	var v := UiKit.vbox(UiKit.Space.TUCK)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(v)
	var figure := UiKit.figure(_figure(pk), UiKit.NUMBER, UiKit.TEXT)
	figure.name = "Value"
	var under := UiKit.line("Round %d" % int(pk["round"]) if _tonight(pk) else "Round", UiKit.FINE, UiKit.MUTED)
	under.name = "Caption"
	var lines: Array = [figure, under]
	if str(pk["origin"]) != str(pk["owner"]):
		lines.append(_from(pk, false))
	for l in lines:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		(l as Label).mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
	if chosen.has(id):
		UiKit.paint_choice(b, true)
	b.pressed.connect(func():
		if chosen.has(id):
			chosen.erase(id)
		elif chosen.size() < GameState.TRADE_MAX:
			chosen.append(id)
		_build())
	return b


## Whether a pick is one of tonight's, with a number in the order.
static func _tonight(pk: Dictionary) -> bool:
	return int(pk["year"]) == GameState.season_year and int(pk.get("spot", 0)) > 0


## What a pick's plate says: its number tonight, else its round.
static func _figure(pk: Dictionary) -> String:
	return str(int(pk["spot"])) if _tonight(pk) else str(ROUNDS_SHORT[clampi(int(pk["round"]) - 1, 0, 3)])


## Whose pick it was before the club traded for it, in that club's ink: "via Eagles" in the
## deal, and the name alone on a pick's own plate, where only some clubs' would have room for
## more. Its three letters where the name has none.
static func _from(pk: Dictionary, in_deal: bool) -> Label:
	var who := GameDB.club_short(str(pk["origin"]))
	var ways := PackedStringArray(["via " + who, who, "via " + str(pk["origin"])] if in_deal else [who, str(pk["origin"])])
	var l := UiKit.fit_line(ways, UiKit.SECONDARY if in_deal else UiKit.FINE,
			UiKit.club_name_colour(UiKit.club_ink(str(pk["origin"]), UiKit.PANEL_ALT)))
	l.name = "Via"
	return l


## How the club came by a pick (GameState.pick_story).
static func _story(pk: Dictionary) -> String:
	return GameState.pick_story(int(pk["year"]), int(pk["round"]), str(pk["origin"]))


## "Pick 7 tonight, first round" / "2028 first round (via Carlton)".
static func pick_label(pk: Dictionary, with_via := true) -> String:
	var nth := str(ROUNDS[clampi(int(pk["round"]) - 1, 0, 3)])
	var text := "Pick %d tonight, %s round" % [int(pk["spot"]), nth] if _tonight(pk) else "%d %s round" % [int(pk["year"]), nth]
	if with_via and str(pk["origin"]) != str(pk["owner"]):
		text += " (via %s)" % GameDB.club_name(str(pk["origin"]))
	return text


## Picks that came the same way, in one line: "Picks 24 and 42 tonight", "2028 first and
## second rounds and 2029 first round"; one pick alone is its label.
static func _named(group: Array) -> String:
	if group.size() == 1:
		return pick_label(group[0], false)
	var tonight := group.filter(_tonight).map(func(pk): return int(pk["spot"]))
	var said: Array = []
	if not tonight.is_empty():
		said.append("%s %s tonight" % ["Pick" if tonight.size() == 1 else "Picks", Draft.picks_words(tonight)])
	var later := {}
	for pk in group:
		if not _tonight(pk):
			(later.get_or_add(int(pk["year"]), []) as Array).append(str(ROUNDS[clampi(int(pk["round"]) - 1, 0, 3)]))
	for year in later:
		var nths: Array = later[year]
		said.append("%d %s round%s" % [int(year), GameState._and_list(nths), "" if nths.size() == 1 else "s"])
	return GameState._and_list(said)


## Calls the change callback, if any.
func _changed() -> void:
	if _on_change.is_valid():
		_on_change.call()


## After an accepted offer, a pick in either package may have changed hands or
## been used: only picks each side still holds stay in its package.
func _prune() -> void:
	var held := func(ids: Array, code: String) -> Array:
		var live := {}
		for pk in GameState.club_picks(code):
			live[str(pk["id"])] = true
		return ids.filter(func(id): return live.has(str(id)))
	_mine = held.call(_mine, GameState.my_club)
	_theirs = held.call(_theirs, _club)
