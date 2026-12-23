extends RefCounted
## The brain plays each man's DNA at the centre ball-up (docs/specs/dna-tiers.spec.md
## phase 2, TODO row 232): the match's DNA table (BrainDNA), what each DNA's boost and
## the Tagger's debuff count as in the world (AC-1, 2, 3, 5, 12, 17, 18), only a Tagger
## set to tag (AC-23), the same lines whatever the club (AC-13), how often a holder tries
## his DNA's thing (12 of 20 against 10, AC-6), the same match twice on one seed (AC-16),
## a Basketball background changing nothing (AC-11), every man first of his side to a
## loose ball going for it (his 21 Dec words), and Strength when two bodies meet
## (BrainBodies, DIR-2026-12-21-STRENGTH).
## Run through tests/run_brain_dna_tests.gd.
## Seeded by design: every ball-up draws from a RandomNumberGenerator seeded per test
## (42000-42039 for the ball-ups, 43000 for the draws); no match, season or draft is
## played.

var failures: Array[String] = []
var checks := 0

const DIR := "res://scripts/sim/brain/"
## The ball-ups each world test plays, from SEED on, and the most steps one may take.
## Test settings, not football.
const SEED := 42000
const SEEDS := 40
const STEPS := 1200
const GROUND := "MCG"
const EPS := 1e-6

## The players his ACs name, by id (data/player_dna_2026.csv, GameDB ids).
const GRUNDY := "SYD_4"
const BONT := "WBD_4"
const WALSH := "CAR_18"
const BERRY := "BRL_7"
const NEALE := "BRL_9"

## Ball-ups the ruck's look is tried over, for each of the three mids.
const LOOKS := 8

var _s := {}
var _data = null
## A look nobody misses.
var SURE := Luck.new(1.0)


## Dice that always come up `draw`.
class Luck extends RefCounted:
	var draw := 0.0

	func _init(at := 0.0) -> void:
		draw = at

	func randf() -> float:
		return draw


func run() -> void:
	failures.clear()
	checks = 0
	_t("_test_classes_load")
	_t("_test_ac1_tap_ruck_at_the_hitout")
	_t("_test_ac2_playmaker_sends_it_forward")
	_t("_test_ac3_two_way_runner_pressure_and_block")
	_t("_test_ac5_locked_tries_with_no_boost")
	_t("_test_ac12_no_dna_plays_on_its_ratings")
	_t("_test_ac13_the_same_lines_for_every_club")
	_t("_test_ac17_tagger_takes_off_while_close")
	_t("_test_ac18_tagger_boost_only_on_his_man")
	_t("_test_ac23_only_a_tagger_is_set_to_tag")
	_t("_test_a_holder_tries_12_in_20")
	_t("_test_ac6_bronze_and_legend_choose_alike")
	_t("_test_ac16_same_seed_same_ball_up")
	_t("_test_ac11_basketball_changes_nothing")
	_t("_test_first_of_his_side_goes_for_a_loose_ball")
	_t("_test_a_tagger_stays_on_his_man")
	_t("_test_the_stronger_gives_less")
	_t("_test_a_playmaker_shoots_when_the_goal_is_on")
	_t("_test_the_ruck_looks_for_his_playmaker_first")
	_t("_test_the_ruck_taps_past_nobody_and_keeps_to_his_call")
	print(Ran.line("Brain DNA", self))


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


## Each class through the exists/compile guard, so a missing class fails as a check.
func _cls(name: String):
	if _s.has(name):
		return _s[name]
	var path: String = DIR + name + ".gd"
	if not ResourceLoader.exists(path) or load(path) == null or not load(path).can_instantiate():
		_check(false, "brain class %s does not load" % path)
		return null
	_s[name] = load(path)
	return _s[name]


func _d():
	if _data == null and _cls("BrainData") != null:
		_data = _cls("BrainData").load_shipped()
		_check(_data.ok(), "data/brain reads clean: %s" % str(_data.errors))
	return _data


## Club `code`'s side as the team screen deals it (FormationView.assign, copies).
func _side(code: String, home: bool) -> Array:
	var sq := Squad.new(code, GameDB.club_list(code), home, code)
	return FormationView.assign(sq.ground, sq.bench).map(func(e):
		var c: Dictionary = (e as Dictionary).duplicate()
		c["player"] = (c["player"] as Dictionary).duplicate(true)
		return c)


## `side` with man `id` in slot `slot` on the ground (swapped with whoever was there).
func _in_slot(side: Array, id: String, slot: String) -> Array:
	var his := -1
	var there := -1
	for n in side.size():
		if str((side[n]["player"] as Dictionary).get("id", "")) == id:
			his = n
		if str((side[n]["slot"] as Dictionary)["key"]) == slot and not bool(side[n].get("bench", false)):
			there = n
	_check(his >= 0 and there >= 0, "%s is in the side and %s is a place on the ground" % [id, slot])
	if his >= 0 and there >= 0 and his != there:
		var p = side[his]["player"]
		side[his]["player"] = side[there]["player"]
		side[there]["player"] = p
	return side


