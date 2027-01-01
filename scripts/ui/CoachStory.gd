class_name CoachStory
extends RefCounted
## Your coaching career in chapters (CoachTale.gd) as it is read: on Season
## stats > Coach the chapter you are in, with the whole story a tap away, and
## every chapter on the page a career ends on. Nothing where there is no story.
## A rival senior coach's (RivalTale.gd) stands on his own page.

## The widest a story is set, so a line of it can be read.
const READ_W := 640.0


## The chapter you are in under "Your story", with a button to the rest (`host`
## holds the sheet it opens).
static func latest(host: Control, v: Control) -> void:
	var story := CoachTale.tell(CoachTale.context())
	if story.is_empty():
		return
	v.add_child(UiKit.section("Your story"))
	var box := UiKit.vbox(UiKit.GAP)
	box.name = "CoachStory"
	v.add_child(box)
	box.add_child(_chapter(story[-1]))
	if story.size() > 1:
		var all := UiKit.btn("Read it from the start", UiKit.NAME)
		all.name = "CoachStoryAll"
		all.pressed.connect(func(): open(host, story))
		box.add_child(all)


## Every chapter in `v`, then the line a finished career closes on.
static func whole(v: Control) -> void:
	var ctx := CoachTale.context()
	var story := CoachTale.tell(ctx)
	if story.is_empty():
		return
	v.add_child(UiKit.section("Your story"))
	v.add_child(_chapters(story, CoachTale.last_line(ctx)))


## The whole story in a sheet over `host`.
static func open(host: Control, story: Array) -> void:
	var box := UiKit.modal_box(host, 640.0)
	var overlay: Control = box["overlay"]
	overlay.name = "CoachStorySheet"
	var body: VBoxContainer = box["body"]
	body.add_child(UiKit.sheet_title("Your story"))
	body.add_child(_chapters(story, ""))
	var done := UiKit.btn("Close", UiKit.NAME)
	done.name = "CoachStoryClose"
	done.pressed.connect(func(): overlay.queue_free())
	UiParts.foot(box["footer"], null, [done], UiKit.view_width(host) >= 700.0)


## The coaches you were before this one (Heirs.past), each with a button to his record and his story.
static func before(host: Control, v: Control) -> void:
	var past := Heirs.past(GameState)
	if past.is_empty():
		return
	v.add_child(UiKit.section("The coaches before you"))
	var box := UiKit.vbox(UiKit.GAP)
	box.name = "CoachesBefore"
	v.add_child(box)
	for i in past.size():
		var c: Dictionary = past[i]
		var b := UiKit.btn(Heirs.title(c), UiKit.NAME)
		b.name = "CoachBefore_%d" % i
		b.pressed.connect(func(): _open_past(host, c))
		box.add_child(b)


## One of them in a sheet: his record, then his chapters.
static func _open_past(host: Control, c: Dictionary) -> void:
	var box := UiKit.modal_box(host, 640.0)
	var overlay: Control = box["overlay"]
	overlay.name = "PastCoachSheet"
	var body: VBoxContainer = box["body"]
	body.add_child(UiKit.sheet_title(Heirs.title(c)))
	for text in c["record"]:
		body.add_child(UiKit.lbl(str(text), UiKit.BODY, UiKit.TEXT))
	if not (c["story"] as Array).is_empty():
		body.add_child(UiKit.section(Coaches.said("His story", c)))
		body.add_child(_chapters(c["story"], ""))
	var done := UiKit.btn("Close", UiKit.NAME)
	done.name = "PastCoachClose"
	done.pressed.connect(func(): overlay.queue_free())
	UiParts.foot(box["footer"], null, [done], UiKit.view_width(host) >= 700.0)


## Coach `c`'s career as a senior coach, a chapter for each club. Null when there is nothing to tell.
static func rival(c: Dictionary) -> Control:
	var story := RivalTale.of(c)
	if story.is_empty():
		return null
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "RivalStory"
	v.add_child(UiKit.section("Career story"))
	var list := UiKit.vbox(UiKit.Space.COLUMN)
	v.add_child(list)
	for ch in story:
		var one := ch as Dictionary
		list.add_child(_chapter({"club": one["club"], "from": one["from"], "title": GameDB.club_name(str(one["club"])),
				"under": RivalTale.span(one), "text": one["text"]}))
	return v


static func _chapters(story: Array, closing: String) -> Control:
	var list := UiKit.vbox(UiKit.Space.COLUMN)
	list.name = "CoachStory"
	for c in story:
		list.add_child(_chapter(c))
	if closing != "":
		var end := UiKit.lbl(closing, UiKit.NAME, UiKit.TEXT, true)
		end.name = "CoachStoryEnd"
		list.add_child(end)
	return list


## One chapter: its club's marker, its name over the club and years, and what happened.
static func _chapter(c: Dictionary) -> Control:
	var code := str(c["club"])
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "Chapter_%s_%d" % [code, int(c["from"])]
	var head := UiKit.hbox(UiKit.Space.ROOM)
	head.add_child(UiKit.club_marker(code, 40.0))
	var said := UiKit.vbox(0)
	said.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	said.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	said.add_child(UiKit.lbl(str(c["title"]), UiKit.NAME, UiKit.TEXT, true))
	said.add_child(UiKit.lbl(str(c["under"]) if c.has("under") else "%s, %s" % [GameDB.club_name(code), CoachTale.span(c)], UiKit.SECONDARY,
			UiKit.club_name_colour(UiKit.club_ink(code))))
	head.add_child(said)
	v.add_child(head)
	var passage := UiKit.lbl(str(c["text"]), UiKit.BODY, UiKit.TEXT)
	passage.name = "Passage"
	v.add_child(passage)
	return v
