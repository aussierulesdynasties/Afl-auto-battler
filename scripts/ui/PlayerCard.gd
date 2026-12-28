class_name PlayerCard
extends RefCounted
## A player's profile as it is opened over a screen (PlayerSheet.open): the man first, on one flat
## field of his club's colour, how good he is, whether he can play and his DNA, then tabs for his
## ratings, his season, his life at the club and his career. A phone gives it the whole screen; a
## wide window stands the man at the left and his DNA and tabs at the right. What each part says
## comes from PlayerSheet; this file is how it is laid out.

## The room a wide window needs, and the size of the sheet in one at standard text.
const WIDE := 900.0
const SHEET := Vector2(1240.0, 740.0)
## The height a wide sheet needs, at standard text, to stand the man at his full size.
const TALL := 640.0
## The widest a full page is set on a tablet.
const PAGE_W := 640.0
## The man's share of a wide sheet.
const MAN := 0.35
## How tall a DNA's row stands: a thumb's height.
const DNA_H := 44
## The most his board stands on a narrow phone or at the largest text.
const BOARD_LOW := 150.0
## The most a row of his DNA or his top attributes grows where a phone has height to spare.
const ROW_MORE := 16.0
## What a weakness that is not DNA starts with.
const WEAKNESS := "Weakness: "
## The least two DNA rows side by side are wide, each, at standard text.
const DNA_W := 250.0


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
	var small := UiKit.text_scale >= 1.2 or UiKit.view_width(host) <= 360.0
	var board := Board.new().setup(p, str(parts["club"]), face_of(str(parts["club"])), _words(parts), false, false, small)
	page.add_child(board)
	var under := UiKit.vbox(UiKit.GAP if small else UiKit.Space.PAD)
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
	_share_height(pages["card"], under)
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


## Gives the height a phone has to spare on his card (`page`, as it stands in its scroll) to the rows of
## his DNA and his top attributes in `under`, ROW_MORE each at most.
static func _share_height(page: Control, under: Control) -> void:
	var rows := under.find_children("DNA_*", "", true, false) + under.find_children("TopAttr_*", "", true, false)
	if rows.is_empty():
		return
	var view := page.get_parent() as Control
	var now := {"more": 0.0, "stands": []}
	var share := func() -> void:
		if not is_instance_valid(view) or view.size.y < 40.0:
			return
		if (now["stands"] as Array).is_empty():
			now["stands"] = rows.map(func(r: Control) -> float: return r.get_combined_minimum_size().y)
		var spare := view.size.y - (page.get_combined_minimum_size().y - float(now["more"]) * rows.size())
		var more := clampf(floorf(spare / rows.size()), 0.0, ROW_MORE)
		if more == float(now["more"]):
			return
		now["more"] = more
		for i in rows.size():
			(rows[i] as Control).custom_minimum_size.y = float(now["stands"][i]) + more
	var later := func() -> void: share.call_deferred()
	view.resized.connect(later)
	page.minimum_size_changed.connect(later)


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
	_dna(right, p, n > 1 and right_w >= UiKit.px(DNA_W) * 2.0, true)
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
	var tabs := _tabs(slot, pages, {"ratings": "Ratings", "career": "Season and career", "club": "Life at the club"}, func(key: String) -> void:
		if record != null:   # that page says all of it: it keeps its place here and is not said twice
			record.modulate.a = 0.0 if key == "career" else 1.0)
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


## What can be done from here, each a quiet button with the line that says what it does, then Close.
static func _foot(foot: VBoxContainer, overlay: Control, on_close: Callable, actions: Array, wide: bool) -> void:
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "ProfileClose"
	close.pressed.connect(func() -> void:
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call())
	for i in actions.size():
		var act := _button(actions[i], UiKit.btn(str(actions[i].get("label", "")), UiKit.BODY))
		var says := _detail(actions[i])
		if wide:
			says.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT   # beside the action it explains
		UiParts.foot(foot, says, [act, close] if i == actions.size() - 1 else [act], wide)
		if not wide:
			act.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN   # no wider than its words
	if actions.is_empty():
		UiParts.foot(foot, null, [close], wide)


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
	var nums := UiKit.hbox(UiKit.Space.LOOSE)
	for one in [["ProfileOVR", UiKit.HERO if full else UiKit.RATING, 78 if full else 64], ["ProfilePOT", UiKit.NUMBER, 0]]:
		var plate := parts[one[0]] as Control
		if plate == null:
			continue
		var figure := plate.find_child("Value", true, false) as Label
		UiKit.set_font_size(figure, one[1])
		plate.custom_minimum_size.x = UiKit.px(one[2])
		if one[0] == "ProfilePOT" or not UiKit.lit_rating(float(figure.text)):
			_bare(plate)
		plate.size_flags_vertical = Control.SIZE_SHRINK_END   # both words on one line
		nums.add_child(plate)
	(parts["HeadLines"] as Control).size_flags_vertical = Control.SIZE_SHRINK_CENTER
	nums.add_child(parts["HeadLines"])
	v.add_child(nums)
	v.add_child(_status(parts))


