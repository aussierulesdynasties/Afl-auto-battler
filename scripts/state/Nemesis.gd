class_name Nemesis
extends RefCounted
## Your nemesis (director, 2026-12-31: "Build him, invented"): one invented coach who missed out on
## your job and never lets it go. He follows your whole career, whichever clubs the two of you are at.
##   day one      the news says who you beat to the job, and what he made of it
##   his job      the news when a club makes him senior coach, and a card: bite back or wish him well
##                (arc "nemesis")
##   you play him a card with the running count, at most once a season and every MEET_EVERY seasons in
##                the home-and-away season; any final against him (arc "nemesis_week")
##   your old job he can win it when you leave it, by the hiring score every coach is weighed by
##   his sacking  once the two of you have a history (RINGS_AFTER games) he rings you, once. Pick up and
##                it's over; let it ring and he hates you for good. Before that he just looks for another job
##   the count    his profile while it runs, your coaching story when you're done
##
## Always an invented coach (no real name, never a former player), so nothing is ever said for a real
## person. He is in the coach market like anyone else and is never handed a job. The only help he gets
## is the day he turns up, when he is made a Strong assistant (LIFT). He won't work for you:
## `shuns` on his record is the club he won't join (CoachMarket.would_take).
## Nothing here reaches a match or a trade.
##
## The record is gs.coach_arcs["nemesis"], {} until there is one:
##   cid, name, over (the club that picked you), year (your first season there)
##   sc         the club he is senior coach of, "" when none; `ever` once he has been one
##   w, l, d    your results against him since; fw, fl your finals
##   met        the season of your last home-and-away card about him
##   next       the card waiting to be dealt: {"scene": job/call, "year", "from", "sacked"}
##   state      on, hates (you let it ring), settled (you picked up), gone (he left football)
##   log        what your coaching story can tell: [{"y", "k", "club"}]
##   heir       {} for the coach he missed out to himself. Once he comes after that coach's heir (Heirs, director,
##              2026-12-31: "The same nemesis"): {"rel" (son, assistant or later), "of" (the coach who got the job),
##              "year" (the season that coach finished), "told" (the news has said it)}. The count starts again
## His opinion of you is the Opinion entry OldAssistants.key(cid), the one place a coach who isn't
## yours keeps it.

const ARC := "nemesis"
const WEEK_ARC := "nemesis_week"
## The news kind his lines are filed under (NewsFront.story).
const NEWS_KIND := "nemesis"
## Where he starts, unless he is a senior coach already: each skill at least this, and this reputation. A Strong senior
## assistant: in 24 market-only careers he got a senior job every time, in the fifth season on average.
## Left at his own marks he never got one.
const LIFT := {"teach": 76, "tactics": 82, "manage": 82}
const LIFT_REP := 62
## His age on day one of a new career, so he can last as long as you do.
const START_AGE := 42
## His opinion of you the day you got the job.
const START_OPINION := 30
## What taking his job does to it.
const TOOK_HIS_JOB := -10
## Seasons between two home-and-away cards about him. A final doesn't wait.
const MEET_EVERY := 3
## Games against him before he'll ring you the night he's out of a job: about five seasons as rivals.
const RINGS_AFTER := 6
## His words, by moment: one is picked from the career's seed and the year. {over} is the club that picked
## you and {year} the season you got the job.
const QUOTES := {
	"day_one": ["{over} have picked the wrong coach.", "I was the better coach for that job.", "I really wanted that job, and I won't forget missing out."],
	"job": ["I can't wait to beat the coach that {over} picked ahead of me.", "I want to show {over} that they picked the wrong coach in {year}."],
	"back": ["I never stopped believing I would get another job.", "I learned a lot from losing my last job."],
	"sacked": ["I will be a senior coach again.", "I still want to beat the coach that {over} picked ahead of me."],
	"son": ["{of} got the job I wanted, so I can't wait to beat his son."],
	"assistant": ["{of} got the job I wanted, so I can't wait to beat his old assistant."],
	"later": ["{of} got the job I wanted, and I will never forget it."],
	"yours": ["I am finally the senior coach of {over}.", "I will do a better job than the last coach did."],
}


