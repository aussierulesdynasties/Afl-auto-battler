extends Control
## A club's coaching staff: six jobs, then the list manager and the head of high performance
## (the Council's eight seats), each with his job, his name, what he is good at and what he
## pushes for. At your club the senior coach is you, and each of the others has his loyalty
## to you on a plate. Tap a coach for his profile. An open job shows its shortlist (appoint or
## auto-fill), and after the season assistants can be released or re-signed. Other clubs'
## staffs are one tap away. A phone has all of it as rows down one page; a PC has the seats as
## cards and the other two on pages of their own, so nothing scrolls.

const Parts := preload("res://scripts/ui/CoachParts.gd")
const Deal := preload("res://scripts/ui/DealParts.gd")

## A PC window under this height is a low one: its cards take the smaller type.
const LOW := 640.0
## What the two seats beyond the coaching jobs look after: [what, [[icon, part of it], ...]].
const OFFICE_ABOUT := {
	"LM": ["Looks after the list", [["pick", "The draft"], ["role", "Trades"], ["contract", "Contracts"]]],
	"HP": ["Looks after the bodies", [["running", "Fitness"], ["legs", "Loads"], ["injury", "Injuries"]]],
}


## A PC card from the top down: the lines it always has, the `spare` ones where the window's
## height leaves room for them (the first of them first), and at the bottom its foot, which
## takes `spread` of the height still over. Only the lines it always has ask for height, so a
## card with much to say never makes the page scroll.
class CardBody extends Container:
	## The room between two lines.
	var gap := 0.0
	## The lines shown only where there is room.
	var spare := []
	## What stands at the bottom, null for nothing.
	var foot: Control = null
	## How much of the height left over the foot takes, from 0 to 1.
	var spread := 0.0

	func _init(the_gap: float) -> void:
		gap = the_gap
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size_flags_horizontal = Control.SIZE_EXPAND_FILL

	func _get_minimum_size() -> Vector2:
		var least := Vector2(0.0, -gap)
		for c: Control in get_children():
			var takes := c.get_combined_minimum_size()
			least.x = maxf(least.x, takes.x)
			if not spare.has(c):
				least.y += takes.y + gap
		return least.max(Vector2.ZERO)

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		var over := size.y - _get_minimum_size().y
		for c: Control in spare:
			var takes := c.get_combined_minimum_size().y + gap
			c.visible = takes <= over + 0.5
			if c.visible:
				over -= takes
		var y := 0.0
		for c: Control in get_children():
			var tall := c.get_combined_minimum_size().y
			if c == foot:
				tall += maxf(0.0, over) * spread
				y = size.y - tall
			fit_child_in_rect(c, Rect2(0.0, y, size.x, tall))
			if c.visible:
				y += tall + gap

## The page's column.
var _root: VBoxContainer
## The club whose staff is showing.
var _club := ""
## The open sheet: a coach's profile, or the other clubs.
var _sheet: Control
## The open job whose shortlist is showing on a phone: one at a time, senior first.
var _open_job := ""
## The page showing on a PC: an open job's key, "staff" for the eight seats, or "terms" for the
## contracts after the season.
var _page := ""
## True on a PC: cards across the page, not rows down it.
var _wide := false
## True in a low PC window.
var _low := false
## True where a low window's card has no room for a plate beside a name, or for drawn grades: a
## small window, or larger text.
var _slim := false
## The type size of the lines on a card or a row.
var _fs := UiKit.SECONDARY


## Back to the main menu with no season; otherwise shows your club's staff over its backdrop,
## rebuilds on resize and shows the first-visit intro when due.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	_club = GameState.my_club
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
	FirstVisitIntro.show_if_due.call_deferred(self, "staff")


## Builds the page, and the ways on: in the bar on a PC, at the foot on a phone.
func _build() -> void:
	if not is_inside_tree():
		return
	UiKit.clear(_root)
	var mine := _club == GameState.my_club
	var high := UiKit.view_height(self)
	_wide = ScreenLayout.roomy(UiKit.view_width(self), high)
	_low = _wide and high < LOW
	_slim = _low and (UiKit.view_width(self) - 24.0 - 3.0 * UiKit.GAP) / 4.0 < UiKit.px(212)
	_fs = UiKit.BODY if _wide and not _low else UiKit.SECONDARY
	var open := _vacancies() if mine else {}
	var links := _links(mine)
	_root.add_child(UiKit.top_bar("Staff", true, links if _wide else null))
	var body := UiKit.vbox(UiKit.GAP if _wide else UiKit.Space.CLOSE)
	body.name = "StaffRows"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	if _wide:
		_fill_page(body, mine, open)
	else:
		_fill_rows(body, mine, open)
	_root.add_child(UiKit.scroll(body))
	if not _wide:
		_root.add_child(links)


## Our open jobs, job to vacancy, senior first; the first of them opens its shortlist unless
## another is open already.
func _vacancies() -> Dictionary:
	var said := {}
	for v in GameState.staff_vacancies:
		said[str(v["job"])] = v
	var open := {}
	for job in Coaches.JOBS:
		if said.has(job):
			open[job] = said[job]
	if not open.has(_open_job):
		_open_job = "" if open.is_empty() else str(open.keys()[0])
	return open


## A phone's page: whose staff it is, the open jobs with one shortlist showing, then the seats
## that are held, sharing the height.
func _fill_rows(body: VBoxContainer, mine: bool, open: Dictionary) -> void:
	var first := mine and GameState.first_staff_open()
	var head := UiKit.vbox(UiKit.Space.TIGHT)
	head.add_child(_whose())
	if mine and not first:
		head.add_child(_context())
	body.add_child(head)
	if first:
		body.add_child(_first_staff_intro(open.size()))
	for job in open:
		body.add_child(_vacancy(job, open[job]) if job == _open_job else _closed_vacancy(job))
	for seat in _seats(mine, open):
		body.add_child(seat)


