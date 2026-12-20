extends RefCounted
## The one attribute list (Director Bible 4.2.30a, docs/RATING_REBUILD.md §2):
## 18 attributes in four groups, every screen's list is Attributes', each
## attribute appears once in every list, and each reads one label everywhere.
## Every real player also has the director's roles (data/player_roles_2026.csv)
## and his DNA (data/player_dna_2026.csv).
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
	_t("_test_older_starts_dna")
	_t("_test_draftee_dna")
	_t("_test_listed_dna")
	_t("_test_dna_old_key")
	_t("_test_dna_on_screens")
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


## The director's DNA (16-17 Dec 2026, data/player_dna_2026.csv): his 19
## DNA and five tiers, every player who played in 2026 holds at least one ("in
## my mind bronze will be very achievable, even the worst player will have at
## least 1 bronze dna"), his own words hold by name, and a load re-stamps them.
func _test_player_dna() -> void:
	_check(GameDB.DNA_NAMES.size() == 19, "The director's 19 DNA (%d)" % GameDB.DNA_NAMES.size())
	_check(GameDB.DNA_TIERS == ["Bronze", "Silver", "Gold", "Hall of Fame", "Legend"], "Five tiers, Bronze to Legend")
	var rows := GameDB._read_dicts("res://data/player_dna_2026.csv")
	_check(rows.size() == 972, "Every approved DNA has a row (%d)" % rows.size())
	var bad := []
	var seen := {}
	var taggers := []
	for row in rows:
		var key := "%s|%s %s" % [str(row["club"]), str(row["first"]), str(row["last"])]
		var dna := str(row["dna"])
		if not GameDB.DNA_NAMES.has(dna) or not GameDB.DNA_TIERS.has(str(row["tier"])):
			bad.append("%s: %s %s" % [key, dna, row["tier"]])
		if not ["yes", "no"].has(str(row["locked"])) or (str(row["locked"]) == "yes" and str(row["tier"]) != "Bronze"):
			bad.append("%s: %s locked %s %s" % [key, dna, row["locked"], row["tier"]])
		if not ["stats", "stats, tier by hand", "by hand", "twin"].has(str(row["source"])):
			bad.append("%s: %s from %s" % [key, dna, row["source"]])
		if seen.has(key + "|" + dna):
			bad.append("%s: %s twice" % [key, dna])
		seen[key + "|" + dna] = true
		if dna == "Tagger":
			taggers.append(key)
	_check(bad.is_empty(), "Every row is one of his DNA and tiers; a locked DNA is Bronze (%s)" % str(bad.slice(0, 5)))
	taggers.sort()
	# "I pick them by hand" (Tagger), "Star players are never taggers": his seven,
	# then "i will handpick more taggers so each team has about 1 decent one" (18 Dec), then his full list (19 Dec).
	_check(taggers == ["ADE|Alex Neal-Bullen", "ADE|Ben Keays", "ADE|Hugh Bond", "ADE|James Peatling",
			"ADE|Max Michalanney", "ADE|Sam Berry", "BRL|Jarrod Berry", "CAR|Cooper Lord", "CAR|George Hewett",
			"CAR|Lachlan Cowan", "COL|Beau McCreery", "COL|Edward Allan", "COL|Harry Perryman", "ESS|Andrew McGrath",
			"ESS|Archer Day-Wicks", "ESS|Will Setterfield", "FRE|Corey Wagner", "FRE|Hayden Young", "FRE|Jaeger O'Meara",
			"FRE|Judd McVee", "GCS|Alex Davies", "GCS|Nick Holman", "GCS|Touk Miller", "GCS|Wil Powell", "GEE|Jack Bowes",
			"GEE|Mark Blicavs", "GEE|Mark O'Connor", "GEE|Oisin Mullin", "GEE|Tom Atkins", "GWS|Conor Stone",
			"GWS|Ryan Angwin", "GWS|Toby Bedford", "GWS|Xavier O'Halloran", "HAW|Conor Nash", "HAW|Finn Maginness",
			"HAW|Sam Butler", "MEL|Ed Langdon", "MEL|Jack Viney", "MEL|Koltyn Tholstrup", "MEL|Tom Sparrow",
			"NTH|Bailey Scott", "NTH|Finn O'Sullivan", "NTH|George Wardlaw", "NTH|Jy Simpkin", "NTH|Luke Parker",
			"PAD|Jackson Mead", "PAD|Jase Burgoyne", "PAD|Miles Bergman", "PAD|Willem Drew", "RIC|Jack Ross",
			"STK|Hugh Boxshall", "STK|Hugo Garcia", "STK|Liam Stocker", "STK|Marcus Windhager", "SYD|Braeden Campbell",
			"SYD|Jai Serong", "SYD|James Jordon", "SYD|James Rowbottom", "WBD|Harvey Gallagher", "WCE|Brady Hough",
			"WCE|Deven Robertson", "WCE|Jack Graham", "WCE|Milan Murdock"],
			"The taggers are the ones he picked (%s)" % str(taggers))
	var by_key := {}
	var none := []
	for p in GameDB.players:
		var key := "%s|%s %s" % [str(p.get("data_club", "")), str(p["first"]), str(p["last"])]
		by_key[key] = p
		if (p.get("dna", []) as Array).is_empty():
			none.append(key)
	_check(GameDB.players.size() == 669, "The 669 who played in 2026 (%d)" % GameDB.players.size())
	_check(none.is_empty(), "Every one of them holds at least one DNA (%s)" % str(none.slice(0, 5)))
	var unmatched := []
	for k in seen:
		var who := str(k).rsplit("|", true, 1)[0]
		if not by_key.has(who):
			unmatched.append(who)
	_check(unmatched.is_empty(), "Every row names a player in the game (%s)" % str(unmatched.slice(0, 5)))
	var dna_of := func(key: String) -> Array:
		var out := []
		for d in (by_key.get(key, {}) as Dictionary).get("dna", []):
			out.append(str(d["dna"]))
		return out
	# "key position players cannot be small defenders by definition"; "gawn small defender hall of fame? wtf"
	for who in ["MEL|Max Gawn", "CAR|Jacob Weitering"]:
		var d: Array = dna_of.call(who)
		_check(not d.is_empty() and not (d.has("Lockdown") or d.has("Dasher") or d.has("Distributor")),
				"%s holds no small defender's DNA (%s)" % [who, str(d)])
	# "Bont 'tagger'? hes literally never tagged in his career"
	var bont: Array = dna_of.call("WBD|Marcus Bontempelli")
	_check(not bont.is_empty() and not bont.has("Tagger"), "Bontempelli is not a Tagger (%s)" % str(bont))
	# "jordan clark, a defender 'leading forward' what the fk?"
	var clark: Array = dna_of.call("FRE|Jordan Clark")
	_check(not clark.is_empty() and not (clark.has("Sharpshooter") or clark.has("Mosquito") or clark.has("Goalsneak")),
			"Jordan Clark holds no forward's DNA (%s)" % str(clark))
	# His calls on the approval page (17 Dec): a tier set by hand, a DNA taken off,
	# and key forwards' own Sharpshooter list ("Yes, own list").
	var examples := {
		"COL|Scott Pendlebury": {"dna": "Playmaker", "tier": "Legend", "locked": false},
		"MEL|Max Gawn": {"dna": "Tap Ruck", "tier": "Gold", "locked": false},
		"ADE|Darcy Fogarty": {"dna": "Sharpshooter", "tier": "Legend", "locked": false},
		"MEL|Harvey Langford": {"dna": "Playmaker", "tier": "Bronze", "locked": true},
	}
	for who in examples:
		var held: Array = (by_key.get(who, {}) as Dictionary).get("dna", [])
		_check(held.has(examples[who]), "%s holds %s (%s)" % [who, str(examples[who]), str(held)])
	var rankine: Array = dna_of.call("ADE|Izak Rankine")
	_check(not rankine.has("Engine") and not rankine.has("Mosquito"), "Rankine's Engine and Mosquito are off (%s)" % str(rankine))
	# A load re-stamps (GameState._mark_player_dna): a traded player keeps his,
	# a stale DNA goes, a man the file doesn't name holds none, a generated
	# player who shares a name gets none.
	var traded := {"first": "Max", "last": "Gawn", "data_club": "MEL", "club": "COL",
			"dna": [{"dna": "Lockdown", "tier": "Hall of Fame", "locked": false}]}
	var nobody := {"first": "Nobody", "last": "Atall", "data_club": "GWS",
			"dna": [{"dna": "Tagger", "tier": "Gold", "locked": false}]}
	var fake := {"first": "Max", "last": "Gawn", "data_club": "MEL", "generated": true}
	var keep_list: Array = GameState.my_list
	var keep_free: Array = GameState.free_agents
	GameState.my_list = [traded, nobody, fake]
	GameState.free_agents = []
	GameState._mark_player_dna()
	GameState.my_list = keep_list
	GameState.free_agents = keep_free
	_check(traded["dna"] == by_key["MEL|Max Gawn"]["dna"],
			"A save from before: Gawn gets his own DNA wherever he now plays (%s)" % str(traded["dna"]))
	_check(nobody["dna"] == [], "A man the file doesn't name loses a stale DNA")
	_check(not fake.has("dna"), "A generated player who shares the name gets none")
	traded["dna"][0]["tier"] = "Silver"
	_check(by_key["MEL|Max Gawn"]["dna"][0]["tier"] == "Gold", "Each player holds his own copy")


