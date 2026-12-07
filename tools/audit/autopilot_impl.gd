extends RefCounted
## Row 163: why does a club left on autopilot sink, and where does it settle?
## Measurement only: it never changes a rule.
##
## A career is tools/balance/dynasty.gd's (as dynasty_long_impl): the upside
## League Draft for a seeded club, then every season through the shipped code.
## MANAGE picks the off-season bot: none (autopilot: nothing settled, no trades,
## no free agents), list (contracts and free agency) or full (also trades up).
## COACH=1 coaches match day the way a rival does; COACH=0 (default) leaves it.
##
## Lists are compared season start to season start, so the rivals' re-signing
## (done the moment the season closes, GameState.open_offseason) is counted.
## A rival board's letter is answered as a headless run answers it (no:
## ClubMoves.settle_letter) before the bot works the list, or the off-season
## would stay shut and the bot do nothing.
##
## Args after the impl name: seeds (comma-separated, default 301) seasons (8).
## Lines:
##   AP     seed season year club ladder clubs rank22 premier sacked age22 payroll_pct
##   PLAN   seed season club test resign release alone   (_fa_close_plan's settling of your undecided players;
##          alone 1: coach_left_list_alone, so free agency's close settles the club as a rival instead)
##   LOST   seed season club my: due22 stayed moved gone | rivals: due22 stayed moved gone clubs
##          (out-of-contract best-22 players at season start, where they are a season later)
##   CHURN  seed season club my: size in out in_ovr out_ovr | rivals mean: size in out | rivals pooled: in_ovr out_ovr
##   FA     seed season club signed released   (this off-season's free agents signed and players released by the club)
##   WHY    seed season club | mine: in_trade in_rival in_fa in_new out_retired out_rival out_released
##          out_gone out_early played_on retire_due upgraded size pay_pct | rivals mean: the same 14
##          (season start to the next season's start, so a rival's season-end retirements and
##          delistings count: who came in by a trade, from the free-agent pool, from a rival's list
##          another way, or new to the game (draft, rookie, top-up); who left to a rival, by retiring,
##          delisted to the market, or out of the game another way; out_released is every man a club
##          released this off-season who is on no list a season later, whenever he was released:
##          until 7 Dec 2026 your club's (released at free agency's close) mostly counted as
##          out_gone, so older WHY lines understate "mine" out_released; out_early: of those leavers, how
##          many had gone before the off-season opened at your club; how many due to retire played on;
##          rookies moved to the senior list; list size; payroll % of cap)
##   MOVED  seed season old_club new_club   (sacked and hired: no PLAN/LOST/CHURN that off-season)
##   SUMMARY seed manage coach seasons_played mean_ladder mean_ladder_first_club seasons_first_club flags sacks seconds
## godot --headless --path . --script tools/audit/run_audit.gd -- autopilot_impl 301 2

var dyn = load("res://tools/balance/dynasty.gd").new()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := str(args[1]) if args.size() > 1 else "301"
	var seasons := int(args[2]) if args.size() > 2 else 8
	var manage := OS.get_environment("MANAGE") if OS.get_environment("MANAGE") != "" else "none"
	var coach := OS.get_environment("COACH") == "1"
	for sd in seeds.split(",", false):
		_career(int(sd), seasons, manage, coach)


