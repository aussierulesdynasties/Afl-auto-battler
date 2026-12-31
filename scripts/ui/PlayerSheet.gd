class_name PlayerSheet
extends RefCounted
## A player's profile over whatever screen you are on: who he is, his state,
## how good and how much room, what he is picked for, his season, then the
## attributes behind the rating. Read-only apart from any action the host
## offers (Selection offers backing a young player); Close or Back returns you
## to the screen underneath exactly as it was. Used by My list and Team
## selection.

## What his opinion of you does, under the Why button (REFUSE_BELOW, REFUSE_PER_POINT).
const OPINION_RULE := "%s's opinion of you sets how much a talk lifts him.\nUnder %d, he may refuse to re-sign with us.\nEach point under adds %d%% to the odds he refuses."

## The attribute rows on his card (Attributes.CARD_ROWS).
const ATTR_ROWS := Attributes.CARD_ROWS

## How wide the sheet is on a phone, and on a wide screen at standard text, where he stands in
## columns (_wide_sheet).
const SHEET_W := [560.0, 1240.0]
## The view width a wide sheet needs.
const WIDE := 900.0
## The room inside a wide sheet, at standard text (_inside), that gives him three columns and his
## season a place in the head; under it he has two columns.
const THREE := 1000.0
## The room that sets his head in one row.
const HEAD_ROW := 820.0
## The attribute groups in the two columns of ratings that stand in the middle of three columns.
const RATING_COLUMNS := [[0, 2], [1, 3]]
## The least a side column of three is wide, and the longest a rating's bar is wanted, at standard text.
const SIDE_LEAST := 240.0
const BAR_WANTED := 84.0
## How wide the draft's sheet takes a column of ratings to be (_column_room).
const RATINGS_W := 1040.0


