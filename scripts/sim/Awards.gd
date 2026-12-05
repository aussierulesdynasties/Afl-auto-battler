class_name Awards
extends RefCounted
## Season awards, built from a running per-player tally (match results are
## slimmed when a career is saved, so the tally is what survives a reload).
##
##   Brownlow Medal   3-2-1 votes in every home-and-away match, drawn the way
##                    real umpires choose (umpire_score, brownlow_three;
##                    finals do not count)
##   Coleman Medal    most home-and-away goals
##   Rising Star      best votes-then-influence among the season's weekly
##                    nominees (one a round: the most influential player 21
##                    and under not yet nominated)
##   Norm Smith Medal the most influential player on the ground in the Grand
##                    Final, from either side
##   Best & fairest   5-4-3-2-1 within each side every match, finals included
##   All-Australian   the season's best 23 by position (12+ games)
##   Golden Fist      the season's best defender (golden_fist): a lockdown
##                    defender's spoils or an intercept defender's marks, each
##                    judged against the other defenders that season
##
## Influence is the best-on-ground measure the match screens already use
## (CoachReport.influence): it ranks the best-and-fairest, the coaches' award,
## Norm Smith, Rising Star and the All-Australian side. Only the Brownlow, the
## umpires' own award, uses umpire_score.

## The All-Australian places by position, as [role, count].
const AA_SLOTS := [["RUCK", 1], ["MID", 5], ["DEF", 6], ["FWD", 6]]
## How the umpires weight a man's match line when they give the 3-2-1, per unit
## of each stat (a disposal = 1.0): a Plackett-Luce fit of every umpires' 3-2-1
## in the 2023-25 home-and-away seasons, with the result in it (621 matches, AFL
## Tables; tools/balance/afl_brownlow.json matches.vote_fit.with_result, built by
## tools/balance/build_brownlow_rates.py). Replayed on the real match lines it
## gives real winning tallies (33-38) and players polled (191-198). Pressure
## acts have no match record to fit; clangers fit slightly positive (they ride
## on the disposal), so neither counts. Director ruling 2026-11-08: a ruckman
## like Blicavs must not win Brownlows on his tap count.
const UMPIRE_WEIGHTS := {"disposals": 1.0, "goals": 4.896, "marks": 0.256, "inside50": 0.299,
		"tackles": 0.277, "hitouts": 0.092, "clearances": 0.8, "one_percenters": 0.575}
## A man on the winning side, in disposals (the same fit): real umpires give 84%
## of their votes to the winners. A draw counts as no win for either side.
const UMPIRE_WIN := 7.3
## How sure the umpires are, per unit of umpire_score (the same fit's logit a
## disposal): each of the 3, the 2 and the 1 is drawn from the men left, each
## man's chance exp(UMPIRE_DRAW x his score). Real umpires do not always name
## the three best lines, and always taking the top three gave sim winners 51
## votes against a real 28-47 (tools/audit/brownlow_impl.gd).
const UMPIRE_DRAW := 0.2098
## The team is a match-day 23: 18 by position plus five on the bench
## (director, 2026-10-06, with ARD-M5-001).
const AA_BENCH := 5
## Games needed over a full season for the All-Australian team and the Golden Fist.
const AA_MIN_GAMES := 12
## The oldest a Rising Star nominee may be.
const RISING_STAR_AGE := 21.0
## The best defender's award (T5.Q11c, director: "Add the Danny Frawley Golden
## Fist award for the best defender of the season."). A real person's name, as
## the club medals carry theirs (#944); the licensing look is the director's
## open Q19, and a generic name is a change to this one line.
const GOLDEN_FIST := "Danny Frawley Golden Fist"
## The same award where a label column is narrow (the almanac, the honours table).
const GOLDEN_FIST_SHORT := "Golden Fist"
## The first season the award carried Danny Frawley's name: it was the Golden
## Fist until his death in September 2019 (bug bash 4, L10).
const FRAWLEY_FROM := 2020


## The award's name in season `year`: plain "Golden Fist" in a Legacy season
## before FRAWLEY_FROM, the full name otherwise.
static func golden_fist_name(year: int) -> String:
	return GOLDEN_FIST_SHORT if EraRules.is_era(year) and year < FRAWLEY_FROM else GOLDEN_FIST
