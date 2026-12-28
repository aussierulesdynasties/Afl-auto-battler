extends RefCounted
## The off-season, pre-season, staff and coaching states for the UI walk (group d). Steps:
##   prep:off                the season over, the off-season open
##   prep:off/<extra>/...    the same with any of: over (past the cap), book (banked room and a fine), retire (a man to
##                           ask, one who said yes, one who said no), low (an opinion of us under 50), offers (trade
##                           offers, a request of ours and one of theirs)
##   prep:talk/<n>           contract talks with the n-th man out of contract (0 first); talk/best the best of them
##   prep:fa/<n>             talks with the n-th free agent on the list; fa/best the one with most offers
##   prep:pay/<share>        the offer at that share of his ask, in percent (pay/70)
##   prep:term/<years>/<shape>   the offer's seasons and shape
##   prep:money/<extra>/...   the budget page with our money: tight, low, top, up, yes or no (what the board says)
##   prep:answer/<club>/<yes|change|close|no>   a one-for-one (or player for player and pick) trade they answer that way
##   prep:deal/<club>/<mine>/<theirs>   the trade built: my_list / their list places, "-" for none, "p0" for the first pick
##   prep:asked/<n>          every club's answer about our n-th best man (the trade tab open)
##   prep:clubs              the list of clubs to trade with
##   prep:request            "Trade for him" on the first request of a man who is not Collingwood's
##   prep:pre/<stop>/<extra>/...   the pre-season at a stop: meetings, plan, week, trial, story or papers. For a week:
##                           w<n> the week we are in (w3), <plan> our fitness plan (peak, develop, ...), split (the
##                           forwards drill a plan of their own). For the papers: finish, pressure or breakout
##   prep:job/<run|drill|bond>   this week's job picked (no page needs to be open)
##   prep:staff/<state>/...  our staff with any of: reasons (a mark behind everybody's loyalty), low (one near walking
##                           out, one restless), loyal (one on our side), promise (one promised the next job, one let
##                           down), up (two whose terms end; the season over first), vacant (the midfield job open),
##                           vacant2 (the development job too), first (a made club before its first staff), hired (two
##                           of those five jobs filled)
##   prep:warned             the board on its last warning
##   prep:board/<state>/...  the coach board with any of: over (the season done, so its window is open), jobs (our senior
##                           assistant's and forwards jobs open), watch (three coaches watched)
##   prep:turn/<pattern>     turns the coach board's pages until a button of that name is on show
##   prep:hit/<pattern>      presses the first button of that name, on show or on another page
##   prep:coach/<state>/...  what Coaching says of the season with any of: style (ten games in: two ways we win and two
##                           we get beaten, three men in form and three out), early (four games, nothing stands out),
##                           even (twelve games, nothing stands out), board<n> (the board's confidence at n)
##   prep:plan/<key>         our game plan is that one
##   prep:measure            prints how wide the page's words are
##   prep:fits               prints how far each list on show goes past its window
##   prep:heads              prints what stands under each word of every row of headings on show
##   prep:tree/<node>/<n>    prints the sizes of that node and of what is in it, n levels down


