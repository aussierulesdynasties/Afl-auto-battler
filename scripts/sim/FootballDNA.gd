class_name FootballDNA
extends RefCounted
## Football DNA (director, master sign-off on #2344, 2026-11-29): how a
## player plays, beside his OVR (how good he is). Each kind has five tiers,
## Bronze, Silver, Gold, Hall of Fame and Legend, and a player holds five at
## most, plus the Basketball background flavour on top.
##
## - Skill DNA reads one of his attributes (or a blend) against four fixed
##   lines; production DNA reads his last season's numbers a game (the real
##   2026 season first, data/football_dna_2026.csv, then the game's own);
##   curated DNA comes from the director's lists (data/football_dna_curated.csv).
## - Career games gate every tier: earned = min(tier from the skill or numbers,
##   tier his games allow). 25 games for Bronze, 50 Silver, 100 Gold, 200 Hall
##   of Fame, 300 Legend. Legend needs the Hall of Fame line and 300 games; the
##   games alone never give anything. A tier the director set on a curated
##   list stands whatever his games.
## - The lines: each kind's players who can hold it, ranked on the 2026 lists,
##   Hall of Fame the top 2%, Gold 6%, Silver 14%, Bronze 25% (ties kept, at
##   least 2 Hall of Famers, no tier smaller than the one above). Fixed, so a
##   player who improves earns a tier and a stronger league has more holders.
##
## A player's DNA is worked out each time it is read, from his attributes,
## his career and what is stamped on him: p["dna_stats"] (his numbers a game
## for production DNA) and p["dna_curated"] ({key: tier}). Kept free of the
## autoloads.

## The tier names, 0 none to Legend.
const TIERS := ["", "Bronze", "Silver", "Gold", "Hall of Fame", "Legend"]
## Tier numbers.
const BRONZE := 1
## Silver.
const SILVER := 2
## Gold.
const GOLD := 3
## Hall of Fame.
const HALL_OF_FAME := 4
## Legend, the top tier.
const LEGEND := 5
## The share of a kind's full effect at each tier (Legend still under the
## one-event cap, MatchSim.DNA_EVENT_CAP).
const SHARE := [0.0, 0.25, 0.5, 0.75, 1.0, 1.15]
## A tier's points towards a synergy.
const POINTS := [0, 1, 2, 3, 4, 5]
## Career games each tier needs.
const GAMES := [0, 25, 50, 100, 200, 300]
## The most DNA a player shows.
const MAX := 5
## Production DNA needs this many games in the season it reads.
const MIN_SEASON_GAMES := 8

