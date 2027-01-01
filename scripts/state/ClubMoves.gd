class_name ClubMoves
extends RefCounted
## The coach changes clubs (coach arcs phase 2; catalogue arcs 2, 3, 7 and
## 11, docs/research/COACH_ARC_CATALOGUE_2026-11-03.md).
##
## Two steps, so the season he leaves is played out at the club he leaves:
##   season_close  (after the season's close and the coaching offseason): a
##                 coach who took a rival's offer (arc "poached") is going
##                 there. A sacked coach with a reprieve left is offered a few
##                 clubs with a job open (coach_arcs.offers), and one job in
##                 each state league (coach_arcs.state_offers, TODO row 128);
##                 he takes one (take_job, take_state_job) or retires
##                 (retire_coach). With no reprieve left
##                 his coaching career is over (TODO T5.r22, Director Bible
##                 5.2.19-5.2.22). Every running arc ends at the old club, and
##                 the move waits in coach_arcs.move.
##   apply_move    (at once: at the season's close for a poached coach, when a
##                 sacked coach takes a job, when he takes a rival board's
##                 letter; at a club yet to play's first National Draft; the
##                 rollover makes any move still waiting): he is the
##                 new club's coach. That club's AI senior coach takes the job
##                 he left (or, when his assistant was after it, the assistant
##                 does and the AI coach is let go). His career record (seasons,
##                 games, flags, every club, every player he coached) carries on.
## `gs` is GameState; its state lives in gs.coach_arcs (CoachArcs).

## How each arc may end when the coach leaves; any other running arc stays
## behind at the old club ("moved_on").
const MOVE_ENDINGS := {"hot_seat": ["sacked"], "way_back": ["sacked_again"], "poached": ["left"],
		"assistant": ["took_job", "left_friend"]}
## A sacked coach is offered jobs at clubs that finished this low.
const SACKED_FROM_BOTTOM := 6
## How many clubs offer a sacked coach a job ("a choice of a few", 5.2.20).
const OFFERS := 3


# ---------------------------------------------------------------------------
# The season's close: is he leaving?
# ---------------------------------------------------------------------------
## The season's close for the coach: a flag earns one reprieve. Sacked with no
## move: _sacked. Otherwise the assistant may leave, and with no rival taking
## him a rival board may write (_rival_letter). Poached ("taking" set): the
## club's arcs close, st["move"] is set, a sacking on the way out goes on his
## record without spending a reprieve, the news says he leaves, and unless the
## move waits for the club to join (is_joining) he moves now and the off-season
## opens at his new club (gs.open_offseason).
static func season_close(gs) -> void:
	if not ClubArcs.on(gs) or gs.season == null:
		return
	var st := ClubArcs._st(gs)
	ClubArcs.keep_games(gs, st)
	var year := int(gs.season_year)
	var sacked := bool(gs.board.get("sacked", false))
	# A premiership earns back a second chance, one at most ("a premiership
	# restores it", T5.r22).
	if gs.premier() == str(gs.my_club):
		st["coach"]["reprieves"] = maxi(int(st["coach"]["reprieves"]), 1)
	# His last season, by his own word or his age (Heirs): no job offer or letter follows it.
	if Heirs.finishing(gs):
		Heirs.retire_afl(gs)
		return
	var poach: Dictionary = st["active"].get("poached", {})
	var to := ""
	if not poach.is_empty() and (poach.get("flags", {}) as Dictionary).has("taking"):
		to = str(poach.get("mem", {}).get("suitor_code", ""))
	if to == "" and sacked:
		_sacked(gs, st)
		return
	_assistant_leaves(gs, st)
	if to == "":
		_rival_letter(gs, st)
		return
	# The assistant who may inherit the job (arc "assistant"), named now while
	# the arc still remembers him.
	var heir_id := str((st["active"].get("assistant", {}) as Dictionary).get("mem", {}).get("assistant_id", ""))
	_close_for_move(gs, st)
	st["move"] = {"to": to, "why": "poached", "from": str(gs.my_club), "year": year, "heir": heir_id}
	if sacked:
		# Sacked while already leaving for a rival: the signed job stands and
		# no second chance is spent, but the sacking is on his record.
		CoachArcs.log_line(st, year, "Season end", "move", "Sacked by %s, already on his way to %s." % [
				GameDB.club_name(gs.my_club), GameDB.club_name(to)])
		st["coach"]["sackings"] = int(st["coach"]["sackings"]) + 1
		gs.board["sacked"] = false
		gs.board["verdict"] = "Sacked. You were already leaving for %s." % GameDB.club_name(to)
	gs.add_news(ClubArcs.NEWS_KIND, "You leave %s for %s at season's end." % [GameDB.club_name(gs.my_club), GameDB.club_name(to)])
	# He moves now, as a rival board's letter taken does (accept_letter): the
	# off-season opens at the club he joins, so its staff, contracts, trades and
	# draft are his and none of the club he leaves (row 189).
	if is_joining(gs, to):
		return
	apply_move(gs)
	gs.my_list = gs.season.lists.get(str(gs.my_club), [])
	gs.open_offseason()


## Sacked at the season's close. His time at the club is over either way, so
## every arc there ends now. With a reprieve left, a few clubs have a job open
## for him (the Hub's sacked card lists them); with none, only the state leagues
## do, once (LastClimb); with no club to go to, his coaching career is over. The board stays "sacked" until he takes
## a job, so the Hub shows the sacked card.
static func _sacked(gs, st: Dictionary) -> void:
	var year := int(gs.season_year)
	var heir_id := str((st["active"].get("assistant", {}) as Dictionary).get("mem", {}).get("assistant_id", ""))
	var again := int(st["coach"]["reprieves"]) > 0
	var jobs := _jobs_after_sack(gs, st) if again else []
	var state_jobs := StateJob.jobs_after_afl_sack(gs) if again else LastClimb.jobs(gs)
	_assistant_leaves(gs, st)
	_close_for_move(gs, st)
	st["sack"] = {"from": str(gs.my_club), "year": year, "heir": heir_id}
	st["offers"] = jobs
	st["state_offers"] = state_jobs
	st["coach"]["sackings"] = int(st["coach"]["sackings"]) + 1
	var club := GameDB.club_name(gs.my_club)
	if jobs.is_empty() and state_jobs.is_empty():
		CoachArcs.log_line(st, year, "Season end", "move", "Sacked by %s. His coaching career is over." % club)
		gs.add_news(ClubArcs.NEWS_KIND, "Sacked by %s, your coaching career is over." % club)
		return
	var names := PackedStringArray()
	for o in jobs + state_jobs:
		names.append(str(o["name"]))
	CoachArcs.log_line(st, year, "Season end", "move", "Sacked by %s. Jobs open at %s." % [club, ", ".join(names)])
	gs.add_news(ClubArcs.NEWS_KIND, "Sacked by %s. %s have a senior job open." % [club, _and_list(names)] if again
			else LastClimb.sacked_news(club, names))