## A PC's page: whose staff it is, the tabs where there is more than one page, and the page
## that is open.
func _fill_page(body: VBoxContainer, mine: bool, open: Dictionary) -> void:
	var first := mine and GameState.first_staff_open()
	var pages := _pages(mine, open, first)
	var keys := pages.map(func(s): return str(s[0]))
	if not keys.has(_page):
		_page = "terms" if open.is_empty() and keys.has("terms") and not GameState.expiring_staff().is_empty() else str(keys[0])
	var top := UiKit.hbox(UiKit.Space.COLUMN)
	top.custom_minimum_size.y = 36
	# A tab for every open job is a line of its own where they don't all fit beside the title,
	# which a narrow window says shorter first.
	var left := _title_room(pages)
	var said := "Hire our first staff" if first else ""
	if first and UiKit.mark_w(said, UiKit.H2) > left:
		said = "First staff"
	top.add_child(_whose(said))
	var tabs := _tabs(pages) if pages.size() > 1 else null
	var apart := tabs != null and UiKit.mark_w(GameDB.club_name(_club) if said == "" else said, UiKit.H2) > left
	if tabs != null and not apart:
		top.add_child(tabs)
	if mine and not open.has(_page):
		top.add_child(_context())
	body.add_child(top)
	if apart:
		body.add_child(tabs)
	if open.has(_page):
		body.add_child(_shortlist_page(_page, open[_page], open.size() if first else 0))
	elif _page == "terms":
		body.add_child(_terms())
	else:
		var grid := _grid()
		body.add_child(grid)
		for seat in _seats(mine, open):
			grid.add_child(seat)


## The width a PC's page has for its title beside the tabs of `pages`. What isn't on screen yet
## can't say how wide it is, so the tabs' words are measured.
func _title_room(pages: Array) -> float:
	var left := UiKit.view_width(self) - 2.0 * UiKit.Space.PAD - UiKit.SCROLL_RAIL
	left -= 26.0 + UiKit.GAP + UiKit.Space.COLUMN + (2.0 * UiKit.Space.ROOM if UiKit.club_is_black(_club) else 0.0)
	for s in pages:
		left -= UiKit.mark_w(str(s[1]), UiKit.BODY) + 2.0 * UiKit.Space.ROOM + UiKit.Space.SLIM
	return left


## A PC's pages: each open job's shortlist, the eight seats and, after the season, the
## contracts: [[key, words, node name], ...].
func _pages(mine: bool, open: Dictionary, first: bool) -> Array:
	var out := []
	for job in open:
		out.append([job, str(Coaches.JOB_LABEL[job]) + ("" if first else " vacancy"), "Shortlist_" + str(job)])
	out.append(["staff", "Our staff", "OurStaff"])
	if mine and GameState.can_release_staff():
		out.append(["terms", "Contracts", "StaffTerms"])
	return out


## The tabs of a PC's pages.
func _tabs(pages: Array) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.SLIM)
	h.name = "StaffTabs"
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for s in pages:
		var t := UiKit.tab(str(s[1]), str(s[0]) == _page)
		t.name = str(s[2])
		t.custom_minimum_size.y = 36
		t.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		t.pressed.connect(_turn_to.bind(str(s[0])))
		h.add_child(t)
	return h


## Opens one of a PC's pages.
func _turn_to(page: String) -> void:
	_page = page
	_build()


## The seats in order: the six jobs, then the two beyond them. An open job is in them only on
## a PC, where its card is the way to its shortlist.
func _seats(mine: bool, open: Dictionary) -> Array:
	var out := []
	var staff := GameState.club_staff(_club)
	for job in Coaches.JOBS:
		if job == "SC" and mine:
			out.append(_you())
		elif open.has(job):
			if _wide:
				out.append(_vacant_seat(job))
		elif staff.has(job):
			out.append(_coach(job, staff[job], mine))
		else:
			out.append(_empty(job))
	for m in Council.members(GameState, _club):
		if Council.OFFICE_JOBS.has(str(m["job"])):
			out.append(_office(m, mine))
	return out


## The PC's cards, four to a row (the director's pick, 2026-11-26), sharing the window's height.
func _grid() -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "StaffGrid"
	grid.columns = 4
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiKit.GAP)
	grid.add_theme_constant_override("v_separation", UiKit.GAP)
	return grid


## Whose staff this is: the club's guernsey and name, or `instead` of its name.
func _whose(instead := "") -> HBoxContainer:
	var who := UiKit.hbox(UiKit.GAP)
	who.add_child(UiKit.club_marker(_club, 26.0))
	var head: Control = UiKit.club_title(GameDB.club_name(_club), UiKit.H2, _club, UiKit.BG) if instead == "" \
			else UiKit.lbl(instead, UiKit.H2, UiKit.TEXT, true)
	head.name = "StaffClub"
	head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if head is Label:
		(head as Label).autowrap_mode = TextServer.AUTOWRAP_OFF
	who.add_child(head)
	return who


## What the loyalty on our people's plates means: at the end of a PC's heading, under a phone's.
func _context() -> Label:
	var ctx := UiKit.fit_line(PackedStringArray(["Loyalty is out of 100. At %d or less, they leave after the season." % Council.WALK_LINE,
			"Loyalty at %d or less: they leave after the season." % Council.WALK_LINE,
			"Loyalty %d or less: they leave." % Council.WALK_LINE]), UiKit.SECONDARY, UiKit.TEXT)
	ctx.name = "StaffContext"
	ctx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if _wide:
		ctx.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return ctx


