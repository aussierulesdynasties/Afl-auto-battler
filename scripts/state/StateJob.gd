class_name StateJob
extends RefCounted
## A career coaching a standalone state league club (TODO row 128, part two):
## the AFL without you (GameState.my_club stays "", every AFL club run by its
## own staff on the full engine, every off-season and draft run by the clubs),
## plus a senior job at one of the 24 VFL, SANFL and WAFL clubs that field no
## AFL club's players.
##
##   begin         the career's start, after the first draft: his club, its
##                 board (open_board).
##   after_sack    the other way in: an AFL coach sacked at the season's close
##                 takes one of the state jobs open to him
##                 (jobs_after_afl_sack, ClubMoves.take_state_job).
##   play_match    his club's matches, on the full engine (StateSeason.decide).
##   after_week    his board hears each result (as the AFL board does,
##                 GameState's after-match update) and, the week his state
##                 season ends, gives its verdict (_season_end).
##   season_close  at the AFL season's close, with the AFL boards
##                 (GameState._close_season_awards): sacked, the AFL rule's
##                 offers from low clubs in his league (one reprieve, a
##                 premiership restores it) or the career ends; a strong season
##                 (goal met and finals), an AFL board's letter by the rival-board
##                 letter rule (ClubMoves._rival_letter). A coach on his last go
##                 (LastClimb) needs the premiership for one.
##   step          a headless week or off-season step (as sim_ahead_step).
##
## The state board follows the AFL board's rules (ClubLife), reading his
## league's size and finals line. It lives in gs.state_job["board"], never in
## gs.board, so nothing of the AFL board runs for him. `gs` is GameState; its
## state is gs.state_job (saved): {} for an AFL career.


## True while he coaches a state club (never once his career is over).
static func on(gs) -> bool:
	return gs != null and (gs.state_job is Dictionary) and str((gs.state_job as Dictionary).get("club", "")) != "" 			and int((gs.state_job as Dictionary).get("over", 0)) == 0


## His state club's code ("" for none).
static func club(gs) -> String:
	return str(gs.state_job.get("club", "")) if on(gs) else ""


## His club's league id ("" for none).
static func league(gs) -> String:
	return str(gs.state_job.get("league", "")) if on(gs) else ""


## True once his state career has ended (sacked with no job to take, or retired).
static func over(gs) -> bool:
	return (gs.state_job is Dictionary) and int((gs.state_job as Dictionary).get("over", 0)) > 0


## The standalone clubs of league `id` (no AFL club's men), sorted.
static func standalone(id: String) -> Array:
	var out := []
	for c in GameDB.league_clubs(id):
		if str(GameDB.state_clubs.get(str(c), {}).get("afl_club", "")) == "":
			out.append(str(c))
	out.sort()
	return out


## His league's season this year (null when none).
static func season_of(gs) -> StateSeason:
	var id := league(gs)
	if id == "" or not (gs.state_seasons as Dictionary).has(id):
		return null
	return gs.state_seasons[id]


## Starts the state job at standalone club `code`, before its first season
## (the AFL career with no club of yours: my_club ""). Returns false for a club
## that is not a standalone state club, with a club already his, or once his
## career is over.
static func begin(gs, code: String) -> bool:
	var id := str(GameDB.state_clubs.get(code, {}).get("league", ""))
	if id == "" or not standalone(id).has(code) or str(gs.my_club) != "" or on(gs) or over(gs):
		return false
	gs.state_job = _fresh(code, id, int(gs.season_year), 1)
	StateLists.ensure(gs)
	open_board(gs)
	gs.add_news("career", "You are the new senior coach of %s, in the %s." % [GameDB.club_name(code), id])
	return true


## A new state job at `code` of league `id`, from season `since`, with `reprieves` second chances left.
static func _fresh(code: String, id: String, since: int, reprieves: int) -> Dictionary:
	return {"club": code, "league": id, "since": since, "reprieves": reprieves,
			"sackings": 0, "sacked_by": {}, "board": {}, "finish": {}, "history": [],
			"letter": {}, "offers": [], "selection": {}, "over": 0, "joins": ""}