static func run(walk: SceneTree, state: String) -> void:
	var p := state.split("/")
	match p[0]:
		"off": await _off(walk, p.slice(1))
		"talk": await _talk(walk, p[1])
		"fa": await _fa(walk, p[1])
		"pay":
			var s = walk.scene
			var C = load("res://scripts/sim/Contracts.gd")
			s._offer_salary = int(round(float(C.wants(s._talk_player())["salary"]) * float(p[1]) / 100.0 / 5000.0)) * 5000
			s._show_talks()
			await _wait(walk, 6)
		"term":
			walk.scene._offer_years = int(p[1])
			walk.scene._offer_shape = p[2]
			walk.scene._show_talks()
			await _wait(walk, 6)
		"deal": await _deal(walk, p[1], p[2], p[3])
		"answer": await _answer(walk, p[1], p[2])
		"money": await _money(walk, p.slice(1))
		"asked":
			var Rate = load("res://scripts/sim/Rating.gd")
			var men: Array = walk.gs.my_list.duplicate()
			men.sort_custom(func(a, b): return int(Rate.ovr(a)) > int(Rate.ovr(b)))
			walk.scene._asked_id = str(men[int(p[1])]["id"])
			walk.scene._asked = walk.gs.ask_around(walk.scene._asked_id)
			walk.scene._show_asked()
			await _wait(walk, 8)
		"nobody":
			walk.gs.free_agents.clear()
			walk.scene._build()
			await _wait(walk, 8)
		"clubs":
			walk.scene._choosing_club = true
			walk.scene._build()
			await _wait(walk, 8)
		"pre": await _pre(walk, p.slice(1))
		"job":
			walk.gs.set_preseason_action(p[1])
			if walk.scene != null and walk.scene.has_method("_build"):
				walk.scene._build()
				await _wait(walk, 6)
		"staff": await _staff(walk, p.slice(1))
		"board": await _board(walk, p.slice(1))
		"coach": await _coach(walk, p.slice(1))
		"plan": walk.gs.set_club_plan(p[1])
		"turn":
			var next := walk.root.find_child("BoardNext", true, false) as Button
			for i in 40:
				var on := walk.root.find_children(p[1], "Button", true, false).filter(func(b): return b.is_visible_in_tree())
				if not on.is_empty() or next == null or next.disabled:
					print("TURN %s: %d on show after %d pages" % [p[1], on.size(), i])
					break
				next.pressed.emit()
				await _wait(walk, 3)
		"hit":
			for b in walk.root.find_children(p[1], "Button", true, false):
				if not (b as Button).disabled:
					print("HIT ", b.name)
					(b as Button).pressed.emit()
					break
			await _wait(walk, 6)
		"request":
			# The first man who asked to go whose club is not Collingwood (none of theirs in a picture).
			for card in walk.root.find_children("Request_*", "", true, false):
				var ask: Dictionary = walk.gs.trade_requests.get(str(card.name).trim_prefix("Request_"), {})
				var go := card.find_child("RequestTrade", true, false) as Button
				if go != null and str(ask.get("club", "")) != "COL":
					print("REQUEST ", card.name, " ", ask.get("club", ""))
					go.pressed.emit()
					break
			await _wait(walk, 6)
		"warned":
			walk.gs.board["confidence"] = 24
			walk.gs.board["warned"] = true
		"measure": _measure()
		"fits": _fits(walk)
		"heads": _heads(walk, true)
		"tree":
			var top := walk.root.find_child(p[1], true, false) as Control
			if top == null:
				print("TREE no " + p[1])
			else:
				_tree(top, int(p[2]), 0)


static func _wait(walk: SceneTree, n: int) -> void:
	for i in n:
		await walk.process_frame


## The season played out on paper and the off-season opened, with the extras asked for.
static func _off(walk: SceneTree, extras: Array) -> void:
	var gs = walk.gs
	var C = load("res://scripts/sim/Contracts.gd")
	var Cap = load("res://scripts/sim/CapRules.gd")
	var Rate = load("res://scripts/sim/Rating.gd")
	gs.week_events = []
	gs.season.round_index = gs.season.fixture.size()
	for i in gs.my_list.size():
		gs.season_tally[str(gs.my_list[i]["id"])] = {"games": 22 - i % 9, "goals": (i * 7) % 31, "distance_run": 250000.0}
	if extras.has("retire"):
		var R = load("res://scripts/sim/Retirement.gd")
		var old: Array = gs.my_list.duplicate()
		old.sort_custom(func(a, b): return float(a.get("age", 0)) > float(b.get("age", 0)))
		var n := 0
		for q in old:
			if n >= 3 or float(q.get("age", 0)) < 30.0:
				break
			q["retiring"] = gs.season_year + 1
			n += 1
	gs.open_offseason()
	if extras.has("retire"):
		for r in gs.retiring_players():
			print("RETIRING %s can_ask %s talk %s" % [str(r["p"]["name"]) if r["p"].has("name") else str(r["p"]["id"]), str(r["can_ask"]), str(r["talk"])])
	if extras.has("low"):
		# Two of the men out of contract think less of us: the odds he won't re-sign show.
		var T = load("res://scripts/sim/Trust.gd")
		for q in C.expiring(gs.my_list).slice(0, 2):
			for i in 4:
				T.change(gs.relations, T.player_key(str(q["id"])), -2, "Dropped after one bad game", gs.season_year, "")
			print("OPINION ", q["id"], " ", gs.opinion_of_you(str(q["id"])), " refuse ", gs.resign_refuse_chance(q))
	if extras.has("over") or extras.has("book"):
		var me := str(gs.my_club)
		var over := int(float(gs.salary_cap) * 0.029)
		if extras.has("book"):
			if not gs.cap_book.has(me):
				gs.cap_book[me] = {}
			gs.cap_book[me]["bank"] = {str(gs.season_year): 400000}
			gs.cap_book[me]["fine"] = 620000
			Cap.choose_over(gs, me, over)
		var had := int(gs.dead_cap.get(me, {}).get("amount", 0))
		gs.dead_cap[me] = {"year": gs.season_year + 1, "amount": had + gs.cap_room() + over}
	if extras.has("offers"):
		await _offers(walk)


