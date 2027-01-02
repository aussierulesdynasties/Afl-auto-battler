class_name CoachSheet
extends RefCounted
## A coach's profile over any screen that names him: who he is and where he is, for one of
## ours how loyal he is and why, what kind of coach he is with what each grade does, then his
## playing and coaching careers. No ratings: skills show as grades. Read-only.

const Parts := preload("res://scripts/ui/CoachParts.gd")
const Deal := preload("res://scripts/ui/DealParts.gd")

## What each of his skills does for a club.
const DOES := {"teach": "Develops his players.", "tactics": "Sharpens the game plan.", "manage": "Softens being left out.",
		"list": "Re-signs players for less.", "fitness": "Speeds up recovery."}
## The room a spell's years take, so its jobs line up under each other.
const YEARS_W := 84.0
## A career of no more lines than this is too short for a column of its own.
const BRIEF := 2


## Opens coach c's profile over host and returns its overlay; on_close runs when it shuts. A PC
## has what he is like and his careers in two columns; a career still short stands under how he
## is with us, or for anyone else's coach at the end of a single one.
static func open(host: Control, c: Dictionary, on_close: Callable = Callable()) -> Control:
	var roomy := ScreenLayout.roomy(UiKit.view_width(host), UiKit.view_height(host))
	var past := UiKit.vbox(UiKit.Space.COLUMN)
	var lines := 0
	for part in [_playing(c), _coaching(c)]:
		if part != null:
			past.add_child(part)
			lines += part.get_child(1).get_child_count()
	# A senior coach's career as a story: over the list of his jobs, and ahead of his grades on a phone.
	var story := CoachStory.rival(c)
	past.visible = lines > 0
	var stands := _standing(c)
	var brief := lines <= BRIEF and story == null
	# One column of larger text would run past a short window.
	var tall := UiKit.view_height(host) < 640.0 and UiKit.text_scale > 1.0
	var gone := c.has("left") and not c.has("skills")
	var wide := roomy and not gone and (not brief or stands != null or (tall and past.visible))
	var box := UiKit.modal_box(host, 880.0 if wide else (CoachStory.READ_W if gone else 520.0), 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "CoachProfile"
	UiKit.close_on_outside_tap(box, on_close)
	var v: VBoxContainer = box["body"]
	v.add_child(_who(c))
	var both: BoxContainer = UiKit.hbox(UiKit.Space.GUTTER) if wide else UiKit.vbox(UiKit.Space.COLUMN)
	v.add_child(both)
	var first := UiKit.vbox(UiKit.Space.COLUMN)
	var second := UiKit.vbox(UiKit.Space.COLUMN)
	for col in [first, second]:
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(col)
	if story != null and not wide:
		first.add_child(story)
	elif story != null:
		past.add_child(story)
		past.move_child(story, 0)
	if stands != null:
		first.add_child(stands)
	var under := wide and brief and stands != null
	if not gone:
		(second if under else first).add_child(_skills(c, roomy and UiKit.text_scale <= 1.0))
	(first if under else second).add_child(past)
	second.visible = under or past.visible
	var close := UiKit.btn("Close", UiKit.NAME)
	close.pressed.connect(func():
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call())
	UiParts.foot(box["footer"], null, [close], roomy)
	return overlay


## The top of the sheet: his name, where he is with his club in its ink, his specialty and
## whether he has been a senior coach.
static func _who(c: Dictionary) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.add_child(UiKit.person_title(GameDB.player_display_name(c)))
	var where := Parts.where(c, UiKit.PANEL, UiKit.NAME)
	where.name = "CoachWhere"
	v.add_child(where)
	if Coaches.office(c) != "" or not c.has("skills"):
		return v
	var facts := UiParts.fact_line([["Specialty", Parts.specialty(c)]], UiKit.BODY)
	if bool(c.get("former_sc", false)) and str(c.get("job", "")) != "SC":
		facts.add_child(UiKit.line("Former AFL senior coach", UiKit.BODY, UiKit.TEXT, true))
	v.add_child(facts)
	return v


## A coach of ours: his loyalty on its plate, what he pushes for, and every reason behind it
## now with how long each lasts. One who used to work for you: how it ended (_once_ours). Null for
## anyone else: another club's loyalties are its own.
static func _standing(c: Dictionary) -> Control:
	var m := {}
	for x in Council.members(GameState, GameState.my_club):
		if str(x["id"]) == str(c.get("cid", "")) and str(x["id"]) != "":
			m = x
	if m.is_empty():
		if Nemesis.is_him(GameState, c):
			return _nemesis(c)
		var ours := _once_ours(c)
		return ours if ours != null else _played_for_us(c)
	var loyal := Council.loyalty(GameState, m)
	var p := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.ROOM, 4)
	p.name = "CoachLoyalty"
	var v := UiKit.vbox(UiKit.GAP)
	p.add_child(v)
	var h := UiKit.hbox(UiKit.Space.PAD)
	h.add_child(Parts.loyalty_plate(loyal))
	var words := UiKit.vbox(UiKit.Space.THIN)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(Parts.loyalty_word(loyal, UiKit.BODY))
	words.add_child(Parts.pushes(str(m["job"]), str(m["agenda"]), UiKit.BODY))
	h.add_child(words)
	v.add_child(h)
	# Loaded here, not preloaded: Staff opens this sheet.
	var said: Array = load("res://scripts/ui/StaffScene.gd").our_word(c)
	if not said.is_empty():
		var word := UiKit.lbl(str(said[0]), UiKit.SECONDARY, said[2], true)
		word.name = "OurWord"
		v.add_child(UiParts.point(word, said[2]))
	for mark in Opinion.breakdown(GameState.relations, str(m["key"])):
		var l := UiKit.lbl(Coaches.said(Opinion.mark_text(mark), c), UiKit.SECONDARY, UiKit.TEXT)
		l.name = "LoyaltyWhy"
		v.add_child(UiParts.point(l, UiKit.stake_ink("Gain" if int(mark["points"]) > 0 else "Consequence")))
	return p


