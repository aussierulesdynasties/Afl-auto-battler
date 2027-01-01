extends Control
## The coach board (row 191): every coach out of work or at another club on one screen, each
## with his job in his club's ink, his grades drawn, his contract and one line on whether he
## would come to us. Tap him for his profile, Watch to keep him on your watchlist. In the
## window (season close to Round 1) a coach out of work can be signed into an open job from
## his row (step 2), and a rival's coach approached for one (step 3). For a filled job, a sheet
## first shows what the coach in it would do, with Go ahead and Cancel (step 4). Every way in
## shows what he costs a season and what it leaves us (CoachOffer). A phone has them as cards
## down the page; a PC as a table that turns its pages. The list managers and the heads of high
## performance are on it too, each on a page of their own with their one grade. Reached from Staff.

const Deal := preload("res://scripts/ui/DealParts.gd")
const Parts := preload("res://scripts/ui/CoachParts.gd")
const DraftParts := preload("res://scripts/ui/DraftParts.gd")
const PagedRows := preload("res://scripts/ui/PagedRows.gd")

## A PC window under this height is a low one: its table takes narrower columns.
const LOW := 640.0
## The table's columns in a low window and a full one: a skill, his contract, Watch, and the least
## share of the rest that whether he would come has against his name (it holds the longest key).
const COLUMNS := [[84.0, 62.0, 96.0, 1.25], [108.0, 76.0, 110.0, 1.1]]
## The blocks a grade is drawn in, in the table and on a card.
const BLOCK := Vector2(7, 9)
## How many cards stand down a full PC's page: so few coaches are shown as cards beside the club's
## stage, where a table of them would leave most of the page bare.
const FEW := 4.0
## The stage beside them, against their own width.
const STAGE := 0.8
## The tallest a table's line grows to where the coaches leave room under them.
const LINE_MOST := 108.0

## From how wide a window the table has room for what he knows best and what he is on.
const MORE_AT := 1600.0
## The widest a key to get him is in the table.
const WAYS_MOST := 420.0

## Whose market is showing: [key as CoachBoard.entries takes it, the words on its button].
const TRADES := [["", "Coaches"], ["LM", "List managers"], ["HP", "High performance"]]

## The page's column.
var _root: VBoxContainer
## The open sheet: a coach's profile, or what it takes to get him.
var _sheet: Control
## The filter showing (CoachBoard.FILTERS key).
var _filter := "all"
## Whose market is showing (TRADES key).
var _trade := ""
## What the list runs by: "" his name, or one of _keys(), best first.
var _by := ""
## The answer to your last approach or signing, shown over the list until you leave.
var _answer := ""
## True on a PC: a table, not cards.
var _wide := false
## 0 in a low PC window, 1 in a full one: which of COLUMNS the table takes.
var _size := 1
## How wide the table's columns of words are for the coaches in it (_measure).
var _words_w := {}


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
	_root = UiKit.vbox(UiKit.GAP)
	margin.add_child(_root)
	get_viewport().size_changed.connect(func():
		if not UiKit.keyboard_resize(self):
			_build())
	_build()


