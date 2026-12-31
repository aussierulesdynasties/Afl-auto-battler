class_name GreatNumberPage
extends RefCounted
## The pre-season's stop when a club great's old number is on the peg (GreatNumbers, director,
## 2026-12-31): the kids who could get it, a card each. A card's button gives it to him; under it who he
## is (a tap opens his profile) and why he is one of them, then what the number does. PreSeasonScene shows
## it before the player meetings.


## The stop's heading.
static func hero(r: Dictionary) -> String:
	return "Who gets the %d?" % int(r["num"])


## The line under it: whose it was, and what is left to do with it.
static func sub(r: Dictionary) -> String:
	var great := GameState.season_player_name(str(r["id"]))
	if not GreatNumbers.can_wait(r):
		return "%s's %d has had its year on the peg, so somebody gets it now." % [great, int(r["num"])]
	return "%s finished in it after %d games for us." % [great, int(r["games"])]


## The kids, the great's own choice first (side by side on a PC), over what the number does to whoever
## gets it and to the others: it is the same whichever of them it is, so it is said once. `host` opens the
## profiles, `done` runs when one has it.
static func build(host: Control, r: Dictionary, wide: bool, done: Callable) -> Control:
	var could := GreatNumbers.candidates(GameState, r)
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "GreatNumber"
	var cards: BoxContainer = UiKit.hbox(UiKit.Space.ROOM) if wide else UiKit.vbox(UiKit.Space.ROOM)
	v.add_child(cards)
	for c in could:
		cards.add_child(_card(host, r, c, done))
	v.add_child(UiKit.subhead("Whoever gets it"))
	var cost := [["opinion-", "Being left out hurts him half as much again", "For two seasons"]]
	if could.size() > 1:
		cost.append(["opinion-", "−3 opinion of you from %s" % ("the other one" if could.size() == 2 else "the other two"),
				"Fades over a few weeks"])
	var does := UiParts.stakes([["opinion", "+%d opinion of you" % GreatNumbers.RATES, "For good"]], cost, true)
	does.name = "NumberDoes"
	v.add_child(does)
	return v


static func _card(host: Control, r: Dictionary, c: Dictionary, done: Callable) -> Control:
	var p: Dictionary = c["p"]
	var id := str(p["id"])
	var b := UiParts.answer_button("Give %s the %d" % [GameDB.player_display_name(p), int(r["num"])])
	b.name = "GiveNumber_" + id
	b.pressed.connect(func():
		if GreatNumbers.give(GameState, r, id):
			GameState.mark_dirty()
			GameState.autosave()
			done.call())
	var who := UiParts.player_row(p, GameState.my_club, "%s · %d years old" % [Roles.label(p), int(p.get("age", 0))])
	who.name = "NumberKid_" + id
	who.row.add_child(UiParts.rating_plates(int(Rating.ovr(p, 0)), int(p.get("potential", 0))))
	who.row.add_child(UiKit.chevron())
	NewsFront._ignore_mouse(who.row)
	who.pressed.connect(func(): PlayerSheet.open(host, p))
	var why := UiKit.lbl(GreatNumbers.why_line(GameState, r, c), UiKit.BODY, UiKit.TEXT)
	why.name = "NumberWhy_" + id
	return UiParts.answer_box(b, [who, why])