## The player `id` in `side`.
func _p(side: Array, id: String) -> Dictionary:
	for e in side:
		if str((e["player"] as Dictionary).get("id", "")) == id:
			return e["player"]
	return {}


## A world for `home` v `away` on SEED + `n`, every man his own mind, with `tags`.
func _world(home: Array, away: Array, n := 0, tags := {}):
	var bp = _cls("BrainPlayer")
	var bw = _cls("BrainWorld")
	var d = _d()
	if bp == null or bw == null or d == null:
		return null
	var minds: Array = bp.both_sides(d, home, away, tags)
	var w = bw.make(d, _cls("BrainGround").named(GROUND, d), home, away, SEED + n, minds, null, true)
	_check(w.ok(), "the world is built: %s" % str(w.problems))
	return w if w.ok() else null


## Man `id`'s number in world `w`.
func _at(w, id: String) -> int:
	return w._ids.find(id)


func _test_classes_load() -> void:
	for name in ["BrainDNA", "BrainPlayer", "BrainWorld", "BrainBodies", "BrainCentreSetup"]:
		_check(_cls(name) != null, "%s loads" % name)


## AC-1: Brodie Grundy, Hall of Fame Tap Ruck, Ruck 83 and Vision 55: at a centre hitout
## his Ruck counts as 91 and his Vision as 63.
func _test_ac1_tap_ruck_at_the_hitout() -> void:
	var home := _in_slot(_side("SYD", true), GRUNDY, "RUCK")
	var w = _world(home, _side("COL", false))
	if w == null:
		return
	var g := _at(w, GRUNDY)
	var p := _p(home, GRUNDY)
	_check(int(p["attr"]["ruck"]) == 83 and int(p["attr"]["vision"]) == 55, "Grundy's Ruck 83, Vision 55: %s" % str(p["attr"]))
	_check(absf(float(w._ruck_of(g, p["attr"])) - 91.0) < EPS, "his Ruck counts as 91 at the hitout: %s" % str(w._ruck_of(g, p["attr"])))
	_check(absf(55.0 + w._table.boost(GRUNDY, "vision", ["Tap Ruck/hitout"]) - 63.0) < EPS, "his Vision counts as 63 on where he hits it")
	_check(w._table.boost(GRUNDY, "vision", []) == 0.0 and w._table.boost(GRUNDY, "ruck", ["Playmaker/forward"]) == 0.0,
			"outside the hitout nothing is added")
	# On where he hits it: a look a man with a Vision of 55 misses, one with 63 does not. Locked, he has only his own.
	for locked in [false, true]:
		(p["dna"] as Array).map(func(x): x["locked"] = locked)
		w = _world(home, _side("COL", false))
		if w == null:
			return
		var mind = w._minds[g]
		var on := float(mind._pressure_of(w.view(g), mind._opposite))
		var luck := Luck.new()
		luck.draw = 0.5 * (mind.miss_chance(55.0, on) + mind.miss_chance(63.0, on))
		mind.think(g, w.view(g), w.ground, luck)
		_check(mind.miss_chance(55.0, on) > mind.miss_chance(63.0, on) and bool(_call(w, 0)["missed"]) == locked,
				"%s he %s the man: he misses one look in %.2f with 55, %.2f with 63" % ["locked" if locked else "Hall of Fame",
				"misses" if _call(w, 0)["missed"] else "sees", mind.miss_chance(55.0, on), mind.miss_chance(63.0, on)])


## Whom side `k`'s ruck has said he will tap this throw to (BrainPlayer._taps_to), {} before he has.
func _call(w, k: int) -> Dictionary:
	return ((w._minds[11 + 18 * k]._shared as Dictionary).get("tap", {}) as Dictionary).get(1 - 2 * k, {})


## Whom the home ruck names for ball-up `n`, everybody standing for the throw: his first look, with `pull` on a
## Playmaker getting the tap, `change` made to the world first, and `dice` for the look (the world's own when null).
func _names(home: Array, away: Array, n: int, pull: float, change := Callable(), dice = null) -> Dictionary:
	var w = _world(home, away, n)
	if w == null:
		return {}
	w._minds[11].dna_table().pulls["Playmaker/gets the tap"] = pull
	if change.is_valid():
		change.call(w)
	w._minds[11].think(11, w.view(11), w.ground, dice if dice != null else w._dice)
	return _call(w, 0)


