class_name SeasonAwards
extends RefCounted
## The awards nights counted or revealed over a screen; stored results remain
## authoritative. Presentation only: nothing here touches a vote.
##
## Three modes (awards season spec 4.4, 4.5):
## - "brownlow": Brownlow night in Grand Final week (BrownlowNightScene), the
##   Brownlow alone, from the home-and-away awards. Its place is kept in
##   GameState.awards_nights["brownlow_at"]; Done marks the night done.
## - "club": your club's best-and-fairest night after the match that ends your
##   season (ClubNightScene), your club's award alone (ClubNight). Its place is
##   kept in GameState.awards_nights["club_at"]; the winner gets his own beat
##   (AwardBeat), then the top three; Done marks the night done.
## - "season": the night after the Grand Final, over the season review. In a
##   season with AFL Awards night the Coleman, the Rising Star, the Golden Fist
##   and the All-Australian team were presented there, once Brownlow night has
##   come the Brownlow too, and once your club's night came your club's award:
##   then nothing remains and the review opens no night. A season without AFL
##   Awards night (an older save already in the finals) keeps the one night
##   with every award, the Coleman and the Rising Star as their own.
##
## When the season's votes were recorded round by round (AwardsCount), the
## Brownlow is counted round by round, watched live or a round at a time, and
## your club's best and fairest game by game with its finals. Each count ends on
## the stored winner. A season without the whole record keeps the
## winner-by-winner reveal (rule 8.79: no count is rebuilt from totals).

## A night's sheet: a phone's width, and a wide screen's, where the winner stands beside what
## is said of him and the count's round beside its board.
const SHEET_W := 580.0
const WIDE_W := 1120.0
## From this width a sheet's two buttons stand beside each other, sized to their words.
const BESIDE_W := 480.0
## A screen this wide has the wide sheet.
const SPLIT_W := 880.0
## Each award's picture (HonoursArt), by what it is counted in.
const ART := {"votes": "league_bnf_medal", "goals": "leading_goalkicker_medal", "rising": "rising_star",
		"fist": "golden_fist", "": "all_australian", "bf": "club_bnf"}
## An award's picture beside its name, over its result.
const HEAD_ART := 60.0
## The winner's name in the display cut, shrunk to fit a long one: a phone's size, a wide
## screen's, and the least.
const NAME_FS := [38, 50]
const NAME_MIN := 26
## The least the winner's walk-on is high, on a phone and on a wide screen: it takes all
## the height the rest of its page leaves.
const STAGE_H := [172.0, 130.0]
## What your club's top three stand high on a phone with the gap over them: the rows' air,
## and their words, which grow with the coach's text size.
const TOP_THREE := [89.0, 132.0]
## The winner's column on a wide sheet, as a share of the other.
const LEAD_SHARE := 1.15
## The most a man's row on the All-Australian team sheet is high, before the text size.
const MAN_ROW := 62.0
## A placing's row where the page has the medallist's career to tell as well: no taller than
## its words and its bar.
const PLACING_H := 40.0


