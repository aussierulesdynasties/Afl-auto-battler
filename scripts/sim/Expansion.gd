class_name Expansion
extends RefCounted
## How a new club builds its list (director's ruling, 2026-10-14, package
## "B: real-style, cut to size"). The rules and their sizes live here; what
## happens to the career's state is in ExpansionBuild.
##
##  - The list starts with state-league and overlooked players: honest
##    footballers with little room left to improve, different every career.
##  The AFL's published rules for Tasmania (director, 2026-11-09, "do it like
##  this then"; overrules the cut-down sizes of 2026-10-14):
##  - In the draft before its first season the club holds picks 1, 3, 5, 7, 9,
##    11 and 13 and the first pick of each later round. 5, 7, 11 and 13 must be
##    traded for senior players.
##  - In each of the next two drafts it holds picks 5 and 9 on top of its own,
##    and pick 5 must be traded.
##  - Over its first two off-seasons it may sign up to 18 out-of-contract
##    players, one per rival club. The player chooses; a club that wanted him
##    and lost him gets a draft pick, by the rule that already pays a club for
##    a lost free agent.
##  - Sign-on money for those players sits outside the cap for its first two
##    seasons, then steps down over the next two (SIGN_ON_TAPER; the director,
##    2026-11-11: the three-year founding deals outlast two seasons).
##  - For four drafts from the one before its first season, the prospects of
##    its home state join its list before the draft.

## Picks in the first round of the draft before the club's first season.
const FIRST_DRAFT_PICKS := [1, 3, 5, 7, 9, 11, 13]
## Those that must be traded for a senior player.
const MUST_TRADE_PICKS := [5, 7, 11, 13]
## The extra picks in each of the two drafts after that, and the one to trade.
const LATER_DRAFT_PICKS := [5, 9]
## The extra pick (as given) that must be traded in those later drafts.
const LATER_MUST_TRADE_PICK := 5
## Out-of-contract players it may sign in all (the rules set no yearly limit).
const SIGNINGS := 18
## The most it may sign before its first season.
const FIRST_WINDOW := 18
## A rival's player this good will not join a side yet to play: squeezed at his
## club, he goes to the open market instead (director, 2026-11-09, "Stars weigh
## it harder").
const STAR_STAYS_OVERALL := 85
## Drafts with first call on home-state prospects, from the first one.
const ACADEMY_DRAFTS := 4
## A Club Forge club's own package (director, 2026-12-05, row 228: two new
## clubs close together gutted several drafts; "Fewer picks, 5 drafts",
## "15% higher", "Replaces it", "No, it keeps them all"): one extra pick in
## each of five drafts, pick 3 in its first and pick 5 in the four after, none
## traded, no later-round picks; and a salary cap 15% higher for its first five
## seasons in place of any sign-on money. Tasmania and Canberra are unchanged.
const FORGE_FIRST_PICK := 3
## The extra pick in each of the Forge club's drafts after its first.
const FORGE_LATER_PICK := 5
## How many drafts after its first carry that pick.
const FORGE_LATER_DRAFTS := 4
## Its cap is the league's and this share more, in its first FORGE_CAP_SEASONS.
const FORGE_CAP_SHARE := 0.15
## Seasons with the higher cap, from its first.
const FORGE_CAP_SEASONS := 5
## The approaches are made with this many home-and-away rounds still to play.
const APPROACH_ROUNDS_LEFT := 4
## Nobody this old, or older, is approached.
const TARGET_MAX_AGE := 30.0
## The players it signs from the state leagues before anything else.
const FOUNDATION_SIZE := 30
## The most a state-league signing can improve past his rating, by age:
## [oldest age, points]. They are who they are; the club's stars come from
## the draft and from rival clubs. 4, 3, 2 and 1 before the 12 Dec rescale.
const FOUNDATION_ROOM := [[22.0, 2.88], [24.0, 2.16], [26.0, 1.44], [99.0, 0.72]]
## Sign-on money outside the cap: the pool for the first two seasons, and the
## most of it one season can use (the AFL's figures for Tasmania, in 2027
## dollars; both move with the cap).
const SIGN_ON_POOL := 5000000
## The most of the pool one season can use, in 2027 dollars.
const SIGN_ON_SEASON_MAX := 3000000
## After those two seasons the money steps down instead of ending at once: the
## share of the second season's sign-on money the third and fourth seasons
## keep off the payroll. Nothing from the fifth.
const SIGN_ON_TAPER := [2.0 / 3.0, 1.0 / 3.0]
## When a player's club meets his price, does he still choose between the two
## clubs (true), or does meeting his price keep him (false)?
static var MATCHED_PLAYER_DECIDES := true
## A player his club wants but cannot fit under its cap: may the new club
## sign him first (true), or does he go to free agency like anyone else?
## Director, 2026-11-09: his club cannot stop him leaving.
static var FIRST_CALL_CAP_SQUEEZED := true
## A senior player, for the pick that must be traded: at least this old.
const SENIOR_AGE := 23.0
## An entry year that never comes: a club this career leaves out.
const NEVER := 9999


