class_name StatGuide
extends RefCounted
## The in-game stat guide: one short line per rated stat (what it is and what
## it changes in a match), grouped, plus a few lines on how ratings fit
## together. Kept short on purpose (director, 2026-10-14: "condense it, keep
## only the essential info"). Detail that changes with the engine lives in
## the screens that show it, not here.

## key -> [one line]
## The 18 attributes in card order, each from what it drives in the match
## (docs/RATING_REBUILD.md §2).
const STATS := {
	"speed": ["Pace. Breaks the lines in open play, gets clear of his man and runs down the ball carrier."],
	"endurance": ["Running power. He tires more slowly, so he stays at his best deeper into the game."],
	"strength": ["Body strength. Breaks tackles and holds his ground in one-on-one and ruck contests."],
	"work_rate": ["Runs both ways. Spreads from the contest to link up, then works back to keep the pressure on."],
	"kicking": ["Kicks the ball long and to a team-mate. Good kicks move it forward and find targets inside 50."],
	"handballing": ["Gets the handball away cleanly, most of all in a tackle. Fewer holding-the-ball frees."],
	"marking": ["Clean hands. Marks on the lead and on the switch, so team-mates can kick to him and we keep it."],
	"contested_marking": ["Wins the ball in the air in a pack or one-on-one, most of all inside 50. Key forwards live on it."],
	"one_on_one": ["Beats his man in the air. Spoils, and stops forwards marking in packs and on the lead."],
	"contested_ball": ["Wins the clearance and holds the ball in a tackle or the wet. Our inside mids win or lose the stoppages."],
	"goalkicking": ["Kicks straight. Turns his shots into goals instead of behinds."],
	"ruck": ["Wins the hit-outs at the bounce and stoppages. Our first ruck matters."],
	"vision": ["Finds the team-mate in the better spot. Hits targets going inside 50 and sets up shots."],
	"reading_play": ["Reads the play. Cuts off their kicks, roams off his man to intercept and starts our attack from half-back."],
	"pressure": ["Tackles and hurries the opposition. Most of our defence comes from it."],
	"forward_craft": ["Finds space inside 50. Leads, crumbs and gets to the right spot, so he is the one who gets the shot."],
	"discipline": ["Fewer clangers, free kicks against, 50s and reports. Higher is cleaner."],
	"durability": ["Stays on the park. Durable players get hurt less often."],
}

## [heading, [stat keys]] in the order they read.
const GROUPS := Attributes.GROUPS

## The guide's general topics: [heading, text], in the order they read.
const TOPICS := [
	["Overall (OVR)", "A player's rating, mostly from the stats his position relies on. Clubs value players by it at the draft and the trade table."],
	["Potential (POT)", "Where we expect him to peak. It is not a limit. His growth slows as he nears it."],
	["Team strengths", "Contest is our stoppage work. Attack is our forwards and our midfielders' running. Defence is our defenders' pressure and how they read the play."],
	["Injuries and legs", "Every player risks injury each game. Durability lowers the risk. Tired players win less ball. Rotate them from the coach's box."],
	["Development and training", "Players earn development every game. What each one is developing as decides where it goes. A stat costs more the higher it already is. Past POT it costs much more."],
	["Contracts", "After the Grand Final, re-sign or release players, sign free agents and trade."],
]


## A topic's page text. Before free agency (to 2011, EraRules) Contracts says
## what the off-season had then.
static func topic_text(t: Array) -> String:
	if str(t[0]) == "Contracts" and not EraRules.on("free_agency"):
		return "After the Grand Final, re-sign or release players, sign delisted players and trade."
	return str(t[1])


## The stat's one-line description; empty when it has none.
static func short(key: String) -> String:
	return str((STATS.get(key, [""]) as Array)[0])


## The stat's label (Attributes.label).
static func _label_for(key: String) -> String:
	return Attributes.label(key)


## One line under each topic tile so a coach knows what's behind it.
const TEASERS := {
	"Overall (OVR)": "How a player is rated",
	"Potential (POT)": "Where he could peak",
	"Team strengths": "Contest, attack, defence",
	"Injuries and legs": "Durability and rotation",
	"Development and training": "How players improve",
	"Contracts": "Re-sign, release, trade",
}


## Every tile in the order it reads: [id, title, teaser]. The stat groups come
## first, then the topics. A tile's id names its button (Tile_<id>) and page.
static func tiles() -> Array:
	var out: Array = []
	for i in GROUPS.size():
		var g: Array = GROUPS[i]
		var names: Array = []
		for key in g[1]:
			names.append(_label_for(str(key)))
		out.append(["group%d" % i, str(g[0]), ", ".join(names)])
	for i in TOPICS.size():
		var t: Array = TOPICS[i]
		out.append(["topic%d" % i, str(t[0]), str(TEASERS.get(str(t[0]), ""))])
	return out


