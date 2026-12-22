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
## The tab the scroll belongs to.
var _scroll_tab := ""
## Each tab's scroll place, kept across rebuilds.
var _scroll_positions := {}
## The draft gate's Delist: open Contracts scrolled to "Out of contract" (once).
var _land_on_expiring := false
## A PC's Contracts: the man whose card shows beside the list.
var _pick_id := ""
## A short PC's Contracts card: "contract" (what he wants and the buttons) or
## "ratings" (his time with us and every rating); it stays put as he picks men.
var _card_stage := "contract"
## The height under the tabs as last laid out (0 until then): a PC's Contracts
## and Our list fill it rather than scroll.
var _room := 0.0
## The release confirm while it is open.
var _release_overlay: Control
## The contract talks sheet while it is open, and its parts (UiKit.modal_box).
var _talk_overlay: Control
var _talk_box := {}
## The salary cap or whole list sheet while it is open.
var _info_overlay: Control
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
	if is_instance_valid(_scroll_box):
		_scroll_positions[_scroll_tab] = UiKit.scroll_place(_scroll_box)
	UiKit.clear(_root)
	var wide := _wide()
	# The whole list is a tab of its own on a PC, and a sheet from Contracts on a phone.
	if _tab == "list" and not wide:
		_tab = "contracts"
	var bar := UiKit.top_bar("Off-season", true)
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
	var body := UiKit.vbox(UiKit.Space.CLOSE)
	_scroll_box = UiKit.scroll(body)
	_scroll_tab = _tab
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
		"budget":
			_budget(body)
	UiKit.restore_scroll(_scroll_box, int(_scroll_positions.get(_tab, 0)))
	if wide and _tab in ["contracts", "list"]:
		# These pages fit their window. A scroll bar would take 10 px of width, rewrap the card's
		# words and grow the page past the window it fitted.
		_scroll_box.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		_fit_room(_scroll_box, _room_now())
	if _land_on_expiring and _tab == "contracts":
		_land_on_expiring = false
		# A PC opens Contracts on the first man out of contract already.
		if not wide:
			_scroll_to_expiring.call_deferred(_scroll_box, body)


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
				FirstVisitIntro.show_if_due(self, "trade"))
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
	var word := UiKit.line("over the cap" if over else "cap room", UiKit.BODY, UiKit.BAD if over else UiKit.TEXT, true)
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
		bar.size_flags_stretch_ratio = 1.4
		b.row.add_child(bar)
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


## Closes the salary cap or whole list sheet.
func _close_info() -> void:
	if is_instance_valid(_info_overlay):
		_info_overlay.queue_free()
	_info_overlay = null


## A PC: what you just did, and its Undo, stand in the title's row at the right, so a signing
## never pushes the page down. The same room at the left keeps the title in the middle.
func _news_in_bar(bar: HBoxContainer) -> void:
	if _notice == "" and GameState.recruit_undo_last().is_empty():
		return
	var w := clampf(UiKit.view_width(self) / 2.0 - 160.0, 240.0, 460.0)
	var news := UiKit.hbox(UiKit.Space.ROOM)
	news.name = "HeadNews"
	news.custom_minimum_size.x = w
	_news(news)
	bar.add_child(news)
	var even := Control.new()
	even.custom_minimum_size.x = w
	bar.add_child(even)
	bar.move_child(even, 1)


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
	DepartmentMoney.fill(body, _wide(), _change_budget, _ask_board)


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
	var figures := _contract_parts(p, row, v, 44)
	v.add_child(Deal.card_foot(figures, row) if not figures.is_empty() else row)
	return card


## What he is on now and what he wants, as two figures.
func _pay_pairs(p: Dictionary) -> Array:
	var want := Contracts.wants(p)
	return [Deal.pay(Contracts.money(int(p.get("salary", 0))), "On now"),
			Deal.pay(Contracts.money(int(want["salary"])), "Wants, %s" % _seasons(int(want["years"])))]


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
		var ask := UiKit.btn("Ask him to go around again", UiKit.BODY)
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
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.name = "UnsignedRule"
	v.add_child(UiKit.lbl("If we leave him unsigned", UiKit.BODY, UiKit.TEXT, true))
	var how := ["One of our best 23 tests free agency. Our offer stands at his asking price. Rivals can beat it.",
			"Any other player re-signs for two seasons if the cap allows."]
	if not EraRules.on("free_agency", GameState.season_year):
		how = ["He re-signs for two seasons if the cap allows; if it doesn't, he is delisted.", "Free agency starts in 2012."]
	for line in how:
		v.add_child(UiParts.point(UiKit.lbl(str(line), UiKit.SECONDARY, UiKit.TEXT)))
	return v


## A man out of contract, on a phone's card or a PC's: what he said or the odds
## into `info`, his actions (`h` tall) into `row`. Returns the figures to stand beside the
## actions, none once his talks are over.
func _contract_parts(p: Dictionary, row: HBoxContainer, info: VBoxContainer, h: int) -> Array:
	if bool(p.get("resigned", false)):
		row.add_theme_constant_override("separation", UiKit.GAP)
		row.add_child(UiParts.Tick.new(true))
		var done := UiKit.lbl("Re-signed for %d more seasons at %s" % [int(p["contract_years"]) - 1,
				Contracts.money(int(p.get("salary", 0)))], UiKit.BODY, UiKit.GOOD, true)
		done.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(done)
		return []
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
		return []
	if talks.has("counter"):
		info.add_child(UiKit.lbl("He'd sign for %s over %s." % [Contracts.money(int(talks["counter"])), _seasons(int(talks["years"]))],
				UiKit.BODY, UiKit.TEXT, true))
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
		var rel := UiKit.text_action("Release", UiKit.BODY)
		rel.name = "Release"
		rel.custom_minimum_size = Vector2(0, h)
		rel.pressed.connect(_confirm_release.bind(p))
		row.add_child(rel)
	var talk := UiKit.btn("Talk contract", UiKit.BODY)
	talk.name = "Negotiate"
	talk.custom_minimum_size = Vector2(0, h)
	talk.pressed.connect(_open_talks.bind(str(p["id"])))
	row.add_child(talk)
	return _pay_pairs(p)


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
	v.add_child(Deal.stakes([[gc[0], "ReleaseGain"]], [[gc[1], "ReleaseCost"]]))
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
	var want := Contracts.wants(p)
	var talks: Dictionary = p.get("talks", {})
	_talk_reply = ""
	_offer_salary = int(talks.get("counter", want["salary"]))
	# Never carry the last player's term into these talks.
	_offer_years = 0
	_offer_shape = "even"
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


## The player in the talks.
func _talk_player() -> Dictionary:
	return GameState.free_agent(_talk_id) if _talk_fa else GameState.list_player(_talk_id)