## The state jobs open to an AFL coach sacked at this season's close: one in
## each state league with a season on (none in a year without them), by the
## state sacking's own rule (_low_jobs), never a club that has sacked him.
## `from`: how many of the lowest clubs it is picked from.
static func jobs_after_afl_sack(gs, from := ClubMoves.SACKED_FROM_BOTTOM) -> Array:
	var out := []
	for id in GameDB.STATE_LEAGUE_IDS:
		if (gs.state_seasons as Dictionary).has(id):
			out.append_array(_low_jobs(gs, str(id), 1, "aflsack|%s|%d" % [id, int(gs.season_year)], from))
	return out


## An AFL coach sacked by `from` in `year` starts at state club `code` next
## season (ClubMoves.take_state_job): a fresh board there, his reprieves and
## any earlier state seasons kept, no AFL club and nothing left over from its
## office. His AFL board's verdicts wait here for his return (_become_afl_coach).
static func after_sack(gs, code: String, from: String, year: int) -> void:
	var was: Dictionary = gs.state_job
	var id := str(GameDB.state_clubs[code]["league"])
	var sj := _fresh(code, id, year + 1, ClubMoves.reprieves(gs))
	sj["sacked_by"] = was.get("sacked_by", {})
	sj["history"] = was.get("history", [])
	sj["board"] = {"confidence": ClubLife.START_CONFIDENCE, "warned": false, "sacked": false, "poor_seasons": 0}
	var table: Array = (gs.state_seasons[id] as StateSeason).ladder_sorted()
	for i in range(table.size()):
		sj["finish"][str(table[i]["code"])] = i + 1
	sj["from_afl"] = {"club": from, "year": year, "position": int(gs.my_position()), "clubs": (gs.season.ladder as Dictionary).size()}
	sj["afl_board"] = gs.board.get("history", [])
	gs.my_club = ""
	gs.my_list = []
	gs.board = {}
	gs.media_memory.erase("board_lift")
	gs.state_job = sj
	StateLists.ensure(gs)


## Each club of league `id` by where its side ranks on paper (1 the best),
## as the AFL board ranks lists (Squad strength) at the season's start.
static func ranks(gs, id: String) -> Dictionary:
	var rows := []
	for c in GameDB.league_clubs(id):
		var code := str(c)
		rows.append([code, Squad.new(code, StateLeagues.side_pool(gs, code), true, code).strength()])
	rows.sort_custom(func(a, b): return float(a[1]) > float(b[1]) or (float(a[1]) == float(b[1]) and str(a[0]) < str(b[0])))
	var out := {}
	for i in range(rows.size()):
		out[str(rows[i][0])] = i + 1
	return out


## The goal the board of `code` sets a coach who takes it now (`rank`: its
## list's place on paper, ranks): what open_board sets in his first year,
## with no finish of his on record. The club picker shows it before he signs.
static func first_goal(gs, code: String, rank: int) -> Dictionary:
	var id := str(GameDB.state_clubs.get(code, {}).get("league", ""))
	var s: StateSeason = (gs.state_seasons as Dictionary).get(id, null)
	if s == null:
		return {}
	return ClubLife.board_goal(rank, 0, (s.clubs as Array).size(), s.finalists())


## His board for this season, opened once a year with his league's season
## (StateLeagues.start; StateJob.begin): the goal from where his list ranks
## on paper and last year's finish, by the AFL board's rule
## (ClubLife.board_goal) with his league's size and finals line. Confidence
## carries over from season to season, as the AFL board's does.
static func open_board(gs) -> void:
	if not on(gs):
		return
	var s := season_of(gs)
	var b: Dictionary = gs.state_job["board"]
	if s == null or int(b.get("year", 0)) == int(gs.season_year):
		return
	var code := club(gs)
	var r := ranks(gs, league(gs))
	var n := (s.clubs as Array).size()
	var rank := int(r.get(code, ClubLife.default_rank(n)))
	var prev := int((gs.state_job["finish"] as Dictionary).get(code, 0))
	if b.is_empty():
		b = {"confidence": ClubLife.START_CONFIDENCE, "warned": false, "sacked": false, "poor_seasons": 0}
		gs.state_job["board"] = b
	b["goal"] = ClubLife.board_goal(rank, prev, n, s.finalists())
	b["rank"] = rank
	b["clubs"] = n
	b["last_finish"] = prev
	b["year"] = int(gs.season_year)
	b["streak"] = 0
	b.erase("ended")
	b.erase("verdict")
	b["why"] = ClubLife.goal_reason(b["goal"], rank, n)
	Heirs.season_start(gs)