## The 2026 draft class's DNA (data/draftee_dna_2026.csv, director 17 Dec
## 2026): his picks on the draft class page ("I pick each on a page"), and every
## one of the 77 holds at least one ("the idea was every player has at least a
## locked bronze, even sub 22 gamers"), each a locked Bronze.
func _test_draftee_dna() -> void:
	var rows := GameDB._read_dicts("res://data/draftee_dna_2026.csv")
	var bad := []
	var seen := {}
	for row in rows:
		var key := "%s %s %s" % [row["first"], row["last"], row["dob"]]
		if not GameDB.DNA_NAMES.has(str(row["dna"])) or str(row["tier"]) != "Bronze" or str(row["locked"]) != "yes" \
				or not ["by hand", "scout report"].has(str(row["source"])) or seen.has(key + "|" + str(row["dna"])):
			bad.append("%s: %s %s %s %s" % [key, row["dna"], row["tier"], row["locked"], row["source"]])
		seen[key + "|" + str(row["dna"])] = true
	_check(rows.size() >= 77 and bad.is_empty(), "Every row is one of his 19 DNA, a locked Bronze, set once (%d rows; %s)" % [
			rows.size(), str(bad.slice(0, 5))])
	var none := []
	var held := {}
	for p in GameDB.draftees:
		var dna := []
		for d in p.get("dna", []):
			dna.append(str(d["dna"]))
		held[str(p["real_name"])] = dna
		if dna.is_empty():
			none.append(str(p["real_name"]))
	_check(GameDB.draftees.size() == 77 and none.is_empty(),
			"All 77 of the class hold at least one DNA (%d; none: %s)" % [GameDB.draftees.size(), str(none.slice(0, 5))])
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
	# A prospect still waiting in a save from before gets his DNA on load; a
	# generated prospect who shares the name gets none.
	var cochrane: Dictionary = GameDB.draftees.filter(func(p): return str(p["real_name"]) == "Dougie Cochrane")[0]
	var waiting := cochrane.duplicate(true)
	waiting["dna"] = []
	var fake := cochrane.duplicate(true)
	fake.erase("dna")
	fake["generated"] = true
	var keep_pool: Array = GameState.draftee_pool
	GameState.draftee_pool = [waiting, fake]
	GameState._mark_player_dna()
	GameState.draftee_pool = keep_pool
	_check(waiting["dna"] == cochrane["dna"] and not fake.has("dna"),
			"A prospect in a save from before gets his DNA; a generated namesake none (%s)" % str(waiting["dna"]))


