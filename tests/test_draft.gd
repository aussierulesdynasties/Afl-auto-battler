extends RefCounted
const Ovr := preload("res://tests/ovr.gd")
## Model regression suite. Uses the real GDScript implementation, not a mirror.
## Run through run_draft_tests.gd, or call run() in an in-engine test runner.

var failures: Array[String] = []
var checks := 0

## Every season and draft here is seeded (C15): a clock seed makes a different
## league each run.
const SUITE_SEED := 2027


func run() -> void:
	failures.clear()
	checks = 0
	GameState.replay_seed = SUITE_SEED
	GameDB.reload()
	_t("_test_history_and_snake_order")
	_t("_test_ai_draft_logic")
	_t("_test_pick_for_me_matches_rival")
	_t("_test_position_guidance")
	_t("_test_dual_position_coverage")
	_t("_test_position_status")
	_t("_test_complete_small_draft")
	_t("_test_real_money_cap")
	_t("_test_real_pool")
	_t("_test_real_player_names")
	_t("_test_plausible_names")
	_t("_test_no_double_names")
	_t("_test_cap_guard")
	_t("_test_stuck_draft_recovery")
	_t("_test_finished_list_reachability")
	_t("_test_funded_scouting")
	_t("_test_asset_valuation")
	_t("_test_combine_scouting")
	_t("_test_pick_for_me_passes")
	_t("_test_scouted_league_board")
	_t("_test_scouts_misjudge_each_skill")
	_t("_test_rival_says_why")
	_t("_test_draft_reasons_change_nothing")
	_t("_test_real_drafts_reasons_change_nothing")
	_t("_test_rival_pick_reads_whole_pool")
	_t("_test_rivals_step_same_picks")
	_t("_test_draft_points")
	_t("_test_bid_matched_by_rival")
	_t("_test_bid_short_and_carried")
	_t("_test_bid_too_short_goes_to_bidder")
	_t("_test_bid_asks_our_club")
	_t("_test_our_bid_on_a_rival_son")
	_t("_test_bid_rates_whole_class")
	_t("_test_bid_deficit_capped_in_all")
	_t("_test_deficits_latest_first")
	_t("_test_pass_takes_unbid_son")
	_t("_test_unbid_son_takes_last_pick")
	GameState.replay_seed = 0
	print(Ran.line("Draft", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)

## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
const BalanceGate := preload("res://tests/balance_gate.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _pool() -> Array:
	var out := []
	# Two clubs, ten players each, enough rucks for both. Source clubs are
	# deliberately different from the clubs doing the drafting.
	for i in range(20):
		out.append(Ovr.to({
			"id": "player_%d" % i,
			"name": "Player %d" % i,
			"last": "Player %02d" % i,
			"club": "ORIGINAL",
			"role": ["DEF", "MID", "RUCK", "FWD", "MID"][i % 5],
			"gl": i,
			"di": 100 - i,
		}, 85 - i))
	return out


func _test_history_and_snake_order() -> void:
	var draft := Draft.new(_pool(), ["A", "B"], 123)
	_check(draft.pick_history.is_empty(), "New drafts have an empty history")
	_check(draft.pick_details("unknown").is_empty(), "Unknown players have no pick details")
	_check(draft.drafted_by("unknown").is_empty(), "Unknown players have no destination club")
	var mine := str(draft.draft_order[1])
	draft.start_for_user(mine)
	_check(draft.pick_history.size() == 1, "Opening rival selections are recorded")
	_check(draft.upcoming_picks(mine) == [2, 3, 6], "Upcoming picks snake, including back-to-back turns")
	_check(draft.upcoming_picks(mine, 0).size() == draft.target_size, "All future user picks are accessible")
	var history_before := draft.pick_history.duplicate(true)
	var selected: Dictionary = draft.board("", "", "", "overall", true)[0]
	_check(draft.pick(selected), "A legal user selection succeeds")
	_check(draft.is_user_turn(), "Back-to-back snake turn stays with the user")
	_check(draft.pick_history.size() == 2, "The user pick is recorded exactly once")
	_check(draft.pick_history[0] == history_before[0], "Earlier entries never change")
	_check(draft.upcoming_picks(mine) == [3, 6, 7], "Upcoming picks advance after selection")
	_check(draft.drafted_by(str(selected["id"])) == mine, "Ownership uses the destination club")
	_check(str(selected["club"]) == "ORIGINAL", "Drafting does not overwrite the source club")
	_check(draft.pick_details(str(selected["id"]))["source_club"] == "ORIGINAL", "Log retains the source club")

	var size_before := draft.pick_history.size()
	var spend_before := draft.spent()
	_check(not draft.pick(selected), "A duplicate pick is rejected")
	_check(not draft.unpick(str(selected["id"])), "League selections cannot be rewound")
	var expensive := selected.duplicate()
	expensive["id"] = "too_expensive"
	# His price is read from his OVR (RATING_REBUILD): the cap is cut to just
	# under it instead.
	var budget_before := draft.budget
	draft.budget = draft.spent() + Draft.cost_of(expensive) - 1
	_check(not draft.pick(expensive), "An unaffordable pick is rejected")
	draft.budget = budget_before
	_check(draft.pick_history.size() == size_before, "Rejected picks never add phantom log entries")
	_check(draft.spent() == spend_before, "Rejected picks do not change cap usage")
	_verify_log(draft)


func _test_position_guidance() -> void:
	var draft := Draft.new(_pool(), ["A", "B"], 42)
	draft.start_for_user(str(draft.draft_order[0]))
	_check(draft.position_targets() == {"RUCK": 2, "MID": 5, "DEF": 6, "FWD": 6},
			"Coverage agrees with the 6-6-6 ground slots and a list's two rucks of depth")
	_check(draft.position_needs() == draft.position_targets(), "An empty list needs every target slot")
	var defender: Dictionary = draft.board("DEF", "", "", "overall", true)[0]
	_check(draft.pick(defender), "Can select a defender")
	_check(draft.role_counts()["DEF"] == 1, "Position totals count only the user's players")
	_check(draft.position_needs()["DEF"] == 5, "Position needs decrease immediately")
	_check(draft.role_counts()["MID"] == 0, "Rival midfield picks do not affect user totals")
	# Coverage is advisory, never a cap on how many players may play a role.
	var list: Array = draft.club_lists[draft.user_club]
	for i in range(8):
		list.append({"role": "DEF"})
	_check(draft.role_counts()["DEF"] == 9, "Counts do not stop at the coverage target")
	_check(draft.position_needs()["DEF"] == 0, "Needs never become negative")


func _dual(id: String, role: String, role2 := "") -> Dictionary:
	return Ovr.to({"id": id, "name": id, "last": id, "club": "ORIGINAL", "role": role, "role2": role2,
			"gl": 0, "di": 0,
			"attr": {"ruck": 10, "contested_ball": 50, "kicking": 50, "handballing": 50, "speed": 50, "work_rate": 50,
				"strength": 50, "endurance": 60, "reading_play": 40, "one_on_one": 40, "pressure": 40, "forward_craft": 40,
				"contested_marking": 40, "marking": 40, "goalkicking": 50, "vision": 40, "discipline": 50, "durability": 60}}, 71)


## Needs follow who can actually play a role (primary or secondary, the rule
## selection uses), one spot per player; the headline counts stay primary.
func _test_dual_position_coverage() -> void:
	var draft := Draft.new(_pool(), ["A", "B"], 42)
	draft.start_for_user(str(draft.draft_order[0]))
	var list: Array = draft.club_lists[draft.user_club]
	list.clear()
	for i in range(5):
		list.append(_dual("m%d" % i, "MID"))
	list.append(_dual("mf", "MID", "FWD"))
	_check(draft.role_coverage()["FWD"] == 1, "A MID/FWD counts as forward cover")
	_check(draft.position_needs()["FWD"] == 5 and draft.position_needs()["MID"] == 0,
			"With the midfield covered, a MID/FWD takes a forward need off (FWD need 5)")
	var prim := draft.role_counts()
	_check(int(prim["MID"]) + int(prim["FWD"]) + int(prim["DEF"]) + int(prim["RUCK"]) == list.size()
			and int(prim["FWD"]) == 0, "Primary counts still add up to the list size")
	list.append(_dual("mf2", "MID", "FWD"))
	_check(draft.position_needs()["FWD"] == 4, "Each extra MID/FWD takes one more forward need off")
	# One spot each: a DEF/MID covers the defence or the midfield, not both.
	list.clear()
	list.append(_dual("dm", "DEF", "MID"))
	var cov := draft.role_coverage()
	var needs := draft.position_needs()
	_check(cov["DEF"] == 1 and cov["MID"] == 1, "A DEF/MID counts as cover for both lines")
	_check(int(needs["DEF"]) + int(needs["MID"]) == 6 + 5 - 1,
			"...but fills only one spot between them")
	# A MID/RUCK is ruck cover, as the ruck rule already says.
	list.clear()
	for i in range(5):
		list.append(_dual("m%d" % i, "MID"))
	list.append(_dual("mr", "MID", "RUCK"))
	_check(draft.count_covering("RUCK") == 1 and draft.role_coverage()["RUCK"] == 1
			and draft.position_needs()["RUCK"] == 1, "A MID/RUCK counts toward the rucks")
	# Selection agrees: forwards the draft counts as cover take forward spots.
	var side: Array = []
	for i in range(6):
		side.append(_dual("d%d" % i, "DEF"))
	for i in range(6):
		var m := _dual("m%d" % i, "MID")
		Ovr.to(m, 78)  # pure midfielders first, as select_22 fills lines greedily
		side.append(m)
	side.append(_dual("r0", "RUCK"))
	for i in range(6):
		side.append(_dual("x%d" % i, "MID", "FWD"))
	var sf := Draft.slot_shortfall(side.map(func(p): return [p["role"], p["role2"]]),
			{"RUCK": 1, "MID": 6, "DEF": 6, "FWD": 6})
	var fwd := 0
	for p in Ratings.select_22(side)["ground"]:
		if str(p["role"]) == "FWD":
			fwd += 1
			_check(Ratings.plays_role(side.filter(func(q): return q["id"] == p["id"])[0], "FWD"),
					"Selection only puts players the draft counts as forward cover in a forward spot")
	_check(int(sf["FWD"]) == 0 and fwd == 6, "Draft says the forwards are covered, and selection fields six")
	# The intake draft counts kept players' second positions too.
	var intake := Draft.build_intake(_pool(), ["A", "B"], ["A", "B"], 7, {"A": 1, "B": 0},
			{"A": {"RUCK": 0, "MID": 1, "DEF": 0, "FWD": 0}, "B": {}},
			{"A": [["MID", "FWD"]], "B": []})
	intake.start_for_user("A")
	_check(intake.role_coverage()["FWD"] == 1, "The intake draft counts a kept MID/FWD as forward cover")


func _test_complete_small_draft() -> void:
	var draft := Draft.new(_pool(), ["A", "B"], 789)
	draft.start_for_user(str(draft.draft_order[1]))
	_fill_user_list(draft)
	_check(draft.is_finished(), "Small snake draft reaches the final pick")
	_check(draft.is_valid(), "Completed user list is valid")
	_check(draft.pick_history.size() == draft.pick_sequence.size(), "The log contains every league pick")
	_check(draft.upcoming_picks(draft.user_club).is_empty(), "No next pick after completion")
	_check(draft.board("", "", "", "overall", true).is_empty(), "Picked players leave the available pool")
	_check(draft.board().size() == 20, "Turning off available-only includes taken players")
	_verify_log(draft)


func _test_real_money_cap() -> void:
	var d := _career_draft(17)
	_check(d.budget == Contracts.CAP_2027,
			"The opening career draft uses the 2027 AFL cap")
	_check(d.pool.all(func(p): return Draft.cost_of(p) >= 125000),
			"Draft costs are annual-dollar salaries, not 1-10 cap points")


func _test_real_pool() -> void:
	# The career draft is a 2026 event: the founding eighteen only.
	var draft := Draft.new(GameDB.all_players_sorted(),
			GameDB.active_clubs(2026).duplicate(), 12345)
	var mine := str(draft.draft_order[8])
	draft.start_for_user(mine)
	_check(draft.pick_history.size() == 8, "All eight opening real-data rival picks are visible")
	_check(draft.count() == 0, "Opening AI picks never fill the user's squad")
	_fill_user_list(draft)
	_check(draft.is_finished(), "Real 18-club draft can finish")
	_check(draft.is_valid(), "Real-data user roster can start the season")
	_check(draft.pick_history.size() == draft.target_size * draft.clubs.size(),
			"Real-data pick log covers the entire league")
	var counts := draft.role_counts()
	var total := 0
	for count in counts.values():
		total += int(count)
	_check(total == draft.count(), "All four position counts sum to the actual list size")
	for club in draft.clubs:
		_check(draft.count_for(club) == draft.target_size, "Every rival reaches the same list size")
		_check(draft.spent_for(club) <= draft.budget, "Every club stays under the existing cap")
	_verify_log(draft)


func _test_real_player_names() -> void:
	var p: Dictionary = GameDB.players[0]
	var overall := int(Ovr.of(p))
	_check(str(p["name"]) == str(p["generic_name"]),
			"The loaded pool does not expose a real name as its default field")
	var seen := {}
	for person in GameDB.players:
		var label := str(person.get("generic_name", ""))
		_check(_is_generated_name(label), "Season pool uses a generated name (%s)" % label)
		_check(not seen.has(label), "Season aliases are unique (%s)" % label)
		seen[label] = true
	for person in GameDB.players:
		var real := str(person.get("real_name", "")).strip_edges()
		_check(GameDB.player_display_name(person) == real,
				"A real player shows only his AFL name (%s)" % real)
		_check(not GameDB.player_display_name(person).contains("plays like"),
				"His name carries no comparison")
	for person in GameDB.draftees:
		var label := str(person.get("generic_name", ""))
		_check(_is_generated_name(label), "Draft class uses a generated name (%s)" % label)
		_check(not seen.has(label), "Draft aliases do not collide (%s)" % label)
		seen[label] = true
		var real := str(person.get("real_name", "")).strip_edges()
		if real != "":
			_check(GameDB.player_display_name(person) == real,
					"A real prospect shows his AFL name on its own")
	var dawson := {}
	for person in GameDB.players:
		if str(person.get("real_name", "")) == "Jordan Dawson":
			dawson = person
			break
	_check(not dawson.is_empty(), "Jordan Dawson is in the loaded pool")
	_check(GameDB.player_display_name(dawson) == "Jordan Dawson",
			"Jordan Dawson is written as Jordan Dawson, not a plays-like label")
	_check(GameDB.player_display_name_by_id(str(dawson["id"])) == "Jordan Dawson",
			"Pick/result lookups resolve the real name by stable player ID")
	_check(int(Ovr.of(p)) == overall, "Showing a name never changes the player rating")
	var generated := {"generic_name": "Ari Bramble", "name": "Ari Bramble", "real_name": ""}
	_check(GameDB.player_display_name(generated) == "Ari Bramble",
			"Players with no real AFL name keep the name they were given")
	# Past the shuffled pool, names are still generated — never Squadmate 001.
	var saved_next: int = GameDB._alias_next
	GameDB._alias_next = GameDB._alias_candidates.size()
	var extra := []
	for i in range(24):
		extra.append({})
	GameDB.assign_aliases(extra)
	var extra_seen := {}
	for person in extra:
		var label := str(person["generic_name"])
		_check(_is_generated_name(label), "Overflow aliases are generated (%s)" % label)
		_check(not seen.has(label) and not extra_seen.has(label),
				"Overflow aliases do not collide (%s)" % label)
		extra_seen[label] = true
	GameDB._alias_next = saved_next


## ARD-M8-009: twenty generated classes read like Australian football
## prospects - no recycled surnames inside a class, no repeated full names
## across a long career, no real player's name, no invented words.
func _test_plausible_names() -> void:
	var saved_next: int = GameDB._alias_next
	var saved_late: Array = GameDB.late_draftees.duplicate()
	var seen := {}
	var real := {}
	for person in GameDB.players + GameDB.draftees:
		seen[str(person["generic_name"])] = true
		real[str(person.get("real_name", ""))] = true
	var class_repeats := 0
	var collisions := []
	var real_hits := []
	var longest := ""
	var mix := {}
	var drafted := 0
	for i in range(20):
		var cls: Array = Prospects.generate_class(2027 + i, 4242)
		GameDB.register_draftees(cls)   # as a career registers each class
		for person in cls:
			mix[str(person["role"])] = int(mix.get(str(person["role"]), 0)) + 1
			drafted += 1
		var surnames := {}
		for person in cls:
			var label := str(person["generic_name"])
			var last := label.substr(label.find(" ") + 1)
			if surnames.has(last):
				class_repeats += 1
			surnames[last] = true
			if seen.has(label):
				collisions.append(label)
			if real.has(label):
				real_hits.append(label)
			seen[label] = true
			if label.length() > longest.length():
				longest = label
	GameDB._alias_next = saved_next
	GameDB.late_draftees = saved_late
	# The real lists' position mix (director: "Match real lists"): DEF 34%,
	# FWD 30%, MID 28%, RUCK 7%, each within 5 points over twenty classes.
	var mix_ok := true
	for role in {"DEF": 34.0, "FWD": 30.0, "MID": 28.0, "RUCK": 7.0}.keys():
		var want: float = {"DEF": 34.0, "FWD": 30.0, "MID": 28.0, "RUCK": 7.0}[role]
		if absf(100.0 * float(mix.get(role, 0)) / float(maxi(1, drafted)) - want) > 5.0:
			mix_ok = false
	_check(mix_ok, "Draft classes match the real lists' position mix (%s of %d)" % [str(mix), drafted])
	_check(class_repeats == 0, "No draft class recycles a surname (%d repeats over 20 classes)" % class_repeats)
	_check(collisions.is_empty(), "No full name repeats across twenty years of drafts (%s)" % str(collisions))
	_check(real_hits.is_empty(), "A generated player never takes a real player's name (%s)" % str(real_hits))
	_check(longest.length() <= 24, "Names stay short enough for a phone row (%s)" % longest)
	var invented := ["Orbit", "Jumble", "Cobble", "Drift", "Fizz", "Puddle", "Gossamer", "Sprocket"]
	var words_ok := true
	for word in invented:
		if GameDB.FICTIONAL_LAST_NAMES.has(word):
			words_ok = false
	_check(words_ok and GameDB.FICTIONAL_FIRST_NAMES.size() >= 120 and GameDB.FICTIONAL_LAST_NAMES.size() >= 300,
			"The name pools are large and made of real names")


## No generated name has its given name equal to its surname ("Reid Reid").
## Every generated man takes his label from GameDB.assign_aliases, which walks
## one cursor through the shuffled name pool and on into the overflow names, so
## the rule is checked there directly: the cursor is swept across the whole pool
## and well into the overflow (every first-last pairing at least twice), and
## must hand out no double. A few real classes prove Prospects takes that path.
func _test_no_double_names() -> void:
	var saved_next: int = GameDB._alias_next
	var doubles := []
	var checked := 0
	for person in GameDB.players + GameDB.draftees:
		checked += 1
		if GameDB.alias_is_double(str(person["generic_name"])):
			doubles.append(str(person["generic_name"]))
	for i in range(3):
		for person in Prospects.generate_class(2027 + i, 4242):
			checked += 1
			if GameDB.alias_is_double(str(person["generic_name"])):
				doubles.append(str(person["generic_name"]))
	GameDB._ensure_alias_pool()
	var pool_size: int = GameDB._alias_candidates.size()
	var pairs: int = GameDB.FICTIONAL_FIRST_NAMES.size() * GameDB.FICTIONAL_LAST_NAMES.size()
	# The pool holds doubles to skip ("Reid Reid" when a word is both a first
	# name and a surname); otherwise the sweep below would prove nothing.
	var in_pool := 0
	for label in GameDB._alias_candidates:
		if GameDB.alias_is_double(str(label)):
			in_pool += 1
	GameDB._alias_next = 0
	var men := []
	for i in range(pool_size + 2 * pairs):
		men.append({})
	GameDB.assign_aliases(men)
	var skipped: int = GameDB._alias_next - men.size()
	for man in men:
		checked += 1
		if GameDB.alias_is_double(str(man["generic_name"])):
			doubles.append(str(man["generic_name"]))
	GameDB._alias_next = saved_next
	_check(in_pool > 0 and skipped >= in_pool, "The name pool holds doubles and the cursor skips them (%d in the pool, %d skipped)" % [in_pool, skipped])
	_check(doubles.is_empty(), "No generated name repeats its first word as its surname (%d checked, bad: %s)" % [checked, str(doubles.slice(0, 5))])
	_check(GameDB.alias_is_double("Reid Reid") and GameDB.alias_is_double("Reid reid")
			and not GameDB.alias_is_double("Reid Reed"), "The double-name check is case-insensitive on first and last word")


func _is_generated_name(label: String) -> bool:
	if label == "" or label.contains("plays like"):
		return false
	var low := label.to_lower()
	if low.begins_with("squadmate") or low.begins_with("player "):
		return false
	var parts := label.split(" ", false)
	if parts.size() < 2:
		return false
	for part in parts:
		if str(part).is_valid_int():
			return false
	return true


func _fill_user_list(draft: Draft) -> void:
	var guard := 0
	while not draft.is_finished() and guard < draft.target_size + 1:
		guard += 1
		var candidate := {}
		# Secure the mandatory ruck cover, then use the same evaluation as AI.
		if draft.count_by_role("RUCK") < 2:
			for player in draft.board("RUCK", "", "", "overall", true):
				if draft.can_pick_player(player):
					candidate = player
					break
		if candidate.is_empty():
			candidate = draft._best_ai_pick(draft.user_club)
		if candidate.is_empty() or not draft.pick(candidate):
			_check(false, "Draft stalled before the next user selection")
			break


func _verify_log(draft: Draft) -> void:
	var ids := {}
	for i in range(draft.pick_history.size()):
		var entry: Dictionary = draft.pick_history[i]
		_check(int(entry["pick"]) == i + 1, "Overall pick numbers are contiguous")
		_check(int(entry["round"]) == floori(float(i) / draft.clubs.size()) + 1,
				"History rounds match the actual sequence")
		_check(str(entry["club"]) == str(draft.pick_sequence[i]), "History follows snake order")
		_check(not ids.has(entry["player_id"]), "No player appears twice in the league log")
		ids[entry["player_id"]] = true
		_check(draft.pick_details(str(entry["player_id"])) == entry, "Player lookup matches the log")
		var owner_list: Array = draft.club_lists[entry["club"]]
		var found := false
		for player in owner_list:
			if str(player["id"]) == str(entry["player_id"]):
				found = true
				break
		_check(found, "The logged player belongs to the drafting club's list")



## The career draft's pool: the 2026 league plus its draft class.
func _career_draft(seed: int) -> Draft:
	var pool: Array = GameDB.all_players_sorted() + GameDB.all_draftees_sorted()
	pool.sort_custom(func(a, b): return Ovr.of(a) > Ovr.of(b))
	return Draft.new(pool, GameDB.active_clubs(GameDB.START_YEAR).duplicate(), seed)


## A deep copy of a draft (every field CareerSave keeps), so one fixture can
## be changed without touching another.
func _copy_draft(d: Draft) -> Draft:
	var c := Draft.new([], [], 0)
	CareerSave.apply_vars(c, CareerSave.object_vars(d).duplicate(true))
	return c


func _cheapest_legal(d: Draft) -> Dictionary:
	var best := {}
	for p in d.pool:
		if d.can_pick_player(p) and (best.is_empty() or d.price(p) < d.price(best)):
			best = p
	return best


## One 18-club career draft (seed 61, you fourth) where you always take the
## cheapest player you are allowed: copies at your first pick ("start") and at
## your last ("last"), and the finished draft ("done"). The reserve is priced
## from the whole league's open spots, so it takes the full league; built once
## and shared by _test_cap_guard and _test_finished_list_reachability, in
## either order.
var _cheapest_first := {}


func _cheapest_first_draft() -> Dictionary:
	if _cheapest_first.is_empty():
		var d := _career_draft(61)
		d.start_for_user(str(d.draft_order[3]))
		_cheapest_first["start"] = _copy_draft(d)
		var guard := 0
		while not d.is_finished() and guard < 200:
			guard += 1
			if d.count() == d.target_size - 1 and not _cheapest_first.has("last"):
				_cheapest_first["last"] = _copy_draft(d)
			var best := _strategy_pick(d, "cheapest")
			if best.is_empty() or not d.pick(best):
				break
		_cheapest_first["done"] = d
	return _cheapest_first


## The legal player `strat` takes next: the cheapest, the dearest, or the
## cheapest non-ruck.
func _strategy_pick(d: Draft, strat: String) -> Dictionary:
	var best := {}
	for p in d.pool:
		if not d.can_pick_player(p):
			continue
		var rp := Ratings.plays_role(p, "RUCK")
		var better := best.is_empty()
		if not better:
			match strat:
				"cheapest": better = Draft.cost_of(p) < Draft.cost_of(best)
				"dearest": better = Draft.cost_of(p) > Draft.cost_of(best)
				"noruck":
					var rb := Ratings.plays_role(best, "RUCK")
					better = (rb and not rp) or (rb == rp and Draft.cost_of(p) < Draft.cost_of(best))
		if better:
			best = p
	return best


## ARD-M1-009: a pick must leave enough cap to fill the rest of the list.
func _test_cap_guard() -> void:
	var shared := _cheapest_first_draft()
	_check(shared.has("start") and shared.has("last"), "(setup) the cheapest-first draft reached your first and last picks")
	if not shared.has("last"):
		return
	var d: Draft = _copy_draft(shared["start"])
	var me := d.user_club
	var p := _cheapest_legal(d)
	var real_spend := int(d.club_spend[me])
	# Exactly at the boundary: this pick leaves precisely the reserve.
	d.club_spend[me] = d.budget - d.reserve_for(me) - d.price(p)
	_check(d.usable_cap_for(me) == d.price(p) and d.can_pick_player(p),
			"A pick that leaves exactly enough to fill the list is allowed")
	d.club_spend[me] = int(d.club_spend[me]) + 1
	_check(not d.can_pick_player(p) and d.pick_block_reason(p).begins_with("This selection would leave too little salary cap"),
			"A dollar over and it is refused, in plain words")
	_check(d.pick_block_reason(p).contains(Contracts.money(d.remaining()) + " left"), "The refusal shows the cap actually left")
	d.club_spend[me] = real_spend
	# The final place: nothing to keep back, every dollar left can be spent.
	d = _copy_draft(shared["last"])
	_check(d.user_club == me and d.is_user_turn(), "(setup) your last pick is on the clock")
	_check(d.count() == d.target_size - 1 and d.reserve_for(me) == 0 and d.usable_cap_for(me) == d.remaining(),
			"On the last pick the whole remaining cap is usable")
	d.pick(_cheapest_legal(d))
	_check(d.is_finished() and d.is_valid(), "The list completes legally")
	var not_legal := []
	for club in d.clubs:
		if d.count_for(club) != d.target_size or d.spent_for(club) > d.budget:
			not_legal.append("%s %d/%d $%d of $%d" % [club, d.count_for(club), d.target_size, d.spent_for(club), d.budget])
	_check(not_legal.is_empty(), "Every rival finishes a full list within the cap %s" % str(not_legal))


## A pick that ignores the cap guard: how an older save could have spent.
func _force_pick(d: Draft, code: String, p: Dictionary) -> void:
	var id := str(p["id"])
	d.picked[id] = p
	(d.club_lists[code] as Array).append(p)
	d.club_spend[code] = int(d.club_spend[code]) + Draft.cost_of(p)
	if code == d.user_club:
		d.order.append(id)
	var entry := {"pick": d.pick_index + 1, "round": d.current_round(), "club": code, "player_id": id,
			"player_name": str(p.get("name", "")), "role": Ratings.role_tag(p), "overall": int(Ovr.of(p)),
			"value": Draft.cost_of(p), "source_club": str(p["club"])}
	d.pick_history.append(entry)
	d._pick_by_player[id] = entry
	d.pick_index += 1


## An older save where you spent your cap on stars: a legal way on, never a
## cap breach, and it survives a save and reload.
func _test_stuck_draft_recovery() -> void:
	# Getting stuck and releasing a pick are one club's own list and cap, so
	# four clubs drafting the career pool are enough: the rivals' picks fall
	# between yours as they do in an 18-club draft, at a fraction of the cost.
	var pool: Array = GameDB.all_players_sorted() + GameDB.all_draftees_sorted()
	pool.sort_custom(func(a, b): return Ovr.of(a) > Ovr.of(b))
	var clubs: Array = GameDB.active_clubs(GameDB.START_YEAR).slice(0, 4)
	_check(clubs.size() == 4, "(setup) four clubs draft (%d)" % clubs.size())
	var d := Draft.new(pool, clubs, 47)
	var me := str(d.draft_order[2])
	d.start_for_user(me)
	var guard := 0
	while not d.user_stuck() and not d.is_finished() and d.count() < 30 and guard < 60:
		guard += 1
		var star := {}
		for p in d.pool:
			if d.picked.has(str(p["id"])) or Ratings.plays_role(p, "RUCK"):
				continue
			if Draft.cost_of(p) <= d.remaining() and (star.is_empty() or Draft.cost_of(p) > Draft.cost_of(star)):
				star = p
		if star.is_empty():
			break
		_force_pick(d, me, star)
		d.auto_until_user_turn()
	# However the stars fell, the old save spent the rest too (older rules
	# let it): every dollar gone with places still to fill.
	if not d.user_stuck() and not d.is_finished() and d.is_user_turn():
		d.club_spend[me] = d.budget
	_check(d.user_stuck(), "An old save can leave you with no legal pick (%d signed, %s left)" % [d.count(), Contracts.money(d.remaining())])
	if not d.user_stuck():
		return
	_check(d.spent() <= d.budget, "Even stuck, the cap was never breached")
	var seq := d.pick_sequence.size()
	var dear: Dictionary = d.list()[0]
	for p in d.list():
		if Draft.cost_of(p) > Draft.cost_of(dear):
			dear = p
	_check(not d.release_for_room("nobody") and d.release_for_room(str(dear["id"])),
			"You can release one of your picks when stuck")
	_check(not d.picked.has(str(dear["id"])) and d.pick_sequence.size() == seq + 1 and d.drafted_by(str(dear["id"])) == "",
			"He goes back to the pool and you get an extra pick at the end")
	_check(d.pick_rounds.size() == d.pick_sequence.size() and d.pick_origin.size() == d.pick_sequence.size()
			and int(d.pick_rounds[-1]) == int(d.pick_rounds[seq - 1]),
			"The extra pick keeps the round and origin lists in step, in the last round")
	# Save and reload mid-recovery.
	GameState.draft = d
	GameState.my_club = me
	_check(GameState.save_career() and GameState.load_career(), "A stuck draft saves and loads")
	var r: Draft = GameState.draft
	_check(r.drafted_by(str(dear["id"])) == "" and not r.picked.has(str(dear["id"])),
			"After a reload the released player is still back in the pool")
	guard = 0
	while not r.is_finished() and guard < 200:
		guard += 1
		if r.user_stuck():
			var cheap: Dictionary = r.list()[0]
			for p in r.list():
				if Draft.cost_of(p) > Draft.cost_of(cheap):
					cheap = p
			r.release_for_room(str(cheap["id"]))
			continue
		var p := _cheapest_legal(r)
		if p.is_empty() or not r.pick(p):
			break
	_check(r.is_finished() and r.count() == r.target_size and r.spent() <= r.budget and r.is_valid(),
			"The draft then completes with a full, legal list (%d/%d, %s of %s)" % [r.count(), r.target_size, Contracts.money(r.spent()), Contracts.money(r.budget)])
	GameState.draft = null
	GameState.delete_saved_career()


## ARD-M5-014: one answer per position. A dual-position player fills one
## spot only, so he never solves two shortages at once, and every pick moves
## the answer at once.
func _test_position_status() -> void:
	var d := Draft.new(_pool(), ["A", "B"], 5)
	d.start_for_user("A")
	var st := d.position_status()
	_check(int(st["FWD"]["short"]) == 6 and int(st["RUCK"]["short"]) == 1,
			"An empty list is short the whole match-day side (one ruck, director 2026-11-26)")
	_check(Draft.need_word(st["RUCK"], "RUCK") == "need 1" and Draft.need_word(st["FWD"], "FWD") == "short 6",
			"Shortages read in a word: need 1, short 6")
	# Five MID/FWD players: they cover the midfield, so the forwards stay short.
	var pairs := []
	for i in range(5):
		pairs.append(["MID", "FWD"])
	var sf := Draft.slot_shortfall(pairs, Draft.match_day_targets())
	_check(int(sf["MID"]) + int(sf["FWD"]) == 11 - 5,
			"Five dual-position players fill five spots, never ten (%s)" % str(sf))
	var before := int(d.position_status()["FWD"]["short"])
	var fwd := {}
	for p in d.pool:
		if str(p["role"]) == "FWD":
			fwd = p
			break
	d.picked[str(fwd["id"])] = fwd
	(d.club_lists["A"] as Array).append(fwd)
	d.order.append(str(fwd["id"]))
	_check(int(d.position_status()["FWD"]["short"]) == before - 1, "A forward picked: the forwards are one less short")
	_check(Draft.need_word({"short": 0, "light": 3}, "MID") == "light 3"
			and Draft.need_word({"short": 0, "light": 0}, "MID") == "covered",
			"Depth below a full list reads light; otherwise covered")


## Recruiting funding narrows a club's National Draft uncertainty without
## changing the hidden player underneath. Rival clubs default to Standard.
func _test_funded_scouting() -> void:
	var pool: Array = Prospects.generate_class(2028, 611)
	var p: Dictionary = pool[10]
	var minimal := DraftScouting.projection(p, "A", 90210, ClubBudget.scouting_mult(0))
	var elite := DraftScouting.projection(p, "A", 90210, ClubBudget.scouting_mult(3))
	var minimal_width := int(Ovr.of(minimal)[1]) - int(Ovr.of(minimal)[0]) 			+ int(minimal["potential"][1]) - int(minimal["potential"][0])
	var elite_width := int(Ovr.of(elite)[1]) - int(Ovr.of(elite)[0]) 			+ int(elite["potential"][1]) - int(elite["potential"][0])
	_check(elite_width < minimal_width,
			"Elite Recruiting produces narrower OVR/POT ranges than Minimal (%d v %d)" % [
			elite_width, minimal_width])
	_check(absi(int(elite["overall_mid"]) - int(Ovr.of(p)))
			<= absi(int(minimal["overall_mid"]) - int(Ovr.of(p))),
			"Better Recruiting cannot increase the same club/prospect OVR error")

	var clubs := ["A", "B"]
	var sizes := {"A": 34, "B": 34}
	var counts := {
		"A": {"RUCK": 2, "MID": 13, "DEF": 9, "FWD": 10},
		"B": {"RUCK": 2, "MID": 13, "DEF": 9, "FWD": 10},
	}
	var d := Draft.build_intake(pool.slice(0, 18), clubs, clubs, 90210, sizes, counts)
	d.start_for_user("A")
	d.scouting_mults["A"] = ClubBudget.scouting_mult(3)
	_check(is_equal_approx(d.scouting_mult_for("A"), ClubBudget.scouting_mult(3))
			and is_equal_approx(d.scouting_mult_for("B"), 1.0),
			"The funded club gets its Recruiting accuracy; rivals default to Standard")
	var rated: Array = d.board("", "", "", "overall", true)
	var ordered := true
	for i in range(1, rated.size()):
		if DraftScouting.estimated_overall(rated[i - 1], "A", d.seed, d.scouting_mult_for("A")) 				< DraftScouting.estimated_overall(rated[i], "A", d.seed, d.scouting_mult_for("A")):
			ordered = false
			break
	_check(ordered, "National Draft Best rated follows the club's scouted view, not hidden OVR")


## At a National Draft, Pick for me with nothing left the club would take (a
## fourth ruck) passes, as a rival does at that pick, so the draft never waits.
func _test_pick_for_me_passes() -> void:
	var pool: Array = Prospects.generate_class(2028, 611).slice(0, 4)
	for p in pool:
		p["role"] = "RUCK"
		p["role2"] = ""
	var clubs := ["A", "B"]
	var sizes := {"A": 40, "B": 40}
	var counts := {
		"A": {"RUCK": 3, "MID": 14, "DEF": 12, "FWD": 11},
		"B": {"RUCK": 3, "MID": 14, "DEF": 12, "FWD": 11},
	}
	var d := Draft.build_intake(pool, clubs, clubs, 90210, sizes, counts)
	d.start_for_user("A")
	_check(d.is_user_turn() and d.pick_for_me_passes(), "Only fourth rucks left: your pick, made for you, is a pass")
	var taken := d.count_for("A")
	_check(d.pick_for_me() and d.count_for("A") == taken and d.passed_clubs.has("A"),
			"Pick for me passes rather than leave the draft waiting")
	# A list too short to pass takes the best of them instead.
	sizes = {"A": 30, "B": 30}
	d = Draft.build_intake(pool, clubs, clubs, 90210, sizes, counts)
	d.start_for_user("A")
	_check(d.is_user_turn() and d.pass_block_reason() != "" and not d.pick_for_me_passes(),
			"A list too short to pass cannot pass")
	_check(d.pick_for_me() and d.count_for("A") == 1, "...so Pick for me takes a ruck rather than wait")


## ARD-M5-012: the top of a draft goes to the best long-term assets. Need
## and scarcity steer close calls; they never bury a much better player.
## ARD-M5-014: the National Draft is a scouting decision, not access to the
## hidden player dictionary. Human and AI clubs use the same deterministic
## uncertainty model; combine evidence stays short and football-readable.
func _test_combine_scouting() -> void:
	var pool: Array = Prospects.generate_class(2028, 611)
	var clubs := ["A", "B"]
	var sizes := {"A": 34, "B": 34}
	var counts := {
		"A": {"RUCK": 2, "MID": 13, "DEF": 9, "FWD": 10},
		"B": {"RUCK": 2, "MID": 13, "DEF": 9, "FWD": 10},
	}
	var d := Draft.build_intake(pool, clubs, clubs, 90210, sizes, counts)
	d.start_for_user("A")
	var p: Dictionary = pool[0]
	var scouting = load("res://scripts/sim/DraftScouting.gd")
	var first: Dictionary = scouting.projection(p, "A", d.seed)
	var again: Dictionary = scouting.projection(p, "A", d.seed)
	_check(first == again, "A club's scouting report is deterministic across reads")
	_check((Ovr.of(first) as Array).size() == 2 and int(Ovr.of(first)[0]) < int(Ovr.of(first)[1])
			and (first["potential"] as Array).size() == 2 and int(first["potential"][0]) < int(first["potential"][1]),
			"Prospect OVR and POT are scouting ranges, not exact single ratings")
	_check(int(first["potential_mid"]) >= int(first["overall_mid"]),
			"Scouted upside never falls below the current projection")

	var disagreement := false
	for q in pool.slice(0, mini(16, pool.size())):
		if scouting.projection(q, "A", d.seed) != scouting.projection(q, "B", d.seed):
			disagreement = true
			break
	_check(disagreement, "Different clubs can reasonably disagree on a prospect")

	var combine: Array = scouting.combine_lines(p, "A", d.seed)
	_check(combine.size() == 4, "The Combine stays to four useful reads")
	var clean := true
	for row in combine:
		if str(row.get("label", "")) == "" or str(row.get("grade", "")) == "":
			clean = false
	_check(clean, "Combine results carry a label and a grade")

	var rated: Array = d.board("", "", "", "overall", true)
	var ordered := true
	for i in range(1, rated.size()):
		if scouting.estimated_overall(rated[i - 1], "A", d.seed) < scouting.estimated_overall(rated[i], "A", d.seed):
			ordered = false
			break
	_check(ordered, "Best scouted sorts by the user's scouting view rather than hidden true OVR")

	var by_goals: Array = d.board("", "", "", "goals", true)
	var junior_ordered := true
	for i in range(1, by_goals.size()):
		if float(by_goals[i - 1].get("u18_gl", 0.0)) < float(by_goals[i].get("u18_gl", 0.0)):
			junior_ordered = false
			break
	_check(junior_ordered, "National Draft goal sorting uses junior production")

	var opinions_differ := false
	for q in pool.slice(0, mini(20, pool.size())):
		if absf(d._ai_score("A", q) - d._ai_score("B", q)) > 0.01:
			opinions_differ = true
			break
	_check(opinions_differ, "AI clubs also draft through club-specific scouting rather than exact prospect truth")


func _test_asset_valuation() -> void:
	# National draft: every club already has its midfield covered, and the
	# class's best prospect is a midfielder. He goes in the first few picks.
	var pool := []
	for i in range(24):
		var role: String = ["MID", "DEF", "FWD", "RUCK"][i % 4]
		pool.append(Ovr.to({"id": "pr_%d" % i, "name": "Prospect %d" % i, "club": "U18",
				"role": "MID" if i == 0 else role, "role2": "",
				"potential": 94 if i == 0 else 82,
				"gl": 0, "di": 0}, 84 if i == 0 else 71 - i / 4))
	var clubs := ["A", "B", "C", "D"]
	var sizes := {}
	var counts := {}
	for c in clubs:
		sizes[c] = 36
		counts[c] = {"RUCK": 3, "MID": 16, "DEF": 9, "FWD": 8}
	var intake := Draft.build_intake(pool, clubs, clubs, 11, sizes, counts)
	_check(intake._need_weight("A", "MID") >= Draft.INTAKE_COVERED and intake._need_weight("A", "DEF") == 1.0,
			"In the national draft a covered position is marked down a little, never to a fifth")
	var at := -1
	var n := 0
	while not intake.is_finished() and at < 0:
		var c: Dictionary = intake._best_ai_pick(intake.current_club())
		if c.is_empty() or not intake._draft_pick(intake.current_club(), c):
			intake._skip_current_pick()
			continue
		n += 1
		if str(c["id"]) == "pr_0":
			at = n
	_check(at >= 1 and at <= 2, "A 84/94 prospect goes at the top even to clubs full of midfielders (pick %d)" % at)

	# Career draft: clubs agree on the proven best, and scarcity waits.
	var real := Draft.new(GameDB.all_players_sorted() + GameDB.all_draftees_sorted(),
			GameDB.active_clubs(2027).duplicate(), 4242)
	var by_worth: Array = real.pool.duplicate()
	by_worth.sort_custom(func(a, b): return real._worth(a) > real._worth(b))
	# The consensus order is the draft's own (what a player has shown); test its
	# 1st and a player well past the full-certainty rank, not the worth order's,
	# which can differ from it (row 65 moved draft-night ratings).
	real._eval_certainty(by_worth[0])
	var at_rank := {}
	for p in real.pool:
		at_rank[int(real._consensus_rank.get(str(p["id"]), 0))] = p
	_check(at_rank.has(1) and at_rank.has(Draft.AI_EVAL_FULL_RANK + 5)
			and is_equal_approx(real._eval_certainty(at_rank[1]), Draft.AI_EVAL_TOP_SHARE)
			and is_equal_approx(real._eval_certainty(at_rank[Draft.AI_EVAL_FULL_RANK + 5]), 1.0),
			"Scouting disagreement shrinks for the consensus best, in full further down")
	# Rucks in the League redraft count half from the first pick (director,
	# 2026-12-04: "Build both fixes"; the best ruck under 30 went at pick 40).
	_check(is_zero_approx(real._vorp_weight())
			and is_equal_approx(real._vorp_weight("", "RUCK"), Draft.AI_VORP_WEIGHT * Draft.AI_VORP_RUCK_FLOOR),
			"At the first pick scarcity counts for nothing, and a ruck's for half")
	# One ruck plays at a time: a ruck's edge counts in full from round two.
	real.pick_index = real.clubs.size() * Draft.AI_VORP_FULL_ROUNDS_RUCK
	_check(is_equal_approx(real._vorp_weight("", "RUCK"), Draft.AI_VORP_WEIGHT)
			and real._vorp_weight("", "MID") < Draft.AI_VORP_WEIGHT,
			"From round two a ruck's scarcity counts in full, other positions' still ramping")
	real.pick_index = real.clubs.size() * Draft.AI_VORP_FULL_ROUNDS
	_check(is_equal_approx(real._vorp_weight(), Draft.AI_VORP_WEIGHT), "From the third round it counts in full")
	# "Credible" is the consensus top eight, or anyone within 2.88 worth points
	# of the eighth (4 before the 12 Dec rescale; worth is in OVR points).
	# Worth ranks 7 to 12 sit within about 1.1 points, so a hard
	# top-eight cut moved with every POT edit: over 400 seeds the hard cut was
	# 83.5% before the director's potentials (11 of 12 passed by luck) and
	# 72.5% after (Duursma 78/96, Langford, Wanganeen-Milera now go first
	# sometimes, as the AI values POT). Within 4 points it is 95.5%
	# (tools/audit/firstpick_impl.gd, run 38555585565). The bar stays 11 of 12.
	var cut_worth: float = real._worth(by_worth[7]) - 2.88
	var top := {}
	for i in range(by_worth.size()):
		if i < 8 or real._worth(by_worth[i]) >= cut_worth:
			top[str(by_worth[i]["id"])] = true
	var credible := 0
	for s in range(12):
		var d := Draft.new(real.pool, GameDB.active_clubs(2027).duplicate(), 9001 + s * 31)
		var first: Dictionary = d._best_ai_pick(d.current_club())
		if top.has(str(first["id"])):
			credible += 1
	_check(BalanceGate.held(credible >= 11, "draft: first career pick credible in 11 of 12"), "The first pick of a career draft is one of the consensus top eight or within 4 points of it (%d of 12)" % credible)


## A prospect's skills are each read with an error of their own (docs/RATING_REBUILD.md
## §4, give or take 6 on each), and still make the OVR the scouts read: so the
## scouts can have a kid's best skill wrong, and no range, rank or pick moves.
func _test_scouts_misjudge_each_skill() -> void:
	var cls: Array = Prospects.generate_class(2029, 4242)
	var before := cls.map(func(p): return (p["attr"] as Dictionary).duplicate())
	var adds_up := true
	var uneven := 0
	var errors := {"rough": [], "sharp": [], "top": [], "late": []}
	var best_right := 0
	var reads := 0
	for p in cls:
		for club in ["COL", "FRE"]:
			var view := DraftScouting.projection(p, club, 77)
			var seen := DraftScouting.seen_copy(p, club, 77)
			reads += 1
			adds_up = adds_up and int(Ovr.of(seen)) == int(view["overall_mid"]) and int(seen["potential"]) == int(view["potential_mid"])
			var misses := {}
			for k in Rating.WEIGHTS[Rating.apos_of(p)]:
				misses[int(seen["attr"][k]) - int(round(float(p["attr"][k])))] = true
				var band := "top" if int(p.get("draft_rank", 99)) <= 10 else "late"
				errors[band].append(float(seen["attr"][k]) - float(p["attr"][k]))
			uneven += int(misses.size() > 3)
			best_right += int(PlayerProfile.top_attributes(seen)[0]["key"] == PlayerProfile.top_attributes(p)[0]["key"])
			for level in [["rough", ClubBudget.scouting_mult(0)], ["sharp", ClubBudget.scouting_mult(3)]]:
				var read := DraftScouting.read_skills(p, club, 77, level[1])
				for k in Rating.WEIGHTS[Rating.apos_of(p)]:
					errors[level[0]].append(float(read[k]) - float(p["attr"][k]))
	var spread := func(list: Array) -> float:
		return sqrt(list.reduce(func(t, e): return t + e * e, 0.0) / list.size())
	var mean := func(list: Array) -> float:
		return list.reduce(func(t, e): return t + e, 0.0) / list.size()
	_check(adds_up, "The skills the scouts see make the OVR they read, for every prospect")
	_check(uneven == reads, "Each skill misses by its own error, not all by one (%d of %d)" % [uneven, reads])
	_check(float(spread.call(errors["late"])) > 4.5 and float(spread.call(errors["late"])) < 6.5,
			"A late prospect's skills are read give or take 6 (%.1f)" % spread.call(errors["late"]))
	_check(float(spread.call(errors["top"])) < float(spread.call(errors["late"])), "The top of the class is read more closely")
	_check(float(spread.call(errors["sharp"])) < 0.7 * float(spread.call(errors["rough"])), "Recruiting money sharpens every skill's read")
	_check(absf(float(mean.call(errors["late"]))) < 1.0, "No class is over- or underrated on the whole (%.2f)" % mean.call(errors["late"]))
	_check(best_right > reads / 3 and best_right < reads * 9 / 10,
			"Scouts usually, not always, name his best skill (%d of %d)" % [best_right, reads])
	_check(DraftScouting.read_skills(cls[0], "COL", 77) == DraftScouting.read_skills(cls[0], "COL", 77)
			and DraftScouting.read_skills(cls[0], "COL", 77) != DraftScouting.read_skills(cls[0], "FRE", 77),
			"A club's read never changes while you look at it, and clubs disagree")
	_check(cls.map(func(p): return p["attr"]) == before, "Nothing true about a prospect changes")


## The League Draft board is your recruiters' read, not the consensus: a
## player you have not drafted shows a range around your estimate, the board
## sorts by that estimate, the league's proven best are read almost exactly,
## and a player is known exactly once he is yours. AI drafting is unchanged.
func _test_scouted_league_board() -> void:
	var draft := Draft.new(GameDB.all_players_sorted(), GameDB.active_clubs(2026).duplicate(), 777)
	var mine := str(draft.draft_order[8])
	draft.start_for_user(mine)
	var board: Array = draft.board("", "", "", "overall", true)
	var scouted := 0
	var off := 0
	var top_wide := 0
	var mids := []
	for i in range(board.size()):
		var p: Dictionary = board[i]
		var v := draft.user_view(p)
		if bool(v["scouted"]):
			scouted += 1
		if int(v["overall_mid"]) != int(Ovr.of(p)):
			off += 1
		# The league's ten best by consensus: since OVR is read from the
		# attributes (RATING_REBUILD) the top hundred sit within about ten
		# points, so a deep player's miss can lift him into the board's top ten.
		if int(draft._consensus_rank.get(str(p["id"]), 999)) <= 10 and int(Ovr.of(v)[1]) - int(Ovr.of(v)[0]) > 2:
			top_wide += 1
		mids.append(int(v["overall_mid"]))
	var sorted_ok := true
	for i in range(1, mids.size()):
		if mids[i] > mids[i - 1]:
			sorted_ok = false
	_check(scouted == board.size(), "Every undrafted League Draft player is a scouted read (%d/%d)" % [scouted, board.size()])
	_check(off > board.size() / 4, "Your read differs from the consensus for many players (%d)" % off)
	_check(sorted_ok, "The board sorts by your recruiters' estimate")
	_check(top_wide == 0, "The league's proven best are read within a couple of points")
	var pick: Dictionary = {}
	for p in board:
		if draft.can_pick_player(p):
			pick = p
			break
	# L1 (row T1.R26, director 2026-11-10): his ratings follow the read; his
	# salary never does ("salary shouldn't be obscure, it should be clearly
	# displayed"), and it is the same for every club.
	var price_ok := true
	var copy_ok := true
	for p in board.slice(0, 60):
		var v := draft.user_view(p)
		price_ok = price_ok and draft.price(p) == Draft.cost_of(p) and draft.price_for("CAR", p) == Draft.cost_of(p)
		var seen := draft.scouted_copy(p)
		# The miss in the points of his weighted sum (the stretch's inverse, his
		# own position's: a key forward's slope is flatter, as Draft.scouted_copy has it).
		var apos := Rating.apos_of(p)
		var shift := Rating.unstretch(float(int(v["overall_mid"])), apos) - Rating.unstretch(float(int(Ovr.of(p))), apos)
		for k in (p["attr"] as Dictionary).keys():
			var want := clampf(float(p["attr"][k]) + shift, 1.0, 99.0)
			copy_ok = copy_ok and absf(float(seen["attr"][k]) - want) <= 0.5
		# His OVR is read from the moved attributes: the read to within the
		# point a whole-number shift allows, unless one his position weighs
		# stopped at 1 or 99.
		var stopped := false
		for k in Rating.WEIGHTS[Rating.apos_of(p)]:
			var moved := float(p["attr"].get(k, 50)) + shift
			stopped = stopped or moved > 99.0 or moved < 1.0
		copy_ok = copy_ok and (stopped or absi(int(Ovr.of(seen)) - int(v["overall_mid"])) <= 1)
	_check(price_ok, "His price is his real salary, the same for every club, whatever the read")
	# ...and at every scouting level: the redraft's salaries are never blurred.
	var levels_ok := true
	var keep := draft.scouting_mults.duplicate()
	for lvl in range(4):
		draft.scouting_mults[draft.user_club] = ClubBudget.scouting_mult(lvl)
		for p in board.slice(0, 60):
			levels_ok = levels_ok and draft.price(p) == Draft.cost_of(p)
	draft.scouting_mults = keep
	_check(levels_ok, "A redraft salary is the same at every scouting level")
	_check(copy_ok, "His ratings as you see them miss by exactly what his OVR read misses by")
	var spent_before := draft.spent_for(draft.user_club)
	var shown := draft.price(pick) if not pick.is_empty() else 0
	_check(not pick.is_empty() and draft.pick(pick), "(setup) you draft a player")
	if not pick.is_empty():
		_check(draft.spent_for(draft.user_club) - spent_before == shown,
				"You are charged the price you were shown (%d)" % shown)
		var v := draft.user_view(pick)
		_check(not bool(v["scouted"]) and int(v["overall_mid"]) == int(Ovr.of(pick)),
				"Once drafted he is known exactly")
	var same := Draft.new(GameDB.all_players_sorted(), GameDB.active_clubs(2026).duplicate(), 777)
	same.start_for_user(mine)
	_check(same.pick_history.map(func(e): return e["player_id"]) == draft.pick_history.slice(0, same.pick_history.size()).map(func(e): return e["player_id"]),
			"Rival picks are unchanged by your recruiters' read")


## Can a finished draft end refused? Played every way a coach can (cheapest,
## dearest, no rucks until forced, rucks first) it never does: each pick is
## checked against the cap and the two-ruck rule. Only an older save can hold
## a refused list, and then Release is the way out. A career draft costs
## seconds, so the two older-save fixtures are copies of the cheapest-first
## draft, not drafts of their own.
func _test_finished_list_reachability() -> void:
	var cheapest: Draft = null
	for strat in ["cheapest", "dearest", "noruck"]:
		# Cheapest-first is the shared draft (_cheapest_first_draft); the
		# others are drafted here the same way.
		var d: Draft = _cheapest_first_draft()["done"] if strat == "cheapest" else _career_draft(61)
		if strat != "cheapest":
			d.start_for_user(str(d.draft_order[3]))
		var guard := 0
		while not d.is_finished() and guard < 200:
			guard += 1
			var best := _strategy_pick(d, strat)
			if best.is_empty() or not d.pick(best):
				break
		_check(d.is_finished() and d.is_valid() and not d.finished_list_refused() and not d.can_release(),
				"%s-first ends a valid draft: %d/%d, %s of %s, %d rucks" % [strat, d.count(), d.target_size,
				Contracts.money(d.spent()), Contracts.money(d.budget), d.count_covering("RUCK")])
		if strat == "cheapest":
			cheapest = d

	# An older save: finished over the cap. Release reopens the draft, never breaching it.
	var o := _copy_draft(cheapest)
	var mine := str(o.draft_order[3])
	_check(o.is_finished() and o.pick_history == cheapest.pick_history and o.user_club == mine,
			"The copy is the finished cheapest-first draft")
	_check(o.is_valid() and not o.can_release(), "A valid finished list offers no Release")
	var seq := o.pick_sequence.size()
	o.club_spend[mine] = o.budget + 5000
	_check(not o.is_valid() and o.finished_list_refused() and o.can_release(),
			"Over the cap and finished: refused, and Release is offered")
	var dear: Dictionary = o.list()[0]
	for p in o.list():
		if Draft.cost_of(p) > Draft.cost_of(dear):
			dear = p
	_check(o.release_for_room(str(dear["id"])) and o.pick_sequence.size() == seq + 1 and not o.is_finished()
			and o.is_user_turn() and not o.picked.has(str(dear["id"])),
			"Releasing reopens the draft with one extra pick; he is back in the pool")
	var cheap := _cheapest_legal(o)
	_check(o.spent() <= o.budget and ((not cheap.is_empty() and o.pick(cheap) and o.spent() <= o.budget) or o.can_release()),
			"The replacement is checked against the cap like any pick, or Release is still offered")

	# An older save: finished with no ruck. Release, and the place left must go to a ruck.
	var r := _copy_draft(cheapest)
	var mr := str(r.draft_order[3])
	_check(r.is_finished() and r.is_valid(), "A second copy of the finished draft, untouched by the first")
	var lst: Array = r.club_lists[mr]
	var kept := 0
	var swapped := false
	for i in range(lst.size()):
		if Ratings.plays_role(lst[i], "RUCK"):
			kept += 1
			if kept >= 1:
				var fake: Dictionary = (lst[i] as Dictionary).duplicate()
				fake["id"] = "legacy_fill"
				fake["role"] = "DEF"
				fake["role2"] = ""
				# A defender by his AFL position too: a position's own lines count
				# (Rating.natural_lines), so a "Ruck" left on him would still ruck.
				fake["apos"] = "Gen. Defender"
				lst[i] = fake
				swapped = true
	_check(swapped and not r.is_valid() and r.count_covering("RUCK") == 0 and r.finished_list_refused()
			and r.invalid_reason() == "We have no ruck. Every list needs one.",
			"Finished with no ruck: refused (%s)" % r.invalid_reason())
	var any_id := ""
	for p in r.list():
		if str(p["id"]) != "legacy_fill" and not Ratings.plays_role(p, "RUCK"):
			any_id = str(p["id"])
			break
	_check(r.release_for_room(any_id) and r._forced_role(mr) == "RUCK",
			"Release reopens it and the place left must go to a ruck")


## A fake player already on a club's list, for the P-18 fixtures.
func _held(id: String, role: String, ovr := 71) -> Dictionary:
	return Ovr.to({"id": id, "name": id, "last": id, "club": "ORIGINAL", "role": role,
		"age": 25.0}, ovr)


## P-18: a rival that passes on, or takes, a prospect you opened says why, and
## the reason is the branch its pick took.
func _test_rival_says_why() -> void:
	var AR = load("res://scripts/sim/AiReasons.gd")
	var name_of := func(q: Dictionary) -> String: return str(q.get("name", ""))
	# The ruck rule: with one place left and no ruck, Carlton must take a
	# ruck, so it passes on the best defender in the draft.
	var d := Draft.new(_pool(), ["CAR", "GEE"], 123)
	d.wanted()["player_0"] = true
	for i in range(d.target_size - 1):
		(d.club_lists["CAR"] as Array).append(_held("held_%d" % i, ["DEF", "MID", "FWD"][i % 3]))
	var why := {}
	var got := d._best_ai_pick("CAR", why)
	_check(str(got.get("role", "")) == "RUCK" and str(why.get("player_0", "")) == "draft_must_ruck",
			"One place left and no ruck: Carlton takes a ruck and its reason is the ruck rule (%s)" % str(why))
	var e := {"pick": 9, "club": "CAR", "player_id": "player_0", "other_id": str(got.get("id", "")), "code": "draft_must_ruck", "gap": ""}
	_check(d.wanted_line(e, name_of) == "Carlton passed on Player 0: they had to take a ruck, and every list needs one.",
			"The ruck sentence names the club and the player: " + d.wanted_line(e, name_of))
	# His price: a prospect the club can't afford is passed on for the cap.
	d = Draft.new(_pool(), ["CAR", "GEE"], 123)
	# His price is read from his OVR: the cap is cut to just under it.
	for q in d.pool:
		if str(q["id"]) == "player_0":
			d.budget = Draft.cost_of(q) - 1
	d.wanted()["player_0"] = true
	why = {}
	d._best_ai_pick("CAR", why)
	_check(str(why.get("player_0", "")) == "draft_cap", "A prospect the club can't afford is passed on for the cap (%s)" % str(why))
	# Six defenders already: Carlton is stocked and goes elsewhere.
	d = Draft.new(_pool(), ["CAR", "GEE"], 123)
	d.wanted()["player_0"] = true
	for i in range(6):
		(d.club_lists["CAR"] as Array).append(_held("def_%d" % i, "DEF"))
	why = {}
	got = d._best_ai_pick("CAR", why)
	_check(str(got.get("id", "")) != "player_0" and str(why.get("player_0", "")) == "draft_stocked",
			"Six defenders on the list: the best defender is passed on as stocked (%s)" % str(why))
	e = {"pick": 3, "club": "CAR", "player_id": "player_0", "other_id": str(got.get("id", "")), "code": "draft_stocked", "gap": ""}
	_check(d.wanted_line(e, name_of).begins_with("Carlton passed on Player 0: they are well stocked with defenders and went for Player "),
			"The stocked sentence says the position in words: " + d.wanted_line(e, name_of))
	# Three rucks already: a fourth is no use.
	d = Draft.new(_pool(), ["CAR", "GEE"], 123)
	d.wanted()["player_2"] = true
	for i in range(3):
		(d.club_lists["CAR"] as Array).append(_held("ruck_%d" % i, "RUCK"))
	why = {}
	d._best_ai_pick("CAR", why)
	_check(str(why.get("player_2", "")) == "draft_ruck_full", "Three rucks on the list: the best ruck is passed on (%s)" % str(why))
	# A first-choice ruck already: a second star ruck would sit behind him.
	d = Draft.new(_pool(), ["CAR", "GEE"], 123)
	d.wanted()["player_2"] = true
	(d.club_lists["CAR"] as Array).append(_held("ruck_star", "RUCK", Draft.RUCK_FIRST_CHOICE + 2))
	why = {}
	d._best_ai_pick("CAR", why)
	_check(str(why.get("player_2", "")) == "draft_first_ruck", "A first-choice ruck on the list: a star ruck is passed on (%s)" % str(why))
	# The pick itself, and every reason on a whole draft where you opened everyone.
	d = Draft.new(_pool(), ["CAR", "GEE"], 123)
	for q in d.pool:
		d.wanted()[str(q["id"])] = true
	why = {}
	got = d._best_ai_pick("CAR", why)
	_check(str(why.get(str(got.get("id", "")), "")).begins_with("draft_took"), "The prospect taken carries a reason too (%s)" % str(why.get(str(got.get("id", "")), "")))
	_check(why.size() == d.pool.size(), "Every prospect on the board gets a reason (%d of %d)" % [why.size(), d.pool.size()])
	d = Draft.new(_pool(), ["CAR", "GEE"], 789)
	for q in d.pool:
		d.wanted()[str(q["id"])] = true
	var me := str(d.draft_order[1])
	d.start_for_user(me)
	var guard := 0
	while not d.is_finished() and guard < 40:
		guard += 1
		if d.is_user_turn():
			d.pick(d.board("", "", "", "overall", true)[0])
		d.auto_until_user_turn()
	var all_known := not d.wanted_news().is_empty()
	var bad := ""
	for n in d.wanted_news():
		var line := d.wanted_line(n, name_of)
		if not bool(AR.has(str(n["code"]))) or line == "" or line.contains("{"):
			all_known = false
			bad = str(n)
	_check(all_known, "Every rival pick in a whole draft gives a known reason for each prospect you opened (%d lines) %s" % [d.wanted_news().size(), bad])
	var first: Dictionary = d.wanted_news()[0] if not d.wanted_news().is_empty() else {}
	_check(not first.is_empty() and str(first["gap"]) == "one pick before ours",
			"The first rival pick came one pick before ours, and says so (%s)" % str(first.get("gap", "")))
	_check(Draft.gap_words(2) == "two picks before ours" and Draft.gap_words(12) == "12 picks before ours",
			"Picks before ours in words")
	# Opened no one: no reasons at all.
	d = Draft.new(_pool(), ["CAR", "GEE"], 789)
	d.start_for_user(str(d.draft_order[1]))
	_check(d.wanted_news().is_empty(), "A coach who opened no one hears no reasons")


## P-18: the reasons are read, never decided. The same seeded draft makes the
## same picks with every prospect opened, with none, and with reasons off; and
## what you opened is never written to a save.
func _test_draft_reasons_change_nothing() -> void:
	var runs := []
	var news := []
	var saved := {}
	for mode in ["all", "none", "off"]:
		AiReasons.enabled = mode != "off"
		var d := Draft.new(_pool(), ["CAR", "GEE"], 789)
		if mode != "none":
			for q in d.pool:
				d.wanted()[str(q["id"])] = true
		d.start_for_user(str(d.draft_order[1]))
		var guard := 0
		while not d.is_finished() and guard < 40:
			guard += 1
			if d.is_user_turn():
				d.pick(d.board("", "", "", "overall", true)[0])
			d.auto_until_user_turn()
		var lists := {}
		for code in d.club_lists:
			lists[code] = (d.club_lists[code] as Array).map(func(q): return str(q["id"]))
		runs.append(JSON.stringify(d.pick_history) + JSON.stringify(lists))
		news.append(d.wanted_news().size())
		if mode == "all":
			saved = CareerSave.object_vars(d)
	AiReasons.enabled = true
	_check(runs[0] == runs[1] and runs[1] == runs[2],
			"The same seeded draft picks the same players with every prospect opened, none, and reasons off")
	_check(int(news[0]) > 0 and int(news[1]) == 0 and int(news[2]) == 0,
			"Reasons come only for prospects you opened, and none with reasons off (%s)" % str(news))
	var leaked := saved.keys().filter(func(k): return str(k).contains("wanted") or str(k) == "_session")
	_check(not saved.is_empty() and leaked.is_empty(),
			"What you opened on the board is not written to a save (%s)" % str(leaked))


## P-18 on the real data: the full league draft (18 clubs, every prospect
## opened, you picking) and the real intake draft make JSON-equal picks with
## reasons on and off, and while the board shows the coach a range, no reason
## rests on a rating (the first-choice ruck rule turns on OVR).
func _test_real_drafts_reasons_change_nothing() -> void:
	for kind in ["league", "intake"]:
		var runs := []
		var codes := {}
		for on in [true, false]:
			AiReasons.enabled = on
			var d: Draft = _real_draft(kind)
			if on:
				for q in d.pool:
					d.wanted()[str(q["id"])] = true
			d.start_for_user("FRE")
			var guard := 0
			while not d.is_finished() and guard < 2000:
				guard += 1
				if d.is_user_turn():
					var rows: Array = d.board("", "", "", "overall", true)
					if rows.is_empty() or not d.pick(rows[0]):
						break
				d.auto_until_user_turn()
			runs.append(JSON.stringify(d.pick_history))
			if on:
				for n in d.wanted_news():
					codes[str(n["code"])] = int(codes.get(str(n["code"]), 0)) + 1
		AiReasons.enabled = true
		_check(runs[0] == runs[1] and runs[0].length() > 100,
				"The real %s draft picks the same players with reasons on and off (%s)" % [kind, str(codes)])
		_check(not codes.has("draft_first_ruck") and codes.size() >= 3,
				"In the real %s draft no reason rests on a rating the board shows as a range" % kind)


func _real_draft(kind: String) -> Draft:
	var clubs: Array = GameDB.active_clubs(2026).duplicate()
	if kind == "league":
		return Draft.new(GameDB.all_players_sorted(), clubs, 4242)
	var sizes := {}
	var counts := {}
	var pairs := {}
	for code in clubs:
		var arr: Array = GameDB.club_list(code)
		sizes[code] = arr.size()
		var c := {"RUCK": 0, "MID": 0, "DEF": 0, "FWD": 0}
		var pr: Array = []
		for q in arr:
			if c.has(str(q["role"])):
				c[str(q["role"])] = int(c[str(q["role"])]) + 1
			pr.append([str(q["role"]), str(q.get("role2", ""))])
		counts[code] = c
		pairs[code] = pr
	var pool: Array = GameDB.draftees.map(func(q): return (q as Dictionary).duplicate(true))
	return Draft.build_intake(pool, clubs, clubs.duplicate(), 4242, sizes, counts, pairs)


## Row 37 (director 2026-11-03): the National Draft AI ramps scarcity in over
## two rounds, caps it at 5, and a covered position keeps 97% of a prospect's
## worth, for every club, the user's included. The League Draft keeps its cap.
func _ai_test_pool() -> Array:
	var pool := []
	for i in range(24):
		pool.append(Ovr.to({"id": "bf_%d" % i, "name": "P %d" % i, "club": "U18",
				"role": ["MID", "DEF", "FWD", "RUCK"][i % 4], "role2": "",
				"potential": roundi(78.0 + 0.72 * ((i * 11) % 25 - 5)), "gl": 0, "di": 0},
				roundi(78.0 + 0.72 * ((i * 7) % 20 - 20))))
	return pool


func _ai_test_intake() -> Draft:
	var clubs := ["A", "B", "C", "D"]
	var sizes := {}
	var counts := {}
	for c in clubs:
		sizes[c] = 36
		counts[c] = {"RUCK": 3, "MID": 16, "DEF": 9, "FWD": 8}
	return Draft.build_intake(_ai_test_pool(), clubs, clubs, 11, sizes, counts)


func _test_ai_draft_logic() -> void:
	var d := _ai_test_intake()
	_check(is_equal_approx(d._need_weight("A", "MID"), Draft.AI_INTAKE_COVERED)
			and d._need_weight("A", "DEF") == 1.0, "A covered position keeps 97%, an open one 100%")
	_check(is_zero_approx(d._vorp_weight("A")) and is_equal_approx(d._vorp_cap("A"), Draft.AI_INTAKE_VORP_CAP),
			"Scarcity counts for nothing at the first pick and at most 5 points")
	d.pick_index = 4 * Draft.AI_VORP_FULL_ROUNDS
	_check(is_equal_approx(d._vorp_weight("A"), Draft.AI_VORP_WEIGHT), "Scarcity counts in full from the third round")
	d.user_club = "B"
	_check(is_equal_approx(d._need_weight("B", "MID"), Draft.AI_INTAKE_COVERED)
			and is_equal_approx(d._vorp_cap("B"), Draft.AI_INTAKE_VORP_CAP), "The user's club scores like a rival")
	var lg := Draft.new(_ai_test_pool(), ["A", "B", "C", "D"], 11)
	_check(is_equal_approx(lg._vorp_cap("A"), Draft.AI_VORP_CAP), "The League Draft keeps its cap")


## Pick for me takes exactly what a rival in the same slot would take.
func _test_pick_for_me_matches_rival() -> void:
	var as_rival := _ai_test_intake()
	var rival_ids := []
	for i in range(8):
		var c := as_rival.current_club()
		var p := as_rival._best_ai_pick(c)
		rival_ids.append(str(p.get("id", "")))
		as_rival._draft_pick(c, p)
	var as_user := _ai_test_intake()
	as_user.start_for_user("A")
	var user_ids := []
	for i in range(8):
		as_user.auto_until_user_turn()
		if as_user.is_finished():
			break
		if as_user.current_club() == "A":
			var before := as_user.pick_index
			var p := as_user._best_ai_pick("A")
			user_ids.append([before, str(p.get("id", ""))])
			as_user.pick_for_me()
	var ok := not user_ids.is_empty()
	for e in user_ids:
		if int(e[0]) < rival_ids.size() and str(e[1]) != rival_ids[int(e[0])]:
			ok = false
	_check(ok, "Pick for me picks what a rival in the same slot picks (%s vs %s)" % [user_ids, rival_ids])


## The draft hang on a phone (2026-11-23): a rival weighs each position once a
## pick (need, replacement, the edge's weight) and each player's worth, its
## opinion and his price once a draft or a run of picks, not once a player.
## Its pick is still the best player on the whole pool by _ai_score read the
## slow way, pick after pick, through a League Draft's opening rounds; and
## nothing it keeps is written to a save.
func _test_rival_pick_reads_whole_pool() -> void:
	var d := Draft.new(GameDB.all_players_sorted(), GameDB.active_clubs(2026).duplicate(), 2468)
	var same := 0
	var picks := 0
	while picks < 90 and not d.is_finished():
		var code := d.current_club()
		var usable := d.usable_cap_for(code)
		var forced := d._forced_role(code)
		var want := {}
		var want_score := -INF
		for p in d.pool:
			if d.picked.has(str(p["id"])) or d.price_for(code, p) > usable:
				continue
			if forced != "" and not Ratings.plays_role(p, forced):
				continue
			var s := d._ai_score(code, p)
			if s > want_score:
				want_score = s
				want = p
		var got := d._best_ai_pick(code)
		if not want.is_empty() and str(got.get("id", "")) == str(want["id"]):
			same += 1
		if got.is_empty() or not d._draft_pick(code, got):
			break
		picks += 1
	_check(picks == 90 and same == picks,
			"A rival's pick is the best on the whole pool, read the slow way, %d of %d picks" % [same, picks])
	var saved := CareerSave.object_vars(d)
	var kept := saved.keys().filter(func(k): return str(k) in ["_terms", "_terms_on", "_terms_code",
			"_rival_views", "_run_memo", "_run_memo_on", "_worths"])
	_check(kept.is_empty(), "What the rival AI keeps between picks is not written to a save (%s)" % str(kept))


## The rival picks after yours made a slice at a time (rivals_step, the draft
## screen's few milliseconds a frame) are the same picks, in the same order, as
## made all at once: a League Draft from the real pool and a National Draft
## class, with the slices cut mid-pick (100 microseconds) and your picks made
## the same way in both.
func _test_rivals_step_same_picks() -> void:
	var clubs: Array = GameDB.active_clubs(2026).duplicate()
	for kind in ["league", "intake"]:
		var runs := []
		for sliced in [false, true]:
			var d: Draft
			if kind == "league":
				d = Draft.new(GameDB.all_players_sorted(), clubs.duplicate(), 4321)
			else:
				var sizes := {}
				var counts := {}
				for c in clubs:
					sizes[c] = 40
					counts[c] = {"RUCK": 2, "MID": 14, "DEF": 12, "FWD": 12}
				d = Draft.build_intake(GameDB.all_draftees_sorted(), clubs.duplicate(), clubs.duplicate(), 4321,
						sizes, counts)
			Draft.hold_rivals = sliced
			d.start_for_user(str(clubs[5]))
			Draft.hold_rivals = false
			var guard := 0
			var slices := 0
			while not d.is_finished() and guard < 2000:
				guard += 1
				if d.rivals_due():
					if sliced:
						while not d.rivals_step(100):
							slices += 1
					else:
						d.auto_until_user_turn()
					continue
				# Stop on the user's turn, once both runs have landed the same rival picks.
				if d.pick_history.size() > 150 and kind == "league":
					break
				var board: Array = d.board("", "", "", "overall", true).filter(func(q): return d.can_pick_player(q))
				Draft.hold_rivals = sliced
				var ok: bool = d.pick(board[0]) if not board.is_empty() else d.user_pass()
				Draft.hold_rivals = false
				if not ok:
					break
			runs.append(JSON.stringify(d.pick_history))
			if sliced:
				_check(slices > 10, "%s: the sliced run stopped part way through picks (%d slices)" % [kind, slices])
		_check(runs[0] == runs[1] and runs[0].length() > 100,
				"%s Draft: rival picks made a slice at a time are the picks made at once" % kind)


# ---------------------------------------------------------------------------
# Father-son and academy bids (row 214 part C; director 2026-12-06: "Real
# draft points", "Real 2026 rules", "When their scouts rate him").
# ---------------------------------------------------------------------------
## A four-club National Draft with one clear best prospect, tied to D as a
## father-son. Order A, B, C, D in round one.
func _bid_draft() -> Draft:
	var d := _ai_test_intake()
	var son := Ovr.to({"id": "fs_son", "name": "Sam Son", "club": "U18", "role": "MID", "role2": "",
			"potential": 99, "gl": 0, "di": 0}, 89)
	son["projected"] = true
	d.pool.append(son)
	d.bid_ties = {"fs_son": {"club": "D", "kind": "FS"}}
	for c in ["A", "B", "C", "D"]:
		d.ladder_pos[c] = 6   # fifth to tenth: the bid's own points
	return d


func _son(d: Draft) -> Dictionary:
	return d._pool_player("fs_son")


## The order's four arrays stay the same length after any bid.
func _order_whole(d: Draft) -> bool:
	var n := d.pick_sequence.size()
	for k in range(1, d.pick_rounds.size()):
		if int(d.pick_rounds[k]) < int(d.pick_rounds[k - 1]):
			return false   # a pick moved back takes the round it lands in
	return d.pick_rounds.size() == n and d.pick_origin.size() == n and d.pick_matched.size() == n


## The AFL's points table and the 2026 rules for paying a bid.
func _test_draft_points() -> void:
	_check(DraftPoints.points(1) == 3000 and DraftPoints.points(54) == 14 and DraftPoints.points(55) == 0,
			"Pick 1 is 3,000 points, pick 54 is 14, later picks nothing")
	_check(DraftPoints.price(8, 1) == 1732 and DraftPoints.price(8, 3) == 1587 and DraftPoints.price(8, 6) == 1443
			and DraftPoints.price(8, 12) == 1299, "A first-round bid: top two +20%, third and fourth +10%, 11th on 10% less")
	_check(DraftPoints.price(20, 1) == 757 and DraftPoints.price(20, 12) == 681,
			"After the first round only the 10% discount applies")
	var short := DraftPoints.plan(1443, 8, [15, 33])
	_check(short["pays"] == [15, 33] and int(short["short"]) == 88 and bool(short["ok"]),
			"Picks 15 and 33 (1,355) pay a 1,443 bid 88 short, which is allowed")
	var change := DraftPoints.plan(1443, 8, [9, 40])
	_check(change["pays"] == [9, 40] and int(change["change"]) == 150 and int(change["short"]) == 0,
			"Picks 9 and 40 pay a 1,443 bid with 150 points left on pick 40")
	var two := DraftPoints.plan(3000, 1, [20, 40, 50])
	_check((two["pays"] as Array).size() == 2 and not bool(two["ok"]),
			"A bid at picks 1-36 takes at most two picks, and more than 412 short cannot match")
	var late := DraftPoints.plan(500, 40, [41, 42, 43, 44])
	_check(late["pays"] == [41, 42, 43] and int(late["change"]) == 106,
			"After pick 36 as many picks as it takes pay the bid")
	_check(DraftPoints.pick_for_points(150) == 45 and DraftPoints.pick_for_points(5) == 55,
			"150 points left sits at pick 45; below pick 54's 14 is past the table")


## A rival calls D's son: D's scouts rate him worth the pick, so D matches and
## takes him there, paying with its next two picks; A picks again at pick 2.
func _test_bid_matched_by_rival() -> void:
	var d := _bid_draft()
	var later: Array = d._later_picks("D", 0).map(func(k): return int(k) + 1)
	var d_picks := d.pick_sequence.count("D")
	var size := d.pick_sequence.size()
	var spot := d.change_pick_spot(d.match_plan("D", _son(d), 0), 0)
	_check(d._draft_pick("A", _son(d)), "A's call on the son is a bid")
	_check(spot > 0 and d.pick_sequence[spot - 1] == "D" and d.pick_matched[spot - 1].is_empty(),
			"The pick keeping the change is where the bid sheet says: pick %d" % spot)
	_check(d.drafted_by("fs_son") == "D" and bool(d.pick_details("fs_son").get("matched", false))
			and str(d.pick_details("fs_son").get("bid_by", "")) == "A", "D matched A's bid and took him")
	_check(int(d.pick_details("fs_son").get("pick", 0)) == 1, "He went at the bid's pick, 1")
	_check(d.current_club() == "A" and d.pick_index == 1, "A is still on the clock, now at pick 2")
	var b: Dictionary = d.bids[0]
	_check(str(b["why"]) == "matched" and int(b["price"]) == 3000 and b["pays"] == later.slice(0, 2),
			"The bid cost 3,000 points, paid with D's next two picks %s" % str(later.slice(0, 2)))
	var got := DraftPoints.points(int(later[0])) + DraftPoints.points(int(later[1]))
	_check(int(b["change"]) == got - 3000 and int(b["short"]) == 0 and d.bid_deficit.is_empty(),
			"The points left over stay on the last pick paid; nothing is owed")
	_check(d.pick_sequence.count("D") == d_picks and _order_whole(d),
			"D gained the son's pick, gave one pick and kept one with its change: the order stays whole")
	# Every club here counts as bottom five: A (the bidder), B and C, each pushed
	# back a pick in round one, get a pick at the start of round two.
	_check(d.bid_comp_given.keys() == ["A", "B", "C"] and d.pick_sequence.size() == size + 3,
			"The round-one clubs pushed back get their extra pick (%s)" % str(d.bid_comp_given.keys()))
	_check(not d.bid_ties.has("fs_son"), "A bid is settled once")
	var line := d.bid_line(b, func(p): return str(p.get("name", "")))
	_check(line.contains("bid pick 1 on Sam Son") and line.contains("matched with picks"),
			"The news line says the bid and how it was paid: %s" % line)


## D's next picks fall 65 points short of the bid: D still matches, and the
## 65 come off its first pick next year, which slides back to its points.
func _test_bid_short_and_carried() -> void:
	var d := _bid_draft()
	d.pick_sequence[3] = "B"   # D's pick 4 traded away
	d.ladder_pos["D"] = 12     # 11th or lower: 10% off, 2,700 points
	var later: Array = d._later_picks("D", 0).map(func(k): return int(k) + 1)
	var owed := 2700 - DraftPoints.points(int(later[0])) - DraftPoints.points(int(later[1]))
	_check(owed > 0 and owed <= DraftPoints.MAX_DEFICIT, "Set-up: D's next two picks fall %d short" % owed)
	_check(d._draft_pick("A", _son(d)), "A's call on the son is a bid")
	var b: Dictionary = d.bids[0]
	_check(str(b["why"]) == "matched" and int(b["short"]) == owed, "D matched %d points short" % owed)
	_check(int(d.bid_deficit.get("D", 0)) == owed, "D owes %d points" % owed)
	# Next year: D's first pick (4, 1,962 points) less 65 is worth 1,897, the
	# points of a pick between 4 and 5: it slides back to pick 5.
	var next := _bid_draft()
	next.pick_sequence[4] = "C"
	next.apply_deficits({"D": 65})
	_check(next.pick_sequence[3] == "C" and next.pick_sequence[4] == "D" and _order_whole(next),
			"Owing 65, D's first pick slides from 4 to 5")


## More than 412 short: D cannot match, and the bidder takes him.
func _test_bid_too_short_goes_to_bidder() -> void:
	var d := _bid_draft()
	for k in range(1, d.pick_sequence.size()):
		if d.pick_sequence[k] == "D" and k < 10:
			d.pick_sequence[k] = "B"   # D's early picks traded away
	var later: Array = d._later_picks("D", 0).map(func(k): return int(k) + 1)
	var short := 3000 - DraftPoints.points(int(later[0])) - DraftPoints.points(int(later[1]))
	_check(short > DraftPoints.MAX_DEFICIT, "Set-up: D's next two picks fall %d short" % short)
	_check(d._draft_pick("A", _son(d)), "A's call on the son is a bid")
	_check(d.drafted_by("fs_son") == "A" and str(d.bids[0]["why"]) == "no_points",
			"More than 412 short: A takes him at pick 1")
	_check(d.current_club() == "B", "The draft moves on to B")


## Our son: the bid waits for our answer while the draft screen is open.
func _test_bid_asks_our_club() -> void:
	for do_match in [false, true]:
		var d := _bid_draft()
		d.user_club = "D"
		Draft.ask_bids = true
		_check(d._draft_pick("A", _son(d)), "A's call on our son is a bid")
		_check(d.bid_waiting() and d.is_user_turn() and not d.rivals_due(), "The bid waits for us")
		_check(d.pass_block_reason() == "Answer the bid first." and not d.pick(d.pool[0])
				and not d.can_pick_player(d.pool[0]), "No pass and no other pick while it waits")
		Draft.hold_rivals = true
		_check(d.answer_bid(do_match), "We answer it")
		Draft.hold_rivals = false
		Draft.ask_bids = false
		_check(d.drafted_by("fs_son") == ("D" if do_match else "A") and not d.bid_waiting(),
				"Match: he is ours; let him go: he is A's (%s)" % str(do_match))
		_check(str(d.bids[0]["why"]) == ("matched" if do_match else "passed"), "The bid is recorded")
	# With the screen shut (autopilot, a headless run) our recruiters answer as a rival's would.
	var auto := _bid_draft()
	auto.user_club = "D"
	_check(auto._draft_pick("A", _son(auto)) and not auto.bid_waiting() and auto.drafted_by("fs_son") == "D",
			"Unasked, our recruiters match when they rate him worth the pick")


## We call a rival's son: his club matches, and we pick again one pick later.
func _test_our_bid_on_a_rival_son() -> void:
	var d := _bid_draft()
	d.user_club = "A"
	_check(d.pick(_son(d)), "Our pick of D's son is a bid")
	_check(d.drafted_by("fs_son") == "D" and str(d.bids[0]["bidder"]) == "A", "D matched our bid")
	_check(d.current_club() == "A" and d.is_user_turn() and d.pick_index == 1,
			"We are still on the clock, at pick 2")


## No rival bids on D's son: when D passes, the pick it passes takes him
## (real AFL rule: an unbid father-son or academy prospect costs his club its
## last pick). The coach's Pass does the same for our son.
func _test_unbid_son_takes_last_pick() -> void:
	for ours in [false, true]:
		var d := _bid_draft()
		if ours:
			d.user_club = "D"
			d.existing_sizes["D"] = Contracts.min_list()   # at the minimum, so the coach may pass
		for c in ["A", "B", "C"]:
			d._skip_current_pick("passed")
		_check(d.current_club() == "D" and d.drafted_by("fs_son") == "", "Set-up: no bid, D on the clock (ours: %s)" % str(ours))
		var at := d.pick_index + 1
		if ours:
			_check(d.user_pass(), "We pass (%s)" % d.pass_block_reason())
		else:
			d._skip_current_pick("passed")
		_check(d.drafted_by("fs_son") == "D" and int(d.pick_details("fs_son").get("pick", 0)) == at
				and d.bids.is_empty(), "Unbid, he joins D with the pick D passed, %d (ours: %s)" % [at, str(ours)])
	# One list spot left and the son still unbid: a rival's pick is him, even
	# with better prospects on the board (it is his club's last pick).
	var d := _bid_draft()
	d.existing_sizes["D"] = int(d.existing_sizes["D"]) + d.open_spots("D") - 1
	(_son(d) as Dictionary)["potential"] = 1
	_check(d.open_spots("D") == 1 and str(d._best_ai_pick("D").get("id", "")) == "fs_son",
			"With one spot left, D's pick is its unbid son (%d spots)" % d.open_spots("D"))



## Their scouts rate him against the whole class, picked or not: the weakest
## of the class is not worth pick 2, however many are already gone.
func _test_bid_rates_whole_class() -> void:
	var d := _bid_draft()
	var weak := Ovr.to({"id": "fs_weak", "name": "Will Weak", "club": "U18", "role": "MID", "role2": "",
			"potential": 46, "gl": 0, "di": 0}, 46)
	weak["projected"] = true
	d.pool.append(weak)
	for q in d.pool:
		if str(q["id"]) != "fs_weak":
			d.picked[str(q["id"])] = q
	_check(not d.rates_worth("D", weak, 2), "The class's weakest is not worth pick 2, with the rest all gone")
	_check(d.rates_worth("D", _son(d), 1), "The class's best is worth pick 1")


## Owing points already, a club may not go past 412 short in all.
func _test_bid_deficit_capped_in_all() -> void:
	var d := _bid_draft()
	d.pick_sequence[3] = "B"   # D's pick 4 traded away: its next two picks are 65 short
	d.bid_deficit["D"] = 400
	_check(d._draft_pick("A", _son(d)), "A's call on the son is a bid")
	_check(d.drafted_by("fs_son") == "A" and str(d.bids[0]["why"]) == "no_points",
			"65 short on top of 400 owed is past 412: A takes him")


## Two clubs owe points: the later first pick moves first, so the earlier one
## moving back never lifts it before its own points are counted. D owes 200 off
## pick 4 (1,962 less 200 is 1,762), C 400 off pick 3 (1,778): both are worth
## pick 6's place; D does not rise to pick 4 again.
func _test_deficits_latest_first() -> void:
	var d := _bid_draft()
	d.apply_deficits({"C": 400, "D": 200})
	_check(d.pick_sequence.find("D") == 4 and d.pick_sequence.find("C") == 5 and _order_whole(d),
			"D's first pick is 5 and C's 6: %s" % str(d.pick_sequence.slice(0, 8)))


## Our pass, with a son no club bid on, takes him (the real last-pick rule),
## and we are still in the draft: a bid on another son of ours can be matched.
func _test_pass_takes_unbid_son() -> void:
	var d := _bid_draft()
	d.user_club = "D"
	d.pick_index = 3
	d.existing_sizes["D"] = Contracts.min_list()   # a list long enough to pass
	var ok := d.user_pass()
	_check(ok and d.drafted_by("fs_son") == "D", "The pass took our unbid son: %s %s" % [str(ok), d.drafted_by("fs_son")])
	_check(not d.passed_clubs.has("D"), "Taking him was not a pass: we are still drafting")
