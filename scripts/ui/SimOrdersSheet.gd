class_name SimOrdersSheet
extends RefCounted
## The "When I sim the week" sheet (row T3.R43, P-66): the standing orders the assistant
## follows, each answer with what it does for you and what it costs (SimOrders), the one you set
## outlined and ticked. A tap sets the line at once and it is kept with the career. A phone and a
## low PC have a page for each question behind a tab; a full PC has all three side by side.
## Opened from Coaching and from the Sim the week question. Look-up and set-up only; the orders
## act when the week is simmed.

const Deal := preload("res://scripts/ui/DealParts.gd")

## The sheet's node name.
const SHEET_NAME := "SimOrders"
## Each question's tab, in a word (its page has its whole title).
const TABS := {"youth": "Selection", "questions": "Questions", "press": "Press"}
## A PC window at least this tall holds the three questions side by side.
const ABREAST := 640.0
## What each sentence of an answer is about, as its picture (StakeIcons.OF): its gain's
## sentences, then its cost's.
const ABOUT := {
	"form": [["development"], ["games", "role"]],
	"kids": [["promise"], ["games", "role"]],
	"usual": [["promise"], ["board"]],
	"players": [["morale"], ["board"]],
	"board": [["board"], ["morale-"]],
	"ask": [["authority"], ["slow~"]],
	"me": [["morale"], ["other"]],
	"assistant": [["record"], ["slow~"]],
}
## Where a sentence turns from its point to what goes with it: the point is set in bold.
const TURNS := [": ", ", and ", ", so ", ", which "]


## Open the sheet over the screen `from` is on. `on_close` runs when it shuts.
static func open(from: Node, on_close := Callable()) -> Control:
	var host := ClubLink.host_of(from)
	if host == null:
		return null
	close_open(host)
	var roomy := ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host))
	var abreast := roomy and UiKit.view_height(host) >= ABREAST
	# With a page for each question the sheet keeps the screen's height, so the tabs stay where
	# they are under a finger.
	var box := UiKit.modal_box(host, 1220.0 if abreast else (900.0 if roomy else 520.0), 0.0,
			UiKit.AUTO_COLOUR, false, not abreast)
	var overlay: Control = box["overlay"]
	overlay.name = SHEET_NAME
	UiKit.close_on_outside_tap(box)
	# However it shuts (Done, a tap outside, Back), the screen under it hears.
	if on_close.is_valid():
		overlay.tree_exited.connect(func() -> void: on_close.call_deferred())
	var v: VBoxContainer = box["body"]
	var head := UiKit.sheet_title("When I sim the week")
	head.name = "SimOrdersTitle"
	v.add_child(head)
	# The plan's name stays on one line.
	var plan := UiKit.lbl("Every match starts on our game plan: %s.\nWe can change it in How we play."
			% CoachReport.plan_label(GameState.club_plan).replace(" ", "\u00a0"), UiKit.SECONDARY, UiKit.TEXT)
	plan.name = "SimOrdersPlan"
	v.add_child(plan)
	var qs := SimOrders.questions()
	# A phone has no room for words beside "Consequence", nor has a PC at the largest text.
	var over := not roomy or UiKit.text_scale > 1.2
	if abreast:
		var cols := UiKit.hbox(UiKit.Space.WIDE)
		v.add_child(cols)
		for q in qs:
			var page := _page(q, 1, UiKit.SECONDARY, over)
			page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(page)
	else:
		_tabbed(v, qs, 2 if roomy else 1, over)
	var done := UiKit.btn("Done", UiKit.NAME, true)
	done.name = "SimOrdersDone"
	done.pressed.connect(func() -> void: overlay.queue_free())
	UiParts.foot(box["footer"], null, [done], roomy)
	return overlay


## Back closes the sheet before the screen sees it. True when it did.
static func close_open(scene: Node) -> bool:
	if scene == null:
		return false
	for c in scene.get_children():
		if c.name == SHEET_NAME and not c.is_queued_for_deletion():
			c.queue_free()
			c.name = "SimOrdersClosing"
			return true
	return false


## The lines as they stand, one short line each: "Selection: Best side on form".
static func summary() -> Array:
	var out: Array = []
	for k in SimOrders.KEYS:
		out.append("%s: %s" % [str(SimOrders.SHORT[k]), SimOrders.label(k, GameState.sim_order(k))])
	return out


## The questions a page each, one showing, with a tab for each ("SimOrdersTab_<q>"). Its answers
## go `across` a row, `over` as in _side(). Two answers have the room for larger words than four.
static func _tabbed(v: VBoxContainer, qs: Array, across: int, over: bool) -> void:
	var tabs := UiKit.hbox(0)
	tabs.name = "SimOrdersTabs"
	v.add_child(tabs)
	var pages := {}
	var show := func(key: String) -> void:
		for k in pages:
			(pages[k] as Control).visible = k == key
			UiKit.paint_tab(tabs.get_node("SimOrdersTab_" + str(k)) as Button, k == key)
	for q in qs:
		var key := str(q["key"])
		var t := UiKit.tab(str(TABS[key]), false)
		t.name = "SimOrdersTab_" + key
		t.custom_minimum_size.y = 44
		t.pressed.connect(func() -> void: show.call(key))
		tabs.add_child(t)
		pages[key] = _page(q, across, UiKit.BODY if (q["options"] as Array).size() < 3 else UiKit.SECONDARY, over)
		v.add_child(pages[key])
	show.call(str(qs[0]["key"]))