## The two ways a defender earns it, from StatBook season counts only (every
## one a MatchSim event): a lockdown defender's spoils, smothers and tackles,
## and an intercept defender's intercept marks, intercepts and rebound 50s. An
## intercept mark is an intercept too, so a mark counts 1.5 in all, by design.
## Spoils stand in for one-percenters, which already hold most spoils plus a
## random share, so adding both would count a spoil twice.
const FIST_LOCKDOWN := {"spoils": 1.0, "smothers": 0.5, "tackles": 0.25}
## The intercept path's weights.
const FIST_INTERCEPT := {"intercept_marks": 1.0, "intercepts": 0.5, "rebounds": 0.5}
## The words for each count, in the order a winner's line says them.
const FIST_WORDS := {"spoils": ["spoil", "spoils"], "smothers": ["smother", "smothers"],
		"tackles": ["tackle", "tackles"], "intercept_marks": ["intercept mark", "intercept marks"],
		"intercepts": ["intercept", "intercepts"], "rebounds": ["rebound 50", "rebound 50s"]}
## The Golden Fist rows kept, best first.
const FIST_KEEP := 10


## The Golden Fist: the season's defenders, best first. `book` is the season's
## StatBook (finals included, as its counts are); `players` maps id -> player
## (his role). Eligible: listed defenders (role DEF) with `min_games` or more.
## Each defender has a lockdown rate and an intercept rate (per game), each
## divided by that rate's average across the eligible defenders, so neither
## kind of defender wins just because his stat runs higher; his better one is
## his score and his path. Ties go to more games, then the lower id, so the
## same book always names the same man. Each row: {id, club, games, path
## ("lockdown" or "intercept"), score, counts {stat: season total}}. [] when
## no defender qualifies (an older save with no book among them). Read only:
## nothing here touches a match.
static func golden_fist(book: Dictionary, players: Dictionary, min_games := AA_MIN_GAMES) -> Array:
	var rows := []
	for id in book:
		var p: Dictionary = players.get(str(id), {})
		var row: Dictionary = book[id]
		if str(p.get("role", "")) != "DEF" or int(row.get("games", 0)) < min_games:
			continue
		var counts := {}
		for k in FIST_WORDS:
			counts[k] = int(round(StatBook.total(row, k)))
		rows.append({"id": str(id), "club": str(row.get("club", "")), "games": int(row["games"]),
				"counts": counts, "l": _fist_rate(counts, FIST_LOCKDOWN, int(row["games"])),
				"i": _fist_rate(counts, FIST_INTERCEPT, int(row["games"]))})
	if rows.is_empty():
		return []
	var mean_l := 0.0
	var mean_i := 0.0
	for r in rows:
		mean_l += float(r["l"])
		mean_i += float(r["i"])
	mean_l /= float(rows.size())
	mean_i /= float(rows.size())
	for r in rows:
		var nl := float(r["l"]) / mean_l if mean_l > 0.0 else 0.0
		var ni := float(r["i"]) / mean_i if mean_i > 0.0 else 0.0
		r["path"] = "intercept" if ni > nl else "lockdown"
		r["score"] = maxf(nl, ni)
		r.erase("l")
		r.erase("i")
	rows.sort_custom(func(a, b):
		if float(a["score"]) != float(b["score"]):
			return float(a["score"]) > float(b["score"])
		if int(a["games"]) != int(b["games"]):
			return int(a["games"]) > int(b["games"])
		return str(a["id"]) < str(b["id"]))
	return rows.slice(0, FIST_KEEP)


## His weighted Golden Fist count per game.
static func _fist_rate(counts: Dictionary, weights: Dictionary, games: int) -> float:
	var s := 0.0
	for k in weights:
		s += float(weights[k]) * float(counts.get(k, 0))
	return s / float(maxi(1, games))