## The contract talks sheet: who he is and what he asks, our offer drawn against what he
## takes with everything it gains and costs, what it leaves of our cap, and the answers. A
## tap on it draws it again in place. On a PC he stands at the left and our offer at the
## right.
func _show_talks() -> void:
	var p := _talk_player()
	var want := Contracts.wants(p)
	var talks: Dictionary = p.get("talks", {})
	var terms := GameState.free_agent_terms(_talk_id) if _talk_fa else {}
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
		_talk_market(his, terms)
	var left := Contracts.MAX_OFFERS - int(talks.get("failed", 0))
	_talk_reply_card(ours, talks, left)
	_talk_terms(ours)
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
		# an offer insults him (Contracts.bend_line), under the offer drawn against them.
		var floor_price := Contracts.lowest(p, _offer_years) - GameState.culture_resign_discount(GameState.my_club, p, _offer_years)
		ours.add_child(Deal.OfferGauge.new(Contracts.insult_line(floor_price), floor_price, int(want["salary"]), _offer_salary))
		ours.add_child(_bend_points(Contracts.bend_line(p, GameState.culture_effect(GameState.my_club, "resign_floor"))))
	var moves := _offer_stakes(p, int(want["salary"]), left, over if can_breach else 0)
	if not (moves[0] as Array).is_empty():
		ours.add_child(Deal.stakes(moves[0], moves[1]))
	var later := CapRules.later_line(GameState, GameState.my_club, p, _offer_salary, _offer_years, _offer_shape)
	# His side has the room for our cap on a PC, unless his market fills it.
	_talk_cap(ours if _talk_fa or not wide else his, p, first, on_books, over, room_after, later)
	var blocked := bool(terms.get("refuse", false)) or (_talk_fa and not RookieList.senior_spot_free(GameState.my_list))
	var final := _talk_fa and GameState.fa_market_stage(_talk_id) == "final"
	var offer := UiKit.btn("%s %s for %s%s" % ["Final offer:" if final else "Offer", Contracts.money(_offer_salary), _seasons(_offer_years),
			", over the cap" if can_breach else ""], UiKit.BODY, true)
	offer.name = "MakeOffer"
	var no_room := over > 0 if CapRules.most_over(GameState) > 0 else room_after < 0
	offer.disabled = (no_room and not can_breach) or blocked or later != ""
	offer.pressed.connect(_make_offer.bind(_offer_salary, _offer_years, _offer_shape, can_breach))
	var meet := UiKit.btn("Meet his terms: %s for %s" % [Contracts.money(meet_salary), _seasons(int(want["years"]))], UiKit.BODY)
	meet.name = "MeetTerms"
	# The room held to fill the list counts here too, as the offer itself counts it.
	var meet_short := meet_salary - GameState.cap_room() - on_books
	if CapRules.most_over(GameState) > 0:
		meet_short = _over_with(meet_salary - on_books) - CapRules.chosen_over(GameState, GameState.my_club)
	meet.disabled = meet_short > 0 or blocked or meet_salary < _floor_salary()
	meet.pressed.connect(_make_offer.bind(meet_salary, int(want["years"])))
	var short_l: Label = null
	if meet_short > 0 and not blocked:
		short_l = UiKit.lbl("His terms end us %s over the cap with our list filled." % Contracts.money(meet_short), UiKit.SECONDARY, UiKit.TEXT)
		short_l.name = "MeetShort"
	_talk_foot(short_l, meet, offer, wide)


## The talks sheet's width on a PC: two columns.
const TALKS_W := 880.0


## The sheet's foot. A phone: our offer across it, then the way out and his own terms side by
## side (one under the other at a larger text size); a PC has all three on one line.
func _talk_foot(note: Label, meet: Button, offer: Button, wide: bool) -> void:
	var footer: VBoxContainer = _talk_box["footer"]
	var cancel := UiKit.btn("Cancel", UiKit.BODY)
	cancel.name = "CancelTalks"
	cancel.pressed.connect(_close_talks)
	if wide:
		UiParts.foot(footer, note, [cancel, meet, offer], true)
		return
	if note != null:
		footer.add_child(note)
	offer.custom_minimum_size = Vector2(0, 48)
	offer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(offer)
	var row := HFlowContainer.new()
	row.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	row.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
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
## term, and how he stands on it.
func _talk_him(v: VBoxContainer, p: Dictionary, asks: int, years: int) -> void:
	var club := str(p.get("released_by", "")) if _talk_fa else GameState.my_club
	var head := UiParts.player_head(p, club, Roles.label(p), str(GameState.pot_view(p)["text"]), [
			UiKit.line("%d years old" % int(p.get("age", 0)), UiKit.BODY, UiKit.TEXT),
			UiKit.line("On %s now" % Contracts.money(int(p.get("salary", 0))), UiKit.BODY, UiKit.TEXT)])
	head.find_child("ProfileName", true, false).name = "TalkPlayerName"
	v.add_child(NameLink.tappable(head, str(p["id"])))
	var ask := HFlowContainer.new()
	ask.name = "TalkAsk"
	ask.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	ask.add_theme_constant_override("v_separation", 0)
	v.add_child(ask)
	var bits := [UiKit.line("He wants", UiKit.BODY, UiKit.TEXT), UiKit.figure(Contracts.money(asks), UiKit.SCORE),
			UiKit.line("a season for %s" % _seasons(years), UiKit.BODY, UiKit.TEXT, true)]
	for b in bits:
		(b as Label).vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ask.add_child(b)
	v.add_child(UiKit.lbl(Contracts.stance(p), UiKit.BODY, UiKit.TEXT))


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
	var mid := UiKit.hbox(UiKit.Space.CLOSE)
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	srow.add_child(mid)
	var amount := UiKit.figure(Contracts.money(_offer_salary), UiKit.RATING)
	amount.name = "SalaryOffer"
	mid.add_child(amount)
	var per := UiKit.line("a season" if _offer_shape == "even" else "on average", UiKit.BODY, UiKit.TEXT)
	per.size_flags_vertical = Control.SIZE_SHRINK_CENTER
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
		fact.add_theme_constant_override("v_separation", 0)
		fact.add_child(UiKit.line(str(Contracts.money_year + i), UiKit.SECONDARY, UiKit.MUTED))
		fact.add_child(UiKit.line(Contracts.money(int(wages[i])), UiKit.SECONDARY, UiKit.TEXT, true))
		col.add_child(fact)
	return h


## How far he bends, a point for each part of the gauge above it, in the rule's own words:
## from what he signs, what a shorter deal costs, and what insults him.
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
				GameState.fa_offer_worth(_talk_id, _offer_salary, _offer_years), best_other)
		gain.append([GateOdds.gain(str(fl[0])), "FaGain"])
		cost.append([GateOdds.cost(str(fl[1])), "FaCost"])
	else:
		var floor_price := Contracts.lowest(p, _offer_years) - GameState.culture_resign_discount(GameState.my_club, p, _offer_years)
		var hl := ListCosts.haggle_lines(_offer_salary, ask, floor_price, left)
		if not hl.is_empty():
			gain.append([hl[0], "HaggleGain"])
			cost.append([hl[1], "HaggleCost"])
	return [gain, cost]


