class_name OldPlayers
extends RefCounted
## Old players who remember their coach once they coach themselves (the draft of 2027-01-01, "Build it,
## help one"). A retired player who becomes a coach (CoachPathway) brings what he thought of every coach
## he left, from what the game itself recorded (Departures, its "view", Sons.parting):
##   bosses     on his coach record: {"you" or a cid: his opinion of that coach, 0 to 100}. It is what he
##              thought the day he left, moved by how he left (HOW, KID_CUT)
##   you        his opinion of you is also the Opinion entry OldAssistants.key(cid), with its reasons, the
##              one place a coach who isn't yours keeps it. sync() copies it back into bosses
## What it does, for every club's senior coach by the same rule (mark() writes it on the coach records,
## and CoachMarket reads it there):
##   likes      he'd rather work for that coach: LIKED in the hiring score, PULL against his own club's
##              offer, and out of work he waits for a job of yours that is open
##   wont       he is bitter and won't work for that coach, until you admit you got it wrong ("sorry")
##   hunted     a bitter senior coach goes after that coach's assistants (LIKED again), and after his old
##              teammates when they are out of contract (pull)
## What you see: the news when he gets a job, the card that season if he is bitter (arc "old_player"), the
## card the week you play the side he coaches (arc "old_player_week", MOST_MEETINGS at most), his profile,
## and the news when one who likes you wants a job you have open (wants).
## One is helped (star): from your STAR_FROM-th season the old player with the strongest feelings about you
## is made a good enough coach to get a senior job, as your nemesis is. If none of them coaches, the next
## one to finish with strong feelings about you goes into coaching. Clubs still hire him by their own rules.
## No quote is made up for a real player. Nothing here reaches a match.

const ARC := "old_player"
const WEEK_ARC := "old_player_week"
## The news kind his lines are filed under (NewsFront.story).
const NEWS_KIND := "old_player"
## His opinion of a coach from which he wants to work for him, and at or under which he won't.
const LIKES := 60
const BITTER := 40
## What the way he left does to what he thought of the coach.
const HOW := {"delisted": -6, "traded": -8, "retired": 5, "medical": 5}
## The same for one cut at KID_AGE or younger.
const KID_CUT := -15
const KID_AGE := 22
## What liking the senior coach is worth in a club's hiring score (CoachMarket.hire_score), and what
## hating the one he works for now is worth to a club chasing one of his assistants.
const LIKED := 0.06
## The points (of 100) it takes off his own club's hold on him when a coach he likes rings.
const PULL := 15
## What a bitter old teammate coaching a club is worth in a free agent's score (Contracts.offer_score), and
## how many rating points keener that club is on him.
const MATE_PULL := 0.5
const CHASE := 4
## The fewest seasons two men played together to be old teammates.
const TOGETHER := 2
## What being passed over for a job he wanted does to his opinion of you.
const PASSED_OVER := -6
## The most he is asked about when you play him.
const MOST_MEETINGS := 2
## Your season from which one is helped, and how far from 50 his opinion of you has to be.
const STAR_FROM := 5
## The reputation he is helped to. In market-only tests (32 careers each) he had a senior job about 8 seasons later at 72,
## and 12 at the nemesis's 62, too late to be met often.
const STAR_REP := 72
const STRONG := 10
## The youngest who is helped: a boy cut last year isn't about to coach a club.
const STAR_AGE := 24


# ---------------------------------------------------------------------------
# What he remembers
# ---------------------------------------------------------------------------

## `cid` has just become a coach (GameState._career_over), or is from a save older than this.
static func remember(gs, cid: String) -> void:
	var c: Dictionary = gs.coaches.get(cid, {})
	var pid := str(c.get("former_player_id", ""))
	if pid == "" or c.has("bosses"):
		return
	var out := {}
	var rows := Departures.all(gs.career_facts, pid)
	rows.reverse()
	for r in rows:
		var who := str(r["coach"])
		if who in ["", Departures.CLUB] or out.has(who):
			continue
		out[who] = clampi(int((_view(gs, pid, r) as Dictionary).get("o", 50)) + _for_leaving(c, r), 0, 100)
	c["bosses"] = out
	if out.has(Departures.YOU) and not gs.relations.has(OldAssistants.key(cid)):
		_about_you(gs, c, left(gs, c))


