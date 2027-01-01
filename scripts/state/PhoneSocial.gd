class_name PhoneSocial
extends RefCounted
## Social on the coach's phone (TODO row 153; director 2027-01-01: posts from "All three and coaches
## and the official "ARD" account posting league news", all three being journalists, fans and players;
## real people can post made up lines: "Of course they can?"). The lines are data/phone/posts.json; the
## screens are scripts/ui/phone/PhoneScene.gd.
##
## Nobody posts about a thing that didn't happen in the career. What sets posts off: the week before
## Round 1, the Grand Final, the medals, where your club finished, a sacking, a new coach, a player who
## wants out, a trade, a signing, a retirement, the draft, a great's old number, a new rivalry, a move of
## yours to another club, and what you told a journalist by text (PhoneTexts.reply): he posts it, and the
## year after he remembers it. The same happens at every club, though your own club is always covered and
## only the biggest news is elsewhere (MOST).
##
## Each club has two fans who post for the whole career, one who believes and one who has had enough.
## You only read it: nothing here moves an opinion, a rating or a result.
##
## gs.phone["social"] = {"posts": [{"by", "name", "role", "club", "t", "re", "to", "y", "w", "n", "about",
## "me", "pic"}], oldest first, "n": posts so far, "seen": the last one you've read, "used": {lines: how often},
## "count": {"what": [year, how many]}, "said": {what you told a journalist: year}}. `re` and `to` are the name and the number of
## the post it answers. `by` is "ard",
## "j:<journalist>", "c:<cid>", "p:<player id>" or "f:<club>:<0 or 1>". A save without it has an empty feed.

## The lines and the fans.
const PATH := "res://data/phone/posts.json"
## Posts kept, the newest.
const KEEP := 120
## The league's own account.
const ARD := "ard"
## The fan who believes, and the one who has had enough.
const BELIEVER := 0
const GRUMBLER := 1
## How often in a season each kind of news is posted about clubs other than yours.
const MOST := {"trade": 4, "signed": 3, "retired": 2, "rivals": 2}
## And about your own.
const MOST_OURS := {"trade": 6, "signed": 5, "retired": 2, "wants_out": 2, "rivals": 2}
## A club's best this many players are its stars.
const STARS := 3
## Games that make a retirement news at another club, and at yours.
const GREAT_GAMES := 250
const OUR_GAMES := 100
## His opinion of you, out of 100, at which a player you trade is glad to go, and from which he thanks you.
const SOUR := 44
const FOND := 56
## How many people see an account's posts, for the numbers under them: the fewest and the most likes.
const REACH := {"ard": [4000, 19000], "j": [900, 7000], "c": [1200, 9000], "p": [800, 12000], "f": [3, 420]}

static var _bank := {}


## The lines, read once.
static func bank() -> Dictionary:
	if _bank.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_bank = parsed
	return _bank


# ---------------------------------------------------------------------------
# Reading it
# ---------------------------------------------------------------------------

## The feed, newest first: everyone's, only what is about `club`, or only what `by` posted.
static func feed(gs, club := "", by := "") -> Array:
	var out: Array = (_all(gs).get("posts", []) as Array).filter(func(p):
		return (club == "" or (p["about"] as Array).has(club)) and (by == "" or str(p["by"]) == by))
	out.reverse()
	return out


## Posts about you or your club since you last looked.
static func unread(gs) -> Array:
	var seen := int(_all(gs).get("seen", 0))
	return feed(gs).filter(func(p): return int(p["n"]) > seen and (p["about"] as Array).has(str(gs.my_club)))


## The feed as it is read, the newest talk first: [[post, its answers in order...], ...]. An answer whose
## post isn't among `posts` stands alone.
static func talks(posts: Array) -> Array:
	var out := []
	var at := {}
	for p in posts:
		at[int(p["n"])] = [p]
	for i in range(posts.size() - 1, -1, -1):
		var p: Dictionary = posts[i]
		if p.has("to") and at.has(int(p["to"])):
			(at[int(p["to"])] as Array).append(p)
	for p in posts:
		if not (p.has("to") and at.has(int(p["to"]))):
			out.append(at[int(p["n"])])
	return out


## A career saved before there was a feed: its first posts are about where it is now.
static func catch_up(gs) -> void:
	if not _on(gs) or not (_all(gs).get("posts", []) as Array).is_empty():
		return
	if gs.season_closed():
		season_end(gs)
	elif int(gs.season.round_index) == 0:
		season_start(gs)


## You opened the app.
static func opened(gs) -> void:
	var s := _all(gs)
	if int(s.get("seen", 0)) != int(s.get("n", 0)):
		s["seen"] = int(s.get("n", 0))
		gs.mark_dirty()