func _career(seed: int, seasons: int, manage: String, coach: bool) -> void:
	var t0 := Time.get_ticks_msec()
	var gs := GameDB.get_tree().root.get_node("GameState")
	gs.autosave_enabled = false
	gs.reset()
	gs.career_seed = seed
	gs.replay_seed = seed
	var d: Draft = dyn.make_upside_draft(seed, 5)
	gs.draft = d
	gs.start_season(d.user_club if d.user_club != "" else str(d.draft_order[0]), [])
	dyn._traded = {}
	var first_club: String = gs.my_club
	var flags := 0
	var sacks := 0
	var played := 0
	var ladder_sum := 0
	var first_sum := 0
	var first_n := 0
	for y in range(seasons):
		var club: String = gs.my_club
		var rank22 := _rank22(gs)
		var age22 := _age22(gs, club)
		var pay := 100.0 * float(Contracts.payroll(gs.season.lists[club])) / maxf(1.0, float(gs.cap_for(club)))
		var due := _due22(gs)
		var before := _lists(gs)
		var start := _pre_offseason(gs)
		while not gs.season.is_season_over() and not gs.is_sacked():
			dyn._play_week(gs, club, coach)
		played += 1
		var rows: Array = gs.season.ladder_sorted()
		var ladder := 0
		for i in rows.size():
			if str(rows[i]["code"]) == club:
				ladder = i + 1
		ladder_sum += ladder
		if club == first_club:
			first_sum += ladder
			first_n += 1
		var premier := str(gs.season.finals.get("premier", ""))
		var sacked: bool = gs.is_sacked()
		print("AP %d %d %d %s %d %d %d %d %d %.1f %.0f" % [seed, y + 1, gs.season_year, club, ladder, rows.size(),
				rank22, 1 if premier == club else 0, 1 if sacked else 0, age22, pay])
		flags += 1 if premier == club else 0
		sacks += 1 if sacked else 0
		if y == seasons - 1:
			break
		if sacked and not ClubMoves.take_first_offer(gs):
			print("CAREER_OVER %d no job offered after season %d" % [seed, y + 1])
			break
		var pre := _pre_offseason(gs)
		ClubMoves.settle_letter(gs)
		if not gs.offseason_open():
			gs.open_offseason()
		var moved: bool = gs.my_club != club
		if manage == "none" and not moved:
			_plan_line(gs, seed, y + 1)
		var mgmt: Dictionary = dyn._manage(gs, gs.my_club, manage)
		if not dyn._offseason(gs, gs.my_club, mgmt):
			print("CAREER_OVER %d off-season %d did not complete" % [seed, y + 1])
			break
		if moved:
			# Sacked and hired elsewhere: neither list was ours for the whole
			# off-season, so this season's list lines would mix two clubs.
			print("MOVED %d %d %s %s" % [seed, y + 1, club, gs.my_club])
			continue
		_fa_line(gs, seed, y + 1, club)
		_lost_line(gs, seed, y + 1, club, due)
		_churn_line(gs, seed, y + 1, club, before)
		_why_line(gs, seed, y + 1, club, start, pre)
	print("SUMMARY %d %s %d %d %.2f %.2f %d %d %d %d" % [seed, manage, 1 if coach else 0, played,
			float(ladder_sum) / maxf(1.0, played), float(first_sum) / maxf(1.0, first_n), first_n,
			flags, sacks, (Time.get_ticks_msec() - t0) / 1000])


## How free agency's close will settle the autopilot club's undecided players.
func _plan_line(gs, seed: int, season: int) -> void:
	var n := {"test": 0, "resign": 0, "release": 0}
	for step in gs._fa_close_plan():
		var k := str(step[1])
		if k.begins_with("resign"):
			k = "resign"
		n[k] = int(n.get(k, 0)) + 1
	print("PLAN %d %d %s %d %d %d %d" % [seed, season, gs.my_club, n["test"], n["resign"], n["release"],
			1 if gs.coach_left_list_alone() else 0])


## The club's free-agent signings and releases this off-season (offseason_log).
func _fa_line(gs, seed: int, season: int, club: String) -> void:
	var n := {"signed": 0, "released": 0}
	for row in gs.offseason_log:
		var k := str(row.get("kind", ""))
		if str(row.get("club", "")) == club and n.has(k):
			n[k] = int(n[k]) + 1
	print("FA %d %d %s %d %d" % [seed, season, club, n["signed"], n["released"]])


## Every club's out-of-contract best-22 players at the season's start:
## {player id: club code}.
func _due22(gs) -> Dictionary:
	var out := {}
	for code in gs.season.lists:
		var list: Array = gs.season.lists[code]
		for p in Contracts.expiring(list):
			if Contracts.needed(p, list):
				out[str(p["id"])] = str(code)
	return out


