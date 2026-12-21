extends RefCounted
## The one attribute list (Director Bible 4.2.30a, docs/RATING_REBUILD.md §2):
## 18 attributes in four groups, every screen's list is Attributes', each
## attribute appears once in every list, and each reads one label everywhere.
## Every real player also has the director's DNA (data/player_dna_2026.csv).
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
	_t("_test_player_dna")
	_t("_test_older_starts_dna")
	_t("_test_taggers_are_his")
	_t("_test_dna_kept_for_life")
	_t("_test_profile_shows_dna_boost")
	_t("_test_dormant_dna_says_what_wakes_it")
	_t("_test_draftee_dna")
	_t("_test_listed_dna")
	_t("_test_dna_old_key")
	_t("_test_dna_on_screens")
	_t("_test_made_up_young_dna")
	_t("_test_made_up_grown_dna")
	_t("_test_made_up_dna_made")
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
		_check(str(k) in ["unicorn", "basketball", "wet_weather", "fine_wine", "hothead"],
				"Only the kept five traits reach the screens' trait list (%s)" % str(k))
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


## A made-up man with `attr` (every rating 40 but those given) in `role`.
func _made_up(role: String, attr: Dictionary, height := 185.0, role2 := "") -> Dictionary:
	var a := {}
	for k in ATTRIBUTES.KEYS:
		a[k] = 40.0
	for k in attr:
		a[k] = float(attr[k])
	return {"generated": true, "role": role, "role2": role2, "height_cm": height, "attr": a}


## Made-up young men (director 18 Dec 2026, "His best-suited one"): one
## dormant DNA his line can hold, the one his ratings suit best, a DNA of two
## or three ratings at their average ("Average them", 21 Dec); never Tagger
## from ratings.
func _test_made_up_young_dna() -> void:
	# His worked example: Contested ball 72, Vision 60, Pressure 55.
	var mid := _made_up("MID", {"contested_ball": 72, "vision": 60, "pressure": 55})
	MadeUpDNA.young([mid])
	_check(mid.get("dna", []) == [{"dna": "Contested Bull", "tier": "Bronze", "locked": true}],
			"His example: a made-up mid with Contested ball 72, Vision 60, Pressure 55 gets a dormant Contested Bull (%s)" % str(mid.get("dna")))
	# The question box's example: Playmaker averages 50, 50 and 80 to 60.
	var pm := _made_up("MID", {"contested_ball": 72, "kicking": 50, "handballing": 50, "vision": 80})
	_check(is_equal_approx(MadeUpDNA.suits(pm, "Playmaker"), 60.0), "Playmaker suits him at the average, 60")
	_check(MadeUpDNA.best_suited(pm) == "Contested Bull", "Contested ball 72 beats Playmaker 60 (%s)" % MadeUpDNA.best_suited(pm))
	# Tagger is never from ratings: a Pressure 99 mid is not one.
	var hunter := _made_up("MID", {"pressure": 99})
	_check(MadeUpDNA.best_suited(hunter) != "Tagger", "Pressure 99 makes no Tagger (%s)" % MadeUpDNA.best_suited(hunter))
	for d in GameDB.DNA_NAMES:
		_check(MadeUpDNA.rating_keys(d).size() == (PlayerDNA.BOOSTS[d] as Array).size(),
				"Each rating %s boosts reads back to a key (%s)" % [d, str(MadeUpDNA.rating_keys(d))])
	_check(MadeUpDNA.rating_keys("Brick Wall") == ["one_on_one", "strength", "contested_marking"],
			"Brick Wall: One-on-one, Strength, Contested marking (%s)" % str(MadeUpDNA.rating_keys("Brick Wall")))
	for l in MadeUpDNA.LINE_KEY:
		_check(not MadeUpDNA.line_dna(l).is_empty() and not MadeUpDNA.line_dna(l).has("Tagger"),
				"%s holds DNA, never Tagger from ratings" % l)
	# Lines: a key defender holds no Lockdown; a mid who also defends no Two Way Runner.
	var kd := _made_up("DEF", {"pressure": 99, "contested_ball": 99}, 195.0)
	_check(not MadeUpDNA.can_hold(kd).has("Lockdown") and MadeUpDNA.can_hold(kd).has("Interceptor"),
			"A key defender holds no Lockdown (%s)" % str(MadeUpDNA.can_hold(kd)))
	var md := _made_up("MID", {}, 185.0, "DEF")
	_check(not MadeUpDNA.can_hold(md).has("Two Way Runner") and MadeUpDNA.can_hold(md).has("Dasher"),
			"A mid who also defends holds no Two Way Runner (%s)" % str(MadeUpDNA.can_hold(md)))
	var kf := _made_up("FWD", {}, 196.0)
	_check(MadeUpDNA.can_hold(kf) == ["Sharpshooter", "Gorilla", "Ruckcraft", "Aerial Threat"],
			"A key forward's four (%s)" % str(MadeUpDNA.can_hold(kf)))
	var gf := _made_up("FWD", {}, 180.0)
	_check(not MadeUpDNA.can_hold(gf).has("Ruckcraft"), "Ruckcraft is a key forward's only")
	# A real man, or one who already holds DNA (a son), is left alone.
	var real := _made_up("MID", {"contested_ball": 90})
	real["generated"] = false
	var held := _made_up("MID", {"contested_ball": 90})
	held["dna"] = [{"dna": "Playmaker", "tier": "Bronze", "locked": true}]
	MadeUpDNA.young([real, held])
	_check(not real.has("dna"), "A real man gets no made-up DNA")
	_check(held["dna"] == [{"dna": "Playmaker", "tier": "Bronze", "locked": true}], "DNA he already holds stays as it is")
	# A couple of Taggers a class, at random, from its mids.
	var cls: Array = []
	for i in 10:
		cls.append(_made_up("MID" if i < 5 else "DEF", {"contested_ball": 70}))
	MadeUpDNA.young(cls)
	MadeUpDNA.taggers(cls, Prospects._rng_for("t"))
	var tags := cls.filter(func(q): return q["dna"] == [{"dna": "Tagger", "tier": "Bronze", "locked": true}])
	_check(tags.size() == MadeUpDNA.TAGGERS_A_CLASS and tags.all(func(q): return q["role"] == "MID"),
			"Two of the class's mids are dormant Taggers (%d)" % tags.size())
	# A son already holding his father's DNA is never made a Tagger.
	var son := _made_up("MID", {"contested_ball": 70})
	son["dna"] = [{"dna": "Engine", "tier": "Bronze", "locked": true}, {"dna": "Playmaker", "tier": "Bronze", "locked": true}]
	var other := _made_up("MID", {"contested_ball": 70})
	MadeUpDNA.young([other])
	MadeUpDNA.taggers([son, other], Prospects._rng_for("t2"))
	_check(son["dna"].size() == 2 and str(other["dna"][0]["dna"]) == "Tagger",
			"A son keeps his DNA; the other mid is the Tagger (%s, %s)" % [str(son["dna"]), str(other["dna"])])