## What he thought of the coach he left in row `r`.
static func _view(gs, pid: String, r: Dictionary) -> Dictionary:
	var view: Dictionary = r["view"]
	return Sons._old_view(gs, pid) if view.is_empty() and str(r["coach"]) == Departures.YOU else view


## What the way he left adds: nothing when he asked to go or chose to.
static func _for_leaving(c: Dictionary, r: Dictionary) -> int:
	if str(r["asked"]) != "" or bool(r["own"]):
		return 0
	if str(r["how"]) == "delisted" and int(r["y"]) - int(c.get("born", 0)) <= KID_AGE:
		return KID_CUT
	return int(HOW.get(str(r["how"]), 0))


## The last time he left you: a Departures row with its "view" filled in, {} when you never coached him.
static func left(gs, c: Dictionary) -> Dictionary:
	var pid := str(c.get("former_player_id", ""))
	if pid == "":
		return {}
	var rows := Departures.all(gs.career_facts, pid)
	rows.reverse()
	for r in rows:
		if str(r["coach"]) == Departures.YOU:
			r["view"] = _view(gs, pid, r)
			return r
	return {}


## His opinion of you as an Opinion entry, a reason for each part of it.
static func _about_you(gs, c: Dictionary, r: Dictionary) -> void:
	var view: Dictionary = r["view"]
	var log := []
	var rest := int(view.get("o", 50)) - 50
	var add := func(year: int, when: String, o: int, why: String) -> void:
		if o != 0:
			log.append({"y": year, "w": when, "d": o * Opinion.PER_POINT, "o": o, "why": why})
	var marks: Array = view.get("marks", []).duplicate()
	marks.reverse()
	for m in marks:
		var o := int(m[0]) / Opinion.PER_POINT
		rest -= o
		add.call(int(m[2]), str(m[3]), o, str(m[1]))
	add.call(int(r["y"]), "Off-season", rest, "He liked playing for you" if rest > 0 else "He didn't enjoy playing for you")
	var club := GameDB.club_name(str(r["club"]))
	var why := {"delisted": "You cut him from %s" % club, "traded": "You traded him from %s" % club}
	add.call(int(r["y"]), str(r["at"]) if str(r["at"]) != "" else "Off-season", _for_leaving(c, r),
			str(why.get(str(r["how"]), "You were still his coach when he finished playing")))
	gs.relations[OldAssistants.key(str(c["cid"]))] = {"t": (int(c["bosses"][Departures.YOU]) - 50) * Opinion.PER_POINT, "log": log}


## He once played for you, and has an opinion of you as a coach.
static func knows_you(c: Dictionary) -> bool:
	return (c.get("bosses", {}) as Dictionary).has(Departures.YOU)


## His opinion of you now, 0 to 100.
static func opinion(gs, c: Dictionary) -> int:
	return OldAssistants.opinion(gs, c)


static func bitter(gs, c: Dictionary) -> bool:
	return knows_you(c) and opinion(gs, c) <= BITTER


static func likes_you(gs, c: Dictionary) -> bool:
	return knows_you(c) and opinion(gs, c) >= LIKES


# ---------------------------------------------------------------------------
# What it does in the coach market
# ---------------------------------------------------------------------------

## His opinion of you as it stands goes on his record, and every record says which clubs' coaches he
## likes, won't work for or is chased by (mark). Call it when an opinion of you, or your club, has moved.
static func sync(gs) -> void:
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if knows_you(c):
			c["bosses"][Departures.YOU] = opinion(gs, c)
	mark(gs.coaches, str(gs.my_club))


## Writes likes, wont and hunted on every record, for the senior coaches as they are now. `my_club`'s is you.
static func mark(coaches: Dictionary, my_club: String) -> void:
	var at := {}   # a senior coach -> his club
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		if str(c.get("status", "")) == "club" and str(c.get("job", "")) == "SC" and str(c["club"]) != my_club:
			at[str(cid)] = str(c["club"])
	if my_club != "":
		at[Departures.YOU] = my_club
	var hunt := {}   # a club -> the clubs after its assistants
	for cid in at:
		for b in _sour(coaches.get(cid, {})):
			if at.has(b):
				if not hunt.has(at[b]):
					hunt[at[b]] = []
				hunt[at[b]].append(at[cid])
	for cid in coaches:
		var c: Dictionary = coaches[cid]
		var likes := []
		var wont := []
		var bosses: Dictionary = c.get("bosses", {})
		for b in bosses:
			if at.has(b) and int(bosses[b]) >= LIKES:
				likes.append(at[b])
			elif at.has(b) and int(bosses[b]) <= BITTER and not (str(b) == Departures.YOU and bool(c.get("sorry", false))):
				wont.append(at[b])
		var hunted: Array = hunt.get(str(c.get("club", "")), []) if str(c.get("status", "")) == "club" and str(c.get("job", "")) != "SC" else []
		for pair in [["likes", likes], ["wont", wont], ["hunted", hunted]]:
			if (pair[1] as Array).is_empty():
				c.erase(pair[0])
			else:
				c[pair[0]] = pair[1]