## Whom the ruck taps it to (DIR-2026-12-13-TAPWHO): "The ruck looks for his playmaker first. With a man tight on
## him he goes to another mid instead ... a ruck with poor Vision hits it to the playmaker anyway". Geelong v
## Hawthorn with nobody's DNA but one Geelong mid's, a locked Bronze Playmaker, each of the three in turn. He names
## the Playmaker more often for his DNA, and never somebody else for it; with a Hawthorn mid beside him on the
## ball's side he names him less than half as often; and when he misses the look he names him all the same.
func _test_the_ruck_looks_for_his_playmaker_first() -> void:
	var d = _d()
	if d == null:
		return
	var away := _side("HAW", false)
	for e in away:
		(e["player"] as Dictionary).erase("dna")
	var pull := float(_cls("BrainDNA").of_match(_side("GEE", true), away).pulls["Playmaker/gets the tap"])
	var to_him := {"his DNA": 0, "no DNA": 0, "a man on him": 0, "missed": 0}
	var lost := 0
	var blind := Luck.new()
	for slot in ["C", "IL", "IR"]:
		var home := _side("GEE", true)
		var k: int = BrainRules.SLOT_KEYS.find(slot)
		for e in home:
			(e["player"] as Dictionary).erase("dna")
			if str((e["slot"] as Dictionary)["key"]) == slot and not bool(e.get("bench", false)):
				e["player"]["dna"] = [{"dna": "Playmaker", "tier": "Bronze", "locked": true}]
		var on_him := func(w):
			var his: Vector2 = w.men[k]["move"].pos
			w.men[24]["move"].pos = his - his.normalized() * 0.6
		for n in LOOKS:
			var with_it := _names(home, away, n, pull)
			var without := _names(home, away, n, 1.0)
			if with_it.is_empty() or without.is_empty():
				return
			to_him["his DNA"] += 1 if int(with_it["man"]) == k else 0
			to_him["no DNA"] += 1 if int(without["man"]) == k else 0
			lost += 1 if int(without["man"]) == k and int(with_it["man"]) != k else 0
			to_him["a man on him"] += 1 if int(_names(home, away, n, pull, on_him, SURE)["man"]) == k else 0
			to_him["missed"] += 1 if int(_names(home, away, n, pull, on_him, blind)["man"]) == k else 0
	print("  the ruck names his Playmaker, of %d: %s" % [3 * LOOKS, str(to_him)])
	_check(int(to_him["his DNA"]) > int(to_him["no DNA"]) and lost == 0, "he looks for his Playmaker first: %s, lost %d" % [str(to_him), lost])
	_check(2 * int(to_him["a man on him"]) < int(to_him["his DNA"]), "with a man tight on him he goes to another: %s" % str(to_him))
	_check(int(to_him["missed"]) == 3 * LOOKS, "missing the look he hits it to the Playmaker anyway: %s" % str(to_him))


## A tap is no use to a man when one of theirs gets a hand to it on the way: with one of them stood under the path of the
## tap he names first, the ruck does not name that man running that way (BrainPlayer._finds). And once he has called a man he
## keeps to him while the tap still finds him, though another comes to be worth more: his mids go by his call.
func _test_the_ruck_taps_past_nobody_and_keeps_to_his_call() -> void:
	var away := _side("HAW", false)
	var wing: int = 18 + BrainRules.SLOT_KEYS.find("WR")
	var through := 0
	var named := 0
	var kept := 0
	var tempted := 0
	for slot in ["C", "IL", "IR"]:
		var home := _side("GEE", true)
		var k: int = BrainRules.SLOT_KEYS.find(slot)
		for e in home:
			(e["player"] as Dictionary).erase("dna")
			if str((e["slot"] as Dictionary)["key"]) == slot and not bool(e.get("bench", false)):
				e["player"]["dna"] = [{"dna": "Playmaker", "tier": "Bronze", "locked": true}]
		for n in LOOKS:
			var w = _world(home, away, n)
			if w == null:
				return
			var ruck = w._minds[11]
			ruck.dna_table().pulls["Playmaker/gets the tap"] = 1.0
			ruck.think(11, w.view(11), w.ground, SURE)
			var call := _call(w, 0)
			var man := int(call.get("man", -1))
			if man < 0:
				continue
			named += 1
			var hit: float = ruck._hit_in(w.view(11))
			var from: Vector2 = ruck._hit_from(w.view(11), hit)
			var under := from.lerp(ruck._on_the_run(w.view(11), man, call["way"], hit + ruck._react), 0.6)
			var again := _names(home, away, n, 1.0, func(other): other.men[wing]["move"].pos = under, SURE)
			through += 1 if int(again["man"]) == man and (again["way"] as Vector2).is_equal_approx(call["way"]) else 0
			# The Playmaker comes to be worth three times as much to him: named afresh, but not once another is called.
			if man == k or int(_names(home, away, n, 3.0, Callable(), SURE)["man"]) != k:
				continue
			tempted += 1
			ruck.dna_table().pulls["Playmaker/gets the tap"] = 3.0
			w.steps += w.think_every
			ruck.think(11, w.view(11), w.ground, SURE)
			kept += 1 if int(_call(w, 0)["man"]) == man else 0
	_check(named > LOOKS and through == 0, "one of theirs under the tap's path: of %d taps he still means %d for that man that way" % [named, through])
	_check(tempted > 0 and kept == tempted, "of %d times another comes to be worth more, he keeps to the man he has called %d" % [tempted, kept])


