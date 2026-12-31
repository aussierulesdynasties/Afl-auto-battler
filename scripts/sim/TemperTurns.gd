class_name TemperTurns
extends RefCounted
## What a coach does to a player can change who he is (director 2026-12-31).
## A temperament (Temperament.gd) is given to him once; from there each of the
## eight has one turn, five for the worse and three for the better, and only
## something that happened in this career brings it on: a broken word, a final he
## missed, the captaincy taken off him, a want that soured twice, or years of
## being treated well. There is no undo: a Clubman who turned Mercenary comes
## back only by a Mercenary's own turn.
##
## The rules, sizes and words are data/relations/turns.json. Every club's players
## are read the same way; a rival coach makes no promises, so only yours turn
## over a broken word.
##
## When: a broken word waits on the player (p["turn_try"]) until the week is
## dealt (week) or the season closes, so what it costs him is sized by the man
## it was done to. A final and the captaincy are judged as they happen; the rest
## when the season closes (season_end).
##
## A turn is kept on his career facts (CareerFacts, kind "turn": d what he was,
## out what he became, a seventh column with why and who coached him), so his
## sheet can always say when and why. Nothing here reaches MatchSim.

## The rules file.
const PATH := "res://data/relations/turns.json"
## The career facts' kind.
const KIND := "turn"
## The causes a turn can have.
const CAUSES := ["word", "final", "captaincy", "soured", "years", "leads", "regular"]
## Broken words since the last week was dealt, on the player.
const TRY := "turn_try"
## The season his ambition last soured, on the player.
const SOURED := "turn_soured"
## His run as a club leader, on the player: {"club", "y": last season, "n": seasons}.
const LED := "turn_led"
## The turn whose card you have not seen yet, on the player.
const CARD := "turn_card"
## A turn's card is this and what he was.
const CARD_PREFIX := "turn_"
## You, as the coach of a player who turned.
const YOU := "you"
## When a turn at the season's close happened, as the record says it.
const OFFSEASON := "Off-season"
## How the sentence before a risky call opens, by what it risks.
const RISKS := {"word": "If you break your promise to %s", "final": "If you leave %s out of this final",
		"captaincy": "If you take the captaincy off %s"}
## How a broken word reads in his opinion's reasons (GameState, Promises).
const WORD_OPENS := ["You promised him ", "You broke your word on his ", "You took the armband you'd promised him"]

static var _cfg: Dictionary = {}


## The rules file's data, read once; empty when unreadable.
static func cfg() -> Dictionary:
	if _cfg.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		_cfg = parsed if parsed is Dictionary else {}
	return _cfg


## Forgets the loaded rules, so the next read loads the file again.
static func reload() -> void:
	_cfg = {}


## The turn of the temperament `from`, or {}.
static func rule(from: String) -> Dictionary:
	return (cfg().get("turns", {}) as Dictionary).get(from, {})


## What is wrong with the file, one line each ([] when nothing is).
static func check_file(c: Dictionary) -> Array:
	var bad := []
	for k in ["young_age", "young_one_in", "one_in", "gap_seasons", "final_games", "regular_games", "leaders_max", "news_ovr"]:
		if int(c.get(k, 0)) <= 0:
			bad.append("%s must be above 0" % k)
	var turns: Dictionary = c.get("turns", {})
	for t in Temperament.keys():
		if not turns.has(t):
			bad.append("%s: no turn" % t)
	for from in turns:
		var r: Dictionary = turns[from]
		if not Temperament.is_key(str(from)) or not Temperament.is_key(str(r.get("to", ""))) or str(r.get("to", "")) == str(from):
			bad.append("%s: turns into '%s'" % [from, r.get("to", "")])
		if not CAUSES.has(str(r.get("cause", ""))):
			bad.append("%s: unknown cause '%s'" % [from, r.get("cause", "")])
		if ["now", "now_theirs"].any(func(k): return str((c.get(k, {}) as Dictionary).get(str(r.get("to", "")), "")) == ""):
			bad.append("%s: nothing says what he is now" % from)
		if str(r.get("warn", "")) == "":
			bad.append("%s: no warning" % from)
		if str(r.get("cause", "")) != "word" and (str(r.get("why", "")) == "" or str(r.get("why_theirs", "")) == ""):
			bad.append("%s: no reason" % from)
	return bad


# ---------------------------------------------------------------------------
# The odds
# ---------------------------------------------------------------------------

## He turns 1 time in this many.
static func one_in(p: Dictionary) -> int:
	return int(cfg().get("young_one_in" if int(p.get("age", 25)) <= int(cfg().get("young_age", 22)) else "one_in", 6))