## The coaches he is bitter about.
static func _sour(c: Dictionary) -> Array:
	var bosses: Dictionary = c.get("bosses", {})
	return bosses.keys().filter(func(b): return int(bosses[b]) <= BITTER)


static func likes(c: Dictionary, club: String) -> bool:
	return (c.get("likes", []) as Array).has(club)


## He is bitter about `club`'s senior coach. A new senior coach is the one job that is no matter for.
static func wont(c: Dictionary, club: String, job: String) -> bool:
	return job != "SC" and (c.get("wont", []) as Array).has(club)


## What `club` adds to his hiring score.
static func score(c: Dictionary, club: String, job: String) -> float:
	if job == "SC":
		return 0.0
	return (LIKED if likes(c, club) else 0.0) + (LIKED if (c.get("hunted", []) as Array).has(club) else 0.0)


## The points a club whose coach he likes takes off his own club's hold on him.
static func pull_points(c: Dictionary, club: String) -> int:
	return PULL if likes(c, club) else 0


## Out of work, he likes you and you have a job open that he would take: no other club gets him first.
static func waits(coaches: Dictionary, c: Dictionary, my_club: String, year: int) -> bool:
	if my_club == "" or not likes(c, my_club) or str(c.get("status", "")) == "club":
		return false
	var have := Coaches.staff(coaches, my_club)
	return CoachMarket.FILL_ORDER.any(func(job): return job != "SC" and not have.has(job) and CoachMarket.would_take(c, my_club, job, year))


## What he brings a free agent of his old coach's as `code`'s senior coach: {"boss": points, "boss_with":
## his name}, {} when they never played together or he has nothing against `p`'s coach.
static func pull(gs, p: Dictionary, code: String) -> Dictionary:
	if code == str(gs.my_club):
		return {}
	var sc: Dictionary = gs.coaches.get(str(Coaches.staff(gs.coaches, code).get("SC", "")), {})
	var sour := _sour(sc)
	if sour.is_empty():
		return {}
	var row := Departures.last_from(gs.career_facts, str(p.get("id", "")), str(p.get("club", "")))
	var club := str(p.get("club", "")) if str(p.get("club", "")) != "" else str(row.get("club", ""))
	var coach := str(row.get("coach", "")) if str(p.get("club", "")) == "" else str(gs.coach_of_record(club))
	if not sour.has(coach) or club == code or together(sc.get("played", {}), p) < TOGETHER:
		return {}
	return {"boss": MATE_PULL, "boss_with": GameDB.player_display_name(sc)}


## The seasons the man with the `played` snapshot and player `p` were at the same club.
static func together(played: Dictionary, p: Dictionary) -> int:
	var n := 0
	for a in played.get("stints", []):
		for b in Career.of(p).get("stints", []):
			if str(a[0]) == str(b[0]):
				n += maxi(0, mini(int(a[2]), int(b[2])) - maxi(int(a[1]), int(b[1])) + 1)
	return n


# ---------------------------------------------------------------------------
# The season
# ---------------------------------------------------------------------------

## The season's start (ClubArcs.season_start): an older save catches up, and one is picked to be helped.
static func season_start(gs) -> void:
	for cid in gs.coaches:
		remember(gs, str(cid))
	sync(gs)
	help_one(gs)