## Skill and production DNA: what it reads, who can hold it ("roles": lines,
## [] any; "apos": one AFL position) and its lines [Hall of Fame, Gold,
## Silver, Bronze], set on the 2026 lists (tools: football_dna.py for the
## numbers; the lines in the PR's pack). Skill lines re-set on the 1 Dec 2026
## attributes (#2344, step 6.2) so the top 2%, 6%, 14% and 25% of the players
## who can hold each kind clear them, as before.
const LINES := {
	"ball_magnet": {"kind": "production", "stat": "possessions", "roles": ["MID", "DEF", "FWD"], "lines": [27.77, 24.32, 21.25, 18.39]},
	"line_breaker": {"kind": "production", "stat": "line_breaking", "roles": ["MID", "DEF", "FWD"], "lines": [599.1, 485.2, 408.6, 342.9]},
	"rebounder": {"kind": "production", "stat": "rebound50s", "roles": ["DEF"], "lines": [6.19, 5.17, 4.4, 3.75]},
	"bull": {"kind": "skill", "stat": "contested_ball", "roles": ["MID", "RUCK"], "lines": [84.0, 73.0, 64.0, 56.0]},
	"tap_ruck": {"kind": "skill", "stat": "ruck", "roles": ["RUCK"], "lines": [79.0, 77.0, 76.0, 67.0]},
	"mobile_ruck": {"kind": "skill", "stat": "ruck_mobility", "roles": ["RUCK"], "lines": [58.67, 58.0, 52.33, 46.67]},
	"aerial": {"kind": "skill", "stat": "contested_marking", "roles": ["FWD"], "lines": [71.0, 61.0, 50.0, 39.0]},
	"gorilla": {"kind": "skill", "stat": "gorilla", "apos": "Key Forward", "lines": [68.5, 63.5, 57.0, 51.5]},
	"leading_forward": {"kind": "skill", "stat": "leading", "roles": ["FWD"], "lines": [89.5, 78.5, 67.5, 59.0]},
	"crumber": {"kind": "skill", "stat": "forward_craft", "roles": ["FWD"], "small": true, "lines": [51.0, 45.0, 39.0, 35.0]},
	"sharpshooter": {"kind": "skill", "stat": "goalkicking", "roles": [], "lines": [82.0, 69.0, 59.0, 48.0]},
	"playmaker": {"kind": "skill", "stat": "vision", "roles": [], "lines": [74.0, 63.0, 54.0, 48.0]},
	"interceptor": {"kind": "skill", "stat": "reading_play", "roles": ["DEF"], "lines": [93.0, 83.0, 73.0, 66.0]},
	"backline_enforcer": {"kind": "skill", "stat": "one_on_one", "apos": "Key Defender", "lines": [92.0, 87.0, 83.0, 77.0]},
	"lockdown": {"kind": "skill", "stat": "pressure", "roles": ["DEF", "MID"], "lines": [88.0, 77.0, 69.0, 59.0]},
	"def_forward": {"kind": "skill", "stat": "pressure", "roles": ["FWD"], "own_role": true, "lines": [75.0, 61.0, 57.0, 52.0]},
	"engine": {"kind": "skill", "stat": "endurance", "roles": [], "lines": [87.0, 80.0, 70.0, 61.0]},
	"time_and_space": {"kind": "skill", "stat": "disposal", "roles": [], "lines": [66.72, 60.6, 56.72, 51.76]},
}
## Curated DNA: on the director's lists, or rolled rarely for a generated
## player (Prospects); they climb with good seasons (offseason_update).
const CURATED := ["tagger", "evasion", "stoppage_craft", "leadership", "big_game", "torpedo"]
## Flavour on top of the five: no slot, inherited by a son.
const FLAVOUR := ["basketball"]
## A small forward for Crumber marks below this contested (Traits.SMALL_MAX_CM).
const SMALL_MAX_CM := 22
## The curated DNA file.
const CURATED_CSV := "res://data/football_dna_curated.csv"
## The 2026 production stats file.
const STATS_CSV := "res://data/football_dna_2026.csv"
## The season the curated lists and STATS_CSV describe.
const DATA_SEASON := 2026

## Real-season files read once: "CLUB|First|Last" -> row.
static var _curated_rows := {}
static var _stats_rows := {}
static var _loaded := false


## The name of tier t.
static func tier_name(t: int) -> String:
	return str(TIERS[clampi(t, 0, LEGEND)])


## The share of tier t.
static func share(t: int) -> float:
	return float(SHARE[clampi(t, 0, LEGEND)])


## The points of tier t.
static func points(t: int) -> int:
	return int(POINTS[clampi(t, 0, LEGEND)])


## Match-weighted re-solve (sign-off Part 6): a Hall of Fame holder's effect is
## today's trait size times F, where F keeps the effect's total match weight the
## same across the new holders (old holders' games / new holders' games x share).
## F is capped at 1.0 so no Hall of Fame holder is stronger than today's trait
## holder; a kind whose holders shrank keeps today's size. New kinds read 1.0:
## their sizes are set directly (MatchSim constants).
const FULL := {
	"aerial": 1.000,
	"backline_enforcer": 1.000,
	"ball_magnet": 0.678,
	"bull": 1.000,
	"crumber": 1.000,
	"def_forward": 1.000,
	"engine": 0.563,
	"evasion": 1.000,
	"gorilla": 1.000,
	"interceptor": 0.821,
	"big_game": 1.000,
	"leadership": 1.000,
	"leading_forward": 1.000,
	"line_breaker": 1.000,
	"lockdown": 0.785,
	"mobile_ruck": 1.000,
	"playmaker": 0.451,
	"rebounder": 1.000,
	"sharpshooter": 0.726,
	"stoppage_craft": 1.000,
	"tagger": 1.000,
	"tap_ruck": 1.000,
	"time_and_space": 1.000,
}


## The full value of key; 1.0 when unset.
static func full(key: String) -> float:
	return float(FULL.get(key, 1.0))


## The highest tier his career games allow.
static func games_cap(games: int) -> int:
	var t := 0
	for i in range(1, GAMES.size()):
		if games >= int(GAMES[i]):
			t = i
	return t