## Opens the sheet over `host` and returns its overlay (the host keeps it to
## close on Back). `on_close` runs when Close is pressed. `actions` are what the
## host offers for this player, each {"name", "label", "detail", "run"} (and
## "disabled" when the detail says why it cannot be done now): a line
## of what it does and an outline button above Close. `lead` is a read-only
## block the host puts right under his availability (Team selection: what
## leaving him out would cost).
static func open(host: Control, p: Dictionary, on_close: Callable = Callable(),
		actions: Array = [], lead: Control = null) -> Control:
	var wide := UiKit.view_width(host) >= WIDE
	var box := UiKit.modal_box(host, _wide_sheet() if wide else SHEET_W[0], 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "PlayerProfile"
	UiKit.close_on_outside_tap(box, on_close)
	var v: VBoxContainer = box["body"]
	var nickname_row: Control = null
	if wide:
		_wide_body(v, p, host)
	else:
		nickname_row = profile_body(v, p, host)
	if lead != null:
		# Under how he is now: his availability, and his load and readiness when shown.
		var after: Node = null
		for n in ["ProfileReadiness", "ProfileState"]:
			after = v.find_child(n, true, false)
			if after != null:
				break
		if after == null:
			v.add_child(lead)
		else:
			after.get_parent().add_child(lead)
			after.get_parent().move_child(lead, after.get_index() + 1)
	if nickname_row != null:
		v.add_child(UiKit.spacer(UiKit.Space.ROOM))
		v.add_child(nickname_row)
		v.add_child(UiKit.spacer(UiKit.Space.LOOSE))   # clear of Close

	# What the host offers sits in its own block under a rule, so a line about the
	# action is never read as the end of the scrolled sheet above it. The last of them
	# shares its row with Close.
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "ProfileClose"
	close.pressed.connect(func():
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call())
	if actions.is_empty():
		UiParts.foot(box["footer"], null, [close], wide)
		return overlay
	box["footer"].add_child(UiKit.rule())
	for i in range(actions.size()):
		var action: Dictionary = actions[i]
		var detail := UiKit.lbl(str(action.get("detail", "")), UiKit.SECONDARY, UiKit.TEXT)
		detail.name = "Detail_" + str(action.get("name", ""))
		var act := UiKit.btn(str(action.get("label", "")), UiKit.BODY)
		act.name = str(action.get("name", "Action"))
		act.disabled = bool(action.get("disabled", false))
		act.pressed.connect(action["run"])
		UiParts.foot(box["footer"], detail, [act, close] if i == actions.size() - 1 else [act], wide)
	return overlay


## The profile itself, into `v`: everything the sheet shows above its foot, in the order
## it is asked for: who he is and how good, how he is now, what he is best at, what he has
## done, his life at the club, then every rating.
## Shared by the sheet and the pre-season meeting's PC layout (director,
## 2026-11-24: "put the player's profile on the right"). Returns the row to
## add a first nickname (the sheet sets it at its foot), or null.
static func profile_body(v: VBoxContainer, p: Dictionary, host: Control) -> Control:
	_who(v, p)
	var nickname_row := _record(v, p, host)
	_ratings(v, p, host)
	return nickname_row


## The profile on a wide sheet, seen in one view: who he is, how good and his season across the
## top; under it how he is now and his career, every rating with his DNA, and his life at the
## club, side by side. With less room the first and the last share a column.
static func _wide_body(v: VBoxContainer, p: Dictionary, host: Control) -> void:
	var his_club := str(p.get("club", ""))
	var mine := not GameState.list_player(str(p.get("id", ""))).is_empty()
	var inside := _inside(host)
	var room := inside / UiKit.text_scale
	var three := room >= THREE
	var head := _head(p, his_club, room >= HEAD_ROW)
	if three:
		(head.find_child("HeadRow", true, false) as Container).add_child(_season_in_head(p))
	v.add_child(head)
	var cols := UiKit.hbox(UiKit.Space.BROAD)
	cols.name = "ProfileColumns"
	v.add_child(cols)
	var boosts := BrainRules.dna_rating_boosts(p)
	var shape := _ratings_shape(p, inside, three, not boosts.is_empty())
	var parts := {}
	for one in [["ProfileNow", shape["side"]], ["ProfileRatings", shape["wide"]], ["ProfileLife", shape["side"]]]:
		if str(one[0]) == "ProfileLife" and not three:
			parts["ProfileLife"] = parts["ProfileNow"]
			break
		var c := UiKit.vbox(UiKit.GAP)
		c.name = str(one[0])
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = float(one[1])
		cols.add_child(c)
		parts[c.name as String] = c
	# How he is now, then what he has done and what the club remembers.
	var now: VBoxContainer = parts["ProfileNow"]
	now.add_child(UiKit.section("Condition"))
	_now(now, p, is_rival(p), mine)
	if three:
		_runs(now, p)
	else:
		_season(now, p)
	_career(now, p, mine, his_club)
	# Every rating, and the DNA that lifts some of them in a match.
	var how: VBoxContainer = parts["ProfileRatings"]
	_wide_ratings(how, p, host, boosts, shape)
	var his := UiKit.vbox(UiKit.GAP)
	his.name = "ProfileDNA"
	_dna(his, p, 2 if float(shape["wide"]) >= UiKit.px(DNA_PAIR) else 1, DNA_ROW)
	how.add_child(his)
	his.visible = his.get_child_count() > 0
	if his.visible:
		(his.get_child(0) as Control).visible = false  # its heading's rule keeps it off the ratings
	# His life off the field.
	var life: VBoxContainer = parts["ProfileLife"]
	var nickname_row := _off_field(life, p, host)
	if nickname_row != null:
		# On a wide sheet it is as long as its words, not a bar across the column.
		var add := nickname_row.find_child("NicknameEdit", true, false) as Button
		add.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		add.custom_minimum_size = Vector2(0.0, 36.0)
		life.add_child(nickname_row)
	if three:
		_weighs_apart(life, how, p, float(shape["wide"]))
		_even_out(v, now, how, life, p)


## On three columns how he takes our calls opens at the foot of the widest one, a line each; what
## his opinion does, and what he holds on to, stay under it. The page comes down to show both.
static func _weighs_apart(life: VBoxContainer, how: VBoxContainer, p: Dictionary, across: float) -> void:
	var there := life.find_child("TemperamentReactions", true, false)
	if there == null:
		return
	there.get_parent().remove_child(there)
	there.free()
	_weighs(how, p, across)
	var box := how.get_node("TemperamentReactions") as Control
	box.visible = false
	(life.find_child("TrustWhy", true, false) as Button).pressed.connect(func() -> void:
		box.visible = not box.visible
		if not box.visible:
			return
		await box.get_tree().process_frame
		if not is_instance_valid(box):
			return
		var up := box.get_parent()
		while up != null and not up is ScrollContainer:
			up = up.get_parent()
		if up != null:
			(up as ScrollContainer).ensure_control_visible(box))


## Three columns evened out, once every line has its width. Where one runs past the sheet, what can
## move goes to his life's column: his DNA over it, what the club
## remembers of him under it, or both, whichever fits first or else comes nearest. A column that still
## runs past closes up. The columns show once that is settled.
static func _even_out(v: VBoxContainer, now: VBoxContainer, how: VBoxContainer, life: VBoxContainer, p: Dictionary) -> void:
	var cols := now.get_parent() as Control
	cols.modulate.a = 0.0
	for _i in 3:
		if not v.is_inside_tree():
			return
		await v.get_tree().process_frame
		if not is_instance_valid(v):
			return
	cols.modulate.a = 1.0
	var view := v.get_parent()
	while view != null and not view is ScrollContainer:
		view = view.get_parent()
	if view == null:
		return
	var tall := func(c: Control) -> float: return c.get_combined_minimum_size().y
	var room: float = (view as Control).size.y - (tall.call(v) - tall.call(cols))
	if tall.call(cols) <= room:
		return
	var his := how.get_node("ProfileDNA") as VBoxContainer
	var us := now.get_node_or_null("ProfileWithUs") as Control
	var down := UiKit.vbox(UiKit.GAP)
	down.name = "ProfileDNA"
	if his.visible:
		_dna(down, p, 1, DNA_ROW)
		(down.get_child(0) as Control).visible = false  # the air over it: it stands first there
	var dna_moves := down.get_child_count() > 0
	var best: float = tall.call(cols)
	var picked := [false, false]
	for moves: Array in [[true, false], [false, true], [true, true]]:
		if moves[0] and not dna_moves or moves[1] and us == null or best <= room:
			continue
		var heights: Array = [tall.call(now), tall.call(how), tall.call(life)]
		if moves[0]:
			heights[1] -= tall.call(his) + UiKit.GAP
			heights[2] += tall.call(down) + UiKit.GAP
		if moves[1]:
			heights[0] -= tall.call(us) + UiKit.GAP
			heights[2] += tall.call(us) + UiKit.GAP * 2.0 + UiKit.Space.TIGHT
		if float(heights.max()) < best:
			best = heights.max()
			picked = moves
	if picked[0]:
		how.remove_child(his)
		his.queue_free()
		life.add_child(down)
		life.move_child(down, 0)
	else:
		down.free()
	if picked[1]:
		now.remove_child(us)
		_apart(life)
		life.add_child(us)
	_close_up(how, tall.call(how) - room)
	for column: VBoxContainer in [now, how, life]:
		if tall.call(column) > room:
			column.add_theme_constant_override("separation", UiKit.Space.SNUG)


## Takes `over` out of his ratings' rows, as far as their words let them close up.
static func _close_up(how: VBoxContainer, over: float) -> void:
	var rows := []
	var most := 0
	for column in how.find_children("AttrColumn_*", "", true, false):
		var its := []
		for grid in column.find_children("AttrGrid_*", "", true, false):
			its.append_array(grid.get_children())
		most = maxi(most, its.size())
		rows.append_array(its)
	if over <= 0.0 or most == 0:
		return
	var least := UiKit.FONT.get_height(UiKit.px(UiKit.BODY)) + UiKit.Space.SLIM
	for row: Control in rows:
		row.custom_minimum_size.y = maxf(least, floorf(row.custom_minimum_size.y - over / most))


## The width that stands two of his DNA side by side, and the heights of a DNA's row and of a
## rating's on a wide sheet, where a mouse picks them.
const DNA_PAIR := 480.0
const DNA_ROW := 30.0
const RATING_ROW := 24.0


## The most a wide sheet is wide: bigger text asks for a wider one, so a window with the room keeps
## his three columns.
static func _wide_sheet() -> float:
	return SHEET_W[1] * UiKit.text_scale


## How wide a wide sheet's page is (UiKit.modal_box, less its sides and the scroll bar's lane).
static func _inside(host: Control) -> float:
	return minf(_wide_sheet(), UiKit.view_width(host) - UiKit.Space.PAD * 2.0) - UiKit.Space.COLUMN - UiKit.SCROLL_RAIL


## How a wide sheet's columns share its page: "side" and "wide", the widths of a side column and
## the ratings' own; "groups", the attribute groups in each column of ratings; "names", how wide
## the names in each are; "rooms", how wide each is. The ratings take what their longest names
## and a readable bar need, every bar as long as the next, and the side columns share the rest.
static func _ratings_shape(p: Dictionary, inside: float, three: bool, boosted: bool) -> Dictionary:
	var gaps := float(UiKit.Space.BROAD) * (2.0 if three else 1.0)
	var groups: Array = RATING_COLUMNS if three else [[0, 1, 2, 3]]
	var names := []
	var needs := 0.0
	for column in groups:
		var w := 0.0
		for gi in column:
			var words: Array = (Attributes.GROUPS[gi][1] as Array).map(func(k): return Attributes.label(str(k)))
			if int(gi) == Attributes.GROUPS.size() - 1:
				words.append("Leadership")
			for said in words:
				w = maxf(w, UiKit.BOLD.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x)
		names.append(ceilf(w) + 2.0)
		needs += names[-1] + UiKit.Space.ROOM * 2.0 + UiKit.px(28)
		if boosted:
			needs += UiKit.px(28) + UiKit.Space.ROOM
	var between := float(UiKit.Space.GUTTER) * (groups.size() - 1)
	var wide := (inside - gaps) / 2.0
	if three:
		var most := inside - gaps - UiKit.px(SIDE_LEAST) * 2.0
		wide = clampf(needs + between + UiKit.px(BAR_WANTED) * groups.size(), minf((inside - gaps) * 0.44, most), most)
	var bar := (wide - between - needs) / groups.size()
	var rooms := []
	for w in names:
		rooms.append(w + UiKit.Space.ROOM * 2.0 + UiKit.px(28) + bar + (UiKit.px(28) + UiKit.Space.ROOM if boosted else 0.0))
	return {"side": (inside - gaps - wide) / (2.0 if three else 1.0), "wide": wide, "groups": groups, "names": names,
			"rooms": rooms, "best": PlayerProfile.top_attributes(p).map(func(t): return str(t["key"]))}


## Every rating on a wide sheet, his best three in bold, and under the shorter column how he sits
## against players of his position.
static func _wide_ratings(v: VBoxContainer, p: Dictionary, host: Control, boosts: Dictionary, shape: Dictionary) -> void:
	if not (p.get("attr") is Dictionary) or (p["attr"] as Dictionary).is_empty():
		return
	if boosts.is_empty():
		v.add_child(UiKit.section("Ratings"))
	else:
		# What a + is stands beside the heading, over the numbers that carry one.
		var head := UiKit.section_row("Ratings", "+ is what his DNA adds in a match", "+ from his DNA in a match")
		var note := head.find_child("Side", true, false) as Control
		note.name = "ProfileBoostNote"
		note.tooltip_text = BOOST_SAYS
		note.mouse_filter = Control.MOUSE_FILTER_PASS
		v.add_child(head)
	var last: int = (shape["groups"] as Array).size() - 1
	var lead := attr_bar("leadership", "Leadership", float(Leadership.of(p)), {}, not boosts.is_empty(), INF,
			float(shape["names"][last]) / UiKit.text_scale)
	lead.name = "ProfileLeadership"
	lead.tooltip_text = Leadership.basis_text()
	lead.mouse_filter = Control.MOUSE_FILTER_PASS
	var groups := attr_groups(host, p["attr"], [lead], boosts, shape["groups"], shape)
	groups.name = "ProfileAttributes"
	var row_h := maxf(RATING_ROW, UiKit.FONT.get_height(UiKit.px(UiKit.BODY)) + UiKit.Space.SLIM)
	for grid in groups.find_children("AttrGrid_*", "", true, false):
		for row: Control in grid.get_children():
			row.custom_minimum_size.y = row_h
	v.add_child(groups)
	var says := PlayerProfile.needs_work_line(p)
	if says != "":
		var nl := UiKit.lbl(says, UiKit.SECONDARY, UiKit.TEXT)
		nl.name = "NeedsWork"
		var under := groups.get_child(0) as Container
		under.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		under.add_child(nl)


## Who he is, how he is now and what he is picked for: his top attributes and his DNA.
static func _who(v: VBoxContainer, p: Dictionary) -> void:
	var his_club := str(p.get("club", ""))
	v.add_child(_head(p, his_club))
	_now(v, p, is_rival(p), not GameState.list_player(str(p.get("id", ""))).is_empty())

	# What he is picked for.
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	top_attributes_block(v, p, false, UiKit.BODY, UiKit.SMALL)
	_dna(v, p)


## His DNA, each with its tier, dormant ones greyed (director 18 Dec 2026), `across` side by side,
## then what else he carries.
static func _dna(v: VBoxContainer, p: Dictionary, across := 1, row_h := 40.0) -> void:
	var dna := UiKit.dna_block(p, UiKit.BODY, across, row_h)
	if dna.get_child_count() > 0:
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		v.add_child(dna)
	for t in PlayerDNA.other_traits(p):
		var tl := UiKit.lbl("%s. %s" % [UiKit.dna_label(p, str(t)), Traits.scout(str(t))], UiKit.SMALL,
				UiKit.dna_ink(p, str(t), UiKit.TEXT))
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.name = "Trait_" + str(t)
		TraitLink.tappable(tl, str(t))
		v.add_child(tl)


## What he has done and his life at the club. Returns _off_field's row, or null.
static func _record(v: VBoxContainer, p: Dictionary, host: Control) -> Control:
	_season(v, p)
	_career(v, p, not GameState.list_player(str(p.get("id", ""))).is_empty(), str(p.get("club", "")))
	return _off_field(v, p, host)


## Who he is and how good: his number, name, type and club, his rating and potential on
## their plates (POT as your club knows it: exact for yours, a recruiters' range for
## anyone else), with how he is developing, his age, height and armband beside them.
## `across`: all of it in one row, for a wide sheet.
static func _head(p: Dictionary, his_club: String, across := false) -> Control:
	var type := Roles.label(p)
	var dev := UiKit.lbl(GameState.development_state(p), UiKit.BODY, UiKit.TEXT, true)
	dev.name = "ProfileDevelopment"
	var by_line := line_ratings_text(p)
	var body := PackedStringArray()
	if float(p.get("age", 0.0)) > 0.0:
		body.append("%d years old" % int(p["age"]))
	if float(p.get("height_cm", 0.0)) > 0.0:
		body.append("%d cm" % int(p["height_cm"]))
	# The line he plays in, unless the type above already says it ("Forward", "Key
	# forward") or his rating in each line does, then his armband.
	var who := PackedStringArray()
	var line_name := str(UiKit.ROLE_LABEL.get(str(p["role"]), str(p["role"])))
	if by_line == "" and (type == "" or not type.to_lower().contains(line_name.to_lower())):
		who.append(line_name)
	# His armband now (every club's record); a leader traded away since the
	# 2026 record still reads with the club that named him, in the first season.
	var role := GameState.captaincy_word(p)
	if role == "" and Leadership.role_club(p) != "" and Leadership.role_club(p) != str(p.get("club", "")):
		role = Leadership.role_line(p, GameState.season_year, func(code): return GameDB.club_short(code))
	if role != "":
		who.append(role)
	var lines := [dev]
	# Each on a line of its own, so no line ends on a dot with nothing after it.
	for one in [["ProfileFacts", body], ["ProfileRole", who]]:
		if not (one[1] as PackedStringArray).is_empty():
			var l := UiKit.lbl(("\n" if UiParts.one_column() else " · ").join(one[1]), UiKit.SECONDARY, UiKit.TEXT)
			l.name = str(one[0])
			lines.append(l)
	# His rating in each line he plays, when they differ (director 2026-11-28,
	# decision 3: "show secondary line OVR on the card"); the headline is the best.
	if by_line != "":
		var bl := UiKit.lbl(by_line, UiKit.SECONDARY, UiKit.TEXT)
		bl.name = "ProfileLines"
		lines.append(bl)
	if across:
		for l: Label in lines:
			l.autowrap_mode = TextServer.AUTOWRAP_OFF
	var head := UiParts.player_head(p, his_club, type, str(GameState.pot_view(p)["text"]), lines, across)
	# His club, a tap to its page (rulings no. 113).
	if his_club != "" and GameDB.clubs.has(his_club):
		var ink := (head.find_child("ProfileName", true, false) as Label).get_theme_color("font_color")
		var club_l := UiKit.lbl(GameDB.club_name(his_club) + "  ›", UiKit.SECONDARY, ink, true)
		club_l.name = "ProfileClub"
		club_l.custom_minimum_size.y = 44
		club_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		var who_box := head.find_child("HeadWho", true, false) as Container
		if across:
			# Beside what kind of player he is, on one line.
			club_l.custom_minimum_size.y = 28
			club_l.autowrap_mode = TextServer.AUTOWRAP_OFF
			var type_l := head.find_child("ProfileType", true, false) as Label
			var both := UiKit.hbox(UiKit.Space.COLUMN)
			who_box.remove_child(type_l)
			both.add_child(type_l)
			both.add_child(club_l)
			who_box.add_child(both)
		else:
			who_box.add_child(club_l)
		ClubLink.tappable(club_l, his_club)
	return head


## Sets `l` in a band of its own, so that a man who is out reads as out before anything else.
static func _out_band(l: Label) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = UiKit.PANEL.lerp(UiKit.BAD, 0.16)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = UiKit.Space.PAD
	sb.content_margin_right = UiKit.Space.PAD
	sb.content_margin_top = UiKit.GAP
	sb.content_margin_bottom = UiKit.GAP
	l.add_theme_stylebox_override("normal", sb)
	l.add_theme_color_override("font_color", UiKit.TEXT)


## How he is now: available or not, his mood, his legs, morale and form, what has been
## asked of him and what you have promised him. A rival's is his club's business.
static func _now(v: VBoxContainer, p: Dictionary, rival: bool, mine: bool) -> void:
	var state := PackedStringArray()
	var weeks := int(p.get("injury_weeks", 0))
	if Injuries.concussion_text(p) != "":
		state.append(Injuries.concussion_text(p) + ".")
	elif weeks > 0:
		var out_for := "1 week" if weeks == 1 else "%d weeks" % weeks
		state.append("Out for %s with a %s injury." % [out_for, str(p["injury_kind"])]
				if str(p.get("injury_kind", "")) != "" else "Injured. Out for %s." % out_for)
	elif bool(p.get("rested", false)) and not rival:
		state.append("Rested this week.")
	else:
		state.append("Available.")
	var sl := UiKit.lbl("\n".join(state), UiKit.BODY, UiKit.BAD if weeks > 0 else UiKit.TEXT, true)
	sl.name = "ProfileState"
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if weeks > 0:
		_out_band(sl)
	v.add_child(sl)
	# His concussions once they matter (MedicalPanel): any club's player, a fact,
	# with the panel's odds read from its one constant.
	var head := MedicalPanel.warning(GameState.concussions_in_window(p))
	if head != "":
		var hl := UiKit.lbl(head, UiKit.SMALL, UiKit.BAD, true)
		hl.name = "ProfileConcussions"
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hl)
	# His mood in a word when his morale has no row of its own below, and what it does.
	var mood := PackedStringArray()
	if not rival:
		if not mine:
			mood.append("Mood: %s." % ClubLife.mood(ClubLife.morale(p)).to_lower())
		if ClubLife.mood_effect(ClubLife.morale(p)) != "":
			mood.append(ClubLife.mood_effect(ClubLife.morale(p)))
	if not mood.is_empty():
		var ml := UiKit.lbl(" ".join(mood), UiKit.BODY, UiKit.TEXT)
		ml.name = "ProfileMood"
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(ml)
	# His fatigue, morale and form as numbers (row 183; director, 2026-11-14),
	# each with its bar and what it means. Your own players only.
	if not rival and mine:
		v.add_child(PlayerCondition.sheet_block(p, GameState.form_log, GameState.reserves_log))
	if Ratings.available(p) and not rival:
		var readiness := UiKit.lbl(Workload.description(p), UiKit.SECONDARY, UiKit.TEXT)
		readiness.name = "ProfileReadiness"
		readiness.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(readiness)
	# His form this season, senior and in the twos (ReservesForm): the numbers
	# behind a form mark on Team selection. Your own players only.
	var form_lines := ReservesForm.profile_lines(GameState.form_log, GameState.reserves_log, str(p.get("id", ""))) \
			if not rival else PackedStringArray()
	if not form_lines.is_empty():
		var fl := UiKit.lbl("Match ratings. " + " ".join(form_lines), UiKit.SECONDARY, UiKit.TEXT)
		fl.name = "ProfileForm"
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(fl)
	# His chemistry as a bar (row 125): any club's man, a fact.
	if TeamFamiliarity.line(p) != "":
		var fam := UiKit.vbox(UiKit.Space.SLIM)
		fam.name = "ProfileFamiliarity"
		fam.add_child(ChemistryMeter.familiarity_row(p, UiKit.club_ink(str(p.get("club", GameState.my_club)))))
		var fam_cost := UiKit.lbl(TeamFamiliarity.line(p), UiKit.SECONDARY, UiKit.TEXT)
		fam_cost.name = "ProfileFamiliarityCost"
		fam_cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fam.add_child(fam_cost)
		v.add_child(fam)
	# A run you have promised him (Backing): a fact, not advice.
	var promise := Backing.note(p) if not rival else ""
	if promise != "":
		var pl := UiKit.lbl(promise, UiKit.BODY, UiKit.TEXT)
		pl.name = "ProfileBacking"
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(pl)
	var plan := GameState.train_plan_label(GameState.plan_for(p))
	if plan != "" and not rival:
		var fl := UiParts.fact_line([["Development focus", plan]])
		fl.name = "ProfileFocus"
		v.add_child(fl)