## A coach who once worked for you (OldAssistants): where, how it ended, what he thinks of you
## now and every reason for it. Null when he never did.
static func _once_ours(c: Dictionary) -> Control:
	var sp := OldAssistants.spell(GameState, c)
	if sp.is_empty():
		return null
	var v := _part("With you")
	v.name = "CoachWithYou"
	var job := CoachBoard.job_words(str(sp["job"]))
	v.add_child(_wrapped("%s at %s %s." % [job.substr(0, 1).to_upper() + job.substr(1), GameDB.club_name(str(sp["club"])),
			Coaches.said(OldAssistants.until(sp), c)]))
	var think := OldAssistants.opinion(GameState, c)
	var said := _wrapped(Coaches.said("His opinion of you: %d out of 100. %s" % [think, OldAssistants.feeling(think)], c))
	said.name = "OldOpinion"
	v.add_child(said)
	_why(v, c)
	return v


## A coach who once played for you (OldPlayers): what you did, what he thinks of you now and every reason
## for it. Null when he never did.
static func _played_for_us(c: Dictionary) -> Control:
	if not OldPlayers.knows_you(c):
		return null
	var v := _part("When he played for you")
	v.name = "CoachPlayedForYou"
	v.add_child(_wrapped(OldPlayers.did(GameState, c)))
	var think := OldPlayers.opinion(GameState, c)
	var said := _wrapped("His opinion of you is %d out of 100. %s" % [think, OldPlayers.feeling(GameState, c)])
	said.name = "OldOpinion"
	v.add_child(said)
	_why(v, c)
	return v


## Your nemesis (Nemesis.gd): the job he missed, the count between you, what he thinks of you and why.
static func _nemesis(c: Dictionary) -> Control:
	var n := Nemesis.rec(GameState)
	var v := _part("Your nemesis")
	v.name = "CoachNemesis"
	v.add_child(_wrapped("%s chose %s as senior coach ahead of him in %d." % [GameDB.club_name(str(n["over"])), Nemesis.whom(n), int(n["year"])]))
	var count := _wrapped(Nemesis.count_line(n))
	count.name = "NemesisCount"
	v.add_child(count)
	if str(n["state"]) == "settled":
		v.add_child(_wrapped("You and %s have made peace." % str(n["name"])))
	v.add_child(_wrapped("His opinion of you is %d out of 100. %s" % [OldAssistants.opinion(GameState, c), Nemesis.feeling(GameState)]))
	_why(v, c)
	return v