## The coaching world has moved (GameState._coaching_offseason), `jobs` every coach's club and job before
## it did: the old players of yours with a new job are news. Returns the market's plain lines that news replaces.
static func after_market(gs, jobs: Dictionary) -> Array:
	sync(gs)
	help_one(gs)
	var said := []
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if str(c.get("status", "")) != "club" or not c.has("bosses"):
			continue
		var club := str(c["club"])
		var job := str(c["job"])
		if jobs.get(str(cid), []) == [club, job]:
			continue
		_settles_in(gs, c)
		if not knows_you(c) or club == str(gs.my_club):
			continue
		var name := GameDB.player_display_name(c)
		# One who coached with you too is news already (OldAssistants.top_jobs).
		if job == "SC" and OldAssistants.spell(gs, c).is_empty():
			_news(gs, "%s is %s new senior coach" % [name, CopyRules.possessive(GameDB.club_name(club))], "%s %s" % [did(gs, c), _says(gs, c, true)], club)
			said.append_array(["%s have appointed %s as senior coach." % [GameDB.club_name(club), name], "%s have promoted %s to senior coach." % [GameDB.club_name(club), name]])
		elif job != "SC" and (c.get("stints", []) as Array).size() == 1 and (bitter(gs, c) or likes_you(gs, c)):
			_news(gs, "%s have hired %s as their %s" % [GameDB.club_name(club), name, CoachMarket._job_word(job)], "%s %s" % [did(gs, c), _says(gs, c, false)], club)
			said.append(CoachMarket.first_job_line(c, club, job, str(gs.my_club)))
			if bitter(gs, c):
				c["asked_about"] = int(gs.season_year) + 1
	_wants(gs)
	return said


## Every coach's club and job, {cid: [club, job]}.
static func jobs(gs) -> Dictionary:
	var out := {}
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		out[str(cid)] = [str(c.get("club", "")), str(c.get("job", ""))] if str(c.get("status", "")) == "club" else []
	return out


## At a new club he starts with what he already thinks of its senior coach (Council's loyalty).
static func _settles_in(gs, c: Dictionary) -> void:
	var who := str(gs.coach_of_record(str(c["club"])))
	if str(c["job"]) == "SC" or not (c["bosses"] as Dictionary).has(who):
		return
	var key := Council.KEY_PREFIX + str(c["cid"])
	if who == Departures.YOU and gs.relations.has(OldAssistants.key(str(c["cid"]))):
		gs.relations[key] = (gs.relations[OldAssistants.key(str(c["cid"]))] as Dictionary).duplicate(true)
	else:
		gs.relations[key] = {"t": (int(c["bosses"][who]) - 50) * Opinion.PER_POINT}


## You have given `cid` your `job`: an old player settles in, and one who wanted it and missed out is hurt.
static func hired(gs, job: String, cid: String, was_yours: bool) -> void:
	var c: Dictionary = gs.coaches.get(cid, {})
	if not was_yours and c.has("bosses"):
		_settles_in(gs, c)
	for o in gs.coaches.values():
		if not wants_job(gs, o, job):
			continue
		o.erase("wants")
		if str(o["cid"]) != cid:
			Opinion.change(gs.relations, OldAssistants.key(str(o["cid"])), PASSED_OVER * Opinion.PER_POINT,
					"You chose %s as your %s ahead of him" % [GameDB.player_display_name(c), CoachMarket._job_word(job)], int(gs.season_year), "Off-season")
	sync(gs)


## The old player who has told you he wants your open `job`.
static func wants_job(gs, c: Dictionary, job: String) -> bool:
	return c.get("wants", []) == [int(gs.season_year), job]


## For each job you have open, the best of the old players out of work who like you says he wants it.
static func _wants(gs) -> void:
	var taken := {}
	for v in gs.staff_vacancies:
		var job := str(v["job"])
		var best := {}
		var top := -INF
		for c in gs.coaches.values():
			if taken.has(c["cid"]) or not likes_you(gs, c) or str(c.get("status", "")) == "club" \
					or not CoachMarket.would_take(c, str(gs.my_club), job, int(gs.season_year)):
				continue
			var s := CoachMarket.hire_score(c, str(gs.my_club), job, int(gs.season_year), int(gs.career_seed))
			if s > top or (s == top and str(c["cid"]) < str(best["cid"])):
				top = s
				best = c
		if best.is_empty():
			continue
		taken[best["cid"]] = true
		best["wants"] = [int(gs.season_year), job]
		_news(gs, "%s wants to be your %s" % [GameDB.player_display_name(best), CoachMarket._job_word(job)],
				"%s He will be hurt if you choose someone else for the job." % did(gs, best), str(gs.my_club))


# ---------------------------------------------------------------------------
# The one who is helped
# ---------------------------------------------------------------------------