# ---------------------------------------------------------------------------
# Who he is
# ---------------------------------------------------------------------------

## His record, {} when this career has none.
static func rec(gs) -> Dictionary:
	if not (gs.coach_arcs is Dictionary):
		return {}
	return (gs.coach_arcs as Dictionary).get("nemesis", {})


## The feud is still going.
static func alive(gs) -> bool:
	return str(rec(gs).get("state", "")) in ["on", "hates"]


## `c` is your nemesis.
static func is_him(gs, c: Dictionary) -> bool:
	return not rec(gs).is_empty() and str(rec(gs)["cid"]) == str(c.get("cid", "-"))


## His coach record, {} once he has left the game.
static func him(gs) -> Dictionary:
	return gs.coaches.get(str(rec(gs).get("cid", "")), {})


## The season's start (ClubArcs.season_start): picks him if this career has none yet, catches up with
## anything that moved him since the market, and keeps him off your staff.
static func season_start(gs) -> void:
	if str(gs.my_club) == "":
		return
	if rec(gs).is_empty():
		_choose(gs)
	elif alive(gs):
		sync(gs, int(gs.season_year) - 1)
		_shun(gs)
		_comes_after_heir(gs)


## The career has passed to an heir (Heirs.take), `old` his record and `t` his opinion of the coach
## before. {} when it ends there: he has gone, he made his peace, or he is the heir himself.
static func carry_on(gs, old: Dictionary, t: int, heir: Dictionary, cid: String) -> Dictionary:
	var c: Dictionary = gs.coaches.get(str(old.get("cid", "")), {})
	if not str(old.get("state", "")) in ["on", "hates"] or str(old["cid"]) == cid or c.is_empty() or str(c.get("status", "")) == "retired":
		return {}
	var before: Dictionary = old.get("heir", {})
	var n := old.duplicate(true)
	n.merge({"w": 0, "l": 0, "d": 0, "fw": 0, "fl": 0, "met": 0, "next": {}, "called": false, "state": "on", "log": [],
			"heir": {"rel": str(heir["rel"]) if before.is_empty() else "later", "of": str(heir["of"]) if before.is_empty() else str(before["of"]),
			"cid": str(heir.get("cid", "")) if before.is_empty() else str(before.get("cid", "")), "year": int(heir["year"]), "told": false}}, true)
	var feels := mini(t, (START_OPINION - 50) * Opinion.PER_POINT)
	gs.relations[OldAssistants.key(str(n["cid"]))] = {"t": feels, "log": [{"y": int(heir["year"]), "w": "Off-season", "d": feels,
			"o": feels / Opinion.PER_POINT, "why": "%s chose %s as senior coach ahead of him" % [GameDB.club_name(str(n["over"])), whom(n)]}]}
	return n


## The heir's first season: the news that the old coach's nemesis is after him too.
static func _comes_after_heir(gs) -> void:
	var n := rec(gs)
	var h: Dictionary = n.get("heir", {})
	if h.is_empty() or bool(h["told"]) or not alive(gs):
		return
	h["told"] = true
	var name := str(n["name"])
	var last := Heirs.short(name, str(h["of"]))
	_news(gs, "%s hated %s, and now he is after you" % [name, whom(n)], "%s chose %s as senior coach ahead of %s in %d. %s" % [
			GameDB.club_name(str(n["over"])), whom(n), last, int(n["year"]), _spoken(gs, str(h["rel"])).replace("he said", last + " said")],
			str(him(gs).get("club", "")))


## Who got the job he wanted: "you", or for an heir "your dad" or the old coach's name.
static func whom(n: Dictionary) -> String:
	var h: Dictionary = n.get("heir", {})
	if h.is_empty():
		return "you"
	return "your dad" if str(h["rel"]) == "son" else str(h["of"])