## Made-up grown men (director 18 Dec 2026, "Real tier from his ratings"):
## ranked against the real men who can hold each DNA, tiers at the real
## list's shares, his 4 best ("Up to 4, best tiers", 21 Dec), else dormant.
func _test_made_up_grown_dna() -> void:
	var board: Array = []
	for i in range(100, 0, -1):
		board.append(float(i))
	var want := {100.0: "Legend", 99.0: "Legend", 98.0: "Hall of Fame", 96.0: "Hall of Fame", 95.0: "Gold",
			94.0: "Gold", 93.0: "Silver", 87.0: "Silver", 86.0: "Bronze", 68.0: "Bronze", 67.0: "", 10.0: ""}
	for s in want:
		_check(MadeUpDNA.tier_on(float(s), board) == str(want[s]),
				"On a board of 100, %d (place %d) is %s (%s)" % [int(s), 101 - int(s), str(want[s]), MadeUpDNA.tier_on(float(s), board)])
	_check(MadeUpDNA.tier_on(99.0, []) == "", "No real men, no tier")
	# 100 real mids, Contested ball 1 to 100, everything else 50; the made-up man's other ratings 0.
	var real: Array = []
	for i in range(1, 101):
		var r := _made_up("MID", {"contested_ball": i})
		for k in r["attr"]:
			if k != "contested_ball":
				r["attr"][k] = 50.0
		r["generated"] = false
		real.append(r)
	var places := {99: "Legend", 96: "Hall of Fame", 94: "Gold", 87: "Silver", 68: "Bronze"}
	for cb in places:
		var m := _made_up("MID", {"contested_ball": cb})
		for k in m["attr"]:
			if k != "contested_ball":
				m["attr"][k] = 0.0
		MadeUpDNA.grown([m], real)
		_check(m["dna"] == [{"dna": "Contested Bull", "tier": str(places[cb]), "locked": false}],
				"Contested ball %d, place %d of 100 real mids: a %s Contested Bull (%s)" % [cb, 101 - cb, str(places[cb]), str(m["dna"])])
	var low := _made_up("MID", {"contested_ball": 60})
	for k in low["attr"]:
		if k != "contested_ball":
			low["attr"][k] = 0.0
	MadeUpDNA.grown([low], real)
	_check(low["dna"] == [{"dna": "Contested Bull", "tier": "Bronze", "locked": true}],
			"Outside the top third: his best-suited one, dormant (%s)" % str(low["dna"]))
	# Against the loaded start's real men: a made-up man with every rating 99
	# who plays mid and forward earns 7, keeps 4, all Legend, in his order.
	var star := _made_up("MID", {}, 185.0, "FWD")
	for k in star["attr"]:
		star["attr"][k] = 99.0
	MadeUpDNA.grown([star])
	var got: Array = (star["dna"] as Array).map(func(d): return "%s %s" % [d["dna"], d["tier"]])
	_check(got == ["Contested Bull Legend", "Playmaker Legend", "Engine Legend", "Two Way Runner Legend"],
			"An all-99 mid-forward keeps his 4 best, all Legend (%s)" % str(got))
	# A copy of Patrick Cripps's ratings is a Legend Contested Bull against the real list.
	var cripps := {}
	for p in GameDB.players:
		if str(p.get("first", "")) == "Patrick" and str(p.get("last", "")) == "Cripps":
			cripps = p
	_check(not cripps.is_empty(), "Patrick Cripps is in the loaded start")
	if not cripps.is_empty():
		var copy := {"generated": true, "role": str(cripps["role"]), "apos": Rating.apos_of(cripps),
				"attr": (cripps["attr"] as Dictionary).duplicate()}
		MadeUpDNA.grown([copy])
		_check(copy["dna"].size() >= 1 and copy["dna"][0] == {"dna": "Contested Bull", "tier": "Legend", "locked": false},
				"A made-up man with Cripps's ratings: Legend Contested Bull first (%s)" % str(copy["dna"]))
	# The real men's own places, re-ranked on a DNA's board, land at the shares.
	var boards := MadeUpDNA.real_boards(GameDB.players)
	var cb_board: Array = boards["Contested Bull"]
	var count := {}
	for s in cb_board:
		var t := MadeUpDNA.tier_on(float(s), cb_board)
		count[t] = int(count.get(t, 0)) + 1
	var n := cb_board.size()
	_check(n > 100, "Contested Bull's real board has the league's mids (%d)" % n)
	_check(int(count.get("Legend", 0)) <= int(n * 0.02) + 1 and int(count.get("Legend", 0)) >= 1,
			"About 2%% of real mids would be Legends (%d of %d)" % [int(count.get("Legend", 0)), n])
	var top_third := n - int(count.get("", 0))
	_check(absf(float(top_third) / n - 1.0 / 3.0) < 0.03, "About a third would hold it (%d of %d)" % [top_third, n])


