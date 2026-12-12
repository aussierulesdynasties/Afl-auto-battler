class_name Traits
extends RefCounted
## Player traits and line synergies.
##
## A trait is earned from a player's current stats (so training can unlock
## one), and does one specific thing in a match. A player earns every good
## trait whose line he clears, up to five (director, 2026-11-12), plus Hothead
## if his discipline is poor. Synergies switch on
## when a line of the selected 18 carries the right mix of traits - so who
## you draft, trade for and pick matters beyond the overall rating.

## Football DNA (director, master sign-off on #2344, 2026-11-29): key ->
## label, what it reads ("stat": an attribute or a blend for skill DNA, a
## season number for production DNA, "" for curated), who can hold it, what it
## does and how a recruiter would put it ("scout"). "min" is the Bronze line
## (Training's "N to go"); every tier's line is FootballDNA.LINES. The keys
## stay as they were where a kind carried on (ball_magnet is Accumulator;
## Ruck king became Tap ruck, Big-game player became Leadership, curated).
## "max" marks a bad trait (at or below): Hothead, outside Football DNA.
const DEFS := {
	"ball_magnet": {"label": "Accumulator", "stat": "possessions", "roles": ["MID", "DEF", "FWD"], "kind": "production", "min": 18.39,
			"text": "Wins more of the ball in general play.",
			"scout": "Finds the footy all day."},
	"line_breaker": {"label": "Line-breaker", "stat": "line_breaking", "roles": ["MID", "DEF", "FWD"], "kind": "production", "min": 342.9,
			"text": "Each carry gains more ground, and more chains reach inside 50.",
			"scout": "Breaks the lines with his run and carry."},
	"rebounder": {"label": "Rebounding defender", "stat": "rebound50s", "roles": ["DEF"], "kind": "production", "min": 3.75,
			"text": "Takes it out of defence: rebounds gain more ground.",
			"scout": "Sets up the rebound out of defensive 50."},
	"bull": {"label": "Contested bull", "stat": "contested_ball", "min": 56.0, "roles": ["MID", "RUCK"], "kind": "skill",
			"text": "Wins more clearances, and keeps the ball when tackled.",
			"scout": "Wins it at the coalface and gets it out."},
	"tap_ruck": {"label": "Tap ruck", "stat": "ruck", "min": 67.0, "roles": ["RUCK"], "kind": "skill",
			"text": "Wins more hit-outs, more of them to a team-mate's advantage.",
			"scout": "Dominates the hit-outs."},
	"mobile_ruck": {"label": "Mobile ruck", "stat": "ruck_mobility", "min": 46.67, "roles": ["RUCK"], "kind": "skill",
			"text": "Wins more of the ball himself at stoppages and around the ground, and is a marking target forward.",
			"scout": "A ruckman who plays like a midfielder."},
	"aerial": {"label": "Aerial threat", "stat": "contested_marking", "min": 39.0, "roles": ["FWD"], "kind": "skill",
			"text": "Marks more often in marking contests all over the ground.",
			"scout": "A strong contested mark inside 50."},
	"gorilla": {"label": "Gorilla forward", "stat": "gorilla", "min": 51.5, "roles": [], "apos": "Key Forward", "kind": "skill",
			"text": "Wins more of his one-on-one marking contests against key defenders.",
			"scout": "Too strong for his opponent one-on-one."},
	"leading_forward": {"label": "Leading forward", "stat": "leading", "min": 59.0, "roles": ["FWD"], "kind": "skill",
			"text": "Wins more marks on the lead inside 50.",
			"scout": "Leads hard and presents up at the ball."},
	"crumber": {"label": "Crumber", "stat": "forward_craft", "min": 35.0, "roles": ["FWD"], "small": true, "kind": "skill",
			"text": "A small forward: more often the one at the fall of the ball, and more goals from shots that are not from a mark.",
			"scout": "Lives at the feet of the pack."},
	"sharpshooter": {"label": "Sharpshooter", "stat": "goalkicking", "min": 48.0, "roles": [], "kind": "skill",
			"text": "Kicks more goals from the same shots.",
			"scout": "Kicks straight, set shot or on the run."},
	"playmaker": {"label": "Playmaker", "stat": "vision", "min": 48.0, "roles": [], "kind": "skill",
			"text": "Shots from his inside-50 kicks are more likely to be goals.",
			"scout": "Sets up goals with clever ball use going inside 50."},
	"interceptor": {"label": "Interceptor", "stat": "reading_play", "min": 66.0, "roles": ["DEF"], "kind": "skill",
			"text": "Takes more intercept marks and spoils more of the balls into defence. Drawn to the loose man's job.",
			"scout": "Reads the play and cuts off forward entries."},
	"backline_enforcer": {"label": "Backline enforcer", "stat": "one_on_one", "min": 77.0, "roles": [], "apos": "Key Defender", "kind": "skill",
			"text": "Wins more of his one-on-one contests against key forwards.",
			"scout": "Beats the big forward one-on-one."},
	"lockdown": {"label": "Lockdown", "stat": "pressure", "min": 59.0, "roles": ["DEF", "MID"], "kind": "skill",
			"text": "His direct opponent kicks fewer goals.",
			"scout": "Can shut down a dangerous opponent."},
	"def_forward": {"label": "Defensive forward", "stat": "pressure", "min": 52.0, "roles": ["FWD"], "own_role": true, "kind": "skill",
			"text": "Sent to their loose defender, keeps that player out of most contests.",
			"scout": "Works up the ground and keeps a loose defender honest."},
	"engine": {"label": "Engine", "stat": "endurance", "min": 61.0, "roles": [], "kind": "skill",
			"text": "Tires more slowly.",
			"scout": "Plays big minutes and keeps going late."},
	"time_and_space": {"label": "Time and space", "stat": "disposal", "min": 51.76, "roles": [], "kind": "skill",
			"text": "Makes fewer clangers and turnovers under pressure.",
			"scout": "Always seems to have time with the ball."},
	"tagger": {"label": "Tagger", "stat": "", "roles": [], "kind": "curated",
			"text": "His tagged man gets less of the ball, though he gives up some of his own.",
			"scout": "Can sit on a star and quieten him."},
	"evasion": {"label": "Evasion", "stat": "", "roles": [], "kind": "curated",
			"text": "Breaks tackles: caught or hurried less with the ball.",
			"scout": "Slippery: hard to lay a hand on."},
	"stoppage_craft": {"label": "Stoppage Craft", "stat": "", "roles": [], "kind": "curated",
			"text": "First to the ball more often straight off his ruckman's tap.",
			"scout": "Reads the ruckman's tap."},
	"leadership": {"label": "Leadership", "stat": "", "roles": [], "kind": "curated",
			"text": "Lifts in his own contests in last quarters.",
			"scout": "A leader who lifts when it matters."},
	"big_game": {"label": "Big Game", "stat": "", "roles": [], "kind": "curated",
			"text": "Lifts all match in big games: finals, his club's first game of the season, rivalry and marquee games, Gather Round and must-win games.",
			"scout": "Made for the big stage."},
	"torpedo": {"label": "Torpedo specialist", "stat": "", "roles": [], "kind": "curated",
			"text": "Long bombs: extra ground on his long kicks, but less certain where they land.",
			"scout": "Can roll a torpedo a long way."},
	"basketball": {"label": "Basketball background", "stat": "", "roles": [], "kind": "flavour",
			"text": "A little more time and space with the ball.",
			"scout": "Grew up on the basketball court."},
	"hothead": {"label": "Hothead", "stat": "discipline", "max": 29, "roles": [], "kind": "bad",
			"text": "Gives away 50% more clangers and free kicks, 65% more 50-metre penalties, and is 75% more likely to be reported, on heavier charges.",
			"scout": "Gives away too many free kicks."},
}

