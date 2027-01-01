class_name OldAssistants
extends RefCounted
## The coaches who worked under you and moved on (director, 2026-12-31: "He gets a top job", "The
## week you play him"). Each remembers how it ended, only from what the game itself recorded:
##   the news     when one becomes a rival's senior coach, the news says how he left you
##   the card     the week you play the club he coaches, a journalist asks you about it (arc
##                "old_assistant" in coach_arcs.json, once a season at most, twice a coach)
##   the sheet    his profile says where he worked for you, how it ended and his opinion of you
##
## Where it is kept: his stints say when he was yours. left_you on his record adds what they can't
## say, [{"club", "year", "how"}]. An older save has none, so how it ended is read from who sacked
## him, and "worked" is all that is claimed when nothing says. His opinion of you is the Opinion
## entry "x:<cid>": what he thought of you the day it ended, moved by how, and by what you say about
## him since. It is his own: it goes with him to every club, and no club shares it.
## Nothing here reaches a match, the trade table or the coach market.

## Where his opinion of you sits in gs.relations once he is no longer yours.
const KEY_PREFIX := "x:"
## The news kind when he becomes a senior coach (NewsFront.story).
const NEWS_KIND := "old_assistant"
## The arc that asks about him.
const ARC := "old_assistant"
## What the way it ended does to his opinion of you, out of 100, and why.
const ENDED := {
	"let_go": [-10, "You let him go"],
	"unpaid": [-5, "You couldn't pay him"],
	"backed": [10, "You backed him to take a bigger job"],
}
## The most he is asked about on your account: the first time, and once more to see if you've changed your mind.
const MOST_MEETINGS := 2
## How it ended, as the card's choices group it: he went on bad terms, he moved on, or he has your old job.
const SIDE := {"let_go": "cut", "unpaid": "cut", "walked": "cut", "took_job": "took"}
## His opinion of you from which he rates you, and at which he holds it against you.
const RATES_YOU := 56
## His opinion of you at or under which he holds it against you.
const HOLDS_IT := 44


## His key in gs.relations.
static func key(cid: String) -> String:
	return KEY_PREFIX + cid


# ---------------------------------------------------------------------------
# The day he goes
# ---------------------------------------------------------------------------

## A coach of yours has just gone, `how`: let_go, unpaid, walked, backed or left. Keeps it on his
## record with what he thought of you. Call it before his loyalty ("s:") is wiped.
static func gone(gs, cid: String, how: String) -> void:
	var c: Dictionary = gs.coaches.get(cid, {})
	if c.is_empty() or str(gs.my_club) == "":
		return
	var year := int(gs.season_year)
	if not (c.get("left_you") is Array):
		c["left_you"] = []
	(c["left_you"] as Array).append({"club": str(gs.my_club), "year": year, "how": how})
	keep_opinion(gs, cid)
	_ended(gs, cid, how, year)


## What he thinks of you now becomes what he remembers, for good.
static func keep_opinion(gs, cid: String) -> void:
	gs.relations[key(cid)] = {"t": Opinion.value(gs.relations, Council.KEY_PREFIX + cid)}


## You are leaving `club` and its coaches stay: each keeps his opinion of you.
static func you_leave(gs, club: String) -> void:
	for c in (gs.club_staff(club) as Dictionary).values():
		if str(c.get("job", "")) != "SC":
			keep_opinion(gs, str(c.get("cid", "")))


## The way it ended, on his opinion of you.
static func _ended(gs, cid: String, how: String, year: int) -> void:
	if ENDED.has(how):
		Opinion.change(gs.relations, key(cid), int(ENDED[how][0]) * Opinion.PER_POINT, str(ENDED[how][1]), year, "Off-season")


# ---------------------------------------------------------------------------
# What there is to remember
# ---------------------------------------------------------------------------

## His last time as one of your coaches, {} when he never was or still is:
## {"club", "job", "year" (the season it ended), "how", "to" (the club he left for, "" when none)}.
## how: let_go, unpaid, walked, backed, left, you_went (you took another job), you_sacked (they
## sacked you), took_job (and gave him your job), worked (the record doesn't say).
static func spell(gs, c: Dictionary) -> Dictionary:
	if c.is_empty() or (str(c.get("status", "")) == "club" and str(c.get("club", "")) == str(gs.my_club)):
		return {}
	var stints: Array = c.get("stints", [])
	var out := {}
	for i in range(stints.size()):
		var s: Array = stints[i]
		if str(s[1]) == "SC":
			continue
		for h in _your_clubs(gs):
			if str(h["code"]) != str(s[0]):
				continue
			var his := int(s[3]) if int(s[3]) > 0 else 9999
			var yours := int(h["to"]) if int(h["to"]) > 0 else 9999
			var last := mini(his, yours)
			# A season together at least: one signed and let go before it counts for nothing.
			if last == 9999 or maxi(int(s[2]), int(h["from"])) > last or last < int(out.get("year", 0)):
				continue
			out = {"club": str(s[0]), "job": str(s[1]), "year": last}
			out.merge(_how(c, stints, i, his, yours, str(h["why"])))
	return out