## AC-2: Bontempelli, Legend Playmaker; Kicking 65, Handballing 60, Vision 81: on the move
## sending it forward his kick counts as 75, his handball 70, his Vision 91.
func _test_ac2_playmaker_sends_it_forward() -> void:
	var away := _in_slot(_side("WBD", false), BONT, "C")
	var w = _world(_side("BRL", true), away)
	if w == null:
		return
	var b := _at(w, BONT)
	var acts := ["Playmaker/forward"]
	_check(absf(w._now(b, 65.0, "kicking", acts) - 75.0) < EPS and absf(w._now(b, 60.0, "handballing", acts) - 70.0) < EPS,
			"his kick counts as 75 and his handball as 70 when he sends it forward on the move")
	_check(absf(81.0 + w._table.boost(BONT, "vision", acts) - 91.0) < EPS, "his Vision as 91")
	_check(absf(w._now(b, 65.0, "kicking", []) - 65.0) < EPS, "standing, or sending it back, his Kicking is his own 65")


## AC-3: Sam Walsh, Legend Two Way Runner, Pressure 77, Strength 61: his supporting
## pressure counts as 87, his block at a stoppage as 71.
func _test_ac3_two_way_runner_pressure_and_block() -> void:
	var home := _in_slot(_side("CAR", true), WALSH, "IL")
	var w = _world(home, _side("BRL", false))
	if w == null:
		return
	var k := _at(w, WALSH)
	_check(absf(w._pressure_now(k, true) - 87.0) < EPS, "in support his Pressure counts as 87: %.1f" % w._pressure_now(k, true))
	_check(absf(w._pressure_now(k, false) - 77.0) < EPS, "first at the man it is his own 77")
	w._blocks[k] = 1
	_check(absf(w._strengths()[k] - 71.0) < EPS, "on a block his Strength counts as 71: %.1f" % w._strengths()[k])
	w._blocks[k] = 0
	_check(absf(w._strengths()[k] - 61.0) < EPS, "off it his own 61")


## AC-5: a locked Bronze holder shows the tendency (he makes a fifth more of his DNA's thing,
## a holder's 12 against 10) and every rating counts unchanged.
func _test_ac5_locked_tries_with_no_boost() -> void:
	var home := _side("COL", true)
	var p := home[0]["player"] as Dictionary
	p["dna"] = [{"dna": "Contested Bull", "tier": "Bronze", "locked": true}]
	var t = _cls("BrainDNA").of_match(home, _side("GEE", false))
	var id := str(p["id"])
	_check(t.holds(id, "Contested Bull"), "a locked holder holds it")
	_check(t.pull(id, ["Contested Bull/goes in"]) > 1.0, "he makes more of it: %.2f" % t.pull(id, ["Contested Bull/goes in"]))
	_check(t.boost(id, "contested_ball", ["Contested Bull/in_tight"]) == 0.0, "and his Contested ball counts unchanged")


## AC-12: a man with no DNA entry, or an empty one, plays on his own ratings and nothing
## breaks.
func _test_ac12_no_dna_plays_on_its_ratings() -> void:
	var home := _side("GEE", true)
	var away := _side("HAW", false)
	for e in home:
		(e["player"] as Dictionary).erase("dna")
	for e in away:
		(e["player"] as Dictionary)["dna"] = []
	var w = _world(home, away)
	if w == null:
		return
	var steps := 0
	while w.ok() and w.over == "" and steps < STEPS:
		w.step()
		steps += 1
	_check(w.ok() and w.over != "", "a ball-up with nobody's DNA plays to its end: %s %s" % [w.over, str(w.problems)])
	var same := true
	for i in 36:
		if absf(w._contested_now(i) - w._contested[i]) > EPS or absf(w._pressure_now(i, true) - w._pressure[i]) > EPS:
			same = false
	_check(same, "every rating counts as his own")
	_check(absf(w._table.pull("GEE_1", ["Playmaker/runs on"]) - 1.0) < EPS, "and he weighs each DNA's thing as it is")


## AC-13: the same two lists with the club names swapped give every man the same line.
func _test_ac13_the_same_lines_for_every_club() -> void:
	var home := _side("SYD", true)
	var away := _side("WBD", false)
	var t = _cls("BrainDNA").of_match(home, away)
	for e in home:
		(e["player"] as Dictionary)["club"] = "WBD"
	for e in away:
		(e["player"] as Dictionary)["club"] = "SYD"
	var u = _cls("BrainDNA").of_match(home, away)
	_check(t.men.size() == u.men.size() and t.men.size() > 36, "every man named, the bench too: %d" % t.men.size())
	var differ: Array = []
	for id in t.men:
		if str(t.men[id]) != str(u.men.get(id, {})):
			differ.append(id)
	_check(differ.is_empty(), "every line is the same with the clubs swapped: %s" % str(differ))


