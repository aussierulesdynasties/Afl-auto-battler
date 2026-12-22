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
	# A count fills the screen's height, so the controls never jump as the
	# board grows round by round.
	var box := UiKit.modal_box(host, 580.0, 0.0, UiKit.AUTO_COLOUR, false, counted)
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
	var footer: VBoxContainer = box["footer"]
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
	if counted:
		# A night of its own skips with the count's Skip to the result.
		if not own:
			var skip := UiKit.text_action("Skip to season review", UiKit.SECONDARY)
			skip.name = "AwardsSkip"
			skip.custom_minimum_size.y = 48
			skip.add_theme_color_override("font_color", UiKit.MUTED)
			skip.pressed.connect(done)
			footer.add_child(skip)
		var controls := UiKit.vbox(UiKit.Space.CLOSE)
		controls.name = "CountControls"
		var top := UiKit.hbox(UiKit.Space.CLOSE)
		var bottom := UiKit.hbox(UiKit.Space.CLOSE)
		controls.add_child(top)
		controls.add_child(bottom)
		for pair in [[top, watch], [top, skip_round], [bottom, skip_all], [bottom, next]]:
			var b: Button = pair[1]
			b.custom_minimum_size.y = 48
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.clip_text = true
			(pair[0] as HBoxContainer).add_child(b)
		footer.add_child(controls)
	else:
		var skip := UiKit.btn("Skip to the result" if own else "Skip to season review", 14)
		skip.name = "AwardsSkip"
		skip.custom_minimum_size.y = 48
		if own:
			skip_reveal = skip
		else:
			skip.pressed.connect(done)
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
	var build := func() -> void:
		UiKit.clear(body)
		state["vignette"] = null
		state["view"] = null
		var stage: Array = stages[int(state["stage"])]
		var count := str(stage[4])
		if count != "" and not bool(state["revealed"]):
			var view := _count_view(count, stage, aw, GameState.award_counts)
			view.name = "AwardsCount"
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
		body.add_child(UiKit.lbl(str(stage[0]), 22, StatsSide.mine_ink(), true))
		body.add_child(_words(str(stage[1]), UiKit.MUTED))
		var rows: Array = stage[2]
		var metric := str(stage[3])
		if not bool(state["revealed"]):
			body.add_child(_words("%d season awards" % year, UiKit.MUTED))
			next.text = "Reveal team" if metric == "" else "Reveal winner"
			return
		var last := int(state["stage"]) == stages.size() - 1
		next.text = last_text if last else "Next award"
		if rows.is_empty() and metric != "votes":
			body.add_child(_words("No result recorded.", UiKit.MUTED))
		elif metric == "":
			var mine := 0
			for row in rows:
				if str(row.get("club", "")) == GameState.my_club:
					mine += 1
			body.add_child(_words("%d %s %s selected." % [mine, GameDB.club_name(GameState.my_club),
					"player" if mine == 1 else "players"], StatsSide.mine_ink(), 15, true))
			for row in rows:
				var line := "%s · %s · %s" % [GameState.award_name(row),
					GameDB.club_short(str(row.get("club", ""))), str({"RUCK": "Ruck", "MID": "Midfield", "DEF": "Defence", "FWD": "Forward", "BENCH": "Interchange"}.get(str(row.get("slot", "")), ""))]
				# Each in his club's colour where it reads; yours in bold.
				var club_code := str(row.get("club", ""))
				body.add_child(_words(line, StatsSide.ink(club_code), 15, club_code == GameState.my_club))
		elif metric == "votes":
			_brownlow_reveal(body, overlay, aw, rows, state, next, last, last_text, count == "")
		elif metric == "bf" and mode == "club":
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
			_club_top(body, rows)
		else:
			# The stored order already includes the engine's tiebreak. Do not
			# invent shared medals by looking only at a tied displayed total.
			var winner: Dictionary = rows[0]
			var code := str(winner.get("club", GameState.my_club))
			_winner(body, winner, code, metric, state)
			# A counted award has just shown its final count; the placings
			# follow only the winner-by-winner reveal.
			if metric not in ["goals", "rising"] and rows.size() > 1 and count == "":
				body.add_child(_words("Final placings", UiKit.TEXT, 15, true))
				# The Golden Fist names its top three, each with his own counts.
				var others := rows.filter(func(r): return str(r.get("id", "")) != str(winner.get("id", "")))
				for i in range(mini(2 if metric == "fist" else 4, others.size())):
					var row: Dictionary = others[i]
					var rc := str(row.get("club", ""))
					body.add_child(_words("%d. %s · %s" % [i + 2, GameState.award_name(row), _figure(row, metric)],
							StatsSide.ink(rc), 15, rc == GameState.my_club))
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
static func _brownlow_reveal(body: VBoxContainer, overlay: Control, aw: Dictionary, rows: Array,
		state: Dictionary, next: Button, last: bool, last_text: String, placings: bool) -> void:
	var medallists := _medallists(aw)
	var most := _most_votes_line(rows, medallists)
	if medallists.is_empty():
		body.add_child(_words("No medal awarded this year.", UiKit.TEXT, 18, true))
		if most != "":
			body.add_child(_words(most, UiKit.MUTED))
		return
	var i := clampi(int(state["medallist"]), 0, medallists.size() - 1)
	state["medallist"] = i
	if medallists.size() > 1:
		var joint := _words("Joint medallists", UiKit.TEXT, 18, true)
		joint.name = "JointMedallists"
		body.add_child(joint)
	var winner: Dictionary = medallists[i]
	var code := str(winner.get("club", GameState.my_club))
	_winner(body, winner, code, "votes", state)
	var final_walk := i == medallists.size() - 1
	if not final_walk:
		next.text = "Next medallist"
	elif not last:
		next.text = "Next award"
	else:
		next.text = last_text
	if most != "":
		var ml := _words(most, UiKit.MUTED)
		ml.name = "MostVotes"
		body.add_child(ml)
	if final_walk and placings:
		var ids := medallists.map(func(m): return str(m.get("id", "")))
		var others := rows.filter(func(r): return str(r.get("id", "")) not in ids)
		if not others.is_empty():
			body.add_child(_words("Final placings", UiKit.TEXT, 15, true))
		for k in range(mini(4, others.size())):
			var row: Dictionary = others[k]
			var rc := str(row.get("club", ""))
			body.add_child(_words("%d. %s · %s%s" % [medallists.size() + k + 1, GameState.award_name(row), _figure(row, "votes"),
					" (ineligible)" if not bool(row.get("brownlow_eligible", true)) else ""],
					StatsSide.ink(rc), 15, rc == GameState.my_club))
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


