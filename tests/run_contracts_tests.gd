extends SceneTree
## godot --headless --path . --script tests/run_contracts_tests.gd
## Run a headless editor import first on a fresh clone to register global classes.


## The screens' controls, by name, in one place (tests/screens).
const Hub := preload("res://tests/screens/hub.gd")
const Sheets := preload("res://tests/screens/sheets.gd")

func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_isolate_saves()
	# A suite that fails to compile must fail the run, not hang it.
	var script = load("res://tests/test_contracts.gd")
	if script == null or not script.can_instantiate():
		push_error("Could not load res://tests/test_contracts.gd")
		quit(1)
		return
	var suite = script.new()
	suite.run()
	var tap_fail := await _tap_career_end_card()
	if tap_fail != "":
		push_error(tap_fail)
	else:
		print("Contracts: real taps ask him to retire, he refuses, and the second card delists him")
	var floor_fail := await _tap_offer_floor()
	if floor_fail != "":
		push_error(floor_fail)
		tap_fail = floor_fail
	else:
		print("Contracts: real taps can't take a free agent's offer below the one we made")
	quit(0 if suite.failures.is_empty() and tap_fail == "" else 1)


const Tap := preload("res://tests/tap.gd")


## The end-of-career card on the hub (CareerEnd), answered with real taps:
## Ask him to retire (he refuses), Done, then Delist him on the second card.
func _tap_career_end_card() -> String:
	var CareerEnd = load("res://scripts/state/CareerEnd.gd")
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	var router = root.get_node("Router")
	gs.reset()
	gs.start_season("GEE", db.club_list("GEE"))
	gs.set_setting("seen_weekly_loop_intro", true)
	gs.media_conference = {}
	var p: Dictionary = gs.my_list[0]
	p["age"] = 24.0
	p["real_last"] = gs.season_year - 1
	p["injury_weeks"] = 0
	p["morale"] = 80
	gs.season_tally[str(p["id"])] = {"games": 20}
	var year: int = gs.season_year + 1
	var seed := 1
	while seed < 5000:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash("career_end|%s|%d|%d" % [str(p["id"]), year, seed])
		if rng.randf() < 0.4:
			break
		seed += 1
	gs.career_seed = seed
	gs.week_events = [CareerEnd.card(gs, p)]
	router.go("hub")
	var sheet: Node = await _sheet()
	if sheet == null:
		return "The end-of-career card does not open on the hub (scene %s)" % str(current_scene)
	var why: String = await Tap.tap(Sheets.event_choice(self, 0, sheet, true))
	for i in range(4):
		await process_frame
	var done: Button = Hub.event_done(self, sheet, true)
	if why != "" or done == null:
		return "A real tap on Ask him to retire did not answer the card (tap: %s)" % why
	why = await Tap.tap(done)
	for i in range(4):
		await process_frame
	sheet = await _sheet()
	if sheet == null or gs.week_events.size() < 2:
		return "After he refused, the second card did not open (%d cards, tap: %s)" % [gs.week_events.size(), why]
	why = await Tap.tap(Sheets.event_choice(self, 0, sheet, true))
	for i in range(4):
		await process_frame
	var talk: Dictionary = p.get("end_talk", {})
	if why != "" or str(talk.get("call", "")) != "delist" or not bool(gs.week_events[1].get("resolved", false)):
		return "A real tap on Delist him did not delist him (tap: %s, call %s)" % [why, str(talk.get("call", ""))]
	return ""


## Row 227: with our offer on the table for a free agent, a finger on the
## salary stepper's minus stops at that offer (real taps on the talks sheet).
func _tap_offer_floor() -> String:
	var Contracts = load("res://scripts/sim/Contracts.gd")
	var Offseason = load("res://tests/screens/offseason.gd")
	var gs = root.get_node("GameState")
	var db = root.get_node("GameDB")
	gs.reset()
	gs.replay_seed = 2027
	gs.start_season("GEE", db.club_list("GEE"))
	gs.set_setting("seen_weekly_loop_intro", true)
	gs.season.round_index = gs.season.fixture.size()
	gs.open_offseason()
	gs.salary_cap += 10000000
	var fid := ""
	var ours := 0
	for fa in gs.free_agents.duplicate():
		var id := str(fa["id"])
		var top := 0
		for o in fa.get("offers", []):
			if str(o["club"]) != gs.my_club and not bool(o.get("withdrawn", false)):
				top = maxi(top, int(o["salary"]))
		if top == 0 or bool(gs.free_agent_terms(id)["refuse"]):
			continue
		var years := int(Contracts.wants(fa)["years"])
		var r: Dictionary = gs.offer_free_agent(id, top * 2, years)
		if str(r["answer"]) == "table":
			fid = id
			ours = top * 2
			break
	if fid == "":
		return "No free agent took our offer onto the table"
	var scene: Control = load("res://scenes/OffseasonScene.tscn").instantiate()
	root.add_child(scene)
	for i in range(10):
		await process_frame
	scene.call("_open_talks", fid, true)
	for i in range(4):
		await process_frame
	var up_why: String = await Tap.tap(Offseason.salary_up_button(self, scene))
	for i in range(4):
		await process_frame
	var down_why: String = await Tap.tap(Offseason.salary_down_button(self, scene))
	for i in range(4):
		await process_frame
	var amount := Offseason.salary_offer(self, scene) as Label
	var down := Offseason.salary_down_button(self, scene) as Button
	var shown := amount.text if amount != null else ""
	var out := ""
	if up_why != "" or down_why != "" or shown != Contracts.money(ours) or down == null or not down.disabled:
		out = "Up then down should land on our offer %s with minus off (up: %s, down: %s, shows %s)" % [
				Contracts.money(ours), up_why, down_why, shown]
	else:
		await Tap.tap(down)
		for i in range(4):
			await process_frame
		amount = Offseason.salary_offer(self, scene) as Label
		if amount == null or amount.text != Contracts.money(ours):
			out = "A finger on minus took the offer below ours (%s)" % (amount.text if amount != null else "no amount")
	scene.queue_free()
	for i in range(4):
		await process_frame
	return out


## The open card sheet on the hub, once it has loaded (null if none opens).
func _sheet() -> Node:
	for i in range(900):
		await process_frame
		if current_scene != null:
			var s: Node = Hub.event_sheet(self, null, true)
			if s != null:
				for j in range(10):
					await process_frame
				return s
	return null


## Never touch a real career save or settings file from a test run.
func _isolate_saves() -> void:
	var gs = root.get_node("GameState")
	gs.autosave_enabled = false
	gs.save_path = "user://test_career.save"
	gs.settings_path = "user://test_settings.cfg"