## key -> label, the line it needs ("" = the whole 18), the traits needed,
## the match effect, and the same in football words ("about", "does").
## Match-weighted re-solve (sign-off Part 6.3, director 2026-11-29): with the
## x2.5 ramp, a synergy's size is main's times F = main's average level over the
## 18 picked sides / the level now, capped at 1.0 (as FootballDNA.FULL). Running
## machine 0.333 / 0.641 = 0.52 (tiring 0.50 -> 0.74, runner 0.87 -> 0.93),
## then tiring 0.80 so interchanges reach the director's 28-30 (0.74 gave
## 26.2 a side over 1,000 paired matches against main's 28.5);
## Supply line 0.167 / 0.352 = 0.47 (1.22 -> 1.10). The rest are on no more
## often than on main (Intercept wall: on nowhere on main, 0.006 now), so keep
## their size.
const SYNERGIES := {
	"engine_room": {"label": "Engine room", "line": "", "needs": {"bull": 4}, "power": 0.145, "power2": 1.80,
			"text": "+13% stoppage wins, and each clearance gains 80% more ground.",
			"about": "Contested bulls who win the stoppages together.", "does": "Wins more of the stoppages and clears them further."},
	"tall_small": {"label": "Tall-small forward line", "line": "FWD", "needs": {"aerial": 2, "crumber": 2}, "power": 1.32,
			"text": "+30% goal chance on every shot at goal.",
			"about": "Aerial threats up forward with crumbers at their feet.", "does": "Turns more of its shots into goals."},
	"intercept_wall": {"label": "Intercept wall", "line": "DEF", "needs": {"interceptor": 2, "lockdown": 1}, "power": 0.84,
			"text": "-16% on the opposition's goal chance.",
			"about": "Interceptors who read the ball in the air down back, with a stopper on the lead.", "does": "The opposition kick fewer goals."},
	"lockdown_unit": {"label": "Lockdown unit", "line": "", "needs": {"lockdown": 3}, "power": 1.16,
			"text": "+16% pressure on the opposition.",
			"about": "Three stoppers who squeeze the opposition all over the ground.", "does": "Puts more pressure on the ball."},
	"supply_line": {"label": "Supply line", "line": "", "needs": {"ball_magnet": 3, "playmaker": 1}, "power": 1.10,
			"text": "+10% metres gained per disposal.",
			"about": "Ball-users feeding a playmaker going forward.", "does": "Gains more ground with every disposal."},
	"running_machine": {"label": "Running machine", "line": "", "needs": {"engine": 3}, "power": 0.80, "power2": 0.93,
			"text": "The whole side tires 20% slower, and a runner who takes it unopposed is tackled or hurried 7% less often.",
			"about": "A side of endurance runners.", "does": "Tires more slowly and finds the spare runner."},
}
## The five-trait cap, said wherever a synergy's needs are (bug bash 5): a
## player past five keeps the five he clears by the most (Traits.of).
const SYNERGY_CAP_NOTE := "A player carries five Football DNA at most: a sixth he clears doesn't count for a synergy."