## Offers and requests: rivals after two of ours, one of ours who wants out, one of theirs who wants us.
static func _offers(walk: SceneTree) -> void:
	var gs = walk.gs
	var rivals: Array = gs.season.clubs.filter(func(c): return str(c) != str(gs.my_club))
	print("OFFERS open ", gs.open_trade_offers(), " all ", gs.trade_offers.size(), " requests ", gs.trade_requests)
	gs.trade_requests[str(gs.my_list[6]["id"])] = {"club": gs.my_club, "why": "home", "to": [rivals[2], rivals[5]]}
	gs.trade_requests[str(gs.my_list[11]["id"])] = {"club": gs.my_club, "why": "games", "to": [rivals[4]], "talked": true}
	gs.trade_requests[str(gs.season.lists[rivals[3]][5]["id"])] = {"club": rivals[3], "why": "home", "to": [gs.my_club]}
	# Two clubs after men of ours: a pick for one, a player and a pick for another.
	var Rate = load("res://scripts/sim/Rating.gd")
	var best := func(list: Array) -> Array:
		var out := list.duplicate()
		out.sort_custom(func(a, b): return int(Rate.ovr(a)) > int(Rate.ovr(b)))
		return out
	var ours: Array = best.call(gs.my_list)
	var a := str(rivals[1])
	var b := str(rivals[7])
	gs.trade_offers.append({"club": a, "give": [str(gs.club_picks(a)[0]["id"])], "take": [str(ours[9]["id"])], "status": "open", "table": true})
	gs.trade_offers.append({"club": b, "give": [str(best.call(gs.season.lists[b])[8]["id"]), str(gs.club_picks(b)[1]["id"])],
			"take": [str(ours[4]["id"])], "status": "open"})
	print("OFFERS now ", gs.open_trade_offers())


static func _expiring(walk: SceneTree) -> Array:
	var C = load("res://scripts/sim/Contracts.gd")
	return C.expiring(walk.gs.my_list).filter(func(q): return not walk.gs.retiring_now(q))


static func _talk(walk: SceneTree, which: String) -> void:
	var C = load("res://scripts/sim/Contracts.gd")
	var all := _expiring(walk)
	if all.is_empty():
		print("MISSING nobody out of contract")
		return
	var p: Dictionary = all[clampi(int(which), 0, all.size() - 1)]
	if which == "best":
		for q in all:
			if C.worth(q) > C.worth(p):
				p = q
	walk.scene._open_talks(str(p["id"]))
	await _wait(walk, 8)


static func _fa(walk: SceneTree, which: String) -> void:
	var gs = walk.gs
	var C = load("res://scripts/sim/Contracts.gd")
	var all: Array = gs.free_agents.duplicate()
	all.sort_custom(func(a, b): return C.worth(a) > C.worth(b))
	if all.is_empty():
		print("MISSING no free agents")
		return
	var p: Dictionary = all[clampi(int(which), 0, all.size() - 1)]
	if which == "best":
		for q in all:
			if gs.fa_offers(str(q["id"])).size() > gs.fa_offers(str(p["id"])).size():
				p = q
	walk.scene._open_talks(str(p["id"]), true)
	await _wait(walk, 8)