## AC-17: Jarrod Berry (Silver Tagger) set on Bontempelli: within a tackle of him Bont's
## Contested ball, Contested marking, Kicking, Handballing, Vision and Forward craft count
## 4 lower (72, 43, 61, 56, 77, 31); his Speed, Endurance and Pressure his own; 20 m clear
## his Kicking is 65.
func _test_ac17_tagger_takes_off_while_close() -> void:
	var home := _in_slot(_side("BRL", true), BERRY, "C")
	var away := _in_slot(_side("WBD", false), BONT, "C")
	var w = _world(home, away, 0, {BERRY: BONT})
	if w == null:
		return
	var b := _at(w, BONT)
	var j := _at(w, BERRY)
	var bont: Dictionary = _p(away, BONT)["attr"]
	var mv_b = w.men[b]["move"]
	var mv_j = w.men[j]["move"]
	mv_j.pos = mv_b.pos + Vector2(0.6, 0.0)
	var want := {"contested_ball": 72, "contested_marking": 43, "kicking": 61, "handballing": 56, "vision": 77,
			"forward_craft": 31, "speed": 74, "endurance": 80, "pressure": 74}
	for r in want:
		var got: float = w._now(b, float(bont[r]), r, [])
		_check(absf(got - float(want[r])) < EPS, "with Berry on him Bontempelli's %s counts as %d: %.1f" % [r, want[r], got])
	mv_j.pos = mv_b.pos + Vector2(20.0, 0.0)
	_check(absf(w._now(b, 65.0, "kicking", []) - 65.0) < EPS, "20 m clear of Berry his Kicking counts as 65")


## AC-18: Berry (Pressure 52) on the man he is set to tag counts 56; with no tag 52 and
## nobody's skills change.
func _test_ac18_tagger_boost_only_on_his_man() -> void:
	var home := _in_slot(_side("BRL", true), BERRY, "C")
	var away := _in_slot(_side("WBD", false), BONT, "C")
	var w = _world(home, away, 0, {BERRY: BONT})
	if w == null:
		return
	var j := _at(w, BERRY)
	w._holder = _at(w, BONT)
	_check(absf(w._pressure_now(j, false) - 56.0) < EPS, "on Bontempelli with the ball Berry's Pressure counts as 56: %.1f" % w._pressure_now(j, false))
	w._holder = 18 if _at(w, BONT) != 18 else 19
	_check(absf(w._pressure_now(j, false) - 52.0) < EPS, "on any other man his own 52")
	var free = _world(home, away)
	if free == null:
		return
	free._holder = _at(free, BONT)
	(free.men[_at(free, BERRY)]["move"]).pos = (free.men[_at(free, BONT)]["move"]).pos + Vector2(0.6, 0.0)
	_check(absf(free._pressure_now(_at(free, BERRY), false) - 52.0) < EPS
			and absf(free._now(_at(free, BONT), 65.0, "kicking", []) - 65.0) < EPS,
			"with no tag set his Pressure is 52 and Bontempelli's Kicking his own 65")


## AC-23: only a man holding the Tagger DNA can be set to tag, and only on a man of the
## other side in the match; any other is refused by name and leaves no tag.
func _test_ac23_only_a_tagger_is_set_to_tag() -> void:
	var home := _side("BRL", true)
	var away := _side("WBD", false)
	var dna = _cls("BrainDNA")
	var ok = dna.of_match(home, away, {BERRY: BONT})
	_check(ok.tags == {BERRY: BONT} and ok.problems.is_empty(), "Berry can be set on Bontempelli")
	for bad in [{NEALE: BONT}, {BERRY: NEALE}, {BERRY: "NO_ONE"}]:
		var t = dna.of_match(home, away, bad)
		_check(t.tags.is_empty() and not t.problems.is_empty(), "refused by name: %s -> %s" % [str(bad), str(t.problems)])


## His 21 Dec rule (DIR-2026-12-21-DNA-TRIES): a holder tries his DNA's thing 12 times where a
## man without it tries 10, whatever the tier. Nobody rolls for it: a holder makes more of the
## option that is his DNA's thing by that thing's own pull (dna.json pulls, measured so the
## counts come out 12 for 10, DIR-2026-12-22-DNA-PULL), whichever way it lies (a good option
## better, a bad one less bad), and anyone else weighs it as it is. Worked, with a pull of p for
## going in: a loose ball worth 2.0 points to Neale's side is worth 2.0 p to Neale (Contested
## Bull) and 2.0 to Berry (none); one worth -0.5 is -0.5 + 0.5 (p - 1) to Neale.
func _test_a_holder_tries_12_in_20() -> void:
	var home := _side("BRL", true)
	var away := _side("WBD", false)
	var t = _cls("BrainDNA").of_match(home, away)
	_check(absf(t.holder_share - 0.6) < EPS and absf(t.other_share - 0.5) < EPS, "12 and 10 in 20: %.2f %.2f" % [t.holder_share, t.other_share])
	var p_in := float(t.pulls.get("Contested Bull/goes in", NAN))
	_check(t.problems.is_empty() and t.pulls.size() == 9 and p_in > 1.0, "every DNA thing has its pull, going in %.2f: %s" % [p_in, str(t.problems)])
	_check(absf(t.pull(NEALE, ["Contested Bull/goes in"]) - p_in) < EPS and absf(t.pull(BERRY, ["Contested Bull/goes in"]) - 1.0) < EPS,
			"Neale makes %.2f of it, Berry %.2f" % [t.pull(NEALE, ["Contested Bull/goes in"]), t.pull(BERRY, ["Contested Bull/goes in"])])
	# On the ground: a Contested Bull and a man without it, whoever they are this match.
	var minds: Array = _cls("BrainPlayer").both_sides(_d(), home, away)
	var bull: BrainPlayer = null
	var none: BrainPlayer = null
	for m in minds:
		var holds: bool = m.dna_table().holds(m._id, "Contested Bull")
		bull = m if holds and bull == null else bull
		none = m if not holds and none == null else none
	if bull == null or none == null:
		_check(false, "a Contested Bull and a man without it are on the ground")
		return
	var going := ["Contested Bull/goes in"]
	_check(absf(bull._pulled(2.0, going) - 2.0 * p_in) < EPS and absf(none._pulled(2.0, going) - 2.0) < EPS,
			"worth 2.0: %.2f to the Bull, %.2f to the other" % [bull._pulled(2.0, going), none._pulled(2.0, going)])
	_check(absf(bull._pulled(-0.5, going) - (-0.5 + 0.5 * (p_in - 1.0))) < EPS, "worth -0.5: %.2f to the Bull" % bull._pulled(-0.5, going))
	for tier in ["Bronze", "Silver", "Gold", "Hall of Fame", "Legend"]:
		var p := home[0]["player"] as Dictionary
		p["dna"] = [{"dna": "Playmaker", "tier": tier, "locked": false}]
		var u = _cls("BrainDNA").of_match(home, [])
		var runs := float(u.pulls.get("Playmaker/runs on", NAN))
		_check(runs > 1.0 and absf(u.pull(str(p["id"]), ["Playmaker/runs on"]) - runs) < EPS, "a %s makes the same %.2f of it" % [tier, runs])