## Born, not trained (director, 2026-10-08): a player whose game defies his
## size - a key-position body with a small player's game, or one who plays
## every job - extremely rare. A hand-picked few (GameDB.UNICORNS) and about
## one tall prospect in two or three draft classes; flagged p["unicorn"]. He
## can be picked at forward, midfield and back. On the ground he also
## fills one missing slot in one synergy (director, 2026-10-06): the first, in
## SYNERGIES order, that it completes, in his line for a line synergy. He never
## switches on two, and never one that needs more than the one slot.
const EARNED := {
	"unicorn": {"label": "Unicorn", "text": "Plays forward, midfield and back. On the ground, fills one missing place in one synergy.",
			"scout": "Can play anywhere on the ground."},
	"fine_wine": {"label": "Fine Wine",
			"text": "Lasts like the real Fine Wine players: his career length is rolled from theirs, and retirement comes up to three years later (40 at the latest).",
			"scout": "Gets better with age.",
			"earn": "Born with it, not trained: every real player with 60 or more games in seasons aged 32 or older, and about 1 draftee in 52."},
}
## The lines a Unicorn can play.
const UNICORN_LINES := ["FWD", "MID", "DEF"]

## The wet-weather player (ARD-M4-016, the director's call): a contested
## ball-winner with clean hands. Earned from the stats like any trait, but on
## top of the five, so it never pushes another trait or a synergy out; it does
## something only when it's wet.
const WET_WEATHER := {"label": "Wet-weather player", "contested_ball": 51, "disposal": 48,
		"text": "In the wet: wins 10% more of the ball and makes 20% fewer clangers.",
		"scout": "Thrives when it's greasy."}
## Measured to land the copy's 10% more of the ball in the wet (bug bash 5
## audit: 1.10 gave +7.4% disposals).
const WET_BALL := 1.135
## A Wet-weather player's clanger rate in the wet, against an ordinary player's.
const WET_CLANGERS := 0.80


## Real players the published evidence names as better in the wet
## (docs/research/WET_WEATHER_PLAYERS.md, #444). They have it by name; everyone
## else earns it by the stat rule (the director: "Evidence + stats",
## 2026-10-06). Their wet record isn't in their ratings.
## Keyed by the real list's id and name together, so a created player who
## happens to share a name never inherits it.
const WET_NAMED := {"GWS_6": "Lachie Whitfield", "GEE_35": "Patrick Dangerfield"}


## Whether he is a Wet-weather player: named in WET_NAMED, or contested ball and disposal both at WET_WEATHER's marks.
static func wet_weather(p: Dictionary) -> bool:
	if str(WET_NAMED.get(str(p.get("id", "")), "-")) == str(p.get("real_name", "")):
		return true
	var attr: Dictionary = p.get("attr", {})
	return int(attr.get("contested_ball", 0)) >= int(WET_WEATHER["contested_ball"]) 			and int(Attributes.disposal_of(attr, 0.0)) >= int(WET_WEATHER["disposal"])


