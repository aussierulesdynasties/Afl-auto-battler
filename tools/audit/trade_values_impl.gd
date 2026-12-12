extends RefCounted
## Row 235 (director 2026-12-07 playtest: "established players go for a
## third-round pick"; "Find the cause first"). Measurement only: no rule is
## changed and no formula is worked out here. One seeded career per seed, its
## first season on autopilot, then the trade period; for every trade rivals
## made with each other it prints what each club thought each piece was worth,
## read from the game's own functions (GameState._club_verdict, the verdict
## the market itself asked for; TradeValue.value and its parts; Contracts.
## draft_spot_floor; TradeRequests.KEEP).
##
## How the values at the time of each trade are read: the market runs inside
## GameState.open_offseason, so afterwards the audit puts every traded player
## and pick back where it came from (last trade first), then walks the trades
## forward again in order, asking both clubs' verdicts on each as the lists
## stood. "replay ok" on a line means both clubs said yes again and both were
## in the phase the game logged: the lists are as they were.
##
## Args: seeds (comma list, default 301) seasons (default 1).
## Env: TV_START=draft (default: the League Draft career of tools/balance/
##      dynasty.gd) or real (the real lists with a Forge club, as
##      draftee_requests_impl); TV_CLUB (the club you coach on the real lists,
##      default RIC; rivals never trade with it here).
##   godot --headless --path . --script tools/audit/run_audit.gd -- trade_values_impl 301 1
##
## Lines:
##   TRADE  one per rival trade: who, the player (age, rating, where he stood
##          in the selling club's side), the seller's price and every factor in
##          it, the price with each discount taken out, the buyer's value, and
##          what was paid with its worth to each club.
##   FLAG   a TRADE that sold a player for picks only, none earlier than
##          round 3; whether he was 25 or older and rated 78 or more; and which
##          discounts were decisive (taken out alone, the seller would have
##          refused this bid).
##   PICKS  what this year's first pick of each round is worth to a club in
##          each phase, on the same scale as every price.
##   WATCH  Chol, Mitchell Edwards and Hetherton, traded or not.
##   SUMMARY per career, TOTAL over all.
##
## "fit" taken out means counted as the least a club counts a starter
## (TradeValue.fit's 0.8) instead of 0.65 (bench) or 0.4 (no game); every other
## discount taken out means its factor at 1. "form" is how much of his "now"
## value is left when his Form is below his rating (TradeValue.now_rating).
const WATCH := ["Chol", "Mitchell Edwards", "Hetherton"]
const FLAG_AGE := 25.0
const FLAG_OVR := 78
const FLAG_ROUND := 3
const FIT_STARTER := 0.8
const DISCOUNTS := ["fit", "form", "runway", "cover", "availability", "contract", "durability", "asked_out"]
const CODE := "COB"

var dyn = load("res://tools/balance/dynasty.gd").new()
var gs
var _prospects := {}
var total := {"trades": 0, "asked": 0, "senior": 0, "late": 0, "flag": 0, "why": {}, "side": {}}


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := str(args[1]) if args.size() > 1 else "301"
	var seasons := int(args[2]) if args.size() > 2 else 1
	gs = GameDB.get_tree().root.get_node("GameState")
	for sd in seeds.split(",", false):
		_career(int(sd), seasons)
	print("TOTAL | rival trades %d, %d of them for a player who asked out | a player sold for picks only, none before round %d: %d | of those, %d+ and rated %d+: %d (all trades of such players: %d) | decisive discount in the late-pick sales (one sale can have several) %s | where those players stood at their clubs %s" % [
			int(total["trades"]), int(total["asked"]), FLAG_ROUND, int(total["late"]), int(FLAG_AGE), FLAG_OVR,
			int(total["flag"]), int(total["senior"]), str(total["why"]), str(total["side"])])


