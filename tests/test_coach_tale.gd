extends RefCounted
## Run by tests/run_coach_tale_tests.gd (suite "coach_tale").
## Your coaching career in chapters (CoachTale.gd): a pinned story for a
## hand-built career, nothing at all for a coach with nothing to tell, every
## number and name traced to the record, the same story every time, and the
## save left as it was.

const Tale := preload("res://scripts/sim/CoachTale.gd")
const NAMES := {"FRE": "Fremantle", "GEE": "Geelong", "MEL": "Melbourne", "STK": "St Kilda", "COL": "Collingwood"}
const PEOPLE := {"kid": "Joe Day", "star": "Sam Hill", "gun": "Tom Price", "old": "Max Roe"}

var _tree: SceneTree
var checks := 0
var failures: Array[String] = []


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures.append(message)
		push_error(message)


const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func run(tree: SceneTree) -> void:
	_tree = tree
	await _tree.process_frame
	_t("_test_bank_is_sound")
	_t("_test_nothing_to_tell")
	_t("_test_whole_career")
	_t("_test_every_phrase_is_filled")
	_t("_test_numbers_are_facts")
	_t("_test_players_you_never_had")
	_t("_test_old_club")
	_t("_test_long_career_stays_short")
	_t("_test_writes_nothing")
	print(Ran.line("Coach tale", self))
	for f in failures:
		print("  FAIL: " + f)


## One honour-roll season: your club, where it finished, who played the Grand Final.
func _year(y: int, club: String, pos: int, premier := "GEE", runner := "COL", more := {}) -> Dictionary:
	var ladder := []
	for i in range(18):
		ladder.append("X%d" % i)
	if club != "":
		ladder[pos - 1] = club
	var e := {"year": y, "my_club": club, "my_position": pos, "premier": premier, "runner_up": runner,
			"my_finals": "GF" if club in [premier, runner] else ("EF1" if pos <= 8 else ""), "ladder_order": ladder}
	e.merge(more, true)
	return e


func _spell(code: String, from: int, to := 0, came := "", left := "") -> Dictionary:
	return {"code": code, "from": from, "to": to, "came": came, "left": left}


func _ctx(clubs: Array, roll: Array, more := {}) -> Dictionary:
	var out := {"clubs": clubs, "roll": roll, "verdicts": [], "left": {}, "year": int(roll[-1]["year"]) if not roll.is_empty() else 2027,
			"over": false, "retired": 0, "coty": [], "drafted": func(id): return [2028, 34, "national"] if id == "kid" else [],
			"player": func(id): return str(PEOPLE.get(id, "")), "club_name": func(code): return str(NAMES.get(code, code))}
	out.merge(more, true)
	return out


## Fremantle 2027 to 2033 (last, a warning, a lost Grand Final, the flag, the
## sack), then St Kilda until the second sack.
func _career() -> Dictionary:
	var left := {}
	Departures.add(left, "star", 2031, "", "FRE", "traded", "MEL", {"coach": Departures.YOU, "asked": "home"})
	Departures.add(left, "gun", 2034, "", "COL", "traded", "STK", {"coach": "c9"})
	var roll := [
		_year(2027, "FRE", 18),
		_year(2028, "FRE", 15),
		_year(2029, "FRE", 6),
		_year(2030, "FRE", 2, "GEE", "FRE"),
		_year(2031, "FRE", 1, "FRE", "GEE", {"brownlow": [{"id": "kid", "club": "FRE"}]}),
		_year(2032, "FRE", 12, "GEE", "COL", {"norm_smith": [{"id": "star", "club": "MEL"}]}),
		_year(2033, "FRE", 17),
		_year(2034, "STK", 11, "FRE", "COL"),
		_year(2035, "STK", 9, "GEE", "COL", {"coleman": [{"id": "gun", "club": "STK"}]}),
		_year(2036, "STK", 16),
	]
	return _ctx([_spell("FRE", 2027, 2033, "first job", "sacked"), _spell("STK", 2034, 2036, "sacked", "sacked")], roll,
			{"left": left, "over": true, "verdicts": [{"year": 2028, "verdict": "Final warning: end next season under 30% and you are gone."}]})


func _all_text(story: Array) -> String:
	return "\n".join(PackedStringArray(story.map(func(c): return str(c["text"]))))


func _test_bank_is_sound() -> void:
	_check(CareerTale.validate(Tale.bank()["angles"]) == [], "the phrase bank is sound: %s" % [CareerTale.validate(Tale.bank()["angles"])])
	for a in Tale.bank()["angles"]:
		for ph in Tale.bank()["angles"][a]["coach"]:
			_check(CopyRules.check(str(ph).replace("_", "")) == [], "%s keeps the copy rules: %s" % [a, ph])
	for k in Tale.bank()["titles"]:
		_check(not (Tale.bank()["titles"][k] as Array).is_empty(), "title %s has words" % k)


func _test_nothing_to_tell() -> void:
	_check(Tale.tell(_ctx([_spell("FRE", 2027)], [])) == [], "no season finished: no story")
	_check(Tale.tell(_ctx([], [])) == [], "no club: no story")
	_check(Tale.last_line(_ctx([_spell("FRE", 2027)], [_year(2027, "FRE", 9)])) == "", "still coaching: no closing line")