## Fine Wine (director, 2026-11-13: "when a player has unnatural longevity
## like Zorko, Gawn, Pendlebury etc / every draftee should have a very slim
## chance of possessing the trait too"). Born, not trained, and on top of the
## five like Unicorn. A real player has it when the director approved him
## (2026-11-13: "research players who played a lot of games or significant
## numbers games past the age of 32 and bring me a list of players for my
## approval"): FINE_WINE_GAMES or more games in seasons he turned
## FINE_WINE_FROM_AGE or older, 72 players 1990-2026 (data/fine_wine.csv, built by
## tools/build_fine_wine.py). Every draftee whose career is still ahead of him
## rolls FINE_WINE_DRAFTEE_ODDS once (Prospects.roll_fine_wine) and carries
## p["fine_wine"]. Every club alike.
##
## The odds match the rate real draftees reached the same mark (director's
## choice): 54 of the 2,789 who joined a list at 21 or younger (1991 on, born by
## 1990, played or not), 1 in 52 (docs/archive/FINE_WINE_EVIDENCE.md). A drafted one's
## career length is rolled from the real Fine Wine careers (Growth.career_last);
## retirement reads FINE_WINE_YEARS (Prospects.should_retire).
const FINE_WINE_FROM_AGE := 32
## Games from FINE_WINE_FROM_AGE that give a real player Fine Wine.
const FINE_WINE_GAMES := 60
## A draftee's chance of Fine Wine.
const FINE_WINE_DRAFTEE_ODDS := 1.0 / 52.0
## His decline runs this many years behind his age, and every retirement age.
const FINE_WINE_YEARS := 3.0
## A yearly loss, once it starts, is this share of a normal one.
const FINE_WINE_SLOPE := 0.7
## The real Fine Wine players file.
const FINE_WINE_CSV := "res://data/fine_wine.csv"
static var _fine_wine_real := {}
static var _fine_wine_loaded := false


## Whether he has Fine Wine: the flag a drafted roll set, or a real player whose
## real career is on the approved list (keyed by his real name and date of birth, so a created
## player who shares a name never inherits it).
static func fine_wine(p: Dictionary) -> bool:
	if bool(p.get("fine_wine", false)):
		return true
	if bool(p.get("generated", false)):
		return false
	var dob := str(p.get("dob", ""))
	if dob == "":
		return false
	if not _fine_wine_loaded:
		_load_fine_wine()
	var real := str(p.get("real_name", "%s %s" % [str(p.get("first", "")), str(p.get("last", ""))]))
	return _fine_wine_real.has("%s|%s" % [real, dob])


## Reads the Fine Wine players file once into "first last|dob" keys. A missing file logs an error.
static func _load_fine_wine() -> void:
	_fine_wine_loaded = true
	_fine_wine_real = {}
	var f := FileAccess.open(FINE_WINE_CSV, FileAccess.READ)
	if f == null:
		push_error("Fine Wine list %s is missing; no real player has it." % FINE_WINE_CSV)
		return
	var header := f.get_csv_line()
	var at := {}
	for i in range(header.size()):
		at[header[i]] = i
	while not f.eof_reached():
		var row := f.get_csv_line()
		if row.size() < header.size():
			continue
		_fine_wine_real["%s %s|%s" % [row[at["first"]], row[at["last"]], row[at["dob"]]]] = true


## A synergy's match effect, as MatchSim applies it ("power" in SYNERGIES):
## an added stoppage-win share for the Engine room, a multiplier for the rest.
static func power(key: String) -> float:
	return float(power_tune.get(key, (SYNERGIES.get(key, {}) as Dictionary).get("power", 1.0)))


## A synergy's second effect, where it has one ("power2"; tuned as key + "2").
static func power2(key: String) -> float:
	return float(power_tune.get(key + "2", (SYNERGIES.get(key, {}) as Dictionary).get("power2", 1.0)))


## Audits only: a synergy's power to try without a commit ({key: power}).
## Empty in play and in every test.
static var power_tune := {}


## Good traits a player can carry (director, 2026-11-12: "at maximum 5 traits
## + unicorn"). Unicorn, Wet-weather player, Fine Wine and Hothead come on top.
## Past five, he keeps the five he clears by the most.
const MAX_GOOD := 5
## A small forward for Crumber marks below this contested (re-solved with the
## thresholds above: the same share of forwards as before).
const SMALL_MAX_CM := 22
## Good traits that come on top of the five.
const ON_TOP := ["unicorn", "wet_weather", "fine_wine"]
## Each line's name.
const LINE_NAMES := {"RUCK": "ruck", "MID": "midfield", "DEF": "defence", "FWD": "forward line"}


## The definition of key among the traits, earned traits and synergies; Wet weather's own.
static func _def(key: String) -> Dictionary:
	if key == "wet_weather":
		return WET_WEATHER
	return DEFS.get(key, EARNED.get(key, SYNERGIES.get(key, {})))


## The trait's label; the key when it has none.
static func label(key: String) -> String:
	return str(_def(key).get("label", key))


## The trait's description.
static func text(key: String) -> String:
	return str(_def(key).get("text", ""))


## The trait in a recruiter's words, for scouting a player (no numbers).
static func scout(key: String) -> String:
	return str(_def(key).get("scout", text(key)))