## Builds the page: what the board is, the filters, then every coach on it.
func _build() -> void:
	if not is_inside_tree():
		return
	var places := UiKit.scroll_places(_root)
	UiKit.clear(_root)
	var high := UiKit.view_height(self)
	_wide = ScreenLayout.roomy(UiKit.view_width(self), high)
	_size = 0 if high < LOW else 1
	_root.add_child(UiKit.top_bar("Coach board", true))
	_root.add_child(_head())
	var list := _sorted(GameState.coach_board(_filter, _trade))
	if list.is_empty() and _filter == "watch":
		var bare := UiParts.nothing_yet("Nobody watched yet", "%s Watch on a coach to keep him here." % ScreenLayout.tap_word(), 0.0, "BoardEmpty")
		bare.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_root.add_child(bare)
	elif list.is_empty():
		var none := UiKit.lbl("No coaches here right now.", UiKit.BODY, UiKit.TEXT)
		none.name = "BoardEmpty"
		_root.add_child(none)
	elif _wide and _size == 1 and _cards_tall(list) <= FEW:
		_few(list)
	elif _wide:
		_table(list)
	else:
		var body := UiKit.vbox(UiKit.Space.CLOSE)
		body.name = "BoardRows"
		body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# What a card has inside its edge and its clear space, beside the page's scroll bar.
		var room := UiKit.view_width(self) - 24.0 - UiKit.SCROLL_RAIL - 4.0 - 2.0 * UiKit.Space.ROOM
		for c in list:
			body.add_child(_card(c, room))
		_root.add_child(UiKit.scroll(body))
		UiKit.restore_places(_root, places)


## The skills those showing are graded on.
func _keys() -> Array:
	return Coaches.SKILLS if _trade == "" else [Coaches.OFFICE_SKILL[_trade]]


## The list in the order asked for: as it comes (by name), or the best at one skill first, two
## alike staying in the order they came.
func _sorted(list: Array) -> Array:
	if _by == "":
		return list
	var place := {}
	for i in list.size():
		place[str(list[i]["cid"])] = i
	var out := list.duplicate()
	out.sort_custom(func(a, b):
		var x := float(Coaches.skill(a, _by))
		var y := float(Coaches.skill(b, _by))
		return x > y if x != y else int(place[str(a["cid"])]) < int(place[str(b["cid"])]))
	return out


## The button that turns the list to its next order, saying the one it is in.
func _sort_button() -> Button:
	var by := "name" if _by == "" else str(Coaches.SKILL_LABEL[_by]).to_lower()
	var b := UiKit.btn("Sort: " + by, UiKit.SECONDARY)
	b.name = "BoardSort"
	b.custom_minimum_size = Vector2(0, 36 if _wide else 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		var orders := [""] + Array(_keys())
		_by = str(orders[(orders.find(_by) + 1) % orders.size()])
		_build())
	return b


## Over the list, and staying there: what the board is, when the window is open and what of
## ours is, the answer to the last thing you did, the filters and the order it runs in.
func _head() -> Control:
	var words := UiKit.vbox(UiKit.Space.SLIM)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var ctx := UiKit.lbl("Every %s out of work or at another club." % ("coach" if _trade == "" else Coaches.job_name(_trade)), UiKit.SECONDARY, UiKit.TEXT)
	ctx.name = "BoardContext"
	words.add_child(ctx)
	var window := UiKit.lbl(CoachBoard.window_line(GameState.coach_window_open(), _open_here(), _trade),
			UiKit.SECONDARY, UiKit.TEXT, GameState.coach_window_open())
	window.name = "BoardWindow"
	words.add_child(window)
	var filters := UiKit.choice_grid("BoardFilter", CoachBoard.FILTERS, _filter, 4 if _wide or UiKit.text_scale <= 1.2 else 2, func(key):
		_filter = str(key)
		_build())
	var trades := UiKit.choice_grid("BoardTrade", TRADES, _trade, 3, func(key):
		_trade = str(key)
		_by = ""
		_build())
	var v := UiKit.vbox(UiKit.GAP)
	v.add_child(trades)
	if _wide:
		trades.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		trades.custom_minimum_size.x = 480 if _size == 1 else 420
		filters.custom_minimum_size.x = 480 if _size == 1 else 420
		var h := UiKit.hbox(UiKit.Space.GUTTER)
		h.add_child(filters)
		h.add_child(words)
		h.add_child(_sort_button())
		v.add_child(h)
	else:
		v.add_child(words)
		v.add_child(filters)
		v.add_child(_sort_button())
	if _answer != "":
		var said := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM)
		var ans := UiKit.lbl(_answer, UiKit.BODY, UiKit.EMPH, true)
		ans.name = "BoardAnswer"
		said.add_child(ans)
		v.add_child(said)
	return v