## Whose old job it is after `year`: the coach who has just handed over to you, or yours.
static func _whose(n: Dictionary, year: int) -> String:
	var h: Dictionary = n.get("heir", {})
	return "your" if h.is_empty() or int(h["year"]) != year else CopyRules.possessive(whom(n) if str(h["rel"]) != "later" else "the last coach")


## An invented coach at a rival who was in the game when you got your job: on day one a senior
## assistant, in an older save the one who has got furthest. None yet: next season looks again.
static func _choose(gs) -> void:
	var st: Dictionary = gs.coach_arcs
	var clubs: Array = st["coach"]["clubs"]
	if clubs.is_empty():
		return
	var over := str(clubs[-1]["code"])
	var from := int(clubs[-1]["from"])
	var year := int(gs.season_year)
	var fresh := clubs.size() == 1 and from == year
	var picks := []
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if not _fits(c, from) or str(c["club"]) == str(gs.my_club):
			continue
		CoachMarket.ensure_fields(c, year)
		if CoachMarket.age(c, year) > CoachMarket.RETIRE_FROM - 10:
			continue
		var rank := CoachMarket.level(str(c["job"])) * 1000
		rank += int(CoachMarket._roll(int(gs.career_seed), "nemesis|" + str(cid)) * 1000.0) if fresh else int(Coaches.role_fit(c, "SC"))
		picks.append([rank, str(cid)])
	if picks.is_empty():
		return
	picks.sort_custom(func(a, b): return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and str(a[1]) < str(b[1])))
	var c: Dictionary = gs.coaches[picks[0][1]]
	var sc := str(c["club"]) if str(c["job"]) == "SC" else ""
	if sc == "":
		for k in LIFT:
			c["skills"][k] = maxi(int(c["skills"].get(k, 0)), int(LIFT[k]))
		c["rep"] = maxi(int(c["rep"]), LIFT_REP)
		c["wage"] = ClubMoney.coach_ask(c, str(c["job"]))
	if fresh:
		c["born"] = maxi(int(c["born"]), year - START_AGE)
	var name := GameDB.player_display_name(c)
	st["nemesis"] = {"cid": str(c["cid"]), "name": name, "over": over, "year": from, "sc": sc, "ever": sc != "",
			"w": 0, "l": 0, "d": 0, "fw": 0, "fl": 0, "met": 0, "next": {}, "called": false, "state": "on", "log": []}
	var t := (START_OPINION - 50) * Opinion.PER_POINT
	gs.relations[OldAssistants.key(str(c["cid"]))] = {"t": t, "log": [{"y": from, "w": "Off-season", "d": t,
			"o": START_OPINION - 50, "why": "%s chose you as senior coach ahead of him" % GameDB.club_name(over)}]}
	_shun(gs)
	var club := GameDB.club_name(over)
	var where := "the %s at %s" % [_job(str(c["job"])), GameDB.club_name(str(c["club"]))]
	if fresh:
		_news(gs, "%s chose you as coach ahead of %s" % [club, name], "%s is %s, and he wanted to be the senior coach of %s. %s" % [
				name, where, club, _spoken(gs, "day_one")], str(c["club"]))
	else:
		_news(gs, "%s is still angry that %s chose you as coach" % [name, club],
				"%s wanted the %s job that you got in %d. He is now %s." % [name, club, from, where], str(c["club"]))


## An invented coach in a club job who was coaching by the time you got yours.
static func _fits(c: Dictionary, year: int) -> bool:
	if str(c.get("real_name", "")) != "" or str(c.get("former_player_id", "")) != "" or Coaches.office(c) != "" \
			or str(c.get("status", "")) != "club":
		return false
	var began := 9999
	for s in c.get("stints", []):
		began = mini(began, int(s[2]))
	return began <= year


## He won't join your club. Someone who made his peace with you will.
static func _shun(gs) -> void:
	var c := him(gs)
	if c.is_empty():
		return
	if alive(gs) and str(gs.my_club) != "":
		c["shuns"] = str(gs.my_club)
	else:
		c.erase("shuns")