## His board's confidence, 0 to 100.
static func confidence(gs) -> int:
	return int((gs.state_job.get("board", {}) as Dictionary).get("confidence", ClubLife.START_CONFIDENCE)) if on(gs) else 0


## His club's match on the full engine, from the quick model's own seed for it
## (StateSeason.decide): his side picked by his selection (the game's picker
## until he names one), the opponent's by its picker from its men (a reserves
## or aligned side's with its AFL club's men outside its side, as the quick
## model reads it). Nothing the match does is written back to a man. In the
## finals a side at its own ground has the home edge (`edge`: 1 the home side,
## -1 the away side, 0 neither) and a drawn final goes to extra time.
static func play_match(gs, h: String, a: String, edge: float, match_seed: int) -> Dictionary:
	# The match he coached from the box (GameState.prepare_state_match) is this
	# one: its result is recorded here, in place of the engine's run of it.
	var live := _take_played(gs, h, a, match_seed)
	if not live.is_empty():
		return live
	return pack(h, a, build_match(gs, h, a, edge, match_seed).run())


## His club's match, built and not yet run (see play_match): what play_match
## runs, and what he coaches live (GameState.prepare_state_match).
static func build_match(gs, h: String, a: String, edge: float, match_seed: int) -> MatchSim:
	var s := season_of(gs)
	var finals := s != null and s.is_regular_done()
	var his := club(gs)
	var hs := Squad.new(GameDB.club_name(h), (StateLeagues.side_pool(gs, h) as Array).duplicate(true),
			edge > 0.0, h, gs.state_job.get("selection", {}) if h == his else {})
	var away := Squad.new(GameDB.club_name(a), (StateLeagues.side_pool(gs, a) as Array).duplicate(true),
			edge < 0.0, a, gs.state_job.get("selection", {}) if a == his else {})
	var sim := MatchSim.new(hs, away, match_seed)
	sim.set_day("perfect")
	sim.season_year = int(gs.season_year)
	sim.finals_mode = finals
	sim.extra_time_allowed = finals
	return sim


## A full-engine result `res` as the state season keeps it.
static func pack(h: String, a: String, res: Dictionary) -> Dictionary:
	return {"home": h, "away": a, "score": (res["score"] as Array).duplicate(), "goals": (res["goals"] as Array).duplicate(),
			"behinds": (res["behinds"] as Array).duplicate(), "winner": int(res["winner"]), "margin": int(res["margin"]),
			"full": true}


## His next match, when the coming AFL week plays it: {"home", "away", "edge",
## "seed", "round", "label", "final"} as his league's season will decide it
## (StateSeason.next_match_of), or {} for none (a bye, a week without a state
## round, his season or the AFL's over, the draft under way).
static func next_match(gs) -> Dictionary:
	if not on(gs) or gs.season == null or gs.season.is_season_over() or (gs.draft != null and gs.draft.intake_mode):
		return {}
	var s := season_of(gs)
	if s == null:
		return {}
	return s.next_match_of(club(gs), StateLeagues.next_afl_week(gs.season))


## The result of the match he coached live, if (h, a, match_seed) is that
## match ({} when it is not): handed over once, then forgotten.
static func _take_played(gs, h: String, a: String, match_seed: int) -> Dictionary:
	var p: Dictionary = gs.state_played
	if p.is_empty() or str(p.get("home", "")) != h or str(p.get("away", "")) != a or int(p.get("seed", 0)) != match_seed:
		return {}
	var out := p.duplicate(true)
	out.erase("seed")
	gs.state_played = {}
	return out


