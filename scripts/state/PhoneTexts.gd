class_name PhoneTexts
extends RefCounted
## The texts on the coach's phone (TODO row 153; director 2027-01-01: "Texts only", from "Coaches,
## player managers, journalists", "Yes pick a reply", real people included: "Of course they can?").
## The lines are data/phone/texts.json; the screen is scripts/ui/phone/PhoneScene.gd.
##
## Nobody texts about a thing the game didn't record: a contract running out, a low offer, a trade,
## a phone call that got found out, last season's wins. Each text has two or three replies. You pick
## one and the person answers it; what you said moves what he thinks of you, on the same books the
## rest of the game reads:
##   a player manager  his opinion of you (PlayerManagers), so what his players ask you for
##   a coach           what his club thinks of you (ClubTies), or his own opinion when he once worked
##                     for you (OldAssistants)
##   a journalist      where you stand with him (GameState.press_standing)
## and, where the talk was about a player, that player's opinion of you (Opinion).
##
## A text never has to be answered: leaving one costs nothing, and it can't be answered once the next
## one from him arrives. No one texts twice about one thing in a season, and only MOST_AT_ONCE arrive
## on one day. The sizes are the agent's, the director's to change.
##
## What you tell a journalist, he posts on Social (PhoneSocial.quoted).
##
## gs.phone = {"threads": {who: {"name", "role", "club", "msgs": [{"me", "t", "y", "w"}], "ask": {"kind",
## "facts", "replies": [index]}, "new": bool, "at": n}}, "n": texts so far, "sent": {"kind|who|what": year},
## "fair": {player id: year}}. `who` is "m:<manager>", "c:<cid>" or "j:<journalist>". A save without
## it has an empty phone.

## The lines and the replies.
const PATH := "res://data/phone/texts.json"
## Texts that can arrive on one day (the season's first day, or the day trades open).
const MOST_AT_ONCE := 3
## Messages kept with one person, newest last.
const KEEP := 40
## Wins between two seasons that another coach would ask about.
const SWING := 7
## A club this far down the ladder had a bad year, and this high a good one, as shares of it.
const LOW_SHARE := 0.7
const HIGH_SHARE := 0.25
## What a friendly or a rude text is worth to a club, for each point in the lines: small beside a trade
## (ClubTies.FAIR is 20), and it fades the same way.
const CLUB_POINT := 2.0
## The mark a text leaves on a club's book.
const CLUB_MARK := "text"
## Numbers up to ten in words.
const WORDS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]

static var _bank := {}


## The lines, read once.
static func bank() -> Dictionary:
	if _bank.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_bank = parsed
	return _bank


# ---------------------------------------------------------------------------
# Reading the phone
# ---------------------------------------------------------------------------

## Everyone who has texted you, the latest first: [[who, thread], ...].
static func threads(gs) -> Array:
	var all: Dictionary = gs.phone.get("threads", {})
	var out := []
	for who in all:
		out.append([str(who), all[who]])
	out.sort_custom(func(a, b): return int(a[1]["at"]) > int(b[1]["at"]))
	return out


## The people whose last text you haven't opened.
static func unread(gs) -> int:
	return threads(gs).filter(func(r): return bool(r[1]["new"])).size()


## One person's texts, {} when he has never sent one.
static func thread(gs, who: String) -> Dictionary:
	return (gs.phone.get("threads", {}) as Dictionary).get(who, {})


## You opened his texts.
static func opened(gs, who: String) -> void:
	var t := thread(gs, who)
	if not t.is_empty() and bool(t["new"]):
		t["new"] = false
		gs.mark_dirty()


## The replies you can pick to his last text, in words ([] when there is nothing to answer).
static func replies(gs, who: String) -> Array:
	var ask: Dictionary = thread(gs, who).get("ask", {})
	if ask.is_empty() or not bank().has(str(ask["kind"])):
		return []
	return (bank()[str(ask["kind"])]["replies"] as Array).map(func(r): return str(r["say"]).format(ask["facts"]))


# ---------------------------------------------------------------------------
# A text arrives
# ---------------------------------------------------------------------------