func _career(seed: int, seasons: int) -> void:
	gs.reset()
	gs.autosave_enabled = false
	gs.career_seed = seed
	gs.replay_seed = seed
	var real := OS.get_environment("TV_START") == "real"
	var user := ""
	if real:
		var problem: String = gs.create_club({"name": "Coburg", "short": "Lions", "code": CODE, "location": "coburg",
				"primary": "#13234B", "secondary": "#C8102E", "accent": "#F5F5F5", "design": "sash", "kit": "p/s/a"})
		if problem != "":
			push_error(problem)
			return
		gs.set_canberra(true)
		gs.real_after_draft = not GameDB.national_draft.is_empty()
		gs.begin_real_lists()
		user = OS.get_environment("TV_CLUB") if OS.get_environment("TV_CLUB") != "" else "RIC"
		gs.choose_real_club(user)
		_ai_finish(gs.draft)
		gs.finish_intake_draft()
	else:
		var d: Draft = dyn.make_upside_draft(seed, 5)
		user = d.user_club if d.user_club != "" else str(d.draft_order[0])
		gs.draft = d
		gs.start_season(user, [])
	for y in range(seasons):
		while OS.get_environment("TV_SKIP") != "1" and not gs.season.is_season_over():
			gs.advance()
		var before := _orders()
		var rookies := {}
		for code in gs.season.lists:
			for p in gs.season.lists[code]:
				if p.has("rookie_list"):
					rookies[str(p["id"])] = p["rookie_list"]
		# A rival board's letter or a sacking holds the off-season until the coach
		# answers: he stays where he is, or takes the first job offered.
		if ClubMoves.letter_open(gs):
			ClubMoves.decline_letter(gs)
		if gs.is_sacked() and not ClubMoves.offers(gs).is_empty():
			ClubMoves.take_first_offer(gs)
			user = str(gs.my_club)
		if OS.get_environment("TV_SKIP") == "1":
			gs.season.round_index = gs.season.fixture.size()   # scratch: no match engine
		gs.open_offseason()
		if not gs.offseason_open():
			print("NO MARKET seed=%d year=%d: the off-season did not open" % [seed, int(gs.season_year)])
			return
		_market(seed, user, "real" if real else "draft", before, rookies)
		if y == seasons - 1:
			break
		if real:
			if gs.begin_intake_draft():
				_ai_finish(gs.draft)
				gs.finish_intake_draft()
			else:
				gs.start_next_season()
		elif not dyn._offseason(gs, user, {"resigned": 0, "released": 0, "signed": 0, "trades": 0,
				"trade_in": [], "trade_out": 0}):
			push_error("trade_values: off-season %d of seed %d did not complete" % [y, seed])
			return


func _ai_finish(draft: Draft) -> void:
	var guard := 0
	draft.auto_until_user_turn()
	while not draft.is_finished() and guard < 8000:
		guard += 1
		var cand := draft._best_ai_pick(draft.current_club())
		if cand.is_empty() or not draft._draft_pick(draft.current_club(), cand):
			draft._skip_current_pick()
		draft.auto_until_user_turn()


## Every list's player ids in order.
func _orders() -> Dictionary:
	var out := {}
	for code in gs.season.lists:
		out[str(code)] = (gs.season.lists[code] as Array).map(func(p): return str(p["id"]))
	return out


## Puts every list back in the order of `orders` (players not in it stay last,
## in the order they are in now).
func _reorder(orders: Dictionary) -> void:
	for code in gs.season.lists:
		var list: Array = gs.season.lists[code]
		var at := {}
		var ids: Array = orders.get(str(code), [])
		for i in range(ids.size()):
			at[str(ids[i])] = i
		var rows := []
		for i in range(list.size()):
			rows.append([int(at.get(str(list[i]["id"]), 100000 + i)), list[i]])
		rows.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
		list.clear()
		for r in rows:
			list.append(r[1])


