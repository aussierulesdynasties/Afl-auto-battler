extends Control
## The off-season between the Grand Final and the national draft: contracts,
## free agency, trades and the club's annual department allocation.

## The money bars, the offer gauge and the player cards.
const Deal := preload("res://scripts/ui/DealParts.gd")

## The names that get club ink in paragraphs, built when first needed.
var _name_index := {}
## The page's column.
var _root: VBoxContainer
## The open tab.
var _tab := "contracts"
## The last action's notice or refusal, shown in the heading.
var _notice := ""
## A notice that gives a reason (a free agent who turned you down or chose a
## rival, P-18) reads as text, not a success, with the rival's name in its ink.
var _notice_club := ""
## The reason notice that _notice_club belongs to.
var _notice_club_text := ""   # the reason notice it belongs to: any other notice stays as it was
## The club the trade is with.
var _trade_club := ""
## Your player and pick ids in the trade.
var _mine: Array = []     # your player and pick ids in the trade
## Their player and pick ids in the trade.
var _theirs: Array = []   # theirs
## The side the trade builder adds from.
var _trade_side := "theirs"   # which list the builder shows to add from
## True while the trade's club list is open.
var _choosing_club := false   # the club sheet is open
## The offer the cached counter was worked out for.
var _counter_key := ""
## The cached counter offer.
var _counter := {}
## The tab's scroll.
var _scroll_box: ScrollContainer
## Our list on a PC runs past its window, so the page has its scroll bar.
var _list_long := false
## Every list on the page that goes up and down, by name: one a tab, three on a PC's trade desk.
var _pages := {}
## The lists the next build starts from the top.
var _to_top: Array = []
## Each tab's scroll place, kept across rebuilds.
var _scroll_positions := {}
## The draft gate's Delist: open Contracts scrolled to "Out of contract" (once).
var _land_on_expiring := false
## A PC's Contracts: the man whose card shows beside the list.
var _pick_id := ""
## The height under the tabs as last laid out (0 until then): a PC's Contracts
## and Our list fill it rather than scroll.
var _room := 0.0
## The height the page on screen was drawn for, 0 where it isn't drawn to its window.
var _room_used := 0.0
## True while a look at the room the page really has is on its way.
var _measuring := false
## True when Contracts on a PC has more men to decide on than its window holds.
var _decide_long := false
## The release confirm while it is open.
var _release_overlay: Control
## The contract talks sheet while it is open, and its parts (UiKit.modal_box).
var _talk_overlay: Control
var _talk_box := {}
## The salary cap, whole list, offers or requests sheet while it is open.
var _info_overlay: Control
## The sheet of offers or requests while it is open: "what" it shows, its "box"
## (UiKit.modal_box) and what our last answer in it came to ("said").
var _waiting := {}
## A full PC: which of the two stands under the deal, "offers" or "requests".
var _waiting_side := "offers"
## The player of a group we're thinking of going after (Raids).
var _raid_id := ""
## The player in contract talks.
var _talk_id := ""
## True when the talks are with a free agent.
var _talk_fa := false   # talking to a free agent rather than your own player
## The salary on offer in the talks.
var _offer_salary := 0
## The years on offer in the talks.
var _offer_years := 0
## How the deal is paid: CapRules.SHAPES.
var _offer_shape := "even"
## What we would promise him with it (RecruitPromises.KINDS), "" for nothing.
var _offer_promise := ""
## The player's last reply in the talks.
var _talk_reply := ""
## The free agent list's sort key.
var _fa_sort := "value"
## True when the free agent list sorts high to low.
var _fa_sort_desc := true
## The player you asked around about.
var _asked_id := ""       # the player you asked around about (P-50)
## Every rival's answer to asking around.
var _asked: Array = []    # every rival's answer, GameState.ask_around
## A rival's price for one of their players.
var _price := {}          # their price for one of their players: {"club", "id", "line"}, GameState.ask_price
## Where a phone's trade page says what they think of the deal, under it.
var _desk_words: VBoxContainer = null


## Opens the off-season, takes a tab the draft gate sent, builds the page over the club backdrop
## and rebuilds on a resize.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if GameState.season == null:
		Router.replace("main")
		return
	GameState.open_offseason()
	# The draft's list gate sends the coach to the tab he chose (Delist or Trade).
	if DraftSpotsSheet.route_tab != "":
		_tab = DraftSpotsSheet.route_tab
		DraftSpotsSheet.route_tab = ""
		# Delist lands on the players he can delist, not on the Retiring cards.
		_land_on_expiring = _tab == "contracts"
	# Your club's colour behind the page, as on the hub and match day
	# (director, 2026-10-10: every screen in the gameday style).
	add_child(ClubBackdrop.new().setup(GameState.my_club))
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.GAP)
	margin.add_child(_root)
	for code in GameDB.active_clubs(GameState.season_year):
		if code != GameState.my_club:
			_trade_club = code
			break
	get_viewport().size_changed.connect(func():
		if is_inside_tree() and not UiKit.keyboard_resize(self):
			_build())
	_build()
	FirstVisitIntro.show_if_due.call_deferred(self, "offseason")


## Builds the page: the title, the tabs with our salary cap beside or under them, what just
## happened with its Undo, and the open tab.
func _build() -> void:
	_name_index = {}
	for key in _pages:
		if is_instance_valid(_pages[key]) and not _to_top.has(key):
			_scroll_positions[key] = UiKit.scroll_place(_pages[key])
		elif _to_top.has(key):
			_scroll_positions[key] = 0
	_pages = {}
	_to_top = []
	_room_used = 0.0
	UiKit.clear(_root)
	var wide := _wide()
	# The whole list is a tab of its own on a PC, and a sheet from Contracts on a phone.
	if _tab == "list" and not wide:
		_tab = "contracts"
	var bar := UiKit.top_bar("Off-season", true, PhoneKit.entry())
	_root.add_child(bar)
	if wide:
		_news_in_bar(bar)
		var band := UiKit.hbox(UiKit.Space.GUTTER)
		_root.add_child(band)
		band.add_child(_tabs(true))
		band.add_child(_cap_strip(true))
	else:
		_root.add_child(_tabs(false))
		_root.add_child(_cap_strip(false))
		_news_card()
	# Your challenge's rule, said where it bites: who you may bring in.
	if Challenge.kind(GameState) in ["youth", "rebuild"]:
		var rule := _para(Challenge.stated_line(GameState), UiKit.SECONDARY, UiKit.EMPH)
		rule.name = "ChallengeRule"
		_root.add_child(UiParts.point(rule))
	if not GameState.offseason_open():
		_root.add_child(UiParts.point(_para("The off-season is closed. Trades and contracts open when the season ends. They close when the national draft starts.",
				UiKit.SECONDARY, UiKit.TEXT), UiKit.MUTED))
	if _asked_id != "" and not is_instance_valid(_info_overlay):
		_show_asked.call_deferred()
	_feud_row()
	_feud_news.call_deferred()
	if _tab == "trade" and not _choosing_club:
		_star_news.call_deferred()
	if wide and _tab == "trade" and not _choosing_club:
		_trade_pc()
		_fill_waiting()
		return
	var body := UiKit.vbox(UiKit.Space.CLOSE)
	_scroll_box = UiKit.scroll(body)
	# Choosing a club is a page of its own: it opens at its top, whatever place the lists keep.
	var page := "clubs" if _tab == "trade" and _choosing_club else _tab
	_pages[page] = _scroll_box
	_root.add_child(_scroll_box)
	match _tab:
		"contracts":
			if wide:
				_contracts_pc(body)
			else:
				_contracts(body)
		"list":
			_whole_list(body)
		"agents":
			_agents(body)
		"trade":
			_trade(body)
			if not _choosing_club:
				_root.add_child(_trade_foot())
		"budget":
			_budget(body)
	UiKit.restore_scroll(_scroll_box, int(_scroll_positions.get(page, 0)))
	_fill_waiting()
	if wide and _tab in ["contracts", "list"]:
		# These pages fit their window. A scroll bar would take 10 px of width, rewrap the card's
		# words and grow the page past the window it fitted. One with more men than the window
		# holds has its bar.
		if not (_list_long if _tab == "list" else _decide_long):
			_scroll_box.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_fit_room(_scroll_box, _room_now())
	if _land_on_expiring and _tab == "contracts":
		_land_on_expiring = false
		# A PC opens Contracts on the first man out of contract already.
		if not wide:
			_scroll_to_expiring.call_deferred(_scroll_box, body)


## Two of ours can't stand each other and one has said "him or me" (Feuds): a row over every tab
## that opens his card, until it is answered.
func _feud_row() -> void:
	var card := Feuds.waiting(GameState)
	if card.is_empty():
		return
	var b := UiParts.link_row(str(card["title"]), "You have until trades close to answer", "", UiKit.label_ink())
	b.name = "FeudRow"
	UiParts.whole_title(b)
	b.pressed.connect(_open_feud)
	_root.add_child(b)


## His card, over the page. It can be left until trades close.
func _open_feud() -> void:
	if not FeudSheet.is_open(self):
		FeudSheet.open(self, not _wide(), func() -> void:
			_prune_trade()
			_build())


## The first time the off-season opens, the TV show about us comes first (Documentary), then his card,
## behind nothing else.
func _feud_news() -> void:
	if not is_inside_tree() or not GameState.event_sheets or is_instance_valid(_info_overlay) or FirstVisitIntro.is_open(self) \
			or OffseasonCardSheet.is_open(self) or DocumentarySheet.is_open(self):
		return
	if not Documentary.unseen(GameState).is_empty():
		DocumentarySheet.open(self, _build)
		return
	var card := Feuds.waiting(GameState)
	if not card.is_empty() and not bool(card.get("seen", false)):
		card["seen"] = true
		_open_feud()


## The tabs: across a phone, sized to their words on a PC, which has our whole list as one
## of them.
func _tabs(wide: bool) -> HBoxContainer:
	var tabs := UiKit.hbox(UiKit.Space.TIGHT)
	var shown := [["contracts", "Contracts"], ["agents", "Agents"], ["trade", "Trade"], ["budget", "Budget"]]
	if wide:
		shown.insert(1, ["list", "Our list"])
	for t in shown:
		var b := UiKit.tab(str(t[1]), _tab == str(t[0]))
		b.name = "Tab_" + str(t[0])
		if wide:
			b.size_flags_horizontal = Control.SIZE_FILL
			b.size_flags_vertical = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func():
			_tab = str(t[0])
			_notice = ""
			_notice_club = ""
			_notice_club_text = ""
			_choosing_club = false
			_build()
			if _tab == "trade":
				var tip := FirstVisitIntro.show_if_due(self, "trade")
				if tip != null:
					tip.tree_exited.connect(func() -> void: _star_news.call_deferred(), CONNECT_ONE_SHOT))
		tabs.add_child(b)
	return tabs


## Our salary cap on one strip: the room left (or how far over we are), what is signed
## against the limit and how many players, and the two drawn as a bar. A tap says what the
## cap is made of (_show_cap). In one line `beside` the tabs, or two on a phone.
func _cap_strip(beside: bool) -> Button:
	var room := GameState.cap_room()
	var pay := GameState.my_payroll()
	var cap := GameState.cap_for(GameState.my_club)
	var b := UiParts.RowButton.new()
	b.name = "CapStrip"
	b.tooltip_text = cap_room_words(room)
	b.dress(Color.TRANSPARENT, UiKit.PANEL, UiKit.Space.PAD)
	b.row.add_theme_constant_override("separation", UiKit.Space.PAD)
	var left := UiKit.hbox(UiKit.Space.CLOSE)
	left.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.row.add_child(left)
	var over := room < 0
	left.add_child(UiKit.figure(Contracts.money(absi(room)), UiKit.SCORE, UiKit.BAD if over else UiKit.TEXT))
	var word := UiKit.line(("over" if UiParts.one_column() else "over the cap") if over else "cap room", UiKit.BODY, UiKit.BAD if over else UiKit.TEXT, true)
	word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_child(word)
	var bar := Deal.MoneyBar.new([[pay, UiKit.label_ink()]], cap)
	var said := UiKit.vbox(0)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var of := [Contracts.money(pay), Contracts.money(cap)]
	var sum := UiKit.fit_line(["%s of the %s salary cap" % of, "%s of the %s cap" % of, "%s of %s" % of], UiKit.SECONDARY, UiKit.TEXT, true)
	sum.name = "CapSum"
	var men := UiKit.ellipsis("%d on our list" % GameState.my_list.size(), UiKit.SECONDARY, UiKit.MUTED)
	for l in [sum, men]:
		(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		said.add_child(l)
	if beside:
		# Large type and a narrow window take their room from the bar.
		bar.size_flags_stretch_ratio = 1.4 if UiKit.text_scale < 1.2 and UiKit.view_width(self) >= 900.0 else 0.7
		b.row.add_child(bar)
		# The largest text beside the tabs of a narrow window leaves no room for both figures: the
		# bar shows them and the tap says them.
		if UiKit.text_scale > 1.2 and UiKit.view_width(self) < 900.0:
			said.queue_free()
		else:
			b.row.add_child(said)
		b.row.add_child(UiKit.chevron())
	else:
		b.row.add_child(said)
		b.row.add_child(UiKit.chevron())
		b.under(bar)
	# A breach we have chosen: its odds stay in view, not behind the tap.
	var risk := _breach_line()
	if risk != "":
		b.under(UiKit.line(risk, UiKit.SECONDARY, UiKit.BAD, true))
	b.pressed.connect(_show_cap)
	UiKit.feel(b, "soft")
	return b


## "38% chance the AFL finds it at season's end" while we are over by our own choice, "" when
## we are not: the odds out of CapRules.book_line's own sentence.
func _breach_line() -> String:
	for part in CapRules.book_line(GameState).split(". ", false):
		if part.contains("chance the AFL finds it"):
			return part.substr(part.find(": ") + 2).trim_suffix(".")
	return ""


## What our salary cap is made of: spent against the limit, then what earlier seasons left us
## (banked room, a penalty), the minimum wage bill and the odds of a breach.
func _show_cap() -> void:
	var box := UiKit.modal_box(self, 460.0)
	_info_overlay = box["overlay"]
	_info_overlay.name = "CapSheet"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Our salary cap"))
	var room := GameState.cap_room()
	var row := UiKit.hbox(UiKit.Space.GUTTER)
	v.add_child(row)
	row.add_child(Deal.pay(Contracts.money(GameState.my_payroll()), "in wages", UiKit.TEXT, UiKit.SCORE))
	row.add_child(Deal.pay(Contracts.money(GameState.cap_for(GameState.my_club)), "salary cap", UiKit.TEXT, UiKit.SCORE))
	row.add_child(Deal.pay(Contracts.money(absi(room)), "over the cap" if room < 0 else "cap room", UiKit.BAD if room < 0 else UiKit.TEXT, UiKit.SCORE))
	v.add_child(Deal.MoneyBar.new([[GameState.my_payroll(), UiKit.label_ink()]], GameState.cap_for(GameState.my_club), 18.0))
	# A season that paid every player less (2020), then room carried over, a penalty, and the
	# odds of a breach we've chosen.
	var cut := Contracts.pay_cut_note(Contracts.money_year)
	if cut != "":
		var cut_l := _para(cut, UiKit.BODY, UiKit.TEXT)
		cut_l.name = "PayCutNote"
		v.add_child(UiParts.point(cut_l))
	var book := UiKit.vbox(UiKit.Space.CLOSE)
	book.name = "CapBook"
	for part in CapRules.book_line(GameState).split(". ", false):
		var bad: bool = part.contains("chance the AFL finds it") or part.contains("breach")
		book.add_child(UiParts.point(_para(part.trim_suffix(".") + ".", UiKit.BODY, UiKit.TEXT), UiKit.BAD if bad else UiKit.AUTO_COLOUR))
	if book.get_child_count() > 0:
		v.add_child(book)
	UiParts.foot(box["footer"], null, [_close_button()], _wide())


## A sheet's one button: it closes.
func _close_button() -> Button:
	var ok := UiKit.btn("Close", UiKit.NAME)
	ok.name = "CloseInfo"
	ok.pressed.connect(_close_info)
	return ok


## Closes the sheet over the page: our cap, our whole list, the offers or the requests.
func _close_info() -> void:
	if is_instance_valid(_info_overlay):
		_info_overlay.queue_free()
	_info_overlay = null
	_waiting = {}


## A PC: what you just did, and its Undo, stand in the title's row at the right, so a signing
## never pushes the page down.
func _news_in_bar(bar: HBoxContainer) -> void:
	if _notice == "" and GameState.recruit_undo_last().is_empty():
		return
	var w := clampf(UiKit.view_width(self) / 2.0 - 160.0, 240.0, 460.0)
	var news := UiKit.hbox(UiKit.Space.ROOM)
	news.name = "HeadNews"
	news.custom_minimum_size.x = w
	_news(news)
	bar.add_child(news)


## A phone: what you just did, and its Undo, on a strip of their own under the cap.
func _news_card() -> void:
	if _notice == "" and GameState.recruit_undo_last().is_empty():
		return
	var card := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.ROOM)
	card.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.label_ink(), UiKit.Space.ROOM))
	card.name = "HeadNews"
	_root.add_child(card)
	var row := UiKit.hbox(UiKit.Space.ROOM)
	card.add_child(row)
	_news(row)


## The last action's notice and the Undo beside it, into `row`.
func _news(row: HBoxContainer) -> void:
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(v)
	if _notice != "":
		var why := _notice_club_text != "" and _notice == _notice_club_text
		var said := _why_para(_notice, _notice_club, UiKit.SECONDARY, UiKit.TEXT) if why else _para(_notice, UiKit.SECONDARY, UiKit.TEXT)
		said.name = "OffseasonNotice"
		v.add_child(said)
	_undo_row(v, row)


## Scrolls the Contracts list so the "Out of contract" heading is at its top.
func _scroll_to_expiring(sc: ScrollContainer, body: Control) -> void:
	for i in range(2):
		await get_tree().process_frame
	if not is_instance_valid(sc) or not is_instance_valid(body):
		return
	var head := body.find_child("OutOfContractHead", true, false) as Control
	if head != null:
		sc.scroll_vertical = int(head.global_position.y - body.global_position.y)


## Your last delisting, free-agent signing or re-signing can be taken back
## until the national draft starts (row 119, P-09). One tap, no confirm: the
## undo puts everything back as it was, so it is its own safety net. Its words
## go under the notice, its button at the end of the row.
func _undo_row(words: VBoxContainer, row: HBoxContainer) -> void:
	var last := GameState.recruit_undo_last()
	if last.is_empty():
		return
	var name := str(last["name"])
	var did := ""
	match str(last["kind"]):
		"release":
			did = "We delisted %s." % name
		"sign":
			did = "%s signed with us." % name
		"resign":
			did = "%s re-signed." % name
	row.name = "UndoLast"
	# Right after the action its own notice names him; the row then only says
	# what Undo does, so the same news is not printed twice.
	var text := "Undo it any time before the national draft starts." if _notice.contains(name) \
			else did + " Undo it any time before the national draft starts."
	var said := _para(text, UiKit.SECONDARY, UiKit.MUTED if _notice.contains(name) else UiKit.TEXT)
	said.name = "UndoLastText"
	words.add_child(said)
	var b := UiKit.btn("Undo", UiKit.BODY)
	b.name = "UndoAction"
	b.custom_minimum_size = Vector2(0, _tap_h()) if _wide() else Vector2(76, 48)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func():
		var r := GameState.undo_recruit()
		_notice = str(r["reason"])
		_prune_trade()  # an undone signing takes him out of the trade being built
		_notice_club = ""
		_notice_club_text = ""
		_build())
	row.add_child(b)


## The Budget tab: our football department's money, the three departments with Lower and
## Raise, what each coach is paid, and what every club spends (DepartmentMoney).
func _budget(body: VBoxContainer) -> void:
	DepartmentMoney.fill(body, _wide(), _short_pc(), {"change": _change_budget, "open": _show_money})