## `names` joined as "A, B and C".
static func _and_list(names: PackedStringArray) -> String:
	if names.size() <= 1:
		return "".join(names)
	return "%s and %s" % [", ".join(names.slice(0, names.size() - 1)), names[names.size() - 1]]


## The clubs with a job open for him now ([] when none).
static func offers(gs) -> Array:
	if not ClubArcs.on(gs) or not (gs.coach_arcs is Dictionary):
		return []
	return ClubArcs._st(gs)["offers"]


## The state league clubs with a job open for him after a sacking ([] when none):
## StateJob.jobs_after_afl_sack, beside the AFL clubs of offers().
static func state_offers(gs) -> Array:
	if not ClubArcs.on(gs) or not (gs.coach_arcs is Dictionary):
		return []
	return ClubArcs._st(gs)["state_offers"]


## Sacked, with a job to choose: the off-season waits for him.
static func choosing(gs) -> bool:
	return gs.is_sacked() and not (offers(gs).is_empty() and state_offers(gs).is_empty())


## Second chances he has left: a sacking with one left brings job offers.
static func reprieves(gs) -> int:
	if not (gs.coach_arcs is Dictionary) or gs.coach_arcs.is_empty():
		return 1
	return int(ClubArcs._st(gs)["coach"]["reprieves"])


## Sacked with no job to take (no reprieve left, or he retired): the save is a
## finished career.
static func career_over(gs) -> bool:
	return gs.is_sacked() and not choosing(gs)


## He takes the job at `code`, one of his offers, and moves now (apply_move, as
## accept_letter does): the off-season was held while he chose (GameState.
## open_offseason) and opens at the new club, so its staff, contracts, trades
## and draft are his and the club that sacked him gets no more calls from him
## (row 179, director 2026-11-12). A club yet to play has no list to run: the
## club that sacked him plays out its off-season under its own staff and he
## takes over at the new club's first National Draft, which opens now
## (GameState.offseason_without_you, row 189). The reprieve is spent.
static func take_job(gs, code: String) -> bool:
	var st := ClubArcs._st(gs)
	var pick := {}
	for o in st["offers"]:
		if str(o.get("code", "")) == code:
			pick = o
	if pick.is_empty():
		return false
	var sk: Dictionary = st["sack"]
	var year := int(sk.get("year", gs.season_year))
	var from := str(sk.get("from", gs.my_club))
	st["move"] = {"to": code, "why": "sacked", "from": from, "year": year, "heir": str(sk.get("heir", ""))}
	st["offers"] = []
	st["state_offers"] = []
	st["coach"]["reprieves"] = maxi(0, int(st["coach"]["reprieves"]) - 1)
	CoachArcs.log_line(st, year, "Season end", "move", "Takes the senior job at %s." % GameDB.club_name(code))
	gs.board["sacked"] = false
	gs.board["verdict"] = "Sacked. You have taken the senior job at %s." % GameDB.club_name(code)
	gs.add_news(ClubArcs.NEWS_KIND, "Sacked by %s, you have taken the senior job at %s for %d." % [
			GameDB.club_name(from), GameDB.club_name(code), year + 1])
	if is_joining(gs, code):
		gs.offseason_without_you()
		return true
	apply_move(gs)
	if gs.season != null:
		gs.my_list = gs.season.lists.get(str(gs.my_club), [])
	gs.open_offseason()
	return true


## He takes the job at state league club `code`, one of his state_offers, and
## fights his way back from there (TODO row 128, director 2026-11-08: "can take a
## job at alower league if they lose their afl job and fight their way back").
## The reprieve is spent, as at an AFL club. The club that sacked him names its
## new senior coach and plays out this off-season under its own staff
## (GameState.offseason_by_staff), and from here the career is a state coach's
## (StateJob.after_sack): a strong season there brings an AFL board's letter, or,
## with no second chance left, only a premiership does (LastClimb).
static func take_state_job(gs, code: String) -> bool:
	var st := ClubArcs._st(gs)
	var pick := {}
	for o in st["state_offers"]:
		if str(o.get("code", "")) == code:
			pick = o
	if pick.is_empty():
		return false
	var sk: Dictionary = st["sack"]
	var year := int(sk.get("year", gs.season_year))
	var from := str(sk.get("from", gs.my_club))
	var league := str(pick["league"])
	var climb := LastClimb.choosing(gs)
	if climb:
		st["coach"]["climbed"] = year
		Heirs.unpick(gs)
	st["offers"] = []
	st["state_offers"] = []
	st["coach"]["reprieves"] = maxi(0, int(st["coach"]["reprieves"]) - 1)
	CoachArcs.log_line(st, year, "Season end", "move", "Takes the senior job at %s, in the %s." % [GameDB.club_name(code), league])
	gs.board["sacked"] = false
	gs.board["verdict"] = "Sacked. You have taken the senior job at %s." % GameDB.club_name(code)
	OldAssistants.you_leave(gs, from)
	# The job he leaves: the assistant who was after it, else the best coach
	# out of work who would take it.
	var heir := _heir(gs, st, str(sk.get("heir", "")), from, year)
	var nemesis := Nemesis.for_your_job(gs, from, {}, year)
	if heir.is_empty() and not nemesis.is_empty():
		Nemesis.take_your_job(gs, nemesis, from, year)
	elif heir.is_empty():
		CoachMarket.fill_club_job(gs.coaches, from, "SC", year, int(gs.career_seed),
				ClubMoney.wage_limit(gs, from, gs.money_year()))
	else:
		var job := str(heir.get("job", "SA"))
		CoachMarket._appoint(heir, from, "SC", year, int(gs.career_seed))
		if not gs._vacancy_open(job):
			gs.staff_vacancies.append({"job": job, "reason": Coaches.said("Filled from within: his old job is open.", heir)})
	gs.offseason_by_staff()
	_leave_club(st, from, year, "sacked")
	st["coach"]["club"] = ""
	st["coach"]["moved"] = {"year": year, "why": "sacked", "from": from, "to": code}
	Nemesis.you_moved(gs, from, "", {}, year)
	HonourBoard.change_club(gs, from, "")
	StateJob.after_sack(gs, code, from, year)
	if climb:
		gs.state_job["climb"] = true
	gs.add_news(ClubArcs.NEWS_KIND, "Sacked by %s, you are the new senior coach of %s, in the %s. %s" % [
			GameDB.club_name(from), GameDB.club_name(code), league, successor_line(gs, from, code, year)])
	return true


## He retires instead: the career is over, and the save stays a finished one.
static func retire_coach(gs) -> void:
	var st := ClubArcs._st(gs)
	var year := int(gs.season_year)
	st["offers"] = []
	st["state_offers"] = []
	st["coach"]["retired"] = year
	gs.board["sacked"] = true
	CoachArcs.log_line(st, year, "Season end", "move", "Retires from coaching.")
	gs.add_news(ClubArcs.NEWS_KIND, "You have retired from coaching after %s." % record_summary(gs))