## Takes the ground from under a figure and its word: they stand on the page, at its left edge.
static func _bare(plate: Control) -> void:
	var none := StyleBoxEmpty.new()
	none.content_margin_bottom = UiKit.Space.TIGHT
	plate.add_theme_stylebox_override("panel", none)
	plate.custom_minimum_size.x = 0.0
	for l: Label in plate.find_children("*", "Label", true, false):
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT


## Whether he can play, what that asks of you, and his fatigue, morale and form. A man who is out
## says so in the ink of bad news.
static func _status(parts: Dictionary) -> Control:
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "ProfileStatus"
	var mood: Control = null
	for c: Control in parts["now"]:
		if c.name == "ProfileMood":
			mood = c
			continue
		if c.name == "ProfileState":
			if c.has_theme_stylebox_override("normal"):
				c.add_theme_color_override("font_color", UiKit.BAD)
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
	return box


## The same man on a page that is not his card: his number, his name and how good he is, on a
## strip of his club's colour.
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
	var ovr := UiKit.plate(str(int(Rating.ovr(p))), "OVR", UiKit.lit_rating(Rating.ovr(p)), UiKit.H2)
	if not UiKit.lit_rating(Rating.ovr(p)):
		_bare(ovr)
		(ovr.find_child("Caption", true, false) as Label).add_theme_color_override("font_color", Color.WHITE)
	h.add_child(ovr)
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


## His fatigue, morale and form side by side: the word, its number beside it, and what it means.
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
		what.size_flags_vertical = Control.SIZE_SHRINK_END
		var low := StyleBoxEmpty.new()   # the smaller type stands on the number's line
		low.content_margin_bottom = maxf(0.0, roundf(UiKit.DISPLAY.get_descent(UiKit.px(UiKit.H2))
				- UiKit.FONT.get_descent(UiKit.px(UiKit.SECONDARY))))
		what.add_theme_stylebox_override("normal", low)
		top.add_child(what)
		var n := UiKit.figure("-" if none else str(int(one["value"])), UiKit.H2, one["colour"])
		n.name = "Sheet%s_%s" % [PlayerCondition.WORDS[k], str(p.get("id", ""))]
		top.add_child(n)
		v.add_child(top)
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
	_one_ink(box)
	v.add_child(box)


## Every rating's bar under `root` in the one ink: the number says how good he is.
static func _one_ink(root: Control) -> void:
	for bar: UiKit.Meter in root.find_children("Meter", "", true, false):
		bar.ink = UiKit.TEXT


# --- his DNA ---

## His DNA, a row each with a thin rule between, then what else he carries. `paired`: two rows side
## by side.
static func _dna(v: VBoxContainer, p: Dictionary, paired: bool, wide: bool) -> void:
	var list := PlayerDNA.of(p)
	if not list.is_empty():
		var box := UiKit.vbox(0)
		box.name = "DNA"
		box.add_child(UiKit.section("Football DNA"))
		var across := 2 if paired else 1
		for i in range(0, list.size(), across):
			if i > 0:
				box.add_child(UiKit.rule())
			var line := UiKit.hbox(UiKit.Space.GUTTER)
			for d in list.slice(i, i + across):
				line.add_child(_dna_row(p, d))
			box.add_child(line)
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


## One DNA: its name, its tier close beside it in the tier's ink (under it where the row is too
## narrow), and a chevron. A tap says what it does, and what wakes a dormant one.
static func _dna_row(p: Dictionary, d: Dictionary) -> Control:
	var title := PlayerDNA.name_of(d)
	var ink := UiKit.dna_tier_ink(d)
	var row := UiKit.hbox(0)
	row.name = "DNA_" + title.replace(" ", "")
	row.custom_minimum_size.y = UiKit.px(DNA_H)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var flow := HFlowContainer.new()
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	flow.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	flow.add_theme_constant_override("v_separation", 0)
	row.add_child(flow)
	flow.add_child(UiKit.figure(title, UiKit.H1, UiKit.MUTED if PlayerDNA.dormant(d) else UiKit.TEXT))
	var end := UiKit.hbox(UiKit.GAP)
	end.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tier := UiKit.line(PlayerDNA.tier_of(d), UiKit.NAME, ink, not PlayerDNA.dormant(d))
	tier.name = "Tier"
	tier.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	end.add_child(tier)
	end.add_child(UiKit.chevron())
	flow.add_child(end)
	TraitLink.tappable(row, PlayerDNA.key(d))
	var wakes := PlayerDNA.wake_line(p, d)
	if wakes != "":
		row.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and not ev.is_pressed():
				_say_wake(row, wakes))
	return row