# ---------------------------------------------------------------------------
# His career, wherever it moves
# ---------------------------------------------------------------------------

## Reads where he is now against where he was, `year` the season just finished, and tells you what
## changed: a senior job, the sack, or the end. Returns the market's plain lines his news replaces.
static func sync(gs, year: int) -> Array:
	if not alive(gs):
		return []
	var n := rec(gs)
	var c := him(gs)
	var name := str(n["name"])
	var was := str(n["sc"])
	if c.is_empty() or str(c.get("status", "")) == "retired":
		n["sc"] = ""
		n["state"] = "gone"
		n["next"] = {}
		_news(gs, "%s has left football" % name, "%s wanted the %s job that %s got in %d. %s" % [name, GameDB.club_name(str(n["over"])),
				whom(n), int(n["year"]), _final_count(n)], "")
		return []
	var now := str(c["club"]) if str(c.get("status", "")) == "club" and str(c.get("job", "")) == "SC" else ""
	if now == was:
		return []
	n["sc"] = now
	if now == "":
		var sacked := int((c.get("sacked_by", {}) as Dictionary).get(was, 0)) == year
		var from := GameDB.club_name(was)
		n["next"] = {}
		# He only rings a coach he has a history with. Before that he goes off to find another job.
		if not bool(n["called"]) and int(n["w"]) + int(n["l"]) + int(n["d"]) >= RINGS_AFTER:
			n["called"] = true
			n["next"] = {"scene": "call", "year": year + 1, "from": from, "sacked": sacked}
			return []
		_news(gs, "%s have %s" % [from, ("sacked %s" if sacked else "decided not to keep %s") % name],
				"%s was their senior coach. %s" % [name, _spoken(gs, "sacked")], was)
		return ["%s have sacked senior coach %s." % [from, name], "%s have not renewed %s's contract." % [from, name]]
	var first := not bool(n["ever"])
	n["ever"] = true
	(n["log"] as Array).append({"y": year + 1, "k": "job", "club": now})
	var club := GameDB.club_name(now)
	var line := "%s is a senior coach again. %s" % [name, _spoken(gs, "back")]
	if first:
		line = "%s missed out on the %s job when %s got it in %d. %s" % [name, GameDB.club_name(str(n["over"])), whom(n), int(n["year"]),
				_spoken(gs, "yours", 0) if now == str(n["over"]) else _spoken(gs, "job")]
	elif str(n["state"]) == "hates":
		line = "%s is still angry that you ignored his phone call when he lost his last job." % name
	_news(gs, "%s have made %s their senior coach" % [club, name], line, now)
	# His first senior job is the one the papers ask you about.
	if first:
		n["next"] = {"scene": "job", "year": year + 1, "from": "", "sacked": false}
	return ["%s have appointed %s as senior coach." % [club, name], "%s have promoted %s to senior coach." % [club, name]]


## The nemesis if he would win the job you are leaving at `from`: he'd take it, and his hiring score
## there beats `theirs` (the coach otherwise in line for it), or with nobody in line every other
## coach's. {} when he wouldn't, or is `theirs` himself.
static func for_your_job(gs, from: String, theirs: Dictionary, year: int) -> Dictionary:
	var c := him(gs)
	if not alive(gs) or c.is_empty() or str(c.get("cid", "")) == str(theirs.get("cid", "")):
		return {}
	var seed := int(gs.career_seed)
	var probe := c.duplicate()
	probe.erase("shuns")
	if not CoachMarket.would_take(probe, from, "SC", year):
		return {}
	var rival := CoachMarket.hire_score(theirs, from, "SC", year, seed) if not theirs.is_empty() \
			else CoachMarket.best_candidate_score(gs.coaches, from, "SC", year, seed, str(c["cid"]))
	return c if CoachMarket.hire_score(c, from, "SC", year, seed) > rival else {}