## What won it, in plain words, his season totals on his own path and the
## games they came from (no weights; the award is judged a game at a time, so
## a winner with fewer totals than a placegetter reads true): "61 spoils, 9
## smothers and 22 tackles in 15 games" or "14 intercept marks, 40 intercepts
## and 31 rebound 50s in 22 games". A count of none is left out; so are the
## games when a row lacks them.
static func golden_fist_line(row: Dictionary) -> String:
	var keys: Array = (FIST_INTERCEPT if str(row.get("path", "")) == "intercept" else FIST_LOCKDOWN).keys()
	var counts: Dictionary = row.get("counts", {})
	var parts := []
	for k in keys:
		var n := int(counts.get(k, 0))
		if n > 0:
			parts.append("%d %s" % [n, FIST_WORDS[k][0] if n == 1 else FIST_WORDS[k][1]])
	if parts.is_empty():
		return ""
	var line := str(parts[0]) if parts.size() == 1 else "%s and %s" % [
			", ".join(parts.slice(0, parts.size() - 1)), parts[parts.size() - 1]]
	var games := int(row.get("games", 0))
	if games > 0:
		line += " in %d %s" % [games, "game" if games == 1 else "games"]
	return line


## How he won it, in a word: "Lockdown" or "Intercept".
static func golden_fist_path(row: Dictionary) -> String:
	return "Intercept" if str(row.get("path", "")) == "intercept" else "Lockdown"


## How the umpires rate one man's match for the Brownlow (UMPIRE_WEIGHTS, plus
## UMPIRE_WIN when his side won). Brownlow votes only: every other award and
## screen reads CoachReport.influence.
static func umpire_score(st: Dictionary, won: bool) -> float:
	var v := UMPIRE_WIN if won else 0.0
	for k in UMPIRE_WEIGHTS:
		v += float(UMPIRE_WEIGHTS[k]) * float(st.get(k, 0.0))
	return v


## The Brownlow 3-2-1 of one match from [[id, umpire_score], ...]: the 3, then
## the 2, then the 1, each drawn from the men left with chance proportional to
## exp(UMPIRE_DRAW x score) (Plackett-Luce, the model the umpires' fit is).
## Seeded by the match itself, so the same result always polls the same men.
## Returns the three [id, score] rows in vote order.
static func brownlow_three(scored: Array, res: Dictionary) -> Array:
	var left := _ranked(scored, scored.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["brownlow", str(res.get("home", "")), str(res.get("away", "")),
			int(res.get("round", 0)), res.get("score", []), res.get("quarters", [])])
	var out := []
	for _i in range(mini(3, left.size())):
		var top := float(left[0][1])
		var tot := 0.0
		for e in left:
			tot += exp(UMPIRE_DRAW * (float(e[1]) - top))
		var x := rng.randf() * tot
		var pick := left.size() - 1
		for j in range(left.size()):
			x -= exp(UMPIRE_DRAW * (float(left[j][1]) - top))
			if x <= 0.0:
				pick = j
				break
		out.append(left[pick])
		left.remove_at(pick)
	return out


## The `n` highest [id, score] rows, highest first (a copy).
static func _ranked(scored: Array, n := 3) -> Array:
	var rows := scored.duplicate()
	rows.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
	return rows.slice(0, mini(n, rows.size()))