## Opens a night over host and returns it, or null when it has nothing to show
## (a sacked coach's post-season night). is_replay: Brownlow night or your
## club's night from its start, writing nothing. on_done: called after Done,
## once the sheet is gone.
static func open(host: Control, mode := "season", is_replay := false, on_done := Callable()) -> Control:
	var brownlow := mode == "brownlow"
	# Brownlow night and your club's night are screens of their own.
	var own := mode != "season"
	var place_key: String = {"brownlow": "brownlow_at", "club": "club_at"}.get(mode, "")
	var night := _night(mode)
	var aw: Dictionary = night["aw"]
	var year := int(night["year"])
	var counted := bool(night["counted"])
	var stages: Array = night["stages"]
	if stages.is_empty():
		return null
	# A night fills the screen's height, so the controls never jump as the
	# board grows round by round.
	var wide := UiKit.view_width(host) >= SPLIT_W
	var max_w := WIDE_W if wide else SHEET_W
	var box := UiKit.modal_box(host, max_w, 0.0, UiKit.AUTO_COLOUR, false, true)
	var overlay: Control = box["overlay"]
	overlay.name = "SeasonAwards"
	# Over the season review a tap outside leaves the night; Brownlow night and
	# your club's night are their own screens, and Back leaves them.
	if not own:
		UiKit.close_on_outside_tap(box)
	# Leaving a counted night (a tap outside it, or Back) keeps its place;
	# Replay awards picks it up there.
	overlay.set_meta("keeps_place", counted)
	var body: VBoxContainer = box["body"]
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var footer: VBoxContainer = box["footer"]
	# What a page has over the buttons: the sheet's inside width, and the height left.
	var area := func() -> Vector2:
		var shell: Control = box["shell"]
		var chrome := shell.get_combined_minimum_size().y - (body.get_parent() as Control).get_combined_minimum_size().y
		return Vector2(minf(max_w, UiKit.view_width(host) - 24.0) - 2.0 * UiKit.Space.COLUMN,
				maxf(0.0, UiKit.view_height(host) - 24.0 - chrome))
	# A replay starts again from Round 1 and writes nothing; a night left part
	# way resumes where it was left.
	var replay := is_replay if own else bool(aw.get("presentation_seen", false))
	var at: Dictionary = {}
	if counted and not replay:
		at = GameState.awards_nights.get(place_key, {}) if own else aw.get("count_at", {})
	var state := {"stage": clampi(int(at.get("stage", 0)), 0, stages.size() - 1), "beat": null,
			"beat_done": bool(at.get("beat_done", false)),
			"revealed": bool(at.get("revealed", false)), "medallist": int(at.get("medallist", 0)),
			"vignette": null, "view": null, "resume": at, "paused": false, "finished": false}
	# Marks the place for the save. Watched live, the save is marked a round at
	# a time, not every game; leaving marks it at once (below).
	var keep := func(settle_now: bool) -> void:
		if not counted or replay or bool(state["finished"]):
			return
		var pos := {"stage": int(state["stage"]), "revealed": bool(state["revealed"]),
				"medallist": int(state["medallist"]), "beat_done": bool(state["beat_done"])}
		var view = state["view"]
		var settle := true
		if is_instance_valid(view):
			var v: AwardsCountView = view
			pos.merge(v.position())
			settle = not v.live or v.matches == 0
		if own:
			GameState.awards_nights[place_key] = pos
		else:
			GameState.season_awards["count_at"] = pos
		if settle or settle_now:
			GameState.mark_dirty()
	# However the night is left part way (Back, a tap outside), its place is
	# saved with the next save.
	overlay.tree_exiting.connect(func() -> void: keep.call(true))
	var done := func() -> void:
		if not replay:
			if brownlow:
				BrownlowNight.finished()
			elif own:
				ClubNight.finished()
			else:
				GameState.season_awards["presentation_seen"] = true
				GameState.season_awards.erase("count_at")
				# Saved on the way out (the next screen change, or the app
				# closing or going to the background), not on the tap: a whole
				# season's save held Skip 0.8-1.2 s (director, 2026-11-25, bug
				# bash batch F).
				GameState.mark_dirty()
		state["finished"] = true
		overlay.queue_free()
		if on_done.is_valid():
			on_done.call()
	var next := UiKit.btn("Reveal results", UiKit.NAME, true)
	next.name = "AwardsNext"
	next.custom_minimum_size.y = 48
	# The count's controls: Watch or Pause, Skip round, Skip to the result, and
	# the next round as the main action (director rulings 121 and 3.57).
	var watch := UiKit.btn("Watch", UiKit.NAME)
	watch.name = "CountWatch"
	var skip_round := UiKit.btn("Skip round", UiKit.NAME)
	skip_round.name = "CountSkipRound"
	var skip_all := UiKit.btn("Skip to the result", UiKit.NAME)
	skip_all.name = "CountSkipAll"
	# Brownlow night uncounted: its skip jumps to the medallist.
	var skip_reveal: Button = null
	var room: float = (area.call() as Vector2).x
	if counted:
		# A phone has them two by two, a wide screen in one row.
		var controls := BoxContainer.new()
		controls.name = "CountControls"
		controls.vertical = not wide
		controls.alignment = BoxContainer.ALIGNMENT_END
		controls.add_theme_constant_override("separation", UiKit.Space.CLOSE)
		# A night of its own skips with the count's Skip to the result.
		if not own:
			var skip := UiKit.text_action("Skip to season review", UiKit.BODY)
			skip.name = "AwardsSkip"
			skip.custom_minimum_size.y = 48
			skip.pressed.connect(done)
			if wide:
				skip.size_flags_horizontal = Control.SIZE_EXPAND | Control.SIZE_SHRINK_BEGIN
				room -= StatsSide.wide(skip.text, UiKit.BODY) + 2.0 * UiKit.GAP + UiKit.Space.CLOSE
				controls.add_child(skip)
			else:
				footer.add_child(skip)
		var top := UiKit.hbox(UiKit.Space.CLOSE)
		var bottom := BoxContainer.new()
		bottom.add_theme_constant_override("separation", UiKit.Space.CLOSE)
		bottom.vertical = not wide and _button_wide("Skip to the result") + _button_wide("Next round") + UiKit.Space.CLOSE > room
		controls.add_child(top)
		controls.add_child(bottom)
		for pair in [[top, watch], [top, skip_round], [bottom, skip_all], [bottom, next]]:
			var b: Button = pair[1]
			b.custom_minimum_size.y = 48
			if wide:
				b.custom_minimum_size.x = floorf(minf(260.0, (room - UiKit.Space.CLOSE * 3.0) / 4.0))
			else:
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = true
			(pair[0] as BoxContainer).add_child(b)
		footer.add_child(controls)
	else:
		var skip := UiKit.btn("Skip to the result" if own else "Skip to season review", UiKit.NAME)
		skip.name = "AwardsSkip"
		skip.custom_minimum_size.y = 48
		if own:
			skip_reveal = skip
		else:
			skip.pressed.connect(done)
		# Beside each other wherever they fit: stacked, they push the winner's name off a low screen.
		if wide or room >= BESIDE_W:
			UiParts.foot(footer, null, [skip, next], true)
		else:
			footer.add_child(skip)
			footer.add_child(next)
	var last_text := "Done" if own else "Season review"
	# The buttons say what the count can do from where it stands.
	var sync := func() -> void:
		if skip_reveal != null:
			skip_reveal.visible = not bool(state["revealed"])
		if not counted:
			return
		var view = state["view"]
		var counting: bool = is_instance_valid(view) and not (view as AwardsCountView).done()
		watch.get_parent().visible = counting
		watch.visible = counting
		skip_all.visible = counting
		# Your club's count reads a game a round: Next game does what Skip round would.
		skip_round.visible = counting and (view as AwardsCountView).kind == "votes"
		if not counting:
			if is_instance_valid(view):
				next.text = "Reveal winner"
			return
		var v: AwardsCountView = view
		watch.text = "Pause" if v.live else ("Resume" if bool(state["paused"]) else "Watch")
		next.text = "Next round" if v.kind == "votes" else "Next game"
		# Large words that do not fit half a phone's row share it by their length.
		var tight := not wide and _button_wide(skip_all.text) > (room - UiKit.Space.CLOSE) / 2.0
		for b in [skip_all, next]:
			(b as Button).size_flags_stretch_ratio = _button_wide((b as Button).text) if tight else 1.0
	var build := func() -> void:
		UiKit.clear(body)
		state["vignette"] = null
		state["view"] = null
		var stage: Array = stages[int(state["stage"])]
		var count := str(stage[4])
		if count != "" and not bool(state["revealed"]):
			var view := _count_view(count, stage, aw, GameState.award_counts)
			view.name = "AwardsCount"
			view.fit(area.call())
			view.restore(state["resume"] as Dictionary)
			state["resume"] = {}
			body.add_child(view)
			view.render()
			state["view"] = view
			view.moved.connect(func() -> void:
				sync.call()
				keep.call(false))
			sync.call()
			return
		sync.call()
		var rows: Array = stage[2]
		var metric := str(stage[3])
		var has: Vector2 = area.call()
		if not bool(state["revealed"]):
			body.add_child(AwardsCountView.card(str(ART.get(metric, "")), str(stage[0]), str(stage[1]),
					["%d season awards" % year], has, wide))
			next.text = "Reveal team" if metric == "" else "Reveal winner"
			return
		var last := int(state["stage"]) == stages.size() - 1
		next.text = last_text if last else "Next award"
		if metric == "bf" and mode == "club":
			# Your club's winner gets his own beat over the night, then the
			# top three (spec 4.5).
			if not bool(state["beat_done"]) and not rows.is_empty():
				var beat := AwardBeat.make(_club_beat(rows[0], year), year)
				beat.name = "ClubWinnerBeat"
				overlay.add_child(beat)
				beat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				state["beat"] = beat
				beat.next.connect(func() -> void:
					state["beat_done"] = true
					state["beat"] = null
					if is_instance_valid(beat):
						beat.queue_free()
					(state["build"] as Callable).call(), CONNECT_ONE_SHOT)
				beat.start()
				return
			_club_top(body, stage, rows, has, wide)
			return
		# The winner at the left and who came next at the right; with nobody to name (or while
		# another medallist is still to walk on), his stage runs across a wide sheet. A phone has
		# it all in one column.
		var more := metric == "votes" and int(state["medallist"]) < _medallists(aw).size() - 1
		var beside := wide and count == "" and rows.size() > 1 and not more and metric not in ["goals", "rising", ""]
		var cols := _columns(body, beside)
		(cols[0] as Control).add_child(_stage_head(stage))
		if rows.is_empty() and metric != "votes":
			(cols[0] as Control).add_child(_words("No result recorded.", UiKit.TEXT))
		elif metric == "":
			_team(cols[0], rows, has, wide)
		elif metric == "votes":
			_brownlow_reveal(cols, overlay, aw, rows, state, next, last, last_text, count == "", has, wide)
		else:
			# The stored order already includes the engine's tiebreak. Do not
			# invent shared medals by looking only at a tied displayed total.
			var winner: Dictionary = rows[0]
			_stage(cols[0], winner, state, has, wide)
			_named(cols[0], winner, metric, has.x, wide, wide and not beside)
			# A counted award has just shown its final count; the placings
			# follow only the winner-by-winner reveal. The Golden Fist names
			# its top three, each with his own counts.
			if metric not in ["goals", "rising"] and rows.size() > 1 and count == "":
				_placings(cols[1], rows, [winner], metric, 2 if metric == "fist" else 4, _side_w(has) if wide else 0.0)
	# The winner's beat rebuilds the page when it is done.
	state["build"] = build
	watch.pressed.connect(func() -> void:
		var view = state["view"]
		if is_instance_valid(view):
			state["paused"] = (view as AwardsCountView).live
			(view as AwardsCountView).watch())
	skip_round.pressed.connect(func() -> void:
		var view = state["view"]
		if is_instance_valid(view):
			(view as AwardsCountView).skip_round())
	skip_all.pressed.connect(func() -> void:
		var view = state["view"]
		if is_instance_valid(view):
			(view as AwardsCountView).skip_all())
	if skip_reveal != null:
		skip_reveal.pressed.connect(func() -> void:
			state["revealed"] = true
			build.call()
			keep.call(false))
	next.pressed.connect(func() -> void:
		var view = state["view"]
		if is_instance_valid(view) and not (view as AwardsCountView).done():
			if (view as AwardsCountView).live:
				state["paused"] = true
			(view as AwardsCountView).next_round()
			return
		var stage: Array = stages[int(state["stage"])]
		if not bool(state["revealed"]):
			state["revealed"] = true
			state["medallist"] = 0
		elif str(stage[3]) == "votes" and int(state["medallist"]) < _medallists(aw).size() - 1:
			# Joint medallists walk on in turn.
			state["medallist"] = int(state["medallist"]) + 1
		else:
			state["stage"] = int(state["stage"]) + 1
			state["revealed"] = false
			state["beat_done"] = false
			state["medallist"] = 0
			state["paused"] = false
			if int(state["stage"]) >= stages.size():
				done.call()
				return
		build.call()
		keep.call(false))
	# The skip rule (director, 2026-11-26): Next moves on from the winner's
	# first frame, and a tap anywhere else on the sheet puts his walk-on at its
	# last frame, medal on and arms up. The count's board takes no tap.
	SkipTap.arm(box["shell"], func() -> void:
		var scene = state["vignette"]
		if is_instance_valid(scene) and not scene._done:
			scene.finish_now())
	build.call()
	# A window changed in size keeps the count where it is, laid out again.
	overlay.resized.connect(func() -> void:
		var view = state["view"]
		if is_instance_valid(view) and (view as AwardsCountView).fit(area.call()):
			(view as AwardsCountView).render())
	# Without a count its controls never join the page. They go with the
	# overlay, not before: the lambdas above hold them, and a lambda whose
	# captured node was freed fails on every call.
	if not counted:
		overlay.tree_exited.connect(func() -> void:
			for b in [watch, skip_round, skip_all]:
				if is_instance_valid(b):
					b.free())
	return overlay