## His senior games: the career record, plus the data season's games while
## the record still stops before it (a real player before the career starts).
static func career_games(p: Dictionary) -> int:
	var c = p.get("career")
	var g := 0
	var through := 0
	if c is Dictionary:
		g = int(c.get("games", 0))
		through = int(c.get("through", 0))
	if through <= Career.last_real:
		g += int(float(p.get("gm", 0.0)))
	return g


## A stat as this DNA reads it: an attribute, a blend, or his season numbers.
static func stat_value(p: Dictionary, stat: String) -> Variant:
	var a: Dictionary = p.get("attr", {})
	match stat:
		"ruck_mobility":
			return (float(a.get("contested_ball", 0)) + float(a.get("work_rate", 0)) + float(a.get("marking", 0))) / 3.0
		"gorilla":
			return (float(a.get("contested_marking", 0)) + float(a.get("strength", 0))) / 2.0
		"leading":
			return (float(a.get("marking", 0)) + float(a.get("forward_craft", 0))) / 2.0
		"possessions", "rebound50s":
			var s := season_stats(p)
			return null if s.is_empty() else float(s.get(stat, 0.0))
		"line_breaking":
			var s := season_stats(p)
			return null if s.is_empty() else float(s.get("metres_gained", 0.0)) + 40.0 * float(s.get("bounces", 0.0))
	return Attributes.value(a, stat, 0.0)


## The tier these numbers clear on `lines` [HoF, Gold, Silver, Bronze]: 0-4.
static func tier_on(v: float, lines: Array) -> int:
	for i in lines.size():
		if v >= float(lines[i]):
			return HALL_OF_FAME - i
	return 0


## His lines for DNA: his position's lines, his second and learned lines.
static func lines_of(p: Dictionary) -> Array:
	var out := [str(p.get("role", "")), str(p.get("own_role", p.get("role", "")))]
	if p.has("attr"):
		out += Rating.uncut_lines(p)
	var r2 := str(p.get("role2", ""))
	if r2 != "":
		out.append(r2)
	return out


## `plines`: his lines_of, when the caller has them already (of() works them out once).
static func can_hold(p: Dictionary, key: String, plines: Variant = null) -> bool:
	var d: Dictionary = LINES.get(key, {})
	if d.is_empty():
		return false
	if d.has("apos"):
		return Rating.apos_of(p) == str(d["apos"])
	var roles: Array = d.get("roles", [])
	if roles.is_empty():
		return true
	if bool(d.get("own_role", false)):
		return roles.has(str(p.get("own_role", p.get("role", ""))))
	for r in (lines_of(p) if plines == null else plines):
		if roles.has(r):
			return true
	return false


## [tier before the games gate, how far past that tier's line in units of
## the Bronze-to-Hall of Fame gap] for a skill or production DNA.
static func raw_tier(p: Dictionary, key: String, plines: Variant = null) -> Array:
	if not can_hold(p, key, plines):
		return [0, 0.0]
	var d: Dictionary = LINES[key]
	if bool(d.get("small", false)) and int((p.get("attr", {}) as Dictionary).get("contested_marking", 0)) >= SMALL_MAX_CM:
		return [0, 0.0]
	var v = stat_value(p, str(d["stat"]))
	if v == null:
		return [0, 0.0]
	var lines: Array = d["lines"]
	var t := tier_on(float(v), lines)
	if t == 0:
		return [0, 0.0]
	var gap := maxf(0.001, float(lines[0]) - float(lines[3]))
	return [t, (float(v) - float(lines[HALL_OF_FAME - t])) / gap]


## Every DNA he holds, best first: [[key, tier], ...], curated first, at most
## MAX, then Basketball background on top.
static func of(p: Dictionary) -> Array:
	var cap := games_cap(career_games(p))
	var cur: Dictionary = curated_of(p)
	var picked := []
	for key in CURATED:
		if cur.has(key):
			var c: Dictionary = cur[key]
			var t := int(c.get("tier", 0))
			if not bool(c.get("fixed", false)):
				t = mini(t, cap)
			if t > 0:
				picked.append([key, t, 9.0])
	var rest := []
	# His lines once, not once per kind (row 217: 18 rebuilds a call).
	var plines := lines_of(p)
	for key in LINES:
		var rt := raw_tier(p, key, plines)
		var t := int(rt[0])
		if t == HALL_OF_FAME and cap >= LEGEND:
			t = LEGEND
		t = mini(t, cap)
		# A director's list row on a skill or production kind is a floor
		# (#2344, 1 Dec 2026: Jeremy Cameron's Sharpshooter, Miers' Playmaker).
		if cur.has(key) and int((cur[key] as Dictionary).get("tier", 0)) > t:
			t = int((cur[key] as Dictionary).get("tier", 0))
			rt = [t, 9.0]
		if t > 0:
			rest.append([key, t, float(rt[1])])
	rest.sort_custom(func(a, b): return int(a[1]) > int(b[1]) or (int(a[1]) == int(b[1]) and float(a[2]) > float(b[2])))
	picked.sort_custom(func(a, b): return int(a[1]) > int(b[1]))
	var out := []
	for g in (picked + rest).slice(0, MAX):
		out.append([g[0], g[1]])
	for key in FLAVOUR:
		if cur.has(key):
			out.append([key, int((cur[key] as Dictionary).get("tier", BRONZE))])
	return out