## Air over the next thing in `v`, when something stands there already.
static func _apart(v: VBoxContainer) -> void:
	if v.get_child_count() > 0:
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))


## His season (PlayerProfile.production): "title" ("2026 season"), "side" ("A game, over 23
## games"), the "figures" and a "note" (his Brownlow votes).
static func _season_said(p: Dictionary) -> Dictionary:
	var prod := PlayerProfile.production(p)
	var said := str(prod["title"]).split(", ")
	var figures: Array = prod.get("items", [])
	var side := said[1] if said.size() > 1 else ""
	if not figures.is_empty():
		side = "A game, over %s" % side if side != "" else "A game"
	return {"title": said[0], "side": side, "figures": figures, "note": str(prod.get("note", ""))}


## What he has done: his season's figures side by side, and how far he runs.
static func _season(v: VBoxContainer, p: Dictionary) -> void:
	var said := _season_said(p)
	_apart(v)
	v.add_child(UiKit.section_row(said["title"], said["side"]))
	if (said["figures"] as Array).is_empty():
		v.add_child(UiKit.lbl("No stats on record.", UiKit.BODY, UiKit.MUTED))
	else:
		v.add_child(UiParts.stat_strip(said["figures"]))
	if said["note"] != "":
		v.add_child(UiKit.lbl(said["note"], UiKit.BODY, UiKit.TEXT, true))
	_runs(v, p)


