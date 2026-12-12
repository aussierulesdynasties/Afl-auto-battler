extends RefCounted
## The economy over ten off-seasons, with no matches played (rows 192-195).
## No match engine exists (the dice were removed, row 233), so each round's
## scores are made up from the two sides' best-22 ratings plus chance
## (director 2026-12-12, "Stand-in ladders"): 15 points between clubs one
## spread apart in the first season, 6 for the home side, 36 of luck. Everything
## after the siren is the shipped code: match and training XP, age curves,
## trades, contracts, free agency, the National Draft and the rollover.
## Not in it: injuries, suspensions, form, tactics, and so anything the High
## performance dial does. Your club re-signs and signs by a simple rule and
## leaves its departments at Standard, so read the rivals, not the starred club.
## It shows wage bills and who keeps its stars, not what money does to wins.
##
## Args after the impl name: seeds (comma-separated, default 1) seasons (10).
## godot --headless --path . --script tools/audit/run_audit.gd -- economy_impl 1,2 10
## Lines:
##   CLUB  seed year club phase pay_pct pay_m over_1m ovr22 ladder dials(R/D/H)  (pay and phase as the season starts;
##         the dials were set from where the club stood as the off-season opened)
##   YEAR  seed year cap_m pay_mean pay_low pay_high over_1m top_wage_k premier spread(best-worst ovr22)
##   CAP   seed year clubs_over over_k found carried fined under_floor front back   (the season's cap tools, CapRules:
##         clubs past the cap and their names, last season's breaches found, clubs with carried room, deals paid unevenly)
##   PITCH seed year asked(club:chance y/n) confidence(low/mean/high) raised_goals clubs_with_help_money   (BoardPitch)
##   HELP  seed year clubs_under_5_wins helped running_count your_club   (AFL help, AflHelp)
##   MONEY seed year revenue_m(low/mean/high) limit_m wages_m dials_m tax_k left_m(low/mean/high) taxed repeat over_ask steps
##         (club money as the season starts, ClubMoney: means over every club in 2027 dollars; over_ask is the coaches
##         who started a job this season on more than 5% past their ask, steps the departments by level, Minimal to Elite)
##   WHY   seed year list ovr | group n pay ask   (rivals a club: pay and today's asking price, % of the cap)
##   STARS seed year stars kept out_of_contract kept_of_those   (the league's 40 best under 33, at rivals)
##   SUMMARY seed seasons pay_mean pay_low pay_high premiers most_flags best_run_top4 pay_vs_ladder
const Ovr := preload("res://tests/ovr.gd")

const CLUB_POINTS := 15.0
const HOME_POINTS := 6.0
const LUCK := 36.0
## About an ordinary senior game's match XP (GameState.XP_SENIOR_GAME).
const GAME := {"disposals": 18, "marks": 4, "tackles": 3, "inside50": 2, "clearances": 1, "goals": 0}

var dyn = load("res://tools/balance/dynasty.gd").new()
var rng := RandomNumberGenerator.new()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := str(args[1]) if args.size() > 1 else "1"
	var seasons := int(args[2]) if args.size() > 2 else 10
	for sd in seeds.split(",", false):
		_career(int(sd), seasons)