## The makers give every made-up man his DNA: a generated draft class (young,
## two Taggers), state-league depth (young) and an expansion club's first list
## (grown).
func _test_made_up_dna_made() -> void:
	var cls := Prospects.generate_class(2031, 5)
	var bad := cls.filter(func(q): return (q.get("dna", []) as Array).size() != 1 or not bool(q["dna"][0]["locked"]))
	_check(not cls.is_empty() and bad.is_empty(), "Every made-up draftee holds one dormant DNA (%d of %d not)" % [bad.size(), cls.size()])
	var tags := cls.filter(func(q): return str(q["dna"][0]["dna"]) == "Tagger")
	_check(tags.size() == 2, "A class has a couple of Taggers (%d)" % tags.size())
	_check(Prospects.generate_class(2031, 5).map(func(q): return q["dna"]) == cls.map(func(q): return q["dna"]),
			"The same class gets the same DNA")
	var depth := Prospects.generate_depth_pool(20, 2027, "x")
	_check(depth.all(func(q): return (q.get("dna", []) as Array).size() == 1 and bool(q["dna"][0]["locked"])),
			"State-league depth: one dormant DNA each")
	var first := Expansion.foundation_list("TAS", 2027, 7)
	var active := 0
	var over := 0
	for q in first:
		var dna: Array = q.get("dna", [])
		if dna.is_empty() or dna.size() > MadeUpDNA.MAX_DNA:
			over += 1
		for d in dna:
			if not bool(d["locked"]):
				active += 1
	_check(not first.is_empty() and over == 0, "An expansion club's first list: 1 to 4 DNA each (%d not)" % over)
	_check(active > 0, "Its best men earn real tiers (%d active DNA)" % active)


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
					or not ["stats", "twin", "by hand", "best suited"].has(str(row["source"])) \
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
		# A real son's father who was only a list addition is in the file too ("best suited").
		for p in GameDB.list_additions:
			by_key["%s|%s %s" % [str(p.get("data_club", "")), str(p["first"]), str(p["last"])]] = p
			by_key["%s|%s %s" % [str(p.get("club", "")), str(p["first"]), str(p["last"])]] = p
		var unmatched := []
		for k in seen:
			if not by_key.has(str(k).rsplit("|", true, 1)[0]):
				unmatched.append(k)
		_check(unmatched.is_empty(), "Every %s row names a man of that start (%s)" % [y, str(unmatched.slice(0, 5))])
		_check(holding * 10 >= GameDB.players.size() * 9, "Nearly every %s man holds a DNA (%d of %d)" % [y, holding, GameDB.players.size()])
		# His "Yes, give them one" (21 Dec): every man on a list with no game
		# yet holds one DNA, dormant, his best-suited.
		var bare := []
		for p in GameDB.list_additions:
			var d: Array = p.get("dna", [])
			if d.is_empty():
				bare.append(str(p.get("real_name", p["last"])))
			elif d.size() == 1 and not (d[0] as Dictionary).get("locked", false):
				bare.append("%s unlocked" % str(p["last"]))
		_check(GameDB.list_additions.size() > 200 and bare.is_empty(),
				"Every %s list addition holds a dormant DNA (%d men; %s)" % [y, GameDB.list_additions.size(), str(bare.slice(0, 5))])
		for who in examples.get(y, {}):
			var held: Array = (by_key.get(who, {}) as Dictionary).get("dna", [])
			_check(held.has(examples[y][who]), "%s %s holds %s (%s)" % [y, who, str(examples[y][who]), str(held)])
	GameDB.reload()