## He takes the job you left at `from`, and his old club fills his.
static func take_your_job(gs, c: Dictionary, from: String, year: int) -> void:
	var seed := int(gs.career_seed)
	var home := str(c.get("club", "")) if str(c.get("status", "")) == "club" else ""
	var job := str(c.get("job", ""))
	CoachMarket._appoint(c, from, "SC", year, seed)
	if home != "":
		CoachMarket.fill_club_job(gs.coaches, home, job, year, seed, ClubMoney.wage_limit(gs, home, gs.money_year()))


## You have left `from` for `to` ("" for a state league club) after `year`. `theirs`: the senior coach
## who made way for you there. Says so when he has your old job or you have his, and he walks out
## rather than work under you.
static func you_moved(gs, from: String, to: String, theirs: Dictionary, year: int) -> void:
	if not alive(gs):
		return
	var n := rec(gs)
	var c := him(gs)
	var name := str(n["name"])
	var took_his := not theirs.is_empty() and is_him(gs, theirs)
	var has_yours := str(c.get("club", "")) == from and str(c.get("job", "")) == "SC"
	if took_his:
		Opinion.change(gs.relations, OldAssistants.key(str(n["cid"])), TOOK_HIS_JOB * Opinion.PER_POINT,
				"You took his job at %s" % GameDB.club_name(to), year, "Off-season")
		(n["log"] as Array).append({"y": year + 1, "k": "took_his", "club": to})
	if has_yours:
		n["sc"] = from
		n["ever"] = true
		n["next"] = {}
		(n["log"] as Array).append({"y": year, "k": "yours", "club": from})
		var line := _spoken(gs, "yours", 0 if str(n["over"]) == from else 1)
		if took_his:
			line = "%s replaced %s with you, and %s then gave him %s old job. %s" % [GameDB.club_name(to), name, GameDB.club_name(from), _whose(n, year), line]
		elif str(n["over"]) == from:
			line = "%s missed out on the %s job when %s got it in %d. %s" % [name, GameDB.club_name(from), whom(n), int(n["year"]), line]
		else:
			line = "%s is now their senior coach. %s" % [name, line]
		_news(gs, "%s have given %s %s old job" % [GameDB.club_name(from), name, _whose(n, year)], line, from)
	elif took_his:
		n["sc"] = ""
		n["next"] = {}
		_news(gs, "%s let %s go so they could hire you" % [GameDB.club_name(to), name],
				"%s is angry with you for taking his job as senior coach." % name, to)
	elif to != "" and str(c.get("status", "")) == "club" and str(c.get("club", "")) == to:
		var job := str(c["job"])
		CoachMarket._leave_job(c, year)
		if not gs._vacancy_open(job):
			gs.staff_vacancies.append({"job": job, "reason": "%s quit because he doesn't want to work for you." % name})
		_news(gs, "%s has quit his job at %s" % [name, GameDB.club_name(to)], "%s doesn't want to work for you." % name, to)
	_shun(gs)


# ---------------------------------------------------------------------------
# The count
# ---------------------------------------------------------------------------

## A round has been played: your match counts when he coached the other side (GameState's round close).
static func after_round(gs, results: Array) -> void:
	if not alive(gs) or str(gs.my_club) == "" or str(rec(gs)["sc"]) == "":
		return
	var n := rec(gs)
	for r in results:
		if not (r is Dictionary):
			continue
		var home := str(r.get("home", ""))
		var sides := [home, str(r.get("away", ""))]
		if not sides.has(str(gs.my_club)) or not sides.has(str(n["sc"])):
			continue
		var score: Array = r.get("score", [0, 0])
		var diff := int(score[0]) - int(score[1])
		if home != str(gs.my_club):
			diff = -diff
		var k := "w" if diff > 0 else ("l" if diff < 0 else "d")
		n[k] = int(n[k]) + 1
		if r.has("tag"):
			if k != "d":
				n["f" + k] = int(n["f" + k]) + 1
			if str(r["tag"]) == "GF":
				(n["log"] as Array).append({"y": int(gs.season_year), "k": "gf_" + k, "club": str(n["sc"])})