## The Brownlow's awards for Brownlow night: the season's, once it has closed,
## else the home-and-away awards settled after Round 24.
static func _brownlow_awards() -> Dictionary:
	var aw: Dictionary = GameState.season_awards
	if not aw.is_empty() and int(aw.get("year", 0)) == GameState.season_year:
		return aw
	return AwardsNight.awards_for(GameState.season_year)


## Whether a night in `mode` has anything to show (a sacked coach's
## post-season night after Brownlow night has none).
static func has_night(mode := "season") -> bool:
	return not (_night(mode)["stages"] as Array).is_empty()


## A night's awards, year, whether its count is whole, and its stages.
static func _night(mode: String) -> Dictionary:
	var aw: Dictionary = _brownlow_awards() if mode == "brownlow" else GameState.season_awards
	if mode == "club":
		aw = {"year": ClubNight.year(), "best_and_fairest": {GameState.my_club: ClubNight.rows()}}
	var year := int(aw.get("year", GameState.season_year))
	var season: Season = GameState.season
	var rounds := season.fixture.size() if season != null and not season.fixture.is_empty() else Season.REGULAR_ROUNDS
	var counted := AwardsCount.complete(GameState.award_counts, year, GameState.my_club, rounds)
	return {"aw": aw, "year": year, "counted": counted, "stages": _stages(mode, aw, year, counted)}