## {key: tier} of what he holds (of()).
static func tiers_of(p: Dictionary) -> Dictionary:
	var out := {}
	for g in of(p):
		out[g[0]] = g[1]
	return out


## His tier of key; 0 when he lacks it.
static func tier(p: Dictionary, key: String) -> int:
	for g in of(p):
		if str(g[0]) == key:
			return int(g[1])
	return 0


# --- what is stamped on a player -------------------------------------------

## His curated DNA {key: {"tier", "fixed"}}: stamped by stamp_real for a real
## player, rolled for a generated one, earned in a career; a son of a
## Basketball-background father inherits it (sign-off Part 3, 24).
static func curated_of(p: Dictionary) -> Dictionary:
	var c = p.get("dna_curated")
	return c if c is Dictionary else {}


## His production numbers a game for the season they read, {} with none:
## {"year", "games", "possessions", "metres_gained", "bounces", "rebound50s"}.
static func season_stats(p: Dictionary) -> Dictionary:
	var s = p.get("dna_stats")
	if not (s is Dictionary) or float((s as Dictionary).get("games", 0)) < MIN_SEASON_GAMES:
		return {}
	return s


## A lookup key from club and name.
static func _key(club: String, first: String, last: String) -> String:
	return "%s|%s|%s" % [club, first, last]


## Reads the curated DNA and the production stats files once, by club and name.
static func _load() -> void:
	if _loaded:
		return
	_loaded = true
	_curated_rows = {}
	_stats_rows = {}
	for row in _read_csv(CURATED_CSV):
		var k := _key(str(row.get("club", "")), str(row.get("first", "")), str(row.get("last", "")))
		if not _curated_rows.has(k):
			_curated_rows[k] = {}
		_curated_rows[k][str(row["dna"])] = {"tier": TIERS.find(str(row["tier"])), "fixed": true}
	for row in _read_csv(STATS_CSV):
		var k := _key(str(row.get("club", "")), str(row.get("first", "")), str(row.get("last", "")))
		_stats_rows[k] = {"year": 0, "games": float(row["games"]), "possessions": float(row["possessions"]),
				"metres_gained": float(row["metres_gained"]), "bounces": float(row["bounces"]),
				"rebound50s": float(row["rebound50s"])}


## The file's rows as maps by header; none when it is missing.
static func _read_csv(path: String) -> Array:
	var out := []
	if not FileAccess.file_exists(path):
		return out
	var f := FileAccess.open(path, FileAccess.READ)
	var head := f.get_csv_line()
	while not f.eof_reached():
		var cells := f.get_csv_line()
		if cells.size() < head.size():
			continue
		var row := {}
		for i in head.size():
			row[head[i]] = cells[i]
		out.append(row)
	return out


## A real player of the data season: his curated DNA and his season numbers,
## matched on the club and name he has in the data files.
static func stamp_real(p: Dictionary, data_season: int) -> void:
	_load()
	var k := _key(str(p.get("data_club", p.get("club", ""))), str(p.get("first", "")), str(p.get("last", "")))
	if not p.has("dna_curated"):
		# Every real player carries the key, empty when he is on no list: the
		# curated lists are then the whole story (Roles.is_tagger).
		p["dna_curated"] = (_curated_rows[k] as Dictionary).duplicate(true) if _curated_rows.has(k) else {}
	if _stats_rows.has(k) and not p.has("dna_stats"):
		var s: Dictionary = (_stats_rows[k] as Dictionary).duplicate()
		s["year"] = data_season
		p["dna_stats"] = s