## What the deal leaves of our cap, drawn: the coming season as wages, this deal, the room
## held to fill our list and what is left, then the season after it, each under its sentence.
func _talk_cap(v: VBoxContainer, p: Dictionary, first: int, on_books: int, over: int, room_after: int, later: String) -> void:
	var box := UiKit.vbox(UiKit.Space.THIN)
	box.name = "TalkCap"
	v.add_child(box)
	# One figure: what is left, or how far over the filled list ends.
	var held := over + room_after
	var after := "Cap room after this deal in %d: %s" % [Contracts.money_year, room_after_words(room_after)]
	if over > 0 and held > 0:
		after = "With our list filled, we end %s over the %d cap." % [Contracts.money(over), Contracts.money_year]
	elif held > 0:
		after += ", with %s of it held to fill our list" % Contracts.money(held)
	var after_l := UiKit.lbl(after, UiKit.SECONDARY, UiKit.TEXT if over <= 0 else UiKit.BAD, true)
	after_l.name = "RoomAfter"
	box.add_child(after_l)
	var others := GameState.my_payroll() - on_books
	box.add_child(Deal.MoneyBar.new([[others, UiKit.KEY], [first, UiKit.label_ink()], [maxi(0, held), Color(UiKit.TEXT, 0.22)]],
			GameState.cap_for(GameState.my_club)))
	var said := CapRules.next_year_line(GameState, GameState.my_club, p, CapRules.schedule(_offer_salary, _offer_years, _offer_shape))
	var next_year := UiKit.lbl(said, UiKit.SECONDARY, UiKit.TEXT)
	next_year.name = "NextYearCap"
	box.add_child(next_year)
	var sums := Deal.amounts(said)
	if sums.size() == 2:
		var wages := CapRules.schedule(_offer_salary, _offer_years, _offer_shape)
		var his := int(wages[1]) if wages.size() > 1 else 0
		box.add_child(Deal.MoneyBar.new([[maxi(0, int(sums[0]) - his), UiKit.KEY], [his, UiKit.label_ink()]], int(sums[1])))
	if over > CapRules.most_over(GameState) and CapRules.most_over(GameState) > 0:
		box.add_child(UiKit.lbl("No club can go more than %s over." % Contracts.money(CapRules.most_over(GameState)), UiKit.SECONDARY, UiKit.BAD, true))
	if later != "":
		var later_l := UiKit.lbl(later, UiKit.SECONDARY, UiKit.BAD, true)
		later_l.name = "LaterOver"
		box.add_child(later_l)


## How far past our cap a deal adding `more` this coming season leaves us
## (CapRules.over_after), 0 or less when it fits.
func _over_with(more: int) -> int:
	var size := Contracts.next_size(GameState.my_list) + (1 if _talk_fa else 0)
	return CapRules.over_after(GameState, GameState.my_club, more, size)


## A free agent's market: what stops or costs us a signing, why he is dear, every offer on
## the table with what it is worth to him, how he weighs one, and where the talks stand.
func _talk_market(v: VBoxContainer, terms: Dictionary) -> void:
	var no_spot := RookieList.add_block(GameState.my_list, "senior")
	if no_spot == "senior":
		v.add_child(UiParts.point(_para("Our senior list is full at %d. Release a player first." % RookieList.senior_spots(), UiKit.BODY, UiKit.BAD), UiKit.BAD))
	elif no_spot != "":
		v.add_child(UiParts.point(_para(RookieList.block_words(GameState.my_list, no_spot) + " Release a player first.", UiKit.BODY, UiKit.BAD), UiKit.BAD))
	else:
		# A spot he fills is one a draft pick needed: say which pick passes.
		var cost := GameState.signing_costs_pick_line()
		if cost != "":
			var pick_cost := _para(cost, UiKit.SECONDARY, UiKit.BAD)
			pick_cost.name = "FaPickCost"
			v.add_child(UiParts.point(pick_cost, UiKit.BAD))
	for reason in terms.get("reasons", []):
		var no := bool(terms["refuse"])
		var why := _para(str(reason), UiKit.SECONDARY, UiKit.BAD if no else UiKit.TEXT)
		why.name = "FreeAgentReason"
		v.add_child(UiParts.point(why, UiKit.BAD if no else UiKit.AUTO_COLOUR))
	var rows := GameState.fa_offers(_talk_id)
	var head := UiKit.hbox(UiKit.GAP)
	v.add_child(head)
	var title := UiKit.line("Offers on the table", UiKit.BODY, UiKit.TEXT, true)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	if rows.is_empty():
		v.add_child(UiKit.lbl("No club has made an offer.", UiKit.BODY, UiKit.TEXT))
	else:
		head.add_child(UiKit.line("His view", UiKit.SECONDARY, UiKit.MUTED))
		var table := UiKit.vbox(UiKit.Space.TIGHT)
		table.name = "OffersTable"
		v.add_child(table)
		var most := 1
		for row in rows:
			most = maxi(most, int(row["worth"]))
		for row in rows:
			table.add_child(_offer_row(row, most))
	v.add_child(_weigh_facts())
	var log: Array = GameState.free_agent(_talk_id).get("market_log", [])
	if not log.is_empty():
		var said := _para("After our offer: " + " ".join(PackedStringArray(log)), UiKit.SECONDARY, UiKit.TEXT)
		said.name = "RivalResponses"
		v.add_child(said)
	var stage := GameState.fa_market_stage(_talk_id)
	var note := "Rivals see our offer and can answer it once. Our second offer is final." if stage == "open" \
			else ("Our next offer is final, and can't be lower. Rivals answer, then he decides." if stage == "final" else "")
	if note != "" and not rows.is_empty():
		v.add_child(UiKit.lbl(note + (" Otherwise he decides when free agency closes." if EraRules.on("free_agency")
				else " Otherwise he decides when the draft starts."), UiKit.SECONDARY, UiKit.TEXT))


## One club's offer: the club, what it pays and for how long, and what that is worth to him
## as a bar against the best of them, with his view of it under it. Ours is lit.
func _offer_row(row: Dictionary, most: int) -> PanelContainer:
	var code := str(row["club"])
	var mine := bool(row["mine"])
	var leads := bool(row["leading"])
	var ink := UiKit.club_ink(code, UiKit.PANEL_ALT)
	var box := PanelContainer.new()
	box.name = "Offer_" + code
	box.mouse_filter = Control.MOUSE_FILTER_PASS
	box.add_theme_stylebox_override("panel", UiKit.card_box(ink, UiKit.GAP, UiKit.SURFACE if mine else UiKit.PANEL_ALT))
	var v := UiKit.vbox(UiKit.Space.HAIR)
	box.add_child(v)
	var top := UiKit.hbox(UiKit.GAP)
	v.add_child(top)
	var who := UiKit.line("Us" if mine else GameDB.club_short(code), UiKit.BODY, UiKit.club_name_colour(ink), true)
	top.add_child(who)
	var bar := UiKit.meter(float(int(row["worth"])) / float(most), ink, 8.0)
	bar.name = "Worth"
	top.add_child(bar)
	top.add_child(UiKit.line("%s for %d" % [Contracts.money(int(row["salary"])), int(row["years"])], UiKit.BODY, UiKit.TEXT, true))
	v.add_child(UiKit.lbl(("Leading. " if leads else "") + str(row["view"]) + " Worth %s to him." % Contracts.money(int(row["worth"])),
			UiKit.SECONDARY, UiKit.TEXT, leads))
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
			["A club's finish last year, wooden spoon to flag, up to", Contracts.money(sums[3])]]))
	return v