## Under what a dormant DNA does, in the sheet its row has just opened (TraitLink), what wakes it
## (PlayerDNA.wake_line). Nothing when no sheet opened: the press was a swipe.
static func _say_wake(row: Control, says: String) -> void:
	var top: Node = row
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

## Every rating in its group, his best three in bold, what the marks
## mean at the foot; null with none.
## `room`: how wide the page is when it stands in two columns, INF on a phone.
static func _ratings(p: Dictionary, host: Control, room: float) -> Control:
	if not (p.get("attr") is Dictionary) or (p["attr"] as Dictionary).is_empty():
		return null
	var v := UiKit.vbox(UiKit.GAP if room < INF else UiKit.Space.TIGHT)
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
	_one_ink(groups)
	# Room for one row of DNA over them leaves the rows more air.
	var row_h := 26 if wide and PlayerDNA.of(p).size() <= 2 and UiKit.view_height(host) >= TALL else (23 if wide else 22)
	for grid in groups.find_children("AttrGrid_*", "", true, false):
		for row: Control in grid.get_children():
			var figure := row.find_child("Value", true, false) as Label
			UiKit.set_font_size(figure, UiKit.H2)
			figure.custom_minimum_size.x = UiKit.px(32)
			if UiKit.text_scale < 1.2:
				row.custom_minimum_size.y = UiKit.px(row_h)
				figure.custom_minimum_size.y = UiKit.px(row_h)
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


## His season: its figures, then his match ratings, his legs, his chemistry and his training.
static func _season(p: Dictionary, parts: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "ProfileSeason"
	PlayerSheet._season(v, p, UiKit.RATING)
	_flat(v)
	for c: Control in parts["season"]:
		v.add_child(c)
	return v


## Stands the season's figures in `root` on the page itself, each over its word at one left edge.
static func _flat(root: Control) -> void:
	for strip: Control in root.find_children("StatStrip", "", true, false):
		_bare(strip)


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
	_flat(v)
	# Each word on one line, the longer ones taking more of the row, where the row holds them all.
	var words := strip.find_children("Caption", "Label", true, false)
	var widths := words.map(func(c: Label) -> float: return ceilf(c.get_theme_font("font").get_string_size(
			c.text, HORIZONTAL_ALIGNMENT_LEFT, -1, c.get_theme_font_size("font_size")).x) + 2.0)
	if widths.reduce(func(a, b): return a + b, 0.0) + UiKit.Space.CLOSE * (words.size() - 1) <= room:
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
	_flat(v)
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
		v.add_child(nickname)
		if UiKit.view_width(host) >= WIDE:
			nickname.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			nickname.custom_minimum_size.x = 280.0
	if v.get_child_count() == 0:
		v.free()
		return null
	return v


# --- his board ---

## One flat field of his club's colour: his words at the left in white, his guernsey with his number
## standing at the right.
class Board extends PanelContainer:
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
	## The guernsey (null without a club) in a picture that cuts off what stands over the edge.
	var _art := Control.new()
	var _kit: Control = null
	## His name, and the words' margins.
	var _name: Label
	var _pad := MarginContainer.new()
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
		mouse_filter = Control.MOUSE_FILTER_PASS
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var field := UiKit.style(face, 0, 0)
		field.set_border_width_all(0)
		add_theme_stylebox_override("panel", field)
		_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_art.clip_contents = true
		add_child(_art)
		if club != "" and GameDB.clubs.has(club):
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

	## The guernsey by the board's width, the board as tall as it, then the largest his name fits.
	func _fit() -> void:
		var side := 0.0
		if _kit != null:
			side = roundf(minf(size.x * _share, _most))
			_kit.custom_minimum_size = Vector2(side, side)
			_kit.size = Vector2(side, side)
			_kit.position = Vector2(size.x - side * (KIT_W + 1.0) / 2.0 - UiKit.Space.TIGHT, maxf(0.0, (size.y - side) / 2.0))
			custom_minimum_size.y = roundf(side * 0.94)
		var right := int(side * KIT_W + UiKit.Space.LOOSE) if side > 0.0 else int(UiKit.Space.LOOSE)
		_pad.add_theme_constant_override("margin_right", right)
		_name_to(size.x - UiKit.Space.LOOSE - right)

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