## The night's stages, each [title, subtitle, rows, metric, count]: count is
## "votes" or "bf" for a stage counted round by round, else "".
static func _stages(mode: String, aw: Dictionary, year: int, counted: bool) -> Array:
	var brownlow := ["Brownlow Medal", "Home-and-away votes", aw.get("brownlow", []), "votes", "votes" if counted else ""]
	if mode == "brownlow":
		return [brownlow]
	var club_award := BestAndFairest.award_name(GameState.my_club)
	var club_rows: Array = (aw.get("best_and_fairest", {}) as Dictionary).get(GameState.my_club, [])
	var club := [club_award, GameDB.club_name(GameState.my_club), club_rows, "bf", "bf" if counted else ""]
	# A sacked coach has no club night (spec 8).
	var has_club := GameState.my_club != "" and not GameState.is_sacked()
	if mode == "club":
		return [club] if has_club else []
	var stages := [
		brownlow,
		["Coleman Medal", "Home-and-away goals", aw.get("coleman", []), "goals", ""],
		["Rising Star", "The best young player", aw.get("rising_star", []), "rising", ""],
		# The best defender, lockdown or intercept, each judged against his own kind;
		# the winner's line shows which.
		[Awards.golden_fist_name(year), "Best defender, finals included", aw.get("golden_fist", []), "fist", ""],
		["All-Australian", "The season's team", aw.get("all_australian", []), "", ""],
		club,
	]
	# An award with no winner that year (absent in its era) is left out (spec 8).
	stages = stages.filter(func(st): return str(st[3]) not in ["goals", "rising", "fist"] or not (st[2] as Array).is_empty())
	# A sacked coach has none; a season with your club's own night presented
	# it there (spec 4.5).
	if not has_club or ClubNight.came(year):
		stages = stages.filter(func(st): return str(st[3]) != "bf")
	# A season with AFL Awards night presented the Coleman, the Rising Star, the
	# Golden Fist and the All-Australian team there, and the Brownlow on its own
	# night once that came (spec 4.1, 4.4).
	if AwardsNight.held(year):
		var brownlow_came := BrownlowNight.came(year)
		stages = stages.filter(func(st):
			var m := str(st[3])
			return m not in ["goals", "rising", "fist", ""] and (m != "votes" or not brownlow_came))
	return stages


## The Brownlow's medallists, A to Z by name (Awards.brownlow_medallists: the
## eligible player, or players level, on top).
static func _medallists(aw: Dictionary) -> Array:
	var out := Awards.brownlow_medallists(aw)
	# A save from before the medallist was kept: the top of the votes, as the
	# Stats honours read it (StatsAwards._honours).
	var rows: Array = aw.get("brownlow", [])
	if out.is_empty() and not aw.has("brownlow_winner") and not rows.is_empty():
		out = [rows[0]]
	out.sort_custom(func(a, b):
		var by := GameState.award_name(a).naturalnocasecmp_to(GameState.award_name(b))
		return by < 0 if by != 0 else str(a.get("id", "")) < str(b.get("id", "")))
	return out