## Makes the offer and shows the answer: the talks stay open on a tabled or countered offer.
func _make_offer(salary: int, years: int, shape := "even", over_ok := false) -> void:
	var r := GameState.offer_free_agent(_talk_id, salary, years, shape, over_ok) if _talk_fa \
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
	body.add_child(_agent_sort())
	var fam := UiKit.lbl(TeamFamiliarity.signing_line(), UiKit.SECONDARY, UiKit.TEXT)
	fam.name = "AgentsFamiliarity"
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
	if fas.is_empty():
		body.add_child(_para("No free agents right now. Rivals let players go when the season ends."
				if EraRules.on("free_agency") else "No delisted players right now. Rivals delist players when the season ends.",
				UiKit.BODY, UiKit.TEXT))
	# Each card is built as it scrolls into view, not all 98 on every tap
	# (0.3 s, bug bash 2026-11-25; director, batch F): the list looks the same.
	var grid := GridContainer.new()
	grid.name = "AgentCards"
	grid.columns = 2 if _wide() else 1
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
	var card := Deal.man_card(p, from if GameDB.clubs.has(from) else "", _identity(p) + ["from %s" % GameDB.club_short(from)],
			str(GameState.pot_view(p)["text"]))
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := card.get_node("Card") as VBoxContainer
	var offers := GameState.fa_offers(id)
	if not offers.is_empty():
		var line := HFlowContainer.new()
		line.name = "AgentOffers"
		line.add_theme_constant_override("h_separation", UiKit.Space.PAD)
		line.add_theme_constant_override("v_separation", 0)
		v.add_child(line)
		line.add_child(UiKit.line("Offers", UiKit.SECONDARY, UiKit.MUTED))
		for o in offers.slice(0, 3):
			var code := str(o["club"])
			var one := UiKit.hbox(UiKit.Space.TIGHT)
			one.add_child(UiKit.line("Us" if bool(o["mine"]) else GameDB.club_short(code), UiKit.SECONDARY,
					UiKit.club_name_colour(UiKit.club_ink(code, UiKit.PANEL_ALT)), true))
			one.add_child(UiKit.line("%s for %d" % [Contracts.money(int(o["salary"])), int(o["years"])], UiKit.SECONDARY, UiKit.TEXT, true))
			line.add_child(one)
		if offers.size() > 3:
			line.add_child(UiKit.line("and %d more" % (offers.size() - 3), UiKit.SECONDARY, UiKit.TEXT))
	var row := UiKit.hbox(UiKit.Space.TIGHT)
	row.name = "Agent_" + id
	var talks: Dictionary = p.get("talks", {})
	var barred := Challenge.block_reason(GameState, p)
	var want := Contracts.wants(p)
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
		var talk := UiKit.btn("Talk contract", UiKit.BODY)
		talk.name = "FreeAgentTalks"
		talk.custom_minimum_size = Vector2(0, 44)
		talk.pressed.connect(_open_talks.bind(id, true))
		row.add_child(talk)
	v.add_child(Deal.card_foot(figures, row))
	return card


## The trade builder, one screen for a phone: who you're trading with, what
## you give and get (tap Remove to take something out), their answer and
## Make trade; then one list at a time - theirs or yours, picks first - to
## add from. Nothing here shows a value: their answer is in words.
func _trade(body: VBoxContainer) -> void:
	if _choosing_club:
		_trade_club_sheet(body)
		return
	_offers(body)
	_requests(body)
	var who := UiKit.hbox(UiKit.GAP)
	who.add_child(UiKit.ellipsis("Trading with %s" % GameDB.club_name(_trade_club), UiKit.NAME, UiKit.TEXT, true))
	who.get_child(0).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var change := UiKit.btn("Change club", UiKit.SECONDARY)
	change.name = "TradeClub"
	change.custom_minimum_size = Vector2(0, 44)
	change.pressed.connect(func():
		_choosing_club = true
		_build())
	who.add_child(change)
	body.add_child(who)
	var outlook := GameState.team_outlook(_trade_club)
	var phase := str(outlook.get("phase", GameState.club_phase(_trade_club)))
	var rating := _para(str(outlook.get("line", "")), 14, UiKit.TEXT)
	rating.name = "TradeClubOutlook"
	body.add_child(rating)
	var stance := {"rebuilding": "They guard young talent and want players for the future.",
			"building": "They weigh this season and the future evenly.",
			"contending": "They want players who help them win now."}
	var cycle := _para(str(stance.get(phase, "")), 13, UiKit.MUTED)
	cycle.name = "TradeClubPhase"
	body.add_child(cycle)
	body.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	_package(body, "We give", _mine, GameState.my_club, "GiveRow_",
			"Nothing yet. Add from our list below.")
	_package(body, "We get", _theirs, _trade_club, "GetRow_",
			"Nothing yet. Add from their list below.")
	if not _theirs.is_empty():
		var fam := _para(TeamFamiliarity.signing_line(), UiKit.SECONDARY, UiKit.TEXT)
		fam.name = "TradeFamiliarity"
		body.add_child(fam)
	var verdict := GameState.evaluate_trade(_trade_club, _mine, _theirs)
	var empty := _mine.is_empty() or _theirs.is_empty()
	var shopping := _mine.size() == 1 and _theirs.is_empty()
	# One of theirs and nothing of yours yet: you can ask what they'd want (row 67).
	var buying := _theirs.size() == 1 and _mine.is_empty() and not GameState.draft_night_open()
	var prompt := "Add what we want back. Or put him on the trade table." if shopping else \
			("Add what we'd give. Or ask their price." if buying else "Put something on each side.")
	# Their answer in one line, with the reason their decision took (P-18);
	# the club's name wears its ink, and a refusal reads as text, not grey.
	var answer := _para(prompt, 14, UiKit.MUTED) if empty else \
			_why_para(str(verdict["reason"]), _trade_club, 14, UiKit.GOOD if bool(verdict["ok"]) else UiKit.TEXT)
	answer.name = "TradeVerdict"
	if not empty:
		answer.set_meta("code", str(verdict.get("code", "")))
	# Their price, when you asked it for the player still on the sheet.
	if str(_price.get("club", "")) == _trade_club and _theirs.size() == 1 and _theirs[0] == str(_price.get("id", "")):
		var said := _why_para(str(_price["line"]), _trade_club, 14, UiKit.TEXT)
		said.name = "TradePrice"
		body.add_child(said)
	body.add_child(answer)
	if not empty and not bool(verdict["ok"]):
		var counter := _counter_for(_trade_club, _mine, _theirs)
		if not counter.is_empty():
			var ask := _para(str(counter["say"]), 14, UiKit.TEXT)
			ask.name = "TradeCounter"
			body.add_child(ask)
			var apply := UiKit.btn("Make that change", UiKit.SECONDARY)
			apply.name = "TradeCounterApply"
			apply.custom_minimum_size = Vector2(0, 44)
			apply.pressed.connect(func():
				_mine = (counter["mine"] as Array).duplicate()
				_theirs = (counter["theirs"] as Array).duplicate()
				_build())
			body.add_child(apply)
	var go := UiKit.btn("Make trade", UiKit.NAME, true)
	go.name = "MakeTrade"
	go.custom_minimum_size = Vector2(0, 48)
	go.disabled = not bool(verdict["ok"])
	go.pressed.connect(func():
		var r := GameState.make_trade(_trade_club, _mine, _theirs)
		_notice = str(r["reason"])
		if bool(r["ok"]):
			_mine = []
			_theirs = []
		_build())
	body.add_child(go)
	if buying:
		var price := UiKit.btn("Ask their price", UiKit.BODY)
		price.name = "AskPrice"
		price.custom_minimum_size = Vector2(0, 44)
		price.pressed.connect(func():
			var r := GameState.ask_price(_trade_club, str(_theirs[0]))
			_price = {"club": _trade_club, "id": str(_theirs[0]), "line": str(r["line"])}
			if bool(r["ok"]):
				_mine = (r["mine"] as Array).duplicate()
			_build())
		body.add_child(price)
	if shopping:
		var listed := GameState.trade_table.has(str(_mine[0]))
		var table := UiKit.btn("Already on the trade table" if listed else "Put on the trade table", UiKit.BODY)
		table.name = "TradeTable"
		table.custom_minimum_size = Vector2(0, 44)
		table.disabled = listed
		table.pressed.connect(func():
			var r := GameState.put_on_trade_table(str(_mine[0]))
			_notice = str(r["reason"])
			if bool(r["ok"]):
				_mine = []
				_scroll_positions["trade"] = 0
			_build())
		body.add_child(table)
		if not str(_mine[0]).begins_with("pick:"):
			var ask := UiKit.btn("Ask around", UiKit.BODY)
			ask.name = "AskAround"
			ask.custom_minimum_size = Vector2(0, 44)
			ask.pressed.connect(func():
				_asked_id = str(_mine[0])
				_asked = GameState.ask_around(_asked_id)
				_build())
			body.add_child(ask)
	_answers(body)
	body.add_child(UiKit.spacer(UiKit.SECTION - 6))
	var sides := UiKit.hbox(UiKit.Space.TIGHT)
	for t in [["theirs", "Their list"], ["mine", "Our list"]]:
		var tb := UiKit.tab(str(t[1]), _trade_side == str(t[0]))
		tb.name = "TradeSide_" + str(t[0])
		tb.pressed.connect(func():
			_trade_side = str(t[0])
			_build())
		sides.add_child(tb)
	body.add_child(sides)
	if _trade_side == "mine":
		_draft_picks(body, GameState.my_club, _mine, "Mine_")
		_pick_grid(body, GameState.my_list, _mine, "Mine_")
	else:
		_draft_picks(body, _trade_club, _theirs, "Their_")
		_pick_grid(body, GameState.season.lists.get(_trade_club, []), _theirs, "Their_")