## Add one match to the tally. `regular` is false for finals.
## `umpire_draw` false gives the 3-2-1 to the top three umpire_scores outright
## (tests and the audit's comparison only).
static func tally_match(tally: Dictionary, res: Dictionary, regular: bool, umpire_draw := true) -> void:
	var stats_all: Dictionary = res.get("players", {})
	var roster: Array = res.get("roster", [])
	var codes := [str(res.get("home", "")), str(res.get("away", ""))]
	var sc: Array = res.get("score", [0, 0])
	var umpires := []
	for side in range(mini(2, roster.size())):
		var won := sc.size() > 1 and int(sc[side]) > int(sc[1 - side])
		var side_rows := []
		for r in roster[side]:
			var id := str(r["id"])
			var st: Dictionary = stats_all.get(id, {})
			var inf := CoachReport.influence(st)
			var t: Dictionary = tally.get(id, {"club": codes[side], "games": 0, "goals": 0,
					"goals_ha": 0, "disposals": 0, "distance_run": 0.0, "influence": 0.0, "votes": 0, "bf": 0,
					"polled": 0, "coaches": 0})
			t["club"] = codes[side]
			t["games"] = int(t["games"]) + 1
			t["goals"] = int(t["goals"]) + int(st.get("goals", 0))
			if regular:
				t["goals_ha"] = int(t["goals_ha"]) + int(st.get("goals", 0))
			t["disposals"] = int(t["disposals"]) + int(st.get("disposals", 0))
			t["distance_run"] = float(t.get("distance_run", 0.0)) + float(st.get("distance_run", 0.0))
			t["influence"] = float(t["influence"]) + inf
			# The Coaches Award adds up each match's coaches' votes (below).
			if not t.has("coaches"):
				t["coaches"] = 0
			tally[id] = t
			side_rows.append([id, inf])
			umpires.append([id, umpire_score(st, won)])
		side_rows.sort_custom(func(a, b): return float(a[1]) > float(b[1]))
		for i in range(mini(5, side_rows.size())):
			var t: Dictionary = tally[str(side_rows[i][0])]
			t["bf"] = int(t["bf"]) + (5 - i)
	if regular:
		var three := brownlow_three(umpires, res) if umpire_draw else _ranked(umpires)
		for i in range(three.size()):
			var t: Dictionary = tally[str(three[i][0])]
			t["votes"] = int(t["votes"]) + (3 - i)
			t["polled"] = int(t["polled"]) + 1
		# The Coaches Award, as the AFL Coaches Association's: the votes shown
		# at full time (each coach 5-4-3-2-1 to his best five, so up to 10 a
		# match), added up over the home-and-away season.
		var cv := MatchNotes.coaches_votes(res)
		for id in cv:
			if tally.has(str(id)):
				var t: Dictionary = tally[str(id)]
				t["coaches"] = int(t.get("coaches", 0)) + int(cv[id])


## The Norm Smith Medal for one Grand Final result: the most influential
## player on the ground, from either side (CoachReport.influence, the measure
## the best-and-fairest and coaches' votes use). A level count goes to the home
## side's player who comes first in the roster, so the same match always names
## the same man.
## Returns {id, club, influence, line} (`line` is his stat line that day), or
## {} when the match kept no player stats.
static func norm_smith(res: Dictionary) -> Dictionary:
	var stats_all: Dictionary = res.get("players", {})
	var roster: Array = res.get("roster", [])
	var codes := [str(res.get("home", "")), str(res.get("away", ""))]
	var best := {}
	for side in range(mini(2, roster.size())):
		for r in roster[side]:
			var id := str(r["id"])
			if not stats_all.has(id):
				continue
			var inf := CoachReport.influence(stats_all[id])
			if best.is_empty() or inf > float(best["influence"]):
				best = {"id": id, "club": codes[side], "influence": inf,
						"line": plain_line(stats_all[id])}
	return best


## What he did, in plain words: up to three headline figures, goals first if he
## kicked any, then disposals, then tackles or marks (whichever he had more of).
## "3 goals, 25 disposals and 8 marks".
static func plain_line(st: Dictionary) -> String:
	var parts: Array = []
	var goals := int(st.get("goals", 0.0))
	if goals > 0:
		parts.append("%d %s" % [goals, "goal" if goals == 1 else "goals"])
	var disp := int(st.get("disposals", 0.0))
	if disp > 0:
		parts.append("%d %s" % [disp, "disposal" if disp == 1 else "disposals"])
	if parts.size() < 3:
		var tackles := int(st.get("tackles", 0.0))
		var marks := int(st.get("marks", 0.0))
		if tackles > 0 and tackles >= marks:
			parts.append("%d %s" % [tackles, "tackle" if tackles == 1 else "tackles"])
		elif marks > 0:
			parts.append("%d %s" % [marks, "mark" if marks == 1 else "marks"])
	if parts.is_empty():
		return "best on the ground"
	if parts.size() == 1:
		return str(parts[0])
	return "%s and %s" % [", ".join(parts.slice(0, parts.size() - 1)), parts[parts.size() - 1]]