## Your career's helped old player, {} until there is one: {"cid", "year"}.
static func star(gs) -> Dictionary:
	return (gs.coach_arcs as Dictionary).get("old_star", {}) if gs.coach_arcs is Dictionary else {}


## It is late enough in your career for one, and there is none yet.
static func _star_due(gs) -> bool:
	var start := int(ClubArcs._st(gs)["coach"]["start"])
	return str(gs.my_club) != "" and star(gs).is_empty() and start > 0 and int(gs.season_year) - start + 1 >= STAR_FROM


## How strongly he feels about you, 0 for one who can't be helped.
static func _strength(gs, c: Dictionary) -> int:
	return absi(opinion(gs, c) - 50) if knows_you(c) and str(c.get("status", "")) != "retired" and _fit(c, int(gs.season_year)) else 0


## He played for you (one cut before he had a game isn't the old player this is about) and is the age for it.
static func _fit(c: Dictionary, year: int) -> bool:
	var played: Dictionary = c.get("played", {})
	var age := CoachMarket.age(c, year)
	return age >= STAR_AGE and age <= CoachMarket.RETIRE_FROM - 10 \
			and (int(played.get("games", 0)) > 0 or not (played.get("unknown", []) as Array).is_empty())


## Picks the old player with the strongest feelings about you and makes him good enough for a senior job.
static func help_one(gs) -> void:
	if not _star_due(gs):
		return
	var best := {}
	for c in gs.coaches.values():
		var s := _strength(gs, c)
		if s >= STRONG and (best.is_empty() or s > _strength(gs, best) or (s == _strength(gs, best) and str(c["cid"]) < str(best["cid"]))):
			best = c
	if best.is_empty():
		return
	CoachMarket.ensure_fields(best, int(gs.season_year))
	for k in Nemesis.LIFT:
		best["skills"][k] = maxi(int(best["skills"].get(k, 0)), int(Nemesis.LIFT[k]))
	best["rep"] = maxi(int(best["rep"]), STAR_REP)
	if str(best.get("spec", "")) != "":
		best["spec"] = ""
	if str(best.get("status", "")) == "out":
		best["free_from"] = mini(int(best.get("free_from", 0)), int(gs.season_year) + 1)
		best["pathway_wait"] = CoachPathway.MAX_WAIT   # a crowded market doesn't hold him up
	elif str(best.get("status", "")) == "club":
		best["wage"] = ClubMoney.coach_ask(best, str(best["job"]))
	ClubArcs._st(gs)["old_star"] = {"cid": str(best["cid"]), "year": int(gs.season_year)}


## A player has finished (GameState._career_over) who wouldn't have gone into coaching by himself: he does
## when one is due to be helped, nobody already coaching feels strongly about you, and he does.
static func drawn_in(gs, p: Dictionary, last_season: int) -> bool:
	if not _star_due(gs) or gs.coaches.values().any(func(c): return _strength(gs, c) >= STRONG):
		return false
	var probe := {"former_player_id": str(p.get("id", "")), "born": last_season - int(float(p.get("age", 30.0))),
			"played": CoachPathway.snapshot(p, last_season, [])}
	var r := left(gs, probe)
	return not r.is_empty() and _fit(probe, last_season) and absi(int((r["view"] as Dictionary).get("o", 50)) + _for_leaving(probe, r) - 50) >= STRONG


# ---------------------------------------------------------------------------
# An heir takes over
# ---------------------------------------------------------------------------

## Your career has passed to an heir (Heirs): each old player feels `share` of it about him. `who`: "your dad" or
## "Sam Doyle, your old boss". Returns false for a coach who never played for the one before.
static func pass_on(gs, cid: String, share: float, who: String) -> bool:
	var c: Dictionary = gs.coaches.get(cid, {})
	if not knows_you(c):
		return false
	var e: Dictionary = gs.relations.get(OldAssistants.key(cid), {})
	var now := int(float(e.get("t", 0)) * share)
	now -= now % Opinion.PER_POINT
	e["t"] = now
	e["log"] = []
	if now != 0:
		e["log"] = [{"y": int(gs.season_year), "w": "Off-season", "d": now, "o": now / Opinion.PER_POINT,
				"why": "He %s %s" % ["liked playing for" if now > 0 else "didn't get on with", who]}]
	return true


