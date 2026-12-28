class_name PlayerCard
extends RefCounted
## A player's profile as it is opened over a screen (PlayerSheet.open): the man first, his number
## on his club's painted board, how good he is, whether he can play and his DNA, then tabs for his
## ratings, his season, his life at the club and his career. A phone gives it the whole screen; a
## wide window stands the man at the left and his DNA and tabs at the right. What each part says
## comes from PlayerSheet; this file is how it is laid out and painted.

## The room a wide window needs, and the size of the sheet in one at standard text.
const WIDE := 900.0
const SHEET := Vector2(1240.0, 740.0)
## The height a wide sheet needs, at standard text, to stand the man at his full size.
const TALL := 640.0
## The widest a full page is set on a tablet.
const PAGE_W := 640.0
## The man's share of a wide sheet.
const MAN := 0.35
## The heights of a DNA plate: the top two tiers, and the others.
const PLATE_H := [70, 48]
## The most his board stands on a narrow phone or at the largest text.
const BOARD_LOW := 150.0
## The tiers whose plate is cut and polished; the other three are brushed metal.
const METAL := ["Legend", "Hall of Fame"]
## The type on a bright plate.
const DARK := Color("14120f")
## Seconds the sheen takes to cross a plate.
const SHEEN := 2.4
## The room Close keeps beside a quiet action on a phone.
const CLOSE_W := 84.0
## An action that only marks him stands quieter than Close.
const QUIET := ["Untouchable"]
## The band behind his top attributes among his ratings.
const TOP_BAND := Color(0.95, 0.82, 0.5, 0.2)
## What a weakness that is not DNA starts with.
const WEAKNESS := "Weakness: "
## The least two DNA plates side by side are wide, each, at standard text.
const PLATE_W := 250.0


## Opens his profile over `host`; what each argument is, PlayerSheet.open says.
static func open(host: Control, p: Dictionary, on_close: Callable, actions: Array, lead: Control) -> Control:
	var wide := UiKit.view_width(host) >= WIDE
	var overlay := UiKit.cover(host)
	overlay.name = "PlayerProfile"
	var parts := _parts(p, host)
	if lead != null:
		(parts["now"] as Array).append(lead)
	var foot := UiKit.vbox(UiKit.Space.TIGHT)
	foot.name = "SheetFoot"
	if wide:
		_wide_sheet(overlay, host, p, parts, foot, on_close)
	else:
		_phone_page(overlay, host, p, parts, foot)
	_foot(foot, overlay, on_close, actions, wide)
	return overlay


## Everything his profile says, made once and sorted by where it stands: his head's pieces by
## name, "now" (whether he can play), "stamps" (fatigue, morale and form) and "season" (what
## stands under his season).
static func _parts(p: Dictionary, _host: Control) -> Dictionary:
	var club := str(p.get("club", ""))
	var mine := not GameState.list_player(str(p.get("id", ""))).is_empty()
	var out := {"club": club, "mine": mine, "now": [], "season": [], "stamps": null}
	var head := PlayerSheet._head(p, club)
	for n in ["ProfileName", "ProfileType", "ProfileClub", "ProfileOVR", "ProfilePOT", "HeadLines"]:
		var piece := head.find_child(n, true, false) as Control
		if piece != null:
			piece.owner = null
			piece.get_parent().remove_child(piece)
		out[n] = piece
	head.free()
	var all := UiKit.vbox()
	PlayerSheet._now(all, p, PlayerSheet.is_rival(p), mine)
	for c in all.get_children():
		all.remove_child(c)
		if c.name == "ProfileCondition":
			c.free()
			out["stamps"] = _stamps(p)
		elif str(c.name) in ["ProfileState", "ProfileConcussions", "ProfileMood", "ProfileBacking"]:
			(out["now"] as Array).append(c)
		elif c.name == "ProfileReadiness":
			if Workload.value(p) >= Workload.CARRYING:
				(out["now"] as Array).append(c)   # tired: what that means stands with the number
			else:
				c.free()   # "Fresh" already stands under his fatigue
		else:
			(out["season"] as Array).append(c)
	all.free()
	return out


# --- the two layouts ---

## A phone: the whole screen, one page at a time, its tabs and Close under the thumb.
static func _phone_page(overlay: ColorRect, host: Control, p: Dictionary, parts: Dictionary, foot: VBoxContainer) -> void:
	overlay.color = UiKit.BG
	var safe := MarginContainer.new()
	overlay.add_child(safe)
	safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(safe, 0)
	var page := UiKit.vbox(0)
	page.name = "ProfilePage"
	page.custom_minimum_size.x = minf(PAGE_W, UiKit.view_width(host))
	overlay.resized.connect(func() -> void:   # the window can change under an open page
		if overlay.size.x > 40.0:
			page.custom_minimum_size.x = minf(PAGE_W, overlay.size.x))
	page.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	safe.add_child(page)
	var strip := _strip(p, parts)
	page.add_child(strip)
	var board := Board.new().setup(p, str(parts["club"]), face_of(str(parts["club"])), _words(parts),
			false, false, UiKit.text_scale >= 1.2 or UiKit.view_width(host) <= 360.0)
	page.add_child(board)
	var under := UiKit.vbox(UiKit.GAP)
	_man(under, p, parts)
	_dna(under, p, false, false)
	_best(under, p)
	var pages := {"card": _in(under, UiKit.Space.LOOSE, UiKit.Space.ROOM, UiKit.Space.TIGHT)}
	var both := UiKit.vbox(UiKit.Space.GUTTER)
	both.add_child(_season(p, parts))
	both.add_child(_career(p, parts))
	for one in [["ratings", _ratings(p, host, INF)], ["career", both], ["club", _life(p, host)]]:
		if one[1] != null:
			pages[one[0]] = _in(one[1])
	var words := {"card": "Card", "ratings": "Ratings", "career": "Season", "club": "Club"}
	var tabs := _tabs(page, pages, words, func(key: String) -> void:
		strip.visible = key != "card"
		board.visible = key == "card")
	strip.visible = false
	var low := UiKit.vbox(UiKit.Space.CLOSE)
	low.add_child(tabs)
	low.add_child(foot)
	page.add_child(_in(low, UiKit.Space.LOOSE, 0, UiKit.Space.ROOM))
	for b: Button in tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.set_font_size(b, UiKit.SECONDARY)
		for state in ["normal", "hover", "pressed", "hover_pressed"]:
			(b.get_theme_stylebox(state) as StyleBoxFlat).content_margin_left = UiKit.Space.THIN
			(b.get_theme_stylebox(state) as StyleBoxFlat).content_margin_right = UiKit.Space.THIN