## The season's awards. `players` maps id -> player dict (role, age) for
## position and age; `year` labels the season. `nominees` is the season's
## Rising Star record ({"from": first round recorded, "rounds": [...]}); when
## it covers the whole season the winner comes from the nominees, as in the
## AFL. A season without a full record (an older save) keeps the old rule:
## the best of everyone young enough with 8 or more games. The Rising Star and
## the All-Australian team are picked on average game alone, never on the
## sealed Brownlow votes; a tie on top of the Brownlow is shared by every
## eligible player on it (director, 2026-12-05, docs/specs/awards-season.spec.md).
static func season_awards(tally: Dictionary, players: Dictionary, year: int,
		nominees: Dictionary = {}) -> Dictionary:
	var rows := _rows(tally, players)
	var by_votes := rows.duplicate()
	by_votes.sort_custom(func(a, b):
		if int(a["votes"]) != int(b["votes"]):
			return int(a["votes"]) > int(b["votes"])
		return float(a["avg"]) > float(b["avg"]))
	var medallists := []
	for r in by_votes:
		if not bool(r.get("brownlow_eligible", true)):
			continue
		if medallists.is_empty() or int(r["votes"]) == int(medallists[0]["votes"]):
			medallists.append(r)
		else:
			break
	if not medallists.is_empty() and int(medallists[0]["votes"]) == 0:
		medallists = []
	var brownlow_winner: Dictionary = medallists[0] if not medallists.is_empty() else {}
	var by_coaches := rows.duplicate()
	by_coaches.sort_custom(func(a, b):
		if int(a["coaches"]) != int(b["coaches"]):
			return int(a["coaches"]) > int(b["coaches"])
		return float(a["avg"]) > float(b["avg"]))
	var by_goals := rows.duplicate()
	by_goals.sort_custom(func(a, b):
		if int(a["goals"]) != int(b["goals"]):
			return int(a["goals"]) > int(b["goals"])
		return int(a["games"]) < int(b["games"]))
	var rising := []
	var nominated := {}
	if int(nominees.get("from", 0)) == 1:
		for n in nominees.get("rounds", []):
			nominated[str(n.get("id", ""))] = true
	var by_avg := rows.duplicate()
	by_avg.sort_custom(func(a, b):
		if float(a["avg"]) != float(b["avg"]):
			return float(a["avg"]) > float(b["avg"])
		return str(a["id"]) < str(b["id"]))
	for r in by_avg:
		if not nominated.is_empty():
			if nominated.has(str(r["id"])):
				rising.append(r)
		elif float(r["age"]) <= RISING_STAR_AGE and int(r["games"]) >= 8:
			rising.append(r)
	var bf := {}
	var clubs := {}
	for r in rows:
		clubs[str(r["club"])] = true
	for code in clubs:
		var club_rows := []
		for r in rows:
			if str(r["club"]) == code:
				club_rows.append(r)
		club_rows.sort_custom(func(a, b):
			if int(a["bf"]) != int(b["bf"]):
				return int(a["bf"]) > int(b["bf"])
			return float(a["avg"]) > float(b["avg"]))
		bf[code] = club_rows.slice(0, 3)
	return {
		"year": year,
		# The vote table stays in raw vote order so an ineligible player never
		# loses votes or disappears from history. Winner is selected separately.
		"brownlow": by_votes.slice(0, 10),
		# The first medallist, for the readers that name one; every medallist
		# (a shared medal) in brownlow_winners.
		"brownlow_winner": brownlow_winner,
		"brownlow_winners": medallists,
		"coleman": by_goals.slice(0, 10),
		# No Coaches Award before the coaches voted (2003, EraRules coaches_votes).
		"coaches_award": by_coaches.slice(0, 10) if EraRules.on("coaches_votes", year) else [],
		# No Rising Star before it was first presented (1993, EraRules rising_star).
		"rising_star": rising.slice(0, 3) if EraRules.on("rising_star", year) else [],
		"best_and_fairest": bf,
		"all_australian": _captains(_all_australian(rows, AA_MIN_GAMES, false)),
	}


## Every Brownlow medallist of a season's awards: brownlow_winners, or the one
## brownlow_winner of a season closed before medals were shared. [] for none.
static func brownlow_medallists(awards: Dictionary) -> Array:
	if awards.has("brownlow_winners"):
		return (awards["brownlow_winners"] as Array).duplicate()
	var one: Dictionary = awards.get("brownlow_winner", {})
	return [] if one.is_empty() else [one]