## Our open jobs for those showing.
func _open_here() -> int:
	var jobs: Array = Coaches.JOBS if _trade == "" else [_trade]
	return GameState.staff_vacancies.filter(func(v): return jobs.has(str(v["job"]))).size()


# -- A coach ------------------------------------------------------------------------------

## The ink down the side of a coach's row: his club's, or a quiet line for one out of work.
func _edge(c: Dictionary) -> Color:
	var club := str(c.get("club", "")) if str(c.get("status", "")) == "club" else ""
	return UiKit.club_ink(club, UiKit.PANEL_ALT) if club != "" else UiKit.FAINT


## His name over where he is, that at size `fs` and the name a step up from it, `room` across.
func _who(c: Dictionary, fs := UiKit.SECONDARY, room := INF) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var n := UiKit.person_line(GameDB.player_display_name(c), UiKit.H2 if fs > UiKit.SECONDARY else UiKit.NAME)
	n.name = "Name"
	v.add_child(n)
	v.add_child(Parts.where(c, UiKit.PANEL_ALT, fs, room))
	return v


## One of his skills: the grade drawn and said.
func _grade(c: Dictionary, key: String) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.SNUG)
	h.name = "Skill_" + key
	h.add_child(Parts.steps(float(Coaches.skill(c, key)), UiKit.label_ink(), BLOCK))
	var w := UiKit.line(Coaches.grade(Coaches.skill(c, key)), UiKit.SECONDARY, UiKit.TEXT, true)
	w.name = "Word"
	h.add_child(w)
	return h


## Whether he would come to us, in the rules' own line, at size `fs`; its last two words stay
## together.
func _come(c: Dictionary, fs := UiKit.SECONDARY) -> Label:
	var said := CoachBoard.come_line(c, GameState.my_club, GameState.season_year)
	var come := UiKit.lbl(said.replace(" with us", " with\u00a0us"), fs, UiKit.EMPH, true)
	come.name = "BoardCome_" + str(c.get("cid", ""))
	come.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return come


## Keeps him on the watchlist, or takes him off.
func _watch(c: Dictionary) -> Button:
	var cid := str(c.get("cid", ""))
	var w := UiKit.btn("Watch", UiKit.SECONDARY)
	w.name = "BoardWatch_" + cid
	var tall := 36.0 if _wide else 44.0
	w.custom_minimum_size = Vector2(float(COLUMNS[_size][2]) if _wide else 100.0, tall)
	w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var paint := func() -> void:
		var on := CoachBoard.watched(GameState.coach(cid))
		w.text = "Watching" if on else "Watch"
		if on:
			UiKit.set_selected(w, true)
		else:
			UiKit.style_button(w, UiKit.SECONDARY, false)
			UiKit.edged(w)
			var tick := w.get_node_or_null("ChoiceTick") as Control
			if tick != null:
				tick.visible = false
		w.custom_minimum_size.y = tall
	paint.call()
	w.pressed.connect(func():
		GameState.set_coach_watched(cid, not CoachBoard.watched(GameState.coach(cid)))
		if _filter == "watch":
			_build()
		else:
			paint.call())
	return w