## The Brownlow reveal: the medallist walks on, or joint medallists one after
## another under "Joint medallists"; the 24 gold sparkles play once, after the
## last walk-on. An ineligible top poller is named under him. A season revealed
## winner by winner (no count shown) lists the placings after the last walk-on.
static func _brownlow_reveal(at: Array, overlay: Control, aw: Dictionary, rows: Array,
		state: Dictionary, next: Button, last: bool, last_text: String, placings: bool, has: Vector2, wide: bool) -> void:
	var medallists := _medallists(aw)
	var most := _most_votes_line(rows, medallists)
	var body: VBoxContainer = at[0]
	if medallists.is_empty():
		body.add_child(_words("No medal awarded this year.", UiKit.TEXT, UiKit.NAME, true))
		if most != "":
			body.add_child(_words(most, UiKit.TEXT))
		return
	var i := clampi(int(state["medallist"]), 0, medallists.size() - 1)
	state["medallist"] = i
	if medallists.size() > 1:
		var joint := _words("Joint medallists", UiKit.TEXT, UiKit.NAME, true)
		joint.name = "JointMedallists"
		body.add_child(joint)
	var winner: Dictionary = medallists[i]
	var code := str(winner.get("club", GameState.my_club))
	_stage(body, winner, state, has, wide)
	# The medallist's story, from his draft to tonight (CareerTale; director
	# 2026-11-10). Nothing when his career has no story yet.
	var story := _medallist_story(code, str(winner.get("id", "")))
	var named := body
	var side: VBoxContainer = at[1]
	if wide and body == side and not story.is_empty():
		# One column across a wide sheet: his name at the left of its foot, his story at the right.
		var foot := UiKit.hbox(UiKit.Space.BROAD)
		foot.name = "WinnerFoot"
		body.add_child(foot)
		named = UiKit.vbox(UiKit.Space.TIGHT)
		side = UiKit.vbox(UiKit.Space.CLOSE)
		for v in [named, side]:
			(v as VBoxContainer).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(v as VBoxContainer).alignment = BoxContainer.ALIGNMENT_CENTER
			foot.add_child(v)
		_named(named, winner, "votes", (has.x - UiKit.Space.BROAD) / 2.0, wide, true)
	else:
		_named(named, winner, "votes", has.x, wide, wide and body == side)
	var final_walk := i == medallists.size() - 1
	if not final_walk:
		next.text = "Next medallist"
	elif not last:
		next.text = "Next award"
	else:
		next.text = last_text
	if most != "":
		var ml := _words(most, UiKit.TEXT)
		ml.name = "MostVotes"
		named.add_child(ml)
	if not story.is_empty():
		var told := UiKit.vbox(UiKit.Space.CLOSE)
		told.name = "WinnerStory"
		var fs := UiKit.NAME if wide else UiKit.BODY
		# A line's width: its column's, less the club's bar and the gap after it.
		var across := has.x
		if wide:
			across = _side_w(has) if side == at[1] else (has.x - UiKit.Space.BROAD) / 2.0
		for s in story:
			# A pick keeps its number on its line.
			var line := _words(str((s as Dictionary)["text"]).replace(" pick ", " pick\u00a0"), UiKit.TEXT, fs)
			StatsSide.balance(line, across - 4.0 - UiKit.Space.CLOSE, fs)
			told.add_child(line)
		if wide and side == at[1]:
			side.add_child(UiKit.section("His career"))
		var bar := UiKit.club_section_body(code, told, UiKit.club_ink(code))
		bar.name = "WinnerStoryBox"
		side.add_child(bar)
	if final_walk and placings:
		_placings(at[1], rows, medallists, "votes", 4, _side_w(has) if wide else 0.0, not story.is_empty())
	# The sparkles, once, after the last walk-on (vignettes off: at once).
	if final_walk:
		var scene = state["vignette"]
		if is_instance_valid(scene):
			var sparkle := func() -> void:
				if is_instance_valid(overlay):
					BrownlowSparkles.play_over(overlay)
			(scene as AwardWinnerVignette).finished.connect(sparkle, CONNECT_ONE_SHOT)
		else:
			BrownlowSparkles.play_over(overlay)


## "Most votes: Smith, 31 (ineligible)." when an ineligible player polled more
## than the medallist, else "".
static func _most_votes_line(rows: Array, medallists: Array) -> String:
	if rows.is_empty():
		return ""
	var top: Dictionary = rows[0]
	if bool(top.get("brownlow_eligible", true)):
		return ""
	var best := 0 if medallists.is_empty() else int((medallists[0] as Dictionary).get("votes", 0))
	if int(top.get("votes", 0)) <= best:
		return ""
	return "Most votes: %s, %d (ineligible)." % [GameState.award_name(top), int(top.get("votes", 0))]


## Your club's winner's beat: the award, his votes, his club's colours.
static func _club_beat(winner: Dictionary, year: int) -> Dictionary:
	var code := str(winner.get("club", GameState.my_club))
	return {"kind": "award", "award": BestAndFairest.award_name(GameState.my_club), "art": "club_bnf",
			"club": code, "id": str(winner.get("id", "")), "name": GameState.award_name(winner),
			"num": int(winner.get("bf", 0)), "post": "", "unit": "votes" if int(winner.get("bf", 0)) != 1 else "vote",
			"line": "", "ours": true, "eyebrow": "%d %s" % [year, GameDB.club_name(GameState.my_club)], "solo": true}