## Moves a player between lists and nothing else (GameState._join also renumbers
## him and marks him as arrived; the trade already did that once).
func _move_player(p: Dictionary, from: String, to: String) -> void:
	(gs.season.lists[from] as Array).erase(p)
	(gs.season.lists[to] as Array).append(p)
	p["club"] = to


## The market's trades, valued as each was made.
func _market(seed: int, user: String, start: String, before: Dictionary, rookies: Dictionary) -> void:
	var year: int = gs.season_year
	var rows: Array = gs.offseason_log.filter(func(e):
		return str(e.get("kind", "")) == "ai_trade" and e.has("phases") and not bool(e.get("night", false)))
	var after := _orders()
	# The assets of every trade, found where they are now.
	var deals := []
	for e in rows:
		var buyer := str(e["club"])
		var seller := str(e["with"])
		var target: Dictionary = gs._find_player(str((e["in"] as Array)[0]))
		var players := []
		var picks := []
		for id in e["out"]:
			if str(id).begins_with("pick:"):
				picks.append(str(id))
			else:
				players.append(gs._find_player(str(id)))
		deals.append({"e": e, "buyer": buyer, "seller": seller, "target": target, "players": players, "picks": picks})
	# Back to the lists as the market opened: the last trade undone first.
	for k in range(deals.size() - 1, -1, -1):
		var d: Dictionary = deals[k]
		var tid := str(d["target"]["id"])
		_move_player(d["target"], d["buyer"], d["seller"])
		for q in d["players"]:
			_move_player(q, d["seller"], d["buyer"])
		for id in d["picks"]:
			gs._move_asset(gs.pick_asset(str(id)), d["seller"], d["buyer"])
		if (d["e"] as Dictionary).has("request") and not gs.trade_requests.has(tid):
			gs.trade_requests[tid] = {"why": str(d["e"]["request"]), "club": d["seller"], "to": [d["buyer"]]}
		for q in [d["target"]] + (d["players"] as Array):
			if rookies.has(str(q["id"])):
				q["rookie_list"] = rookies[str(q["id"])]
	_reorder(before)
	gs._freeze_league(true)
	_prospects = gs.trade_prospects()
	var stats := {"trades": 0, "asked": 0, "senior": 0, "late": 0, "flag": 0, "why": {}, "side": {}}
	var seen := {}
	# What this year's picks are worth on the same scale, for reading the prices.
	var cls: Array = _prospects.get(str(year), [])
	var clubs := maxi(1, GameDB.active_clubs(year).size())
	var anchors := PackedStringArray()
	for phase in TradeValue.PHASES:
		var bits := PackedStringArray()
		for rnd in range(1, 5):
			var spot := (rnd - 1) * clubs + 1
			if spot <= cls.size():
				bits.append("round %d first pick (%d) %.3f" % [rnd, spot, TradeValue.pick_value([[spot, 1.0]], cls, phase)])
		anchors.append("%s: %s" % [phase, ", ".join(bits)])
	print("PICKS seed=%d year=%d class of %d | %s" % [seed, year, cls.size(), " | ".join(anchors)])
	for k in range(deals.size()):
		var d: Dictionary = deals[k]
		_trade_line(seed, year, start, k + 1, d, stats, seen)
		# The trade again, as the market made it.
		_move_player(d["target"], d["seller"], d["buyer"])
		(d["target"] as Dictionary).erase("rookie_list")
		gs.trade_requests.erase(str(d["target"]["id"]))
		for q in d["players"]:
			_move_player(q, d["buyer"], d["seller"])
			(q as Dictionary).erase("rookie_list")
			gs.trade_requests.erase(str(q["id"]))
		for id in d["picks"]:
			gs._move_asset(gs.pick_asset(str(id)), d["buyer"], d["seller"])
		gs._freeze_league(true)
	# The named players, wherever they are once trades between rivals are done.
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			var who: String = GameDB.player_display_name(p)
			for name in WATCH:
				if who.contains(name):
					_watch_line(seed, year, str(code), p, seen, user)
	gs._freeze_league(false)
	_reorder(after)
	print("SUMMARY seed=%d year=%d start=%s you=%s | rival trades %d, %d of them for a player who asked out | a player sold for picks only, none before round %d: %d | of those, %d+ and rated %d+: %d (all trades of such players: %d) | decisive discount in the late-pick sales %s | where those players stood %s" % [
			seed, year, start, user, int(stats["trades"]), int(stats["asked"]), FLAG_ROUND, int(stats["late"]),
			int(FLAG_AGE), FLAG_OVR, int(stats["flag"]), int(stats["senior"]), str(stats["why"]), str(stats["side"])])
	for key in ["trades", "asked", "senior", "late", "flag"]:
		total[key] = int(total[key]) + int(stats[key])
	for key in ["why", "side"]:
		for w in stats[key]:
			total[key][w] = int((total[key] as Dictionary).get(w, 0)) + int(stats[key][w])