## The All-Australian captain and vice-captain: the best average game in the
## team, then the next (director, 2026-12-05: "Best average game in the team").
## Marks them `captain` and `vice` on `team`; nobody's place changes.
static func _captains(team: Array) -> Array:
	var order := team.duplicate()
	order.sort_custom(func(a, b):
		if float(a["avg"]) != float(b["avg"]):
			return float(a["avg"]) > float(b["avg"])
		return str(a["id"]) < str(b["id"]))
	for i in range(mini(2, order.size())):
		(order[i] as Dictionary)["captain" if i == 0 else "vice"] = true
	return team


## One row per tallied player: his season numbers, position and age.
static func _rows(tally: Dictionary, players: Dictionary) -> Array:
	var rows := []
	for id in tally:
		var t: Dictionary = tally[id]
		var p: Dictionary = players.get(id, {})
		rows.append({"id": str(id), "club": str(t["club"]), "games": int(t["games"]),
				"goals": int(t["goals_ha"]), "votes": int(t["votes"]), "coaches": int(t.get("coaches", 0)), "bf": int(t["bf"]),
				"avg": float(t["influence"]) / float(maxi(1, int(t["games"]))),
				"role": str(p.get("role", "MID")), "age": float(p.get("age", 30.0)),
				"brownlow_eligible": not bool(p.get("brownlow_ineligible", false))})
	return rows


## The games a player needs for the All-Australian team after `rounds` of the
## home-and-away season: the full-season minimum, scaled to the rounds played
## of the season's `season_rounds` (Season.regular_rounds()).
static func aa_min_games(rounds: int, season_rounds := Season.REGULAR_ROUNDS) -> int:
	return clampi(ceili(float(AA_MIN_GAMES) * float(rounds) / float(season_rounds)), 1, AA_MIN_GAMES)


## The All-Australian team if it were picked today, from the tally so far
## (Season stats > Awards). The same slots, bench and ranking as the real team
## (average game; the sealed Brownlow votes never count), from players with
## `min_games` or more.
static func projected_all_australian(tally: Dictionary, players: Dictionary, min_games: int) -> Array:
	return _all_australian(_rows(tally, players), min_games, false)


## The season's best 18 by natural position, then the best five left over.
static func _all_australian(rows: Array, min_games := AA_MIN_GAMES, use_votes := true) -> Array:
	var eligible := []
	for r in rows:
		if int(r["games"]) >= min_games:
			eligible.append(r)
	# Votes speak loudest; average influence separates the rest. Ties go to
	# the id so the same tally always names the same team.
	eligible.sort_custom(func(a, b):
		var sa := (float(a["votes"]) * 1.5 if use_votes else 0.0) + float(a["avg"])
		var sb := (float(b["votes"]) * 1.5 if use_votes else 0.0) + float(b["avg"])
		if sa != sb:
			return sa > sb
		return str(a["id"]) < str(b["id"]))
	var team := []
	var used := {}
	for slot in AA_SLOTS:
		var added := 0
		for r in eligible:
			if added >= int(slot[1]):
				break
			if str(r["role"]) == str(slot[0]) and not used.has(str(r["id"])):
				var pick: Dictionary = r.duplicate()
				pick["slot"] = str(slot[0])
				team.append(pick)
				used[str(r["id"])] = true
				added += 1
	var bench := 0
	for r in eligible:
		if bench >= AA_BENCH:
			break
		if not used.has(str(r["id"])):
			var pick: Dictionary = r.duplicate()
			pick["slot"] = "BENCH"
			team.append(pick)
			used[str(r["id"])] = true
			bench += 1
	return team