## True once the coach has retired (his record's "retired" year is set).
static func retired(gs) -> bool:
	return (gs.coach_arcs is Dictionary) and not gs.coach_arcs.is_empty() and int(ClubArcs._st(gs)["coach"]["retired"]) > 0


## Headless runs (audits, tests that roll seasons on): a pending choice takes
## the first club offered, so a career keeps rolling.
static func take_first_offer(gs) -> bool:
	var o := offers(gs)
	return not o.is_empty() and take_job(gs, str(o[0]["code"]))


## His coaching record: seasons, wins, losses, draws, premierships (by year),
## seasons in the finals and every club. Counts every season he coached, this
## one included (coach_arcs counts a season only at the next one's start).
static func record(gs) -> Dictionary:
	var st := ClubArcs._st(gs)
	var c: Dictionary = st["coach"]
	var start := int(c["start"])
	var out := {"seasons": 0, "w": 0, "l": 0, "d": 0, "flags": [], "finals": 0, "clubs": []}
	for h in gs.honour_roll:
		var y := int(h.get("year", 0))
		if str(h.get("my_club", "")) == "" or (start > 0 and y < start):
			continue
		out["seasons"] = int(out["seasons"]) + 1
		var wld := str(h.get("my_record", "0-0-0")).split("-")
		if wld.size() == 3:
			out["w"] = int(out["w"]) + int(wld[0])
			out["l"] = int(out["l"]) + int(wld[1])
			out["d"] = int(out["d"]) + int(wld[2])
		if str(h.get("my_finals", "")) != "":
			out["finals"] = int(out["finals"]) + 1
		if str(h.get("premier", "")) != "" and str(h.get("premier", "")) == str(h.get("my_club", "")):
			(out["flags"] as Array).append(y)
	var sk: Dictionary = st["sack"]
	for h in c["clubs"]:
		var code := str(h.get("code", ""))
		var to := int(h.get("to", 0))
		var why := str(h.get("why_left", ""))
		if to == 0 and gs.is_sacked() and code == str(sk.get("from", "")):
			to = int(sk.get("year", gs.season_year))
			why = str(sk.get("why", "sacked"))
		(out["clubs"] as Array).append({"code": code, "name": GameDB.club_name(code), "from": int(h.get("from", 0)),
				"to": to, "why": why})
	if (out["clubs"] as Array).is_empty() and str(gs.my_club) != "":
		(out["clubs"] as Array).append({"code": str(gs.my_club), "name": GameDB.club_name(gs.my_club),
				"from": start if start > 0 else int(gs.season_year), "to": int(gs.season_year) if gs.is_sacked() else 0,
				"why": "sacked" if gs.is_sacked() else ""})
	return out


## "1 game" or "3 games": `n` with the right word.
static func _plural(n: int, one: String, many: String) -> String:
	return "%d %s" % [n, one if n == 1 else many]


## "4 seasons: 40 wins, 46 losses and 2 draws".
static func record_summary(gs) -> String:
	var r := record(gs)
	var games := [_plural(int(r["w"]), "win", "wins"), _plural(int(r["l"]), "loss", "losses")]
	if int(r["d"]) > 0:
		games.append(_plural(int(r["d"]), "draw", "draws"))
	return "%s: %s" % [_plural(int(r["seasons"]), "season", "seasons"), _and_list(PackedStringArray(games))]


## The record read out, line by line: the games, the flags and finals, then
## every club with its years and how he left.
static func record_lines(gs) -> PackedStringArray:
	var r := record(gs)
	var out := PackedStringArray()
	var sum := record_summary(gs)
	out.append(sum.substr(0, 1).to_upper() + sum.substr(1) + ".")
	var flags: Array = r["flags"]
	var finals := "Finals in %d of %s." % [int(r["finals"]), _plural(int(r["seasons"]), "season", "seasons")]
	if flags.is_empty():
		out.append("No premiership. " + finals)
	else:
		var ys := PackedStringArray()
		for y in flags:
			ys.append(str(y))
		out.append("Premiership%s: %s. %s" % ["" if flags.size() == 1 else "s", _and_list(ys), finals])
	for h in r["clubs"]:
		var from := int(h["from"])
		var to := int(h["to"])
		var span := str(from) if to == 0 or to == from else "%d to %d" % [from, to]
		if to == 0:
			span += " on"
		var left := str({"sacked": "sacked", "poached": "left for another job", "retired": "retired"}.get(str(h["why"]), ""))
		out.append("%s, %s%s" % [str(h["name"]), span, (", " + left) if left != "" and to != 0 else ""])
	return out


## What the next sacking means, from his reprieves (rule 60: shown plainly).
static func reprieve_line(gs) -> String:
	if reprieves(gs) > 0:
		return "Sacked here, you would get one more chance at another club."
	if LastClimb.possible(gs):
		return LastClimb.warning()
	return "This is your last chance: sacked again and your coaching career is over. A premiership earns you another."


## Every running arc ends at the club he is leaving: by its own rule when that
## rule is about him leaving (MOVE_ENDINGS), otherwise it stays behind.
static func _close_for_move(gs, st: Dictionary) -> void:
	var defs := CoachArcs.all()
	for id in (st["active"] as Dictionary).keys():
		var def := CoachArcs.by_id(defs, str(id))
		var rec: Dictionary = st["active"][id]
		var own := CoachArcs.closing(def, rec, ClubArcs.close_facts(gs, rec), int(gs.season_year))
		# A reunion is about a game already played: it keeps its own ending.
		if (MOVE_ENDINGS.get(str(id), []) as Array).has(own) or str(id) == "reunion":
			ClubArcs._end(gs, st, def, rec, own, "Season end")
			continue
		# An arc with its own line for him leaving says it.
		if (def.get("endings", {}) as Dictionary).has("moved_on"):
			ClubArcs._end(gs, st, def, rec, "moved_on", "Season end")
			continue
		var name := str(rec.get("mem", {}).get("name", ""))
		var line := "%s stays at %s: the coach has moved on." % [name, GameDB.club_name(gs.my_club)] if str(def.get("kind", "")) == "player" and name != "" \
				else "%s stays behind at %s: the coach has moved on." % [str(def.get("name", id)), GameDB.club_name(gs.my_club)]
		CoachArcs.log_line(st, int(gs.season_year), "Season end", str(id), "ENDS (moved_on): " + line)
		CoachArcs.finish(st, str(id), "moved_on", int(gs.season_year))