## His own position, second position and any learned (as Ratings.positions;
## kept here so Traits stays free of other scripts for the test runners).
static func _positions(p: Dictionary) -> Array:
	var out := [str(p.get("own_role", p.get("role", "")))]
	var r2 := str(p.get("role2", ""))
	if r2 != "" and not out.has(r2):
		out.append(r2)
	for r in p.get("learned", []):
		if not out.has(str(r)):
			out.append(str(r))
	if p.has("attr"):
		for line in Rating.natural_lines(Rating.apos_of(p)):
			if not out.has(line):
				out.append(line)
	if is_unicorn(p):
		for line in UNICORN_LINES:
			if not out.has(line):
				out.append(line)
	for line in p.get("utility", []):
		if not out.has(str(line)):
			out.append(str(line))
	return out


## Every position he can be picked in.
static func positions_of(p: Dictionary) -> Array:
	return _positions(p)


## Whether he can be picked at `role`: his own, second or a learned position.
static func plays(p: Dictionary, role: String) -> bool:
	return _positions(p).has(role)


## Forward, midfield and back all among the positions he can be picked in.
static func is_unicorn(p: Dictionary) -> bool:
	return bool(p.get("unicorn", false))


## A trait's stat as he has it: an attribute, or "ovr", his OVR read from
## the attributes (the Big-game player: star power is OVR's job,
## RATING_REBUILD §2).
static func stat_of(p: Dictionary, stat: String) -> int:
	if stat == "ovr":
		return int(Rating.ovr(p, 0))
	var v = FootballDNA.stat_value(p, stat)
	return 0 if v == null else int(v)


## Whether key is a bad trait (one with a "max").
static func is_bad(key: String) -> bool:
	return (DEFS.get(key, {}) as Dictionary).has("max")


## A player's traits: Unicorn, then his Football DNA (FootballDNA.of: at most
## five, curated first, then the highest tier, then the furthest past its
## line, and the Basketball background flavour on top), then the wet-weather
## player, Fine Wine and Hothead if they apply.
static func of(p: Dictionary) -> Array:
	# Audits only (tools/audit/delta50_impl.gd, traits median/off): the player's
	# traits held fixed, so a skill can be measured on its own. No list or save
	# player carries this key.
	if p.has("traits_fixed"):
		return p["traits_fixed"]
	var out := []
	if is_unicorn(p):
		out.append("unicorn")
	for g in FootballDNA.of(p):
		out.append(g[0])
	if wet_weather(p):
		out.append("wet_weather")
	if fine_wine(p):
		out.append("fine_wine")
	var attr: Dictionary = p.get("attr", {})
	for key in DEFS:
		var d: Dictionary = DEFS[key]
		if d.has("max") and int(Attributes.value(attr, str(d["stat"]), 0.0)) <= int(d["max"]):
			out.append(key)
	return out


## His Football DNA tier in `key`, 0 for none (Bronze 1 to Legend 5). An
## audit's fixed traits hold at Hall of Fame.
static func tier(p: Dictionary, key: String) -> int:
	if p.has("traits_fixed"):
		return FootballDNA.HALL_OF_FAME if (p["traits_fixed"] as Array).has(key) else 0
	return FootballDNA.tier(p, key)


## {key: tier} of all his Football DNA (one FootballDNA.of call, for a match's
## cache). An audit's fixed traits hold at Hall of Fame.
static func tier_map(p: Dictionary) -> Dictionary:
	if p.has("traits_fixed"):
		var out := {}
		for k in p["traits_fixed"]:
			out[k] = FootballDNA.HALL_OF_FAME
		return out
	return FootballDNA.tiers_of(p)


## "Lockdown, Gold": a DNA as the card writes it ("Lockdown" for a key with
## no tier, a bad trait or an earned one).
static func label_with_tier(p: Dictionary, key: String) -> String:
	var t := tier(p, key)
	return label(key) if t <= 0 else "%s, %s" % [label(key), FootballDNA.tier_name(t)]


## His own position: the list's, kept through a match-day slot or a trial
## (Ratings._for_slot, _with_trial set "own_role").
static func own_role(p: Dictionary) -> String:
	return str(p.get("own_role", p.get("role", "")))


## Whether his positions let him earn trait `key` (Traits.of's rule; Training's
## near list and stat focus use it): an "own_role" trait needs his own position.
static func role_can_earn(p: Dictionary, key: String, roles: Array) -> bool:
	if (DEFS[key] as Dictionary).has("apos"):
		return Rating.apos_of(p) == str(DEFS[key]["apos"])
	if str((DEFS[key] as Dictionary).get("kind", "skill")) not in ["skill", "production"]:
		return false
	var need_roles: Array = (DEFS[key] as Dictionary)["roles"]
	if need_roles.is_empty():
		return true
	if bool((DEFS[key] as Dictionary).get("own_role", false)):
		return need_roles.has(own_role(p))
	for r in roles:
		if need_roles.has(r):
			return true
	return false