## The same at the end of a wide sheet's head: what season, over its figures.
static func _season_in_head(p: Dictionary) -> Control:
	var said := _season_said(p)
	var c := UiKit.vbox(UiKit.Space.THIN)
	c.name = "HeadSeason"
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var top := UiKit.hbox(UiKit.Space.ROOM)
	top.add_child(UiKit.line(said["title"], UiKit.SECONDARY, UiKit.TEXT, true))
	var beside := " · ".join(PackedStringArray([said["side"], said["note"]]).slice(0, 2 if said["note"] != "" else 1))
	top.add_child(UiKit.fit_line(PackedStringArray([beside, said["side"], ""]), UiKit.SECONDARY, UiKit.TEXT))
	c.add_child(top)
	if (said["figures"] as Array).is_empty():
		c.add_child(UiKit.lbl("No stats on record.", UiKit.BODY, UiKit.TEXT))
	else:
		c.add_child(UiParts.stat_strip(said["figures"]))
	return c


## How far he has run a game this season, once he has played one.
static func _runs(v: VBoxContainer, p: Dictionary) -> void:
	var season_stats: Dictionary = GameState.season_tally.get(str(p.get("id", "")), {})
	var season_games := int(season_stats.get("games", 0))
	var season_distance := float(season_stats.get("distance_run", 0.0))
	if season_games > 0 and season_distance > 0.0:
		var gps := UiKit.lbl("He runs %.1f km a game this season." % [
				season_distance / 1000.0 / float(season_games)], UiKit.SECONDARY, UiKit.TEXT)
		gps.name = "ProfileGPS"
		v.add_child(gps)


## His senior career (Career.gd): his story, his games and goals, and the clubs when he
## has played for more than one, then what the club remembers of him.
static func _career(v: VBoxContainer, p: Dictionary, mine: bool, his_club: String) -> void:
	# Career through the last finished season plus this one so far, so it never
	# trails the "With us" line (which counts this season). Shown only when he
	# has played for someone else too; at one club the "With us" line is the
	# same fact once.
	var tally: Dictionary = GameState.season_tally.get(str(p.get("id", "")), {})
	var live: bool = int(Career.of(p).get("through", 0)) < GameState.season_year
	var tot := Career.totals_text(p, int(tally.get("games", 0)) if live else 0,
			int(tally.get("goals", 0)) if live else 0)
	var only_us := mine and GameState.with_us_text(p) != "" and _only_club(p, GameState.my_club)
	# Then the facts on record from his career (CareerRecord, T5.r110): his
	# debut, milestone games, flags and awards, each said once - what the "With
	# us" block below already says is left to it.
	# His story leads the section (CareerTale; director 2026-11-10), and the
	# fact lines under it leave out what it already says.
	var told := career_story(p, mine)
	var story: Array = told["story"]
	var facts: Array = told["facts"]
	var unplayed := tot == "" and facts.is_empty() and not only_us and story.is_empty()
	if (tot != "" and not only_us) or not facts.is_empty() or unplayed or not story.is_empty():
		_apart(v)
		v.add_child(UiKit.section("Career"))
	if not story.is_empty():
		# One passage beside a bar in his club's colour, set apart from the facts.
		var story_box := UiKit.club_section_body(his_club, _story_body(story, his_club),
				UiKit.club_ink(his_club) if his_club != "" else UiKit.MUTED)
		story_box.name = "CareerStoryBox"
		v.add_child(story_box)
		v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	if tot != "" and not only_us:
		var cl := UiKit.lbl(tot, UiKit.BODY, UiKit.TEXT, true)
		cl.name = "ProfileCareer"
		v.add_child(cl)
		var clubs := Career.club_lines(p, func(code): return GameDB.club_name(code))
		if clubs.size() > 1:
			for line in clubs:
				v.add_child(UiKit.lbl(str(line), UiKit.SECONDARY, UiKit.TEXT))
	var fi := 0
	for f in facts:
		var fl := UiKit.lbl(str(f["text"]), UiKit.BODY, UiKit.TEXT, bool(f["bold"]))
		fl.name = "CareerFact_%d" % fi
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(fl)
		fi += 1
	if unplayed:
		var none := UiKit.lbl("Yet to play a senior game.", UiKit.BODY, UiKit.MUTED)
		none.name = "CareerNone"
		v.add_child(none)
	# What the club remembers of him (P-37): his games and goals with you, then
	# the three facts that matter most, newest first. Read-only.
	var remembered := with_us_block(p, true) if mine else null
	if remembered != null:
		_apart(v)
		v.add_child(remembered)


