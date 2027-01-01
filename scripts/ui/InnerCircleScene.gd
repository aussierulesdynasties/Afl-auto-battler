extends Control
## The Inner Circle: who is with you at the club, on one screen (row 215, DIRECTOR_BIBLE 5.177).
## Your Respect and Authority, the Council's loyalty and what each member pushes for, the groups of
## unhappy players and what they ask for, the mates and rivals on the list, and each player's
## opinion of you and ambition. It only reads: nothing here needs doing each week. A phone has it
## as three pages under tabs; a PC has them side by side. A name opens his profile. Reached from
## the club main screen's foot.

const Parts := preload("res://scripts/ui/CoachParts.gd")

## A phone's pages: [key, tab].
const PAGES := [["council", "Council"], ["players", "Players"], ["groups", "Groups"]]

## The page's column.
var _root: VBoxContainer
## The open profile.
var _sheet: Control
## The page showing on a phone (a PAGES key).
var _page := "council"


## Back to the main menu with no season; otherwise builds the page over your club's backdrop.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.Space.ROOM)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if not UiKit.keyboard_resize(self):
			_build())
	_build()


## Builds the page: three columns on a PC, one of three pages on a phone.
func _build() -> void:
	if not is_inside_tree():
		return
	UiKit.clear(_root)
	var wide := ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))
	_root.add_child(UiKit.top_bar("Inner Circle"))
	if wide:
		var across := UiKit.hbox(UiKit.Space.SPREAD)
		across.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_root.add_child(across)
		var first := _council(true)
		first.add_child(_standing())
		first.move_child(first.get_child(-1), 0)
		for page: Control in [first, _players(true), _groups()]:
			across.add_child(UiKit.scroll(page))
		return
	_root.add_child(_standing())
	_root.add_child(_tabs())
	var page: VBoxContainer = _groups() if _page == "groups" else (_players(false) if _page == "players" else _council(false))
	UiKit.under_tabs(page)
	_root.add_child(UiKit.scroll(page))


## A phone's tabs, the groups' with how many there are.
func _tabs() -> Control:
	var row := UiKit.hbox(0)
	row.name = "CircleTabs"
	row.set_meta("tabs", true)
	var many := RelationsView.groups(GameState).size()
	for one in PAGES:
		var key := str(one[0])
		var t := UiKit.tab(str(one[1]) + (" · %d" % many if key == "groups" and many > 0 else ""), key == _page)
		t.name = "CircleTab_" + key
		t.custom_minimum_size.y = 46
		t.pressed.connect(func():
			_page = key
			_build())
		row.add_child(t)
	return row


## Your standing: Respect and Authority, and what builds each.
func _standing() -> Control:
	var st := RelationsView.standing(GameState)
	var row := UiKit.hbox(UiKit.Space.PAD)
	row.name = "CircleStanding"
	for one in [["Respect", int(st["respect"]), "Keeping your word builds it."], ["Authority", int(st["authority"]), "Hard calls build it."]]:
		var v := UiKit.vbox(UiKit.Space.THIN)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var top := UiKit.hbox(UiKit.Space.CLOSE)
		var what := UiKit.line("Your " + str(one[0]), UiKit.BODY, UiKit.TEXT, true)
		what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(what)
		var n := UiKit.figure(str(one[1]), UiKit.NUMBER)
		n.name = str(one[0])
		top.add_child(n)
		v.add_child(top)
		v.add_child(UiKit.lbl(str(one[2]), UiKit.SECONDARY, UiKit.TEXT))
		row.add_child(v)
	return row


# --- the Council ---------------------------------------------------------------------------

## The people round the table: who, what he pushes for, his loyalty and what moved it most.
func _council(headed: bool) -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.name = "CircleCouncil"
	if headed:
		v.add_child(UiKit.section_row("Council", "Loyalty, out of 100"))
	v.add_child(_caption(("" if headed else "Loyalty, out of 100. ") + "At %d or less, they leave after the season." % Council.WALK_LINE))
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var by_job := {}
	for m in Council.members(GameState, GameState.my_club):
		by_job[str(m["job"])] = m
	var open := GameState.staff_vacancies.map(func(one): return str(one["job"]))
	var n := 0
	for seat in Council.SEATS:
		var job := str(Council.SEAT_JOB[seat])
		if not (by_job.has(job) or open.has(job)):
			continue
		if n > 0:
			v.add_child(UiKit.rule())
		n += 1
		v.add_child(_member(by_job[job]) if by_job.has(job) else _open_job(job))
	return v