## How the count stands, for the card's cases: first (never met), one_his, one_yours, his, yours, level.
static func stand(n: Dictionary) -> String:
	var w := int(n["w"])
	var l := int(n["l"])
	if w + l + int(n["d"]) == 0:
		return "first"
	if w == l:
		return "level"
	if w + l + int(n["d"]) == 1:
		return "one_yours" if w == 1 else "one_his"
	return "yours" if w > l else "his"


## The leader's wins out of every meeting: "in five of your eight games against each other".
static func count_words(n: Dictionary) -> String:
	var most := maxi(int(n["w"]), int(n["l"]))
	if most == int(n["w"]) + int(n["l"]) + int(n["d"]):
		return {0: "", 1: "in your only game against each other", 2: "in both of your games against each other"}.get(most, "in all %s of your games against each other" % DraftClasses.count_word(most))
	return "in %s of your %s games against each other" % [DraftClasses.count_word(most), DraftClasses.count_word(int(n["w"]) + int(n["l"]) + int(n["d"]))]


## The count as his profile says it.
static func count_line(n: Dictionary) -> String:
	match stand(n):
		"first":
			return "You have never coached against him."
		"level":
			return level_line(n)
		"one_yours", "yours":
			return "You have beaten him %s." % count_words(n)
	return "He has beaten you %s." % count_words(n)


## A level count as a sentence. `over`: his career has finished.
static func level_line(n: Dictionary, over := false) -> String:
	if int(n["w"]) == 0:
		return "Every game you have coached against him was a draw." if not over else "Every game you coached against him was a draw."
	return ("You won %s against him, and he won %s against you." if over
			else "You have won %s against him, and he has won %s against you.") % [_games(int(n["w"])), DraftClasses.count_word(int(n["l"]))]


static func _games(n: int) -> String:
	return "%s game%s" % [DraftClasses.count_word(n), "" if n == 1 else "s"]


## The count once it can't change.
static func _final_count(n: Dictionary) -> String:
	match stand(n):
		"first":
			return "You never coached against him."
		"level":
			return level_line(n, true)
		"one_yours", "yours":
			return "You beat him %s." % count_words(n)
	return "He beat you %s." % count_words(n)


# ---------------------------------------------------------------------------
# The cards
# ---------------------------------------------------------------------------

## Arc "nemesis": the card waiting about him, his first senior job or the night he rings.
static func trigger(gs, season_start: bool) -> Dictionary:
	if season_start or not alive(gs):
		return {}
	var n := rec(gs)
	var next: Dictionary = n["next"]
	if next.is_empty():
		return {}
	n["next"] = {}
	# The moment has passed: a season went by with no week to deal it in.
	if int(next["year"]) != int(gs.season_year) or (str(next["scene"]) == "job") == (str(n["sc"]) == ""):
		return {}
	var mem := facts(gs, str(next["scene"]))
	mem["nem_from"] = str(next["from"])
	mem["nem_sacked"] = bool(next["sacked"])
	return {"mem": mem}


## Arc "nemesis_week": you play his side this week, in a final or once every MEET_EVERY seasons.
static func week_trigger(gs, club: Dictionary, ctx: Dictionary, season_start: bool) -> Dictionary:
	if season_start or not alive(gs) or not _on_now(gs, club):
		return {}
	var n := rec(gs)
	match str(ctx["phase"]):
		"finals":
			return {"mem": facts(gs, "final")}
		"regular":
			if int(n["met"]) == 0 or int(gs.season_year) - int(n["met"]) >= MEET_EVERY:
				n["met"] = int(gs.season_year)
				return {"mem": facts(gs, "week")}
	return {}


## This week's opponent is the side he coaches.
static func _on_now(gs, club: Dictionary) -> bool:
	var sc := str(rec(gs).get("sc", ""))
	return sc != "" and str(club.get("opp", "")) == GameDB.club_name(sc)