## A coach as a card, all of it but its buttons the way to his profile. Its words have `room`
## across.
func _card(c: Dictionary, room: float) -> Control:
	var cid := str(c.get("cid", ""))
	var fs := UiKit.BODY if _wide else UiKit.SECONDARY
	var words := UiKit.vbox(UiKit.Space.CLOSE if _wide else UiKit.Space.THIN)
	var top := UiKit.hbox(UiKit.Space.ROOM)
	var who := _who(c, fs)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	top.add_child(_watch(c))
	words.add_child(top)
	var under := UiKit.vbox(UiKit.Space.CLOSE)
	var grades := _grades(c, room)
	grades.name = "BoardGrades_" + cid
	under.add_child(grades)
	var facts := UiKit.vbox(UiKit.Space.SLIM)
	var term := CoachBoard.contract_line(c)
	if term != "":
		var t := UiKit.lbl(term, fs, UiKit.TEXT)
		t.name = "BoardContract_" + cid
		facts.add_child(t)
	facts.add_child(_come(c, fs))
	under.add_child(facts)
	words.add_child(under)
	var p := PanelContainer.new()
	p.name = "BoardRow_" + cid
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# The light wash of a row, so the buttons on it still read as buttons.
	p.add_theme_stylebox_override("panel", UiKit.card_box(_edge(c), 0, UiKit.tinted("row", _edge(c))))
	var v := UiKit.vbox(0)
	p.add_child(v)
	v.add_child(Parts.keyed(_open_row(c), words, UiKit.Space.ROOM, UiKit.Space.ROOM, UiKit.GAP))
	var ways := _ways(c)
	if ways != null:
		var foot := MarginContainer.new()
		for side in ["left", "right", "bottom"]:
			foot.add_theme_constant_override("margin_" + side, UiKit.Space.ROOM)
		foot.add_child(ways)
		v.add_child(foot)
	return p


## His grades on a card: the three side by side under their names, or a line each where `room`
## is too narrow for that.
func _grades(c: Dictionary, room: float) -> BoxContainer:
	var need := 2.0 * UiKit.GAP
	for key in _keys():
		need += _grade_room(key)
	if need > room:
		return Parts.grades(c, "", UiKit.label_ink())
	var h := UiKit.hbox(UiKit.GAP)
	for key in _keys():
		var cell := UiKit.vbox(UiKit.Space.SLIM)
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.add_child(UiKit.line(str(Coaches.SKILL_LABEL[key]), UiKit.FINE, UiKit.TEXT))
		cell.add_child(_grade(c, key))
		h.add_child(cell)
	return h


## The room a skill takes: its name over its longest grade.
func _grade_room(key: String) -> float:
	return maxf(Parts.words_w(str(Coaches.SKILL_LABEL[key]), UiKit.FINE), Parts.grade_w(BLOCK))


## The button a coach's row is: the way to his profile.
func _open_row(c: Dictionary) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = "BoardName_" + str(c.get("cid", ""))
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, UiKit.Space.ROOM)
	b.pressed.connect(func(): _sheet = CoachSheet.open(self, c))
	UiKit.feel(b, "soft")
	return b


## The ways to get him for a job of ours, a button each: sign one out of work, approach a
## rival's coach, or make room for him in a filled job. Null with none.
func _ways(c: Dictionary) -> VBoxContainer:
	var cid := str(c.get("cid", ""))
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	for job in GameState.coach_sign_jobs(cid):
		var sign := _way("BoardSign_" + cid + "_" + str(job), CoachBoard.sign_label(str(job)), _sign.bind(cid, str(job)))
		sign.disabled = GameState.coach_short(cid, str(job)) > 0
		v.add_child(sign)
		v.add_child(CoachOffer.ask(cid, str(job)))
	for job in GameState.coach_approach_jobs(cid):
		v.add_child(_way("BoardApproach_" + cid + "_" + str(job), CoachBoard.approach_label(str(job)), _open_offer.bind(c, str(job), false)))
	var room := GameState.coach_room_job(cid)
	if room != "":
		v.add_child(_way("BoardRoom_" + cid + "_" + room, CoachBoard.room_label(c, room), _open_offer.bind(c, room, true)))
	if v.get_child_count() == 0:
		v.free()
		return null
	return v


## One of those buttons.
func _way(node: String, words: String, go: Callable) -> Button:
	var b := UiKit.edged(UiKit.btn(words, UiKit.SECONDARY))
	b.name = node
	b.custom_minimum_size = Vector2(0, 36 if _wide else 44)
	# The table's column holds its width whatever a key says: larger text wraps there.
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.pressed.connect(go)
	return b