func _lost_line(gs, seed: int, season: int, club: String, due: Dictionary) -> void:
	var now := {}
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			now[str(p["id"])] = str(code)
	var mine := [0, 0, 0, 0]
	var rivals := [0, 0, 0, 0]
	var clubs := {}
	for id in due:
		var from := str(due[id])
		var row: Array = mine if from == club else rivals
		if from != club:
			clubs[from] = true
		row[0] += 1
		if not now.has(id):
			row[3] += 1
		elif str(now[id]) == from:
			row[1] += 1
		else:
			row[2] += 1
	print("LOST %d %d %s %d %d %d %d | rivals: %d %d %d %d %d" % [seed, season, club,
			mine[0], mine[1], mine[2], mine[3], rivals[0], rivals[1], rivals[2], rivals[3], clubs.size()])


## Every list as {club: {player id: rating}}.
func _lists(gs) -> Dictionary:
	var out := {}
	for code in gs.season.lists:
		var ids := {}
		for p in gs.season.lists[code]:
			ids[str(p["id"])] = int(Rating.ovr(p, 0))
		out[str(code)] = ids
	return out


## Who joined and who left each list between two season starts, and how good
## they were (ratings as they stood when each was last on the list measured).
func _churn_line(gs, seed: int, season: int, club: String, before: Dictionary) -> void:
	var after := _lists(gs)
	var mine := [0.0, 0.0, 0.0, 0.0, 0.0]
	var riv := [0.0, 0.0, 0.0]
	var riv_in_ovr := 0.0
	var riv_out_ovr := 0.0
	var n := 0
	for code in after:
		if not before.has(code):
			continue   # a club new this season
		var was: Dictionary = before[code]
		var now: Dictionary = after[code]
		var ins := now.keys().filter(func(id): return not was.has(id))
		var outs := was.keys().filter(func(id): return not now.has(id))
		var in_ovr := 0.0
		for id in ins:
			in_ovr += float(now[id])
		var out_ovr := 0.0
		for id in outs:
			out_ovr += float(was[id])
		if code == club:
			mine = [float(now.size()), float(ins.size()), float(outs.size()),
					in_ovr / maxf(1.0, ins.size()), out_ovr / maxf(1.0, outs.size())]
		else:
			n += 1
			riv[0] += now.size()
			riv[1] += ins.size()
			riv[2] += outs.size()
			riv_in_ovr += in_ovr
			riv_out_ovr += out_ovr
	var ins_n: float = riv[1]
	var outs_n: float = riv[2]
	for i in 3:
		riv[i] /= maxf(1.0, n)
	print("CHURN %d %d %s %d %d %d %.1f %.1f | rivals: %.1f %.1f %.1f | %.1f %.1f" % [seed, season, club,
			int(mine[0]), int(mine[1]), int(mine[2]), mine[3], mine[4],
			riv[0], riv[1], riv[2], riv_in_ovr / maxf(1.0, ins_n), riv_out_ovr / maxf(1.0, outs_n)])


## Mean age of the club's auto-picked best 22.
func _age22(gs, club: String) -> float:
	var side := Ratings.select_22(gs.season.lists[club])
	var ages := 0.0
	var n := 0
	for q in (side["ground"] as Array) + (side["bench"] as Array):
		ages += float(q.get("age", 25.0))
		n += 1
	return ages / maxf(1.0, n)


## Where the club's best 22 ranks among the lists at the season's start.
func _rank22(gs) -> int:
	var lists: Dictionary = gs.season.lists
	var codes := lists.keys()
	var score := {}
	for c in codes:
		var ovr := []
		for p in lists[c]:
			ovr.append(int(Rating.ovr(p, 0)))
		ovr.sort()
		ovr.reverse()
		var t := 0.0
		for i in range(mini(22, ovr.size())):
			t += float(ovr[i])
		score[c] = t
	codes.sort_custom(func(a, b): return float(score[a]) > float(score[b]))
	return codes.find(gs.my_club) + 1