## From this width the topics stand beside the page they open; under it the page takes their place.
const WIDE := 860.0
## The topics' column on a wide screen, and the most the names' column takes of the page beside it.
const LIST_W := 270.0
const NAME_W := 170.0
## A page's type, [names, words]: the usual, and a wide screen's while the page then stands no
## taller than the topics beside it (_type).
const TYPE := [[UiKit.NAME, UiKit.BODY], [UiKit.HEADING, UiKit.NAME]]


## Open the guide as a modal over `parent`: its topics down a list, each opening a short page,
## beside them on a wide screen and in their place on a phone. Returns the overlay so the scene
## can close it from the back button; call `back(overlay)` first so Back steps a page to the list.
static func show(parent: Control) -> Control:
	var wide := UiKit.view_width(parent) >= WIDE
	var box := UiKit.modal_box(parent, 1000.0 if wide else 560.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "StatGuide"
	overlay.set_meta("wide", wide)
	UiKit.close_on_outside_tap(box)
	overlay.set_meta("body", box["body"])
	overlay.set_meta("foot", box["footer"])
	# On a short screen the rows close up, so the list never scrolls.
	overlay.set_meta("row", clampf((UiKit.view_height(parent) - 200.0) / tiles().size() - UiKit.Space.TIGHT, 32.0, 46.0))
	overlay.set_meta("page_w", minf(1000.0 if wide else 560.0, UiKit.view_width(parent) - 24.0) - 2.0 * UiKit.Space.COLUMN
			- (LIST_W * UiKit.text_scale + UiKit.Space.SPREAD if wide else 0.0))
	if wide:
		open_page(overlay, str(tiles()[0][0]))
	else:
		_show_grid(overlay)
	return overlay


## Back on a page that took the topics' place returns to them and reports true; on the topics
## (or beside them, or on a closed guide) it reports false so the caller closes the guide.
static func back(overlay: Control) -> bool:
	if not is_instance_valid(overlay) or bool(overlay.get_meta("wide", false)) or str(overlay.get_meta("page", "")) == "":
		return false
	_show_grid(overlay)
	return true


## Shows guide page id in overlay (a stat group's stats with their lines, or a topic): beside the
## topics on a wide screen; on a phone with All topics back to them at its foot.
static func open_page(overlay: Control, id: String) -> void:
	var v: VBoxContainer = overlay.get_meta("body")
	var wide := bool(overlay.get_meta("wide"))
	_clear(v)
	overlay.set_meta("page", id)
	var page := UiKit.vbox(UiKit.Space.PAD)
	page.name = "GuidePage_" + id
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if wide:
		var h := UiKit.hbox(UiKit.Space.SPREAD)
		v.add_child(h)
		var list := UiKit.vbox(UiKit.GAP)
		list.add_child(UiKit.sheet_title("Stat guide"))
		list.add_child(_topics(overlay))
		list.custom_minimum_size.x = LIST_W * UiKit.text_scale
		h.add_child(list)
		h.add_child(page)
	else:
		v.add_child(page)
	var type := _type(overlay, id) if wide else TYPE[0] as Array
	var w := float(overlay.get_meta("page_w"))
	if id.begins_with("group"):
		var g: Array = GROUPS[int(id.trim_prefix("group"))]
		page.add_child(UiKit.sheet_title(str(g[0])))
		var names := _name_w(type, g[1]) if wide else 0.0
		for key in g[1]:
			page.add_child(_stat(str(key), names, type, w))
	else:
		var t: Array = TOPICS[int(id.trim_prefix("topic"))]
		page.add_child(UiKit.sheet_title(str(t[0])))
		for said in _sentences(t):
			var l := UiKit.lbl(said, type[1])
			page.add_child(UiParts.point(l, _mark()))
			StatsSide.company(l, w - UiKit.Space.PAD, type[1])
	_foot(overlay)


## A topic's text, a sentence to a line: each says one thing.
static func _sentences(t: Array) -> PackedStringArray:
	var said := topic_text(t).split(". ", false)
	for i in range(said.size() - 1):
		said[i] += "."
	return said


## The type page `id` is set in beside the topics: the larger of TYPE where all of it then ends
## no lower than they do, so a page never makes the sheet scroll.
static func _type(overlay: Control, id: String) -> Array:
	var big: Array = TYPE[1]
	var w := float(overlay.get_meta("page_w"))
	var tall := 0.0
	if id.begins_with("group"):
		var name_w := _name_w(big, GROUPS[int(id.trim_prefix("group"))][1])
		for key in GROUPS[int(id.trim_prefix("group"))][1]:
			tall += UiKit.Space.PAD + maxf(StatsSide.wrapped_tall(_label_for(str(key)), name_w, big[0], true),
					StatsSide.wrapped_tall(short(str(key)), w - name_w - UiKit.Space.PAD, big[1]))
	else:
		for said in _sentences(TOPICS[int(id.trim_prefix("topic"))]):
			tall += UiKit.Space.PAD + StatsSide.wrapped_tall(said, w - UiKit.Space.PAD, big[1])
	var topics := tiles().size() * (float(overlay.get_meta("row")) + UiKit.Space.TIGHT)
	return big if tall <= topics else TYPE[0]


## How wide the names' column is in a page's type: the longest of its stats (`keys`), so what each
## does starts close after its name.
static func _name_w(type: Array, keys: Array) -> float:
	var w := 0.0
	for key in keys:
		w = maxf(w, ceilf(StatsSide.wide(_label_for(str(key)), type[0])) + 2.0)
	return minf(w, NAME_W * UiKit.text_scale * int(type[0]) / UiKit.NAME)


## A stat and what it does in a page `w` px wide: side by side on a wide screen, the name in a column
## `names` px wide, one over the other on a phone (0).
static func _stat(key: String, names: float, type: Array, w: float) -> Control:
	var wide := names > 0.0
	var item: BoxContainer = UiKit.hbox(UiKit.Space.PAD) if wide else UiKit.vbox(UiKit.Space.HAIR)
	item.name = "Guide_" + key
	var what := UiKit.lbl(_label_for(key), type[0], _ink(), true)
	if wide:
		what.custom_minimum_size.x = names
		what.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	item.add_child(what)
	var does := UiKit.lbl(short(key), type[1])
	does.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	StatsSide.company(does, w - (names + UiKit.Space.PAD if wide else 0.0), type[1])
	item.add_child(does)
	return item


## Shows the guide's topics on their own in overlay.
static func _show_grid(overlay: Control) -> void:
	var v: VBoxContainer = overlay.get_meta("body")
	_clear(v)
	overlay.set_meta("page", "")
	v.add_child(UiKit.sheet_title("Stat guide"))
	v.add_child(_topics(overlay))
	_foot(overlay)


## The groups and topics down a list, the one whose page is open lit.
static func _topics(overlay: Control) -> VBoxContainer:
	var list := UiKit.vbox(UiKit.Space.TIGHT)
	list.name = "GuideGrid"
	for t in tiles():
		list.add_child(_tile(overlay, str(t[0]), str(t[1]), str(t[2])))
	return list


## A topic's row: its name in bold, and on a phone what is behind it under the name. The whole
## row is the button. Beside its page only the open topic is lit, behind your club's edge.
static func _tile(overlay: Control, id: String, title: String, teaser: String) -> Button:
	var wide := bool(overlay.get_meta("wide"))
	var b := UiParts.link_row(title, "" if wide else teaser, "", _mark())
	b.name = "Tile_" + id
	var behind := b.find_child("Detail", true, false) as Label
	if behind != null:
		StatsSide.keep_company(behind, UiKit.SECONDARY)
	if wide:
		var open := id == str(overlay.get_meta("page", ""))
		b.dress(_mark() if open else Color.TRANSPARENT, UiKit.SURFACE if open else UiKit.PANEL_ALT)
		b.inset(UiKit.Space.PAD, UiKit.GAP, UiKit.Space.THIN)
		# As tall at every text size, so the topics never scroll.
		b.least = float(overlay.get_meta("row")) / UiKit.text_scale
	b.pressed.connect(func(): open_page(overlay, id))
	return b


## The sheet's buttons: Got it, and All topics beside it where a page has taken the list's place.
static func _foot(overlay: Control) -> void:
	var foot: VBoxContainer = overlay.get_meta("foot")
	_clear(foot)
	var wide := bool(overlay.get_meta("wide"))
	var buttons := []
	if not wide and str(overlay.get_meta("page")) != "":
		var all := UiKit.btn("‹ All topics", UiKit.NAME)
		all.name = "GuideAllTopics"
		all.pressed.connect(func(): _show_grid(overlay))
		buttons.append(all)
	var ok := UiKit.btn("Got it", UiKit.NAME, true)
	ok.name = "CloseStatGuide"
	ok.pressed.connect(func(): overlay.queue_free())
	buttons.append(ok)
	UiParts.foot(foot, null, buttons, wide)


## Your club's ink for an edge or a point; from the menu, before a career, plain emphasis.
static func _mark() -> Color:
	var code := str(GameState.my_club)
	return UiKit.EMPH if code == "" else UiKit.club_ink(code)


## The same as a name reads in it.
static func _ink() -> Color:
	return UiKit.EMPH if str(GameState.my_club) == "" else UiKit.club_name_colour(_mark())


## Removes and frees every child of v.
static func _clear(v: Node) -> void:
	for c in v.get_children():
		v.remove_child(c)
		c.queue_free()