## The ways on from the page: every coach we could go after (at our club), and the other clubs.
func _links(mine: bool) -> Control:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "StaffLinks"
	if mine:
		var board := UiKit.btn("Coach board", UiKit.BODY)
		board.name = "CoachBoard"
		board.pressed.connect(func(): Router.go("coach_board"))
		h.add_child(board)
	# A narrow window's say it shorter, so the page's title keeps the middle between them.
	var narrow := _wide and UiKit.view_width(self) < 900.0 * UiKit.text_scale
	var others := UiKit.btn(("Other clubs" if narrow else "Another club's staff") if mine else "Our club", UiKit.BODY)
	others.name = "OtherClubs"
	others.pressed.connect(func():
		if mine:
			_pick_club()
		else:
			_show(GameState.my_club))
	h.add_child(others)
	for b: Button in h.get_children():
		var least := maxf(170.0, UiKit.mark_w(b.text, UiKit.BODY) + 2.0 * UiKit.Space.COLUMN)
		b.custom_minimum_size = Vector2(least if _wide and not narrow else 0.0, 44 if _wide else 48)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h


## Shows a club's staff.
func _show(code: String) -> void:
	_club = code
	_build()


## The other clubs over the page, each with its senior coach: a tap shows its staff.
func _pick_club() -> void:
	var box := UiKit.modal_box(self, 900.0 if _wide else 520.0, 0.0)
	_sheet = box["overlay"]
	_sheet.name = "StaffClubs"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Another club's staff"))
	v.add_child(Deal.club_choice("", 4 if _wide else 2, func(code):
			_close_sheet()
			_show(str(code)),
		func(code): return UiKit.person_line(GameDB.player_display_name(GameState.club_staff(str(code))["SC"]),
				UiKit.SECONDARY, UiKit.TEXT, false) if GameState.club_staff(str(code)).has("SC") else "No senior coach",
		"StaffClubPick"))
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "StaffClubsClose"
	close.pressed.connect(_close_sheet)
	UiParts.foot(box["footer"], null, [close], _wide)


## Shuts whatever sheet is over the page. True when one was open.
func _close_sheet() -> bool:
	if not is_instance_valid(_sheet):
		return false
	_sheet.queue_free()
	_sheet = null
	return true


## Opens a coach's profile.
func _open_profile(c: Dictionary) -> void:
	_sheet = CoachSheet.open(self, c)


# -- A seat -------------------------------------------------------------------------------

## The club's ink on a seat's face.
func _ink() -> Color:
	return UiKit.club_ink(_club, UiKit.PANEL_ALT)


## The clear space at the sides of a seat's words.
func _pad() -> int:
	return UiKit.Space.PAD if _wide and not _low else UiKit.Space.EASY


## A seat at the table: the job over who holds it, and what `has` says of him, any of
##   figure   his loyalty on its plate, at the right
##   word     that loyalty in a word, by his name
##   good_at  what he is best at, beside his job (a phone's row)
##   pushes   what he pushes for
##   why      the lines under it all: why he feels as he does, what we have promised him
##   spare    those of them a PC's card shows only where there is room, the first of them first
##   low      a card's foot: his grades, or what his seat looks after
##   spread   how much of the height left over that foot takes
## A row on a phone, a card on a PC.
func _face(job: String, who: String, has: Dictionary) -> Container:
	var role := UiKit.line(job, _fs, _ink(), true)
	role.name = "Role"
	var n := UiKit.person_line(who, UiKit.H2 if _wide and not _low else UiKit.NAME, UiKit.EMPH if who == "Vacant" else UiKit.TEXT)
	n.name = "Name"
	var words := UiKit.vbox(UiKit.Space.HAIR)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := UiKit.hbox(UiKit.GAP)
	head.add_child(words)
	if has.has("figure"):
		(has["figure"] as Control).size_flags_vertical = Control.SIZE_SHRINK_BEGIN if _wide else Control.SIZE_SHRINK_CENTER
		head.add_child(has["figure"])
	if not _wide:
		_row_words(words, role, n, has)
		var row := UiKit.vbox(UiKit.Space.TIGHT)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_child(head)
		for l in has.get("why", []):
			row.add_child(l)
		return row
	_card_words(words, role, n, has)
	var card := CardBody.new(UiKit.Space.TIGHT if _low else UiKit.Space.CLOSE)
	card.spare = has.get("spare", [])
	card.spread = float(has.get("spread", 0.0))
	card.add_child(head)
	if has.has("pushes"):
		card.add_child(has["pushes"])
	for l in has.get("why", []):
		card.add_child(l)
	if has.has("low"):
		card.foot = UiKit.vbox(int(card.gap))
		card.foot.add_child(Deal.hairline())
		card.foot.add_child(has["low"])
		card.add_child(card.foot)
	return card