## `who` texts you about `kind`, one bubble for each of `parts` (names of line lists in the bank, or a
## line itself). `about` is what makes it one thing: the same kind about the same thing comes once a
## season. Returns whether it was sent.
static func _send(gs, who: String, kind: String, about: String, facts: Dictionary, parts := ["lines"]) -> bool:
	var say: Dictionary = bank().get(kind, {})
	if say.is_empty() or str(gs.my_club) == "" or gs.is_sacked():
		return false
	var sent: Dictionary = gs.phone.get("sent", {})
	var once := "%s|%s|%s" % [kind, who, about]
	var year := int(gs.season_year)
	if int(sent.get(once, 0)) == year:
		return false
	sent[once] = year
	gs.phone["sent"] = sent
	var all: Dictionary = gs.phone.get("threads", {})
	var t: Dictionary = all.get(who, {"msgs": []})
	var told := facts.duplicate()
	told["club"] = GameDB.club_name(str(gs.my_club))
	told["year"] = year
	told["who"] = name_of(gs, who)
	for part in parts:
		var lines: Array = say.get(part, []) if say.get(part) is Array else [part]
		if not lines.is_empty():
			_put(gs, t, false, str(lines[_roll(gs, once + str(part), lines.size())]).format(told))
	t["name"] = told["who"]
	t["role"] = role_of(gs, who)
	t["club"] = _club_of(gs, who)
	t["ask"] = {"kind": kind, "facts": told}
	t["new"] = true
	gs.phone["n"] = int(gs.phone.get("n", 0)) + 1
	t["at"] = int(gs.phone["n"])
	all[who] = t
	gs.phone["threads"] = all
	gs.mark_dirty()
	return true


## Adds one message to a thread.
static func _put(gs, t: Dictionary, me: bool, text: String) -> void:
	var msgs: Array = t["msgs"]
	msgs.append({"me": me, "t": text, "y": int(gs.season_year), "w": _when(gs)})
	while msgs.size() > KEEP:
		msgs.pop_front()


## When it is now, as the phone stamps a text.
static func _when(gs) -> String:
	if gs.season_closed():
		return "Off-season"
	return "Pre-season" if gs.season == null or int(gs.season.round_index) == 0 else str(gs.last_label)


## A whole number from 0 to n - 1, the same every time for this career, season and `key`.
static func _roll(gs, key: String, n: int) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("phone|%d|%d|%s" % [int(gs.career_seed), int(gs.season_year), key])
	return rng.randi_range(0, n - 1)


# ---------------------------------------------------------------------------
# Who it is
# ---------------------------------------------------------------------------

## The name on his texts.
static func name_of(gs, who: String) -> String:
	var id := who.substr(2)
	match who.left(2):
		"m:":
			return str((PlayerManagers.ALL.get(id, {}) as Dictionary).get("name", ""))
		"j:":
			return str((MediaConference.JOURNALISTS.get(id, {}) as Dictionary).get("name", ""))
	var c: Dictionary = gs.coaches.get(id, {})
	return GameDB.player_display_name(c) if not c.is_empty() else str(thread(gs, who).get("name", ""))


## The line under his name.
static func role_of(gs, who: String) -> String:
	match who.left(2):
		"m:":
			return "Player manager"
		"j:":
			return "Journalist, %s" % str((MediaConference.JOURNALISTS.get(who.substr(2), {}) as Dictionary).get("outlet", ""))
	var code := _club_of(gs, who)
	return "%s coach" % GameDB.club_name(code) if code != "" else "Coach"


## The club he coaches, "" for anyone else.
static func _club_of(gs, who: String) -> String:
	if who.left(2) != "c:":
		return ""
	var c: Dictionary = gs.coaches.get(who.substr(2), {})
	return str(c.get("club", "")) if str(c.get("status", "")) == "club" else ""


## The senior coach of `code` as a sender, "" when it has none.
static func _coach(gs, code: String) -> String:
	var cid := str(ClubMoves._senior_coach(gs, code).get("cid", ""))
	return "c:" + cid if cid != "" and code != str(gs.my_club) else ""