## AC-6: one ball-up twice on one seed, a mid a Bronze Contested Bull the first time and a
## Legend the second: every man chooses alike until the first man wins the ball (only
## how it comes off may differ).
func _test_ac6_bronze_and_legend_choose_alike() -> void:
	var seen: Array = []
	for tier in ["Bronze", "Legend"]:
		var home := _side("GEE", true)
		for e in home:
			if str((e["slot"] as Dictionary)["key"]) == "IL":
				(e["player"] as Dictionary)["dna"] = [{"dna": "Contested Bull", "tier": tier, "locked": false}]
		var w = _world(home, _side("HAW", false), 1)
		if w == null:
			return
		var jobs: Array = []
		var steps := 0
		while w.ok() and steps < STEPS and not w.happenings.any(func(h): return str(h["kind"]) == "gather"):
			w.step()
			steps += 1
			jobs.append(str(w._jobs))
		seen.append(jobs)
	_check(seen.size() == 2 and not seen[0].is_empty() and seen[0] == seen[1],
			"a Bronze and a Legend make the same choices, step by step, up to the first gather")


## AC-16: one seed, the same ball-up twice, the same to the last step.
func _test_ac16_same_seed_same_ball_up() -> void:
	var runs: Array = []
	for n in 2:
		var w = _world(_in_slot(_side("BRL", true), BERRY, "C"), _in_slot(_side("WBD", false), BONT, "C"), 2, {BERRY: BONT})
		if w == null:
			return
		var steps := 0
		while w.ok() and w.over == "" and steps < STEPS:
			w.step()
			steps += 1
		runs.append([w.over, str(w.happenings), str(w._places())])
	_check(runs.size() == 2 and runs[0] == runs[1], "the same seed plays the same ball-up twice, with a tag set")


## AC-11: a Basketball background changes nothing in a brain match.
func _test_ac11_basketball_changes_nothing() -> void:
	var runs: Array = []
	for hoops in [0, 5]:
		var home := _side("COL", true)
		for e in home:
			(e["player"] as Dictionary)["basketball"] = hoops
		var w = _world(home, _side("ESS", false), 3)
		if w == null:
			return
		var steps := 0
		while w.ok() and w.over == "" and steps < STEPS:
			w.step()
			steps += 1
		runs.append([w.over, str(w.happenings), str(w._places())])
	_check(runs.size() == 2 and runs[0] == runs[1], "a side of Legend Basketball backgrounds plays the same ball-up")


## A mind that watches another think, for the checks below.
class Watch extends RefCounted:
	var inner
	var stood: Array = []
	var looks := 0
	func _init(mind) -> void:
		inner = mind
	func dna_table():
		return inner.dna_table()
	func think(k: int, view, ground, dice) -> Dictionary:
		var out: Dictionary = inner.think(k, view, ground, dice)
		if inner._hit and inner._holding(view) == 0 and inner._his_man < 0 \
				and inner._gets_there_first(view, inner._side) == k:
			looks += 1
			if str(out.get("job", "")) != "contest":
				stood.append("%d at %.2f s: %s (%s)" % [k, view.t, str(out.get("job", "")), str(out.get("why", ""))])
		return out