## The trade screen with a deal on it: places on each list, best first.
static func _deal(walk: SceneTree, club: String, mine: String, theirs: String) -> void:
	var gs = walk.gs
	var Rate = load("res://scripts/sim/Rating.gd")
	var s = walk.scene
	s._tab = "trade"
	s._trade_club = club
	for side in [[mine, gs.my_list, "_mine", str(gs.my_club)], [theirs, gs.season.lists[club], "_theirs", club]]:
		var ids := []
		var list: Array = (side[1] as Array).duplicate()
		list.sort_custom(func(a, b): return int(Rate.ovr(a)) > int(Rate.ovr(b)))
		for bit in str(side[0]).split("_", false):
			if bit == "-":
				continue
			if bit.begins_with("p"):
				ids.append(str(gs.club_picks(side[3])[int(bit.substr(1))]["id"]))
			else:
				ids.append(str(list[int(bit)]["id"]))
		s.set(str(side[2]), ids)
	s._to_top = ["trade", "trade_desk"]
	s._build()
	await _wait(walk, 8)


## The first trade of a player each (then with one of our picks added) that `club` answers as asked.
static func _answer(walk: SceneTree, club: String, want: String) -> void:
	var gs = walk.gs
	var s = walk.scene
	var Rate = load("res://scripts/sim/Rating.gd")
	s._tab = "trade"
	s._trade_club = club
	var ours: Array = (gs.my_list as Array).duplicate()
	var theirs: Array = (gs.season.lists[club] as Array).duplicate()
	for list in [ours, theirs]:
		list.sort_custom(func(a, b): return int(Rate.ovr(a)) > int(Rate.ovr(b)))
	var picks: Array = gs.club_picks(str(gs.my_club))
	for extra in [[], [str(picks[0]["id"])]]:
		for t in range(2, 24):
			for m in range(3, 30):
				var mine: Array = [str(ours[m]["id"])] + (extra as Array)
				var get_ids: Array = [str(theirs[t]["id"])]
				var said: Dictionary = gs.evaluate_trade(club, mine, get_ids)
				var ok := bool(said["ok"])
				var code := str(said.get("code", ""))
				var hit := false
				match want:
					"yes": hit = ok
					"close": hit = not ok and code == "trade_value_close" and (gs.trade_counter(club, mine, get_ids) as Dictionary).is_empty()
					"no": hit = not ok and code != "trade_value_close" and said.has("in") and (gs.trade_counter(club, mine, get_ids) as Dictionary).is_empty()
					"change": hit = not ok and said.has("in") and not (gs.trade_counter(club, mine, get_ids) as Dictionary).is_empty()
				if hit:
					print("ANSWER %s %s: ours %d theirs %d code %s" % [club, want, m, t, code])
					s._mine = mine
					s._theirs = get_ids
					s._to_top = ["trade", "trade_desk"]
					s._build()
					await _wait(walk, 8)
					return
	print("ANSWER %s %s: none found" % [club, want])


## Widths in the kit's two faces, for settling a row's columns before it is built.
static func _measure() -> void:
	var K = load("res://scripts/ui/UiKit.gd")
	var say := func(t: String, fs: int, face: String) -> void:
		var f: Font = K.DISPLAY if face == "d" else (K.BOLD if face == "b" else K.FONT)
		print("W %s %d %4.0f  %s" % [face, fs, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, t])
	for row in [["Talk contract", 16, "b"], ["Talk contract", 14, "b"], ["Talk", 16, "b"], ["Release", 16, "b"], ["Release", 14, "b"],
			["$1.30m", 24, "d"], ["$845k", 24, "d"], ["$1.30m", 20, "d"], ["$845k", 20, "d"], ["$1.30m", 18, "b"], ["$845k", 18, "b"],
			["Wants, 3 seasons", 13, "r"], ["Wants, for 3 seasons", 13, "r"], ["On now", 13, "r"], ["wants a season", 13, "r"],
			["for 3 seasons", 14, "r"], ["on $845k", 14, "r"], ["wants $1.30m for 3 seasons", 14, "b"], ["wants $1.30m for 3 seasons", 16, "b"],
			["Mid · 26 years old", 14, "r"], ["Wade Derksen-Stephenson", 18, "b"], ["Contested marking 84", 14, "r"],
			["Durability 87  Contested ball 84  Strength 80", 14, "r"], ["$14.37m of the $19.92m salary cap", 14, "r"],
			["$14.37m of the $19.92m salary cap", 16, "r"], ["$5.55m", 34, "d"], ["$5.55m", 28, "d"], ["cap room", 14, "r"],
			["Meet his terms: $1.30m for 3 seasons", 16, "b"], ["Offer $1.30m for 3 seasons, over the cap", 16, "b"]]:
		say.call(str(row[0]), int(row[1]), str(row[2]))