## Whether this moment turns him: the same answer however often it is asked, so
## a reload or taking the captaincy off him twice never rolls again.
static func hits(p: Dictionary, year: int, cause: String, moment: String, career_seed: int) -> bool:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([career_seed, year, "turn", cause, moment, str(p.get("id", ""))])
	return rng.randi_range(1, maxi(1, one_in(p))) == 1


# ---------------------------------------------------------------------------
# His turns so far
# ---------------------------------------------------------------------------

## Every turn he has had, oldest first: {"y", "at", "club", "from", "to", "why", "coach"}.
static func all(store: Dictionary, id: String) -> Array:
	var out := []
	var rows = store.get(id, [])
	for r in (rows if rows is Array else []):
		if str(r[CareerFacts.K]) != KIND:
			continue
		var more: Dictionary = r[CareerFacts.MORE] if r.size() > CareerFacts.MORE else {}
		out.append({"y": int(r[CareerFacts.Y]), "at": str(r[CareerFacts.AT]), "club": str(r[CareerFacts.CLUB]),
				"from": str(r[CareerFacts.D]), "to": str(r[CareerFacts.OUT]), "why": str(more.get("why", "")),
				"coach": str(more.get("coach", ""))})
	return out


## Whether he turned too lately to turn again.
static func settled(store: Dictionary, id: String, year: int) -> bool:
	var had := all(store, id)
	return not had.is_empty() and year - int(had.back()["y"]) < int(cfg().get("gap_seasons", 3))


## The temperament of his that `cause` can turn now, or "". `leaders`: how many
## Leaders his club has.
static func open_to(store: Dictionary, p: Dictionary, cause: String, year: int, leaders := 0) -> String:
	if settled(store, str(p.get("id", "")), year):
		return ""
	for from in Temperament.of(p):
		var r := rule(str(from))
		if str(r.get("cause", "")) != cause or Temperament.has(p, str(r["to"])):
			continue
		if str(r["to"]) == "leader" and leaders >= int(cfg().get("leaders_max", 5)):
			continue
		return str(from)
	return ""


## His temperaments once `from` has turned into `to`: `to` takes its place, and
## one that never sits with `to` goes with it.
static func turned(have: Array, from: String, to: String) -> Array:
	var out := []
	for k in have:
		var now := to if str(k) == from else str(k)
		if now != to and (Temperament.clashes(to).has(now) or Temperament.clashes(now).has(to)):
			continue
		if not out.has(now):
			out.append(now)
	return out


# ---------------------------------------------------------------------------
# What brings it on
# ---------------------------------------------------------------------------

## You broke your word to him (Promises.settle): judged when the week is dealt.
static func word_broken(p: Dictionary) -> void:
	p[TRY] = int(p.get(TRY, 0)) + 1


## How many times you have broken your word to him, and the last one in words.
static func words_broken(rel: Dictionary, id: String) -> Dictionary:
	var n := 0
	var last := ""
	for r in Opinion.reasons(rel, Opinion.player_key(id)):
		if int(r.get("d", 0)) >= 0:
			continue
		for open in WORD_OPENS:
			if str(r.get("why", "")).begins_with(str(open)):
				n += 1
				if last == "":
					last = str(r["why"])
				break
	return {"n": n, "last": last}


## Before the week's cards are dealt: every word you broke since the last one.
static func week(gs) -> void:
	for p in gs.my_list:
		_judge_word(gs, p, str(gs.my_club), str(gs.last_label))


## Judges the words broken to him since they were last judged.
static func _judge_word(gs, p: Dictionary, club: String, when: String) -> void:
	if not p.has(TRY):
		return
	p.erase(TRY)
	var id := str(p["id"])
	var from := open_to(gs.career_facts, p, "word", int(gs.season_year))
	if from == "":
		return
	var w := words_broken(gs.relations, id)
	if int(w["n"]) < int(rule(from).get("times", 1)):
		return
	if hits(p, int(gs.season_year), "word", str(w["n"]), int(gs.career_seed)):
		_turn(gs, p, club, from, broken_text(str(w["last"])), when)


## A fit man left out of a final (GameState._opinion_after_round, every club): a
## regular that season, not one of the men who were never going to play.
static func left_out_of_final(gs, p: Dictionary, club: String) -> void:
	if int(gs.season_games(str(p["id"]))) >= int(cfg().get("final_games", 10)):
		_try(gs, p, club, "final", str(gs.last_label), str(gs.last_label))


## The captaincy was taken off him (your call, or a rival's).
static func lost_captaincy(gs, p: Dictionary, club: String, when: String) -> void:
	_try(gs, p, club, "captaincy", "", when)