## The rows on the curated list no player took, for the data check.
static func unmatched_curated(players: Array) -> Array:
	_load()
	var seen := {}
	for p in players:
		seen[_key(str(p.get("data_club", p.get("club", ""))), str(p.get("first", "")), str(p.get("last", "")))] = true
	var out := []
	for k in _curated_rows:
		if not seen.has(k):
			out.append(k)
	return out


# --- curated DNA in a career (sign-off Part 4) -----------------------------

## His curated tier in `key` as he carries it: capped by his games unless the
## list fixed it. Cheap (no lines are read), for a sort such as the captaincy's.
static func curated_tier(p: Dictionary, key: String) -> int:
	var c = curated_of(p).get(key)
	if not (c is Dictionary):
		return 0
	var t := int((c as Dictionary).get("tier", 0))
	if FLAVOUR.has(key) or bool((c as Dictionary).get("fixed", false)):
		return t
	return mini(t, games_cap(career_games(p)))


## Give him curated `key` at `tier` (0 takes it away).
static func give(p: Dictionary, key: String, tier: int, fixed: bool) -> void:
	var cur: Dictionary = curated_of(p).duplicate(true)
	if tier <= 0:
		cur.erase(key)
	else:
		cur[key] = {"tier": clampi(tier, BRONZE, LEGEND), "fixed": fixed}
	p["dna_curated"] = cur


## A generated player is rarely born with curated DNA (sign-off Part 4:
## "Evasion, Stoppage Craft and Torpedo are rare innate"; Tagger and
## Leadership are mostly earned, Basketball innate or inherited). The chance
## per kind; its own dice, so nothing else in the class moves.
const INNATE := {"tagger": 0.006, "evasion": 0.012, "stoppage_craft": 0.012, "leadership": 0.004, "big_game": 0.004,
		"torpedo": 0.006, "basketball": 0.004}
## The tier of a rolled one, Bronze to Hall of Fame (8/16/32/44 from the top,
## the curated lists' own shape).
const ROLL_SPLIT := [0.44, 0.32, 0.16, 0.08]


## Rolls each generated player in the class once per innate kind, at its INNATE chance, with the tier from ROLL_SPLIT; curated players are left alone. Seeded by salt.
static func roll_innate(cls: Array, salt: String) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["football-dna", salt])
	for p in cls:
		for key in INNATE:
			var roll := rng.randf()
			var split := rng.randf()
			if not bool(p.get("generated", false)) or curated_of(p).has(key):
				continue
			if roll < float(INNATE[key]):
				var t := BRONZE
				var acc := 0.0
				for i in ROLL_SPLIT.size():
					acc += float(ROLL_SPLIT[i])
					if split < acc:
						t = BRONZE + i
						break
				if key != "basketball":
					give(p, key, t, false)
		if not p.has("dna_curated"):
			p["dna_curated"] = {}
	_one_basketball(cls, salt)


## Basketball background goes to exactly one made-up player in each draft class
## (director 18 Dec 2026: "pendles and then one every draft with invented
## characters"), its tier from ROLL_SPLIT like the other rolled kinds. Its own
## dice: roll_innate still draws its old basketball rolls, so no other player in
## the class moves.
static func _one_basketball(cls: Array, salt: String) -> void:
	var pool: Array = []
	for p in cls:
		if bool(p.get("generated", false)):
			pool.append(p)
	if pool.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(["basketball", salt])
	var p: Dictionary = pool[rng.randi_range(0, pool.size() - 1)]
	var split := rng.randf()
	var t := BRONZE
	var acc := 0.0
	for i in ROLL_SPLIT.size():
		acc += float(ROLL_SPLIT[i])
		if split < acc:
			t = BRONZE + i
			break
	if curated_tier(p, "basketball") < t:
		give(p, "basketball", t, false)


## Games in a season a curated DNA needs to climb.
const CLIMB_GAMES := 12
## A strong season: his influence a game in this top share of the players
## with CLIMB_GAMES games or more.
const STRONG_SHARE := 1.0 / 3.0
## A tagging season: his pressure acts a game in this top share of them.
const TAG_SHARE := 1.0 / 3.0
## Age a curated DNA can slip from, in a season that was not strong.
const DECLINE_AGE := 30.0
## Seasons as captain or vice-captain, with a final played, that earn
## Leadership; tagging seasons running that earn Tagger.
const LEAD_SEASONS := 2
## Tagging seasons running that earn Tagger.
const TAG_SEASONS := 2