func _career(seed: int, seasons: int) -> void:
	var gs := GameDB.get_tree().root.get_node("GameState")
	rng.seed = seed * 7919 + 11
	gs.autosave_enabled = false
	gs.reset()
	gs.career_seed = seed
	gs.replay_seed = seed
	gs.begin_real_lists()
	gs.choose_real_club(str(GameDB.club_order[(seed * 7) % GameDB.club_order.size()]))
	gs.draft.start_for_user("")
	gs.finish_intake_draft()
	dyn._traded = {}
	var per_point := 0.0
	var pays := []
	var flags := {}
	var run4 := {}
	var best_run := 0
	var pairs := []
	for y in range(seasons):
		var year: int = gs.season_year
		var clubs := _clubs(gs)
		if per_point == 0.0:
			per_point = CLUB_POINTS / maxf(0.1, _sd(clubs.values().map(func(c): return c["ovr22"])))
		_season(gs, clubs, per_point)
		var order: Array = gs.season.ladder_sorted().map(func(r): return str(r["code"]))
		var premier := str(gs.season.finals.get("premier", ""))
		flags[premier] = int(flags.get(premier, 0)) + 1
		for code in order:
			run4[code] = int(run4.get(code, 0)) + 1 if order.find(code) < 4 else 0
			best_run = maxi(best_run, int(run4[code]))
		_year_lines(gs, seed, year, clubs, order, premier)
		_cap_line(gs, seed, year)
		var few: Array = gs.season.ladder_sorted().filter(func(r): return int(r["w"]) < AflHelp.WINS).map(
				func(r): return "%s:%d" % [r["code"], int(r["w"])])
		_money_line(gs, seed, year)
		_pitch_line(gs, seed, year)
		_why_line(gs, seed, year)
		var stars := _stars(gs)   # before the close: it opens the off-season, and rivals re-sign at once
		gs._close_season_awards()
		for code in clubs:
			pays.append(clubs[code]["pct"])
			pairs.append([clubs[code]["pct"], float(order.find(code) + 1)])
		if y == seasons - 1:
			break
		ClubMoves.settle_letter(gs)
		if not gs.offseason_open():
			gs.open_offseason()
		if not dyn._offseason(gs, gs.my_club, dyn._manage(gs, gs.my_club, "list")):
			print("STOPPED %d off-season %d did not complete" % [seed, year])
			break
		_help_line(gs, seed, year, few)
		_stars_line(gs, seed, year, stars)
	var most: int = flags.values().max()
	print("SUMMARY %d %d %.1f %.1f %.1f %d %d %d %.2f" % [seed, seasons, _mean(pays), pays.min(), pays.max(),
			flags.size(), most, best_run, _corr(pairs)])


## Each club as its season starts.
func _clubs(gs) -> Dictionary:
	var out := {}
	for code in gs.season.lists:
		var list: Array = gs.season.lists[code]
		var side := Ratings.select_22(list)
		var ovrs: Array = ((side["ground"] as Array) + (side["bench"] as Array)).map(func(p): return float(Ovr.of(p)))
		var wages: Array = list.map(func(p): return int(p.get("salary", 0)))
		out[str(code)] = {"ovr22": _mean(ovrs), "pay": Contracts.payroll(list),
				"pct": 100.0 * Contracts.payroll(list) / maxf(1.0, float(gs.salary_cap)),
				"rich": wages.filter(func(w): return w >= 1000000).size(), "top": wages.max(),
				"phase": str(gs._club_phase(str(code))),
				"dials": "%d/%d/%d" % ClubBudget.AREA_ORDER.map(func(a): return gs.club_budget_level(str(code), a))}
	return out


## A whole season: every round and final gets made-up scores, and every list
## its week's XP, spending and ageing, as GameState's week steps do it.
func _season(gs, clubs: Dictionary, per_point: float) -> void:
	while not gs.season.is_regular_done():
		gs._advance_prep()
		var played := []
		for m in gs.season.fixture[gs.season.round_index]:
			var res := _result(gs, m, clubs, per_point)
			if res.is_empty():
				continue
			res["round"] = gs.season.round_index + 1
			gs.season.record_regular(res)
			played.append(res)
		gs.season.results.append(played)
		gs.season.round_index += 1
		gs.season.recalc_ladder()
		gs.last_phase = "regular"
		MidseasonDraft.after_round(gs)
		BoardPitch.after_round(gs, played)
		_train(gs, played)
		Growth.age_round(gs.season.lists, gs.season.regular_rounds())
	gs.ensure_finals()
	while not gs.season.is_season_over():
		var week := []
		for m in gs.season._finals_ready():
			var f: Dictionary = m[1]
			var res := _result(gs, f, clubs, per_point)
			gs.season.record_final(f, res)
			week.append(res)
		gs.season.complete_finals_week(week)
		gs.last_phase = "done" if gs.season.is_season_over() else "finals"
		_train(gs, week)
		BoardPitch.after_round(gs, week)