## How the time ended: {"how", "to"}. `his` and `yours`: the seasons his stint `i` and your time there ended.
static func _how(c: Dictionary, stints: Array, i: int, his: int, yours: int, why_you: String) -> Dictionary:
	var club := str(stints[i][0])
	var next: Array = stints[i + 1] if i + 1 < stints.size() else []
	var to := ""
	if not next.is_empty() and int(next[2]) == his + 1 and str(next[0]) != club:
		to = str(next[0])
	for r in c.get("left_you", []):
		if str(r["club"]) == club and int(r["year"]) == his and his <= yours:
			return {"how": str(r["how"]), "to": to}
	if his >= yours:
		if not next.is_empty() and str(next[0]) == club and str(next[1]) == "SC" and int(next[2]) == yours + 1:
			return {"how": "took_job", "to": ""}
		return {"how": "you_sacked" if why_you == "sacked" else "you_went", "to": ""}
	if int((c.get("sacked_by", {}) as Dictionary).get(club, 0)) == his:
		return {"how": "let_go", "to": ""}
	return {"how": "left" if to != "" else "worked", "to": to}


## Every AFL club you have coached: [{"code", "from", "to" (0: still there), "why"}].
static func _your_clubs(gs) -> Array:
	var out := []
	var st: Dictionary = gs.coach_arcs if gs.coach_arcs is Dictionary else {}
	for h in (st.get("coach", {}) as Dictionary).get("clubs", []):
		out.append({"code": str(h.get("code", "")), "from": int(h.get("from", 0)), "to": int(h.get("to", 0)),
				"why": str(h.get("why_left", ""))})
	return out


## His opinion of you, 0 to 100. One who went before the game kept it starts level, moved by how it ended.
static func opinion(gs, c: Dictionary) -> int:
	var cid := str(c.get("cid", ""))
	if not gs.relations.has(key(cid)):
		var sp := spell(gs, c)
		if sp.is_empty():
			return Opinion.opinion(0)
		return Opinion.opinion(int((ENDED.get(str(sp["how"]), [0]) as Array)[0]) * Opinion.PER_POINT)
	return Opinion.opinion(Opinion.value(gs.relations, key(cid)))


## What you said about him moves his opinion of you by `d` out of 100, for good.
static func said(gs, cid: String, d: int, what: String, why: String, when: String) -> void:
	var c: Dictionary = gs.coaches.get(cid, {})
	if c.is_empty():
		return
	if not gs.relations.has(key(cid)):
		gs.relations[key(cid)] = {"t": 0}
		var sp := spell(gs, c)
		_ended(gs, cid, str(sp.get("how", "")), int(sp.get("year", gs.season_year)))
	Opinion.change(gs.relations, key(cid), d * Opinion.PER_POINT, why, int(gs.season_year), when)
	c["you_met"] = {"n": int((c.get("you_met", {}) as Dictionary).get("n", 0)) + 1, "said": what, "year": int(gs.season_year)}


# ---------------------------------------------------------------------------
# In words
# ---------------------------------------------------------------------------

## How it ended, after his job and club: "until you let him go in 2029".
static func until(sp: Dictionary) -> String:
	var y := int(sp["year"])
	match str(sp["how"]):
		"let_go":
			return "until you let him go in %d" % y
		"unpaid":
			return "until you couldn't pay him in %d" % y
		"walked":
			return "until he walked out in %d" % y
		"backed":
			if str(sp["to"]) != "":
				return "until you backed him to join %s in %d" % [GameDB.club_name(str(sp["to"])), y]
			return "until you backed him to go in %d" % y
		"left":
			if str(sp["to"]) != "":
				return "until he left for %s in %d" % [GameDB.club_name(str(sp["to"])), y]
			return "until he left in %d" % y
		"you_went":
			return "until you left in %d" % y
		"you_sacked":
			return "until they sacked you in %d" % y
		"took_job":
			return "until he took your job in %d" % y
	return "until %d" % y


