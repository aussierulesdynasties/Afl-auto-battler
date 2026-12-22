extends Control
## The coach board (row 191): every coach out of work or at another club on
## one screen. Each row shows his job, his grades, his contract and one line on
## whether he would come to us; tap his name for his profile, Watch to keep him
## on your watchlist. In the window (season close to Round 1) a coach out of
## work can be signed into an open job from his row (step 2), and a rival's
## coach approached for one (step 3). For a filled job, his row first shows
## what the coach in it would do, with Go ahead and Cancel (step 4). Every way
## in shows what he costs a season and what it leaves us (CoachOffer). Reached
## from Staff.

## The page's column.
var _root: VBoxContainer
## The open coach profile.
var _sheet: Control
## The filter showing (CoachBoard.FILTERS key).
var _filter := "all"
## The answer to your last approach, shown under the title until you leave.
var _answer := ""
## The coach you're making room for and the filled job: [cid, job], or [].
var _room := []
## The rival's coach whose offers are open and the open job: [cid, job], or [].
var _asking := []


## Back to the main menu with no season; otherwise builds the board over your club's backdrop.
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


## Builds the page: the filters, then one row per coach on the board.
func _build() -> void:
	if not is_inside_tree():
		return
	UiKit.clear(_root)
	_root.add_child(UiKit.top_bar("Coach board", true))
	var body := UiKit.vbox(0)
	body.name = "BoardRows"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ctx := UiKit.lbl("Every coach out of work or at another club.", UiKit.SECONDARY, UiKit.MUTED)
	ctx.name = "BoardContext"
	ctx.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(ctx)
	var window := UiKit.lbl(CoachBoard.window_line(GameState.coach_window_open(),
			GameState.staff_vacancies.size()), UiKit.SECONDARY, UiKit.MUTED)
	window.name = "BoardWindow"
	window.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_child(window)
	if _answer != "":
		var ans := UiKit.lbl(_answer, UiKit.BODY, UiKit.EMPH, true)
		ans.name = "BoardAnswer"
		ans.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		body.add_child(ans)
	body.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	body.add_child(UiKit.choice_grid("BoardFilter", CoachBoard.FILTERS, _filter, 4, func(key):
		_filter = str(key)
		_build()))
	body.add_child(UiKit.spacer(UiKit.Space.ROOM))
	var list := GameState.coach_board(_filter)
	if list.is_empty():
		var none := UiKit.lbl("Tap Watch on a coach to keep him here." if _filter == "watch"
				else "No coaches here right now.", UiKit.BODY, UiKit.MUTED)
		none.name = "BoardEmpty"
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(none)
	for c in list:
		body.add_child(_coach_row(c))
		body.add_child(UiKit.rule())
	_root.add_child(UiKit.scroll(body))