## Last season's games as a trade verdict reads them (GameState.trade_context).
func _games(p: Dictionary) -> int:
	var id := str(p["id"])
	if gs.season_tally.has(id):
		return int((gs.season_tally[id] as Dictionary).get("games", 0))
	return -1


## Where a player stands in his club's side: "starter" (the 18), "bench" or "outside".
func _stands(club: String, p: Dictionary) -> String:
	var side: Dictionary = TradeValue.side_of(gs.season.lists[club])
	for q in side["ground"]:
		if str(q["id"]) == str(p["id"]):
			return "starter"
	for q in side["bench"]:
		if str(q["id"]) == str(p["id"]):
			return "bench"
	return "outside"


## What `club` counts its own player `p` for when it gives him up, as
## Contracts.evaluate_trade does (its side without him), with every factor
## TradeValue.value read on the way.
func _own(club: String, p: Dictionary) -> Dictionary:
	var phase: String = gs.club_phase(club)
	var without: Array = (gs.season.lists[club] as Array).filter(func(q): return q != p)
	var bars := TradeValue.selection_bars(without)
	var proj := TradeValue.selection_bars(without, true)
	var games := _games(p)
	var v := TradeValue.value(p, {"phase": phase, "bars": bars, "proj": proj, "games": games, "own": true})
	var w: Array = TradeValue.WEIGHTS[phase]
	var id := str(p["id"])
	var asked: bool = gs.trade_requests.has(id) and str(gs.trade_requests[id]["club"]) == club
	# Form below his rating lowers the rating his football now is judged on
	# (TradeValue.now_rating): how much of "now" that leaves, on the game's curve.
	var form := Contracts.form(p)
	var short := 0.2 * maxf(0.0, float(Rating.ovr(p, 64)) - form)
	var form_x := TradeValue.curve(TradeValue.now_rating(p)) / TradeValue.curve(TradeValue.now_rating(p) + short)
	var guard := 1.25 if phase == "rebuilding" and TradeValue.future_rating(p) >= TradeValue.now_rating(p) + 3.6 else 1.0
	var out := {"phase": phase, "w_now": float(w[0]), "w_future": float(w[1]),
			"now": float(v["now"]), "future": float(v["future"]), "total": float(v["total"]),
			"now_rating": TradeValue.now_rating(p), "future_rating": TradeValue.future_rating(p),
			"fit": TradeValue.fit(p, bars), "form": form_x, "form_rating": form, "availability": TradeValue.availability(p, games),
			"runway": TradeValue.runway(p), "cover": TradeValue.cover(p, proj),
			"contract": TradeValue.contract_factor(p),
			"durability": Contracts.durability_factor(float((p.get("attr", {}) as Dictionary).get("durability", 75))),
			"guard": guard, "asked_out": TradeRequests.KEEP if asked else 1.0,
			"floor": Contracts.draft_spot_floor(p, gs.season_year, _prospects, phase),
			"first": TradeRequests.first_contract(p, gs.season_year)}
	out["price"] = maxf(float(out["total"]) * float(out["asked_out"]), float(out["floor"]))
	# The factors read above, put together, must give the game's own total.
	out["adds_up"] = absf(_price_without(out, []) - float(out["price"])) < 0.0005 * maxf(1.0, float(out["price"]))
	return out