## How he left you, as the news of his new job says it.
static func headline_line(sp: Dictionary, club: String) -> String:
	var from := GameDB.club_name(str(sp["club"]))
	var y := int(sp["year"])
	match str(sp["how"]):
		"let_go":
			return "You let him go from %s in %d." % [from, y]
		"unpaid":
			return "You couldn't pay him at %s in %d." % [from, y]
		"walked":
			return "He walked out on you at %s in %d." % [from, y]
		"backed":
			if str(sp["to"]) == club:
				return "He was your %s at %s, and you backed him to go." % [CoachBoard.job_words(str(sp["job"])), from]
		"left":
			if str(sp["to"]) == club:
				return "He was your %s at %s." % [CoachBoard.job_words(str(sp["job"])), from]
		"took_job":
			return "He took your job at %s in %d." % [from, y]
	return "He was your %s at %s %s." % [CoachBoard.job_words(str(sp["job"])), from, until(sp)]


## What his opinion comes to in words.
static func feeling(v: int) -> String:
	if v >= RATES_YOU:
		return "He rates you."
	return "He holds it against you." if v <= HOLDS_IT else "No hard feelings."


# ---------------------------------------------------------------------------
# He gets a top job (the news)
# ---------------------------------------------------------------------------

## Each club's senior coach now: {club: cid}.
static func senior_coaches(gs) -> Dictionary:
	var out := {}
	for cid in gs.coaches:
		var c: Dictionary = gs.coaches[cid]
		if str(c.get("status", "")) == "club" and str(c.get("job", "")) == "SC":
			out[str(c.get("club", ""))] = str(cid)
	return out


## The rival clubs' new senior coaches who once worked for you, against `before` (senior_coaches):
## [{"cid", "club", "plain" (the lines the market's news would say it in), "headline", "line"}].
static func top_jobs(gs, before: Dictionary) -> Array:
	var out := []
	var now := senior_coaches(gs)
	for code in now:
		var cid := str(now[code])
		if code == str(gs.my_club) or before.get(code, "") == cid:
			continue
		var c: Dictionary = gs.coaches[cid]
		var sp := spell(gs, c)
		if sp.is_empty():
			continue
		var club := GameDB.club_name(code)
		var name := GameDB.player_display_name(c)
		out.append({"cid": cid, "club": code,
				"plain": ["%s have appointed %s as senior coach." % [club, name], "%s have promoted %s to senior coach." % [club, name]],
				"headline": "%s is %s new senior coach" % [name, CopyRules.possessive(club)], "line": Coaches.said(headline_line(sp, code), c)})
	return out


# ---------------------------------------------------------------------------
# The week you play him (the card)
# ---------------------------------------------------------------------------

## Arc "old_assistant": this week's opponent is coached by one who worked for you. The second
## meeting waits for a later season and looks back at what you said at the first.
static func trigger(gs, club: Dictionary, ctx: Dictionary, season_start: bool) -> Dictionary:
	if season_start or str(ctx["phase"]) != "regular" or str(club.get("opp", "")) == "":
		return {}
	if CultureCrisis.on(gs):
		return {}   # the crisis is the week's story: he can wait until you next play him
	var now := senior_coaches(gs)
	for code in now:
		if code == str(gs.my_club) or GameDB.club_name(code) != str(club["opp"]):
			continue
		var c: Dictionary = gs.coaches[now[code]]
		var sp := spell(gs, c)
		var met: Dictionary = c.get("you_met", {})
		if sp.is_empty() or int(met.get("n", 0)) >= MOST_MEETINGS or int(met.get("year", 0)) == int(gs.season_year):
			return {}
		return {"mem": facts(c, sp)}
	return {}


## Does he coach this week's opponent? Read afresh each week (ClubArcs._facts): a card held back a week
## must not name the next club as his.
static func here(gs, cid: String, club: Dictionary) -> bool:
	var c: Dictionary = gs.coaches.get(cid, {})
	return str(c.get("status", "")) == "club" and str(c.get("job", "")) == "SC" and GameDB.club_name(str(c.get("club", ""))) == str(club.get("opp", ""))


## What the card may say about him (CoachArcs.ARC_FACTS).
static func facts(c: Dictionary, sp: Dictionary) -> Dictionary:
	var how := str(sp["how"])
	return {"old_id": str(c.get("cid", "")), "old_name": GameDB.player_display_name(c),
			"old_job": CoachBoard.job_words(str(sp["job"])), "old_from": GameDB.club_name(str(sp["club"])),
			"old_year": int(sp["year"]), "old_how": how, "old_side": str(SIDE.get(how, "moved")), "old_until": Coaches.said(until(sp), c),
			"old_said": str((c.get("you_met", {}) as Dictionary).get("said", ""))}