## A player as the lines name him: in full, then by his first name.
static func _him(p: Dictionary) -> Dictionary:
	var full := GameDB.player_display_name(p)
	return {"player": full, "first": full.get_slice(" ", 0), "id": str(p.get("id", ""))}


## "one game", "22 games".
static func _games(n: int) -> String:
	return "%s game%s" % [str(WORDS[n]) if n < WORDS.size() else str(n), "" if n == 1 else "s"]


# ---------------------------------------------------------------------------
# What sets a text off
# ---------------------------------------------------------------------------

## A new season is about to start: a manager whose player is in his last year, the coach you play in
## Round 1, a journalist, then a manager you paid in full over the off-season.
static func season_start(gs) -> void:
	if gs.season == null or str(gs.my_club) == "":
		return
	var tries := [_contract_text.bind(gs), _rival_text.bind(gs), _journalist_text.bind(gs), _paid_text.bind(gs)]
	var n := 0
	for one: Callable in tries:
		if n < MOST_AT_ONCE and bool(one.call()):
			n += 1


## Your last season at the club you coach now: {"year", "w", "pos", "of"}, {} when you have none there.
static func _season_row(gs, year: int) -> Dictionary:
	for r in gs.honour_roll:
		if int(r.get("year", 0)) == year and str(r.get("my_club", "")) == str(gs.my_club):
			var wins := str(r.get("my_record", "")).get_slice("-", 0)
			var order: Array = r.get("ladder_order", [])
			if wins.is_valid_int() and not order.is_empty():
				return {"year": year, "w": int(wins), "pos": order.find(str(gs.my_club)) + 1, "of": order.size(), "order": order}
	return {}


## How last season went: "bad", "good", "even", or "" when you weren't here for it.
static func _went(row: Dictionary) -> String:
	if row.is_empty() or int(row["pos"]) < 1:
		return ""
	var share := float(row["pos"]) / float(row["of"])
	return "bad" if share > LOW_SHARE else ("good" if share <= HIGH_SHARE else "even")


## The best of your players with a manager whose contract runs out this year.
static func _contract_text(gs) -> bool:
	var due: Array = (gs.season.lists.get(gs.my_club, []) as Array).filter(func(p):
		return PlayerManagers.of(p) != "" and int(p.get("contract_years", 0)) == 1)
	if due.is_empty():
		return false
	due.sort_custom(func(a, b):
		var x := int(Rating.ovr(a, 0))
		var y := int(Rating.ovr(b, 0))
		return x > y if x != y else str(a["id"]) < str(b["id"]))
	var p: Dictionary = due[0]
	var mid := PlayerManagers.of(p)
	var row := _season_row(gs, int(gs.season_year) - 1)
	var went := _went(row)
	var facts := _him(p)
	facts["games"] = _games(int(row.get("w", 0)))
	return _send(gs, "m:" + mid, "contract", facts["id"], facts,
			["lines", went if went != "" else "even", str(bank()["contract"]["voice"][mid])])


## The coach you play in Round 1 brings up last season.
static func _rival_text(gs) -> bool:
	var opp := ""
	for m in (gs.season.fixture[0] if not gs.season.fixture.is_empty() else []):
		if str(gs.my_club) in [str(m["home"]), str(m["away"])]:
			opp = str(m["away"]) if str(m["home"]) == str(gs.my_club) else str(m["home"])
	var who := _coach(gs, opp) if opp != "" else ""
	var row := _season_row(gs, int(gs.season_year) - 1)
	if who == "" or row.is_empty():
		return false
	var theirs: int = (row["order"] as Array).find(opp) + 1
	if theirs < 1:
		return false
	var before := _season_row(gs, int(gs.season_year) - 2)
	var facts := {"them": GameDB.club_name(opp), "pos": gs.ordinal(int(row["pos"])), "theirs": gs.ordinal(theirs),
			"games": _games(int(row["w"])), "year1": int(row["year"])}
	var kind := "above" if int(row["pos"]) < theirs else "below"
	if not before.is_empty() and absi(int(row["w"]) - int(before["w"])) >= SWING:
		kind = "fell" if int(row["w"]) < int(before["w"]) else "rose"
		facts["games0"] = _games(int(before["w"]))
		facts["year0"] = int(before["year"])
	return _send(gs, who, kind, "start", facts)