## One of the Council.
func _member(m: Dictionary) -> Control:
	var loyal := Council.loyalty(GameState, m)
	var says := ["%s · Pushes to %s" % [_job(str(m["role"])), Council.agenda_label(str(m["agenda"])).to_lower()]]
	var why := RelationsView.why(GameState.relations, str(m["key"]))
	if why != "":
		says.append(Coaches.said(why, m["coach"]))
	var coach: Dictionary = m["coach"]
	return _person("Council_" + str(m["job"]), str(m["name"]), Council.loyalty_word(loyal), Parts.loyalty_ink(loyal), str(loyal),
			says, Callable() if coach.is_empty() else func(): _sheet = CoachSheet.open(self, coach))


## A seat nobody holds: a tap goes to its shortlist.
func _open_job(job: String) -> Control:
	return _person("Vacant_" + job, _job(Council.role_word(job)), "Job open", UiKit.TEXT, "", ["Nobody at the table yet. See the shortlist."],
			func(): Router.go("staff"))


## A job as it opens a line ("Midfield coach").
static func _job(role: String) -> String:
	return role.left(1).to_upper() + role.substr(1)


# --- the players ---------------------------------------------------------------------------

## The players with an ambition, or who trust you or don't: the lowest opinion first. The rest are one
## line, so a side's small ups and downs never fill the page.
func _players(headed: bool) -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.name = "CirclePlayers"
	if headed:
		v.add_child(UiKit.section_row("Players", "Opinion of you, out of 100"))
	v.add_child(_caption(("" if headed else "Opinion of you, out of 100. ") + "Under %d, he may refuse to re-sign." % Contracts.REFUSE_BELOW))
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var all := RelationsView.players(GameState)
	var n := 0
	for r in all["rows"]:
		if n > 0:
			v.add_child(UiKit.rule())
		n += 1
		var p: Dictionary = r["p"]
		var want: Dictionary = r["want"]
		var says := [] if str(r["why"]) == "" else [str(r["why"])]
		if not want.is_empty():
			says += [str(want["want"]) + ".", [str(want["status"]), _want_ink(str(want["state"]))]]
		var shown := int(r["opinion"])
		v.add_child(_person("Player_" + str(p["id"]), GameDB.player_display_name(p), str(r["word"]), _opinion_ink(str(r["word"]), shown), str(shown), says,
				func(): _sheet = PlayerSheet.open(self, p)))
	var rest := int(all["rest"])
	if rest > 0:
		var at := "at %d" % int(all["low"]) if int(all["low"]) == int(all["high"]) else "from %d to %d" % [int(all["low"]), int(all["high"])]
		var l := _caption(("1 other player has no ambition this season and sits %s." % at) if rest == 1
				else "The other %d players have no ambition this season and sit %s." % [rest, at])
		l.name = "CircleRest"
		v.add_child(UiKit.spacer(UiKit.GAP))
		v.add_child(l)
	return v


## An opinion's ink, with its `word` beside it: BAD where he is wary or has stopped listening, GOOD
## where he trusts you, plain near level.
static func _opinion_ink(word: String, shown: int) -> Color:
	if word == "":
		return UiKit.TEXT
	return UiKit.GOOD if shown > Opinion.opinion(0) else UiKit.BAD


## The ink of where an ambition stands: met, gone sour, or still going.
static func _want_ink(state: String) -> Color:
	return UiKit.GOOD if state == "met" else (UiKit.BAD if state == "soured" else UiKit.TEXT)


# --- the groups and the ties ---------------------------------------------------------------

## The groups of unhappy players, then who is tied to whom.
func _groups() -> VBoxContainer:
	var v := UiKit.vbox(0)
	v.name = "CircleGroups"
	v.add_child(UiKit.section("Unhappy groups"))
	var groups := RelationsView.groups(GameState)
	if groups.is_empty():
		var none := _caption("Nobody is banding together right now.")
		none.name = "NoGroups"
		v.add_child(none)
	for i in groups.size():
		if i > 0:
			v.add_child(UiKit.rule())
		v.add_child(_group(groups[i]))
	var ties := RelationsView.club_ties(GameState)
	if ties.is_empty():
		return v
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(UiKit.section("Mates and rivals"))
	for t in ties:
		var head := UiKit.lbl(str(t["head"]), UiKit.BODY, UiKit.TEXT, true)
		head.name = "Ties_" + str(t["kind"])
		v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		v.add_child(head)
		for pair in t["pairs"]:
			v.add_child(_tie(str(t["kind"]), pair))
	return v