## His board after the week's state matches (`results`): each of his moves it
## as an AFL match moves the AFL board (ClubLife.after_match, match_reason);
## the week his state season ends, the board gives its verdict.
static func after_week(gs, results: Array) -> void:
	if not on(gs):
		return
	var code := club(gs)
	var b: Dictionary = gs.state_job["board"]
	if b.is_empty():
		return
	for res in results:
		var side := 0 if str(res.get("home", "")) == code else (1 if str(res.get("away", "")) == code else -1)
		if side < 0:
			continue
		var margin := int(res["score"][side]) - int(res["score"][1 - side])
		var streak := int(b.get("streak", 0)) + 1 if margin < 0 else 0
		b["streak"] = streak
		var goal: Dictionary = b.get("goal", {})
		var moved := ClubLife.after_match(int(b.get("confidence", ClubLife.START_CONFIDENCE)), margin,
				ClubLife.goal_steps(goal), streak)
		b["confidence"] = int(moved["confidence"])
		var opp := str(res["away"]) if side == 0 else str(res["home"])
		b["why"] = ClubLife.match_reason(goal, GameDB.club_name(opp), margin, streak)
	var s := season_of(gs)
	if s != null and s.is_season_over() and int(b.get("ended", 0)) != int(gs.season_year):
		_season_end(gs, s)


## His board's verdict on his state season, by the AFL board's rule
## (GameState._board_season_end): goal met or missed, a premiership on top,
## and the board's patience (GameState.difficulty_rules) decides a warning or
## the sack. Every club's finish is kept for next year's goals.
static func _season_end(gs, s: StateSeason) -> void:
	var code := club(gs)
	var b: Dictionary = gs.state_job["board"]
	var table: Array = s.ladder_sorted()
	var finish := {}
	for i in range(table.size()):
		finish[str(table[i]["code"])] = i + 1
	var pos := int(finish.get(code, table.size()))
	var row: Dictionary = s.ladder.get(code, {})
	var goal: Dictionary = b.get("goal", {})
	var met := ClubLife.goal_met(goal, pos, int(row.get("w", 0)), table.size())
	var premier := str(s.finals.get("premier", "")) == code
	var conf := ClubLife.after_season(int(b.get("confidence", ClubLife.START_CONFIDENCE)), met, premier)
	var end := ClubLife.season_end(conf, met, bool(b.get("warned", false)), int(b.get("poor_seasons", 0)),
			gs.difficulty_rules())
	var verdict := str(end["verdict"])
	b["confidence"] = int(end["confidence"])
	b["warned"] = bool(end["warned"])
	b["poor_seasons"] = int(end["poor_seasons"])
	if bool(end["sacked"]):
		b["sacked"] = true
	b["verdict"] = verdict
	b["why"] = verdict
	b["ended"] = int(gs.season_year)
	var finals := (s.finals.get("top", []) as Array).has(code)
	(gs.state_job["history"] as Array).append({"year": int(gs.season_year), "club": code, "league": league(gs),
			"goal": str(goal.get("text", "")), "met": met, "position": pos, "clubs": table.size(),
			"record": "%d-%d-%d" % [int(row.get("w", 0)), int(row.get("l", 0)), int(row.get("d", 0))],
			"finals": finals, "premier": premier, "confidence": int(b["confidence"]), "verdict": verdict})
	gs.state_job["finish"] = finish
	gs.add_news("board", "%s board: %s (%s)" % [GameDB.club_name(code), verdict,
			"goal met" if met else "goal missed: " + str(goal.get("text", ""))])


## His state season's close, at the AFL season's (GameState._close_season_awards,
## after the AFL boards and the coaching market): a premiership restores his
## reprieve; sacked, offers or the end; a strong season, an AFL board's letter.
static func season_close(gs) -> void:
	if not on(gs):
		return
	var b: Dictionary = gs.state_job["board"]
	var s := season_of(gs)
	if s != null and s.is_season_over() and int(b.get("ended", 0)) != int(gs.season_year):
		_season_end(gs, s)
	if int(b.get("ended", 0)) != int(gs.season_year):
		return
	var h: Dictionary = (gs.state_job["history"] as Array)[-1]
	# The coach on his last go wins an AFL job with it, not a second chance (LastClimb).
	var climb := LastClimb.on(gs)
	if bool(h.get("premier", false)) and not climb:
		gs.state_job["reprieves"] = maxi(int(gs.state_job["reprieves"]), 1)
	if Heirs.finishing(gs):
		retire(gs)
	elif bool(b.get("sacked", false)):
		_sacked(gs)
	elif bool(h.get("premier", false)) if climb else (bool(h.get("met", false)) and bool(h.get("finals", false))):
		_letter(gs)