## A journalist before the season: a story about your job after a bad year, a tip after a good one,
## an invitation to Kev Pollard's show after any other.
static func _journalist_text(gs) -> bool:
	var went := _went(_season_row(gs, int(gs.season_year) - 1))
	if went == "":
		return false
	return _from_journalist(gs, {"bad": "sack_story", "good": "tip_flag", "even": "come_on"}[went], "start")


## A journalist texts about `kind`.
static func _from_journalist(gs, kind: String, about: String, facts := {}) -> bool:
	return _send(gs, "j:" + str(bank()[kind]["who"]), kind, about, facts)


## A manager whose player you paid in full over the off-season. Left until now: that signing could
## still be undone then (RecruitUndo).
static func _paid_text(gs) -> bool:
	return _from_log(gs, "full", int(gs.season_year) - 1)


## The newest thing of `kind` a manager remembers you doing in `year`, about a player still yours.
static func _from_log(gs, kind: String, year: int) -> bool:
	for mid in PlayerManagers.ALL:
		for r in (gs.relations.get(PlayerManagers.key(mid, Departures.YOU), {}) as Dictionary).get("log", []):
			if str(r["k"]) != kind or int(r["y"]) != year:
				continue
			for p in gs.season.lists.get(gs.my_club, []):
				if str(p["id"]) == str(r["id"]):
					var facts := _him(p)
					facts["games"] = "%d senior games" % gs.season_games(str(p["id"]))
					return _send(gs, "m:" + str(mid), kind, facts["id"], facts)
	return false


## You made a player with a manager a low offer, or the talks broke down (PlayerManagers.note). A low
## offer after you promised a fair one is a broken promise too.
static func talks(gs, p: Dictionary, kind: String) -> void:
	var mid := PlayerManagers.of(p)
	if mid == "" or not ["low", "broke"].has(kind):
		return
	var facts := _him(p)
	var fair: Dictionary = gs.phone.get("fair", {})
	var broken := kind == "low" and int(fair.get(facts["id"], 0)) == int(gs.season_year)
	if broken:
		fair.erase(facts["id"])
		PlayerManagers.told(gs, mid, PlayerManagers.size(mid, "word"),
				"You promised %s a fair offer in %d and then made a low one" % [facts["player"], int(gs.season_year)])
	_send(gs, "m:" + mid, kind, facts["id"], facts, ["lines", "promised"] if broken else ["lines"])


## You and `club` made a trade (GameState._execute_trade): its coach texts you when it was fair for a
## good player or better, and the manager of a player who had asked to go thanks you.
static func traded(gs, club: String, mine: Array, asked: Array) -> void:
	var men := mine.filter(func(a): return not Contracts.is_pick(a))
	for p in men:
		if PlayerManagers.of(p) != "" and asked.has(str(p["id"])):
			var facts := _him(p)
			facts["to"] = GameDB.club_name(club)
			_send(gs, "m:" + PlayerManagers.of(p), "sent", facts["id"], facts)
	var who := _coach(gs, club)
	var all := ClubTies.marks(gs, club, ClubTies.YOU)
	if who == "" or men.is_empty() or all.is_empty():
		return
	var last: Dictionary = all[-1]
	if int(last["y"]) != int(gs.season_year) or not ["gift", "fair"].has(str(last["k"])) or float(last["v"]) < ClubTies.FAIR * 0.5:
		return
	_send(gs, who, str(last["k"]), "trade", {"got": ClubMoves._and_list(PackedStringArray(men.map(func(p): return GameDB.player_display_name(p)))),
			"them": GameDB.club_name(club)})


## `club` found out you rang one of its players, or his manager, behind its back.
static func caught(gs, club: String, p: Dictionary) -> void:
	var who := _coach(gs, club)
	if who != "" and not p.is_empty():
		_send(gs, who, "caught", str(p.get("id", "")), _him(p))


