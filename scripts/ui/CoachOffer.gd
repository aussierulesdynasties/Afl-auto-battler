class_name CoachOffer
extends RefCounted
## What a coach costs before we go after him (row 193): his ask, what it leaves us,
## and for a rival's coach three offers side by side, each with its yearly cost and
## how he weighs his own club against it, drawn. Nothing here moves a coach.

const Deal := preload("res://scripts/ui/DealParts.gd")

## The offers for a rival's coach: [share over his ask, title].
const OFFERS := [[0.0, "His ask"], [0.10, "10% over"], [0.20, "20% over"]]


## The season whose money pays him.
static func _year() -> int:
	return GameState.money_year()


## What paying him that share over his ask leaves us, or how short we are: [word, figure].
static func _left(cid: String, job: String, over: float) -> Array:
	var short := GameState.coach_short(cid, job, over)
	if short > 0:
		return ["We're", "%s short" % ClubMoney.text(short, _year())]
	return ["We'd have", "%s left" % ClubMoney.text(maxi(0, GameState.coach_left(cid, job, over)), _year())]


## What to do about being short: departments only move until the National Draft.
static func short_rule() -> String:
	return "Lower a department first: Off-season, Budget." if GameState.offseason_open() \
			else "Departments are locked until this season ends."


## A wrapping line.
static func _line(text: String, name: String, ink := UiKit.AUTO_COLOUR, bold := false) -> Label:
	var l := UiKit.lbl(text, UiKit.SECONDARY, ink, bold)
	l.name = name
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## His ask beside a button that signs him, at size `fs`, with the way to make room when we're
## short.
static func ask(cid: String, job: String, fs := UiKit.SECONDARY) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "CoachAsk_%s_%s" % [cid, job]
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c: Dictionary = GameState.coaches.get(cid, {})
	var want := ClubMoney.coach_ask(c, job)
	var facts := UiParts.fact_line([[Coaches.said("He asks", c), "%s a season" % ClubMoney.text(want, _year())], _left(cid, job, 0.0)], fs)
	facts.name = "Ask"
	v.add_child(facts)
	if GameState.coach_short(cid, job) > 0:
		v.add_child(_line(short_rule(), "AskShort", UiKit.EMPH, true))
	return v


## A rival's coach: what we offer him, and each offer with its cost, how he weighs it and the
## button that makes it: down a phone, side by side on a PC (`wide`). `go` is called with the
## share over his ask.
static func offers(cid: String, job: String, go: Callable, wide := false) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.name = "Offers_" + cid
	var c: Dictionary = GameState.coaches.get(cid, {})
	var head := UiKit.vbox(UiKit.Space.THIN)
	var what := UiKit.lbl("Our offer: %s." % CoachBoard.job_words(job), UiKit.BODY, UiKit.TEXT, true)
	what.name = "OfferJob"
	head.add_child(what)
	head.add_child(_line(Coaches.said("How he weighs the %s, out of 100. At %d or more, he stays.", c) % [
			GameDB.club_short(str(c.get("club", ""))), int(CoachMarket.STAY_BAR * 100.0)], "OfferRule", UiKit.TEXT))
	v.add_child(head)
	var cards: BoxContainer = UiKit.hbox(UiKit.GAP) if wide else UiKit.vbox(UiKit.GAP)
	v.add_child(cards)
	var any_short := false
	for i in OFFERS.size():
		any_short = any_short or GameState.coach_short(cid, job, float(OFFERS[i][0])) > 0
		cards.add_child(_offer(cid, job, i, go))
	if any_short:
		v.add_child(_line(short_rule(), "OfferShort", UiKit.EMPH, true))
	v.add_child(_line(Coaches.said("He's paid it every season until his deal ends. One approach an off-season.", c), "OfferTerm", UiKit.TEXT))
	return v


## One offer: its yearly cost over how far over his ask it is, its button, where he weighs his
## club against it on a band from "Comes" to "Stays", and what it leaves us.
static func _offer(cid: String, job: String, i: int, go: Callable) -> Control:
	var over: float = OFFERS[i][0]
	var c: Dictionary = GameState.coaches.get(cid, {})
	var weight := GameState.coach_offer_weight(cid, job, over)
	var bar := CoachMarket.STAY_BAR
	var card := UiKit.panel(UiKit.PANEL_ALT, UiKit.GAP, 4)
	card.name = "Offer_%s_%d" % [cid, i]
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	card.add_child(v)
	var top := UiKit.hbox(UiKit.GAP)
	v.add_child(top)
	var cost := UiKit.vbox(UiKit.Space.HAIR)
	cost.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var figure := UiKit.figure(ClubMoney.text(ClubMoney.offer(ClubMoney.coach_ask(c, job), over), _year()), UiKit.NUMBER)
	figure.name = "OfferCost"
	cost.add_child(figure)
	cost.add_child(_line("a season, %s" % Coaches.said(str(OFFERS[i][1]).to_lower(), c), "OfferOver", UiKit.TEXT))
	top.add_child(cost)
	var b := UiKit.btn("Offer", UiKit.BODY)
	b.name = "OfferGo_%s_%d" % [cid, i]
	b.custom_minimum_size = Vector2(84, 44)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.disabled = GameState.coach_short(cid, job, over) > 0
	b.pressed.connect(func(): go.call(over))
	top.add_child(b)
	v.add_child(Deal.Gauge.new([["Comes", UiKit.GOOD.darkened(0.45), bar], ["Stays", UiKit.BAD.darkened(0.45), 1.0 - bar]],
			float(weight) / 100.0))
	v.add_child(_line("Weighs them at %d: %s." % [weight, "stays" if weight >= int(bar * 100.0) else "comes"], "OfferOdds", UiKit.TEXT, true))
	var left := UiParts.fact_line([_left(cid, job, over)], UiKit.SECONDARY)
	left.name = "OfferLeft"
	v.add_child(left)
	return card