## A wide window: the man at the left, his DNA across the top at the right over the tabs.
static func _wide_sheet(overlay: ColorRect, host: Control, p: Dictionary, parts: Dictionary, foot: VBoxContainer,
		on_close: Callable) -> void:
	var middle := CenterContainer.new()
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(middle)
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var rise := Control.new()
	rise.name = "SheetRise"
	rise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(rise)
	var shell := UiKit.panel(UiKit.PANEL, UiKit.Space.COLUMN)
	shell.name = "ProfileSheet"
	rise.add_child(shell)
	var room := _wide_size(Vector2(UiKit.view_width(host), UiKit.view_height(host)))
	var hold := {}
	var record := _record(p, floorf((room.x - UiKit.Space.COLUMN * 2.0 - UiKit.Space.GUTTER) * MAN) - UiKit.SCROLL_RAIL,
			UiKit.RATING if room.y >= TALL * UiKit.text_scale else UiKit.NUMBER)
	var fit := func() -> void:
		var at := _wide_size(overlay.size if overlay.size.x > 40.0 else Vector2(UiKit.view_width(host), UiKit.view_height(host)))
		if record != null and not hold.is_empty():
			record.visible = _record_fits(shell, hold, record, at.y)
		at.y = minf(at.y, _needs(shell, hold))
		rise.custom_minimum_size = at
		shell.size = at
	overlay.resized.connect(fit)
	shell.minimum_size_changed.connect(fit)
	var v := UiKit.vbox(UiKit.Space.ROOM)
	shell.add_child(v)
	var cols := UiKit.hbox(UiKit.Space.GUTTER)
	cols.name = "ProfileColumns"
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(cols)
	var across := room.x - UiKit.Space.COLUMN * 2.0 - UiKit.Space.GUTTER
	var tall := room.y >= TALL * UiKit.text_scale
	var man := UiKit.vbox(UiKit.Space.LOOSE if tall else UiKit.GAP)
	man.name = "ProfileMan"
	man.custom_minimum_size.x = floorf(across * MAN)
	cols.add_child(man)
	if parts["ProfileClub"] != null:
		(parts["ProfileClub"] as Control).custom_minimum_size.y = 28.0
	man.add_child(Board.new().setup(p, str(parts["club"]), face_of(str(parts["club"])), _words(parts), not tall, tall))
	var left := UiKit.vbox(UiKit.Space.LOOSE if tall else UiKit.GAP)
	_man(left, p, parts, tall)
	var pages := {"ratings": _ratings(p, host, floorf(across * (1.0 - MAN)) - UiKit.SCROLL_RAIL), "club": _life(p, host)}
	if pages["ratings"] == null:
		_best(left, p)
	if record != null:
		left.add_child(record)
	var slide := UiKit.scroll(left)
	man.add_child(slide)
	var right := UiKit.vbox(UiKit.Space.CLOSE)
	right.name = "ProfileMore"
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	var right_w := across - floorf(across * MAN)
	var n := PlayerDNA.of(p).size()
	_dna(right, p, n > 1 and right_w >= UiKit.px(PLATE_W) * 2.0, true)
	var both := UiKit.hbox(UiKit.Space.GUTTER)
	for half: Control in [_season(p, parts), _career(p, parts)]:
		half.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(half)
	pages = {"ratings": pages["ratings"], "career": both, "club": pages["club"]}
	for key in ["ratings", "club"]:
		if pages[key] == null:
			pages.erase(key)
	var slot := UiKit.vbox(UiKit.Space.CLOSE)
	slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tabs := _tabs(slot, pages, {"ratings": "Ratings", "career": "Season and career", "club": "Life at the club"}, Callable())
	for b: Button in tabs.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(tabs)
	right.add_child(slot)
	v.add_child(foot)
	hold["pairs"] = [[man, slide, left], [right, _first(slot), pages.values()[0]]]
	hold["cols"] = cols
	left.minimum_size_changed.connect(fit)
	(pages.values()[0] as Control).minimum_size_changed.connect(fit)
	fit.call()
	var box := {"overlay": overlay, "shell": shell, "rise": shell}
	UiKit.close_on_outside_tap(box, on_close)
	UiKit.sheet_in(box)


## The page that shows first among a slot's.
static func _first(slot: Container) -> Control:
	return slot.get_child(0)


## How tall the sheet has to be for the man and the first page beside him to stand without a
## scroll. `hold`: the columns, and each one with its scroll and what scrolls in it.
static func _needs(shell: Control, hold: Dictionary) -> float:
	if hold.is_empty():
		return INF
	var most := 0.0
	for one in hold["pairs"]:
		most = maxf(most, (one[0] as Control).get_combined_minimum_size().y
				- (one[1] as Control).get_combined_minimum_size().y + (one[2] as Control).get_combined_minimum_size().y)
	return ceilf(shell.get_combined_minimum_size().y - (hold["cols"] as Control).get_combined_minimum_size().y + most) + 2.0


## Whether his season or career in short (`record`) stands under the man in a sheet `most` tall with no scroll.
static func _record_fits(shell: Control, hold: Dictionary, record: Control, most: float) -> bool:
	var one: Array = hold["pairs"][0]
	var need := shell.get_combined_minimum_size().y - (hold["cols"] as Control).get_combined_minimum_size().y \
			+ (one[0] as Control).get_combined_minimum_size().y - (one[1] as Control).get_combined_minimum_size().y \
			+ (one[2] as Control).get_combined_minimum_size().y
	if not record.visible:
		need += record.get_combined_minimum_size().y + (one[2] as VBoxContainer).get_theme_constant("separation")
	return need + 2.0 <= most


## How large the sheet stands in a window this size.
static func _wide_size(window: Vector2) -> Vector2:
	return Vector2(minf(SHEET.x * UiKit.text_scale, window.x - UiKit.Space.COLUMN * 2.0),
			minf(SHEET.y * UiKit.text_scale, window.y - UiKit.Space.PAD * 2.0))


## `what` with air at its sides, over and under it.
static func _in(what: Control, side := int(UiKit.Space.LOOSE), over := int(UiKit.Space.PAD), under := int(UiKit.Space.LOOSE)) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_PASS
	m.add_theme_constant_override("margin_left", side)
	m.add_theme_constant_override("margin_right", side)
	m.add_theme_constant_override("margin_top", over)
	m.add_theme_constant_override("margin_bottom", under)
	m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m.add_child(what)
	return m