## One of the budget's other pages over it: where our money comes from ("rules"), the
## board's ("pitch"), the coaches' wages ("coaches") or every club's ("clubs").
func _show_money(what: String) -> void:
	var short := _short_pc()
	var box := UiKit.modal_box(self, 860.0 if short and what == "clubs" else 480.0)
	_info_overlay = box["overlay"]
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	var buttons := [_close_button()]
	match what:
		"rules":
			v.name = "BudgetRules"
			v.add_child(UiKit.sheet_title("Football department %d" % GameState.money_year()))
			DepartmentMoney.rules(v)
		"pitch":
			v.name = "PitchPage"
			v.add_child(UiKit.sheet_title("Ask the board for %s" % ClubMoney.text(BoardPitch.ASK, GameState.money_year())))
			DepartmentMoney.pitch(v, _wide())
			buttons.append(DepartmentMoney.ask_button(func():
				_close_info()
				_ask_board()))
		"coaches":
			v.name = "BudgetCoaches"
			v.add_child(UiKit.sheet_title("Coach wages"))
			DepartmentMoney.coaches(v, short)
		"clubs":
			v.name = "BudgetClubs"
			v.add_child(UiKit.sheet_title("Every club"))
			DepartmentMoney.clubs(v, false, 2 if short else 1)
	UiParts.foot(box["footer"], null, buttons, _wide())


## Asks the board for more money; its answer shows on the tab.
func _ask_board() -> void:
	GameState.pitch_board()
	_notice = ""
	_build()


## Sets a department's level, keeps any refusal as the notice and rebuilds.
func _change_budget(area: String, level: int) -> void:
	var result := GameState.set_department_budget(area, level)
	_notice = "" if bool(result.get("ok", false)) else str(result.get("reason", ""))
	_build()


## The Contracts tab on a phone: this year's list problem, the players out of contract as
## cards with what they are on and what they want, what happens to one left unsigned, the
## retiring, and the way to our whole list.
func _contracts(body: VBoxContainer) -> void:
	# A retiring player is in Retiring below, not up for a contract.
	var expiring := Contracts.expiring(GameState.my_list).filter(func(q): return not GameState.retiring_now(q))
	if GameState.offseason_open():
		body.add_child(_list_brief(false))
	_compensation_lines(body)
	var head := UiKit.section_row("Out of contract", _players(expiring.size()))
	head.name = "OutOfContractHead"
	body.add_child(head)
	if expiring.is_empty():
		body.add_child(_para("Nobody is out of contract this year.", UiKit.BODY, UiKit.TEXT))
	for p in expiring:
		body.add_child(_contract_card(p))
	if GameState.offseason_open():
		body.add_child(_unsigned_rule())
	var retiring: Array = GameState.retiring_players()
	if not retiring.is_empty():
		body.add_child(UiKit.section_row("Retiring", _players(retiring.size())))
		for r in retiring:
			body.add_child(_retiring_card(r))
	var all := UiParts.link_row("Our whole list", "Every player's pay and what is left of his contract", str(GameState.my_list.size()))
	all.name = "OpenWholeList"
	all.pressed.connect(_show_list)
	body.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	body.add_child(all)


## "1 player", "7 players".
static func _players(n: int) -> String:
	return "1 player" if n == 1 else "%d players" % n


## This year's list problem in three lines (P-48): the brief, no advice. Down the page on a
## phone, side by side on a PC.
func _list_brief(beside: bool) -> Container:
	var brief: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if beside else UiKit.vbox(UiKit.Space.TIGHT)
	brief.name = "ListProblem"
	var lines := GameState.list_problem()
	for i in lines.size():
		var l := UiKit.lbl(str(lines[i]), UiKit.SECONDARY, UiKit.TEXT, i == 0)
		l.name = "ListProblem_%d" % i
		var one := UiParts.point(l)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.size_flags_stretch_ratio = maxf(1.0, float(str(lines[i]).length()) / 40.0)
		brief.add_child(one)
	return brief


## How tall that brief stands beside itself across `width`: its longest line decides, or the mark
## before each, which is taller than one line of words.
func _brief_h(width: float) -> float:
	var lines := GameState.list_problem()
	var shares := lines.map(func(l): return maxf(1.0, float(str(l).length()) / 40.0))
	var room := width - UiKit.Space.GUTTER * (lines.size() - 1)
	var fs := UiKit.px(UiKit.SECONDARY)
	var tall := UiKit.px(UiKit.BODY) * 1.3
	for i in lines.size():
		var font: Font = UiKit.BOLD if i == 0 else UiKit.FONT
		var w := room * float(shares[i]) / float(shares.reduce(func(a, b): return a + b)) - UiKit.Space.LOOSE
		var words := font.get_multiline_string_size(str(lines[i]), HORIZONTAL_ALIGNMENT_LEFT, w, fs).y
		tall = maxf(tall, words + get_theme_constant("line_spacing", "Label") * (roundf(words / font.get_height(fs)) - 1.0))
	return ceilf(tall)


## What a player is and how old: "Inside midfielder", "26 years old".
static func _identity(p: Dictionary) -> Array:
	return [Roles.label(p), "%d years old" % int(p.get("age", 0))]


## A man out of contract as a card: who he is, what he is on and what he wants, and his two
## actions; where his talks stand once they have started.
func _contract_card(p: Dictionary) -> PanelContainer:
	var card := Deal.man_card(p, GameState.my_club, _identity(p), str(int(p.get("potential", Rating.ovr(p)))))
	var v := card.get_node("Card") as VBoxContainer
	var row := UiKit.hbox(UiKit.Space.TIGHT)
	row.name = "Contract_" + str(p["id"])
	v.add_child(Deal.card_foot(_pay_pairs(p), row) if _contract_parts(p, row, v, 44) else row)
	return card


## What he is on now and what he wants, as two figures at size `fs`.
func _pay_pairs(p: Dictionary, fs := UiKit.H2) -> Array:
	var want := Contracts.wants(p, GameState.resign_off(GameState.my_club, p))
	return [Deal.pay(Contracts.money(int(p.get("salary", 0))), "On now", UiKit.TEXT, fs),
			Deal.pay(Contracts.money(int(want["salary"])), "Wants, %s" % _seasons(int(want["years"])), UiKit.TEXT, fs)]


## "1 season", "3 seasons".
static func _seasons(n: int) -> String:
	return "%d season%s" % [n, "" if n == 1 else "s"]


## A retiring player as a card. A healthy one can be asked once to go around again; his
## answer, and its reason, stays shown.
func _retiring_card(r: Dictionary) -> PanelContainer:
	var p: Dictionary = r["p"]
	var card := Deal.man_card(p, GameState.my_club, _identity(p) + [_games_line(p)])
	card.name = "Retiring_" + str(p["id"])
	_retiring_parts(r, card.get_node("Card") as VBoxContainer, 44)
	return card


## "18 games this year".
func _games_line(p: Dictionary) -> String:
	var g := GameState.season_games(str(p["id"]))
	return "%s this year" % ("1 game" if g == 1 else "%d games" % g)


## A retiring man's answer, or the way to ask him with what it gains and costs, into `v`.
func _retiring_parts(r: Dictionary, v: VBoxContainer, h: int) -> void:
	var p: Dictionary = r["p"]
	var talk: Dictionary = r["talk"]
	if not talk.is_empty():
		var said := _para(str(talk["reason"]), UiKit.BODY, UiKit.GOOD if bool(talk["stays"]) else UiKit.TEXT)
		said.name = "RetireAnswer"
		v.add_child(said)
	elif bool(r["can_ask"]):
		var ask := UiKit.edged(UiKit.btn("Ask him to go around again", UiKit.BODY))
		ask.name = "TalkRound"
		ask.custom_minimum_size = Vector2(0, h)
		ask.pressed.connect(func():
			GameState.talk_round(str(p["id"]))
			_build())
		v.add_child(ask)
		var gc := ListCosts.ask_lines(Retirement.no_reason(p, GameState.season_year, GameState.season_games(str(p["id"])),
				GameState.career_facts), ListStings.yes_chance(p))
		v.add_child(Deal.stakes([[gc[0], "AskGain"]], [[gc[1], "AskCost"]]))
	elif p.has("talked_round"):
		v.add_child(_para("He went around again once already. This time he's going.", UiKit.SECONDARY, UiKit.TEXT))


## The draft picks we get for players we lost in free agency.
func _compensation_lines(body: VBoxContainer) -> void:
	var clubs := GameDB.active_clubs(GameState.season_year).size()
	for c in GameState.compensation:
		if str(c["club"]) == GameState.my_club:
			var got := _para("We get a draft pick %s for losing %s to %s." % [
					Contracts.pick_words(int(c["after"]), clubs), str(c["name"]), GameDB.club_name(str(c["to"]))], UiKit.SECONDARY, UiKit.TEXT)
			got.name = "CompReceived"
			body.add_child(UiParts.point(got, UiKit.GOOD))
	if AflHelp.helped(GameState, GameState.season_year).has(GameState.my_club):
		var help := _para("The AFL gives us an extra pick at the end of round one.", UiKit.SECONDARY, UiKit.TEXT)
		help.name = "AflHelpPick"
		body.add_child(UiParts.point(help, UiKit.GOOD))


## What happens to a man left unsigned, a point for each kind of player. No free agency
## before 2012 (EraRules free_agency): he re-signs or is delisted (bug bash 4, L13).
func _unsigned_rule() -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "UnsignedRule"
	var how := ["Leave one of our best 23 unsigned and he tests free agency. Our offer stands at his asking price. Rivals can beat it.",
			"Other players re-sign for two seasons if the cap allows."]
	if not EraRules.on("free_agency", GameState.season_year):
		how = ["Leave a player unsigned and he re-signs for two seasons if the cap allows; if it doesn't, he is delisted.",
				"Free agency starts in 2012."]
	for line in how:
		v.add_child(UiParts.point(UiKit.lbl(str(line), UiKit.SECONDARY, UiKit.TEXT)))
	return v


## A man out of contract, on a phone's card or a PC's: what he said or the odds
## into `info`, his actions (`h` tall) into `row`. True while he is still to sign: his pay
## then stands beside the actions.
func _contract_parts(p: Dictionary, row: HBoxContainer, info: VBoxContainer, h: int) -> bool:
	if bool(p.get("resigned", false)):
		row.add_theme_constant_override("separation", UiKit.GAP)
		row.add_child(UiParts.Tick.new(true))
		var done := UiKit.lbl("Re-signed for %d more seasons at %s" % [int(p["contract_years"]) - 1,
				Contracts.money(int(p.get("salary", 0)))], UiKit.BODY, UiKit.GOOD, true)
		done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(done)
		return false
	var talks: Dictionary = p.get("talks", {})
	if bool(talks.get("walked", false)):
		var gone := "Talks broke down. He'll test free agency" if EraRules.on("free_agency") \
				else "Talks broke down. He'll be delisted"
		if talks.has("refused"):
			gone = Contracts.REFUSED_CARD % int(talks["refused"])
		var over := UiKit.lbl(gone, UiKit.BODY, UiKit.BAD, true)
		over.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(over)
		var proj := _para(str(GameState.projected_compensation(p)["reason"]), UiKit.SECONDARY, UiKit.TEXT)
		proj.name = "CompProjection"
		info.add_child(proj)
		return false
	if talks.has("counter"):
		info.add_child(UiKit.lbl("He'd sign for %s over %s." % [Contracts.money(int(talks["counter"])), _seasons(int(talks["years"]))],
				UiKit.BODY, UiKit.TEXT, true))
	# A phone's card holds his pay and both actions on one line.
	var fs := UiKit.BODY if _wide() else UiKit.CHOICE
	var odds := _refuse_odds(p)
	if odds != null:
		odds.name = "RefuseOdds"
		info.add_child(odds)
	# Talked round this off-season: he stays until the next one (the ask's cost).
	if ListStings.release_held(p, GameState.season_year + 1):
		var held := _para(ListCosts.HELD_LINE, UiKit.SECONDARY, UiKit.TEXT)
		held.name = "ReleaseHeld"
		info.add_child(held)
	else:
		# In red words with no face of its own, so the talks beside it are the plain way on.
		var rel := UiKit.text_action("Release", fs)
		for ink in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			rel.add_theme_color_override(ink, UiKit.BAD)
		rel.name = "Release"
		rel.custom_minimum_size = Vector2(0, h)
		rel.pressed.connect(_confirm_release.bind(p))
		row.add_child(rel)
	var talk := UiKit.btn("Talk contract", fs, _wide())
	if not _wide():
		UiKit.edged(talk)
	talk.name = "Negotiate"
	talk.custom_minimum_size = Vector2(0, h)
	talk.pressed.connect(_open_talks.bind(str(p["id"])))
	row.add_child(talk)
	return true


## Asks before releasing a player, with what the club remembers of him.
func _confirm_release(p: Dictionary) -> void:
	if is_instance_valid(_release_overlay):
		return
	var box := UiKit.modal_box(self, 440.0, 0.0)
	_release_overlay = box["overlay"]
	_release_overlay.name = "ReleaseConfirmation"
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Release %s?" % GameDB.player_display_name(p)))
	v.add_child(Deal.who(p, GameState.my_club, _identity(p), str(int(p.get("potential", Rating.ovr(p))))))
	# What the club remembers of him, once (P-37): the drop has a face. Read-only.
	var kept := Remembered.release_line(p, GameState.career_facts, GameState.my_club,
			GameState.with_us(p), GameState.LEARN_JOBS)
	if kept != "":
		var memory := _para(kept, UiKit.BODY, UiKit.TEXT)
		memory.name = "ReleaseRemembered"
		v.add_child(memory)
	v.add_child(_para("He leaves our list and becomes a free agent. We get no draft pick if he signs elsewhere."
			if EraRules.on("free_agency") else "He leaves our list, and any club may sign him.", UiKit.BODY, UiKit.TEXT))
	var gc := ListCosts.release_lines(p)
	var broken := RecruitPromises.part_words(GameState, p)
	v.add_child(Deal.stakes([[gc[0], "ReleaseGain"]], [[gc[1], "ReleaseCost"]] + ([] if broken == "" else [[broken, "ReleasePromise"]])))
	var release := UiKit.danger_btn("Release player", UiKit.BODY)
	release.name = "ConfirmRelease"
	release.pressed.connect(func():
		_close_release()
		_notice = str(GameState.release_player(str(p["id"]))["reason"])
		_prune_trade()
		_build())
	var cancel := UiKit.btn("Cancel", UiKit.BODY)
	cancel.name = "CancelRelease"
	cancel.pressed.connect(_close_release)
	UiParts.foot(box["footer"], null, [cancel, release], _wide())


## Closes the release confirm.
func _close_release() -> void:
	if is_instance_valid(_release_overlay):
		_release_overlay.queue_free()
	_release_overlay = null


## Android Back: closes the intro, the club list, an information sheet, the talks or the
## release confirm in turn.
func handle_back() -> bool:
	if FirstVisitIntro.close_open(self):
		return true
	if DocumentarySheet.back(self) or FeudSheet.back(self) or OffseasonCardSheet.back(self):
		return true
	if is_instance_valid(_info_overlay):
		_close_info()
		return true
	if _choosing_club and _tab == "trade":
		_choosing_club = false
		_build()
		return true
	if is_instance_valid(_talk_overlay):
		_close_talks()
		return true
	if not is_instance_valid(_release_overlay):
		return false
	_close_release()
	return true


## Contract talks: propose a salary and a term; he accepts, counters or, after
## too many failed offers, walks. Nothing is signed until he accepts.
func _open_talks(player_id: String, free_agent := false) -> void:
	_talk_fa = free_agent
	_talk_id = player_id
	var p := _talk_player()
	if p.is_empty():
		return
	var want := Contracts.wants(p, _talk_off())
	var talks: Dictionary = p.get("talks", {})
	_talk_reply = ""
	_offer_salary = int(talks.get("counter", want["salary"]))
	# Never carry the last player's term into these talks.
	_offer_years = 0
	_offer_shape = "even"
	_offer_promise = GameState.fa_my_promise(player_id) if free_agent else ""
	if free_agent:
		# Start from your standing offer, if you have one on the table.
		for row in GameState.fa_offers(player_id):
			if bool(row["mine"]):
				_offer_salary = int(row["salary"])
				_offer_years = int(row["years"])
				_offer_shape = str(row.get("shape", "even"))
	if not free_agent or _offer_years <= 0:
		_offer_years = int(talks.get("years", want["years"]))
	_show_talks()
	# Your own player's talks get the contract tutorial; a free agent's market
	# reads differently and explains itself on the sheet.
	if not free_agent:
		FirstVisitIntro.show_if_due(self, "contracts")


## What comes off his ask: his manager's share, and our list manager's for a player re-signing.
func _talk_off() -> float:
	var p := _talk_player()
	return PlayerManagers.off(GameState, GameState.my_club, p) if _talk_fa else GameState.resign_off(GameState.my_club, p)


## The player in the talks.
func _talk_player() -> Dictionary:
	return GameState.free_agent(_talk_id) if _talk_fa else GameState.list_player(_talk_id)


## The contract talks sheet: who he is and what he asks, our offer drawn against what he
## takes with everything it gains and costs, what it leaves of our cap, and the answers. A
## tap on it draws it again in place. On a PC he stands at the left with how far he bends, and
## our offer with what it leaves of our cap at the right.
func _show_talks() -> void:
	var p := _talk_player()
	var want := Contracts.wants(p, _talk_off())
	var talks: Dictionary = p.get("talks", {})
	var terms := GameState.free_agent_terms(_talk_id, _offer_promise) if _talk_fa else {}
	var wide := _wide()
	if is_instance_valid(_talk_overlay) and not _talk_overlay.is_queued_for_deletion():
		UiKit.clear(_talk_box["body"])
		UiKit.clear(_talk_box["footer"])
	else:
		_talk_box = UiKit.modal_box(self, TALKS_W if wide else 440.0)
		_talk_overlay = _talk_box["overlay"]
		_talk_overlay.name = "ContractTalks"
	var his: VBoxContainer = _talk_box["body"]
	var ours := his
	if wide:
		var split := UiKit.hbox(UiKit.Space.GUTTER)
		his.add_child(split)
		his = UiKit.vbox(UiKit.GAP)
		ours = UiKit.vbox(UiKit.GAP)
		for col in [his, ours]:
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			split.add_child(col)
	# For a free agent his terms include what his options add.
	var meet_salary := int(want["salary"]) + int(terms.get("premium", 0))
	_talk_him(his, p, meet_salary, int(want["years"]))
	# Under 50 he may refuse you whatever you offer (director 2026-11-08); a
	# player you let go is asked the same.
	if not _talk_fa or str(p.get("released_by", "")) == GameState.my_club:
		var odds := _refuse_odds(p)
		if odds != null:
			odds.name = "TalksRefuse"
			his.add_child(odds)
	if _talk_fa:
		_talk_offers(his, terms)
		if wide:
			_talk_market(his)
	var left := Contracts.MAX_OFFERS - int(talks.get("failed", 0))
	_talk_reply_card(ours, talks, left)
	_talk_terms(ours)
	if _talk_fa:
		_talk_promise(ours, p)
	# Your own player's current salary is already on the books; a free
	# agent's is not.
	var on_books := 0 if _talk_fa else int(p.get("salary", 0))
	var first := CapRules.first_wage(_offer_salary, _offer_years, _offer_shape)
	# Past the cap, the room held to fill the list counted (CapRules.over_after).
	var over := _over_with(first - on_books)
	var room_after := GameState.cap_room() + on_books - first
	var can_breach := over > 0 and over <= CapRules.most_over(GameState)
	if not _talk_fa:
		# How far he bends, with the sizes: his lowest, the price of a shorter deal and where
		# an offer insults him (Contracts.bend_line), under the offer drawn against them, or
		# under what he asks on a PC.
		var floor_price := Contracts.lowest(p, _offer_years, _talk_off()) - GameState.culture_resign_discount(GameState.my_club, p, _offer_years)
		ours.add_child(Deal.OfferGauge.new(Contracts.insult_line(floor_price), floor_price, int(want["salary"]), _offer_salary))
		(his if wide else ours).add_child(_bend_points(Contracts.bend_line(p, GameState.culture_effect(GameState.my_club, "resign_floor"), _talk_off())))
	var moves := _offer_stakes(p, int(want["salary"]), left, over if can_breach else 0)
	if not (moves[0] as Array).is_empty():
		ours.add_child(Deal.stakes(moves[0], moves[1]))
	var later := CapRules.later_line(GameState, GameState.my_club, p, _offer_salary, _offer_years, _offer_shape)
	# A short window at the largest text has no room for our cap under all that: his side has.
	var full := wide and not _talk_fa and _short_pc() and UiKit.text_scale > 1.2
	_talk_cap(his if full else ours, p, first, on_books, over, room_after)
	if _talk_fa:
		if not wide:
			_talk_market(ours)
		_market_note(ours)
	var blocked := bool(terms.get("refuse", false)) or (_talk_fa and not RookieList.senior_spot_free(GameState.my_list))
	var final := _talk_fa and GameState.fa_market_stage(_talk_id) == "final"
	# At a larger text size a phone's buttons say it on two lines.
	var gap := "\n" if not wide and UiKit.text_scale > 1.0 else " "
	var offer := UiKit.btn("%s %s%sfor %s%s" % ["Final offer:" if final else "Offer", Contracts.money(_offer_salary), gap, _seasons(_offer_years),
			", over the cap" if can_breach else ""], UiKit.BODY, true)
	offer.name = "MakeOffer"
	var no_room := over > 0 if CapRules.most_over(GameState) > 0 else room_after < 0
	offer.disabled = (no_room and not can_breach) or blocked or later != ""
	offer.pressed.connect(_make_offer.bind(_offer_salary, _offer_years, _offer_shape, can_breach, _offer_promise))
	var meet := UiKit.btn("Meet his terms:%s%s for %s" % [gap, Contracts.money(meet_salary), _seasons(int(want["years"]))], UiKit.BODY)
	meet.name = "MeetTerms"
	# The room held to fill the list counts here too, as the offer itself counts it.
	var meet_short := meet_salary - GameState.cap_room() - on_books
	if CapRules.most_over(GameState) > 0:
		meet_short = _over_with(meet_salary - on_books) - CapRules.chosen_over(GameState, GameState.my_club)
	# Our offer is his terms already: one button says it, not two.
	meet.visible = _offer_salary < meet_salary or Contracts.money(_offer_salary) != Contracts.money(meet_salary) or _offer_years != int(want["years"]) or _offer_shape != "even" or offer.disabled
	meet.disabled = meet_short > 0 or blocked or meet_salary < _floor_salary()
	meet.pressed.connect(_make_offer.bind(meet_salary, int(want["years"]), "even", false, _offer_promise))
	var stops := _no_deal(terms) if blocked else _too_dear(over, room_after, later, meet_short)
	_talk_foot(stops, meet, offer, wide)


