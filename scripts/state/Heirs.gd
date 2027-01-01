class_name Heirs
extends RefCounted
## Playing on as your coach's heir (director, 2026-12-31: "Build it, he retires by 70", to the draft
## of the son, the old assistants and what carries on).
##   the age      your coach is START_AGE in his first season and must finish by RETIRE_BY, the same
##                as every other coach (CoachMarket). He may also retire after any season (plan)
##   the son      SON_YEARS younger. At ASKS_AT he wants a job from you (a card), and from READY_AT
##                he can take over. From the day he is hired, or told to look elsewhere, he is a
##                coach like any other in gs.coaches
##   the end      a career that is over (ClubMoves.career_over, StateJob.over) offers the son and up
##                to MOST_OLD coaches who worked for you (choices). One of them becomes you (take)
##   carries on   the league and every record; the old coach's story, kept in `past`; a share of
##                what each player thought of him; and his nemesis (Nemesis.carry_on)
##   starts fresh the job, the coaching style, the board, the second chance and every arc
## A real person never gets an invented son: his heirs are the coaches who worked for him.
##
## gs.coach_arcs.line: {"born" (your coach's birth year), "n" (coaches before him), "plan" (the season
##   he retires after, 0 for none), "real" (he is a real person), "team" (the under-18s side the son
##   coaches), "son": {"name", "born", "cid" ("" until he is in gs.coaches)}, "told" {news said once},
##   "heir": {"rel" ("son" or "assistant"), "of", "year"} once he took over from someone,
##   "felt": {player id: {"why", "y"}} what the old coach did to him, until the card has asked,
##   "pick": the cid or "son" chosen while he picks a club, "offers": the clubs that want him}
## gs.coach_arcs.past: [{"name", "from", "to", "why", "record" [lines], "story" [chapters]}], oldest first.
## Nothing here reaches a match. A save from before this gets a line as it loads its next season.

const START_AGE := 45
const RETIRE_BY := CoachMarket.RETIRE_BY
const SON_YEARS := 25
const ASKS_AT := 26
const READY_AT := 28
## The most old assistants to choose from, and the oldest one of them can be.
const MOST_OLD := 3
const OLDEST := 60
## A save from before this may have coached for decades: he is never older than this when it starts.
const OLD_SAVE_AGE := 60
## How long before the last season the news first says it is coming.
const WARNS := 3
## The share of what a player thought of the old coach that he feels about the new one.
const SHARE := {"son": 0.5, "assistant": 0.25}
## What a yes or a no does to the son's opinion of you, out of 100, and what a no teaches him.
const HIRED := 10
const TURNED_DOWN := -10
const LEARNS := 4
## The first-day card's sizes, in opinion points: sorry, then the gamble's two ends and its chance.
const SORRY := 5
const SORRY_OTHERS := -2
const JUDGE_YES := 10
const JUDGE_NO := -5
const JUDGE_CHANCE := 50
## Trust at which a player's feelings about the old coach are worth a word on the first day.
const FELT := 20

const TID_JOB := "heir_son_job"
const TID_FIRST := "heir_first_day"

const SON_NAMES := ["Jack", "Lachlan", "Cooper", "Riley", "Tom", "Harry", "Angus", "Josh", "Ben", "Will",
		"Charlie", "Hamish", "Nick", "Luke", "Mitch", "Callum", "Darcy", "Ned"]
## The under-18s side a son starts at, by where his father coaches; Sandringham everywhere else.
const TEAMS := {"ADE": "Norwood", "PTA": "Norwood", "WCE": "Claremont", "FRE": "Claremont", "BRL": "Southport",
		"GCS": "Southport", "SYD": "East Coast Eagles", "GWS": "East Coast Eagles", "TAS": "North Hobart"}
## Jobs a son may be given, the first to be looked at first.
const FIRST_JOBS := ["DEV", "FWD", "DEF", "MID"]


# ---------------------------------------------------------------------------
# Your coach, his age and his son
# ---------------------------------------------------------------------------

static func _st(gs) -> Dictionary:
	return ClubArcs._st(gs)


## A coach has a job, or had one: an AFL club or a state league one.
static func _coaching(gs) -> bool:
	return str(gs.my_club) != "" or StateJob.on(gs) or StateJob.over(gs)


## Your coach's line, made the first time it is asked for.
static func line(gs) -> Dictionary:
	var st := _st(gs)
	var l: Dictionary = st["line"]
	if l.has("born"):
		return l
	var year := int(gs.season_year)
	var first := _first_season(gs, st)
	l["born"] = maxi(first - START_AGE, year - OLD_SAVE_AGE)
	l["n"] = 0
	l["plan"] = 0
	l["real"] = false
	l["told"] = {}
	_new_son(gs, l)
	return l


## The first season he coached: his record's, or the first the honour roll gives him.
static func _first_season(gs, st: Dictionary) -> int:
	var first := int(st["coach"].get("start", 0))
	if first > 0:
		return first
	first = int(gs.season_year)
	for h in gs.honour_roll:
		if str((h as Dictionary).get("my_club", "")) != "":
			first = mini(first, int(h.get("year", first)))
	for h in gs.state_job.get("history", []):
		first = mini(first, int((h as Dictionary).get("year", first)))
	return first


## The son he has, in `l`: none for a real person.
static func _new_son(gs, l: Dictionary) -> void:
	l["son"] = {}
	if bool(l["real"]):
		return
	var you := str(gs.coach_name).strip_edges()
	var rng := _rng(gs, "son|%d" % int(l["n"]))
	var first: String = SON_NAMES[rng.randi_range(0, SON_NAMES.size() - 1)]
	if first == first_of(you):
		first = SON_NAMES[(SON_NAMES.find(first) + 1) % SON_NAMES.size()]
	var last: String = last_of(you)
	if last == "":
		last = GameDB.FICTIONAL_LAST_NAMES[rng.randi_range(0, GameDB.FICTIONAL_LAST_NAMES.size() - 1)]
	l["son"] = {"name": "%s %s" % [first, last], "born": int(l["born"]) + SON_YEARS, "cid": ""}
	l["team"] = str(TEAMS.get(str(gs.my_club), "Sandringham"))