## The clubs with a senior job for a sacked coach: first the bottom-half clubs
## whose senior coach left at this off-season (the jobs open that off-season),
## then filled from the bottom of the final ladder; never a club that has
## sacked him (seeded, so a reload agrees). Facts only, in ladder order:
## where they finished, the list in words, the goal their board would set and
## why the job is open.
static func _jobs_after_sack(gs, st: Dictionary) -> Array:
	var table: Array = gs.season.ladder_sorted()
	var year := int(gs.season_year)
	var sacked_him := {}
	for h in st["coach"]["clubs"]:
		if str(h.get("why_left", "")) == "sacked":
			sacked_him[str(h["code"])] = true
	# Not the club his own assistant is leaving to coach.
	var asst: Dictionary = st["active"].get("assistant", {})
	if (asst.get("flags", {}) as Dictionary).has("backed"):
		sacked_him[str(asst.get("mem", {}).get("assistant_code", ""))] = true
	# Nor one that can't stand him (ClubTies; director 2026-11-11, "or even employ you").
	for row in table:
		if ClubTies.band(gs, str(row["code"]), ClubTies.YOU) == "hates":
			sacked_him[str(row["code"])] = true
	var finish := {}
	for i in range(table.size()):
		finish[str(table[i]["code"])] = i + 1
	var half := maxi(1, table.size() / 2)
	var why_open := _coaches_gone(gs, year)
	var open := []
	var bottom := []
	for i in range(table.size() - 1, -1, -1):
		var code := str(table[i]["code"])
		if code == str(gs.my_club) or sacked_him.has(code):
			continue
		if why_open.has(code) and i + 1 > half:
			open.append(code)
		elif bottom.size() < SACKED_FROM_BOTTOM:
			bottom.append(code)
	# A club joining the league next season has its senior job to fill, so it
	# is always one of them (director ruling 8, TODO T5.Q25).
	var joining := joining_clubs(gs).filter(func(c): return not sacked_him.has(c))
	var picked := _pick(gs, open, OFFERS - joining.size(), "sackjob|%d" % year)
	picked.append_array(_pick(gs, bottom, OFFERS - joining.size() - picked.size(), "sackjob2|%d" % year))
	picked.sort_custom(func(a, b): return int(finish[a]) < int(finish[b]))
	var out := []
	for code in joining:
		out.append(_new_club_offer(gs, code, year, table.size()))
	for code in picked:
		var outlook: Dictionary = gs.team_outlook(code)
		var rank := int(gs.club_expect.get(code, ClubLife.default_rank(table.size())))
		out.append({"code": code, "name": GameDB.club_name(code), "finish": int(finish[code]), "clubs": table.size(),
				"list": _list_line(outlook),
				"goal": str(ClubLife.board_goal(rank, int(finish[code]), table.size()).get("text", "")),
				"why_open": why_open_line(gs, code, year)})
	return out


# ---------------------------------------------------------------------------
# A club joining the league (director ruling 8, TODO T5.Q25)
# ---------------------------------------------------------------------------
## Clubs whose first season is next year: at this season's close their senior
## job is one he can take (after a sacking, or by a rival board's letter).
static func joining_clubs(gs) -> Array:
	var out := []
	for code in GameDB.club_order:
		if GameDB.enter_year(str(code)) == int(gs.season_year) + 1 and str(code) != str(gs.my_club):
			out.append(str(code))
	return out


## `code` plays its first season next year.
static func is_joining(gs, code: String) -> bool:
	return code != "" and GameDB.enter_year(code) == int(gs.season_year) + 1


## A joining club's job, as the Hub lists it: no ladder finish, the year it
## joins, its list as it stands and the picks to come, and why the job is open.
static func _new_club_offer(gs, code: String, year: int, clubs: int) -> Dictionary:
	return {"code": code, "name": GameDB.club_name(code), "finish": 0, "clubs": clubs + 1,
			"joins": year + 1, "list": new_club_list_line(gs, code, year),
			"goal": "set before %d from where their list ranks on paper. In %s, it is at least %d wins." % [
					year + 1, ClubLife.bottom_places(clubs + 1), int(ClubLife.board_goal(clubs + 1, 0, clubs + 1).get("wins", 7))],
			"why_open": new_club_why_line(gs, code, year)}


## Why a joining club's job is open: it has never had a coach play a game.
static func new_club_why_line(gs, code: String, year: int) -> String:
	var club := GameDB.club_name(code)
	var line := "%s join the league in %d." % [club, year + 1]
	var now := _senior_coach(gs, code)
	if now.is_empty():
		return line + " The board has yet to name its first senior coach."
	return line + " They signed %s as their first senior coach, but the board wants you instead." % GameDB.player_display_name(now)


## A joining club's list in facts: who is signed so far and the picks to come
## (the National Draft picks it keeps once its staff have traded the others).
static func new_club_list_line(gs, code: String, year: int) -> String:
	if not ExpansionBuild.has_package(gs, code):
		return ""
	var n := (ExpansionBuild.list_of(gs, code) as Array).size()
	var keep := []
	for k in Expansion.FIRST_DRAFT_PICKS:
		if not Expansion.MUST_TRADE_PICKS.has(k):
			keep.append(str(k))
	return "%d players signed so far. Picks %s and the first pick of each later round in the %d National Draft." % [
			n, _and_list(PackedStringArray(keep)), year]


## A move to a joining club is made when its first National Draft opens, so he
## makes its picks, as a career that starts with the club does
## (GameState.choose_sim_ahead_club). The club he leaves has already played out
## its off-season under its own staff (GameState.offseason_without_you), so
## nothing of it was his. Called from GameState.begin_intake_draft
## once the draft has seated the new club; a club with no seat (a save past its
## build) is joined at the rollover instead (apply_move).
static func apply_move_at_draft(gs) -> bool:
	if not ClubArcs.on(gs) or gs.draft == null:
		return false
	var to := str((ClubArcs._st(gs)["move"] as Dictionary).get("to", ""))
	if not is_joining(gs, to) or not (gs.draft.clubs as Array).has(to):
		return false
	apply_move(gs)
	gs.my_list = ExpansionBuild.list_of(gs, to)
	return true


## A club's list as a letter or a job offer gives it: the rating now and in
## three years, never the Contender / Wildcard / Rebuilding word (director,
## 2026-11-08). "" for a club with no list.
static func _list_line(outlook: Dictionary) -> String:
	if outlook.is_empty():
		return ""
	return TeamRating.rating_line(float(outlook["rating"]), float(outlook["forecast"]))


## The off-season's opening moves rival lists (their re-signings, trades),
## so a sacked coach's offers give each club's list as it stands after it.
static func restate_offers(gs) -> void:
	if not ClubArcs.on(gs):
		return
	for o in ClubArcs._st(gs).get("offers", []):
		var code := str(o["code"])
		if int(o.get("joins", 0)) > 0:
			o["list"] = new_club_list_line(gs, code, int(gs.season_year))
		else:
			o["list"] = _list_line(gs.team_outlook(code))


## `n` of `pool`, seeded.
static func _pick(gs, pool: Array, n: int, key: String) -> Array:
	var left := pool.duplicate()
	var out := []
	var i := 0
	while out.size() < n and not left.is_empty():
		out.append(left.pop_at(_roll(gs, "%s|%d" % [key, i], left.size())))
		i += 1
	return out


