class_name Draft
extends RefCounted
## League-wide list-building phase.
##
## Every club starts empty. The clubs are shuffled into a random draft order,
## then picks snake back and forth (serpentine; the National Draft keeps one order) until every club has an equal
## list. The human chooses on their club's turns; the rival clubs auto-pick
## between those turns from the same remaining pool and under the same cap.


## End-of-season intake (rookie) draft: clubs KEEP their existing lists and
## take turns from a small prospect pool only. The salary cap is a formality
## (rookie contracts), the draft order is the reversed ladder supplied by the
## caller, and a club at the list cap skips its turn like the real draft's
## list-management rule.
var intake_mode := false
## Intake: code -> the length of the list the club kept.
var existing_sizes := {}              # code -> kept list length (intake only)
## Intake: code -> players on that list retiring at the coming rollover. They
## count toward neither the minimum a club must reach before it may pass nor
## a full list: their places are next season's, so a club drafts their
## replacements first and the list still ends inside the year's maximum
## (2026-11-13: Geelong was capped at 52 with ten retiring, and started 1992
## at 44 against the 48 minimum).
var leaving := {}
## The same retirees as the senior list counts them (RookieList.draft_size)
## and as the 44 does (RookieList.list_size), for the list caps.
var leaving_senior := {}
## Intake: code -> its retirees as the 44 counts them (see the comment above leaving_senior).
var leaving_44 := {}
## Where the intake calls a list full: 0 is the whole list (Ratings.LIST_SIZE);
## a career's intake sets the senior list (RookieList), and existing_sizes
## counts senior players only.
var senior_cap := 0
## code -> the list as the 44 counts it when the draft opened (senior and
## Category A; RookieList.list_size). A club at or over Contracts.max_list()
## passes its picks whatever its senior list holds (RookieList.add_block: the
## same rule as every other way onto a list). A club with no entry is bound
## by the senior list alone.
var list_44 := {}
## Youth only (Challenge.gd): your club may not take a player older than this.
## 0 for no limit. Rival clubs are never bound.
var user_max_age := 0
## Intake: code -> the kept list's players by main position (RUCK, MID, DEF, FWD).
var existing_role_counts := {}        # code -> {RUCK..FWD} kept players (intake)
## Intake: code -> each kept player's [position, second position].
var existing_roles := {}              # code -> [[role, role2], ...] kept players (intake)
## The round-one order the caller gave; used when it names every club, otherwise the order is shuffled.
var _fixed_order: Array = []
## Intake only: clubs that have stopped drafting (the coach passed, or a rival
## had nobody it could take). A passed club is skipped for the rest of the
## draft and left out of the extra rounds.
var passed_clubs := {}
## Intake: the coach's picks that passed because his list was full, in order:
## [{"pick": overall pick number, "why": "list_full"}]. Saved with the draft;
## the draft screen and the draft-night news say each one.
var user_passed: Array = []
## Intake: every pick that passed, any club, in order: [{"pick": overall pick
## number, "round", "club", "why": "list_full" | "passed" | "no_pick"}]. The
## pick log shows each one as a row, so no pick number goes missing.
var passed_picks: Array = []
## Intake: why each passed club stopped drafting (code -> "why" as above).
var _pass_why := {}
## Intake: how many slots the planned rounds hold (the extra rounds come after).
var _planned_len := 0
## Intake: code -> the cap room the club had as the draft opened (GameState).
## Each pick costs its first-year wage (pick_wage) and must fit what is left,
## or the club passes (director, 2026-11-25, "Hold room": the draft is checked
## against the cap). A club with no entry is not checked (a test pool, an
## older save). room_spent: what its picks have cost tonight.
var club_room := {}
## Intake: code -> what its picks have cost tonight (see the comment above club_room).
var room_spent := {}
## The money year of the wages (next season's: GameState.finish_intake_draft).
var room_year := 0

## Every player in the draft, best overall first.
var pool: Array = []
## The salary cap each club drafts under (compute_budget; the intake sets it out of reach).
var budget := 0
## The list size each club drafts to; in the intake, the planned rounds of new picks (1 to 4).
var target_size := Ratings.LIST_SIZE

## The club codes in the draft (empty for a draft of your list alone).
var clubs: Array = []
## Your club's code.
var user_club := ""
## The round-one order.
var draft_order: Array = []       # randomised round-one order
## The club making each pick, in order.
var pick_sequence: Array = []     # serpentine club code for every pick
## The round of each pick (a compensation pick counts in its round).
var pick_rounds: Array = []       # round of every pick (compensation picks count in their round)
## The club each pick came from (not its owner when it was traded).
var pick_origin: Array = []       # the club each pick came from (differs from its owner when traded)
## Traded picks: "round:origin club" -> owner. A pick not listed is its own
## club's. See set_pick_owners.
var pick_owners := {}
## An owner no club is: a pick the league took away (YearEvents), which the
## draft skips.
const FORFEIT := "-"
## Pick trades struck on draft night, in order: {"at": the pick about to be
## made when it was struck, "buyer", "seller", "in": [ids the buyer got],
## "out": [ids it gave], "text": the line the board reads}. GameState fills
## it; the screen shows it with the picks.
var night_trades: Array = []
## Draft night: a rival is on the clock (its club code, the pick's index),
## before it picks. GameState listens, and may let it sell the pick.
signal rival_on_clock(code: String, index: int)
## Free-agency compensation picks in this draft: [{"index" (0-based pick),
## "club", "after", "player", "name", "to", ...}]. See add_compensation.
var comp_picks: Array = []
## Clubs with a seat but no regular pick (add_guest).
var guests: Array = []
## A draft run in a real order (the opening 2026 National Draft of a
## real-lists career, set_real_order): [{"club": who makes the pick, "round",
## "origin": the club it came from, "comp": {} or a compensation entry}], in
## pick order; "matched": {"id", "name", "role", "overall"} for a pick a club
## used to match a bid on its own academy or father-son man, who is already on
## its list: the draft records it when it comes up and moves on. Empty: the
## order is draft_order, round after round.
var real_slots: Array = []
## The matched-bid man at each pick of pick_sequence ({} for an open pick).
var pick_matched: Array = []
## The next pick to make, an index into pick_sequence.
var pick_index := 0               # next pick in pick_sequence
## True when clubs take turns (set when the draft has clubs); false for a draft of your list alone.
var league_mode := false
## The draft's seed (0 shuffles the order from the clock).
var seed := 0

## code -> the players the club has taken in this draft.
var club_lists := {}              # code -> Array[player dict]
## code -> what the club has spent in this draft.
var club_spend := {}              # code -> int
## National Draft scouting uncertainty by club. Clubs not listed use Standard
## (1.0); the user's multiplier comes from the annual Recruiting allocation.
var scouting_mults := {}
## Every player taken so far: id -> player.
var picked := {}                  # globally drafted player id -> player dict
## Your players' ids, in the order you took them.
var order: Array = []             # user's player ids, in pick order
## Successful selections only, in league-wide pick order. Kept in the model so
## resizing or reopening the draft never loses the rival selections.
var pick_history: Array = []
## player id -> his pick_history entry.
var _pick_by_player := {}         # player id -> history entry

# Father-son and academy bids (row 214 part C; DraftPoints has the rules).
## Prospects tied to a club and open to bids: id -> {"club", "kind": "FS" | "NGA"}.
## A rival that calls him bids; his club may match (take him at that pick and
## pay its points with its next picks) or let him go to the bidder.
var bid_ties := {}
## The picks that count as early ones.
const EARLY_PICKS := 5
## The draft preview's first name (DraftPreview.first_id), "" when it ran none.
var preview_first := ""
## Each club's ladder finish this season (1 = minor premier): the price of a bid.
var ladder_pos := {}
## A rival's bid on your tied prospect, waiting for your answer: {"pick", "bidder",
## "club", "id", "kind", "price", "pays", "short", "change"}. {} otherwise.
var pending_bid := {}
## Every bid this draft: the pending_bid fields plus "matched" and "why" ("matched",
## "passed", "no_room", "no_cap", "no_points", "out").
var bids: Array = []
## Points each club still owes from matching: they come off its first pick at the next draft.
var bid_deficit := {}
## Picks gained (the matched pick) or given up (the picks that paid) inside the
## planned rounds, for pick_limit: code -> count.
var bid_pick_delta := {}
## Bottom-five clubs given their extra pick for a matched bid that pushed theirs back (one each).
var bid_comp_given := {}
var _bid_resolving := false
## While set, a bid on your tied prospect waits for your answer (pending_bid):
## the draft screen sets it while open. Otherwise (autopilot, a headless run)
## your recruiters answer it as a rival's would. Static, so a save never holds it.
static var ask_bids := false
## What the coach opened on the board and why rivals passed on it (P-18):
## session only, never saved (lead 2026-10-18). The career save writes every
## script variable of a draft (CareerSave.object_vars), so these live in a
## static table keyed by this draft, dropped once it is gone.
static var _session := {}


## Prospects your coach opened on the board this draft: {player id: true}.
func wanted() -> Dictionary:
	return _session_of()["wanted"]


## Why a rival passed on, or took, a prospect in `wanted()`, in pick order:
## [{"pick", "club", "player_id", "other_id", "code", "gap"}], the code
## chosen in _best_ai_pick at the branch it took (data/ai_reasons.json).
func wanted_news() -> Array:
	return _session_of()["news"]


## This draft's session table, made on first use; entries for drafts that are gone are dropped then.
func _session_of() -> Dictionary:
	var k := get_instance_id()
	if not _session.has(k):
		for old in _session.keys():
			if not is_instance_id_valid(old):
				_session.erase(old)   # a draft that is gone
		_session[k] = {"wanted": {}, "news": []}
	return _session[k]


## Builds a draft over `all_players`. With no clubs it is your list alone, sized to the list or the pool; with `p_rounds` it is the intake's rounds; otherwise every club drafts the same size of list. The cap comes from compute_budget, and a draft with clubs sets up the league draft.
func _init(all_players: Array, p_clubs: Array = [], p_seed: int = 0,
		p_fixed_order: Array = [], p_rounds: int = 0) -> void:
	pool = all_players.duplicate()
	pool.sort_custom(func(a, b): return Rating.ovr(a) > Rating.ovr(b))
	clubs = p_clubs.duplicate()
	seed = p_seed
	_fixed_order = p_fixed_order.duplicate()

	if clubs.is_empty():
		target_size = mini(Ratings.LIST_SIZE, pool.size())
	elif p_rounds > 0:
		# Intake mode: target_size counts rounds of new signings per club, not
		# the final list size (kept players live outside this draft's books).
		target_size = clampi(p_rounds, 1, 4)
	else:
		# The shipped dataset has 669 unique players, which is not enough for
		# 18 x 44. Keep the league fair by giving every club the same-sized list
		# and leaving any remainder undrafted.
		target_size = mini(Ratings.LIST_SIZE, floori(float(pool.size()) / float(clubs.size())))
	budget = compute_budget(pool, target_size)

	if not clubs.is_empty():
		_init_league_draft()


## Build the end-of-season intake draft. p_order is the exact round-one club
## sequence (normally the reversed ladder); rounds are inferred from the pool.
static func build_intake(all_players: Array, p_clubs: Array, p_order: Array,
		p_seed: int, p_existing_sizes: Dictionary, p_existing_counts: Dictionary,
		p_existing_roles: Dictionary = {}) -> Draft:
	var rounds := clampi(ceili(float(all_players.size()) / float(maxi(1, p_clubs.size()))), 1, 4)
	var d := new(all_players, p_clubs, p_seed, p_order, rounds)
	d.intake_mode = true
	d.existing_sizes = p_existing_sizes
	d.existing_role_counts = p_existing_counts
	d.existing_roles = p_existing_roles
	# Rookie deals sit outside the list cap the career draft enforces; money is
	# not the constraint here, list space is.
	d.budget = 999999999
	# The sequence was built before intake_mode was set: rebuild it the intake way.
	d._build_sequence([])
	return d


## The opening league draft uses the same 2027 cap the career will use.
## Keeping one cap across draft -> season means "$18.44m" is real rather
## than a UI label over a separate draft-points economy.
static func compute_budget(_sorted_pool: Array, _list_size: int = Ratings.LIST_SIZE) -> int:
	return Contracts.salary_cap_for_year(GameDB.START_YEAR)