## The seller's price from the parts the game returned, with the named
## discounts taken out (see the header).
func _price_without(o: Dictionary, off: Array) -> float:
	var now := float(o["now"])
	var future := float(o["future"])
	if off.has("fit") and float(o["fit"]) < FIT_STARTER:
		now = now / float(o["fit"]) * FIT_STARTER
	if off.has("form"):
		now /= float(o["form"])
	if off.has("availability"):
		now /= float(o["availability"])
	if off.has("runway"):
		future /= float(o["runway"])
	if off.has("cover"):
		future /= float(o["cover"])
	var contract := 1.0 if off.has("contract") and float(o["contract"]) < 1.0 else float(o["contract"])
	var dur := 1.0 if off.has("durability") and float(o["durability"]) < 1.0 else float(o["durability"])
	var keep := 1.0 if off.has("asked_out") else float(o["asked_out"])
	return maxf((float(o["w_now"]) * now + float(o["w_future"]) * future) * contract * dur * float(o["guard"]) * keep,
			float(o["floor"]))


## The pick in this year's draft a club in `phase` counts for about `value`:
## the earliest spot worth no more than it (TradeValue.pick_value, earlier
## picks never worth less than later ones).
func _as_pick(value: float, phase: String) -> String:
	var cls: Array = _prospects.get(str(gs.season_year), [])
	var n := cls.size()
	if n == 0:
		return "no class"
	if TradeValue.pick_value([[1, 1.0]], cls, phase) <= value:
		return "pick 1 or better"
	if TradeValue.pick_value([[n, 1.0]], cls, phase) > value:
		return "less than the last pick (%d)" % n
	var lo := 1    # worth more than value
	var hi := n    # worth no more than value
	while hi - lo > 1:
		var mid := (lo + hi) / 2
		if TradeValue.pick_value([[mid, 1.0]], cls, phase) <= value:
			hi = mid
		else:
			lo = mid
	var clubs := maxi(1, GameDB.active_clubs(gs.season_year).size())
	return "about pick %d, round %d" % [hi, int(ceil(float(hi) / float(clubs)))]


## Why he asked out; "unsettled" says which of its two causes (GameState.
## _collect_trade_requests: his group was broken up, or his ambition soured).
func _asked_why(p: Dictionary, why: String) -> String:
	if why != "unsettled":
		return why
	return "unsettled (his group was broken up)" if int(p.get("faction_out", 0)) == int(gs.season_year) \
			else "unsettled (his ambition for the season soured)"


## His draft record as the first-contract rules read it (TradeRequests.first_contract).
func _drafted(p: Dictionary, first: bool) -> String:
	if not p.has("drafted_year"):
		return ", no draft year on record (never counts as a first-contract draftee)"
	var spot := int(p.get("draft_pick", 0))
	if spot < 1:
		spot = int(p.get("drafted_pick", 0))
	return ", drafted %d%s, %s" % [int(p["drafted_year"]), (" pick %d" % spot) if spot > 0 else "",
			"on his first contract" if first else "past his first contract"]


func _who(p: Dictionary) -> String:
	return "%s age %.1f rated %d pot %d %s" % [GameDB.player_display_name(p), float(p.get("age", 0.0)),
			int(Rating.ovr(p, 64)), int(p.get("potential", 0)), str(p.get("role", ""))]