## Every list at the season's end, before the off-season opens: who is where,
## who is in the free-agent pool, who is due to retire, who is a rookie.
func _pre_offseason(gs) -> Dictionary:
	var club_of := {}
	var due := {}
	var rookie := {}
	var year: int = gs.season_year + 1
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			var id := str(p["id"])
			club_of[id] = str(code)
			if Retirement.intends(p, year):
				due[id] = true
			if str(p.get("rookie_list", "")) != "":
				rookie[id] = true
	var pool := {}
	for p in gs.free_agents:
		pool[str(p["id"])] = true
	return {"club_of": club_of, "due": due, "rookie": rookie, "pool": pool}


## Where one year's arrivals came from and its departures went, season start
## to season start, for your club and the mean rival (the WHY line in the
## header). start: _pre_offseason at season start; pre: the same when the
## season ended, before the off-season opened at your club.
func _why_line(gs, seed: int, season: int, club: String, start: Dictionary, pre: Dictionary) -> void:
	const N := 14
	var club_of: Dictionary = start["club_of"]
	var pre_club: Dictionary = pre["club_of"]
	var traded := {}
	for row in gs.offseason_log:
		if str(row.get("kind", "")) in ["ai_trade", "trade"]:
			for id in row.get("in", []):
				traded[str(id)] = true
			for id in row.get("out", []):
				traded[str(id)] = true
	# Delisted to the market: a club released him this off-season (the game logs
	# every release, GameState._release), whenever that was. Rivals release when
	# the season closes, before `pre` is taken; your club's are released when
	# free agency closes, after it. Reading the pool at `pre` alone counted only
	# the rivals' men, and yours as "gone" unless they were kept in the pool.
	var pool := {}
	for row in gs.offseason_log:
		if str(row.get("kind", "")) == "released":
			pool[str(row.get("id", ""))] = true
	# Let go during the season, and still unsigned: not in this off-season's log.
	for id in pre["pool"]:
		pool[id] = true
	for p in gs.free_agents:
		pool[str(p["id"])] = true
	var now := {}
	var senior := {}
	for code in gs.season.lists:
		for p in gs.season.lists[code]:
			now[str(p["id"])] = str(code)
			if str(p.get("rookie_list", "")) == "":
				senior[str(p["id"])] = true
	var mine := []
	var riv := []
	riv.resize(N)
	riv.fill(0.0)
	var n := 0
	for code in gs.season.lists:
		var c := str(code)
		if not club_of.values().has(c):
			continue   # a club new this season
		var row := []
		row.resize(N)
		row.fill(0.0)
		for p in gs.season.lists[code]:
			var id := str(p["id"])
			var due: bool = start["due"].has(id) or pre["due"].has(id)
			if str(club_of.get(id, "")) == c:
				if due:
					row[9] += 1
				if start["rookie"].has(id) and senior.has(id):
					row[11] += 1
				continue
			if traded.has(id):
				row[0] += 1
			elif pre["pool"].has(id):
				row[2] += 1
			elif club_of.has(id):
				row[1] += 1
			else:
				row[3] += 1
		for id in club_of:
			if str(club_of[id]) != c:
				continue
			var due: bool = start["due"].has(id) or pre["due"].has(id)
			if due:
				row[10] += 1
			if now.get(id, "") == c:
				continue
			if str(pre_club.get(id, "")) != c:
				row[8] += 1
			if now.has(id):
				row[5] += 1
			elif due:
				row[4] += 1
			elif pool.has(id):
				row[6] += 1
			else:
				row[7] += 1
		row[12] = float(gs.season.lists[code].size())
		row[13] = 100.0 * float(Contracts.payroll(gs.season.lists[code])) / maxf(1.0, float(gs.cap_for(c)))
		if c == club:
			mine = row
		else:
			n += 1
			for i in N:
				riv[i] += row[i]
	for i in N:
		riv[i] /= maxf(1.0, n)
	if mine.is_empty():
		return
	var fmt := "%d %d %d %d %d %d %d %d %d %d %d %d %d %.0f" % mine
	print("WHY %d %d %s | %s | %s" % [seed, season, club, fmt,
			"%.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.2f %.1f %.0f" % riv])