## Whether he has trait key.
static func has(p: Dictionary, key: String) -> bool:
	return of(p).has(key)


## Trait counts per line for a set of on-ground players:
## {"": {trait: n}, "MID": {...}, ...}
static func _counts(ground: Array) -> Dictionary:
	var out := {"": {}, "RUCK": {}, "MID": {}, "DEF": {}, "FWD": {}}
	for p in ground:
		var line := str(p.get("role", "MID"))
		for t in of(p):
			out[""][t] = int(out[""].get(t, 0)) + 1
			if out.has(line):
				out[line][t] = int(out[line].get(t, 0)) + 1
	return out


## Synergies ramp with Football DNA (director, #2344, 2026-11-29): each
## holder brings his tier's points (Bronze 1 to Legend 5) to the part he
## counts for. A part is full at 2 points for each holder it names, never
## under 4; for a need of 3 or more the ramp starts at half that (below it,
## nothing). Between, it rises in a straight line, and the synergy runs at its
## weakest part. It needs at least 2 holders on the ground, so one star never
## switches one on alone. A Unicorn fills WILD_POINTS of one part.
## Example: Lockdown unit (3 Lockdowns) is full at 6 points, nothing at 3:
## one Hall of Famer (4) runs it at a third, two Golds (6) in full.
const WILD_POINTS := 2
## The fewest holders a synergy needs.
const MIN_HOLDERS := 2


## Points a synergy part needs, times the approved ramp (director, #2344,
## 2026-11-29: "Raise synergy point thresholds by x2.5", so switching one on
## fully is a list-building choice, not every club's default).
const SYNERGY_POINTS_MULT := 2.5


## How far a synergy needing need holders runs on points: from 0 at the start (half the full points when need is 3 or more, else none) to 1 at full.
static func part_level(points: float, need: int) -> float:
	var full := float(maxi(4, 2 * need)) * SYNERGY_POINTS_MULT
	var start := full / 2.0 if need >= 3 else 0.0
	return clampf((points - start) / (full - start), 0.0, 1.0)


## {synergy: level 0-1} for a side's on-ground players.
## `cache`: a match's own {"id|role": tiers} (MatchSim), as a man's DNA changes in a
## match only with his role; with no cache, or a man with no id, worked out afresh.
static func levels(ground: Array, cache: Variant = null) -> Dictionary:
	var wild := wildcards(ground)
	var out := {}
	# Each man's DNA worked out once per call, not once per synergy need (row 217: the
	# check ran FootballDNA.of ~168 times a call, 2.4x slower seasons since #2372).
	var tiers := []
	for p in ground:
		var id := str(p.get("id", ""))
		if id == "" or cache == null:
			tiers.append(_tiers_first(p))
			continue
		var ck := "%s|%s" % [id, str(p.get("role", ""))]
		if not cache.has(ck):
			cache[ck] = _tiers_first(p)
		tiers.append(cache[ck])
	for key in SYNERGIES:
		var s: Dictionary = SYNERGIES[key]
		var line := str(s["line"])
		var level := 1.0
		var holders := {}
		for t in s["needs"]:
			var pts := 0.0
			for i in ground.size():
				var p: Dictionary = ground[i]
				if line != "" and str(p.get("role", "")) != line:
					continue
				var tr := int((tiers[i] as Dictionary).get(str(t), 0))
				if tr > 0:
					pts += float(FootballDNA.points(tr))
					holders[str(p.get("id", str(holders.size())))] = true
			if _filled(wild, key, str(t)) > 0:
				pts += float(WILD_POINTS)
				holders["wild"] = true
			level = minf(level, part_level(pts, int(s["needs"][t])))
		if holders.size() < MIN_HOLDERS:
			level = 0.0
		if level > 0.0:
			out[key] = level
	return out


## {key: tier} as tier() reads each key: an audit's fixed traits at Hall of Fame, else
## the first entry of FootballDNA.of for that key (FootballDNA.tier; tiers_of keeps the last).
static func _tiers_first(p: Dictionary) -> Dictionary:
	var out := {}
	if p.has("traits_fixed"):
		for k in p["traits_fixed"]:
			out[str(k)] = FootballDNA.HALL_OF_FAME
		return out
	for g in FootballDNA.of(p):
		if not out.has(str(g[0])):
			out[str(g[0])] = int(g[1])
	return out


## Synergies a side's on-ground players switch on, even partly.
static func active(ground: Array) -> Array:
	var lv := levels(ground)
	var out := []
	for key in SYNERGIES:
		if lv.has(key):
			out.append(key)
	return out


## A synergy's effect at `level`: the multiplier moved that share of the way
## from 1 (or, for Engine room's added stoppage share, that share of it).
static func power_at(key: String, level: float) -> float:
	if key == "engine_room":
		return power(key) * level
	return 1.0 + (power(key) - 1.0) * level