## Starts the league draft: clears every list and record, takes the fixed order or shuffles the clubs from the seed, and builds the pick sequence.
func _init_league_draft() -> void:
	league_mode = true
	picked = {}
	order = []
	pick_history = []
	passed_picks = []
	_pass_why = {}
	_pick_by_player = {}
	club_lists = {}
	club_spend = {}
	for code in clubs:
		club_lists[code] = []
		club_spend[code] = 0

	if _fixed_order.size() == clubs.size():
		draft_order = _fixed_order.duplicate()
	else:
		draft_order = clubs.duplicate()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed if seed != 0 else int(Time.get_unix_time_from_system())
		for i in range(draft_order.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = draft_order[i]
			draft_order[i] = draft_order[j]
			draft_order[j] = tmp

	_build_sequence([])
	pick_index = 0


## The serpentine order, with compensation picks slotted in: each sits right
## after regular pick `after`, best compensation first when two share a
## spot. The draft ends when the pool runs dry - exactly like the national
## draft's final rounds - so an extra pick never adds players to the league:
## the last regular picks drop off the end instead, and a compensation pick
## a club has earned is never the one lost.
func _build_sequence(comps: Array) -> void:
	var by_after := {}
	for c in comps:
		var k := int(c["after"])
		if not by_after.has(k):
			by_after[k] = []
		(by_after[k] as Array).append(c)
	var slots := []   # [club, round, comp entry or {}]
	var regular := 0
	# An extra pick before the first regular pick (a new club's pick 1).
	for c in by_after.get(0, []):
		slots.append([str(c["club"]), int(c.get("round", 1)), c, str(c.get("origin", c["club"]))])
	# A real order: each pick as it was really held, traded picks and
	# compensation picks included. Every one counts as a regular pick for
	# where the extra picks land, so a new club's pick 3 is still pick 3.
	for rs in real_slots:
		slots.append([str(rs["club"]), int(rs["round"]), (rs.get("comp", {}) as Dictionary).duplicate(),
				str(rs["origin"]), (rs.get("matched", {}) as Dictionary).duplicate()])
		regular += 1
		for c in by_after.get(regular, []):
			slots.append([str(c["club"]), int(c.get("round", rs["round"])), c, str(c.get("origin", c["club"]))])
	for r in range(0 if real_slots.is_empty() else target_size, target_size):
		var round_order := draft_order.duplicate()
		# The League Draft snakes. The National Draft runs the same order every
		# round, worst club first (director, 2026-10-14).
		if r % 2 == 1 and not intake_mode:
			round_order.reverse()
		for code in round_order:
			var owner := str(pick_owners.get("%d:%s" % [r + 1, code], code))
			if owner == FORFEIT:
				continue
			slots.append([owner, r + 1, {}, code])
			regular += 1
			for c in by_after.get(regular, []):
				slots.append([str(c["club"]), int(c.get("round", r + 1)), c, str(c.get("origin", c["club"]))])
	# A pick placed after one the draft never reaches goes at the very end.
	var ks := by_after.keys()
	ks.sort()
	for after in ks:
		if int(after) > regular:
			for c in by_after[after]:
				slots.append([str(c["club"]), target_size, c, str(c["club"])])
	# Too many picks for the pool: drop regular picks from the end. A matched
	# bid takes nobody from the pool.
	var open_slots := func() -> int:
		return slots.filter(func(sl): return sl.size() <= 4 or (sl[4] as Dictionary).is_empty()).size()
	var k := slots.size() - 1
	while open_slots.call() > pool.size() and k >= 0:
		if (slots[k][2] as Dictionary).is_empty() and (slots[k].size() <= 4 or (slots[k][4] as Dictionary).is_empty()):
			slots.remove_at(k)
		k = mini(k - 1, slots.size() - 1)
	while open_slots.call() > pool.size():
		slots.resize(slots.size() - 1)
	pick_sequence = []
	pick_rounds = []
	pick_origin = []
	pick_matched = []
	comp_picks = []
	_planned_len = slots.size()
	for slot in slots:
		if not (slot[2] as Dictionary).is_empty():
			var entry: Dictionary = (slot[2] as Dictionary).duplicate()
			entry["index"] = pick_sequence.size()
			comp_picks.append(entry)
		pick_sequence.append(slot[0])
		pick_rounds.append(slot[1])
		pick_origin.append(slot[3])
		pick_matched.append(slot[4] if slot.size() > 4 else {})


## The index of `origin`'s own regular pick in `rnd` if it has not been made
## yet, or -1 (made, passed over, or never in the order). Compensation picks
## are not it.
func pick_slot(rnd: int, origin: String) -> int:
	var comp := {}
	for c in comp_picks:
		comp[int(c["index"])] = true
	for i in range(pick_index, mini(pick_sequence.size(), pick_origin.size())):
		if comp.has(i) or is_matched(i):
			continue
		if int(pick_rounds[i]) == rnd and str(pick_origin[i]) == origin:
			return i
	return -1


## A pick not yet made changes owner on the night: the club at that spot in
## the order, and the owners table (pick_limit reads it). A pick back with its
## own club needs no entry.
func reassign_pick(index: int, to: String) -> void:
	if index < pick_index or index >= pick_sequence.size():
		return
	pick_sequence[index] = to
	var key := "%d:%s" % [int(pick_rounds[index]), str(pick_origin[index])]
	if to == str(pick_origin[index]):
		pick_owners.erase(key)
	else:
		pick_owners[key] = to


## The rounds the draft was planned with (not the extra rounds added when
## prospects are left over).
func planned_rounds() -> int:
	var n := 0
	for i in range(mini(_planned_len, pick_rounds.size())):
		n = maxi(n, int(pick_rounds[i]))
	return n


## Who owns this year's traded picks: {"round:origin club": owner}. Set
## before the first pick (the order is rebuilt by add_compensation).
func set_pick_owners(owners: Dictionary) -> void:
	if pick_index != 0:
		return
	pick_owners = owners.duplicate()
	_build_sequence(comp_picks.filter(func(c): return not bool(c.get("real", false))))


## The pick at `index` was a matched bid (real_slots).
func is_matched(index: int) -> bool:
	return index >= 0 and index < pick_matched.size() and not (pick_matched[index] as Dictionary).is_empty()


## Matched bids come up in their place: each is recorded as made, by the club
## that matched, and the draft moves on to the next open pick.
func _take_matched() -> void:
	while pick_index < pick_sequence.size() and is_matched(pick_index):
		var m: Dictionary = pick_matched[pick_index]
		var code := str(pick_sequence[pick_index])
		var entry := {"pick": pick_index + 1, "round": current_round(), "club": code,
				"player_id": str(m.get("id", "")), "player_name": str(m.get("name", "Player")),
				"role": str(m.get("role", "")), "overall": int(m.get("overall", 0)),
				"value": 0, "source_club": code, "matched": true}
		pick_history.append(entry)
		_pick_by_player[str(m.get("id", ""))] = entry
		pick_index += 1
	_extend_if_needed()


## Run this draft in a real order (before any pick is made): `slots` as
## real_slots. Rounds after the last real one follow draft_order, as ever.
func set_real_order(slots: Array) -> void:
	if pick_index != 0 or slots.is_empty():
		return
	real_slots = slots.duplicate(true)
	for rs in real_slots:
		target_size = maxi(target_size, int(rs["round"]))
	_build_sequence(comp_picks.filter(func(c): return not bool(c.get("real", false))))


## Extra picks in the order they are made (add_compensation says how ties run).
static func sort_extras(comps: Array, order: Array) -> Array:
	var sorted := comps.duplicate()
	sorted.sort_custom(func(a, b):
		if int(a["after"]) != int(b["after"]):
			return int(a["after"]) < int(b["after"])
		# New clubs' extra picks in one spot run in their numbers (Expansion.share_draft).
		if bool(a.get("concession", false)) and bool(b.get("concession", false)) \
				and int(a.get("pick", 0)) != int(b.get("pick", 0)):
			return int(a.get("pick", 0)) < int(b.get("pick", 0))
		if float(a.get("value", 0.0)) != float(b.get("value", 0.0)):
			return float(a.get("value", 0.0)) > float(b.get("value", 0.0))
		return order.find(str(a["club"])) < order.find(str(b["club"])))
	return sorted


## Slot this year's compensation picks into the order (before any pick is
## made). `comps` = [{"club", "after", "value", ...}]; a pick after a regular
## pick the draft would not reach lands at the end of the draft. Ties at one spot: higher value
## first, then the club lower on the ladder (earlier in round one).
func add_compensation(comps: Array) -> void:
	if pick_index != 0:
		return
	_build_sequence(sort_extras(comps, draft_order))


## A seat at the intake draft for a club that is not playing yet (a new club
## building its list): it holds no regular pick, only the extra ones slotted
## in with add_compensation. `size`, `counts` and `pairs` describe the list it
## has so far, as existing_sizes and friends do for every other club.
func add_guest(code: String, size: int, counts: Dictionary, pairs: Array) -> void:
	if clubs.has(code) or pick_index != 0:
		return
	guests.append(code)
	clubs.append(code)
	club_lists[code] = []
	club_spend[code] = 0
	existing_sizes[code] = size
	existing_role_counts[code] = counts
	existing_roles[code] = pairs


## Sets your club, records any matched-bid picks due, then lets the rivals pick up to your turn.
func start_for_user(code: String) -> void:
	user_club = code
	_take_matched()
	auto_until_user_turn()


## The club on the clock, "" once the draft is finished.
func current_club() -> String:
	if is_finished():
		return ""
	return str(pick_sequence[pick_index])


## The round of the pick on the clock (1 for a draft of your list alone).
func current_round() -> int:
	if clubs.is_empty():
		return 1
	if pick_index < pick_rounds.size():
		return int(pick_rounds[pick_index])
	if not pick_rounds.is_empty() and pick_index == pick_rounds.size():
		return int(pick_rounds[-1])
	return int(pick_index / clubs.size()) + 1


## Whether your club is on the clock in a league draft.
func is_user_turn() -> bool:
	return league_mode and not is_finished() and (current_club() == user_club or bid_waiting())


## Whether every pick is made (or, in the intake, the pool is empty).
func is_finished() -> bool:
	if pick_index >= pick_sequence.size():
		return true
	return intake_mode and remaining_pool() <= 0


## Players not yet taken.
func remaining_pool() -> int:
	var n := 0
	for p in pool:
		if not picked.has(str(p["id"])):
			n += 1
	return n


## Intake: whether `code` has no open spot left. Always false outside the intake.
func _list_full(code: String) -> bool:
	if not intake_mode:
		return false
	return open_spots(code) <= 0


## Intake: where a list is full for this draft (the senior list in a career).
func list_cap() -> int:
	return senior_cap if senior_cap > 0 else Ratings.LIST_SIZE


## Intake: the list spots `code` still has open tonight.
func open_spots(code: String) -> int:
	var open := list_cap() - (int(existing_sizes.get(code, 0)) - int(leaving_senior.get(code, 0))) - count_for(code)
	if list_44.has(code):
		open = mini(open, Contracts.max_list() - (list_now(code) - int(leaving_44.get(code, 0))))
	return maxi(0, open)


## `code`'s list as the 44 counts it, tonight's picks included (0 when the
## draft was not told).
func list_now(code: String) -> int:
	return int(list_44[code]) + count_for(code) if list_44.has(code) else 0


## True when it is the 44, not the senior list, that leaves `code` no spot.
func full_at_44(code: String) -> bool:
	return list_44.has(code) and list_now(code) >= Contracts.max_list() \
			and int(existing_sizes.get(code, 0)) + count_for(code) < list_cap()


## Why `code` has no spot, as the coach reads it after "Pick 49 passed: ".
func full_words(code: String) -> String:
	if full_at_44(code):
		var n := list_now(code)
		if n > Contracts.max_list():
			return "our list holds %d and the limit is %d%s, so nobody joins until it is back under %d." % [
					n, Contracts.max_list(), RookieList.together_words(" (", ")"), Contracts.max_list()]
		return "our list is full (%d%s)." % [Contracts.max_list(), RookieList.together_words(": ", "")]
	return "our %slist is full (%d)." % ["senior " if senior_cap > 0 else "", list_cap()]


## Intake: `code`'s picks still to come, split by whether a list spot is left
## for each: {"open": spots, "usable": [pick numbers], "passing": [pick
## numbers]}. A club with a full list passes its picks.
func spots_plan(code: String) -> Dictionary:
	var open := open_spots(code)
	var picks := [] if passed_clubs.has(code) else upcoming_picks(code, 0)
	return {"open": open, "usable": picks.slice(0, mini(open, picks.size())),
			"passing": picks.slice(mini(open, picks.size()))}


## Pick numbers in words: "40", "40 and 58", "40, 58 and 76".
static func picks_words(picks: Array) -> String:
	var bits: PackedStringArray = []
	for n in picks:
		bits.append(str(int(n)))
	if bits.size() <= 1:
		return "".join(bits)
	return "%s and %s" % [", ".join(bits.slice(0, bits.size() - 1)), bits[bits.size() - 1]]


## The line that says your picks passed for a full list ("" when none did):
## "Pick 49 passed: your senior list is full (38)."
func user_passed_line() -> String:
	if user_passed.is_empty():
		return ""
	var nums := user_passed.map(func(e): return int(e["pick"]))
	return "%s %s passed: %s" % ["Pick" if nums.size() == 1 else "Picks", picks_words(nums), full_words(user_club)]


## Intake: records your pick on the clock as passed when your list is full.
func _note_user_pass(code: String) -> void:
	if intake_mode and code == user_club and _list_full(code):
		user_passed.append({"pick": pick_index + 1, "why": "list_full"})


## Skips the pick on the clock. Intake: records it as passed, with the club's reason (else a full list, else `why`), and takes the club out of the rest of the draft.
func _skip_current_pick(why := "no_pick") -> void:
	if intake_mode and pick_index < pick_sequence.size():
		var code := str(pick_sequence[pick_index])
		# A father-son or academy prospect no rival bid on: his club takes him
		# with its last pick, the one it would pass (real AFL rule).
		var son := _unclaimed_tie(code)
		if not son.is_empty() and _draft_pick(code, son):
			pick_history[-1]["unbid"] = true
			return
		# Why this pick passed: the reason the club stopped drafting, else a
		# full list, else `why` (a rival with nobody it would take, by default).
		if not _pass_why.has(code):
			_pass_why[code] = "list_full" if _list_full(code) else why
		passed_picks.append({"pick": pick_index + 1, "round": current_round(),
				"club": code, "why": str(_pass_why[code])})
		# A club that passes (or has no pick it can take) is out of the rest of
		# the draft, so the extra rounds always end.
		passed_clubs[code] = true
	pick_index += 1
	_take_matched()
	_extend_if_needed()


## The National Draft runs until every list is full or the class is gone
## (director, 2026-10-14): when the planned rounds end with prospects left,
## another round in the same order is added for the clubs that still have room
## and have not passed. A prospect is never wasted while a club has a place for him.
func _extend_if_needed() -> void:
	if not intake_mode or pick_index < pick_sequence.size():
		return
	var left := remaining_pool()
	if left <= 0:
		return
	var rnd := (int(pick_rounds[-1]) if not pick_rounds.is_empty() else 0) + 1
	var added := 0
	for code in draft_order:
		if added >= left:
			break
		if passed_clubs.has(code) or _list_full(code):
			continue
		pick_sequence.append(code)
		pick_rounds.append(rnd)
		pick_origin.append(code)
		pick_matched.append({})
		added += 1


## Why the coach cannot pass this pick, in words ("" when he can). Intake only.
func pass_block_reason() -> String:
	if bid_waiting():
		return "Answer the bid first."
	if not intake_mode or not is_user_turn():
		return "We can only pass on our own pick."
	var gone := int(leaving.get(user_club, 0))
	var have := int(existing_sizes.get(user_club, 0)) + count_for(user_club) - gone
	# A club with no cap room for the pick may always pass.
	if have < Contracts.min_list() and pick_wage() <= room_left(user_club):
		if gone > 0:
			return "With %d retiring, our list has %d players for next season and needs at least %d, so we can't pass yet." % [gone, have, Contracts.min_list()]
		return "Our list has %d players and needs at least %d, so we can't pass yet." % [have, Contracts.min_list()]
	return ""


## The coach passes: this pick and every later one are skipped.
func user_pass() -> bool:
	if pass_block_reason() != "":
		return false
	_pass_why[user_club] = "passed"
	_skip_current_pick("passed")
	if not passed_clubs.has(user_club):
		_pass_why.erase(user_club)   # the pass took our unbid son: we are still drafting
	auto_until_user_turn()
	return true


## "Pick for me": the assistant's best available player for this one pick.
func pick_for_me() -> bool:
	if not is_user_turn():
		return false
	if bid_waiting():
		# Your recruiters answer the bid as a rival's would: match when they
		# rate him worth the pick.
		var b := pending_bid
		return answer_bid(rates_worth(user_club, _pool_player(str(b["id"])), int(b["pick"])))
	if _no_room_for_pick():
		return user_pass()
	var p := _best_ai_pick(user_club)
	if p.is_empty():
		# Nothing left the club would take (a fourth ruck): pass, as a rival
		# does at the same pick, rather than leave the draft waiting. A list
		# too short to pass takes the best player you could take yourself.
		if pick_for_me_passes():
			return user_pass()
		var best_score := -INF
		for q in pool:
			if can_pick_player(q):
				var score := _ai_score(user_club, q)
				if score > best_score:
					best_score = score
					p = q
		if p.is_empty():
			return false
	return pick(p)


## Your pick, made for you, would be a pass: at a National Draft with nothing
## left your club would take, and a list long enough to pass, or no cap room for the pick's wage.
func pick_for_me_passes() -> bool:
	return intake_mode and is_user_turn() and pass_block_reason() == "" \
			and (_no_room_for_pick() or _best_ai_pick(user_club).is_empty())


## Your cap has no room for the wage of the pick on the clock, whoever you took with it.
func _no_room_for_pick() -> bool:
	return intake_mode and pick_wage() > room_left(user_club)


## Makes rival picks until your turn or the end, unless rivals are held (hold_rivals).
func auto_until_user_turn() -> void:
	if not league_mode or hold_rivals:
		return
	# A run of rival picks prices each player and each salary once (_run_memo).
	_run_memo_on = true
	_run_memo.clear()
	while _rival_step():
		pass
	_run_memo_on = false
	_run_memo.clear()


## While set, your pick, pass or Pick for me (and start_for_user) stop at
## your own pick: the rivals after it are left to rivals_step, which the draft
## screen runs a few picks a frame so a phone never freezes (2026-11-23). Set
## and cleared around one call; static, so a save never holds it.
static var hold_rivals := false


## The rival picks up to your next turn, for at most `budget_usec`
## microseconds: true once they are all made (your turn, or the draft is
## over). The same picks, in the same order, as auto_until_user_turn.
func rivals_step(budget_usec: int) -> bool:
	if not league_mode:
		return true
	var until := Time.get_ticks_usec() + budget_usec
	_run_memo_on = true
	_run_memo.clear()
	var done := false
	# A pick part weighed at the last frame carries on, if the draft has not
	# moved since (a trade, a release): then it starts again.
	if not _rival_pass.is_empty() and (int(_rival_pass.get("of", 0)) != get_instance_id()
			or int(_rival_pass.get("sig", 0)) != _pass_sig()):
		_rival_pass = {}
	while true:
		if _rival_pass.is_empty():
			if not _rival_step(true):
				done = true
				break
			if not _rival_due_pick:
				continue   # a pass: the next club is on the clock
			_rival_pass = _pass_begin(current_club(), {})
			_rival_pass["of"] = get_instance_id()
			_rival_pass["sig"] = _pass_sig()
		if not _pass_run(_rival_pass, until):
			break
		var scan := _rival_pass
		_rival_pass = {}
		var code := str(scan["code"])
		var why: Dictionary = scan["why"]
		if not _ai_pick_made(code, _pass_end(scan), why):
			_skip_current_pick()
		if Time.get_ticks_usec() >= until:
			break
	_run_memo_on = false
	_run_memo.clear()
	return done


## The pick rivals_step is part way through; {} between picks. Static, so a
## save never holds it (it belongs to the draft named by its "of").
static var _rival_pass := {}
## Set by _rival_step(true): the club on the clock is to pick now.
static var _rival_due_pick := false


## What a pick part weighed depends on: when it changes between frames, the
## pick is weighed again from the start.
func _pass_sig() -> int:
	return [pick_index, current_club(), picked.size(), club_spend, pick_sequence, passed_clubs].hash()


## True while rivals are on the clock: picks wait to be made before yours.
func rivals_due() -> bool:
	if not league_mode or is_finished() or bid_waiting():
		return false
	var code := current_club()
	return code != user_club or passed_clubs.has(code) or _list_full(code)


## Prices (by player id) and cap scores (by salary) during one run of rival
## picks, when neither can change; empty otherwise, and static, so a save
## never holds it.
static var _run_memo := {}
static var _run_memo_on := false


## One step of the run of rival picks: a pass or a pick by the club on the
## clock. False when the run is over: your turn, or the draft is finished.
func _rival_step(only_due := false) -> bool:
	_rival_due_pick = false
	if is_finished() or bid_waiting():
		return false
	var code := current_club()
	if passed_clubs.has(code):
		_note_user_pass(code)
		_skip_current_pick()
		return true
	if _list_full(code):
		# The club is at the list cap: pass, like a club with no space
		# under the CBA at the real draft. Your own pass is recorded,
		# so the draft screen can say it.
		_note_user_pass(code)
		_skip_current_pick()
		return true
	if code == user_club:
		return false
	if intake_mode:
		rival_on_clock.emit(code, pick_index)
		if str(current_club()) != code:
			return true   # the pick changed hands: whoever holds it now is on the clock
	if only_due:
		_rival_due_pick = true   # rivals_step makes the pick, a slice at a time
		return true
	if not _ai_pick_current():
		# A rival with no legal pick passes rather than freezing the whole
		# draft (the cap guard makes this rare; an older save can hold it).
		_skip_current_pick()
	return true


## The club on the clock makes its best pick. False when it had none it could make.
func _ai_pick_current() -> bool:
	var code := current_club()
	var why := {}
	return _ai_pick_made(code, _best_ai_pick(code, why), why)


## The club on the clock takes `p` (its pick, with `why` it took him and
## passed on the prospects you opened). False when it cannot.
func _ai_pick_made(code: String, p: Dictionary, why: Dictionary) -> bool:
	if p.is_empty():
		return false
	var at := pick_index + 1
	if not _draft_pick(code, p):
		return false
	if drafted_by(str(p["id"])) == code:   # not a bid his club matched or still weighs
		_note_wanted(code, p, why, at)
	return true


## Remember why `code` passed on each prospect you opened that was still on
## the board, and why it took one you opened (`why`: id -> reason code, from
## _best_ai_pick). `at`: the pick it made.
func _note_wanted(code: String, p: Dictionary, why: Dictionary, at: int) -> void:
	if why.is_empty():
		return
	var gap := ""
	var next := upcoming_picks(user_club, 1)
	if not next.is_empty():
		gap = gap_words(int(next[0]) - at)
	var ids := why.keys()
	ids.sort()
	for id in ids:
		wanted_news().append({"pick": at, "club": code, "player_id": str(id), "other_id": str(p["id"]),
				"code": str(why[id]), "gap": gap})


## "one pick before ours", "two picks before ours", "12 picks before ours".
static func gap_words(n: int) -> String:
	if n <= 0:
		return "before our pick"
	var words := ["one", "two", "three", "four", "five", "six", "seven", "eight", "nine"]
	var num: String = words[n - 1] if n <= words.size() else str(n)
	return "%s pick%s before ours" % [num, "" if n == 1 else "s"]


## The sentence for one wanted_news entry (AiReasons), with names from
## `name_of` (a Callable: player dictionary -> display name).
func wanted_line(e: Dictionary, name_of: Callable) -> String:
	var who := _pool_player(str(e["player_id"]))
	var other := _pool_player(str(e["other_id"]))
	var code := str(e["code"])
	var role := str(who.get("role", ""))
	var pos := role_noun(role, 1) if code == "draft_took_need" else role_noun(role, 2)
	return AiReasons.line(code, {"club": GameDB.club_name(str(e["club"])), "player": name_of.call(who),
			"other": name_of.call(other), "pos": pos, "gap": str(e.get("gap", "")),
			"age": int(who.get("age", 0))})


## The player with this id, taken or not; {} when there is none.
func _pool_player(id: String) -> Dictionary:
	if picked.has(id):
		return picked[id]
	for q in pool:
		if str(q["id"]) == id:
			return q
	return {}


## Makes `code`'s pick of `p` when it is legal (not taken, picks left, list not full, affordable): adds him to the list, charges the price (and the intake wage), logs the pick and moves on. False when not legal.
func _draft_pick(code: String, p: Dictionary) -> bool:
	var id := str(p["id"])
	if picked.has(id):
		return false
	if count_for(code) >= pick_limit(code):
		return false
	if _list_full(code):
		return false
	if not _can_afford_for(code, p):
		return false
	if not _bid_resolving and tie_of(id) != "" and tie_of(id) != code:
		return _bid(code, p)

	if intake_mode and club_room.has(code):
		room_spent[code] = int(room_spent.get(code, 0)) + pick_wage()
	var paid := price_for(code, p)
	picked[id] = p
	club_lists[code].append(p)
	club_spend[code] = int(club_spend[code]) + paid
	if code == user_club:
		order.append(id)
	var entry := {
		"pick": pick_index + 1,
		"round": current_round(),
		"club": code,
		"player_id": id,
		# Kept as a fallback for custom/test pools. The UI resolves the current
		# display label from player_id, so the pick log never shows a real
		# player's hidden label.
		"player_name": str(p.get("generic_name", p.get("name", "Player"))),
		"role": Ratings.role_tag(p),
		"overall": int(Rating.ovr(p)),
		"value": paid,
		"source_club": str(p["club"]),
	}
	pick_history.append(entry)
	_pick_by_player[id] = entry
	pick_index += 1
	_take_matched()
	_extend_if_needed()
	return true


# ---------------------------------------------------------------------------
# Father-son and academy bids (real 2026 rules; DraftPoints)
# ---------------------------------------------------------------------------
## The club a prospect is tied to and open to bids from, "" when none (or that
## club has no seat at this draft).
func tie_of(id: String) -> String:
	var t := str((bid_ties.get(id, {}) as Dictionary).get("club", ""))
	return t if t != "" and clubs.has(t) else ""


## `code`'s father-son or academy prospect still in the pool with no bid on
## him, {} when none.
func _unclaimed_tie(code: String) -> Dictionary:
	for id in bid_ties:
		if str((bid_ties[id] as Dictionary).get("club", "")) == code and not picked.has(str(id)):
			return _pool_player(str(id))
	return {}


## How many of `code`'s father-son and academy prospects are still in the
## pool with no bid on them.
func _unclaimed_ties(code: String) -> int:
	var n := 0
	for id in bid_ties:
		if str((bid_ties[id] as Dictionary).get("club", "")) == code and not picked.has(str(id)):
			n += 1
	return n


## A rival's bid on your tied prospect waits for your answer.
func bid_waiting() -> bool:
	return not pending_bid.is_empty()


## `code`'s later picks after `at`, in order: [index, ...]. A matched pick is not one.
func _later_picks(code: String, at: int) -> Array:
	var out: Array = []
	for k in range(at + 1, pick_sequence.size()):
		if str(pick_sequence[k]) == code and not is_matched(k):
			out.append(k)
	return out


## How `club` would match a bid on `p` at pick index `at`: the DraftPoints plan
## plus "price", "pays_idx" (the paying picks' indices) and "why" ("" when it
## can match: else no_room, no_cap, no_points or out).
func match_plan(club: String, p: Dictionary, at: int) -> Dictionary:
	var bid_no := at + 1
	var cost := DraftPoints.price(bid_no, int(ladder_pos.get(club, 0)))
	var later := _later_picks(club, at)
	var numbers: Array = later.map(func(k): return int(k) + 1)
	var plan := DraftPoints.plan(cost, bid_no, numbers)
	plan["price"] = cost
	plan["pays_idx"] = later.slice(0, (plan["pays"] as Array).size())
	var why := ""
	if passed_clubs.has(club) or not clubs.has(club):
		why = "out"
	elif _list_full(club) or count_for(club) >= pick_limit(club) + 1 - _picks_spent(plan):
		why = "no_room"
	elif not _can_afford_for(club, p):
		why = "no_cap"
	elif not bool(plan["ok"]) or int(bid_deficit.get(club, 0)) + int(plan["short"]) > DraftPoints.MAX_DEFICIT:
		why = "no_points"   # up to 412 short in all, this draft's bids together
	plan["why"] = why
	return plan


## Where the pick keeping a matched bid's change lands (a pick number), as
## _bid_matched moves it: the son's pick goes in at `at`, the other paying
## picks come out. -1 when no pick keeps change.
func change_pick_spot(plan: Dictionary, at: int) -> int:
	if int(plan["change"]) <= 0 or (plan["pays_idx"] as Array).is_empty():
		return -1
	# The order as matching would leave it, worked out on copies and put back.
	var keep_arrays := [pick_sequence, pick_rounds, pick_origin, pick_matched, comp_picks,
			bid_pick_delta, bid_comp_given, _planned_len]
	pick_sequence = pick_sequence.duplicate()
	pick_rounds = pick_rounds.duplicate()
	pick_origin = pick_origin.duplicate()
	pick_matched = pick_matched.duplicate()
	comp_picks = comp_picks.duplicate(true)
	bid_pick_delta = bid_pick_delta.duplicate()
	bid_comp_given = bid_comp_given.duplicate()
	var club := str(pick_sequence[plan["pays_idx"][0]])
	var spot := _reorder_for_bid(at, club, plan)
	pick_sequence = keep_arrays[0]
	pick_rounds = keep_arrays[1]
	pick_origin = keep_arrays[2]
	pick_matched = keep_arrays[3]
	comp_picks = keep_arrays[4]
	bid_pick_delta = keep_arrays[5]
	bid_comp_given = keep_arrays[6]
	_planned_len = keep_arrays[7]
	return spot + 1 if spot >= 0 else -1


## How many picks matching takes from a club: the picks paid, less the last
## one when it keeps points and slides back.
static func _picks_spent(plan: Dictionary) -> int:
	var n := (plan["pays"] as Array).size()
	return n - 1 if n > 0 and int(plan["change"]) > 0 else n


## Whether `club`'s scouts rate `p` worth pick `n` or better: no more than n - 1
## of the whole class ahead of him on its board (director, 2026-12-06: "When
## their scouts rate him").
func rates_worth(club: String, p: Dictionary, n: int) -> bool:
	if p.is_empty():
		return false
	var mine := _board_worth(club, p)
	var ahead := 0
	for q in pool:
		if str(q["id"]) == str(p["id"]):
			continue
		if _board_worth(club, q) > mine:
			ahead += 1
			if ahead >= n:
				return false
	return true


## `club`'s board: at the National Draft its scouts' read, as it picks
## (_ai_score); else its worth and its opinion.
func _board_worth(club: String, p: Dictionary) -> float:
	if intake_mode:
		return DraftScouting.scouted_worth(p, club, seed, AI_POT_WEIGHT_INTAKE, scouting_mult_for(club))
	return _club_worth(club, p) + _eval_error(club, p)


## `code` calls `p`, tied to another club: a bid. That club matches or lets
## him go; your club is asked (pending_bid). True: a pick was made or the bid waits.
func _bid(code: String, p: Dictionary) -> bool:
	var id := str(p["id"])
	var club := tie_of(id)
	var at := pick_index
	var plan := match_plan(club, p, at)
	var rec := {"pick": at + 1, "bidder": code, "club": club, "id": id,
			"kind": str((bid_ties[id] as Dictionary).get("kind", "FS")), "price": int(plan["price"]),
			"pays": plan["pays"], "short": int(plan["short"]), "change": int(plan["change"])}
	if str(plan["why"]) != "":
		return _bid_lost(rec, p, str(plan["why"]))
	if club == user_club and user_club != "" and ask_bids:
		pending_bid = rec
		return true
	if rates_worth(club, p, at + 1):
		_bid_matched(rec, p, plan)
		return true
	return _bid_lost(rec, p, "passed")


## Your answer to the bid waiting on your prospect. False when none waits.
func answer_bid(do_match: bool) -> bool:
	if pending_bid.is_empty():
		return false
	var rec: Dictionary = pending_bid.duplicate()
	pending_bid = {}
	var p := _pool_player(str(rec["id"]))
	var plan := match_plan(str(rec["club"]), p, int(rec["pick"]) - 1)
	if do_match and str(plan["why"]) == "":
		_bid_matched(rec, p, plan)
	else:
		_bid_lost(rec, p, "passed" if str(plan["why"]) == "" else str(plan["why"]))
	auto_until_user_turn()
	return true


## The tied club let him go (or could not match): the bidder takes him.
func _bid_lost(rec: Dictionary, p: Dictionary, why: String) -> bool:
	rec["matched"] = false
	rec["why"] = why
	bids.append(rec)
	bid_ties.erase(str(rec["id"]))
	return _draft_pick(str(rec["bidder"]), p)


## The tied club matches: it takes him at the bid's pick, the bidder's pick and
## every later one slide down one, and its paying picks go (the last one slides
## back to the points left on it, if any). What it still owes is carried to its
## first pick next year. A bottom-five club whose first-round pick was pushed
## back gets an extra pick at the start of round two.
func _bid_matched(rec: Dictionary, p: Dictionary, plan: Dictionary) -> void:
	_pad_matched()
	var club := str(rec["club"])
	_reorder_for_bid(int(rec["pick"]) - 1, club, plan)
	_bid_resolving = true
	_draft_pick(club, p)
	_bid_resolving = false
	var entry: Dictionary = _pick_by_player.get(str(rec["id"]), {})
	entry["matched"] = true
	entry["bid_by"] = str(rec["bidder"])
	if int(rec["short"]) > 0:
		bid_deficit[club] = int(bid_deficit.get(club, 0)) + int(rec["short"])
	rec["matched"] = true
	rec["why"] = "matched"
	bids.append(rec)
	bid_ties.erase(str(rec["id"]))


## The order after `club` matches a bid at index `at` with `plan`: the son's
## pick goes in at `at`, the paying picks go, the last one keeps any points left
## and slides back, and the bottom clubs pushed back get their extra picks.
## Returns the index the pick keeping the change ends at (-1: none).
func _reorder_for_bid(at: int, club: String, plan: Dictionary) -> int:
	if at < _planned_len:
		bid_pick_delta[club] = int(bid_pick_delta.get(club, 0)) + 1
	_insert_pick(at, club, current_round(), club)
	var pays: Array = (plan["pays_idx"] as Array).map(func(k): return int(k) + 1)
	# Picks after the first one paid lost a place and gained one: not pushed back.
	var pushed_to: int = pays.min() if not pays.is_empty() else -1
	var change := int(plan["change"])
	# The last pick paid keeps any points left on it: it slides back to where a
	# pick worth that many sits, after the others are given up.
	var keep := int(pays.pop_back()) if change > 0 and not pays.is_empty() else -1
	pays.sort()
	pays.reverse()
	for k in pays:
		_give_up_pick(int(k), club)
	var landed := -1
	if keep >= 0:
		keep -= pays.size()   # every other paying pick came before it
		landed = clampi(DraftPoints.pick_for_points(change) - 1, keep, pick_sequence.size() - 1)
		if keep < _planned_len:
			landed = mini(landed, _planned_len - 1)
		_move_pick(keep, landed)
		landed = maxi(landed, keep)
	for k in _bid_comp_picks(at, pushed_to):
		if landed >= 0 and int(k) <= landed:
			landed += 1   # an extra pick went in ahead of it
	return landed


## The extra rounds of an older save carry no matched-bid entries: pad them so
## the order's arrays stay the same length.
func _pad_matched() -> void:
	while pick_matched.size() < pick_sequence.size():
		pick_matched.append({})


## A new pick at `at` for `club` (round `rnd`, from `origin`): every later pick
## moves down one, compensation picks with them.
func _insert_pick(at: int, club: String, rnd: int, origin: String) -> void:
	pick_sequence.insert(at, club)
	pick_rounds.insert(at, rnd)
	pick_origin.insert(at, origin)
	pick_matched.insert(at, {})
	for c in comp_picks:
		if int(c["index"]) >= at:
			c["index"] = int(c["index"]) + 1
	if at < _planned_len:
		_planned_len += 1


## The pick at `k` is spent paying for a bid: it leaves the order.
func _give_up_pick(k: int, club: String) -> void:
	var comp := comp_at(k)
	var counted := comp.is_empty() and k < _planned_len
	pick_sequence.remove_at(k)
	pick_rounds.remove_at(k)
	pick_origin.remove_at(k)
	pick_matched.remove_at(k)
	if not comp.is_empty():
		comp_picks.erase(comp)
	for c in comp_picks:
		if int(c["index"]) > k:
			c["index"] = int(c["index"]) - 1
	if k < _planned_len:
		_planned_len -= 1
	if counted:
		bid_pick_delta[club] = int(bid_pick_delta.get(club, 0)) - 1


## The pick at `from` moves later, to `to` (same club, round and origin).
func _move_pick(from: int, to: int) -> void:
	if to <= from:
		return
	var club := str(pick_sequence[from])
	var rnd := int(pick_rounds[from])
	var origin := str(pick_origin[from])
	var comp := comp_at(from)
	pick_sequence.remove_at(from)
	pick_rounds.remove_at(from)
	pick_origin.remove_at(from)
	pick_matched.remove_at(from)
	if to > 0 and to - 1 < pick_rounds.size():
		rnd = maxi(rnd, int(pick_rounds[to - 1]))   # it sits in the round it lands in
	for c in comp_picks:
		if int(c["index"]) > from and int(c["index"]) <= to:
			c["index"] = int(c["index"]) - 1
	pick_sequence.insert(to, club)
	pick_rounds.insert(to, rnd)
	pick_origin.insert(to, origin)
	pick_matched.insert(to, {})
	if not comp.is_empty():
		comp["index"] = to


## A matched bid at index `at` pushed back the first-round picks after it: each
## club that finished in the bottom five with one of them gets an extra pick at
## the start of round two (once a draft).
## `upto`: the first pick paid for the bid (-1: none); picks from there on were
## not pushed back. Returns the indices the extra picks went in at, in order.
func _bid_comp_picks(at: int, upto := -1) -> Array:
	var added: Array = []
	var bottom := maxi(1, ladder_pos.size() - 4)
	var round2 := -1
	for k in range(at + 1, pick_rounds.size()):
		if int(pick_rounds[k]) >= 2:
			round2 = k
			break
	if round2 < 0:
		return added
	for k in range(at + 1, round2 if upto < 0 else mini(round2, upto)):
		var c := str(pick_sequence[k])
		if int(pick_rounds[k]) != 1 or bid_comp_given.has(c) or int(ladder_pos.get(c, 0)) < bottom \
				or bool(comp_at(k).get("afl_help", false)):   # an extra pick earns no extra pick
			continue
		bid_comp_given[c] = true
		_insert_pick(round2, c, 2, c)
		comp_picks.append({"club": c, "index": round2, "round": 2, "after": -1, "value": 0.0,
				"bid_comp": true})
		added.append(round2)
		round2 += 1
	return added


## One bid in words, facts only: "Carlton bid pick 8 on Sam Ward, a Geelong
## father-son. Geelong matched with picks 15 and 33 (1,355 points; 88 short,
## off their first pick next year)." `name_of`: player dictionary -> name.
func bid_line(b: Dictionary, name_of: Callable) -> String:
	var db: Node = Engine.get_main_loop().root.get_node("GameDB")
	var club: String = db.club_name(str(b["club"]))
	var who: String = name_of.call(_pool_player(str(b["id"])))
	var kind := "father-son" if str(b.get("kind", "FS")) == "FS" else "academy prospect"
	var head := "%s bid pick %d on %s, a %s %s." % [db.club_name(str(b["bidder"])), int(b["pick"]), who, club, kind]
	match str(b.get("why", "")):
		"matched":
			var pays: Array = b.get("pays", [])
			var paid := "with pick%s %s" % ["" if pays.size() == 1 else "s", picks_words(pays)] if not pays.is_empty() else "with no pick to give"
			var short := int(b.get("short", 0))
			var owed := "" if short <= 0 else "; %s points short, off their first pick next year" % _thousands(short)
			return "%s %s matched %s (%s points%s)." % [head, club, paid, _thousands(int(b["price"])), owed]
		"passed":
			return "%s %s let him go." % [head, club]
		"no_room":
			return "%s %s had no list spot to match." % [head, club]
		"no_cap":
			return "%s %s had no cap room to match." % [head, club]
		"no_points":
			return "%s %s did not hold the picks to match %s points." % [head, club, _thousands(int(b["price"]))]
	return "%s %s could not match." % [head, club]


## 1355 -> "1,355".
static func _thousands(n: int) -> String:
	var t := str(absi(n))
	var out := ""
	while t.length() > 3:
		out = "," + t.substr(t.length() - 3) + out
		t = t.substr(0, t.length() - 3)
	return ("-" if n < 0 else "") + t + out


## Points a club owes from last year come off its first pick (before any pick
## is made): it slides back to where a pick worth what is left sits.
func apply_deficits(owed: Dictionary) -> void:
	if pick_index != 0:
		return
	_pad_matched()
	var firsts: Array = []
	for club in owed:
		for k in pick_sequence.size():
			if str(pick_sequence[k]) == str(club) and not is_matched(k):
				firsts.append([k, str(club)])
				break
	# The latest first pick moves first: an earlier one moving back never
	# lifts a later debtor's pick before its points are counted.
	firsts.sort_custom(func(a, b): return int(a[0]) > int(b[0]))
	for f in firsts:
		var first := int(f[0])
		var short := int(owed[f[1]])
		if short <= 0:
			continue
		var left := DraftPoints.points(first + 1) - short
		var to := DraftPoints.pick_for_points(maxi(0, left)) - 1
		to = clampi(to, first, (_planned_len if first < _planned_len else pick_sequence.size()) - 1)
		_move_pick(first, to)


## The destination club is not p["club"]: that is the player's original club.
func pick_details(player_id: String) -> Dictionary:
	return _pick_by_player.get(player_id, {})


## The club that drafted this player, "" when nobody has.
func drafted_by(player_id: String) -> String:
	return str(pick_details(player_id).get("club", ""))


## Actual overall pick numbers, including the current turn, in draft order.
## A limit of 0 returns the entire remaining schedule for the club.
func upcoming_picks(code: String, limit := 3) -> Array:
	var out := []
	for i in range(pick_index, pick_sequence.size()):
		if str(pick_sequence[i]) == code:
			out.append(i + 1)
			if limit > 0 and out.size() >= limit:
				break
	return out


## Coverage guidance, not new drafting restrictions. Match selection needs
## 6 DEF / 6 MID / 1 RUCK / 6 FWD, plus a flexible bench. The draft's rule
## asks one ruck (director, 2026-11-26); two is the depth guidance here, as
## real lists carry two to four.
func position_targets() -> Dictionary:
	var out := {}
	if intake_mode:
		# Reserve guidance across the WHOLE list (kept + intake), because the
		# match-day structure scales with list length over a career.
		var full := int(existing_sizes.get(user_club, 0)) + count_for(user_club)
		out["RUCK"] = clampi(int(round(float(full) * 0.09)), 2, 4)
		out["MID"] = int(ceil(float(full) * 0.40))
		out["DEF"] = int(ceil(float(full) * 0.325))
		out["FWD"] = int(ceil(float(full) * 0.325))
		return out
	for slot in Ratings.GROUND_SLOTS:
		out[str(slot[0])] = int(slot[1])
	out["RUCK"] = 2
	return out


## What is still short of each target, by who can actually play there
## (Ratings.plays_role: primary or secondary position, the same rule team
## selection uses). Each player fills one spot only, so a MID/FWD covers the
## forwards when the midfield is already covered, never both at once.
func position_needs() -> Dictionary:
	return slot_shortfall(role_pairs_for(user_club), position_targets())


## The match-day shape a list must be able to field: the ground positions,
## one ruck among them (director, 2026-11-26: "make 1 ruckman the required rule").
static func match_day_targets() -> Dictionary:
	var out := {}
	for slot in Ratings.GROUND_SLOTS:
		out[str(slot[0])] = int(slot[1])
	return out


## One answer per position for your list, every player counted in one spot
## only (slot_shortfall): {role: {"count": primary players, "short": spots of
## the match-day shape still unfilled, "light": spots short of a full list's
## depth beyond that (national draft guidance)}}.
func position_status() -> Dictionary:
	var pairs := role_pairs_for(user_club)
	var must := slot_shortfall(pairs, match_day_targets())
	var depth := slot_shortfall(pairs, position_targets())
	var counts := role_counts()
	var out := {}
	for role in ["RUCK", "MID", "DEF", "FWD"]:
		var short := maxi(0, int(must.get(role, 0)))
		out[role] = {"count": int(counts.get(role, 0)), "short": short,
				"light": 0 if short > 0 else maxi(0, int(depth.get(role, 0)))}
	return out


## A position's state in a word or two: "short 2" (the match-day side cannot
## be fielded), "need 1" for rucks, "light 3" (below a full list's depth),
## or "covered".
static func need_word(st: Dictionary, role: String) -> String:
	var short := int(st.get("short", 0))
	if short > 0:
		return ("need %d" if role == "RUCK" else "short %d") % short
	var light := int(st.get("light", 0))
	if light > 0:
		return "light %d" % light
	return "covered"


## A position's players in football words, for a count of n.
static func role_noun(role: String, n: int) -> String:
	var one := {"RUCK": "ruck", "MID": "midfielder", "DEF": "defender", "FWD": "forward"}
	var word: String = one.get(role, role.to_lower())
	return word if n == 1 else word + "s"


## Where the finished list still cannot field the match-day side, in words:
## "6 defenders" or "6 defenders, 2 forwards" ("" when no position is short).
func short_positions() -> String:
	var status := position_status()
	var parts: Array[String] = []
	for role in ["RUCK", "MID", "DEF", "FWD"]:
		var short := int((status[role] as Dictionary)["short"])
		if short > 0:
			parts.append("%d %s" % [short, role_noun(role, short)])
	return ", ".join(parts)


## Why a finished list cannot start the season, in one sentence ("" when it
## can): the same three tests as is_valid(), said in the order a manager
## would count them.
func invalid_reason() -> String:
	if intake_mode or is_valid():
		return ""
	if count() != target_size:
		return "We have %d of %d players." % [count(), target_size]
	if spent() > budget:
		return "We're %s over the salary cap." % Contracts.money(spent() - budget)
	return "We have no ruck. Every list needs one."


## [[role, role2], ...] for everyone on `code`'s list (kept players too).
func role_pairs_for(code: String) -> Array:
	var out: Array = []
	if intake_mode:
		out.append_array(existing_roles.get(code, []))
	var arr: Array = list()
	if league_mode:
		arr = club_lists.get(code, []) as Array
	for p in arr:
		out.append([str(p["role"]), str(p.get("role2", ""))])
	return out


## Players who can play each role, primary or secondary. A dual-position
## player counts in both, so these do not add up to the list size (the
## primary counts, role_counts(), do).
func role_coverage() -> Dictionary:
	var out := {"RUCK": 0, "MID": 0, "DEF": 0, "FWD": 0}
	for pair in role_pairs_for(user_club):
		for role in out:
			if str(pair[0]) == role or str(pair[1]) == role:
				out[role] = int(out[role]) + 1
	return out


## Shortfall per role when `pairs` ([[role, role2], ...]) fill `targets`
## ({role: spots}), one spot per player, as many spots as possible (a small
## bipartite matching). Deterministic.
static func slot_shortfall(pairs: Array, targets: Dictionary) -> Dictionary:
	var slots: Array = []
	for role in ["RUCK", "MID", "DEF", "FWD"]:
		for i in range(int(targets.get(role, 0))):
			slots.append(role)
	var holder: Array = []
	holder.resize(slots.size())
	holder.fill(-1)
	for pi in range(pairs.size()):
		_match_player(pi, pairs, slots, holder, {})
	var out := {}
	for role in targets:
		out[role] = int(targets[role])
	for si in range(slots.size()):
		if int(holder[si]) >= 0:
			out[slots[si]] = int(out[slots[si]]) - 1
	return out


## One step of matching players to position slots: finds a slot for player `pi`'s position or second position, moving an earlier holder elsewhere when it can. True when he gets one.
static func _match_player(pi: int, pairs: Array, slots: Array, holder: Array, seen: Dictionary) -> bool:
	var pair: Array = pairs[pi]
	for si in range(slots.size()):
		if seen.has(si) or (str(pair[0]) != str(slots[si]) and str(pair[1]) != str(slots[si])):
			continue
		seen[si] = true
		if int(holder[si]) < 0 or _match_player(int(holder[si]), pairs, slots, holder, seen):
			holder[si] = pi
			return true
	return false


## Whether `code` can afford `p`: the intake pick wage within its room, or his price within its usable cap.
func _can_afford_for(code: String, p: Dictionary) -> bool:
	if intake_mode:
		return pick_wage() <= room_left(code)
	return price_for(code, p) <= usable_cap_for(code)


## Intake: the first-year wage of the pick on the clock (Contracts.draftee_deal
## pays him this at the draft's close).
func pick_wage() -> int:
	return Contracts.draftee_salary(pick_index + 1, room_year if room_year > 0 else Contracts.money_year)


## Intake: the cap room `code` has left tonight (no limit when unchecked).
func room_left(code: String) -> int:
	if not club_room.has(code):
		return 999999999
	return int(club_room[code]) - int(room_spent.get(code, 0))


## What a club can spend on its next pick: the cap it has left, less enough to
## fill every other place it still has to fill at what those places will
## really cost. Reserving 1 a spot (the old rule) painted clubs into a
## corner: the 2026 pool has no $1 players, so a club with $1 left for its
## last spot could never finish the draft.
func usable_cap_for(code: String) -> int:
	return budget - spent_for(code) - reserve_for(code)


## The cap a club must keep for the places after its next pick.
func reserve_for(code: String) -> int:
	var slots_after := maxi(0, target_size - count_for(code) - 1)
	return int(ceil(float(slots_after) * _reserve_per_spot()))


## The pick _reserve_cache was worked out at.
var _reserve_at := -1
## The last per-spot reserve _reserve_per_spot worked out.
var _reserve_cache := float(Contracts.senior_min(GameDB.START_YEAR))


## The average price of the cheapest players still available, taking as many
## as the league still has list spots to fill. Rebuilt once per pick.
func _reserve_per_spot() -> float:
	if intake_mode:
		return float(Contracts.senior_min(GameDB.START_YEAR))
	if _reserve_at == pick_index:
		return _reserve_cache
	_reserve_at = pick_index
	var open := 0
	for code in clubs:
		open += maxi(0, target_size - count_for(code))
	var values: Array = []
	for q in pool:
		if not picked.has(str(q["id"])):
			values.append(cost_of(q))
	values.sort()
	var n := mini(open, values.size())
	if n <= 0:
		_reserve_cache = float(Contracts.senior_min(GameDB.START_YEAR))
		return _reserve_cache
	var total := 0
	for i in range(n):
		total += int(values[i])
	_reserve_cache = maxf(float(Contracts.senior_min(GameDB.START_YEAR)), float(total) / float(n))
	return _reserve_cache


## The rival's pick. `why` is filled with a reason code for each prospect in
## `wanted` it passed on, or took (P-18): the branch below that ruled him
## out, or what his score lost on against the pick (_why_scored).
func _best_ai_pick(code: String, why := {}) -> Dictionary:
	var scan := _pass_begin(code, why)
	_pass_run(scan, -1)
	return _pass_end(scan)


# A club weighing the pool for one pick, as a pass that can stop part way and
# carry on (rivals_step makes a pick across frames; _best_ai_pick in one go):
# {code, why, usable, forced, watch, mine, scored, best, best_score, k (the
# next pool index), terms}. One club's view of each position (need,
# replacement, the edge's weight) does not change while it weighs the pool,
# so it is worked out once per position (terms), not once per player.
## Starts a club's pass over the pool (see the comment above): its usable cap, the position it is forced to take, and empty results.
func _pass_begin(code: String, why: Dictionary) -> Dictionary:
	_refresh_ai_cache()   # the terms read it: brought up to this pick first
	var forced := _forced_role(code)
	var third := forced == "" and _third_ruck_due(code)
	return {"code": code, "why": why, "usable": usable_cap_for(code),
			"forced": "RUCK" if third else forced, "forced_main": third,
			"watch": AiReasons.enabled and not wanted().is_empty(),
			"mine": code == user_club and user_max_age > 0, "scored": {}, "best": {},
			"best_score": -INF, "k": 0, "terms": {}}


## Turns on the per-position terms store for a pass's club.
func _terms_in(scan: Dictionary) -> void:
	_refresh_ai_cache()
	_terms = scan["terms"]
	_terms_code = str(scan["code"])
	_terms_on = true


## Turns off and clears the per-position terms store.
func _terms_out() -> void:
	_terms_on = false
	_terms = {}


## `code`'s score for every prospect in the class, taken or not: {id: score}.
## Its view of each position is worked out once, as in a pass: once per
## prospect made each draft-night read scout the whole class over and over.
func class_scores(code: String) -> Dictionary:
	_terms_in({"code": code, "terms": {}})
	var out := {}
	for p in pool:
		out[str(p["id"])] = float(_ai_score(code, p))
	_terms_out()
	return out


## Weigh the pool on from the pass's place until it is all read (true) or
## the clock passes `until_usec` (false; -1: no limit).
func _pass_run(scan: Dictionary, until_usec: int) -> bool:
	_terms_in(scan)
	var code := str(scan["code"])
	var why: Dictionary = scan["why"]
	var scored: Dictionary = scan["scored"]
	var usable := int(scan["usable"])
	var forced_role := str(scan["forced"])
	var forced_main := bool(scan.get("forced_main", false))
	var watch := bool(scan["watch"])
	var mine := bool(scan["mine"])
	var best: Dictionary = scan["best"]
	var best_score := float(scan["best_score"])
	var k := int(scan["k"])
	var n := pool.size()
	while k < n:
		if until_usec >= 0 and k % 16 == 0 and k > int(scan["k"]) and Time.get_ticks_usec() >= until_usec:
			break
		var p: Dictionary = pool[k]
		k += 1
		var id := str(p["id"])
		if picked.has(id):
			continue
		if mine and too_old_for_user(p):
			continue
		if forced_role != "" and not (str(p["role"]) == forced_role if forced_main
				else Ratings.plays_role(p, forced_role)):
			if watch and wanted().has(id):
				why[id] = "draft_must_ruck"
			continue
		var salary := price_for(code, p)
		if salary > usable:
			if watch and wanted().has(id):
				why[id] = "draft_cap"
			continue
		# A fourth ruck: no use to this club, in either draft. A need of 0
		# alone is not enough late in a League Draft, where the players left
		# score below 0 and his 0 would beat them (or his second position
		# would carry him on).
		if str(p["role"]) == "RUCK" and (_intake_ruck_need(code, p) if intake_mode
				else float(_role_terms(code, "RUCK")[0])) <= 0.0:
			if watch and wanted().has(id):
				why[id] = "draft_ruck_full"
			continue
		# The parts of his score only for a prospect you opened (P-18 reasons;
		# _why_scored works out the pick's own).
		var detail = {} if watch and wanted().has(id) else null
		var score := _ai_score(code, p, detail, salary)
		if detail != null:
			scored[id] = [score, detail]
		if score > best_score:
			best_score = score
			best = p
	scan["best"] = best
	scan["best_score"] = best_score
	scan["k"] = k
	_terms_out()
	return k >= n


## The pass's pick once the pool is read ({} when nobody fits).
func _pass_end(scan: Dictionary) -> Dictionary:
	# Down to as many list spots as sons no club bid on: this is the club's
	# last pick for one of them (real AFL rule), whoever else it rated.
	var son := _unclaimed_tie(str(scan["code"]))
	var ruck := str(scan["forced"])
	if ruck != "" and not son.is_empty() and not (str(son["role"]) == ruck if bool(scan.get("forced_main", false))
			else Ratings.plays_role(son, ruck)):
		son = {}   # the list's one ruck comes first
	if not son.is_empty() and open_spots(str(scan["code"])) <= _unclaimed_ties(str(scan["code"])) \
			and _can_afford_for(str(scan["code"]), son):
		return son
	_terms_in(scan)
	var code := str(scan["code"])
	var why: Dictionary = scan["why"]
	var scored: Dictionary = scan["scored"]
	var watch := bool(scan["watch"])
	var mine := bool(scan["mine"])
	var forced_role := str(scan["forced"])
	var best: Dictionary = scan["best"]
	var best_score := float(scan["best_score"])
	var first := _preview_first_for(code)
	if not first.is_empty():
		best = first
	# If a forced role cannot be filled, or a League Draft club has only fourth
	# rucks left to choose from, keep the draft moving with the best affordable
	# player: a full list comes first. This should be rare, but protects small
	# custom datasets.
	if best.is_empty() and (forced_role != "" or not intake_mode):
		for p in pool:
			var id := str(p["id"])
			if picked.has(id):
				continue
			if mine and too_old_for_user(p):
				continue
			if not _can_afford_for(code, p):
				continue
			var detail := {}
			var fallback_score := _ai_score(code, p, detail)
			if watch and wanted().has(id):
				why.erase(id)  # the forced role no longer ruled him out
				scored[id] = [fallback_score, detail]
			if fallback_score > best_score:
				best_score = fallback_score
				best = p
	if watch and not best.is_empty():
		_why_scored(code, best, best_score, scored, why)
	_terms_out()
	return best


## The draft preview's first name when `code` takes him with the pick on the
## clock, {} otherwise. Your club's picks are never read here.
func _preview_first_for(code: String) -> Dictionary:
	if preview_first == "" or not intake_mode or pick_index >= EARLY_PICKS or picked.has(preview_first):
		return {}
	var p := _pool_player(preview_first)
	if p.is_empty() or not _can_call(code, p, 0):
		return {}
	var picks := {code: 1}   # picks each club makes before the one weighed
	for k in range(pick_index + 1, mini(EARLY_PICKS, pick_sequence.size())):
		var c := str(pick_sequence[k])
		if _can_call(c, p, int(picks.get(c, 0))):
			return {}
		picks[c] = int(picks.get(c, 0)) + 1
	return p


## Whether a rival could take `p` after `before` more picks of its own: room on
## the list and under the cap, no ruck it has to take, and not out of the draft.
func _can_call(code: String, p: Dictionary, before: int) -> bool:
	return code != user_club and not passed_clubs.has(code) \
			and open_spots(code) - before > _unclaimed_ties(code) \
			and count_for(code) + before < pick_limit(code) \
			and _forced_role(code) == "" and _can_afford_for(code, p)


## Each pool player's _worth, by his index in the pool (League Draft: it does
## not change during the draft, and the rival AI reads it at every pick).
## Static and kept per draft, so a save never holds it.
func _pool_worths() -> PackedFloat64Array:
	if _worths_of != get_instance_id() or _worths.size() != pool.size() or _worths_horizon != horizon_value:
		_worths_of = get_instance_id()
		_worths_horizon = horizon_value
		_worths = PackedFloat64Array()
		for p in pool:
			_worths.append(_worth(p))
	return _worths


static var _worths := PackedFloat64Array()
static var _worths_of := 0
static var _worths_horizon := true


## Reason codes for the wanted prospects that were scored: the pick itself
## ("draft_took_need" when it filled an open starting spot, else
## "draft_took_best"), and for the rest the part of the score they lost on.
func _why_scored(code: String, best: Dictionary, best_score: float, scored: Dictionary, why: Dictionary) -> void:
	var bid := str(best["id"])
	var bd := {}
	if scored.has(bid):
		bd = scored[bid][1]
	else:
		_ai_score(code, best, bd)
	for id in scored:
		var d: Dictionary = scored[id][1]
		if id == bid:
			why[id] = "draft_took_need" if float(d.get("need", 0.0)) >= 1.0 else "draft_took_best"
		elif bool(d.get("second_star", false)):
			# The rule turns on his rating and their ruck's: say so only when
			# the board shows the coach both; otherwise only what is plain.
			why[id] = "draft_first_ruck" if _first_ruck_public(code, scored_player(id)) else "draft_preferred"
		elif float(d.get("need", 0.0)) <= 0.0 and str(d.get("role", "")) == "RUCK":
			why[id] = "draft_ruck_full"
		elif float(d.get("need_list", 0.0)) < float(bd.get("need_list", 0.0)):
			why[id] = "draft_stocked"
		elif float(scored[id][0]) + float(d.get("penalty", 0.0)) - float(bd.get("penalty", 0.0)) > best_score:
			why[id] = "draft_price"
		else:
			why[id] = "draft_preferred"


## The prospect `id` from the pool (for a reason's check), or {}.
func scored_player(id: String) -> Dictionary:
	return _pool_player(id)


## True when the board shows the coach exact ratings for `p` and for every
## first-choice ruck on `code`'s list: only then may a reason rest on them.
func _first_ruck_public(code: String, p: Dictionary) -> bool:
	if p.is_empty() or bool(user_view(p)["scouted"]):
		return false
	for q in club_lists.get(code, []):
		if str(q["role"]) == "RUCK" and int(Rating.ovr(q)) >= RUCK_FIRST_CHOICE and bool(user_view(q)["scouted"]):
			return false
	return true


## "RUCK" when the club has no ruck and has no more open places than rucks it needs (and, in the intake, a ruck is left in the pool); "" otherwise.
func _forced_role(code: String) -> String:
	var counts := role_counts_for(code)
	# One ruck on every list (director, 2026-11-26: "make 1 ruckman the required
	# rule"), at the National Draft too: the kept list counts, and the places
	# left are the list's open spots tonight. A class with no ruck left in it
	# forces nothing.
	var rucks_needed := maxi(0, 1 - int(counts["RUCK"]))
	if rucks_needed == 0:
		return ""
	var slots_left := open_spots(code) if intake_mode else target_size - count_for(code)
	if slots_left > rucks_needed:
		return ""
	if intake_mode and not _unpicked_plays("RUCK"):
		return ""
	return "RUCK"


## Someone still in the pool can play `role` (first or second position).
func _unpicked_plays(role: String) -> bool:
	for p in pool:
		if not picked.has(str(p["id"])) and Ratings.plays_role(p, role):
			return true
	return false


## True when this rival club must take a third ruck now (League Draft). Nearly
## the whole pool is drafted and no club takes a fourth ruck, so the rucks left
## beyond the few players who go undrafted must find a list among the clubs
## still under three. When those rucks fill every such spot, a club under three
## takes its rucks once its list has no other place to spare. Example: the 2026
## league is 669 players, 50 of them rucks, and 666 are drafted (37 a club): 3
## go undrafted. With 6 rucks left, 3 must still be drafted; once the clubs
## under three rucks have only 3 places left between them, each of those clubs
## takes a ruck with the place it has left.
func _third_ruck_due(code: String) -> bool:
	if intake_mode or not league_mode or code == user_club:
		return false
	var slots_left := target_size - count_for(code)
	var my_room := mini(3 - int(role_counts_for(code)["RUCK"]), slots_left)
	if my_room <= 0 or slots_left > my_room:
		return false
	var left := 0
	var rucks_left := 0
	for p in pool:
		if picked.has(str(p["id"])):
			continue
		left += 1
		if str(p["role"]) == "RUCK":
			rucks_left += 1
	var must_go := rucks_left - (left - (pick_sequence.size() - pick_index))
	if must_go <= 0:
		return false
	var room := 0
	for c in clubs:
		if str(c) == user_club:
			continue
		room += maxi(0, mini(3 - int(role_counts_for(str(c))["RUCK"]), target_size - count_for(str(c))))
	return must_go >= room


# ---------------------------------------------------------------------------
# Rival AI: value over replacement
# ---------------------------------------------------------------------------
## How a rival club values a player:
##
##   worth        his rating blended with his potential. The career draft
##                builds for this season (25% POT); the national draft builds
##                for the years ahead (65% POT).
##   over repl.   worth minus the best player the club can still expect in
##                that position at its next pick. Positions that run dry
##                (good rucks, key forwards) are worth more early; a deep
##                position can wait.
##   need         an open starting slot counts in full, depth up to a
##                balanced list counts 60%, surplus 20%.
##   cap          a player priced above the club's remaining budget per open
##                list spot is marked down.
##
## A player with a second position is valued in both (the second at 85%).
const AI_VORP_WEIGHT := 1.5
## A scarce position is a reason to reach, not to take the 4th-best player
## first: the edge over replacement counts for at most this much (OVR points).
const AI_VORP_CAP := 7.2
## Average cap left per open list spot below which a pick is marked down,
## expressed on Contracts.salary_score's old 1-10-equivalent scale.
const AI_CAP_FLOOR := 3.0
## The career draft's share of potential in a player's worth (see the comment above AI_VORP_WEIGHT).
const AI_POT_WEIGHT_LEAGUE := 0.25
## The national draft's share of potential in a player's worth.
const AI_POT_WEIGHT_INTAKE := 0.65
## Share of a balanced list by position: 11 mids, 12 defenders, 12 forwards
## of a 37 - list depth for the 6-6-6 match-day shape, the back and forward
## lines running a little deep (rucks: two in the career draft, ~8% of a
## list at the intake).
const AI_LIST_SHARE := {"RUCK": 0.08, "MID": 0.30, "DEF": 0.33, "FWD": 0.33}

## Scarcity is a reason to reach late, not at the top: the edge over
## replacement counts in full from the third round and not at all at the
## first pick, in both drafts (row 37, director 2026-11-03), so a club takes
## the best player early and reaches for a thin position late.
const AI_VORP_FULL_ROUNDS := 2
## One ruck plays at a time and good ones are few, so in the League Draft a
## ruck's edge over the next one counts in full a round sooner (still nothing
## at the first pick): the best ruck under 30 goes by pick 36 (director,
## 2026-10-07), which the ratings against each position (row 200) put at risk.
const AI_VORP_FULL_ROUNDS_RUCK := 1
## In the League redraft a ruck's edge over the next one counts at least this
## much from the first pick: with many good rucks that edge is small, and the
## best ruck under 30 (Xerri, 90) went at pick 40 (director, 2026-12-04:
## "Build both fixes"). Counting it in full put 5 to 7 rucks in round one.
const AI_VORP_RUCK_FLOOR := 0.5


## The weight on the edge over replacement at the pick on the clock: nothing at the first pick, rising to full over AI_VORP_FULL_ROUNDS rounds (rucks in the League Draft over AI_VORP_FULL_ROUNDS_RUCK). Full with no clubs.
func _vorp_weight(_code := "", role := "") -> float:
	if clubs.is_empty():
		return AI_VORP_WEIGHT
	var rounds := AI_VORP_FULL_ROUNDS_RUCK if role == "RUCK" and not intake_mode else AI_VORP_FULL_ROUNDS
	var ramp := float(pick_index) / float(clubs.size() * rounds)
	if role == "RUCK" and not intake_mode:
		ramp = maxf(ramp, AI_VORP_RUCK_FLOOR)
	return AI_VORP_WEIGHT * clampf(ramp, 0.0, 1.0)


## National Draft (row 37): the edge over replacement counts for at most this
## much, and a covered position keeps this share of a prospect's worth (need
## only tips near-equals). Every club drafts this way, the user's "Pick for
## me" and sim-through picks included (director, 2026-11-03).
const AI_INTAKE_VORP_CAP := 3.6
## The share a national draft prospect keeps at a position the club has covered (see the comment above AI_INTAKE_VORP_CAP; read through _intake_covered).
const AI_INTAKE_COVERED := 0.97


## The most the edge over replacement may count in this draft.
func _vorp_cap(_code := "") -> float:
	return AI_INTAKE_VORP_CAP if intake_mode else AI_VORP_CAP


## The covered-position share in the national draft (AI_INTAKE_COVERED, the same for every club).
func _intake_covered(_code: String) -> float:
	return AI_INTAKE_COVERED


## The pick _ai_avail and _ai_share were worked out at.
var _ai_cache_at := -1
## Position -> the worths of players still there, best first.
var _ai_avail := {}      # role -> worths of available players, best first
## Position -> its share of what the league still needs.
var _ai_share := {}      # role -> share of the league's remaining demand


## A club's scouting multiplier, 1.0 when not set and never below 0.25.
func scouting_mult_for(code: String) -> float:
	return maxf(0.25, float(scouting_mults.get(code, 1.0)))


## `detail`, when given, is filled with the parts of the winning position's
## score: {"role", "need", "second_star", "penalty"} (P-18 reasons).
func _ai_score(code: String, p: Dictionary, detail = null, salary := -1) -> float:
	_refresh_ai_cache()
	var base: float
	var err: float
	if league_mode and not intake_mode and code != user_club:
		var view := _rival_view(code, p)
		base = view[0]
		err = view[1]
	else:
		base = DraftScouting.scouted_worth(p, code, seed, AI_POT_WEIGHT_INTAKE,
				scouting_mult_for(code)) if intake_mode else _club_worth(code, p)
		err = _eval_error(code, p)
	var best := -INF
	var role1 := str(p["role"])
	var role2 := str(p.get("role2", ""))
	var cap := _vorp_cap(code)
	# His position, then his second one at 0.85.
	for j in (2 if role2 != "" and role2 != role1 else 1):
		var role := role1 if j == 0 else role2
		var t := _role_terms(code, role)
		var need: float = t[0]
		if role == "RUCK" and intake_mode:
			need = _intake_ruck_need(code, p)
		var second_star := false
		if role == "RUCK" and bool(t[4]) and int(Rating.ovr(p)) >= RUCK_FIRST_CHOICE:
			# One ruck plays at a time: a club with its first-choice ruck
			# looks for a second, not another star to sit behind him.
			need *= SECOND_STAR_RUCK
			second_star = true
		# A club's own opinion counts in full for a starting spot it is
		# filling; for depth and surplus picks it leans on the consensus.
		var worth := base + err * need
		var over := minf(cap, worth - float(t[1]))
		# The score multiplies the worth, so it reads the part above
		# Rating.SCALE_ZERO (the 12 Dec rescale left every pick as it was).
		var s := (worth - Rating.SCALE_ZERO + float(t[2]) * over) * need * (1.0 if j == 0 else 0.85)
		if s > best and detail is Dictionary:
			detail["role"] = role
			detail["need"] = need
			detail["need_list"] = float(t[3])
			detail["second_star"] = second_star
		best = maxf(best, s)
	var penalty := _cap_penalty(code, p, salary)
	if detail is Dictionary:
		detail["penalty"] = penalty
	return best - penalty


## A rival club's worth of a player and its opinion of him (_club_worth,
## _eval_error) in the League Draft: both fixed for the whole draft by its seed,
## the club and the player, so worked out once, not at every one of its picks.
## Static and kept per draft, so a save never holds it.
func _rival_view(code: String, p: Dictionary) -> Array:
	if _views_of != get_instance_id() or _views_horizon != horizon_value:
		_views_of = get_instance_id()
		_views_horizon = horizon_value
		_rival_views.clear()
	var key := code + "|" + str(p["id"])
	var v: Array = _rival_views.get(key, [])
	if v.is_empty():
		v = [_club_worth(code, p), _eval_error(code, p)]
		_rival_views[key] = v
	return v


static var _rival_views := {}
static var _views_of := 0
static var _views_horizon := true


## While a club weighs the pool (_best_ai_pick): its terms for each position,
## role -> [need, replacement, edge weight, need by count, has a first-choice
## ruck] for club _terms_code. Empty and off otherwise; static, so a save never
## holds it.
static var _terms := {}
static var _terms_on := false
static var _terms_code := ""


## A club's terms for a position: [need, replacement, edge weight, need by count, has a first-choice ruck], kept for the pass while the store is on.
func _role_terms(code: String, role: String) -> Array:
	if _terms_on and code == _terms_code and _terms.has(role):
		return _terms[role]
	var t := [_need_weight(code, role), _replacement(code, role), _vorp_weight(code, role),
			_need_by_count(code, role), _has_first_ruck(code)]
	if _terms_on and code == _terms_code:
		_terms[role] = t
	return t


# ---------------------------------------------------------------------------
# Rival AI: club-specific player evaluation
# ---------------------------------------------------------------------------
## Recruiting departments disagree. In the career draft every rival club
## sees each player through its own scouting opinion: the worth above plus a
## fixed error that belongs to that club and that player, weighted by how
## much the club needs him (full for an open starting spot, less for depth,
## little for surplus - late-draft depth picks follow the consensus). The
## opinion is zero-mean (no club is told to over- or under-rate everyone), and clubs
## differ in how sharp their scouting is: each club's error SD is drawn from
## [AI_EVAL_SD_MIN, AI_EVAL_SD_MAX] rating points. Everything derives from
## the draft seed, so a draft replays identically, the opinion never changes
## mid-draft, and a saved draft needs no extra state.
##
## It only steers rival clubs' choices. Ratings, the board, the cap and your
## club's picks are untouched (your club gets no error), and the intake
## draft keeps its shared valuation. Calibrated with the drafted-league
## harness: docs/DRAFT_EVALUATION.md.
const AI_EVAL_SD_MIN := 0.72
## The widest a club's scouting error can be, in rating points (see the comment above AI_EVAL_SD_MIN).
const AI_EVAL_SD_MAX := 3.6
## Errors are capped at this many of the club's SDs, so no club rates a
## fringe player as a star.
const AI_EVAL_CLAMP := 2.5


## How sharp this club's scouting is: its error SD in rating points.
func club_eval_sd(code: String) -> float:
	var span := _eval_sd_range()
	var u := _hash01("%d|eval-sd|%s" % [seed, code])
	return lerpf(float(span[0]), float(span[1]), u)


## This club's opinion of the player, minus the shared worth. 0 for your club
## and outside the career draft.
func _eval_error(code: String, p: Dictionary) -> float:
	if intake_mode or not league_mode:
		return 0.0
	# Your club's opinion is your recruiters' read (row T1.R26 L1, director
	# 2026-11-10: "everything follows the read"), so Pick for me and your price
	# see what you see.
	if code == user_club:
		return float(int(user_view(p)["overall_mid"]) - int(Rating.ovr(p, 64)))
	var sd := club_eval_sd(code)
	if sd <= 0.0:
		return 0.0
	var key := "%d|eval|%s|%s" % [seed, code, str(p["id"])]
	# Box-Muller from two independent hashes of the key.
	var u1 := maxf(1e-9, _hash01("a|" + key))
	var u2 := _hash01("b|" + key)
	var z := sqrt(-2.0 * log(u1)) * cos(TAU * u2)
	return clampf(z, -AI_EVAL_CLAMP, AI_EVAL_CLAMP) * sd * _eval_certainty(p)


## Clubs agree more about the league's proven best: at the consensus top the
## opinion counts AI_EVAL_TOP_SHARE of itself, rising to full by
## AI_EVAL_FULL_RANK. Below that - where most of a list is built and where
## sharper scouting separates clubs - nothing changes.
const AI_EVAL_TOP_SHARE := 0.30
## The consensus rank from which a club's opinion counts in full (see the comment above AI_EVAL_TOP_SHARE).
const AI_EVAL_FULL_RANK := 90
## player id -> his rank in the pool by what he has shown, built on first use.
var _consensus_rank := {}


## How much of a club's opinion counts for this player: AI_EVAL_TOP_SHARE at the top of the consensus, rising to full by AI_EVAL_FULL_RANK.
func _eval_certainty(p: Dictionary) -> float:
	if _consensus_rank.is_empty():
		# Clubs agree on what a player has shown, not on what he is worth to
		# them: with horizons, a 35-year-old star is still read exactly.
		var shown := func(p: Dictionary) -> float:
			return float(Rating.ovr(p)) if league_mode and not intake_mode and horizon_value else _worth(p)
		var by_worth := pool.duplicate()
		by_worth.sort_custom(func(a, b):
			if not is_equal_approx(shown.call(a), shown.call(b)):
				return shown.call(a) > shown.call(b)
			return str(a["id"]) < str(b["id"]))
		for i in range(by_worth.size()):
			_consensus_rank[str(by_worth[i]["id"])] = i + 1
	var rank := int(_consensus_rank.get(str(p["id"]), AI_EVAL_FULL_RANK))
	return lerpf(AI_EVAL_TOP_SHARE, 1.0, clampf(float(rank - 1) / float(AI_EVAL_FULL_RANK - 1), 0.0, 1.0))


## The range a club's scouting error is drawn from: [AI_EVAL_SD_MIN, AI_EVAL_SD_MAX].
func _eval_sd_range() -> Array:
	return [AI_EVAL_SD_MIN, AI_EVAL_SD_MAX]


# ---------------------------------------------------------------------------
# What your club sees
# ---------------------------------------------------------------------------
## Your recruiters are an average club's: the middle of the rival range,
## sharper or blunter with the recruiting budget.
const USER_EVAL_SD := 2.16


## A player as your club sees him: {"scouted", "overall", "potential" (each
## [low, high]), "overall_mid", "potential_mid"}. A National Draft prospect
## is a scouting projection; in the League Draft a player you have not
## drafted is your recruiters' read, as every rival club has its own; your
## own picks are known exactly. The player underneath never changes.
func user_view(p: Dictionary) -> Dictionary:
	var ov := int(Rating.ovr(p, 64))
	var pot := maxi(ov, int(p.get("potential", ov)))
	if intake_mode and bool(p.get("projected", false)):
		var proj := DraftScouting.projection(p, user_club, seed, scouting_mult_for(user_club))
		proj["scouted"] = true
		return proj
	if not league_mode or intake_mode or drafted_by(str(p["id"])) == user_club:
		return {"scouted": false, "overall": [ov, ov], "potential": [pot, pot],
				"overall_mid": ov, "potential_mid": pot}
	var sd := USER_EVAL_SD * scouting_mult_for(user_club) * _eval_certainty(p)
	var ov_mid := clampi(int(round(float(ov) + _user_error(p, "ovr") * sd)), 1, 99)
	# POT reads tightened (director, 2026-10-07): wide reads made elite talent
	# look common. The read's miss is no bigger than OVR's, and the window is
	# a point either side wider than OVR's.
	var pot_mid := clampi(int(round(float(pot) + _user_error(p, "pot") * sd)), ov_mid, 99)
	var half := maxi(1, int(round(sd * 0.7)))
	return {"scouted": true, "overall": [maxi(1, ov_mid - half), mini(99, ov_mid + half)],
			"potential": [maxi(ov_mid, pot_mid - half - 1), mini(99, pot_mid + half + 1)],
			"overall_mid": ov_mid, "potential_mid": pot_mid}


## What `code` pays for him: his true salary, the same for every club at
## every scouting level. In Redraft mode's initial redraft every salary is
## clear, never blurred by scout prowess (director 2026-11-10: "in redraft mode
## the salaries shouldnt be obscured by scout prowess ... all salaries must be
## clear"). Row T1.R26 L1 (everything follows the read) still moves what you
## see of his ratings, traits and Pick for me; never his salary.
func price_for(_code: String, p: Dictionary) -> int:
	if not _run_memo_on:
		return cost_of(p)
	var id := str(p["id"])
	if not _run_memo.has(id):
		_run_memo[id] = cost_of(p)
	return int(_run_memo[id])


## His salary in the opening season's dollars (the budget's year,
## compute_budget): Legacy mode prices a 1990 draft in 1990 dollars.
static func cost_of(p: Dictionary) -> int:
	return Contracts.pay(Ratings.value_of(p), GameDB.START_YEAR)


## Your price for him (price_for your club).
func price(p: Dictionary) -> int:
	return price_for(user_club, p)


## A player as your scouts see him (row T1.R26 L1, "everything follows the
## read"): every rating moved by the read's miss on his OVR, so his strengths,
## traits and full ratings miss exactly as often as the OVR range does. The
## miss is moved in the points of his weighted sum (Rating.unstretch), so the
## copy reads the scouts' OVR to within the point a whole-number shift allows:
## a read of 82 on an 80 (a Midfielder, slope 0.828) moves every rating up
## 2.4, to 2.
## Only what you see uses it; the player underneath never changes. `p` itself
## when your read of him is exact.
## A National Draft prospect's skills each miss by an error of their own, and
## still make the OVR your scouts read (DraftScouting.read_skills).
func scouted_copy(p: Dictionary) -> Dictionary:
	var view := user_view(p)
	if not bool(view["scouted"]) or not p.has("attr"):
		return p
	if intake_mode and bool(p.get("projected", false)):
		var q := DraftScouting.seen_copy(p, user_club, seed, scouting_mult_for(user_club))
		q["overall"] = int(view["overall_mid"])
		return q
	var shift := Rating.unstretch(float(int(view["overall_mid"])), Rating.apos_of(p)) - Rating.unstretch(float(int(Rating.ovr(p, 64))), Rating.apos_of(p))
	var c := p.duplicate(true)
	var attr: Dictionary = c["attr"]
	for k in attr.keys():
		var moved := clampf(float(attr[k]) + shift, 1.0, 99.0)
		attr[k] = roundi(moved) if typeof(attr[k]) == TYPE_INT else moved
	c["overall"] = int(view["overall_mid"])
	c["potential"] = int(view["potential_mid"])
	return c


## user_view for a whole board at once, by id, so a sort reads each once.
func _views(players: Array) -> Dictionary:
	var out := {}
	for p in players:
		out[p["id"]] = user_view(p)
	return out


## A standard-normal draw fixed per draft, player and stat: your read of him
## does not change while you look at him.
func _user_error(p: Dictionary, what: String) -> float:
	var key := "%d|user|%s|%s" % [seed, str(p["id"]), what]
	var u1 := maxf(1e-9, _hash01("a|" + key))
	var u2 := _hash01("b|" + key)
	return clampf(sqrt(-2.0 * log(u1)) * cos(TAU * u2), -AI_EVAL_CLAMP, AI_EVAL_CLAMP)


## A uniform [0, 1) from a string: its hash, avalanched (murmur3 finaliser)
## so near-identical keys give unrelated values.
static func _hash01(key: String) -> float:
	var h := key.hash() & 0xFFFFFFFF
	h ^= h >> 16
	h = (h * 0x85ebca6b) & 0xFFFFFFFF
	h ^= h >> 13
	h = (h * 0xc2b2ae35) & 0xFFFFFFFF
	h ^= h >> 16
	return float(h & 0xFFFFFF) / float(0x1000000)


## A player's shared worth: his building-horizon worth in the League Draft, otherwise his rating blended with his potential (AI_POT_WEIGHT_LEAGUE or AI_POT_WEIGHT_INTAKE).
func _worth(p: Dictionary) -> float:
	if league_mode and not intake_mode and horizon_value:
		return horizon_worth(p, "build")
	var ov := float(Rating.ovr(p))
	var pot := maxf(ov, float(p.get("potential", ov)))
	var w := AI_POT_WEIGHT_INTAKE if intake_mode else AI_POT_WEIGHT_LEAGUE
	return ov * (1.0 - w) + pot * w


## A club's own view of a player's worth: its horizon in the League Draft.
func _club_worth(code: String, p: Dictionary) -> float:
	if league_mode and not intake_mode and horizon_value:
		return horizon_worth(p, club_horizon(code))
	return _worth(p)


# ---------------------------------------------------------------------------
# League Draft: a club's horizon (director's PC playtest, 2026-10-07)
# ---------------------------------------------------------------------------
## A player is worth the seasons he will give, not his rating today alone:
## his expected rating each coming season (Potential.outlook), above what a
## club could find anywhere (HORIZON_REPLACEMENT), counted only while he is
## still playing, and weighted by the club's horizon. A club chasing the flag
## now counts next season and the one after; a club building counts the long
## run, so a 35-year-old is a fine pick for the first and a poor one for the
## second, and a 19-year-old with a big ceiling the other way round. In
## rating points, so the rest of the AI (need, scarcity, cap, its own
## opinion) works as before. horizon_value off: the old blend of today's
## rating and POT (for paired audits).
static var horizon_value := true
## Building clubs look eight seasons ahead (director, 2026-10-07: "look
## further ahead"), so the best kids are contested early.
const HORIZON_YEARS := 8
## Each horizon's weight on the eight coming seasons: "now" counts the first few, "build" nearly all of them.
const HORIZON_WEIGHTS := {
	"now": [1.0, 0.7, 0.25, 0.1, 0.0, 0.0, 0.0, 0.0],
	"build": [1.0, 1.0, 1.0, 1.0, 0.95, 0.9, 0.85, 0.8],
}
## Share of rival clubs going for the flag now; the rest build.
const HORIZON_NOW_SHARE := 0.25
## Replacement level (director 2026-11-26: "replacement player at 60", 70.8
## since the 12 Dec rescale).
const HORIZON_REPLACEMENT := 70.8
## Share of a season after he retires that still dilutes a building club's
## view of a veteran (1.0 = full, the old rule).
static var BUILD_RETIRED_SHARE := 0.35
## "player id|horizon" -> his horizon worth, worked out once a draft.
var _horizon_cache := {}


## "now" or "build", fixed for a club in a draft by its seed.
func club_horizon(code: String) -> String:
	return "now" if _hash01("%d|horizon|%s" % [seed, code]) < HORIZON_NOW_SHARE else "build"


## A player's worth to a club with this horizon: replacement level plus his weighted seasons above it while he still plays (see the comment above horizon_value). Kept in _horizon_cache.
func horizon_worth(p: Dictionary, horizon: String) -> float:
	var key := str(p["id"]) + "|" + horizon   # "%s|%s", without the format's cost
	if _horizon_cache.has(key):
		return float(_horizon_cache[key])
	var weights: Array = HORIZON_WEIGHTS[horizon]
	var total := 0.0
	var above := 0.0
	var seasons := Potential.outlook(p, HORIZON_YEARS)
	for t in range(HORIZON_YEARS):
		var w := float(weights[t])
		# A club going for the flag now values an older star for the seasons he
		# will actually play: seasons after he retires do not dilute his rating
		# (director, 2026-10-14). Building clubs count every season as before.
		var alive := float(seasons[t][1])
		total += w * (alive if horizon == "now" else alive + BUILD_RETIRED_SHARE * (1.0 - alive))
		above += w * float(seasons[t][1]) * (float(seasons[t][0]) - HORIZON_REPLACEMENT)
	var v := HORIZON_REPLACEMENT + above / maxf(0.001, total)
	_horizon_cache[key] = v
	return v


## A balanced list by position for this club's final size (AI_LIST_SHARE), at least one each; rucks two in the career draft, at least two in the intake.
func _ideal_counts(code: String) -> Dictionary:
	var size := target_size
	if intake_mode:
		size = int(existing_sizes.get(code, 0)) + target_size
	var out := {}
	for role in AI_LIST_SHARE:
		out[role] = maxi(1, roundi(float(size) * float(AI_LIST_SHARE[role])))
	# The 2026 pool has 46 rucks for 18 clubs: aim for exactly two in the
	# career draft (a third is surplus), so nobody hoards the ruck stocks.
	out["RUCK"] = maxi(2, int(out["RUCK"])) if intake_mode else 2
	return out


## A third ruck in the national draft, late in it or a clear project, is worth
## this share (_intake_ruck_need, _need_by_count). Other covered positions use
## AI_INTAKE_COVERED through _intake_covered.
const INTAKE_COVERED := 0.92
## A third ruck is worth this share early in a National Draft; full (covered)
## from this round on, or when he has this much growth in him.
const INTAKE_RUCK_THIRD := 0.5
## The round from which a third ruck counts in full (see the comment above INTAKE_RUCK_THIRD).
const INTAKE_RUCK_LATE_ROUND := 3
## Potential above overall that makes a third ruck a project worth taking early.
const INTAKE_RUCK_PROJECT_GAP := 9


## A first-choice ruck (League Draft): rated this or better and young enough
## to be one for the seasons ahead. 82 picks the top 13 or so young rucks
## (2026 rucks under 33, ranked): the 3-season ratings put 18 at 80, one for
## every club (director, 2026-12-04: "Build both fixes"; 76 and 73 before the
## 12 Dec rescale).
const RUCK_FIRST_CHOICE := 82
## The share of need left for a first-choice-standard ruck when the club already has its first-choice ruck.
const SECOND_STAR_RUCK := 0.6


## League Draft: whether the club has a ruck at RUCK_FIRST_CHOICE or better and under 33. Always false in the intake.
func _has_first_ruck(code: String) -> bool:
	if intake_mode:
		return false
	for p in club_lists.get(code, []):
		if str(p["role"]) == "RUCK" and int(Rating.ovr(p)) >= RUCK_FIRST_CHOICE and float(p.get("age", 30.0)) < 33.0:
			return true
	return false


## AI clubs stop at two rucks (director, 2026-10-14): a third only late in the
## draft or as a clear project (a long way to grow), never a fourth.
func _intake_ruck_need(code: String, p: Dictionary) -> float:
	var n := int(role_counts_for(code).get("RUCK", 0))
	if n < 2:
		return 1.0
	if n >= 3:
		return 0.0
	var project := int(p.get("potential", 0)) - int(Rating.ovr(p, 0)) >= INTAKE_RUCK_PROJECT_GAP
	return INTAKE_COVERED if (current_round() >= INTAKE_RUCK_LATE_ROUND or project) else INTAKE_RUCK_THIRD


## The need a reason may name: from the list's counts and the round alone,
## never a rating (the intake ruck rule's "project" turns on POT; the first-
## choice ruck rule on OVR). P-18 reasons only; picks use _need_weight.
func _need_by_count(code: String, role: String) -> float:
	if role == "RUCK" and intake_mode:
		var n := int(role_counts_for(code).get("RUCK", 0))
		if n < 2:
			return 1.0
		if n >= 3:
			return 0.0
		return INTAKE_COVERED if current_round() >= INTAKE_RUCK_LATE_ROUND else INTAKE_RUCK_THIRD
	return _need_weight(code, role)


## How much a club needs a player at `role`. League Draft: an open starting slot 1.0, a second ruck 0.8, a fourth ruck 0, depth to a balanced list 0.6, surplus 0.2. Intake: 1.0 below a balanced list, otherwise the covered share.
func _need_weight(code: String, role: String) -> float:
	var n := int(role_counts_for(code).get(role, 0))
	if role == "RUCK" and not intake_mode and n == 1:
		return 0.8  # a second ruck is still wanted: real lists carry two to four
	if role == "RUCK" and not intake_mode and n >= 3:
		# A fourth ruck is never worth a list spot, and the pool's rucks must
		# stretch to every club's two (clubs' own opinions could otherwise
		# send spare rucks to one list late in the draft).
		return 0.0
	if not intake_mode:
		for slot in Ratings.GROUND_SLOTS:
			if str(slot[0]) == role and n < int(slot[1]):
				return 1.0
	if intake_mode:
		# The national draft builds for years ahead: need tips close calls,
		# it never makes a club pass a much better prospect.
		return 1.0 if n < int(_ideal_counts(code).get(role, 0)) else _intake_covered(code)
	if n < int(_ideal_counts(code).get(role, 0)):
		return 0.6
	return 0.2


## The worth of the player this club can expect in `role` at its next pick:
## rivals pick in between, and roughly their share of those picks goes to
## this position.
func _replacement(code: String, role: String) -> float:
	var avail: Array = []
	if intake_mode:
		# A National Draft club judges the depth behind a prospect through the
		# same imperfect scouting view as the prospect itself.
		for p in pool:
			if picked.has(str(p["id"])) or not Ratings.plays_role(p, role):
				continue
			avail.append(DraftScouting.scouted_worth(p, code, seed,
					AI_POT_WEIGHT_INTAKE, scouting_mult_for(code)))
		avail.sort()
		avail.reverse()
	else:
		avail = _ai_avail.get(role, [])
	if avail.is_empty():
		return 0.0
	var gap := 0
	for i in range(pick_index + 1, pick_sequence.size()):
		if str(pick_sequence[i]) == code:
			break
		gap += 1
	var depth := int(ceil(float(gap) * float(_ai_share.get(role, 0.25))))
	return float(avail[mini(depth, avail.size() - 1)])


## Contracts.salary_score, read once per salary in a run of rival picks.
func _salary_score(salary: int) -> float:
	if not _run_memo_on:
		return Contracts.salary_score(salary)
	if not _run_memo.has(salary):
		_run_memo[salary] = Contracts.salary_score(salary)
	return float(_run_memo[salary])


## Stars are where the cap goes, so price only bites when buying this player
## would leave less than AI_CAP_FLOOR a spot for the rest of the list.
func _cap_penalty(code: String, p: Dictionary, salary := -1) -> float:
	if intake_mode:
		return 0.0
	if salary < 0:
		salary = price_for(code, p)
	var value := _salary_score(salary)
	var spots_after := target_size - count_for(code) - 1
	if spots_after <= 0:
		return value * 0.216
	var left := float(budget - int(club_spend.get(code, 0)) - salary)
	var per_spot := int(left / float(spots_after))
	var per_spot_score := _salary_score(per_spot)
	# In _ai_score's units (0.72 of the 1 Dec ones since the 12 Dec rescale).
	return maxf(0.0, AI_CAP_FLOOR - per_spot_score) * 8.64 + value * 0.216


## Available worths by position and each position's share of what the
## league still needs. Rebuilt once per pick, not per candidate.
func _refresh_ai_cache() -> void:
	if _ai_cache_at == pick_index:
		return
	_ai_cache_at = pick_index
	_ai_avail = {"RUCK": [], "MID": [], "DEF": [], "FWD": []}
	# League Draft: each player's worth is read, not worked out again at every pick.
	var worths := _pool_worths() if league_mode and not intake_mode else PackedFloat64Array()
	for k in range(pool.size()):
		var p: Dictionary = pool[k]
		if picked.has(str(p["id"])):
			continue
		var w: float = _worth(p) if worths.is_empty() else worths[k]
		(_ai_avail[str(p["role"])] as Array).append(w)
		var role2 := str(p.get("role2", ""))
		if role2 != "" and role2 != str(p["role"]) and _ai_avail.has(role2):
			(_ai_avail[role2] as Array).append((w - Rating.SCALE_ZERO) * 0.95 + Rating.SCALE_ZERO)
	for role in _ai_avail:
		(_ai_avail[role] as Array).sort()
		(_ai_avail[role] as Array).reverse()
	var demand := {"RUCK": 0.0, "MID": 0.0, "DEF": 0.0, "FWD": 0.0}
	var total := 0.0
	for code in clubs:
		var ideal := _ideal_counts(code)
		var counts := role_counts_for(code)
		for role in demand:
			var d := maxf(0.0, float(ideal[role]) - float(counts.get(role, 0)))
			demand[role] = float(demand[role]) + d
			total += d
	for role in demand:
		_ai_share[role] = float(demand[role]) / total if total > 0.0 else 0.25


## What your club has spent.
func spent() -> int:
	return spent_for(user_club)


## What a club has spent: its draft spend in a league draft, otherwise the value of your picks.
func spent_for(code: String) -> int:
	if league_mode:
		return int(club_spend.get(code, 0))
	var total := 0
	for id in order:
		total += Ratings.value_of(picked[id])
	return total


## Your cap left.
func remaining() -> int:
	return budget - spent()


## Your club's picks so far.
func count() -> int:
	return count_for(user_club)


## Picks a club may make: one a round, plus any compensation picks and picks
## it traded for, less those it traded away.
func pick_limit(code: String) -> int:
	var n := (0 if guests.has(code) else target_size) + int(bid_pick_delta.get(code, 0))
	for c in comp_picks:
		if str(c["club"]) == code:
			n += 1
	for key in pick_owners:
		var parts := str(key).split(":")
		if int(parts[0]) > target_size:
			continue
		if str(pick_owners[key]) == code:
			n += 1
		if str(parts[1]) == code:
			n -= 1
	if intake_mode and _planned_len > 0:
		# The rounds run until lists are full: the extra rounds' places count too.
		for i in range(_planned_len, pick_sequence.size()):
			if str(pick_sequence[i]) == code:
				n += 1
	return n


## The compensation pick at `index`, or {}.
func comp_at(index: int) -> Dictionary:
	for c in comp_picks:
		if int(c["index"]) == index:
			return c
	return {}


## A club's picks so far in a league draft (your picks otherwise).
func count_for(code: String) -> int:
	if league_mode:
		return (club_lists.get(code, []) as Array).size()
	return order.size()


## Whether this player has been taken.
func has(id: String) -> bool:
	return picked.has(id)


## Over your Youth only age line (user_max_age)?
func too_old_for_user(p: Dictionary) -> bool:
	return user_max_age > 0 and int(floor(float(p.get("age", 0)))) > user_max_age


## Whether you may take `p` now: not over your age line; in a league draft, your turn, not taken, affordable and the forced position if any; otherwise not taken, room on the list and cap left for him.
func can_pick_player(p: Dictionary) -> bool:
	if too_old_for_user(p):
		return false
	if league_mode:
		if not is_user_turn() or bid_waiting() or picked.has(str(p["id"])) or not _can_afford_for(user_club, p):
			return false
		var forced_role := _forced_role(user_club)
		return forced_role == "" or Ratings.plays_role(p, forced_role)
	return not picked.has(str(p["id"])) and count() < target_size and remaining() >= cost_of(p)


## Your turn, and no player left fits both your cap and your list's needs.
## Only an older save (from before the cap guard) can reach this.
func user_stuck() -> bool:
	if not league_mode or intake_mode or not is_user_turn():
		return false
	for p in pool:
		if can_pick_player(p):
			return false
	return true


## A finished list the rules refuse (over the cap, or without a ruck) with
## every place filled. Play cannot reach it - every pick is checked against
## the cap and the ruck rule - but an older save can. Releasing a pick
## reopens the draft with one extra pick at the end, so the coach can fix it
## without starting again. Never true for a list that is valid.
func finished_list_refused() -> bool:
	return league_mode and not intake_mode and is_finished() 			and not is_valid() and count() >= target_size


## Releasing a pick is offered when you are stuck or the finished list is refused.
func can_release() -> bool:
	return user_stuck() or finished_list_refused()


## The way out of a stuck draft without ever breaching the cap: release one
## of your picks. He goes back into the pool, his salary comes off your books
## and you get an extra pick at the end of the draft to fill his place.
func release_for_room(id: String) -> bool:
	if not can_release() or not picked.has(id) or drafted_by(id) != user_club:
		return false
	var p: Dictionary = picked[id]
	(club_lists[user_club] as Array).erase(p)
	picked.erase(id)
	order.erase(id)
	club_spend[user_club] = int(club_spend[user_club]) - price_for(user_club, p)
	var entry: Dictionary = _pick_by_player.get(id, {})
	entry["released"] = true
	_pick_by_player.erase(id)
	pick_sequence.append(user_club)
	# The parallel arrays stay in step: the extra pick is in the last round.
	pick_rounds.append(int(pick_rounds[-1]) if not pick_rounds.is_empty() else 1)
	pick_origin.append(user_club)
	_reserve_at = -1
	return true


## Why you cannot take this player right now, in words ("" when you can).
## The same checks as can_pick_player, in the order a manager would ask
## them. Read-only.
func pick_block_reason(p: Dictionary) -> String:
	var id := str(p["id"])
	if picked.has(id):
		var entry := pick_details(id)
		var club := drafted_by(id)
		if club == "" or not league_mode:
			return "Already on our list."
		return "Drafted #%d by %s." % [int(entry.get("pick", 0)),
				Engine.get_main_loop().root.get_node("GameDB").club_name(club)]
	if too_old_for_user(p):
		return "Youth only: %s is %d, and you cannot draft a player over %d." % [
				Challenge.surname(p), int(floor(float(p.get("age", 0)))), user_max_age]
	if league_mode:
		if is_finished():
			return "The draft is complete."
		if bid_waiting():
			return "Answer the bid first."
		if not is_user_turn():
			return "Not our pick yet. Rival clubs are still choosing."
		if count() >= pick_limit(user_club):
			return "Our list is full."
		if intake_mode and not _can_afford_for(user_club, p):
			return "Not enough cap room: pick %d is paid %s.\nWe have %s left." % [
					pick_index + 1, Contracts.money(pick_wage()), Contracts.money(maxi(0, room_left(user_club)))]
		if not _can_afford_for(user_club, p):
			var slots_after := target_size - count() - 1
			if slots_after <= 0:
				return "Not enough salary cap: he costs %s and we have %s left." % [Contracts.money(price(p)), Contracts.money(remaining())]
			return "This selection would leave too little salary cap to complete our list. He costs %s; we have %s left, and after keeping about %s for our other %d places, %s is free for this pick." % [
					Contracts.money(price(p)), Contracts.money(remaining()), Contracts.money(reserve_for(user_club)), slots_after, Contracts.money(maxi(0, usable_cap_for(user_club)))]
		var forced := _forced_role(user_club)
		if forced != "" and not Ratings.plays_role(p, forced):
			return "Our last place must go to a ruck: every list needs one."
		return ""
	if count() >= target_size:
		return "Our list is full."
	if remaining() < cost_of(p):
		return "Not enough salary cap: he costs %s and we have %s left." % [Contracts.money(cost_of(p)), Contracts.money(remaining())]
	return ""


## Takes `p` for your club when you may, then lets the rivals pick up to your next turn in a league draft. False when you may not.
func pick(p: Dictionary) -> bool:
	if league_mode:
		if not is_user_turn() or bid_waiting():
			return false
		if not can_pick_player(p):
			return false
		if not _draft_pick(user_club, p):
			return false
		auto_until_user_turn()
		return true

	if picked.has(p["id"]) or too_old_for_user(p):
		return false
	if count() >= target_size:
		return false
	if remaining() < cost_of(p):
		return false
	picked[p["id"]] = p
	order.append(p["id"])
	return true


## Gives back a player you took, outside a league draft only. False when that is not possible.
func unpick(id: String) -> bool:
	# Once a league draft has advanced through AI picks, rewinding one player
	# would invalidate the global pick sequence. Start a new draft to reset.
	if league_mode:
		return false
	if not picked.has(id):
		return false
	picked.erase(id)
	order.erase(id)
	return true


## Your club's players from this draft.
func list() -> Array:
	if league_mode:
		return (club_lists.get(user_club, []) as Array).duplicate()
	var out := []
	for id in order:
		out.append(picked[id])
	return out


## Every club's players from this draft, by code (yours alone outside a league draft).
func all_lists() -> Dictionary:
	var out := {}
	if league_mode:
		for code in club_lists:
			out[code] = (club_lists[code] as Array).duplicate()
	else:
		out[user_club] = list()
	return out


## A list is signable at the target size within the cap, with a ruckman on it
## (director, 2026-11-26: "make 1 ruckman the required rule") - a list with none
## would have no ruck for the centre bounce.
func is_valid() -> bool:
	if intake_mode:
		# The intake is valid the moment the whole league has taken its turns
		# (or the pool ran dry). Kept lists were validated at the career draft.
		return is_finished()
	if count() != target_size:
		return false
	if spent() > budget:
		return false
	return count_covering("RUCK") >= 1


## Your players at this main position.
func count_by_role(role: String) -> int:
	return int(role_counts().get(role, 0))


## Primary or secondary. A MID/RUCK covers the two-ruck rule; position totals
## themselves stay primary-only so they still sum to the list size.
func count_covering(role: String) -> int:
	var n := 0
	for p in list():
		if Ratings.plays_role(p, role):
			n += 1
	return n


## Your players by main position.
func role_counts() -> Dictionary:
	return role_counts_for(user_club)


## A club's players by main position (RUCK, MID, DEF, FWD), the kept list included in the intake.
func role_counts_for(code: String) -> Dictionary:
	var out := {"RUCK": 0, "MID": 0, "DEF": 0, "FWD": 0}
	if intake_mode:
		var ex: Dictionary = existing_role_counts.get(code, {})
		for r in out:
			out[r] = int(ex.get(r, 0))
	var arr: Array
	if league_mode:
		arr = club_lists.get(code, []) as Array
	else:
		arr = list()
	for p in arr:
		var r := str(p["role"])
		if out.has(r):
			out[r] = int(out[r]) + 1
	return out


## Filter + sort the pool for the draft board UI.
func board(role := "", club := "", search := "", sort := "overall",
		hide_picked := false) -> Array:
	var out := []
	var q := search.to_lower()
	for p in pool:
		if hide_picked and picked.has(str(p["id"])):
			continue
		if role != "" and not Ratings.plays_role(p, role):
			continue
		if club != "" and p["club"] != club:
			continue
		if q != "" and not GameDB.player_search_text(p).to_lower().contains(q):
			continue
		out.append(p)
	match sort:
		"overall":
			if intake_mode:
				out.sort_custom(func(a, b):
					return DraftScouting.estimated_overall(a, user_club, seed,
							scouting_mult_for(user_club)) > DraftScouting.estimated_overall(
							b, user_club, seed, scouting_mult_for(user_club)))
			elif league_mode:
				var seen := _views(out)
				out.sort_custom(func(a, b):
					return int(seen[a["id"]]["overall_mid"]) > int(seen[b["id"]]["overall_mid"]))
			else:
				out.sort_custom(func(a, b): return Rating.ovr(a) > Rating.ovr(b))
		"value":
			# Lowest cost at your price, then your read (L1: never the truth).
			var cost := {}
			for pl in out:
				cost[pl["id"]] = price(pl)
			var read := _views(out) if league_mode and not intake_mode else {}
			out.sort_custom(func(a, b):
				if cost[a["id"]] != cost[b["id"]]:
					return int(cost[a["id"]]) < int(cost[b["id"]])
				if not read.is_empty():
					return int(read[a["id"]]["overall_mid"]) > int(read[b["id"]]["overall_mid"])
				return Rating.ovr(a) > Rating.ovr(b))
		"name":
			out.sort_custom(func(a, b): return GameDB.player_sort_name(a) < GameDB.player_sort_name(b))
		"potential":
			if intake_mode:
				out.sort_custom(func(a, b):
					var ap := DraftScouting.estimated_potential(a, user_club, seed,
							scouting_mult_for(user_club))
					var bp := DraftScouting.estimated_potential(b, user_club, seed,
							scouting_mult_for(user_club))
					if ap != bp:
						return ap > bp
					return DraftScouting.estimated_overall(a, user_club, seed,
							scouting_mult_for(user_club)) > DraftScouting.estimated_overall(
							b, user_club, seed, scouting_mult_for(user_club)))
			elif league_mode:
				var seen := _views(out)
				out.sort_custom(func(a, b):
					var va: Dictionary = seen[a["id"]]
					var vb: Dictionary = seen[b["id"]]
					if int(va["potential_mid"]) != int(vb["potential_mid"]):
						return int(va["potential_mid"]) > int(vb["potential_mid"])
					return int(va["overall_mid"]) > int(vb["overall_mid"]))
			else:
				out.sort_custom(func(a, b):
					if int(a.get("potential", 0)) != int(b.get("potential", 0)):
						return int(a.get("potential", 0)) > int(b.get("potential", 0))
					return Rating.ovr(a) > Rating.ovr(b))
		"goals":
			out.sort_custom(func(a, b):
				if intake_mode:
					return float(a.get("u18_gl", 0.0)) > float(b.get("u18_gl", 0.0))
				return a["gl"] > b["gl"])
		"disposals":
			out.sort_custom(func(a, b):
				if intake_mode:
					return float(a.get("u18_di", 0.0)) > float(b.get("u18_di", 0.0))
				return a["di"] > b["di"])
	return out