## What was said between him and the old coach ends with that coach. One who played for the heir himself (`cid`)
## has his own opinion of him.
static func new_you(gs, cid: String) -> void:
	for c in gs.coaches.values():
		for k in ["sorry", "met", "asked_about", "wants"]:
			c.erase(k)
		var bosses: Dictionary = c.get("bosses", {})
		if cid != "" and bosses.has(cid):
			bosses[Departures.YOU] = bosses[cid]
			bosses.erase(cid)
			_about_you(gs, c, left(gs, c))


# ---------------------------------------------------------------------------
# The cards
# ---------------------------------------------------------------------------

## Arc "old_player": a bitter one got his first job in the off-season.
static func trigger(gs, ctx: Dictionary, season_start: bool) -> Dictionary:
	if season_start or str(ctx["phase"]) != "regular":
		return {}
	for cid in _sorted(gs):
		var c: Dictionary = gs.coaches[cid]
		if int(c.get("asked_about", 0)) != int(gs.season_year):
			continue
		c.erase("asked_about")
		if bitter(gs, c) and str(c.get("status", "")) == "club" and str(c["club"]) != str(gs.my_club):
			return {"mem": facts(gs, c)}
	return {}


## Arc "old_player_week": this week's opponent is coached by one who played for you.
static func week_trigger(gs, club: Dictionary, ctx: Dictionary, season_start: bool) -> Dictionary:
	if season_start or str(ctx["phase"]) != "regular" or str(club.get("opp", "")) == "":
		return {}
	for cid in _sorted(gs):
		var c: Dictionary = gs.coaches[cid]
		if str(c.get("status", "")) != "club" or str(c.get("job", "")) != "SC" or str(c["club"]) == str(gs.my_club) \
				or GameDB.club_name(str(c["club"])) != str(club["opp"]):
			continue
		var met: Dictionary = c.get("met", {})
		if not OldAssistants.spell(gs, c).is_empty() or int(met.get("n", 0)) >= MOST_MEETINGS or int(met.get("year", 0)) == int(gs.season_year):
			return {}
		var mem := facts(gs, c)
		c["met"] = {"n": int(met.get("n", 0)) + 1, "year": int(gs.season_year)}
		return {"mem": mem}
	return {}


static func _sorted(gs) -> Array:
	var out: Array = gs.coaches.keys().filter(func(k): return knows_you(gs.coaches[k]))
	out.sort()
	return out


## What a card about him may say (CoachArcs.ARC_FACTS). old_id, old_name and old_said are the names the
## "old_coach" effect works by.
static func facts(gs, c: Dictionary) -> Dictionary:
	var r := left(gs, c)
	var side := "warm" if opinion(gs, c) > OldAssistants.HOLDS_IT else "sour"
	if side == "sour" and str(r.get("how", "")) in ["delisted", "traded"] and _for_leaving(c, r) < 0:
		side = "cut" if str(r["how"]) == "delisted" else "traded"
	return {"old_id": str(c["cid"]), "old_name": GameDB.player_display_name(c), "old_last": OffseasonCards._short(GameDB.player_display_name(c)), "old_job": CoachMarket._job_word(str(c["job"])),
			"old_said": str((c.get("you_met", {}) as Dictionary).get("said", "")),
			"op_club": GameDB.club_name(str(c["club"])), "op_side": side, "op_did": did(gs, c),}


## An arc about him has ended with `ending` (ClubArcs._end): admit you were wrong and he would work for you.
static func ended(gs, arc: String, ending: String, mem: Dictionary) -> void:
	if not arc in [ARC, WEEK_ARC]:
		return
	if ending == "admitted" and gs.coaches.has(str(mem.get("old_id", ""))):
		gs.coaches[str(mem["old_id"])]["sorry"] = true
	sync(gs)


# ---------------------------------------------------------------------------
# Words
# ---------------------------------------------------------------------------

static func _news(gs, headline: String, line: String, club: String) -> void:
	line = line.strip_edges()
	gs.add_news(NEWS_KIND, "%s. %s" % [headline, line], "", {"headline": headline, "standfirst": line, "club": club})


