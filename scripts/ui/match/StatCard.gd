class_name StatCard
extends VBoxContainer
## A player's stat card on the 3D picture, as a TV graphic (row 207): it sits on the
## bottom of the ground for a few seconds and hides the strip behind it (rule 2.94).
## It shows his name and club, then three numbers on one line (rule 2.95): his
## disposals with their disposal efficiency first ("18 disposals at 89%"), then the
## two highest of his role's numbers. It comes up for the man who kicked each goal,
## either side's, as the TV coverage names a goal kicker. It takes no tap.

## Real seconds a card stays up.
const SHOW_S := 5.0        # real seconds a card stays up at normal speed (show_seconds)
## Seconds the card takes to fade in.
const FADE_IN := 0.2
## Seconds the card takes to fade out.
const FADE_OUT := 0.35
## The name's font size, fixed.
const NAME_FS := 16
## The numbers' font size, fixed.
const NUM_FS := 18
## The club's and the stat words' font size, fixed.
const WORD_FS := 13
## The numbers strip's colour.
const DARK := Color(0.07, 0.08, 0.09, 0.9)

## Each role's numbers after disposals (rule 2.95), in the order a tie is settled.
## A forward shows the bigger of his marks and tackles ("Whichever is more").
const ROLE_SETS := {
	"FWD": ["goals", "score_involvements", "marks|tackles"],
	"MID": ["clearances", "contested_possessions", "tackles", "inside50"],
	"DEF": ["intercepts", "rebounds", "marks", "contested_marks", "tackles", "spoils"],
	"RUCK": ["hitouts", "clearances", "contested_possessions", "marks"],
}
## What fills a card whose role numbers are still nought, in this order.
const FILL := ["goals", "marks", "tackles", "score_involvements", "contested_possessions", "inside50"]
## Each stat's words for one and for more.
const WORDS := {
	"goals": ["goal", "goals"], "score_involvements": ["score involvement", "score involvements"],
	"marks": ["mark", "marks"], "tackles": ["tackle", "tackles"],
	"clearances": ["clearance", "clearances"],
	"contested_possessions": ["contested possession", "contested possessions"],
	"inside50": ["inside 50", "inside 50s"], "intercepts": ["intercept", "intercepts"],
	"rebounds": ["rebound 50", "rebound 50s"], "contested_marks": ["contested mark", "contested marks"],
	"spoils": ["spoil", "spoils"], "hitouts": ["hitout", "hitouts"],
}

## The fade in, hold and fade out, while it runs.
var _tween: Tween


## The card's three numbers as [count, words] pairs: disposals at their efficiency,
## then the role's two highest (a role outside the four counts as a midfielder's).
## A nought is never shown: FILL stands in for it, so a card can have fewer than three.
static func numbers(card: Dictionary) -> Array:
	var d := int(card.get("disposals", 0))
	var first := "disposal" if d == 1 else "disposals"
	if d > 0:
		first += " at %d%%" % int(round(100.0 * float(card.get("effective_disposals", 0)) / float(d)))
	var out := [[d, first]]
	var role := str(card.get("role", "MID"))
	var pool := []
	for key: String in ROLE_SETS.get(role, ROLE_SETS["MID"]):
		var k := key
		if key.contains("|"):
			var a := key.split("|")
			k = a[0] if int(card.get(a[0], 0)) >= int(card.get(a[1], 0)) else a[1]
		pool.append([int(card.get(k, 0)), k, pool.size()])
	# Highest first; a tie keeps the set's order.
	pool.sort_custom(func(x: Array, y: Array) -> bool:
		return x[0] > y[0] or (x[0] == y[0] and x[2] < y[2]))
	var used := []
	for p: Array in pool:
		if used.size() < 2 and int(p[0]) > 0:
			used.append(str(p[1]))
	# A card never shows a nought ("0 clearances" says nothing): early in a game the
	# gap is filled from what he has done, his goals first (a goal's card always has one).
	for k: String in FILL:
		if used.size() < 2 and int(card.get(k, 0)) > 0 and not used.has(k):
			used.append(k)
	for k: String in used:
		var n := int(card.get(k, 0))
		out.append([n, str((WORDS[k] as Array)[0 if n == 1 else 1])])
	return out