## Signs a coach out of work into an open job.
func _sign(cid: String, job: String) -> void:
	if GameState.sign_free_coach(cid, job) and not GameState.news.is_empty():
		_answer = str(GameState.news[0].get("text", ""))
	_build()


# -- The table on a PC --------------------------------------------------------------------

## A full PC's page of a few coaches, the ones you watch: each a card, beside our club's stage.
func _few(list: Array) -> void:
	var page := UiKit.hbox(UiKit.Space.GUTTER)
	page.name = "BoardRows"
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var stage := UiParts.ClubStage.new(GameState.my_club, true)
	stage.size_flags_stretch_ratio = STAGE
	page.add_child(stage)
	var cards := UiKit.vbox(UiKit.GAP)
	cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cards.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	page.add_child(cards)
	var room := (UiKit.view_width(self) - 24.0 - UiKit.Space.GUTTER) / (1.0 + STAGE) - 4.0 - 2.0 * UiKit.Space.ROOM
	for c in list:
		cards.add_child(_card(c, room))
	_root.add_child(page)


## How much of a page these coaches take as cards, counted in cards at the standard text: one we
## can go after takes two, and the answer over the list one.
func _cards_tall(list: Array) -> float:
	var tall := 0.0
	for c in list:
		var cid := str(c["cid"])
		var open := not GameState.coach_sign_jobs(cid).is_empty() or not GameState.coach_approach_jobs(cid).is_empty() \
				or GameState.coach_room_job(cid) != ""
		tall += 2.0 if open else 1.0
		if tall > FEW:
			return tall
	return tall * UiKit.text_scale + (1.0 if _answer != "" else 0.0)


## Every coach a line each under the columns' heads, as many as the window holds, and the
## buttons that turn the page.
func _table(list: Array) -> void:
	var cut: Array = COLUMNS[_size]
	_measure(list)
	var head := UiKit.hbox(_between())
	head.name = "BoardHeads"
	var inside := MarginContainer.new()
	inside.add_theme_constant_override("margin_left", UiKit.Space.LOOSE)
	inside.add_theme_constant_override("margin_right", UiKit.Space.ROOM)
	inside.add_child(head)
	head.add_child(_cell(UiKit.line("Coach" if _trade == "" else "Name", UiKit.FINE, UiKit.TEXT), _words_w["who"]))
	for key in _keys():
		head.add_child(_cell(UiKit.line(str(Coaches.SKILL_LABEL[key]), UiKit.FINE, UiKit.TEXT), _skill_w(key)))
	if _words_w.has("Specialty"):
		head.add_child(_cell(UiKit.line("Specialty", UiKit.FINE, UiKit.TEXT), _words_w["Specialty"]))
	head.add_child(_cell(UiKit.line("Contract", UiKit.FINE, UiKit.TEXT), float(cut[1])))
	if _words_w.has("Wage"):
		head.add_child(_cell(UiKit.line("Wage", UiKit.FINE, UiKit.TEXT), _words_w["Wage"]))
	head.add_child(_cell(UiKit.line("Would he come?", UiKit.FINE, UiKit.TEXT), 0.0, 1.0))
	head.add_child(_cell(Control.new(), float(cut[2])))
	_root.add_child(inside)
	var rows := PagedRows.new()
	rows.name = "BoardRows"
	rows.gap = UiKit.Space.TIGHT
	rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# What the header, the filters and the heads leave, shared out where the coaches are few.
	var each := minf((UiKit.view_height(self) - 210.0 * UiKit.text_scale) / list.size() - rows.gap, LINE_MOST)
	for c in list:
		var line := _line(c)
		line.custom_minimum_size.y = maxf(0.0, each)
		rows.add_child(line)
	_root.add_child(rows)
	var pager := UiKit.hbox(UiKit.GAP)
	pager.name = "BoardPager"
	pager.visible = false   # until there is a page to turn to
	pager.custom_minimum_size.y = DraftParts.PAGER
	var info := UiKit.ellipsis("", UiKit.SECONDARY, UiKit.TEXT)
	info.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pager.add_child(info)
	var back := DraftParts.turn("Previous", "BoardPrev")
	back.pressed.connect(rows.prev_page)
	pager.add_child(back)
	var on := DraftParts.turn("Next", "BoardNext")
	on.pressed.connect(func(): rows.next_page())
	pager.add_child(on)
	_root.add_child(pager)
	rows.paged.connect(func():
		pager.visible = rows.can_prev() or rows.can_next()
		info.text = "%d to %d of %d" % [rows.first + 1, rows.first + rows.shown, rows.total]
		back.disabled = not rows.can_prev()
		on.disabled = not rows.can_next())
	rows.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rows.next_page()
		elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP and rows.can_prev():
			rows.prev_page())