## What stops us signing a free agent at all, a line each for the sheet's foot: no spot on
## our list, or his own reasons. [[words, node name], ...].
func _no_deal(terms: Dictionary) -> Array:
	var out := []
	var no_spot := RookieList.add_block(GameState.my_list, "senior")
	if no_spot == "senior":
		out.append(["Our senior list is full at %d. Release a player first." % RookieList.senior_spots(), "NoListSpot"])
	elif no_spot != "":
		out.append([RookieList.block_words(GameState.my_list, no_spot) + " Release a player first.", "NoListSpot"])
	if bool(terms.get("refuse", false)):
		for reason in terms.get("reasons", []):
			out.append([str(reason), "FreeAgentReason"])
	return out


## Why this offer, or his own terms, can't fit our cap: a line each for the sheet's foot.
func _too_dear(over: int, room_after: int, later: String, meet_short: int) -> Array:
	var out := []
	var most := CapRules.most_over(GameState)
	if later != "":
		out.append([later, "LaterOver"])
	elif most > 0 and over > most:
		out.append(["No club can go more than %s over." % Contracts.money(most), "MostOver"])
	elif most <= 0 and room_after < 0:
		out.append(["This offer ends us %s over the cap." % Contracts.money(-room_after), "MostOver"])
	if meet_short > 0:
		out.append(["His terms end us %s over the cap with our list filled." % Contracts.money(meet_short), "MeetShort"])
	return out


## The talks sheet's width on a PC: two columns.
const TALKS_W := 880.0


## The sheet's foot. What stops an offer (`stops`, [[words, node name], ...]) is said right
## over the buttons it greys, or beside them on a PC where one line of words has the room. A
## phone: our offer across it, then the way out and his own terms side by side; a PC has all
## three on one line.
func _talk_foot(stops: Array, meet: Button, offer: Button, wide: bool) -> void:
	var footer: VBoxContainer = _talk_box["footer"]
	var cancel := UiKit.btn("Cancel", UiKit.BODY)
	cancel.name = "CancelTalks"
	cancel.pressed.connect(_close_talks)
	var said: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.Space.THIN)
	for w in stops:
		var l := UiKit.lbl(str(w[0]), UiKit.BODY if stops.size() == 1 else UiKit.SECONDARY, UiKit.TEXT)
		l.name = str(w[1])
		var one := UiParts.point(l, UiKit.BAD)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		said.add_child(one)
	if wide:
		# One line of words stands beside the buttons; more of them, or larger ones, over the row.
		var over_row := said.get_child_count() > 1 or (said.get_child_count() == 1 and UiKit.text_scale > 1.0)
		if over_row:
			footer.add_child(said)
		UiParts.foot(footer, said if said.get_child_count() == 1 and not over_row else null, [cancel, meet, offer], true)
		if said.get_child_count() == 0:
			said.free()
		return
	if said.get_child_count() > 0:
		footer.add_child(said)
	else:
		said.free()
	offer.custom_minimum_size = Vector2(0, 48)
	offer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(offer)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	row.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	# On a phone too narrow for the two of them, the way out stands last.
	row.reverse_fill = true
	footer.add_child(row)
	for b in [cancel, meet]:
		(b as Button).custom_minimum_size = Vector2(0, 48)
		(b as Button).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(b)


## The least we can offer: a senior minimum, or what we have already put to a free agent,
## whose offer can't come down (row 227).
func _floor_salary() -> int:
	return maxi(Contracts.senior_min(), GameState.fa_my_offer(_talk_id) if _talk_fa else 0)