## What you did for him, or to him, in one or two sentences that name him.
static func did(gs, c: Dictionary) -> String:
	var name := GameDB.player_display_name(c)
	var r := left(gs, c)
	if r.is_empty():
		# The heir's: what he thought of the coach before.
		var why := Opinion.reasons(gs.relations, OldAssistants.key(str(c["cid"])))
		return "%s used to play for %s." % [name, Heirs.past(gs)[0]["name"]] if why.is_empty() else "%s." % str(why[-1]["why"]).replace("He ", name + " ")
	var view: Dictionary = r["view"]
	var club := GameDB.club_name(str(r["club"]))
	var year := int(r["y"])
	var flags: Array = view.get("flags", [])
	var sour := opinion(gs, c) <= OldAssistants.HOLDS_IT
	if sour and _for_leaving(c, r) < 0:
		var games := CoachPathway.games_for(c.get("played", {}), str(r["club"]))
		var first := ""
		for m in view.get("marks", []):
			if int(m[0]) < 0 and first == "":
				first = Sons._dated(m, name) + ". "
		if str(r["how"]) == "traded":
			var to := " to %s" % GameDB.club_name(str(r["to"])) if str(r["to"]) != "" else ""
			return "%sYou traded %s from %s%s in %d." % [first, name, club, to, year]
		# A count only where it is known: nothing is said of a man whose games the record lacks.
		if first == "" and games < 50 and (games > 0 or year - int(c.get("born", 0)) <= KID_AGE) \
				and (c.get("played", {}).get("unknown", []) as Array).is_empty():
			return "You cut %s from %s in %d %s." % [name, club, year, "before he had played a game" if games == 0
					else "after he had played only %d game%s" % [games, "" if games == 1 else "s"]]
		return "%sYou cut %s from %s in %d." % [first, name, club, year]
	if not sour and not flags.is_empty():
		if flags.size() == 1:
			return "%s %s when you won the %d flag at %s." % [name, "was your captain" if bool(view.get("captain", false)) and flags[0] == year
					else "played for you", flags[0], club]
		return "%s won %s flags with you at %s." % [name, MatchNotes.count_word(flags.size()), club]
	for m in view.get("marks", []):
		if (int(m[0]) < 0) == sour:
			return Sons._dated(m, name) + "."
	if bool(view.get("captain", false)):
		return "%s was your captain at %s." % [name, club]
	if sour:
		return "%s didn't enjoy playing for you at %s." % [name, club]
	var n := CoachPathway.games_for(c.get("played", {}), str(r["club"]))
	return "%s played for you at %s until %d." % [name, club, year] if n > 0 else "You coached %s at %s." % [name, club]


## How he feels about it now, after `did`: in his own words for an invented man, never for a real one.
static func _says(gs, c: Dictionary, senior: bool) -> String:
	var real := str(c.get("real_name", "")) != ""
	if opinion(gs, c) <= (OldAssistants.HOLDS_IT if senior else BITTER):
		if senior:
			return "He is still angry with you about it." if real else "He says he can't wait to beat you."
		return "He won't work for you." if real else "He says he will never work for you."
	if opinion(gs, c) >= LIKES:
		if senior:
			return "He liked playing for you." if real else "He says he learned a lot about coaching from you."
		return "He would like to work for you one day." if real else "He says he would love to work for you one day."
	return ""


## What his opinion of you means, on his profile.
static func feeling(gs, c: Dictionary) -> String:
	if bitter(gs, c):
		return "He would work for you, because you admitted you were wrong." if bool(c.get("sorry", false)) else "He won't work for you."
	return "He would like to work for you." if likes_you(gs, c) else ("He doesn't like you." if opinion(gs, c) <= OldAssistants.HOLDS_IT
			else ("He likes you." if opinion(gs, c) >= OldAssistants.RATES_YOU else "He doesn't mind you."))


## His line on your shortlist for `job`, "" when he hasn't asked for it.
static func wants_line(gs, c: Dictionary, job: String) -> String:
	return "%s used to play for you, and he wants this job. If you choose someone else, his opinion of you falls by %d." % [
			OffseasonCards._start(OffseasonCards._short(GameDB.player_display_name(c))), absi(PASSED_OVER)] if wants_job(gs, c, job) else ""


## Who is behind it when `club` wants one of your coaches: the line after the news, "" when nobody is.
static func behind(gs, c: Dictionary, club: String) -> String:
	if not (c.get("hunted", []) as Array).has(club):
		return ""
	var sc: Dictionary = gs.coaches.get(str(Coaches.staff(gs.coaches, club).get("SC", "")), {})
	return "" if sc.is_empty() else "%s senior coach is %s. %s" % [CopyRules.possessive(GameDB.club_name(club)), GameDB.player_display_name(sc), did(gs, sc)]
