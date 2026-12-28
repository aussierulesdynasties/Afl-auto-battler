extends SceneTree
## godot --headless --path . --script tests/run_newsfront_tests.gd
## League news as a front page (director, 2026-10-14): the round's items become a
## lead story, a few secondary stories and grouped briefs. Every item stays on
## the page exactly once, repeats are grouped, the lead follows a fixed rule,
## the hub's small front page sits under the ladder, and a real tap opens it.

const Tap := preload("res://tests/tap.gd")

## The screens' controls, by name, in one place (tests/screens).
const Hub := preload("res://tests/screens/hub.gd")

var _state: Node
var _router: Node
var _db: Node
var _nf: GDScript
var _ui: GDScript
const SUITE_SEED := 2027
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)


func _settle(n := 6) -> void:
	for i in range(n):
		await process_frame


func _item(kind: String, text: String, when := "Round 1", year := 2027) -> Dictionary:
	return {"year": year, "when": when, "kind": kind, "text": text}


## A round like the director's screenshot, newest first.
func _round_one() -> Array:
	var a: String = _db.club_name("GEE")
	var b: String = _db.club_name("SYD")
	var c: String = _db.club_name("HAW")
	var d: String = _db.club_name("PAD")
	var items := [
		_item("media", "Post-match: 'It clearly hurt us...'"),
		_item("mro", "Kane Farrell (%s) was fined by the MRO for rough conduct." % d),
		_item("injury", "Josh Battle (%s) is out for 8 weeks with a hand." % c),
		_item("game", "Shannon Neale kicked 9 goals for %s against %s." % [a, b]),
	]
	for i in range(15):
		items.append(_item("milestone", "Debutant%d Kicker kicked his first AFL goal for %s." % [i, [a, b, c, d][i % 4]]))
	return items


func _texts(node: Node, out: Array) -> void:
	if node is Label:
		out.append((node as Label).text)
	elif node is RichTextLabel:
		out.append((node as RichTextLabel).get_parsed_text())
	for c in node.get_children():
		_texts(c, out)


func _run() -> void:
	await process_frame
	_nf = load("res://scripts/ui/NewsFront.gd")
	_ui = load("res://scripts/ui/UiKit.gd")
	_state = root.get_node("GameState")
	_router = root.get_node("Router")
	_db = root.get_node("GameDB")
	_state.autosave_enabled = false
	# These tests drive the hub for other things: no club card opens over it.
	_state.event_sheets = false
	_state.save_path = "user://test_newsfront.save"
	_state.settings_path = "user://test_newsfront.cfg"
	# Return visits: the first-visit intros (FirstVisitIntro.gd) have their own suite.
	for key in load("res://scripts/ui/FirstVisitIntro.gd").TEXT:
		_state.set_setting("seen_%s_intro" % key, true)
	_state.delete_saved_career()
	await _t("_test_pure", ["MEL"])
	await _t("_test_page")
	await _t("_test_hub", [Vector2i(1280, 720), true])
	await _t("_test_hub", [Vector2i(390, 844), false])
	print(Ran.line("Newsfront", self))
	for f in _failures:
		print("  FAIL: " + f)
	quit(1 if not _failures.is_empty() else 0)