## Clubs whose senior coach left his job at this off-season, with why.
static func _coaches_gone(gs, year: int) -> Dictionary:
	var out := {}
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		for s in c.get("stints", []):
			if str(s[1]) != "SC" or int(s[3]) != year:
				continue
			var club := str(s[0])
			var status := str(c.get("status", ""))
			if int((c.get("sacked_by", {}) as Dictionary).get(club, 0)) == year or status != "club" or str(c.get("club", "")) != club:
				out[club] = _gone_line(c, club, year)
	return out


## Why a club's senior job is open, every coach named with his club, so a
## line read on its own never leaves a coach without one (director,
## 2026-11-08: "why is it sam mitchell in photo 1 and then simon goodwin in
## photo 2?"): "Sam Mitchell has left Hawthorn to coach Sydney. Simon Goodwin was
## signed to replace him, but the board wants you instead." The coach a club signed
## at this off-season is the one who takes the job he leaves (apply_move).
static func why_open_line(gs, code: String, year: int) -> String:
	var club := GameDB.club_name(code)
	var now := _senior_coach(gs, code)
	var gone := {}
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if is_same(c, now):
			continue
		for s in c.get("stints", []):
			if str(s[0]) == code and str(s[1]) == "SC" and int(s[3]) == year:
				gone = c
	if gone.is_empty():
		if now.is_empty():
			return "The %s board wants a new senior coach." % club
		return "The %s board wants to replace %s." % [club, GameDB.player_display_name(now)]
	var line := _gone_line(gone, code, year)
	if _signed_at(now, code, year):
		line += " %s was signed to replace %s, but the board wants you instead." % [GameDB.player_display_name(now), Coaches.pronouns(gone)["him"]]
	return line


## One departed senior coach, with his club: sacked, retired, gone to another
## club (to coach it, or to its staff), moved down to an assistant's job, or
## his contract not renewed.
static func _gone_line(c: Dictionary, code: String, year: int) -> String:
	var who := GameDB.player_display_name(c)
	var club := GameDB.club_name(code)
	var status := str(c.get("status", ""))
	if int((c.get("sacked_by", {}) as Dictionary).get(code, 0)) == year:
		return "%s sacked %s." % [club, who]
	if status == "retired":
		return "%s has retired as %s coach." % [who, club]
	if status == "club" and str(c.get("club", "")) != code:
		var to := GameDB.club_name(str(c.get("club", "")))
		if str(c.get("job", "")) == "SC":
			return "%s has left %s to coach %s." % [who, club, to]
		return "%s has left %s to join %s's coaching staff." % [who, club, to]
	if status == "club":
		return "%s have moved %s to an assistant's job." % [club, who]
	return "%s have not renewed %s's contract." % [club, who]


## `c` is `code`'s senior coach from next season, signed at this off-season.
static func _signed_at(c: Dictionary, code: String, year: int) -> bool:
	for s in c.get("stints", []):
		if str(s[0]) == code and str(s[1]) == "SC" and int(s[2]) == year + 1:
			return true
	return false


## Who coaches the club he leaves, both clubs named (read after the move,
## apply_move): "Fremantle have appointed Simon Goodwin to replace you.
## Hawthorn had just signed him."
static func successor_line(gs, from: String, to: String, year: int) -> String:
	var old := GameDB.club_name(from)
	var c := _senior_coach(gs, from)
	if c.is_empty():
		return "%s have yet to name your replacement." % old
	var who := GameDB.player_display_name(c)
	var stints: Array = c.get("stints", [])
	var prev: Array = stints[-2] if stints.size() >= 2 else []
	if not prev.is_empty() and str(prev[0]) == from:
		return "%s have promoted your old assistant %s to replace you." % [old, who]
	if not prev.is_empty() and str(prev[0]) == to and str(prev[1]) == "SC":
		if int(prev[2]) == year + 1:
			return "%s have appointed %s to replace you. %s had just signed %s." % [old, who, GameDB.club_name(to), Coaches.pronouns(c)["him"]]
		return "%s have appointed %s to replace you. %s makes way for you at %s." % [old, who, Coaches.said("He", c), GameDB.club_name(to)]
	return "%s have appointed %s to replace you." % [old, who]


## Your senior assistant told to take a rival's senior job (arc "assistant"), before he goes:
## [his id, the club], or [] when nobody is going.
static func backed_assistant(gs) -> Array:
	if not ClubArcs.on(gs):
		return []
	var rec: Dictionary = (ClubArcs._st(gs)["active"] as Dictionary).get("assistant", {})
	if not (rec.get("flags", {}) as Dictionary).has("backed"):
		return []
	var mem: Dictionary = rec.get("mem", {})
	var id := str(mem.get("assistant_id", ""))
	var to := str(mem.get("assistant_code", ""))
	return [id, to] if to != "" and str((gs.coaches.get(id, {}) as Dictionary).get("club", "")) == str(gs.my_club) else []


## The assistant (arc "assistant") who was backed to go: he takes the rival's
## senior job now (their coach is let go) and his own job is open.
static func _assistant_leaves(gs, st: Dictionary) -> void:
	var rec: Dictionary = st["active"].get("assistant", {})
	if rec.is_empty() or not (rec.get("flags", {}) as Dictionary).has("backed"):
		return
	var mem: Dictionary = rec.get("mem", {})
	var asst: Dictionary = gs.coaches.get(str(mem.get("assistant_id", "")), {})
	var to := str(mem.get("assistant_code", ""))
	if asst.is_empty() or to == "" or str(asst.get("club", "")) != str(gs.my_club):
		return
	var year := int(gs.season_year)
	var job := str(asst.get("job", "SA"))
	var sc := _senior_coach(gs, to)
	if not sc.is_empty():
		CoachMarket._leave_job(sc, year)
	OldAssistants.gone(gs, str(asst.get("cid", "")), "backed")
	CoachMarket._appoint(asst, to, "SC", year, int(gs.career_seed))
	if not gs._vacancy_open(job):
		gs.staff_vacancies.append({"job": job, "reason": "%s has left %s to coach %s." % [str(mem.get("assistant", "")),
				GameDB.club_name(gs.my_club), GameDB.club_name(to)]})


# ---------------------------------------------------------------------------
# The rollover: the move
# ---------------------------------------------------------------------------
## The assistant (his id `id`) who won the job the coach leaves at `from` this
## off-season (arc "assistant", ending "took_job"), or {}: only while he is
## still on staff there.
static func _heir(gs, st: Dictionary, id: String, from: String, year: int) -> Dictionary:
	var a: Dictionary = st["done"].get("assistant", {})
	if str(a.get("ending", "")) != "took_job" or int(a.get("year", 0)) != year:
		return {}
	var heir: Dictionary = gs.coaches.get(id, {})
	if str(heir.get("status", "")) != "club" or str(heir.get("club", "")) != from:
		return {}
	return heir