## Sacked: with a reprieve left, the AFL rule's offers (ClubMoves.OFFERS of the
## clubs that finished in the bottom ClubMoves.SACKED_FROM_BOTTOM places), here
## from the standalone clubs of his league, never his own or one that sacked
## him; none left, or no reprieve, and his coaching career is over.
static func _sacked(gs) -> void:
	var sj: Dictionary = gs.state_job
	var code := club(gs)
	var year := int(gs.season_year)
	if int((sj["sacked_by"] as Dictionary).get(code, 0)) == year:
		return
	sj["sacked_by"][code] = year
	sj["sackings"] = int(sj.get("sackings", 0)) + 1
	sj["offers"] = _offers(gs) if int(sj["reprieves"]) > 0 else []
	var name := GameDB.club_name(code)
	if (sj["offers"] as Array).is_empty():
		sj["over"] = year
		gs.add_news("career", "Sacked by %s, your coaching career is over." % name)
		return
	var names := PackedStringArray()
	for o in sj["offers"]:
		names.append(str(o["name"]))
	gs.add_news("career", "Sacked by %s. %s have a senior job open." % [name, ClubMoves._and_list(names)])


## The jobs open to him after a sacking (see _sacked), lowest finish last.
static func _offers(gs) -> Array:
	return _low_jobs(gs, league(gs), ClubMoves.OFFERS, "statejob|%d" % int(gs.season_year))


## `n` senior jobs at standalone clubs of league `id`, picked (seeded by `key`)
## from the bottom `from` of them on its ladder, never his
## own or one that sacked him; best finish first. Facts only: the finish and the
## goal the board would set.
static func _low_jobs(gs, id: String, n: int, key: String, from := ClubMoves.SACKED_FROM_BOTTOM) -> Array:
	var s: StateSeason = (gs.state_seasons as Dictionary).get(id, null)
	if s == null:
		return []
	var sacked_by: Dictionary = gs.state_job.get("sacked_by", {})
	var table: Array = s.ladder_sorted()
	var ok := standalone(id)
	var finish := {}
	var bottom := []
	for i in range(table.size() - 1, -1, -1):
		var code := str(table[i]["code"])
		finish[code] = i + 1
		if code == club(gs) or sacked_by.has(code) or not ok.has(code):
			continue
		if bottom.size() < from:
			bottom.append(code)
	var picked := ClubMoves._pick(gs, bottom, n, key)
	picked.sort_custom(func(a, b): return int(finish[a]) < int(finish[b]))
	var r := ranks(gs, id)
	var out := []
	for code in picked:
		out.append({"code": code, "name": GameDB.club_name(code), "league": id, "finish": int(finish[code]), "clubs": table.size(),
				"goal": str(ClubLife.board_goal(int(r.get(code, ClubLife.default_rank(table.size()))), int(finish[code]),
						table.size(), s.finalists()).get("text", ""))})
	return out


## An AFL board's letter after a strong state season, by the rival-board letter
## rule (ClubMoves._rival_letter): a club joining next season writes first,
## then a club whose senior coach has gone, else one from the bottom half of
## the AFL ladder, each with a senior coach on staff and none that has sacked
## him; one is picked, seeded.
static func _letter(gs) -> void:
	var year := int(gs.season_year)
	if gs.season == null or int((gs.state_job["letter"] as Dictionary).get("year", 0)) == year:
		return
	var table: Array = gs.season.ladder_sorted()
	var finish := {}
	for i in range(table.size()):
		finish[str(table[i]["code"])] = i + 1
	var sacked_him := {}
	if gs.coach_arcs is Dictionary:
		for h in ClubArcs._st(gs)["coach"]["clubs"]:
			if str(h.get("why_left", "")) == "sacked":
				sacked_him[str(h["code"])] = true
	var why_open := ClubMoves._coaches_gone(gs, year)
	var open := []
	var bottom := []
	var half := maxi(1, table.size() / 2)
	for i in range(table.size()):
		var code := str(table[i]["code"])
		if sacked_him.has(code) or ClubMoves._senior_coach(gs, code).is_empty():
			continue
		if why_open.has(code):
			open.append(code)
		elif i + 1 > half:
			bottom.append(code)
	var joining := ClubMoves.joining_clubs(gs).filter(func(c): return not sacked_him.has(c))
	var pool := joining if not joining.is_empty() else (open if not open.is_empty() else bottom)
	if pool.is_empty():
		return
	var code: String = pool[ClubMoves._roll(gs, "stateletter|%d" % year, pool.size())]
	var l := {"year": year, "code": code, "name": GameDB.club_name(code), "from": club(gs),
			"board": confidence(gs), "president": Presidents.name_of(gs, code),
			"answer": ""}
	if joining.has(code):
		l.merge(ClubMoves._new_club_offer(gs, code, year, table.size()))
	else:
		var rank := _afl_rank(gs, code)
		l.merge({"finish": int(finish.get(code, 0)), "clubs": table.size(),
				"list": ClubMoves._list_line(gs.team_outlook(code)),
				"goal": str(ClubLife.board_goal(rank, int(finish.get(code, 0)), table.size(), gs.season.finalists()).get("text", "")),
				"why_open": ClubMoves.why_open_line(gs, code, year)})
	gs.state_job["letter"] = l
	gs.add_news("career", LastClimb.letter_news(gs, GameDB.club_name(code)) if LastClimb.on(gs)
			else "A letter from %s: their board offers you the senior job." % GameDB.club_name(code))