## At the season's close (GameState._close_season_awards), for every listed
## player ({id: p}): his production numbers become this season's (8 games or
## none), and each curated DNA climbs a tier after a strong season of 12
## games or more when his career games allow the next tier, or slips a tier
## after 30 in a season that was not strong. Leadership counts a season as
## captain or vice-captain as strong, Tagger a tagging season. Returns
## [[id, key, old tier, new tier], ...].
static func offseason_update(players: Dictionary, book: Dictionary, tally: Dictionary, year: int,
		leaders: Dictionary) -> Array:
	var out := []
	var infl := []
	var press := []
	for id in book:
		var row: Dictionary = book[id]
		if int(row.get("games", 0)) >= CLIMB_GAMES:
			press.append(StatBook.per_game(row, "pressure_acts"))
			var t: Dictionary = tally.get(id, {})
			infl.append(float(t.get("influence", 0.0)) / maxf(1.0, float(t.get("games", 1))))
	var strong_line := _top_line(infl, STRONG_SHARE)
	var tag_line := _top_line(press, TAG_SHARE)
	for id in players:
		var p: Dictionary = players[id]
		var row: Dictionary = book.get(id, {})
		var games := int(row.get("games", 0))
		p["dna_stats"] = {"year": year, "games": games,
				"possessions": StatBook.per_game(row, "contested_possessions") + StatBook.per_game(row, "uncontested_possessions") if games > 0 else 0.0,
				"metres_gained": StatBook.per_game(row, "metres_gained") if games > 0 else 0.0,
				"bounces": StatBook.per_game(row, "running_bounces") if games > 0 else 0.0,
				"rebound50s": StatBook.per_game(row, "rebounds") if games > 0 else 0.0}
		var t: Dictionary = tally.get(id, {})
		var strong := games >= CLIMB_GAMES and float(t.get("influence", 0.0)) / maxf(1.0, float(t.get("games", 1))) >= strong_line
		var tagging := games >= CLIMB_GAMES and StatBook.per_game(row, "pressure_acts") >= tag_line
		var leader := leaders.has(id)
		var finals := int(p.get("finals_games", 0)) > int(p.get("dna_finals_seen", 0))
		p["dna_finals_seen"] = int(p.get("finals_games", 0))
		var marks: Dictionary = (p.get("dna_marks", {}) as Dictionary).duplicate()
		marks["lead"] = int(marks.get("lead", 0)) + (1 if leader else 0)
		marks["finals"] = int(marks.get("finals", 0)) + (1 if finals else 0)
		marks["tag"] = int(marks.get("tag", 0)) + 1 if tagging else 0
		p["dna_marks"] = marks
		var cap := games_cap(career_games(p))
		var cur: Dictionary = curated_of(p)
		for key in CURATED:
			var c = cur.get(key)
			var was := 0 if not (c is Dictionary) else int((c as Dictionary).get("tier", 0))
			var fixed := c is Dictionary and bool((c as Dictionary).get("fixed", false))
			var good := strong
			if key == "leadership":
				good = strong or (leader and games >= CLIMB_GAMES) or (finals and games >= CLIMB_GAMES)
			elif key == "tagger":
				good = tagging
			elif key == "big_game":
				good = strong and finals
			var now := was
			if was == 0:
				# Earned in a career: Leadership after seasons leading with a
				# final played, Tagger after tagging seasons running.
				if key == "leadership" and int(marks["lead"]) >= LEAD_SEASONS and int(marks["finals"]) > 0:
					now = BRONZE
				elif key == "tagger" and int(marks["tag"]) >= TAG_SEASONS:
					now = BRONZE
			elif good and games >= CLIMB_GAMES and was < LEGEND:
				var nxt := was + 1
				if nxt <= cap or (nxt == LEGEND and cap >= LEGEND):
					now = nxt
			elif not good and float(p.get("age", 0.0)) >= DECLINE_AGE:
				now = was - 1
			if now != was:
				give(p, key, now, fixed)
				cur = curated_of(p)
				out.append([str(id), key, was, now])
	return out


## The value at the top `share` of `vals` (INF with none).
static func _top_line(vals: Array, share: float) -> float:
	if vals.is_empty():
		return INF
	var v := vals.duplicate()
	v.sort()
	return float(v[clampi(int(floor(v.size() * (1.0 - share))), 0, v.size() - 1)])
