class_name PlayerSheet
extends RefCounted
## A player's profile over whatever screen you are on: who he is, his state,
## how good and how much room, what he is picked for, his season, then the
## attributes behind the rating. Read-only apart from any action the host
## offers (Selection offers backing a young player); Close or Back returns you
## to the screen underneath exactly as it was. Used by My list and Team
## selection.

## What his opinion of you does, under the Why button (REFUSE_BELOW, REFUSE_PER_POINT).
const OPINION_RULE := "%s's opinion of you sets how much a talk lifts him.\nUnder %d, he may refuse to re-sign with us.\nEach point under adds %d%% to the odds he refuses."

## The attribute rows on his card (Attributes.CARD_ROWS).
const ATTR_ROWS := Attributes.CARD_ROWS


## Opens the sheet over `host` and returns its overlay (the host keeps it to
## close on Back). `on_close` runs when Close is pressed. `actions` are what the
## host offers for this player, each {"name", "label", "detail", "run"} (and
## "disabled" when the detail says why it cannot be done now): a line
## of what it does and an outline button above Close. `lead` is a read-only
## block the host puts right under his availability (Team selection: what
## leaving him out would cost).
static func open(host: Control, p: Dictionary, on_close: Callable = Callable(),
		actions: Array = [], lead: Control = null) -> Control:
	var box := UiKit.modal_box(host, 560.0, 0.0)
	var overlay: Control = box["overlay"]
	overlay.name = "PlayerProfile"
	UiKit.close_on_outside_tap(box, on_close)
	var v: VBoxContainer = box["body"]
	var nickname_row := profile_body(v, p, host)
	if lead != null:
		# Under how he is now: his availability, and his load and readiness when shown.
		var after: Node = null
		for n in ["ProfileReadiness", "ProfileState"]:
			after = v.find_child(n, false, false)
			if after != null:
				break
		v.add_child(lead)
		if after != null:
			v.move_child(lead, after.get_index() + 1)
	if nickname_row != null:
		v.add_child(UiKit.spacer(UiKit.Space.ROOM))
		v.add_child(nickname_row)
		v.add_child(UiKit.spacer(UiKit.Space.LOOSE))   # clear of Close

	# What the host offers sits in its own block under a rule, so a line about the
	# action is never read as the end of the scrolled sheet above it.
	if not actions.is_empty():
		box["footer"].add_child(UiKit.rule())
	for a in actions:
		var action: Dictionary = a
		var detail := UiKit.lbl(str(action.get("detail", "")), UiKit.SMALL, UiKit.TEXT)
		detail.name = "Detail_" + str(action.get("name", ""))
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box["footer"].add_child(detail)
		var act := UiKit.btn(str(action.get("label", "")), UiKit.BODY)
		act.name = str(action.get("name", "Action"))
		act.custom_minimum_size = Vector2(0, 48)
		act.disabled = bool(action.get("disabled", false))
		act.pressed.connect(action["run"])
		box["footer"].add_child(act)
	var close := UiKit.btn("Close", UiKit.NAME, true)
	close.custom_minimum_size = Vector2(0, 48)
	close.pressed.connect(func():
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call())
	box["footer"].add_child(close)
	return overlay


## The profile itself, into `v`: everything the sheet shows above its foot, in the order
## it is asked for: who he is and how good, how he is now, what he is best at, what he has
## done, his life at the club, then every rating.
## Shared by the sheet and the pre-season meeting's PC layout (director,
## 2026-11-24: "put the player's profile on the right"). Returns the row to
## add a first nickname (the sheet sets it at its foot), or null.
static func profile_body(v: VBoxContainer, p: Dictionary, host: Control) -> Control:
	var his_club := str(p.get("club", ""))
	var rival := is_rival(p)
	var mine := not GameState.list_player(str(p.get("id", ""))).is_empty()
	v.add_child(_head(p, his_club))
	_now(v, p, rival, mine)

	# What he is picked for.
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	top_attributes_block(v, p, false, UiKit.BODY, UiKit.SMALL)
	# His DNA, each with its tier, dormant ones greyed (director 18 Dec 2026).
	var dna := UiKit.dna_block(p, UiKit.BODY, UiKit.SMALL, true)
	if dna.get_child_count() > 0:
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		v.add_child(dna)
	for t in PlayerDNA.other_traits(p):
		var tl := UiKit.lbl("%s. %s" % [UiKit.dna_label(p, str(t)), Traits.scout(str(t))], UiKit.SMALL,
				UiKit.dna_ink(p, str(t), UiKit.TEXT))
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tl.name = "Trait_" + str(t)
		TraitLink.tappable(tl, str(t))
		v.add_child(tl)

	_season(v, p)
	_career(v, p, mine, his_club)
	var nickname_row := _off_field(v, p, host)
	_ratings(v, p, host)
	return nickname_row