## After the winner's beat: the award, large, and your club's top three, a row each with his
## votes and a bar on the winner's scale, under it (beside it on a wide screen).
static func _club_top(body: VBoxContainer, stage: Array, rows: Array, has: Vector2, wide: bool) -> void:
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "ClubTopThree"
	var most := maxi(1, int((rows[0] as Dictionary).get("bf", 0))) if not rows.is_empty() else 1
	for i in range(mini(3, rows.size())):
		var row: Dictionary = rows[i]
		box.add_child(_man(row, "bf", i + 1, i % 2 == 1, most, i == 0))
	var tall := has.y
	if not wide:
		tall -= TOP_THREE[0] + TOP_THREE[1] * UiKit.text_scale
	var card := AwardsCountView.card("club_bnf", str(stage[0]), str(stage[1]), [], Vector2(has.x, tall), false)
	if not wide:
		body.add_child(card)
		body.add_child(box)
		return
	StatsSide.line_up(box, (has.x - UiKit.Space.BROAD) / 2.0)
	var h := UiKit.hbox(UiKit.Space.BROAD)
	body.add_child(h)
	for c in [card, box]:
		(c as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(c)
	box.alignment = BoxContainer.ALIGNMENT_CENTER


## A result's page: [the winner's column, what is said of him]: two on a wide screen, the
## same one twice on a phone.
static func _columns(body: VBoxContainer, wide: bool) -> Array:
	if not wide:
		return [body, body]
	var h := UiKit.hbox(UiKit.Space.BROAD)
	h.name = "NightColumns"
	h.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(h)
	var out := []
	for share in [LEAD_SHARE, 1.0]:
		var v := UiKit.vbox(UiKit.Space.PAD)
		v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.size_flags_stretch_ratio = share
		h.add_child(v)
		out.append(v)
	return out


## The width of a wide sheet's second column.
static func _side_w(has: Vector2) -> float:
	return (has.x - UiKit.Space.BROAD) / (LEAD_SHARE + 1.0)


## Over a result: the award's picture, its name and what it is for.
static func _stage_head(stage: Array) -> Control:
	var h := UiKit.hbox(UiKit.Space.PAD)
	h.name = "NightHead"
	var id := str(ART.get(str(stage[3]), ""))
	if HonoursArt.has_art(id):
		var pic := HonoursArt.view(id, HEAD_ART, GameState.my_club, 0, "")
		pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(pic)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	words.add_child(UiKit.sheet_title(str(stage[0])))
	words.add_child(_words(str(stage[1]), UiKit.TEXT))
	h.add_child(words)
	return h


## A winner's guernsey number, 0 when he has none.
static func _number(winner: Dictionary) -> int:
	return int(StatsAwards._find(str(winner.get("id", ""))).get("num", 0))


## A winner on stage; with vignettes off (Settings) his guernsey, large.
static func _stage(v: VBoxContainer, winner: Dictionary, state: Dictionary, has: Vector2, wide: bool) -> void:
	var code := str(winner.get("club", GameState.my_club))
	var least: float = STAGE_H[1 if wide else 0]
	if not GameState.vignettes_on():
		var stand := CenterContainer.new()
		stand.add_child(StatsSide.guernsey(code, _number(winner), clampf(has.y * 0.3, least, 200.0)))
		v.add_child(stand)
		return
	var scene := AwardWinnerVignette.new()
	scene.name = "AwardWinner"
	scene.custom_minimum_size = Vector2(0, least)
	scene.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(scene)
	scene.setup_winner(code, _number(winner), str(winner.get("id", "")))
	state["vignette"] = scene


## Under his stage, in `room` px: a winner's name in his club's colour where it reads, his
## club, and his figure, large beside its word ("31 votes"); or (`strip`) all of it in one row
## under the middle of a wide sheet's stage. On a wide screen the figure stands right after his
## club or his name, never across the sheet from it.
static func _named(v: VBoxContainer, winner: Dictionary, metric: String, room: float, wide: bool, strip: bool) -> void:
	var code := str(winner.get("club", GameState.my_club))
	var said := _figure(winner, metric)
	var counted := metric not in ["fist", "rising"]
	var crest := (72.0 if strip else 44.0) if GameState.vignettes_on() else 0.0
	var row := UiKit.hbox(UiKit.Space.COLUMN if strip else UiKit.Space.PAD)
	var at: VBoxContainer = v
	var left := room
	if strip:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		at = UiKit.vbox(0)
		at.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		left -= crest + UiKit.Space.COLUMN * 3.0 + (UiKit.DISPLAY.get_string_size(said.get_slice(" ", 0), HORIZONTAL_ALIGNMENT_LEFT, -1,
				UiKit.px(UiKit.HERO)).x + StatsSide.wide(said.get_slice(" ", 1), UiKit.HEADING) if counted else room * 0.45)
	elif wide:
		left = room - UiKit.Space.BROAD - _side_w(Vector2(room, 0.0))
	var full := GameState.award_name(winner)
	var fs: int = NAME_FS[1 if wide else 0]
	while fs > NAME_MIN and UiKit.DISPLAY.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x > left:
		fs -= 2
	var who := UiKit.figure(full, fs, UiKit.club_name_colour(UiKit.club_ink(code)))
	who.name = "WinnerName"
	who.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var club := _words(GameDB.club_name(code), StatsSide.code_ink(code), UiKit.NAME, true)
	club.name = "WinnerClub"
	club.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var club_w := ceilf(StatsSide.wide(club.text, UiKit.NAME)) + 2.0
	if strip:
		var who_w := ceilf(UiKit.DISPLAY.get_string_size(full, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x) + 4.0
		at.custom_minimum_size.x = minf(left, maxf(who_w, club_w)) + UiKit.Space.COLUMN
	elif wide:
		club.custom_minimum_size.x = club_w + UiKit.Space.PAD
	else:
		club.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not strip:
		v.add_child(who)
	v.add_child(row)
	if crest > 0.0:
		row.add_child(StatsSide.guernsey(code, _number(winner), crest))
	if strip:
		row.add_child(at)
		at.add_child(who)
		at.add_child(club)
	else:
		row.add_child(club)
	if not counted:
		var line := _words(said, UiKit.TEXT, UiKit.HEADING if strip else UiKit.NAME)
		if not strip:
			StatsSide.balance(line, left, UiKit.NAME)
			v.add_child(line)
			return
		line.custom_minimum_size.x = minf(ceilf(UiKit.FONT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1,
				UiKit.px(UiKit.HEADING)).x) + 2.0, room - crest - at.custom_minimum_size.x - 2.0 * UiKit.Space.COLUMN)
		line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(line)
		return
	var figure := UiKit.figure(said.get_slice(" ", 0), UiKit.HERO)
	figure.name = "WinnerFigure"
	row.add_child(figure)
	var unit := UiKit.line(said.get_slice(" ", 1), UiKit.HEADING, UiKit.TEXT, true)
	unit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(unit)


## Under a result: the men who came next to the `winners`, up to `most` of them, `room` px wide
## (0: a phone's page), in rows of PLACING_H where the page is `short` of height.
static func _placings(v: VBoxContainer, rows: Array, winners: Array, metric: String, most: int, room: float, short := false) -> void:
	var ids := winners.map(func(m): return str(m.get("id", "")))
	var others := rows.filter(func(r): return str(r.get("id", "")) not in ids)
	if others.is_empty():
		return
	v.add_child(UiKit.section("Final placings"))
	var list := UiKit.vbox(0)
	list.name = "Placings"
	v.add_child(list)
	var top := maxi(1, int((rows[0] as Dictionary).get(metric, 0)))
	for k in range(mini(most, others.size())):
		var b := _man(others[k], metric, winners.size() + k + 1, k % 2 == 0, top)
		if short:
			StatsSide.squeeze(b, PLACING_H * UiKit.text_scale)
		list.add_child(b)
	if room > 0.0:
		StatsSide.line_up(list, room)


## One man of a count: his place, his guernsey, his name and club, his votes and a bar on the
## leader's scale (`top`); a defender's counts in words instead.
static func _man(row: Dictionary, metric: String, place: int, band: bool, top: int, first := false) -> UiParts.RowButton:
	var club := str(row.get("club", GameState.my_club))
	var m := {"club": club, "num": int(StatsAwards._find(str(row.get("id", ""))).get("num", 0)),
			"name": GameState.award_name(row), "place": place, "place_w": 28.0, "band": band, "first": first, "crest": 36.0}
	if metric == "fist":
		m["line"] = _words(_figure(row, metric), UiKit.TEXT, UiKit.SECONDARY)
	else:
		var n := int(row.get(metric, 0))
		m["figure"] = n
		m["under"] = "vote" if n == 1 else "votes"
		m["share"] = float(n) / top
		if metric == "votes":
			var about := UiKit.hbox(UiKit.Space.CLOSE)
			about.add_child(StatsSide.club_line(club))
			if not bool(row.get("brownlow_eligible", true)):
				about.add_child(UiKit.line("(ineligible)", UiKit.SECONDARY, UiKit.TEXT))
			m["line"] = about
	var b := StatsSide.man_row(m)
	# Read, not tapped: the night's own buttons are the only ones on the sheet.
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.focus_mode = Control.FOCUS_NONE
	return b


## The All-Australian team: how many are yours, then its lines, each man in his club's
## colour with his club, as large as the page has the height for. A wide screen has it as a
## team sheet, a column a line, where its height will take one.
static func _team(v: VBoxContainer, rows: Array, has: Vector2, wide: bool) -> void:
	var mine := rows.filter(func(r): return str(r.get("club", "")) == GameState.my_club).size()
	v.add_child(_words("%d %s %s selected." % [mine, GameDB.club_name(GameState.my_club),
			"player" if mine == 1 else "players"], StatsSide.mine_ink(), UiKit.NAME, true))
	var lines: Array = AwardsNight._team_beat(rows)["lines"]
	var gap := float(v.get_theme_constant("separation"))
	var over := HEAD_ART * maxf(1.0, UiKit.text_scale) + ceilf(UiKit.BOLD.get_height(UiKit.px(UiKit.NAME))) + 2.0 * gap
	var left := Vector2(has.x, has.y - over)
	if wide and _team_sheet(v, lines, left):
		return
	var fs := AwardBeat.team_size(lines, left, gap, true)
	for ln in lines:
		v.add_child(AwardBeat.team_line(str(ln[0]), ln[1], has.x, 0.0, true, fs))


## The team as a sheet in `room`: a column for each of its `lines`, every man's guernsey with
## his name over his club. False, and nothing built, where a man's two lines are taller than
## his share of the height.
static func _team_sheet(v: VBoxContainer, lines: Array, room: Vector2) -> bool:
	var most := 1
	for ln in lines:
		most = maxi(most, (ln[1] as Array).size())
	var across := (room.x - UiKit.Space.WIDE * (lines.size() - 1)) / maxi(1, lines.size())
	var tall := minf(floorf((room.y - ceilf(UiKit.BOLD.get_height(UiKit.px(UiKit.SECTION_HEAD))) - UiKit.Space.CLOSE) / most), MAN_ROW * UiKit.text_scale)
	var sizes := []
	for pair in [[UiKit.HEADING, UiKit.BODY], [UiKit.NAME, UiKit.SECONDARY], [UiKit.BODY, UiKit.SECONDARY]]:
		if UiKit.BOLD.get_height(UiKit.px(pair[0])) + UiKit.BOLD.get_height(UiKit.px(pair[1])) + UiKit.Space.SLIM <= tall:
			sizes = pair
			break
	if sizes.is_empty():
		return false
	var h := UiKit.hbox(UiKit.Space.WIDE)
	h.name = "TeamSheet"
	v.add_child(h)
	for ln in lines:
		var column := UiKit.vbox(0)
		column.name = "TeamLine_" + str(ln[0]).replace(" ", "")
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var head := UiKit.heading(str(ln[0]), UiKit.SECTION_HEAD)
		column.add_child(head)
		var air := Control.new()
		air.custom_minimum_size.y = UiKit.Space.CLOSE
		column.add_child(air)
		for i in range((ln[1] as Array).size()):
			column.add_child(_team_man(ln[1][i], i % 2 == 0, Vector2(across, tall), sizes))
		h.add_child(column)
	return true


## A man on the team sheet, his row `room` px: his guernsey, his name (at `sizes`[0], or as
## large as one line takes) and under it his club and whether he captains the side.
static func _team_man(r: Dictionary, band: bool, room: Vector2, sizes: Array) -> Control:
	var club := str(r.get("club", ""))
	var face := PanelContainer.new()
	face.custom_minimum_size.y = room.y
	var box := StatsSide.row_style(club, band, club == GameState.my_club)
	box.content_margin_left = StatsSide.EDGE + UiKit.Space.CLOSE
	box.content_margin_right = UiKit.Space.CLOSE
	face.add_theme_stylebox_override("panel", box)
	var h := UiKit.hbox(UiKit.GAP)
	face.add_child(h)
	var crest := minf(44.0, room.y - UiKit.Space.CLOSE)
	h.add_child(StatsSide.guernsey(club, 0, crest))
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(words)
	var full := GameState.award_name(r)
	var fs: int = sizes[0]
	var left := room.x - crest - UiKit.GAP - StatsSide.EDGE - 2.0 * UiKit.Space.CLOSE
	for smaller in [UiKit.NAME, UiKit.BODY]:
		if StatsSide.wide(full, fs) > left:
			fs = mini(fs, smaller)
	var who := UiKit.name_label(full, fs, UiKit.club_name_colour(UiKit.club_ink(club)), true)
	words.add_child(who)
	var under := UiKit.hbox(UiKit.Space.CLOSE)
	var where := StatsSide.club_line(club)
	UiKit.set_font_size(where, sizes[1])
	under.add_child(where)
	for role in [["captain", "captain"], ["vice", "vice-captain"]]:
		if bool(r.get(role[0], false)):
			under.add_child(UiKit.line(role[1], sizes[1], UiKit.TEXT))
	words.add_child(under)
	return face


## The count for a stage: the Brownlow's rounds, or your club's games.
static func _count_view(count: String, stage: Array, aw: Dictionary, record: Dictionary) -> AwardsCountView:
	var view := AwardsCountView.new()
	view.kind = count
	view.title = str(stage[0])
	view.subtitle = str(stage[1])
	# Eligibility as stored with the season's awards (the board's "ineligible").
	for key in aw:
		var rows = aw[key]
		if not (rows is Array):
			continue
		for row in rows:
			if row is Dictionary and (row as Dictionary).has("brownlow_eligible"):
				view.eligible[str(row.get("id", ""))] = bool(row["brownlow_eligible"])
	if count == "votes":
		view.steps = AwardsCount.brownlow_steps(record)
		view.art = "league_bnf_medal"
		view.opening = ["The umpires' votes, sealed since Round 1, read round by round."]
	else:
		view.steps = AwardsCount.club_steps(record)
		view.art = "club_bnf"
		view.opening = ["Votes from every game, finals included, read one game at a time."]
	# Level players are listed A to Z by name: the final placings would give
	# the result away part way through.
	var names := {}
	for st in view.steps:
		for m in st["matches"]:
			for v in m["votes"]:
				names[str(v[0])] = GameState.award_name({"id": str(v[0])})
	var ids := names.keys()
	ids.sort_custom(func(a, c):
		var by := str(names[a]).naturalnocasecmp_to(str(names[c]))
		return by < 0 if by != 0 else str(a) < str(c))
	view.order = ids
	return view


## A row's figure: "56 votes", "71 goals", a defender's counts, or the Rising
## Star's nomination.
static func _figure(row: Dictionary, metric: String) -> String:
	if metric == "fist":
		return Awards.golden_fist_line(row)
	if metric == "rising":
		var line := AwardsNight._rising_line(row)
		return line.trim_suffix(".") if line != "" else "Rising Star"
	var n := int(row.get(metric, 0))
	return "%d %s" % [n, ("goal" if n == 1 else "goals") if metric == "goals" else ("vote" if n == 1 else "votes")]


## What a button needs across for these words, at the night's size.
static func _button_wide(text: String) -> float:
	return StatsSide.wide(text, UiKit.NAME) + 2.0 * UiKit.Space.ROOM + UiKit.Space.TIGHT


## A word-wrapped label of text in this colour and size.
static func _words(text: String, colour: Color, font_size := UiKit.BODY, bold := false) -> Label:
	var label := UiKit.lbl(text, font_size, colour, bold)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## The Brownlow medallist's career story (CareerTale.tell), a sentence each, [] for none.
static func _medallist_story(code: String, id: String) -> Array:
	var lists: Dictionary = GameState.season.lists if GameState.season != null else {}
	for p in lists.get(code, []):
		if str(p.get("id", "")) == id:
			var ctx := CareerTale.context()
			ctx["name"] = GameDB.player_display_name(p)
			return CareerTale.tell(p, ctx)
	return []