## Closes his record's open spell at `from` in `year` (`why` he left), with the
## chairman of the day.
static func _leave_club(st: Dictionary, from: String, year: int, why: String) -> void:
	for h in st["coach"]["clubs"]:
		if str(h.get("code", "")) == from and int(h.get("to", 0)) == 0:
			h["to"] = year
			h["why_left"] = why
			h["chairman"] = str(st["people"].get("chairman", ""))
	st["people"].erase("chairman")


## Did you take over your club only now, after its season? Then what its players got or missed this
## season was with the coach before you.
static func just_arrived(gs) -> bool:
	if not ClubArcs.on(gs) or str(gs.my_club) == "":
		return false
	var moved: Dictionary = (ClubArcs._st(gs)["coach"] as Dictionary).get("moved", {})
	return str(moved.get("to", "")) == str(gs.my_club) and int(moved.get("year", 0)) == int(gs.season_year)


## Carries out a decided move (an unanswered letter is settled as a no first).
## The new club's senior coach makes way: he, or the assistant who won the job,
## takes the old club's chair. The coach's record closes the old club and opens
## the new one; gs.my_club becomes the new club with a fresh board (its history
## kept) and the honour board changes club. Staff vacancies, approaches, trade
## requests, the week's events and the board's press lift are cleared, and the
## news names the new job (plus the reprieve line after a sacking). Clears st["move"].
static func apply_move(gs) -> void:
	if not ClubArcs.on(gs):
		return
	var st := ClubArcs._st(gs)
	# A letter never answered by the rollover is a no: he stays.
	settle_letter(gs)
	var mv: Dictionary = st["move"]
	var to := str(mv.get("to", ""))
	if to == "" or to == str(gs.my_club):
		st["move"] = {}
		return
	var from := str(gs.my_club)
	var year := int(gs.season_year)
	var seed := int(gs.career_seed)
	# The new club's senior coach makes way: he takes the job left open, or
	# the assistant who was after it does and he is let go.
	OldAssistants.you_leave(gs, from)
	var theirs := _senior_coach(gs, to)
	var heir := _heir(gs, st, str(mv.get("heir", "")), from, year)
	# Your nemesis goes for it too, on the same hiring score as the man making way.
	var nemesis := Nemesis.for_your_job(gs, from, theirs, year)
	if not heir.is_empty():
		CoachMarket._appoint(heir, from, "SC", year, seed)
		if not theirs.is_empty():
			CoachMarket._leave_job(theirs, year)
	elif not nemesis.is_empty():
		if not theirs.is_empty():
			CoachMarket._leave_job(theirs, year)
		Nemesis.take_your_job(gs, nemesis, from, year)
	elif not theirs.is_empty():
		CoachMarket._appoint(theirs, from, "SC", year, seed)
	if str(mv.get("why", "")) != "sacked":
		ClubTies.walked_out(gs, from, to)
	# His record: the club he leaves, the club he joins.
	var c: Dictionary = st["coach"]
	_leave_club(st, from, year, str(mv.get("why", "")))
	(c["clubs"] as Array).append({"code": to, "name": GameDB.club_name(to), "from": year + 1, "to": 0, "why": str(mv.get("why", ""))})
	c["club"] = to
	c["moved"] = {"year": year, "why": str(mv.get("why", "")), "from": from, "to": to}
	st["move"] = {}
	# The club he joins: a fresh board (its history of his seasons kept), and
	# nothing left over from the old club's office.
	var hist: Array = gs.board.get("history", [])
	gs.board = {}
	# The old club's honour board is put away and the new club's taken up.
	HonourBoard.change_club(gs, from, to)
	gs.my_club = to
	Comebacks.new_coaches(gs)
	gs.board = {"confidence": ClubLife.START_CONFIDENCE, "warned": false, "sacked": false, "history": hist}
	# The old board's press move stays with the old board: nothing of it fades
	# into, or stacks on, the new one (bug-bash 2).
	gs.media_memory.erase("board_lift")
	gs.staff_vacancies = []
	gs.coach_approaches = []
	gs.trade_requests = {}
	gs.week_events = []
	gs.add_news(ClubArcs.NEWS_KIND, "You are the new senior coach of %s. %s" % [GameDB.club_name(to), successor_line(gs, from, to, year)])
	PhoneSocial.you_left(gs, from, to, str(mv.get("why", "")) == "sacked")
	Nemesis.you_moved(gs, from, to, theirs, year)
	# The reprieve, said plainly at the new club (rule 60).
	if str(mv.get("why", "")) == "sacked":
		gs.add_news(ClubArcs.NEWS_KIND, reprieve_line(gs))
	OldPlayers.sync(gs)
	# His new players' good years were with the coach before him.
	GoodYears.drop_old_coaches(gs)


## The senior coach on staff at club `code`, or {}.
static func _senior_coach(gs, code: String) -> Dictionary:
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if str(c.get("status", "")) == "club" and str(c.get("club", "")) == code and str(c.get("job", "")) == "SC":
			return c
	return {}