## "He keeps his DNA and boost for life" (director, 17 Dec 2026; "you dont
## unlearn class"): ten seasons of ageing leave a man's DNA and tiers as they
## were, and his ratings age exactly as they would with no DNA at all.
func _test_dna_kept_for_life() -> void:
	GameDB.reload()
	var pendles: Dictionary = {}
	for p in GameDB.players:
		if str(p["first"]) == "Scott" and str(p["last"]) == "Pendlebury":
			pendles = p
	_check(not (pendles.get("dna", []) as Array).is_empty(), "Scott Pendlebury holds his DNA")
	if pendles.is_empty():
		return
	var held: Dictionary = pendles.duplicate(true)
	var bare: Dictionary = pendles.duplicate(true)
	bare.erase("dna")
	for season in 10:
		for man in [held, bare]:
			Growth.age_step(man, 1.0)
			man["age"] = float(man.get("age", 25.0)) + 1.0
	_check(held["dna"] == pendles["dna"], "Ten seasons on, Pendlebury's DNA and tiers are unchanged: %s" % str(held["dna"]))
	_check(held["attr"] == bare["attr"], "His ratings aged exactly as they would with no DNA")
	_check(held["attr"] != pendles["attr"], "Ten seasons did age his ratings")


## His profile shows his own rating with his DNA's boost beside it (director
## 17 Dec 2026, decision 5): Luke Ryan, Legend Distributor and Gold Dasher,
## reads Kicking +10 (the bigger one only), Speed +6 (the Dasher's), and
## Marking with nothing.
func _test_profile_shows_dna_boost() -> void:
	GameDB.reload()
	var ryan: Dictionary = {}
	for p in GameDB.players:
		if str(p["first"]) == "Luke" and str(p["last"]) == "Ryan":
			ryan = p
	_check(not ryan.is_empty(), "Luke Ryan is on a list")
	if ryan.is_empty():
		return
	var host := Control.new()
	host.size = Vector2(390, 844)
	var groups := PlayerSheet.attr_groups(host, ryan["attr"], [], BrainRules.dna_rating_boosts(ryan))
	var kick: Label = groups.find_child("Boost_kicking", true, false)
	_check(kick != null and kick.text == "+10", "Luke Ryan's Kicking has +10 beside it")
	var speed: Label = groups.find_child("Boost_speed", true, false)
	_check(speed != null and speed.text == "+6", "His Speed has the Gold Dasher's +6 beside it")
	_check(groups.find_child("Boost_marking", true, false) == null, "His Marking has no boost beside it")
	groups.free()
	host.free()
	var v := VBoxContainer.new()
	PlayerSheet.profile_body(v, ryan, v)
	_check(v.find_child("ProfileBoostNote", true, false) != null, "His profile says what the + means")
	v.free()