## What every rival said when you asked around about one of your players
## (P-50): one line each, keen clubs first, and for a club that would deal a
## way into the usual trade sheet with its answer filled in.
func _answers(body: VBoxContainer) -> void:
	if _asked_id == "" or GameState.list_player(_asked_id).is_empty():
		_asked_id = ""
		_asked = []
		return
	var p := GameState.list_player(_asked_id)
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "AskAnswers"
	body.add_child(box)
	var head := NameInk.label("Asked around about %s" % GameDB.player_display_name(p), _names(), UiKit.BODY, UiKit.EMPH, true)
	head.name = "AskHead"
	box.add_child(head)
	for row in _asked:
		var club := str(row["club"])
		var keen := str(row["kind"]) != "no"
		var line := _why_para(str(row["line"]), club, 13, UiKit.TEXT)
		line.name = "Answer_" + club
		if not keen:
			box.add_child(line)
			continue
		var h := UiKit.hbox(UiKit.GAP)
		line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(line)
		var go := UiKit.btn("Trade with them", UiKit.SMALL)
		go.name = "AskTrade_" + club
		go.custom_minimum_size = Vector2(0, 44)
		go.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		go.pressed.connect(func():
			_trade_club = club
			_mine = (row["mine"] as Array).duplicate()
			_theirs = (row["theirs"] as Array).duplicate()
			_asked_id = ""
			_asked = []
			_scroll_positions["trade"] = 0
			_build())
		h.add_child(go)
		box.add_child(h)


## Offers rival clubs have put to you: what they'd give and want, in words,
## with Accept and No thanks.
func _offers(body: VBoxContainer) -> void:
	var open := GameState.open_trade_offers()
	if open.is_empty():
		return
	body.add_child(UiKit.lbl("Offers for our players", UiKit.BODY, UiKit.EMPH, true))
	for i in open:
		var text := _para(GameState.trade_offer_text(i), 14, UiKit.TEXT)
		text.name = "Offer_%d" % i
		body.add_child(text)
		var row := UiKit.hbox(UiKit.GAP)
		var buttons := [["Accept", "OfferAccept_%d" % i, true]]
		# A story's offer can't be turned down: none taken, the best goes
		# through when trades close (LegacyRollover, director 2026-11-25).
		if str((GameState.trade_offers[i] as Dictionary).get("canon", "")) == "":
			buttons.append(["No thanks", "OfferDecline_%d" % i, false])
		for b in buttons:
			var btn := UiKit.btn(str(b[0]), UiKit.SECONDARY)
			btn.name = str(b[1])
			btn.custom_minimum_size = Vector2(0, 44)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var accept: bool = b[2]
			btn.pressed.connect(func():
				if accept:
					_notice = str(GameState.accept_trade_offer(i)["reason"])
					_prune_trade()
				else:
					GameState.decline_trade_offer(i)
				_build())
			row.add_child(btn)
		body.add_child(row)
	body.add_child(UiKit.spacer(UiKit.SECTION - 6))


## Players who have asked to be traded that concern you: yours, and those
## elsewhere who named your club - one line each, with one try at talking
## yours into staying, its odds shown, and for theirs a way to start the trade.
func _requests(body: VBoxContainer) -> void:
	var ids := GameState.my_trade_requests()
	if ids.is_empty():
		return
	body.add_child(UiKit.subhead("Asked to be traded"))
	for id in ids:
		var club := str(GameState.trade_requests[id]["club"])
		var row := UiKit.hbox(UiKit.GAP)
		row.name = "Request_" + str(id)
		var text := _para(GameState.trade_request_line(str(id)), 14, UiKit.TEXT)
		text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text)
		if club != GameState.my_club:
			var go := UiKit.btn("Trade for him", UiKit.SMALL)
			go.name = "RequestTrade"
			go.custom_minimum_size = Vector2(0, 44)
			go.pressed.connect(func():
				_trade_club = club
				_theirs = [str(id)]
				_mine = []
				_trade_side = "mine"
				_build())
			row.add_child(go)
		elif GameState.can_ask_to_stay(str(id)):
			var talk := UiKit.btn("Talk to him", UiKit.SMALL)
			talk.name = "RequestTalk"
			talk.custom_minimum_size = Vector2(0, 44)
			talk.pressed.connect(func():
				_notice = str(GameState.talk_into_staying(str(id))["reason"])
				_prune_trade()
				_build())
			row.add_child(talk)
		body.add_child(row)
		if club == GameState.my_club and str(GameState.trade_requests[id]["why"]) != "story":
			var said := ["We talked. He still wants to leave."]
			if GameState.can_ask_to_stay(str(id)):
				said = ["Opinion of you: %d out of 100." % GameState.opinion_of_you(str(id))]
				match str(GameState.trade_requests[id]["why"]):
					"home":
						said.append("Wanting to go home halves his chance.")
					"games":
						said.append("Wanting a game halves his chance.")
				said.append("One try: %d%% chance he stays." % GameState.request_stay_chance(str(id)))
				said.append("If he says no, the offers still stand.")
			var under := _para("\n".join(said), 13, UiKit.TEXT)
			under.name = "RequestOdds_" + str(id)
			body.add_child(under)
	body.add_child(UiKit.spacer(UiKit.SECTION - 6))