func _result(gs, m: Dictionary, clubs: Dictionary, per_point: float) -> Dictionary:
	var h := str(m.get("home", ""))
	var a := str(m.get("away", ""))
	if h == "" or a == "":
		return {}
	var margin := int(round((clubs[h]["ovr22"] - clubs[a]["ovr22"]) * per_point + HOME_POINTS + rng.randfn(0.0, LUCK)))
	if margin == 0:
		margin = 1
	var roster := []
	var players := {}
	for code in [h, a]:
		var side := Ratings.select_side(gs.season.lists[code], gs.season.selections.get(code, {}))
		var row: Array = (side["ground"] as Array) + (side["bench"] as Array)
		roster.append(row.map(func(p): return {"id": str(p["id"])}))
		for p in row:
			players[str(p["id"])] = GAME
	return {"home": h, "away": a, "score": [85 + floori(margin / 2.0), 85 - ceili(margin / 2.0)],
			"roster": roster, "players": players}


func _train(gs, results: Array) -> void:
	for res in results:
		if [res["home"], res["away"]].has(gs.my_club):
			gs._grant_match_xp(res)
			for p in gs.my_list:
				gs.ai_spend_xp(p)
	gs._train_rivals(results)
	for res in results:
		Awards.tally_match(gs.season_tally, res, not res.has("tag"))


func _year_lines(gs, seed: int, year: int, clubs: Dictionary, order: Array, premier: String) -> void:
	var pct := []
	var ovr := []
	var rich := 0
	var top := 0
	for code in order:
		var c: Dictionary = clubs[code]
		pct.append(c["pct"])
		ovr.append(c["ovr22"])
		rich += int(c["rich"])
		top = maxi(top, int(c["top"]))
		print("CLUB %d %d %s%s %s %.1f %.2f %d %.1f %d %s" % [seed, year, code, "*" if code == gs.my_club else "",
				c["phase"], c["pct"], c["pay"] / 1e6, c["rich"], c["ovr22"], order.find(code) + 1, c["dials"]])
	print("YEAR %d %d %.2f %.1f %.1f %.1f %d %d %s %.1f" % [seed, year, gs.salary_cap / 1e6, _mean(pct),
			pct.min(), pct.max(), rich, top / 1000, premier, ovr.max() - ovr.min()])


## Who is paid under his price as the season starts, rivals only: each group's players a club,
## share of the cap, and its pay against what the same players would ask today.
func _why_line(gs, seed: int, year: int) -> void:
	var pay := {}
	var ask := {}
	var heads := {}
	var clubs := 0
	var ovr := 0.0
	var men := 0
	for code in gs.season.lists:
		if str(code) == gs.my_club:
			continue
		clubs += 1
		for p in gs.season.lists[code]:
			var wage := int(p.get("salary", 0))
			var group := "senior"
			if str(p.get("drafted_type", "")) != "" and year - int(p.get("drafted_year", 0)) <= 3:
				group = "draftee"
			elif wage <= int(Contracts.senior_min() * 1.1):
				group = "minimum"
			pay[group] = int(pay.get(group, 0)) + wage
			ask[group] = int(ask.get(group, 0)) + Contracts.asking_salary(p)
			heads[group] = int(heads.get(group, 0)) + 1
			ovr += float(Rating.ovr(p, 64))
			men += 1
	var bits := []
	for g in ["draftee", "minimum", "senior"]:
		bits.append("%s n=%.1f pay=%.1f ask=%.1f" % [g, float(heads.get(g, 0)) / clubs,
				100.0 * int(pay.get(g, 0)) / clubs / gs.salary_cap, 100.0 * int(ask.get(g, 0)) / clubs / gs.salary_cap])
	print("WHY %d %d list=%.1f ovr=%.1f | %s" % [seed, year, float(men) / clubs, ovr / men, " | ".join(PackedStringArray(bits))])
	_parts_line(gs, seed, year)