## What a card about him may say (CoachArcs.ARC_FACTS). old_id and old_name are the names the
## "old_coach" effect moves an opinion by.
static func facts(gs, scene: String) -> Dictionary:
	var n := rec(gs)
	return {"old_id": str(n["cid"]), "old_name": str(n["name"]),
			"old_said": str((him(gs).get("you_met", {}) as Dictionary).get("said", "")),
			"nem_scene": scene, "nem_club": GameDB.club_name(str(n["sc"])) if str(n["sc"]) != "" else "",
			"nem_over": GameDB.club_name(str(n["over"])), "nem_year": int(n["year"]), "nem_stand": stand(n),
			"nem_count": count_words(n), "nem_level": level_line(n), "nem_final_loss": int(n["fl"]) > 0,
			"nem_from": "", "nem_sacked": false, "nem_who": whom(n), "nem_heir": not (n.get("heir", {}) as Dictionary).is_empty()}


## The facts read afresh each week (ClubArcs._facts): whether his card still fits this week.
static func live(gs, club: Dictionary) -> Dictionary:
	return {"nem_here": alive(gs) and _on_now(gs, club)}


## An arc about him has ended with `ending` (ClubArcs._end).
static func ended(gs, arc: String, ending: String, mem: Dictionary) -> void:
	if arc != ARC or not alive(gs):
		return
	var n := rec(gs)
	if ending == "settled":
		n["state"] = "settled"
		n["next"] = {}
		(n["log"] as Array).append({"y": int(gs.season_year), "k": "settled", "club": ""})
		_shun(gs)
	elif ending == "rang" or (ending == "quiet" and str(mem.get("nem_scene", "")) == "call"):
		n["state"] = "hates"
		if ending == "quiet":
			him(gs)["you_met"] = {"n": 1, "said": "let_ring", "year": int(gs.season_year)}


# ---------------------------------------------------------------------------
# Your coaching story
# ---------------------------------------------------------------------------

## What CoachTale may tell of him, {} until he has been a senior coach.
static func tale(gs) -> Dictionary:
	var n := rec(gs)
	if n.is_empty() or not bool(n["ever"]):
		return {}
	return {"name": str(n["name"]), "over": str(n["over"]), "year": int(n["year"]), "state": str(n["state"]), "log": n["log"],
			"stand": stand(n), "count": count_words(n), "who": whom(n)}


# ---------------------------------------------------------------------------
# Words
# ---------------------------------------------------------------------------

static func _news(gs, headline: String, line: String, club: String) -> void:
	gs.add_news(NEWS_KIND, "%s. %s" % [headline, line], "", {"headline": headline, "standfirst": line, "club": club})


## What he said for the moment, as a sentence, the same every time for the same career and year. `at`: that line itself.
static func _spoken(gs, moment: String, at := -1) -> String:
	var h: Dictionary = rec(gs).get("heir", {})
	var lines: Array = QUOTES[moment]
	if not h.is_empty() and moment == "job":
		lines = QUOTES[str(h["rel"])]
	elif not h.is_empty() and moment == "sacked":
		lines = lines.slice(0, 1)
	var i := at if at >= 0 else int(CoachMarket._roll(int(gs.career_seed), "nemesis|%s|%d" % [moment, int(gs.season_year)]) * lines.size())
	var line := str(lines[i]).format({"of": str(h.get("of", "")), "year": int(rec(gs)["year"]), "over": GameDB.club_name(str(rec(gs)["over"]))})
	line = Coaches.said(line, h)   # only the coach before you is a "he" in what he says
	return "\"%s,\" he said." % line.trim_suffix(".")


## What he thinks of you, in words.
static func feeling(gs) -> String:
	var v := OldAssistants.opinion(gs, him(gs))
	return "He likes you." if v >= OldAssistants.RATES_YOU else ("He doesn't like you." if v <= OldAssistants.HOLDS_IT else "He doesn't mind you.")


static func _job(job: String) -> String:
	return CoachBoard.job_words(job)