## The listed men who played no 2026 game (data/listed_dna_2026.csv, director 17
## Dec 2026: "the idea was every player has at least a locked bronze"): each a
## locked Bronze, picked from his own 2024-26 games or his scouting report.
## That every real man on a 2027 list holds a DNA: test_intake.
func _test_listed_dna() -> void:
	var rows := GameDB._read_dicts("res://data/listed_dna_2026.csv")
	var bad := []
	var seen := {}
	for row in rows:
		var key := "%s %s %s" % [row["first"], row["last"], row["dob"]]
		if not GameDB.DNA_NAMES.has(str(row["dna"])) or str(row["tier"]) != "Bronze" or str(row["locked"]) != "yes" \
				or not ["own games", "scout report"].has(str(row["source"])) or seen.has(key + "|" + str(row["dna"])):
			bad.append("%s: %s %s %s %s" % [key, row["dna"], row["tier"], row["locked"], row["source"]])
		seen[key + "|" + str(row["dna"])] = true
	_check(rows.size() >= 107 and bad.is_empty(), "Every row is one of his 19 DNA, a locked Bronze, set once (%d rows; %s)" % [
			rows.size(), str(bad.slice(0, 5))])
	var held := {}
	for p in GameDB.list_additions + GameDB.signing_players.values():
		held[str(p["first"]) + " " + str(p["last"])] = (p.get("dna", []) as Array).map(func(d): return str(d["dna"]))
	_check(held.get("Tom Green", []) == ["Contested Bull"] and held.get("Josh Kelly", []) == ["Two Way Runner"]
			and held.get("Kai Parker", []) == ["Lockdown"],
			"Tom Green: Contested Bull, from his own games; Josh Kelly: Two Way Runner; Kai Parker, new to the game: Lockdown (%s, %s, %s)" % [
				held.get("Tom Green"), held.get("Josh Kelly"), held.get("Kai Parker")])