## One group: who they are and where it stands, what they want, what comes next, and the men in it.
func _group(g: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.name = "Group_" + str(g["k"])
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var late := str(g["state"]) != "forming"
	v.add_child(UiKit.lbl(str(g["label"]), UiKit.NAME, UiKit.TEXT, true))
	v.add_child(UiKit.lbl(str(g["word"]), UiKit.SECONDARY, UiKit.BAD if late else UiKit.EMPH, true))
	if str(g["want"]) != "":
		v.add_child(UiKit.lbl(str(g["want"]), UiKit.BODY, UiKit.TEXT))
	v.add_child(UiKit.lbl(str(g["next"]), UiKit.SECONDARY, UiKit.TEXT))
	var men := HFlowContainer.new()
	men.name = "GroupMen"
	men.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
	men.add_theme_constant_override("v_separation", 0)
	var ids: Array = (g["ids"] as Array).duplicate()
	ids.erase(g["leader"])
	men.add_child(_name(str(g["leader"]), ", leader"))
	for id in ids:
		men.add_child(_name(str(id)))
	v.add_child(men)
	return v


## Two men and what is between them.
func _tie(kind: String, pair: Array) -> Control:
	var flow := HFlowContainer.new()
	flow.name = "Tie_%s_%s" % [str(pair[0]), str(pair[1])]
	flow.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	flow.add_theme_constant_override("v_separation", 0)
	flow.add_child(_name(str(pair[0])))
	var says := UiKit.line("mentors" if kind == "mentor" else "and", UiKit.SECONDARY, UiKit.MUTED)
	says.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# The word between them goes with the second name, so where both don't fit on a line the next one
	# starts "and Callum Coleman-Jones" and never looks like another pair.
	var other := UiKit.hbox(UiKit.Space.CLOSE)
	other.add_child(says)
	other.add_child(_name(str(pair[1]), ", his " + str(pair[2]) if str(pair[2]) != "" else ""))
	flow.add_child(other)
	return flow


# --- pieces --------------------------------------------------------------------------------

## A player's name that opens his profile, with `after` said straight after it.
func _name(id: String, after := "") -> Control:
	var l := UiKit.line(GameDB.player_display_name(NameLink.find(id)) + after, UiKit.BODY, UiKit.TEXT)
	l.name = "Name_" + id
	l.custom_minimum_size.y = 32
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return NameLink.tappable(l, id)


## A line that says what a page's figures are.
static func _caption(words: String) -> Label:
	return UiKit.lbl(words, UiKit.SECONDARY, UiKit.TEXT)


## One person on the page, flat: his name with his mood in a word beside it, `says` under it (words,
## or [words, ink]), his figure at the right. `tap` opens him; none for a man with no profile.
static func _person(node: String, who: String, mood: String, ink: Color, figure: String, says: Array, tap: Callable) -> Control:
	var b := UiParts.RowButton.new()
	b.name = node
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, 0)
	b.inset(0, 0, UiKit.GAP)
	b.least = 52.0
	var words := UiKit.vbox(UiKit.Space.THIN)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	b.row.add_child(words)
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	top.add_theme_constant_override("v_separation", 0)
	var name_line := UiKit.line(who, UiKit.NAME, UiKit.TEXT, true)
	name_line.name = "PersonName"
	top.add_child(name_line)
	if mood != "":
		var word := UiKit.line(mood, UiKit.SECONDARY, ink, true)
		word.name = "Mood"
		word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(word)
	words.add_child(top)
	for s in says:
		words.add_child(UiKit.lbl(str(s[0]), UiKit.SECONDARY, s[1]) if s is Array else UiKit.lbl(str(s), UiKit.SECONDARY, UiKit.TEXT))
	var n := UiKit.figure(figure, UiKit.NUMBER, ink)
	n.name = "Figure"
	n.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(n)
	var more := UiKit.chevron()
	b.row.add_child(more)
	if tap.is_valid():
		b.pressed.connect(tap)
		UiKit.feel(b, "soft")
	else:
		# The figure keeps its column; nothing says it opens.
		more.self_modulate.a = 0.0
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = true
		b.mouse_default_cursor_shape = Control.CURSOR_ARROW
	NewsFront._ignore_mouse(b.row)
	return b


## Back closes an open profile first.
func handle_back() -> bool:
	if _sheet != null and is_instance_valid(_sheet) and not _sheet.is_queued_for_deletion():
		_sheet.queue_free()
		_sheet = null
		return true
	return false