## Lets the lines at a PC's card's foot share whatever height the foot is given.
static func _spread(lines: VBoxContainer) -> void:
	lines.size_flags_vertical = Control.SIZE_EXPAND_FILL
	for l: Control in lines.get_children():
		l.size_flags_vertical = Control.SIZE_EXPAND_FILL
		if l is Label:
			(l as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		for part: Control in l.get_children():
			part.size_flags_vertical = Control.SIZE_SHRINK_CENTER


## A card's words beside its plate: the job, the name, his loyalty in a word.
func _card_words(words: VBoxContainer, role: Control, who: Control, has: Dictionary) -> void:
	words.add_child(role)
	words.add_child(who)
	if has.has("word"):
		words.add_child(has["word"])


## A row's words beside its plate: the job with what he is best at in it, the name with his
## loyalty in a word at its end, then what he pushes for.
func _row_words(words: VBoxContainer, role: Label, who: Control, has: Dictionary) -> void:
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var top := HFlowContainer.new()
	top.add_theme_constant_override("h_separation", UiKit.GAP)
	top.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	top.add_child(role)
	if has.has("good_at"):
		# Down the page the grades line up, until large type needs the room.
		if UiKit.text_scale < 1.2:
			role.custom_minimum_size.x = UiKit.px(92)
		top.add_child(has["good_at"])
	words.add_child(top)
	var line := UiKit.hbox(UiKit.GAP)
	line.add_child(who)
	if has.has("word"):
		line.add_child(has["word"])
	words.add_child(line)
	if has.has("pushes"):
		words.add_child(has["pushes"])


## A seat nobody opens: `face` in the club's box, named `node`. `lit` for the one that is you.
func _still(node: String, face: Control, lit := false) -> PanelContainer:
	var p := PanelContainer.new()
	p.name = node
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var bg := UiKit.tinted("row", _ink())
	if lit:
		bg = UiKit.tinted("card" if _wide else "story", UiKit.team_wash())
	var sb := UiKit.card_box(_ink(), _pad(), bg)
	sb.content_margin_top = _high()
	sb.content_margin_bottom = _high()
	p.add_theme_stylebox_override("panel", sb)
	p.add_child(face)
	return p


## The clear space over and under a seat's words.
func _high() -> int:
	if not _wide:
		return UiKit.Space.TIGHT
	if _slim:
		return UiKit.Space.CLOSE
	return UiKit.GAP if _low else UiKit.Space.ROOM


## A seat the whole of which is a button: `face` on it, named `node`, `tap` when it is pressed.
func _open_seat(node: String, face: Control, tap: Callable) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = node
	b.least = 44.0
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	b.row.add_child(face)
	b.dress(_ink(), UiKit.AUTO_COLOUR, _pad())
	b.inset(_pad() + 4, _pad(), _high())
	NewsFront._ignore_mouse(b.row)
	b.pressed.connect(tap)
	UiKit.feel(b, "soft")
	return b


## A coach's seat: the whole of it opens his profile. After the season a phone's row has what
## can be done about him under it.
func _coach(job: String, c: Dictionary, mine: bool) -> Control:
	var has := _standing(job, _member(str(c.get("cid", ""))), mine)
	var why: Array = has["why"]
	var word := _word_line(c)
	# What a PC's card always says is our word to him, or else his first reason; the others and
	# the facts of his job stand under it where there is room (his profile has them all).
	var spare := why.slice(0 if word != null else 1)
	if word != null:
		why.append(word)
	if _wide:
		has["low"] = Parts.grades(c, job if str(c.get("status", "")) == "club" else "", _ink(), _fs, _between(), not _slim)
		(has["low"] as Control).name = "Grades_" + job
		has["spare"] = spare
		var ends_on := CoachBoard.contract_line(c)
		if ends_on != "":
			why.append(UiKit.lbl(ends_on, _fs, UiKit.TEXT))
			if _low:
				spare.append(why.back())
		for fact in [["Specialty", Parts.specialty(c)], ["Wage", Parts.wage(c)]]:
			if str(fact[1]) != "":
				why.append(UiParts.fact_line([fact], _fs))
				spare.append(why.back())
	else:
		has["good_at"] = _headline(c)
	var face := _face(str(Coaches.JOB_LABEL[job]), GameDB.player_display_name(c), has)
	var b := _open_seat("StaffRow_" + job, face, _open_profile.bind(c))
	if _wide or not (mine and GameState.can_release_staff()):
		return b
	var ends := GameState.expiring_staff().has(c)
	if ends:
		face.add_child(Deal.hairline())
		face.add_child(_term(job, c))
		NewsFront._ignore_mouse(face)
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, _pad())
	b.inset(_pad(), _pad(), UiKit.Space.CLOSE)
	var card := PanelContainer.new()
	card.name = "StaffSeat_" + job
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# Plain: the club's wash is the colour of the buttons on it.
	card.add_theme_stylebox_override("panel", UiKit.card_box(Color.TRANSPARENT, 0))
	var v := UiKit.vbox(0)
	card.add_child(v)
	v.add_child(b)
	var foot := MarginContainer.new()
	for side in ["left", "right", "bottom"]:
		foot.add_theme_constant_override("margin_" + side, _pad())
	foot.add_child(_settle(job, c, ends))
	v.add_child(foot)
	return card


## The room between two grades on a PC's card: more in a taller window, the same on every card,
## so the lines over them stand at one height across the page.
func _between() -> int:
	if _low:
		return UiKit.Space.THIN
	return UiKit.Space.CLOSE + int(maxf(0.0, UiKit.view_height(self) - 720.0) / 12.0)


## What he is best at in his job, drawn and said ("Strong teacher"): a phone's row has the one
## grade his job leans on, his profile the rest.
func _headline(c: Dictionary) -> Control:
	var h := UiKit.hbox(UiKit.Space.SNUG)
	var key := str(Coaches.JOB_SKILL.get(str(c.get("job", "")), "teach"))
	h.add_child(Parts.steps(float(Coaches.skill(c, key)), _ink(), Vector2(7, 8)))
	var l := UiKit.line(Coaches.headline(c), UiKit.SECONDARY, UiKit.TEXT)
	l.name = "Headline"
	h.add_child(l)
	return h