## Who he is and how good: his number, name, type and club, his rating and potential on
## their plates (POT as your club knows it: exact for yours, a recruiters' range for
## anyone else), with how he is developing, his age, height and armband beside them.
static func _head(p: Dictionary, his_club: String) -> Control:
	var type := Roles.label(p)
	var dev := UiKit.lbl(GameState.development_state(p), UiKit.BODY, UiKit.TEXT, true)
	dev.name = "ProfileDevelopment"
	# The line under names the line he plays in, unless the type above already says it
	# ("Forward", "Key forward").
	var who := PackedStringArray()
	var line_name := str(UiKit.ROLE_LABEL.get(str(p["role"]), str(p["role"])))
	if type == "" or not type.to_lower().contains(line_name.to_lower()):
		who.append(line_name)
	if float(p.get("age", 0.0)) > 0.0:
		who.append("%d years old" % int(p["age"]))
	if float(p.get("height_cm", 0.0)) > 0.0:
		who.append("%d cm" % int(p["height_cm"]))
	# His armband now (every club's record); a leader traded away since the
	# 2026 record still reads with the club that named him, in the first season.
	var role := GameState.captaincy_word(p)
	if role == "" and Leadership.role_club(p) != "" and Leadership.role_club(p) != str(p.get("club", "")):
		role = Leadership.role_line(p, GameState.season_year, func(code): return GameDB.club_short(code))
	if role != "":
		who.append(role)
	var facts := UiKit.lbl(" · ".join(who), UiKit.SECONDARY, UiKit.TEXT)
	facts.name = "ProfileFacts"
	var head := UiParts.player_head(p, his_club, type, str(GameState.pot_view(p)["text"]), [dev, facts])
	# His rating in each line he plays, when they differ (director 2026-11-28,
	# decision 3: "show secondary line OVR on the card"); the headline is the best.
	var by_line := line_ratings_text(p)
	if by_line != "":
		var bl := UiKit.lbl(by_line, UiKit.SECONDARY, UiKit.TEXT)
		bl.name = "ProfileLines"
		head.find_child("HeadLines", true, false).add_child(bl)
	# His club, a tap to its page (rulings no. 113).
	if his_club != "" and GameDB.clubs.has(his_club):
		var ink := (head.find_child("ProfileName", true, false) as Label).get_theme_color("font_color")
		var club_l := UiKit.lbl(GameDB.club_name(his_club) + "  ›", UiKit.SECONDARY, ink, true)
		club_l.name = "ProfileClub"
		club_l.custom_minimum_size.y = 44
		club_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ClubLink.tappable(club_l, his_club)
		head.find_child("HeadWho", true, false).add_child(club_l)
	return head


## How he is now: available or not, his mood, his legs, morale and form, what has been
## asked of him and what you have promised him. A rival's is his club's business.
static func _now(v: VBoxContainer, p: Dictionary, rival: bool, mine: bool) -> void:
	var state := PackedStringArray()
	var weeks := int(p.get("injury_weeks", 0))
	if Injuries.concussion_text(p) != "":
		state.append(Injuries.concussion_text(p) + ".")
	elif weeks > 0:
		var out_for := "1 week" if weeks == 1 else "%d weeks" % weeks
		state.append("Out for %s with a %s injury." % [out_for, str(p["injury_kind"])]
				if str(p.get("injury_kind", "")) != "" else "Injured. Out for %s." % out_for)
	elif bool(p.get("rested", false)) and not rival:
		state.append("Rested this week.")
	else:
		state.append("Available.")
	if not rival:
		state.append("Mood: %s." % ClubLife.mood(ClubLife.morale(p)).to_lower())
		if ClubLife.mood_effect(ClubLife.morale(p)) != "":
			state.append(ClubLife.mood_effect(ClubLife.morale(p)))
	# One fact a line (style guide 5.1): his availability, then his mood.
	var sl := UiKit.lbl("\n".join(state), UiKit.BODY, UiKit.BAD if weeks > 0 else UiKit.TEXT, weeks > 0)
	sl.name = "ProfileState"
	sl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(sl)
	# His concussions once they matter (MedicalPanel): any club's player, a fact,
	# with the panel's odds read from its one constant.
	var head := MedicalPanel.warning(GameState.concussions_in_window(p))
	if head != "":
		var hl := UiKit.lbl(head, UiKit.SMALL, UiKit.BAD, true)
		hl.name = "ProfileConcussions"
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(hl)
	# His fatigue, morale and form as numbers (row 183; director, 2026-11-14),
	# each with its bar and what it means. Your own players only.
	if not rival and mine:
		v.add_child(PlayerCondition.sheet_block(p, GameState.form_log, GameState.reserves_log))
	if Ratings.available(p) and not rival:
		var readiness := UiKit.lbl(Workload.description(p), UiKit.SECONDARY, UiKit.TEXT)
		readiness.name = "ProfileReadiness"
		readiness.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(readiness)
	# His form this season, senior and in the twos (ReservesForm): the numbers
	# behind a form mark on Team selection. Your own players only.
	var form_lines := ReservesForm.profile_lines(GameState.form_log, GameState.reserves_log, str(p.get("id", ""))) \
			if not rival else PackedStringArray()
	if not form_lines.is_empty():
		var fl := UiKit.lbl("Match ratings. " + " ".join(form_lines), UiKit.SECONDARY, UiKit.TEXT)
		fl.name = "ProfileForm"
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(fl)
	# His chemistry as a bar (row 125): any club's man, a fact.
	if TeamFamiliarity.line(p) != "":
		var fam := UiKit.vbox(UiKit.Space.SLIM)
		fam.name = "ProfileFamiliarity"
		fam.add_child(ChemistryMeter.familiarity_row(p, UiKit.club_ink(str(p.get("club", GameState.my_club)))))
		var fam_cost := UiKit.lbl(TeamFamiliarity.line(p), UiKit.SECONDARY, UiKit.TEXT)
		fam_cost.name = "ProfileFamiliarityCost"
		fam_cost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fam.add_child(fam_cost)
		v.add_child(fam)
	# A run you have promised him (Backing): a fact, not advice.
	var promise := Backing.note(p) if not rival else ""
	if promise != "":
		var pl := UiKit.lbl(promise, UiKit.BODY, UiKit.TEXT)
		pl.name = "ProfileBacking"
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(pl)
	var plan := GameState.train_plan_label(GameState.plan_for(p))
	if plan != "" and not rival:
		var fl := UiParts.fact_line([["Development focus", plan]])
		fl.name = "ProfileFocus"
		v.add_child(fl)