## A save written on 17 Dec 2026 holds each player's DNA under the key
## "dna_jobs", each entry under "job" (the director, that day: "theyre not jobs
## its DNA"). A load takes the old key off every player and stamps p["dna"]
## (GameDB.mark_player_dna, through GameState._mark_player_dna).
func _test_dna_old_key() -> void:
	var gawn := {"first": "Max", "last": "Gawn", "data_club": "MEL", "club": "MEL",
			"dna_jobs": [{"job": "Tap Ruck", "tier": "Gold", "locked": false}]}
	var nobody := {"first": "Nobody", "last": "Atall", "data_club": "GWS",
			"dna_jobs": [{"job": "Tagger", "tier": "Gold", "locked": false}]}
	var made := {"first": "Max", "last": "Gawn", "data_club": "MEL", "generated": true,
			"dna_jobs": [{"job": "Tap Ruck", "tier": "Gold", "locked": false}]}
	var keep_list: Array = GameState.my_list
	var keep_free: Array = GameState.free_agents
	GameState.my_list = [gawn, nobody, made]
	GameState.free_agents = []
	GameState._mark_player_dna()
	GameState.my_list = keep_list
	GameState.free_agents = keep_free
	_check(not gawn.has("dna_jobs") and (gawn.get("dna", []) as Array).has({"dna": "Tap Ruck", "tier": "Gold", "locked": false}),
			"A save from 17 Dec: Gawn's old key is gone and he holds his DNA under the new one (%s)" % str(gawn))
	_check(not nobody.has("dna_jobs") and nobody.get("dna") == [],
			"A save from 17 Dec: a man the file doesn't name loses the old key and holds none (%s)" % str(nobody))
	_check(not made.has("dna_jobs") and not made.has("dna"),
			"A save from 17 Dec: the old key comes off a generated player too, and he gets no DNA (%s)" % str(made))


## The screens' DNA (director 18 Dec 2026: "Build the screens that show each
## player's DNA and tier"; "all players have a dna, some dormant, others active"):
## active first, highest tier first, then the dormant; a dormant one reads
## "dormant"; the profile block lists each with its tier; the old Football DNA
## stays off the list the screens show beside the DNA.
func _test_dna_on_screens() -> void:
	var p := {"dna": [{"dna": "Engine", "tier": "Bronze", "locked": true},
			{"dna": "Playmaker", "tier": "Gold", "locked": false},
			{"dna": "Contested Bull", "tier": "Legend", "locked": false},
			{"dna": "Not A DNA", "tier": "Gold", "locked": false}]}
	var names := []
	for d in PlayerDNA.of(p):
		names.append(PlayerDNA.name_of(d))
	_check(names == ["Contested Bull", "Playmaker", "Engine"],
			"Active first, highest tier first, dormant last, unknown names dropped (%s)" % str(names))
	var list := PlayerDNA.of(p)
	_check(PlayerDNA.label(list[0]) == "Contested Bull, Legend" and PlayerDNA.label(list[2]) == "Engine, dormant",
			"Labels read \"Contested Bull, Legend\" and \"Engine, dormant\" (%s, %s)" % [
			PlayerDNA.label(list[0]), PlayerDNA.label(list[2])])
	_check(PlayerDNA.legend(list[0]) and not PlayerDNA.legend(list[2]), "Only an active Legend is a Legend")
	var block := UiKit.dna_block(p)
	_check(block.get_child_count() == 4, "The profile block: a DNA subhead and three rows (%d)" % block.get_child_count())
	var row: Node = block.get_node_or_null("DNA_Engine")
	_check(row != null and (row.get_child(1) as Label).text == "Dormant",
			"The dormant row shows Dormant for its tier")
	block.free()
	var none := UiKit.dna_block({})
	_check(none.get_child_count() == 0, "No DNA, no block")
	none.free()
	var others: Array = PlayerDNA.other_traits({"attr": {}, "dna": []})
	for k in others:
		_check(not FootballDNA.LINES.has(str(k)) and not FootballDNA.CURATED.has(str(k)),
				"Old Football DNA kept off the screens' trait list (%s)" % str(k))
	_check(true, "other_traits ran")
	# A tap says how each plays, in his words; each tier has its own ink.
	for n in GameDB.DNA_NAMES:
		_check(PlayerDNA.WORDS.has(n) and not (PlayerDNA.WORDS[n] as Array).is_empty(), "His words for %s" % n)
	var lines: Array = PlayerDNA.sheet_lines(PlayerDNA.key(list[2]))
	_check(lines.size() >= 4 and str(lines[0]) == "Engine" and str(lines[1]) == "Football DNA, dormant"
			and str(lines[-1]) == PlayerDNA.DORMANT_WORDS, "A dormant DNA's sheet: name, tier, his words, the dormant note (%s)" % str(lines))
	_check(PlayerDNA.sheet_lines("bull").is_empty() and PlayerDNA.sheet_lines("dna:Nope|Gold").is_empty(),
			"Only a DNA's key opens a DNA sheet")
	var inks := {}
	for t in GameDB.DNA_TIERS:
		inks[UiKit.dna_tier_ink({"tier": t, "locked": false}).to_html()] = t
	_check(inks.size() == 5, "Five tiers, five inks (%d)" % inks.size())
	_check(UiKit.dna_tier_ink(list[2]) == UiKit.MUTED, "A dormant DNA is MUTED")


