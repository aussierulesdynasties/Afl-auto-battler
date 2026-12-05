extends RefCounted
## Row 225 (director 2026-12-04 playtest): first-contract draftees asking to
## be traded. A Club Forge start on the real lists (as forge_start_impl:
## Canberra on, a created club entering beside Tasmania), every draft and
## off-season run by the rival AI. At each trade period it counts the
## requests by how many seasons ago each man was drafted, and the requests
## made by players still on the contract they were drafted on
## (TradeRequests.first_contract), against how many are on lists, and why.
## Lines:
##   REQ   seed year | drafted N seasons ago: asked / on lists, ... | why
##   FIRST seed year | each first-contract request: name, club, drafted, age, why
##   TOTAL over all careers.
## Args: seeds (comma list) club seasons (default 318261 RIC 4).
## godot --headless --path . --script tools/audit/run_audit.gd -- draftee_requests_impl 318261,301 RIC 4
const CODE := "COB"

var total_first := 0
var total_on := 0
var total_all := 0


func _spec() -> Dictionary:
	return {"name": "Coburg", "short": "Lions", "code": CODE, "location": "coburg",
			"primary": "#13234B", "secondary": "#C8102E", "accent": "#F5F5F5", "design": "sash", "kit": "p/s/a"}


func _ai_finish(draft: Draft) -> void:
	var guard := 0
	draft.auto_until_user_turn()
	while not draft.is_finished() and guard < 8000:
		guard += 1
		var cand := draft._best_ai_pick(draft.current_club())
		if cand.is_empty() or not draft._draft_pick(draft.current_club(), cand):
			draft._skip_current_pick()
		draft.auto_until_user_turn()


func _count(seed: int) -> void:
	var year: int = GameState.season_year
	var on := {}
	var asked := {}
	var why := {}
	var firsts := PackedStringArray()
	for code in GameState.season.lists:
		for p in GameState.season.lists[code]:
			if not p.has("drafted_year"):
				continue
			var ago := year - int(p["drafted_year"])
			on[ago] = int(on.get(ago, 0)) + 1
			var first: bool = TradeRequests.first_contract(p, year)
			total_on += 1 if first else 0
			var id := str(p["id"])
			if not GameState.trade_requests.has(id):
				continue
			var r: Dictionary = GameState.trade_requests[id]
			asked[ago] = int(asked.get(ago, 0)) + 1
			if first:
				var w := str(r["why"])
				if w == "unsettled":
					w = "faction" if int(p.get("faction_out", 0)) == year else "ambition"
				why[w] = int(why.get(w, 0)) + 1
				total_first += 1
				firsts.append("%s %s d%d %.0fy %s" % [GameDB.player_display_name(p), str(code),
						int(p["drafted_year"]), float(p.get("age", 0)), w])
	var bits := PackedStringArray()
	var ks := on.keys()
	ks.sort()
	for k in ks:
		if int(k) <= 4:
			bits.append("%d ago %d/%d" % [int(k), int(asked.get(k, 0)), int(on[k])])
	total_all += GameState.trade_requests.size()
	print("REQ %d %d | all requests %d | %s | first-contract why %s" % [seed, year,
			GameState.trade_requests.size(), ", ".join(bits), str(why)])
	if not firsts.is_empty():
		print("FIRST %d %d | %s" % [seed, year, "; ".join(firsts)])


func _career(seed: int, club: String, seasons: int) -> void:
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.career_seed = seed
	GameState.replay_seed = seed
	var problem: String = GameState.create_club(_spec())
	if problem != "":
		push_error(problem)
		return
	GameState.set_canberra(true)
	GameState.real_after_draft = not GameDB.national_draft.is_empty()
	GameState.begin_real_lists()
	GameState.choose_real_club(club)
	_ai_finish(GameState.draft)
	GameState.finish_intake_draft()
	for s in range(seasons):
		while not GameState.season.is_season_over():
			GameState.advance()
		GameState.open_offseason()
		_count(seed)
		if s == seasons - 1:
			break
		if GameState.begin_intake_draft():
			_ai_finish(GameState.draft)
			GameState.finish_intake_draft()
		else:
			GameState.start_next_season()


func run() -> void:
	var args := OS.get_cmdline_user_args()
	var seeds := [318261]
	var club := "RIC"
	var seasons := 4
	if args.size() > 1:
		seeds = []
		for s in str(args[1]).split(","):
			seeds.append(int(s))
	if args.size() > 2:
		club = str(args[2])
	if args.size() > 3:
		seasons = int(args[3])
	for s in seeds:
		_career(int(s), club, seasons)
	print("TOTAL | first-contract requests %d (of %d first-contract player-seasons) | all requests %d" % [
			total_first, total_on, total_all])