## Every list on show and how far what is in it goes past its window.
static func _fits(walk: SceneTree) -> void:
	for n in walk.root.find_children("*", "ScrollContainer", true, false):
		var sc := n as ScrollContainer
		if not sc.is_visible_in_tree() or sc.get_child_count() == 0:
			continue
		var inner := sc.get_child(0) as Control
		print("FITS %s in %s: window %.0fx%.0f, words %.0f, over by %.0f" % [sc.name, sc.get_parent().name, sc.size.x, sc.size.y,
				inner.size.y, inner.get_combined_minimum_size().y - sc.size.y])
	# Words squeezed to a letter or two a line.
	for l in walk.root.find_children("*", "Label", true, false) + walk.root.find_children("*", "RichTextLabel", true, false):
		if l.is_visible_in_tree() and l.autowrap_mode != TextServer.AUTOWRAP_OFF and l.size.x < 40.0 and str(l.text).length() > 6:
			print("THIN %s in %s: %.0f wide: %s" % [l.name, l.get_parent().name, l.size.x, str(l.text).left(40)])
	# A button inside a button: one tap presses both.
	for b in walk.root.find_children("*", "BaseButton", true, false):
		if not b.is_visible_in_tree() or b.mouse_filter == Control.MOUSE_FILTER_IGNORE:
			continue
		var up: Node = b.get_parent()
		while up != null:
			if up is BaseButton:
				print("NEST %s inside %s" % [b.name, up.name])
				break
			up = up.get_parent()
	_gaps(walk)
	_heads(walk, false)


## Every label and figure side by side more than 160 px apart (tests/engine_off/run_rowgap_tests.gd's rule).
static func _gaps(walk: SceneTree) -> void:
	for h in walk.root.find_children("*", "HBoxContainer", true, false):
		# A row called ...Heads is columns' headings, each over its own column.
		if not (h as Control).is_visible_in_tree() or str(h.name).ends_with("Heads"):
			continue
		var kids := h.get_children().filter(func(c): return c is Control and c.visible)
		for i in range(kids.size() - 1):
			var a := kids[i] as Label
			if a == null or a.text.strip_edges() == "" or kids[i + 1] is Label and str(kids[i + 1].text).ends_with("\u203a"):
				continue
			for j in range(i + 1, kids.size()):
				var b := kids[j] as Label
				if b != null and b.text.strip_edges() != "":
					var gap := _starts(b) - _starts(a) - _wide(a)
					if gap > 160.0:
						print("GAP %.0f in %s: '%s' / '%s'" % [gap, h.name, a.text.left(30), b.text.left(30)])
					break
				if kids[j].size.x > 1.0 or b != null:
					break