## The counter for this offer, worked out once per offer (it tries every
## one of your players and picks).
func _counter_for(club: String, mine: Array, theirs: Array) -> Dictionary:
	var key := "%s|%s|%s|%d" % [club, ",".join(mine), ",".join(theirs), GameState.my_list.size()]
	if key != _counter_key:
		_counter_key = key
		_counter = GameState.trade_counter(club, mine, theirs)
	return _counter


## One side of the trade: each player or pick on its own line with Remove.
func _package(body: VBoxContainer, title: String, ids: Array, club: String, prefix: String, none: String) -> void:
	body.add_child(UiKit.lbl(title, UiKit.BODY, UiKit.EMPH, true))
	if ids.is_empty():
		body.add_child(_para(none, 13, UiKit.MUTED))
		return
	for id in ids.duplicate():
		var row := UiKit.hbox(UiKit.GAP)
		row.name = prefix + str(id).replace(":", "_")
		# A player wears his club's ink, as in the Ask around answers (row 174:
		# "sanders uncoloured?"); a pick stays plain.
		var ink := UiKit.TEXT if str(id).begins_with("pick:") else NameInk.player_ink(club)
		var what := UiKit.ellipsis(_asset_line(str(id), club), UiKit.SECONDARY, ink)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(what)
		var rm := UiKit.btn("Remove", UiKit.SECONDARY)
		rm.name = "Remove"
		rm.custom_minimum_size = Vector2(88, 44)
		rm.pressed.connect(func():
			ids.erase(id)
			_build())
		row.add_child(rm)
		body.add_child(row)


## Drop from the trade builder anyone (or any pick) that has since left the
## club offering it - released, or moved in an accepted trade - so no stale
## row blocks the next trade.
func _prune_trade() -> void:
	_mine = _mine.filter(func(id): return str(GameState._trade_assets([id], GameState.my_club)["code"]) == "")
	var club := _trade_club
	_theirs = _theirs.filter(func(id): return club != "" and str(GameState._trade_assets([id], club)["code"]) == "")


## A player or pick in a trade, in a line: "Name, MID 72" or the pick.
func _asset_line(id: String, club: String) -> String:
	if id.begins_with("pick:"):
		var pk := GameState.pick_asset(id)
		return _pick_label(pk) if not pk.is_empty() else "-"
	for p in GameState.season.lists.get(club, []):
		if str(p["id"]) == id:
			return "%s, %s %d" % [GameDB.player_display_name(p), Ratings.role_tag(p), int(Rating.ovr(p))]
	return "-"


## Every other club, two to a row; Back or a choice closes it.
func _trade_club_sheet(body: VBoxContainer) -> void:
	body.add_child(UiKit.lbl("Trade with", UiKit.BODY, UiKit.EMPH, true))
	var options := []
	for code in GameDB.active_clubs(GameState.season_year):
		if code != GameState.my_club:
			options.append([code, "%s · %s" % [GameDB.club_name(code),
					TeamRating.category(GameState.club_phase(code))]])
	body.add_child(UiKit.choice_grid("TradeClubChoice", options, _trade_club, 2, func(code: String):
		if code != _trade_club:
			_theirs = []
		_trade_club = code
		_choosing_club = false
		_build()))


## A club's tradeable draft picks, earliest first: "2027 first round, No. 3"
## (next year's has no number yet), and the club it came from if it was
## traded in.
func _draft_picks(body: VBoxContainer, code: String, chosen: Array, prefix: String) -> void:
	var picks := GameState.club_picks(code)
	if picks.is_empty():
		return
	body.add_child(UiKit.subhead("Draft picks"))
	for pk in picks:
		var id := str(pk["id"])
		var b := _asset_button(_pick_label(pk, false), chosen.has(id))
		b.name = prefix + id.replace(":", "_")
		b.pressed.connect(_toggle.bind(chosen, id))
		body.add_child(b)
		# How the club got it: its own, or from whom and for what.
		var story := _para(GameState.pick_story(int(pk["year"]), int(pk["round"]), str(pk["origin"])),
				12, UiKit.TEXT)
		story.name = "PickStory_" + id.replace(":", "_")
		body.add_child(story)


## A list to add players from, best first: name, position, age, OVR and POT.
func _pick_grid(body: VBoxContainer, list: Array, chosen: Array, prefix: String) -> void:
	body.add_child(UiKit.subhead("Players"))
	var sorted := list.duplicate()
	sorted.sort_custom(func(a, b):
		if int(Rating.ovr(a)) != int(Rating.ovr(b)):
			return int(Rating.ovr(a)) > int(Rating.ovr(b))
		return str(a["id"]) < str(b["id"]))
	for p in sorted:
		var id := str(p["id"])
		# Their players your challenge bars from coming to you: the tag sits
		# by his name, where a trimmed row still shows it, and he can't be added.
		var tag := Challenge.short_tag(GameState, p) if prefix == "Their_" else ""
		# Who he is on the first line (Untouchable by his name, then his position);
		# on a phone his age and ratings go on a second line, so a long position
		# never cuts them off.
		var head := "%s%s%s  ·  %s" % [GameDB.player_display_name(p), "  ·  " + tag if tag != "" else "",
				"  ·  Untouchable" if GameState.is_untouchable(id) else "", Ratings.role_tag(p)]
		var facts := "Age %d  ·  %d OVR  ·  %s POT" % [int(p.get("age", 0)), int(Rating.ovr(p)),
				str(GameState.pot_view(p)["text"])]
		var b := _asset_button(head + ("  ·  " if _wide() else "\n") + facts, chosen.has(id))
		b.name = prefix + id
		b.disabled = tag != "" and not chosen.has(id)
		b.pressed.connect(func():
			if not NameLink.on_profile_tap(b):
				_toggle(chosen, id))
		NameLink.profile_tap_text(b, id)
		body.add_child(b)


## A left-aligned trade asset button, picked or not.
func _asset_button(text: String, on: bool) -> Button:
	var b := UiKit.btn(text, UiKit.SECONDARY)
	b.custom_minimum_size = Vector2(0, 44)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	UiKit.set_selected(b, on)
	return b