## The card as one line of text, for the tests and the feed's record of it.
static func text_of(who: String, club: String, card: Dictionary) -> String:
	var parts := []
	for p: Array in numbers(card):
		parts.append("%d %s" % [p[0], p[1]])
	return "%s, %s: %s" % [who, club, "   ".join(parts)]


## Builds the card for player who of club code: his name and club on the club's colour with why it
## came up ("300th game", "3 goals today"; "" for none), then card's numbers with their words on a
## dark strip. `face` is the club's colour on the scoreboard (its own ink when none is given). Gives
## itself; it takes no tap.
func setup(who: String, code: String, card: Dictionary, why := "", face := Color.TRANSPARENT) -> StatCard:
	name = "StatCard"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_constant_override("separation", 0)
	# His name and club on his club's colour, as the score bug carries each club.
	var top := PanelContainer.new()
	top.name = "Who"
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ground := ScoreBug.deep(UiKit.club_ink(code)) if face.a == 0.0 else face
	var tsb := UiKit.style(Color(ground, 0.94), 0, UiKit.RADIUS)
	tsb.set_border_width_all(0)
	tsb.corner_radius_bottom_left = 0
	tsb.corner_radius_bottom_right = 0
	tsb.content_margin_left = UiKit.Space.CLOSE
	tsb.content_margin_right = UiKit.Space.ROOM
	tsb.content_margin_top = UiKit.Space.THIN
	tsb.content_margin_bottom = UiKit.Space.THIN
	top.add_theme_stylebox_override("panel", tsb)
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_theme_constant_override("separation", UiKit.Space.CLOSE)
	top.add_child(row)
	var crest := UiKit.club_marker(code, 22.0)
	crest.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crest.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(crest)
	var name_l := UiKit.line(who, NAME_FS, Color.WHITE, true)
	name_l.name = "Name"
	ClubDuel.on_colour(name_l)
	ScoreBug.paint_on(name_l, ground)
	UiKit.set_font_size(name_l, NAME_FS, "font_size", true)
	row.add_child(name_l)
	var club_l := UiKit.line(GameDB.club_short(code), WORD_FS, Color.WHITE)
	club_l.name = "Club"
	ClubDuel.on_colour(club_l)
	ScoreBug.paint_on(club_l, ground)
	UiKit.set_font_size(club_l, WORD_FS, "font_size", true)
	club_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(club_l)
	# Why the card came up, on the right of his bar (director, 2026-12-08: "B. On the
	# name bar"): the card stays the size it was.
	if why != "":
		var gap := Control.new()
		gap.custom_minimum_size.x = UiKit.Space.ROOM
		gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(gap)
		var why_l := UiKit.line(why, WORD_FS, Color.WHITE, true)
		why_l.name = "Why"
		ClubDuel.on_colour(why_l)
		ScoreBug.paint_on(why_l, ground)
		UiKit.set_font_size(why_l, WORD_FS, "font_size", true)
		why_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(why_l)
	add_child(top)
	# The three numbers on one line, on a dark strip: the count in the scoreboard
	# face, its words beside it.
	var bottom := PanelContainer.new()
	bottom.name = "Numbers"
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := UiKit.style(DARK, 0, UiKit.RADIUS)
	bsb.set_border_width_all(0)
	bsb.corner_radius_top_left = 0
	bsb.corner_radius_top_right = 0
	bsb.content_margin_left = UiKit.GAP
	bsb.content_margin_right = UiKit.Space.ROOM
	bsb.content_margin_top = UiKit.Space.SLIM
	bsb.content_margin_bottom = UiKit.Space.THIN
	bottom.add_theme_stylebox_override("panel", bsb)
	var nums := HBoxContainer.new()
	nums.name = "Line"
	nums.mouse_filter = Control.MOUSE_FILTER_IGNORE
	nums.add_theme_constant_override("separation", UiKit.Space.PAD)
	bottom.add_child(nums)
	for p: Array in numbers(card):
		var one := HBoxContainer.new()
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_theme_constant_override("separation", UiKit.Space.TIGHT)
		var n := UiKit.figure(str(p[0]), NUM_FS, Color.WHITE)
		UiKit.set_font_size(n, NUM_FS, "font_size", true)
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_child(n)
		var w := UiKit.line(str(p[1]), WORD_FS, Color.WHITE)
		UiKit.set_font_size(w, WORD_FS, "font_size", true)
		w.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		w.mouse_filter = Control.MOUSE_FILTER_IGNORE
		one.add_child(w)
		nums.add_child(one)
	add_child(bottom)
	return self