## One who worked for you is a rival's senior coach now (OldAssistants.top_jobs).
static func top_job(gs, cid: String, club: String) -> void:
	var v := OldAssistants.opinion(gs, gs.coaches[cid])
	if v > OldAssistants.HOLDS_IT and v < OldAssistants.RATES_YOU:
		return
	_send(gs, "c:" + cid, "old_good" if v >= OldAssistants.RATES_YOU else "old_bad", "job", {"them": GameDB.club_name(club)})


## The season is over and trades are open: the flag you won, then a player of yours who has asked to
## go, then a manager whose young player got his games.
static func offseason(gs) -> void:
	if gs.season == null or str(gs.my_club) == "" or gs.honour_roll.is_empty():
		return
	var n := 0
	var r: Dictionary = gs.honour_roll[-1]
	if int(r.get("year", 0)) == int(gs.season_year) and str(r.get("premier", "")) == str(gs.my_club):
		var who := _coach(gs, str(r.get("runner_up", "")))
		n += int(who != "" and _send(gs, who, "flag", "flag", {}))
		n += int(_from_journalist(gs, "won_flag", "flag"))
	for id in gs.trade_requests:
		if n < MOST_AT_ONCE and str((gs.trade_requests[id] as Dictionary).get("club", "")) == str(gs.my_club):
			var p: Dictionary = gs.list_player(str(id))
			if not p.is_empty() and _from_journalist(gs, "wants_out", "asked", _him(p)):
				n += 1
				break
	if n < MOST_AT_ONCE:
		_from_log(gs, "kids", int(gs.season_year))


# ---------------------------------------------------------------------------
# You reply
# ---------------------------------------------------------------------------

## You pick reply `i` to his last text. He answers, and it moves what he thinks of you. Returns false
## when there is nothing to answer.
static func reply(gs, who: String, i: int) -> bool:
	var t := thread(gs, who)
	var ask: Dictionary = t.get("ask", {})
	if ask.is_empty() or i < 0 or i >= replies(gs, who).size():
		return false
	var r: Dictionary = bank()[str(ask["kind"])]["replies"][i]
	var facts: Dictionary = ask["facts"]
	t.erase("ask")
	t["new"] = false
	_put(gs, t, true, str(r["say"]).format(facts))
	_put(gs, t, false, str(r["back"]).format(facts))
	gs.phone["n"] = int(gs.phone.get("n", 0)) + 1
	t["at"] = int(gs.phone["n"])
	if who.begins_with("j:"):
		PhoneSocial.quoted(gs, who, str(ask["kind"]), i, facts)
	var why := str(r.get("why", "")).format(facts)
	if bool(r.get("fair", false)):
		var fair: Dictionary = gs.phone.get("fair", {})
		fair[str(facts["id"])] = int(gs.season_year)
		gs.phone["fair"] = fair
	if int(r.get("them", 0)) != 0:
		_feels(gs, who, int(r["them"]), why)
	if int(r.get("him", 0)) != 0:
		Opinion.change(gs.relations, Opinion.player_key(str(facts["id"])), int(r["him"]) * Opinion.PER_POINT,
				str(r.get("hwhy", why)).format(facts), int(gs.season_year), _when(gs))
	gs.mark_dirty()
	return true


## What you said moves what he thinks of you by `d`.
static func _feels(gs, who: String, d: int, why: String) -> void:
	var id := who.substr(2)
	match who.left(2):
		"m:":
			PlayerManagers.told(gs, id, d, why)
		"j:":
			gs._set_press_standing(id, clampi(gs.press_standing(id) + signi(d), MediaConference.STANDING_MIN, MediaConference.STANDING_MAX))
		"c:":
			var c: Dictionary = gs.coaches.get(id, {})
			if c.is_empty():
				return
			if gs.relations.has(OldAssistants.key(id)) or not OldAssistants.spell(gs, c).is_empty():
				OldAssistants.said(gs, id, d, "text", why, _when(gs))
			elif _club_of(gs, who) != "":
				ClubTies.texted(gs, _club_of(gs, who), float(d) * CLUB_POINT, why)


## Someone else has your job now (Heirs): a new coach has a new phone, with nobody's texts on it. What
## everyone has posted is there for anyone to read.
static func new_phone(gs) -> void:
	gs.phone = {"social": gs.phone["social"]} if gs.phone.has("social") else {}
