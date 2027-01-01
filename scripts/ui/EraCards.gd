class_name EraCards
extends RefCounted
## A club's named eras (ClubEras.gd) as cards, newest first: the era's name, its years and the story
## of it. On the club's own page behind its Eras row, and in the Club Almanac for your club.

## The sheet's node name.
const SHEET_NAME := "ClubErasSheet"
## The widest a story is set, so a line of it can be read.
const READ_W := 640.0


## The cards, under a heading when they are `headed`. Null for a club without an era.
static func build(code: String, headed: bool) -> Control:
	var eras := ClubEras.of(GameState, code)
	if eras.is_empty():
		return null
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "ClubEras"
	if headed:
		v.add_child(UiKit.section("Club eras"))
	var list := UiKit.vbox(UiKit.Space.SLIM)
	v.add_child(list)
	for i in eras.size():
		list.add_child(_card(code, eras[i], i % 2 == 0))
	return v


static func _card(code: String, era: Dictionary, band: bool) -> Control:
	var card := PanelContainer.new()
	card.name = "Era_%d" % int(era["from"])
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var face := StatsSide.row_style(code, band)
	face.content_margin_left = StatsSide.EDGE + UiKit.Space.ROOM
	face.content_margin_right = UiKit.Space.ROOM
	face.content_margin_top = UiKit.Space.PAD
	face.content_margin_bottom = UiKit.Space.PAD
	card.add_theme_stylebox_override("panel", face)
	var v := UiKit.vbox(UiKit.GAP)
	card.add_child(v)
	var head := UiKit.vbox(0)
	v.add_child(head)
	var called := UiKit.lbl(str(era["name"]), UiKit.NAME, UiKit.club_name_colour(UiKit.club_ink(code)), true)
	called.name = "EraName"
	head.add_child(called)
	var when := UiKit.lbl(ClubEras.when(era), UiKit.SECONDARY, UiKit.MUTED)
	when.name = "EraWhen"
	head.add_child(when)
	for line in era["lines"]:
		var l := UiKit.lbl(str(line), UiKit.BODY)
		StatsSide.keep_company(l, UiKit.BODY)
		v.add_child(l)
	return card


## What the row on the club's page says it holds: "The Prentice years", "3 eras".
static func holds(eras: Array) -> String:
	return str(eras[0]["name"]) if eras.size() == 1 else "%d named eras" % eras.size()