## Add or take out one player or pick; a side holds at most GameState.TRADE_MAX.
func _toggle(chosen: Array, id: String) -> void:
	if chosen.has(id):
		chosen.erase(id)
	elif chosen.size() < GameState.TRADE_MAX:
		chosen.append(id)
	_build()


## A draft pick's year, round, number this year and where it came from.
func _pick_label(pk: Dictionary, with_via := true) -> String:
	var nth: String = ["first", "second", "third", "fourth"][clampi(int(pk["round"]) - 1, 0, 3)]
	var text := "%d %s round" % [int(pk["year"]), nth]
	if int(pk["year"]) == GameState.season_year:
		text += ", No. %d" % int(pk["positions"][0][0])
	if with_via and str(pk["origin"]) != str(pk["owner"]):
		text += " (via %s)" % GameDB.club_name(str(pk["origin"]))
	return text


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
	sc.resized.connect(func():
		if is_inside_tree():
			get_tree().process_frame.connect(_measure_room.bind(sc, used), CONNECT_ONE_SHOT))


## Draws the page for the room it really has, when that is not the room it `used`.
func _measure_room(sc: ScrollContainer, used: float) -> void:
	if not is_instance_valid(sc) or sc != _scroll_box or sc.size.y <= 0.0 or absf(sc.size.y - used) <= 1.0:
		return
	_room = sc.size.y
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
	var want := Contracts.wants(p)
	return ["wants %s for %s" % [Contracts.money(int(want["salary"])), _seasons(int(want["years"]))], UiKit.TEXT]


## Contracts on a PC: this year's list problem, the players to decide on in as many columns
## as the room needs, and the picked man's card beside them.
func _contracts_pc(body: VBoxContainer) -> void:
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", UiKit.GAP)
	var above := 0.0
	if GameState.offseason_open():
		body.add_child(_list_brief(true))
		above += 2.0 * UiKit.px(UiKit.SECONDARY) * 1.35 + UiKit.GAP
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
	var row_h := tall if rich else 44.0 * UiKit.text_scale + UiKit.Space.TIGHT
	var per_col := maxi(1, int(floor((room + UiKit.Space.TIGHT) / row_h)))
	var cols := int(ceil(float(all.size()) / float(per_col)))
	per_col = int(ceil(float(all.size()) / float(cols)))
	var list := UiKit.hbox(UiKit.GAP)
	list.name = "DecideList"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	split.add_child(list)
	for c in cols:
		var col := UiKit.vbox(UiKit.Space.TIGHT)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_child(col)
		for i in range(c * per_col, mini(all.size(), (c + 1) * per_col)):
			col.add_child(_decide_row(all[i], rich))
	var pane := UiKit.panel(UiKit.PANEL, UiKit.Space.PAD)
	pane.name = "DecideCard"
	pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pane.size_flags_stretch_ratio = 1.35
	split.add_child(pane)
	var pv := UiKit.vbox(UiKit.GAP)
	pane.add_child(pv)
	for e in all:
		if str(e["p"]["id"]) == _pick_id:
			if short:
				_decide_short(e, pv)
			else:
				_decide_full(e, pv)


## The picked man on a full PC: his head in our colours, then what he wants with his actions
## and how he is going at the left, and every rating as a bar at the right.
func _decide_full(e: Dictionary, pv: VBoxContainer) -> void:
	var p: Dictionary = e["p"]
	var retiring := not (e["retire"] as Dictionary).is_empty()
	var lines := [_named(UiKit.lbl(GameState.development_state(p), UiKit.BODY, UiKit.TEXT, true), "DecideDevelopment"),
			UiKit.lbl("%d years old%s" % [int(p.get("age", 0)), ", " + _games_line(p) if retiring else ""], UiKit.BODY, UiKit.TEXT)]
	var head := UiParts.player_head(p, GameState.my_club, Roles.label(p), str(int(p.get("potential", Rating.ovr(p)))), lines)
	head.find_child("ProfileName", true, false).name = "PlayerName_" + str(p["id"])
	pv.add_child(NameLink.tappable(head, str(p["id"])))
	var split := UiKit.hbox(UiKit.Space.GUTTER)
	split.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv.add_child(split)
	var left := UiKit.vbox(UiKit.GAP)
	var right := UiKit.vbox(UiKit.GAP)
	# Wide enough for the longest rating's name in each of its two columns.
	right.size_flags_stretch_ratio = 1.3
	for col in [left, right]:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		split.add_child(col)
	left.add_child(PlayerSheet.top_three(p, UiKit.SECONDARY, true))
	_decide_parts(e, left)
	_decide_more(left, p)
	if not retiring and GameState.offseason_open():
		var fill := Control.new()
		fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
		left.add_child(fill)
		left.add_child(_unsigned_rule())
	_ratings_grid(right, p, 2)


## The picked man on a short PC, which can't hold his whole card: Contract and Ratings take
## turns, the switch beside his name.
func _decide_short(e: Dictionary, pv: VBoxContainer) -> void:
	var p: Dictionary = e["p"]
	var retiring := not (e["retire"] as Dictionary).is_empty()
	pv.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	var top := UiKit.hbox(UiKit.GAP)
	pv.add_child(top)
	var who := Deal.who(p, GameState.my_club, _identity(p) + ([_games_line(p)] if retiring else []), str(int(p.get("potential", Rating.ovr(p)))))
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(who)
	top.add_child(UiKit.segmented("CardStage", [["contract", "Contract"], ["ratings", "Ratings"]], _card_stage,
			func(k):
				_card_stage = str(k)
				_build()))
	if _card_stage == "ratings":
		var w := PlayerSheet.with_us_block(p)
		if w != null:
			pv.add_child(w)
		_ratings_grid(pv, p, 3)
		return
	pv.add_child(PlayerSheet.top_three(p, UiKit.SECONDARY, true))
	_decide_parts(e, pv)
	pv.add_child(_named(UiKit.lbl(GameState.development_state(p), UiKit.SECONDARY, UiKit.TEXT), "DecideDevelopment"))
	var form := _form_line(p)
	if form != null:
		pv.add_child(form)
	if not retiring and GameState.offseason_open():
		var fill := Control.new()
		fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
		pv.add_child(fill)
		pv.add_child(_unsigned_rule())


## `c`, named.
static func _named(c: Control, called: String) -> Control:
	c.name = called
	return c


## The picked man's money with his actions beside it, and what he said, the odds or what
## asking him gains and costs, into `info`.
func _decide_parts(e: Dictionary, info: VBoxContainer) -> void:
	var p: Dictionary = e["p"]
	var r: Dictionary = e["retire"]
	if r.is_empty():
		var row := UiKit.hbox(UiKit.Space.TIGHT)
		row.name = "Contract_" + str(p["id"])
		var figures := _contract_parts(p, row, info, 44)
		info.add_child(Deal.card_foot(figures, row) if not figures.is_empty() else row)
		return
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "Retiring_" + str(p["id"])
	info.add_child(v)
	_retiring_parts(r, v, 44)