## A dormant DNA on his profile says what wakes it (director 17 Dec 2026: "greyed out, with a UI element
## showing what he needs to achieve to activate it"): Hugh Bond's dormant Lockdown names its stats and his line;
## his dormant Tagger (picked by hand) and an active DNA name nothing.
func _test_dormant_dna_says_what_wakes_it() -> void:
	GameDB.reload()
	var bond: Dictionary = {}
	var ryan: Dictionary = {}
	for p in GameDB.players:
		if str(p["first"]) == "Hugh" and str(p["last"]) == "Bond":
			bond = p
		if str(p["first"]) == "Luke" and str(p["last"]) == "Ryan":
			ryan = p
	_check(not bond.is_empty() and not ryan.is_empty(), "Hugh Bond and Luke Ryan are on lists")
	if bond.is_empty() or ryan.is_empty():
		return
	var lock := {"dna": "Lockdown", "tier": "Bronze", "locked": true}
	_check(PlayerDNA.wake_line(bond, lock) == "Wakes when his ground ball gets in defensive 50 and one-on-ones lost in "
			+ "defence % (lower is better) rank in the top third of defenders over his last 3 seasons, with 22 games played.",
			"Bond's dormant Lockdown: %s" % PlayerDNA.wake_line(bond, lock))
	_check(PlayerDNA.wake_line(bond, {"dna": "Tagger", "tier": "Bronze", "locked": true}) == "",
			"A dormant Tagger names no stats: he is picked by hand")
	_check(PlayerDNA.wake_line(ryan, {"dna": "Distributor", "tier": "Legend", "locked": false}) == "",
			"An active DNA has no wake line")
	_check(PlayerDNA.wake_line(bond, {"dna": "Mobile Ruck", "tier": "Bronze", "locked": true}).begins_with(
			"Wakes when his contested ball after the clearance ranks in"), "One stat: \"ranks\"")
	for p in GameDB.players:
		for d in p.get("dna", []):
			if PlayerDNA.dormant(d) and str(d["dna"]) != "Tagger" and PlayerDNA.wake_line(p, d) == "":
				_check(false, "%s %s's dormant %s has its wake line" % [p["first"], p["last"], d["dna"]])
	var v := VBoxContainer.new()
	PlayerSheet.profile_body(v, bond, v)
	_check(v.find_child("DNAWake_Lockdown", true, false) != null and v.find_child("DNAWake_Tagger", true, false) == null,
			"His profile shows the Lockdown's wake line under it, none under the Tagger")
	v.free()


## His Tagger DNA decides who tags, dormant or not (21 Dec: the old Football
## DNA's Tagger retired; "locked bronze through to legend all do it the same
## amount", 17 Dec). Sam Berry holds it active, Hugh Bond dormant; a midfielder
## without it is not a tagger.
func _test_taggers_are_his() -> void:
	GameDB.reload()
	var by_name := {}
	for p in GameDB.players:
		by_name["%s|%s %s" % [str(p.get("data_club", p["club"])), str(p["first"]), str(p["last"])]] = p
	for who in ["ADE|Sam Berry", "ADE|Hugh Bond"]:
		var p: Dictionary = by_name.get(who, {})
		_check(not p.is_empty() and Roles.is_tagger(p), "%s holds Tagger DNA and is a tagger" % who)
	var plain := 0
	for p in GameDB.players:
		var tag := false
		for d in p.get("dna", []):
			tag = tag or str(d.get("dna", "")) == "Tagger"
		if not tag and Roles.is_tagger(p):
			plain += 1
	_check(plain == 0, "No man without Tagger DNA is a tagger (%d are)" % plain)