## What he has done: his season's figures side by side (PlayerProfile.production), and
## how far he runs.
static func _season(v: VBoxContainer, p: Dictionary) -> void:
	var prod := PlayerProfile.production(p)
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var said := str(prod["title"]).split(", ")
	var figures: Array = prod.get("items", [])
	var side := said[1] if said.size() > 1 else ""
	if not figures.is_empty():
		side = "A game, over %s" % side if side != "" else "A game"
	v.add_child(UiKit.section_row(said[0], side))
	if figures.is_empty():
		v.add_child(UiKit.lbl("No stats on record.", UiKit.BODY, UiKit.MUTED))
	else:
		v.add_child(UiParts.stat_strip(figures))
	if str(prod.get("note", "")) != "":
		v.add_child(UiKit.lbl(str(prod["note"]), UiKit.BODY, UiKit.TEXT, true))
	var season_stats: Dictionary = GameState.season_tally.get(str(p.get("id", "")), {})
	var season_games := int(season_stats.get("games", 0))
	var season_distance := float(season_stats.get("distance_run", 0.0))
	if season_games > 0 and season_distance > 0.0:
		var gps := UiKit.lbl("He runs %.1f km a game this season." % [
				season_distance / 1000.0 / float(season_games)], UiKit.SECONDARY, UiKit.TEXT)
		gps.name = "ProfileGPS"
		v.add_child(gps)


## His senior career (Career.gd): his story, his games and goals, and the clubs when he
## has played for more than one, then what the club remembers of him.
static func _career(v: VBoxContainer, p: Dictionary, mine: bool, his_club: String) -> void:
	# Career through the last finished season plus this one so far, so it never
	# trails the "With us" line (which counts this season). Shown only when he
	# has played for someone else too; at one club the "With us" line is the
	# same fact once.
	var tally: Dictionary = GameState.season_tally.get(str(p.get("id", "")), {})
	var live: bool = int(Career.of(p).get("through", 0)) < GameState.season_year
	var tot := Career.totals_text(p, int(tally.get("games", 0)) if live else 0,
			int(tally.get("goals", 0)) if live else 0)
	var only_us := mine and GameState.with_us_text(p) != "" and _only_club(p, GameState.my_club)
	# Then the facts on record from his career (CareerRecord, T5.r110): his
	# debut, milestone games, flags and awards, each said once - what the "With
	# us" block below already says is left to it.
	# His story leads the section (CareerTale; director 2026-11-10), and the
	# fact lines under it leave out what it already says.
	var told := career_story(p, mine)
	var story: Array = told["story"]
	var facts: Array = told["facts"]
	var unplayed := tot == "" and facts.is_empty() and not only_us and story.is_empty()
	if (tot != "" and not only_us) or not facts.is_empty() or unplayed or not story.is_empty():
		v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		v.add_child(UiKit.section("Career"))
	if not story.is_empty():
		# One passage beside a bar in his club's colour, set apart from the facts.
		var story_l := UiKit.lbl(CareerTale.text(story), UiKit.BODY, UiKit.TEXT)
		story_l.name = "CareerStory"
		story_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var story_box := UiKit.club_section_body(his_club, story_l,
				UiKit.club_ink(his_club) if his_club != "" else UiKit.MUTED)
		story_box.name = "CareerStoryBox"
		v.add_child(story_box)
		v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	if tot != "" and not only_us:
		var cl := UiKit.lbl(tot, UiKit.BODY, UiKit.TEXT, true)
		cl.name = "ProfileCareer"
		v.add_child(cl)
		var clubs := Career.club_lines(p, func(code): return GameDB.club_name(code))
		if clubs.size() > 1:
			for line in clubs:
				v.add_child(UiKit.lbl(str(line), UiKit.SECONDARY, UiKit.TEXT))
	var fi := 0
	for f in facts:
		var fl := UiKit.lbl(str(f["text"]), UiKit.BODY, UiKit.TEXT, bool(f["bold"]))
		fl.name = "CareerFact_%d" % fi
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(fl)
		fi += 1
	if unplayed:
		var none := UiKit.lbl("Yet to play a senior game.", UiKit.BODY, UiKit.MUTED)
		none.name = "CareerNone"
		v.add_child(none)
	# What the club remembers of him (P-37): his games and goals with you, then
	# the three facts that matter most, newest first. Read-only.
	if mine:
		var remembered := with_us_block(p, true)
		if remembered != null:
			v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
			v.add_child(remembered)