## The round's Rising Star nominee: the most influential player that round
## who is RISING_STAR_AGE or younger and not yet nominated this season (one
## nomination a season, as in the AFL). `ages` maps id -> age; `nominated`
## holds the ids already nominated. {} when nobody eligible played.
static func rising_star_nominee(results: Array, ages: Dictionary, nominated: Dictionary) -> Dictionary:
	var best := {}
	var best_inf := -INF
	for res in results:
		if res.has("tag"):
			continue  # a final
		var stats_all: Dictionary = res.get("players", {})
		var roster: Array = res.get("roster", [])
		var codes := [str(res.get("home", "")), str(res.get("away", ""))]
		for side in range(mini(2, roster.size())):
			for r in roster[side]:
				var id := str(r["id"])
				if nominated.has(id) or not ages.has(id) or float(ages[id]) > RISING_STAR_AGE:
					continue
				var inf := CoachReport.influence(stats_all.get(id, {}))
				if inf > best_inf or (inf == best_inf and id < str(best.get("id", ""))):
					best_inf = inf
					best = {"id": id, "club": codes[side]}
	return best


## League records across a career, updated when a season ends. Mutates and
## returns `records`.
static func update_records(records: Dictionary, awards: Dictionary, season_log: Array) -> Dictionary:
	var year := int(awards.get("year", 0))
	var coleman: Array = awards.get("coleman", [])
	if not coleman.is_empty() and int(coleman[0]["goals"]) > int((records.get("most_goals", {}) as Dictionary).get("value", -1)):
		records["most_goals"] = {"value": int(coleman[0]["goals"]), "id": str(coleman[0]["id"]),
				"club": str(coleman[0]["club"]), "year": year}
	var brownlow: Array = awards.get("brownlow", [])
	if not brownlow.is_empty() and int(brownlow[0]["votes"]) > int((records.get("most_votes", {}) as Dictionary).get("value", -1)):
		records["most_votes"] = {"value": int(brownlow[0]["votes"]), "id": str(brownlow[0]["id"]),
				"club": str(brownlow[0]["club"]), "year": year}
	for res in season_log:
		var s: Array = res.get("score", [0, 0])
		for side in range(2):
			var code := str(res["home"] if side == 0 else res["away"])
			var opp := str(res["away"] if side == 0 else res["home"])
			if int(s[side]) > int((records.get("highest_score", {}) as Dictionary).get("value", -1)):
				records["highest_score"] = {"value": int(s[side]), "club": code, "opp": opp, "year": year}
			var margin := int(s[side]) - int(s[1 - side])
			if margin > int((records.get("biggest_win", {}) as Dictionary).get("value", -1)):
				records["biggest_win"] = {"value": margin, "club": code, "opp": opp, "year": year}
		_comeback_records(records, res, year)
	return records


## The greatest comeback (the biggest deficit at a break a side then won from) and the biggest
## lead lost (the biggest lead at a break a side then lost from), over the career. Only from the
## break scores, and only past the bars Headlines uses for a comeback headline, so a record is
## never claimed for an ordinary game. Extra time (quarters that do not add up) says nothing.
## "at" is the break (0 quarter time, 1 half time, 2 three-quarter time).
static func _comeback_records(records: Dictionary, res: Dictionary, year: int) -> void:
	var s: Array = res.get("score", [0, 0])
	if int(s[0]) == int(s[1]):
		return
	var winner := 0 if int(s[0]) > int(s[1]) else 1
	var leads: Array = Headlines._break_leads(res, winner)
	if leads.is_empty():
		return
	var worst := 0
	var worst_at := -1
	var best := 0
	var best_at := -1
	for i in range(leads.size()):
		if int(leads[i]) < worst:
			worst = int(leads[i])
			worst_at = i
		if int(leads[i]) > best:
			best = int(leads[i])
			best_at = i
	var win_code := str(res["home"] if winner == 0 else res["away"])
	var lose_code := str(res["away"] if winner == 0 else res["home"])
	if -worst >= Headlines.COMEBACK and -worst > int((records.get("biggest_comeback", {}) as Dictionary).get("value", -1)):
		records["biggest_comeback"] = {"value": -worst, "club": win_code, "opp": lose_code, "year": year, "at": worst_at}
	# The loser's biggest lead at a break is the winner's biggest deficit.
	if -worst >= Headlines.LED and -worst > int((records.get("biggest_blown", {}) as Dictionary).get("value", -1)):
		records["biggest_blown"] = {"value": -worst, "club": lose_code, "opp": win_code, "year": year, "at": worst_at}