## The synergy's second power at level.
static func power2_at(key: String, level: float) -> float:
	return 1.0 + (power2(key) - 1.0) * level


## Which synergy slots the Unicorns on the ground fill: {synergy: [trait,
## player]}. Each Unicorn fills at most one slot, in the first synergy (in
## SYNERGIES order) that his slot completes and that is not already on; a
## line synergy only when he is playing in that line.
static func wildcards(ground: Array) -> Dictionary:
	var out := {}
	var unicorns := []
	for p in ground:
		if is_unicorn(p):
			unicorns.append(p)
	if unicorns.is_empty():
		return out
	var counts := _counts(ground)
	for u in unicorns:
		for key in SYNERGIES:
			if out.has(key):
				continue
			var s: Dictionary = SYNERGIES[key]
			var line := str(s["line"])
			if line != "" and str(u.get("role", "")) != line:
				continue
			var have: Dictionary = counts[line]
			var short := []
			for t in s["needs"]:
				var gap := int(s["needs"][t]) - int(have.get(t, 0))
				if gap > 0:
					short.append([str(t), gap])
			if short.size() == 1 and int(short[0][1]) == 1 and not of(u).has(str(short[0][0])):
				out[key] = [str(short[0][0]), u]
				break
	return out


## 1 when the wild slot for key holds trait t, else 0.
static func _filled(wild: Dictionary, key: String, t: String) -> int:
	return 1 if wild.has(key) and str(wild[key][0]) == t else 0


## Every synergy with how close the side is: [{key, active, have: {t: n},
## needs: {t: n}}], active ones first, then the nearest.
static func progress(ground: Array) -> Array:
	var counts := _counts(ground)
	var wild := wildcards(ground)
	var lv := levels(ground)
	var out := []
	for key in SYNERGIES:
		var s: Dictionary = SYNERGIES[key]
		var have_line: Dictionary = counts[str(s["line"])]
		var have := {}
		var missing := 0
		for t in s["needs"]:
			have[t] = mini(int(have_line.get(t, 0)) + _filled(wild, key, str(t)), int(s["needs"][t]))
			missing += int(s["needs"][t]) - int(have[t])
		out.append({"key": key, "active": lv.has(key), "level": float(lv.get(key, 0.0)), "missing": missing,
				"have": have, "needs": s["needs"]})
	out.sort_custom(func(a, b): return int(a["missing"]) < int(b["missing"]))
	return out


## The rule in full, no progress: "Requires 4 Contested bulls on the
## ground." / "Requires 2 Aerial threats and 2 Crumbers in the forward line."
static func requirement_text(key: String) -> String:
	var s: Dictionary = SYNERGIES.get(key, {})
	if s.is_empty():
		return ""
	var bits: PackedStringArray = []
	for t in s["needs"]:
		var n := int(s["needs"][t])
		var name := label(str(t))
		if n > 1:
			name = PLURALS.get(str(t), name + "s")
		bits.append("%d %s" % [n, name])
	var line := str(s["line"])
	var where := "in the %s" % str(LINE_NAMES.get(line, line)) if line != "" else "on the ground"
	# The points behind it (part_level): each holder brings his tier's points.
	var pts: PackedStringArray = []
	for t in s["needs"]:
		var full := roundi(float(maxi(4, 2 * int(s["needs"][t]))) * SYNERGY_POINTS_MULT)
		pts.append("%d points of %s" % [full, label(str(t))] if pts.is_empty() else "%d of %s" % [full, label(str(t))])
	return "Requires %s %s. Full at %s (Bronze 1 to Legend 5)." % [" and ".join(bits), where, " and ".join(pts)]


## Who in a side carries each trait a synergy needs, in its line:
## [[trait, [players]]] - the facts behind "On" or not, never a to-do list.
static func carriers(key: String, ground: Array) -> Array:
	var s: Dictionary = SYNERGIES.get(key, {})
	if s.is_empty():
		return []
	var line := str(s["line"])
	var wild := wildcards(ground)
	var out := []
	for t in s["needs"]:
		var names := []
		for p in ground:
			if line != "" and str(p.get("role", "")) != line:
				continue
			if of(p).has(str(t)):
				names.append(p)
		if _filled(wild, key, str(t)) > 0:
			names.append(wild[key][1])
		out.append([str(t), names])
	return out


## "Engine room (wins more of the stoppages)" - a synergy and what it does.
static func with_effect(key: String) -> String:
	var s: Dictionary = SYNERGIES.get(key, {})
	var does := str(s.get("does", ""))
	if does == "":
		return label(key)
	return "%s (%s)" % [label(key), does.trim_suffix(".").to_lower()]


## The plural words for a trait's holders.
const PLURALS := {"lockdown": "Lockdown players", "leadership": "leaders", "big_game": "big-game players", "time_and_space": "Time and space players",
		"evasion": "Evasion players", "stoppage_craft": "Stoppage Craft players", "basketball": "Basketball background players"}