## After the winner's beat: your club's top three, a line each.
static func _club_top(body: VBoxContainer, rows: Array) -> void:
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = "ClubTopThree"
	body.add_child(box)
	for i in range(mini(3, rows.size())):
		var row: Dictionary = rows[i]
		var rc := str(row.get("club", GameState.my_club))
		box.add_child(_words("%d. %s · %s" % [i + 1, GameState.award_name(row), _figure(row, "bf")],
				StatsSide.ink(rc), 18 if i == 0 else 15, i == 0))


## A winner on stage (vignettes on) with his name, club and figure; the
## Brownlow medallist's career story under it.
static func _winner(body: VBoxContainer, winner: Dictionary, code: String, metric: String, state: Dictionary) -> void:
	# Vignettes off (Settings): the winner without the stage.
	if GameState.vignettes_on():
		var scene := AwardWinnerVignette.new()
		scene.name = "AwardWinner"
		scene.custom_minimum_size = Vector2(0, 240)   # the stage and the room in front of it
		body.add_child(scene)
		var jumper := 0
		for p in GameState.season.lists.get(code, []) if GameState.season != null else []:
			if str(p.get("id", "")) == str(winner.get("id", "")):
				jumper = int(p.get("num", 0))
		scene.setup_winner(code, jumper, str(winner.get("id", "")))
		state["vignette"] = scene
	# The winner leads, in his club's colour where it reads.
	body.add_child(_words(GameState.award_name(winner), StatsSide.ink(code), 24, true))
	body.add_child(_words("%s · %s" % [GameDB.club_name(code), _figure(winner, metric)], UiKit.TEXT))
	# The medallist's story, from his draft to tonight (CareerTale; director
	# 2026-11-10). Nothing when his career has no story yet.
	if metric == "votes":
		var story := _medallist_story(code, str(winner.get("id", "")))
		if story != "":
			body.add_child(UiKit.spacer(UiKit.Space.TIGHT))
			var sl := _words(story, UiKit.TEXT)
			sl.name = "WinnerStory"
			var sb := UiKit.club_section_body(code, sl, StatsSide.ink(code))
			sb.name = "WinnerStoryBox"
			body.add_child(sb)
			body.add_child(UiKit.spacer(UiKit.Space.CLOSE))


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


## A word-wrapped label of text in this colour and size.
static func _words(text: String, colour: Color, font_size := 15, bold := false) -> Label:
	var label := UiKit.lbl(text, font_size, colour, bold)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label


## The Brownlow medallist's career story as one passage, "" for none.
static func _medallist_story(code: String, id: String) -> String:
	var lists: Dictionary = GameState.season.lists if GameState.season != null else {}
	for p in lists.get(code, []):
		if str(p.get("id", "")) == id:
			var ctx := CareerTale.context()
			ctx["name"] = GameDB.player_display_name(p)
			return CareerTale.text(CareerTale.tell(p, ctx))
	return ""