## Who the talks are with, in his club's colours, and what he asks: his price painted, his
## term, and how he stands on it. A full PC has room for the head of his page; a phone and a
## short window keep it to a card two lines tall.
func _talk_him(v: VBoxContainer, p: Dictionary, asks: int, years: int) -> void:
	var id := str(p["id"])
	var club := str(p.get("released_by", "")) if _talk_fa else GameState.my_club
	var pot := str(GameState.pot_view(p)["text"])
	var on_now := "On %s now" % Contracts.money(int(p.get("salary", 0)))
	if _wide() and not _short_pc():
		var head := UiParts.player_head(p, club, Roles.label(p), pot, [
				UiKit.line("%d years old" % int(p.get("age", 0)), UiKit.BODY, UiKit.TEXT), UiKit.line(on_now, UiKit.BODY, UiKit.TEXT)])
		head.find_child("ProfileName", true, false).name = "TalkPlayerName"
		v.add_child(NameLink.tappable(head, id))
	else:
		var known := GameDB.clubs.has(club)
		var ground := UiKit.tinted("card", UiKit.club_wash(club)) if known else UiKit.PANEL_ALT
		var card := PanelContainer.new()
		card.mouse_filter = Control.MOUSE_FILTER_PASS
		card.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.club_ink(club, ground) if known else UiKit.MUTED, UiKit.Space.ROOM, ground))
		card.add_child(Deal.who(p, club if known else "", _identity(p) + [on_now], pot, true, ground))
		card.find_child("PlayerName_" + id, true, false).name = "TalkPlayerName"
		v.add_child(card)
	var ask := HFlowContainer.new()
	ask.name = "TalkAsk"
	ask.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	ask.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	v.add_child(ask)
	var bits := [UiKit.line("He wants", UiKit.BODY, UiKit.TEXT), UiKit.figure(Contracts.money(asks), UiKit.SCORE),
			UiKit.line("a season for %s" % _seasons(years), UiKit.BODY, UiKit.TEXT, true)]
	for b in bits:
		(b as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ask.add_child(b)
	v.add_child(UiKit.lbl(Contracts.stance(p), UiKit.BODY, UiKit.TEXT))
	_talk_manager(v, p)


## His manager, for a player who has one: who it is and how he works, his opinion of us drawn as a
## bar, what he brings up and what these talks can move (PlayerManagers.talk).
func _talk_manager(v: VBoxContainer, p: Dictionary) -> void:
	var m := PlayerManagers.talk(GameState, p)
	if m.is_empty():
		return
	var side := int(m["side"])
	var ink: Color = UiKit.GOOD if side > 0 else (UiKit.BAD if side < 0 else UiKit.label_ink())
	var card := PanelContainer.new()
	card.name = "TalkManager"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", UiKit.card_box(ink, UiKit.Space.CLOSE))
	v.add_child(card)
	var box := UiKit.vbox(UiKit.Space.THIN)
	card.add_child(box)
	box.add_child(UiKit.lbl(str(m["who"]), UiKit.BODY, UiKit.TEXT, true))
	# Larger words leave the bar no room beside them: it stands under the line.
	var row := BoxContainer.new()
	row.vertical = UiKit.text_scale > 1.2
	row.add_theme_constant_override("separation", UiKit.Space.THIN if row.vertical else UiKit.GAP)
	box.add_child(row)
	row.add_child(UiKit.line("%s: %d out of 100" % [m["opinion_line"], int(m["opinion"])], UiKit.SECONDARY, UiKit.TEXT, true))
	row.add_child(UiKit.meter(float(int(m["opinion"])) / 100.0, ink, 8.0))
	box.add_child(UiKit.lbl(str(m["past"]), UiKit.SECONDARY, UiKit.TEXT))
	box.add_child(UiKit.lbl(str(m["style"]), UiKit.SECONDARY, UiKit.TEXT))
	box.add_child(UiKit.lbl(str(m["moves_title"]), UiKit.SECONDARY, UiKit.TEXT, true))
	for move in m["moves"]:
		var points := int(move[1])
		var line := UiKit.hbox(UiKit.GAP)
		var what := UiParts.point(UiKit.lbl(str(move[0]), UiKit.SECONDARY, UiKit.TEXT), UiKit.GOOD if points > 0 else UiKit.BAD)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(what)
		line.add_child(UiKit.line("%+d points" % points, UiKit.SECONDARY, UiKit.TEXT, true))
		box.add_child(line)


## His last word: what he answered to our offer, or the deal he would sign, and a warning
## when the next failed offer ends the talks.
func _talk_reply_card(v: VBoxContainer, talks: Dictionary, left: int) -> void:
	var reply := _talk_reply
	if reply == "" and talks.has("counter"):
		reply = "He'd sign for %s over %s." % [Contracts.money(int(talks["counter"])), _seasons(int(talks["years"]))]
	var last := talks.has("failed") and left == 1
	if reply == "" and not last:
		return
	var card := PanelContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	card.add_theme_stylebox_override("panel", UiKit.card_box(UiKit.label_ink(), UiKit.Space.ROOM))
	v.add_child(card)
	var said := UiKit.vbox(UiKit.Space.HAIR)
	card.add_child(said)
	if reply != "":
		var r := _para(reply, UiKit.BODY, UiKit.TEXT)
		r.name = "TalksReply"
		said.add_child(r)
	if last:
		said.add_child(UiKit.lbl("One more failed offer and he'll test free agency." if EraRules.on("free_agency")
				else "One more failed offer and he'll be delisted.", UiKit.BODY, UiKit.BAD, true))


## Our offer: how many seasons, how it is paid where the deal allows it (CapRules), and the
## salary, a step at a time.
func _talk_terms(v: VBoxContainer) -> void:
	var years := UiKit.hbox(UiKit.Space.PAD)
	v.add_child(years)
	var seasons := UiKit.line("Seasons", UiKit.BODY, UiKit.TEXT, true)
	seasons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	years.add_child(seasons)
	var term_opts := []
	for y in range(1, Contracts.MAX_YEARS + 1):
		term_opts.append([str(y), str(y)])
	var term := UiKit.choice_grid("Term", term_opts, str(_offer_years), Contracts.MAX_YEARS, func(k: String):
		_offer_years = int(k)
		_show_talks())
	term.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	years.add_child(term)
	# Uneven seasons for the same total (CapRules), where the deal allows it.
	if not CapRules.can_load(_offer_salary, _offer_years):
		_offer_shape = "even"
	else:
		var shapes := []
		for sh in CapRules.SHAPES:
			shapes.append([sh[0], "Paid evenly" if str(sh[0]) == "even" else str(sh[1])])
		v.add_child(UiKit.choice_grid("Shape", shapes, _offer_shape, 3, func(k: String):
			_offer_shape = k
			_show_talks()))
	var srow := UiKit.hbox(UiKit.GAP)
	v.add_child(srow)
	var less := UiKit.btn("−", UiKit.GLYPH)
	less.name = "SalaryDown"
	less.custom_minimum_size = Vector2(64, 48)
	var least := _floor_salary()
	less.disabled = _offer_salary <= least
	less.pressed.connect(func():
		_offer_salary = maxi(least, _offer_salary - Contracts.salary_step())
		_show_talks())
	srow.add_child(less)
	# The largest text on a phone: "a season" under the figure, not beside it.
	var mid := (UiKit.vbox(0) if UiParts.one_column() else UiKit.hbox(UiKit.Space.CLOSE)) as BoxContainer
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(mid)
	var amount := UiKit.figure(Contracts.money(_offer_salary), UiKit.RATING)
	amount.name = "SalaryOffer"
	mid.add_child(amount)
	var per := UiKit.line("a season" if _offer_shape == "even" else "on average", UiKit.BODY, UiKit.TEXT)
	per.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for l: Label in [amount, per]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mid.add_child(per)
	var more := UiKit.btn("+", UiKit.GLYPH)
	more.name = "SalaryUp"
	more.custom_minimum_size = Vector2(64, 48)
	more.pressed.connect(func():
		_offer_salary += Contracts.salary_step()
		_show_talks())
	srow.add_child(more)
	if CapRules.season_line(_offer_salary, _offer_years, _offer_shape) != "":
		v.add_child(_season_wages(CapRules.schedule(_offer_salary, _offer_years, _offer_shape)))


## What we could promise him on top of the money (RecruitPromises): one thing, each with what
## it is worth to him, then what keeping it takes and what breaking it costs. One on the table
## stays there.
func _talk_promise(v: VBoxContainer, p: Dictionary) -> void:
	var given := GameState.fa_my_promise(_talk_id)
	var open := RecruitPromises.open_to(GameState, p, GameState.my_club)
	if given == "" and open.is_empty():
		return
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "TalkPromise"
	v.add_child(box)
	box.add_child(UiKit.lbl("What do you promise %s?" % GameDB.player_display_name(p), UiKit.BODY, UiKit.TEXT, true))
	if given != "":
		var stands := _para("You have promised %s %s. You can't take that promise back." % [GameDB.player_display_name(p), RecruitPromises.what_kind(given, p)], UiKit.BODY, UiKit.TEXT)
		stands.name = "PromiseStands"
		box.add_child(stands)
	else:
		var opts := [["", "Nothing"]]
		for k in open:
			opts.append([k, RecruitPromises.what_kind(k, p).left(1).to_upper() + RecruitPromises.what_kind(k, p).substr(1)])
		box.add_child(UiKit.choice_grid("Promise", opts, _offer_promise, 2 if UiParts.one_column() or not _wide() else opts.size(), func(k: String):
			_offer_promise = k
			_show_talks()))
	if _offer_promise == "":
		return
	var trust := Trust.value(GameState.relations, Trust.player_key(_talk_id))
	var worth := Contracts.points_money(RecruitPromises.points(GameState, p, GameState.my_club, _offer_promise, GameState.fa_role(p, GameState.my_club)))
	var year := RecruitPromises.first_season(GameState)
	# What it gains and what breaking it costs, a line each; a tap tells the rest.
	var who := GameDB.player_display_name(p)
	var short := UiKit.vbox(UiKit.Space.HAIR)
	for l in [[UiKit.GOOD, "Gain", "%s values this promise at %s a season" % [who, Contracts.money(worth)], "PromiseGain"],
			[UiKit.BAD, "Consequence", RecruitPromises.short_cost(_offer_promise, p, trust), "PromiseCost"]]:
		short.add_child(UiKit.line(str(l[1]), UiKit.SECONDARY, l[0], true))
		var says := _para(str(l[2]), UiKit.SECONDARY, UiKit.TEXT)
		says.name = str(l[3])
		short.add_child(says)
	var said := []
	for s in ("%s. %s" % [RecruitPromises.pledge_words(_offer_promise, p, year), RecruitPromises.stake_words(_offer_promise, p, trust, year)]).split(". ", false):
		said.append(UiParts.point(_para("%s." % s, UiKit.SECONDARY, UiKit.TEXT), UiKit.TEXT))
	var tap := EventCardView.tap_to_read(0, 0, short, said, v)
	tap.name = "PromiseWhy"
	box.add_child(tap)
	var believed := RecruitPromises.share(GameState, GameState.my_club)
	if believed != 1.0:
		var said_of_us := RecruitPromises.believed_line(GameState, GameDB.player_display_name(p))
		var half := _para(said_of_us, UiKit.SECONDARY, UiKit.BAD if believed < 1.0 else UiKit.GOOD)
		half.name = "PromiseHalf"
		box.add_child(half)


## What an uneven deal pays each season, a column a season as tall as its wage.
func _season_wages(wages: Array) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = "LoadSeasons"
	var top := 1
	for w in wages:
		top = maxi(top, int(w))
	for i in wages.size():
		var col := UiKit.vbox(UiKit.Space.HAIR)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.alignment = BoxContainer.ALIGNMENT_END
		h.add_child(col)
		var bar := ColorRect.new()
		bar.color = UiKit.label_ink()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.custom_minimum_size.y = roundf(24.0 * float(wages[i]) / float(top))
		col.add_child(bar)
		var fact := HFlowContainer.new()
		fact.alignment = FlowContainer.ALIGNMENT_CENTER
		fact.add_theme_constant_override("h_separation", UiKit.Space.TIGHT)
		fact.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
		fact.add_child(UiKit.line(str(Contracts.money_year + i), UiKit.SECONDARY, UiKit.MUTED))
		fact.add_child(UiKit.line(Contracts.money(int(wages[i])), UiKit.SECONDARY, UiKit.TEXT, true))
		col.add_child(fact)
	return h


## How far he bends, a point for each part of the offer's gauge, in the rule's own words: from
## what he signs, what a shorter deal costs, and what insults him.
func _bend_points(bend: String) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.name = "TalksBend"
	var signs: PackedStringArray = []
	var short: PackedStringArray = []
	var insult: PackedStringArray = []
	for part in bend.trim_suffix(".").split(". ", false):
		var line := part + "."
		if part.begins_with("Fewer"):
			short.append(line)
		elif insult.is_empty() and not part.begins_with("Offer"):
			signs.append(line)
		else:
			insult.append(line)
	for g in [[signs, UiKit.GOOD], [short, UiKit.MUTED], [insult, UiKit.BAD]]:
		if not (g[0] as PackedStringArray).is_empty():
			v.add_child(UiParts.point(UiKit.lbl(" ".join(g[0]), UiKit.SECONDARY, UiKit.TEXT), g[1]))
	return v


## Everything our offer as it stands gains and costs, in the rules' own sentences: [gains,
## costs] for Deal.stakes. A loaded deal, going `over` the cap, a free agent's other offers,
## or asking our own man to take less.
func _offer_stakes(p: Dictionary, ask: int, left: int, over: int) -> Array:
	var gain := []
	var cost := []
	var ll := CapRules.load_lines(_offer_salary, _offer_years, _offer_shape)
	if not ll.is_empty():
		gain.append([ll[0], "LoadGain"])
		cost.append([ll[1], "LoadCost"])
	if over > 0:
		var ol := CapRules.over_lines(GameState, over)
		gain.append([ol[0], "OverGain"])
		cost.append_array([[ol[1], "OverCost"], [ol[2], "OverPick"], [ol[3], "OverFine"]])
	if _talk_fa:
		var best_other := 0
		for row in GameState.fa_offers(_talk_id):
			if not bool(row["mine"]):
				best_other = maxi(best_other, int(row["worth"]))
		var fl := Contracts.fa_lines(_offer_salary, _offer_years,
				GameState.fa_offer_worth(_talk_id, _offer_salary, _offer_years, _offer_promise), best_other)
		var said := str(fl[0])
		if best_other > 0:
			# What each offer is worth to him is drawn in the table of them.
			var from := said.find("Ours is worth")
			said = said.substr(0, from) + said.substr(said.find(". ", from) + 2)
		# What it takes to lead again is a price: it goes with what the offer costs.
		var again := said.find("Once they go past us")
		var more := said.substr(again) if again >= 0 else ""
		gain.append([GateOdds.gain(said.substr(0, again).strip_edges().trim_suffix(".") if again >= 0 else said), "FaGain"])
		cost.append([GateOdds.cost(str(fl[1])), "FaCost"])
		if more != "":
			cost.append([more, "FaAgain"])
	else:
		var floor_price := Contracts.lowest(p, _offer_years, _talk_off()) - GameState.culture_resign_discount(GameState.my_club, p, _offer_years)
		var hl := ListCosts.haggle_lines(_offer_salary, ask, floor_price, left)
		if not hl.is_empty():
			gain.append([hl[0], "HaggleGain"])
			cost.append([hl[1], "HaggleCost"])
	return [gain, cost]


## What the deal leaves of our cap, drawn: the coming season as wages, this deal, the room
## held to fill our list and what is left, then the season after it, each under its sentence.
func _talk_cap(v: VBoxContainer, p: Dictionary, first: int, on_books: int, over: int, room_after: int) -> void:
	var box := UiKit.vbox(UiKit.Space.THIN)
	box.name = "TalkCap"
	v.add_child(box)
	# One figure: what is left, or how far over the filled list ends.
	var held := over + room_after
	var after := "Cap room after this deal in %d: %s" % [Contracts.money_year, room_after_words(room_after)]
	if over > 0 and held > 0:
		after = "With our list filled, we end %s over the %d cap." % [Contracts.money(over), Contracts.money_year]
	elif held > 0:
		after += ", %s of it held to fill our list" % Contracts.money(held)
	var after_l := UiKit.lbl(after, UiKit.SECONDARY, UiKit.TEXT if over <= 0 else UiKit.BAD, true)
	after_l.name = "RoomAfter"
	box.add_child(after_l)
	var others := GameState.my_payroll() - on_books
	box.add_child(Deal.MoneyBar.new([[others, UiKit.KEY], [first, UiKit.label_ink()], [maxi(0, held), Color(UiKit.TEXT, 0.22)]],
			GameState.cap_for(GameState.my_club)))
	var key := [["Rest of our list", UiKit.KEY], ["His pay", UiKit.label_ink()]]
	if held > 0:
		key.append(["Held to fill our list", Color(UiKit.TEXT, 0.22)])
	box.add_child(Deal.bar_key(key))
	var said := CapRules.next_year_line(GameState, GameState.my_club, p, CapRules.schedule(_offer_salary, _offer_years, _offer_shape))
	var next_year := UiKit.lbl(said, UiKit.SECONDARY, UiKit.TEXT)
	next_year.name = "NextYearCap"
	box.add_child(next_year)
	var sums := Deal.amounts(said)
	if sums.size() == 2:
		var wages := CapRules.schedule(_offer_salary, _offer_years, _offer_shape)
		var his := int(wages[1]) if wages.size() > 1 else 0
		box.add_child(Deal.MoneyBar.new([[maxi(0, int(sums[0]) - his), UiKit.KEY], [his, UiKit.label_ink()]], int(sums[1])))


## How far past our cap a deal adding `more` this coming season leaves us
## (CapRules.over_after), 0 or less when it fits.
func _over_with(more: int) -> int:
	var size := Contracts.next_size(GameState.my_list) + (1 if _talk_fa else 0)
	return CapRules.over_after(GameState, GameState.my_club, more, size)


## A free agent's market: what signing him costs us besides money, why he is dear, and every
## offer on the table with what it is worth to him.
func _talk_offers(v: VBoxContainer, terms: Dictionary) -> void:
	# A spot he fills is one a draft pick needed: say which pick passes.
	var cost := GameState.signing_costs_pick_line() if RookieList.senior_spot_free(GameState.my_list) else ""
	if cost != "":
		var pick_cost := _para(cost, UiKit.SECONDARY, UiKit.BAD)
		pick_cost.name = "FaPickCost"
		v.add_child(UiParts.point(pick_cost, UiKit.BAD))
	if not bool(terms.get("refuse", false)):
		for reason in terms.get("reasons", []):
			var why := _para(str(reason), UiKit.SECONDARY, UiKit.TEXT)
			why.name = "FreeAgentReason"
			v.add_child(UiParts.point(why))
	var rows := GameState.fa_offers(_talk_id)
	# Larger words have no room for both on one line.
	var head := BoxContainer.new()
	head.vertical = UiKit.text_scale > 1.15
	head.add_theme_constant_override("separation", UiKit.Space.SLIM if head.vertical else UiKit.GAP)
	v.add_child(head)
	var title := UiKit.line("Offers on the table", UiKit.BODY, UiKit.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if rows.is_empty():
		v.add_child(UiKit.lbl("No club has made an offer.", UiKit.BODY, UiKit.TEXT))
		return
	head.add_child(UiKit.line("His view: what it's worth", UiKit.SECONDARY, UiKit.TEXT))
	var table := UiKit.vbox(UiKit.Space.THIN)
	table.name = "OffersTable"
	v.add_child(table)
	var most := 1
	var club_w := 0.0
	# Ours as it stands now goes under theirs, his view of it moving as we change it.
	rows.append({"club": GameState.my_club, "mine": true, "draft": true, "salary": _offer_salary, "years": _offer_years,
			"view": "", "leading": false, "promise": _offer_promise,
			"worth": GameState.fa_offer_worth(_talk_id, _offer_salary, _offer_years, _offer_promise)})
	for row in rows:
		most = maxi(most, int(row["worth"]))
		club_w = maxf(club_w, UiKit.BOLD.get_string_size(_bidder(row), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.BODY)).x)
	for row in rows:
		table.add_child(_offer_row(row, most, ceilf(club_w)))


## Who made an offer: "Us", the club's short name, or "Our offer" for the one we have not made.
static func _bidder(row: Dictionary) -> String:
	if row.has("draft"):
		return "Our offer"
	return "Us" if bool(row["mine"]) else GameDB.club_short(str(row["club"]))


## What else a free agent's market has to say: how he weighs an offer besides its salary, and
## what rivals did after ours.
func _talk_market(v: VBoxContainer) -> void:
	v.add_child(_weigh_facts())
	var log: Array = GameState.free_agent(_talk_id).get("market_log", [])
	if not log.is_empty():
		var said := _para("After our offer: " + " ".join(PackedStringArray(log)), UiKit.SECONDARY, UiKit.TEXT)
		said.name = "RivalResponses"
		v.add_child(said)


## Where a free agent's talks stand: what our next offer is worth to him, and when he decides.
func _market_note(v: VBoxContainer) -> void:
	var stage := GameState.fa_market_stage(_talk_id)
	var note := "Rivals see our offer and can answer it once. Our second offer is final." if stage == "open" \
			else ("Our next offer is final, and can't be lower. Rivals answer, then he decides." if stage == "final" else "")
	if note != "" and not GameState.fa_offers(_talk_id).is_empty():
		v.add_child(UiKit.lbl(note + (" Otherwise he decides when free agency closes." if EraRules.on("free_agency")
				else " Otherwise he decides when the draft starts."), UiKit.SECONDARY, UiKit.TEXT))


## One club's offer on a line: the club (its column `club_w` wide), what it pays and for how
## long, what that is worth to him as a bar against the best of them, and whether it leads.
## What else he says of it goes under the line. Ours is lit; one we have not made yet
## ("OurOffer") says only what it is worth to him.
func _offer_row(row: Dictionary, most: int, club_w: float) -> PanelContainer:
	var code := str(row["club"])
	var mine := bool(row["mine"])
	var leads := bool(row["leading"])
	var face := UiKit.SURFACE if mine else UiKit.PANEL_ALT
	var ink := UiKit.club_ink(code, face)
	var box := PanelContainer.new()
	var draft := row.has("draft")
	box.name = "OurOffer" if draft else "Offer_" + code
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_theme_stylebox_override("panel", UiKit.card_box(ink, UiKit.Space.CLOSE, face))
	var v := UiKit.vbox(UiKit.Space.HAIR)
	box.add_child(v)
	var top := UiKit.hbox(UiKit.GAP)
	v.add_child(top)
	var who := UiKit.line(_bidder(row), UiKit.BODY, ink, true)
	who.custom_minimum_size.x = club_w
	top.add_child(who)
	top.add_child(UiKit.line("%s for %d" % [Contracts.money(int(row["salary"])), int(row["years"])], UiKit.BODY, UiKit.TEXT, true))
	var bar := UiKit.meter(float(int(row["worth"])) / float(most), ink, 8.0)
	bar.name = "Worth"
	var worth := UiKit.line(Contracts.money(int(row["worth"])) if draft else "%s, %s" % ["Leads" if leads else "Behind", Contracts.money(int(row["worth"]))],
			UiKit.SECONDARY, UiKit.TEXT, leads or draft)
	if UiKit.text_scale > 1.2:
		# The largest leave what it is worth no room on the line either: it goes beside the bar.
		var below := UiKit.hbox(UiKit.GAP)
		below.add_child(bar)
		below.add_child(worth)
		v.add_child(below)
	elif UiKit.text_scale > 1.0:
		# Larger words leave the bar no room beside them: it stands under the line.
		worth.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_END
		top.add_child(worth)
		v.add_child(bar)
	else:
		top.add_child(bar)
		top.add_child(worth)
	if str(row.get("promise", "")) != "":
		var word := UiKit.lbl("%s %s %s." % ["You promise" if bool(row["mine"]) else "%s have promised" % str(row["name"]), GameDB.player_display_name(_talk_player()), RecruitPromises.what_kind(str(row["promise"]), _talk_player())], UiKit.SECONDARY, UiKit.TEXT, true)
		word.name = "OfferPromise"
		v.add_child(word)
	var more := str(row["view"])
	if more != "Behind." and more != "":
		v.add_child(UiKit.lbl(more, UiKit.SECONDARY, UiKit.TEXT))
	return box


## How he weighs any offer besides its salary, in dollars a season (row T1.R26 FA weights):
## the rule's four figures, each beside what earns it.
func _weigh_facts() -> VBoxContainer:
	var p := GameState.free_agent(_talk_id)
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.name = "FaWeights"
	var line := Contracts.weigh_line(p)
	var sums := Deal.amounts(line)
	if sums.size() != 4:
		v.add_child(UiKit.lbl(line, UiKit.SECONDARY, UiKit.TEXT))
		return v
	v.add_child(UiKit.lbl("Besides salary, a season", UiKit.SECONDARY, UiKit.TEXT, true))
	v.add_child(UiParts.fact_line([["A best-23 spot", Contracts.money(sums[0])], ["A bench spot", Contracts.money(sums[1])],
			["Each season up to %d" % int(Contracts.wants(p)["years"]), Contracts.money(sums[2])],
			["Last year's finish, up to" if UiParts.one_column() else "Last year's finish, spoon to flag, up to", Contracts.money(sums[3])]], UiKit.SECONDARY, UiKit.TEXT))
	for f in MateMoves.pull_facts(GameState, p):
		v.add_child(_para(str(f[0]), UiKit.SECONDARY, UiKit.TEXT))
	return v


## Makes the offer and shows the answer: the talks stay open on a tabled or countered offer.
func _make_offer(salary: int, years: int, shape := "even", over_ok := false, promise := "") -> void:
	var r := GameState.offer_free_agent(_talk_id, salary, years, shape, over_ok, promise) if _talk_fa \
			else GameState.offer_contract(_talk_id, salary, years, shape, over_ok)
	if str(r.get("answer", "")) == "table":
		_talk_reply = str(r["reason"])
		# Your offer stands; the stepper starts from it for any final offer.
		_offer_salary = salary
		_offer_years = years
		_show_talks()
		return
	if str(r.get("answer", "")) == "counter":
		_talk_reply = str(r["reason"])
		_offer_salary = int(r["salary"])
		_offer_years = years
		_show_talks()
		return
	_close_talks()
	_notice = str(r["reason"])
	_notice_club = str(r.get("club", ""))
	_notice_club_text = _notice if r.has("code") else ""
	_build()


## "Opinion of you: 44 out of 100. 6% that he won't re-sign with us." when his
## opinion of you is under 50, else null.
func _refuse_odds(p: Dictionary) -> Control:
	var chance := GameState.resign_refuse_chance(p)
	if chance <= 0:
		return null
	return _para(Contracts.REFUSE_ODDS % [GameState.opinion_of_you(str(p.get("id", ""))), chance, GameDB.player_display_name(p)],
			UiKit.SECONDARY, UiKit.BAD)


## Closes the contract talks sheet.
func _close_talks() -> void:
	if is_instance_valid(_talk_overlay):
		_talk_overlay.queue_free()
	_talk_overlay = null


## The Agents tab: how the list is sorted, what a signing from another club costs at first,
## and the free agents as cards, built a batch at a time (two across on a PC).
func _agents(body: VBoxContainer) -> void:
	var fas := GameState.free_agents.duplicate()
	var fam := UiKit.lbl(TeamFamiliarity.signing_line(), UiKit.SECONDARY, UiKit.TEXT)
	fam.name = "AgentsFamiliarity"
	if fas.is_empty():
		_no_agents(body, fam)
		return
	body.add_child(_agent_sort())
	body.add_child(UiParts.point(fam))
	fas.sort_custom(func(a, b):
		var av: float
		var bv: float
		match _fa_sort:
			"overall":
				av = float(Rating.ovr(a, 0))
				bv = float(Rating.ovr(b, 0))
			"potential":
				av = float(GameState.pot_view(a)["mid"])
				bv = float(GameState.pot_view(b)["mid"])
			"age":
				av = float(a.get("age", 0))
				bv = float(b.get("age", 0))
			_:
				av = Contracts.worth(a)
				bv = Contracts.worth(b)
		if av == bv:
			return str(a.get("id", "")) < str(b.get("id", ""))
		return av > bv if _fa_sort_desc else av < bv)
	# Each card is built as it scrolls into view, not all 98 on every tap
	# (0.3 s, bug bash 2026-11-25; director, batch F): the list looks the same.
	var grid := GridContainer.new()
	grid.name = "AgentCards"
	grid.columns = clampi(int(UiKit.view_width(self) / (AGENT_ROOM * UiKit.text_scale)), 2, 4) if _wide() else 1
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	body.add_child(grid)
	_agent_body = grid
	_agent_queue = fas
	_agent_built = 0
	_more_agents(_agents_shown)
	# Built straight onto a box (the trade screen's familiarity line, a test), the
	# tab has no scroll of its own to watch.
	if not is_instance_valid(_scroll_box):
		return
	var bar := _scroll_box.get_v_scroll_bar()
	bar.value_changed.connect(func(_v: float) -> void: _check_agents_end())
	bar.changed.connect(_check_agents_end)


## The Agents tab while no one is free to sign: the ground at dusk, with when they come on it and
## what a signing costs us at first (`fam`) under that.
func _no_agents(body: VBoxContainer, fam: Label) -> void:
	var era := EraRules.on("free_agency")
	var page := UiParts.nothing_yet("No free agents yet" if era else "No delisted players yet",
			"Rivals let players go when the season ends." if era else "Rivals delist players when the season ends.", UiKit.px(260))
	page.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	fam.text = fam.text.replace("Round ", "Round\u00a0")    # its number never starts a line alone
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(page)
	# Under the picture, not in it: the ground takes the height that this line leaves.
	body.add_child(fam)


## What the free agents are sorted by: a row of choices, the one in use marked with the way it
## runs; a second tap on it turns the list over.
func _agent_sort() -> HBoxContainer:
	var controls := UiKit.hbox(UiKit.Space.CLOSE)
	controls.name = "FreeAgentSort"
	var by := UiKit.line("Sort by", UiKit.SECONDARY, UiKit.TEXT)
	by.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	controls.add_child(by)
	for entry in [["value", "Value"], ["overall", "OVR"], ["potential", "POT"], ["age", "Age"]]:
		var key := str(entry[0])
		var label := str(entry[1])
		if key == _fa_sort:
			label += " ↓" if _fa_sort_desc else " ↑"
		var b := UiKit.btn(label, UiKit.CHOICE)
		b.name = "AgentSort_" + key
		b.custom_minimum_size = Vector2(96 if _wide() else 0, 44)
		b.size_flags_horizontal = Control.SIZE_FILL if _wide() else Control.SIZE_EXPAND_FILL
		UiKit.paint_choice(b, key == _fa_sort)
		b.pressed.connect(func():
			if _fa_sort == key:
				_fa_sort_desc = not _fa_sort_desc
			else:
				_fa_sort = key
				_fa_sort_desc = true
			_build())
		controls.add_child(b)
	return controls


## How wide a PC window is for each agent's card it has side by side, before the text size.
const AGENT_ROOM := 560.0
## Cards built when the list opens, and added each time the scroll comes
## within a screen of the last one built.
const AGENT_BATCH := 10
## The most cards built so far: a rebuild (a sort, closing talks) builds as many
## again, so the list comes back at the same place.
var _agents_shown := AGENT_BATCH
## The free agents in list order.
var _agent_queue: Array = []
## How many agent cards are built.
var _agent_built := 0
## The grid the agent cards go in.
var _agent_body: GridContainer
## True while a check for the list's end is queued.
var _agents_check_queued := false


## After a scroll or a layout: within a screen of the last card built, build the
## next few. Deferred, so cards are never added while the list lays itself out.
func _check_agents_end() -> void:
	if _agents_check_queued:
		return
	_agents_check_queued = true
	_agents_end.call_deferred()


## Builds the next batch when the scroll is within a screen of the last card.
func _agents_end() -> void:
	_agents_check_queued = false
	if _tab != "agents" or not is_instance_valid(_scroll_box) or not is_instance_valid(_agent_body) \
			or not _scroll_box.is_ancestor_of(_agent_body) or _agent_built >= _agent_queue.size():
		return
	var bar := _scroll_box.get_v_scroll_bar()
	if bar.value + bar.page < bar.max_value - _scroll_box.size.y:
		return
	_more_agents(AGENT_BATCH)


## Builds the next `n` cards of the list, after the last one built.
func _more_agents(n: int) -> void:
	if not is_instance_valid(_agent_body):
		return
	var fas := _agent_queue.slice(_agent_built, mini(_agent_built + n, _agent_queue.size()))
	_agent_built += fas.size()
	_agents_shown = maxi(_agents_shown, _agent_built)
	for p in fas:
		_agent_body.add_child(_agent_card(p))


## A free agent as a card in his last club's colours: who he is, what he wants, what clubs
## have put to him, and the way to talk to him.
func _agent_card(p: Dictionary) -> PanelContainer:
	var id := str(p["id"])
	var from := str(p.get("released_by", ""))
	var card := Deal.man_card(p, from if GameDB.clubs.has(from) else "", _identity(p) + ["From %s" % GameDB.club_short(from)],
			str(GameState.pot_view(p)["text"]))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := card.get_node("Card") as VBoxContainer
	var offers := GameState.fa_offers(id)
	if not offers.is_empty():
		v.add_child(_offers_table(offers))
	var row := UiKit.hbox(UiKit.Space.TIGHT)
	row.name = "Agent_" + id
	var talks: Dictionary = p.get("talks", {})
	var barred := Challenge.block_reason(GameState, p)
	var want := Contracts.wants(p, PlayerManagers.off(GameState, GameState.my_club, p))
	var figures := [Deal.pay(Contracts.money(int(want["salary"])), "Wants, %s" % _seasons(int(want["years"])))]
	if bool(talks.get("walked", false)):
		row.add_child(UiKit.line("Talks broke down. He'll look elsewhere", UiKit.SECONDARY, UiKit.BAD, true))
	elif barred != "":
		# Your challenge bars him: said before any talks, not after.
		v.add_child(UiKit.lbl(barred, UiKit.SECONDARY, UiKit.TEXT))
		var shut := UiKit.btn(Challenge.short_tag(GameState, p), UiKit.SECONDARY)
		shut.name = "FreeAgentBarred"
		shut.custom_minimum_size = Vector2(0, 44)
		shut.disabled = true
		row.add_child(shut)
	else:
		if talks.has("counter"):
			v.add_child(UiKit.lbl("He'd sign for %s over %s." % [Contracts.money(int(talks["counter"])), _seasons(int(talks["years"]))],
					UiKit.BODY, UiKit.TEXT, true))
		var talk := UiKit.edged(UiKit.btn("Talk contract", UiKit.BODY))
		talk.name = "FreeAgentTalks"
		talk.custom_minimum_size = Vector2(0, 44)
		talk.pressed.connect(_open_talks.bind(id, true))
		row.add_child(talk)
	v.add_child(Deal.card_foot(figures, row))
	return card


## The Trade tab on a phone: what waits on us, two tiles that open over the page, then who we
## are dealing with, the deal as two boards side by side, and one list at a time - theirs or
## ours, picks first - to add from. Their answer and the buttons stay under the page
## (_trade_foot). Nothing here shows a value: their answer is in words.
func _trade(body: VBoxContainer) -> void:
	if _choosing_club:
		_trade_club_sheet(body)
		return
	_waiting_tiles(body)
	body.add_child(_trade_partner())
	_trade_desk(body)
	body.add_child(_side_tabs())
	_trade_list(body, _trade_side)


## The Trade tab on a PC: our list at the left, the deal and their answer in the middle with
## what waits on us under them, their list at the right, each going up and down by itself. A
## short window has the deal at the left, its boards filling what their answer leaves, and at
## the right what there is to know of the club over one list at a time.
func _trade_pc() -> void:
	var cols := UiKit.hbox(UiKit.Space.COLUMN)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_root.add_child(cols)
	if _short_pc():
		var desk := _trade_column(cols, "trade_desk", 1.0, _trade_partner(false))
		desk.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_trade_desk(desk)
		cols.get_child(0).add_child(_trade_foot())
		# What waits on us stands over the lists, so the deal has its side to itself.
		var top := UiKit.vbox(UiKit.Space.CLOSE)
		_waiting_tiles(top)
		var them := UiKit.hbox(UiKit.Space.ROOM)
		them.add_child(UiKit.club_marker(_trade_club, 30.0))
		them.add_child(_partner_says())
		top.add_child(them)
		if not _theirs.is_empty():
			top.add_child(_trade_familiarity())
		top.add_child(_side_tabs())
		_trade_list(_trade_column(cols, "trade", 1.0, top), _trade_side)
		return
	var head := UiKit.hbox(UiKit.GAP)
	head.add_child(UiKit.club_marker(GameState.my_club, 34.0))
	head.add_child(_titled("Our list", _players(GameState.my_list.size())))
	_trade_list(_trade_column(cols, "trade", 1.0, head), "mine")
	var middle := _trade_column(cols, "trade_desk", 1.3, null)
	_trade_desk(middle)
	middle.add_child(_trade_foot())
	_waiting_under(middle)
	_trade_list(_trade_column(cols, "trade_theirs", 1.0, _trade_partner()), "theirs")


## What waits on us, a line each for what there is: other clubs' "offers" for our players and
## the "requests" of players who have asked to be traded. [[which, how many of them, who they
## are about], ...].
func _waiting_kinds() -> Array:
	var out := []
	var raids := Raids.open(GameState)
	if not raids.is_empty():
		var them := GameDB.club_name(str(raids[0]))
		out.append(["raids", "%s's players are unhappy" % them if raids.size() == 1 else "Players at %d clubs are unhappy" % raids.size(),
				"We can try to trade for one of them"])
	var offers := GameState.open_trade_offers()
	if not offers.is_empty():
		var men := {}
		for i in offers:
			for id in GameState.trade_offers[i]["take"]:
				if not str(id).begins_with("pick:"):
					men[str(id)] = true
		var about := "For our picks"
		if men.size() > 0:
			about = "For one of our players" if men.size() == 1 else "For %d of our players" % men.size()
		out.append(["offers", "1 trade offer" if offers.size() == 1 else "%d trade offers" % offers.size(), about])
	var asks := GameState.my_trade_requests()
	if not asks.is_empty():
		var ours := asks.filter(func(id): return str(GameState.trade_requests[id]["club"]) == GameState.my_club).size()
		var theirs := asks.size() - ours
		var who: PackedStringArray = []
		if ours > 0:
			who.append("%d of ours" % ours)
		if theirs > 0:
			who.append("%d want%s us" % [theirs, "s" if theirs == 1 else ""])
		out.append(["requests", "1 trade request" if asks.size() == 1 else "%d trade requests" % asks.size(), ", ".join(who)])
	return out


## What waits on us as tiles side by side: a tap opens it over the page (_show_waiting), so
## the deal being built keeps the screen.
func _waiting_tiles(body: VBoxContainer) -> void:
	_star_row(body)
	var kinds := _waiting_kinds()
	if kinds.is_empty():
		return
	var row := BoxContainer.new()
	row.name = "TradeWaiting"
	row.vertical = (UiKit.text_scale > 1.15 or kinds.size() > 2) and not _wide()
	row.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	body.add_child(row)
	for k in kinds:
		var b := UiParts.link_row(str(k[1]), str(k[2]), "", UiKit.label_ink())
		b.name = str({"offers": "TradeOffers", "raids": "TradeRaids"}.get(str(k[0]), "TradeRequests"))
		# Where the tile is narrow it says so without "trade", which the tab over it does.
		var title := b.find_child("Title", true, false)
		var said := UiKit.fit_line(PackedStringArray([str(k[1]), str(k[1]).replace("trade ", "")]), UiKit.BODY, UiKit.TEXT, true)
		said.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.replace_by(said)
		title.free()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(_show_waiting.bind(str(k[0])))
		row.add_child(b)


## A rival's star who has fallen out with his coach (OffseasonCards): a row that opens his card.
func _star_row(body: VBoxContainer) -> void:
	var card := OffseasonCards.waiting(GameState, "star")
	if card.is_empty():
		return
	var b := UiParts.link_row(str(card["title"]), "You could ring his manager on the quiet", "", UiKit.club_ink(str(card["club"]), UiKit.PANEL_ALT))
	b.name = "TradeStar"
	UiParts.whole_title(b)
	b.pressed.connect(_open_star)
	body.add_child(b)


## His card, over the page. It can be left for later: nothing happens until it is answered.
func _open_star() -> void:
	if OffseasonCardSheet.is_open(self):
		return
	OffseasonCardSheet.open(self, "star", not _wide(), func(_key: String) -> void:
		_prune_trade()
		_build(), "Decide later")


## The first time the Trade tab opens this off-season: a rival's star's card.
func _star_news() -> void:
	if not is_inside_tree() or not GameState.event_sheets or _tab != "trade" or is_instance_valid(_info_overlay) or FirstVisitIntro.is_open(self) \
			or FeudSheet.is_open(self) or DocumentarySheet.is_open(self):
		return
	var card := OffseasonCards.waiting(GameState, "star")
	if not card.is_empty() and not bool(card.get("seen", false)):
		card["seen"] = true
		_open_star()


## What waits on us under the deal on a full PC: the offers or the requests, the other a tab
## away when there are both.
func _waiting_under(body: VBoxContainer) -> void:
	_star_row(body)
	var kinds := _waiting_kinds()
	if kinds.is_empty():
		return
	var shown := str(kinds[0][0])
	if kinds.size() == 1:
		body.add_child(UiKit.section_row(_waiting_title(shown), str(kinds[0][1])))
	else:
		if kinds.any(func(k): return str(k[0]) == _waiting_side):
			shown = _waiting_side
		var tabs := UiKit.hbox(UiKit.Space.TIGHT)
		body.add_child(tabs)
		for k in kinds:
			var tb := UiKit.tab(str(k[1]), shown == str(k[0]))
			tb.name = "Waiting_" + str(k[0])
			tb.pressed.connect(func():
				_waiting_side = str(k[0])
				_build())
			tabs.add_child(tb)
	for c in _waiting_cards(shown, false):
		body.add_child(c)


## What the offers or the requests are called over them.
static func _waiting_title(what: String) -> String:
	return str({"offers": "Offers for our players", "raids": "Players unhappy with their coach"}.get(what, "Asked to be traded"))


## The cards of what waits on us: the offers rival clubs have put to us, or the players who
## have asked to be traded that concern us - ours, and those elsewhere who named our club.
## `on_sheet`: they stand on a sheet, not on the page.
func _waiting_cards(what: String, on_sheet: bool) -> Array:
	if what == "offers":
		return GameState.open_trade_offers().map(func(i): return _offer_card(int(i), on_sheet))
	if what == "raids":
		return Raids.open(GameState).map(func(c): return _raid_card(str(c)))
	# The man we went after, and the one a rival rang, stand first.
	var first := [str(Raids.yours(GameState).get("id", "")), str(Raids.theirs(GameState).get("id", ""))]
	var ids := GameState.my_trade_requests()
	return (ids.filter(func(id): return first.has(str(id))) + ids.filter(func(id): return not first.has(str(id)))).map(func(id): return _request_card(str(id)))


## The offers or the requests on a sheet over the page, two across on a PC. An answer draws it
## again from what still waits (_fill_waiting).
func _show_waiting(what: String) -> void:
	var box := UiKit.modal_box(self, 920.0 if _wide() else 560.0)
	_info_overlay = box["overlay"]
	_info_overlay.name = "WaitingSheet"
	UiKit.close_on_outside_tap(box, _close_info)
	_waiting = {"what": what, "box": box, "said": ""}
	_fill_waiting()


## Draws the sheet of offers or requests from what still waits on us, what our last answer came
## to over its button. With none left it closes, and the page says it.
func _fill_waiting() -> void:
	if _waiting.is_empty():
		return
	var box: Dictionary = _waiting["box"]
	if not is_instance_valid(box["overlay"]) or (box["overlay"] as Node).is_queued_for_deletion():
		_waiting = {}
		return
	var what := str(_waiting["what"])
	var cards := _waiting_cards(what, true)
	if cards.is_empty():
		_close_info()
		return
	var v: VBoxContainer = box["body"]
	var sc := v.get_parent() as ScrollContainer
	var place := UiKit.scroll_place(sc)
	UiKit.clear(v)
	UiKit.clear(box["footer"])
	# The title and its count stand over the cards, which go up and down under them.
	var outer := box["outer"] as Control
	if outer.has_node("WaitingTitle"):
		UiKit.drop(outer.get_node("WaitingTitle"))
	var title := _titled(_waiting_title(what), _players(cards.size()) if what == "requests" else "We can try to trade for one of them" if what == "raids" else ("1 offer" if cards.size() == 1 else "%d offers" % cards.size()))
	title.name = "WaitingTitle"
	outer.add_child(title)
	outer.move_child(title, 0)
	var wide := _wide()
	var grid := GridContainer.new()
	grid.columns = 2 if wide else 1
	grid.add_theme_constant_override("h_separation", UiKit.Space.WIDE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.COLUMN if what == "offers" else UiKit.GAP)
	v.add_child(grid)
	for c in cards:
		(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(c)
	var said: Control = null
	if str(_waiting["said"]) != "":
		var words := _para(str(_waiting["said"]), UiKit.BODY, UiKit.TEXT)
		words.name = "WaitingNotice"
		said = UiParts.point(words)
	UiParts.foot(box["footer"], said, [_close_button()], wide)
	UiKit.restore_scroll(sc, place)


## An answer to what waits on us is in: what it came to is the page's news, and the sheet's
## while one is open.
func _answered(said: String) -> void:
	_notice = said
	if not _waiting.is_empty():
		_waiting["said"] = said
	_build()


## One of a PC trade desk's columns: `head` standing still over a list that goes up and down
## and keeps its place under `key`. Returns the list's column.
func _trade_column(cols: HBoxContainer, key: String, share: float, head: Control) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.GAP)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = share
	cols.add_child(v)
	if head != null:
		v.add_child(head)
	var list := UiKit.vbox(UiKit.Space.CLOSE)
	var sc := UiKit.scroll(list)
	v.add_child(sc)
	_pages[key] = sc
	if key == "trade":
		_scroll_box = sc
	UiKit.restore_scroll(sc, int(_scroll_positions.get(key, 0)))
	return list


## A sheet's or a column's title with its count beside it ("Our list  43 players"), under it
## where the two don't fit on a line.
static func _titled(title: String, count: String) -> HFlowContainer:
	var h := HFlowContainer.new()
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_theme_constant_override("h_separation", UiKit.Space.PAD)
	h.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	var name := UiKit.sheet_title(title)
	name.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(name)
	var many := UiKit.line(count, UiKit.BODY, UiKit.TEXT)
	many.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(many)
	return h


## What clubs have put to a free agent, a line each in columns: the club, its money and for how
## long. Three of them, then how many more there are.
func _offers_table(offers: Array) -> GridContainer:
	var table := GridContainer.new()
	table.name = "AgentOffers"
	table.columns = 4
	table.add_theme_constant_override("h_separation", UiKit.GAP)
	table.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	for o in offers.slice(0, 3):
		var code := str(o["club"])
		table.add_child(UiKit.club_marker(code, 20.0))
		var who := UiKit.line("Us" if bool(o["mine"]) else GameDB.club_short(code), UiKit.SECONDARY, ClubLink.colour(code), true)
		if _wide():
			# The figures stand near the name on a wide card, not at its far side.
			who.custom_minimum_size.x = UiKit.px(120)
		else:
			who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		table.add_child(who)
		for w in [[Contracts.money(int(o["salary"])), true], [_seasons(int(o["years"])), false]]:
			var cell := UiKit.line(str(w[0]), UiKit.SECONDARY, UiKit.TEXT, w[1])
			cell.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			table.add_child(cell)
	if offers.size() > 3:
		table.add_child(UiKit.spacer(0))
		table.add_child(UiKit.line("%d more" % (offers.size() - 3), UiKit.SECONDARY, UiKit.MUTED))
	return table


## Who we are dealing with, on their colours: the club and the way to another one, then what
## there is to know of it, which `says` false leaves to stand elsewhere (_partner_says).
func _trade_partner(says := true) -> PanelContainer:
	var ground := UiKit.tinted("card", UiKit.club_wash(_trade_club))
	var card := PanelContainer.new()
	card.name = "TradePartner"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := UiKit.card_box(UiKit.club_ink(_trade_club, ground), UiKit.Space.ROOM, ground)
	if not says:
		for side in ["top", "right", "bottom"]:
			face.set("content_margin_" + side, float(UiKit.Space.THIN))
	card.add_theme_stylebox_override("panel", face)
	var v := UiKit.vbox(UiKit.Space.THIN)
	card.add_child(v)
	var top := UiKit.hbox(UiKit.GAP)
	v.add_child(top)
	top.add_child(UiKit.club_marker(_trade_club, 34.0))
	var name := UiKit.sheet_title(GameDB.club_name(_trade_club))
	name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(name)
	var change := UiKit.edged(UiKit.btn("Change club", UiKit.SECONDARY))
	change.name = "TradeClub"
	change.custom_minimum_size = Vector2(0, 44 if says else 36)
	change.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	change.pressed.connect(func():
		_choosing_club = true
		_scroll_positions.erase("clubs")
		_build())
	top.add_child(change)
	if says:
		v.add_child(_partner_says())
	return card


## What there is to know of the club we are dealing with: where it is in its cycle with its
## rating now and in three years, each in one piece, and how it weighs a deal.
func _partner_says() -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var outlook := GameState.team_outlook(_trade_club)
	var phase := str(outlook.get("phase", GameState.club_phase(_trade_club)))
	var rating := HFlowContainer.new()
	rating.name = "TradeClubOutlook"
	rating.add_theme_constant_override("h_separation", UiKit.Space.TIGHT)
	rating.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	v.add_child(rating)
	for part in str(outlook.get("line", "")).replace(". On this list", ".\nOn this list").split("\n", false):
		rating.add_child(UiKit.line(part, UiKit.SECONDARY, UiKit.TEXT, true))
	var stance := {"rebuilding": "They guard young talent and want players for the future.",
			"building": "They weigh this season and the future evenly.",
			"contending": "They want players who help them win now."}
	var cycle := UiKit.lbl(str(stance.get(phase, "")), UiKit.SECONDARY, UiKit.TEXT)
	cycle.name = "TradeClubPhase"
	v.add_child(cycle)
	var ties := Deal.club_view(_trade_club)
	if ties != null:
		v.add_child(ties)
	return v


## The deal being built: the two boards, what it does to our cap drawn on one bar (the wages
## that stay, then theirs coming in), and what a player from another club can't do at first (a
## low PC says that over the lists).
func _trade_desk(body: VBoxContainer) -> void:
	var low := _wide() and _short_pc()
	var boards := _deal(_mine, _theirs, _trade_club, true)
	if low:
		boards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(boards)
	var off := _pay_of(_mine, GameState.my_club)
	var on := _pay_of(_theirs, _trade_club)
	if off != on:
		var room := GameState.cap_room() + off - on
		# In a low window the bar stands beside its words.
		var after := BoxContainer.new()
		after.name = "TradeCapAfter"
		after.vertical = not low
		after.add_theme_constant_override("separation", UiKit.Space.PAD if low else UiKit.Space.THIN)
		var said := UiKit.hbox(UiKit.GAP)
		after.add_child(said)
		said.add_child(UiKit.line("Cap room after this trade", UiKit.SECONDARY, UiKit.TEXT))
		said.add_child(UiKit.line(room_after_words(room), UiKit.SECONDARY, UiKit.TEXT if room >= 0 else UiKit.BAD, true))
		after.add_child(Deal.MoneyBar.new([[GameState.my_payroll() - off, UiKit.KEY], [on, UiKit.club_ink(_trade_club)]],
				GameState.cap_for(GameState.my_club)))
		body.add_child(after)
	if not _wide():
		# What they say of it reads on under the deal, so the foot leaves the deal in view.
		_desk_words = UiKit.vbox(UiKit.Space.CLOSE)
		_desk_words.name = "TradeWords"
		_desk_words.visible = false
		body.add_child(_desk_words)
	if not low and not _theirs.is_empty():
		body.add_child(_trade_familiarity())


## What a player from another club can't do for us at first.
func _trade_familiarity() -> Control:
	var fam := UiKit.lbl(TeamFamiliarity.signing_line(), UiKit.SECONDARY, UiKit.TEXT)
	fam.name = "TradeFamiliarity"
	return UiParts.point(fam)


## The wages in a side of a trade (Contracts.evaluate_trade moves them with the players).
func _pay_of(ids: Array, club: String) -> int:
	return Contracts.payroll(ids.map(func(id): return _trade_man(str(id), club)).filter(func(p): return not p.is_empty()))


## A player of a club's list by id, {} for a pick.
func _trade_man(id: String, club: String) -> Dictionary:
	for p in GameState.season.lists.get(club, []):
		if str(p["id"]) == id:
			return p
	return {}


## A deal as two boards side by side: what we give under our guernsey, what we get under
## theirs. `edit`: the deal being built, where a tap on a player or a pick takes it out.
## `beside` false puts one under the other in a narrow column.
func _deal(give: Array, take: Array, club: String, edit: bool, beside := true) -> BoxContainer:
	var h := BoxContainer.new()
	h.name = "Deal"
	h.vertical = not beside
	h.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	# The lists stand under the deal on a phone, beside it on a PC.
	var ours := "Nothing yet. Add from our list." if _wide() else "Nothing yet. Add from our list below."
	h.add_child(_board("We give", GameState.my_club, give, "GiveRow_" if edit else "", ours))
	h.add_child(_board("We get", club, take, "GetRow_" if edit else "", ours.replace("our list", "their list")))
	return h


## One side of a deal: its club's guernsey and colour over what goes, a line between each,
## and what the players in it are to our cap.
func _board(title: String, club: String, ids: Array, prefix: String, none: String) -> PanelContainer:
	var ink := UiKit.club_ink(club, UiKit.PANEL_ALT)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := UiKit.card_box(ink, UiKit.GAP)
	p.add_theme_stylebox_override("panel", sb)
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	p.add_child(v)
	var head := UiKit.hbox(UiKit.Space.CLOSE)
	v.add_child(head)
	head.add_child(UiKit.club_marker(club, 24.0))
	var t := UiKit.line(title, UiKit.NAME, UiKit.TEXT, true)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(t)
	if ids.is_empty():
		var wait := UiKit.lbl(none, UiKit.SECONDARY, UiKit.TEXT)
		if prefix != "" and _wide() and _short_pc():
			# The low desk's boards are as tall as the room: an empty one waits with its words in its middle.
			wait.size_flags_vertical = Control.SIZE_EXPAND_FILL
			wait.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			wait.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(wait)
	for i in ids.size():
		if i > 0:
			v.add_child(Deal.hairline())
		v.add_child(_asset(str(ids[i]), club, prefix, ids))
	var pay := _pay_of(ids, club)
	if pay > 0:
		var fill := Control.new()
		fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(fill)
		v.add_child(UiKit.lbl("%s %s our cap" % [Contracts.money(pay), "off" if club == GameState.my_club else "on"],
				UiKit.SECONDARY, UiKit.TEXT, true))
	return p


## A player or a pick on a board: what it is and its figures on plates. With a `prefix` it
## is a button that takes it out of `ids`.
func _asset(id: String, club: String, prefix: String, ids: Array) -> Control:
	var v := UiKit.vbox(UiKit.Space.HAIR)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var low := UiKit.hbox(UiKit.Space.TIGHT)
	var man := _trade_man(id, club)
	if man.is_empty():
		var pk := GameState.pick_asset(id)
		v.add_child(UiKit.lbl(_pick_label(pk) if not pk.is_empty() else "-", UiKit.BODY, UiKit.TEXT, true))
		if not pk.is_empty():
			if str(pk["origin"]) != str(pk["owner"]):
				v.add_child(UiKit.lbl("via %s" % GameDB.club_name(str(pk["origin"])), UiKit.SECONDARY, UiKit.TEXT))
			low.add_child(_pick_plate(pk))
	else:
		v.add_child(UiKit.person_line(GameDB.player_display_name(man), UiKit.BODY))
		var line := UiKit.hbox(UiKit.Space.CLOSE)
		line.add_child(UiKit.figure(str(int(man.get("num", 0))), UiKit.NAME, UiKit.club_ink(club, UiKit.PANEL_ALT)))
		var role := UiKit.fit_line([_kind_age(man),
				"%s, %d" % [Ratings.role_tag(man), int(man.get("age", 0))]], UiKit.SECONDARY)
		role.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(role)
		v.add_child(line)
		low.add_child(Deal.plates(man, str(GameState.pot_view(man)["text"])))
	v.add_child(low)
	if prefix == "":
		return NameLink.tappable(v, id) if not man.is_empty() else v
	var holder := MarginContainer.new()
	holder.name = prefix + id.replace(":", "_")
	holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := UiParts.RowButton.new()
	b.name = "Remove"
	b.tooltip_text = "Remove"
	b.dress(Color.TRANSPARENT, Color.TRANSPARENT, 0)
	b.row.add_child(v)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	low.add_child(gap)
	low.add_child(Deal.Cross.new())
	NewsFront._ignore_mouse(v)
	b.pressed.connect(func():
		ids.erase(id)
		_build())
	holder.add_child(b)
	return holder


## A pick's number on a plate, or its round while it has none.
func _pick_plate(pk: Dictionary) -> PanelContainer:
	if int(pk["year"]) == GameState.season_year:
		return UiKit.plate(str(int(pk["positions"][0][0])), "Pick")
	return UiKit.plate(["1st", "2nd", "3rd", "4th"][clampi(int(pk["round"]) - 1, 0, 3)], "Round")


## Their answer and what can be done about it, under the page so both are in view while a
## list is gone through: what they would take, why they say no and what would change it, and
## the buttons. On a PC it stands under the boards. On a phone the reasons stand on the page,
## under the deal (_desk_words), and the foot keeps the answer itself and what to press.
func _trade_foot() -> PanelContainer:
	var low := _wide() and _short_pc()
	var foot := UiKit.panel(UiKit.PANEL, UiKit.GAP if low else UiKit.Space.ROOM)
	foot.name = "TradeFoot"
	var v := UiKit.vbox(UiKit.GAP)
	foot.add_child(v)
	var verdict := GameState.evaluate_trade(_trade_club, _mine, _theirs)
	var yes := bool(verdict["ok"])
	var empty := _mine.is_empty() or _theirs.is_empty()
	var shopping := _mine.size() == 1 and _theirs.is_empty()
	# One of theirs and nothing of yours yet: you can ask what they'd want (row 67).
	var buying := _theirs.size() == 1 and _mine.is_empty() and not GameState.draft_night_open()
	# Their price, when you asked it for the player still on the sheet.
	if str(_price.get("club", "")) == _trade_club and _theirs.size() == 1 and _theirs[0] == str(_price.get("id", "")):
		var said := _why_para(str(_price["line"]), _trade_club, UiKit.BODY, UiKit.TEXT)
		said.name = "TradePrice"
		_say_under_deal(said, v)
	var prompt := "Add what we want back. Or put him on the trade table." if shopping else \
			("Add what we'd give. Or ask their price." if buying else "Put something on each side.")
	# Someone who won't go without his brother or best mate says so before anything is offered.
	var stays := MateMoves.wont_split(GameState, (GameState._trade_assets(_mine, GameState.my_club)["assets"] as Array)
			+ (GameState._trade_assets(_theirs, _trade_club)["assets"] as Array)) if empty and _mine.size() + _theirs.size() > 0 else ""
	if stays != "":
		prompt = stays
	# Their answer in one line, with the reason their decision took (P-18); the club's name
	# wears its ink, and a refusal reads as text, not grey, its mark in red.
	var counter := {} if empty or yes else _counter_for(_trade_club, _mine, _theirs)
	# In a low window an answer with a change to offer stands closer, so the cap bar over it stays in view.
	var close := low and not counter.is_empty()
	if close:
		v.add_theme_constant_override("separation", UiKit.Space.TIGHT)
	var answer := _para(prompt, UiKit.BODY, UiKit.TEXT) if empty else \
			_why_para(Deal.answer_words(verdict, not counter.is_empty() and verdict.has("in")), _trade_club,
			UiKit.SECONDARY if close else UiKit.BODY, UiKit.GOOD if yes else UiKit.TEXT)
	answer.name = "TradeVerdict"
	if empty:
		v.add_child(answer)
	elif verdict.has("in"):
		# They weighed it: where their answer lies, drawn.
		answer.set_meta("code", str(verdict.get("code", "")))
		v.add_child(Deal.trade_gauge(verdict, not counter.is_empty()))
		_say_under_deal(answer, v)
	else:
		# A rule stops it, whatever they think of it.
		answer.set_meta("code", str(verdict.get("code", "")))
		v.add_child(UiParts.point(answer, Deal.mark(yes)))
	# One of your stars to a rival: your board won't like it (ClubRivals).
	var angry := ClubRivals.warning(GameState, _trade_club, _mine)
	if angry != "":
		_say_under_deal(_rival_words(angry, UiKit.SECONDARY if close else UiKit.BODY), v)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UiKit.GAP)
	row.add_theme_constant_override("v_separation", UiKit.GAP)
	for id in _mine:
		var broken := RecruitPromises.part_words(GameState, GameState.list_player(str(id)))
		if broken != "":
			var word := _para(broken, UiKit.SECONDARY, UiKit.BAD)
			word.name = "TradePromise"
			v.add_child(word)
	if not counter.is_empty():
		var ask := _para(str(counter["say"]), UiKit.SECONDARY if close else UiKit.BODY, UiKit.TEXT)
		ask.name = "TradeCounter"
		v.add_child(ask)
		row.add_child(_foot_button("Make that change", "TradeCounterApply", func():
			_mine = (counter["mine"] as Array).duplicate()
			_theirs = (counter["theirs"] as Array).duplicate()
			_to_top = ["trade_desk"]
			_build()))
	if buying:
		row.add_child(_foot_button("Ask their price", "AskPrice", func():
			var r := GameState.ask_price(_trade_club, str(_theirs[0]))
			_price = {"club": _trade_club, "id": str(_theirs[0]), "line": str(r["line"])}
			if bool(r["ok"]):
				_mine = (r["mine"] as Array).duplicate()
			_to_top = ["trade_desk"]
			_build()))
	if shopping:
		if not str(_mine[0]).begins_with("pick:"):
			row.add_child(_foot_button("Ask around", "AskAround", func():
				_asked_id = str(_mine[0])
				_asked = GameState.ask_around(_asked_id)
				_show_asked()))
		var listed := GameState.trade_table.has(str(_mine[0]))
		var table := _foot_button("Already on the trade table" if listed else "Put on the trade table", "TradeTable", func():
			var r := GameState.put_on_trade_table(str(_mine[0]))
			_notice = str(r["reason"])
			if bool(r["ok"]):
				_mine = []
				_to_top = ["trade", "trade_desk"]
			_build())
		table.disabled = listed
		row.add_child(table)
	var go := UiKit.btn("Make trade", UiKit.NAME, true)
	go.name = "MakeTrade"
	go.custom_minimum_size = Vector2(0, 40 if low else 48)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	go.disabled = not yes
	go.pressed.connect(func():
		var r := GameState.make_trade(_trade_club, _mine, _theirs)
		_notice = str(r["reason"])
		if bool(r["ok"]):
			_mine = []
			_theirs = []
		_build())
	# A PC has them all on one row, and a phone the two there are once they ask for a change.
	var one_row := _wide() or not counter.is_empty()
	if one_row:
		row.add_child(go)
	if row.get_child_count() > 0:
		v.add_child(row)
	else:
		row.free()
	if not one_row:
		v.add_child(go)
	return foot