func _test_whole_career() -> void:
	var ctx := _career()
	var story := Tale.tell(ctx)
	_check(story.map(func(c): return [c["club"], c["from"], c["to"]]) == [["FRE", 2027, 2031], ["FRE", 2032, 2033], ["STK", 2034, 2036]],
			"a chapter ends with the flag and with the job: %s" % [story.map(func(c): return [c["club"], c["from"], c["to"]])])
	if story.size() != 3:
		return
	var said := _all_text(story)
	for want in ["wooden spoon", "lost it to Geelong", "beat Geelong", "Joe Day, the kid you took at pick 34 in 2028, won the Brownlow in 2031",
			"two years after the flag, they sacked you", "a second go", "Fremantle won the 2034 flag without you, the year after they sacked you",
			"You traded for Tom Price from Collingwood after 2034, and he won the Coleman in 2035"]:
		_check(said.to_lower().contains(str(want).to_lower()), "the story says \"%s\": %s" % [want, said])
	_check(Tale.last_line(ctx) == "Ten seasons, two clubs, one flag.", "the closing line: %s" % Tale.last_line(ctx))
	for c in story:
		_check((c["beats"] as Array).size() <= Tale.MAX_SENTENCES, "%s is short" % c["title"])
		_check(str(c["title"]) != "", "the chapter has a name")
	_check(Tale.tell(_career()) == story, "the same career always tells the same story")


func _test_every_phrase_is_filled() -> void:
	var angles: Dictionary = Tale.bank()["angles"]
	for ctx in [_career(), _ctx([_spell("FRE", 2027, 2027, "", "poached"), _spell("MEL", 2028, 2029, "poached", "")],
			[_year(2027, "FRE", 1), _year(2028, "MEL", 3, "FRE", "MEL"), _year(2029, "MEL", 2, "MEL", "FRE")])]:
		for c in Tale.tell(ctx):
			_check(not str(c["text"]).contains("{") and not str(c["text"]).contains("  ") and not str(c["text"]).contains(" ,"),
					"no slot left open: %s" % c["text"])
			_check(not str(c["text"]).contains(" .") and str(c["text"]).ends_with("."), "whole sentences: %s" % c["text"])
	_check(angles.size() >= 30, "the bank covers the angles")


## Every number in a sentence is one of its facts.
func _test_numbers_are_facts() -> void:
	var re := RegEx.create_from_string("[0-9]+")
	for c in Tale.tell(_career()):
		for b in c["beats"]:
			var facts := " ".join(PackedStringArray((b["facts"] as Dictionary).values().map(func(v): return str(v))))
			for m in re.search_all(str(b["text"])):
				_check(facts.contains(m.get_string()), "%s is a fact of \"%s\"" % [m.get_string(), b["text"]])


## A rival's move, a man you inherited and one the save cannot name are left out.
func _test_players_you_never_had() -> void:
	var left := {}
	Departures.add(left, "star", 2028, "", "FRE", "traded", "MEL", {"coach": "c12"})
	Departures.add(left, "nobody", 2028, "", "FRE", "traded", "MEL", {"coach": Departures.YOU})
	var won := {"brownlow": [{"id": "star", "club": "MEL"}, {"id": "nobody", "club": "MEL"}]}
	var roll := [_year(2027, "FRE", 9), _year(2028, "FRE", 10, "FRE", "GEE", {"my_bf": [{"id": "old"}]}), _year(2029, "FRE", 9, "GEE", "COL", won)]
	var said := _all_text(Tale.tell(_ctx([_spell("FRE", 2027)], roll, {"left": left})))
	_check(said != "", "there is a story")
	for who in ["Sam Hill", "Max Roe", "nobody"]:
		_check(not said.contains(who), "%s is not yours to claim: %s" % [who, said])


## A Grand Final against the club that sacked you is told as one.
func _test_old_club() -> void:
	var clubs := [_spell("FRE", 2027, 2028, "", "sacked"), _spell("MEL", 2029, 0, "sacked", "")]
	var roll := [_year(2027, "FRE", 17), _year(2028, "FRE", 17), _year(2029, "MEL", 4), _year(2030, "MEL", 1, "MEL", "FRE")]
	var said := _all_text(Tale.tell(_ctx(clubs, roll)))
	_check(said.contains("Fremantle, the club that sacked you"), "the beaten side is the old club: %s" % said)
	clubs[0]["left"] = "poached"
	said = _all_text(Tale.tell(_ctx(clubs, roll)))
	_check(said.contains("Fremantle, your old club"), "walked out on, not sacked by: %s" % said)


func _test_long_career_stays_short() -> void:
	var roll := []
	for y in range(2027, 2077):
		var flag: bool = (y - 2027) % 4 == 3
		roll.append(_year(y, "FRE", 1 + (y % 9), "FRE" if flag else "GEE", "COL"))
	var story := Tale.tell(_ctx([_spell("FRE", 2027)], roll))
	_check(story.size() == Tale.MAX_CHAPTERS, "%d chapters for 50 seasons" % story.size())
	_check(int(story[0]["from"]) == 2027 and int(story[-1]["to"]) == 0, "first season to now")
	for i in range(1, story.size()):
		_check(int(story[i]["from"]) == int(story[i - 1]["to"]) + 1, "no season falls between chapters")


func _test_writes_nothing() -> void:
	var ctx := _career()
	var before := var_to_str([ctx["clubs"], ctx["roll"], ctx["verdicts"], ctx["left"]])
	Tale.tell(ctx)
	Tale.last_line(ctx)
	_check(var_to_str([ctx["clubs"], ctx["roll"], ctx["verdicts"], ctx["left"]]) == before, "the record is left as it was")