## Puts each of `pages` into `into` as a page of its own that scrolls, the first showing, and
## returns the tabs that turn to them, named by `words`. `turned` hears which one shows.
static func _tabs(into: Container, pages: Dictionary, words: Dictionary, turned: Callable) -> HBoxContainer:
	var views := {}
	var options := []
	for key in pages:
		var view := UiKit.scroll(pages[key])
		view.name = "ProfileView_" + str(key)
		view.visible = views.is_empty()
		into.add_child(view)
		views[key] = view
		options.append([key, words[key]])
	return UiKit.segmented("ProfileTab", options, str(options[0][0]), func(at: String) -> void:
		for key in views:
			(views[key] as Control).visible = str(key) == at
		(views[at] as ScrollContainer).scroll_vertical = 0
		if turned.is_valid():
			turned.call(at))


## What can be done from here, then Close. An action that changes his season keeps its button and
## the line that says what it does; one that only marks him is a quiet line beside Close.
static func _foot(foot: VBoxContainer, overlay: Control, on_close: Callable, actions: Array, wide: bool) -> void:
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "ProfileClose"
	close.pressed.connect(func() -> void:
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call())
	var loud := actions.filter(func(a): return not str(a.get("name", "")) in QUIET)
	var quiet := actions.filter(func(a): return str(a.get("name", "")) in QUIET)
	for i in loud.size():
		var act := _button(loud[i], UiKit.btn(str(loud[i].get("label", "")), UiKit.BODY))
		UiParts.foot(foot, _detail(loud[i]), [act, close] if i == loud.size() - 1 and quiet.is_empty() else [act], wide)
	for i in quiet.size():
		var last: bool = i == quiet.size() - 1
		if wide or UiKit.text_scale > 1.15:
			var act := _button(quiet[i], UiKit.text_action(str(quiet[i].get("label", "")), UiKit.BODY))
			var says := _detail(quiet[i])
			if wide:
				says.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT   # beside the action it explains
			UiParts.foot(foot, says, [act, close] if last else [act], wide)
			continue
		var row := UiKit.hbox(UiKit.GAP)
		row.name = "FootButtons"
		var act := _explained(quiet[i], minf(PAGE_W, UiKit.view_width(foot)) - UiKit.Space.LOOSE * 2.0 - UiKit.GAP - CLOSE_W)
		row.add_child(act)
		if last:
			close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			close.custom_minimum_size.y = act.custom_minimum_size.y
			row.add_child(close)
		foot.add_child(row)
	if actions.is_empty():
		UiParts.foot(foot, null, [close], wide)