## The season is over, before anyone leaves: what a whole season, or several,
## has made of every club's players. After Ambitions.season_end, which settles
## what each man wanted.
static func season_end(gs) -> void:
	var year := int(gs.season_year)
	for code in gs.season.lists:
		var club := str(code)
		var rec: Dictionary = gs.captaincy_record(club)
		for p in gs.season.lists[code]:
			_judge_word(gs, p, club, OFFSEASON)
			if Ambitions.soured(p, year):
				if int(p.get(SOURED, 0)) == year - 1:
					_try(gs, p, club, "soured", "", OFFSEASON)
				p[SOURED] = year
			if Captaincy.is_named(rec, str(p["id"])):
				var run: Dictionary = p.get(LED, {})
				var on := str(run.get("club", "")) == club and int(run.get("y", 0)) == year - 1
				p[LED] = {"club": club, "y": year, "n": (int(run.get("n", 0)) + 1) if on else 1}
			for cause in ["years", "leads", "regular"]:
				if _earned(gs, p, club, cause):
					_try(gs, p, club, cause, "", OFFSEASON)


## Whether he has met what a turn for the better asks: the seasons, and what he
## thinks of his coach.
static func _earned(gs, p: Dictionary, club: String, cause: String) -> bool:
	var year := int(gs.season_year)
	var from := open_to(gs.career_facts, p, cause, year)
	if from == "":
		return false
	var r := rule(from)
	match cause:
		"years":
			if years_at(p, club, year) < int(r.get("years", 5)):
				return false
		"leads":
			var run: Dictionary = p.get(LED, {})
			if int(run.get("y", 0)) != year or int(run.get("n", 0)) < int(r.get("seasons", 2)):
				return false
		"regular":
			if not regular(p, club, year, int(gs.season_games(str(p["id"]))), int(r.get("seasons", 3))):
				return false
	return Opinion.coach_opinion(gs.relations, Opinion.player_key(str(p["id"])), club == str(gs.my_club)) >= int(r.get("opinion", 0))


## Seasons at `club` in his spell there now, this one included; 0 before he has played for it.
static func years_at(p: Dictionary, club: String, year: int) -> int:
	var stints: Array = Career.of(p).get("stints", [])
	if stints.is_empty() or str(stints.back()[0]) != club:
		return 0
	return maxi(0, year - int(stints.back()[1]) + 1)


## Whether he played enough games for `club` in each of the last `seasons`
## seasons. `now`: his games this season, which may not be on his record yet.
static func regular(p: Dictionary, club: String, year: int, now: int, seasons: int) -> bool:
	var games := {}
	for line in Career.of(p).get("lines", []):
		if str(line[1]) == club:
			games[int(line[0])] = int(line[2])
	games[year] = maxi(now, int(games.get(year, 0)))
	for y in range(year - seasons + 1, year + 1):
		if int(games.get(y, 0)) < int(cfg().get("regular_games", 15)):
			return false
	return true


# ---------------------------------------------------------------------------
# The turn
# ---------------------------------------------------------------------------

## Rolls `cause` for him once and turns him when it hits.
static func _try(gs, p: Dictionary, club: String, cause: String, moment: String, when: String) -> void:
	var year := int(gs.season_year)
	var from := open_to(gs.career_facts, p, cause, year, leaders_at(gs, club))
	if from == "" or not hits(p, year, cause, moment, int(gs.career_seed)):
		return
	_turn(gs, p, club, from, str(rule(from).get("why" if club == str(gs.my_club) else "why_theirs", "")), when)


## How many Leaders a club has.
static func leaders_at(gs, club: String) -> int:
	var n := 0
	for q in gs.club_roster(club):
		if Temperament.has(q, "leader"):
			n += 1
	return n


## He turns: who he is, his record, the news, and for your player a card to come.
static func _turn(gs, p: Dictionary, club: String, from: String, why: String, when: String) -> void:
	var to := str(rule(from)["to"])
	var id := str(p["id"])
	var mine := club == str(gs.my_club)
	p[Temperament.KEY] = turned(Temperament.of(p), from, to)
	var row := CareerFacts.row(int(gs.season_year), when, KIND, club, from, to)
	row.append({"why": why, "coach": YOU if mine else ""})
	CareerFacts.add(gs.career_facts, id, row)
	if mine:
		p[CARD] = from
	if mine or int(Rating.ovr(p, 0)) >= int(cfg().get("news_ovr", 80)):
		gs.add_news("club", "%s %s" % [why_text(all(gs.career_facts, id).back(), GameDB.player_display_name(p)), change_text(from, to, GameDB.player_display_name(p), mine)])


# ---------------------------------------------------------------------------
# Words
# ---------------------------------------------------------------------------