func _test_pure(me: String) -> void:
	var items := _round_one()
	var page = _nf.build(items, me)
	var all = _nf.all_stories(page)
	_check(all.size() == items.size(), "Every item of the round is on the page (%d of %d)" % [all.size(), items.size()])
	var texts := {}
	for st in all:
		texts[str(st["text"])] = int(texts.get(str(st["text"]), 0)) + 1
	var each_once := true
	for it in items:
		if int(texts.get(str(it["text"]), 0)) != 1:
			each_once = false
	_check(each_once, "No item is lost or repeated")
	_check(str(page["lead"]["name"]) == "Shannon Neale" and str(page["lead"]["headline"]).contains("nine against"),
			"A nine-goal haul leads the round, against its opponent (%s)" % str(page["lead"]["headline"]))
	_check(str(page["lead"]["club"]) == "GEE", "The lead story belongs to the club involved")
	var firsts: Dictionary = {}
	for b in page["briefs"]:
		if b["key"] == "first_goals":
			firsts = b
	_check(not firsts.is_empty() and firsts["entries"].size() == 15, "The 15 first goals are one block")
	_check(str(firsts.get("title", "")) == "First AFL goals", "That block is called First AFL goals")
	var repeats := 0
	for st in [page["lead"]] + page["secondary"]:
		if str(st["text"]).contains("first AFL goal"):
			repeats += 1
	_check(repeats == 0, "First goals are never a headline of their own")
	_check(page["secondary"].size() >= 2 and page["secondary"].size() <= 3, "Two or three secondary stories (%d)" % page["secondary"].size())
	_check(page["dateline"] == "2027  Round 1", "The round and year are the dateline (%s)" % page["dateline"])
	var yours := 0
	for st in all:
		if bool(st["mine"]):
			yours += 1
	_check(yours == 1, "Only your press quote is marked as yours (%d)" % yours)
	var again = _nf.build(items.duplicate(), me)
	_check(again["lead"]["text"] == page["lead"]["text"] and again["secondary"].size() == page["secondary"].size(), "The same round always gives the same page")
	var big_injury := _item("injury", "Big Name (%s) is out for 16 weeks with a knee." % _db.club_name("GEE"))
	var p2 = _nf.build([big_injury, items[3]], me)
	_check(str(p2["lead"]["name"]) == "Big Name", "A 16-week injury to a star outranks a six-goal haul (%s)" % p2["lead"]["headline"])
	var prem = _nf.build([items[3], _item("premiers", "%s are the 2027 premiers." % _db.club_name("MEL"))], me)
	_check(prem["lead"]["kind"] == "premiers", "The premiership leads")
	var tie_a := _item("trade", "Trade: one.")
	var tie_b := _item("trade", "Trade: two.")
	_check(_nf.build([tie_a, tie_b], me)["lead"]["text"] == "Trade: one.", "Equal weight keeps the feed's order")
	var old := _item("game", "Old Hand kicked 7 goals for %s against %s." % [_db.club_name("GEE"), _db.club_name("SYD")], "Round 0")
	var two := items + [old]
	_check(_nf.rounds(two).size() == 2 and _nf.latest_round(two).size() == items.size(), "The page is the newest round; older ones are earlier")
	_check(_nf.build([], me)["count"] == 0, "An empty feed makes an empty page")
	var press: Dictionary = _nf.story(_item("media", "Post-match: 'Our method stood up.' The board bought it: board +2."), me)
	_check(str(press["headline"]) == "“Our method stood up.”", "A real press item's headline is the answer alone (%s)" % press["headline"])
	# Bug bash 4: an answer that says "him" is quoted with the player it is about.
	var on: Dictionary = _nf.story(_item("media", "Post-match, on Isaiah Dudley: 'Credit to him and the whole group.' The players lifted."), me)
	_check(str(on["headline"]) == "“Credit to him and the whole group.”" and str(on["standfirst"]).contains("Isaiah Dudley"),
			"A press quote about one player names him under the quote (%s / %s)" % [on["headline"], on["standfirst"]])
	# Bug bash 4: a goal haul led the page in half of all weeks, the same
	# headline two weeks running. A six sits under the club's own news; a haul
	# never follows a haul as the lead while another story can lead.
	var gee: String = _db.club_name("GEE")
	var syd: String = _db.club_name("SYD")
	var six := _item("game", "Six Goals kicked 6 goals for %s against %s." % [gee, syd], "Round 2")
	var close_one := _item("media", "Post-match: 'We held on.'", "Round 2")
	_check(str(_nf.build([six, close_one], me)["lead"]["kind"]) == "media", "A six-goal haul no longer outranks the club's own story")
	var wk1 := [_item("game", "Big Haul kicked 9 goals for %s against %s." % [gee, syd], "Round 1"),
			_item("injury", "Hurt Man (%s) is out for 3 weeks with a hand." % syd, "Round 1")]
	var wk2 := [_item("game", "Other Haul kicked 9 goals for %s against %s." % [syd, gee], "Round 2"),
			_item("injury", "Sore Man (%s) is out for 4 weeks with a knee." % gee, "Round 2")]
	var lead2: Dictionary = _nf.front(wk2 + wk1, me)["lead"]
	var lead1: Dictionary = _nf.front(wk1, me)["lead"]
	_check(str(lead1["headline"]) == "Big Haul bags nine against %s" % syd and str(lead2["name"]) == "Sore Man",
			"A haul doesn't lead the week after a haul led (%s, then %s)" % [lead1["headline"], lead2["headline"]])
	var only_hauls: Dictionary = _nf.front([wk2[0]] + wk1, me)["lead"]
	_check(str(only_hauls["name"]) == "Other Haul", "With nothing else big enough, the haul still leads (%s)" % only_hauls["headline"])