## A quiet action on a phone: an outline with its words and, inside it, what it does, on one line
## when `room` holds it, else on two of about the same length.
static func _explained(action: Dictionary, room: float) -> Button:
	var b := _button(action, UiKit.btn(str(action.get("label", "")), UiKit.BODY))
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var says := _detail(action)
	var face := says.get_theme_font("font")
	var fs := says.get_theme_font_size("font_size")
	var sides := float(UiKit.GAP * 2)
	var wide := ceilf(face.get_string_size(says.text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) + 2.0
	var lines := 1
	if wide + sides > room:
		lines = 2
		var least := wide
		var words := says.text.split(" ")
		for cut in range(1, words.size()):
			var first := face.get_string_size(" ".join(words.slice(0, cut)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			var second := face.get_string_size(" ".join(words.slice(cut)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			least = minf(least, ceilf(maxf(first, second)) + 2.0)
		wide = least
	b.custom_minimum_size = Vector2(minf(room, wide + sides), 48.0 if lines == 1 else 60.0)
	var sb := UiKit.style(Color.TRANSPARENT, UiKit.GAP, 4)
	sb.content_margin_top = UiKit.Space.TIGHT
	sb.content_margin_bottom = b.custom_minimum_size.y - UiKit.Space.TIGHT - 22.0
	for state in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		b.add_theme_stylebox_override(state, sb)
	says.mouse_filter = Control.MOUSE_FILTER_IGNORE
	says.add_theme_constant_override("line_spacing", -1)
	b.add_child(says)
	says.position = Vector2(UiKit.GAP, 25.0)
	says.size = Vector2(minf(wide, room - sides), b.custom_minimum_size.y - 27.0)
	return b


## `b` as the button of `action`.
static func _button(action: Dictionary, b: Button) -> Button:
	b.name = str(action.get("name", "Action"))
	b.disabled = bool(action.get("disabled", false))
	b.pressed.connect(action["run"])
	return b


## The line that says what `action` does.
static func _detail(action: Dictionary) -> Label:
	var l := UiKit.lbl(str(action.get("detail", "")), UiKit.SECONDARY, UiKit.TEXT)
	l.name = "Detail_" + str(action.get("name", ""))
	return l


# --- the man ---

## The words on his board: his name, what kind of player he is and his club.
static func _words(parts: Dictionary) -> Array:
	return [parts["ProfileName"], parts["ProfileType"], parts["ProfileClub"]].filter(func(c): return c != null)


## Under his board: how good he is, his rating the larger by far, then his status. `full`: at the
## largest size.
static func _man(v: VBoxContainer, _p: Dictionary, parts: Dictionary, full := true) -> void:
	var nums := UiKit.hbox(UiKit.GAP)
	for one in [["ProfileOVR", UiKit.HERO if full else UiKit.RATING, 78 if full else 64], ["ProfilePOT", UiKit.NUMBER, 48]]:
		var plate := parts[one[0]] as Control
		if plate == null:
			continue
		UiKit.set_font_size(plate.find_child("Value", true, false), one[1])
		plate.custom_minimum_size.x = UiKit.px(one[2])
		nums.add_child(plate)
	(parts["HeadLines"] as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nums.add_child(parts["HeadLines"])
	v.add_child(nums)
	v.add_child(_status(parts))


## Whether he can play, what that asks of you, and his fatigue, morale and form, as one block:
## warm when he is out.
static func _status(parts: Dictionary) -> Control:
	var out := false
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	var mood: Control = null
	for c: Control in parts["now"]:
		if c.name == "ProfileMood":
			mood = c
			continue
		if c.name == "ProfileState":
			out = c.has_theme_stylebox_override("normal")
			c.remove_theme_stylebox_override("normal")
			UiKit.set_font_size(c, UiKit.NAME)
		if c.name == "ProfileReadiness" and parts["stamps"] != null:
			# Its first sentence is the word under his fatigue.
			(c as Label).text = (c as Label).text.substr((c as Label).text.find(". ") + 2)
		box.add_child(c)
	if parts["stamps"] != null:
		box.add_child(parts["stamps"])
	if mood != null:
		UiKit.set_font_size(mood, UiKit.SMALL)
		if parts["stamps"] != null and mood is Label:
			var does := (mood as Label).text
			(mood as Label).text = "Morale: " + does.left(1).to_lower() + does.substr(1)
		box.add_child(mood)   # what his morale does stands under his morale
	var block := PanelContainer.new()
	block.name = "ProfileStatus"
	block.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := UiKit.style(UiKit.PANEL.lerp(UiKit.BAD, 0.2) if out else Color(UiKit.PANEL_ALT, 0.5), UiKit.Space.PAD, 4)
	sb.set_border_width_all(0)
	sb.content_margin_top = UiKit.GAP
	sb.content_margin_bottom = UiKit.GAP
	block.add_theme_stylebox_override("panel", sb)
	block.add_child(box)
	return block


## The same man on a page that is not his card: his number, his name and how good he is, on a
## strip of his club's board.
static func _strip(p: Dictionary, parts: Dictionary) -> Control:
	var club := str(parts["club"])
	var box := PanelContainer.new()
	box.name = "ProfileStrip"
	var sb := UiKit.style(face_of(club), UiKit.Space.LOOSE, 0)
	sb.set_border_width_all(0)
	sb.content_margin_top = UiKit.Space.CLOSE
	sb.content_margin_bottom = UiKit.Space.CLOSE
	box.add_theme_stylebox_override("panel", sb)
	var h := UiKit.hbox(UiKit.Space.PAD)
	box.add_child(h)
	if int(p.get("num", 0)) > 0:
		h.add_child(UiKit.figure(str(int(p["num"])), UiKit.H1, Color.WHITE))
	var n := UiKit.fit_line(PackedStringArray([GameDB.player_display_name(p)]), UiKit.H2, Color.WHITE, true)
	n.name = "StripName"
	h.add_child(n)
	h.add_child(UiKit.plate(str(int(Rating.ovr(p))), "OVR", UiKit.lit_rating(Rating.ovr(p)), UiKit.H2))
	return box


## The ground of a club's board, one white words read on: its first colour, or its second where
## that one is yellow or pale.
static func face_of(club: String) -> Color:
	if club == "" or not GameDB.clubs.has(club):
		return UiKit.PANEL_ALT
	var cols := GameDB.club_colours(club)
	var face: Color = cols[0]
	if cols.size() > 1 and (UiKit.is_yellow(face) or face.get_luminance() > 0.6):
		face = cols[1]
	while UiKit.contrast(face, Color.WHITE) < 4.6:
		face = face.darkened(0.08)
	return face


## His fatigue, morale and form side by side: the number, a bar, and what it means.
static func _stamps(p: Dictionary) -> Control:
	var c := PlayerCondition.read(p, GameState.form_log, GameState.reserves_log)
	var row := UiKit.hbox(UiKit.Space.PAD)
	row.name = "ProfileCondition"
	for k in PlayerCondition.KEYS:
		var one: Dictionary = c[k]
		var none := int(one["value"]) < 0
		var v := UiKit.vbox(UiKit.Space.THIN)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(v)
		var top := UiKit.hbox(UiKit.Space.CLOSE)
		var what := UiKit.line(PlayerCondition.WORDS[k], UiKit.SECONDARY, UiKit.TEXT)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		what.size_flags_vertical = Control.SIZE_SHRINK_END
		top.add_child(what)
		var n := UiKit.figure("-" if none else str(int(one["value"])), UiKit.H2, one["colour"])
		n.name = "Sheet%s_%s" % [PlayerCondition.WORDS[k], str(p.get("id", ""))]
		top.add_child(n)
		v.add_child(top)
		v.add_child(UiKit.meter(float(one["fill"]), one["colour"], 6.0))
		var said := str(one["word"])
		if said.begins_with("Rating a game, "):
			# The season's own figure is on the Season page.
			said = said.trim_prefix("Rating a game, ").get_slice(" (", 0)
			said = said.left(1).to_upper() + said.substr(1)
		v.add_child(UiKit.lbl(said, UiKit.SECONDARY, UiKit.TEXT))
	return row


## His three best attributes. How he sits against his position is said over his ratings.
static func _best(v: VBoxContainer, p: Dictionary) -> void:
	var box := UiKit.vbox(UiKit.Space.TIGHT)
	PlayerSheet.top_attributes_block(box, p, false, UiKit.BODY, UiKit.SMALL)
	var says := box.find_child("NeedsWork", true, false)
	if says != null:
		box.remove_child(says)
		says.free()
	v.add_child(box)


# --- his DNA ---

## His DNA as plates, then what else he carries. `paired`: two side by side. On a phone the top
## tiers have a row each and the others share theirs. A tap on one says what it does. The first Legend or Hall of Fame
## plate takes one sheen as the page opens.
static func _dna(v: VBoxContainer, p: Dictionary, paired: bool, wide: bool) -> void:
	var list := PlayerDNA.of(p)
	if not list.is_empty():
		var box := UiKit.vbox(UiKit.Space.CLOSE)
		box.name = "DNA"
		box.add_child(UiKit.section("Football DNA"))
		var row: HBoxContainer = null
		for i in list.size():
			var small: bool = _shares(list[i], wide)
			var beside: bool = small and i + 1 < list.size() and _shares(list[i + 1], wide)
			var joins: bool = row != null and row.get_child_count() == 1 and (paired or (small and row.has_meta("small")))
			if not joins:
				row = UiKit.hbox(UiKit.Space.CLOSE)
				if beside:
					row.set_meta("small", true)
				box.add_child(row)
			var half: bool = small and row.has_meta("small")
			row.add_child(DnaPlate.new().setup(p, list[i], i == 0, half, _say_wake))
		v.add_child(box)
	var others := PlayerDNA.other_traits(p)
	if others.is_empty():
		return
	var flow: Container = HFlowContainer.new() if wide else UiKit.vbox(UiKit.Space.TIGHT)
	if wide:
		flow.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
	for t in others:
		var called := UiKit.dna_label(p, str(t))
		if called.begins_with(UiKit.WEAKNESS_MARK):
			called = WEAKNESS + called.trim_prefix(UiKit.WEAKNESS_MARK)
		var tl := UiKit.lbl("%s. %s" % [called, Traits.scout(str(t))], UiKit.SMALL,
				UiKit.dna_ink(p, str(t), UiKit.TEXT))
		tl.name = "Trait_" + str(t)
		if wide:
			tl.autowrap_mode = TextServer.AUTOWRAP_OFF
		TraitLink.tappable(tl, str(t))
		flow.add_child(tl)
	v.add_child(flow)


## Whether the plate of `d` shares a phone's row: any but a top tier's, short of the largest text.
static func _shares(d: Dictionary, wide: bool) -> bool:
	return not wide and UiKit.text_scale < 1.2 and (PlayerDNA.dormant(d) or not PlayerDNA.tier_of(d) in METAL)


## Under what a dormant DNA does, in the sheet its plate has just opened (TraitLink), what wakes it
## (PlayerDNA.wake_line). Nothing when no sheet opened: the press was a swipe.
static func _say_wake(plate: Control, says: String) -> void:
	var top: Node = plate
	while top.get_parent() != null and not top.get_parent() is Window:
		top = top.get_parent()
	var sheet := top.get_node_or_null(TraitLink.SHEET_NAME)
	if sheet == null or sheet.find_child("DNAWake", true, false) != null:
		return
	var title := sheet.find_child("TraitTitle", true, false)
	if title == null:
		return
	var l := UiKit.lbl(says, UiKit.BODY, UiKit.TEXT, true)
	l.name = "DNAWake"
	title.get_parent().get_parent().add_child(l)


# --- the pages behind the tabs ---

## Every rating in its group under one key to the colours, his best three in bold, what the marks
## mean at the foot; null with none.
## `room`: how wide the page is when it stands in two columns, INF on a phone.
static func _ratings(p: Dictionary, host: Control, room: float) -> Control:
	if not (p.get("attr") is Dictionary) or (p["attr"] as Dictionary).is_empty():
		return null
	var v := UiKit.vbox(UiKit.GAP if room < INF else UiKit.Space.TIGHT)
	v.add_child(_colour_key(room < INF))
	if room == INF:
		v.add_child(UiKit.spacer(UiKit.Space.HAIR))
	var boosts := BrainRules.dna_rating_boosts(p)
	var wide := room < INF
	var shape := {"best": PlayerProfile.top_attributes(p).map(func(t): return str(t["key"]))}
	var columns := []
	var name_w := PlayerSheet.ATTR_W
	if wide:
		columns = [[0, 2], [1, 3]]
		name_w = minf(name_w, (room / 2.0 - UiKit.Space.GUTTER) / UiKit.text_scale * 0.56)
		shape["names"] = [name_w * UiKit.text_scale, name_w * UiKit.text_scale]
		shape["rooms"] = [1.0, 1.0]
	var lead := PlayerSheet.attr_bar("leadership", "Leadership", float(Leadership.of(p)), {}, not boosts.is_empty(), INF, name_w)
	lead.name = "ProfileLeadership"
	var groups := PlayerSheet.attr_groups(host, p["attr"], [lead], boosts, columns, shape)
	groups.name = "ProfileAttributes"
	# Room for one row of plates over them leaves the rows more air.
	var row_h := 26 if wide and PlayerDNA.of(p).size() <= 2 and UiKit.view_height(host) >= TALL else (23 if wide else 22)
	for grid in groups.find_children("AttrGrid_*", "", true, false):
		for row: Control in grid.get_children():
			var figure := row.find_child("Value", true, false) as Label
			UiKit.set_font_size(figure, UiKit.H2)
			figure.custom_minimum_size.x = UiKit.px(32)
			if UiKit.text_scale < 1.2:
				row.custom_minimum_size.y = UiKit.px(row_h)
				figure.custom_minimum_size.y = UiKit.px(row_h)
	for t in PlayerProfile.top_attributes(p):
		for one in groups.find_children("Name", "Label", true, false):
			if (one as Label).text == str(t["label"]):
				var line: Control = (one as Label).get_parent_control()
				while not line.get_parent() is GridContainer:
					line = line.get_parent_control()
				line.draw.connect(func() -> void:
					line.draw_rect(Rect2(Vector2(-UiKit.Space.CLOSE, 0), line.size + Vector2(UiKit.Space.CLOSE, 0)), TOP_BAND))
	v.add_child(groups)
	var note := UiKit.lbl("Leadership: " + Leadership.basis_text().left(1).to_lower() + Leadership.basis_text().substr(1),
			UiKit.SECONDARY, UiKit.MUTED)
	note.name = "ProfileLeadershipNote"
	var says := PlayerProfile.needs_work_line(p)
	if says != "":
		var nl := UiKit.lbl(says, UiKit.BODY if wide else UiKit.SMALL, UiKit.TEXT, true)
		nl.name = "NeedsWork"
		v.add_child(nl)
		if wide:
			v.move_child(nl, 0)
	# On a wide sheet they stand under the shorter column, where there is room.
	var foot: Container = groups.get_child(0) if wide else v
	if wide:
		foot.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	if not boosts.is_empty():
		if not wide:
			foot.add_child(UiKit.spacer(UiKit.Space.HAIR))
		foot.add_child(PlayerSheet._boost_note())
	foot.add_child(UiKit.spacer(UiKit.Space.HAIR))
	foot.add_child(note)
	return v


## What each colour of a rating's bar covers (PlayerSheet.COLOUR_CUTS), on one line; a `wide` one
## says what the band behind a row is too.
static func _colour_key(wide: bool) -> Control:
	var flow := HFlowContainer.new()
	flow.name = "RatingsKey"
	flow.add_theme_constant_override("h_separation", UiKit.Space.LOOSE if wide or UiKit.text_scale < 1.2 else UiKit.GAP)
	flow.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	var over := 100
	for cut in PlayerSheet.COLOUR_CUTS + [0.0]:
		var least := int(cut)
		var said := "Under %d" % over if least == 0 else ("%d+" % least if over == 100 else "%d-%d" % [least, over - 1])
		var one := UiKit.hbox(UiKit.Space.CLOSE)
		var chip := ColorRect.new()
		chip.color = PlayerSheet.attr_colour(float(least))
		chip.custom_minimum_size = Vector2(UiKit.px(14), UiKit.px(8))
		chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		one.add_child(chip)
		one.add_child(UiKit.line(said, UiKit.SECONDARY, UiKit.TEXT))
		flow.add_child(one)
		over = least
	if not wide:
		return flow
	var best := PanelContainer.new()
	var sb := UiKit.style(TOP_BAND, 0, 0)
	sb.set_border_width_all(0)
	sb.content_margin_left = UiKit.Space.CLOSE
	sb.content_margin_right = UiKit.Space.CLOSE
	best.add_theme_stylebox_override("panel", sb)
	best.add_child(UiKit.line("Top attributes", UiKit.SECONDARY, UiKit.TEXT, true))
	flow.add_child(best)
	return flow


## His season: its figures, then his match ratings, his legs, his chemistry and his training.
static func _season(p: Dictionary, parts: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "ProfileSeason"
	PlayerSheet._season(v, p, UiKit.RATING)
	for c: Control in parts["season"]:
		v.add_child(c)
	return v


## Under his condition on a wide sheet, `room` wide with figures at `fs`: his season's figures, four at
## most in one row; before he has any, his career in short. Null with neither. All of both stands on
## its own page.
static func _record(p: Dictionary, room: float, fs: int) -> Control:
	var said := PlayerSheet._season_said(p)
	if (said["figures"] as Array).is_empty():
		return _career_short(p, fs)
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "ProfileRecord"
	v.add_child(UiKit.section_row(said["title"], said["side"]))
	var strip := UiParts.stat_strip((said["figures"] as Array).slice(0, 4), fs)
	v.add_child(strip)
	# Each word on one line, the longer ones taking more of the row, where the row holds them all.
	var words := strip.find_children("Caption", "Label", true, false)
	var widths := words.map(func(c: Label) -> float: return ceilf(c.get_theme_font("font").get_string_size(
			c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x) + 2.0)
	if widths.reduce(func(a, b): return a + b, 0.0) + UiKit.GAP * 2.0 + UiKit.Space.CLOSE * (words.size() - 1) <= room:
		for i in words.size():
			(words[i] as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
			(words[i] as Label).custom_minimum_size.x = widths[i]
			((words[i] as Label).get_parent() as Control).size_flags_stretch_ratio = widths[i]
	return v


## His career in short: his senior games and goals and the season he began, null before his first
## game or when part of it is not on record.
static func _career_short(p: Dictionary, fs: int) -> Control:
	var c := Career.of(p)
	var stints: Array = c.get("stints", [])
	var games := GameState.games_played(p)
	if not Career.complete(p) or games <= 0:
		return null
	var goals := int(c.get("goals", 0))
	if int(c.get("through", 0)) < GameState.season_year:
		goals += int((GameState.season_tally.get(str(p.get("id", "")), {}) as Dictionary).get("goals", 0))
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "ProfileRecord"
	v.add_child(UiKit.section_row("Career", "Since %d" % int(stints[0][1]) if not stints.is_empty() else ""))
	v.add_child(UiParts.stat_strip([[games, "game" if games == 1 else "games"], [goals, "goal" if goals == 1 else "goals"]], fs))
	return v


## His career and what the club remembers of him.
static func _career(p: Dictionary, parts: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "ProfileCareerPage"
	PlayerSheet._career(v, p, parts["mine"], str(parts["club"]))
	return v


## His life at the club; null when nothing is known of it.
static func _life(p: Dictionary, host: Control) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "ProfileLife"
	var nickname := PlayerSheet._off_field(v, p, host)
	if nickname != null:
		v.add_child(UiKit.spacer(UiKit.Space.ROOM))
		v.add_child(nickname)
		if UiKit.view_width(host) >= WIDE:
			nickname.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			nickname.custom_minimum_size.x = 280.0
	if v.get_child_count() == 0:
		v.free()
		return null
	return v


# --- what is painted ---

## His club's painted board: his words at the left in white, his guernsey with his number at the
## right on the club's other colour, behind a slanted cut.
class Board extends PanelContainer:
	## How far the cut leans, and the stripe along it.
	const SLANT := 34.0
	const STRIPE := 7.0
	## The guernsey's square against the board's width, the most it is at standard text, and the
	## share of its square a guernsey fills across.
	const KIT := 0.5
	const KIT_MOST := 216.0
	const KIT_SHORT := 132.0
	## The share a sheet with height to spare gives it.
	const KIT_TALL := 0.56
	const KIT_W := 0.76
	## The sizes his name may take, as shares of the largest.
	const NAMES := [1.0, 0.9, 0.8, 0.72, 0.64, 0.56, 0.5, 0.44, 0.38]
	## The words' ground, the far colour, and the stripe's.
	var _face := Color.BLACK
	var _far := Color.BLACK
	## The guernsey (null without a club) in a picture that cuts off what stands over the edge.
	var _art := Control.new()
	var _kit: Control = null
	## His name, the words' margins, and where the far end starts.
	var _name: Label
	var _pad := MarginContainer.new()
	var _end_w := 0.0
	## The most the guernsey stands here.
	var _most := KIT_MOST
	var _share := KIT
	## Whether it keeps to BOARD_LOW.
	var _low := false

	## Builds the board for `p` with `words` on it, his name first, on `face`. `short`: less tall; `tall`: more;
	## `low`: BOARD_LOW at most, his name giving way.
	func setup(p: Dictionary, club: String, face: Color, words: Array, short := false, tall := false, low := false) -> Board:
		name = "ProfileBoard"
		_low = low
		_most = KIT_SHORT if short else (KIT_MOST * 1.12 if tall else KIT_MOST)
		if low:
			_most = floorf(BOARD_LOW / 0.94)
		_share = KIT_TALL if tall else KIT
		var known := club != "" and GameDB.clubs.has(club)
		_face = face
		_far = _face
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art.clip_contents = true
		_art.draw.connect(_paint)
		add_child(_art)
		if known:
			_far = _other(club)
			if _far.get_luminance() > 0.8 and _far.s < 0.2:
				_far = _far.darkened(0.16)   # a white guernsey still stands off it
			_kit = UiParts.worn(club, int(p.get("num", 0)), 200.0)
			_art.add_child(_kit)
		_pad.mouse_filter = Control.MOUSE_FILTER_PASS
		_pad.add_theme_constant_override("margin_left", UiKit.Space.LOOSE)
		_pad.add_theme_constant_override("margin_top", UiKit.Space.ROOM)
		_pad.add_theme_constant_override("margin_bottom", UiKit.Space.TIGHT)
		add_child(_pad)
		var v := UiKit.vbox(0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		_pad.add_child(v)
		for l: Label in words:
			l.add_theme_color_override("font_color", Color.WHITE)
			v.add_child(l)
			if low and l.name == "ProfileClub":
				l.custom_minimum_size.y = 36.0
		_name = words[0]
		_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_name.add_theme_constant_override("line_spacing", -8)
		resized.connect(_fit)
		return self

	## The club's colour furthest from the words' ground.
	func _other(club: String) -> Color:
		var out := Color.WHITE
		var most := -1.0
		for c: Color in GameDB.club_colours(club):
			var gap := UiKit.colour_distance(c, _face)
			if gap > most:
				most = gap
				out = c
		return out

	## The guernsey by the board's width, the board as tall as it, then the largest his name fits.
	func _fit() -> void:
		var side := 0.0
		if _kit != null:
			side = roundf(minf(size.x * _share, _most))
			_kit.custom_minimum_size = Vector2(side, side)
			_kit.size = Vector2(side, side)
			_kit.position = Vector2(size.x - side * (KIT_W + 1.0) / 2.0 - UiKit.Space.TIGHT, maxf(0.0, (size.y - side) / 2.0))
			custom_minimum_size.y = roundf(side * 0.94)
		_end_w = side * KIT_W + UiKit.Space.ROOM if side > 0.0 else 0.0
		var right := int(_end_w + SLANT / 2.0 + UiKit.Space.TIGHT) if side > 0.0 else int(UiKit.Space.LOOSE)
		_pad.add_theme_constant_override("margin_right", right)
		_name_to(size.x - UiKit.Space.LOOSE - right)
		_art.queue_redraw()

	## Sets his name at the largest size that stands in `room` on two lines with no word broken.
	func _name_to(room: float) -> void:
		var face := _name.get_theme_font("font")
		var high := INF
		if _low:
			high = BOARD_LOW - UiKit.Space.ROOM - UiKit.Space.TIGHT
			for l in _name.get_parent().get_children():
				if l != _name:
					high -= (l as Control).get_combined_minimum_size().y
		for share: float in NAMES:
			var fs := roundi(UiKit.HERO * share * (0.72 if _most < KIT_MOST and not _low else 1.0))
			var lines := 1
			var at := 0.0
			var gap := face.get_string_size(" ", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x
			var widest := 0.0
			for word in _name.text.split(" ", false):
				var w := face.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x
				widest = maxf(widest, w)
				if at > 0.0 and at + gap + w > room - 2.0:
					lines += 1
					at = w
				else:
					at += w + (gap if at > 0.0 else 0.0)
			var stands := lines * face.get_height(UiKit.px(fs)) + (lines - 1) * -8.0
			if (lines <= 2 and widest <= room - 2.0 and stands <= high) or share == NAMES[-1]:
				if _name.get_theme_font_size("font_size") != UiKit.px(fs):
					UiKit.set_font_size(_name, fs)
				return

	## The ground, the far end behind the cut, and the stripe along it.
	func _paint() -> void:
		var w := _art.size.x
		var h := _art.size.y
		_art.draw_rect(Rect2(0, 0, w, h), _face)
		if _kit == null:
			return
		var x := w - _end_w
		_slab(x, w + SLANT, h, _far)
		_slab(x - STRIPE - 5.0, x - 5.0, h, _far)

	## A slanted slab from `from` to `to`.
	func _slab(from: float, to: float, h: float, ink: Color) -> void:
		_art.draw_colored_polygon(PackedVector2Array([Vector2(from + SLANT / 2.0, 0), Vector2(to + SLANT / 2.0, 0),
				Vector2(to - SLANT / 2.0, h), Vector2(from - SLANT / 2.0, h)]), ink)


## One DNA as a plate of its tier's metal: Bronze, Silver and Gold brushed, Hall of Fame and
## Legend taller, cut in facets and polished, with an inlaid line; a dormant one is bare.
## Each ends in a chevron: a tap says what it does, and what wakes a dormant one.
class DnaPlate extends PanelContainer:
	## How far the cut leans, and the room of the chevron.
	const SLANT := 16.0
	const CUE := 16
	## How far each metal runs from its light to its dark: the brighter the metal, the harder.
	const DEPTH := {"Bronze": 0.26, "Silver": 0.22, "Gold": 0.24}
	## The tier's metal, whether it is a top tier's, and whether it is dormant.
	var _metal := Color.WHITE
	var _whole := false
	var _bare := false
	var _depth := 0.2
	## How wide the end with the tier's name is; 0 when the name stands under the DNA's.
	var _end := 0.0
	## The light crossing it, 0 to 1.
	var _light := 1.0
	var _sheen := Control.new()

	## Builds the plate of `d`, one of `p`'s DNA. `shines`: it takes the sheen when it is a top
	## tier. `half`: it shares a phone's row, its tier under its name. `say_wake` adds what wakes a
	## dormant one to the sheet a tap opens.
	func setup(p: Dictionary, d: Dictionary, shines: bool, half: bool, say_wake: Callable) -> DnaPlate:
		var tier := PlayerDNA.tier_of(d)
		var title := PlayerDNA.name_of(d)
		name = "DNA_" + title.replace(" ", "")
		_bare = PlayerDNA.dormant(d)
		_metal = UiKit.DNA_TIER_INK.get(tier, UiKit.MUTED)
		_whole = not _bare and tier in METAL
		_depth = float(DEPTH.get(tier, 0.2))
		custom_minimum_size.y = UiKit.px(PLATE_H[0 if _whole else 1])
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		clip_contents = true
		add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		var tier_fs := UiKit.NAME if _whole else UiKit.BODY
		if not half:
			for word in ["Hall of Fame", "Legend"] if _whole else ["Bronze", PlayerDNA.DORMANT]:
				_end = maxf(_end, UiKit.BOLD.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(tier_fs)).x)
			_end += UiKit.Space.LOOSE + SLANT + UiKit.px(CUE)
		var v := UiKit.vbox(0)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var row: BoxContainer = UiKit.vbox(UiKit.Space.HAIR) if half else UiKit.hbox(UiKit.Space.COLUMN if _whole else UiKit.GAP)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var n := UiKit.fit_line(PackedStringArray([title]),
				UiKit.H1 if _whole else (UiKit.NAME if _bare or half else UiKit.SECTION_HEAD),
				UiKit.MUTED if _bare else DARK, not _bare)
		if not _bare:
			n.add_theme_font_override("font", UiKit.DISPLAY)
		row.add_child(n)
		var t := UiKit.line(tier, UiKit.SMALL if half else tier_fs, UiKit.MUTED if _bare else (_metal if _whole else DARK), not _bare)
		t.name = "Tier"
		if not half:
			t.custom_minimum_size.x = _end - SLANT - UiKit.px(CUE)
			t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(t)
		v.add_child(row)
		var pad := MarginContainer.new()
		pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in [["left", UiKit.Space.LOOSE if _whole else UiKit.Space.PAD], ["right", UiKit.Space.CLOSE],
				["top", UiKit.Space.TIGHT], ["bottom", UiKit.Space.TIGHT]]:
			pad.add_theme_constant_override("margin_" + str(side[0]), int(side[1]))
		var line := UiKit.hbox(0)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(v)
		var cue := UiKit.chevron(UiKit.TEXT if _bare else (_metal if _whole and not half else DARK))
		cue.custom_minimum_size.x = UiKit.px(CUE)
		cue.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(cue)
		pad.add_child(line)
		add_child(pad)
		TraitLink.tappable(self, PlayerDNA.key(d))
		var wakes := PlayerDNA.wake_line(p, d)
		if wakes != "":
			gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and not ev.is_pressed():
					say_wake.call(self, wakes))
		if _whole and shines:
			_sheen.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_sheen.draw.connect(_paint_light)
			add_child(_sheen)
			UiKit.drift(self, func(at: float) -> void:
				_light = at
				_sheen.queue_redraw(), SHEEN)
		return self

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if _bare:
			draw_rect(Rect2(0, 0, w, h), Color(UiKit.PANEL_ALT, 0.55))
		elif _whole:
			_polished(w, h)
		else:
			_brushed(w, h)

	## Brushed metal: broad soft lights standing across it, hair-fine brush lines along it, a
	## bright top edge and a dark foot, the tier's end a shade deeper behind the cut.
	func _brushed(w: float, h: float) -> void:
		var hi := _metal.lightened(0.42)
		var lo := _metal.darkened(_depth)
		var stops := [[0.0, lo], [0.2, _metal], [0.34, hi], [0.5, _metal], [0.68, lo], [0.84, _metal.lightened(0.18)], [1.0, lo]]
		for k in stops.size() - 1:
			var a := float(stops[k][0]) * w
			var b := float(stops[k + 1][0]) * w
			draw_polygon(PackedVector2Array([Vector2(a, 0), Vector2(b, 0), Vector2(b, h), Vector2(a, h)]),
					PackedColorArray([stops[k][1], stops[k + 1][1], stops[k + 1][1], stops[k][1]]))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for y in range(1, int(h) - 1):
			var by := rng.randf_range(-0.07, 0.09)
			draw_rect(Rect2(0, y, w, 1.0), Color(1, 1, 1, by) if by > 0.0 else Color(0, 0, 0, -by))
		_blend(Rect2(0, h * 0.5, w, h * 0.5), Color(0, 0, 0, 0.0), Color(0, 0, 0, 0.14))
		if _end > 0.0:
			draw_colored_polygon(_from_cut(w - _end, w, h), Color(0, 0, 0, 0.13))
			draw_line(Vector2(w - _end + SLANT / 2.0, 0), Vector2(w - _end - SLANT / 2.0, h), Color(1, 1, 1, 0.5), 1.5)
		draw_rect(Rect2(0, 0, w, 1.5), _metal.lightened(0.55))
		draw_rect(Rect2(0, h - 2.0, w, 2.0), _metal.darkened(0.45))

	## A top tier's: facets that catch the light one after the other, a dark end that carries the
	## tier in its own metal, and a line of the metal laid inside the edge of both.
	func _polished(w: float, h: float) -> void:
		var hi := _metal.lightened(0.62)
		var lo := _metal.darkened(0.2)
		_blend(Rect2(0, 0, w, h), hi, lo)
		var x := -h
		var lit := true
		for wide: float in [1.5, 0.5, 1.1, 0.35, 1.7, 0.6, 0.9, 0.4, 1.4, 0.5, 1.2, 0.4, 1.6, 0.6, 1.0, 0.4]:
			var to := x + wide * h
			if x < w and to > 0.0:
				draw_colored_polygon(PackedVector2Array([Vector2(x + h * 0.5, 0), Vector2(to + h * 0.5, 0),
						Vector2(to - h * 0.1, h), Vector2(x - h * 0.1, h)]),
						Color(1, 1, 1, 0.24) if lit else Color(_metal.darkened(0.55), 0.13))
			lit = not lit
			x = to
		draw_colored_polygon(_from_cut(w - _end, w, h), DARK)
		draw_line(Vector2(w - _end + SLANT / 2.0, 0), Vector2(w - _end - SLANT / 2.0, h), hi, 3.0, true)
		var inset := 4.0
		draw_rect(Rect2(inset, inset, w - inset * 2.0, h - inset * 2.0), Color(DARK, 0.4), false, 1.0)
		var end := w - _end + SLANT / 2.0
		draw_polyline(PackedVector2Array([Vector2(end, inset), Vector2(w - inset, inset),
				Vector2(w - inset, h - inset), Vector2(end - SLANT, h - inset)]), Color(_metal, 0.8), 1.0)
		draw_rect(Rect2(0, 0, w, 2.0), Color.WHITE.lerp(_metal, 0.15))
		draw_rect(Rect2(0, h - 2.0, w, 2.0), _metal.darkened(0.5))

	## `r` from `top` to `foot`, blended.
	func _blend(r: Rect2, top: Color, foot: Color) -> void:
		draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]),
				PackedColorArray([top, top, foot, foot]))

	## The four corners of the plate from the cut at `x` to its far edge.
	func _from_cut(x: float, w: float, h: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x + SLANT / 2.0, 0), Vector2(w, 0), Vector2(w, h), Vector2(x - SLANT / 2.0, h)])

	## The light as it crosses: gone before it starts and once it is over.
	func _paint_light() -> void:
		if _light <= 0.0 or _light >= 1.0:
			return
		var h := size.y
		var wide := h * 1.2
		var x := lerpf(-wide * 2.0, size.x + wide, _light)
		var clear := Color(1, 1, 1, 0.0)
		var lit := Color(1, 1, 1, 0.75)
		for half in [[x, x + wide / 2.0, clear, lit], [x + wide / 2.0, x + wide, lit, clear]]:
			_sheen.draw_polygon(PackedVector2Array([Vector2(half[0] + h * 0.4, 0), Vector2(half[1] + h * 0.4, 0),
					Vector2(half[1], h), Vector2(half[0], h)]), PackedColorArray([half[2], half[3], half[3], half[2]]))
