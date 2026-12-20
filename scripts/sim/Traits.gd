class_name Traits
extends RefCounted
## The player traits that are not DNA: Unicorn, Fine Wine, the wet-weather
## player, the Basketball background and Hothead (director: "these dont count
## toward the max dna count"). His DNA is p["dna"] (PlayerDNA, docs/DNA.md).
## The old Football DNA, its line synergies and the traits before it retired on
## 21 Dec 2026 (director: "Now, before the brain"; "No DNA edges until the
## brain"; "They go with the old DNA"). Also every position a player can be
## picked in (plays, positions_of).

## key -> label, what it reads ("stat"), what it does and how a recruiter
## would put it ("scout"). "max" marks a bad trait (at or below): Hothead.
const DEFS := {
	"basketball": {"label": "Basketball background", "stat": "", "kind": "flavour",
			"text": "A little more time and space with the ball.",
			"scout": "Grew up on the basketball court."},
	"hothead": {"label": "Hothead", "stat": "discipline", "max": 29, "kind": "bad",
			"text": "Gives away 50% more clangers and free kicks, 65% more 50-metre penalties, and is 75% more likely to be reported, on heavier charges.",
			"scout": "Gives away too many free kicks."},
}

## Born, not trained (director, 2026-10-08): a player whose game defies his
## size - a key-position body with a small player's game, or one who plays
## every job - extremely rare. Only the hand-picked few (GameDB.UNICORNS:
## utilities who can ruck, director 2026-12-13); flagged p["unicorn"]. He
## can be picked at forward, midfield and back.
const EARNED := {
	"unicorn": {"label": "Unicorn", "text": "Plays forward, midfield and back.",
			"scout": "Can play anywhere on the ground."},
	"fine_wine": {"label": "Fine Wine",
			"text": "Lasts like the real Fine Wine players: his career length is rolled from theirs, and retirement comes up to three years later (40 at the latest).",
			"scout": "Gets better with age.",
			"earn": "Born with it, not trained: every real player with 60 or more games in seasons aged 32 or older, and about 1 draftee in 52."},
}
## The lines a Unicorn can play.
const UNICORN_LINES := ["FWD", "MID", "DEF"]


## The wet-weather player (ARD-M4-016, the director's call): a contested
## ball-winner with clean hands, earned from the stats; it does something only
## when it's wet.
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
## chance of possessing the trait too"). Born, not trained, like Unicorn. A real player has it when the director approved him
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


## Basketball background (director, #2344 sign-off, 2026-11-29; 18 Dec 2026:
## "pendles and then one every draft with invented characters"): a tier,
## Bronze to Legend, kept as p["basketball"] (1 to 5). Pendlebury has it at
## Legend from the director's list; one made-up player in each draft class rolls
## it (roll_basketball); a son inherits his father's (FamilyTies). In a match it
## cuts his clangers a little, at his tier's share (MatchSim._time_and_space).
const BASKETBALL_TIERS := ["", "Bronze", "Silver", "Gold", "Hall of Fame", "Legend"]
## The share of the effect at each tier (Bronze 25% to Legend 115%).
const BASKETBALL_SHARE := [0.0, 0.25, 0.5, 0.75, 1.0, 1.15]
## The real players the director gave it, by data-season club and name, at their tier.
const BASKETBALL_REAL := {"COL|Scott|Pendlebury": 5}
## The season BASKETBALL_REAL describes: only that start stamps it.
const BASKETBALL_SEASON := 2026
## A rolled one's tier, Bronze to Hall of Fame (44/32/16/8 from Bronze up).
const BASKETBALL_ROLL_SPLIT := [0.44, 0.32, 0.16, 0.08]


## His Basketball background tier, 0 for none (Bronze 1 to Legend 5).
static func basketball_tier(p: Dictionary) -> int:
	return clampi(int(p.get("basketball", 0)), 0, BASKETBALL_TIERS.size() - 1)


## The share of the Basketball background's effect he brings (0 without it).
static func basketball_share(p: Dictionary) -> float:
	return float(BASKETBALL_SHARE[basketball_tier(p)])


## Give him a Basketball background at `tier` (0 takes it away).
static func give_basketball(p: Dictionary, tier: int) -> void:
	if tier <= 0:
		p.erase("basketball")
	else:
		p["basketball"] = clampi(tier, 1, BASKETBALL_TIERS.size() - 1)


## A real player of BASKETBALL_SEASON on the director's list gets his tier,
## matched on the club and name he has in the data files.
static func stamp_basketball(p: Dictionary) -> void:
	var k := "%s|%s|%s" % [str(p.get("data_club", p.get("club", ""))), str(p.get("first", "")), str(p.get("last", ""))]
	if BASKETBALL_REAL.has(k) and basketball_tier(p) < int(BASKETBALL_REAL[k]):
		give_basketball(p, int(BASKETBALL_REAL[k]))


## Basketball background goes to exactly one made-up player in each draft class,
## its tier from BASKETBALL_ROLL_SPLIT. Its own dice, seeded by salt.
static func roll_basketball(cls: Array, salt: String) -> void:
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
	var t := 1
	var acc := 0.0
	for i in BASKETBALL_ROLL_SPLIT.size():
		acc += float(BASKETBALL_ROLL_SPLIT[i])
		if split < acc:
			t = 1 + i
			break
	if basketball_tier(p) < t:
		give_basketball(p, t)


## A small forward marks below this contested (PlayerProfile's small forward).
const SMALL_MAX_CM := 22


## The definition of key among the traits and earned traits; Wet weather's own.
static func _def(key: String) -> Dictionary:
	if key == "wet_weather":
		return WET_WEATHER
	return DEFS.get(key, EARNED.get(key, {}))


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


## Whether key is a bad trait (one with a "max").
static func is_bad(key: String) -> bool:
	return (DEFS.get(key, {}) as Dictionary).has("max")


## A player's traits: Unicorn, the Basketball background, the wet-weather
## player, Fine Wine and Hothead, each if it applies.
static func of(p: Dictionary) -> Array:
	var out := []
	if is_unicorn(p):
		out.append("unicorn")
	if basketball_tier(p) > 0:
		out.append("basketball")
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


## Whether he has trait key.
static func has(p: Dictionary, key: String) -> bool:
	return of(p).has(key)