func _test_page() -> void:
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("MEL", _db.club_list("MEL"))
	_state.tutorials = false
	var old := _item("game", "Old Hand kicked 7 goals for %s against %s." % [_db.club_name("GEE"), _db.club_name("SYD")], "Pre-season")
	var items := _round_one() + [old]
	root.size = Vector2i(1280, 720)
	await _settle()
	var body := VBoxContainer.new()
	root.add_child(body)
	_nf.fill(body, items, "MEL", true)
	await _settle()
	var texts: Array = []
	_texts(body, texts)
	var blob := "\n".join(texts)
	_check(not blob.contains("Difficulty"), "The front page does not carry the difficulty")
	_check(blob.contains("2027  Round 1"), "The dateline reads the round and year")
	var present := true
	for it in items:
		var s = _nf.story(it, "MEL")
		var needle := str(s["name"]) if str(s["name"]) != "" else str(s["text"])
		if str(s["kind"]) == "media":
			needle = "It clearly hurt us"
		if not blob.contains(needle):
			present = false
			push_error("missing on page: " + needle)
	_check(present, "Every item of the feed is on the page (round and earlier)")
	# The older round's story sits only under Earlier, not on the front page too.
	var old_lines := 0
	var old_on_front := 0
	for lb in body.find_children("*", "Label", true, false) + body.find_children("*", "RichTextLabel", true, false):
		var t := (lb as Label).text if lb is Label else (lb as RichTextLabel).get_parsed_text()
		if not t.contains("Old Hand"):
			continue
		old_lines += 1
		var earlier := false
		var up: Node = lb
		while up != null and up != body:
			earlier = earlier or str(up.name).contains("EarlierLine")
			up = up.get_parent()
		if not earlier:
			old_on_front += 1
	_check(old_lines >= 1 and old_on_front == 0, "An older round's story is only under Earlier (%d lines, %d on the front)" % [old_lines, old_on_front])
	# The lead says whose it is with its crest and club name, a smaller story with the tag.
	var lead_said: Array = []
	_texts(Hub.lead_story(self, body, true), lead_said)
	_check(blob.contains("Our club") or "\n".join(lead_said).contains(_db.club_name("MEL")),
			"Our own item is marked as ours")
	_check(Hub.lead_story(self, body, true) != null and Hub.secondary_stories(self, body, true) != null, "Lead and secondary stories are there")
	var firsts := 0
	for t in texts:
		if str(t).contains("first AFL goal"):
			firsts += 1
	_check(firsts == 0, "No 'first AFL goal' line repeats on the page")
	var head: Control = Hub.headline(self, body, true)
	_check(head != null and head.get_theme_color("font_color") != _ui.TEXT, "The lead headline is in the club's colour")
	body.queue_free()

	# Names wear their club's ink everywhere, red clubs included; plain lines go through NameInk.
	var ade: String = _db.player_display_name(_db.club_list("ADE")[0])
	var melp: String = _db.player_display_name(_db.club_list("MEL")[0])
	var ink_items := [
		_item("mro", "%s (%s) has been suspended for 2 matches for rough conduct." % [melp, _db.club_name("MEL")]),
		_item("milestone", "%s reached 100 career goals." % ade),
		_item("development", "%s (%s) has lifted to OVR 88, up 2 this season." % [ade, _db.club_name("ADE")]),
	]
	var idx = load("res://scripts/ui/NameInk.gd").from_clubs(["ADE", "MEL"])
	var b2 := VBoxContainer.new()
	root.add_child(b2)
	_nf.fill(b2, ink_items, "COL", true, idx)
	await _settle()
	var coloured := 0
	for rl in b2.find_children("*", "RichTextLabel", true, false):
		if (rl as RichTextLabel).text.contains("[color"):
			coloured += 1
	_check(coloured >= 2, "Names in milestone and league lines are in their club's ink (%d)" % coloured)
	var mro_row: Label = null
	for lb in b2.find_children("*", "Label", true, false):
		if (lb as Label).text.contains(melp) and (lb as Label).text.contains("suspended"):
			mro_row = lb
	# A lead sits on its club's tinted panel, where the red is lifted to read (row 109).
	# Lifting keeps the ink's hue (UiKit._lift_on). Melbourne's picked ink is #F03C4A
	# (UiKit.CLUB_INKS): r 240, g 60, b 74, so its hue is 360 - (74 - 60) / (240 - 60) x 60
	# = 355.33 degrees, saturation 180 / 240 = 0.75; a lift on either surface takes at
	# most a few 0.02 steps off that, so it stays above the 0.45 a red reads at
	# (UiKit.club_name_colour), whether the row is in the lead or not.
	var mel_ink: Color = mro_row.get_theme_color("font_color") if mro_row != null else _ui.TEXT
	_check(mro_row != null and absf(mel_ink.h * 360.0 - 355.33) < 0.5 and mel_ink.s > 0.45
			and mel_ink != _ui.TEXT, "A red club's player is in the club's red, not plain white (hue %.2f, sat %.2f)" % [mel_ink.h * 360.0, mel_ink.s])
	b2.queue_free()


