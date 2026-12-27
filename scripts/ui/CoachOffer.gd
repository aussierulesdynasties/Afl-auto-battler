class_name CoachOffer
extends RefCounted
## What a coach costs before we go after him (row 193): his ask, what it leaves us,
## and for a rival's coach three offers side by side, each with its yearly cost and
## how he weighs his own club against it. Nothing here moves a coach.

## The offers for a rival's coach: [share over his ask, title].
const OFFERS := [[0.0, "His ask"], [0.10, "10% over"], [0.20, "20% over"]]


## The season whose money pays him.
static func _year() -> int:
	return GameState.money_year()


## What he asks and what paying it leaves us, or how short we are.
static func ask_line(cid: String, job: String) -> String:
	var ask := ClubMoney.coach_ask(GameState.coaches.get(cid, {}), job)
	return "He asks %s a season. %s" % [ClubMoney.text(ask, _year()), after_line(cid, job, 0.0)]


## "We'd have $1.41m left." or how short we are and what frees the money.
static func after_line(cid: String, job: String, over: float) -> String:
	var short := GameState.coach_short(cid, job, over)
	if short > 0:
		return "We're %s short." % ClubMoney.text(short, _year())
	return "We'd have %s left." % ClubMoney.text(maxi(0, GameState.coach_left(cid, job, over)), _year())


## What to do about being short: departments only move until the National Draft.
static func short_rule() -> String:
	return "Lower a department first: Off-season, Budget." if GameState.offseason_open() \
			else "Departments are locked until this season ends."


## A wrapping line.
static func _line(text: String, name: String, ink := UiKit.AUTO_COLOUR, bold := false) -> Label:
	var l := UiKit.lbl(text, UiKit.SMALL, ink, bold)
	l.name = name
	return l


## His ask under a button that signs him, with the way to make room when we're short.
static func ask(cid: String, job: String) -> Control:
	var v := UiKit.vbox(0)
	v.name = "CoachAsk_%s_%s" % [cid, job]
	v.add_child(_line(ask_line(cid, job), "Ask", UiKit.TEXT))
	if GameState.coach_short(cid, job) > 0:
		v.add_child(_line(short_rule(), "AskShort", UiKit.EMPH, true))
	return v


## A rival's coach: each offer, its cost, how he weighs it, and a button that makes it.
## `go` is called with the share over his ask.
static func offers(cid: String, job: String, go: Callable) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "Offers_" + cid
	var c: Dictionary = GameState.coaches.get(cid, {})
	var club := GameDB.club_short(str(c.get("club", "")))
	v.add_child(_line("Our offer: %s." % CoachBoard.job_words(job), "OfferJob", UiKit.TEXT, true))
	v.add_child(_line("How he weighs the %s, out of 100. At %d or more, he stays." % [club, int(CoachMarket.STAY_BAR * 100.0)],
			"OfferRule", UiKit.MUTED))
	var want := ClubMoney.coach_ask(c, job)
	var any_short := false
	for i in OFFERS.size():
		var over: float = OFFERS[i][0]
		var wage := ClubMoney.offer(want, over)
		var short := GameState.coach_short(cid, job, over) > 0
		any_short = any_short or short
		var weight := GameState.coach_offer_weight(cid, job, over)
		var row := UiKit.hbox(UiKit.GAP)
		row.name = "Offer_%s_%d" % [cid, i]
		var words := UiKit.vbox(0)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(_line("%s: %s a season" % [str(OFFERS[i][1]), ClubMoney.text(wage, _year())], "OfferCost", UiKit.TEXT, true))
		words.add_child(_line("Weighs them at %d: %s." % [weight,
				"stays" if weight >= int(CoachMarket.STAY_BAR * 100.0) else "comes"], "OfferOdds", UiKit.TEXT))
		words.add_child(_line(after_line(cid, job, over), "OfferLeft", UiKit.TEXT))
		row.add_child(words)
		var b := UiKit.btn("Offer", UiKit.SECONDARY)
		b.name = "OfferGo_%s_%d" % [cid, i]
		b.custom_minimum_size = Vector2(80, 44)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.disabled = short
		b.pressed.connect(func(): go.call(over))
		row.add_child(b)
		v.add_child(row)
	if any_short:
		v.add_child(_line(short_rule(), "OfferShort", UiKit.EMPH, true))
	v.add_child(_line("He's paid it every season until his deal ends. One approach an off-season.", "OfferTerm", UiKit.MUTED))
	return v