## Each reason behind a coach's opinion of you, once he isn't one of yours.
static func _why(v: Control, c: Dictionary) -> void:
	for r in Opinion.reasons(GameState.relations, OldAssistants.key(str(c.get("cid", "")))):
		var up := int(r.get("o", 0)) > 0
		var l := UiKit.lbl(Coaches.said(Opinion.reason_text(r), c), UiKit.SECONDARY, UiKit.TEXT)
		l.name = "OldOpinionWhy"
		v.add_child(UiParts.point(l, UiKit.stake_ink("Gain" if up else "Consequence")))


## What kind of coach he is: each skill's grade drawn and said with what it does (`beside` it, or
## under it), how he suits his job, and what he is on.
static func _skills(c: Dictionary, beside: bool) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.ROOM)
	v.name = "CoachSkills"
	var ink := UiKit.label_ink()
	var job := str(c.get("job", "")) if str(c.get("status", "")) == "club" else ""
	var room := 0.0
	for words in Coaches.skill_keys(c).map(func(k): return Coaches.SKILL_LABEL[k]) + (["Fit for this job"] if job != "" else []):
		room = maxf(room, Parts.words_w(str(words), UiKit.BODY))
	for key in Coaches.skill_keys(c):
		var row := Parts.grade_row(str(Coaches.SKILL_LABEL[key]), float(Coaches.skill(c, key)), ink, UiKit.BODY, room)
		var does := UiKit.lbl(Coaches.said(str(DOES[key]), c), UiKit.SECONDARY, UiKit.TEXT)
		does.name = "Does"
		if beside:
			does.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			does.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			does.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			row.add_child(does)
			v.add_child(row)
			continue
		var both := UiKit.vbox(UiKit.Space.THIN)
		both.add_child(row)
		both.add_child(does)
		v.add_child(both)
	if job != "" and Coaches.office(c) == "":
		var fit := Parts.grade_row("Fit for this job", Coaches.role_fit(c, job), ink, UiKit.BODY, room)
		fit.name = "CoachFit"
		v.add_child(fit)
	var paid := []
	if Parts.wage(c) != "":
		paid.append(["Wage", Parts.wage(c)])
	if CoachBoard.contract_line(c) != "":
		paid.append(["Contract ends after", str(int(c["contract_to"]))])
	if not paid.is_empty():
		v.add_child(Deal.hairline())
		var pay := UiParts.fact_line(paid, UiKit.BODY)
		pay.name = "CoachWage"
		v.add_child(pay)
	return v


## A former player's playing days, from the snapshot kept when he retired: the same person,
## whichever name the game is showing. Null for a coach who never played in this save.
static func _playing(c: Dictionary) -> Control:
	var played: Dictionary = c.get("played", {})
	if played.is_empty():
		return null
	var v := _part("Playing career")
	var list := UiKit.vbox(UiKit.Space.TIGHT)
	list.name = "CoachPlaying"
	v.add_child(list)
	var stints: Array = Career.of({"career": played})["stints"]
	var lines := playing_lines(played)
	for i in lines.size():
		var line := str(lines[i])
		if i >= stints.size():
			list.add_child(_wrapped(line))
			continue
		# A club he played for: "Adelaide 2028–2043 · 263 games, 187 goals".
		var club := str(stints[i][0])
		var rest := line.trim_prefix(GameDB.club_name(club)).strip_edges()
		var cut := rest.find(" · ")
		list.add_child(_spell(rest.substr(0, cut), rest.substr(cut + 3), club, true))
	return v


## His coaching career, as far as this game knows it. Null when it knows of none.
static func _coaching(c: Dictionary) -> Control:
	var stints: Array = c.get("stints", [])
	if stints.is_empty():
		return null
	var v := _part("Career" if Coaches.office(c) else "Coaching career")
	var list := UiKit.vbox(UiKit.Space.TIGHT)
	list.name = "CoachCareer"
	v.add_child(list)
	for s in stints:
		if int(s[3]) == 0 or int(s[3]) >= int(s[2]):   # not a job he was signed for and never started
			list.add_child(_stint(s))
	add_coty(list, c.get("coty", []), GameState.coach_of_year_reasons(str(c.get("cid", ""))))
	if str(c.get("origin", "")) == "seed":
		v.add_child(UiKit.lbl("Records begin at Round 1, 2026.", UiKit.FINE, UiKit.MUTED))
	return v