## The older starts' DNA (21 Dec 2026, "Skip the page"): each man's DNA on the
## first day of the start, "Ranked on form to date" on his last three seasons
## ("Last 3 seasons, like 2026"), so Pendlebury in 2010 is a Bronze Contested
## Bull, not the Legend Playmaker of 2027. Every row is one of his 19 DNA and
## five tiers and names a man of that start; a load stamps them.
func _test_older_starts_dna() -> void:
	var examples := {
		"1990": {"HAW|Jason Dunstall": {"dna": "Aerial Threat", "tier": "Hall of Fame", "locked": false},
				"GEE|Bruce Lindner": {"dna": "Goalsneak", "tier": "Legend", "locked": false}},
		"2010": {"COL|Scott Pendlebury": {"dna": "Contested Bull", "tier": "Bronze", "locked": false},
				# His Taggers (19 Dec), "Bronze, all of them" (21 Dec)
				"SYD|Brett Kirk": {"dna": "Tagger", "tier": "Bronze", "locked": false}},
		"2020": {"NTH|Ben McKay": {"dna": "Aerial Threat", "tier": "Bronze", "locked": true}},
	}
	for y in ["1990", "2000", "2010", "2020"]:
		var path := Datasets.file(y, "player_dna")
		_check(path == "res://data/legacy/%s/player_dna_%s.csv" % [y, y], "The %s start names its DNA file (%s)" % [y, path])
		var bad := []
		var seen := {}
		for row in GameDB._read_dicts(path):
			var key := "%s|%s %s" % [str(row["club"]), str(row["first"]), str(row["last"])]
			if not GameDB.DNA_NAMES.has(str(row["dna"])) or not GameDB.DNA_TIERS.has(str(row["tier"])) \
					or not ["stats", "twin", "by hand"].has(str(row["source"])) \
					or (str(row["locked"]) == "yes" and str(row["tier"]) != "Bronze") or seen.has(key + "|" + str(row["dna"])):
				bad.append("%s: %s %s %s" % [key, row["dna"], row["tier"], row["source"]])
			seen[key + "|" + str(row["dna"])] = true
		_check(seen.size() > 500, "The %s start has its DNA rows (%d)" % [y, seen.size()])
		_check(bad.is_empty(), "Every %s row is one of his DNA and tiers, once (%s)" % [y, str(bad.slice(0, 5))])
		GameDB.reload(y)
		var by_key := {}
		var holding := 0
		for p in GameDB.players:
			by_key["%s|%s %s" % [str(p.get("data_club", "")), str(p["first"]), str(p["last"])]] = p
			if not (p.get("dna", []) as Array).is_empty():
				holding += 1
		var unmatched := []
		for k in seen:
			if not by_key.has(str(k).rsplit("|", true, 1)[0]):
				unmatched.append(k)
		_check(unmatched.is_empty(), "Every %s row names a man of that start (%s)" % [y, str(unmatched.slice(0, 5))])
		_check(holding * 10 >= GameDB.players.size() * 9, "Nearly every %s man holds a DNA (%d of %d)" % [y, holding, GameDB.players.size()])
		for who in examples.get(y, {}):
			var held: Array = (by_key.get(who, {}) as Dictionary).get("dna", [])
			_check(held.has(examples[y][who]), "%s %s holds %s (%s)" % [y, who, str(examples[y][who]), str(held)])
	GameDB.reload()