## Where a man at the table stands, for _face(): what he pushes for and, at our club, his
## loyalty and the reasons behind it now, the biggest first (another club's loyalties stay its
## own). A phone's row has one reason, a PC's card two; his profile has them all.
func _standing(job: String, m: Dictionary, mine: bool) -> Dictionary:
	if m.is_empty():
		return {"why": []}
	var has := {"pushes": Parts.pushes(job, str(m["agenda"]), _fs), "why": []}
	if not mine:
		return has
	var loyal := Council.loyalty(GameState, m)
	if _slim:
		has["word"] = _loyal_line(loyal)
		(has["word"] as Control).name = "Loyalty_" + job
	else:
		has["figure"] = Parts.loyalty_plate(loyal, 50 if _low else 58)
		(has["figure"] as Control).name = "Loyalty_" + job
		has["word"] = Parts.loyalty_word(loyal, _fs)
	for mark in Opinion.breakdown(GameState.relations, str(m["key"])).slice(0, 2 if _wide else 1):
		var why := UiKit.lbl("%s, %+d" % [str(mark["why"]), int(mark["points"])] if _low else Opinion.mark_text(mark),
				_fs, UiKit.TEXT)
		why.name = "LoyaltyWhy_" + job
		(has["why"] as Array).append(why)
	return has


## His loyalty where its plate has no room beside his name: the same figure, word and blocks, he
## leaves down to the first of them.
func _loyal_line(loyal: int) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.THIN)
	var said := HFlowContainer.new()
	said.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	said.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	said.add_child(UiKit.line("Loyalty", _fs, UiKit.TEXT))
	said.add_child(UiKit.line(str(loyal), _fs, UiKit.TEXT, true))
	said.add_child(Parts.loyalty_word(loyal, _fs))
	v.add_child(said)
	v.add_child(Parts.loyalty_steps(loyal))
	return v


## What you have promised a coach, or the promises you broke and what they cost our offers:
## [the words, the start of the line's name, its ink], [] for neither.
static func our_word(c: Dictionary) -> Array:
	if CoachMarket.holds_promise(c, GameState.my_club):
		return ["Promised senior assistant by %d" % int(c["promise"]["by"]), "Promise_", UiKit.EMPH]
	var broken := CoachMarket.broken_by(c, GameState.my_club)
	if broken == 0:
		return []
	return ["You broke %s to him. Our offers are %d%% less likely to land" % [
			"a promise" if broken == 1 else "%d promises" % broken, int(round(CoachMarket.BROKEN_TRUST * 100.0 * broken))],
			"Broken_", UiKit.BAD]


## Our word to a coach as a line; null with none given or broken.
func _word_line(c: Dictionary) -> Control:
	var said := our_word(c)
	if said.is_empty():
		return null
	var l := UiKit.lbl(str(said[0]), _fs, said[2], not _low)
	l.name = str(said[1]) + str(c.get("job", ""))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _low:
		return l
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.add_child(Deal.icon("promise", 16, said[2]))
	h.add_child(l)
	return h


## You: the senior coach's calls are yours, so your standing with the club stands where a
## coach's loyalty and grades do.
func _you() -> Control:
	var respect := Promises.respect(GameState)
	var authority := Promises.authority(GameState)
	var calls := UiKit.lbl("Selection, tactics and training are your calls.", _fs, UiKit.TEXT)
	calls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not _wide:
		var both := UiKit.hbox(UiKit.Space.CLOSE)
		both.name = "YourStanding"
		both.add_child(Parts.level_plate(respect, "Respect", -1, UiKit.AUTO_COLOUR, 60))
		both.add_child(Parts.level_plate(authority, "Authority", -1, UiKit.AUTO_COLOUR, 60))
		return _still("StaffRow_SC", _face("Senior coach", "You", {"figure": both, "pushes": calls}), true)
	var stand := UiKit.vbox(UiKit.Space.TIGHT if _slim else (UiKit.Space.CLOSE if _low else UiKit.Space.PAD))
	stand.name = "YourStanding"
	if _slim:
		# No room for a plate beside its words: a bar each, and under both what builds them.
		for pair in [["Respect", respect], ["Authority", authority]]:
			var bar := UiParts.bar_row(str(pair[0]), str(pair[1]), float(pair[1]) / 100.0, UiKit.TEXT, 56.0, _fs)
			bar.custom_minimum_size.y = 0
			stand.add_child(bar)
		stand.add_child(UiKit.lbl("Keeping your word builds Respect. Hard calls build Authority.", _fs, UiKit.TEXT))
		return _still("StaffRow_SC", _face("Senior coach", "You", {"pushes": calls, "low": stand}), true)
	for pair in [[respect, "Respect", "Keeping your word builds Respect."], [authority, "Authority", "Hard calls build Authority."]]:
		var h := UiKit.hbox(UiKit.GAP if _low else UiKit.Space.PAD)
		h.add_child(Parts.level_plate(int(pair[0]), str(pair[1]), -1, UiKit.AUTO_COLOUR, 60))
		var how := UiKit.lbl(str(pair[2]), _fs, UiKit.TEXT)
		how.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		how.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(how)
		stand.add_child(h)
	_spread(stand)
	return _still("StaffRow_SC", _face("Senior coach", "You", {"pushes": calls, "low": stand, "spread": 0.7}), true)


## The list manager or the head of high performance: his seat, what he pushes for and, at our
## club, where his loyalty stands. A PC's card says what the seat looks after.
func _office(m: Dictionary, mine: bool) -> Control:
	var job := str(m["job"])
	var has := _standing(job, m, mine)
	has["spare"] = (has["why"] as Array).slice(1)
	if _wide and OFFICE_ABOUT.has(job):
		var about := UiKit.vbox(UiKit.Space.THIN if _low else UiKit.GAP)
		about.name = "About_" + job
		about.add_child(UiKit.line(str(OFFICE_ABOUT[job][0]), _fs, UiKit.TEXT, true))
		for r in OFFICE_ABOUT[job][1]:
			var h := UiKit.hbox(UiKit.Space.CLOSE)
			h.add_child(Deal.icon(str(r[0]), 16 if _low else 18, _ink()))
			h.add_child(UiKit.line(str(r[1]), _fs, UiKit.TEXT))
			about.add_child(h)
		has["low"] = about
		has["spread"] = 0.5 if _low else 0.8
		_spread(about)
	return _still("StaffRow_" + job, _face(str(Council.OFFICE_LABEL[job]), str(m["name"]), has))