## His 21 Dec words (DIR-2026-12-21-GROUNDBALL): "i dont want to see a situation where an
## Engine player stands by a ball waiting for a Contested Bull to come and pick it up".
## Over 40 ball-ups the first of his side to a loose ball goes for it, every time he
## thinks.
func _test_first_of_his_side_goes_for_a_loose_ball() -> void:
	var bp = _cls("BrainPlayer")
	var bw = _cls("BrainWorld")
	var d = _d()
	if bp == null or bw == null or d == null:
		return
	var home := _side("COL", true)
	var away := _side("BRL", false)
	var stood: Array = []
	var looks := 0
	var ended := 0
	var kicks: Array = []
	var unended: Array = []
	var firsts: Array = []
	var holds: Array = []
	var ways := {}
	for n in SEEDS:
		var minds: Array = bp.both_sides(d, home, away).map(func(m): return Watch.new(m))
		var w = bw.make(d, _cls("BrainGround").named(GROUND, d), home, away, SEED + n, minds, null, true)
		if not w.ok():
			_check(false, "world built: %s" % str(w.problems))
			return
		var steps := 0
		while w.ok() and w.over == "" and steps < STEPS:
			w.step()
			steps += 1
		ended += 1 if w.ok() and w.over != "" else 0
		if w.ok() and w.over == "":
			var h: int = w._holder
			var tail: Array = w.happenings.slice(-4).map(func(e): return "%s %.1f" % [str(e["kind"]), float(e["t"])])
			unended.append("seed %d: holder %d (%s, %s), ball at %s, %s" % [SEED + n, h,
					str(w._jobs[h]) if h >= 0 else "-", str(w.ball.mode) if "ball" in w else "-",
					str(w._pos(h)) if h >= 0 else "-", str(tail)])
		if w.over == "kick":
			var thrown: Array = w.happenings.filter(func(h): return str(h["kind"]) == "throwup")
			if not thrown.is_empty():
				kicks.append(w.now() - float(thrown[0]["t"]))
		# Where the time goes: throw to the first gather, and each gather to the ball leaving his
		# hands (a handball, a kick, a spill or a ball-up).
		var got := -1.0
		for h in w.happenings:
			var kind := str(h["kind"])
			if kind == "gather":
				if firsts.size() < n + 1:
					firsts.append(float(h["t"]) - float(w.happenings[0]["t"]))
				got = float(h["t"])
			elif kind in ["handball", "kick", "spill", "ball_up"] and got >= 0.0:
				holds.append(float(h["t"]) - got)
				ways[kind] = int(ways.get(kind, 0)) + 1
				got = -1.0
		for m in minds:
			stood.append_array(m.stood)
			looks += m.looks
	kicks.sort()
	print("  %d of %d ball-ups ended, %d in a kick, %.2f s from the throw in the middle (%.2f-%.2f); %d looks at a loose ball by the first of his side" % [
			ended, SEEDS, kicks.size(), kicks[kicks.size() / 2] if not kicks.is_empty() else NAN,
			kicks[0] if not kicks.is_empty() else NAN, kicks.back() if not kicks.is_empty() else NAN, looks])
	firsts.sort()
	holds.sort()
	print("  throw to the first gather %.2f s in the middle; a man has it %.2f s in the middle (%.2f-%.2f), %d times: %s" % [
			firsts[firsts.size() / 2] if not firsts.is_empty() else NAN, holds[holds.size() / 2] if not holds.is_empty() else NAN,
			holds[0] if not holds.is_empty() else NAN, holds.back() if not holds.is_empty() else NAN, holds.size(), str(ways)])
	_check(ended == SEEDS, "every ball-up comes to an end: %d of %d %s" % [ended, SEEDS, str(unended)])
	_check(looks > 0 and stood.is_empty(), "nobody first of his side to a loose ball stands off it: %s" % str(stood.slice(0, 5)))


## A Tagger set by hand stays on his man "like theyre attached by a cable" (his 18 Dec
## words): he starts beside him, and while on the tag is never more than 10 m off him to
## the end of each ball-up (a man's 0.7 s to react at full pace, and a step or two).
func _test_a_tagger_stays_on_his_man() -> void:
	var home := _in_slot(_side("BRL", true), BERRY, "C")
	var away := _in_slot(_side("WBD", false), BONT, "C")
	var worst := 0.0
	var start := INF
	for n in 10:
		var w = _world(home, away, n, {BERRY: BONT})
		if w == null:
			return
		var j := _at(w, BERRY)
		var b := _at(w, BONT)
		start = minf(start, w._pos(j).distance_to(w._pos(b)))
		var steps := 0
		while w.ok() and w.over == "" and steps < STEPS:
			w.step()
			steps += 1
			# While he is on the tag: first of his side to a loose ball he goes for it, as
			# any man does (DIR-2026-12-21-GROUNDBALL).
			if w._jobs[j] == "tag":
				worst = maxf(worst, w._pos(j).distance_to(w._pos(b)))
		# Or he has won it himself and has it (no job while he has it).
		_check(w._jobs[j] in ["tag", "press", "contest"] or w._holder == j, "Berry's job is his tag's: %s" % w._jobs[j])
	print("  Berry starts %.1f m from Bontempelli, never more than %.1f m off him on the tag" % [start, worst])
	_check(start < 1.5, "at the throw he stands beside him: %.2f m" % start)
	_check(worst < 10.0, "he is never more than 10 m off him in 10 ball-ups: %.1f m" % worst)