## His life at the club: his family in the game, his nickname and what he does outside
## footy, his temperament, what he thinks of you, what he wants, his mates and rivals.
## Returns _identity's row (a first nickname to add), or null.
static func _off_field(v: VBoxContainer, p: Dictionary, host: Control) -> Control:
	var box := UiKit.vbox(UiKit.Space.TIGHT)
	box.name = "ProfileOffField"
	var family := FamilyLine.make(p, host)
	if family != null:
		box.add_child(family)
	var later := _identity(box, p)
	_trust(box, p)
	if box.get_child_count() == 0:
		box.free()
		return later
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	v.add_child(UiKit.section("Off the field"))
	v.add_child(box)
	return later


## The attributes behind the rating: the deepest layer, last.
static func _ratings(v: VBoxContainer, p: Dictionary, host: Control) -> void:
	if not (p.get("attr") is Dictionary) or (p["attr"] as Dictionary).is_empty():
		return
	v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	v.add_child(UiKit.section("Ratings"))
	# His own rating with his DNA's boost beside it (director 17 Dec 2026,
	# "Let it run past 99": the boost counts inside a match only).
	var boosts := BrainRules.dna_rating_boosts(p)
	var lead := attr_bar("leadership", "Leadership", float(Leadership.of(p)), {}, not boosts.is_empty())
	lead.name = "ProfileLeadership"
	var groups := attr_groups(host, p["attr"], [lead], boosts)
	groups.name = "ProfileAttributes"
	v.add_child(groups)
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	var lead_note := UiKit.lbl(Leadership.basis_text(), UiKit.SECONDARY, UiKit.MUTED)
	lead_note.name = "ProfileLeadershipNote"
	lead_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(lead_note)
	if not boosts.is_empty():
		var bn := UiKit.lbl("A + is what his DNA adds to that rating in a match, only when he is doing what that DNA does.",
				UiKit.SECONDARY, UiKit.MUTED)
		bn.name = "ProfileBoostNote"
		bn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(bn)


## His attributes in their four groups (Attributes.GROUPS), each under its own
## small heading: one column on a phone, two from 520 px. A Speed judged from
## his game reads as plain Speed (director 18 Dec 2026: "remove (est.) from the
## speed lol, player facing info doesnt need to explain every fucking minutae");
## `extra` rows (Leadership) close the last group. `boosts`
## (BrainRules.dna_rating_boosts) puts his DNA's boost beside each rating it
## lifts. The profile sheet and the draft detail share it, so every card reads
## the same.
static func attr_groups(host: Control, attr: Dictionary, extra: Array = [], boosts: Dictionary = {}) -> VBoxContainer:
	var box := UiKit.vbox(UiKit.Space.THIN)
	for gi in Attributes.GROUPS.size():
		var g: Array = Attributes.GROUPS[gi]
		if gi > 0:
			box.add_child(UiKit.spacer(UiKit.GAP))
		var head := UiKit.subhead(str(g[0]))
		head.name = "AttrGroup_%d" % gi
		box.add_child(head)
		var grid := GridContainer.new()
		grid.name = "AttrGrid_%d" % gi
		grid.columns = 1 if UiKit.view_width(host) < 520.0 else 2
		grid.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
		grid.add_theme_constant_override("v_separation", 0)
		box.add_child(grid)
		for key in g[1]:
			grid.add_child(attr_bar(str(key), Attributes.label(str(key)), float(attr.get(key, 0.0)),
					boosts.get(key, {}), not boosts.is_empty()))
		if gi == Attributes.GROUPS.size() - 1:
			for row in extra:
				grid.add_child(row)
	return box