## Where AFL club `code`'s list ranks on paper this season, as the AFL boards rank lists.
static func _afl_rank(gs, code: String) -> int:
	var rows := []
	for c in gs.season.ladder:
		rows.append([str(c), Squad.new(str(c), gs.season.lists[c], true, str(c)).strength()])
	rows.sort_custom(func(a, b): return float(a[1]) > float(b[1]) or (float(a[1]) == float(b[1]) and str(a[0]) < str(b[0])))
	for i in range(rows.size()):
		if str(rows[i][0]) == code:
			return i + 1
	return ClubLife.default_rank(rows.size())


## This off-season's letter ({} when none).
static func letter(gs) -> Dictionary:
	if not on(gs):
		return {}
	var l: Dictionary = gs.state_job.get("letter", {})
	return l if int(l.get("year", 0)) == int(gs.season_year) else {}


## A letter waiting for his answer.
static func letter_open(gs) -> bool:
	var l := letter(gs)
	return not l.is_empty() and str(l.get("answer", "")) == ""


## The jobs open to him after a sacking ([] when none).
static func offers(gs) -> Array:
	return gs.state_job.get("offers", []) if on(gs) and not over(gs) else []


## The off-season waits for his answer: a letter, or a choice of jobs.
static func waiting(gs) -> bool:
	return letter_open(gs) or not offers(gs).is_empty()


## He takes the AFL job in the letter: the club's senior coach makes way, he
## becomes its coach (as ClubMoves.apply_move: a fresh board, nothing left over
## from its office), his state job ends with his reprieves carried to his
## coaching record, and the off-season opens at his new club. A club joining
## next season is taken over at its first National Draft (join_at_draft).
static func accept_letter(gs) -> bool:
	if not letter_open(gs):
		return false
	var l: Dictionary = gs.state_job["letter"]
	var code := str(l["code"])
	l["answer"] = "taken"
	if ClubMoves.is_joining(gs, code):
		gs.state_job["joins"] = code
		gs.add_news("career", "You have taken the senior job at %s. You take over at the %d National Draft." % [
				str(l["name"]), int(l["year"])])
		gs.open_offseason(true)
		return true
	_become_afl_coach(gs, code)
	gs.my_list = gs.season.lists.get(code, []) if gs.season != null else []
	gs.open_offseason()
	return true


## He turns the letter down: the off-season runs on without him.
static func decline_letter(gs) -> bool:
	if not letter_open(gs):
		return false
	gs.state_job["letter"]["answer"] = "declined"
	gs.open_offseason(true)
	return true


## A joining club's job taken by letter starts at its first National Draft
## (GameState.begin_intake_draft, as ClubMoves.apply_move_at_draft). True when
## he took it over now.
static func join_at_draft(gs) -> bool:
	if not on(gs) or gs.draft == null:
		return false
	var code := str(gs.state_job.get("joins", ""))
	if code == "" or not (gs.draft.clubs as Array).has(code):
		return false
	_become_afl_coach(gs, code)
	gs.my_list = ExpansionBuild.list_of(gs, code)
	return true