## The home state league of a club that entered before the expansion
## concessions (Legacy mode): Adelaide and Port Adelaide from the SANFL,
## Fremantle from the WAFL.
const EARLY_HOME := {"ADE": "SA", "PAD": "SA", "FRE": "WA"}


## Whether a club gets the expansion concessions (out-of-contract approaches,
## compensation, extra and traded picks, sign-on money): the rule of the
## season it enters (era_rules.csv expansion_concessions, from Gold Coast's
## 2011 entry; always on in the game's own seasons). Every club entering in
## the same season is treated the same.
static func concessions(code: String) -> bool:
	# A Club Forge club always comes in on the modern package (TODO row 172).
	if bool((GameDB.clubs.get(code, {}) as Dictionary).get("custom", false)):
		return true
	var y := GameDB.enter_year(code)
	return not EraRules.is_era(y) or EraRules.value("expansion_concessions", y) > 0.0


## How many players the club signs from the state leagues before anything
## else: FOUNDATION_SIZE with the concessions; without them its whole senior
## list for its first season (the era's senior maximum), since nothing else
## fills it.
static func foundation_size(code: String) -> int:
	if concessions(code):
		return FOUNDATION_SIZE
	return EraRules.senior_spots(GameDB.enter_year(code))


## The club's first players: foundation_size of them from the state leagues,
## seeded by the career so no two careers get the same list, each held to the
## room his age leaves him. `year` is the season they are that old in. A club
## entering before the concessions signs them from its home state league.
static func foundation_list(code: String, year: int, career_seed: int) -> Array:
	var salt := "%04d" % posmod(career_seed, 10000)
	# With the concessions they are rated as the state-leaguers who fill out a
	# League redraft are (Prospects.DEPTH_FIRST_RANK): ranked after a draft
	# class, a list's depth players. Ranked from 1 they came in as picks 1 to
	# 30 of a class with no draft-night discount, the best of them a club's
	# fifth-best player, and a Forge club on real lists was the league's
	# best-rated side in its first season (bug bash, 2026-11-23). A club
	# entering before the concessions builds its whole first list from its
	# state league's best, and keeps that.
	var first_rank := Prospects.DEPTH_FIRST_RANK if concessions(code) else 1
	var out: Array = Prospects.generate_expansion_list(code, year, foundation_size(code), salt, first_rank)
	var home := "" if concessions(code) else str(EARLY_HOME.get(code, ""))
	var sides: Array = Prospects.JUNIOR_TEAMS.filter(func(t): return str(t[2]) == home)
	for i in out.size():
		var p: Dictionary = out[i]
		if not sides.is_empty():
			var side: Array = sides[i % sides.size()]
			p["draft_team"] = str(side[0])
			p["draft_league"] = str(side[1])
			p["draft_state"] = home
			p["state"] = home
	for p in out:
		var ovr := int(Rating.ovr(p, 64))
		var room := 0.72
		for band in FOUNDATION_ROOM:
			if float(p.get("age", 25.0)) <= float(band[0]):
				room = float(band[1])
				break
		p["potential"] = clampi(mini(int(p.get("potential", ovr)), int(round(float(ovr) + room))), ovr, 99)
		p["note"] = "State-league signing, %d" % year
	# Made-up grown men: real tiers from his ratings against the real men of
	# his line (MadeUpDNA.grown; director 18 Dec, "Real tier from his ratings").
	MadeUpDNA.grown(out)
	return out


## The club's extra picks in the draft before its first season, as entries the
## draft slots in beside the compensation picks: {"club", "after": the regular
## picks taken before it, "round", "concession": true, "pick": the overall
## pick it is, "value"}. `n` clubs draft in the ordinary order over `rounds`.
static func first_draft_picks(code: String, n: int, rounds: int) -> Array:
	var out := []
	if forged(code):
		return [_entry(code, FORGE_FIRST_PICK - 1, 1, FORGE_FIRST_PICK)]
	for i in range(FIRST_DRAFT_PICKS.size()):
		var pick := int(FIRST_DRAFT_PICKS[i])
		out.append(_entry(code, pick - 1 - i, 1, pick))
	for r in range(2, rounds + 1):
		var before := n * (r - 1)
		out.append(_entry(code, before, r, before + FIRST_DRAFT_PICKS.size() + (r - 1)))
	return out


## The extra picks in each of the drafts after that (later_drafts of them).
static func later_draft_picks(code: String) -> Array:
	var out := []
	if forged(code):
		return [_entry(code, FORGE_LATER_PICK - 1, 1, FORGE_LATER_PICK)]
	for i in range(LATER_DRAFT_PICKS.size()):
		var pick := int(LATER_DRAFT_PICKS[i])
		out.append(_entry(code, pick - 1 - i, 1, pick))
	return out