## The name an account goes by: "@kevpollard".
static func handle(p: Dictionary) -> String:
	var by := str(p["by"])
	if by == ARD:
		return "@ard"
	if by.begins_with("f:"):
		return "@" + str(_fan(by.get_slice(":", 1), int(by.get_slice(":", 2)))[1])
	var out := ""
	for ch in _plain(str(p["name"]).to_lower()):
		if (ch >= "a" and ch <= "z") or (ch >= "0" and ch <= "9"):
			out += ch
	return "@" + out


## Letters with their accents off.
static func _plain(s: String) -> String:
	for pair in [["áàâäãå", "a"], ["éèêë", "e"], ["íìîï", "i"], ["óòôöõø", "o"], ["úùûü", "u"], ["ñ", "n"], ["ç", "c"], ["ćč", "c"], ["šś", "s"], ["žź", "z"]]:
		for ch in str(pair[0]):
			s = s.replace(ch, str(pair[1]))
	return s


## The numbers under a post: [replies, shares, likes], the same every time it is read.
static func hits(gs, p: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("social|%d|%d" % [int(gs.career_seed), int(p["n"])])
	var span: Array = REACH[str(p["by"]).get_slice(":", 0)]
	# Most posts do modestly and a few go everywhere.
	var likes := int(lerpf(float(span[0]), float(span[1]), pow(rng.randf(), 2.0)))
	return [int(likes * rng.randf_range(0.03, 0.14)), int(likes * rng.randf_range(0.05, 0.2)), likes]


## A number as the app shows it: "318", "1.2k", "14k".
static func short(n: int) -> String:
	if n < 1000:
		return str(n)
	return "%.1fk" % (floorf(n / 100.0) / 10.0) if n < 10000 and n % 1000 >= 100 else "%dk" % (n / 1000)


# ---------------------------------------------------------------------------
# Posting
# ---------------------------------------------------------------------------

static func _all(gs) -> Dictionary:
	return gs.phone.get("social", {})


## The same to write in, made the first time.
static func _book(gs) -> Dictionary:
	if not (gs.phone.get("social") is Dictionary):
		gs.phone["social"] = {"posts": [], "n": 0, "seen": 0, "used": {}, "count": {}, "said": {}}
	return gs.phone["social"]


## Posts only go up while you have a club, or as you lose it.
static func _on(gs) -> bool:
	return gs.season != null and str(gs.my_club) != ""


## `by` posts a line of `key` from the bank, or `key` itself when it is no list there. Each list is used in
## turn, so a line comes back only after all the others. `re` is the post it answers, `about` the clubs it
## is about. Returns the post, {} when there was nobody to post it.
static func _post(gs, by: String, key: String, facts: Dictionary, about: Array, re := {}, pic := {}) -> Dictionary:
	if by == "":
		return {}
	var s := _book(gs)
	var line := key
	if bank().get(key) is Array:
		var lines: Array = bank()[key]
		if not (s["used"] as Dictionary).has(key):
			s["used"][key] = absi(hash("%d|%s" % [int(gs.career_seed), key])) % lines.size()
		line = str(lines[int(s["used"][key]) % lines.size()])
		s["used"][key] = (int(s["used"][key]) + 1) % lines.size()
	var text := _said(gs, by, line, facts)
	s["n"] = int(s["n"]) + 1
	var post := {"by": by, "name": _name(gs, by, facts), "role": _role(gs, by, facts), "club": _club(gs, by, facts),
			"t": text, "y": int(gs.season_year), "w": PhoneTexts._when(gs), "n": int(s["n"]),
			"about": about.filter(func(c): return str(c) != "")}
	if line.contains("{you}"):
		post["me"] = true
	if not re.is_empty():
		post["re"] = str(re["name"])
		post["to"] = int(re.get("to", re["n"]))
	if not pic.is_empty():
		post["pic"] = pic
	(s["posts"] as Array).append(post)
	while (s["posts"] as Array).size() > KEEP:
		(s["posts"] as Array).pop_front()
	gs.mark_dirty()
	return post


## `line` with its names filled in. The league's account gives every club its full name; people say "the
## Giants" and "the Bulldogs" (TradeRumours.PAPER_NAMES), and "a Giants player" ({club_adj}).
static func _said(gs, by: String, line: String, facts: Dictionary) -> String:
	var told := facts.duplicate()
	told["you"] = _you(gs)
	for key in ["club", "premier", "runner", "from", "other"]:
		if not told.has(key):
			continue
		told[key + "_adj"] = told[key]
		for code in TradeRumours.PAPER_NAMES:
			if GameDB.club_name(code) == str(told[key]):
				told[key] = _full(code) if by == ARD else TradeRumours.PAPER_NAMES[code]
				told[key + "_adj"] = str(told[key]).trim_prefix("the ")
	var text := line.format(told).strip_edges()
	for key in ["club_adj", "other_adj"]:
		if told.has(key) and str(told[key]).left(1) in ["A", "E", "I", "O", "U"]:
			text = text.replace(" a %s" % told[key], " an %s" % told[key])
	# "the" opens a sentence with a capital.
	for stop in [". ", "? ", ": \""]:
		text = text.replace(stop + "the ", stop + "The ")
	return text.left(1).to_upper() + text.substr(1)


## A club's full name inside a sentence: "the Western Bulldogs", and every other club as it is.
static func _full(code: String) -> String:
	return ("the " if code == "WBD" else "") + GameDB.club_name(code)


## Your name as other people post it; a save from before the coach had one says whose coach.
static func _you(gs) -> String:
	var n := str(gs.coach_name).strip_edges()
	return n if n != "" else "the %s coach" % GameDB.club_name(str(gs.my_club))


## Is there still room this season for news of this kind, about your club or another?
static func _room(gs, what: String, ours: bool) -> bool:
	var s := _book(gs)
	var key := what + ("|us" if ours else "")
	var c: Array = s["count"].get(key, [0, 0])
	var n := int(c[1]) if int(c[0]) == int(gs.season_year) else 0
	if n >= int((MOST_OURS if ours else MOST).get(what, 99)):
		return false
	s["count"][key] = [int(gs.season_year), n + 1]
	return true


# ---------------------------------------------------------------------------
# Who posts
# ---------------------------------------------------------------------------

static func _fan(club: String, which: int) -> Array:
	var all: Dictionary = bank().get("fans", {})
	if all.has(club):
		return all[club][which]
	# A club of the player's own making borrows its two from the others.
	var codes := all.keys()
	var row: Array = all[codes[absi(hash(club)) % codes.size()]]
	return [row[which][0], str(row[which][0]).to_lower().replace(" ", "") + club.to_lower()]


static func _fan_id(club: String, which: int) -> String:
	return "f:%s:%d" % [club, which] if club != "" else ""


static func _name(gs, by: String, facts: Dictionary) -> String:
	var id := by.substr(2)
	match by.left(2):
		"j:":
			return str((MediaConference.JOURNALISTS.get(id, {}) as Dictionary).get("name", ""))
		"c:":
			return GameDB.player_display_name(gs.coaches.get(id, {}))
		"p:":
			return str(facts.get("who", gs.season_player_name(id)))
		"f:":
			return str(_fan(id.get_slice(":", 0), int(id.get_slice(":", 1)))[0])
	return "ARD"


static func _role(gs, by: String, facts: Dictionary) -> String:
	var id := by.substr(2)
	match by.left(2):
		"j:":
			return "Journalist, %s" % str((MediaConference.JOURNALISTS.get(id, {}) as Dictionary).get("outlet", ""))
		"c:":
			return str(facts.get("role", "%s coach" % GameDB.club_name(_club(gs, by, facts))))
		"p:":
			return str(facts.get("role", "%s player" % GameDB.club_name(_club(gs, by, facts))))
		"f:":
			return "%s fan" % GameDB.club_name(id.get_slice(":", 0))
	return "Official league account"


## The club on his picture.
static func _club(gs, by: String, facts: Dictionary) -> String:
	match by.left(2):
		"f:":
			return by.get_slice(":", 1)
		"c:":
			return str(facts.get("code", (gs.coaches.get(by.substr(2), {}) as Dictionary).get("club", "")))
		"p:":
			return str(facts.get("code", ""))
	return ""


## A club's captain, or its best player when it has none.
static func _captain(gs, club: String) -> Dictionary:
	var list: Array = gs.season.lists.get(club, [])
	var ids := Captaincy.ids(gs.captaincy.get(club, {}), "captain")
	var best := {}
	for p in list:
		if ids.has(str(p["id"])):
			return p
		if best.is_empty() or int(Rating.ovr(p, 0)) > int(Rating.ovr(best, 0)):
			best = p
	return best


## What the lines say about a player at `club`: his name, his club and his account.
static func _him(p: Dictionary, club: String) -> Dictionary:
	var full := GameDB.player_display_name(p)
	return {"player": full, "first": full.get_slice(" ", 0), "who": full, "code": club, "club": GameDB.club_name(club)}


static func _pid(p: Dictionary) -> String:
	return "p:" + str(p["id"]) if not p.is_empty() else ""


## A close-up of him for a post (PhoneScene._shot).
static func _pic(kind: String, p: Dictionary, club: String, against: String) -> Dictionary:
	return {"kind": kind, "id": str(p["id"]), "num": int(p.get("num", 1)), "club": club, "vs": against} if not p.is_empty() else {}


## Is `p` one of the best few at `club`, on its list or just off it?
static func _star(gs, club: String, p: Dictionary) -> bool:
	return ClubRivals.is_star(gs, club, p)


## "one game", "22 games".
static func _games(n: int) -> String:
	return PhoneTexts._games(n)


## "a flag", "two flags".
static func _flags(n: int) -> String:
	return "a flag" if n == 1 else "%s flags" % (str(PhoneTexts.WORDS[n]) if n < PhoneTexts.WORDS.size() else str(n))


## The flags you have won at the club you coach.
static func _your_flags(gs) -> int:
	return (gs.honour_roll as Array).filter(func(r): return str(r.get("premier", "")) == str(gs.my_club) \
			and str(r.get("my_club", "")) == str(gs.my_club)).size()


## Who won the flag in `year`: in the career, or before it. "" when nothing says.
static func _premier(gs, year: int) -> String:
	for r in gs.honour_roll:
		if int(r.get("year", 0)) == year:
			return str(r.get("premier", ""))
	for code in ClubHistory.table():
		if (ClubHistory.table()[code]["years"] as Array).has(year):
			return str(code)
	return ""


# ---------------------------------------------------------------------------
# What sets a post off
# ---------------------------------------------------------------------------

## A season is about to start: the league, then a journalist on your club's last season, and an answer.
static func season_start(gs) -> void:
	if not _on(gs):
		return
	var me := str(gs.my_club)
	var facts := {"club": GameDB.club_name(me), "year": int(gs.season_year)}
	var champs := _premier(gs, int(gs.season_year) - 1)
	facts["premier"] = GameDB.club_name(champs) if champs != "" else ""
	_post(gs, ARD, "start" if champs != "" else "start_plain", facts, [champs])
	var row := PhoneTexts._season_row(gs, int(gs.season_year) - 1)
	var went := PhoneTexts._went(row)
	if went == "":
		if int(gs.my_first_season) == int(gs.season_year):
			new_job(gs, "", me)
		return
	var before := PhoneTexts._season_row(gs, int(gs.season_year) - 2)
	facts.merge({"pos": gs.ordinal(int(row["pos"])), "games": _games(int(row["w"])), "year1": int(row["year"])})
	var flags := _your_flags(gs)
	facts["flags"] = _flags(flags)
	if not before.is_empty() and absi(int(row["w"]) - int(before["w"])) >= PhoneTexts.SWING:
		facts.merge({"games0": _games(int(before["w"])), "year0": int(before["year"])})
		if int(row["w"]) < int(before["w"]):
			var kev := _post(gs, "j:bogan", "fell", facts, [me])
			_post(gs, _fan_id(me, BELIEVER), "fell_reply_flags" if flags > 0 else "fell_reply", facts, [me], kev)
			_from_captain(gs, me, "bad_player", facts)
		else:
			var dev := _post(gs, "j:stats", "rose", facts, [me])
			_post(gs, _fan_id(me, GRUMBLER), "rose_reply", facts, [me], dev)
	elif went == "bad":
		_post(gs, "j:muckraker", "bad", facts, [me])
		_from_captain(gs, me, "bad_player", facts)
	elif went == "good":
		var trish := _post(gs, "j:sycophant", "good_premier" if champs == me else "good", facts, [me])
		_post(gs, _fan_id(me, GRUMBLER), "good_reply", facts, [me], trish)
	else:
		_post(gs, "j:philosopher", "even", facts, [me])
		_post(gs, _fan_id(me, BELIEVER), "even_reply", facts, [me])


static func _from_captain(gs, club: String, key: String, facts: Dictionary, re := {}) -> Dictionary:
	var p := _captain(gs, club)
	var told := facts.duplicate()
	if not p.is_empty():
		told.merge(_him(p, club), true)
	return _post(gs, _pid(p), key, told, [club], re)


## You take over `to`, from `from` ("" when this is your first club).
static func new_job(gs, from: String, to: String) -> void:
	if str(gs.coach_name).strip_edges() == "":
		return
	var facts := {"club": GameDB.club_name(to), "from": GameDB.club_name(from) if from != "" else ""}
	var ard := _post(gs, ARD, "new_coach", facts, [to])
	_post(gs, _fan_id(to, BELIEVER), "new_coach_believer", facts, [to], ard)
	_post(gs, _fan_id(to, GRUMBLER), "new_coach_grumbler", facts, [to], ard)


## The club you left, as you go: you walked out on it, or it sacked you.
static func you_left(gs, from: String, to: String, sacked: bool) -> void:
	new_job(gs, from, to)
	if str(gs.coach_name).strip_edges() == "" or from == "":
		return
	var facts := {"club": GameDB.club_name(to), "from": GameDB.club_name(from)}
	_post(gs, _fan_id(from, BELIEVER if sacked else GRUMBLER), "sacked_goodbye" if sacked else "walked_out", facts, [to, from])


## The season is over, before anyone changes clubs: the medals, the flag, last place and your club's year.
static func season_end(gs) -> void:
	if not _on(gs) or gs.honour_roll.is_empty():
		return
	var r: Dictionary = gs.honour_roll[-1]
	if int(r.get("year", 0)) != int(gs.season_year):
		return
	_medals(gs, r)
	_grand_final(gs, r)
	var order: Array = r.get("ladder_order", [])
	if not order.is_empty():
		var last := str(order[-1])
		var facts := {"club": GameDB.club_name(last)}
		var sad := _post(gs, _fan_id(last, GRUMBLER), "last", facts, [last])
		_post(gs, _fan_id(last, BELIEVER), "last_reply", facts, [last], sad)
	_your_year(gs, r)
	if gs.is_sacked():
		_sacked_you(gs)


static func _medals(gs, r: Dictionary) -> void:
	var me := str(gs.my_club)
	for row in [["rising_star", "Rising Star award"], ["coleman", "Coleman Medal"], ["brownlow", "Brownlow Medal"]]:
		var won: Array = r.get(row[0], [])
		if won.is_empty():
			continue
		var club := str(won[0].get("club", ""))
		var p: Dictionary = gs._find_player(str(won[0].get("id", "")))
		if p.is_empty() or club == "":
			continue
		var facts := _him(p, club)
		facts.merge({"year": int(gs.season_year), "medal": str(row[1]), "n": int(won[0].get("goals" if row[0] == "coleman" else "votes", 0))})
		if won.size() > 1:
			var names := PackedStringArray(won.map(func(w): return "%s of %s" % [gs.award_name(w), GameDB.club_name(str(w["club"]))]))
			var told := facts.duplicate()
			told["player"] = ClubMoves._and_list(names)
			_post(gs, ARD, "brownlow_shared", told, won.map(func(w): return str(w["club"])))
			continue
		var ard := _post(gs, ARD, str(row[0]), facts, [club], {}, _pic("after_siren", p, club, _other(gs, club)) if row[0] == "coleman" else {})
		if row[0] == "brownlow":
			_post(gs, _pid(p), "brownlow_player", facts, [club])
			_post(gs, _fan_id(club, BELIEVER), "brownlow_fan", facts, [club], ard)
		elif club == me:
			_post(gs, _pid(p), "medal_player", facts, [club])


## Any other club, for a picture's opposition.
static func _other(gs, club: String) -> String:
	for code in gs.season.lists:
		if str(code) != club:
			return str(code)
	return ""


static func _grand_final(gs, r: Dictionary) -> void:
	var me := str(gs.my_club)
	var won := str(r.get("premier", ""))
	var lost := str(r.get("runner_up", ""))
	var res: Dictionary = gs._grand_final_result()
	var score: Array = res.get("score", [])
	if won == "" or lost == "" or score.size() < 2:
		return
	var by := absi(int(score[0]) - int(score[1]))
	var facts := {"year": int(gs.season_year), "premier": GameDB.club_name(won), "runner": GameDB.club_name(lost),
			"margin": "%d point%s" % [by, "" if by == 1 else "s"], "history": _history(gs, won), "club": GameDB.club_name(won)}
	var captain := _captain(gs, won)
	var best: Array = r.get("norm_smith", [])
	var star: Dictionary = gs._find_player(str(best[0].get("id", ""))) if not best.is_empty() else {}
	var ard := _post(gs, ARD, "flag", facts, [won, lost], {}, _pic("speccy_front", captain if star.is_empty() else star, won, lost))
	if not star.is_empty():
		var told := facts.duplicate()
		var club := str(best[0].get("club", won))
		told.merge(_him(star, club), true)
		_post(gs, ARD, "norm_smith", told, [club])
	_post(gs, _fan_id(lost, GRUMBLER), "flag_loser", facts, [lost], ard)
	_post(gs, _fan_id(won, BELIEVER), "flag_believer", facts, [won], ard)
	_from_captain(gs, won, "flag_player", facts)
	if won == me:
		_post(gs, "j:philosopher", "flag_you", facts, [won])
	else:
		var cid := str(ClubMoves._senior_coach(gs, won).get("cid", ""))
		_post(gs, "c:" + cid if cid != "" else "", "flag_coach", facts, [won])


## One sentence on the premiers' other flags, "" when there is nothing to say.
static func _history(gs, club: String) -> String:
	var year := int(gs.season_year)
	var rec := ClubStories.flag_record(club, year, gs.honour_roll)
	var flags: Dictionary = rec["flags"]
	if flags.is_empty():
		return "It's the first flag the club has ever won." if bool(rec["known"]) else ""
	var run := 1
	while flags.has(year - run):
		run += 1
	if run > 1:
		return "That's %s in a row." % _flags(run)
	return "Their last flag was in %d." % int(rec["last_flag"]) if year - int(rec["last_flag"]) >= ClubStories.DROUGHT_YEARS else ""


## How your club went, unless it won the flag or came last, and what a journalist remembers you saying.
static func _your_year(gs, r: Dictionary) -> void:
	var me := str(gs.my_club)
	var row := PhoneTexts._season_row(gs, int(gs.season_year))
	if row.is_empty() or int(row["pos"]) < 1:
		return
	var won := str(r.get("premier", "")) == me
	var facts := {"club": GameDB.club_name(me), "pos": gs.ordinal(int(row["pos"])), "games": _games(int(row["w"]))}
	var said: Dictionary = _all(gs).get("said", {})
	if int(said.get("again", 0)) == int(gs.season_year) - 1:
		_post(gs, "j:bogan", "said_again_won" if won else "said_again_lost", facts, [me])
	if int(said.get("tip", 0)) == int(gs.season_year):
		_post(gs, "j:sycophant", "said_tip_won" if won else "said_tip_lost", facts, [me])
	if won or int(row["pos"]) == int(row["of"]):
		return
	var before := PhoneTexts._season_row(gs, int(gs.season_year) - 1)
	var key := "year_first"
	if not before.is_empty():
		facts["games0"] = _games(int(before["w"]))
		key = "year_same" if int(before["w"]) == int(row["w"]) else "year_more"
	_post(gs, "j:stats", key, facts, [me])
	var went := PhoneTexts._went(row)
	if went != "even" and not gs.is_sacked():
		_post(gs, _fan_id(me, BELIEVER if went == "good" else GRUMBLER), "year_" + went, facts, [me])


static func _sacked_you(gs) -> void:
	var me := str(gs.my_club)
	var flags := _your_flags(gs)
	var facts := {"club": GameDB.club_name(me), "flags": _flags(flags)}
	var ard := _post(gs, ARD, "sacked_you", facts, [me])
	_post(gs, "j:muckraker", "sacked_you_press", facts, [me])
	_post(gs, _fan_id(me, GRUMBLER), "sacked_you_grumbler", facts, [me], ard)
	_post(gs, _fan_id(me, BELIEVER), "sacked_you_believer_flags" if flags > 0 else "sacked_you_believer", facts, [me], ard)
	# The player who thinks the most of you, when he thinks enough.
	var fond := {}
	var most := FOND
	for p in gs.season.lists.get(me, []):
		var v := Opinion.opinion(Opinion.value(gs.relations, Opinion.player_key(str(p["id"]))))
		if v > most:
			most = v
			fond = p
	if not fond.is_empty():
		var told := facts.duplicate()
		told.merge(_him(fond, me), true)
		_post(gs, _pid(fond), "sacked_you_player", told, [me])


## Every other club with a new senior coach, against `before` ({club: cid}, OldAssistants.senior_coaches).
static func coaches_moved(gs, before: Dictionary) -> void:
	if not _on(gs):
		return
	var now := OldAssistants.senior_coaches(gs)
	var turn := 0
	for code in now:
		var cid := str(now[code])
		var was := str(before.get(code, ""))
		if str(code) == str(gs.my_club) or was == cid:
			continue
		var old: Dictionary = gs.coaches.get(was, {})
		var facts := {"club": GameDB.club_name(str(code)), "new": GameDB.player_display_name(gs.coaches[cid])}
		var key := "coach_new"
		if not old.is_empty():
			facts["old"] = GameDB.player_display_name(old)
			key = "coach_left"
			if str(old.get("status", "")) == "retired":
				key = "coach_retired"
			elif int((old.get("sacked_by", {}) as Dictionary).get(code, 0)) == int(gs.season_year):
				key = "coach_sacked"
		var ard := _post(gs, ARD, key, facts, [code])
		if not old.is_empty() and key != "coach_left":
			var told := facts.duplicate()
			told.merge({"code": str(code), "role": "Former %s coach" % facts["club"]})
			_post(gs, "c:" + was, "coach_retires" if key == "coach_retired" else "coach_goodbye", told, [code])
		# The new coach says hello at one club, a fan at the next.
		if turn % 2 == 0:
			_post(gs, "c:" + cid, "coach_hello", facts, [code])
		elif facts.has("old"):
			_post(gs, _fan_id(str(code), GRUMBLER), "coach_hello_fan", facts, [code], ard)
		turn += 1


## Trades are open: your players who have asked to go.
static func offseason(gs) -> void:
	if not _on(gs):
		return
	var me := str(gs.my_club)
	var men: Array = gs.trade_requests.keys().filter(func(id): return str((gs.trade_requests[id] as Dictionary).get("club", "")) == me) \
			.map(func(id): return gs.list_player(str(id))).filter(func(p): return not p.is_empty())
	men.sort_custom(func(a, b): return int(Rating.ovr(a, 0)) > int(Rating.ovr(b, 0)))
	for p in men:
		if not _room(gs, "wants_out", true):
			return
		var facts := _him(p, me)
		var gary := _post(gs, "j:muckraker", "wants_out", facts, [me])
		_post(gs, _fan_id(me, BELIEVER if _star(gs, me, p) else GRUMBLER),
				"wants_out_believer" if _star(gs, me, p) else "wants_out_grumbler", facts, [me], gary)


## Clubs `a` and `b` have traded, every trade in the league: yours are posted, and elsewhere a star's.
static func traded(gs, a: String, b: String, a_gives: Array, b_gives: Array) -> void:
	if not _on(gs):
		return
	var me := str(gs.my_club)
	var ours := me in [a, b]
	# Told from your side, or from the club that lost the best player.
	var from := a
	var gave := a_gives
	var got := b_gives
	var best := {}
	for side in [[a, a_gives], [b, b_gives]]:
		for p in side[1]:
			if not Contracts.is_pick(p) and (best.is_empty() or int(Rating.ovr(p, 0)) > int(Rating.ovr(best, 0))):
				best = p
				from = str(side[0])
	if best.is_empty():
		return
	if ours:
		from = me
	if from == b:
		gave = b_gives
		got = a_gives
	var to := b if from == a else a
	if not ours and not _star(gs, from, best) or not _room(gs, "trade", ours):
		return
	var facts := {"club": GameDB.club_name(from), "other": GameDB.club_name(to), "gave": _assets(gave, from), "got": _assets(got, from)}
	var ard := _post(gs, ARD, "trade", facts, [from, to])
	if not ours:
		var told := _him(best, from)
		_post(gs, _fan_id(from, GRUMBLER), "trade_lost_star", told, [from], ard)
		told = _him(best, to)
		_post(gs, _pid(best), "trade_hello", told, [to])
		return
	var gone := _best(gave)
	var come := _best(got)
	if not gone.is_empty():
		var told := _him(gone, me)
		var games := _games_at(gone, me)
		told.merge({"games": _games(games), "code": to, "role": "%s player" % GameDB.club_name(to)}, true)
		if Opinion.opinion(Opinion.value(gs.relations, Opinion.player_key(str(gone["id"])))) <= SOUR:
			_post(gs, _pid(gone), "trade_bye_sour", told, [me])
		elif games > 0:
			_post(gs, _pid(gone), "trade_bye", told, [me])
		if _star(gs, me, gone):
			_post(gs, _fan_id(me, GRUMBLER), "trade_lost_star", told, [me], ard)
	if not come.is_empty():
		var told := _him(come, me)
		_post(gs, _pid(come), "trade_hello", told, [me])
		if _star(gs, me, come):
			_post(gs, _fan_id(me, BELIEVER), "trade_got_star", told, [me], ard)


## The best player among what one side gave, {} when it was all picks.
static func _best(assets: Array) -> Dictionary:
	var out := {}
	for p in assets:
		if not Contracts.is_pick(p) and (out.is_empty() or int(Rating.ovr(p, 0)) > int(Rating.ovr(out, 0))):
			out = p
	return out


## Players and picks by name, as the post about `club` says them: "Sam Hill and their first-round pick in
## the 2042 draft".
static func _assets(assets: Array, club: String) -> String:
	var out := PackedStringArray()
	# The players first, then the picks.
	for x in assets.filter(func(a): return not Contracts.is_pick(a)) + assets.filter(func(a): return Contracts.is_pick(a)):
		if Contracts.is_pick(x):
			var whose := "their" if str(x["origin"]) == club else CopyRules.possessive(_full(str(x["origin"])))
			out.append("%s %s-round pick in the %d draft" % [whose, ["first", "second", "third", "fourth"][clampi(int(x["round"]) - 1, 0, 3)], int(x["year"])])
		else:
			out.append(GameDB.player_display_name(x))
	return ClubMoves._and_list(out)


## The games he has played for one club.
static func _games_at(p: Dictionary, club: String) -> int:
	var n := 0
	for s in Career.of(p).get("stints", []):
		if str(s[0]) == club:
			n += int(s[3])
	return n


## `p` has signed with `club` out of free agency, from `from` ("" when he had no club).
static func signed(gs, p: Dictionary, from: String, club: String) -> void:
	if not _on(gs) or from == club:
		return
	var me := str(gs.my_club)
	var ours := me in [from, club]
	var star := _star(gs, club, p)
	if not star or not _room(gs, "signed", ours):
		return
	var facts := _him(p, club)
	facts["from"] = GameDB.club_name(from) if from != "" else ""
	var ard := _post(gs, ARD, "signed" if from != "" else "signed_new", facts, [from, club])
	_post(gs, _pid(p), "trade_hello", facts, [club])
	if from != "":
		_post(gs, _fan_id(from, GRUMBLER), "signed_lost", facts, [from], ard)


## The players whose careers have just ended: [{"id", "club"}], each still whole in `listed`.
static func retired(gs, gone: Array, listed: Dictionary) -> void:
	if not _on(gs):
		return
	var me := str(gs.my_club)
	var rows := []
	for r in gone:
		var p: Dictionary = listed.get(str(r.get("id", "")), {})
		var games := int(Career.of(p).get("games", 0))
		if not p.is_empty() and Career.complete(p) and games >= (OUR_GAMES if str(r.get("club", "")) == me else GREAT_GAMES):
			rows.append([games, p, str(r["club"])])
	rows.sort_custom(func(x, y): return int(x[0]) > int(y[0]) if int(x[0]) != int(y[0]) else str(x[1]["id"]) < str(y[1]["id"]))
	for row in rows:
		var club: String = row[2]
		if not _room(gs, "retired", club == me):
			continue
		var facts := _him(row[1], club)
		var goals := int(Career.of(row[1]).get("goals", 0))
		facts["games"] = _games(int(row[0]))
		facts["goals"] = "%s goal%s" % [str(PhoneTexts.WORDS[goals]) if goals < PhoneTexts.WORDS.size() else str(goals), "" if goals == 1 else "s"]
		facts["role"] = "Former %s player" % GameDB.club_name(club)
		var ard := _post(gs, ARD, "retired", facts, [club])
		_post(gs, _pid(row[1]), "retired_player", facts, [club])
		if club == me or int(row[0]) >= GREAT_GAMES:
			_post(gs, _fan_id(club, BELIEVER), "retired_fan", facts, [club], ard)


## The National Draft is done: the first pick of all, and yours.
static func draft_night(gs, history: Array) -> void:
	if not _on(gs):
		return
	var me := str(gs.my_club)
	var rows := history.filter(func(e): return str(e.get("player_id", "")) != "")
	rows.sort_custom(func(x, y): return int(x["pick"]) < int(y["pick"]))
	if rows.is_empty():
		return
	var mine := rows.filter(func(e): return str(e["club"]) == me)
	for e in ([rows[0]] if mine.is_empty() or mine[0] == rows[0] else [rows[0], mine[0]]):
		var club := str(e["club"])
		var p: Dictionary = gs._any_player(str(e["player_id"]))
		if p.is_empty():
			for q in gs.league_lists.get(club, []):
				if str(q["id"]) == str(e["player_id"]):
					p = q
		if p.is_empty():
			continue
		var facts := _him(p, club)
		facts.merge({"year": int(gs.season_year), "n": int(e["pick"])})
		var ard := _post(gs, ARD, "draft_one" if int(e["pick"]) == 1 else "draft_mine", facts, [club])
		var dad: Array = (p.get("family", []) as Array).filter(func(t): return str(t.get("relation", "")) == "son of" and str(t.get("club", "")) == club)
		_post(gs, _pid(p), "draft_kid" if dad.is_empty() else "draft_son", facts, [club])
		if club == me:
			_post(gs, _fan_id(me, BELIEVER), "draft_fan", facts, [club], ard)


## A kid of yours has a great's old number (GreatNumbers.give).
static func great_number(gs, p: Dictionary, great: String) -> void:
	if not _on(gs):
		return
	var me := str(gs.my_club)
	var facts := _him(p, me)
	facts.merge({"great": great, "n": int(p.get("num", 0))})
	var kid := _post(gs, _pid(p), "great_number", facts, [me])
	_post(gs, _fan_id(me, GRUMBLER), "great_number_fan", facts, [me], kid)


## Two clubs are rivals from today (ClubRivals).
static func rivals(gs, a: String, b: String) -> void:
	if not _on(gs) or not _room(gs, "rivals", str(gs.my_club) in [a, b]):
		return
	var facts := {"club": GameDB.club_name(a), "other": GameDB.club_name(b)}
	var kev := _post(gs, "j:bogan", "rivals", facts, [a, b])
	var first := _post(gs, _fan_id(a, GRUMBLER), "rivals_a", facts, [a, b], kev)
	_post(gs, _fan_id(b, BELIEVER), "rivals_b", facts, [a, b], first)


## You answered a journalist's text with reply `i`: he posts it, and someone answers him. An answer to last
## season's text is old news, and nobody posts it.
static func quoted(gs, who: String, kind: String, i: int, told: Dictionary) -> void:
	var all: Array = (bank().get("quoted", {}) as Dictionary).get(kind, [])
	if not _on(gs) or i >= all.size() or int(told.get("year", 0)) != int(gs.season_year):
		return
	var me := str(gs.my_club)
	var facts := told.duplicate()
	facts["club"] = GameDB.club_name(me)
	var said := _post(gs, who, str(all[i]["t"]), facts, [me])
	for k in [["believer", BELIEVER], ["grumbler", GRUMBLER]]:
		if (all[i] as Dictionary).has(k[0]):
			_post(gs, _fan_id(me, int(k[1])), str(all[i][k[0]]), facts, [me], said)
	if (all[i] as Dictionary).has("player"):
		var p: Dictionary = gs.list_player(str(told.get("id", "")))
		if not p.is_empty():
			facts.merge(_him(p, me), true)
			_post(gs, _pid(p), str(all[i]["player"]), facts, [me], said)
	# What he'll bring up again once the season is over.
	var keep := {"won_flag|1": "again", "tip_flag|0": "tip"}
	if keep.has("%s|%d" % [kind, i]):
		(_all(gs)["said"] as Dictionary)[keep["%s|%d" % [kind, i]]] = int(gs.season_year)