## A whole number from 0 to n - 1, the same every time for this career and `key`.
static func _roll(gs, key: String, n: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("clubmove|%d|%s" % [int(gs.career_seed), key])
	return rng.randi_range(0, maxi(n - 1, 0))


# ---------------------------------------------------------------------------
# Triggers (ClubArcs.trigger)
# ---------------------------------------------------------------------------
## Arc 3: top-4 finishes twice at this club, or last season's flag, and a
## struggling club wants him. At a season's start.
static func poach_trigger(gs, st: Dictionary, tr: Dictionary, season_start: bool) -> Dictionary:
	if not season_start or gs.honour_roll.is_empty():
		return {}
	var since := _club_since(st, str(gs.my_club))
	var tops := 0
	for h in gs.honour_roll:
		if int(h.get("year", 0)) >= since and str(h.get("my_club", "")) == str(gs.my_club) \
				and int(h.get("my_position", 99)) > 0 and int(h.get("my_position", 99)) <= int(tr.get("top", 4)):
			tops += 1
	var flag := str(gs.honour_roll[-1].get("premier", "")) == str(gs.my_club)
	if tops < int(tr.get("top4", 2)) and not flag:
		return {}
	var pool := []
	var finish: Dictionary = gs._last_finish
	var half := maxi(1, finish.size() / 2)
	for code in finish:
		if str(code) != str(gs.my_club) and int(finish[code]) > half and not _coached_at(st, str(code)) \
				and not _senior_coach(gs, str(code)).is_empty():
			pool.append(str(code))
	if pool.is_empty():
		return {}
	pool.sort()
	var code: String = pool[_roll(gs, "suitor|%d" % int(gs.season_year), pool.size())]
	return {"mem": {"suitor": GameDB.club_name(code), "suitor_code": code,
			"suitor_president": Presidents.name_of(gs, code)}}


## Arc 7: this week's opponent is a club he coached before (not while the way
## back, which has its own first meeting, still runs). The same club comes
## round again at most once every `club_every` seasons (counted from when its
## last reunion ended), except a club he won a flag at: in each year a whole
## `anniversary` of seasons on from that flag, it is the premiership reunion,
## whatever the cooldown.
static func reunion_trigger(gs, st: Dictionary, club: Dictionary, ctx: Dictionary, season_start: bool) -> Dictionary:
	if season_start or str(ctx["phase"]) != "regular" or (st["active"] as Dictionary).has("way_back"):
		return {}
	var tr: Dictionary = CoachArcs.by_id(CoachArcs.all(), "reunion").get("trigger", {})
	var year := int(gs.season_year)
	for h in st["coach"]["clubs"]:
		var code := str(h.get("code", ""))
		if code == str(gs.my_club) or int(h.get("to", 0)) == 0 or str(club.get("opp", "")) != GameDB.club_name(code):
			continue
		var flag := anniversary_flag(gs, code, year, int(tr.get("anniversary", 10)))
		if flag > 0 and int(h.get("anniv", 0)) == year:
			flag = 0
		var last := int(h.get("reunion", 0))
		if flag == 0 and last > 0 and year - last < int(tr.get("club_every", 10)):
			continue
		var mem := ClubArcs._old_club_mem(gs, st, code)
		if str(mem["former"]) == "" and flag == 0:
			return {}
		if flag > 0:
			mem["flag_year"] = flag
			mem["flag_years_on"] = year - flag
			mem["flag_reunion"] = true
		return {"mem": mem}
	return {}


## The flag he won at `code` a whole number of `every` seasons before `year`
## (the latest, if more than one), or 0.
static func anniversary_flag(gs, code: String, year: int, every: int) -> int:
	var best := 0
	for h in gs.honour_roll:
		var y := int(h.get("year", 0))
		if every > 0 and y < year and (year - y) % every == 0 and str(h.get("premier", "")) == code \
				and str(h.get("my_club", "")) == code:
			best = maxi(best, y)
	return best


## Arc 11: a senior assistant with a name while the board wavers.
static func assistant_trigger(gs, st: Dictionary, tr: Dictionary, ctx: Dictionary, season_start: bool) -> Dictionary:
	if season_start or str(ctx["phase"]) != "regular" or gs.board_confidence() >= int(tr.get("board_below", 50)):
		return {}
	var best := {}
	var best_id := ""
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if str(c.get("status", "")) == "club" and str(c.get("club", "")) == str(gs.my_club) and str(c.get("job", "")) == "SA" \
				and int(c.get("rep", 0)) >= int(tr.get("rep_min", 55)) and int(c.get("rep", 0)) > int(best.get("rep", -1)):
			best = c
			best_id = str(cid)
	if best.is_empty():
		return {}
	var pool := []
	for code in gs.season.ladder:
		if str(code) != str(gs.my_club) and not _senior_coach(gs, str(code)).is_empty():
			pool.append(str(code))
	if pool.is_empty():
		return {}
	pool.sort()
	var to: String = pool[_roll(gs, "assistant_to|%d|%s" % [int(gs.season_year), best_id], pool.size())]
	return {"mem": {"assistant": GameDB.player_display_name(best), "assistant_id": best_id,
			"assistant_to": GameDB.club_name(to), "assistant_code": to}}


## The best player still at `code` whom the coach coached there, or "".
static func former_player(gs, st: Dictionary, code: String) -> String:
	var list: Array = gs.season.lists.get(code, []) if gs.season != null else []
	var best := {}
	for p in list:
		if (st["coach"]["coached"] as Dictionary).has(str(p["id"])) and int(Rating.ovr(p, 0)) > int(Rating.ovr(best, -1)):
			best = p
	return GameDB.player_display_name(best) if not best.is_empty() else ""


## The reunion's result, from the round just played against the old club.
static func record_reunion(gs, st: Dictionary) -> void:
	var rec: Dictionary = st["active"].get("reunion", {})
	if rec.is_empty() or gs.season == null or (gs.season.results as Array).is_empty():
		return
	var flags: Dictionary = rec["flags"]
	if flags.has("won") or flags.has("lost") or flags.has("drew"):
		return
	var old := str(rec.get("mem", {}).get("old_code", ""))
	for res in gs.season.results[-1]:
		var side := -1
		if str(res.get("home", "")) == str(gs.my_club) and str(res.get("away", "")) == old:
			side = 0
		elif str(res.get("away", "")) == str(gs.my_club) and str(res.get("home", "")) == old:
			side = 1
		if side < 0:
			continue
		var s: Array = res["score"]
		# A draw is neither: it is recorded only so the result is not read again.
		var mine := int(s[side])
		var theirs := int(s[1 - side])
		flags["won" if mine > theirs else ("drew" if mine == theirs else "lost")] = gs.story_week()
		# The ending is told months later, and the clubs may have met again by then.
		rec["mem"]["old_met"] = "in " + Grudges.when_words(gs.season.round_name((gs.season.results as Array).size() - 1), int(gs.season_year))


## The year the coach's last spell at club `code` began, or 0 if he never coached there.
static func _club_since(st: Dictionary, code: String) -> int:
	var since := 0
	for h in st["coach"]["clubs"]:
		if str(h.get("code", "")) == code:
			since = int(h.get("from", 0))
	return since


## True when the coach's record has a spell at club `code`.
static func _coached_at(st: Dictionary, code: String) -> bool:
	for h in st["coach"]["clubs"]:
		if str(h.get("code", "")) == code:
			return true
	return false


# ---------------------------------------------------------------------------
# A rival board's letter (TODO T5.r23, Director Bible 5.2.23)
# ---------------------------------------------------------------------------
## After a strong season (the finals played and the board's goal met) one rival
## board writes to offer him its senior job: one letter a season at most, in
## the off-season, never while he is sacked or already leaving, and not in a
## season a rival already chased him (arc "poached"). The club: one whose
## senior coach left at this off-season, else a bottom-half club (seeded, so a
## reload agrees); never his own or a club that sacked him. Facts only: where
## they finished, why the job is open, the list in words and the goal their
## board would set, then the risk. The off-season waits for his answer
## (GameState.open_offseason). Taking it moves him straight away (apply_move):
## he runs the new club's off-season (contracts, trades, the draft) and the old
## club carries on under the new club's old coach. Declining changes nothing.
static func _rival_letter(gs, st: Dictionary) -> void:
	var year := int(gs.season_year)
	if gs.is_sacked() or not (st["move"] as Dictionary).is_empty() or int(st["letter"].get("year", 0)) == year:
		return
	if not strong_season(gs):
		return
	if (st["active"] as Dictionary).has("poached") or int((st["done"].get("poached", {}) as Dictionary).get("year", 0)) == year:
		return
	var table: Array = gs.season.ladder_sorted()
	var finish := {}
	for i in range(table.size()):
		finish[str(table[i]["code"])] = i + 1
	var not_him := {str(gs.my_club): true}
	for h in st["coach"]["clubs"]:
		if str(h.get("why_left", "")) == "sacked":
			not_him[str(h["code"])] = true
	var asst: Dictionary = st["active"].get("assistant", {})
	if (asst.get("flags", {}) as Dictionary).has("backed"):
		not_him[str(asst.get("mem", {}).get("assistant_code", ""))] = true
	var why_open := _coaches_gone(gs, year)
	var open := []
	var bottom := []
	var half := maxi(1, table.size() / 2)
	for i in range(table.size()):
		var code := str(table[i]["code"])
		if not_him.has(code) or _senior_coach(gs, code).is_empty() or ClubTies.band(gs, code, ClubTies.YOU) == "hates":
			continue
		if why_open.has(code):
			open.append(code)
		elif i + 1 > half:
			bottom.append(code)
	# A club joining the league next season writes first: its job is the one
	# most plainly open (director ruling 8, TODO T5.Q25).
	var joining := joining_clubs(gs).filter(func(c): return not not_him.has(c))
	var pool := joining if not joining.is_empty() else (open if not open.is_empty() else bottom)
	if pool.is_empty():
		return
	var code: String = pool[_roll(gs, "letter|%d" % year, pool.size())]
	var mine: Dictionary = gs.team_outlook(str(gs.my_club))
	var l := {"year": year, "code": code, "name": GameDB.club_name(code), "from": str(gs.my_club),
			"my_list": _list_line(mine), "board": gs.board_confidence(),
			"president": Presidents.name_of(gs, code), "answer": ""}
	if joining.has(code):
		l.merge(_new_club_offer(gs, code, year, table.size()))
	else:
		var outlook: Dictionary = gs.team_outlook(code)
		var rank := int(gs.club_expect.get(code, ClubLife.default_rank(table.size())))
		l.merge({"finish": int(finish.get(code, 0)), "clubs": table.size(), "list": _list_line(outlook),
				"goal": str(ClubLife.board_goal(rank, int(finish.get(code, 0)), table.size()).get("text", "")),
				"why_open": why_open_line(gs, code, year)})
	st["letter"] = l
	CoachArcs.log_line(st, year, "Season end", "letter", "A letter from %s offers him their senior job." % GameDB.club_name(code))
	gs.add_news(ClubArcs.NEWS_KIND, "A letter from %s: their board offers you the senior job." % GameDB.club_name(code))


## A strong season: he took the club to the finals and met the board's goal
## (this season's close, read from the honour roll and the board's history).
static func strong_season(gs) -> bool:
	var year := int(gs.season_year)
	var hist: Array = gs.board.get("history", [])
	if hist.is_empty() or int(hist[-1].get("year", 0)) != year or not bool(hist[-1].get("met", false)):
		return false
	if gs.honour_roll.is_empty():
		return false
	var h: Dictionary = gs.honour_roll[-1]
	return int(h.get("year", 0)) == year and str(h.get("my_club", "")) == str(gs.my_club) and str(h.get("my_finals", "")) != ""


## This off-season's letter ({} when none was written).
static func letter(gs) -> Dictionary:
	if not ClubArcs.on(gs) or not (gs.coach_arcs is Dictionary) or gs.coach_arcs.is_empty():
		return {}
	var l: Dictionary = ClubArcs._st(gs)["letter"]
	return l if int(l.get("year", 0)) == int(gs.season_year) else {}


## A letter waiting for his answer.
static func letter_open(gs) -> bool:
	var l := letter(gs)
	return not l.is_empty() and str(l.get("answer", "")) == ""


## What taking the job risks, in facts: the new board, the list he leaves and
## what a sacking there would mean.
static func letter_risk(gs) -> PackedStringArray:
	var l := letter(gs)
	var out := PackedStringArray()
	if l.is_empty():
		return out
	out.append("Their board starts you at %d out of 100. %s's board is at %d now." % [ClubLife.START_CONFIDENCE,
			GameDB.club_name(str(l["from"])), int(l["board"])])
	if str(l.get("my_list", "")) != "":
		out.append("You leave %s's list behind: %s" % [GameDB.club_name(str(l["from"])), str(l["my_list"])])
	out.append("Sacked there, you would get one more chance at another club." if reprieves(gs) > 0
			else "Sacked there, your coaching career is over. A premiership earns you another chance.")
	return out


## He takes the job and moves now: every running arc ends at the club he is
## leaving, he becomes the new club's coach (apply_move, as at a rollover) and
## the off-season opens there. One club at a time: once he has signed, nothing
## else can move him.
static func accept_letter(gs) -> bool:
	if not letter_open(gs):
		return false
	var st := ClubArcs._st(gs)
	var l: Dictionary = st["letter"]
	var year := int(l["year"])
	var heir_id := str((st["active"].get("assistant", {}) as Dictionary).get("mem", {}).get("assistant_id", ""))
	_close_for_move(gs, st)
	l["answer"] = "taken"
	st["move"] = {"to": str(l["code"]), "why": "poached", "from": str(gs.my_club), "year": year, "heir": heir_id}
	CoachArcs.log_line(st, year, "Season end", "letter", "Takes the senior job at %s." % str(l["name"]))
	var from := str(gs.my_club)
	if is_joining(gs, str(l["code"])):
		# A club yet to play: he takes over at its first National Draft
		# (apply_move_at_draft), which opens now. The club he leaves plays out
		# this off-season under its own staff (row 189).
		gs.add_news(ClubArcs.NEWS_KIND, "You have taken the senior job at %s. You take over at the %d National Draft." % [
				str(l["name"]), year])
		gs.offseason_without_you()
		return true
	apply_move(gs)
	# Your list is the new club's from now (a rollover rebuilds it anyway).
	if gs.season != null:
		gs.my_list = gs.season.lists.get(str(gs.my_club), [])
	var successor := _senior_coach(gs, from)
	l["successor"] = GameDB.player_display_name(successor) if not successor.is_empty() else ""
	l["after"] = successor_line(gs, from, str(l["code"]), year)
	gs.open_offseason()
	return true


## He says no: nothing changes.
static func decline_letter(gs) -> bool:
	if not letter_open(gs):
		return false
	var st := ClubArcs._st(gs)
	st["letter"]["answer"] = "declined"
	CoachArcs.log_line(st, int(st["letter"]["year"]), "Season end", "letter", "Turns down %s." % str(st["letter"]["name"]))
	# The off-season waited for his answer: it opens at his club.
	gs.open_offseason(true)
	return true


## A letter still unanswered when the off-season moves on (a headless draft,
## the rollover) is a no.
static func settle_letter(gs) -> void:
	if letter_open(gs):
		decline_letter(gs)