## A synergy the side is one player short of, as a fact: "Tall-small forward
## line: 1 crumber short." (director, 2026-10-06: "Build it"). The first in
## SYNERGIES order; "" when none is exactly one player short (on, or two or
## more short). No swap is suggested: who to bring in is the player's call.
static func short_text(ground: Array) -> String:
	var gap := _one_short(ground)
	if gap.is_empty():
		return ""
	var name := str(PLURALS.get(str(gap[1]), "")).trim_suffix("s")
	if name == "":
		name = label(str(gap[1]))
	return "%s: 1 %s short." % [label(str(gap[0])), name.to_lower()]


## The same fact in a coach's words, for the This week sheet: "One short:
## Running machine (needs one more runner who never tires)." "" when none.
static func short_words(ground: Array) -> String:
	var gap := _one_short(ground)
	if gap.is_empty():
		return ""
	return "One short: %s (needs one more %s)." % [label(str(gap[0])), str(SHORT_WHO.get(str(gap[1]), label(str(gap[1])).to_lower()))]


## Who a synergy still needs, as a coach would say him.
const SHORT_WHO := {
	"bull": "contested ball winner", "aerial": "key forward who marks overhead",
	"crumber": "small forward who crumbs the ball", "interceptor": "defender who reads the ball in the air",
	"lockdown": "stopper", "ball_magnet": "ball magnet", "playmaker": "playmaker",
	"engine": "runner who never tires",
}


## [synergy key, trait key] for the first synergy exactly one player short, or [].
static func _one_short(ground: Array) -> Array:
	var rows := {}
	for r in progress(ground):
		rows[str(r["key"])] = r
	for key in SYNERGIES:
		var r: Dictionary = rows[key]
		# Holders enough in tier points already run it in full (Football DNA's ramp).
		if int(r["missing"]) != 1 or float(r["level"]) >= 1.0:
			continue
		for t in r["needs"]:
			if int(r["have"][t]) < int(r["needs"][t]):
				return [str(key), str(t)]
	return []


## "2/2 Contested bull (midfield)" style summary for one synergy row.
static func needs_text(row: Dictionary) -> String:
	var s: Dictionary = SYNERGIES[str(row["key"])]
	var bits: PackedStringArray = []
	for t in row["needs"]:
		bits.append("%d/%d %s" % [int(row["have"][t]), int(row["needs"][t]), label(str(t))])
	var line := str(s["line"])
	var where := " in the %s" % str(LINE_NAMES.get(line, line)) if line != "" else ""
	return ", ".join(bits) + where


## How far a player is from each trait he does not have: [{key, gap}] for
## gaps of 1-6 points, nearest first - Training shows these.
static func near(p: Dictionary) -> Array:
	var attr: Dictionary = p.get("attr", {})
	# His traits are read only once a trait passes the cheap tests (of() is
	# the dear part, and most men have nothing in reach): the same answer.
	var have = null
	var out := []
	var roles := [str(p.get("role", "")), str(p.get("role2", ""))]
	for key in DEFS:
		var d: Dictionary = DEFS[key]
		if d.has("max") or str(d.get("kind", "skill")) != "skill":
			continue
		if not role_can_earn(p, key, roles):
			continue
		if bool(d.get("small", false)) and int(attr.get("contested_marking", 0)) >= SMALL_MAX_CM:
			continue
		var gap := int(ceil(float(d["min"]))) - stat_of(p, str(d["stat"]))
		if gap < 1 or gap > 6:
			continue
		if have == null:
			have = of(p)
		if not (have as Array).has(key):
			out.append({"key": key, "gap": gap, "stat": str(d["stat"])})
	out.sort_custom(func(a, b): return int(a["gap"]) < int(b["gap"]))
	return out


## "4 Contested bulls", "1 Crumber": a count of a trait's carriers.
static func count_words(t: String, n: int) -> String:
	var name := label(t)
	if n != 1:
		name = str(PLURALS.get(t, name + "s"))
	return "%d %s" % [n, name]


## A recruit's synergy fit as a fact (row 103): "Completes Engine room: 4 of
## 4 Contested bulls with him." or "Engine room: 3 of 4 Contested bulls with
## him." Never whom to get. `row` is a GameState.synergy_fit row.
static func fit_text(row: Dictionary) -> String:
	var key := str(row["key"])
	var need := int(row["need"])
	var line := str((SYNERGIES[key] as Dictionary)["line"])
	var where := " in the %s" % str(LINE_NAMES.get(line, line)) if line != "" else ""
	var count := "%d of %s%s with him" % [int(row["have"]) + 1, count_words(str(row["trait"]), need), where]
	if bool(row["completes"]):
		return "Completes %s: %s." % [label(key), count]
	return "%s: %s." % [label(key), count]