## Every row of headings on show (its name ends in "Heads"): how much of what stands in the columns under each of its
## words begins, ends or is centred on one line with it, 4 px either way. Prints a heading that has nothing on its line, or `all`
## of them with what is off it.
static func _heads(walk: SceneTree, all: bool) -> void:
	var rows := walk.root.find_children("*Heads", "HBoxContainer", true, false).filter(func(h): return h.is_visible_in_tree())
	for h: Control in rows:
		var foot := h.global_position.y + h.size.y - 2.0
		var cells := []
		var up: Node = h.get_parent()
		while up is Control and cells.is_empty():
			for c in up.find_children("*", "Control", true, false):
				if h.is_ancestor_of(c) or not c.is_visible_in_tree() or c.global_position.y < foot or c.global_position.y > foot + 260.0 \
						or c.size.x < 4.0 or c.size.y < 3.0 or c is Container or c is ColorRect:
					continue
				var says: Variant = c.get("text")
				if c is Label:
					if says.strip_edges() != "":
						cells.append([c, _starts(c), _starts(c) + _wide(c), says])
				elif c is RichTextLabel:
					cells.append([c, c.global_position.x, c.global_position.x + minf(c.size.x, c.get_content_width()), c.get_parsed_text()])
				elif c.get_child_count() == 0 or says is String and says != "":
					cells.append([c, c.global_position.x, c.global_position.x + c.size.x, says if says is String else c.get_class()])
			up = up.get_parent()
		for l: Label in h.find_children("*", "Label", true, false):
			if l.text.strip_edges() == "" or not l.is_visible_in_tree():
				continue
			var from := _starts(l)
			var to := from + _wide(l)
			var on := 0
			var off := []
			for c in cells:
				if c[1] < to + 2.0 and c[2] > from - 2.0:
					if minf(minf(absf(c[1] - from), absf(c[2] - to)), absf(c[1] + c[2] - from - to) * 0.5) <= 4.0:
						on += 1
					else:
						off.append("%s '%s' %.0f..%.0f" % [c[0].name, str(c[3]).left(16), c[1], c[2]])
			if on == 0 or all:
				print("%s %s '%s' %.0f..%.0f: %d on its line, %d off it: %s" % ["HEADMISS" if on == 0 else "HEAD", h.name, l.text.left(24),
						from, to, on, off.size(), ", ".join(off.slice(0, 5))])


## How wide a label's words are, at most its own width.
static func _wide(l: Label) -> float:
	return minf(l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, l.get_theme_font_size("font_size")).x, l.size.x)


## Where a label's words begin.
static func _starts(l: Label) -> float:
	var x := l.global_position.x
	if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_RIGHT:
		return x + l.size.x - _wide(l)
	return x + (l.size.x - _wide(l)) * 0.5 if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_CENTER else x


## A control's place, size and least size, then what is in it, `deep` levels down.
static func _tree(c: Control, deep: int, at: int) -> void:
	var said := str(c.get("text")).replace("\n", " / ").left(60) if c.get("text") != null else ""
	print("TREE %s%s %s at %.0f,%.0f size %.0fx%.0f least %.0fx%.0f %s" % ["  ".repeat(at), c.name, c.get_class(), c.global_position.x, c.global_position.y,
			c.size.x, c.size.y, c.get_combined_minimum_size().x, c.get_combined_minimum_size().y, said])
	if deep <= 0:
		return
	for n in c.get_children():
		if n is Control and (n as Control).visible:
			_tree(n, deep - 1, at + 1)


## Our football money for the budget page: "tight" (coaches paid all we have, so nothing can be
## raised), "low" (every department at Minimal), "top" (one at Elite), "asked/yes" and
## "asked/no" (the board has answered), "up" (a coach out of contract).
static func _money(walk: SceneTree, extras: Array) -> void:
	var gs = walk.gs
	var year: int = gs.money_year()
	var Money = load("res://scripts/sim/ClubMoney.gd")
	for extra in extras:
		match str(extra):
			"low":
				for area in gs.department_budget:
					gs.department_budget[area] = 0
			"top":
				gs.department_budget = {"recruiting": 0, "development": 0, "high_performance": 3}
			"tight":
				var staff: Dictionary = gs.club_staff(gs.my_club)
				var left := int(Money.book(gs, gs.my_club, year)["left"])
				for job in staff:
					staff[job]["wage"] = int(staff[job]["wage"]) + maxi(0, int(left * 0.55 / staff.size() / 5000.0) * 5000)
			"yes", "no":
				# The board's roll is the season's own: the confidence is set to the side of it asked for.
				var rng := RandomNumberGenerator.new()
				rng.seed = hash(["board_pitch", gs.career_seed, int(gs.season_year) + 1, str(gs.my_club)])
				var roll := rng.randi_range(1, 100)
				gs.board["confidence"] = clampi(roll, 62, 100) if str(extra) == "yes" else clampi(roll - 1, 1, 62)
				(gs.board_pitch.get("asked", {}) as Dictionary).erase(str(gs.my_club))
				gs.pitch_board()
			"up":
				for job in gs.club_staff(gs.my_club):
					if job != "SC":
						gs.club_staff(gs.my_club)[job]["contract_to"] = int(gs.season_year)
						break
	walk.scene._tab = "budget"
	walk.scene._build()
	await _wait(walk, 8)