## He leaves his state club for AFL club `code` (see accept_letter).
static func _become_afl_coach(gs, code: String) -> void:
	var sj: Dictionary = gs.state_job
	var year := int(sj["letter"].get("year", gs.season_year))
	var from := club(gs)
	var theirs := ClubMoves._senior_coach(gs, code)
	if not theirs.is_empty():
		CoachMarket._leave_job(theirs, year)
	var st := ClubArcs._st(gs)
	var c: Dictionary = st["coach"]
	c["club"] = code
	(c["clubs"] as Array).append({"code": code, "name": GameDB.club_name(code), "from": year + 1, "to": 0, "why": "letter"})
	# Back after an AFL sacking, his record carries on from his first AFL
	# season; a first AFL job starts it.
	if int(c["start"]) == 0:
		c["start"] = year + 1
		c["seen"] = year
	c["reprieves"] = int(sj["reprieves"])
	c["moved"] = {"year": year, "why": "letter", "from": from, "to": code}
	var gone: Dictionary = sj.get("from_afl", {})
	if not gone.is_empty():
		c["moved"]["sacked_from"] = str(gone["club"])
	HonourBoard.change_club(gs, "", code)
	gs.my_club = code
	Comebacks.new_coaches(gs)
	gs.board = {"confidence": ClubLife.START_CONFIDENCE, "warned": false, "sacked": false, "history": sj.get("afl_board", [])}
	gs.staff_vacancies = []
	gs.coach_approaches = []
	gs.trade_requests = {}
	gs.week_events = []
	gs.state_job = {"club": "", "history": sj["history"], "sacked_by": sj["sacked_by"], "left": {"year": year, "from": from, "to": code}}
	gs.add_news("career", "You are the new senior coach of %s, from %s." % [GameDB.club_name(code), GameDB.club_name(from)])


## He takes the job at `code`, one of his offers: the reprieve is spent, the
## new club's board starts afresh (his history kept), and the off-season runs on.
static func take_offer(gs, code: String) -> bool:
	var pick := {}
	for o in offers(gs):
		if str(o.get("code", "")) == code:
			pick = o
	if pick.is_empty():
		return false
	var sj: Dictionary = gs.state_job
	var from := club(gs)
	sj["reprieves"] = maxi(0, int(sj["reprieves"]) - 1)
	sj["offers"] = []
	sj["club"] = code
	sj["since"] = int(gs.season_year) + 1
	sj["selection"] = {}
	sj["board"] = {"confidence": ClubLife.START_CONFIDENCE, "warned": false, "sacked": false, "poor_seasons": 0}
	gs.add_news("career", "Sacked by %s, you have taken the senior job at %s for %d." % [
			GameDB.club_name(from), GameDB.club_name(code), int(gs.season_year) + 1])
	gs.open_offseason(true)
	return true


## He retires instead of taking a job: his state career is over.
static func retire(gs) -> void:
	if not on(gs):
		return
	gs.state_job["offers"] = []
	gs.state_job["over"] = int(gs.season_year)
	gs.state_job["retired"] = int(gs.season_year)
	gs.add_news("career", "You have retired from coaching.")


## One headless step of a state career (as GameState.sim_ahead_step): a week
## of the AFL season (his state matches with it), or the off-season and draft
## run by every AFL club's own staff, then the next season. Waits while a
## letter or a choice of jobs is open; does nothing once the career is over.
## Returns what it did ("" for nothing).
static func step(gs) -> String:
	if not on(gs) or over(gs) or gs.season == null:
		return ""
	if gs.draft != null and gs.draft.intake_mode:
		gs.draft.start_for_user("")
		gs.finish_intake_draft()
		return "Starting the %d season..." % int(gs.season_year)
	RookieList.settle(gs)
	if not gs.season.is_season_over():
		if not MatchSim.ENGINE_ON:
			return ""
		gs.advance()
		return "Playing %d..." % int(gs.season_year)
	if waiting(gs):
		return ""
	if gs.begin_intake_draft():
		if not on(gs):
			return "Taking over at the %d National Draft..." % int(gs.season_year)
		gs.finish_intake_draft()
	else:
		gs.start_next_season()
	return "Starting the %d season..." % int(gs.season_year)


## The state job from a save ({} for none).
static func restore(gs, d) -> void:
	gs.state_job = (d as Dictionary).duplicate(true) if d is Dictionary else {}
