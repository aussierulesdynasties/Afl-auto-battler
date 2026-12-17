extends RefCounted
## The one attribute list (Director Bible 4.2.30a, docs/RATING_REBUILD.md §2):
## 18 attributes in four groups, every screen's list is Attributes', each
## attribute appears once in every list, and each reads one label everywhere.
## Every real player also has the director's roles (data/player_roles_2026.csv)
## and his DNA jobs (data/player_dna_2026.csv).
## The OVR read from them is tests/test_ratings.gd's. Run through
## tests/run_attributes_tests.gd.

var failures: Array[String] = []
var checks := 0

const ATTRIBUTES := preload("res://scripts/sim/Attributes.gd")


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_one_list")
	_t("_test_card_rows")
	_t("_test_prose_labels")
	_t("_test_groups_and_callouts")
	_t("_test_play_style_keys")
	_t("_test_screens_use_the_list")
	_t("_test_label")
	_t("_test_player_roles")
	_t("_test_player_dna")
	_t("_test_draftee_dna")
	_t("_test_listed_dna")
	print(Ran.line("Attributes", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## A script's constant, read without naming its class (several reach autoloads).
func _const(path: String, name: String) -> Variant:
	var script: Script = load(path)
	if script == null:
		return null
	return script.get_script_constant_map().get(name)


## Each key of `keys` once, and nothing else.
func _covers_once(keys: Array, what: String) -> void:
	var all: Array = ATTRIBUTES.KEYS
	_check(keys.size() == all.size(),
			"%s has %d entries, the list has %d" % [what, keys.size(), all.size()])
	for k in all:
		_check(keys.count(k) == 1, "%s has %s %d times, not once" % [what, k, keys.count(k)])


func _test_one_list() -> void:
	var keys: Array = ATTRIBUTES.KEYS
	_check(keys.size() == 18, "the rebuild's 18 attributes; got %d" % keys.size())
	var grouped: Array = ATTRIBUTES.PHYSICAL + ATTRIBUTES.TECHNICAL + ATTRIBUTES.FOOTY_IQ + ATTRIBUTES.MENTAL
	_covers_once(grouped, "the four groups")
	for k in keys:
		_check(keys.count(k) == 1, "%s is in the list once" % k)


func _test_card_rows() -> void:
	var rows: Array = ATTRIBUTES.CARD_ROWS
	var keys := []
	for row in rows:
		_check((row as Array).size() == 2 and str(row[1]) != "",
				"a card row is [key, label]: %s" % str(row))
		keys.append(str(row[0]))
	_covers_once(keys, "CARD_ROWS")
	# Group by group, in storage order.
	_check(keys == ATTRIBUTES.KEYS, "the card lists them group by group, Speed to Durability")
	_check(ATTRIBUTES.label("contested_ball") == "Contested ball", "contested_ball reads Contested ball")
	_check(ATTRIBUTES.label("reading_play") == "Reading the play", "reading_play reads Reading the play")


func _test_prose_labels() -> void:
	var prose: Dictionary = ATTRIBUTES.PROSE_LABELS
	_covers_once(prose.keys(), "PROSE_LABELS")
	var differ := []
	for k in prose:
		if str(prose[k]) != ATTRIBUTES.label(str(k)):
			differ.append(str(k))
	differ.sort()
	_check(differ == ["ruck"], "only ruck reads differently in a sentence; got %s" % str(differ))
	_check(prose["ruck"] == "Ruck work", "the sentence word is Ruck work")


func _test_groups_and_callouts() -> void:
	var keys := []
	var groups: Array = ATTRIBUTES.GROUPS
	_check(groups.size() == 4, "the stat guide has the four groups; got %d" % groups.size())
	for g in groups:
		keys.append_array(g[1])
	_covers_once(keys, "GROUPS")
	var callouts: Dictionary = ATTRIBUTES.CALLOUTS
	_check(callouts.keys() == ["DEF", "MID", "FWD", "RUCK"], "a callout for each line")
	for line in callouts:
		_check((callouts[line] as Array).size() == 3, "%s calls out three" % line)
		for pair in callouts[line]:
			_check(ATTRIBUTES.KEYS.has(str(pair[0])), "%s callout %s is an attribute" % [line, pair[0]])


func _test_play_style_keys() -> void:
	var style: Array = ATTRIBUTES.PLAY_STYLE_KEYS
	var expected := []
	for k in ATTRIBUTES.KEYS:
		if k != "discipline" and k != "durability":
			expected.append(k)
	var a := style.duplicate()
	a.sort()
	expected.sort()
	_check(a == expected, "plays like compares every key but discipline and durability")
	for k in style:
		_check(style.count(k) == 1, "%s is compared once" % k)


## Each screen's list is the one list, not a copy of it.
func _test_screens_use_the_list() -> void:
	var cases := [
		["res://scripts/ui/PlayerSheet.gd", "ATTR_ROWS", ATTRIBUTES.CARD_ROWS],
		["res://scripts/state/GameState.gd", "TRAIN_STATS", ATTRIBUTES.CARD_ROWS],
		["res://scripts/sim/PlayerProfile.gd", "ATTR_LABELS", ATTRIBUTES.PROSE_LABELS],
		["res://scripts/ui/FormationView.gd", "CALLOUT_ATTRS", ATTRIBUTES.CALLOUTS],
		["res://scripts/ui/StatGuide.gd", "GROUPS", ATTRIBUTES.GROUPS],
		["res://scripts/sim/PlaysLike.gd", "KEYS", ATTRIBUTES.PLAY_STYLE_KEYS],
	]
	_check(cases.size() == 6, "six screens and models use the list")
	for c in cases:
		var got: Variant = _const(str(c[0]), str(c[1]))
		_check(got != null, "%s has %s" % [c[0], c[1]])
		_check(got == c[2], "%s.%s is the Attributes list" % [c[0].get_file(), c[1]])


func _test_label() -> void:
	var guide: Script = load("res://scripts/ui/StatGuide.gd")
	_check(guide != null, "the stat guide loads")
	for row in ATTRIBUTES.CARD_ROWS:
		var k := str(row[0])
		_check(ATTRIBUTES.label(k) == str(row[1]), "%s reads %s" % [k, row[1]])
		_check(str(guide.call("_label_for", k)) == str(row[1]),
				"the stat guide names %s as the card does" % k)
	_check(ATTRIBUTES.label("not_an_attribute") == "not_an_attribute",
			"an unknown key reads as itself")

## The director's player roles (13 Dec 2026, data/player_roles_2026.csv):
## every real player has a primary from his 17, a second role is one of the
## 17 or Utility, and Utility is exactly the 20 in GameDB.UTILITIES.
func _test_player_roles() -> void:
	_check(GameDB.PLAYER_ROLES.size() == 17, "The director's 17 roles (%d)" % GameDB.PLAYER_ROLES.size())
	var rows := GameDB._read_dicts("res://data/player_roles_2026.csv")
	_check(rows.size() == 724, "Every rated 2026 player has a row (%d)" % rows.size())
	var utilities := {}
	var bad := []
	for row in rows:
		var key := "%s|%s %s" % [str(row["club"]), str(row["first"]), str(row["last"])]
		var r1 := str(row.get("role", ""))
		var r2 := str(row.get("role2", ""))
		if not GameDB.PLAYER_ROLES.has(r1):
			bad.append("%s: %s" % [key, r1])
		if r2 != "" and (r2 == r1 or not (GameDB.PLAYER_ROLES.has(r2) or r2 == "Utility")):
			bad.append("%s: %s/%s" % [key, r1, r2])
		if r2 == "Utility":
			utilities[key] = true
	_check(bad.is_empty(), "Every row's roles are the director's (%s)" % str(bad.slice(0, 5)))
	var same := utilities.size() == GameDB.UTILITIES.size()
	for key in GameDB.UTILITIES:
		same = same and utilities.has(key)
	_check(same, "Utility is the second role of exactly the 20 utilities (%d)" % utilities.size())
	var missing := []
	var by_key := {}
	for p in GameDB.players:
		var key := "%s|%s %s" % [str(p.get("data_club", "")), str(p["first"]), str(p["last"])]
		by_key[key] = p
		var roles: Array = p.get("roles", [])
		if roles.is_empty() or not GameDB.PLAYER_ROLES.has(str(roles[0])):
			missing.append(key)
	_check(missing.is_empty(), "Every listed player has a primary role from the 17 (%s)" % str(missing.slice(0, 5)))
	var examples := {
		"GWS|Clayton Oliver": ["Inside mid"],
		"MEL|Ed Langdon": ["Wing", "Utility"],
		"WBD|Marcus Bontempelli": ["Inside mid", "Playmaker"],
		"COL|Nick Daicos": ["Playmaker", "Utility"],
		"SYD|Tom Papley": ["Goal sneak", "High half forward"],
	}
	for who in examples:
		var q: Dictionary = by_key.get(who, {})
		_check(q.get("roles", []) == examples[who],
				"%s is %s (%s)" % [who, "/".join(PackedStringArray(examples[who])), str(q.get("roles", []))])
	var traded := {"first": "Max", "last": "Gawn", "data_club": "MEL", "club": "COL"}
	GameDB.mark_player_roles([traded])
	_check(traded.get("roles", []) == ["Tap ruck"], "A save from before: Gawn gets Tap ruck wherever he now plays")
	var fake := {"first": "Max", "last": "Gawn", "data_club": "MEL", "generated": true}
	GameDB.mark_player_roles([fake])
	_check(not fake.has("roles"), "A generated player who shares the name gets none")


## The director's DNA jobs (16-17 Dec 2026, data/player_dna_2026.csv): his 19
## jobs and five tiers, every player who played in 2026 holds at least one ("in
## my mind bronze will be very achievable, even the worst player will have at
## least 1 bronze dna"), his own words hold by name, and a load re-stamps them.
func _test_player_dna() -> void:
	_check(GameDB.DNA_JOBS.size() == 19, "The director's 19 DNA jobs (%d)" % GameDB.DNA_JOBS.size())
	_check(GameDB.DNA_TIERS == ["Bronze", "Silver", "Gold", "Hall of Fame", "Legend"], "Five tiers, Bronze to Legend")
	var rows := GameDB._read_dicts("res://data/player_dna_2026.csv")
	_check(rows.size() == 910, "Every approved job has a row (%d)" % rows.size())
	var bad := []
	var seen := {}
	var taggers := []
	for row in rows:
		var key := "%s|%s %s" % [str(row["club"]), str(row["first"]), str(row["last"])]
		var job := str(row["job"])
		if not GameDB.DNA_JOBS.has(job) or not GameDB.DNA_TIERS.has(str(row["tier"])):
			bad.append("%s: %s %s" % [key, job, row["tier"]])
		if not ["yes", "no"].has(str(row["locked"])) or (str(row["locked"]) == "yes" and str(row["tier"]) != "Bronze"):
			bad.append("%s: %s locked %s %s" % [key, job, row["locked"], row["tier"]])
		if not ["stats", "stats, tier by hand", "by hand"].has(str(row["source"])):
			bad.append("%s: %s from %s" % [key, job, row["source"]])
		if seen.has(key + "|" + job):
			bad.append("%s: %s twice" % [key, job])
		seen[key + "|" + job] = true
		if job == "Tagger":
			taggers.append(key)
	_check(bad.is_empty(), "Every row is one of his jobs and tiers; a locked job is Bronze (%s)" % str(bad.slice(0, 5)))
	taggers.sort()
	# "I pick them by hand" (Tagger), "Star players are never taggers": his seven.
	_check(taggers == ["BRL|Jarrod Berry", "GEE|Oisin Mullin", "HAW|Conor Nash", "HAW|Finn Maginness",
			"MEL|Ed Langdon", "MEL|Jack Viney", "STK|Marcus Windhager"],
			"The taggers are the seven he picked (%s)" % str(taggers))
	var by_key := {}
	var none := []
	for p in GameDB.players:
		var key := "%s|%s %s" % [str(p.get("data_club", "")), str(p["first"]), str(p["last"])]
		by_key[key] = p
		if (p.get("dna_jobs", []) as Array).is_empty():
			none.append(key)
	_check(GameDB.players.size() == 669, "The 669 who played in 2026 (%d)" % GameDB.players.size())
	_check(none.is_empty(), "Every one of them holds at least one DNA job (%s)" % str(none.slice(0, 5)))
	var unmatched := []
	for k in seen:
		var who := str(k).rsplit("|", true, 1)[0]
		if not by_key.has(who):
			unmatched.append(who)
	_check(unmatched.is_empty(), "Every row names a player in the game (%s)" % str(unmatched.slice(0, 5)))
	var jobs_of := func(key: String) -> Array:
		var out := []
		for j in (by_key.get(key, {}) as Dictionary).get("dna_jobs", []):
			out.append(str(j["job"]))
		return out
	# "key position players cannot be small defenders by definition"; "gawn small defender hall of fame? wtf"
	for who in ["MEL|Max Gawn", "CAR|Jacob Weitering"]:
		var j: Array = jobs_of.call(who)
		_check(not j.is_empty() and not (j.has("Lockdown") or j.has("Dasher") or j.has("Distributor")),
				"%s holds no small defender's job (%s)" % [who, str(j)])
	# "Bont 'tagger'? hes literally never tagged in his career"
	var bont: Array = jobs_of.call("WBD|Marcus Bontempelli")
	_check(not bont.is_empty() and not bont.has("Tagger"), "Bontempelli is not a Tagger (%s)" % str(bont))
	# "jordan clark, a defender 'leading forward' what the fk?"
	var clark: Array = jobs_of.call("FRE|Jordan Clark")
	_check(not clark.is_empty() and not (clark.has("Sharpshooter") or clark.has("Mosquito") or clark.has("Goalsneak")),
			"Jordan Clark holds no forward's job (%s)" % str(clark))
	# His calls on the approval page (17 Dec): a tier set by hand, a job taken off,
	# and key forwards' own Sharpshooter list ("Yes, own list").
	var examples := {
		"COL|Scott Pendlebury": {"job": "Playmaker", "tier": "Legend", "locked": false},
		"MEL|Max Gawn": {"job": "Tap Ruck", "tier": "Gold", "locked": false},
		"ADE|Darcy Fogarty": {"job": "Sharpshooter", "tier": "Legend", "locked": false},
		"MEL|Harvey Langford": {"job": "Playmaker", "tier": "Bronze", "locked": true},
	}
	for who in examples:
		var held: Array = (by_key.get(who, {}) as Dictionary).get("dna_jobs", [])
		_check(held.has(examples[who]), "%s holds %s (%s)" % [who, str(examples[who]), str(held)])
	var rankine: Array = jobs_of.call("ADE|Izak Rankine")
	_check(not rankine.has("Engine") and not rankine.has("Mosquito"), "Rankine's Engine and Mosquito are off (%s)" % str(rankine))
	# A load re-stamps (GameState._mark_player_dna): a traded player keeps his,
	# a stale job goes, a man the file doesn't name holds none, a generated
	# player who shares a name gets none.
	var traded := {"first": "Max", "last": "Gawn", "data_club": "MEL", "club": "COL",
			"dna_jobs": [{"job": "Lockdown", "tier": "Hall of Fame", "locked": false}]}
	var nobody := {"first": "Nobody", "last": "Atall", "data_club": "GWS",
			"dna_jobs": [{"job": "Tagger", "tier": "Gold", "locked": false}]}
	var fake := {"first": "Max", "last": "Gawn", "data_club": "MEL", "generated": true}
	var keep_list: Array = GameState.my_list
	var keep_free: Array = GameState.free_agents
	GameState.my_list = [traded, nobody, fake]
	GameState.free_agents = []
	GameState._mark_player_dna()
	GameState.my_list = keep_list
	GameState.free_agents = keep_free
	_check(traded["dna_jobs"] == by_key["MEL|Max Gawn"]["dna_jobs"],
			"A save from before: Gawn gets his own jobs wherever he now plays (%s)" % str(traded["dna_jobs"]))
	_check(nobody["dna_jobs"] == [], "A man the file doesn't name loses a stale job")
	_check(not fake.has("dna_jobs"), "A generated player who shares the name gets none")
	traded["dna_jobs"][0]["tier"] = "Silver"
	_check(by_key["MEL|Max Gawn"]["dna_jobs"][0]["tier"] == "Gold", "Each player holds his own copy")


## The 2026 draft class's DNA jobs (data/draftee_dna_2026.csv, director 17 Dec
## 2026): his picks on the draft class page ("I pick each on a page"), and every
## one of the 77 holds at least one ("the idea was every player has at least a
## locked bronze, even sub 22 gamers"), each a locked Bronze.
func _test_draftee_dna() -> void:
	var rows := GameDB._read_dicts("res://data/draftee_dna_2026.csv")
	var bad := []
	var seen := {}
	for row in rows:
		var key := "%s %s %s" % [row["first"], row["last"], row["dob"]]
		if not GameDB.DNA_JOBS.has(str(row["job"])) or str(row["tier"]) != "Bronze" or str(row["locked"]) != "yes" \
				or not ["by hand", "scout report"].has(str(row["source"])) or seen.has(key + "|" + str(row["job"])):
			bad.append("%s: %s %s %s %s" % [key, row["job"], row["tier"], row["locked"], row["source"]])
		seen[key + "|" + str(row["job"])] = true
	_check(rows.size() >= 77 and bad.is_empty(), "Every row is one of his 19 jobs, a locked Bronze, set once (%d rows; %s)" % [
			rows.size(), str(bad.slice(0, 5))])
	var none := []
	var held := {}
	for p in GameDB.draftees:
		var jobs := []
		for j in p.get("dna_jobs", []):
			jobs.append(str(j["job"]))
		held[str(p["real_name"])] = jobs
		if jobs.is_empty():
			none.append(str(p["real_name"]))
	_check(GameDB.draftees.size() == 77 and none.is_empty(),
			"All 77 of the class hold at least one job (%d; none: %s)" % [GameDB.draftees.size(), str(none.slice(0, 5))])
	var by_hand := {}
	for row in rows:
		if str(row["source"]) == "by hand":
			by_hand["%s %s" % [row["first"], row["last"]]] = true
	_check(by_hand.size() == 53, "His own picks: 53 players (%d)" % by_hand.size())
	# Three of his picks, as he wrote them.
	_check(held.get("Dougie Cochrane", []) == ["Sharpshooter", "Aerial Threat", "Interceptor"]
			and held.get("Harry Van Hattum", []) == ["Tap Ruck", "Gorilla"] and held.get("Cooper Hodge", []) == ["Tagger"],
			"Cochrane: Sharpshooter, Aerial Threat, Interceptor; Van Hattum: Tap Ruck, Gorilla; Hodge: Tagger (%s, %s, %s)" % [
				held.get("Dougie Cochrane"), held.get("Harry Van Hattum"), held.get("Cooper Hodge")])
	# A prospect still waiting in a save from before gets his jobs on load; a
	# generated prospect who shares the name gets none.
	var cochrane: Dictionary = GameDB.draftees.filter(func(p): return str(p["real_name"]) == "Dougie Cochrane")[0]
	var waiting := cochrane.duplicate(true)
	waiting["dna_jobs"] = []
	var fake := cochrane.duplicate(true)
	fake.erase("dna_jobs")
	fake["generated"] = true
	var keep_pool: Array = GameState.draftee_pool
	GameState.draftee_pool = [waiting, fake]
	GameState._mark_player_dna()
	GameState.draftee_pool = keep_pool
	_check(waiting["dna_jobs"] == cochrane["dna_jobs"] and not fake.has("dna_jobs"),
			"A prospect in a save from before gets his jobs; a generated namesake none (%s)" % str(waiting["dna_jobs"]))


## The listed men who played no 2026 game (data/listed_dna_2026.csv, director 17
## Dec 2026: "the idea was every player has at least a locked bronze"): each a
## locked Bronze, picked from his own 2024-26 games or his scouting report.
## That every real man on a 2027 list holds a job: test_intake.
func _test_listed_dna() -> void:
	var rows := GameDB._read_dicts("res://data/listed_dna_2026.csv")
	var bad := []
	var seen := {}
	for row in rows:
		var key := "%s %s %s" % [row["first"], row["last"], row["dob"]]
		if not GameDB.DNA_JOBS.has(str(row["job"])) or str(row["tier"]) != "Bronze" or str(row["locked"]) != "yes" \
				or not ["own games", "scout report"].has(str(row["source"])) or seen.has(key + "|" + str(row["job"])):
			bad.append("%s: %s %s %s %s" % [key, row["job"], row["tier"], row["locked"], row["source"]])
		seen[key + "|" + str(row["job"])] = true
	_check(rows.size() >= 107 and bad.is_empty(), "Every row is one of his 19 jobs, a locked Bronze, set once (%d rows; %s)" % [
			rows.size(), str(bad.slice(0, 5))])
	var held := {}
	for p in GameDB.list_additions + GameDB.signing_players.values():
		held[str(p["first"]) + " " + str(p["last"])] = (p.get("dna_jobs", []) as Array).map(func(j): return str(j["job"]))
	_check(held.get("Tom Green", []) == ["Contested Bull"] and held.get("Josh Kelly", []) == ["Two Way Runner"]
			and held.get("Kai Parker", []) == ["Lockdown"],
			"Tom Green: Contested Bull, from his own games; Josh Kelly: Two Way Runner; Kai Parker, new to the game: Lockdown (%s, %s, %s)" % [
				held.get("Tom Green"), held.get("Josh Kelly"), held.get("Kai Parker")])