## Top attributes and the Needs work line: his
## three highest-rated football attributes with their ratings, whatever their
## level, then how he sits against players of his position. `hidden` (a draft
## prospect whose ratings the club cannot see) names the three with the
## scouts' grade word instead of a number. Shared by the profile sheet and the
## draft detail so every card says it the same way.
static func top_attributes_block(v: VBoxContainer, p: Dictionary, hidden: bool, size: int, note_size: int) -> void:
	var top := PlayerProfile.top_attributes(p)
	var head: Label = UiKit.section("Top attributes") if size >= UiKit.BODY else UiKit.subhead("Top attributes")
	head.name = "TopAttributesHead"
	v.add_child(head)
	if top.is_empty():
		var none := UiKit.lbl("No ratings on record yet.", note_size, UiKit.MUTED)
		none.name = "TopAttributesNone"
		v.add_child(none)
	for t in top:
		var row: HBoxContainer
		if hidden:
			row = UiKit.hbox(UiKit.GAP)
			var sn := UiKit.lbl(str(t["label"]), size, UiKit.TEXT)
			sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.add_child(sn)
			row.add_child(UiKit.line(PlayerProfile.grade(PlayerProfile.percentile(p, str(t["key"]))), size, UiKit.TEXT, true))
		else:
			row = UiParts.bar_row(str(t["label"]), str(t["value"]), float(t["value"]) / 99.0, attr_colour(float(t["value"])), ATTR_W)
		row.name = "TopAttr_" + str(t["key"])
		v.add_child(row)
	if top.size() in [1, 2]:
		var short := UiKit.lbl("Only %d of his attributes are rated." % top.size(), note_size, UiKit.MUTED)
		short.name = "TopAttributesShort"
		v.add_child(short)
	var nw := PlayerProfile.needs_work_line(p)
	if nw != "":
		var nl := UiKit.lbl(nw, note_size, UiKit.TEXT)
		nl.name = "NeedsWork"
		nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(nl)


## The room every attribute's name gets beside its bar ("Uncontested marking").
const ATTR_W := 148.0


## The same three on a compact card (Team builder, Training, Off-season;
## director, 2026-11-10: "Yes, add them"): top_attributes_block's rows, the
## attribute in grey and its rating beside it in bold, without the heading
## or the Needs work line. Three short rows for a card two across a phone;
## `one_line` sets them side by side for a row as wide as the page, and they
## wrap to a second line before anything is cut. `size` is the type role.
static func top_three(p: Dictionary, size: int, one_line := false) -> Control:
	var top := PlayerProfile.top_attributes(p)
	var box: Container
	if one_line:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", UiKit.Space.LOOSE)
		flow.add_theme_constant_override("v_separation", 0)
		box = flow
	else:
		box = UiKit.vbox(0)
		# As wide as its longest attribute, however wide the card: each rating
		# stays beside its attribute (director, 2026-10-14, UiKit.near_figure).
		box.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.name = "TopThree"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for t in top:
		var row := UiKit.hbox(UiKit.Space.SNUG if one_line else UiKit.GAP)
		row.name = "TopAttr_" + str(t["key"])
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sn := UiKit.line(str(t["label"]), size, UiKit.MUTED)
		sn.name = "Attr"
		sn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not one_line:
			sn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(sn)
		var val := UiKit.line(str(t["value"]), size, UiKit.TEXT, true)
		val.name = "Value"
		val.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(val)
		box.add_child(row)
	return box