## The honours that lead a career's story with their medal: how the story keys each, and its art.
const STORY_MEDALS := [["brownlow:", "league_bnf_medal"], ["coleman:", "leading_goalkicker_medal"],
		["rising_star:", "rising_star"]]


## His story as it is read: his highest honour first, set large beside its medal, then the
## rest as one passage ("CareerStory"). A story without one is the passage alone.
static func _story_body(story: Array, his_club: String) -> Control:
	var rest := story.duplicate()
	var top := _top_honour(story)
	if not top.is_empty():
		rest.erase(top[0])
	var passage := UiKit.lbl(CareerTale.text(rest if not rest.is_empty() else story), UiKit.BODY, UiKit.TEXT)
	passage.name = "CareerStory"
	passage.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if top.is_empty():
		return passage
	var said := passage
	var v := UiKit.vbox(UiKit.GAP)
	if not rest.is_empty():
		said = UiKit.lbl(str(top[0]["text"]), UiKit.HEADING, UiKit.TEXT, true)
		said.name = "CareerHonour"
	else:
		UiKit.set_font_size(said, UiKit.HEADING)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var h := UiKit.hbox(UiKit.Space.PAD)
	var medal := HonoursArt.view(str(top[1]), 48.0, his_club, 0, "")
	medal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(medal)
	h.add_child(said)
	v.add_child(h)
	if not rest.is_empty():
		v.add_child(passage)
	return v


## The line of `story` that tells his highest honour with a medal of its own, and that
## medal's art: [the line, the art], [] with none.
static func _top_honour(story: Array) -> Array:
	for one in STORY_MEDALS:
		for line in story:
			for key in str(line.get("key", "")).split(",", false):
				if key.begins_with(str(one[0])) and HonoursArt.has_art(str(one[1])):
					return [line, one[1]]
	return []


## His life at the club: his family in the game, his nickname and what he does outside
## footy, his temperament, what he thinks of you, what he wants, his mates and rivals.
## Returns _identity's row (a first nickname to add), or null.
static func _off_field(v: VBoxContainer, p: Dictionary, host: Control) -> Control:
	var box := UiKit.vbox(UiKit.Space.TIGHT)
	box.name = "ProfileOffField"
	var family := FamilyLine.make(p, host)
	if family != null:
		box.add_child(family)
	# A son of a man you coached, not on your list yet: what he makes of you (once he is, _trust says it).
	var son := Sons.line(GameState, p) if str(p.get("club", "")) != GameState.my_club else ""
	if son != "":
		var sl := UiKit.lbl(son, UiKit.SMALL, UiKit.TEXT)
		sl.name = "ProfileSon"
		sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(sl)
	var later := _identity(box, p)
	_trust(box, p)
	if box.get_child_count() == 0:
		box.free()
		return later
	_apart(v)
	v.add_child(UiKit.section("Off the field"))
	v.add_child(box)
	return later


## The attributes behind the rating: the deepest layer, last.
static func _ratings(v: VBoxContainer, p: Dictionary, host: Control) -> void:
	if not (p.get("attr") is Dictionary) or (p["attr"] as Dictionary).is_empty():
		return
	v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	v.add_child(UiKit.section("Ratings"))
	# His own rating with his DNA's boost beside it (director 17 Dec 2026,
	# "Let it run past 99": the boost counts inside a match only).
	var boosts := BrainRules.dna_rating_boosts(p)
	if not boosts.is_empty():
		v.add_child(_boost_note())
	var lead := attr_bar("leadership", "Leadership", float(Leadership.of(p)), {}, not boosts.is_empty())
	lead.name = "ProfileLeadership"
	var groups := attr_groups(host, p["attr"], [lead], boosts)
	groups.name = "ProfileAttributes"
	v.add_child(groups)
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var lead_note := UiKit.lbl(Leadership.basis_text(), UiKit.SECONDARY, UiKit.MUTED)
	lead_note.name = "ProfileLeadershipNote"
	lead_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(lead_note)


## What the + beside a rating is.
const BOOST_SAYS := "A + is what his DNA adds to that rating in a match, only when he is doing what that DNA does."


## The same, over his ratings.
static func _boost_note() -> Label:
	var bn := UiKit.lbl(BOOST_SAYS, UiKit.SECONDARY, UiKit.MUTED)
	bn.name = "ProfileBoostNote"
	bn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return bn


## How wide each of `columns` of ratings stands on the draft's sheet (INF for a card with none).
static func _column_room(host: Control, columns: int) -> float:
	if columns == 0:
		return INF
	var sheet := minf(RATINGS_W, UiKit.view_width(host) - UiKit.Space.PAD * 2.0)
	var inside := sheet - UiKit.Space.COLUMN * 2.0 - UiKit.SCROLL_RAIL
	return (inside - UiKit.Space.BROAD * (columns - 1)) / columns


## His attributes in their four groups (Attributes.GROUPS), each under its own
## small heading: one column on a phone, two from 520 px. A Speed judged from
## his game reads as plain Speed (director 18 Dec 2026: "remove (est.) from the
## speed lol, player facing info doesnt need to explain every fucking minutae");
## `extra` rows (Leadership) close the last group. `boosts`
## (BrainRules.dna_rating_boosts) puts his DNA's boost beside each rating it
## lifts. The profile sheet and the draft detail share it, so every card reads
## the same. `across` stands the groups side by side instead, each entry the groups
## of one column; `shape` (_ratings_shape) says how wide each column and its names are, and which
## ratings are his "best", in bold.
static func attr_groups(host: Control, attr: Dictionary, extra: Array = [], boosts: Dictionary = {},
		across: Array = [], shape := {}) -> BoxContainer:
	var page: BoxContainer = UiKit.vbox(UiKit.Space.THIN) if across.is_empty() \
			else UiKit.hbox(UiKit.Space.BROAD if shape.is_empty() else UiKit.Space.GUTTER)
	var column_of := {}
	for c in range(across.size()):
		var col := UiKit.vbox(UiKit.Space.THIN)
		col.name = "AttrColumn_%d" % c
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if not shape.is_empty():
			col.size_flags_stretch_ratio = float(shape["rooms"][c])
		page.add_child(col)
		for gi in across[c]:
			column_of[int(gi)] = col
	for gi in Attributes.GROUPS.size():
		var g: Array = Attributes.GROUPS[gi]
		var box: BoxContainer = column_of.get(gi, page)
		if box.get_child_count() > 0:
			box.add_child(UiKit.spacer(UiKit.GAP))
		var head := UiKit.subhead(str(g[0]))
		head.name = "AttrGroup_%d" % gi
		box.add_child(head)
		var grid := GridContainer.new()
		grid.name = "AttrGrid_%d" % gi
		grid.columns = 1 if not across.is_empty() or UiKit.view_width(host) < 520.0 else 2
		grid.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
		grid.add_theme_constant_override("v_separation", 0)
		box.add_child(grid)
		var name_w := ATTR_W
		for c in range(across.size() if not shape.is_empty() else 0):
			if gi in across[c]:
				name_w = float(shape["names"][c]) / UiKit.text_scale
		for key in g[1]:
			grid.add_child(attr_bar(str(key), Attributes.label(str(key)), float(attr.get(key, 0.0)),
					boosts.get(key, {}), not boosts.is_empty(), _column_room(host, across.size()) if shape.is_empty() else INF,
					name_w, str(key) in shape.get("best", [])))
		if gi == Attributes.GROUPS.size() - 1:
			for row in extra:
				grid.add_child(row)
	return page