## A sentence of the rules file with its names and sizes filled in: {name} and
## {club}, and any size of the rule `r` or of the file ({years}, {opinion}).
static func said(text: String, r: Dictionary, name := "", club := "") -> String:
	var out := text.replace("{name}", name).replace("{club}", club)
	for from in [r, cfg()]:
		for k in from:
			if from[k] is float or from[k] is int:
				var n := int(from[k])
				out = out.replace("{%s}" % k, MatchNotes.count_word(n) if n < 10 else str(n))
	return out


## The sentence for a broken promise, from the reason the promise ledger keeps.
static func broken_text(reason: String) -> String:
	for b in cfg().get("broken", []):
		if reason.begins_with(str(b["reason"])):
			return str(b["say"])
	return ""


## "Sam Day's temperament has changed from Clubman to Mercenary. He now cares more about
## his next contract than about the club."
static func change_text(from: String, to: String, name: String, mine := true) -> String:
	return "%s temperament has changed from %s to %s. %s" % [CopyRules.possessive(name), Temperament.label(from), Temperament.label(to),
			str((cfg().get("now" if mine else "now_theirs", {}) as Dictionary).get(to, ""))]


## Why he turned, as a full sentence that names him.
static func why_text(t: Dictionary, name: String) -> String:
	return said(str(t["why"]), rule(str(t["from"])), name, GameDB.club_name(str(t["club"])))


## His sheet's lines, newest first: "Sam Day's temperament changed from Clubman to
## Mercenary in Round 5, 2028. You promised Sam Day a new contract, and you never gave him one."
static func history(store: Dictionary, id: String, name: String) -> Array:
	var out := []
	for t in all(store, id):
		out.push_front("%s temperament changed from %s to %s in %s. %s" % [CopyRules.possessive(name), Temperament.label(str(t["from"])),
				Temperament.label(str(t["to"])), Grudges.when_words(str(t["at"]), int(t["y"])), why_text(t, name)])
	return out


## What could change your player, and the odds each time, a line for each of his
## temperaments: "If you break a promise to him, there is a 1 in 3 chance that his
## temperament changes to Mercenary."
static func warnings(gs, p: Dictionary) -> Array:
	var out := []
	var id := str(p.get("id", ""))
	var year := int(gs.season_year)
	for from in Temperament.of(p):
		var r := rule(str(from))
		if r.is_empty():
			continue
		var cause := str(r["cause"])
		if open_to(gs.career_facts, p, cause, year, leaders_at(gs, str(gs.my_club))) != str(from):
			continue
		if cause == "captaincy" and not Captaincy.ids(gs.captaincy_record(str(gs.my_club)), "captain").has(id):
			continue
		var near := (cause == "word" and int(words_broken(gs.relations, id)["n"]) >= int(r.get("times", 1)) - 1) \
				or (cause == "soured" and int(p.get(SOURED, 0)) == year - 1)
		out.append("%s, %s" % [said(str(r.get("warn_near", r["warn"])) if near else str(r["warn"]), r, GameDB.player_display_name(p)), odds_text(p, str(r["to"]))])
	return out


## "there is a 1 in 3 chance that his temperament changes to Mercenary."
static func odds_text(p: Dictionary, to: String) -> String:
	return "there is a 1 in %d chance that his temperament changes to %s." % [one_in(p), Temperament.label(to)]


## What leaving him out this week, or taking the captaincy off him, risks: the
## sentence shown before you do it, or "". `cause`: "word", "final" or "captaincy".
static func risk_line(gs, p: Dictionary, cause: String) -> String:
	var name := GameDB.player_display_name(p)
	var from := open_to(gs.career_facts, p, cause, int(gs.season_year))
	if from == "":
		return ""
	if cause == "word" and int(words_broken(gs.relations, str(p["id"]))["n"]) + 1 < int(rule(from).get("times", 1)):
		return ""
	if cause == "final" and int(gs.season_games(str(p["id"]))) < int(cfg().get("final_games", 10)):
		return ""
	return "%s, %s" % [str(RISKS[cause]) % name, odds_text(p, str(rule(from)["to"]))]


# ---------------------------------------------------------------------------
# The card
# ---------------------------------------------------------------------------

## The oldest turn you have not been told about, as [player, the card's id, its
## facts], or []. Read once: the card is dealt now (ClubStories.pick).
static func take_card(gs) -> Array:
	for p in gs.my_list:
		if not p.has(CARD):
			continue
		var from := str(p[CARD])
		p.erase(CARD)
		var had := all(gs.career_facts, str(p["id"]))
		if had.is_empty() or str(had.back()["from"]) != from:
			continue
		var t: Dictionary = had.back()
		return [p, CARD_PREFIX + from, {"turn_why": why_text(t, GameDB.player_display_name(p)), "turn_change": change_text(from, str(t["to"]), str(p.get("first", "")) if str(p.get("first", "")) != "" else GameDB.player_display_name(p))}]
	return []