## Whether every skill's name and a two-figure rating fit on one line `width`
## wide at text `size` (a top_three row: name, 8 px, rating). The director's
## skill names run to "Uncontested marking" (row 200): a half-width card on a
## small phone can't hold it, and a card that can't goes one across.
static func top_three_fits(width: float, size: int) -> bool:
	var fs := UiKit.px(size)
	var num := UiKit.FONT.get_string_size("99", HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	for label in PlayerProfile.ATTR_LABELS.values():
		if UiKit.FONT.get_string_size(str(label), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 8.0 + num > width:
			return false
	return true


## The height top_three's three rows take on a card, at the text size.
static func top_three_height(size: int) -> float:
	return 3.0 * ceilf(UiKit.FONT.get_height(UiKit.px(size)))


## "With us": his games and goals for your club, then up to three remembered
## facts (Remembered.gd), each on a line of its own, newest first. Null for
## someone yet to play for you.
## `lead`: under a section heading of its own (the profile), else a small one.
static func with_us_block(p: Dictionary, lead := false) -> Control:
	var w := GameState.with_us(p)
	var head := Remembered.head(w)
	if head == "":
		return null
	var box := UiKit.vbox(UiKit.Space.THIN)
	box.name = "ProfileWithUs"
	var title: Label = UiKit.section("With us") if lead else UiKit.lbl("With us", UiKit.BODY,
			UiKit.club_name_colour(UiKit.club_ink(GameState.my_club)), true)
	title.name = "WithUsTitle"
	box.add_child(title)
	var hl := UiKit.lbl(head, UiKit.BODY, UiKit.TEXT, true)
	hl.name = "WithUsHead"
	box.add_child(hl)
	var i := 0
	for line in Remembered.sheet_lines(p, GameState.career_facts, GameState.my_club, w, GameState.LEARN_JOBS):
		var l := UiKit.lbl(str(line), UiKit.BODY, UiKit.TEXT)
		l.name = "Remembered_%d" % i
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
		i += 1
	return box


## His career facts on record (CareerRecord.lines), less what his "With us"
## lines say when he is yours.
static func career_facts(p: Dictionary, mine: bool) -> Array:
	return career_story(p, mine)["facts"]


## His story (CareerTale.tell) and his career facts on record, each fact said
## once: the story leaves out what his "With us" lines say, and the fact lines
## leave out what either says. {"story": [...], "facts": [...]}
static func career_story(p: Dictionary, mine: bool) -> Dictionary:
	var skip := {}
	var w := GameState.with_us(p)
	if mine and Remembered.head(w) != "":
		skip = Remembered.sheet_keys(p, GameState.career_facts, GameState.my_club, w, GameState.LEARN_JOBS)
	var ctx := CareerTale.context(skip)
	ctx["name"] = GameDB.player_display_name(p)
	var story := CareerTale.tell(p, ctx)
	var both := skip.duplicate()
	both.merge(CareerTale.keys(story))
	return {"story": story, "facts": CareerRecord.lines(p, GameState.honour_roll, GameState.milestone_log,
			GameState.my_club, func(code): return GameDB.club_name(code), both)}


## True when every season on his record was at this club.
## No stints yet means a first season, all of it here (a debutant's games are
## his "With us" line, said once).
static func _only_club(p: Dictionary, code: String) -> bool:
	var stints: Array = Career.of(p).get("stints", [])
	for st in stints:
		if str(st[0]) != code:
			return false
	return true


## A rating's row: its label, a bar filled to value out of 99 in attr_colour, and the number.
## `boost` (one row of BrainRules.dna_rating_boosts) adds "+N" after the
## rating; `reserve` keeps that column on a row without one, so every bar on a
## card with any boost stays in line.
static func attr_bar(key: String, label: String, value: float, boost: Dictionary = {}, reserve := false) -> Control:
	var h := UiParts.bar_row(label, str(int(round(value))), value / 99.0, attr_colour(value), ATTR_W)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	# His DNA's boost on this rating, in that DNA's tier ink (his DNA list above
	# says how each plays).
	if not boost.is_empty():
		var d: Dictionary = boost["dna"]
		var bl := UiKit.line("+%d" % roundi(float(boost["boost"])), UiKit.SECONDARY, UiKit.dna_tier_ink(d), true)
		bl.name = "Boost_" + key
		bl.custom_minimum_size = Vector2(UiKit.px(28), 0)
		bl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bl)
	elif reserve:
		var gap := Control.new()
		gap.custom_minimum_size = Vector2(UiKit.px(28), 0)
		gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(gap)
	return h


## Where a rating's colour changes, every card and the training rows alike:
## green from 85 (mid-80s reads as elite), white from 52, khaki from 33, red
## below (director 2026-11-27, option D).
const COLOUR_CUTS := [85.0, 52.0, 33.0]


## A rating's colour by COLOUR_CUTS: good, emphasis, a muted gold, or bad.
static func attr_colour(v: float) -> Color:
	if v >= float(COLOUR_CUTS[0]):
		return UiKit.GOOD
	if v >= float(COLOUR_CUTS[1]):
		return UiKit.EMPH
	if v >= float(COLOUR_CUTS[2]):
		return Color(0.80, 0.76, 0.55)
	return UiKit.BAD


## Your player's opinion of you out of 100 (Trust.opinion; 50 until something
## passes between you), with the rule and his reasons one tap away. Only your
## own players.
## A player on another club: his load, mood and promises are private to that club.
static func is_rival(p: Dictionary) -> bool:
	var c := str(p.get("club", ""))
	return c != "" and c != GameState.my_club


## His ambition for the season: what he wants in his own terms, then where it
## stands. A met one reads GOOD, a soured one BAD; an open one plain TEXT.
static func _ambition(block: VBoxContainer, want: Dictionary) -> void:
	var av := UiKit.vbox(UiKit.Space.SLIM)
	av.name = "ProfileAmbition"
	var head := UiKit.lbl("Ambition: " + str(want["want"]) + ".", UiKit.SMALL, UiKit.HEAD, true)
	head.name = "AmbitionWant"
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	av.add_child(head)
	var ink := UiKit.TEXT
	match str(want["state"]):
		"met":
			ink = UiKit.GOOD
		"soured":
			ink = UiKit.BAD
	var st := UiKit.lbl(str(want["status"]), UiKit.SMALL, ink)
	st.name = "AmbitionStatus"
	st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	av.add_child(st)
	block.add_child(av)


## Adds his trust section to v: his temperament, bonds, and for your own player his promises,
## faction and ambition.
static func _trust(v: VBoxContainer, p: Dictionary) -> void:
	var id := str(p.get("id", ""))
	var mine := not GameState.list_player(id).is_empty()
	var temps := RelationsView.temperaments(p)
	var ties := RelationsView.bonds(GameState, id)
	var words := RelationsView.promises(GameState, id) if mine else []
	var group := RelationsView.faction(GameState, id) if mine else ""
	var want := RelationsView.ambition(GameState, p) if mine else {}
	if not mine and temps.is_empty() and ties.is_empty():
		return
	var block := UiKit.vbox(UiKit.Space.TIGHT)
	block.name = "ProfileRelations"
	v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
	v.add_child(block)
	# His temperament: who he is in the rooms, any club's man, a fact.
	if not temps.is_empty():
		var labels := PackedStringArray()
		for t in temps:
			labels.append(str(t["label"]))
		var tl := UiKit.lbl(" and ".join(labels) + ".", UiKit.BODY, UiKit.HEAD, true)
		tl.name = "TemperamentWords"
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(tl)
		for t in temps:
			if str(t["text"]) == "":
				continue
			var dl := UiKit.lbl(str(t["text"]), UiKit.SMALL, UiKit.TEXT)
			dl.name = "Temperament_" + str(t["key"])
			dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			block.add_child(dl)
	if mine:
		_opinion(block, p, temps)
	# What he wants from his season (Ambitions), and where it stands.
	if not want.is_empty():
		_ambition(block, want)
	# The group of unhappy players he stands with (Factions), in words.
	if group != "":
		var gl := UiKit.lbl(group, UiKit.SMALL, UiKit.TEXT)
		gl.name = "ProfileFaction"
		gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(gl)
	# His mates and rivals, each name a tap to his profile.
	if not ties.is_empty():
		var bl := UiKit.vbox(UiKit.Space.SLIM)
		bl.name = "ProfileBonds"
		for b in ties:
			var club := str(b["club"])
			var ink := UiKit.club_name_colour(UiKit.club_ink(club)) if club != "" else UiKit.TEXT
			var row := UiKit.hbox(UiKit.GAP)
			row.name = "Bond_" + str(b["id"])
			var kl := UiKit.lbl(str(b["label"]) + ":", UiKit.SMALL, UiKit.TEXT)
			# The kind keeps its width: the name beside it is the one that wraps.
			kl.autowrap_mode = TextServer.AUTOWRAP_OFF
			kl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(kl)
			var nl := UiKit.lbl(str(b["name"]), UiKit.SMALL, ink, true)
			nl.name = "BondName"
			nl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			nl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			nl.custom_minimum_size.y = 32
			nl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			NameLink.tappable(nl, str(b["id"]))
			row.add_child(nl)
			bl.add_child(row)
		block.add_child(bl)
	# Your word to him, beyond a run (Backing says that one above).
	for w in words:
		var wl := UiKit.lbl(str(w), UiKit.SMALL, UiKit.TEXT)
		wl.name = "ProfilePromise"
		wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		block.add_child(wl)


## Your player's opinion of you out of 100, with Why: the rule, what is
## fading and how long it has left, what he will not forget, and how his
## temperament weighs your calls.
static func _opinion(block: VBoxContainer, p: Dictionary, temps: Array) -> void:
	var id := str(p.get("id", ""))
	var o := RelationsView.opinion(GameState.relations, id)
	var name := GameDB.player_display_name(p)
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "ProfileTrust"
	# "50 out of 100" wraps as one piece, never "out of" on one line and "100." on the next.
	var nb := String.chr(0xA0)
	var tl := UiKit.lbl(Trust.OPINION_LINE.replace(" out of ", nb + "out" + nb + "of" + nb) % [name, int(o["shown"])] + ".",
			UiKit.BODY, UiKit.TEXT)
	tl.name = "TrustWords"
	tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(tl)
	var why := UiKit.btn("Why", UiKit.SMALL)
	why.name = "TrustWhy"
	why.custom_minimum_size = Vector2(72, 48)
	row.add_child(why)
	block.add_child(row)
	var list := UiKit.vbox(UiKit.Space.TIGHT)
	list.name = "TrustReasons"
	list.visible = false
	var rule := UiKit.lbl(OPINION_RULE % [name, Contracts.REFUSE_BELOW, Contracts.REFUSE_PER_POINT], UiKit.SMALL, UiKit.MUTED)
	rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	list.add_child(rule)
	# Scars (a mark that never fades) are set apart from what fades: bold, and
	# listed with what he remembers.
	_lines(list, "OpinionMarks", "Fading", o["marks"].filter(func(m): return int(m["weeks"]) >= 0)
			.map(func(m): return str(m["text"])))
	_lines(list, "OpinionScars", "Scars: these never fade", o["marks"].filter(func(m): return int(m["weeks"]) < 0)
			.map(func(m): return str(m["text"])), true)
	_lines(list, "OpinionMemory", "He remembers", o["reasons"])
	var weighs := []
	for t in temps:
		for r in (t["reactions"] as Array):
			weighs.append(str(r))
	_lines(list, "TemperamentReactions", "How he takes your calls", weighs)
	block.add_child(list)
	why.pressed.connect(func():
		list.visible = not list.visible
		why.text = "Hide" if list.visible else "Why")


## A small heading and its lines, into `list`; nothing when there are none.
static func _lines(list: VBoxContainer, node_name: String, head: String, lines: Array, bold := false) -> void:
	if lines.is_empty():
		return
	var box := UiKit.vbox(UiKit.Space.SLIM)
	box.name = node_name
	box.add_child(UiKit.subhead(head))
	for t in lines:
		var l := UiKit.lbl(str(t), UiKit.SMALL, UiKit.TEXT, bold)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
	list.add_child(box)


## FL-005: his nickname beside the full name, and one thing he does outside
## footy - quiet text, never a rating, never read by the game. Your own player's
## nickname can be changed or removed here.
## Nickname and the club he followed. Returns the row to add a first nickname
## when he has none (it goes at the foot of the profile, not at the top as an
## empty button), else null.
static func _identity(v: VBoxContainer, p: Dictionary) -> Control:
	var nick := FictionalIdentity.nickname(p)
	var row: Control = UiKit.hbox(UiKit.GAP)
	row.name = "ProfileNickname"
	var nl := UiKit.lbl("\"%s\"" % nick if nick != "" else "", UiKit.BODY, UiKit.MUTED)
	nl.name = "NicknameText"
	# One line, never a letter per line: the open field must not squeeze it.
	nl.autowrap_mode = TextServer.AUTOWRAP_OFF
	nl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(nl)
	var mine := not GameState.list_player(str(p.get("id", ""))).is_empty()
	if mine:
		var add_text := "Add a nickname"
		var edit := UiKit.btn(add_text if nick == "" else "Change", UiKit.SMALL)
		edit.name = "NicknameEdit"
		edit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if nick == "":
			# No nickname yet: a full-width outline button at the foot, not a chip.
			edit.custom_minimum_size = Vector2(0, 48)
			edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			for st in ["normal", "hover", "pressed", "hover_pressed"]:
				edit.add_theme_stylebox_override(st, UiKit.style(Color.TRANSPARENT, UiKit.GAP, UiKit.RADIUS, UiKit.MUTED))
		var field := UiKit.search_field(nick, "Nickname, or leave it blank")
		field.name = "NicknameField"
		field.max_length = GameState.NICKNAME_MAX
		field.visible = false
		field.custom_minimum_size = Vector2(180, 0)
		field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		field.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if nick == "":
			# The field opens above the button.
			var stack := UiKit.vbox(UiKit.Space.CLOSE)
			stack.name = "ProfileNickname"
			field.custom_minimum_size = Vector2(0, 44)
			# The nickname line moves into the stack (hidden until one is saved),
			# so the one you add shows; the unused row goes.
			row.remove_child(nl)
			row.free()
			nl.visible = false
			stack.add_child(nl)
			stack.add_child(field)
			stack.add_child(edit)
			row = stack
		else:
			row.add_child(field)
			row.add_child(edit)
		edit.pressed.connect(func():
			if not field.visible:
				field.visible = true
				field.text = FictionalIdentity.nickname(p)
				edit.text = "Save"
				field.grab_focus()
				return
			var now := GameState.set_player_nickname(str(p["id"]), field.text)
			nl.text = "\"%s\"" % now if now != "" else ""
			nl.visible = now != "" or nick != ""
			field.visible = false
			edit.text = add_text if now == "" else "Change")
		field.text_submitted.connect(func(_t): edit.emit_signal("pressed"))
	var later: Control = null
	if nick != "":
		v.add_child(row)
	elif mine:
		later = row
	# The prospect you created at New Career (row 64): marked wherever he goes.
	if OwnProspect.tag(p) != "":
		var cl := UiKit.lbl("Created by you at the start of this career.", UiKit.SMALL, UiKit.TEXT, true)
		cl.name = "ProfileCreatedByYou"
		v.add_child(cl)
	# The club he followed as a kid (FL-005): a sourced fact for a real player,
	# else "Not recorded" - never a guess.
	var fav := FictionalIdentity.favourite_club(p)
	if fav != "":
		var fl := UiKit.lbl("Favourite club: %s" % GameDB.club_short(fav), UiKit.SMALL, UiKit.MUTED)
		fl.name = "ProfileFavouriteClub"
		v.add_child(fl)
	var what := FictionalIdentity.interest(p)
	if what != "":
		var il := UiKit.lbl("Outside footy: %s." % what, UiKit.SMALL, UiKit.MUTED)
		il.name = "ProfileInterest"
		il.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(il)
	return later


## Each line's word on screen.
const LINE_WORDS := {"DEF": "Back", "MID": "Midfield", "FWD": "Forward", "RUCK": "Ruck"}


## "Forward 74, Ruck 61.": his OVR in each line he plays, best first; "" when
## he plays one line or rates the same in all of them.
static func line_ratings_text(p: Dictionary) -> String:
	var lines := Rating.line_ovrs(p)
	var vals := {}
	for l in lines:
		vals[int(lines[l])] = true
	if lines.size() < 2 or vals.size() < 2:
		return ""
	var keys: Array = lines.keys()
	keys.sort_custom(func(a, b): return int(lines[a]) > int(lines[b]) or (int(lines[a]) == int(lines[b]) and str(a) < str(b)))
	var parts := []
	for l in keys:
		parts.append("%s %d" % [LINE_WORDS.get(l, str(l)), int(lines[l])])
	return ", ".join(parts) + "."