## A job nobody holds (an expansion club before it has hired).
func _empty(job: String) -> Control:
	return _still("StaffRow_" + job, _face(str(Coaches.JOB_LABEL[job]), "Vacant", {}))


## An open job of ours among a PC's cards: the whole of it opens its shortlist.
func _vacant_seat(job: String) -> Control:
	return _open_seat("VacantSeat_" + job, _face(str(Coaches.JOB_LABEL[job]), "Vacant",
			{"pushes": UiKit.line("See the shortlist", _fs, UiKit.TEXT, true)}), _turn_to.bind(job))


## The council member in a seat at this club, by id.
func _member(id: String) -> Dictionary:
	for x in Council.members(GameState, _club):
		if str(x["id"]) == id:
			return x
	return {}


# -- After the season ---------------------------------------------------------------------

## A PC's page of contracts: every coach of ours on a line, the ones whose term is up with what
## they want to stay, and the keys that settle it.
func _terms() -> VBoxContainer:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "StaffTermRows"
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var staff := GameState.club_staff(_club)
	for job in Coaches.JOBS:
		if job != "SC" and staff.has(job):
			v.add_child(_term_row(job, staff[job]))
	return v


## A coach's line on the page of contracts: who he is (it opens his profile), his loyalty, his
## contract, Release and, with his term up, Re-sign.
func _term_row(job: String, c: Dictionary) -> Control:
	var has := _standing(job, _member(str(c.get("cid", ""))), true)
	for l: Control in has["why"] + ([has["pushes"]] if has.has("pushes") else []):
		l.free()
	var ends := GameState.expiring_staff().has(c)
	var words := UiKit.vbox(UiKit.Space.HAIR)
	words.custom_minimum_size.x = 176 if _low else 230
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var role := UiKit.line(str(Coaches.JOB_LABEL[job]), _fs, _ink(), true)
	role.name = "Role"
	var who := UiKit.person_line(GameDB.player_display_name(c), UiKit.NAME if _low else UiKit.H2)
	who.name = "Name"
	words.add_child(role)
	words.add_child(who)
	if has.has("word"):
		words.add_child(has["word"])
	var what := UiKit.vbox(UiKit.Space.TIGHT)
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if ends:
		what.add_child(_term(job, c))
	elif CoachBoard.contract_line(c) != "":
		what.add_child(UiKit.lbl(CoachBoard.contract_line(c), _fs, UiKit.TEXT))
	var word := _word_line(c)
	if word != null:
		what.add_child(word)
	var line := UiKit.hbox(UiKit.Space.COLUMN)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(words)
	if has.has("figure"):
		line.add_child(has["figure"])
	line.add_child(what)
	var b := UiParts.RowButton.new()
	b.name = "StaffRow_" + job
	b.least = 60.0
	b.dress(_ink(), UiKit.AUTO_COLOUR, _pad())
	b.pressed.connect(_open_profile.bind(c))
	UiKit.feel(b, "soft")
	var keys := _settle(job, c, ends)
	keys.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(keys)
	var both := Parts.keyed(b, line, _pad() + 4, _pad(), UiKit.Space.CLOSE)
	both.name = "StaffSeat_" + job
	both.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return both


## A coach whose term is up: what he wants to stay, and what that costs.
func _term(job: String, c: Dictionary) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.add_child(Deal.icon("contract", 16, UiKit.EMPH))
	var term := UiKit.lbl("Contract ends. " + str(CoachMarket.assistant_stance(c, GameState.season_year)["text"]), _fs, UiKit.EMPH)
	term.name = "ContractEnds_" + job
	term.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(term)
	v.add_child(h)
	v.add_child(CoachOffer.ask(str(c["cid"]), job))
	return v


## Release, and Re-sign beside it for a coach whose term is up. On a PC the keys stand in
## columns, so Release is under Release on every line.
func _settle(job: String, c: Dictionary, ends: bool) -> Control:
	var cid := str(c["cid"])
	var h := UiKit.hbox(UiKit.GAP)
	var rel := UiKit.edged(UiKit.btn("Release", UiKit.BODY))
	rel.name = "Release_" + job
	rel.pressed.connect(func():
		GameState.release_staff(cid)
		_build())
	h.add_child(rel)
	if ends:
		var keep := UiKit.edged(UiKit.btn("Re-sign", UiKit.BODY))
		keep.name = "Resign_" + job
		keep.disabled = GameState.coach_short(cid, job) > 0
		keep.pressed.connect(func():
			GameState.resign_staff(cid)
			_build())
		h.add_child(keep)
	elif _wide:
		var gap := Control.new()
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(gap)
	for b in h.get_children():
		(b as Control).custom_minimum_size = Vector2(104 if _wide else 0, 40 if _wide else 44)
		if not _wide:
			(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return h


# -- Open jobs ----------------------------------------------------------------------------

## The first-staff step on a phone (a created club, director 2026-11-15): how many of the jobs
## are filled and what happens to one we leave.
func _first_staff_intro(n: int) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "FirstStaff"
	v.add_child(UiKit.heading("Hire our first staff", UiKit.SHEET_TITLE))
	v.add_child(_to_fill(n))
	if n == _our_jobs():
		v.add_child(UiKit.lbl("A new club: nobody on our staff yet.", UiKit.SECONDARY, UiKit.TEXT))
	v.add_child(UiKit.lbl("Any job still open at the first bounce gets the club's pick.", UiKit.SECONDARY, UiKit.TEXT))
	return v


## The jobs we hire for: every one but yours.
func _our_jobs() -> int:
	return Coaches.JOBS.size() - 1


## How many of the jobs are filled, drawn, and how many are left.
func _to_fill(n: int) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.ROOM)
	h.add_child(Deal.Steps.new(_our_jobs() - n, _our_jobs(), UiKit.label_ink(), Vector2(18, 10)))
	var l := UiKit.lbl("%s to fill before Round 1." % ("One job" if n == 1 else "%d jobs" % n), UiKit.BODY, UiKit.TEXT, true)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	return h