static func _rng(gs, key: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("heirs|%d|%s" % [int(gs.career_seed), key])
	return rng


## "Sam" of "Sam Doyle"; the whole of a one-word name.
static func first_of(name: String) -> String:
	return name.get_slice(" ", 0)


## "Doyle" of "Sam Doyle"; the whole of a one-word name.
static func last_of(name: String) -> String:
	var parts := name.split(" ", false)
	return parts[-1] if parts.size() > 0 else ""


## The name to use once the whole of it has been said: "Hewett", or "Mitch" beside someone he shares it with.
static func short(name: String, beside := "") -> String:
	var rest := name.substr(name.find(" ") + 1) if name.contains(" ") else name
	return first_of(name) if beside != "" and last_of(beside) == last_of(name) else rest


## Your coach's name, for a line about him: a save from before he gave one has none.
static func your_name(gs) -> String:
	var n := str(gs.coach_name).strip_edges()
	return n if n != "" else "the old coach"


## Who your coach was before he was yours, for the words a line uses for him (Coaches.pronouns): {"cid"}, "" for your
## first coach, a son, or a save from before it was kept.
static func your_record(gs) -> Dictionary:
	return {"cid": str(line(gs).get("cid", ""))}


static func age(gs) -> int:
	return int(gs.season_year) - int(line(gs)["born"])


## The last season he can coach: the one before he turns RETIRE_BY.
static func last_season(gs) -> int:
	return int(line(gs)["born"]) + RETIRE_BY - 1


## His son, {} when he has none.
static func son(gs) -> Dictionary:
	return line(gs)["son"]


static func son_age(gs) -> int:
	return int(gs.season_year) - int(son(gs).get("born", gs.season_year))


## The son's record as a coach, {} before he has one.
static func son_coach(gs) -> Dictionary:
	return gs.coaches.get(str(son(gs).get("cid", "")), {})


## The son's opinion of you, 0 to 100.
static func son_opinion(gs) -> int:
	return Opinion.opinion(Opinion.value(gs.relations, _son_key(gs)))


## Where it is kept: with the rest of your staff's while he works for you, with your old assistants' after.
static func _son_key(gs) -> String:
	var c := son_coach(gs)
	var cid := str(son(gs).get("cid", ""))
	var yours := str(c.get("status", "")) == "club" and str(c.get("club", "")) == str(gs.my_club) and str(gs.my_club) != ""
	return (Council.KEY_PREFIX if yours else OldAssistants.KEY_PREFIX) + cid


# ---------------------------------------------------------------------------
# Each season
# ---------------------------------------------------------------------------

## A season starts: the news that there is a son, that the last season is coming and that it is here.
static func season_start(gs) -> void:
	if not _coaching(gs) or over(gs) or (bool(gs.interview_due) and str(gs.coach_name) == ""):
		return
	var l := line(gs)
	var year := int(gs.season_year)
	var last := last_season(gs)
	if year >= last:
		_say(gs, l, "last", "This is your last season as a coach. You turn %d next year, and every coach has to retire by then." % RETIRE_BY)
	elif year >= last - WARNS:
		_say(gs, l, "soon", "You are %d, and every coach has to retire by %d. Your last season will be %d." % [
				age(gs), RETIRE_BY, last])
	var s: Dictionary = l["son"]
	if s.is_empty() or son_age(gs) < START_AGE - SON_YEARS:
		return
	if str(s["cid"]) == "":
		var boy := first_of(str(s["name"]))
		if son_age(gs) >= ASKS_AT and str(gs.my_club) == "":
			# A state league coach has no AFL job to give him: he finds his own.
			_make_coach(gs, LEARNS)
			_say(gs, l, "son", "Your son, %s, is %d and looking for his first job at an AFL club." % [boy, son_age(gs)])
		elif son_age(gs) < ASKS_AT:
			_say(gs, l, "son", "Your son, %s, is %d and has just started coaching. He is in charge of %s under-18s." % [
					boy, son_age(gs), CopyRules.possessive(str(l["team"]))])
		return
	# He never drops out of the game for want of a job (CoachMarket._prune).
	var c := son_coach(gs)
	if c.is_empty():
		_make_coach(gs, LEARNS)
	elif str(c.get("status", "")) != "club":
		c["unemployed_since"] = year


## He has just told the club his name (GameState.finish_interview): the son takes it, and the season's news
## that waited for it is said. An heir had his name already.
static func named(gs) -> void:
	var l := line(gs)
	if int(l["n"]) > 0 or (l["told"] as Dictionary).has("son"):
		return
	_new_son(gs, l)
	season_start(gs)


## A line of news said once in a coach's life.
static func _say(gs, l: Dictionary, key: String, text: String) -> void:
	if (l["told"] as Dictionary).has(key):
		return
	l["told"][key] = int(gs.season_year)
	gs.add_news(ClubArcs.NEWS_KIND, text)


## The week's cards: the son's first job, or the first day of an heir.
static func week(gs) -> void:
	if str(gs.my_club) == "" or gs.season == null or gs.is_sacked():
		return
	var card := first_day_card(gs)
	if card.is_empty():
		card = son_card(gs)
	if not card.is_empty():
		gs.week_events.append(card)


# ---------------------------------------------------------------------------
# The son wants a job (the card)
# ---------------------------------------------------------------------------

## The job he would get: an open one, else the assistant's with the smallest name.
## {"job", "cid" (who holds it, "" when it is open)}.
static func job_for_son(gs) -> Dictionary:
	var staff: Dictionary = gs.club_staff(str(gs.my_club))
	var out := {}
	var least := 999
	for job in FIRST_JOBS:
		var c: Dictionary = staff.get(job, {})
		if c.is_empty():
			return {"job": job, "cid": ""}
		if int(c.get("rep", 0)) < least:
			least = int(c.get("rep", 0))
			out = {"job": job, "cid": str(c.get("cid", ""))}
	return out


## The card, {} when it isn't time.
static func son_card(gs) -> Dictionary:
	var l := line(gs)
	var s: Dictionary = l["son"]
	if s.is_empty() or str(s["cid"]) != "" or son_age(gs) < ASKS_AT or (l["told"] as Dictionary).has("asked"):
		return {}
	var spot := job_for_son(gs)
	if spot.is_empty():
		return {}
	l["told"]["asked"] = int(gs.season_year)
	var jack := first_of(str(s["name"]))
	var club := GameDB.club_name(gs.my_club)
	var job := CoachBoard.job_words(str(spot["job"]))
	var hires := [_told("gain", "other", "", "", "%s becomes %s %s." % [jack, CopyRules.possessive(club), job]),
			_told("gain", "opinion", "+%d" % HIRED, jack, "%s opinion of you rises by %d out of 100." % [CopyRules.possessive(jack), HIRED])]
	if str(spot["cid"]) != "":
		var out := GameDB.player_display_name(gs.coaches[str(spot["cid"])])
		var hurt := absi(int(OldAssistants.ENDED["let_go"][0]))
		hires.append(_told("cost", "other", "", "", "You sack %s to make room." % out))
		hires.append(_told("cost", "opinion", "−%d" % hurt, short(out, str(s["name"])), "%s opinion of you falls by %d out of 100." % [CopyRules.possessive(short(out, str(s["name"]))), hurt]))
	return {"tid": TID_JOB, "player_id": "", "title": "Your son wants to work for you",
		"text": "Your son, %s, is %d and coaches %s under-18s. He wants a job as one of your assistant coaches at %s." % [
				jack, son_age(gs), CopyRules.possessive(str(l["team"])), club],
		"options": [
			{"label": "Give %s a job" % jack, "effects": hires, "result": ""},
			{"label": "Tell %s to find a job at another club" % jack, "effects": [
				_told("gain", "other", "", "", "%s learns more working for other coaches." % jack),
				_told("cost", "opinion", "−%d" % -TURNED_DOWN, jack, "%s opinion of you falls by %d out of 100." % [CopyRules.possessive(jack), -TURNED_DOWN])],
				"result": ""}],
		"unanswered": {"hint": "Say nothing and %s looks for a job at another club." % jack,
			"text": "%s never heard back from you, so he is looking for a job at another club." % jack},
		"spot": spot, "coach_only": true, "facts": {}}


## One line of what an answer does, as the card shows it (StoryEngine op "told"). answered() is what does it.
static func _told(kind: String, what: String, fig: String, when: String, text: String) -> Dictionary:
	return {"op": "told", "kind": kind, "what": what, "fig": fig, "when": when, "text": text}


## His record as a coach, looking for work. `extra` is added to each skill.
static func _make_coach(gs, extra: int) -> Dictionary:
	var l := line(gs)
	var s: Dictionary = l["son"]
	var year := int(gs.season_year)
	var cid := "C_SON_%d" % int(l["n"])
	var rng := _rng(gs, "skills|" + cid)
	var skills := {}
	for k in Coaches.SKILLS:
		var v := CoachPathway.SKILL_CENTRE + (rng.randf() + rng.randf() - 1.0) * CoachPathway.SKILL_SPREAD
		skills[k] = clampi(int(round(v)), CoachPathway.SKILL_FLOOR, CoachPathway.SKILL_CEIL) + extra
	var c := {"cid": cid, "real_name": "", "generic_name": str(s["name"]), "former_player_id": "", "spec": "DEV",
			"skills": skills, "status": "free", "club": "", "job": "", "free_from": 0, "stints": [], "former_sc": false,
			"note": "Coaching %s under-18s" % CopyRules.possessive(str(l["team"])), "origin": "generated", "played": {},
			"born": int(s["born"]), "rep": 30 + rng.randi_range(0, 8), "since": year, "unemployed_since": year,
			"fail_streak": 0, "protect_to": 0, "sacked_by": {}, "moves": []}
	gs.coaches[cid] = c
	s["cid"] = cid
	return c


## You hire him: into the open job, or in place of the man who holds it.
static func _hire(gs, spot: Dictionary) -> String:
	var year := int(gs.season_year)
	var club := str(gs.my_club)
	var c := _make_coach(gs, 0)
	var job := str(spot.get("job", "DEV"))
	var out := ""
	var held: Dictionary = gs.club_staff(club).get(job, {})
	if not held.is_empty():
		var cid := str(held["cid"])
		out = GameDB.player_display_name(held)
		CoachMarket.ensure_fields(held, year)
		CoachMarket.release(gs.coaches, cid, year)
		Council.staff_gone(gs, club, job, out, "sacked")
		OldAssistants.gone(gs, cid, "let_go")
		gs.relations.erase(Council.KEY_PREFIX + cid)
	CoachMarket._appoint(c, club, job, year - 1, int(gs.career_seed))
	gs.staff_vacancies = (gs.staff_vacancies as Array).filter(func(v): return str(v.get("job", "")) != job)
	Opinion.change(gs.relations, _son_key(gs), HIRED * Opinion.PER_POINT, "You gave him his first job at an AFL club", year, "In season")
	var name := first_of(str(son(gs)["name"]))
	gs.add_news(ClubArcs.NEWS_KIND, "Your son, %s, is %s new %s." % [name, CopyRules.possessive(GameDB.club_name(club)), CoachBoard.job_words(job)])
	return "%s is %s new %s.%s" % [name, CopyRules.possessive(GameDB.club_name(club)), CoachBoard.job_words(job),
			" You sacked %s to make room." % out if out != "" else ""]


static func _turn_down(gs) -> String:
	_make_coach(gs, LEARNS)
	Opinion.change(gs.relations, _son_key(gs), TURNED_DOWN * Opinion.PER_POINT, "You wouldn't give him a job", int(gs.season_year), "In season")
	line(gs)["told"]["no"] = int(gs.season_year)
	return "%s will look for a job at another club. He wanted to work for his dad." % first_of(str(son(gs)["name"]))


# ---------------------------------------------------------------------------
# The heir's first day (the card)
# ---------------------------------------------------------------------------

## The player at your club with the most against the coach you took over from.
static func _sorest(gs) -> Dictionary:
	var felt: Dictionary = line(gs).get("felt", {})
	var best := {}
	var worst := 0
	for p in gs.my_list:
		var f: Dictionary = felt.get(str(p["id"]), {})
		if not f.is_empty() and int(f["t"]) < worst:
			worst = int(f["t"])
			best = p
	return best if worst <= -FELT else {}


## The player there who liked him most.
static func _fondest(gs) -> Dictionary:
	var felt: Dictionary = line(gs).get("felt", {})
	var best := {}
	var most := 0
	for p in gs.my_list:
		var f: Dictionary = felt.get(str(p["id"]), {})
		if not f.is_empty() and int(f["t"]) > most:
			most = int(f["t"])
			best = p
	return best if most >= FELT else {}


## What he says the old coach did, from the record's own words: "promised me a game in 2034 and I never got one".
static func grievance(why: String, year: int) -> String:
	if why.begins_with("You promised him ") or why.begins_with("You broke your word"):
		return "made me a promise in %d, and he never kept it" % year
	if why.begins_with("You took the armband off him"):
		return "took the captaincy off me in %d" % year
	if why.begins_with("You passed him over for the captaincy"):
		return "picked someone else as captain in %d, when I wanted the job" % year
	for open in ["You left him out of the final", "You left him out of a final", "You ruled him out of a final", "You didn't risk him in the Grand Final"]:
		if why.begins_with(open):
			return "left me out of a final in %d" % year
	return ""


static func first_day_card(gs) -> Dictionary:
	var l := line(gs)
	var h: Dictionary = l.get("heir", {})
	if h.is_empty() or (l["told"] as Dictionary).has("first_day") or int(gs.season_year) != int(h["year"]) + 1:
		return {}
	l["told"]["first_day"] = int(gs.season_year)
	var is_son := str(h["rel"]) == "son"
	var old := "your dad" if is_son else str(h["of"])
	var start := _cap(old)
	# A second mention: "your dad" again, or the old coach's surname.
	var again := old if is_son else short(old)
	var club := GameDB.club_name(gs.my_club)
	var fond := _fondest(gs)
	if not fond.is_empty():
		var who := GameDB.player_display_name(fond)
		gs.add_news(ClubArcs.NEWS_KIND, "%s was waiting for you on your first day as %s coach. \"%s was the best coach I ever had,\" he said." % [
				who, CopyRules.possessive(club), start])
	var p := _sorest(gs)
	if p.is_empty():
		return {}
	var name := GameDB.player_display_name(p)
	var hewett := short(name)
	var f: Dictionary = l["felt"][str(p["id"])]
	var did := Coaches.said(grievance(str(f["why"]), int(f["y"])), h)
	var him: String = Coaches.pronouns(h)["him"]
	var says := "\"%s %s,\" he says. \"I hope you're not like %s.\"" % [start, did, him] if did != "" \
			else "\"%s and I never got on,\" he says. \"I hope you're not like %s.\"" % [start, him]
	return {"tid": TID_FIRST, "player_id": str(p["id"]), "title": "%s remembers %s" % [name, old],
		"text": "%s stops you in the car park on your first day as %s coach. %s" % [name, CopyRules.possessive(club), says],
		"options": [
			{"label": "Say sorry for what %s did" % again, "effects": [
				_told("gain", "opinion", "+%d" % SORRY, hewett, "%s opinion of you rises by %d out of 100." % [CopyRules.possessive(hewett), SORRY]),
				_told("cost", "opinion", "−%d" % -SORRY_OTHERS, "Players who liked %s" % again, "The players who liked %s think a little less of you. Their opinion of you falls by %d out of 100." % [
						again, -SORRY_OTHERS])], "result": ""},
			{"label": "Tell %s to judge you on what you do" % hewett, "effects": [
				_told("gain", "opinion", "+%d" % JUDGE_YES, "%d%% chance" % JUDGE_CHANCE, "There is a %d%% chance that %s respects that and his opinion of you rises by %d out of 100." % [
						JUDGE_CHANCE, hewett, JUDGE_YES]),
				_told("cost", "opinion", "−%d" % -JUDGE_NO, "%d%% chance" % (100 - JUDGE_CHANCE), "There is a %d%% chance that %s walks off and his opinion of you falls by %d out of 100." % [
						100 - JUDGE_CHANCE, hewett, -JUDGE_NO])], "result": ""}],
		"unanswered": {"hint": "Say nothing and %s keeps his doubts about you." % hewett, "text": "You had nothing to say to %s." % name},
		"coach_only": true, "facts": {}}


## A card of these answered (GameState.resolve_card), or left (choice -1). Returns what happened, "" for any other card.
static func answered(gs, c: Dictionary, choice: int) -> String:
	match str(c.get("tid", "")):
		TID_JOB:
			if str(son(gs).get("cid", "x")) != "":
				return ""
			return _hire(gs, c.get("spot", {})) if choice == 0 else _turn_down(gs)
		TID_FIRST:
			var p: Dictionary = gs.list_player(str(c.get("player_id", "")))
			if p.is_empty() or choice < 0:
				return ""
			return _first_day_answer(gs, p, choice)
	return ""


static func _first_day_answer(gs, p: Dictionary, choice: int) -> String:
	var name := GameDB.player_display_name(p)
	var key := Opinion.player_key(str(p["id"]))
	var year := int(gs.season_year)
	var h: Dictionary = line(gs)["heir"]
	var old := "your dad" if str(h["rel"]) == "son" else str(h["of"])
	if choice == 0:
		Opinion.change(gs.relations, key, SORRY * Opinion.PER_POINT, "You said sorry for how %s treated him" % old, year, "Pre-season")
		for q in gs.my_list:
			var f: Dictionary = line(gs)["felt"].get(str(q["id"]), {})
			if not f.is_empty() and int(f["t"]) > 0:
				Opinion.change(gs.relations, Opinion.player_key(str(q["id"])), SORRY_OTHERS * Opinion.PER_POINT,
						"You said sorry to %s for how %s treated him" % [name, old], year, "Pre-season")
		return "%s shook your hand. The players who liked %s have heard about it." % [name, old if str(h["rel"]) == "son" else short(old)]
	if _rng(gs, "judge|%d|%s" % [year, str(p["id"])]).randi_range(0, 99) < JUDGE_CHANCE:
		Opinion.change(gs.relations, key, JUDGE_YES * Opinion.PER_POINT, "You asked him to judge you on what you do", year, "Pre-season")
		return "%s liked that answer. He will give you a fair go." % name
	Opinion.change(gs.relations, key, JUDGE_NO * Opinion.PER_POINT, "You brushed off his complaint about %s" % old, year, "Pre-season")
	return "%s walked off without a word." % name


# ---------------------------------------------------------------------------
# Retiring
# ---------------------------------------------------------------------------

## The season a retirement decided now would follow: this one, or the next once this one is over.
static func retire_year(gs) -> int:
	var done: bool = gs.season != null and (gs.season.is_season_over() or gs.offseason_open())
	return int(gs.season_year) + (1 if done else 0)


## He has said he retires, and after which season (0: he hasn't).
static func plan(gs) -> int:
	return int(line(gs).get("plan", 0))


static func set_plan(gs, on: bool) -> void:
	line(gs)["plan"] = retire_year(gs) if on else 0


## Your age and who could carry on, for the page where you retire.
static func future_line(gs) -> String:
	var out := "You are %d." % age(gs)
	if retire_year(gs) >= last_season(gs):
		out = "You are %d and every coach has to retire by %d, so %d is your last season." % [age(gs), RETIRE_BY, last_season(gs)]
	var s := son(gs)
	var boy := first_of(str(s.get("name", "")))
	if not s.is_empty() and son_age(gs) >= READY_AT:
		return out + " After you retire, you can carry on as your son, %s, who is %d, or as a coach who worked for you." % [boy, son_age(gs)]
	out += " After you retire, you can carry on as a coach who worked for you."
	if s.is_empty() or son_age(gs) < 20:
		return out
	return out + " Your son, %s, is %d, which is too young to take over from you yet." % [boy, son_age(gs)]


## This season is his last, by his own word or his age.
static func finishing(gs) -> bool:
	var year := int(gs.season_year)
	return plan(gs) == year or year >= last_season(gs)


## The AFL season has closed and he is finished (ClubMoves.season_close): every arc ends, and the page
## a career ends on follows. Sacked in the same close, the sack is what ended it.
static func retire_afl(gs) -> void:
	var st := _st(gs)
	var year := int(gs.season_year)
	var sacked := bool(gs.board.get("sacked", false))
	ClubMoves._assistant_leaves(gs, st)
	ClubMoves._close_for_move(gs, st)
	st["sack"] = {"from": str(gs.my_club), "year": year, "heir": "", "why": "sacked" if sacked else "retired"}
	if sacked:
		st["coach"]["sackings"] = int(st["coach"]["sackings"]) + 1
	ClubMoves.retire_coach(gs)


# ---------------------------------------------------------------------------
# Who can take over
# ---------------------------------------------------------------------------

## The career is over: nothing more to coach as this man, or only a state league job he can leave for the
## next coach instead (LastClimb).
static func over(gs) -> bool:
	return StateJob.over(gs) or LastClimb.choosing(gs) or (str(gs.my_club) != "" and ClubMoves.career_over(gs))


## The career is over and someone can carry it on: the off-season waits while he chooses.
static func choosing(gs) -> bool:
	return over(gs) and not choices(gs).is_empty()


## The people you can carry on as, the son first: [{"id" ("son" or a cid), "name", "age", "rel", "job", "why", "club"
## (the club he coaches already, "" when he needs one)}].
static func choices(gs) -> Array:
	var out := []
	if gs.season == null or not _coaching(gs):
		return out
	var s := son(gs)
	if not s.is_empty() and son_age(gs) >= READY_AT:
		out.append(_choice(gs, son_coach(gs), "son"))
	var old := []
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if _could(gs, c):
			old.append([_weight(gs, c), str(cid)])
	old.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for row in old.slice(0, MOST_OLD):
		out.append(_choice(gs, gs.coaches[row[1]], "assistant"))
	return out


## `c` worked for you, still coaches and has years left in him.
static func _could(gs, c: Dictionary) -> bool:
	var cid := str(c.get("cid", ""))
	if cid == str(son(gs).get("cid", "")) or Coaches.office(c) != "" or not ["club", "free", "away"].has(str(c.get("status", ""))):
		return false
	if CoachMarket.age(c, int(gs.season_year) + 1) > OLDEST:
		return false
	if str(c.get("job", "")) == "SC" and not gs.season.lists.has(str(c.get("club", ""))):
		return false
	return _with_you_now(gs, c) or not OldAssistants.spell(gs, c).is_empty()


static func _with_you_now(gs, c: Dictionary) -> bool:
	return str(gs.my_club) != "" and str(c.get("status", "")) == "club" and str(c.get("club", "")) == str(gs.my_club)


## What he thinks of you, 0 to 100.
static func _feels(gs, c: Dictionary) -> int:
	if _with_you_now(gs, c):
		return Opinion.opinion(Opinion.value(gs.relations, Council.KEY_PREFIX + str(c["cid"])))
	return OldAssistants.opinion(gs, c)


## The best stories first: a senior coach now, a big name, or someone with strong feelings about you.
static func _weight(gs, c: Dictionary) -> int:
	return int(c.get("rep", 0)) + 2 * absi(_feels(gs, c) - 50) + (30 if str(c.get("job", "")) == "SC" else 0)


static func _choice(gs, c: Dictionary, rel: String) -> Dictionary:
	var name := str(son(gs)["name"]) if rel == "son" else GameDB.player_display_name(c)
	var senior: bool = str(c.get("status", "")) == "club" and str(c.get("job", "")) == "SC" and gs.season.lists.has(str(c.get("club", "")))
	return {"id": "son" if rel == "son" else str(c["cid"]), "name": name,
			"age": son_age(gs) if rel == "son" else CoachMarket.age(c, int(gs.season_year)), "rel": rel,
			"job": _job_line(gs, c), "why": _son_line(gs) if rel == "son" else _old_line(gs, c),
			"club": str(c["club"]) if senior else ""}


## What he does now: "Geelong's senior coach", "Not at an AFL club".
static func _job_line(_gs, c: Dictionary) -> String:
	if str(c.get("status", "")) == "club":
		return "%s %s" % [CopyRules.possessive(GameDB.club_name(str(c["club"]))), CoachBoard.job_words(str(c["job"]))]
	return "Not at an AFL club"


static func _son_line(gs) -> String:
	var open := "%s is %s son" % [first_of(str(son(gs)["name"])), CopyRules.possessive(your_name(gs))]
	var v := son_opinion(gs)
	if v >= OldAssistants.RATES_YOU:
		return open + ", and he still looks up to his dad."
	if v > OldAssistants.HOLDS_IT:
		return open + ", and he wants to prove that he can coach too."
	if str(OldAssistants.spell(gs, son_coach(gs)).get("how", "")) == "let_go":
		return open + ", and he has never forgiven his dad for sacking him."
	if (line(gs)["told"] as Dictionary).has("no"):
		return open + ", and he has never forgiven his dad for not giving him a job."
	return open + ", but he and his dad don't get on."


## How his time with you went. The card's heading has his whole name.
static func _old_line(gs, c: Dictionary) -> String:
	var you := your_name(gs)
	var full := GameDB.player_display_name(c)
	var name := short(full, you)
	var doyle := short(you, full) if you != "the old coach" else you
	var v := _feels(gs, c)
	var tail := ""
	if v <= OldAssistants.HOLDS_IT:
		tail = " The two of them don't get on."
	elif v >= OldAssistants.RATES_YOU:
		tail = " %s still speaks well of %s." % [Coaches.said("He", c), doyle]
	if _with_you_now(gs, c):
		return "%s was %s assistant at %s right to the end.%s" % [name, CopyRules.possessive(you), GameDB.club_name(gs.my_club), tail]
	var sp := OldAssistants.spell(gs, c)
	var club := GameDB.club_name(str(sp["club"]))
	var y := int(sp["year"])
	var under := "%s was %s assistant at %s until %d" % [name, CopyRules.possessive(you), club, y]
	match str(sp["how"]):
		"let_go":
			if v <= OldAssistants.HOLDS_IT:
				return "%s was sacked by %s at %s in %d and has never forgiven %s." % [name, you, club, y, Coaches.pronouns(your_record(gs))["him"]]
			return "%s was sacked by %s at %s in %d.%s" % [name, you, club, y, tail]
		"unpaid":
			return "%s, when the club ran out of money to pay %s.%s" % [under, name, tail]
		"walked":
			return "%s walked out on %s at %s in %d.%s" % [name, you, club, y, tail]
		"backed":
			return "%s, when %s helped %s get a bigger job.%s" % [under, doyle, Coaches.pronouns(c)["him"], tail]
		"took_job":
			return "%s replaced %s as %s coach in %d.%s" % [name, you, CopyRules.possessive(club), y, tail]
		"you_sacked":
			return "%s, when %s was sacked.%s" % [under, doyle, tail]
	return under + "." + tail


static func _cap(s: String) -> String:
	return s.substr(0, 1).to_upper() + s.substr(1)


# ---------------------------------------------------------------------------
# Where he will coach
# ---------------------------------------------------------------------------

## You carry on as `id`. One who coaches a club already takes it straight away (true: the career has moved on);
## the others wait on a choice of clubs (offers).
static func pick(gs, id: String) -> bool:
	for c in choices(gs):
		if str(c["id"]) != id:
			continue
		if str(c["club"]) != "":
			return take(gs, id, str(c["club"]))
		var l := line(gs)
		l["pick"] = id
		l["offers"] = _offers(gs, c)
	return false


## What he is called under a heading that has his whole name: the son's first name, anyone else's surname.
static func called(gs, who: Dictionary) -> String:
	return first_of(str(who["name"])) if str(who["rel"]) == "son" else short(str(who["name"]), your_name(gs))


static func unpick(gs) -> void:
	line(gs).erase("pick")
	line(gs).erase("offers")


## The one chosen, while he has a club to choose: {} otherwise.
static func picked(gs) -> Dictionary:
	var id := str(line(gs).get("pick", ""))
	for c in choices(gs):
		if str(c["id"]) == id:
			return c
	return {}


static func offers(gs) -> Array:
	return line(gs).get("offers", [])


## The clubs that want him: the old coach's own when he left it by choice or age, then the ones any coach
## out of a job is offered (ClubMoves._jobs_after_sack). In a state league, clubs of that league.
static func _offers(gs, who: Dictionary) -> Array:
	if str(gs.my_club) == "":
		return StateJob._low_jobs(gs, str(gs.state_job.get("league", "")), ClubMoves.OFFERS, "heirjob|%d" % int(gs.season_year))
	var st := _st(gs)
	var out := []
	var code := str(gs.my_club)
	if str((st["sack"] as Dictionary).get("why", "sacked")) == "retired":
		var table: Array = gs.season.ladder_sorted()
		var place := 0
		for i in table.size():
			if str(table[i]["code"]) == code:
				place = i + 1
		var rank := int(gs.club_expect.get(code, ClubLife.default_rank(table.size())))
		out.append({"code": code, "name": GameDB.club_name(code), "finish": place, "clubs": table.size(),
				"list": ClubMoves._list_line(gs.team_outlook(code)),
				"goal": str(ClubLife.board_goal(rank, place, table.size()).get("text", "")),
				"why_open": _cap("%s has retired, and %s board wants %s to replace him." % [
						your_name(gs), CopyRules.possessive(GameDB.club_name(code)), called(gs, who)])})
	# A club yet to play is a career of its own to start: an heir takes one with a list.
	for o in ClubMoves._jobs_after_sack(gs, st):
		if int(o.get("joins", 0)) == 0 and out.size() < ClubMoves.OFFERS:
			out.append(o)
	return out


# ---------------------------------------------------------------------------
# He takes over
# ---------------------------------------------------------------------------

## `id` becomes you, at the club `to`. The old coach's story is put away, and what he left behind comes along.
static func take(gs, id: String, to: String) -> bool:
	var who := {}
	for c in choices(gs):
		if str(c["id"]) == id:
			who = c
	if who.is_empty():
		return false
	var state: bool = str(gs.my_club) == "" and not gs.season.lists.has(to)
	var year := int(gs.season_year)
	var from := str(gs.my_club)
	# A save whose career ended before there were heirs: its off-season is already open at the old club,
	# whose own staff see it out.
	var opened: bool = int(gs.offseason_year) == year
	if opened and from != "" and from != to:
		gs.offseason_by_staff()
	var senior := str(who["club"]) == to
	_hand_over(gs, who)
	var c := _leave_coaches(gs, who, from, to)
	if state:
		_start_state(gs, to)
	else:
		_start_afl(gs, from, to, senior)
	var old := str(line(gs)["heir"]["of"])
	gs.add_news(ClubArcs.NEWS_KIND, "%s is the new senior coach of %s. %s" % [str(who["name"]), GameDB.club_name(to),
			"He is the son of %s." % old if str(who["rel"]) == "son" else "%s used to be %s assistant." % [Coaches.said("He", {"cid": id}), CopyRules.possessive(old)]])
	line(gs)["real"] = str(c.get("real_name", "")) != ""
	_new_son(gs, line(gs))
	if state:
		gs.open_offseason(true)
	else:
		gs.my_list = gs.season.lists.get(to, [])
		gs.open_offseason()
	Sons.nominate(gs, gs.draftee_pool)
	gs.mark_dirty()
	return true


## The old coach's career goes into `past` and the new one's starts empty.
static func _hand_over(gs, who: Dictionary) -> void:
	var st := _st(gs)
	var l := line(gs)
	var year := int(gs.season_year)
	var old := your_name(gs)
	var old_cid := str(your_record(gs)["cid"])
	var r := ClubMoves.record(gs)
	var spells: Array = r["clubs"]
	var record: Array = Array(ClubMoves.record_lines(gs)) if not spells.is_empty() else []
	for h in gs.state_job.get("history", []):
		record.append("%d: %s finished %s in the %s." % [int(h["year"]), GameDB.club_name(str(h["club"])), gs.ordinal(int(h["position"])), str(h["league"])])
	(st["past"] as Array).append({"name": old, "cid": old_cid, "from": _first_season(gs, st), "to": year,
			"why": "retired" if ClubMoves.retired(gs) or int(gs.state_job.get("retired", 0)) > 0 else "sacked",
			"record": record,
			"story": _story_of(CoachTale.tell(CoachTale.context()), old, your_record(gs))})
	var rel := str(who["rel"])
	var cid := str(son(gs).get("cid", "")) if rel == "son" else str(who["id"])
	var foe: Dictionary = st["nemesis"]
	var foe_feels := Opinion.base(gs.relations, OldAssistants.key(str(foe.get("cid", ""))))
	var felt := _pass_on(gs, rel, old)
	_not_you(gs, "was_you_%d" % int(l["n"]), cid)
	ClubEras.new_you(gs, "was_you_%d" % int(l["n"]), old, cid)
	for e in gs.coach_of_year:
		if bool((e as Dictionary).get("you", false)):
			e["you"] = false
	var born := year - int(who["age"])
	st["line"] = {"born": born, "n": int(l["n"]) + 1, "plan": 0, "real": false, "told": {}, "son": {}, "cid": cid,
			"heir": {"rel": rel, "of": old, "cid": old_cid, "year": year}, "felt": felt}
	var fresh := CoachArcs.new_state()
	fresh["coach"]["start"] = year + 1
	fresh["coach"]["seen"] = year
	for k in fresh:
		if not ["line", "past", "people"].has(k):
			st[k] = fresh[k]
	st["nemesis"] = Nemesis.carry_on(gs, foe, foe_feels, st["line"]["heir"], cid)
	gs.milestone_log["coach"] = Milestones.empty()["coach"]
	for k in (gs.milestone_log["seen"] as Dictionary).keys():
		if str(k).begins_with("coach|"):
			gs.milestone_log["seen"].erase(k)
	gs.coach_name = str(who["name"])
	PhoneTexts.new_phone(gs)
	gs.coach_arch = {}
	CoachEffects.my_arch = {}
	for k in (gs.media_memory as Dictionary).keys():
		if str(k).begins_with("said|") or str(k) == "board_lift":
			gs.media_memory.erase(k)


## The old coach's chapters, told about him instead of to him.
static func _story_of(chapters: Array, name: String, c := {}) -> Array:
	var out := []
	for ch in chapters:
		out.append({"title": str(ch["title"]), "club": str(ch["club"]), "from": int(ch["from"]), "to": int(ch["to"]),
				"text": about(str(ch["text"]), name, c)})
	return out


## "You finished 12th, and they sacked you." as "Sam finished 12th, and they sacked him."
static func about(text: String, name: String, c := {}) -> String:
	var who := first_of(name) if name != "the old coach" else "the coach"
	var out := text
	for v in ["gave", "sacked", "handed", "got", "put", "without"]:
		out = out.replace("%s you your" % v, "%s %s your" % [v, Coaches.whom(c, name)])
		out = out.replace("%s you" % v, "%s %s" % [v, Coaches.pronouns(c)["him"]])
	out = out.replace("became your", "became %s" % CopyRules.possessive(who))
	var re := RegEx.new()
	re.compile("\\byour ((?:only |\\w+ )?games? against each other)")
	out = re.sub(out, "their $1", true)
	re.compile("\\byou were\\b")
	out = re.sub(out, who + " was", true)
	re.compile("\\bYou were\\b")
	out = re.sub(out, _cap(who) + " was", true)
	re.compile("\\byour\\b")
	out = re.sub(out, Coaches.pronouns(c)["his"], true)
	re.compile("\\byou\\b")
	out = re.sub(out, who, true)
	re.compile("\\bYou\\b")
	return re.sub(out, _cap(who), true)


## Every player's opinion of the old coach becomes a share of one about the new coach, with one reason.
## Returns what the first day needs: {player id: {"t", "why", "y"}} of those with strong feelings.
static func _pass_on(gs, rel: String, old: String) -> Dictionary:
	var felt := {}
	var year := int(gs.season_year)
	var share := float(SHARE[rel])
	var who := "your dad" if rel == "son" else "%s, your old boss" % old
	for key in (gs.relations as Dictionary).keys():
		var k := str(key)
		if k.begins_with(OldAssistants.KEY_PREFIX) and OldPlayers.pass_on(gs, k.trim_prefix(OldAssistants.KEY_PREFIX), share, who):
			continue
		if k.begins_with(Council.KEY_PREFIX) or k.begins_with(OldAssistants.KEY_PREFIX):
			gs.relations.erase(key)
			continue
		if not k.begins_with("p:"):
			continue
		var e: Dictionary = gs.relations[key]
		var t := clampi(int(e.get("t", 0)) + _good_years(e), -100, 100)
		if absi(t) >= FELT:
			felt[k.trim_prefix("p:")] = _worst(e, t)
		var now := int(float(t) * share)
		now -= now % Opinion.PER_POINT
		e["t"] = now
		e["log"] = []
		if now != 0:
			e["log"] = [{"y": year, "w": "Off-season", "d": now, "o": now / Opinion.PER_POINT,
					"why": "He %s %s" % ["liked" if now > 0 else "didn't get on with", who]}]
	return felt


## What the seasons and flags he had with the old coach add to it (GoodYears): they end with that coach.
static func _good_years(e: Dictionary) -> int:
	var v := 0.0
	for m in e.get("mods", []):
		if [GoodYears.SEASONS, GoodYears.FLAGS].has(str(m.get("k", ""))) and str(m.get("src", "")) == GoodYears.YOU:
			v += float(m.get("v", 0.0))
	return roundi(v * Opinion.PER_POINT)


## What the old coach did stops being what you did: his name goes on the record of who left (Departures)
## and who changed (TemperTurns), the marks he left on his players go with him,
## the player managers forget him, and no son of a man he coached has his mind made up about you (Sons).
## What the heir did as a senior coach himself (`cid`) is what you did from now on.
static func _not_you(gs, old: String, cid: String) -> void:
	var now := {Departures.YOU: old}
	if cid != "":
		now[cid] = Departures.YOU
	for id in gs.career_facts:
		for r in gs.career_facts[id]:
			if not [Departures.KIND, TemperTurns.KIND].has(str(r[CareerFacts.K])) or (r as Array).size() <= CareerFacts.MORE:
				continue
			var more: Dictionary = r[CareerFacts.MORE]
			if more.get("view") is Dictionary:
				(more["view"] as Dictionary).erase("you")
			for k in ["coach", "buyer"]:
				if now.has(str(more.get(k, ""))):
					more[k] = now[str(more[k])]
	for key in gs.relations:
		var e: Dictionary = gs.relations[key]
		if str(key).begins_with("p:") and e.get("mods") is Array:
			e["mods"] = (e["mods"] as Array).filter(func(m): return str(m.get("src", "")) != Departures.YOU)
			for m in e["mods"]:
				if cid != "" and str(m.get("src", "")) == cid:
					m["src"] = Departures.YOU
	# What each club thinks of the trades is about the coach who made them (ClubTies).
	for club in gs.club_ties.get("of", {}):
		var of: Dictionary = gs.club_ties["of"][club]
		of.erase(ClubTies.YOU)
		if cid != "" and of.has(cid):
			of[ClubTies.YOU] = of[cid]
			of.erase(cid)
	for mid in PlayerManagers.ALL:
		var yours := PlayerManagers.key(str(mid), Departures.YOU)
		var his := PlayerManagers.key(str(mid), cid)
		gs.relations.erase(yours)
		if cid != "" and gs.relations.has(his):
			gs.relations[yours] = gs.relations[his]
			gs.relations.erase(his)
	# What was said to each of them was said by him, and his nemesis is told apart below (Nemesis.carry_on).
	for c in gs.coaches.values():
		c.erase("shuns")
		c.erase("you_met")
	OldPlayers.new_you(gs, cid)
	for p in gs.draftee_pool + GameDB.draftees + GameDB.late_draftees:
		if p.get("son") is Dictionary:
			gs.relations.erase(Opinion.player_key(str(p["id"])))
			p.erase("son")
	for group in gs.season.lists.values() + gs.league_lists.values() + [gs.free_agents]:
		for p in group:
			p.erase("son")
			# A change in him that you haven't heard about was the old coach's doing (TemperTurns).
			p.erase(TemperTurns.CARD)
			p.erase(TemperTurns.TRY)
			# Nor did you take him ahead of anyone (PassedOn).
			p.erase(PassedOn.KEY)


## His strongest feeling's own reason: the biggest mark against the old coach that says what he did.
static func _worst(e: Dictionary, t: int) -> Dictionary:
	var out := {"t": t, "why": "", "y": 0}
	var least := 0
	for r in e.get("log", []):
		if int(r.get("d", 0)) < least and grievance(str(r.get("why", "")), 1) != "":
			least = int(r["d"])
			out["why"] = str(r["why"])
			out["y"] = int(r.get("y", 0))
	return out


## He is you now, so he leaves the coaches; the job he had is filled. Returns his old record.
static func _leave_coaches(gs, who: Dictionary, from: String, to: String) -> Dictionary:
	var cid := str(who["id"])
	if cid == "son":
		cid = "C_SON_%d" % (int(line(gs)["n"]) - 1)
	var c: Dictionary = gs.coaches.get(cid, {})
	gs.coaches.erase(cid)
	var club := str(c.get("club", ""))
	var job := str(c.get("job", ""))
	if str(c.get("status", "")) == "club" and club != to and club != from and job != "SC":
		_fill(gs, club, job)
	return c


static func _fill(gs, club: String, job: String) -> void:
	CoachMarket.fill_club_job(gs.coaches, club, job, int(gs.season_year), int(gs.career_seed), ClubMoney.wage_limit(gs, club, gs.money_year()))


## His first AFL club, as ClubMoves.apply_move makes a move: its coach makes way, and the board, the
## office and the honour board are its own.
static func _start_afl(gs, from: String, to: String, senior: bool) -> void:
	var st := _st(gs)
	var year := int(gs.season_year)
	var theirs := {}
	if from != to:
		theirs = ClubMoves._senior_coach(gs, to)
		var foe := Nemesis.for_your_job(gs, from, theirs, year) if from != "" else {}
		if not foe.is_empty():
			if not theirs.is_empty():
				CoachMarket._leave_job(theirs, year)
			Nemesis.take_your_job(gs, foe, from, year)
		if from != "":
			if foe.is_empty() and not theirs.is_empty():
				CoachMarket._appoint(theirs, from, "SC", year, int(gs.career_seed))
			for job in CoachMarket._open_jobs(gs.coaches, from):
				_fill(gs, from, str(job))
		elif not theirs.is_empty():
			CoachMarket._leave_job(theirs, year)
		HonourBoard.change_club(gs, from, to)
	# What the club's players carry against whoever coached them last is not about him, unless he was the one.
	if not senior:
		for p in gs.season.lists.get(to, []):
			var e: Dictionary = gs.relations.get(Opinion.player_key(str(p["id"])), {})
			e.erase("mods")
	gs.coach_standing = (gs.club_standing.get(to, {}) as Dictionary).duplicate(true) if senior and gs.club_standing is Dictionary else {}
	st["coach"]["club"] = to
	(st["coach"]["clubs"] as Array).append({"code": to, "name": GameDB.club_name(to), "from": year + 1, "to": 0, "why": "heir"})
	st["coach"]["moved"] = {"year": year, "why": "heir", "from": from, "to": to}
	st["people"].erase("chairman")
	gs.my_club = to
	var him := Presidents.of(gs, to)
	him["misses"] = 0
	him["got"] = []
	gs.board = {"confidence": ClubLife.START_CONFIDENCE, "warned": false, "sacked": false, "history": []}
	gs.staff_vacancies = []
	for job in CoachMarket._open_jobs(gs.coaches, to):
		if str(job) != "SC":
			gs.staff_vacancies.append({"job": str(job), "reason": "We need a new %s." % CoachBoard.job_words(str(job)).to_lower()})
	gs.coach_approaches = []
	gs.trade_requests = {}
	gs.week_events = []
	gs.state_job = {}
	gs.interview_due = true
	# A group that gave up on the coach before him has its new coach (Raids).
	(gs.raids.get("groups", {}) as Dictionary).erase(to)
	Nemesis.you_moved(gs, from, to, theirs, year)


## His first state league club (StateJob.take_offer's own fresh start).
static func _start_state(gs, to: String) -> void:
	var id := str(GameDB.state_clubs.get(to, {}).get("league", ""))
	gs.state_job = StateJob._fresh(to, id, int(gs.season_year) + 1, 1)
	gs.coach_standing = {}


# ---------------------------------------------------------------------------
# The coaches before
# ---------------------------------------------------------------------------

## The coaches you were before this one, the latest first.
static func past(gs) -> Array:
	if not (gs.coach_arcs is Dictionary):
		return []
	var out: Array = (gs.coach_arcs.get("past", []) as Array).duplicate()
	out.reverse()
	return out


## "Sam Doyle, 2027 to 2051".
static func title(c: Dictionary) -> String:
	var span := str(int(c["from"])) if int(c["from"]) == int(c["to"]) else "%d to %d" % [int(c["from"]), int(c["to"])]
	return "%s, %s" % [_cap(str(c["name"])), span]


## The first season this coach coached, 0 while you are still the first: what came before was another man's.
static func since(gs) -> int:
	if past(gs).is_empty():
		return 0
	return int(past(gs)[0]["to"]) + 1