## What moves the asking price, over every rival player: the lists priced on rating and on worth (% of the cap), then
## the points age, form, potential and durability each add to or take off his rating.
func _parts_line(gs, seed: int, year: int) -> void:
	var sum := {"rated": 0.0, "asked": 0.0, "age": 0.0, "old": 0.0, "form": 0.0, "pot": 0.0, "durable": 0.0, "dur": 0.0, "unhappy": 0.0}
	var men := 0.0
	var clubs := 0.0
	for code in gs.season.lists:
		if str(code) == gs.my_club:
			continue
		clubs += 1.0
		for p in gs.season.lists[code]:
			var ov := float(Rating.ovr(p, 64))
			var age := float(p.get("age", 25.0))
			var dur := float((p.get("attr", {}) as Dictionary).get("durability", 75))
			men += 1.0
			sum["rated"] += Contracts.pay(Contracts.market_price(int(ov)))
			sum["asked"] += Contracts.asking_salary(p)
			sum["age"] += age
			sum["old"] -= 1.08 * maxf(0.0, age - 29.0)
			sum["form"] += 0.2 * (Contracts.form(p) - ov)
			sum["pot"] += 0.3 * (maxf(ov, float(p.get("potential", ov))) - ov)
			sum["dur"] += dur
			sum["durable"] += (ov - Rating.SCALE_ZERO) * (Contracts.durability_factor(dur) - 1.0)
			sum["unhappy"] += 1.0 if ClubLife.morale(p) < 40 else 0.0
	print("PARTS %d %d rated=%.1f asked=%.1f | age=%.1f old=%.2f form=%.2f pot=%.2f dur=%.1f durable=%.2f unhappy=%.1f" % [seed, year,
			100.0 * sum["rated"] / clubs / gs.salary_cap, 100.0 * sum["asked"] / clubs / gs.salary_cap, sum["age"] / men, sum["old"] / men,
			sum["form"] / men, sum["pot"] / men, sum["dur"] / men, sum["durable"] / men, 100.0 * sum["unhappy"] / men])


## The season's use of the cap tools (row 194), every club.
func _cap_line(gs, seed: int, year: int) -> void:
	var over := []
	var carried := 0
	var found := []
	var under := 0
	var front := 0
	var back := 0
	for code in gs.season.lists:
		var list: Array = gs.season.lists[code]
		var bill: int = Contracts.payroll(list) + gs.dead_for(code)
		var e: Dictionary = CapRules.entry(gs, str(code))
		if bill > gs.cap_for(code):
			over.append("%s:%d/%d" % [code, (bill - gs.cap_for(code)) / 1000, int(e.get("over", 0)) / 1000])
		if int(e.get("fine", 0)) > 0:
			found.append("%s:%d" % [code, int(e["fine"]) / 1000])
		carried += 1 if CapRules.bank_room(gs, str(code)) > 0 else 0
		under += 1 if bill < CapRules.floor_pay(gs, str(code)) else 0
		for p in list:
			var w := CapRules.wages_of(p)
			if w.size() > 1:
				front += 1 if int(w[0]) > int(w[-1]) else 0
				back += 1 if int(w[0]) < int(w[-1]) else 0
	print("CAP %d %d over=%s found=%s carried=%d under_floor=%d front=%d back=%d" % [seed, year, over, found, carried, under, front, back])


## AFL help (row 195): clubs under five wins this season, and those helped after it.
func _help_line(gs, seed: int, year: int, few: Array) -> void:
	print("HELP %d %d under5=%s helped=%s count=%s yours=%s" % [seed, year, few, AflHelp.helped(gs, year),
			gs.afl_help.get("bad", {}), gs.my_club])


## The pitches for this season (row 195): who asked its board, at what chance, and what it said.
func _pitch_line(gs, seed: int, year: int) -> void:
	var asked := []
	for code in gs.season.clubs:
		var a := BoardPitch.asked(gs, str(code), year)
		if not a.is_empty():
			asked.append("%s:%d%s" % [code, int(a["chance"]), "y" if bool(a["yes"]) else "n"])
	var conf: Array = gs.season.clubs.map(func(c): return BoardPitch.confidence(gs, str(c)))
	print("PITCH %d %d asked=%s confidence=%d/%.0f/%d raised=%s help=%s" % [seed, year, asked, conf.min(), _mean(conf), conf.max(),
			gs.club_goals.keys().filter(func(c): return bool(gs.club_goals[c].get("raised", false))).map(
				func(c): return "%s:%s" % [c, gs.club_goals[c]["key"]]),
			gs.season.clubs.filter(func(c): return AflHelp.money(gs, str(c), year) > 0)])