## Top attributes and the Needs work line: his
## three highest-rated football attributes with their ratings, whatever their
## level, then how he sits against players of his position. `hidden` (a draft
## prospect whose ratings the club cannot see) names the three with the
## scouts' grade word instead of a number. Shared by the profile sheet and the
## draft detail so every card says it the same way.
static func top_attributes_block(v: VBoxContainer, p: Dictionary, hidden: bool, size: int, note_size: int) -> void:
	var top := PlayerProfile.top_attributes(p)
	var head: Label = UiKit.section("Top attributes") if size >= UiKit.BODY else UiKit.subhead("Top attributes")
	head.name = "TopAttributesHead"
	v.add_child(head)
	if top.is_empty():
		var none := UiKit.lbl("No ratings on record yet.", note_size, UiKit.MUTED)
		none.name = "TopAttributesNone"
		v.add_child(none)
	for t in top:
		var row: HBoxContainer
		if hidden:
			row = UiKit.hbox(UiKit.GAP)
			var sn := UiKit.lbl(str(t["label"]), size, UiKit.TEXT)
			sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(sn)
			row.add_child(UiKit.line(PlayerProfile.grade(PlayerProfile.percentile(p, str(t["key"]))), size, UiKit.TEXT, true))
		else:
			row = UiParts.bar_row(str(t["label"]), str(t["value"]), float(t["value"]) / 99.0, attr_colour(float(t["value"])), ATTR_W)
		row.name = "TopAttr_" + str(t["key"])
		v.add_child(row)
	if top.size() in [1, 2]:
		var short := UiKit.lbl("Only %d of his attributes are rated." % top.size(), note_size, UiKit.MUTED)
		short.name = "TopAttributesShort"
		v.add_child(short)
	var nw := PlayerProfile.needs_work_line(p)
	if nw != "":
		var nl := UiKit.lbl(nw, note_size, UiKit.TEXT)
		nl.name = "NeedsWork"
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(nl)


## The room every attribute's name gets beside its bar ("Uncontested marking").
const ATTR_W := 138.0


## The same three on a compact card (Team builder, Training, Off-season;
## director, 2026-11-10: "Yes, add them"): top_attributes_block's rows, the
## attribute in grey and its rating beside it in bold, without the heading
## or the Needs work line. Three short rows for a card two across a phone;
## `one_line` sets them side by side for a row as wide as the page, and they
## wrap to a second line before anything is cut. `size` is the type role.
static func top_three(p: Dictionary, size: int, one_line := false) -> Control:
	var top := PlayerProfile.top_attributes(p)
	var box: Container
	if one_line:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", UiKit.Space.LOOSE)
		flow.add_theme_constant_override("v_separation", 0)
		box = flow
	else:
		box = UiKit.vbox(0)
		# As wide as its longest attribute, however wide the card: each rating
		# stays beside its attribute (director, 2026-10-14, UiKit.near_figure).
		box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.name = "TopThree"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t in top:
		var row := UiKit.hbox(UiKit.Space.SNUG if one_line else UiKit.GAP)
		row.name = "TopAttr_" + str(t["key"])
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sn := UiKit.line(str(t["label"]), size, UiKit.MUTED)
		sn.name = "Attr"
		sn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not one_line:
			sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sn)
		var val := UiKit.line(str(t["value"]), size, UiKit.TEXT, true)
		val.name = "Value"
		val.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(val)
		box.add_child(row)
	return box


