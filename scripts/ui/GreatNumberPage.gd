class_name GreatNumberPage
extends RefCounted
## The pre-season's stop when a club great's old number is on the peg (GreatNumbers, director,
## 2026-12-31): the kids who could get it, a card each. A card's button gives it to him; under it who he
## is (a tap opens his profile) and why he is one of them, then what the number does. PreSeasonScene shows
## it before the player meetings.


## The stop's heading.
static func hero(r: Dictionary) -> String:
	return "Who gets %s number %d jumper?" % [
			CopyRules.possessive(DraftClasses.surname(GameState.season_player_name(str(r["id"])))), int(r["num"])]


## The line under it: whose it was, that he has finished, and what you are choosing.
static func sub(r: Dictionary) -> String:
	var great := GameState.season_player_name(str(r["id"]))
	var jumper := GreatNumbers.jumper(GameState, r)
	var ours := GameDB.club_name(str(r["club"]))
	if int(r.get("year", 0)) > 0:
		return "The last player to wear %s has left %s. Choose which young player will wear the jumper next." % [jumper, ours]
	if not GreatNumbers.can_wait(r):
		return "Nobody has worn %s since %s retired. Choose which young player will wear the jumper now." % [jumper,
				DraftClasses.surname(great)]
	return "%s has retired after %d games for %s. Choose which young player will wear %s old jumper." % [great,
			int(r["games"]), ours, CopyRules.possessive(DraftClasses.surname(great))]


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
	v.add_child(UiKit.subhead("What happens after you choose"))
	var cost := [["opinion-", "Leaving the chosen player out of the team upsets him 50% more than usual", "This lasts for two seasons."]]
	if could.size() > 1:
		cost.append(["opinion-", "The other %s opinion of you drops by 3" % ("player's" if could.size() == 2 else "two players'"),
				"The drop fades over a few weeks."])
	var does := UiParts.stakes([["opinion", "The chosen player's opinion of you goes up by %d" % GreatNumbers.RATES,
			"The rise is permanent."]], cost, true)
	does.name = "NumberDoes"
	v.add_child(does)
	return v


static func _card(host: Control, r: Dictionary, c: Dictionary, done: Callable) -> Control:
	var p: Dictionary = c["p"]
	var id := str(p["id"])
	var b := UiParts.answer_button("Give %s the number %d jumper" % [GameDB.player_display_name(p), int(r["num"])])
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