## A part of the sheet under its heading.
static func _part(title: String) -> VBoxContainer:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.add_child(UiKit.section(title))
	return v


## "Adelaide 2028–2043 · 263 games, 187 goals" per club, the career total
## when he played for more than one, how he was drafted and the awards he
## won in this save.
static func playing_lines(played: Dictionary) -> Array:
	var out := Career.club_lines({"career": played}, func(code): return GameDB.club_name(code))
	if (played.get("stints", []) as Array).size() > 1:
		var tot := Career.totals_text({"career": played})
		if tot != "":
			out.append(tot)
	var draft := CoachPathway.draft_line(played)
	if draft != "":
		out.append(draft)
	var h: Dictionary = played.get("honours", {})
	for pair in [["brownlow", "Brownlow Medal", "Brownlow Medals"], ["coleman", "Coleman Medal", "Coleman Medals"],
			["coaches", "Coaches Award", "Coaches Awards"], ["rising_star", "Rising Star", ""],
			["norm_smith", "Norm Smith Medal", "Norm Smith Medals"],
			["golden_fist", Awards.GOLDEN_FIST, "%ss" % Awards.GOLDEN_FIST]]:
		var n := int(h.get(pair[0], 0))
		if n > 0:
			out.append(str(pair[1]) if n == 1 or str(pair[2]) == "" else "%d %s" % [n, pair[2]])
	var bnf: Dictionary = h.get("bnf", {})
	for club in bnf:
		var n := int(bnf[club])
		out.append(BestAndFairest.count_line(str(club), GameDB.club_name(str(club)), n))
	return out


## "Coach of the Year 2029, 2031": the seasons he won it in this save
## (CoachOfYear.gd), "" when none.
static func coty_line(c: Dictionary) -> String:
	var years := PackedStringArray()
	for y in c.get("coty", []):
		years.append(str(int(y)))
	return "" if years.is_empty() else "Coach of the Year %s" % ", ".join(years)


## Each Coach of the Year won, in bold, with why he won it underneath
## (director, 2026-11-13: "add reasoning why he was the best coach of the
## year"). `years` are the seasons, `reasons` year -> the football line.
static func add_coty(box: Control, years: Array, reasons: Dictionary) -> void:
	for y in years:
		var won := _wrapped("Coach of the Year %d" % int(y))
		won.name = "CoachOfYear%d" % int(y)
		won.add_theme_font_override("font", UiKit.BOLD)
		box.add_child(won)
		var why := str(reasons.get(int(y), ""))
		if why != "":
			var l := _wrapped(why)
			l.name = "CoachOfYearWhy%d" % int(y)
			box.add_child(l)


## A career line that wraps on a narrow phone instead of widening the sheet.
static func _wrapped(text: String) -> Label:
	var l := UiKit.lbl(text, UiKit.BODY, UiKit.TEXT)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l


## A spell of a career: its years, then what he did and for whom, the club in its ink
## (`club_first`: before what he did there).
static func _spell(years: String, what: String, club: String, club_first := false) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.GAP)
	var y := UiKit.line(years, UiKit.BODY, UiKit.TEXT)
	y.custom_minimum_size.x = UiKit.px(int(YEARS_W))
	y.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(y)
	var flow := HFlowContainer.new()
	flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flow.add_theme_constant_override("h_separation", UiKit.Space.SNUG)
	flow.add_theme_constant_override("v_separation", UiKit.Space.SLIM)
	var words := UiKit.line(what, UiKit.BODY, UiKit.TEXT)
	# The largest text has room for a club's short name only.
	var at := UiKit.line(GameDB.club_short(club) if UiKit.text_scale > 1.2 else GameDB.club_name(club), UiKit.BODY, UiKit.club_name_colour(UiKit.club_ink(club, UiKit.PANEL)), true)
	for l in ([at, words] if club_first else [words, at]):
		flow.add_child(l)
	h.add_child(flow)
	return h


## A coaching spell: "2026–" (still there) or "2026", then "Forwards coach, Carlton".
static func _stint(s: Array) -> HBoxContainer:
	var from := int(s[2])
	var to := int(s[3])
	var years := "%d–" % from if to == 0 else (str(from) if to == from else "%d–%d" % [from, to])
	var job := str(s[1])
	var said := Coaches.job_name(job)
	return _spell(years, said.left(1).to_upper() + said.substr(1) + ",", str(s[0]))