## His 21 Dec ruling (DIR-2026-12-21-STRENGTH, "good." to the worked example): the stronger
## gives less, each the other's share of their two Strengths. Walsh on a block (71) against
## Neale (90) gives 56 in 100 of the parting, Neale 44; equal men give half each.
func _test_the_stronger_gives_less() -> void:
	var bb = _cls("BrainBodies")
	var d = _d()
	if bb == null or d == null:
		return
	var s := PackedFloat64Array([71.0, 90.0])
	_check(absf(bb._share(s, 0, 1) - 90.0 / 161.0) < EPS and absf(bb._share(s, 1, 0) - 71.0 / 161.0) < EPS,
			"Walsh gives %.3f, Neale %.3f" % [bb._share(s, 0, 1), bb._share(s, 1, 0)])
	_check(bb._share(PackedFloat64Array(), 0, 1) == 0.5 and bb._share(PackedFloat64Array([60.0, 60.0]), 0, 1) == 0.5,
			"with no Strengths, or equal ones, half each")
	var walsh = _cls("BrainMovement").new(70.0, d, Vector2.ZERO)
	var neale = _cls("BrainMovement").new(70.0, d, Vector2(0.4, 0.0))
	var bodies = bb.new(d)
	bodies.part([walsh, neale], PackedVector2Array([Vector2.ZERO, Vector2(0.4, 0.0)]), 1.0 / 40.0, [], s)
	var walsh_moved: float = absf(walsh.pos.x)
	var neale_moved: float = absf(neale.pos.x - 0.4)
	print("  Walsh moves %.4f m, Neale %.4f m" % [walsh_moved, neale_moved])
	_check(walsh_moved > neale_moved and absf(walsh_moved / (walsh_moved + neale_moved) - 90.0 / 161.0) < 1e-3,
			"standing inside each other, Walsh gives way 56 parts in 100")


## "playmakers think about how they can generate a score from their posesssion" (17 Dec): Marcus
## Bontempelli, a Legend Playmaker, clear with the ball on the run and nobody near him. A long way out his
## DNA makes more of running on with it; running at an open goal he kicks it once a few more
## metres are worth nothing to him, and never runs about in front of it.
func _test_a_playmaker_shoots_when_the_goal_is_on() -> void:
	var home := _side("BRL", true)
	var away := _in_slot(_side("WBD", false), BONT, "C")
	var bp = _cls("BrainPlayer")
	var bw = _cls("BrainWorld")
	var d = _d()
	if bp == null or bw == null or d == null:
		return
	var minds: Array = bp.both_sides(d, home, away)
	var w = bw.make(d, _cls("BrainGround").named(GROUND, d), home, away, SEED, minds)
	_check(w.ok(), "the world is built: %s" % str(w.problems))
	var b := _at(w, BONT)
	var goal: Vector2 = w.ground.goal_centre(-1)
	var out := (Vector2.ZERO - goal).normalized()
	for k in 36:
		w.men[k]["move"].pos = goal + out * 120.0 + out.orthogonal() * (1.5 * (k - 18))
		w.men[k]["move"].vel = Vector2.ZERO
	var tilt: float = w._table.pull(BONT, ["Playmaker/runs on"])
	for far: float in [60.0, 20.0]:
		var at := goal + out * far
		w.men[b]["move"].pos = at
		w.men[b]["move"].vel = -out * 7.0
		w.ball.hold(b, Vector3(at.x, at.y, 1.0))
		w._holder = b
		var view = w.view(b)
		minds[b].think(b, view, w.ground, null)
		var run := {}
		var shot := 0.0
		for o in minds[b].options(view, w.ground, 0.0, false):
			if str(o["ball"]) == "run":
				run = o
			elif int(o["to"]) < 0:
				shot = float(o["worth"])
		var ran := float(minds[b]._best_run(view, w.ground, at, goal)["worth"])
		var want := ran * tilt if far > 50.0 else shot + maxf(ran - shot, 0.0) * tilt
		_check(tilt > 1.0 and ran > shot and absf(float(run["worth"]) - want) < 1e-4,
				"%.0f m out in the clear his DNA makes %.2f of what running on is worth%s: %.3f from %.3f, his kick %.3f"
				% [far, tilt, "" if far > 50.0 else " past his shot", float(run["worth"]), ran, shot])
	# From there he runs it in and kicks it, before the line and without a second lap.
	var least := INF
	var back := 0.0
	w._held_from = w.steps - 80
	for n in 200:
		if not w.ok() or w.over != "" or int(w.ball.mode) != _cls("BrainBall").Mode.HELD:
			break
		w.step()
		var from: float = (w.men[b]["move"].pos as Vector2).distance_to(goal)
		back = maxf(back, from - least)
		least = minf(least, from)
	_check(w.over == "kick" and back < 0.5, "he runs at the open goal and kicks it from %.0f m, never turning back (%.1f m): %s" % [least, back, w.over])