## Measures the table's columns of words for the coaches in it: his name with his job has what the
## longest needs, so that his grades stand beside it, and a very wide window has what he knows
## best and what he is on too.
func _measure(list: Array) -> void:
	var cut: Array = COLUMNS[_size]
	_words_w = {"who": 0.0}
	if UiKit.view_width(self) >= MORE_AT:
		_words_w = {"who": 0.0, "Wage": Parts.words_w("Wage", UiKit.FINE)}
		if _trade == "":
			_words_w["Specialty"] = Parts.words_w("Specialty", UiKit.FINE)
	for c in list:
		_words_w["who"] = maxf(_words_w["who"], maxf(UiKit.mark_w(GameDB.player_display_name(c), UiKit.NAME),
				UiKit.mark_w(Coaches.whereabouts(c)) + UiKit.Space.TIGHT))
		if _words_w.has("Wage"):
			if _trade == "":
				_words_w["Specialty"] = maxf(_words_w["Specialty"], Parts.words_w(Parts.specialty(c), UiKit.SECONDARY))
			_words_w["Wage"] = maxf(_words_w["Wage"], Parts.words_w(Parts.wage(c), UiKit.SECONDARY))
	var room := UiKit.view_width(self) - 24.0 - UiKit.Space.LOOSE - UiKit.Space.ROOM - float(cut[1]) - float(cut[2]) - 6.0 * _between()
	for key in _keys():
		room -= _skill_w(key)
	_words_w["who"] = minf(_words_w["who"], floorf(room / (1.0 + float(cut[3]))))


## How wide a skill's column is: its name over it and its longest grade must fit, so that every
## line's columns stand under their heads.
func _skill_w(key: String) -> float:
	return maxf(float(COLUMNS[_size][0]), _grade_room(key))


## The clear space between two columns.
func _between() -> int:
	return UiKit.GAP if _size == 0 and UiKit.text_scale > 1.0 else UiKit.Space.PAD


## `c` in a column of the table: `wide`, or a `share` of what the others leave.
func _cell(c: Control, wide: float, share := 0.0) -> Control:
	c.custom_minimum_size.x = wide
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if share > 0.0:
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = share
	return c