## Whether every skill's name and a two-figure rating fit on one line `width`
## wide at text `size` (a top_three row: name, 8 px, rating). The director's
## skill names run to "Uncontested marking" (row 200): a half-width card on a
## small phone can't hold it, and a card that can't goes one across.
static func top_three_fits(width: float, size: int) -> bool:
	var fs := UiKit.px(size)
	var num := UiKit.FONT.get_string_size("99", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	for label in PlayerProfile.ATTR_LABELS.values():
		if UiKit.FONT.get_string_size(str(label), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0 + num > width:
			return false
	return true


## The height top_three's three rows take on a card, at the text size.
static func top_three_height(size: int) -> float:
	return 3.0 * ceilf(UiKit.FONT.get_height(UiKit.px(size)))


## "With us": his games and goals for your club, then up to three remembered
## facts (Remembered.gd), each on a line of its own, newest first. Null for
## someone yet to play for you.
## `lead`: under a section heading of its own (the profile), else a small one.
static func with_us_block(p: Dictionary, lead := false) -> Control:
	var w := GameState.with_us(p)
	var head := Remembered.head(w)
	if head == "":
		return null
	var box := UiKit.vbox(UiKit.Space.THIN)
	box.name = "ProfileWithUs"
	var title: Label = UiKit.section("With us") if lead else UiKit.lbl("With us", UiKit.BODY,
			UiKit.club_name_colour(UiKit.club_ink(GameState.my_club)), true)
	title.name = "WithUsTitle"
	box.add_child(title)
	var hl := UiKit.lbl(head, UiKit.BODY, UiKit.TEXT, true)
	hl.name = "WithUsHead"
	box.add_child(hl)
	var i := 0
	for line in Remembered.sheet_lines(p, GameState.career_facts, GameState.my_club, w, GameState.LEARN_JOBS):
		var l := UiKit.lbl(str(line), UiKit.BODY, UiKit.TEXT)
		l.name = "Remembered_%d" % i
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
		i += 1
	return box


## His career facts on record (CareerRecord.lines), less what his "With us"
## lines say when he is yours.
static func career_facts(p: Dictionary, mine: bool) -> Array:
	return career_story(p, mine)["facts"]


## His story (CareerTale.tell) and his career facts on record, each fact said
## once: the story leaves out what his "With us" lines say, and the fact lines
## leave out what either says. {"story": [...], "facts": [...]}
static func career_story(p: Dictionary, mine: bool) -> Dictionary:
	var skip := {}
	var w := GameState.with_us(p)
	if mine and Remembered.head(w) != "":
		skip = Remembered.sheet_keys(p, GameState.career_facts, GameState.my_club, w, GameState.LEARN_JOBS)
	var ctx := CareerTale.context(skip)
	ctx["name"] = GameDB.player_display_name(p)
	var story := CareerTale.tell(p, ctx)
	var both := skip.duplicate()
	both.merge(CareerTale.keys(story))
	return {"story": story, "facts": CareerRecord.lines(p, GameState.honour_roll, GameState.milestone_log,
			GameState.my_club, func(code): return GameDB.club_name(code), both)}


## True when every season on his record was at this club.
## No stints yet means a first season, all of it here (a debutant's games are
## his "With us" line, said once).
static func _only_club(p: Dictionary, code: String) -> bool:
	var stints: Array = Career.of(p).get("stints", [])
	for st in stints:
		if str(st[0]) != code:
			return false
	return true


## A rating's row: its label, a bar filled to value out of 99 in attr_colour, and the number.
## `boost` (one row of BrainRules.dna_rating_boosts) adds "+N" after the
## rating; `reserve` keeps that column on a row without one, so every bar on a
## card with any boost stays in line. `room` is how wide the row will be, when that is known;
## `name_w` how wide its name stands, `best` sets that in bold.
static func attr_bar(key: String, label: String, value: float, boost: Dictionary = {}, reserve := false,
		room := INF, name_w := ATTR_W, best := false) -> Control:
	if reserve:
		room -= UiKit.px(28) + UiKit.Space.ROOM
	var h := UiParts.bar_row(label, str(int(round(value))), value / 99.0, attr_colour(value), name_w, UiKit.BODY, room)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if best:
		(h.find_child("Name", true, false) as Label).add_theme_font_override("font", UiKit.BOLD)
	# His DNA's boost on this rating, in that DNA's tier ink (his DNA list above
	# says how each plays).
	if not boost.is_empty():
		var d: Dictionary = boost["dna"]
		var bl := UiKit.line("+%d" % roundi(float(boost["boost"])), UiKit.SECONDARY, UiKit.dna_tier_ink(d), true)
		bl.name = "Boost_" + key
		bl.custom_minimum_size = Vector2(UiKit.px(28), 0)
		bl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bl)
	elif reserve:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(UiKit.px(28), 0)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(gap)
	return h


## Where a rating's colour changes, every card and the training rows alike:
## green from 85 (mid-80s reads as elite), white from 52, khaki from 33, red
## below (director 2026-11-27, option D).
const COLOUR_CUTS := [85.0, 52.0, 33.0]


## A rating's colour by COLOUR_CUTS: good, emphasis, a muted gold, or bad.
static func attr_colour(v: float) -> Color:
	if v >= float(COLOUR_CUTS[0]):
		return UiKit.GOOD
	if v >= float(COLOUR_CUTS[1]):
		return UiKit.EMPH
	if v >= float(COLOUR_CUTS[2]):
		return Color(0.80, 0.76, 0.55)
	return UiKit.BAD


## Your player's opinion of you out of 100 (Trust.opinion; 50 until something
## passes between you), with the rule and his reasons one tap away. Only your
## own players.
## A player on another club: his load, mood and promises are private to that club.
static func is_rival(p: Dictionary) -> bool:
	var c := str(p.get("club", ""))
	return c != "" and c != GameState.my_club


## His ambition for the season: what he wants in his own terms, then where it
## stands. A met one reads GOOD, a soured one BAD; an open one plain TEXT.
static func _ambition(block: VBoxContainer, want: Dictionary) -> void:
	var av := UiKit.vbox(UiKit.Space.SLIM)
	av.name = "ProfileAmbition"
	var head := UiKit.lbl("Ambition: " + str(want["want"]) + ".", UiKit.SMALL, UiKit.HEAD, true)
	head.name = "AmbitionWant"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	av.add_child(head)
	var ink := UiKit.TEXT
	match str(want["state"]):
		"met":
			ink = UiKit.GOOD
		"soured":
			ink = UiKit.BAD
	var st := UiKit.lbl(str(want["status"]), UiKit.SMALL, ink)
	st.name = "AmbitionStatus"
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	av.add_child(st)
	block.add_child(av)


## Adds his trust section to v: his temperament, bonds, and for your own player his promises,
## faction and ambition.
static func _trust(v: VBoxContainer, p: Dictionary) -> void:
	var id := str(p.get("id", ""))
	var mine := not GameState.list_player(id).is_empty()
	var temps := RelationsView.temperaments(p)
	var ties := RelationsView.bonds(GameState, id)
	var words := RelationsView.promises(GameState, id) if mine else []
	var group := RelationsView.faction(GameState, id) if mine else ""
	var want := RelationsView.ambition(GameState, p) if mine else {}
	if not mine and temps.is_empty() and ties.is_empty():
		return
	var block := UiKit.vbox(UiKit.GAP)
	block.name = "ProfileRelations"
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	v.add_child(block)
	# His temperament: who he is in the rooms, any club's man, a fact.
	if not temps.is_empty():
		var labels := PackedStringArray()
		for t in temps:
			labels.append(str(t["label"]))
		var tl := UiKit.lbl(" and ".join(labels) + ".", UiKit.BODY, UiKit.HEAD, true)
		tl.name = "TemperamentWords"
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(tl)
		for t in temps:
			if str(t["text"]) == "":
				continue
			var dl := UiKit.lbl(str(t["text"]), UiKit.SMALL, UiKit.TEXT)
			dl.name = "Temperament_" + str(t["key"])
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			block.add_child(dl)
	# What he was before a coach changed him, any club's man (TemperTurns).
	for was in TemperTurns.history(GameState.career_facts, id, GameDB.player_display_name(p)):
		var hl := UiKit.lbl(str(was), UiKit.SMALL, UiKit.TEXT)
		hl.name = "TemperamentWas"
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(hl)
	if mine:
		_opinion(block, p, temps)
	elif Comebacks.page_line(GameState, p) != "":
		# You let him go, and he would bring it back with him.
		var hurt := UiKit.lbl(Comebacks.page_line(GameState, p), UiKit.SMALL, UiKit.TEXT)
		hurt.name = "ProfileHurt"
		hurt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(hurt)
	# What he wants from his season (Ambitions), and where it stands.
	if not want.is_empty():
		_ambition(block, want)
	# The group of unhappy players he stands with (Factions), in words.
	if group != "":
		var gl := UiKit.lbl(group, UiKit.SMALL, UiKit.TEXT)
		gl.name = "ProfileFaction"
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(gl)
	# His mates and rivals, each name a tap to his profile.
	if not ties.is_empty():
		var bl := UiKit.vbox(UiKit.Space.SLIM)
		bl.name = "ProfileBonds"
		for b in ties:
			var club := str(b["club"])
			var ink := UiKit.club_name_colour(UiKit.club_ink(club)) if club != "" else UiKit.TEXT
			var row := UiKit.hbox(UiKit.GAP)
			row.name = "Bond_" + str(b["id"])
			var kl := UiKit.lbl(str(b["label"]) + ":", UiKit.SMALL, UiKit.TEXT)
			# The kind keeps its width: the name beside it is the one that wraps.
			kl.autowrap_mode = TextServer.AUTOWRAP_OFF
			kl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(kl)
			var nl := UiKit.lbl(str(b["name"]), UiKit.SMALL, ink, true)
			nl.name = "BondName"
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nl.custom_minimum_size.y = 32
			nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			NameLink.tappable(nl, str(b["id"]))
			row.add_child(nl)
			bl.add_child(row)
		block.add_child(bl)
		# Who he won't be traded without this season (MateMoves).
		var stays := MateMoves.wont_split(GameState, [p])
		if stays != "":
			var sl := UiKit.lbl(stays, UiKit.SMALL, UiKit.TEXT)
			sl.name = "ProfileWontSplit"
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			block.add_child(sl)
	# Your word to him, beyond a run (Backing says that one above).
	for w in words:
		var wl := UiKit.lbl(str(w), UiKit.SMALL, UiKit.TEXT)
		wl.name = "ProfilePromise"
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(wl)
	# He is the kind of man who would not forgive it (TemperTurns).
	if not words.is_empty() and TemperTurns.risk_line(GameState, p, "word") != "":
		var rl := UiKit.lbl("%s will find it hard to forgive you if you break your promise." % GameDB.player_display_name(p), UiKit.SMALL, UiKit.TEXT)
		rl.name = "PromiseTurn"
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(rl)


## Your player's opinion of you out of 100, with Why: the rule, what is
## fading and how long it has left, what he will not forget, and how his
## temperament weighs your calls.
static func _opinion(block: VBoxContainer, p: Dictionary, temps: Array) -> void:
	var id := str(p.get("id", ""))
	var o := RelationsView.opinion(GameState.relations, id)
	var name := GameDB.player_display_name(p)
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "ProfileTrust"
	# "50 out of 100" wraps as one piece, never "out of" on one line and "100." on the next.
	var nb := String.chr(0xA0)
	var tl := UiKit.lbl(Trust.OPINION_LINE.replace(" out of ", nb + "out" + nb + "of" + nb) % [name, int(o["shown"])] + ".",
			UiKit.BODY, UiKit.TEXT)
	tl.name = "TrustWords"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(tl)
	var why := UiKit.btn("Why", UiKit.SMALL)
	why.name = "TrustWhy"
	why.custom_minimum_size = Vector2(72, 48)
	row.add_child(why)
	block.add_child(row)
	# How much of 100, with a line where he starts to think of leaving.
	var bar := UiKit.meter(float(o["shown"]) / 100.0, UiKit.BAD if int(o["shown"]) < Contracts.REFUSE_BELOW
			else UiKit.label_ink(), 9.0, float(Contracts.REFUSE_BELOW) / 100.0)
	bar.name = "TrustMeter"
	block.add_child(bar)
	# The breakdown: the rule in three points, then each list under its own heading.
	var list := UiKit.vbox(UiKit.Space.OPEN)
	list.name = "TrustReasons"
	list.visible = false
	var rule := UiKit.vbox(UiKit.Space.THIN)
	for said in (OPINION_RULE % [name, Contracts.REFUSE_BELOW, Contracts.REFUSE_PER_POINT]).split("\n"):
		rule.add_child(UiParts.point(UiKit.lbl(said, UiKit.BODY, UiKit.TEXT)))
	list.add_child(rule)
	# Scars (a mark that never fades) are set apart from what fades: bold, and
	# listed with what he remembers.
	_lines(list, "OpinionMarks", "Fading", o["marks"].filter(func(m): return int(m["weeks"]) >= 0)
			.map(func(m): return str(m["text"])))
	_lines(list, "OpinionGoodYears", "Good years: these never fade", o["marks"].filter(func(m): return int(m["weeks"]) < 0 and int(m["points"]) > 0)
			.map(func(m): return str(m["text"])), true)
	_lines(list, "OpinionScars", "Scars: these never fade", o["marks"].filter(func(m): return int(m["weeks"]) < 0 and int(m["points"]) <= 0)
			.map(func(m): return str(m["text"])), true)
	_lines(list, "OpinionMemory", "He remembers", o["reasons"])
	if not temps.is_empty():
		_weighs(list, p)
	block.add_child(list)
	why.pressed.connect(func():
		list.visible = not list.visible
		why.text = "Hide" if list.visible else "Why")


## How his temperament weighs what happens to him, a row each: what it is, a bar to the
## right for more and to the left for less, and how much more or less it counts with him,
## under the temperament that does it. `across`: how wide `list` is when that is room enough for
## each on one line, the bars taking what the words leave.
static func _weighs(list: VBoxContainer, p: Dictionary, across := 0.0) -> void:
	var reactions := Temperament.reactions(p)
	if reactions.is_empty():
		return
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "TemperamentReactions"
	box.add_child(UiKit.section("How he takes your calls") if across > 0.0 else UiKit.subhead("How he takes your calls"))
	var words_w := 0.0
	if across > 0.0:
		box.add_theme_constant_override("separation", UiKit.Space.THIN)
		for r in reactions:
			words_w = maxf(words_w, ceilf(UiKit.FONT.get_string_size(str(Temperament.reaction_parts(str(r["lever"]), 1.1)[0]),
					HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x) + 2.0)
	var said := ""
	for r in reactions:
		if str(r["label"]) != said:
			said = str(r["label"])
			box.add_child(UiKit.lbl(said, UiKit.SECONDARY, UiKit.TEXT, true))
		var row := UiKit.hbox(UiKit.GAP)
		row.name = "Weighs_" + str(r["lever"])
		var words := Temperament.reaction_parts(str(r["lever"]), float(r["mult"]))
		var what := UiKit.lbl(str(words[0]), UiKit.SECONDARY, UiKit.TEXT)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		var swing := UiParts.Swing.new(float(r["mult"]))
		row.add_child(swing)
		if across > 0.0:
			what.custom_minimum_size.x = words_w
			what.size_flags_horizontal = Control.SIZE_FILL
			swing.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var much := UiKit.line(str(words[1]), UiKit.SECONDARY, UiKit.TEXT, true)
		much.custom_minimum_size.x = float(UiKit.px(104))
		row.add_child(much)
		box.add_child(row)
	list.add_child(box)


## A small heading and its lines, into `list`; nothing when there are none.
static func _lines(list: VBoxContainer, node_name: String, head: String, lines: Array, bold := false) -> void:
	if lines.is_empty():
		return
	var box := UiKit.vbox(UiKit.Space.TIGHT)
	box.name = node_name
	box.add_child(UiKit.subhead(head))
	for t in lines:
		var l := UiKit.lbl(str(t), UiKit.SMALL, UiKit.TEXT, bold)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
	list.add_child(box)


## FL-005: his nickname beside the full name, and one thing he does outside
## footy - quiet text, never a rating, never read by the game. Your own player's
## nickname can be changed or removed here.
## Nickname and the club he followed. Returns the row to add a first nickname
## when he has none (it goes at the foot of the profile, not at the top as an
## empty button), else null.
static func _identity(v: VBoxContainer, p: Dictionary) -> Control:
	var nick := FictionalIdentity.nickname(p)
	var row: Control = UiKit.hbox(UiKit.GAP)
	row.name = "ProfileNickname"
	var nl := UiKit.lbl("\"%s\"" % nick if nick != "" else "", UiKit.BODY, UiKit.MUTED)
	nl.name = "NicknameText"
	# One line, never a letter per line: the open field must not squeeze it.
	nl.autowrap_mode = TextServer.AUTOWRAP_OFF
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nl)
	var mine := not GameState.list_player(str(p.get("id", ""))).is_empty()
	if mine:
		var add_text := "Add a nickname"
		var edit := UiKit.btn(add_text if nick == "" else "Change", UiKit.SMALL)
		edit.name = "NicknameEdit"
		edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if nick == "":
			# No nickname yet: a button across the foot, not a chip.
			edit.custom_minimum_size = Vector2(0, 48)
			edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var field := UiKit.search_field(nick, "Nickname, or leave it blank")
		field.name = "NicknameField"
		field.max_length = GameState.NICKNAME_MAX
		field.visible = false
		field.custom_minimum_size = Vector2(180, 0)
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if nick == "":
			# The field opens above the button.
			var stack := UiKit.vbox(UiKit.Space.CLOSE)
			stack.name = "ProfileNickname"
			field.custom_minimum_size = Vector2(0, 44)
			# The nickname line moves into the stack (hidden until one is saved),
			# so the one you add shows; the unused row goes.
			row.remove_child(nl)
			row.free()
			nl.visible = false
			stack.add_child(nl)
			stack.add_child(field)
			stack.add_child(edit)
			row = stack
		else:
			row.add_child(field)
			row.add_child(edit)
		edit.pressed.connect(func():
			if not field.visible:
				field.visible = true
				field.text = FictionalIdentity.nickname(p)
				edit.text = "Save"
				field.grab_focus()
				return
			var now := GameState.set_player_nickname(str(p["id"]), field.text)
			nl.text = "\"%s\"" % now if now != "" else ""
			nl.visible = now != "" or nick != ""
			field.visible = false
			edit.text = add_text if now == "" else "Change")
		field.text_submitted.connect(func(_t): edit.emit_signal("pressed"))
	var later: Control = null
	if nick != "":
		v.add_child(row)
	elif mine:
		later = row
	# The prospect you created at New Career (row 64): marked wherever he goes.
	if OwnProspect.tag(p) != "":
		var cl := UiKit.lbl("Created by you at the start of this career.", UiKit.SMALL, UiKit.TEXT, true)
		cl.name = "ProfileCreatedByYou"
		v.add_child(cl)
	# The club great whose number he was given (GreatNumbers).
	var worn := GreatNumbers.profile_line(GameState, p)
	if worn != "":
		var wl := UiKit.lbl(worn, UiKit.SMALL, UiKit.TEXT)
		wl.name = "ProfileGreatNumber"
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(wl)
	# The club he followed as a kid (FL-005): a sourced fact for a real player,
	# else "Not recorded" - never a guess.
	var fav := FictionalIdentity.favourite_club(p)
	if fav != "":
		var fl := UiKit.lbl("Favourite club: %s" % GameDB.club_short(fav), UiKit.SMALL, UiKit.TEXT)
		fl.name = "ProfileFavouriteClub"
		v.add_child(fl)
	var what := FictionalIdentity.interest(p)
	if what != "":
		var il := UiKit.lbl("Outside footy: %s." % what, UiKit.SMALL, UiKit.TEXT)
		il.name = "ProfileInterest"
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(il)
	return later


## Each line's word on screen.
const LINE_WORDS := {"DEF": "Back", "MID": "Midfield", "FWD": "Forward", "RUCK": "Ruck"}


## "Forward 74, Ruck 61.": his OVR in each line he plays, best first; "" when
## he plays one line or rates the same in all of them.
static func line_ratings_text(p: Dictionary) -> String:
	var lines := Rating.line_ovrs(p)
	var vals := {}
	for l in lines:
		vals[int(lines[l])] = true
	if lines.size() < 2 or vals.size() < 2:
		return ""
	var keys: Array = lines.keys()
	keys.sort_custom(func(a, b): return int(lines[a]) > int(lines[b]) or (int(lines[a]) == int(lines[b]) and str(a) < str(b)))
	var parts := []
	for l in keys:
		parts.append("%s %d" % [LINE_WORDS.get(l, str(l)), int(lines[l])])
	return ", ".join(parts) + "."