## Where he is headed: his match ratings this season and his time with us.
func _decide_more(pv: VBoxContainer, p: Dictionary) -> void:
	var form := _form_line(p)
	if form != null:
		pv.add_child(form)
	var w := PlayerSheet.with_us_block(p)
	if w != null:
		pv.add_child(w)


## His match ratings this season in words, null when he has played none.
func _form_line(p: Dictionary) -> Control:
	var form := ReservesForm.profile_lines(GameState.form_log, GameState.reserves_log, str(p.get("id", "")))
	if form.is_empty():
		return null
	return _named(UiKit.lbl("Match ratings. " + " ".join(form), UiKit.SECONDARY, UiKit.TEXT), "DecideForm")


## Every rating as a bar with its figure, `across` of them to a row, as his profile has them.
func _ratings_grid(pv: VBoxContainer, p: Dictionary, across: int) -> void:
	var attr: Dictionary = p.get("attr", {}) if p.get("attr") is Dictionary else {}
	if attr.is_empty():
		return
	var grid := GridContainer.new()
	grid.name = "DecideRatings"
	grid.columns = across
	grid.add_theme_constant_override("h_separation", UiKit.Space.WIDE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.TIGHT if across > 2 else UiKit.GAP)
	pv.add_child(grid)
	var rows: Array = PlayerSheet.ATTR_ROWS.duplicate()
	rows.append(["leadership", "Leadership"])
	for r in rows:
		var v := float(Leadership.of(p)) if r[0] == "leadership" else float(attr.get(r[0], 0.0))
		var cell := UiParts.stat_cell(str(r[1]), str(int(round(v))), v / 100.0, PlayerSheet.attr_colour(v))
		cell.name = "Rating_" + str(r[0])
		grid.add_child(cell)


## One man in the list: a tap shows his card. A tall row has who he is and his ratings; a
## short one his name over where he stands, and his rating.
func _decide_row(e: Dictionary, rich: bool) -> Button:
	var p: Dictionary = e["p"]
	var on := str(p["id"]) == _pick_id
	var st := _status(e)
	var ink := UiKit.club_ink(GameState.my_club, UiKit.PANEL_ALT)
	var b: UiParts.RowButton
	if rich:
		b = UiParts.player_row(p, GameState.my_club, " · ".join(PackedStringArray(_identity(p))), str(st[0]), st[1])
		b.row.add_child(Deal.plates(p, "" if not (e["retire"] as Dictionary).is_empty() else str(int(p.get("potential", Rating.ovr(p))))))
	else:
		b = UiParts.RowButton.new()
		b.least = 44.0
		var v := UiKit.vbox(0)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		b.row.add_child(v)
		for l in [UiKit.person_line(GameDB.player_display_name(p), UiKit.BODY), UiKit.ellipsis(str(st[0]), UiKit.SECONDARY, st[1])]:
			(l as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			v.add_child(l)
		var ovr := UiKit.figure(str(int(Rating.ovr(p))), UiKit.H2)
		ovr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.row.add_child(ovr)
	b.dress(ink, UiKit.SURFACE if on else UiKit.PANEL_ALT, UiKit.Space.CLOSE)
	b.name = "Decide_" + str(p["id"])
	b.pressed.connect(func():
		_pick_id = str(p["id"])
		_build())
	return b


# -- Our whole list, by salary: a tab of its own on a PC, in three columns whose rows spread
# to the height so it neither scrolls nor ends half way down; a sheet on a phone.

## Our list on a PC: the list by salary in three columns, its rows spread to fill the room.
func _whole_list(body: VBoxContainer) -> void:
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var sorted := _by_salary()
	var cols := 3
	var per := int(ceil(float(sorted.size()) / float(cols)))
	var short := _short_pc()
	var head_h := 24.0 * UiKit.text_scale
	var row_h := clampf(floor((_room_now() - head_h - UiKit.Space.TIGHT) / float(maxi(1, per))), 20.0, 44.0)
	var h := UiKit.hbox(UiKit.Space.WIDE if short else UiKit.Space.APART)
	h.name = "WholeList"
	body.add_child(h)
	for c in cols:
		var col := UiKit.vbox(0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(col)
		col.add_child(_list_head(short))
		for i in range(c * per, mini(sorted.size(), (c + 1) * per)):
			col.add_child(_list_row(sorted[i], int(sorted[0].get("salary", 0)), row_h, short))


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
	v.add_child(UiKit.sheet_title("Our whole list"))
	v.add_child(UiKit.lbl("Highest paid first. Tap a name for his profile.", UiKit.SECONDARY, UiKit.TEXT))
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(_list_head(true))
	var sorted := _by_salary()
	for p in sorted:
		v.add_child(_list_row(p, int(sorted[0].get("salary", 0)), 40.0, true))
	UiParts.foot(box["footer"], null, [_close_button()], false)


## How wide our list's figures are: rating, pay, what is left of his contract.
const LIST_W := [[34, 52, 96], [40, 64, 112]]


## The headings over our list.
func _list_head(tight: bool) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	h.custom_minimum_size.y = 24.0 * UiKit.text_scale
	var said := ["Player", "OVR", "Pay", "Contract"]
	for k in said.size():
		var l := UiKit.line(str(said[k]), UiKit.FINE, UiKit.MUTED)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if k == 0:
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			l.custom_minimum_size.x = UiKit.px(LIST_W[0 if tight else 1][k - 1])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if k < 3 else HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
	return h


## One player of our list: his name (a tap opens his profile), rating, pay and what is left
## of his contract, over a line as long as his pay is of the highest on the list.
func _list_row(p: Dictionary, most: int, row_h: float, tight: bool) -> Control:
	var row := PayRow.new()
	row.share = float(int(p.get("salary", 0))) / float(maxi(1, most))
	row.custom_minimum_size.y = row_h
	var h := UiKit.hbox(UiKit.GAP)
	row.add_child(h)
	var fs := UiKit.SECONDARY if tight and row_h < 32.0 else UiKit.BODY
	var who := UiKit.person_line(GameDB.player_display_name(p), fs)
	who.name = "ListName_" + str(p["id"])
	who.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(NameLink.tappable(who, str(p["id"])))
	# The season just played still counts in contract_years until the
	# rollover (Re-signed says years - 1 too).
	var left := int(p.get("contract_years", 1)) - 1
	var cells := [str(int(Rating.ovr(p))), Contracts.money(int(p.get("salary", 0))),
			"out of contract" if left <= 0 else "%s left" % _seasons(left)]
	for k in cells.size():
		var l := UiKit.line(str(cells[k]), fs if k < 2 else UiKit.SECONDARY, UiKit.TEXT, k == 1)
		l.custom_minimum_size.x = UiKit.px(LIST_W[0 if tight else 1][k])
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if k < 2 else HORIZONTAL_ALIGNMENT_LEFT
		h.add_child(l)
	return row


## A row over a hairline, its first part drawn in our colour: how much of the most it is.
class PayRow extends MarginContainer:
	## 0 to 1.
	var share := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		draw_rect(Rect2(0, size.y - 1.0, size.x, 1), UiKit.LINE)
		draw_rect(Rect2(0, size.y - 3.0, roundf(size.x * clampf(share, 0.0, 1.0)), 3), UiKit.label_ink())