## What it will cost you with your board to send a star to a rival.
func _rival_words(said: String, size: int) -> Control:
	var words := _para(said, size, UiKit.TEXT)
	words.name = "RivalWarning"
	return words


## Puts `words` about the deal under it on a phone's page, or in the `foot` on a PC.
func _say_under_deal(words: Control, foot: VBoxContainer) -> void:
	if _wide() or not is_instance_valid(_desk_words):
		foot.add_child(words)
		return
	_desk_words.visible = true
	_desk_words.add_child(words)


## One of the foot's lesser buttons.
func _foot_button(words: String, called: String, on_press: Callable) -> Button:
	var b := UiKit.edged(UiKit.btn(words, UiKit.BODY))
	b.name = called
	b.custom_minimum_size = Vector2(0, 40 if _wide() and _short_pc() else 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(on_press)
	return b


## Whose list is shown to add from, where one is shown at a time.
func _side_tabs() -> HBoxContainer:
	var sides := UiKit.hbox(UiKit.Space.TIGHT)
	for t in [["theirs", "Their list"], ["mine", "Our list"]]:
		var tb := UiKit.tab(str(t[1]), _trade_side == str(t[0]))
		tb.name = "TradeSide_" + str(t[0])
		tb.pressed.connect(func():
			_trade_side = str(t[0])
			_build())
		sides.add_child(tb)
	return sides


## A club's picks and players to add to its side of the deal: "mine" or "theirs".
func _trade_list(body: VBoxContainer, side: String) -> void:
	if side == "mine":
		_draft_picks(body, GameState.my_club, _mine, "Mine_")
		_pick_grid(body, GameState.my_list, GameState.my_club, _mine, "Mine_")
	else:
		_draft_picks(body, _trade_club, _theirs, "Their_")
		_pick_grid(body, GameState.season.lists.get(_trade_club, []), _trade_club, _theirs, "Their_")


## What every rival said when you asked around about one of your players (P-50), on a sheet:
## the clubs that would deal first, each with the way into the trade its answer fills in,
## then a line for each that would not.
func _show_asked() -> void:
	var p := GameState.list_player(_asked_id)
	if _asked_id == "" or p.is_empty():
		_asked_id = ""
		_asked = []
		return
	if is_instance_valid(_info_overlay):
		_close_info()
	var wide := _wide()
	var sheet := UiKit.modal_box(self, 1120.0 if wide else 560.0)
	_info_overlay = sheet["overlay"]
	_info_overlay.name = "AskSheet"
	UiKit.close_on_outside_tap(sheet)
	_info_overlay.tree_exited.connect(func():
		_asked_id = ""
		_asked = [], CONNECT_ONE_SHOT)
	var box: VBoxContainer = sheet["body"]
	box.name = "AskAnswers"
	var head := NameInk.label("Asked around about %s" % GameDB.player_display_name(p), _names(), UiKit.H2, UiKit.TEXT, true)
	head.name = "AskHead"
	box.add_child(head)
	# Seventeen clubs can answer: three across a low window, so the sheet has them all in sight.
	var three := wide and _short_pc() and UiKit.text_scale < 1.2
	var yes := _asked_grid(3 if three else (2 if wide else 1), UiKit.Space.CLOSE)
	# What a club said -> the clubs who said it, in the answers' own order: those who want him
	# but have nothing to swap, then those who don't.
	var near := {}
	var no := {}
	for row in _asked:
		var club := str(row["club"])
		if str(row["kind"]) != "no":
			yes.add_child(_asked_row(row, UiKit.SECONDARY if three else UiKit.BODY))
			continue
		var said := str(row["line"]).trim_prefix(GameDB.club_name(club) + ": ")
		var why := said.trim_prefix(NOT_KEEN)
		if why == said:
			why = said.substr(0, 1).to_upper() + said.substr(1)
			near[why] = near.get(why, []) + [club]
		else:
			no[why] = no.get(why, []) + [club]
	if yes.get_child_count() > 0:
		box.add_child(UiKit.lbl("What each club would give. Choose one to put its deal on the trade desk.", UiKit.SECONDARY, UiKit.TEXT))
	box.add_child(yes)
	for why in near:
		box.add_child(_not_keen(str(why), near[why], wide))
	if not no.is_empty():
		box.add_child(UiKit.subhead("Not interested"))
	for why in no:
		box.add_child(_not_keen(str(why), no[why], wide))
	UiParts.foot(sheet["footer"], null, [_close_button()], _wide())


## A club that would deal, as a row that puts its deal on the trade desk: its name, then what
## it would give, a line each ("Answer_<club>") at size `fs`, and what we would have to add.
func _asked_row(row: Dictionary, fs: int) -> UiParts.RowButton:
	var club := str(row["club"])
	var go := UiParts.RowButton.new()
	go.name = "AskTrade_" + club
	go.dress(UiKit.club_ink(club, UiKit.PANEL_ALT))
	go.least = 48.0
	go.row.add_child(UiKit.club_marker(club, 32.0))
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	go.row.add_child(v)
	v.add_child(UiKit.line(GameDB.club_name(club), fs, UiKit.TEXT, true))
	var lines := PackedStringArray()
	for id in row["theirs"]:
		lines.append(GameState._ask_name(str(id), "").strip_edges())
	for id in row["mine"]:
		if str(id) != _asked_id:
			lines.append("If we add %s" % GameState._ask_name(str(id)))
	var line := _why_para("\n".join(lines), club, fs, UiKit.TEXT)
	line.name = "Answer_" + club
	v.add_child(line)
	go.row.add_child(UiKit.chevron())
	NewsFront._ignore_mouse(go.row)
	UiKit.feel(go, "soft")
	go.pressed.connect(func():
		_trade_club = club
		_mine = (row["mine"] as Array).duplicate()
		_theirs = (row["theirs"] as Array).duplicate()
		# Forgotten now, not when the sheet has gone: the page rebuilt below would open it again.
		_asked_id = ""
		_asked = []
		_close_info()
		_to_top = ["trade", "trade_desk", "trade_theirs"]
		_build())
	return go


## The answers of a kind, `across` to a row.
static func _asked_grid(across: int, gap: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = across
	grid.add_theme_constant_override("h_separation", UiKit.Space.COLUMN)
	grid.add_theme_constant_override("v_separation", gap)
	return grid


## What GameState.ask_around() puts between a club that would not deal and why.
const NOT_KEEN := "not interested. "


## The clubs who gave the same reason for not wanting him: the reason once, then each club.
func _not_keen(why: String, clubs: Array, wide: bool) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "NotKeen"
	v.add_child(UiParts.point(_why_para(why, "", UiKit.BODY, UiKit.TEXT)))
	var grid := _asked_grid(4 if wide else 2, UiKit.Space.CLOSE)
	v.add_child(grid)
	for club in clubs:
		var one := UiKit.hbox(UiKit.Space.CLOSE)
		one.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		one.add_child(UiKit.club_marker(str(club), 22.0))
		var who := UiKit.fit_line(PackedStringArray([GameDB.club_name(str(club)), GameDB.club_short(str(club))]),
				UiKit.BODY, UiKit.club_ink(str(club)), true)
		who.name = "Answer_" + str(club)
		one.add_child(who)
		grid.add_child(one)
	return v


## An offer a rival club has put to us, in that club's colours: the same two boards as the
## deal, with Accept and No thanks. `on_sheet` it stands on the sheet itself, under its edge.
func _offer_card(i: int, on_sheet: bool) -> PanelContainer:
	var o: Dictionary = GameState.trade_offers[i]
	var club := str(o["club"])
	var card := UiParts.ask_card(GameDB.club_name(club), club)
	card.name = "Offer_%d" % i
	if on_sheet:
		var sb := card.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
		sb.bg_color = Color.TRANSPARENT
		sb.set_corner_radius_all(0)
		sb.set_content_margin_all(0)
		# Only a line over it: its boards reach the sheet's own edges.
		sb.set_border_width_all(0)
		sb.border_width_top = 1
		sb.content_margin_top = UiKit.SHEET_EDGE + UiKit.GAP
		card.add_theme_stylebox_override("panel", sb)
	var v := card.get_node("Words") as VBoxContainer
	v.add_child(_deal(o["take"], o["give"], club, false))
	var angry := ClubRivals.warning(GameState, club, o["take"])
	if angry != "":
		v.add_child(_rival_words(angry, UiKit.BODY))
	var row := UiKit.hbox(UiKit.GAP)
	v.add_child(row)
	# A story's offer can't be turned down: none taken, the best goes through when trades close
	# (LegacyRollover, director 2026-11-25).
	if str(o.get("canon", "")) == "":
		row.add_child(_foot_button("No thanks", "OfferDecline_%d" % i, func():
			GameState.decline_trade_offer(i)
			_build()))
	row.add_child(_foot_button("Accept", "OfferAccept_%d" % i, func():
		var said := str(GameState.accept_trade_offer(i)["reason"])
		_prune_trade()
		_answered(said)))
	return card


## One player who has asked to be traded: who he is, where he wants to go, and what can be
## done about it.
func _request_card(id: String) -> PanelContainer:
	var ask: Dictionary = GameState.trade_requests[id]
	var club := str(ask["club"])
	var p := _trade_man(id, club)
	var card := UiKit.card(UiKit.club_ink(club, UiKit.PANEL_ALT), UiKit.Space.ROOM)
	card.name = "Request_" + id
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	card.add_child(v)
	v.add_child(Deal.who(p, club, _identity(p), str(GameState.pot_view(p)["text"])))
	# His row names him and his club: the line goes on from there.
	var line := GameState.trade_request_line(id)
	var named := "%s (%s) has " % [GameDB.player_display_name(p), GameDB.club_name(club)]
	if MateMoves.full_price(str(ask["why"])):
		# Two men in the line: it keeps his name.
		line = line.replace(named, GameDB.player_display_name(p) + " has ")
	elif line.begins_with(named):
		line = "Has " + line.substr(named.length())
	# A raid (Raids): what stands between him and us, or who rang ours.
	var raid := Raids.yours(GameState)
	var lines := [line]
	if str(raid.get("id", "")) == id:
		lines = [Raids.wants_line(GameState, p), Raids.bid_line(GameState) if str(raid["how"]) == "front" else Raids.only_him_line(GameState)]
	elif str(Raids.theirs(GameState).get("id", "")) == id:
		lines = [Raids.on_you_line(GameState, p)]
	elif OffseasonCards.rung(GameState, id):
		lines = [OffseasonCards.wants_line(GameState, p)]
	for one in lines:
		v.add_child(_para(str(one), UiKit.BODY, UiKit.TEXT))
	if club != GameState.my_club:
		v.add_child(_foot_button("Trade for him", "RequestTrade", func():
			_close_info()
			_trade_club = club
			_theirs = [id]
			_mine = []
			_trade_side = "mine"
			_to_top = ["trade", "trade_desk", "trade_theirs"]
			_build()))
		return card
	if str(ask["why"]) == "story":
		return card
	var odds := UiKit.vbox(UiKit.Space.THIN)
	odds.name = "RequestOdds_" + id
	if not GameState.can_ask_to_stay(id):
		odds.add_child(UiKit.lbl("We talked. He still wants to leave.", UiKit.BODY, UiKit.TEXT, true))
		v.add_child(odds)
		return card
	v.add_child(_foot_button("Talk to him", "RequestTalk", func():
		var said := str(GameState.talk_into_staying(id)["reason"])
		_prune_trade()
		_answered(said)))
	v.add_child(odds)
	var chance := GameState.request_stay_chance(id)
	odds.add_child(UiParts.bar_row("One try", ("%d%% he stays" if UiParts.one_column() else "%d%% chance he stays") % chance, float(chance) / 100.0, UiKit.label_ink(), 56))
	var said := ["Opinion of you: %d out of 100." % GameState.opinion_of_you(id)]
	match str(ask["why"]):
		"home":
			said.append("Wanting to go home halves his chance.")
		"games":
			said.append("Wanting a game halves his chance.")
		"pay":
			said.append("Wanting more money halves his chance.")
		"brother":
			said.append("%s is harder to talk round because he wants to play with his brother." % GameDB.player_display_name(p))
		"mate":
			said.append("%s is harder to talk round because he wants to play with his best mate." % GameDB.player_display_name(p))
	said.append("If he says no, the offers still stand.")
	for one in said:
		odds.add_child(UiParts.point(UiKit.lbl(str(one), UiKit.SECONDARY, UiKit.TEXT)))
	return card


## A rival's group that has given up on its coach (Raids): what our list manager says, each
## of them we could go after with the odds his club keeps him, and, once one is picked, the
## two ways to do it with what each gives and costs.
func _raid_card(club: String) -> PanelContainer:
	var card := UiKit.card(UiKit.club_ink(club, UiKit.PANEL_ALT), UiKit.Space.ROOM)
	card.name = "Raid_" + club
	var v := UiKit.vbox(UiKit.GAP)
	card.add_child(v)
	var boss: Dictionary = Council.advisor_seats(GameState).get("list_manager", {})
	v.add_child(UiKit.lbl(str(boss.get("name", "List manager")) + (", list manager" if not boss.is_empty() else ""), UiKit.SECONDARY, UiKit.TEXT, true))
	v.add_child(_para(Raids.pitch(GameState, club), UiKit.BODY, UiKit.TEXT))
	for p in Raids.gettable(GameState, club):
		var id := str(p["id"])
		var b := UiParts.RowButton.new()
		b.name = "RaidMan_" + id
		b.dress(UiKit.club_ink(club, UiKit.PANEL_ALT), UiKit.PANEL_ALT, UiKit.Space.CLOSE)
		if _raid_id == id:
			UiKit.paint_choice(b, true)
		var row := UiKit.vbox(UiKit.Space.THIN)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(Deal.who(p, club, _identity(p), str(GameState.pot_view(p)["text"])))
		b.row.add_child(row)
		_let_taps_through(row)
		b.pressed.connect(func():
			_raid_id = "" if _raid_id == id else id
			_build())
		v.add_child(b)
		if _raid_id == id:
			v.add_child(_raid_ways(club, p))
	return card


## The two ways to go after `p`, each with what it gives and what it costs.
func _raid_ways(club: String, p: Dictionary) -> VBoxContainer:
	var id := str(p["id"])
	var them := GameDB.club_name(club)
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "RaidWays_" + id
	var chance := Raids.stay_chance(GameState, p)
	var who := GameDB.player_display_name(p)
	v.add_child(_para("If we go after %s, %s will try to talk him into staying. There's a %d%% chance that he stays at %s." % [who, them, chance, them], UiKit.BODY, UiKit.TEXT))
	for way in [["quiet", "Ring %s on the quiet" % who, ["If %s wants to leave, he'll ask to come to us and to no other club." % who,
			"%s will be angry with us, and won't trade us any other player this off-season, even if %s stays." % [them, who],
			"For the next few years, %s will want more from us in a trade than they would from another club. That includes a trade for %s." % [them, who],
			"If our own players ever turn on you, %s will be first in line to go after one of them." % them]],
			["front", "Ask %s first" % them, ["%s won't be angry with us, and will still trade us other players." % them,
			"If %s wants to leave, he'll ask for a trade to us or two other clubs. We'll have to make a better offer than those clubs do." % who]]]:
		var how := str(way[0])
		v.add_child(_foot_button(str(way[1]), "Raid_%s_%s" % [how, id], func():
			var said := str(Raids.go(GameState, club, id, how)["reason"])
			_raid_id = ""
			_prune_trade()
			_answered(said)))
		for one in way[2]:
			v.add_child(UiParts.point(UiKit.lbl(str(one), UiKit.SECONDARY, UiKit.TEXT)))
	return v


## A row's own parts don't take its taps.
static func _let_taps_through(c: Control) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k in c.get_children():
		if k is Control:
			_let_taps_through(k)


## The counter for this offer, worked out once per offer (it tries every
## one of your players and picks).
func _counter_for(club: String, mine: Array, theirs: Array) -> Dictionary:
	var key := "%s|%s|%s|%d" % [club, ",".join(mine), ",".join(theirs), GameState.my_list.size()]
	if key != _counter_key:
		_counter_key = key
		_counter = GameState.trade_counter(club, mine, theirs)
	return _counter


## Drop from the trade builder anyone (or any pick) that has since left the
## club offering it - released, or moved in an accepted trade - so no stale
## row blocks the next trade.
func _prune_trade() -> void:
	_mine = _mine.filter(func(id): return str(GameState._trade_assets([id], GameState.my_club)["code"]) == "")
	var club := _trade_club
	_theirs = _theirs.filter(func(id): return club != "" and str(GameState._trade_assets([id], club)["code"]) == "")


## Every other club to trade with, with where it is in its cycle, and on a PC its rating now
## and in three years; Back or a choice closes it.
func _trade_club_sheet(body: VBoxContainer) -> void:
	var wide := _wide()
	var picked := func(code: String):
		if code != _trade_club:
			_theirs = []
		_trade_club = code
		_choosing_club = false
		_to_top = ["trade_theirs"]
		_build()
	var says := func(code: String): return str(GameState.team_outlook(code).get("line", ""))
	if wide:
		body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(UiKit.section("Trade with"))
	body.add_child(Deal.club_choice(_trade_club, 2 if not wide else 4 if UiKit.view_width(self) >= 1200.0 else 3, picked, says if wide else Callable()))


## A club's tradeable draft picks, earliest first: its number on a plate (next year's has
## none yet), "2027 first round", and how the club got it: its own, or from whom and for
## what. A tap adds it or takes it out.
func _draft_picks(body: VBoxContainer, code: String, chosen: Array, prefix: String) -> void:
	var picks := GameState.club_picks(code)
	if picks.is_empty():
		return
	body.add_child(UiKit.subhead("Draft picks"))
	for pk in picks:
		var id := str(pk["id"])
		var b := UiParts.RowButton.new()
		b.name = prefix + id.replace(":", "_")
		b.dress(UiKit.club_ink(code, UiKit.PANEL_ALT), UiKit.PANEL_ALT, UiKit.Space.CLOSE)
		if chosen.has(id):
			UiKit.paint_choice(b, true)
		b.row.add_child(_pick_plate(pk))
		var v := UiKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.row.add_child(v)
		v.add_child(UiKit.lbl(_pick_label(pk), UiKit.BODY, UiKit.TEXT, true))
		var story := _para(GameState.pick_story(int(pk["year"]), int(pk["round"]), str(pk["origin"])), UiKit.SECONDARY, UiKit.TEXT)
		story.name = "PickStory_" + id.replace(":", "_")
		v.add_child(story)
		NewsFront._ignore_mouse(b.row)
		b.pressed.connect(_toggle.bind(chosen, id))
		body.add_child(b)


## A club's players to add, best first, as rows: a tap adds him or takes him out, his
## Profile at the end of the row opens his page. That key stands beside the row's button in the
## tree, not in it, where a tap on it would press the row as well.
func _pick_grid(body: VBoxContainer, list: Array, code: String, chosen: Array, prefix: String) -> void:
	body.add_child(UiKit.subhead("Players"))
	var sorted := list.duplicate()
	sorted.sort_custom(func(a, b):
		if int(Rating.ovr(a)) != int(Rating.ovr(b)):
			return int(Rating.ovr(a)) > int(Rating.ovr(b))
		return str(a["id"]) < str(b["id"]))
	for p in sorted:
		var id := str(p["id"])
		# Their players your challenge bars from coming to you: the tag stands under his
		# name, and he can't be added.
		var tag := Challenge.short_tag(GameState, p) if prefix == "Their_" else ""
		var status := tag if tag != "" else ("Untouchable" if GameState.is_untouchable(id) else "")
		var b := UiParts.player_row(p, code, _kind_age(p), status)
		b.name = prefix + id
		var stays := MateMoves.holds_tag(GameState, p) if status == "" else ""
		var sl: Label = null
		if stays != "":
			# A sentence, so it wraps under his name and leaves his ratings their room.
			sl = UiKit.lbl(stays, UiKit.SECONDARY, UiKit.TEXT)
			sl.name = "RowStays"
			sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			sl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if _wide():
				b.find_child("Who", true, false).add_child(sl)
		var pot := str(GameState.pot_view(p)["text"])
		if UiKit.text_scale > 1.0:
			# Larger words leave the plates no room beside his name: his figures go under it.
			b.find_child("Who", true, false).add_child(UiParts.fact_line([["OVR", str(int(Rating.ovr(p)))], ["POT", pot]]))
		else:
			b.row.add_child(Deal.plates(p, pot))
		if not _wide():
			_phone_pick(b, sl)
		if chosen.has(id):
			UiKit.paint_choice(b, true)
		var key := UiKit.text_action("Profile", UiKit.FINE)
		key.name = "Profile_" + id
		key.custom_minimum_size.x = maxf(NameLink.PROFILE_W if _wide() else PICK_KEY_W, key.get_combined_minimum_size().x)
		key.size_flags_horizontal = Control.SIZE_SHRINK_END
		key.add_theme_color_override("font_color", UiKit.MUTED)
		key.pressed.connect(func(): NameLink.open(b, id))
		b.inset(UiKit.Space.ROOM if _wide() else UiKit.Space.CLOSE, int(key.custom_minimum_size.x), UiKit.Space.CLOSE)
		b.disabled = tag != "" and not chosen.has(id)
		b.pressed.connect(_toggle.bind(chosen, id))
		var both := MarginContainer.new()
		both.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.add_child(b)
		both.add_child(key)
		body.add_child(both)


## On a phone, the least the Profile key at the end of a player's row is wide, and how wide his rating's plate.
const PICK_KEY_W := 44.0
const PICK_OVR_W := 42

## A player's row on a phone: its parts stand closer, so the longest position ("Inside midfielder,
## 26") and both ratings end before the Profile key, and `says` (null for none) runs under his name
## and his ratings, where his name's own column is too narrow for a sentence.
func _phone_pick(b: UiParts.RowButton, says: Label) -> void:
	b.row.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	var ovr := b.find_child("RowOvr", true, false) as Control
	if ovr != null:
		ovr.custom_minimum_size.x = UiKit.px(PICK_OVR_W)
	if says == null:
		return
	var him := UiKit.hbox(UiKit.Space.CLOSE)
	var lines := UiKit.vbox(UiKit.Space.THIN)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.alignment = BoxContainer.ALIGNMENT_CENTER
	for part in b.row.get_children().slice(1):
		part.reparent(him, false)
	lines.add_child(him)
	lines.add_child(says)
	for box in [him, lines]:
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.row.add_child(lines)


## Add or take out one player or pick; a side holds at most GameState.TRADE_MAX.
func _toggle(chosen: Array, id: String) -> void:
	if chosen.has(id):
		chosen.erase(id)
	elif chosen.size() < GameState.TRADE_MAX:
		chosen.append(id)
	_to_top = ["trade_desk"]
	_build()


## A draft pick's year and round; its number is on the plate beside it.
func _pick_label(pk: Dictionary) -> String:
	return "%d %s round" % [int(pk["year"]), ["first", "second", "third", "fourth"][clampi(int(pk["round"]) - 1, 0, 3)]]


## True on a PC (a roomy screen).
func _wide() -> bool:
	var w := UiKit.view_width(self)
	return ScreenLayout.roomy(w, UiKit.view_height(self))


## Every club's players by name from the season's lists (they follow trades), so
## a name in a sentence wears his club's colour (NameInk); made again on each build.
func _names() -> Dictionary:
	if _name_index.is_empty() and GameState.season != null:
		_name_index = NameInk.from_lists(GameState.season.lists)
	return _name_index


## A line naming a rival club: the club's name in its ink, players' names in
## theirs (NameInk).
func _why_para(text: String, club: String, size: int, colour: Color) -> Control:
	var index: Dictionary = _names().duplicate()
	if club != "":
		index[GameDB.club_name(club)] = club
	var l := NameInk.label(text, index, size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


## The cap room in the off-season heading. Over the cap says so in words, not
## in BAD alone: money() never goes below $0k.
static func cap_room_words(room: int) -> String:
	if room >= 0:
		return "cap room %s" % Contracts.money(room)
	return "over the cap by %s" % Contracts.money(-room)


## What an offer leaves under the cap, in words: "none, $120k over the cap".
static func room_after_words(room_after: int) -> String:
	if room_after >= 0:
		return Contracts.money(room_after)
	return "none, %s over the cap" % Contracts.money(-room_after)


## A wrapping paragraph with club names in their ink.
func _para(text: String, size: int, colour: Color) -> Control:
	var l := NameInk.label(text, _names(), size, colour)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


# -- A PC (UI batch 5, director's board A): Contracts is the list of players to
# decide on, and the picked one's card beside it; the whole list is its own tab.
# Nothing scrolls: both fill the room under the tabs.

## A short PC window (960 x 540): its controls stay a finger's 44 units. A
## full one draws a unit as 1.5 px, so 36 units is 54 px.
func _short_pc() -> bool:
	return UiKit.view_height(self) < 640.0


## A tap target's height on a PC.
func _tap_h() -> int:
	return 44 if _short_pc() else 36


## The height under the tabs. Until the first layout measures it, the top bar and the row
## of tabs with the cap are taken as 132 units with the page's margins.
func _room_now() -> float:
	return _room if _room > 0.0 else UiKit.view_height(self) - 132.0


## A page that fits its window is drawn again when the room it was drawn for turns out
## different. Measured a frame later, once the rows over it have settled: a size on the way
## there would draw it again for ever.
func _fit_room(sc: ScrollContainer, used: float) -> void:
	_room_used = used
	sc.resized.connect(func():
		if is_inside_tree() and not _measuring:
			_measuring = true
			get_tree().process_frame.connect(_measure_room, CONNECT_ONE_SHOT))


## Draws the page for the room it really has, when that is not the room it was drawn for.
func _measure_room() -> void:
	_measuring = false
	if _room_used <= 0.0 or not is_instance_valid(_scroll_box) or _scroll_box.size.y <= 0.0 \
			or absf(_scroll_box.size.y - _room_used) <= 1.0:
		return
	_room = _scroll_box.size.y
	_build()


## Who Contracts decides on: out of contract first, then the retiring.
func _to_decide() -> Array:
	var out: Array = []
	for p in Contracts.expiring(GameState.my_list).filter(func(q): return not GameState.retiring_now(q)):
		out.append({"p": p, "retire": {}})
	for r in GameState.retiring_players():
		out.append({"p": r["p"], "retire": r})
	return out


## Where he stands, in a few words for his row in the list, and their ink.
func _status(e: Dictionary) -> Array:
	var p: Dictionary = e["p"]
	var r: Dictionary = e["retire"]
	if not r.is_empty():
		var talk: Dictionary = r["talk"]
		if not talk.is_empty() and bool(talk["stays"]):
			return ["Going around again", UiKit.GOOD]
		return ["Retiring", UiKit.TEXT]
	if bool(p.get("resigned", false)):
		return ["Re-signed", UiKit.GOOD]
	var talks: Dictionary = p.get("talks", {})
	if bool(talks.get("walked", false)):
		return ["Talks broke down", UiKit.BAD]
	var want := Contracts.wants(p, GameState.resign_off(GameState.my_club, p))
	return ["wants %s for %s" % [Contracts.money(int(want["salary"])), _seasons(int(want["years"]))], UiKit.TEXT]


## Contracts on a PC: this year's list problem, the players to decide on in as many columns
## as the room needs, and the picked man's card beside them.
func _contracts_pc(body: VBoxContainer) -> void:
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", UiKit.GAP)
	var above := 0.0
	var whole := UiKit.view_width(self) - 2.0 * UiKit.Space.PAD
	if GameState.offseason_open():
		body.add_child(_list_brief(true))
		above += _brief_h(whole) + UiKit.GAP
	_compensation_lines(body)
	above += (body.get_child_count() - (1 if above > 0.0 else 0)) * (UiKit.px(UiKit.SECONDARY) * 1.35 + UiKit.GAP)
	var all := _to_decide()
	if all.is_empty():
		body.add_child(UiKit.lbl("Nobody is out of contract this year.", UiKit.BODY, UiKit.TEXT))
		return
	var ids := all.map(func(e): return str(e["p"]["id"]))
	# The first man still to sign, unless the coach picked someone.
	if not ids.has(_pick_id):
		_pick_id = str(all[0]["p"]["id"])
		for e in all:
			if (e["retire"] as Dictionary).is_empty() and not bool(e["p"].get("resigned", false)):
				_pick_id = str(e["p"]["id"])
				break
	var short := _short_pc()
	var split := UiKit.hbox(UiKit.Space.COLUMN)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(split)
	# As many rows to a column as the room holds: tall ones with his ratings when one column
	# is enough, else shorter ones side by side.
	var room := _room_now() - above
	var tall := 56.0 * UiKit.text_scale + UiKit.Space.TIGHT
	var rich := not short and all.size() * tall <= room
	var row_h := tall if rich else _decide_h() + UiKit.Space.TIGHT
	var per_col := maxi(1, int(floor((room + UiKit.Space.TIGHT) / row_h)))
	var cols := int(ceil(float(all.size()) / float(per_col)))
	# No more columns than leave what each man wants whole: the page goes on instead.
	var share := 1.35 if UiKit.text_scale < 1.2 else 1.55
	whole -= UiKit.Space.COLUMN
	var list_w := whole / (1.0 + share)
	cols = mini(cols, maxi(1, int((list_w + UiKit.GAP) / (DECIDE_W * UiKit.text_scale + UiKit.Space.GUTTER + UiKit.GAP))))
	per_col = int(ceil(float(all.size()) / float(cols)))
	_decide_long = per_col * row_h - UiKit.Space.TIGHT > room
	# A very wide window gives his card what the rows have no use for.
	share = maxf(share, whole / ((DECIDE_MOST if cols == 1 else DECIDE_MOST * 0.7) * cols * UiKit.text_scale) - 1.0)
	# They grow into what the longest column leaves of it.
	var grown := minf(floorf((room + UiKit.Space.TIGHT) / per_col) - UiKit.Space.TIGHT, (76.0 if rich else 64.0) * UiKit.text_scale)
	var list := UiKit.hbox(UiKit.GAP)
	list.name = "DecideList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(list)
	for c in cols:
		var col := UiKit.vbox(UiKit.Space.TIGHT)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(col)
		for i in range(c * per_col, mini(all.size(), (c + 1) * per_col)):
			var man := _decide_row(all[i], rich, cols == 1 and (UiKit.text_scale <= 1.2 or UiKit.view_width(self) >= 900.0))
			man.least = maxf(man.least, grown / UiKit.text_scale)
			col.add_child(man)
	var pane := UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM if short else UiKit.Space.PAD)
	pane.name = "DecideCard"
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.size_flags_stretch_ratio = share
	split.add_child(pane)
	var pv := UiKit.vbox(UiKit.GAP)
	pane.add_child(pv)
	var pad := 2.0 * (UiKit.Space.ROOM if short else UiKit.Space.PAD)
	for e in all:
		if str(e["p"]["id"]) == _pick_id:
			_decide_man(e, pv, whole * share / (1.0 + share) - pad - UiKit.SCROLL_RAIL)


## The picked man on a PC, on a card `room` wide. Who he is and his money, with what can be done
## about it, stand still; under them his ratings, how he is going and what happens if we leave
## him, which go up and down only when there is more than the window holds. A full window has
## those in two columns down to the card's foot, a short one his ratings over the rest.
func _decide_man(e: Dictionary, pv: VBoxContainer, room: float) -> void:
	var p: Dictionary = e["p"]
	var id := str(p["id"])
	var short := _short_pc()
	var retiring := not (e["retire"] as Dictionary).is_empty()
	var pot := str(int(p.get("potential", Rating.ovr(p))))
	var state := GameState.development_state(p)
	var games := [_games_line(p)] if retiring else []
	if short:
		pv.add_theme_constant_override("separation", UiKit.Space.CLOSE)
		pv.add_child(Deal.who(p, GameState.my_club, _identity(p) + games + [state], pot))
	else:
		var head := UiParts.player_head(p, GameState.my_club, Roles.label(p), pot, [
				_named(UiKit.lbl(state, UiKit.BODY, UiKit.TEXT, true), "DecideDevelopment"),
				UiKit.lbl(", ".join(PackedStringArray(["%d years old" % int(p.get("age", 0))] + games)), UiKit.BODY, UiKit.TEXT)])
		head.find_child("ProfileName", true, false).name = "PlayerName_" + id
		pv.add_child(NameLink.tappable(head, id))
	var said := UiKit.vbox(UiKit.Space.CLOSE)
	var with_us := _with_us_figure(p) if short else null
	if retiring:
		said.name = "Retiring_" + id
		_retiring_parts(e["retire"], said, 44)
	else:
		var row := UiKit.hbox(UiKit.Space.TIGHT)
		row.name = "Contract_" + id
		if _contract_parts(p, row, said, 44):
			var figures := _pay_pairs(p, UiKit.SCORE)
			if with_us != null:
				figures.append(with_us)
				with_us = null
			pv.add_child(Deal.card_foot(figures, row))
		else:
			pv.add_child(row)
	var more := UiKit.vbox(UiKit.Space.CLOSE if short else UiKit.GAP)
	more.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(UiKit.scroll(more))
	var his := more
	if not short:
		var split := UiKit.hbox(UiKit.Space.GUTTER)
		split.size_flags_vertical = Control.SIZE_EXPAND_FILL
		more.add_child(split)
		his = UiKit.vbox(UiKit.Space.ROOM)
		his.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.add_child(his)
		var right := UiKit.vbox(0)
		# Wide enough for the longest rating's name in each of its two columns.
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var ratio := 1.3 if UiKit.text_scale < 1.2 else 1.9
		right.size_flags_stretch_ratio = ratio
		split.add_child(right)
		# A wider window has more of them across, so a figure stays by the name it belongs to.
		_ratings_grid(right, p, _ratings_across((room - UiKit.Space.GUTTER) * ratio / (1.0 + ratio)))
	if said.get_child_count() > 0:
		his.add_child(said)
	else:
		said.free()
	if short:
		if with_us != null:
			his.add_child(with_us)
		_ratings_grid(his, p, _ratings_across(room))
	if not retiring and GameState.offseason_open():
		his.add_child(_unsigned_rule())
	var block := PlayerSheet.with_us_block(p)
	if short and block != null:
		# His games and goals stand by his pay: what else we remember of him stays.
		for called in ["WithUsTitle", "WithUsHead"]:
			block.get_node(called).free()
		block.name = "WithUsMore"
		if block.get_child_count() == 0:
			block.free()
			block = null
	if block != null:
		his.add_child(block)
	var season := _his_season(p, _ratings_across(room) if short else 1)
	if season != null and not short:
		season.size_flags_vertical = Control.SIZE_EXPAND_FILL
		his.add_child(season)
	var form := _form_line(p)
	if form != null:
		his.add_child(form)
	if season != null and short:
		# A short window has it where all that has to be here leaves it room.
		var spare := UiParts.FitRows.new()
		spare.add_child(season)
		his.add_child(spare)


## The most width a row of that list has a use for, before the text size.
const DECIDE_MOST := 600.0
## The men of a line, in a sentence.
const LINE_MEN := {"MID": "midfielders", "DEF": "defenders", "FWD": "forwards", "RUCK": "rucks"}


## His season as his profile has it (PlayerProfile.production): what he does a game in his
## position, each figure as a bar against the best of our players in it, `across` of them to a
## row. Null without one.
func _his_season(p: Dictionary, across := 1) -> Control:
	var prod := PlayerProfile.production(p)
	var items: Array = prod.get("items", [])
	if items.is_empty():
		return null
	var role := str(p.get("role", ""))
	var best := {}
	for q in GameState.my_list:
		if str(q.get("role", "")) == role:
			for it in PlayerProfile.production(q).get("items", []):
				best[it[1]] = maxf(float(best.get(it[1], 0.0)), float(it[0]))
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "DecideSeason"
	var said := str(prod["title"]).split(", ")
	var head := UiKit.hbox(UiKit.GAP)
	v.add_child(head)
	head.add_child(UiKit.line(said[0], UiKit.BODY, UiKit.TEXT, true))
	if said.size() > 1:
		head.add_child(UiKit.line("a game, over %s" % said[1], UiKit.SECONDARY, UiKit.TEXT))
	var rows: Container = v if across == 1 else _small_grid(across, _ratings_gap())
	for it in items:
		var word := str(it[1])
		var called := word.left(1).to_upper() + word.substr(1)
		var share := float(it[0]) / maxf(0.1, float(best.get(word, it[0])))
		var row: Control = UiParts.bar_row(called, str(it[0]), share, UiKit.AUTO_COLOUR, 118.0) if across == 1 \
				else Deal.share_line(called, str(it[0]), share, UiKit.label_ink())
		if across == 1:
			# Down a column they share the height there is.
			row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		rows.add_child(row)
	if rows != v:
		v.add_child(rows)
	# On one line on a short window: out of sight a wrapped one never learns how tall it is, and
	# FitRows asks.
	var against := "Each bar is against the best of our %s." % str(LINE_MEN.get(role, "players"))
	v.add_child(UiKit.lbl(against, UiKit.SECONDARY, UiKit.TEXT) if across == 1 else UiKit.line(against, UiKit.SECONDARY, UiKit.TEXT))
	return v


## A grid for figures on small lines over their bars, `across` of them to a row, `gap` apart.
static func _small_grid(across: int, gap: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = across
	grid.add_theme_constant_override("h_separation", gap)
	grid.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	return grid


## His games and goals for us as a figure over the year he came ("222 games, 16 goals"),
## beside his pay. Null for a man yet to play for us.
func _with_us_figure(p: Dictionary) -> Control:
	var head := Remembered.head(GameState.with_us(p))
	if head == "":
		return null
	var v := UiKit.vbox(0)
	v.name = "ProfileWithUs"
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_child(UiKit.line(head.get_slice(": ", 1).trim_suffix("."), UiKit.SECONDARY, UiKit.TEXT, true))
	v.add_child(UiKit.line("With us " + head.get_slice(": ", 0).to_lower(), UiKit.FINE, UiKit.MUTED))
	return v


## `c`, named.
static func _named(c: Control, called: String) -> Control:
	c.name = called
	return c


## His match ratings this season in words, null when he has played none.
func _form_line(p: Dictionary) -> Control:
	var form := ReservesForm.profile_lines(GameState.form_log, GameState.reserves_log, str(p.get("id", "")))
	if form.is_empty():
		return null
	return _named(UiKit.lbl("Match ratings. " + " ".join(form), UiKit.SECONDARY, UiKit.TEXT), "DecideForm")


## Whether his ratings are set small, each a line over its bar: on a short window, larger text
## aside.
func _ratings_small() -> bool:
	return _short_pc() and UiKit.text_scale < 1.2


## The room between two ratings side by side.
func _ratings_gap() -> int:
	if not _ratings_small():
		return UiKit.Space.WIDE
	return UiKit.Space.LOOSE if UiKit.text_scale <= 1.0 else UiKit.Space.ROOM


## How many of his ratings stand side by side in `room`: as many as hold the longest name whole
## with its figure.
func _ratings_across(room: float) -> int:
	var small := _ratings_small()
	var fs := UiKit.SECONDARY if small else UiKit.BODY
	var least := 0.0
	for r in PlayerSheet.ATTR_ROWS:
		least = maxf(least, UiKit.FONT.get_string_size(str(r[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x)
	least = ceilf(least) + UiKit.mark_w("99", fs) + (UiKit.Space.TIGHT if small else UiKit.Space.CLOSE)
	return clampi(int((room + _ratings_gap()) / (least + _ratings_gap())), 2, 3 if small else 5)


## Every rating as a bar with its figure, `across` of them to a row, as his profile has them. A
## full window's rows share the height there is.
func _ratings_grid(pv: VBoxContainer, p: Dictionary, across: int) -> void:
	var attr: Dictionary = p.get("attr", {}) if p.get("attr") is Dictionary else {}
	if attr.is_empty():
		return
	var small := _ratings_small()
	var grid := _small_grid(across, _ratings_gap())
	grid.name = "DecideRatings"
	if not small:
		grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	if not _short_pc():
		grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(grid)
	var rows: Array = PlayerSheet.ATTR_ROWS.duplicate()
	rows.append(["leadership", "Leadership"])
	for r in rows:
		var v := float(Leadership.of(p)) if r[0] == "leadership" else float(attr.get(r[0], 0.0))
		var cell: Control = Deal.rating_line(str(r[1]), int(round(v)), PlayerSheet.attr_colour(v)) if small \
				else UiParts.stat_cell(str(r[1]), str(int(round(v))), v / 100.0, PlayerSheet.attr_colour(v))
		cell.name = "Rating_" + str(r[0])
		if not _short_pc():
			cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(cell)


## What a short row in that list needs across for his words and his rating, before the text size.
const DECIDE_W := 116.0


## The least height of a short row in that list: a finger's, or what its two lines of larger
## words take.
static func _decide_h() -> float:
	return maxf(44.0, UiKit.BOLD.get_height(UiKit.px(UiKit.BODY)) + UiKit.FONT.get_height(UiKit.px(UiKit.SECONDARY)) + 2.0 * UiKit.Space.TIGHT)


## One man in the list: a tap shows his card. A tall row (`rich`) has who he is and his
## ratings; a short one his name over where he stands, with what kind of player he is at its
## end where the row is `roomy`, and his rating.
func _decide_row(e: Dictionary, rich: bool, roomy: bool) -> UiParts.RowButton:
	var p: Dictionary = e["p"]
	var on := str(p["id"]) == _pick_id
	var st := _status(e)
	var face := UiKit.SURFACE if on else UiKit.PANEL_ALT
	var ink := UiKit.club_ink(GameState.my_club, face)
	var b: UiParts.RowButton
	if rich:
		b = UiParts.player_row(p, GameState.my_club, " · ".join(PackedStringArray(_identity(p))), str(st[0]), st[1])
		b.row.add_child(Deal.plates(p, "" if not (e["retire"] as Dictionary).is_empty() else str(int(p.get("potential", Rating.ovr(p))))))
	else:
		b = UiParts.RowButton.new()
		b.least = _decide_h() / UiKit.text_scale
		if roomy:
			b.row.add_child(UiParts.guernsey(int(p.get("num", 0)), ink))
		var v := UiKit.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.row.add_child(v)
		# What he wants stays whole in a narrow column: "$1.00m for 3 seasons", "$1.00m, 3 seasons".
		var wants := str(st[0]).trim_prefix("wants ")
		var stands := UiKit.fit_line(PackedStringArray([str(st[0]), wants, wants.replace(" for ", ", ")]), UiKit.SECONDARY, st[1])
		for l in [UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY), stands]:
			(l as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		if roomy:
			var kind := UiKit.line(_kind_age(p), UiKit.SECONDARY, UiKit.TEXT)
			kind.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			kind.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.row.add_child(kind)
		var ovr := UiKit.figure(str(int(Rating.ovr(p))), UiKit.H2)
		ovr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.row.add_child(ovr)
	b.dress(ink, face, UiKit.Space.CLOSE if rich or UiKit.text_scale <= 1.0 else UiKit.Space.TIGHT)
	b.name = "Decide_" + str(p["id"])
	b.pressed.connect(func():
		_pick_id = str(p["id"])
		_build())
	return b


# -- Our whole list, by salary: a tab of its own on a PC, in columns whose rows spread to the
# height so it neither scrolls nor ends half way down; a sheet on a phone.

## Our list on a PC: the list by salary in three columns, its rows spread to fill the room. A
## wider window says what kind of player each is too, and a very wide one has four columns; a
## small one in the largest text has two.
func _whole_list(body: VBoxContainer) -> void:
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sorted := _by_salary()
	var short := _short_pc()
	var page := UiKit.view_width(self) - 2.0 * UiKit.Space.PAD
	var between := float(UiKit.Space.APART if not short else UiKit.Space.WIDE if page > 900.0 else UiKit.Space.PAD)
	var whole := _list_wide(_list_widths(short, UiKit.BODY) + _list_who(UiKit.BODY))
	var cols := clampi(int((page + between) / (whole + between)), 3, 4)
	# A surname is never cut: three columns too narrow for the longest are two, and the page scrolls.
	var third := (page - between * 2.0) / 3.0
	if cols == 3 and _list_wide(_list_widths(short, UiKit.SECONDARY) + [_widest_surname()]) > third:
		cols = 2
	var per := int(ceil(float(sorted.size()) / float(cols)))
	var head_h := 24.0 * UiKit.text_scale
	var row_h := clampf(floor((_room_now() - head_h - UiKit.Space.TIGHT) / float(maxi(1, per))), 32.0 if cols == 2 else 20.0, 44.0)
	_list_long = head_h + row_h * per > _room_now()
	if _list_long:
		page -= UiKit.Space.PAD
	var fs := UiKit.SECONDARY if short and row_h < 32.0 else UiKit.BODY
	var widths := _list_widths(short, fs)
	# A row wider than its words need keeps his figures by his name, what kind of player he is
	# between them where that fits, and leaves the rest at its end.
	var who := _list_who(fs)
	var room := floorf((page - between * (cols - 1)) / cols)
	if _list_wide(widths + who) > room:
		who.resize(1)
		who[0] = minf(who[0], room - _list_wide(widths) - UiKit.GAP)
	var h := UiKit.hbox(int(between))
	h.name = "WholeList"
	body.add_child(h)
	for c in cols:
		var col := UiKit.vbox(0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(col)
		col.add_child(_list_head(widths, who))
		for i in range(c * per, mini(sorted.size(), (c + 1) * per)):
			col.add_child(_list_row(sorted[i], row_h, fs, widths, who))


## Our players, the highest paid first.
func _by_salary() -> Array:
	var sorted := GameState.my_list.duplicate()
	sorted.sort_custom(func(a, b): return int(a.get("salary", 0)) > int(b.get("salary", 0)))
	return sorted


## Our whole list on a phone: a sheet of every player, the highest paid first.
func _show_list() -> void:
	var box := UiKit.modal_box(self, 460.0)
	_info_overlay = box["overlay"]
	_info_overlay.name = "ListSheet"
	UiKit.close_on_outside_tap(box)
	var v: VBoxContainer = box["body"]
	v.add_theme_constant_override("separation", 0)
	var title := UiKit.sheet_title("Our whole list")
	(box["outer"] as Control).add_child(title)
	(box["outer"] as Control).move_child(title, 0)
	v.add_child(UiKit.lbl("Highest paid first. %s a name for his profile." % ScreenLayout.tap_word(), UiKit.SECONDARY, UiKit.TEXT))
	v.add_child(UiKit.spacer(UiKit.GAP))
	var widths := _list_widths(true, UiKit.BODY)
	if UiKit.text_scale > 1.2:
		# Large type: what is left of his contract goes under his name, which then has the line.
		widths.resize(2)
	v.add_child(_list_head(widths))
	var sorted := _by_salary()
	for p in sorted:
		v.add_child(_list_row(p, 40.0, UiKit.BODY, widths))
	UiParts.foot(box["footer"], null, [_close_button()], false)


## How wide our list's figures are at the normal text size: rating, pay, what is left of his
## contract.
const LIST_W := [[28, 52, 86], [40, 64, 112]]
## The words over them.
const LIST_HEADS := ["OVR", "Pay", "Contract"]


## How wide each of those is, for figures at size `fs`: set columns at the normal text size, and
## as wide as the widest in them at a larger one, where the names need the rest.
func _list_widths(tight: bool, fs: int) -> Array:
	var out: Array = (LIST_W[0 if tight else 1] as Array).map(func(w): return float(w))
	var faces := [[UiKit.FONT, fs], [UiKit.BOLD, fs], [UiKit.BOLD, UiKit.SECONDARY]]
	if UiKit.text_scale <= 1.0:
		out[2] = maxf(out[2], ceilf(UiKit.BOLD.get_string_size("out of contract", HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.SECONDARY).x))
		return out
	for k in faces.size():
		var said := [[LIST_HEADS[k], UiKit.FONT, UiKit.FINE]]
		for p in GameState.my_list:
			said.append([_list_cells(p)[k]] + faces[k])
		out[k] = 0.0
		for one in said:
			out[k] = maxf(out[k], ceilf((one[1] as Font).get_string_size(str(one[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(one[2])).x))
	return out


## How wide the names on our list are at size `fs`, and what kind of player each is beside them.
func _list_who(fs: int) -> Array:
	var out := [0.0, 0.0]
	for p in GameState.my_list:
		out[0] = maxf(out[0], ceilf(UiKit.BOLD.get_string_size(GameDB.player_display_name(p), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x))
		out[1] = maxf(out[1], ceilf(UiKit.FONT.get_string_size(_kind_age(p), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x))
	return out


## How wide the longest surname on our list is in the smallest type a name there shrinks to.
func _widest_surname() -> float:
	var out := 0.0
	for p in GameState.my_list:
		out = maxf(out, ceilf(UiKit.BOLD.get_string_size(UiKit.name_forms(GameDB.player_display_name(p))[-1],
				HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(UiKit.SECONDARY)).x))
	return out


## How wide a row of our list is with columns of those widths.
static func _list_wide(widths: Array) -> float:
	return widths.reduce(func(sum: float, w: float) -> float: return sum + w + UiKit.GAP, -float(UiKit.GAP))


## What kind of player he is and how old, "Inside midfielder, 24".
static func _kind_age(p: Dictionary) -> String:
	return "%s, %d" % [Roles.label(p), int(p.get("age", 0))]


## What stands beside a name on our list: his rating, his pay and what is left of his contract.
## The season just played still counts in contract_years until the rollover (Re-signed says
## years - 1 too).
static func _list_cells(p: Dictionary) -> Array:
	var left := int(p.get("contract_years", 1)) - 1
	return [str(int(Rating.ovr(p))), Contracts.money(int(p.get("salary", 0))), "out of contract" if left <= 0 else "%s left" % _seasons(left)]


## The headings over our list, a column each for the figures it has `widths` for. `who` is how
## wide the names are, and what kind of player each is where the row says it; without them the
## names have what the figures leave.
func _list_head(widths: Array, who := []) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = "ListHeads"
	h.custom_minimum_size.y = 24.0 * UiKit.text_scale
	for k in maxi(1, who.size()):
		var l := UiKit.line(["Player", "Position, age"][k], UiKit.FINE, UiKit.MUTED)
		_list_place(l, who, k)
		h.add_child(l)
	for k in widths.size():
		var l := UiKit.line(LIST_HEADS[k], UiKit.FINE, UiKit.MUTED)
		l.custom_minimum_size.x = widths[k]
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if k < 2 else HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
	for l in h.get_children():
		(l as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return h


## Gives column `k` of the words before our list's figures its width, or the row's spare room.
static func _list_place(c: Control, who: Array, k: int) -> void:
	if who.is_empty():
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	else:
		c.size_flags_horizontal = Control.SIZE_FILL
		c.custom_minimum_size.x = who[k]


## One player of our list: his name (a tap opens his profile), rating, pay and what is left
## of his contract, over a hairline. With no
## width for the last of them in `widths` it goes under his name; `who` is as in _list_head().
func _list_row(p: Dictionary, row_h: float, fs: int, widths: Array, who := []) -> Control:
	var row := Deal.ShareRow.new()
	row.custom_minimum_size.y = row_h
	var h := UiKit.hbox(UiKit.GAP)
	row.add_child(h)
	var cells := _list_cells(p)
	# A man out of contract is the one to act on: his line's end stands out from the rest.
	var ends := int(p.get("contract_years", 1)) <= 1
	var called := UiKit.person_line(GameDB.player_display_name(p), fs)
	called.name = "ListName_" + str(p["id"])
	called.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if widths.size() < cells.size():
		var v := UiKit.vbox(0)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(called)
		v.add_child(UiKit.line(str(cells[-1]), UiKit.SECONDARY, UiKit.HEAD if ends else UiKit.MUTED, ends))
		row.add_theme_constant_override("margin_top", UiKit.Space.THIN)
		row.add_theme_constant_override("margin_bottom", UiKit.Space.CLOSE)
		h.add_child(v)
	else:
		_list_place(called, who, 0)
		h.add_child(called)
	NameLink.tappable(called, str(p["id"]))
	if who.size() > 1:
		var kind := UiKit.line(_kind_age(p), UiKit.SECONDARY, UiKit.TEXT)
		kind.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_list_place(kind, who, 1)
		h.add_child(kind)
	for k in widths.size():
		var ink := UiKit.TEXT if k < 2 else UiKit.HEAD if ends else UiKit.MUTED
		var l := UiKit.line(str(cells[k]), fs if k < 2 else UiKit.SECONDARY, ink, k == 1 or (k == 2 and ends))
		l.custom_minimum_size.x = widths[k]
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if k < 2 else HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
	return row