## One coach: his name (opens his profile), where he is, his grades, his
## contract and whether he would come, with Watch at the right.
func _coach_row(c: Dictionary) -> Control:
	var cid := str(c.get("cid", ""))
	var year := GameState.season_year
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "BoardRow_" + cid
	var info := UiKit.vbox(UiKit.Space.HAIR)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	var who := Button.new()
	who.name = "BoardName_" + cid
	who.flat = true
	who.text = GameDB.player_display_name(c)
	who.alignment = HORIZONTAL_ALIGNMENT_LEFT
	who.add_theme_font_override("font", UiKit.BOLD)
	UiKit.set_font_size(who, UiKit.BODY)
	who.custom_minimum_size.y = 32
	who.pressed.connect(func(): _sheet = CoachSheet.open(self, c))
	info.add_child(who)
	var where := UiKit.lbl(Coaches.whereabouts(c), UiKit.SMALL, UiKit.TEXT)
	where.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(where)
	var grades := PackedStringArray()
	for key in Coaches.SKILLS:
		grades.append("%s %s" % [str(Coaches.SKILL_LABEL[key]), Coaches.grade(Coaches.skill(c, key))])
	var g := UiKit.lbl(" · ".join(grades), UiKit.SMALL, UiKit.MUTED)
	g.name = "BoardGrades_" + cid
	g.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(g)
	var term := CoachBoard.contract_line(c)
	if term != "":
		var t := UiKit.lbl(term, UiKit.SMALL, UiKit.MUTED)
		t.name = "BoardContract_" + cid
		info.add_child(t)
	var come_text := CoachBoard.come_line(c, GameState.my_club, year)
	var come := UiKit.lbl(come_text, UiKit.SMALL, UiKit.EMPH, true)
	come.name = "BoardCome_" + cid
	come.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_child(come)
	for job in GameState.coach_sign_jobs(cid):
		var sign := UiKit.btn(CoachBoard.sign_label(str(job)), UiKit.SECONDARY)
		sign.name = "BoardSign_%s_%s" % [cid, str(job)]
		sign.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		sign.custom_minimum_size = Vector2(200, 44)
		sign.pressed.connect(func():
			GameState.sign_free_coach(cid, str(job))
			_build())
		sign.disabled = GameState.coach_short(cid, str(job)) > 0
		info.add_child(sign)
		info.add_child(CoachOffer.ask(cid, str(job)))
	for job in GameState.coach_approach_jobs(cid):
		if _asking == [cid, str(job)]:
			info.add_child(CoachOffer.offers(cid, str(job), func(over):
				_asking = []
				_answer = str(GameState.approach_coach(cid, str(job), over).get("line", ""))
				_build()))
			info.add_child(_cancel("BoardOfferCancel_" + cid))
			continue
		var ask := UiKit.btn(CoachBoard.approach_label(str(job)), UiKit.SECONDARY)
		ask.name = "BoardApproach_%s_%s" % [cid, str(job)]
		ask.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		ask.custom_minimum_size = Vector2(240, 44)
		ask.pressed.connect(func():
			_asking = [cid, str(job)]
			_room = []
			_build())
		info.add_child(ask)
	var room := GameState.coach_room_job(cid)
	if room != "":
		if _room == [cid, room]:
			info.add_child(_room_panel(cid, room))
		else:
			var go := UiKit.btn(CoachBoard.room_label(c, room), UiKit.SECONDARY)
			go.name = "BoardRoom_%s_%s" % [cid, room]
			go.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			go.custom_minimum_size = Vector2(260, 44)
			go.pressed.connect(func():
				_room = [cid, room]
				_asking = []
				_build())
			info.add_child(go)
	var on := CoachBoard.watched(c)
	var w := UiKit.btn("Watching" if on else "Watch", UiKit.SECONDARY)
	w.name = "BoardWatch_" + cid
	w.custom_minimum_size = Vector2(100, 44)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	w.pressed.connect(func():
		GameState.set_coach_watched(cid, not CoachBoard.watched(c))
		_build())
	h.add_child(w)
	return h


## Making room (step 4): what the coach in the job would do, then what it costs: the
## offers for a rival's coach, or Go ahead for one out of work. Nothing moves until then.
func _room_panel(cid: String, job: String) -> Control:
	var box := UiKit.vbox(UiKit.Space.HAIR)
	box.name = "BoardRoomPanel_" + cid
	var ans := UiKit.lbl(str(GameState.coach_room_answer(job).get("line", "")), UiKit.SMALL, UiKit.TEXT)
	ans.name = "BoardRoomAnswer_" + cid
	ans.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(ans)
	if str(GameState.coaches.get(cid, {}).get("status", "")) == "club":
		box.add_child(CoachOffer.offers(cid, job, func(over):
			_room = []
			_answer = str(GameState.coach_room_go(cid, job, over).get("line", ""))
			_build()))
		box.add_child(_cancel("BoardRoomCancel_" + cid))
		return box
	box.add_child(CoachOffer.ask(cid, job))
	var row := UiKit.hbox(UiKit.GAP)
	var go := UiKit.btn("Go ahead", UiKit.SECONDARY)
	go.disabled = GameState.coach_short(cid, job) > 0
	go.name = "BoardRoomGo_" + cid
	go.custom_minimum_size = Vector2(140, 44)
	go.pressed.connect(func():
		_room = []
		_answer = str(GameState.coach_room_go(cid, job).get("line", ""))
		_build())
	row.add_child(go)
	row.add_child(_cancel("BoardRoomCancel_" + cid))
	box.add_child(row)
	return box


## Closes the open offers or the panel that makes room.
func _cancel(name: String) -> Button:
	var no := UiKit.btn("Cancel", UiKit.SECONDARY)
	no.name = name
	no.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	no.custom_minimum_size = Vector2(120, 44)
	no.pressed.connect(func():
		_room = []
		_asking = []
		_build())
	return no


## Router back hook: close a profile first, then leave.
func handle_back() -> bool:
	if is_instance_valid(_sheet):
		_sheet.queue_free()
		_sheet = null
		return true
	return false