## An open job whose shortlist is closed, on a phone: the whole of it opens it.
func _closed_vacancy(job: String) -> Control:
	var v := UiKit.vbox(0)
	v.name = "Vacancy_" + job
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var see := UiKit.line("See the shortlist", UiKit.SECONDARY, UiKit.TEXT, true)
	var b := _open_seat("Shortlist_" + job, _face(str(Coaches.JOB_LABEL[job]), "Vacant", {"figure": see}), func():
		_open_job = job
		_build())
	b.least = 52.0
	b.row.add_child(UiKit.chevron())
	NewsFront._ignore_mouse(b.row)
	v.add_child(b)
	return v


## A shortlist, by name and not by the club's ranking: the order says nothing about which of
## them to take.
func _shortlist(job: String) -> Array:
	var list := GameState.staff_shortlist(job)
	list.sort_custom(func(a, b): return GameDB.player_display_name(a) < GameDB.player_display_name(b))
	return list


## Why the job is open, "" when nothing says.
func _reason(vac: Dictionary) -> String:
	return str(vac.get("reason", ""))


## An open job on a phone: why, a short list to choose from, or let the club pick (the same
## judgement the AI clubs use).
func _vacancy(job: String, vac: Dictionary) -> Control:
	var p := UiParts.ask_card("%s vacancy" % _job_title(job))
	p.name = "Vacancy_" + job
	var v := p.find_child("Words", true, false) as VBoxContainer
	v.add_child(UiKit.lbl(("%s " % _reason(vac) if _reason(vac) != "" else "") + "Each figure compares him with an average coach.",
			UiKit.SECONDARY, UiKit.TEXT))
	var list := _shortlist(job)
	for i in range(list.size()):
		v.add_child(_candidate(job, list[i], i))
	v.add_child(_auto_fill(job))
	if not GameState.can_auto_fill(job):
		v.add_child(_auto_short(job))
	return p


## An open job's page on a PC: why it is open (or, in the first-staff step with `left` jobs
## open, how far along that is), Auto-fill, and the shortlist side by side down the window.
func _shortlist_page(job: String, vac: Dictionary, left: int) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "Vacancy_" + job
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var top := UiKit.hbox(UiKit.Space.COLUMN)
	var words := UiKit.vbox(UiKit.Space.THIN)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var under := PackedStringArray()
	if left > 0:
		words.name = "FirstStaff"
		var h := _to_fill(left)
		if left == _our_jobs():
			(h.get_child(1) as Label).text += " A new club: nobody on our staff yet."
		words.add_child(h)
		under.append("Any job still open at the first bounce gets the club's pick.")
	elif _reason(vac) != "":
		words.add_child(UiKit.lbl(_reason(vac), UiKit.BODY, UiKit.TEXT, true))
	under.append("Each figure compares him with an average coach.")
	words.add_child(UiKit.lbl(" ".join(under), UiKit.SECONDARY, UiKit.TEXT))
	if not GameState.can_auto_fill(job):
		words.add_child(_auto_short(job))
	top.add_child(words)
	top.add_child(_auto_fill(job))
	v.add_child(top)
	var list := _shortlist(job)
	var men := GridContainer.new()
	men.columns = _across(list)
	men.add_theme_constant_override("h_separation", UiKit.GAP)
	men.add_theme_constant_override("v_separation", UiKit.GAP)
	men.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(men)
	var parts := _longest(list, job)
	for i in range(list.size()):
		men.add_child(_candidate(job, list[i], i, parts))
	return v


## How many of a shortlist stand side by side: all of them, or two at the largest text in a small window.
func _across(list: Array) -> int:
	return 2 if UiKit.text_scale > 1.2 and UiKit.view_width(self) < 900.0 else maxi(1, list.size())


## How tall the parts the cards of a PC's shortlist share are at their longest: where he is, what
## he gains us and what he costs us. With them every card gives each part the same height, so
## the four can be read across as well as down.
func _longest(list: Array, job: String) -> Vector3:
	var room := (UiKit.view_width(self) - 2.0 * UiKit.Space.PAD - UiKit.GAP * (_across(list) - 1.0)) / _across(list) - 2.0 * UiKit.GAP
	var out := Vector3.ZERO
	for c in list:
		var said := CoachEffects.hire_lines(c, job, GameState.season_year)
		out = out.max(Vector3(_tall(Coaches.whereabouts(c), UiKit.SECONDARY, room), _side_tall(said["gain"], room), _side_tall(said["cost"], room)))
	return out


## How tall one side of a candidate's card is, `room` wide: its heading and its lines.
func _side_tall(lines: Array, room: float) -> float:
	var tall := float(UiKit.px(UiKit.SECONDARY))
	for l in lines:
		tall += UiKit.Space.THIN + maxf(UiKit.px(UiParts.STAKE_ICON), _tall(str(l), _card_fs(), room - UiKit.px(UiParts.STAKE_ICON) - UiKit.Space.CLOSE))
	return tall