## How many drafts after its first carry a new club's extra picks.
static func later_drafts(code: String) -> int:
	return FORGE_LATER_DRAFTS if forged(code) else 2


## True for a created club (Club Forge).
static func forged(code: String) -> bool:
	return bool((GameDB.clubs.get(code, {}) as Dictionary).get("custom", false))


## The Forge club's cap above the league's `cap` in season `year`: its
## FORGE_CAP_SHARE in its first FORGE_CAP_SEASONS seasons, else 0. Every other
## club: 0.
static func forge_cap_extra(code: String, year: int, cap: int) -> int:
	var first := GameDB.enter_year(code)
	if not forged(code) or year < first or year >= first + FORGE_CAP_SEASONS:
		return 0
	return int(round(float(cap) * FORGE_CAP_SHARE))


## Two new clubs' extra picks in one draft (director, 2026-12-02: "Canberra
## keeps its picks"): the club in its first draft (`first`, from
## first_draft_picks) gets exactly its numbers, and each of the other club's
## extra picks (`later`, from later_draft_picks) takes the next pick still free
## after its number. Canberra 1, 3, 5, 7, 9, 11, 13 with Tasmania's 5 and 9:
## Tasmania 6 and 10. Each entry's "after" and "pick" are set in place; one
## club alone keeps the numbers it was given. A Forge club's first draft beside
## another new club's (director, 2026-12-05: "Forge 3, Tasmania 4"): the Forge
## club keeps its number and the other club's pick on that number takes the
## next free pick (Tasmania 1, 4, 5, 7, 9, 11, 13 beside the Forge club's 3).
## Any other two first drafts in one draft are left as they are.
static func share_draft(first: Array, later: Array) -> void:
	if first.is_empty():
		return
	var first_one := first.filter(func(e): return int(e["round"]) == 1)
	var taken := {}
	var bumped := []
	for e in first_one:
		if forged(str(e["club"])):
			taken[int(e["pick"])] = true
	for e in first_one:
		if forged(str(e["club"])):
			continue
		if not taken.has(int(e["pick"])):
			taken[int(e["pick"])] = true
		elif first_one.any(func(o): return forged(str(o["club"])) and int(o["pick"]) == int(e["pick"])):
			bumped.append(e)
		else:
			return
	if later.is_empty() and bumped.is_empty():
		return
	for e in bumped:
		var b := int(e["pick"])
		while taken.has(b):
			b += 1
		taken[b] = true
		e["pick"] = b
	var moving := later.filter(func(e): return int(e["round"]) == 1)
	moving.sort_custom(func(a, b): return int(a["pick"]) < int(b["pick"]))
	for e in moving:
		var n := int(e["pick"])
		while taken.has(n):
			n += 1
		taken[n] = true
		e["pick"] = n
	# A first-round extra pick sits after the ordinary picks its number leaves.
	var round_one: Array = first_one + moving
	for e in round_one:
		var before := 0
		for o in round_one:
			if int(o["pick"]) < int(e["pick"]):
				before += 1
		e["after"] = int(e["pick"]) - 1 - before
	# A later round's extra pick keeps its place; its number counts every extra pick ahead of it.
	for e in first + later:
		if int(e["round"]) > 1:
			var ahead := 0
			for o in first + later:
				if int(o["after"]) < int(e["after"]) or (int(o["after"]) == int(e["after"]) and int(o["round"]) < int(e["round"])):
					ahead += 1
			e["pick"] = int(e["after"]) + ahead + 1


## One concession pick for code: its round, its number, and the pick it comes after.
static func _entry(code: String, after: int, rnd: int, pick: int) -> Dictionary:
	return {"club": code, "origin": code, "after": after, "round": rnd, "pick": pick,
			"concession": true, "value": 99.0}


## The sign-on money a season may keep off the payroll: no more than the
## salaries it is paying those players, the season's limit, or what is left
## of the pool. All in that year's dollars.
static func sign_on_relief(signing_salaries: int, year: int, already_used: int) -> int:
	var pool := Contracts.indexed_money_2027(SIGN_ON_POOL, year)
	var most := Contracts.indexed_money_2027(SIGN_ON_SEASON_MAX, year)
	return maxi(0, mini(signing_salaries, mini(most, pool - already_used)))


## The sign-on money in the club's season `nth` (1 = its first) once the two
## pool seasons are over: SIGN_ON_TAPER of the second season's money, never
## more than the salaries it is still paying those players.
static func tapered_relief(second_season: int, nth: int, signing_salaries: int) -> int:
	var step := nth - 3
	if step < 0 or step >= SIGN_ON_TAPER.size():
		return 0
	return maxi(0, mini(signing_salaries, int(round(float(second_season) * float(SIGN_ON_TAPER[step])))))