## The pre-season moved on to a stop, our weeks taken as the plan's running first and then drills
## and bonding in turn.
static func _pre(walk: SceneTree, bits: Array) -> void:
	var gs = walk.gs
	var stop := str(bits[0])
	var extras: Array = bits.slice(1)
	var upto := 1
	var plan := "develop"
	for e in extras:
		if str(e).begins_with("w") and str(e).substr(1).is_valid_int():
			upto = int(str(e).substr(1))
		elif load("res://scripts/sim/Conditioning.gd").valid_plan(str(e)):
			plan = str(e)
	gs.set_setting("seen_weekly_loop_intro", true)
	gs.preseason = {}
	gs.open_preseason(false)
	var guard := 0
	while gs.preseason_active() and guard < 40:
		guard += 1
		var at: String = gs.preseason_stop()
		if at == stop and (stop != "week" or gs.preseason_week() + 1 >= upto):
			break
		match at:
			"meetings": gs.preseason_meetings_done()
			"plan": gs.set_preseason_plan(plan)
			"week":
				var open: Array = gs.preseason_actions()
				var week: int = gs.preseason_week()
				var want := "run" if open.has("run") else ("bond" if stop == "story" or week % 3 == 2 else "drill")
				gs.set_preseason_action(want if open.has(want) else str(open[0]))
				gs.preseason_advance()
			_: gs.preseason_advance()
	if extras.has("split"):
		gs.set_preseason_action("drill")
		gs.set_preseason_drills(["attacking"])
		gs.set_preseason_drills(["contest"], "FWD")
	if stop == "papers":
		var rec: Dictionary = gs.papers_record()
		for kind in ["finish", "pressure", "breakout"]:
			if extras.has(kind):
				rec["kind"] = kind
				rec["claim"] = 0
				rec["answered"] = false
				rec["result"] = ""
				rec["pid"] = gs._papers_breakout() if kind == "breakout" else ""
	print("PRE %s: stop %s week %d actions %s next %s story %s" % [stop, gs.preseason_stop(), gs.preseason_week(), gs.preseason_actions(),
			gs.preseason_next(), gs.week_events[0].get("tid", "") if not gs.week_events.is_empty() else ""])


## The coach board in a state: see the list at the top.
static func _board(walk: SceneTree, extras: Array) -> void:
	var gs = walk.gs
	for extra in extras:
		match str(extra):
			"over":
				gs.season.round_index = maxi(gs.season.round_index, gs.season.fixture.size())
				gs.ensure_finals()
				gs.season.finals["done"] = true
			"jobs":
				for job in ["SA", "FWD"]:
					gs.release_staff(str(gs.club_staff(gs.my_club)[job]["cid"]))
			"watch":
				for i in [3, 40, 90]:
					gs.set_coach_watched(str(gs.coach_board("all")[i]["cid"]), true)
			"more":
				for i in [12, 25, 70]:
					gs.set_coach_watched(str(gs.coach_board("all")[i]["cid"]), true)
	var ways := {"sign": 0, "approach": 0, "room": 0}
	for c in gs.coach_board("all"):
		var cid := str(c["cid"])
		ways["sign"] += gs.coach_sign_jobs(cid).size()
		ways["approach"] += gs.coach_approach_jobs(cid).size()
		ways["room"] += 1 if gs.coach_room_job(cid) != "" else 0
	print("BOARD ", extras, " of ", gs.coach_board("all").size(), " ways ", ways, " window ", gs.coach_window_open())
	await _wait(walk, 2)