## Club revenue, coach wages, departments and tax (row 193), every club.
func _money_line(gs, seed: int, year: int) -> void:
	var sums := {"revenue": [], "limit": [], "wages": [], "dials": [], "tax": [], "left": []}
	var taxed := []
	var again := 0
	var steps := [0, 0, 0, 0]
	for code in gs.season.lists:
		var book := ClubMoney.book(gs, str(code), year)
		sums["revenue"].append(ClubMoney.revenue(gs, str(code)) / 1e6)
		for k in book:
			sums[k].append(int(book[k]) / 1e6)
		if int(book["tax"]) > 0:
			taxed.append(str(code))
			again += 1 if ClubMoney.repeated(gs, str(code), year) else 0
		for area in ClubBudget.AREA_ORDER:
			steps[gs.club_budget_level(str(code), area)] += 1
	var over_ask := 0
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		var stints: Array = c.get("stints", [])
		if str(c.get("status", "")) == "club" and not stints.is_empty() and int(stints[-1][2]) == year \
				and int(c.get("wage", 0)) > ClubMoney.coach_ask(c, str(c["job"])) * 1.05:
			over_ask += 1
	var rng3 := func(k: String) -> String: return "%.2f/%.2f/%.2f" % [sums[k].min(), _mean(sums[k]), sums[k].max()]
	print("MONEY %d %d revenue=%s limit=%s wages=%s dials=%s tax=%d left=%s taxed=%s repeat=%d over_ask=%d steps=%s" % [seed, year,
			rng3.call("revenue"), rng3.call("limit"), rng3.call("wages"), rng3.call("dials"), roundi(_mean(sums["tax"]) * 1000),
			rng3.call("left"), taxed, again, over_ask, steps])


## The league's 40 best under 33 at rival clubs: {id: {club, due}}.
func _stars(gs) -> Dictionary:
	var all := []
	for code in gs.season.lists:
		if str(code) == gs.my_club:
			continue
		for p in gs.season.lists[code]:
			if float(p.get("age", 25.0)) < 33.0:
				all.append([Ovr.of(p), str(p["id"]), str(code), int(p.get("contract_years", 1)) <= 1])
	all.sort_custom(func(a, b): return a[0] > b[0] if a[0] != b[0] else a[1] < b[1])
	var out := {}
	for row in all.slice(0, 40):
		out[row[1]] = {"club": row[2], "due": row[3]}
	return out


func _stars_line(gs, seed: int, year: int, stars: Dictionary) -> void:
	var where := {}
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			where[str(p["id"])] = str(code)
	var kept := 0
	var due := 0
	var due_kept := 0
	for id in stars:
		var stayed: bool = where.get(id, "") == stars[id]["club"]
		kept += 1 if stayed else 0
		due += 1 if stars[id]["due"] else 0
		due_kept += 1 if stars[id]["due"] and stayed else 0
	print("STARS %d %d %d %d %d %d" % [seed, year, stars.size(), kept, due, due_kept])


func _mean(a: Array) -> float:
	var t := 0.0
	for v in a:
		t += float(v)
	return t / maxf(1.0, a.size())


func _sd(a: Array) -> float:
	var m := _mean(a)
	return sqrt(_mean(a.map(func(v): return pow(float(v) - m, 2.0))))


func _corr(pairs: Array) -> float:
	var x: Array = pairs.map(func(p): return p[0])
	var z: Array = pairs.map(func(p): return p[1])
	var mx := _mean(x)
	var mz := _mean(z)
	return _mean(pairs.map(func(p): return (p[0] - mx) * (p[1] - mz))) / maxf(0.0001, _sd(x) * _sd(z))