func _factors(o: Dictionary) -> String:
	return "phase %s weights now %.2f future %.2f | now %.3f [rating %.1f after form %.0f (x%.2f), fit %.2f, availability %.2f] future %.3f [rating %.1f, runway %.2f, cover %.2f] | contract %.2f durability %.2f rebuild-guard %.2f asked-out %.2f first-contract floor %.3f%s" % [
			str(o["phase"]), float(o["w_now"]), float(o["w_future"]), float(o["now"]), float(o["now_rating"]),
			float(o["form_rating"]), float(o["form"]), float(o["fit"]), float(o["availability"]), float(o["future"]), float(o["future_rating"]),
			float(o["runway"]), float(o["cover"]), float(o["contract"]), float(o["durability"]), float(o["guard"]),
			float(o["asked_out"]), float(o["floor"]), "" if bool(o["adds_up"]) else " (PARTS DO NOT ADD UP)"]


func _trade_line(seed: int, year: int, start: String, n: int, d: Dictionary, stats: Dictionary, seen: Dictionary) -> void:
	var buyer := str(d["buyer"])
	var seller := str(d["seller"])
	var target: Dictionary = d["target"]
	var e: Dictionary = d["e"]
	var margin: float = Contracts.TRADE_MARGIN
	var pkg := []
	for q in d["players"]:
		pkg.append(q)
	var pick_rounds := []
	var bad_pick := false
	for id in d["picks"]:
		var pk: Dictionary = gs.pick_asset(str(id))
		if pk.is_empty() or str(pk["owner"]) != buyer:
			bad_pick = true
			continue
		pkg.append(pk)
		pick_rounds.append(int(pk["round"]))
	var stands := _stands(seller, target)
	var o := _own(seller, target)
	var sv: Dictionary = gs._club_verdict(seller, buyer, [target], pkg, margin, _prospects)
	var bv: Dictionary = gs._club_verdict(buyer, seller, pkg, [target], margin, _prospects)
	var phases := [str(gs.club_phase(buyer)), str(gs.club_phase(seller))]
	var faithful: bool = not bad_pick and bool(sv["ok"]) and bool(bv["ok"]) and phases == e.get("phases", []) \
			and absf(float(sv.get("out", -1.0)) - float(o["price"])) < 0.0005 * maxf(1.0, float(o["price"]))
	# The buyer's side: what it gives up of its own, and how he fits its side.
	var remaining: Array = (gs.season.lists[buyer] as Array).filter(func(q): return not (d["players"] as Array).has(q))
	var buyer_fit := TradeValue.fit(target, TradeValue.selection_bars(remaining))
	var paid := PackedStringArray()
	for a in pkg:
		if Contracts.is_pick(a):
			paid.append("%s (round %d%s): worth %.3f to %s, %.3f to %s" % [str(a["name"]), int(a["round"]),
					(", pick %d" % int(a["spot"])) if int(a["spot"]) > 0 else ", a later draft",
					float(gs._worth_to(seller, a, _prospects)), seller, float(gs._worth_to(buyer, a, _prospects)), buyer])
		else:
			var qo := _own(buyer, a)
			var alone: Dictionary = gs._club_verdict(seller, buyer, [target], [a], margin, _prospects)
			paid.append("%s (%s at %s): worth %.3f to %s, %.3f to %s" % [_who(a), _stands(buyer, a), buyer,
					float(alone.get("in", 0.0)), seller, float(qo["price"]), buyer])
	# Which discount, taken out alone, would have had the seller refuse this bid.
	var took := float(sv.get("in", 0.0))
	var decisive := []
	var without := PackedStringArray()
	for key in DISCOUNTS:
		var price := _price_without(o, [key])
		if price <= float(o["price"]) + 0.000001:
			continue
		without.append("%s %.3f" % [key, price])
		if took < price * (1.0 + margin):
			decisive.append(key)
	var full := _price_without(o, DISCOUNTS)
	if decisive.is_empty():
		decisive.append("all together" if took < full * (1.0 + margin) else "none: sold for at least his undiscounted price")
	var age := float(target.get("age", 0.0))
	var ovr := int(Rating.ovr(target, 64))
	var senior := age >= FLAG_AGE and ovr >= FLAG_OVR
	var late: bool = (d["players"] as Array).is_empty() and not pick_rounds.is_empty() \
			and int(pick_rounds.min()) >= FLAG_ROUND
	seen[str(target["id"])] = n
	print("TRADE seed=%d year=%d start=%s n=%d %s | %s (%s) buy from %s (%s)%s | %s | at %s: %s, %d games last season, %d years left at $%d%s | SELLER price %.3f (%s) | %s | price with one discount out: %s | with all out %.3f (%s) | BUYER counts him %.3f (%s), fit %.2f, and what it paid %.3f | SELLER counts what it got %.3f | PAID %s | decisive: %s" % [
			seed, year, start, n, "replay ok" if faithful else "REPLAY MISMATCH (seller %s, buyer %s, phases %s logged %s, verdict out %.3f)" % [
					str(sv.get("code", "")), str(bv.get("code", "")), str(phases), str(e.get("phases", [])), float(sv.get("out", -1.0))],
			buyer, phases[0], seller, phases[1], (", he asked out: %s" % _asked_why(target, str(e["request"]))) if e.has("request") else "",
			_who(target), seller, stands, maxi(0, _games(target)), int(target.get("contract_years", 1)),
			int(target.get("salary", 0)), _drafted(target, bool(o["first"])),
			float(o["price"]), _as_pick(float(o["price"]), str(o["phase"])), _factors(o),
			", ".join(without) if not without.is_empty() else "none applied",
			full, _as_pick(full, str(o["phase"])),
			float(bv.get("in", 0.0)), _as_pick(float(bv.get("in", 0.0)), phases[0]), buyer_fit, float(bv.get("out", 0.0)),
			took, "; ".join(paid), ", ".join(decisive)])
	stats["trades"] = int(stats["trades"]) + 1
	if e.has("request"):
		stats["asked"] = int(stats["asked"]) + 1
	if senior:
		stats["senior"] = int(stats["senior"]) + 1
	if late:
		stats["late"] = int(stats["late"]) + 1
		if senior:
			stats["flag"] = int(stats["flag"]) + 1
		for key in decisive:
			stats["why"][key] = int((stats["why"] as Dictionary).get(key, 0)) + 1
		stats["side"][stands] = int((stats["side"] as Dictionary).get(stands, 0)) + 1
		print("FLAG seed=%d n=%d | %d+ and rated %d+: %s | %s, %s at %s, went to %s for %s | seller price %.3f (%s), undiscounted %.3f (%s), buyer counts him %.3f | decisive: %s" % [
				seed, n, int(FLAG_AGE), FLAG_OVR, "yes" if senior else "no", _who(target), stands, seller, buyer, ", ".join(pkg.map(func(a): return str(a["name"]))),
				float(o["price"]), _as_pick(float(o["price"]), str(o["phase"])), full, _as_pick(full, str(o["phase"])),
				float(bv.get("in", 0.0)), ", ".join(decisive)])


## One of the named players once the rivals' trades are done: where he is and
## what his club counts him for now.
func _watch_line(seed: int, year: int, club: String, p: Dictionary, seen: Dictionary, user: String) -> void:
	var o := _own(club, p)
	var id := str(p["id"])
	print("WATCH seed=%d year=%d | %s | now at %s%s, %s, %d games last season | %s | %s | his club's price now %.3f (%s) | %s | with all discounts out %.3f (%s)" % [
			seed, year, _who(p), club, " (your club: rivals never trade with it here)" if club == user else "",
			_stands(club, p), maxi(0, _games(p)),
			("traded: TRADE n=%d" % int(seen[id])) if seen.has(id) else "not traded between rivals",
			("asked out: %s" % str(gs.trade_requests[id]["why"])) if gs.trade_requests.has(id) else "no request open",
			float(o["price"]), _as_pick(float(o["price"]), str(o["phase"])), _factors(o),
			_price_without(o, DISCOUNTS), _as_pick(_price_without(o, DISCOUNTS), str(o["phase"]))])