## What the season has shown of us, for Coaching: see the list at the top.
static func _coach(walk: SceneTree, extras: Array) -> void:
	var gs = walk.gs
	var usual := {"for": 85, "against": 85, "clearances": 37, "inside50": 52, "pressure_acts": 180, "marks": 88,
			"clangers": 55, "hitouts": 36, "from_stoppage": 32, "conceded_stoppage": 32}
	for extra in extras:
		var what := str(extra)
		if what.begins_with("board"):
			gs.board["confidence"] = int(what.trim_prefix("board"))
			continue
		var games: int = {"style": 10, "early": 4, "even": 12}[what]
		for code in walk.db.clubs:
			var row := {"games": games}
			for k in usual:
				row[k] = int(usual[k]) * games
			gs.season_team[code] = row
		var ours: Dictionary = gs.season_team[gs.my_club]
		if what == "style":
			for d in [["clearances", 6], ["conceded_stoppage", -14], ["from_stoppage", -13], ["clangers", 9]]:
				ours[d[0]] = int(ours[d[0]]) + int(d[1]) * games
			var men: Array = gs.my_list.duplicate()
			men.sort_custom(func(a, b): return str(walk.db.player_display_name(a)).length() > str(walk.db.player_display_name(b)).length())
			for i in 6:
				gs.form_log[str(men[i]["id"])] = {"last": [95, 95, 95], "n": 10, "sum": 500} if i % 2 == 0 \
						else {"last": [15, 15, 15], "n": 10, "sum": 600}
		else:
			gs.form_log = {}
	print("COACH ", extras, " ", gs.how_we_play(), " ", gs.player_form(), " board ", gs.board_state())
	await _wait(walk, 2)


## Our staff in a state: see the list at the top.
static func _staff(walk: SceneTree, extras: Array) -> void:
	var gs = walk.gs
	var Council = load("res://scripts/sim/Council.gd")
	var Opinion = load("res://scripts/sim/Opinion.gd")
	var Market = load("res://scripts/sim/CoachMarket.gd")
	for extra in extras:
		match str(extra):
			"first":
				gs.reset()
				gs.career_seed = 4402
				for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT.keys():
					gs.set_setting("seen_%s_intro" % key, true)
				gs.create_club({"name": "Port Melbourne", "short": "Borough", "code": "PMB", "location": "port-melbourne",
						"primary": "#1B3A8C", "secondary": "#C8102E", "accent": "#FFFFFF", "design": "hoops", "kit": "p/s/a"})
				gs.start_season("PMB", walk.db.club_list("CAR").duplicate(true))
				gs.tutorials = false
				gs.week_events = []
			"hired":
				for job in ["SA", "MID"]:
					gs.appoint_staff(job, str(gs.staff_shortlist(job)[1]["cid"]))
			"reasons":
				for m in Council.members(gs, gs.my_club):
					Opinion.add(gs.relations, str(m["key"]), "advice_overruled", gs.season_year, "Round 1", gs.my_club)
			"low", "loyal":
				var at := 0
				for m in Council.members(gs, gs.my_club):
					var want: int = ([-34, -17] if str(extra) == "low" else [0, 0, 22])[at] if at < (2 if str(extra) == "low" else 3) else 0
					at += 1
					if want != 0:
						Opinion.add_raw(gs.relations, str(m["key"]), "walk_" + str(at), float(want), 1.0, "",
								"You overruled him in a final" if want < 0 else "You backed his advice", gs.season_year, "Round 1", gs.my_club)
			"promise":
				var staff: Dictionary = gs.club_staff(gs.my_club)
				Market.make_promise(staff["MID"], gs.season_year)
				staff["FWD"]["broken"] = {str(gs.my_club): 1}
			"up":
				# The season is over: assistants can be released, and the ones whose term is up re-signed.
				gs.season.round_index = maxi(gs.season.round_index, gs.season.fixture.size())
				gs.ensure_finals()
				gs.season.finals["done"] = true
				var n := 0
				for job in ["MID", "DEV", "FWD"]:
					if gs.club_staff(gs.my_club).has(job) and n < 2:
						gs.club_staff(gs.my_club)[job]["contract_to"] = int(gs.season_year)
						n += 1
			"vacant", "vacant2":
				for job in (["MID"] if str(extra) == "vacant" else ["MID", "DEV"]):
					var c: Dictionary = gs.club_staff(gs.my_club).get(job, {})
					if c.is_empty():
						continue
					var who: String = walk.db.player_display_name(c)
					Market.release(gs.coaches, str(c["cid"]), gs.season_year)
					gs.staff_vacancies.append({"job": job, "reason": "%s has walked out." % who})
	print("STAFF ", extras, " open ", gs.staff_vacancies.map(func(v): return v["job"]), " can release ", gs.can_release_staff())
	await _wait(walk, 2)