func _test_hub(size: Vector2i, wide: bool) -> void:
	var tag := "%dx%d" % [size.x, size.y]
	_state.reset()
	_state.replay_seed = SUITE_SEED
	_state.start_season("MEL", _db.club_list("MEL"))
	_state.tutorials = false
	_state.news = _round_one()
	# Stories dated before the week the coach is in: the page still says the week
	# (director 2026-11-13, "Header should say Round 1").
	for it in _state.news:
		it["when"] = "Pre-season"
	root.size = size
	_router.stack = []
	_router.go("main")
	await _settle()
	_router.go("hub")
	await _settle(10)
	var hub: Node = current_scene
	var card: Control = Hub.news_card(self, hub, true)
	var lad: Control = Hub.ladder_section(self, hub, true)
	_check(card != null and lad != null, "%s: the hub has the news card and the ladder" % tag)
	if card == null or lad == null:
		return
	if wide:
		var lr := lad.get_global_rect()
		var cr := card.get_global_rect()
		# This week's opposition and our season stand over it in the column beside the ladder.
		_check(cr.position.x >= lr.end.x - 1.0 and cr.position.y >= lr.position.y - 1.0 and cr.position.y < lr.end.y,
				"%s: the front page stands beside the ladder (%s beside %s)" % [tag, cr, lr])
		var view := Rect2(Vector2.ZERO, Vector2(size.x, size.y - 70))
		_check(view.encloses(cr) and view.encloses(lr), "%s: ladder and front page are both in view without scrolling (%s, %s)" % [tag, cr, lr])
	var texts: Array = []
	_texts(card, texts)
	var blob := "\n".join(texts)
	_check(blob.contains("Shannon Neale") and blob.contains("bags nine"), "%s: the card leads with the round's big story" % tag)
	var more: Button = Hub.news_more(self, hub, true)
	var why: String = await Tap.tap(more) if more != null else "missing"
	await _settle(8)
	_check(why == "" and Hub.news_feed(self, hub, true) != null, "%s: a real tap on the card opens the front page (%s)" % [tag, why])
	var feed: Control = Hub.news_feed(self, hub, true)
	if feed != null:
		var top := Hub.lead_story(self, feed, true)
		_check(top != null and Rect2(Vector2.ZERO, Vector2(size)).encloses(top.get_global_rect()), "%s: the lead story is on screen" % tag)
		var date: Label = Hub.dateline(self, feed, true)
		var want := "%d  %s" % [int(_state.season_year), _state.season.round_name(_state.season.round_index)]
		_check(date != null and date.text == want, "%s: the page is dated by the hub's week, '%s' (got '%s', pre-season %s)"
				% [tag, want, date.text if date != null else "missing", str(_state.preseason_active())])
		var card_date: Label = Hub.dateline(self, card, true)
		_check(card_date != null and card_date.text == want, "%s: the card is dated by the hub's week too" % tag)
		var close: Button = null
		for b in feed.find_children("*", "Button", true, false):
			if (b as Button).text == "Close":
				close = b
		var closed: String = await Tap.tap(close) if close != null else "missing"
		await _settle(4)
		_check(closed == "" and Hub.news_feed(self, hub, true) == null, "%s: Close closes it" % tag)