## 1st, 2nd, 3rd, 11th, 200th.
static func ordinal(n: int) -> String:
	var t := n % 100
	if t >= 11 and t <= 13:
		return "%dth" % n
	return "%d%s" % [n, ["th", "st", "nd", "rd", "th", "th", "th", "th", "th", "th"][n % 10]]


## Why a goal's card came up, in a few words: the kicker's n-th goal today with what
## the save knows of him (as goal_milestone). The rarest reason is the one said.
static func why_goal(n: int, facts: Dictionary) -> String:
	if facts.has("goals_before"):
		var total := int(facts["goals_before"]) + n
		if total == 1:
			return "First career goal"
		if total % 100 == 0:
			return "%s career goal" % ordinal(total)
	if n == 1 and bool(facts.get("milestone_game", false)) and int(facts.get("game_no", 0)) > 0:
		return "%s game" % ordinal(int(facts["game_no"]))
	if facts.has("best_goals") and n == maxi(int(facts["best_goals"]) + 1, int(CareerHighs.FLOORS["goals"])):
		return "Career-best %d goals" % n
	return "%d goals today" % n


## Why a disposals card came up: his n-th disposal today, `best` when it passed his best in a game.
static func why_touch(n: int, best: bool) -> String:
	return ("Career-best %d disposals" if best else "%d disposals today") % n


## Seconds a card stays up with the match at `speed` (director, 2026-12-08: "Shrinks
## with the match"): SHOW_S at normal speed, a quarter of it at 4x. A slowed match
## keeps SHOW_S.
static func show_seconds(speed: float) -> float:
	return SHOW_S / maxf(1.0, speed)


## A goal brings its kicker's card up at his third, his fifth and every one after
## (director, 2026-12-08: "Third, then fifth, then every one").
static func goals_due(n: int) -> bool:
	return n == 3 or n >= 5


## The disposal count that next brings a man's card up, after the bar `at` he has
## passed (0 for none yet): 25, then 35, then every five (director, 2026-12-08:
## "25th, then 35th, then every 5").
static func next_touch_bar(at: int) -> int:
	if at < 25:
		return 25
	return 35 if at < 35 else at + 5


## A milestone at a goal (director, 2026-12-08: all four ticked): the kicker's n-th
## goal today, with what the save knows of him (GameState.stat_card_facts; {} for a
## man it cannot vouch for). His first career goal, a round-number career goal, the
## goal that passes his best in a game, his first goal in a milestone game.
static func goal_milestone(n: int, facts: Dictionary) -> bool:
	if n <= 0 or facts.is_empty():
		return false
	if facts.has("goals_before"):
		var total := int(facts["goals_before"]) + n
		if total == 1 or total % 100 == 0:
			return true
	if n == 1 and bool(facts.get("milestone_game", false)):
		return true
	return facts.has("best_goals") and n == maxi(int(facts["best_goals"]) + 1, int(CareerHighs.FLOORS["goals"]))


## Up for show_seconds(speed) real seconds, easing in and out; then it frees itself.
## It takes no tap and holds nothing up: the match plays on under it.
func run(speed := 1.0) -> void:
	var up := show_seconds(speed)
	if not UiKit.motion_on():
		modulate.a = 1.0
		get_tree().create_timer(up).timeout.connect(queue_free)
		return
	var k := up / SHOW_S
	modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(self, "modulate:a", 1.0, FADE_IN * k)
	_tween.tween_interval(up - (FADE_IN + FADE_OUT) * k)
	_tween.tween_property(self, "modulate:a", 0.0, FADE_OUT * k)
	_tween.tween_callback(queue_free)