## How tall these words are, wrapped `room` wide.
static func _tall(words: String, fs: int, room: float) -> float:
	var one := UiKit.BOLD.get_height(UiKit.px(fs))
	var lines := roundf(UiKit.BOLD.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, room, UiKit.px(fs)).y / one)
	return lines * (one + UiKit.LINE_AIR) - UiKit.LINE_AIR


## The type size of a candidate's lines: a full PC's card has the room for larger words, until
## the text itself is larger.
func _card_fs() -> int:
	return UiKit.BODY if _wide and not _low and UiKit.text_scale <= 1.0 else UiKit.SECONDARY


## The club picks for us; closed when it can pay nobody.
func _auto_fill(job: String) -> Button:
	var auto := UiKit.btn("Auto-fill: the club's pick", UiKit.BODY)
	auto.name = "AutoFill_" + job
	auto.custom_minimum_size = Vector2(236 if _wide else 0, 36 if _wide else 44)
	auto.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	auto.disabled = not GameState.can_auto_fill(job)
	auto.pressed.connect(func():
		GameState.auto_fill_staff(job)
		_build())
	return auto


## Why Auto-fill is closed, and what opens it.
func _auto_short(job: String) -> Label:
	var none := UiKit.lbl("Nobody we can pay. %s" % CoachOffer.short_rule(), UiKit.SECONDARY, UiKit.EMPH, true)
	none.name = "AutoFillShort_" + job
	return none


## A shortlisted coach: his name (opens his profile), where he is and his record, what he
## gains and costs us in the job, what he asks, and Appoint. A PC's card says what he knows
## best, larger type aside, and a full window's has his grades, so the four can be read against
## each other without opening each; `parts` is what _longest() says of them.
func _candidate(job: String, c: Dictionary, i: int, parts := Vector3.ZERO) -> Control:
	var cid := str(c["cid"])
	var fs := _card_fs()
	var who := Parts.name_button(c, _open_profile.bind(c), UiKit.H2 if fs == UiKit.BODY else UiKit.NAME)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pick := UiKit.edged(UiKit.btn("Appoint", UiKit.BODY))
	pick.name = "Appoint_%s_%d" % [job, i]
	pick.custom_minimum_size = Vector2(96, 36 if _low else 44)
	pick.disabled = GameState.coach_short(cid, job) > 0
	pick.pressed.connect(func():
		GameState.appoint_staff(job, cid)
		_build())
	var facts := UiKit.vbox(UiKit.Space.HAIR)
	var where := Parts.where(c, UiKit.PANEL_ALT)
	where.custom_minimum_size.y = parts.x
	facts.add_child(where)
	facts.add_child(Deal.Facts.new([Coaches.rep_word(c), Coaches.experience_word(c, job)], UiKit.SECONDARY, UiKit.TEXT))
	var box: PanelContainer
	if _wide:
		# The largest text needs every unit of the height.
		var tight := _low or UiKit.text_scale > 1.2
		who.custom_minimum_size.y = 30 if tight else 40
		var plain := UiKit.text_scale <= 1.0
		if plain:
			facts.add_child(UiParts.fact_line([["Specialty", Parts.specialty(c)]]))
		var does := Parts.hire(c, job, i, false, fs)
		does.size_flags_vertical = Control.SIZE_EXPAND_FILL
		for side in [["Gain", parts.y], ["Cost", parts.z]]:
			var col := does.get_node(str(side[0])) as Control
			col.size_flags_vertical = Control.SIZE_EXPAND_FILL
			col.size_flags_stretch_ratio = maxf(1.0, float(side[1])) / 100.0
		var what := [facts, does, CoachOffer.ask(cid, job, fs), pick]
		if not _low:
			# A rule over each part, at the same height on every card. Larger type has the grades'
			# two only, and the room for its words.
			what = [facts, Deal.hairline(), Parts.grades(c, job, UiKit.label_ink(), UiKit.BODY, UiKit.Space.TIGHT if tight else UiKit.Space.CLOSE),
					Deal.hairline(), does]
			if plain:
				does.add_child(Deal.hairline())
				does.move_child(does.get_child(-1), 1)
				what.append(Deal.hairline())
			what.append_array([CoachOffer.ask(cid, job, fs), pick])
		# His name opens his profile and is no answer, so it keeps the card's own edge.
		var head := UiKit.hbox(0)
		head.add_child(who)
		box = UiParts.answer_box(head, what)
		if tight:
			(box.get_child(0) as VBoxContainer).add_theme_constant_override("separation", UiKit.Space.TIGHT if _low else UiKit.Space.CLOSE)
	else:
		var head := UiKit.hbox(UiKit.GAP)
		# A long name in the largest text goes on to a second line beside Appoint.
		if UiKit.text_scale > 1.2:
			who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		head.add_child(who)
		head.add_child(pick)
		box = UiParts.answer_box(head, [facts, Parts.hire(c, job, i, true), CoachOffer.ask(cid, job)])
	box.name = "Candidate_%s_%d" % [job, i]
	return box


## The job's title ("coach" added except for the senior coach and senior assistant).
func _job_title(job: String) -> String:
	var label := str(Coaches.JOB_LABEL[job])
	return label if job == "SC" or job == "SA" else label + " coach"


## Router back hook: close a sheet first, then return to your own staff, then leave.
func handle_back() -> bool:
	if FirstVisitIntro.close_open(self) or _close_sheet():
		return true
	if _club != GameState.my_club:
		_show(GameState.my_club)
		return true
	return false