## A coach on a line of the table: the whole of it but its buttons is the way to his profile.
func _line(c: Dictionary) -> Control:
	var cid := str(c.get("cid", ""))
	var b := _open_row(c)
	b.dress(_edge(c), UiKit.AUTO_COLOUR, UiKit.Space.ROOM)
	var row := UiKit.hbox(_between())
	row.add_child(_cell(_who(c, UiKit.SECONDARY, _words_w["who"]), _words_w["who"]))
	for key in _keys():
		row.add_child(_cell(_grade(c, key), _skill_w(key)))
	if _words_w.has("Specialty"):
		row.add_child(_cell(UiKit.line(Parts.specialty(c), UiKit.SECONDARY, UiKit.TEXT), _words_w["Specialty"]))
	var term := CoachBoard.contract_line(c)
	var t := UiKit.line("" if term == "" else "to %d" % int(c["contract_to"]), UiKit.SECONDARY, UiKit.TEXT)
	t.name = "BoardContract_" + cid
	t.tooltip_text = term
	row.add_child(_cell(t, float(COLUMNS[_size][1])))
	if _words_w.has("Wage"):
		row.add_child(_cell(UiKit.line(Parts.wage(c), UiKit.SECONDARY, UiKit.TEXT), _words_w["Wage"]))
	var last := UiKit.vbox(UiKit.Space.TIGHT)
	last.add_child(_come(c))
	var ways := _ways(c)
	if ways != null:
		last.add_child(ways)
	row.add_child(_cell(Deal.Capped.new(last, UiKit.px(WAYS_MOST)), 0.0, 1.0))
	row.add_child(_cell(_watch(c), float(COLUMNS[_size][2])))
	var p := Parts.keyed(b, row, UiKit.Space.LOOSE, UiKit.Space.ROOM, UiKit.Space.SNUG)
	p.name = "BoardRow_" + cid
	return p


# -- Getting him --------------------------------------------------------------------------

## What it takes to get him for a job, over the page: for a filled one (`filled`) first what
## the coach in it would do, then the offers for a rival's coach, or Go ahead for one out of
## work. Nothing moves until then.
func _open_offer(c: Dictionary, job: String, filled: bool) -> void:
	var cid := str(c["cid"])
	var rival := str(c.get("status", "")) == "club"
	var box := UiKit.modal_box(self, 900.0 if _wide and rival else 560.0, 0.0)
	_sheet = box["overlay"]
	_sheet.name = "BoardOffer"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	var head := UiKit.vbox(UiKit.Space.TIGHT)
	head.add_child(UiKit.person_title(GameDB.player_display_name(c)))
	head.add_child(Parts.where(c, UiKit.PANEL, UiKit.BODY))
	v.add_child(head)
	var what := UiKit.vbox(UiKit.Space.PAD)
	v.add_child(what)
	if filled:
		what.name = "BoardRoomPanel_" + cid
		var ans := UiKit.lbl(str(GameState.coach_room_answer(job).get("line", "")), UiKit.BODY, UiKit.TEXT)
		ans.name = "BoardRoomAnswer_" + cid
		what.add_child(ans)
	var no := UiKit.btn("Cancel", UiKit.NAME)
	no.name = ("BoardRoomCancel_" if filled else "BoardOfferCancel_") + cid
	no.pressed.connect(_close_sheet)
	if rival:
		what.add_child(CoachOffer.offers(cid, job, _offer.bind(cid, job, filled), _wide))
		UiParts.foot(box["footer"], null, [no], _wide)
		return
	what.add_child(CoachOffer.ask(cid, job))
	var go := UiKit.btn("Go ahead", UiKit.NAME, true)
	go.name = "BoardRoomGo_" + cid
	go.disabled = GameState.coach_short(cid, job) > 0
	go.pressed.connect(_offer.bind(0.0, cid, job, true))
	UiParts.foot(box["footer"], null, [no, go], _wide)


## Makes the offer (`over` is the share over his ask): the answer goes over the list.
func _offer(over: float, cid: String, job: String, filled: bool) -> void:
	var said: Dictionary = GameState.coach_room_go(cid, job, over) if filled else GameState.approach_coach(cid, job, over)
	_answer = str(said.get("line", ""))
	_close_sheet()
	_build()


## Shuts whatever sheet is over the page. True when one was open.
func _close_sheet() -> bool:
	if not is_instance_valid(_sheet):
		return false
	_sheet.queue_free()
	_sheet = null
	return true


## Router back hook: close a sheet first, then leave.
func handle_back() -> bool:
	return _close_sheet()