## One question: what it asks, when it is asked, and its answers, their words at size `fs`,
## `over` as in _side().
static func _page(q: Dictionary, across: int, fs: int, over: bool) -> VBoxContainer:
	var key := str(q["key"])
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "SimOrderPage_" + key
	var asks := UiKit.vbox(UiKit.Space.SLIM)
	v.add_child(asks)
	var title := UiKit.heading(str(q["title"]), UiKit.H2)
	title.name = "SimOrderTitle_" + key
	asks.add_child(title)
	asks.add_child(UiKit.lbl(str(q["lead"]), UiKit.SECONDARY, UiKit.TEXT))
	var group := GridContainer.new()
	group.name = "SimOrderOptions_" + key
	group.columns = across
	group.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	group.add_theme_constant_override("h_separation", UiKit.GAP)
	group.add_theme_constant_override("v_separation", UiKit.GAP)
	v.add_child(group)
	for o in q["options"]:
		group.add_child(_option(key, o as Dictionary, group, fs, over))
	return v


## One answer, the whole of it the button: its name, then what it does for you and what it
## costs; a tap sets it (outlined and ticked).
static func _option(q: String, o: Dictionary, group: Control, fs: int, over: bool) -> UiParts.RowButton:
	var key := str(o["key"])
	var b := UiParts.RowButton.new()
	b.name = "SimOrder_%s_%s" % [q, key]
	b.least = 48.0
	b.inset(UiKit.Space.PAD, UiKit.Space.PAD, UiKit.Space.EASY)
	b.set_meta("key", key)
	# The answers in a row are one height, each starting at the top.
	b.size_flags_vertical = Control.SIZE_EXPAND_FILL
	(b.row.get_parent() as BoxContainer).alignment = BoxContainer.ALIGNMENT_BEGIN
	(b.row.get_parent() as BoxContainer).add_theme_constant_override("separation", UiKit.Space.CLOSE)
	b.row.size_flags_vertical = Control.SIZE_FILL
	var named := UiKit.lbl(str(o["label"]), UiKit.NAME if fs == UiKit.SECONDARY else UiKit.HEADING, UiKit.TEXT, true)
	named.name = "OptionName"
	named.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.row.add_child(named)
	for side in 2:
		b.under(_side(["Gain", "Consequence"][side], str(o[["gain", "cost"][side]]), ABOUT[key][side], fs, over))
	NewsFront._ignore_mouse(b.get_child(0))
	b.pressed.connect(func() -> void:
		GameState.set_sim_order(q, key)
		for n in group.get_children():
			UiKit.paint_choice(n as Button, str(n.get_meta("key")) == key))
	UiKit.paint_choice(b, GameState.sim_order(q) == key)
	return b


## One side of an answer: "Gain" or "Consequence" in its ink, and beside it, or under it where it
## stands `over` them, each sentence of `said` with its picture from `about`.
static func _side(mark: String, said: String, about: Array, fs: int, over: bool) -> BoxContainer:
	var ink := UiKit.stake_ink(mark)
	var row: BoxContainer = UiKit.vbox(UiKit.Space.THIN) if over else UiKit.hbox(UiKit.Space.CLOSE)
	row.name = "Option" + mark
	var tag := UiKit.line(mark, fs, ink, true)
	if not over:
		tag.custom_minimum_size.x = UiKit.mark_w("Consequence", fs)
	tag.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	row.add_child(tag)
	var lines := UiKit.vbox(UiKit.Space.TIGHT)
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(lines)
	var sentences := said.trim_suffix(".").split(". ", false)
	for i in sentences.size():
		var h := UiKit.hbox(UiKit.Space.CLOSE)
		h.add_child(Deal.icon(str(about[mini(i, about.size() - 1)]), UiParts.STAKE_ICON, ink))
		h.add_child(_sentence(sentences[i] + ".", fs))
		lines.add_child(h)
	return row


## A sentence with its point in bold: all of it, or up to where it turns to what goes with it.
static func _sentence(words: String, fs: int) -> RichTextLabel:
	var cut := words.length()
	for turn in TURNS:
		var at := words.find(str(turn))
		if at > 0:
			cut = mini(cut, at)
	var r := NameInk.rich(fs, UiKit.TEXT)
	r.text = "[b]%s[/b]%s" % [words.left(cut), words.substr(cut)]
	r.set_meta("plain", words)
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return r
