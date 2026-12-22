extends Control
## Live match view: scoreboard, the animated oval, a commentary feed and
## playback controls. Your own match (home-and-away or final) is simulated a
## quarter at a time around the coach box; any other result is a replay of
## the event log GameState.advance() recorded.

## The most rows the feed keeps; the oldest go first.
const FEED_LIMIT := 60
## The room the clock's column takes at the left of the feed ("Q2 14'").
const FEED_STAMP_W := 44
## The playback speeds the speed buttons offer.
const SPEEDS := [1.0, 2.0, 4.0, 8.0]
## Routine play drives the animation but would drown the feed; the feed
## keeps what MatchNotes.FEED_KINDS names (goals, behinds, breaks, calls).
const QUIET_KINDS := ["kick", "handball", "sub", "ballup", "throwin", "mark", "tackle", "smother", "spoil", "pressure", "inside50",
		"rebound", "clanger", "free", "fifty", "last_disposal", "out_on_full"]
## A run of goals worth a line in the feed.
const RUN_LINE := 3
## MatchSim's minutes per quarter (it stamps Q2 from 31, Q3 from 61...).
const QUARTER_MINUTES := 30
## The sizes the score's figures are hung at, largest first: both sides take the first at
## which the longer score fits its half of the board (_fit_scores).
const SCORE_SIZES := [44, 40, 36, 32, 28, 24]
## A PC (director, 2026-11-12: "oval left, panels right"): the oval's share of
## the width against the column's, and the least the column is given.
const PC_OVAL_SHARE := 2.0
## The least width a PC's column beside the oval is given.
const PC_COLUMN_MIN_W := 300.0

## The match result being shown: score, events, timeline and the fixture's facts.
var _res := {}
## The oval (PitchView) that plays the events.
var _pitch: PitchView
## The screen's outer column: the scoreboard and the body.
var _root: VBoxContainer
## The home side's points, hung on plates.
var _score_home: Label
## The away side's points, hung on plates.
var _score_away: Label
## Both sides' plates (ScoreBug.Tally), home first.
var _tally: Array = []
## Both sides' goals and behinds beside the plates ("6.4"), home first.
var _score_lines: Array = []
## The scoreboard's panel: its width is what the two scores must share.
var _score_band: Control
## The clock between the scores.
var _clock: Label
## What the clock says while no football is being played: "Pre-match" until the
## first bounce, the break's name at each break, "Full time" at the end. Empty
## while a quarter is on, when the clock shows its minute ("Q3 12'").
var _clock_word := ""
## Each stoppage's words, longest first: the clock takes the first that fits its
## place between the two clubs' names.
const CLOCK_WORDS := {
	"pre": ["Pre-match"],
	"q1": ["Quarter time", "Qtr time"],
	"q2": ["Half time"],
	"q3": ["Three-quarter time", "3/4 time"],
	"full": ["Full time"],
}
## The clock word for the break before each quarter, by quarter number.
const CLOCK_BREAKS := {1: "pre", 2: "q1", 3: "q2", 4: "q3"}
## The play, speed and skip buttons, under the oval or beside it. Out of sight
## and out of reach while a sheet is up over them (_sync_under_sheet).
var _controls_box: Control
## The feed's rows.
var _feed: VBoxContainer
## The scroll that holds the feed.
var _feed_scroll: ScrollContainer
## The line a PC's feed shows before the first bounce.
var _feed_waiting: Label     # a PC, before the bounce: what the feed will hold
## The Pause/Play button.
var _play_btn: Button
## What the save knows of each man playing, for his stat card's milestones
## (GameState.stat_card_facts): {id: facts}.
var _card_facts := {}
## Player id -> the disposal count that next brings his card up (StatCard.next_touch_bar).
var _touch_bar := {}
## Player id -> true once his card has marked a best with the ball today.
var _touch_best := {}
## The speed buttons, in SPEEDS order.
var _speed_btns: Array = []
## True once full time has been reached.
var _finished := false
## The panel under or beside the oval: setup line, feed, live stats and controls.
var _side_panel: Control
## The box holding the oval and the side panel.
var _body: BoxContainer
## True for your own match, played a quarter at a time; false for a replay.
var _interactive := false
## Reviewing a match already played (Sim round, or Review last match): straight
## to full time, nothing played or applied again.
var _review := false
## How many of the result's events have been sent to the oval.
var _event_cursor := 0
## Your side's legs (id -> energy) when the stretch now playing was simulated:
## the tired marks read these until the oval catches up with the sim.
var _legs_seen := {}
## Your side in the match: 0 home, 1 away.
var _my_side := 0
## The screen's outer margin.
var _margin: MarginContainer
## True when the oval and the panel are stacked (a phone).
var _stacked := false
## A PC: the oval takes the left two-thirds, and the scoreboard, the feed, the
## numbers and the controls stand in one column to its right (_right).
var _pc := false
## A PC's column to the right of the oval.
var _right: VBoxContainer
## The scoreboard.
var _board: Control          # the scoreboard: across the top, or first in a PC's column
## A PC's numbers beside the oval (LiveStats): scoring shots and inside 50s as
## they happen, the rest as the stats sheet had them at the last break.
var _live_stats: VBoxContainer
## Inside 50s counted so far this match, home and away.
var _live_i50 := [0, 0]
## The break the live totals are from.
var _live_break := 0         # the break those totals are from: 0 none yet, 1-3, 4 or more the end
## Your calls as last started, read when the break opens again.
var _last_tactics := {}
## True while a skip runs the oval through events at once.
var _skipping := false
## Skip to the next break (director, 2026-11-06): beside Skip to full time in
## the first three quarters. Quarter breaks opened so far (set as each opens).
var _break_skip: Button
## Quarter breaks opened so far.
var _breaks_played := 0
## The breaks' names, used on the skip-to-the-break button, and their short forms where the row
## has no room for them (larger text, the last break).
const BREAK_NAMES := ["quarter time", "half time", "three-quarter time"]
const BREAK_SHORT := ["qtr time", "half time", "3/4 time"]
## Skip to full time: the main button once no break is left to skip to.
var _full_skip: Button
## The crowd's sound for this match.
var _crowd: CrowdSound = null    # FL-004: the crowd (presentation only)
## True once the full-time review has been built.
var _fulltime_shown := false
## FL-007: the milestone this match honours after the siren (GameState's banner
## milestone, read before full time counts the game), or {} for none.
var _farewell := {}
## The break or pre-bounce sheet, while it is up.
var _coach_overlay: Control
## A player list opened from the break, while it is up.
var _sheet_overlay: Control
## The layer under the scoreboard that every sheet, call and scene opens on.
var _over: Control   # T3.R42: every sheet, call and scene opens here, under the scoreboard
## True while a relayout is waiting for the next frame.
var _reflow_queued := false
## The goals the scoreboard shows, home and away.
var _shown_goals := [0, 0]
## The behinds the scoreboard shows, home and away.
var _shown_behinds := [0, 0]
## The quarter the clock shows.
var _shown_q := 1
## The match minute the clock shows.
var _shown_min := 0
## A match moment's card or scene, while it is up.
var _moment_overlay: Control
## True once the call scene has been drawn ahead of time this match.
var _warmed_call := false   # _warm_call_scene ran this match
## How many frames the call scene is drawn ahead of time before it goes.
const WARM_FRAMES := 3
## Broadcast vignettes sit over the live oval and never touch MatchSim. They
## are deliberately sparse: at most three ordinary close-ups per watched
## match, with the final-kick set shot allowed as a separate special beat.
var _broadcast_overlay: Control
## True while a close-up is queued to open.
var _broadcast_pending := false
## True while a close-up is on screen.
var _broadcast_busy := false
## True when full time arrived during a close-up and waits for it to end.
var _broadcast_finish_waiting := false
## The close-up categories shown so far this match.
var _broadcast_seen := {}
## How many ordinary close-ups have been shown.
var _broadcast_count := 0
## How many speccy close-ups have been shown (two at most).
var _broadcast_speccies := 0
## The event index of the last ordinary close-up.
var _broadcast_last_event := -1000
## The index of the next event the oval plays.
var _playback_event_index := 0
## The momentum as shown.
var _momentum := 0.0            # the engine's momentum as shown: -1 (away on top) .. 1 (home on top)
## The momentum meter on the scoreboard.
var _mom_meter: Control       # MomentumMeter: draws the engine's momentum
## Who has the momentum, in words.
var _mom_word: Label          # who has it, in words
## The first match's note on what momentum is.
var _mom_note: Label          # first match only: what it is
## The momentum button under the scoreboard.
var _mom_bar: Button          # the meter (its foot is the scoreboard's, the line aside)
## A phone's 3D picture (rules 2.105-2.107): the scoreboard panel gives way to a TV
## score bug on the picture, and momentum to a thin line along the picture's foot.
var _bug: ScoreBug
## The goal kicker's stat card on a phone's picture.
var _card: StatCard = null   # the goal kicker's stat card on the picture (row 207), while it is up
## The momentum line's tap area on a phone's picture.
var _mom_line: Button         # the line's tap (a tap still explains momentum)
## The momentum line's meter on a phone's picture.
var _mom_line_meter: Control  # MomentumMeter, a few pixels tall
## The first match's momentum note over a phone's picture.
var _bug_note: Label          # the first match's momentum line, over the picture
## The line's height in layout units and the strength it is drawn at (director,
## 2026-11-26: "make it thinner and less bright"). It was sized as a type size, which
## never goes under 13, so it stood 13 tall at full strength.
const MOM_LINE_H := 3.0
## How strongly the momentum line is drawn (its alpha).
const MOM_LINE_STRENGTH := 0.6
## The height of the momentum line's tap area.
const MOM_LINE_TAP := 24.0
## The scoreboard's padding at its sides and under the momentum meter.
const SCORE_BAND_PAD := 8
## The height of the clubs' names on the scoreboard, and the width kept for the clock between
## them and for who leads between the scores.
const BOARD_NAME_H := 32.0
const BOARD_MIDDLE_W := 84.0
## The break is the PC sheet, the open call beside the tiles: choices sit PC_CHOICE_H tall (a mouse, not a thumb).
var _pc_break := false
## Your ladder spot before this match.
var _pos_before := 0          # your ladder spot before this match
## Between the scores: the club in front ("Dockers", or "Scores level"), and by how much ("by 8").
var _lead: Label
var _lead_by: Label
## The line naming your calls for this quarter.
var _setup_line: RichTextLabel
## A report sheet, while it is up.
var _report_overlay: Control
## The full-time review's parts.
var _ft_box := {}               # the full-time review: overlay, body, footer
## The full-time review's tab row.
var _ft_tabs: HBoxContainer
## The full-time tab on show.
var _ft_tab := "summary"        # summary (home), stats or report
## Full time's motion (director, 2026-11-25; FullTimeMotion says what it does).
const FullTimeMotion := preload("res://scripts/ui/match/FullTimeMotion.gd")
## The tiles, cards, icons and two-sided lines the coach's calls are drawn with.
const CallParts := preload("res://scripts/ui/match/CallParts.gd")
## Full time's motion facts, held until the farewell ends.
var _ft_pending := {}           # full time's motion, waiting on the farewell to end
## The premiership ceremony, while it is up.
var _ceremony: PremiershipCeremony   # the Grand Final's, while it is up
var _norm: AwardBeat                 # the Norm Smith on the dais, before the cup
## A weak reference to a legend's farewell, while it is up.
var _farewell_ref: WeakRef     # a legend's farewell, while it is up (it frees itself)
## The side that kicked the last goal.
var _run_side := -1            # who kicked the last goal, and how many in a row
## How many goals in a row that side has kicked.
var _run_len := 0
## Whether each side's High Press line has been said.
var _press_said := [false, false]  # the High Press line, once a side
## The feed's memory of the structural calls' lines.
var _call_mem := MatchNotes.call_state()  # the structural calls' lines (MatchNotes.call_lines)
## Player names to clubs for coloured names, built once a match.
var _name_index := {}           # name -> club for NameInk, built once per match
## The feed's memory of the forward-50 duels.
var _duel_mem := {}             # the feed's memory of the forward-50 duels (MatchNotes.duel_feed_line)
## On the one-line break: redraws each call's answer after a pick.
var _break_refresh := Callable()   # the one-line break: say each call's answer again after a pick
## On the one-line break: the open call sheets, the top one last.
var _break_sheets: Array = []      # the one-line break: open sheets, the top one last ({overlay, close})


## Sets up the match: your pending match is played live, anything else is a
## replay or a review. Builds the screen, sets up the oval and the crowd, then
## skips, runs the banner, opens the coach box, opens the review or starts play.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_interactive = GameState.pending_sim != null and not GameState.pending_match.is_empty()
	if _interactive and GameState.side_from_match:
		# Back from Change the side: the match is made again from the new side.
		GameState.rebuild_pending_side()
	if _interactive:
		_res = GameState.pending_sim.result()
		_res["home"] = GameState.pending_match["home"]
		_res["away"] = GameState.pending_match["away"]
		_res["label"] = GameState.pending_match["label"]
		_res["venue"] = str(GameState.pending_match.get("venue", ""))
		_res["events"] = []
		_my_side = 0 if str(_res["home"]) == GameState.my_club else 1
		_pos_before = GameState.my_position()
		# A pre-season practice match is nobody's debut, farewell or first goal.
		_farewell = {} if _is_practice(GameState.pending_match) else _farewell_for(GameState.pending_match)
	else:
		_res = GameState.last_match
		_review = GameState.review_requested
		GameState.review_requested = false
		if not _res.is_empty() and GameState.my_club != "":
			_my_side = 0 if str(_res.get("home", "")) == GameState.my_club else 1
		_pos_before = GameState.last_pos_before
	if _res.is_empty():
		Router.replace("hub")
		return
	# Report a problem (Settings) quotes this match's last feed lines.
	ProblemReport.start_feed("%s, %s v %s" % [str(_res.get("label", "")),
			GameDB.club_name(str(_res["home"])), GameDB.club_name(str(_res["away"]))])
	# The ground the vignettes draw: the MCG has its own stands (FL-003); every other
	# venue keeps the plain ground. Set every match, as the static outlives the scene.
	# The same call sets the match's sky: day, twilight or night (VignetteKickoff).
	VignetteGround.use_match(_res)
	_crowd = CrowdSound.new()
	_crowd.name = "Crowd"
	add_child(_crowd)
	_build()
	_pitch.three_d = GameState.match_3d_on()
	_pitch.graphics = GameState.graphics_quality()
	_pitch.setup(_res)
	_sync_bug()
	_refresh_rings()
	# Whose first AFL goal the feed can say, if it comes today (MatchNotes).
	if _interactive and not _is_practice(_res):
		_duel_mem["first_goal"] = GameState.first_goal_candidates()
		_duel_mem["career_high"] = GameState.career_high_candidates()
		_card_facts = GameState.stat_card_facts()
	_pitch.event_played.connect(_on_event)
	_pitch.finished.connect(_on_finished)
	_pitch.ends_changed.connect(_on_ends_changed)
	_update_scoreboard({"q": 1, "min": 0, "score": [0, 0], "kind": "info"})
	_set_clock_word("pre")
	if _interactive and GameState.match_way_live == "skip":
		# Skip (the poster): straight to full time on the plan you took in,
		# as Skip to full time before the first bounce.
		GameState.match_way_live = "watch"
		_on_skip.call_deferred()
	elif _interactive and _banner_first():
		pass
	elif _interactive:
		_show_coach_box()
	elif _review:
		_on_finished()
	else:
		# Give the eye a beat to find the oval before the bounce.
		get_tree().create_timer(0.55).timeout.connect(func():
			if not _finished:
				_pitch.play()
				_sync_controls())


## The match whose banner has already run ("year|label|home|away"), so coming
## back from Change the side does not run it again.
static var _banner_played := ""


## Through the banner on the 3D ground before the first bounce (Oval3DBanner), once a match: on
## the 3D picture the run-through plays here, on the match's own ground, instead of the flat
## pre-match vignette (MatchKickoff). The calls open when it ends. False when it doesn't play.
func _banner_first() -> bool:
	if not _pitch.three_d or not GameState.vignettes_on():
		return false
	var m: Dictionary = GameState.pending_match
	var key := "%d|%s|%s|%s" % [GameState.season_year, str(m.get("label", "")), str(m.get("home", "")), str(m.get("away", ""))]
	if key == _banner_played:
		return false     # back from Change the side: it has run already
	var opp := str(m["away"]) if str(m["home"]) == GameState.my_club else str(m["home"])
	var text := PreMatchVignette.banner_text(GameState.my_club, opp, str(m.get("label", "")), GameState.banner_context(m))
	if not _pitch.run_banner(text, _my_side):
		return false
	_banner_played = key
	_set_clock_word("pre")
	_pitch.banner_burst.connect(func(): _crowd.run_out(_my_side), CONNECT_ONE_SHOT)
	_pitch.banner_done.connect(func():
		if _interactive and not _finished:
			_show_coach_box(), CONNECT_ONE_SHOT)
	return true


## Builds the screen: the margin, the outer column, the body, the scoreboard,
## and the layer for sheets under the scoreboard.
func _build() -> void:
	_margin = MarginContainer.new()
	_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(_margin, 10)
	add_child(_margin)

	_root = UiKit.vbox(UiKit.GAP)
	_margin.add_child(_root)

	_mount_body(UiKit.view_width(self) < 640.0)
	_root.add_child(_body)
	_board = _scoreboard()
	_place_board()
	# T3.R42 (P-26): on a phone the score and the clock never leave the screen.
	# Breaks, sheets, calls and scenes open in the space under the scoreboard.
	_over = Control.new()
	_over.name = "UnderScoreboard"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_over)
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.child_entered_tree.connect(func(_n: Node) -> void: _sync_under_sheet.call_deferred())
	_over.child_exiting_tree.connect(func(_n: Node) -> void: _sync_under_sheet.call_deferred())
	_pitch.item_rect_changed.connect(_fit_docked)


## The scoreboard's place: across the top, or the head of a PC's column.
func _place_board() -> void:
	if _board.get_parent() != null:
		_board.get_parent().remove_child(_board)
	var host: Node = _right if _pc and _right != null else _root
	host.add_child(_board)
	host.move_child(_board, 0)


## A PC: a break, a call, a scene, a replay or full time opens over the oval and
## no wider, so the score, the feed and the numbers beside it stay in view
## (director, 2026-11-12). A phone's take the room under the scoreboard, as ever.
func _dock(ov: Control) -> void:
	if ov == null or not is_instance_valid(ov):
		return
	ov.set_meta("docked", true)
	_shut_bench()
	_fit_docked()


## The bench's drawer shuts when anything opens over the oval (a break, a call, a
## scene, a replay, a sheet, full time): left open underneath, it took the first Back
## that the thing on top should have had.
func _shut_bench() -> void:
	if _pitch != null:
		_pitch.close_bench()


## Lets an overlay fill the whole screen instead of the oval's place.
func _undock(ov: Control) -> void:
	if ov == null or not is_instance_valid(ov) or not ov.has_meta("docked"):
		return
	ov.remove_meta("docked")
	ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## The oval's place on screen, in _over's own units; nothing until it is laid out.
func _dock_rect() -> Rect2:
	if not _pc or _pitch == null or _over == null:
		return Rect2()
	var r := _pitch.get_global_rect()
	if r.size.x < 40.0 or r.size.y < 40.0:
		return Rect2()
	return Rect2(r.position - _over.get_global_rect().position, r.size)


## Sizes every docked overlay to the oval's place, or the whole screen.
func _fit_docked() -> void:
	if _over == null:
		return
	var r := _dock_rect()
	for c in _over.get_children():
		var ov := c as Control
		if ov == null or not ov.has_meta("docked") or ov.is_queued_for_deletion():
			continue
		if r.size == Vector2.ZERO:
			ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		else:
			ov.set_anchors_preset(Control.PRESET_TOP_LEFT)
			ov.position = r.position
			ov.size = r.size


## The play, speed and skip buttons are not drawn and take no tap, click or key
## while a break, a call, a sheet or full time is up: they showed through the
## dimmed page under every sheet, as buttons that looked live and were not.
## On a phone they keep their place, so the oval and the feed do not move when a
## sheet closes. A PC's sheets cover only the oval, so the buttons step out of the
## column and the feed takes their room until the sheet closes (director,
## 2026-11-24: the hidden buttons left an empty strip under a squashed feed).
func _sync_under_sheet() -> void:
	if _controls_box == null or not is_instance_valid(_controls_box) or _over == null:
		return
	var covered := false
	for c in _over.get_children():
		if c is Control and (c as Control).visible and not c.is_queued_for_deletion() \
				and (c as Control).mouse_filter == Control.MOUSE_FILTER_STOP:
			covered = true
	if _pc:
		_controls_box.modulate.a = 1.0
		_controls_box.visible = not covered
	else:
		_controls_box.modulate.a = 0.0 if covered else 1.0
	for b in _controls_box.find_children("*", "BaseButton", true, false):
		(b as BaseButton).mouse_filter = Control.MOUSE_FILTER_IGNORE if covered else Control.MOUSE_FILTER_STOP
		(b as BaseButton).focus_mode = Control.FOCUS_NONE if covered else Control.FOCUS_ALL


## The overlays' top: the scoreboard's foot on a phone; a wide screen's break
## keeps the whole height (its band carries the score).
func _fit_over() -> void:
	if _over == null or _board == null or not is_instance_valid(_board):
		return
	var foot := _board.get_global_rect().end.y
	# The first match's momentum line keeps its room under the meter, but a scene
	# opening under the scoreboard never gives that room up: it starts where it
	# would without the line, over it, so every match frames its scenes the same.
	# Measured from the meter, which stays put while the line's wrap settles, so a
	# sheet opened in the first frames is never resized under itself.
	if _mom_note != null and _mom_note.visible and _mom_bar != null:
		foot = _mom_bar.get_global_rect().end.y
	if _bug_mode():
		# No scoreboard over the picture: the score is the bug on it (rule 2.107).
		foot = _pitch.get_global_rect().position.y
	# A phone on its side keeps the whole height; a PC's open over the oval (_dock).
	_over.offset_top = foot - get_global_rect().position.y if _stacked else 0.0
	_fit_docked()


## Lays out the oval and the side panel: stacked on a phone, side by side on a
## PC. Makes the oval once, then builds the panel's setup line, feed, live
## stats and controls.
func _mount_body(stack: bool) -> void:
	# Stack the feed under the oval on a narrow phone. Landscape keeps the
	# oval beside the feed, and the pitch itself is never rebuilt.
	_stacked = stack
	_pc = not stack and _wide_break()
	_right = null
	if stack:
		_body = UiKit.vbox(UiKit.GAP)
	else:
		_body = HBoxContainer.new()
		_body.add_theme_constant_override("separation", UiKit.Space.ROOM)
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL

	if _pitch == null:
		_pitch = PitchView.new()
		_pitch.speed = GameState.match_speed()
	# A phone follows the ball close up because its screen is small (and so does
	# any narrow, stacked window); a wide window shows the whole ground whatever
	# the platform (director, 2026-10-09; the web build on a PC, 2026-10-12).
	_orient_pitch(stack)
	_pitch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_pitch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# The feed is a handful of lines (scores, breaks, calls): on a phone the
	# oval gets the height.
	_pitch.size_flags_stretch_ratio = 2.2 if stack else (PC_OVAL_SHARE if _pc else 1.5)
	_body.add_child(_pitch)

	if _side_panel == null:
		_side_panel = UiKit.panel(UiKit.PANEL, UiKit.Space.ROOM)
		var sv := UiKit.vbox(UiKit.Space.CLOSE)
		_side_panel.add_child(sv)
		# Your match: the calls you have on, so the setup is never a guess.
		# Every call in full: a long name or several calls wrap, never trim.
		# The calls on right now: the coach reads them, so not in grey (row T3.R9).
		_setup_line = NameInk.rich(UiKit.SECONDARY, UiKit.TEXT)
		_setup_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_setup_line.name = "SetupLine"
		_setup_line.visible = false
		sv.add_child(_setup_line)
		_feed_waiting = UiKit.lbl("Play by play from the first bounce.", UiKit.BODY, UiKit.MUTED)
		_feed_waiting.name = "FeedWaiting"
		_feed_waiting.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sv.add_child(_feed_waiting)
		_feed = UiKit.vbox(UiKit.Space.CLOSE)
		_feed.name = "Feed"
		_feed.child_entered_tree.connect(func(_n: Node) -> void:
			if is_instance_valid(_feed_waiting):
				_feed_waiting.visible = false)
		_feed_scroll = UiKit.scroll(_feed)
		# Following the play, a line cut off at the top would leave a stray end of
		# a sentence ("time.") over the newest lines: see _hide_cut_rows.
		var bar := _feed_scroll.get_v_scroll_bar()
		bar.value_changed.connect(func(_v: float) -> void: _hide_cut_rows())
		bar.changed.connect(_hide_cut_rows)
		# Room for a two-line row whatever wraps above it (a two-line plan with
		# a tag left the feed one clipped line on a phone).
		_feed_scroll.custom_minimum_size.y = ceil(UiKit.px(UiKit.BODY) * 2.6)
		sv.add_child(_feed_scroll)
		_live_stats = UiKit.vbox(UiKit.Space.TIGHT)
		_live_stats.name = "LiveStats"
		sv.add_child(_live_stats)
		sv.add_child(_controls())
	_fit_side_panel()
	if _pc:
		# The column beside the oval: the scoreboard (_place_board), then the panel.
		_right = UiKit.vbox(UiKit.GAP)
		_right.name = "MatchColumn"
		_right.custom_minimum_size = Vector2(PC_COLUMN_MIN_W, 0)
		_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_right.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_right.size_flags_stretch_ratio = 1.0
		_right.add_child(_side_panel)
		_body.add_child(_right)
	else:
		_body.add_child(_side_panel)
	_feed_waiting.visible = _pc and _feed.get_child_count() == 0
	_paint_live_stats()


## A phone held upright shows the whole ground running top to bottom, goals at
## the top and the bottom, nothing cut off (director, 2026-10-14). A phone on its
## side, and any narrow window wider than it is tall, keeps the close-up that
## follows the ball; a wide window shows the whole ground left to right.
func _orient_pitch(stack: bool) -> void:
	if _pitch == null:
		return
	var tall := UiKit.view_height(self) > UiKit.view_width(self)
	_pitch.upright = stack and tall
	_pitch.camera_enabled = (stack or ScreenLayout.is_phone()) and not _pitch.upright


## Sizes the side panel for a stacked, PC or landscape layout.
func _fit_side_panel() -> void:
	if _side_panel == null:
		return
	if _stacked:
		var short := UiKit.view_height(self) < 520.0
		# Grown with the text size (Settings), so a larger size keeps the same
		# lines of the feed in view above the buttons.
		_side_panel.custom_minimum_size = Vector2(0, UiKit.px(120 if short else 168))
		_side_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_side_panel.size_flags_stretch_ratio = 1.0
	elif _pc:
		_side_panel.custom_minimum_size = Vector2.ZERO
		_side_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_side_panel.size_flags_stretch_ratio = 1.0
	else:
		_side_panel.custom_minimum_size = Vector2(220, 0)
		_side_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_side_panel.size_flags_stretch_ratio = 0.7
	_side_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL


## The painted board of the ground: each club's name on its own colour with its guernsey and the
## clock between them; under each name its points on hung plates, painted for the side in front,
## with its goals and behinds beside them, and who leads between; then the momentum meter. A phone
## on its side is short and wide, so there a club's name and its score share one row.
func _scoreboard() -> Control:
	var home := str(_res["home"])
	var away := str(_res["away"])
	var faces := ScoreBug.board_colours(home, away)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_PASS
	var sb := UiKit.style(UiKit.INK, 0, UiKit.RADIUS)
	sb.set_border_width_all(0)
	p.add_theme_stylebox_override("panel", sb)
	var v := UiKit.vbox(0)
	p.add_child(v)
	_tally = []
	_score_lines = []
	var left := _score_side(true)
	var right := _score_side(false)
	_clock = UiKit.figure(_clock_text(_shown_q, _shown_min), UiKit.SCORE)
	_clock.name = "Clock"
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_clock.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_clock.custom_minimum_size.x = BOARD_MIDDLE_W
	_lead = UiKit.line("", UiKit.SECONDARY, UiKit.TEXT, true)
	_lead.name = "LeadLine"
	_lead_by = UiKit.figure("", UiKit.HEADING)
	_lead_by.name = "LeadBy"
	for l: Label in [_lead, _lead_by]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if _board_narrow():
		var names := UiKit.hbox(0)
		names.add_child(ScoreBug.NameBoard.new().setup(home, true, faces[0], BOARD_NAME_H))
		names.add_child(_clock)
		names.add_child(ScoreBug.NameBoard.new().setup(away, false, faces[1], BOARD_NAME_H))
		v.add_child(names)
		var lead := UiKit.vbox(0)
		lead.alignment = BoxContainer.ALIGNMENT_CENTER
		lead.custom_minimum_size.x = BOARD_MIDDLE_W
		lead.add_child(_lead)
		lead.add_child(_lead_by)
		var scores := UiKit.hbox(0)
		scores.add_child(left)
		scores.add_child(lead)
		scores.add_child(right)
		v.add_child(_board_pad(scores, UiKit.Space.CLOSE))
	else:
		var row := UiKit.hbox(UiKit.Space.ROOM)
		var mid := UiKit.vbox(0)
		mid.alignment = BoxContainer.ALIGNMENT_CENTER
		mid.add_child(_clock)
		var lead := UiKit.hbox(UiKit.Space.CLOSE)
		lead.alignment = BoxContainer.ALIGNMENT_CENTER
		lead.add_child(_lead)
		lead.add_child(_lead_by)
		mid.add_child(lead)
		for c: Control in [left, right]:
			c.size_flags_horizontal = Control.SIZE_FILL
		row.add_child(ScoreBug.NameBoard.new().setup(home, true, faces[0], BOARD_NAME_H))
		row.add_child(left)
		row.add_child(mid)
		row.add_child(right)
		row.add_child(ScoreBug.NameBoard.new().setup(away, false, faces[1], BOARD_NAME_H))
		v.add_child(row)
	v.add_child(_momentum_bar())
	p.item_rect_changed.connect(_fit_over)
	p.item_rect_changed.connect(_fit_scores)
	_score_band = p
	_paint_scoreboard()
	return p


## `content` inside the board's side padding, `top` px under what is over it.
func _board_pad(content: Control, top := 0) -> MarginContainer:
	var m := MarginContainer.new()
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_theme_constant_override("margin_left", SCORE_BAND_PAD)
	m.add_theme_constant_override("margin_right", SCORE_BAND_PAD)
	m.add_theme_constant_override("margin_top", top)
	m.add_child(content)
	return m


## Who has the run of play: the engine's momentum (MatchSim.momentum), which
## goals swing, time fades and a goal the other way turns. The side it
## favours wins a little more of the ball at stoppages and loose balls.
## Director, 2026-10-07: always labelled, the club on top named in words and
## its colour growing from the centre toward it (one colour at a time, so
## like colours cannot confuse it); a tap explains it, and the first match
## you watch says so once, under it.
const MOMENTUM_EVEN := 0.12
## Row 78: a side well ahead can run away with it, so the sheet says what a runaway does.
const MOMENTUM_INFO_RUNAWAY := [
	"Momentum is the run of play. A goal swings it to the side that kicked it, a behind less. It fades, and halves at every break.",
	"The side on top wins a little more of the ball at centre bounces, stoppages and loose balls. Never a guarantee. A goal the other way turns it.",
	"A side more than four goals up with the run of play can run away with it. The further ahead, the more of the ball it wins. The run lasts longer and takes more goals to turn. A call to win the ball back still counts in full.",
]


## The line the first match you watch shows under the meter.
const MOMENTUM_NOTE := "Momentum swings with each goal and fades with time. The side on top wins a little more of the ball. %s it for more."


## The words that explain momentum.
static func momentum_info() -> Array:
	return MOMENTUM_INFO_RUNAWAY


## The scoreboard's short form (short club names, the smaller figures): a phone,
## and a PC's column beside the oval, which is about a phone wide.
func _board_narrow() -> bool:
	return _pc or UiKit.view_width(self) < 640.0


## The momentum button under the scores: the meter, then its title and who is on top, with
## the first match's note keeping its room while hidden.
func _momentum_bar() -> Control:
	var b := Button.new()
	b.name = "MomentumBar"
	b.flat = true
	# A thumb's target (44 px, the phone's floor); the meter and its words
	# keep their size, centred in it.
	b.custom_minimum_size = Vector2(0, 44)
	b.pressed.connect(_show_momentum_info)
	_mom_bar = b
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pad := _board_pad(v)
	pad.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.add_child(pad)
	_mom_meter = MomentumMeter.new()
	_mom_meter.call("setup", UiKit.score_colour(str(_res["home"])), UiKit.score_colour(str(_res["away"])))
	v.add_child(_mom_meter)
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label := UiKit.line("Momentum", UiKit.SECONDARY)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(label)
	_mom_word = UiKit.ellipsis("", UiKit.SECONDARY, UiKit.TEXT, true)
	_mom_word.name = "MomentumWord"
	_mom_word.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_mom_word.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_mom_word)
	v.add_child(h)
	var box := UiKit.vbox(0)
	box.add_child(b)
	_mom_note = UiKit.lbl("", UiKit.SECONDARY)
	_mom_note.name = "MomentumNote"
	_mom_note.visible = false
	# The first match you watch keeps the line's room from the first frame,
	# unseen until momentum first moves, so the ground never shifts under it.
	if _interactive and GameState.intro_due("momentum"):
		_mom_note.text = MOMENTUM_NOTE % ScreenLayout.tap_word()
		_mom_note.visible = true
		_mom_note.modulate.a = 0.0
	var note := _board_pad(_mom_note)
	note.add_theme_constant_override("margin_bottom", SCORE_BAND_PAD if _mom_note.visible else 0)
	box.add_child(note)
	_paint_momentum()
	return box


## A phone held upright with the 3D picture: the score bug and the momentum line.
func _bug_mode() -> bool:
	return _stacked and not _pc and _pitch != null and _pitch.three_d


## The score bug and the momentum line on the picture, or the scoreboard panel
## above it: one or the other, never both.
func _sync_bug() -> void:
	var on := _bug_mode()
	if _board != null and is_instance_valid(_board):
		_board.visible = not on
	if not on:
		for n: Node in [_bug, _mom_line, _bug_note]:
			if n != null and is_instance_valid(n):
				n.queue_free()
		_bug = null
		_mom_line = null
		_mom_line_meter = null
		_bug_note = null
		_fit_over.call_deferred()
		return
	if _bug == null or not is_instance_valid(_bug):
		_bug = ScoreBug.new().setup(str(_res["home"]), str(_res["away"]))
		_mom_line = Button.new()
		_mom_line.name = "MomentumLine"
		_mom_line.flat = true
		_mom_line.focus_mode = Control.FOCUS_NONE
		_mom_line.pressed.connect(_show_momentum_info)
		var shade := ColorRect.new()
		shade.name = "Shade"
		shade.color = Color(0, 0, 0, 0.55)
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mom_line.add_child(shade)
		_mom_line_meter = MomentumMeter.new()
		_mom_line_meter.name = "MomentumMeter"
		_mom_line_meter.call("setup", UiKit.score_colour(str(_res["home"])), UiKit.score_colour(str(_res["away"])))
		_mom_line_meter.custom_minimum_size = Vector2.ZERO
		_mom_line_meter.modulate.a = MOM_LINE_STRENGTH
		_mom_line.add_child(_mom_line_meter)
		_bug_note = UiKit.lbl("", UiKit.SMALL, Color.WHITE)
		_bug_note.name = "MomentumNoteOnPicture"
		_bug_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_bug_note.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ClubDuel.on_colour(_bug_note)
		_bug_note.visible = false
		# Under the bench's drawer, so its tab keeps every tap it had.
		var at := _pitch.bench_drawer().get_index() if _pitch.bench_drawer() != null else _pitch.get_child_count()
		for n: Control in [_mom_line, _bug, _bug_note]:
			_pitch.add_child(n)
			_pitch.move_child(n, at)
		if not _pitch.resized.is_connected(_place_bug):
			_pitch.resized.connect(_place_bug)
	_place_bug()
	_paint_clock()
	_paint_momentum()
	_fit_over.call_deferred()


## The bug in the middle of the picture's foot, just above the momentum line,
## which runs the picture's whole width along its bottom edge.
func _place_bug() -> void:
	if _bug == null or not is_instance_valid(_bug) or _pitch == null:
		return
	var s := _pitch.size
	var line_h := MOM_LINE_H
	var tap := float(UiKit.px(MOM_LINE_TAP))
	_mom_line.position = Vector2(0, s.y - tap)
	_mom_line.size = Vector2(s.x, tap)
	var shade := _mom_line.get_node("Shade") as Control
	shade.position = Vector2(0, tap - line_h)
	shade.size = Vector2(s.x, line_h)
	_mom_line_meter.position = Vector2(0, tap - line_h)
	_mom_line_meter.size = Vector2(s.x, line_h)
	var b := _bug.get_combined_minimum_size()
	_bug.size = b
	# Beside the Bench tab's pill, centred on it, as on the board he chose (rule 2.107).
	var pill := BenchDrawer.pill_in(s)
	_bug.position = Vector2(pill.end.x + 6.0, round(pill.get_center().y - b.y / 2.0))
	_bug_note.size = Vector2(s.x - 16.0, 0)
	_bug_note.position = Vector2(8.0, _bug.position.y - _bug_note.get_combined_minimum_size().y - 6.0)
	_place_card()


## The goal kicker's stat card on the picture's foot (row 207, rules 2.94-2.95), as a TV
## broadcast names the man who kicked it: over the bug and Bench row, left-aligned with
## them. A new goal replaces a card still up. Only on the 3D picture, with its bug. It comes
## up once the goal's replay is over (PitchView.after_goal_replay), never over the replay.
func _show_stat_card(ev: Dictionary) -> void:
	if _skipping or _bug == null or not is_instance_valid(_bug) or not (ev.get("card") is Dictionary):
		return
	if str(ev.get("name", "")) == "" or str(ev.get("club", "")) == "":
		return
	if _card != null and is_instance_valid(_card):
		_card.queue_free()
	_card = StatCard.new().setup(str(ev["name"]), str(ev["club"]), ev["card"], str(ev.get("why", "")))
	_pitch.add_child(_card)
	_pitch.move_child(_card, _bug.get_index())
	_place_card()
	_card.run(_pitch.speed)


## The card this event has earned, as _show_stat_card takes it, or {} (director,
## 2026-12-08: "Big games only"). A goal: the kicker's third, fifth and every one
## after, or a milestone (StatCard.goal_milestone). Disposals: the event that takes a
## man to his 25th, 35th and every fifth after, or past his best in a game. At a goal
## the kicker's card comes before another man's.
func _card_due(ev: Dictionary) -> Dictionary:
	var out := {}
	for t in ev.get("touch", []):
		var id := str((t as Dictionary).get("player_id", ""))
		var n := int((t as Dictionary).get("n", 0))
		var due := false
		var best := false
		var bar := int(_touch_bar.get(id, StatCard.next_touch_bar(0)))
		while n >= bar:
			due = true
			bar = StatCard.next_touch_bar(bar)
		_touch_bar[id] = bar
		var facts: Dictionary = _card_facts.get(id, {})
		if facts.has("best_disposals") and not _touch_best.has(id) and n > int(facts["best_disposals"]) \
				and n >= int(CareerHighs.FLOORS["disposals"]):
			_touch_best[id] = true
			due = true
			best = true
		if due and (out.is_empty() or id == str(ev.get("player_id", ""))):
			out = (t as Dictionary).duplicate()
			out["why"] = StatCard.why_touch(n, best)
	if str(ev.get("kind", "")) == "goal" and ev.get("card") is Dictionary:
		var g := int((ev["card"] as Dictionary).get("goals", 0))
		var mine := str(ev.get("player_id", ""))
		var facts: Dictionary = _card_facts.get(mine, {})
		var at_goal := StatCard.goals_due(g) or StatCard.goal_milestone(g, facts)
		if at_goal or str(out.get("player_id", "")) == mine:
			var kicked := ev.duplicate()
			kicked["why"] = StatCard.why_goal(g, facts) if at_goal else str(out.get("why", ""))
			return kicked
	return out


## Places the goal kicker's stat card above the score bug or note, scaled to fit.
func _place_card() -> void:
	if _card == null or not is_instance_valid(_card) or _bug == null or not is_instance_valid(_bug):
		return
	var edge := float(BenchDrawer.EDGE)
	var room := _pitch.size.x - 2.0 * edge
	var c := _card.get_combined_minimum_size()
	_card.size = c
	# Narrow phones: the card shrinks whole rather than cutting a number off.
	var k := minf(1.0, room / maxf(1.0, c.x))
	_card.scale = Vector2(k, k)
	var top := _bug.position.y
	if _bug_note != null and is_instance_valid(_bug_note) and _bug_note.visible:
		top = _bug_note.position.y
	_card.position = Vector2(edge, round(top - 8.0 - c.y * k))


## Paints the meters and says Even or which club is on top; the first match's
## note shows once momentum moves.
func _paint_momentum() -> void:
	if _mom_line_meter != null and is_instance_valid(_mom_line_meter):
		_mom_line_meter.call("show_value", _momentum)
	if _mom_meter == null or not is_instance_valid(_mom_meter):
		return
	_mom_meter.call("show_value", _momentum)
	if absf(_momentum) < MOMENTUM_EVEN:
		_mom_word.text = "Even"
	else:
		var code := str(_res["home"] if _momentum > 0.0 else _res["away"])
		_mom_word.text = "%s on top" % GameDB.club_short(code)
	# The first match you watch: once it first moves, one line says what it is.
	# Its room is kept from the first frame (_momentum_bar); here it only shows.
	if _mom_note.visible and _mom_note.modulate.a < 1.0 and absf(_momentum) >= MOMENTUM_EVEN:
		GameState.set_setting("seen_momentum_intro", true)
		_mom_note.modulate.a = 1.0
	if _bug_note != null and is_instance_valid(_bug_note):
		_bug_note.text = _mom_note.text
		_bug_note.visible = _mom_note.visible
		_bug_note.modulate.a = _mom_note.modulate.a


## Opens a sheet explaining momentum, with a Got it button.
func _show_momentum_info() -> void:
	_close_sheet()
	var box := UiKit.modal_box(_over, 520.0, 0.0, _wash())
	var overlay: Control = box["overlay"]
	overlay.name = "MomentumInfo"
	_dock(overlay)
	_sheet_overlay = overlay
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.heading("Momentum", UiKit.TITLE))
	for line in momentum_info():
		var l := UiKit.lbl(line, UiKit.BODY, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l)
	var ok := UiKit.btn("Got it", UiKit.NAME, true)
	ok.name = "MomentumInfoOk"
	ok.custom_minimum_size = Vector2(0, 44)
	ok.pressed.connect(_close_sheet)
	box["footer"].add_child(ok)


## A dark track with a line at its middle; the club on top's colour grows from there toward its
## end, as far as the engine's momentum (-1 away .. 1 home).
class MomentumMeter extends Control:
	## The home club's colour.
	var _home := Color.WHITE
	## The away club's colour.
	var _away := Color.WHITE
	## The value shown, from -1 (away) to 1 (home).
	var _v := 0.0

	## Sets both colours and a fixed height; the meter ignores taps.
	func setup(home: Color, away: Color) -> void:
		_home = home
		_away = away
		custom_minimum_size = Vector2(0, 10)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Shows a new value and redraws.
	func show_value(v: float) -> void:
		_v = v
		queue_redraw()

	## Draws the centre line and the leader's colour growing out from the middle.
	func _draw() -> void:
		var w := size.x
		var mid := w / 2.0
		# The line along a 3D picture's foot is a few px tall: a hairline there, a track on the board.
		if size.y < 6.0:
			draw_rect(Rect2(0, size.y / 2.0 - 1.0, w, 2.0), UiKit.LINE)
		else:
			draw_rect(Rect2(Vector2.ZERO, size), UiKit.PANEL_ALT)
		var reach := mid * clampf(absf(_v), 0.0, 1.0)
		if reach >= 1.0:
			if _v > 0.0:
				draw_rect(Rect2(mid - reach, 0, reach, size.y), _home)
			else:
				draw_rect(Rect2(mid, 0, reach, size.y), _away)
		var over := 0.0 if size.y < 6.0 else 2.0
		draw_rect(Rect2(mid - 1.0, -over, 2.0, size.y + 2.0 * over), UiKit.TEXT)


## A PC's numbers beside the oval. Inside 50s are counted as each is played, so
## they are right to the second (scoring shots left out: the scoreboard already
## says them, director 2026-11-24 "not a useful stat"). The rest
## (disposals, marks, tackles, clearances) are the stats sheet's own totals at
## the last break, and say which break: the feed of play cannot count them.
const LIVE_STATS := [["disposals", "Disposals"], ["marks", "Marks"], ["tackles", "Tackles"], ["clearances", "Clearances"]]
## The heading for the live totals at each break.
const LIVE_BREAKS := {1: "At quarter time", 2: "At half time", 3: "At three-quarter time"}


## Counts inside 50s, notes the break, and repaints the live stats on a score
## unless skipping.
func _track_live_stats(ev: Dictionary) -> void:
	var kind := str(ev.get("kind", ""))
	if kind == "inside50":
		var side := int(ev.get("side", -1))
		if side == 0 or side == 1:
			_live_i50[side] = int(_live_i50[side]) + 1
	elif kind == "quarter":
		_live_break = maxi(_live_break, int(ev.get("q", 0)))
	elif kind != "goal" and kind != "behind":
		return
	if not _skipping:
		_paint_live_stats()


## Both sides' totals as the stats sheet has them at break n (at the end: the match's), or [].
func _team_at_break(n: int) -> Array:
	if _finished:
		return _res.get("team", [])
	var quarters: Array = _res.get("quarter_teams", [])
	if n >= 1 and quarters.size() >= n:
		return (quarters[n - 1] as Dictionary).get("team", [])
	return []


## On a PC, paints the live numbers: the clubs, inside 50s, then the last
## break's totals.
func _paint_live_stats() -> void:
	if _live_stats == null or not is_instance_valid(_live_stats):
		return
	# A PC's column has the room; a phone keeps the oval and the feed.
	_live_stats.visible = _pc
	if not _pc:
		return
	UiKit.clear(_live_stats)
	var team := _team_at_break(_live_break)
	# At the end the sheet's own count of inside 50s stands (a match skipped to
	# its end played none of them here).
	if team.size() == 2 and _finished:
		_live_i50 = [int(round(float((team[0] as Dictionary).get("inside50", 0.0)))),
				int(round(float((team[1] as Dictionary).get("inside50", 0.0))))]
	var inks := UiKit.club_ink_pair(str(_res["home"]), str(_res["away"]))
	var duel := func(key: String, label: String, a: int, b: int) -> Control:
		return MatchStatsView.duel("LiveRow_" + key, label, str(a), str(b), a, b, inks)
	var head := UiKit.hbox(UiKit.Space.TIGHT)
	head.name = "LiveStatsHead"
	for side in [0, 1]:
		var club := UiKit.ellipsis(GameDB.club_short(str(_res["home"] if side == 0 else _res["away"])),
				UiKit.SMALL, UiKit.club_name_colour(inks[side]), true)
		club.name = "LiveClub_%d" % side
		club.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		club.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if side == 0 else HORIZONTAL_ALIGNMENT_RIGHT
		head.add_child(club)
	_live_stats.add_child(UiKit.rule())
	_live_stats.add_child(head)
	_live_stats.add_child(duel.call("inside50", "Inside 50s", int(_live_i50[0]), int(_live_i50[1])))
	if team.size() != 2:
		return
	var when := UiKit.line(str(LIVE_BREAKS.get(_live_break, "At full time" if _finished else "After four quarters")),
			UiKit.SMALL, UiKit.MUTED)
	when.name = "LiveStatsWhen"
	when.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_live_stats.add_child(when)
	for row in LIVE_STATS:
		_live_stats.add_child(duel.call(str(row[0]), str(row[1]),
				int(round(float((team[0] as Dictionary).get(str(row[0]), 0.0)))),
				int(round(float((team[1] as Dictionary).get(str(row[0]), 0.0))))))


## Every event carries the engine's momentum as it stood ("mom"): the meter
## shows exactly that, nothing of its own.
func _track_momentum(ev: Dictionary) -> void:
	if not ev.has("mom"):
		return
	_momentum = clampf(float(ev["mom"]), -1.0, 1.0)
	if not _skipping:
		_paint_momentum()


## One club's score: its points on hung plates at the outer side, its goals and behinds beside
## them toward the middle.
func _score_side(home: bool) -> Control:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.alignment = BoxContainer.ALIGNMENT_BEGIN if home else BoxContainer.ALIGNMENT_END
	var plates := ScoreBug.Tally.new().setup(SCORE_SIZES[0])
	var line := UiKit.figure("0.0", UiKit.NUMBER)
	line.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(plates if home else line)
	h.add_child(line if home else plates)
	_tally.append(plates)
	_score_lines.append(line)
	if home:
		_score_home = plates.label
	else:
		_score_away = plates.label
	return h


## A final names its venue (the Grand Final is always at the MCG); any
## other match is at the home club's ground.
func _venue() -> String:
	return VignetteGround.ground_of(_res)


## Builds the controls: Pause/Play and the speed on one row; under them the ways on: to the break,
## which is the one main button while there is a break to come (your match only), Skip to full
## time, and Back to hub (replays only).
func _controls() -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "MatchControls"
	_controls_box = v

	var row := UiKit.hbox(UiKit.GAP)
	v.add_child(row)
	_play_btn = UiKit.btn("Pause", UiKit.BODY)
	_play_btn.custom_minimum_size = Vector2(UiKit.px(88), 44)
	_play_btn.clip_text = true
	_play_btn.pressed.connect(_on_toggle)
	row.add_child(_play_btn)

	var speeds := []
	for s in SPEEDS:
		speeds.append([str(int(s)), "%dx" % int(s)])
	var speed := UiKit.segmented("Speed", speeds, str(int(_pitch.speed)), func(key): _on_speed(float(key)))
	speed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b in speed.get_children():
		(b as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_speed_btns.append(b)
	row.add_child(speed)

	var row2 := UiKit.hbox(UiKit.GAP)
	v.add_child(row2)
	_full_skip = UiKit.btn("Skip to full time", UiKit.BODY)
	_full_skip.custom_minimum_size = Vector2(0, 44)
	_full_skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_full_skip.pressed.connect(_on_skip)

	# Your own match cannot be left half way (Back says so); a replay can.
	if not _interactive:
		var leave := UiKit.btn("Back to hub", UiKit.BODY)
		leave.custom_minimum_size = Vector2(0, 44)
		leave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		leave.pressed.connect(func(): Router.back())
		row2.add_child(leave)
	row2.add_child(_full_skip)

	# The rest of this quarter at once, then the break and its calls as ever.
	# Only in a match you coach, and not in the last quarter (it would be
	# Skip to full time).
	if _interactive:
		_break_skip = UiKit.btn("Skip to quarter time", UiKit.BODY, true)
		_break_skip.name = "SkipToBreak"
		_break_skip.custom_minimum_size = Vector2(0, 44)
		_break_skip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_break_skip.size_flags_stretch_ratio = 1.4
		_break_skip.clip_text = true
		_break_skip.pressed.connect(_on_skip_to_break)
		row2.add_child(_break_skip)
		row2.resized.connect(_fit_break_skip)

	_sync_controls()
	return v


## The break button says the break in full ("Skip to three-quarter time") where the row has the
## room beside Skip to full time, else in the clock's short form ("Skip to 3/4 time").
func _fit_break_skip() -> void:
	if _break_skip == null or not is_instance_valid(_break_skip) or _break_skip.disabled:
		return
	var at := _breaks_played + 1
	if at >= 4:
		return
	var fs := _break_skip.get_theme_font_size("font_size")
	var sty := _break_skip.get_theme_stylebox("normal")
	var need := UiKit.BOLD.get_string_size("Skip to " + str(BREAK_NAMES[at - 1]), HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x \
			+ sty.get_margin(SIDE_LEFT) + sty.get_margin(SIDE_RIGHT) + 4.0
	var row := _break_skip.get_parent() as Control
	var fits := need + UiKit.GAP + _full_skip.get_combined_minimum_size().x <= row.size.x or row.size.x < 1.0
	_break_skip.custom_minimum_size.x = ceilf(need) if fits else 0.0
	_break_skip.text = "Skip to " + str(BREAK_NAMES[at - 1] if fits else BREAK_SHORT[at - 1])


## Updates the play button's text, the chosen speed, and the way on: to the next break, or to full
## time once there is none to come.
func _sync_controls() -> void:
	if _play_btn == null:
		return
	_play_btn.text = "Play" if not _pitch.playing else "Pause"
	for i in range(SPEEDS.size()):
		UiKit.paint_tab(_speed_btns[i], is_equal_approx(_pitch.speed, SPEEDS[i]))
	var last := _break_skip == null or _breaks_played >= 3 or _finished
	if _break_skip != null:
		_break_skip.visible = not last
		_fit_break_skip()
	if last != bool(_full_skip.get_meta("main", false)):
		_full_skip.set_meta("main", last)
		UiKit.style_button(_full_skip, UiKit.BODY, last)


## Pauses or plays the oval.
func _on_toggle() -> void:
	_pitch.toggle()
	_sync_controls()


## Sets the oval's playback speed.
func _on_speed(s: float) -> void:
	_pitch.set_speed(s)
	_sync_controls()


## Skips to full time: closes the coach and moment boxes, simulates the rest of
## your match, and runs the oval to the end.
func _on_skip() -> void:
	_skipping = true
	_close_coach()
	_close_moment()
	if _interactive and GameState.pending_sim != null:
		_simulate_remaining()
	if _pitch != null:
		_pitch.skip_to_end()


## Skip to the break: this quarter is rolled to its end exactly as watching it
## would roll it (MatchSim.run_quarter; a call still to come takes its default,
## as Skip to full time does), every event reaches the feed and the
## scoreboard without the animation, and the break comes up with every call.
func _on_skip_to_break() -> void:
	var sim: MatchSim = GameState.pending_sim
	if not _interactive or sim == null or _pitch == null or _skipping or _finished or _breaks_played >= 3:
		return
	if _coach_overlay != null and is_instance_valid(_coach_overlay):
		return
	_close_moment()
	# A close-up queued for this frame is dropped with the play it would show.
	_broadcast_pending = false
	# The rest of the quarter takes a moment on a phone: the button says so
	# and the oval holds still while it is played.
	_pitch.pause()
	_skipping = true
	_break_skip.disabled = true
	_break_skip.text = "Playing on..."
	await get_tree().process_frame
	await get_tree().process_frame
	# Skip to full time in those two frames has already ended the match.
	if not is_inside_tree() or GameState.pending_sim != sim or _finished:
		return
	if sim.quarter_in_progress():
		_res = sim.run_quarter()
		_stamp_match_meta()
		_append_new_events()
	# No crowd or close-ups on the way.
	_pitch.release_all()
	_skipping = false
	_break_skip.disabled = false
	_refresh_rings()
	_paint_momentum()
	_paint_live_stats()
	_on_finished()


## Closes a match moment's card or scene, fading it out over play when it can.
func _close_moment() -> void:
	if _moment_overlay != null and is_instance_valid(_moment_overlay):
		if _moment_overlay.has_meta("scene") and not _skipping and UiKit.motion_on():
			# Cut back to the match: the scene fades out over play resuming.
			var leaving := _moment_overlay
			leaving.name = "MomentLeaving"
			leaving.mouse_filter = Control.MOUSE_FILTER_IGNORE
			for c in leaving.find_children("*", "Control", true, false):
				(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tw := leaving.create_tween()
			tw.tween_property(leaving, "modulate:a", 0.0, 0.3)
			tw.tween_callback(leaving.queue_free)
		else:
			# Without the fade it goes at once, and is no longer the call on screen.
			_moment_overlay.name = "MomentLeaving"
			_moment_overlay.queue_free()
	_moment_overlay = null


## The first coach's call of a match froze the oval for seconds (TODO row T2.42,
## traced by tools/visual/trace_stall_live.gd): its first frame paints this ground's
## crowd for the home and away colours (the preview paints yours first, a different
## picture), and compiles and uploads the figures' shader and sheets. Here that work is
## done while the opening break waits on the coach: the real call scene draws behind
## the break, clipped to one pixel, for a few frames, then goes. It reads the match
## and changes nothing in it.
func _warm_call_scene() -> void:
	if not GameState.vignettes_on() or _warmed_call:
		return
	_warmed_call = true
	var holder := Control.new()
	holder.name = "CallSceneWarm"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.clip_contents = true
	holder.size = Vector2.ONE
	_over.add_child(holder)
	_over.move_child(holder, 0)
	var vignette := StoppageVignette.new()
	vignette.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(vignette)
	# The size the first real call draws at: the oval's place on a PC (where calls are
	# docked), the whole screen on a phone.
	vignette.size = warm_size()
	vignette.setup(GameState.pending_sim, _my_side, "")
	for i in range(WARM_FRAMES):
		await get_tree().process_frame
	if is_instance_valid(holder):
		holder.queue_free()


## The size the warm-up scene draws at: the docked scene's on a PC; on a phone the
## overlay layer's, which is the screen under the score header.
func warm_size() -> Vector2:
	var r := _dock_rect()
	if r.size != Vector2.ZERO:
		return r.size
	return _over.size if _over != null and _over.size.x > 1.0 and _over.size.y > 1.0 else get_viewport_rect().size


## Closes the break, its sheets and its call sheets.
func _close_coach() -> void:
	_close_sheet()
	_close_break_sheets()
	_break_refresh = Callable()
	if _coach_overlay != null and is_instance_valid(_coach_overlay):
		# The closing break stays in the tree until the frame ends; a quarter that
		# ends in the same frame (its play skipped through) opens the next break beside it, which would
		# then be named CoachBox2. The closing one gives the name up first.
		_coach_overlay.name = "CoachBoxClosing"
		_coach_overlay.queue_free()
		_coach_overlay = null


## Finish every quarter that has not been rolled yet, using the last plan the
## coach set. Skip used to drain only the events already on the pitch, which
## stopped at the quarter break.
func _simulate_remaining() -> void:
	var sim: MatchSim = GameState.pending_sim
	if sim == null or sim.current_quarter > 4:
		return
	# A quarter paused on a moment finishes first; the moment takes the
	# default call.
	if sim.quarter_in_progress():
		_res = sim.run_quarter()
		_stamp_match_meta()
	var t := _last_tactics
	if t.is_empty():
		# Skipped before the first bounce: the plan you took in still plays.
		t = {"gameplan": _current_plan(sim), "tag_id": "", "pep": "steady"}
	while sim.current_quarter <= 4:
		_apply_quarter_tactics(t)
		_res = sim.run_quarter()
		_stamp_match_meta()
	if sim.needs_extra_time():
		_res = sim.run_extra_time()
		_stamp_match_meta()
	_append_new_events()


# ---------------------------------------------------------------------------
# Quarter-by-quarter coaching
# ---------------------------------------------------------------------------
## The five game plans, as key and label.
const GAMEPLANS := [
	["balanced", "Balanced"], ["attacking", "Attack Corridor"],
	["defensive", "High Press"], ["contest", "Win Contest"],
	["controlled", "Controlled Tempo"],
]
## The plans at a break: the five.
func _gameplans() -> Array:
	return GAMEPLANS.duplicate()


## A PC break's choice buttons: a mouse, not a thumb (phones keep 44).
const PC_CHOICE_H := 36.0
## How wide and how tall a PC's break grows: past this its lines are too long to read
## across and its two halves too far apart to compare.
const BREAK_MAX := Vector2(1240, 780)
## A PC window narrower than this has no room for a break beside the feed: the break takes
## the whole window, the score in its band.
const WHOLE_BREAK_W := 1100.0
## A window at least this tall shows the quarter's figures as bars over its facts.
const TALL_BREAK_H := 640.0
## What a break is headed, by the quarter it comes before.
const BREAK_TITLES := {1: "Before the first ball-up", 2: "Quarter time", 3: "Half time", 4: "Three-quarter time"}
## The quarter just played, by the quarter the break comes before.
const QUARTER_NAMES := {2: "First quarter", 3: "Second quarter", 4: "Third quarter"}

## The four pep talks.
const PEP_TALKS := [
	["steady", "Stay composed"], ["fire_up", "Fire them up"], ["calm", "Settle the playing group"],
	["heat", "Bring the heat"],
]


## The forecast before the first bounce: "Forecast: wet · 31% chance it turns
## at a break". The odds are left off for a roofed ground, where it can't turn.
func _forecast_line(sim: MatchSim) -> String:
	var odds := Weather.turn_odds_line(sim.weather_odds)
	var day := "Forecast: %s" % Weather.label(sim.weather).to_lower()
	return day if odds == "" else "%s  ·  %s" % [day, odds]


## The break: what happened, then your calls for the next quarter. It
## surfaces the problem - their midfield on top, a forward hurting you - and
## leaves the answer to you. No advice, no expected points.
func _show_coach_box() -> void:
	if _coach_overlay != null and is_instance_valid(_coach_overlay):
		return
	_pitch.pause()
	var sim: MatchSim = GameState.pending_sim
	var q := sim.current_quarter
	# The skip button names the next break from here. Counted when the break
	# opens, not at the siren: in the moment between the two, a tap still
	# lands on the break that has just sounded, and the button says so.
	_breaks_played = q - 1
	_set_clock_word(str(CLOCK_BREAKS.get(q, "")))
	_sync_controls()
	# The sheet keeps the room it has whatever the quarter threw up, its actions at the foot.
	var wide := _wide_break()
	_pc_break = wide
	var box := UiKit.modal_box(_over, BREAK_MAX.x if wide else 640.0, BREAK_MAX.y if wide else 0.0, _wash(), false, true)
	var overlay: Control = box["overlay"]
	overlay.name = "CoachBox"
	_coach_overlay = overlay
	if wide:
		_slim_sheet(box)
	# Before the bounce there is nothing beside the oval to follow yet, so a PC's sheet takes
	# the whole window; at a break it stands over the oval, the score, the feed and the numbers in view.
	if (q > 1 or not wide) and _board_in_view(wide):
		_dock(overlay)
	else:
		_shut_bench()
	if q == 1:
		_warm_call_scene()
	var v: VBoxContainer = box["body"]
	v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Every call is built into a store, out of sight, and laid out by _mount_one_line as a tile
	# that shows its pick and opens on a tap (director, 2026-10-14 and 2026-11-12: "one screen,
	# tap to change").
	# How many from the game so far each player call shows before "Other
	# player...": two on a wide screen, so every call fits without scrolling.
	var quick := 2 if wide else 0
	var store := UiKit.vbox(UiKit.Space.CLOSE)
	store.name = "CallStore"
	store.visible = false
	if q > 1:
		# The full numbers, both clubs, at every break (director's PC
		# playtest, 2026-10-07): a tap, never a compulsory report.
		var stats := UiKit.text_action("Match stats", UiKit.BODY)
		stats.name = "BreakStats"
		stats.pressed.connect(_show_break_stats)
		store.add_child(stats)
		# The weather turns at this break (row 160): said first, in bold, as
		# it changes how the rest is played.
		var wt := sim.weather_turn_now()
		if not wt.is_empty():
			var news := UiKit.lbl(Weather.turn_news(int(wt["after"]), str(wt["to"]), str(wt.get("from", ""))), UiKit.BODY, UiKit.TEXT, true)
			news.name = "BreakWeatherTurn"
			store.add_child(news)
		store.add_child(_quarter_view(q - 1))
		var did := MatchNotes.calls_lines(_res, _my_side, q - 1) \
				+ MatchNotes.talk_lines(_res, _my_side, q - 1) \
				+ MatchNotes.tag_drop_lines(_res, _my_side, q - 1) \
				+ MatchNotes.lasting_moment_lines(_res, q - 1)
		if not did.is_empty():
			var dnote := UiKit.lbl(MatchNotes.CALLS_DID_NOTE, UiKit.SECONDARY, UiKit.MUTED)
			dnote.name = "CallsDidNote"
			store.add_child(dnote)
			var dv := UiKit.vbox(UiKit.GAP)
			dv.name = "CallsDid"
			for t in did:
				dv.add_child(UiParts.point(_say(str(t), UiKit.BODY, UiKit.TEXT)))
			store.add_child(dv)

	# Your calls, as taps: nothing here is a settings form. Short lists sit
	# in plain view; a player list shows the few in the game so far and
	# keeps everyone else one tap away.
	# The plan in force is the engine's: your club plan before the first
	# bounce (GameState.prepare_interactive_match), your last call after.
	var calls := {
		"gameplan": _current_plan(sim),
		"tag_id": str((sim.tactics[_my_side] as Dictionary).get("tag_id", _last_tactics.get("tag_id", ""))),
		"tagger_id": str((sim.tactics[_my_side] as Dictionary).get("tagger_id", _last_tactics.get("tagger_id", ""))),
		"interceptor_id": str(sim.interceptor[_my_side]),
		"minder_id": str((sim.tactics[_my_side] as Dictionary).get("spare_minder_id", "")) 				if bool((sim.tactics[_my_side] as Dictionary).get("spare_accountable", false)) else "",
		"focus_mid": str((sim.tactics[_my_side] as Dictionary).get("focus_mid", _last_tactics.get("focus_mid", ""))),
		# Who goes to the pillar's spot when he moves into the midfield: the coach's tap,
		# each break (the switch is made once, MatchSim._pillar_switch).
		"focus_mid_swap": "",
		"focus_fwd": str((sim.tactics[_my_side] as Dictionary).get("focus_fwd", _last_tactics.get("focus_fwd", ""))),
		"focus_def": str((sim.tactics[_my_side] as Dictionary).get("focus_def", _last_tactics.get("focus_def", ""))),
		# Before the bounce, a talk you set before Change the side is kept.
		"pep": str((sim.tactics[_my_side] as Dictionary).get("pep", "steady")) if q == 1 else "steady",
	}
	calls["defence"] = MatchNotes.defence_key(str(calls["interceptor_id"]) != "", str(calls["minder_id"]) != "")
	# Who you sit down with at this break (BreakTalks): kept once the dice are rolled.
	calls["sit_id"] = str(sim.talk_now(_my_side, "sit").get("id", ""))
	var loose_was := str(calls["interceptor_id"])
	# A tag or a minder you change here is yours from then on: the assistant
	# stops making that call at the breaks (MatchSim._assistant_calls).
	var tag_was := str(calls["tag_id"])
	var minder_was := str(calls["minder_id"])
	var narrow := UiKit.view_width(self) < 560.0
	var beside := _stakes_beside()

	# How well the side knows the plan (plan familiarity): a decision, so at full strength.
	var plan_known := UiKit.lbl("", UiKit.SECONDARY, UiKit.TEXT)
	plan_known.name = "PlanKnown"
	var plan_known_row := UiParts.point(plan_known)
	plan_known_row.name = "PlanKnownRow"
	# The plan under the choices: what it does in a line, what it gains and what it costs side
	# by side, then what it beats and who makes it work, a point each.
	var plan_note := UiKit.vbox(UiKit.GAP)
	plan_note.name = "PlanNote"
	var my_ground: Array = (sim.squads[_my_side] as Squad).ground
	var sync_note := func(key: String) -> void:
		UiKit.clear(plan_note)
		var d := CoachReport.plan_parts(key)
		var does := UiKit.lbl(str(d["does"]), UiKit.BODY, UiKit.TEXT, true)
		does.name = "PlanDoes"
		plan_note.add_child(does)
		# Sized for this list today: its fit, coaches, familiarity and the
		# day's weather (M1, director 2026-11-10).
		# At a break the weather turns at, the plans are sized for the new one (row 160).
		var sized := GateOdds.plan_texts_for(sim.squads[_my_side], key, sim.weather_ahead())
		plan_note.add_child(CallParts.stakes("PlanStakes", "Plan", sized, _names(), beside))
		var facts := UiKit.vbox(UiKit.Space.TIGHT)
		if d.has("beats"):
			var beats := UiKit.lbl(str(d["beats"]), UiKit.SECONDARY, UiKit.TEXT)
			beats.name = "PlanBeats"
			facts.add_child(UiParts.point(beats))
		# Who makes it work: the plan's upside rests on them (PlanFit).
		var fit := GameState.plan_fit_short(my_ground, key)
		if not fit.is_empty():
			var who := UiKit.vbox(0)
			who.name = "PlanWho"
			who.add_child(_say(str(fit["judged"]), UiKit.SECONDARY, UiKit.TEXT))
			who.add_child(_plan_row("Best for it:", str(fit["names"]), "PlanBest"))
			facts.add_child(UiParts.point(who))
		if facts.get_child_count() > 0:
			plan_note.add_child(facts)
		else:
			facts.free()
		var known := GameState.plan_known_line(key)
		plan_known.text = known
		plan_known_row.visible = known != ""
	var plan := _choice_grid("PlanPicker", _gameplans(), calls, "gameplan", 2 if narrow else 3, sync_note)
	store.add_child(_call_block("Gameplan", plan))
	store.add_child(plan_note)
	store.add_child(plan_known_row)
	sync_note.call(str(calls["gameplan"]))

	# Tag: their most influential so far first, anyone on the ground a tap away.
	# A tag is a midfield job: only their midfielders can be tagged.
	# Only players still in the match: the roster keeps anyone hurt and gone.
	var opp := _roster_side(1 - _my_side).filter(func(r): return _taggable_now(sim, r))
	# Who goes to him - a fact, not advice (Roles: a tagger makes a tag bite
	# harder than a midfielder doing the job). With no tag, say that instead.
	# Who does the job is the coach's call too (director, 2026-10-10: the
	# side's best player was sent to tag, with no say in it). Any of your
	# midfielders on the ground can go; your assistant's man is the default.
	var tagger = MatchSim.tagger_for(my_ground)
	var my_mids := {}
	for p in my_ground:
		if MatchSim.midfielder_on_ground(p):
			my_mids[str(p["id"])] = p
	# The tagger the coach named stays his call at every break (director,
	# 2026-10-14); only a man gone from the match hands the job back.
	if not my_mids.has(str(calls["tagger_id"])) and not sim.taking_part(_my_side, str(calls["tagger_id"])):
		calls["tagger_id"] = ""
	var others := _roster_side(_my_side).filter(func(r):
		return my_mids.has(str(r["id"])) and (tagger == null or str(r["id"]) != str(tagger["id"])))
	# Most able first, by the number on the card: Pressure.
	var press := func(r: Dictionary) -> float:
		return float((my_mids.get(str(r["id"]), r) as Dictionary).get("attr", {}).get("pressure", 0.0))
	others.sort_custom(func(a, b): return press.call(a) > press.call(b))
	# What he gives up: his Player rating for the season so far, the figure the
	# Ratings screen shows (a game's average); -1 before he has played.
	var season_rating := func(id: String) -> float:
		var book: Dictionary = GameState.season_stats.get(id, {})
		var games := int(book.get("games", 0))
		return StatsPlayers.season_rating(book.get("s", {}) as Dictionary) / float(games) if games > 0 else -1.0
	# Their man, whose own touches every hold is sized on (row 178): the man
	# tagged, and with no tag the one No tag leaves free (set below).
	var untagged_id: Array = [""]
	var their_man := func() -> Dictionary:
		var id := str(calls["tag_id"]) if str(calls["tag_id"]) != "" else str(untagged_id[0])
		return _their_player(sim, id)
	var tag_detail := func(r: Dictionary, wide: bool) -> String:
		var p: Dictionary = my_mids.get(str(r["id"]), r)
		return MatchNotes.tagger_card_detail(p, float(sim.energy.get(str(r["id"]), 100.0)), wide,
				season_rating.call(str(r["id"])), their_man.call())
	# What the tag does and costs, the touches inside the line (director 2026-11-10, "Gain / Cost
	# everywhere"). A name in either line opens his profile on a tap.
	var tag_note := BoxContainer.new()
	tag_note.name = "TagNote"
	# Their midfielder who goes untagged with No tag (set once the choices are known).
	var untagged: Array = [""]
	var who_wb: Control = null
	var who_hook: Array = [Callable()]
	# Each tagger card's "Their man" line, [label, button, his id]: it follows
	# the man picked to tag (_dress_tagger_card).
	var holds_lines: Array = []
	var sync_tag := func(_key: String) -> void:
		if (who_hook[0] as Callable).is_valid():
			(who_hook[0] as Callable).call()
		var who = my_mids.get(str(calls["tagger_id"]), tagger)
		var target := GameDB.player_display_name_by_id(str(calls["tag_id"]), "Their man") if str(calls["tag_id"]) != "" else ""
		var benched := ""
		if str(calls["tagger_id"]) != "" and not my_mids.has(str(calls["tagger_id"])):
			benched = GameDB.player_display_name_by_id(str(calls["tagger_id"]), "our tagger")
		var who_name := GameDB.player_display_name(who) if who != null else ""
		var man: Dictionary = their_man.call()
		var kept := GateOdds.tag_kept(who, float(sim.energy.get(str(who["id"]), 100.0)), man) if who != null else 0
		var gc := GateOdds.tag_break_texts(target, who_name, kept, GateOdds.usual_touches(man), benched,
				str(untagged[0]), GateOdds.usual_touches(man))
		for h in holds_lines:
			if not is_instance_valid(h[0]):
				continue
			var mid: Dictionary = my_mids.get(str(h[2]), {})
			if mid.is_empty():
				continue
			var old := (h[0] as Label).text
			var now := GateOdds.tag_touches(mid, float(sim.energy.get(str(h[2]), 100.0)), man)
			(h[0] as Label).text = now
			if is_instance_valid(h[1]):
				(h[1] as Button).set_meta("card_text", str((h[1] as Button).get_meta("card_text", "")).replace(old, now))
		CallParts.fill_stakes(tag_note, "Tag", gc, _names(), beside)
	# The tag is offered on their listed midfielders only (director, 2026-10-14:
	# "Only listed midfielders"): the names, and "Other midfielder..." for the
	# listed midfielders not already shown, which is not drawn when none is
	# left. A ruck or a defender running through the middle is not offered, so
	# "Tag which midfielder?" stays true.
	var opp_listed := opp.filter(func(r): return _can_play_midfield(sim, r))
	var tag_first := _in_the_game(opp_listed, quick if quick > 0 else 4)
	# The player the break names as their best is always on offer, if he can
	# play midfield at all.
	for best_p in MatchNotes.standouts(_res, 1 - _my_side, 1):
		var bid := str(best_p.get("id", ""))
		for r in opp_listed:
			if str(r["id"]) == bid and not tag_first.any(func(x): return str(x["id"]) == bid):
				tag_first.append(r)
	# No tag leaves their busiest midfielder free, the man the sheet's fact line
	# names; before anyone has had the ball, the first one offered.
	var busiest := _busiest_mid(sim)
	if not busiest.is_empty():
		untagged[0] = str(busiest["name"])
		untagged_id[0] = str(busiest["id"])
	elif not tag_first.is_empty():
		untagged[0] = GameDB.player_display_name_by_id(str(tag_first[0]["id"]), "")
		untagged_id[0] = str(tag_first[0]["id"])
	# Each man's card says what he has had so far and what he usually gets: a tag is sized on it.
	var tag_line := func(r: Dictionary) -> PackedStringArray:
		return _touch_forms(r, GateOdds.usual_touches(_their_player(sim, str(r["id"]))))
	var tag := _player_choice("TagPicker", "No tag", opp_listed, tag_first, calls, "tag_id",
			MatchNotes.tag_question(), sync_tag, Callable(), Callable(), "Other player…", true, tag_line)
	# The question is drawn over the choices, as the loose interceptor's is.
	var tag_block := _call_block("Tag", tag)
	var tag_ask := UiKit.lbl(MatchNotes.tag_question(), UiKit.BODY, UiKit.TEXT, true)
	tag_ask.name = "TagQuestion"
	tag_block.add_child(tag_ask)
	tag_block.move_child(tag_ask, 1)
	store.add_child(tag_block)
	if tagger != null and not others.is_empty():
		# Your assistant's man carries the same facts as the others, so
		# they can be compared card for card.
		# On a PC two alternatives beside his card (two rows, so the fullest
		# break still fits 1280x720); the rest are behind Other player....
		var card := func(b: Button, id: String) -> void:
			var who: Dictionary = tagger if id == "" else my_mids.get(id, {})
			if who.is_empty():
				return
			var pid := str(who.get("id", ""))
			_dress_tagger_card(b, _short_name(who), MatchNotes.tagger_card(who, float(sim.energy.get(pid, 100.0)),
					season_rating.call(pid), their_man.call()), id == "")
			var hv := b.get_parent().find_child("CardHoldsValue", true, false)
			if hv != null:
				holds_lines.append([hv, b, pid])
		var who_tags := _player_choice("TaggerPicker", _card_text(tagger, tag_detail) + "\nAssistant's pick", others,
				others.slice(0, 2 if _pc_break else 3),
				calls, "tagger_id", "Who goes to him?", sync_tag, tag_detail, card, "Other tagger…")
		var wb := _call_block("Who tags", who_tags)
		who_wb = wb
		store.add_child(wb)
	sync_tag.call("")
	store.add_child(tag_note)

	# Play through, three calls (director, 2026-10-07; back 2026-11-07): each
	# offers the men who fill that job now, and says what it does or that it
	# waits. They sit where Key match-ups sat (director, 2026-11-07: "Roles
	# replace match-ups"): in three columns under the quarter just played, so
	# no column stands half empty (director, 2026-10-10).
	var mine := _roster_side(_my_side)
	# The midfield pillar from another line (director, 2026-12-02: "Yes, move him in"):
	# a forward or back on the ground who also plays midfield is offered, and the coach
	# taps the midfielder who takes his spot ("You choose him"). The question shows
	# only while the man picked is on the ground out of the midfield.
	var swap_box := UiKit.vbox(0)
	swap_box.name = "FocusSwap"
	swap_box.visible = false
	var mid_sync: Array = [Callable()]
	var sync_swap := func(pid: String) -> void:
		UiKit.clear(swap_box)
		var from := str(_focus_player(pid).get("role", ""))
		var on := pid != "" and _on_my_ground(pid) and ["FWD", "DEF"].has(from)
		swap_box.visible = on
		if not on:
			calls["focus_mid_swap"] = ""
			return
		var pool := mine.filter(func(r): return _pillar_swap_ok(pid, str(r["id"])))
		if not pool.any(func(r): return str(r["id"]) == str(calls["focus_mid_swap"])):
			calls["focus_mid_swap"] = ""
		var ask := "Who goes forward?" if from == "FWD" else "Who goes back?"
		var who := _player_choice("FocusSwapPicker", "Nobody", pool, _in_the_game(pool, quick if quick > 0 else 3),
				calls, "focus_mid_swap", ask, func(_id: String) -> void:
					if (mid_sync[0] as Callable).is_valid():
						(mid_sync[0] as Callable).call(str(calls["focus_mid"])))
		swap_box.add_child(_call_block(ask, who))
	for slot in MatchNotes.FOCUS_ORDER:
		var fits := mine.filter(func(r):
			var live := _focus_player(str(r["id"]))
			var role := str(live.get("role", r.get("role", "")))
			if (MatchSim.FOCUS_SLOT_ROLES[slot] as Array).has(role):
				return true
			return slot == "focus_mid" and ["FWD", "DEF"].has(role) and Traits.plays(live, "MID"))
		var note := UiKit.lbl("", UiKit.SECONDARY, UiKit.TEXT)
		note.name = "FocusNote_" + slot
		# What the call gains and costs (M5, director 2026-11-10).
		var gc_rows := BoxContainer.new()
		gc_rows.name = "FocusGainCost_" + slot
		var sync := func(id: String) -> void:
			if slot == "focus_mid" and id != str(swap_box.get_meta("pillar", "")):
				swap_box.set_meta("pillar", id)
				sync_swap.call(id)
			var swap := str(calls["focus_mid_swap"]) if slot == "focus_mid" else ""
			note.text = _focus_note_text(slot, id)
			# Gain / Cost below says what the pick does; the note stays only
			# when the call waits (he is benched or out of the spot, and no
			# midfielder is named to swap with him).
			note.visible = _focus_waits(slot, id, swap)
			CallParts.fill_stakes(gc_rows, "Focus", GateOdds.focus_texts(slot,
					GameDB.player_display_name_by_id(id, "our player") if id != "" else ""), _names(), beside)
		var text: Array = MatchNotes.FOCUS_SLOT_TEXT[slot]
		var pick := _player_choice("FocusPicker_" + slot, "No one", fits, _in_the_game(fits, 4), calls, slot,
				"Play through: %s" % str(text[0]).to_lower(), sync)
		var block := _call_block("Play through: %s" % str(text[0]).to_lower(), pick)
		sync.call(str(calls[slot]))
		block.add_child(note)
		block.add_child(gc_rows)
		if slot == "focus_mid":
			mid_sync[0] = sync
			block.add_child(swap_box)
		store.add_child(block)

	# Defensive set-up (director, 2026-11-03: Defensive forward and Loose
	# interceptor fold into one call). The coach picks the shape; the men are
	# the ones a coach would send: your loose man stays the one in the job
	# (your assistant's pick), else your best reader of the ball; a forward on
	# their loose man is the best one for it (Matchups.minder_candidates).
	var opp_spare := sim._roaming_interceptor(1 - _my_side)
	var def_ground: Array = []
	for p in my_ground:
		if str(p.get("role", "")) == "DEF":
			def_ground.append(p)
	var interceptors := Matchups.interceptor_candidates(def_ground)
	var loose_pick := str(calls["interceptor_id"])
	if loose_pick == "" and not interceptors.is_empty():
		loose_pick = str(interceptors[0]["id"])
	var fwds := Matchups.minder_candidates(my_ground)
	var minder_pick := str(calls["minder_id"])
	if minder_pick == "" and not fwds.is_empty():
		minder_pick = str(fwds[0]["id"])
	var def_opts: Array = []
	for o in MatchNotes.DEFENCE_SETUPS:
		var k := str(o[0])
		if (k == "cover" or k == "both") and (opp_spare.is_empty() or minder_pick == ""):
			continue
		if (k == "loose" or k == "both") and loose_pick == "":
			continue
		def_opts.append(o)
	if not def_opts.any(func(o): return str(o[0]) == str(calls["defence"])):
		calls["defence"] = "loose" if str(calls["defence"]) == "both" and loose_pick != "" else "man"
	var def_note := UiKit.lbl("", UiKit.SECONDARY, UiKit.TEXT)
	def_note.name = "DefenceNote"
	var df_how: Array = [null]
	# Sized for the men in the jobs (M6, director 2026-11-10).
	var def_sides := func(key: String) -> Array:
		return GateOdds.defence_texts(key,
				_focus_player(loose_pick) if key == "loose" or key == "both" else {},
				_focus_player(minder_pick) if key == "cover" or key == "both" else {}, opp_spare)
	var sync_def := func(key: String) -> void:
		var loose_on := key == "loose" or key == "both"
		var cover_on := key == "cover" or key == "both"
		calls["interceptor_id"] = loose_pick if loose_on else ""
		calls["minder_id"] = minder_pick if cover_on else ""
		def_note.text = MatchNotes.defence_setup_line(key,
				GameDB.player_display_name_by_id(loose_pick, "our best interceptor"),
				GameDB.player_display_name_by_id(minder_pick, "a forward"),
				GameDB.player_display_name(opp_spare) if not opp_spare.is_empty() else "")
		if df_how[0] != null and is_instance_valid(df_how[0]):
			(df_how[0] as Control).visible = cover_on
			if cover_on:
				_fill_df_duel(df_how[0], sim, calls, opp_spare)
	var def_pick := _option_cards("DefenceSetupPicker", def_opts, calls, "defence", def_sides,
			"DefenceGainCost", "Defence", sync_def)
	var def_block := _call_block("Defensive set-up", def_pick)
	def_block.name = "DefenceBlock"
	var def_ask := UiKit.lbl(MatchNotes.defence_question(), UiKit.BODY, UiKit.TEXT, true)
	def_ask.name = "DefenceQuestion"
	def_block.add_child(def_ask)
	def_block.move_child(def_ask, 1)
	def_block.add_child(def_note)
	# From quarter time on: how your loose man and your forward on theirs are going.
	var loose_now := str(sim.interceptor[_my_side])
	if q > 1 and loose_now != "" and _in_defence(sim, loose_now):
		var tally := _say(MatchNotes.loose_tally_line(GameDB.player_display_name_by_id(loose_now, "Our loose man"),
				maxi(0, sim.intercepts_since_call(_my_side))), UiKit.SECONDARY, UiKit.TEXT)
		tally.name = "LooseTally"
		def_block.add_child(tally)
	if q > 1 and not opp_spare.is_empty():
		var how := UiKit.vbox(UiKit.Space.TIGHT)
		how.name = "DfHowItsGoing"
		def_block.add_child(how)
		df_how[0] = how
	sync_def.call(str(calls["defence"]))

	store.add_child(def_block)

	# Rotations are no longer a call (director, 2026-11-03): they follow the season plan and
	# the legs (MatchSim.auto_rotation).
	# What each talk does and costs this quarter, sized (M3), on its own card.
	var pep_sides := func(key: String) -> Array:
		return GateOdds.pep_texts(key, sim.fire_up_contest(_my_side))
	var pep := _option_cards("PepPicker", PEP_TALKS, calls, "pep", pep_sides, "PepNote", "Pep")
	store.add_child(_call_block("Pep talk", pep))

	# Quarter-break talks (director, 2026-11-21): sit down with one player at
	# every break, and speak to the group at half time. Each rolls two dice on a
	# tap; the gate says the odds and where the edge on the dice comes from.
	if q > 1:
		store.add_child(_sit_block(sim, calls))
		if q == 3:
			store.add_child(_speech_block(sim))

	store.add_child(_legs_view())
	# Who is playing well, one tap from the break (director, 2026-10-11).
	# Before the first ball-up nobody has played: no zeros (director, 2026-10-14).
	if q > 1:
		store.add_child(_best_so_far())

	# Every pre-match call sits before Start, the side included (TODO row 25).
	var start := UiKit.btn("Start quarter" if q > 1 else "Start", UiKit.HEADING, true)
	start.name = "StartQuarter"
	var take_calls := func() -> Dictionary:
		return {
			"gameplan": str(calls["gameplan"]),
			"focus_mid": str(calls["focus_mid"]),
			"focus_mid_swap": str(calls["focus_mid_swap"]) if _pillar_swap_ok(str(calls["focus_mid"]), str(calls["focus_mid_swap"])) else "",
			"focus_fwd": str(calls["focus_fwd"]),
			"focus_def": str(calls["focus_def"]),
			"tag_id": str(calls["tag_id"]),
			"tagger_id": str(calls["tagger_id"]),
			"interceptor_id": str(calls["interceptor_id"]),
			"interceptor_set": str(calls["interceptor_id"]) != loose_was,
			"spare_accountable": str(calls["minder_id"]) != "",
			"spare_minder_id": str(calls["minder_id"]),
			"tag_set": str(calls["tag_id"]) != tag_was,
			"minder_set": str(calls["minder_id"]) != minder_was,
			"pep": str(calls["pep"]),
		}
	start.pressed.connect(func():
		var t: Dictionary = take_calls.call()
		_close_coach()
		_simulate_next_quarter(t))
	# One primary action on the break. The way out asks first, and says there what it keeps and
	# drops, so the break itself carries no small print.
	var skip := UiKit.btn("Skip to full time", UiKit.BODY)
	skip.name = "BreakSkip"
	skip.pressed.connect(func(): _ask_skip(q))
	_mount_one_line({"box": box, "store": store, "calls": calls, "wide": wide, "start": start, "skip": skip,
			"tagger": tagger, "my_mids": my_mids, "who_wb": who_wb, "who_hook": who_hook,
			"opp_spare": opp_spare, "sim": sim})
	if q == 1 and GameState.match_day_setup_open():
		# The side is its own row above the calls (director, 2026-11-12), read as they are: what
		# it is, and what a tap does.
		var side: Button = CallParts.Tile.new().setup("side", ["Our side"], false)
		side.name = "ChangeSide"
		NameInk.set_line(side.get_meta("answer") as RichTextLabel, "Change the side", {})
		(side.get_meta("answer") as RichTextLabel).add_theme_color_override("default_color", UiKit.TEXT)
		side.pressed.connect(func():
			# Your calls go into the match before you leave, so they are still
			# set when you come back (GameState.rebuild_pending_side).
			var t: Dictionary = take_calls.call()
			if bool(t["interceptor_set"]):
				sim.coach_interceptor(_my_side, str(t["interceptor_id"]))
			sim.set_tactics(_my_side, t)
			GameState.side_from_match = true
			_close_coach()
			Router.go("selection"))
		var side_at: Node = overlay.find_child("SideRow", true, false)
		if side_at != null:
			side_at.add_child(side)
	# A call the quarter broke brightens twice (Feel; never a nag).
	for picker in MatchNotes.broken_calls(_res, sim.injuries, _my_side, q, _last_tactics):
		var found := overlay.find_child(str(picker) + "*", true, false)
		if found != null:
			# The call's row brightens: its picker is behind the row.
			var up: Node = found
			while up != null and not str(up.name).begins_with("CallBody_"):
				up = up.get_parent()
			var row: Node = overlay.find_child("CallRow_" + str(up.name).trim_prefix("CallBody_"), true, false) if up != null else null
			if row != null:
				UiKit.attention(row as CanvasItem)


# ---------------------------------------------------------------------------
# The break from quarter time on: one line a call (director, 2026-10-14)
# ---------------------------------------------------------------------------
## What a call's sheet is headed, and what its row says it is.
const CALL_TITLES := {"plan": "Game plan", "pep": "Pep talk", "tag": "Tag",
		"def": "Defensive set-up", "pt": "Play through", "sit": "Sit down with a player"}
## At half time the sit-down's row also holds the speech.
const TALKS_TITLE := "Talks"
## What a call's tile is labelled where its title is too long for one, longest first.
const CALL_LABELS := {"def": ["Defensive set-up", "Defence"], "sit": ["Sit down with a player", "Sit-down"]}
## The three jobs of Play through, as its tabs name them, longest first.
const JOB_LABELS := {"focus_fwd": ["Forward target", "Forward"], "focus_mid": ["Midfield pillar", "Midfield"],
		"focus_def": ["Backline distributor", "Distributor", "Back line"]}
## Where a man played through plays, after his name in the call's answer.
const JOB_WORDS := {"focus_fwd": "forward", "focus_mid": "midfield", "focus_def": "back"}


## "How it's going" for the Defensive forward and their loose defender, this
## match so far: both ratings side by side in the scoreboard face under their
## names in club colour, then the contests between them and his intercepts.
func _fill_df_duel(box: VBoxContainer, sim: MatchSim, calls: Dictionary, roamer: Dictionary) -> void:
	UiKit.clear(box)
	var df_id := str(calls["minder_id"])
	var roamer_id := str(roamer.get("id", ""))
	var d := MatchNotes.df_duel(_res, df_id, roamer_id)
	var inks := UiKit.club_ink_pair(str(_res["home"]), str(_res["away"]))
	var head := UiKit.lbl("How it's going", UiKit.SMALL, UiKit.TEXT, true)
	head.name = "DfHeading"
	box.add_child(head)
	var row := UiKit.hbox(UiKit.Space.PAD)
	row.name = "DfRatings"
	var who := [[df_id, _my_side], [roamer_id, 1 - _my_side]]
	for w in who:
		if str(w[0]) == "":
			continue
		var col := UiKit.vbox(0)
		col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := UiKit.ellipsis(_surname(GameDB.player_display_name_by_id(str(w[0]), "Player")), UiKit.NAME,
				UiKit.club_name_colour(inks[int(w[1])]), true)
		nm.name = "DfName_" + str(w[0])
		col.add_child(nm)
		var rr := UiKit.figure(MatchNotes.rating_text(MatchNotes.match_rating(_res, str(w[0]))), UiKit.NUMBER)
		rr.name = "DfRating_" + str(w[0])
		var rrow := UiKit.hbox(UiKit.Space.CLOSE)
		rrow.add_child(rr)
		var rtag := UiKit.lbl("rating", UiKit.SECONDARY, UiKit.MUTED)
		rtag.autowrap_mode = TextServer.AUTOWRAP_OFF
		rtag.size_flags_vertical = Control.SIZE_SHRINK_END
		rrow.add_child(rtag)
		col.add_child(rrow)
		row.add_child(col)
	box.add_child(row)
	var lines := MatchNotes.df_duel_lines(d,
			_surname(GameDB.player_display_name_by_id(df_id, "")),
			_surname(GameDB.player_display_name_by_id(roamer_id, "")))
	for i in range(lines.size()):
		if str(lines[i]) == "":
			continue
		var l := UiKit.lbl(str(lines[i]), UiKit.BODY, UiKit.TEXT)
		l.name = "DfLine_%d" % i
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)


## Lays the break out: the quarter just played, or the day before it, then one tile a call. Every
## call was built by _show_coach_box into c["store"]; here each becomes a body (its choices, its
## follow-up and its words) behind a tile that shows its answer. A phone opens a call as its own
## sheet, in the same room as the break; a PC shows the chosen call beside the tiles, in a pane that keeps its
## size, so nothing appears or shoves the page.
func _mount_one_line(c: Dictionary) -> void:
	var box: Dictionary = c["box"]
	var v: VBoxContainer = box["body"]
	var overlay: Control = box["overlay"]
	var store: VBoxContainer = c["store"]
	var calls: Dictionary = c["calls"]
	var wide: bool = c["wide"]
	var sim: MatchSim = c["sim"]
	var q := sim.current_quarter
	var take := func(nm: String, parent := false) -> Control:
		var n: Control = store.find_child(nm, true, false)
		if n != null and parent:
			n = n.get_parent() as Control
		return n
	var bodies := {}
	var order: Array = []
	var body := func(key: String, parts: Array) -> void:
		var b := UiKit.vbox(UiKit.GAP)
		b.name = "CallBody_" + key
		for p in parts:
			if p == null:
				continue
			if (p as Node).get_parent() != null:
				(p as Node).get_parent().remove_child(p)
			b.add_child(p)
		if b.get_child_count() == 0:
			b.free()
			return
		# The sheet or the pane says what the call is: its own small heading
		# goes (the three play-through calls keep theirs: one heading each).
		if key != "pt":
			var h: Node = b.find_child("CallHeading", true, false)
			if h != null:
				(h as Control).visible = false
		bodies[key] = b
		order.append(key)
		store.add_child(b)

	# Who tags, inside the Tag call from the start: who it is, and the whole row changes him.
	var who_wb: Control = c["who_wb"]
	var who_line: HBoxContainer = null
	var who_name: Label = null
	var who_sub: Label = null
	var who_change: UiParts.RowButton = null
	if who_wb != null:
		who_line = UiKit.hbox(0)
		who_line.name = "WhoTagsLine"
		who_change = UiParts.RowButton.new()
		who_change.name = "WhoTagsChange"
		who_change.dress()
		who_change.least = 52.0
		var wc := UiKit.vbox(0)
		wc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wc.alignment = BoxContainer.ALIGNMENT_CENTER
		who_name = UiKit.ellipsis("", UiKit.BODY, UiKit.TEXT, true)
		who_name.name = "WhoTagsName"
		wc.add_child(who_name)
		who_sub = UiKit.line("", UiKit.SECONDARY, UiKit.MUTED)
		who_sub.name = "WhoTagsSub"
		wc.add_child(who_sub)
		who_change.row.add_child(wc)
		var word := UiKit.line("Change", UiKit.SECONDARY, UiKit.TEXT, true)
		word.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		who_change.row.add_child(word)
		who_change.row.add_child(UiKit.chevron())
		for n in who_change.find_children("*", "Control", true, false):
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.feel(who_change, "soft")
		who_change.pressed.connect(func():
			_open_break_sheet("who", "Who tags %s?" % GameDB.player_display_name_by_id(str(calls["tag_id"]), "him"),
					[who_wb], store))
		who_line.add_child(who_change)
		var wh: Node = who_wb.find_child("CallHeading", true, false)
		if wh != null:
			(wh as Control).visible = false
		(c["who_hook"] as Array)[0] = func() -> void:
			var has_tag := str(calls["tag_id"]) != ""
			if not is_instance_valid(who_name):
				return
			var who = (c["my_mids"] as Dictionary).get(str(calls["tagger_id"]), c["tagger"])
			who_name.text = GameDB.player_display_name(who) if has_tag and who != null else "Nobody"
			who_sub.text = "Goes to nobody: there is no tag" if not has_tag \
					else ("Goes to him, our assistant's pick" if str(calls["tagger_id"]) == "" else "Goes to him, your pick")
			who_change.disabled = not has_tag
			who_change.modulate.a = 1.0 if has_tag else 0.6

	var fact: Label = null
	var fact_text := _tag_fact_line(sim)
	if fact_text != "":
		fact = UiKit.lbl(fact_text, UiKit.BODY, UiKit.TEXT)
		fact.name = "TagFact"
	body.call("plan", [take.call("PlanPicker", true), take.call("PlanNote"), take.call("PlanKnownRow"), _calls_record("gameplan")])
	body.call("pep", [take.call("PepPicker", true), _calls_record("pep")])
	body.call("tag", [fact, take.call("TagPicker", true), who_line, take.call("TagNote")])
	# Play through is three jobs, one open at a time under a tab that says who has it.
	var tabs := CallParts.TileGrid.new()
	tabs.name = "FocusTabs"
	tabs.columns = 3
	tabs.size_flags_vertical = Control.SIZE_FILL
	var jobs := {}
	var open_job := [str(MatchNotes.FOCUS_ORDER[0])]
	var through: Array = [tabs]
	for slot in MatchNotes.FOCUS_ORDER:
		var job: Control = take.call("FocusPicker_" + str(slot), true)
		if job == null:
			continue
		var t: CallParts.Tile = CallParts.Tile.new().setup("pt", JOB_LABELS[slot], true, false)
		t.name = "FocusTab_" + str(slot)
		tabs.add_child(t)
		jobs[str(slot)] = [t, job]
		through.append(job)
	body.call("pt", through)
	body.call("def", [take.call("DefenceBlock")])
	# The talks share one tile (director's call via the coordinator, 2026-11-23): at
	# half time the speech sits under the sit-down, so the phone break still fits
	# without scrolling.
	var speech_block: Control = take.call("SpeechBlock")
	body.call("sit", [take.call("SitBlock"), speech_block])
	var titles := CALL_TITLES.duplicate()
	if speech_block != null:
		titles["sit"] = TALKS_TITLE
		# Under one Talks heading, each talk keeps its own.
		var sit_h: Node = (bodies["sit"] as Node).find_child("CallHeading", true, false) if bodies.has("sit") else null
		if sit_h != null:
			(sit_h as Control).visible = true
	if ((c["who_hook"] as Array)[0] as Callable).is_valid():
		((c["who_hook"] as Array)[0] as Callable).call()

	# The tiles: what each call is, and its answer now.
	var tall := UiKit.view_height(self) >= TALL_BREAK_H
	var rows := CallParts.TileGrid.new()
	rows.name = "CallRows"
	rows.columns = 1 if UiKit.text_scale > 1.15 or (q == 1 and (not wide or tall)) else 2
	var tile_of := {}
	for key in order:
		var words: Array = CALL_LABELS.get(key, [titles[key]]) if str(titles[key]) != TALKS_TITLE else [TALKS_TITLE]
		var r: CallParts.Tile = CallParts.Tile.new().setup(str(key), words, rows.columns == 2)
		tile_of[key] = r
		rows.add_child(r)
	var first := {}
	for key in order:
		first[key] = _call_answer(str(key), calls, c)
	var open_call := [""]   # the call open beside the tiles on a PC
	_break_refresh = func() -> void:
		if not is_instance_valid(rows):
			return
		for key in order:
			var r: CallParts.Tile = tile_of[key]
			var a := _call_answer(str(key), calls, c)
			NameInk.set_line(r.get_meta("answer") as RichTextLabel, a, _names_named(_answer_ids(str(key), calls, c)))
			(r.get_meta("changed") as Label).visible = a != str(first[key])
			r.paint(_call_away(str(key), calls, sim), str(key) == str(open_call[0]))
		for slot in jobs:
			var tab: CallParts.Tile = jobs[slot][0]
			var id := str(calls[slot])
			NameInk.set_line(tab.get_meta("answer") as RichTextLabel,
					_surname(GameDB.player_display_name_by_id(id, "Our player")) if id != "" else "No one",
					_names_named([id] if id != "" else []))
			tab.paint(id != "", slot == str(open_job[0]))
			(jobs[slot][1] as Control).visible = slot == str(open_job[0])
	for slot in jobs:
		(jobs[slot][0] as Button).pressed.connect(func():
			open_job[0] = slot
			_break_refresh.call())
	_break_refresh.call()

	var put := func(to: Control, n: Control) -> void:
		if n == null:
			return
		if n.get_parent() != null:
			n.get_parent().remove_child(n)
		to.add_child(n)
	var page: VBoxContainer = v
	var pane: MarginContainer = null
	var pane_title: Label = null
	var band := _break_band(sim, q, wide)
	if wide:
		if q > 1:
			v.add_child(band)
		var cols := UiKit.hbox(UiKit.Space.WIDE)
		cols.name = "BreakColumns"
		cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
		v.add_child(cols)
		page = UiKit.vbox(UiKit.GAP)
		page.name = "BreakPage"
		page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		page.size_flags_stretch_ratio = 0.9
		cols.add_child(page)
		# The open call's own side of the sheet, a hairline between it and the tiles.
		var right := PanelContainer.new()
		right.name = "BreakOpenCall"
		right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		right.size_flags_stretch_ratio = 1.1
		var hairline := UiKit.style(Color.TRANSPARENT, 0, 0, UiKit.LINE)
		hairline.set_border_width_all(0)
		hairline.border_width_left = 1
		hairline.content_margin_left = UiKit.Space.WIDE
		right.add_theme_stylebox_override("panel", hairline)
		cols.add_child(right)
		var open := UiKit.vbox(UiKit.GAP)
		right.add_child(open)
		pane_title = UiKit.sheet_title("")
		pane_title.name = "CallPaneTitle"
		open.add_child(pane_title)
		pane = MarginContainer.new()
		pane.name = "CallPane"
		for key in order:
			put.call(pane, bodies[key])
		var sc := UiKit.scroll(pane)
		open.add_child(sc)
		UiKit.edge_fade(sc)
	var did_link: Button = null
	var facts: Control = take.call("QuarterFacts")
	if q > 1:
		# The weather's turn, when it turns at this break, leads the page (row 160).
		put.call(page, take.call("BreakWeatherTurn"))
		page.add_child(_quarter_head(q, take.call("BestSoFar"), take.call("BreakStats"), store))
		if _shows_quarter_bars():
			page.add_child(_quarter_duels(q - 1))
		put.call(page, facts)
		put.call(page, take.call("LegsView"))
		# What our calls did can run long (every call, tag and lasting moment): it is a word beside
		# the next quarter's calls that opens the lot in a sheet.
		var did: Control = take.call("CallsDid")
		if did != null:
			var did_note: Node = take.call("CallsDidNote")
			did_link = UiKit.text_action("What our calls did", UiKit.BODY)
			did_link.name = "CallsDidOpen"
			did_link.pressed.connect(func(): _open_break_sheet("did", "What our calls did", [did_note, did], store))
	else:
		# Before the bounce: the day, the side (its row is added by _show_coach_box while
		# the side can still change), then your calls. Nobody has played, so
		# there is no quarter to read and no Best so far.
		page.add_child(band)
		var side_row := UiKit.vbox(0)
		side_row.name = "SideRow"
		page.add_child(side_row)
	var calls_head := UiKit.section("Our calls" if q == 1 else "Next quarter")
	calls_head.name = "CallsHeading"
	if did_link != null:
		var calls_line := UiKit.vbox(0)
		calls_line.name = "CallsHeadLine"
		var over := UiKit.SectionRule.new()
		# The words beside the heading are thumb-high: their room is the air under the rule.
		over.custom_minimum_size.y = UiKit.Space.THIN
		calls_line.add_child(over)
		var line := UiKit.hbox(UiKit.GAP)
		calls_head.autowrap_mode = TextServer.AUTOWRAP_OFF
		calls_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		calls_head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(calls_head)
		line.add_child(did_link)
		calls_line.add_child(line)
		page.add_child(calls_line)
	else:
		page.add_child(calls_head)
	page.add_child(rows)
	if q == 1:
		put.call(page, take.call("LegsView"))
	elif facts != null:
		_fit_break_facts(facts)
	UiParts.foot(box["footer"], null, [c["skip"], c["start"]], wide)
	(box["footer"] as Node).get_child(-1).name = "BreakActions"
	if not wide:
		for key in order:
			var k := str(key)
			(tile_of[key] as Button).pressed.connect(func(): _open_break_sheet(k, str(titles[k]), [bodies[k]], store))
	else:
		# A PC: the chosen call sits open beside the tiles, its tile lifted.
		var select := func(key: String) -> void:
			pane_title.text = str(titles[key])
			pane.set_meta("call", key)
			open_call[0] = key
			for k in order:
				(bodies[k] as Control).visible = str(k) == key
			_break_refresh.call()
		for key in order:
			var k := str(key)
			(tile_of[key] as Button).pressed.connect(func(): select.call(k))
		# A mouse, not a thumb: the choices sit a little shorter on the PC sheet.
		for b in pane.find_children("*", "Button", true, false):
			if (b as Button).custom_minimum_size.y == 44.0:
				(b as Button).custom_minimum_size.y = PC_CHOICE_H
		if not order.is_empty():
			select.call(str(order[0]))
	v.add_child(store)
	overlay.set_meta("one_line", true)


## A PC sheet over the oval has the oval's height, not the window's: it keeps less of it for its
## own edge.
func _slim_sheet(box: Dictionary) -> void:
	var shell := box["shell"] as PanelContainer
	var edge := shell.get_theme_stylebox("panel").duplicate() as StyleBoxFlat
	edge.content_margin_top = UiKit.Space.PAD
	edge.content_margin_bottom = UiKit.Space.PAD
	shell.add_theme_stylebox_override("panel", edge)


## Whether a call's gain and what it costs stand side by side: a phone at the largest text gives
## each the whole width instead.
func _stakes_beside() -> bool:
	return _pc_break or UiKit.text_scale <= 1.15


## Whether a break's sheet leaves the scoreboard in view: on a phone it opens under it, on a PC with
## the width for both it stands over the oval only.
func _board_in_view(wide: bool) -> bool:
	return not wide or UiKit.view_width(self) >= WHOLE_BREAK_W


## The break's head on both clubs' colours. Before the bounce it is the day: who plays, where, and the
## forecast with the odds it turns at a break (row 160, director 2026-11-12: "Yes, at a break"). At
## a break it is which break this is and the score, where the sheet covers the scoreboard; with the
## scoreboard in view there is no band: it says both.
func _break_band(sim: MatchSim, q: int, wide: bool) -> Control:
	if q > 1 and _board_in_view(wide):
		return null
	var home := str(_res["home"])
	var away := str(_res["away"])
	var title := UiKit.heading(str(BREAK_TITLES.get(q, "Quarter %d" % q)), UiKit.SHEET_TITLE)
	title.name = "BreakTitle"
	ClubDuel.on_colour(title)
	var content: BoxContainer
	if q > 1:
		content = UiKit.hbox(UiKit.Space.COLUMN)
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		content.add_child(title)
		var sc := UiKit.lbl(MatchNotes.break_score(home, away,
				_res.get("goals", [0, 0]), _res.get("behinds", [0, 0])), UiKit.NAME, UiKit.TEXT, true)
		sc.name = "BreakScore"
		ClubDuel.on_colour(sc)
		sc.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		content.add_child(sc)
	else:
		content = UiKit.vbox(UiKit.Space.THIN)
		# Gather Round: the event's name stands for the round number.
		var label := str(_res.get("label", "Match"))
		if label.ends_with(GatherRound.NAME):
			label = GatherRound.NAME
		var parts := [label, "%s v %s" % [GameDB.club_short(home), GameDB.club_short(away)], GameDB.ground_shown(_venue())]
		content.add_child(title)
		# On a PC nothing over the sheet names the two sides, so the band does, their guernseys at its ends.
		if wide:
			parts.remove_at(1)
			var clubs := UiKit.hbox(UiKit.Space.ROOM)
			clubs.name = "BreakClubs"
			for side in [0, 1]:
				var code: String = [home, away][side]
				var nm := UiKit.heading(GameDB.club_short(code), UiKit.TITLE)
				nm.autowrap_mode = TextServer.AUTOWRAP_OFF
				nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				nm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side == 1 else HORIZONTAL_ALIGNMENT_LEFT
				ClubDuel.on_colour(nm)
				var kit := UiKit.club_marker(code, 48.0)
				kit.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				clubs.add_child(kit if side == 0 else nm)
				clubs.add_child(nm if side == 0 else kit)
			content.add_child(clubs)
		# Never cut short (row 168): the line may wrap, but only between its parts, so no name is
		# split (each part's own spaces don't break).
		for i in parts.size():
			parts[i] = str(parts[i]).replace(" ", "\u00A0")
		var where := UiKit.lbl("  ·  ".join(parts), UiKit.BODY, UiKit.TEXT, true)
		where.name = "BreakWhere"
		ClubDuel.on_colour(where)
		content.add_child(where)
		var fc := _forecast_line(sim)
		if fc != "":
			var fcl := UiKit.lbl(fc, UiKit.BODY, UiKit.TEXT)
			fcl.name = "BreakForecast"
			ClubDuel.on_colour(fcl)
			content.add_child(fcl)
	var band := ClubDuel.band(home, away, content, UiKit.Space.EASY if q > 1 else UiKit.Space.PAD)
	band.name = "BreakBand"
	(band.get_child(0) as ClubDuel).live()   # match day's atmosphere settles in (Feel)
	return band


## The quarter just played, headed, with the two ways to more of it at its right: the best players
## so far and the full numbers.
func _quarter_head(q: int, best: Control, stats: Button, store: Node) -> Control:
	var head := HFlowContainer.new()
	head.name = "QuarterHead"
	head.add_theme_constant_override("h_separation", UiKit.Space.TIGHT)
	head.add_theme_constant_override("v_separation", 0)
	var least := 36.0 if _pc_break else 48.0
	var played := UiKit.sheet_title(str(QUARTER_NAMES.get(q, "Last quarter")))
	played.name = "QuarterHeading"
	played.autowrap_mode = TextServer.AUTOWRAP_OFF
	played.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	played.custom_minimum_size.y = least
	played.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(played)
	if best != null:
		var open_best := UiKit.text_action("Best so far", UiKit.BODY)
		open_best.name = "BestSoFarOpen"
		open_best.pressed.connect(func(): _open_break_sheet("best", "Best so far", [best], store))
		open_best.custom_minimum_size.y = least
		head.add_child(open_best)
	if stats != null:
		stats.get_parent().remove_child(stats)
		stats.custom_minimum_size.y = least
		head.add_child(stats)
	return head


## Whether the break draws the quarter's figures as bars: a phone's always does; a low PC window has
## room for the facts in words only.
func _shows_quarter_bars() -> bool:
	return not _pc_break or UiKit.view_height(self) >= TALL_BREAK_H


## Quarter `q` in the numbers that decide it, the two sides against each other as on the scoreboard:
## what each kicked, inside 50s, clearances and pressure.
func _quarter_duels(q: int) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.name = "QuarterDuels"
	var res := MatchStatsView.scoped(_res, str(q))
	var team: Array = res.get("team", [{}, {}])
	var inks := UiKit.club_ink_pair(str(_res["home"]), str(_res["away"]))
	var clubs := UiKit.hbox(UiKit.GAP)
	for side in [0, 1]:
		var n := UiKit.line(GameDB.club_short(str(_res["home"] if side == 0 else _res["away"])), UiKit.SECONDARY,
				UiKit.club_name_colour(inks[side]), true)
		n.name = "QuarterClub_%d" % side
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if side == 1 else HORIZONTAL_ALIGNMENT_LEFT
		clubs.add_child(n)
	v.add_child(clubs)
	var kicked := PackedStringArray()
	var points: Array[int] = []
	for side in [0, 1]:
		var g := int(float((team[side] as Dictionary).get("goals", 0.0)))
		var b := int(float((team[side] as Dictionary).get("behinds", 0.0)))
		kicked.append("%d.%d" % [g, b])
		points.append(g * 6 + b)
	v.add_child(MatchStatsView.duel("QuarterScore", "Kicked", kicked[0], kicked[1], points[0], points[1], inks))
	for row in MatchNotes.key_stats(res, 0):
		if str(row[0]) != "Disposals":
			v.add_child(MatchStatsView.duel("Quarter" + str(row[0]).replace(" ", ""), str(row[0]),
					str(int(row[1])), str(int(row[2])), float(row[1]), float(row[2]), inks))
	return v


## Whether a call is set away from what it starts at, so its tile shows it at a glance.
func _call_away(key: String, calls: Dictionary, sim: MatchSim) -> bool:
	match key:
		"plan":
			return str(calls["gameplan"]) != "balanced"
		"pep":
			return str(calls["pep"]) != "steady"
		"tag":
			return str(calls["tag_id"]) != ""
		"def":
			return str(calls["defence"]) != "man"
		"pt":
			return MatchNotes.FOCUS_ORDER.any(func(slot): return str(calls[slot]) != "")
		"sit":
			return str(calls.get("sit_id", "")) != "" or not sim.talk_now(_my_side, "sit").is_empty() \
					or not sim.talk_now(_my_side, "speech").is_empty()
	return false


## Skip to full time asks first, and says what it keeps and drops (G11; GateOdds.skip_line).
func _ask_skip(q: int) -> void:
	var box := UiKit.modal_box(_over, 440.0, 0.0, _wash())
	var ov: Control = box["overlay"]
	ov.name = "SkipAsk"
	_over_break(ov)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Skip to full time?"))
	var note := UiKit.vbox(UiKit.Space.CLOSE)
	note.name = "SkipNote"
	for s in GateOdds.skip_line(q).split(". ", false):
		note.add_child(UiParts.point(UiKit.lbl(str(s).trim_suffix(".") + ".", UiKit.BODY, UiKit.TEXT)))
	v.add_child(note)
	var stay := UiKit.btn("Keep coaching", UiKit.BODY)
	stay.name = "SkipKeep"
	stay.pressed.connect(_close_top_break_sheet)
	var go := UiKit.btn("Skip to full time", UiKit.NAME, true)
	go.name = "SkipNow"
	go.pressed.connect(_on_skip)
	UiParts.foot(box["footer"], null, [stay, go], _pc_break)
	_break_sheets.append({"overlay": ov, "close": ov.queue_free})


## Puts a sheet opened from the break in the break's own place: over the oval when it is there, else
## over the whole window.
func _over_break(ov: Control) -> void:
	if _coach_overlay != null and is_instance_valid(_coach_overlay) and _coach_overlay.has_meta("docked"):
		_dock(ov)


## "Max Gawn" as "M. Gawn": a row has one line for two names.
static func _initial_name(full: String) -> String:
	var parts := full.split(" ", false, 1)
	return full if parts.size() < 2 else "%s. %s" % [parts[0].left(1), parts[1]]


## A name without its first word.
static func _surname(full: String) -> String:
	var parts := full.split(" ", false, 1)
	return full if parts.size() < 2 else parts[1]


## A call's answer as its row says it, from the calls as they stand.
func _call_answer(key: String, calls: Dictionary, c: Dictionary) -> String:
	var sim: MatchSim = c["sim"]
	var named := func(id: String, none: String) -> String:
		return none if id == "" else _initial_name(GameDB.player_display_name_by_id(id, none))
	match key:
		"plan":
			for g in _gameplans():
				if str(g[0]) == str(calls["gameplan"]):
					return str(g[1])
			return str(calls["gameplan"])
		"pep":
			for t in PEP_TALKS:
				if str(t[0]) == str(calls["pep"]):
					return str(t[1])
			return str(calls["pep"])
		"tag":
			if str(calls["tag_id"]) == "":
				return "No tag"
			var target: String = named.call(str(calls["tag_id"]), "their player")
			var who = (c["my_mids"] as Dictionary).get(str(calls["tagger_id"]), c["tagger"])
			return target if who == null else "%s, by %s" % [target, _initial_name(GameDB.player_display_name(who))]
		"def":
			return MatchNotes.defence_answer(str(calls["defence"]))
		"pt":
			# Each man with where he is played through.
			var who_through := PackedStringArray()
			for slot in MatchNotes.FOCUS_ORDER:
				if str(calls[slot]) != "":
					who_through.append("%s %s" % [named.call(str(calls[slot]), "our player"), str(JOB_WORDS[slot])])
			return ", ".join(who_through) if not who_through.is_empty() else "No one"
		"sit":
			var st := sim.talk_now(_my_side, "sit")
			var sat := "Nobody yet"
			if not st.is_empty():
				sat = "%s: %s" % [named.call(str(st["id"]), "our player"), str(TALK_WORDS[str(st["band"])])]
			elif str(calls.get("sit_id", "")) != "":
				sat = "%s, dice not rolled" % named.call(str(calls["sit_id"]), "our player")
			if sim.current_quarter != 3:
				return sat
			# Half time: the speech shares the row.
			var sp := sim.talk_now(_my_side, "speech")
			var spoke := "speech %s" % str(TALK_WORDS[str(sp["band"])]) if not sp.is_empty() else "no speech yet"
			return "%s; %s" % [sat, spoke]
	return ""


## A talk's outcome as a row says it (BreakTalks bands).
const TALK_WORDS := {"big": "a big lift", "lift": "a lift", "small": "a small lift",
		"none": "no change", "backfire": "it backfired"}


## The sit-down (BreakTalks): one of ours, once a break. Pick him, read the
## odds and the edge, then tap to roll; the dice land on the sim's roll.
func _sit_block(sim: MatchSim, calls: Dictionary) -> Control:
	var mine := _roster_side(_my_side).filter(func(r): return sim.talk_ok(_my_side, str(r["id"])))
	var sq: Squad = sim.squads[_my_side]
	var gc := BoxContainer.new()
	gc.name = "SitGainCost"
	var edge_box := UiKit.vbox(UiKit.Space.THIN)
	edge_box.name = "SitEdge"
	var gate := _gate_card([gc, edge_box])
	var go := UiKit.btn("Sit down", UiKit.NAME)
	go.name = "SitDown"
	go.custom_minimum_size = Vector2(0, 48)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var dice := TalkDice.new()
	dice.name = "SitDice"
	dice.edge = UiKit.label_ink()
	var said := UiKit.lbl("", UiKit.BODY, UiKit.TEXT, true)
	said.name = "SitResult"
	said.visible = false
	var sync := func(id: String) -> void:
		var who := _surname(GameDB.player_display_name_by_id(id, "")) if id != "" else ""
		_talk_edge_lines(edge_box, "sit", sq, sim.talk_edge(_my_side, "sit", id), sim.talk_trust(_my_side, id))
		edge_box.visible = id != ""
		gc.visible = id != ""
		gate.visible = id != ""
		if id != "":
			CallParts.fill_stakes(gc, "Sit", BreakTalks.gate_texts("sit", sim.talk_edge(_my_side, "sit", id), who),
					_names(), _stakes_beside())
		go.text = "Sit down with %s" % who if id != "" else "Pick a player first"
		go.disabled = id == "" or not sim.can_sit_down(_my_side)
	var pick := _player_choice("SitPicker", "Nobody", mine, _in_the_game(mine, 4), calls, "sit_id",
			"Sit down with", sync)
	var block := _call_block("Sit down with a player", pick)
	block.name = "SitBlock"
	var ask := UiKit.lbl("One player, once a break. Two dice say how it lands.", UiKit.BODY, UiKit.TEXT)
	ask.name = "SitQuestion"
	block.add_child(ask)
	block.move_child(ask, 1)
	for n in [gate, go, dice, said]:
		block.add_child(n)
	var finish := func(t: Dictionary, animate: bool) -> void:
		go.visible = false
		for b in pick.find_children("*", "Button", true, false):
			(b as Button).disabled = true
		var line := BreakTalks.result_line("sit", str(t["band"]), _surname(GameDB.player_display_name_by_id(str(t["id"]), "He")))
		var land := func() -> void:
			said.text = line
			said.visible = true
			if _break_refresh.is_valid():
				_break_refresh.call()
		if animate:
			dice.roll(t["dice"], land)
		else:
			dice.show_faces(t["dice"])
			land.call()
	go.pressed.connect(func():
		var t := sim.sit_down(_my_side, str(calls["sit_id"]))
		if not t.is_empty():
			finish.call(t, true))
	sync.call(str(calls["sit_id"]))
	var done := sim.talk_now(_my_side, "sit")
	if not done.is_empty():
		finish.call(done, false)
	return block


## A talk's gate on one card: its two sides, and where its edge on the dice comes from.
func _gate_card(parts: Array) -> PanelContainer:
	var card := UiKit.panel(UiKit.PANEL_ALT, UiKit.Space.ROOM)
	card.name = "TalkGate"
	var v := UiKit.vbox(UiKit.GAP)
	for i in parts.size():
		if i > 0:
			v.add_child(UiKit.rule())
		v.add_child(parts[i])
	card.add_child(v)
	return card


## The half-time speech (BreakTalks): the whole group, once, at half time.
func _speech_block(sim: MatchSim) -> Control:
	var sq: Squad = sim.squads[_my_side]
	var e := sim.talk_edge(_my_side, "speech")
	var block := UiKit.vbox(UiKit.GAP)
	block.name = "SpeechBlock"
	block.add_child(UiKit.rule())
	block.add_child(_call_heading("Half-time speech"))
	var ask := UiKit.lbl("The whole group, once, at half time. Two dice say how it lands.", UiKit.BODY, UiKit.TEXT)
	ask.name = "SpeechQuestion"
	block.add_child(ask)
	var gc := CallParts.stakes("SpeechGainCost", "Speech", BreakTalks.gate_texts("speech", e), _names(), _stakes_beside())
	var edge_box := UiKit.vbox(UiKit.Space.THIN)
	edge_box.name = "SpeechEdge"
	_talk_edge_lines(edge_box, "speech", sq, e, sim.talk_trust(_my_side))
	block.add_child(_gate_card([gc, edge_box]))
	var go := UiKit.btn("Give the speech", UiKit.NAME)
	go.name = "GiveSpeech"
	go.custom_minimum_size = Vector2(0, 48)
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	block.add_child(go)
	var dice := TalkDice.new()
	dice.name = "SpeechDice"
	dice.edge = UiKit.label_ink()
	block.add_child(dice)
	var said := UiKit.lbl("", UiKit.BODY, UiKit.TEXT, true)
	said.name = "SpeechResult"
	said.visible = false
	block.add_child(said)
	var finish := func(t: Dictionary, animate: bool) -> void:
		go.visible = false
		var land := func() -> void:
			said.text = BreakTalks.result_line("speech", str(t["band"]))
			said.visible = true
			if _break_refresh.is_valid():
				_break_refresh.call()
		if animate:
			dice.roll(t["dice"], land)
		else:
			dice.show_faces(t["dice"])
			land.call()
	go.pressed.connect(func():
		var t := sim.give_speech(_my_side)
		if not t.is_empty():
			finish.call(t, true))
	var done := sim.talk_now(_my_side, "speech")
	if not done.is_empty():
		finish.call(done, false)
	return block


## Where a talk's edge on the dice comes from, a point each under its total.
func _talk_edge_lines(box: VBoxContainer, kind: String, sq: Squad, e: int, trust: int) -> void:
	UiKit.clear(box)
	var head := UiKit.lbl("Edge on the dice: %+d" % e if e != 0 else "Edge on the dice: none", UiKit.SECONDARY, UiKit.TEXT, true)
	head.name = kind.capitalize() + "EdgeTotal"
	box.add_child(head)
	for l in BreakTalks.edge_lines(kind, sq.talk_manage, sq.talk_arch, trust):
		box.add_child(UiParts.point(UiKit.lbl(str(l), UiKit.SECONDARY, UiKit.TEXT)))


## The players a call's answer names (by id), so its row can ink a surname two
## clubs share ("McDonald on van Rooyen") from who he is, not from the word.
func _answer_ids(key: String, calls: Dictionary, c: Dictionary) -> Array:
	var sim: MatchSim = c["sim"]
	var ids: Array = []
	match key:
		"tag":
			ids = [str(calls["tag_id"]), str(calls["tagger_id"])]
		"def":
			ids = [str(calls["interceptor_id"]), str(calls["minder_id"])]
		"pt":
			for slot in MatchNotes.FOCUS_ORDER:
				ids.append(str(calls[slot]))
		"sit":
			ids = [str(calls.get("sit_id", ""))]
	return ids.filter(func(i): return str(i) != "")


## `_names()` with the surname of each of these players pinned to his own club:
## a surname both clubs carry is left plain by the index (a guess could be
## wrong), but a line that says which player it means can say whose he is. Two
## of them sharing one surname across the clubs stay plain.
func _names_named(ids: Array) -> Dictionary:
	var out := _names().duplicate()
	var seen := {}
	var clash := {}
	for id in ids:
		var code := _club_code_of(str(id))
		var sur := _surname(GameDB.player_display_name_by_id(str(id), ""))
		if code == "" or sur == "":
			continue
		if seen.has(sur) and str(seen[sur]) != code:
			clash[sur] = true
		seen[sur] = code
	for sur in seen:
		if not clash.has(sur):
			out[sur] = seen[sur]
	return out


## The club (code) a player of this match plays for, "" if he is in neither side.
func _club_code_of(id: String) -> String:
	for side in [0, 1]:
		for r in _roster_side(side):
			if str(r.get("id", "")) == id:
				return str(_res["home"] if side == 0 else _res["away"])
	return ""


## The fact beside the tag: their busiest midfielder so far ("" before anyone
## has had the ball). A fact, never a suggestion.
func _tag_fact_line(sim: MatchSim) -> String:
	var busiest := _busiest_mid(sim)
	if busiest.is_empty():
		return ""
	var most := int(busiest["disposals"])
	return "%s has had %d disposal%s, the most of their midfielders." % [
			str(busiest["name"]), most, "" if most == 1 else "s"]


## Their busiest midfielder so far, {name, disposals}; {} before anyone has had the ball.
func _busiest_mid(sim: MatchSim) -> Dictionary:
	var top := {}
	var most := 0
	for r in _roster_side(1 - _my_side):
		if not _taggable_now(sim, r) or not _listed_midfielder(sim, r):
			continue
		var st: Dictionary = (_res.get("players", {}) as Dictionary).get(str(r["id"]), {})
		var n := int(float(st.get("disposals", 0.0)))
		if n > most:
			most = n
			top = {"name": GameDB.player_display_name(r), "disposals": n, "id": str(r["id"])}
	return top


## A sheet over the break: one call, who tags, Best so far or what our calls did, with Done.
## Its parts are the break's own blocks, lent to the sheet and handed back to
## `home` when it closes, so a pick made here is the pick the quarter starts
## with. Back closes the top sheet (handle_back). On a phone it takes the break's own room, Done
## at the thumb's end, so opening a call and closing it never shifts the screen; on a PC it is as
## tall as what it holds.
func _open_break_sheet(node_name: String, title: String, parts: Array, home: Node) -> void:
	var box := UiKit.modal_box(_over, 640.0, 0.0, _wash(), false, not _pc_break)
	var ov: Control = box["overlay"]
	ov.name = "CallSheet_" + node_name
	_over_break(ov)
	# The break behind a sheet is out of sight: nothing of it reads, or shows
	# half-cut, past the sheet's edge.
	(ov as ColorRect).color = Color(UiKit.BG, 1.0)
	var v: VBoxContainer = box["body"]
	if title != "":
		var t := UiKit.sheet_title(title)
		t.name = "CallSheetTitle"
		v.add_child(t)
	for p in parts:
		if p == null or not is_instance_valid(p):
			continue
		if (p as Node).get_parent() != null:
			(p as Node).get_parent().remove_child(p)
		v.add_child(p)
	var done := UiKit.btn("Send them back out" if node_name == "pep" else "Done", UiKit.HEADING, true)
	done.name = "CallDone"
	done.custom_minimum_size = Vector2(0, 48)
	done.pressed.connect(_close_top_break_sheet)
	box["footer"].add_child(done)
	UiKit.edge_fade(v.get_parent() as ScrollContainer)
	_break_sheets.append({"overlay": ov, "close": _best_close(parts, home, ov)})


## A club-colour button on a sheet washed in a club colour needs an edge, and
## a fill that stands off the sheet: the club colour lifted until it reads
## 3:1 or better against the panel (never a dark purple on dark purple).
func _club_fill_button(done: Button) -> void:
	var lead := UiKit.team_colour()
	var fill := lead
	var v_up := lead.v
	for i in 20:
		if UiKit.contrast(fill, UiKit.tinted("sheet", lead)) >= 3.0:
			break
		v_up = minf(1.0, v_up + 0.05)
		fill = Color.from_hsv(lead.h, lead.s, v_up)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var sb := done.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		sb.bg_color = fill if state == "normal" else (fill.lightened(0.08) if state == "hover" else fill.darkened(0.08))
		sb.set_border_width_all(2)
		sb.border_color = Color(UiKit.TEXT, 0.55)
		done.add_theme_stylebox_override(state, sb)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		done.add_theme_color_override(k, Color.WHITE if UiKit.contrast(fill, Color.WHITE) >= UiKit.contrast(fill, Color("161512")) else Color("161512"))


## Closing a break sheet hands its parts back to the break they came from.
func _best_close(parts: Array, home: Node, ov: Control) -> Callable:
	return func() -> void:
		for p in parts:
			if p == null or not is_instance_valid(p):
				continue
			if (p as Node).get_parent() != null:
				(p as Node).get_parent().remove_child(p)
			if is_instance_valid(home):
				home.add_child(p)
		ov.queue_free()
		if _break_refresh.is_valid():
			_break_refresh.call()


## Closes the top call sheet.
func _close_top_break_sheet() -> void:
	if _break_sheets.is_empty():
		return
	var s: Dictionary = _break_sheets.pop_back()
	if is_instance_valid(s["overlay"]):
		(s["close"] as Callable).call()


## Closes every call sheet.
func _close_break_sheets() -> void:
	while not _break_sheets.is_empty():
		_close_top_break_sheet()


## A landscape PC window wide enough for the break sheet's columns (the
## Large and TV screen sizes included).
func _wide_break() -> bool:
	var w := UiKit.view_width(self)
	return ScreenLayout.roomy(w, UiKit.view_height(self))


## The quarter just played: what stood out, what they ran, how your calls
## and your tag came off. Facts only.
func _quarter_view(q: int) -> Control:
	var v := UiKit.vbox(UiKit.Space.CLOSE)
	v.name = "QuarterFacts"
	# The few things that stood out, readable in a glance: no more than
	# three, their plan kept (it is what the next quarter's calls answer).
	# Moments already played out in the feed are not replayed here; the
	# ones that carry on are under "What our calls did".
	# A figure the bars over them show is not said again in words.
	var lines: Array = MatchNotes.quarter_facts(_res, _my_side, q, _break_answers(),
			["clearances", "inside50"] if _shows_quarter_bars() else [])
	# A break the weather turns at leads with the turn (row 160): it takes one of
	# the facts' places, so the break keeps its height on a phone.
	var room := MatchNotes.MAX_FACTS
	var sim: MatchSim = GameState.pending_sim
	if sim != null and not sim.weather_turn_now().is_empty():
		room -= 1
	lines = lines.slice(0, room)
	var opp_last := _opp_last_plan()
	var rival_at := -1
	if opp_last != "":
		lines = lines.slice(0, room - 1)
		# What they played, their answer to yours, their mood (RivalRead).
		rival_at = lines.size()
		lines.append(RivalRead.break_line(GameState.pending_sim, _my_side))
	if lines.is_empty():
		lines.append("An even quarter.")
	var theirs: Color = UiKit.club_ink_pair(str(_res["home"]), str(_res["away"]))[1 - _my_side]
	for i in lines.size():
		var row := UiParts.point(_say(str(lines[i]), UiKit.BODY, UiKit.TEXT), theirs if i == rival_at else UiKit.AUTO_COLOUR)
		if i == rival_at:
			row.set_meta("rival", true)
		v.add_child(row)
	return v


## A phone's break fits its sheet whatever the quarter threw up. Each fact can
## run to two lines; when together they would push the page into scrolling,
## the last ones give up their place, as a weather turn takes one (row 160).
## Their plan (the rival's line) and the first fact always stay.
func _fit_break_facts(facts: Control) -> void:
	for i in range(2):
		await get_tree().process_frame
	while is_instance_valid(facts):
		var sc: Node = facts.get_parent()
		while sc != null and not (sc is ScrollContainer):
			sc = sc.get_parent()
		if sc == null:
			return
		var body: Control = null
		for ch in sc.get_children():
			if ch is Control and not (ch is ScrollBar):
				body = ch
				break
		if body == null or body.get_combined_minimum_size().y <= (sc as Control).size.y + 1.0:
			return
		var drop: Control = null
		var kept := 0
		for ch in facts.get_children():
			if (ch as Control).visible and not ch.has_meta("rival"):
				kept += 1
				drop = ch
		if kept <= 1:
			return
		drop.visible = false
		for i in range(2):
			await get_tree().process_frame


## What a call can do about each of their players now: the defender on a key
## forward, your tag, or a midfielder you could tag (only with a midfielder
## of yours on the ground to send). Facts for the break, never advice.
func _break_answers() -> Dictionary:
	var out := {}
	var sim: MatchSim = GameState.pending_sim
	if sim == null:
		return out
	var tagger = sim.tagger_of(_my_side)
	if tagger != null:
		var tag_id := str((sim.tactics[_my_side] as Dictionary).get("tag_id", ""))
		for r in _roster_side(1 - _my_side):
			if not _taggable_now(sim, r):
				continue
			var id := str(r["id"])
			out[id] = {"kind": "tagged", "who": GameDB.player_display_name(tagger)} if id == tag_id 					else {"kind": "tag"}
	return out


## A line's first word that _break_line lower-cases when it joins the line on.
const _BREAK_LOWER := ["Our", "Their", "He", "With", "No", "Nobody", "Nothing", "Never", "For", "To", "On",
		"Anyone", "The", "When"]


## The break sheet holds every call at once and must fit without scrolling
## (director's no-scroll ruling), so a gate's effects, one a line on the call
## cards (style guide 5.1), run on one line here, parted by " · ". A bracketed
## line ("(X% for a list that suits it)") rides on the line before it.
static func _break_line(text: String) -> String:
	var parts := text.replace("\n(", " (").split("\n", false)
	for i in range(1, parts.size()):
		var first := str(parts[i]).get_slice(" ", 0)
		if first in _BREAK_LOWER:
			parts[i] = str(parts[i]).substr(0, 1).to_lower() + str(parts[i]).substr(1)
	return " · ".join(parts)


## A "Gain:" / "Consequence:" style row: the marker bold, the sentence beside it, both
## in full ink (the card-stakes pattern).
func _plan_row(mark: String, text: String, node_name: String, traits := false, size := UiKit.SECONDARY) -> Control:
	var item := UiKit.hbox(UiKit.Space.CLOSE)
	item.name = node_name
	var mk := UiKit.lbl(mark, size, UiKit.stake_ink(mark), true)
	mk.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	mk.autowrap_mode = TextServer.AUTOWRAP_OFF
	item.add_child(mk)
	# Trait names here explain themselves on a tap (TraitLink).
	var l: Control = TraitLink.line(text, size, UiKit.TEXT) if traits else _say(text, size, UiKit.TEXT)
	l.name = "Text"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item.add_child(l)
	return item


## The calls so far this match, one line a quarter played, under a call's words:
## "Q1  Demons: High Press  ·  Crows: Attack Corridor". Game plans are
## shown for both clubs (the break already tells you theirs). Pep talks and
## rotations of the other club are hidden from the coach, so those show only
## yours. Nothing before the first bounce.
func _calls_record(kind: String) -> Control:
	var hist: Array = GameState.pending_sim.tactics_history
	if hist.is_empty():
		return null
	var inks := UiKit.club_ink_pair(str(_res["home"]), str(_res["away"]))
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.name = "CallsRecord_" + kind
	v.add_child(UiKit.spacer(UiKit.Space.CLOSE))
	v.add_child(UiKit.subhead("Calls so far"))
	for e in hist:
		var plans: Array = e["plans"]
		var side_words := func(side: int) -> String:
			if kind == "gameplan":
				return CoachReport.plan_label(str((plans[side] as Dictionary).get("gameplan", "balanced")), side == _my_side)
			return CoachReport.pep_label(str((plans[side] as Dictionary).get("pep", "steady")))
		var sides: Array = [_my_side, 1 - _my_side] if kind == "gameplan" else [_my_side]
		var row := HFlowContainer.new()
		row.add_theme_constant_override("h_separation", 0)
		row.name = "CallsRecordRow_Q%d" % int(e["quarter"])
		var qn := UiKit.lbl("Q%d  " % int(e["quarter"]), UiKit.SECONDARY, UiKit.TEXT, true)
		qn.autowrap_mode = TextServer.AUTOWRAP_OFF
		row.add_child(qn)
		for i in range(sides.size()):
			var side: int = sides[i]
			var code := str((sim_squad_code(side)))
			if i > 0:
				var dot := UiKit.lbl("  ·  ", UiKit.SECONDARY, UiKit.TEXT)
				dot.autowrap_mode = TextServer.AUTOWRAP_OFF
				row.add_child(dot)
			# The club in its own ink, both clubs alike (director A1, 2026-10-14), and
			# named in full as the break's title names it (Fremantle, not Dockers).
			var who := GameDB.club_name(code) + ": " if kind == "gameplan" else GameDB.club_short(code) + " call: "
			var nm := UiKit.lbl(who, UiKit.SECONDARY, UiKit.club_name_colour(inks[side]), true)
			nm.name = "ClubName%d" % i
			nm.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(nm)
			var w := UiKit.lbl(str(side_words.call(side)), UiKit.SECONDARY, UiKit.TEXT)
			w.name = "CallWords%d" % i
			w.autowrap_mode = TextServer.AUTOWRAP_OFF
			row.add_child(w)
		v.add_child(row)
	return v


## A side's squad code in the pending match.
func sim_squad_code(side: int) -> String:
	return str((GameState.pending_sim.squads[side] as Squad).code)


## The opposition's plan in the quarter just played ("" before the bounce).
func _opp_last_plan() -> String:
	var hist: Array = GameState.pending_sim.tactics_history
	if hist.is_empty():
		return ""
	return str(((hist[hist.size() - 1]["plans"] as Array)[1 - _my_side] as Dictionary).get("gameplan", "balanced"))


## "What our calls did" for quarter `q` (0 = the whole match): what each cause was
## worth in expected points, the moments and how they came off, and the tag.
func _calls_view(q: int) -> Control:
	var v := UiKit.vbox(UiKit.Space.THIN)
	v.name = "CallsReadout"
	var snaps: Array = _res.get("quarter_teams", [])
	var now: Array = _res.get("impact", [{}, {}])
	var before: Array = [{}, {}]
	if q > 0 and snaps.size() >= q:
		now = (snaps[q - 1] as Dictionary).get("impact", now)
		if q >= 2:
			before = (snaps[q - 2] as Dictionary).get("impact", [{}, {}])
	v.add_child(UiKit.section("What our calls did" + (" in Q%d" % q if q > 0 else "")))
	var lines := CoachReport.impact_lines(now, before, _my_side, 0.3)
	if not lines.is_empty():
		var wnote := UiKit.lbl(MatchNotes.CALLS_WORTH_NOTE, UiKit.SMALL, UiKit.MUTED)
		wnote.name = "CallsWorthNote"
		wnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(wnote)
	# Each cause beside what it was worth (director, 2026-10-14: a figure at the far
	# end of the row "divorces the number from the source").
	var worth := GridContainer.new()
	worth.name = "CallsWorth"
	worth.columns = 2
	worth.add_theme_constant_override("h_separation", UiKit.Space.GUTTER)
	worth.add_theme_constant_override("v_separation", UiKit.Space.THIN)
	worth.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	for l in lines.slice(0, 5):
		var pts := float(l["pts"])
		worth.add_child(UiKit.line(str(l["label"]), UiKit.SECONDARY, UiKit.TEXT))
		worth.add_child(UiKit.line("%+.1f pts" % pts, UiKit.SECONDARY, UiKit.GOOD if pts > 0 else UiKit.BAD, true))
	if worth.get_child_count() > 0:
		v.add_child(worth)
	# The calls, a quarter at a time.
	var moments: Array = _res.get("moments", [])
	var last_q := -1
	for m in moments:
		if q > 0 and int(m.get("q", 0)) != q:
			continue
		var mq := int(m["q"])
		if q == 0 and mq != last_q:
			last_q = mq
			var qh := UiKit.lbl("Q%d" % mq if mq <= 4 else "Extra time", UiKit.SMALL, UiKit.MUTED, true)
			qh.name = "CallsQuarter_%d" % mq
			v.add_child(UiKit.spacer(UiKit.Space.TIGHT))
			v.add_child(qh)
		var clock := _clock_text(mq, int(m["min"]))
		if q == 0:
			clock = clock.substr(clock.find(" ") + 1) if clock.contains(" ") else clock
		var l2 := _say("%s  %s: %s. %s" % [clock,
				str(m.get("title", "")), str(m.get("choice_label", "")), str(m.get("outcome", ""))],
				UiKit.SMALL, UiKit.EMPH if int(m.get("points", 0)) >= 6 else UiKit.TEXT)
		l2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(l2)
	var tag_line := _tag_line(q)
	if tag_line != "":
		v.add_child(_say(tag_line, UiKit.SMALL, UiKit.TEXT))
	if lines.is_empty() and v.get_child_count() == 1:
		v.add_child(UiKit.lbl("An even quarter. None of our calls shifted the margin by a point.", UiKit.SMALL, UiKit.MUTED))
	return v


## How your tag went in quarter q (or the match): the tagged player's line.
func _tag_line(q: int) -> String:
	var hist: Array = _res.get("tactics_history", [])
	var snaps: Array = _res.get("quarter_teams", [])
	var tag_id := ""
	for h in hist:
		if q > 0 and int(h.get("quarter", 0)) != q:
			continue
		var t := str(((h["plans"] as Array)[_my_side] as Dictionary).get("tag_id", ""))
		if t != "":
			tag_id = t
	if tag_id == "":
		return ""
	var d := 0.0
	var g := 0.0
	if q > 0 and snaps.size() >= q:
		var now: Dictionary = ((snaps[q - 1] as Dictionary)["players"] as Dictionary).get(tag_id, {})
		var was: Dictionary = {}
		if q >= 2:
			was = ((snaps[q - 2] as Dictionary)["players"] as Dictionary).get(tag_id, {})
		d = float(now.get("disposals", 0.0)) - float(was.get("disposals", 0.0))
		g = float(now.get("goals", 0.0)) - float(was.get("goals", 0.0))
	else:
		var st: Dictionary = (_res.get("players", {}) as Dictionary).get(tag_id, {})
		d = float(st.get("disposals", 0.0))
		g = float(st.get("goals", 0.0))
	return "Our tag on %s: %d disposal%s, %d goal%s." % [
			GameDB.player_display_name_by_id(tag_id, "their player"), int(d), "" if int(d) == 1 else "s",
			int(g), "" if int(g) == 1 else "s"]


## Legs in words: how both midfields are going, and who is running on empty.
func _legs_view() -> Control:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = "LegsView"
	var pic := CallParts.icon("legs", 18, UiKit.TEXT)
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(pic)
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	v.add_child(UiKit.lbl(MatchNotes.legs_line(_group_energy(_my_side), _group_energy(1 - _my_side),
			_opp_legs_reason()), UiKit.SECONDARY, UiKit.TEXT))
	var cooked := MatchNotes.cooked(GameState.pending_sim.legs(_my_side))
	if not cooked.is_empty():
		v.add_child(_say("Running on empty: %s." % ", ".join(cooked), UiKit.SECONDARY, UiKit.TEXT))
	return h


## Why their legs are going (RivalRead.legs_reason): the plans and fire-ups
## that cost them legs, when their calls cost more than yours. "" otherwise.
func _opp_legs_reason() -> String:
	var sim: MatchSim = GameState.pending_sim
	return RivalRead.legs_reason(RivalRead.calls_of(sim, 1 - _my_side), RivalRead.calls_of(sim, _my_side))


## The average energy of a side's midfielders and rucks on the ground.
func _group_energy(side: int) -> float:
	var total := 0.0
	var n := 0
	for r in GameState.pending_sim.legs(side):
		if bool(r["on"]) and (str(r["role"]) == "MID" or str(r["role"]) == "RUCK"):
			total += float(r["energy"])
			n += 1
	return total / float(maxi(1, n))


# ---------------------------------------------------------------------------
# Match moments
# ---------------------------------------------------------------------------
## Pauses for a match moment: a scene when vignettes are on and it has one,
## else a card with the clock, title, facts, text and choices.
func _show_moment() -> void:
	_close_moment()
	_pitch.pause()
	var m: Dictionary = GameState.pending_sim.pending_moment
	# The late centre ball-up call, and the run of goals against (row 14), both
	# put to the coach over a centre ball-up.
	var bounce := str(m.get("kind", "")) == "bounce" or bool(m.get("moves", false))
	if bounce and GameState.vignettes_on():
		_show_bounce_moment(m)
		return
	# Row 13: every other call with a scene is a scene too.
	if GameState.vignettes_on() and DecisionVignette.has_scene(str(m.get("kind", ""))):
		_show_bounce_moment(m)
		return
	# Sized for its few lines, not the whole phone.
	var box := UiKit.modal_box(_over, 560.0, 440.0, _wash())
	_moment_overlay = box["overlay"]
	_moment_overlay.name = "MomentCard"
	_dock(_moment_overlay)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.lbl("Coach's call  ·  %s" % _clock_text(int(m.get("q", 1)), int(m.get("min", 0))),
			UiKit.SMALL, UiKit.MUTED))
	var title := UiKit.sheet_title(str(m.get("title", "")))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(title)
	if bounce and not bool(m.get("moves", false)):
		# Vignettes off: the centre ball-up call without its scene, the same
		# facts the scene would have put over it.
		for f in StoppageVignette.call_facts(GameState.pending_sim, _my_side):
			var fl := _say(str(f), UiKit.BODY, UiKit.TEXT, true)
			fl.name = "BounceFact"
			fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(fl)
	var text := _say(str(m.get("text", "")), 14, UiKit.TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(text)
	var options: Array = m.get("options", [])
	for i in range(options.size()):
		var o: Dictionary = options[i]
		# Every choice stands equal: no filled first button that reads as the
		# recommended one (director's PC playtest, 2026-10-07).
		var b := UiKit.btn(str(o.get("label", "")), UiKit.BODY, false)
		b.name = "Moment_%d" % i
		b.custom_minimum_size = Vector2(0, 46)
		b.pressed.connect(_on_moment_choice.bind(i))
		v.add_child(b)
		_moment_lines(v, o)


## The late centre-bounce call as a scene (ARD-M8-007 prototype): the match
## cuts to a close-up of that stoppage, the players set up, the ball goes up
## and it freezes; the call slides up over the frozen scene; the choice cuts
## back to the match. The options and what they do are MatchSim's; the scene
## only shows the state of the match.
func _show_bounce_moment(m: Dictionary) -> void:
	var overlay := UiKit.cover(_over)
	overlay.color = Color(0, 0, 0, 0)
	overlay.name = "MomentCard"
	overlay.set_meta("scene", true)
	_moment_overlay = overlay
	_dock(overlay)
	var vignette: StoppageVignette
	if str(m.get("kind", "")) == "bounce" or bool(m.get("moves", false)):
		vignette = StoppageVignette.new()
		vignette.name = "StoppageVignette"
	else:
		vignette = DecisionVignette.new()
		vignette.name = "DecisionVignette"
	overlay.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.clip_contents = true   # its stand and light towers stay off the scoreboard
	# A scene that takes the score is handed the one the scoreboard shows, so the
	# two never disagree while the oval catches up with the sim.
	var shown := {"goals": _shown_goals.duplicate(), "behinds": _shown_behinds.duplicate()}
	vignette.live_spots = _live_spots()
	if vignette is DecisionVignette:
		(vignette as DecisionVignette).setup_decision(GameState.pending_sim, _my_side, m, shown)
	else:
		vignette.setup(GameState.pending_sim, _my_side, str(m.get("title", "")), shown)
	# The call, held below the screen until the scene freezes.
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(margin)
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hold := UiKit.vbox(0)
	hold.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hold)
	var spacer := Control.new()
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hold.add_child(spacer)
	var panel := UiKit.panel(UiKit.PANEL, UiKit.Space.LOOSE)
	panel.name = "BounceCall"
	hold.add_child(panel)
	var call := UiKit.vbox(UiKit.Space.CLOSE)
	panel.add_child(call)
	# The run-of-goals call is about the goals, not the stoppages: no ruck line.
	for f in ([] if bool(m.get("moves", false)) else vignette.facts):
		var fl := _say(str(f), UiKit.BODY, UiKit.TEXT, true)
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		call.add_child(fl)
	var text := _say(str(m.get("text", "")), UiKit.SMALL, UiKit.MUTED)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	call.add_child(text)
	var buttons: Array = []
	var options: Array = m.get("options", [])
	# A PC's call sits over the oval's place, wider than it is tall: its choices stand
	# side by side, each over its own gain and cost, so the call is a low band and
	# the scene shows above it. A phone stacks them, as ever.
	var across: HBoxContainer = null
	if _pc and options.size() > 1:
		across = UiKit.hbox(UiKit.Space.PAD)
		across.name = "MomentOptions"
		call.add_child(across)
	for i in range(options.size()):
		var o: Dictionary = options[i]
		var into: Container = call
		if across != null:
			into = UiKit.vbox(UiKit.Space.CLOSE)
			into.name = "MomentOption_%d" % i
			into.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			across.add_child(into)
		# Every choice stands equal: no filled first button that reads as the
		# recommended one (director's PC playtest, 2026-10-07).
		var b := UiKit.btn(str(o.get("label", "")), UiKit.BODY, false)
		b.name = "Moment_%d" % i
		b.custom_minimum_size = Vector2(0, 46)
		b.disabled = true
		b.pressed.connect(_on_moment_choice.bind(i))
		into.add_child(b)
		buttons.append(b)
		_moment_lines(into, o)
	panel.modulate.a = 0.0
	# The scene keeps its men above the call: it is told the call's height once the
	# call is up, and again whenever the laid-out panel changes height (its wrapped
	# lines settle a frame or two after it is first shown).
	var call_up := [false]
	var tell_room := func() -> void:
		if call_up[0] and is_instance_valid(vignette) and is_instance_valid(panel):
			vignette.call_room = panel.size.y
	panel.resized.connect(tell_room)
	margin.add_theme_constant_override("margin_bottom", -600)
	vignette.ready_for_call.connect(func() -> void:
		for b in buttons:
			if is_instance_valid(b):
				b.disabled = false
		if not is_instance_valid(margin):
			return
		panel.modulate.a = 1.0
		call_up[0] = true
		tell_room.call()
		# With Reduced motion the call is simply up; otherwise it rises into place.
		if not UiKit.motion_on():
			margin.add_theme_constant_override("margin_bottom", 0)
			return
		Feel.moved.append("call")
		var tw := margin.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_method(func(v: float) -> void: margin.add_theme_constant_override("margin_bottom", int(v)),
				-600.0, 0.0, 0.3))


## Under a call's choice: what it does for you and what it costs, sized
## (GateOdds; "gain" and "cost" on the option), or its one line of words.
func _moment_lines(to: Container, o: Dictionary) -> void:
	if o.has("gain"):
		# The break's look: "Gain:" and "Consequence:" in the label ink, the line in body
		# text, at the card's small size so the men stay in view above it.
		# Its two lines held tight together, one block under its button.
		var pair := UiKit.vbox(0)
		pair.name = "MomentOdds"
		to.add_child(pair)
		for f in [["gain", "MomentGain"], ["cost", "MomentCost"]]:
			var line := str(o[f[0]])
			var cut := line.find(": ")
			pair.add_child(_plan_row(line.substr(0, cut + 1) if cut > 0 else "", line.substr(cut + 2) if cut > 0 else line, str(f[1]), false, UiKit.SMALL))
		return
	var d := UiKit.lbl(str(o.get("detail", "")), UiKit.SMALL, UiKit.MUTED)
	d.name = "MomentDetail"
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	to.add_child(d)


## Closes the moment, resolves the pick and plays on.
func _on_moment_choice(i: int) -> void:
	_close_moment()
	var sim: MatchSim = GameState.pending_sim
	if sim == null or sim.pending_moment.is_empty():
		return
	# The call and how it came off reach the feed as the "moment" event,
	# when play reaches it.
	sim.resolve_moment(i)
	_advance_segment()


## A call's heading on the break: bold, in the text colour rather than
## muted, so it reads at a glance (director, 2026-10-11); the lines under it
## stay regular.
func _call_heading(label: String) -> Label:
	# The call's name owns the choices under it: name weight in your club's ink (STYLE-03).
	var l := UiKit.lbl(label, UiKit.NAME, UiKit.label_ink(), true)
	l.name = "CallHeading"
	return l


## A call and its choices, heading above.
func _call_block(label: String, control: Control) -> Control:
	var v := UiKit.vbox(UiKit.GAP)
	v.add_child(_call_heading(label))
	v.add_child(control)
	return v


## One tap picks one (UiKit.choice_grid); the key lands in calls[field]
## and on_change(key) runs.
func _choice_grid(node_name: String, options: Array, calls: Dictionary, field: String, columns: int,
		on_change: Callable = Callable()) -> Control:
	var grid_box := [null]
	var grid := UiKit.choice_grid(node_name, options, str(calls[field]), columns, func(key: String):
		calls[field] = key
		_ink_choices(grid_box[0])
		if on_change.is_valid():
			on_change.call(key)
		if _break_refresh.is_valid():
			_break_refresh.call())
	grid_box[0] = grid
	_ink_choices(grid)
	return grid


## The choices of a call are what the coach is deciding between: every one
## reads at body-text strength, and only the chosen one is outlined (lead's QC,
## 2026-10-14: the names not chosen read as faint grey; design bible, second
## pillar: nothing he decides on sits in grey). UiKit.paint_choice greys the
## rest for the screens where the rest can be skipped; not here.
func _ink_choices(grid: Node) -> void:
	if grid == null or not is_instance_valid(grid):
		return
	for b in grid.get_children():
		if b is Button:
			(b as Button).add_theme_color_override("font_color", UiKit.TEXT)


## A player call: "none", the few in the game so far, whoever is chosen,
## and "Other player..." for everyone in `roster` (the caller's choice: the
## whole side for a tag, only forwards for their loose defender). Nobody in
## it is left out; the list is just ordered.
## `detail` (optional): player, wide -> the lines under his name on his card
## ("" for none); wide is the list sheet's one-line form. `card` (optional) builds each man's
## card itself (_dress_tagger_card). `line` (optional): player -> what his card says under his
## name, longest form first; without it, what he has done so far.
func _player_choice(node_name: String, none_label: String, roster: Array, first: Array,
		calls: Dictionary, field: String, sheet_title: String, on_change: Callable = Callable(),
		detail: Callable = Callable(), card: Callable = Callable(), other_label := "Other player…",
		rest_only := false, line: Callable = Callable()) -> Control:
	var box := UiKit.vbox(0)
	box.name = node_name
	var rebuild := func(self_ref: Callable) -> void:
		UiKit.clear(box)
		var men := first.duplicate()
		var cur := str(calls[field])
		if cur != "" and not men.any(func(r): return str(r["id"]) == cur):
			men += roster.filter(func(r): return str(r["id"]) == cur)
		var grid: GridContainer
		if card.is_valid():
			var shown := [["", none_label]]
			for r in men:
				shown.append([str(r["id"]), _card_text(r, detail)])
			grid = _choice_grid(node_name + "Grid", shown, calls, field, 1, on_change)
		else:
			grid = _men_grid(node_name + "Grid", none_label, men, calls, field, on_change, line)
		box.add_child(grid)
		# rest_only: the list behind the button is who is not already a button
		# here, and with nobody left there is no button.
		var listed: Array = roster
		if rest_only:
			listed = roster.filter(func(r): return not men.any(func(m): return str(m["id"]) == str(r["id"])))
		var other: Button = null
		if not (rest_only and listed.is_empty()):
			other = UiKit.btn(other_label, UiKit.BODY)
			other.name = node_name + "Other"
			other.custom_minimum_size = Vector2(0, 44)
			other.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			other.pressed.connect(func():
				_player_sheet(sheet_title, listed, str(calls[field]), detail, func(id: String):
					calls[field] = id
					if on_change.is_valid():
						on_change.call(id)
					self_ref.call(self_ref)
					if _break_refresh.is_valid():
						_break_refresh.call()))
			grid.add_child(other)
		if card.is_valid():
			# Cards set their own facts (_dress_tagger_card): one man to a
			# row, the column's full width, so his facts never wrap a word to a
			# line (A2); "Other player..." last.
			for gb in grid.get_children().duplicate():
				if gb is Button and gb != other:
					card.call(gb, str(gb.name).trim_prefix(node_name + "Grid_"))
	rebuild.call(rebuild)
	return box


## The men a call can go to as cards, `none_label` first: one tap picks one, its key lands in
## calls[field] and on_change(key) runs.
func _men_grid(node_name: String, none_label: String, men: Array, calls: Dictionary, field: String,
		on_change: Callable, line: Callable) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.columns = 1 if UiKit.text_scale > 1.15 and not _pc_break else 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	var cards := {}
	cards[""] = _man_card(node_name + "_", {}, PackedStringArray([none_label]))
	for r in men:
		var id := str(r["id"])
		cards[id] = _man_card(node_name + "_" + id, r, line.call(r) if line.is_valid() else _game_forms(r))
	var paint := func() -> void:
		for k in cards:
			CallParts.paint_option(cards[k], str(k) == str(calls[field]))
	for k in cards:
		var key := str(k)
		(cards[k] as Button).pressed.connect(func():
			calls[field] = key
			paint.call()
			if on_change.is_valid():
				on_change.call(key)
			if _break_refresh.is_valid():
				_break_refresh.call())
		grid.add_child(cards[k])
	paint.call()
	return grid


## One man a call can go to: his number in his club's ink, his name in bold and a line about him
## under it (`forms`, longest first). With no man, the words alone ("No tag").
func _man_card(node_name: String, r: Dictionary, forms: PackedStringArray) -> UiParts.RowButton:
	var b := UiParts.RowButton.new()
	b.name = node_name
	b.least = 48.0
	b.inset(UiKit.Space.TIGHT if not r.is_empty() else UiKit.Space.ROOM, UiKit.GAP, UiKit.Space.THIN)
	b.row.add_theme_constant_override("separation", UiKit.GAP)
	var who := UiKit.vbox(0)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.alignment = BoxContainer.ALIGNMENT_CENTER
	if r.is_empty():
		who.add_child(UiKit.fit_line(forms, UiKit.BODY, UiKit.TEXT, true))
	else:
		var inks := UiKit.club_ink_pair(str(_res["home"]), str(_res["away"]))
		b.row.add_child(UiParts.guernsey(int(r.get("num", 0)),
				inks[0 if _club_code_of(str(r["id"])) == str(_res["home"]) else 1], UiKit.HEADING))
		who.add_child(UiKit.person_line(_short_name(r), UiKit.BODY))
		who.add_child(UiKit.fit_line(forms, UiKit.SECONDARY, UiKit.TEXT))
	b.row.add_child(who)
	for n in b.find_children("*", "Control", true, false):
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	return b


## What a man has done in the match so far, longest form first ("1 goal, 9 disposals"); before
## anyone has played, how good he is.
func _game_forms(r: Dictionary) -> PackedStringArray:
	if GameState.pending_sim == null or GameState.pending_sim.current_quarter <= 1:
		return PackedStringArray(["%d overall" % int(r.get("overall", 0))])
	var bits := MatchNotes.game_line((_res.get("players", {}) as Dictionary).get(str(r["id"]), {})).split(", ")
	var out := PackedStringArray()
	for n in range(bits.size(), 0, -1):
		out.append(", ".join(bits.slice(0, n)))
	return out


## What a man has had of the ball so far and what he usually gets, longest form first.
func _touch_forms(r: Dictionary, usual: int) -> PackedStringArray:
	if GameState.pending_sim == null or GameState.pending_sim.current_quarter <= 1:
		return PackedStringArray(["Usually %d touches" % usual, "Usually %d" % usual])
	var n := int(float(((_res.get("players", {}) as Dictionary).get(str(r["id"]), {}) as Dictionary).get("disposals", 0.0)))
	return PackedStringArray(["%d touches so far, usually %d" % [n, usual], "%d so far, usually %d" % [n, usual],
			"%d now, usually %d" % [n, usual]])


## A call whose options each carry what they gain and what they cost: a card to a row, the whole
## card the tap. `options` is [[key, words], ...] and `sides` gives a key's [gain, cost]. The picked card's
## two sides are named `note`, the others' `note`_<key>.
func _option_cards(node_name: String, options: Array, calls: Dictionary, field: String, sides: Callable,
		note: String, prefix: String, on_change: Callable = Callable()) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.columns = 1
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	var cards := {}
	for o in options:
		var key := str(o[0])
		var two := CallParts.stakes("%s_%s" % [note, key], prefix, sides.call(key), _names(), _stakes_beside())
		cards[key] = [CallParts.option("%s_%s" % [node_name, key], str(o[1]), two), two]
		grid.add_child(cards[key][0])
	var paint := func() -> void:
		for k in cards:
			var on: bool = str(k) == str(calls[field])
			(cards[k][1] as Node).name = note if on else "%s_%s" % [note, k]
			CallParts.paint_option(cards[k][0], on)
	for k in cards:
		var key := str(k)
		(cards[k][0] as Button).pressed.connect(func():
			calls[field] = key
			paint.call()
			if on_change.is_valid():
				on_change.call(key)
			if _break_refresh.is_valid():
				_break_refresh.call())
	paint.call()
	return grid


## A player's card text: his name, then what `detail` says about him.
func _card_text(r: Dictionary, detail: Callable) -> String:
	# A card keeps its groups on their own lines (MatchNotes.card_detail).
	var extra := str(detail.call(r, false)) if detail.is_valid() else ""
	return _short_name(r) if extra == "" else "%s\n%s" % [_short_name(r), extra]


## A "Who tags" card (director, 2026-10-13: it must read at a glance): his name
## in bold with where he plays small beside it, then his Pressure and his legs
## along one line (label quiet, value clear), their man's touches with him on
## (row 120) and what he gives up of his own game under them. One man to a row, the column's full
## width (A2). Your club's colour is the rule down the left edge;
## selection stays the button's own text outline. The button stays the card's
## background and its tap target, under the words; its words are kept in the
## "card_text" meta for the tests.
func _dress_tagger_card(b: Button, who_name: String, c: Dictionary, is_pick: bool) -> void:
	var gives_value := str(c["gives"]).left(1).to_upper() + str(c["gives"]).substr(1)
	var press_value := "%s · their man: %s" % [c["pressure"], c["holds"]]
	var plain := "%s\n%s\nPressure %s\nLegs %s\n%s %s" % [who_name, c["where"], press_value, c["legs"],
			c["gives_label"], gives_value]
	if is_pick:
		plain += "\nAssistant's pick"
	b.set_meta("card_text", plain)
	b.text = ""
	var grid := b.get_parent()
	var at := b.get_index()
	var wrap := MarginContainer.new()
	wrap.name = "Card_" + str(b.name)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.remove_child(b)
	grid.add_child(wrap)
	grid.move_child(wrap, at)
	wrap.add_child(b)
	var pad := MarginContainer.new()
	pad.add_theme_constant_override("margin_left", UiKit.Space.ROOM)
	pad.add_theme_constant_override("margin_right", UiKit.Space.ROOM)
	pad.add_theme_constant_override("margin_top", UiKit.Space.ROOM)
	pad.add_theme_constant_override("margin_bottom", UiKit.Space.ROOM)
	wrap.add_child(pad)
	var row := UiKit.hbox(UiKit.Space.ROOM)
	pad.add_child(row)
	# Your side's colour, in the shade of it that reads on the card.
	var rule := ColorRect.new()
	rule.name = "ClubRule"
	rule.color = UiKit.club_vivid(str(GameState.my_club), UiKit.SURFACE)
	rule.custom_minimum_size = Vector2(4, 0)
	row.add_child(rule)
	var col := UiKit.vbox(UiKit.Space.CLOSE)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(col)
	var head := HFlowContainer.new()
	head.add_theme_constant_override("h_separation", UiKit.GAP)
	head.add_theme_constant_override("v_separation", 0)
	var nm := UiKit.line(who_name, UiKit.NAME, UiKit.TEXT, true)
	nm.name = "CardName"
	if _names().has(who_name):
		nm.add_theme_color_override("font_color", UiKit.club_name_colour(UiKit.club_ink(str(_names()[who_name]))))
	head.add_child(nm)
	var where := UiKit.line(str(c["where"]), UiKit.SECONDARY, UiKit.MUTED)
	where.name = "CardWhere"
	head.add_child(where)
	col.add_child(head)
	# The short facts flow along one line, each label quiet beside its value,
	# and wrap whole (never a word to a line, A2); their man's touches and what
	# he gives up are the long ones, a line of their own each under them.
	var rows := [["Pressure", str(c["pressure"]), false], ["Legs", str(c["legs"]), bool(c["legs_bad"])]]
	if _pc_break:
		# His season rating, which sits with "Gives up" on a phone card.
		var season := str(c["gives"]).trim_prefix(GateOdds.tag_gives()).strip_edges().trim_prefix("(").trim_suffix(")")
		rows.append(["Season", season.trim_prefix("season rating ").replace("yet to play this season", "yet to play"), false])
	var facts := HFlowContainer.new()
	facts.name = "CardFacts"
	facts.add_theme_constant_override("h_separation", UiKit.Space.COLUMN)
	facts.add_theme_constant_override("v_separation", 0)
	for f in rows:
		var one := UiKit.hbox(UiKit.Space.SNUG)
		one.add_child(UiKit.line(str(f[0]), UiKit.SECONDARY, UiKit.MUTED))
		one.add_child(UiKit.line(str(f[1]), UiKit.BODY, UiKit.BAD if bool(f[2]) else UiKit.TEXT))
		facts.add_child(one)
	col.add_child(facts)
	# Their man's touches: the label quiet, the counts clear, wrapping inside
	# the card rather than pushing it past the screen's edge.
	var holds := UiKit.hbox(UiKit.Space.SNUG)
	holds.name = "CardHolds"
	holds.add_child(UiKit.line(str(c["holds_label"]), UiKit.SECONDARY, UiKit.MUTED))
	var holds_value := UiKit.lbl(str(c["holds"]), UiKit.BODY, UiKit.TEXT)
	holds_value.name = "CardHoldsValue"
	holds_value.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	holds_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	holds.add_child(holds_value)
	col.add_child(holds)
	# On a PC the Cost row under the cards says what the tagger gives up, the
	# same for every man, so the card leaves it out (his season rating is in
	# its facts) and the fullest break still fits 1280x720.
	if not _pc_break:
		var gives := UiKit.lbl("%s %s" % [c["gives_label"], c["gives"]], UiKit.SECONDARY, UiKit.TEXT)
		gives.name = "CardGives"
		gives.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(gives)
	if is_pick:
		var pick := UiKit.line("Assistant's pick", UiKit.SECONDARY, UiKit.MUTED)
		pick.name = "CardPick"
		pick.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		head.add_child(pick)
	for n in wrap.find_children("*", "Control", true, false):
		if n != b:
			(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Their player `id` as the sim has him today (on the ground or the bench), or {}.
func _their_player(sim: MatchSim, id: String) -> Dictionary:
	if id == "" or sim == null:
		return {}
	var sq: Squad = sim.squads[1 - _my_side]
	for p in sq.ground + sq.bench:
		if str(p["id"]) == id:
			return p
	return {}


## A player's display name by id.
func _short_name(r: Dictionary) -> String:
	return GameDB.player_display_name_by_id(str(r.get("id", "")), str(r.get("name", "Player")))


## Everyone on the ground for one side, one tap each; the current choice is
## marked. Back or Close leaves it as it was.
func _player_sheet(title: String, roster: Array, current: String, detail: Callable, on_pick: Callable) -> void:
	_close_sheet()
	var box := UiKit.modal_box(_over, 480.0, 0.0, _wash())
	var overlay: Control = box["overlay"]
	overlay.name = "PlayerSheet"
	_sheet_overlay = overlay
	_dock(overlay)
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.ellipsis(title, UiKit.H2, UiKit.TEXT, true))
	var players: Dictionary = _res.get("players", {})
	var ordered := roster.duplicate()
	ordered.sort_custom(func(a, b): return int(a.get("num", 0)) < int(b.get("num", 0)))
	for r in ordered:
		var id := str(r["id"])
		var st: Dictionary = players.get(id, {})
		var line := "#%d  %s" % [int(r.get("num", 0)), _short_name(r)]
		var extra := str(detail.call(r, true)) if detail.is_valid() else ""
		var game := "" if st.is_empty() else MatchNotes.game_line(st)
		if extra == "":
			if game != "":
				line += "  ·  " + game
		elif game != "":
			extra += "  ·  " + game
		var b := UiKit.btn(line if extra == "" else line + "\n" + extra, UiKit.SECONDARY)
		b.name = "Sheet_" + id
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		if extra == "":
			b.clip_text = true
			b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		else:
			# Two lines of facts about him: wrapped in full, never cut.
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.custom_minimum_size = Vector2(0, 44 if extra == "" else 60)
		UiKit.paint_choice(b, id == current)
		NameInk.dress_button(b, _names())
		b.pressed.connect(func():
			_close_sheet()
			on_pick.call(id))
		v.add_child(b)
	var close := UiKit.btn("Close", UiKit.NAME)
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(_close_sheet)
	box["footer"].add_child(close)


## Match-day sheets wash in the opponent's colour (director, 2026-10-08);
## a match you are not in keeps the usual wash.
func _wash() -> Color:
	var mine := str(GameState.my_club)
	var home := str(_res.get("home", ""))
	var away := str(_res.get("away", ""))
	var w := UiKit.AUTO_COLOUR
	if mine == home:
		w = UiKit.opponent_wash(away)
	elif mine == away:
		w = UiKit.opponent_wash(home)
	# No usable opponent colour (opponent_wash answers plain text): the sheet
	# carries your own club's colour instead of a neutral grey.
	return UiKit.AUTO_COLOUR if w == UiKit.TEXT else w


## The sheet's wash colour, resolved (AUTO is your club's colour).
func _wash_col() -> Color:
	return UiKit.team_wash() if _wash() == UiKit.AUTO_COLOUR else _wash()


## Closes the player list sheet.
func _close_sheet() -> void:
	if _sheet_overlay != null and is_instance_valid(_sheet_overlay):
		_sheet_overlay.queue_free()
	_sheet_overlay = null


## The players most in the game so far (before the bounce, the best rated):
## ordered, never filtered.
func _in_the_game(roster: Array, n: int) -> Array:
	var players: Dictionary = _res.get("players", {})
	var out := roster.duplicate()
	out.sort_custom(func(a, b):
		var x := CoachReport.influence(players.get(str(a["id"]), {}))
		var y := CoachReport.influence(players.get(str(b["id"]), {}))
		if x != y:
			return x > y
		return int(a["overall"]) > int(b["overall"]))
	return out.slice(0, n)


## Their midfielders only, by where each plays now (the roster copy carries
## the slot but not the position, so the sim's live copy decides).
func _taggable_now(sim: MatchSim, r: Dictionary) -> bool:
	return sim.tag_target_ok(1 - _my_side, str(r["id"]))


## A listed midfielder of theirs: midfield is his own position, wherever he
## lines up now. The break's tag names offer only these (director, 2026-10-14:
## a ruck in a midfield slot and a defender with midfield second were offered
## under "Tag which midfielder?"). The sim's own rule (MatchSim.tag_target_ok)
## is untouched; the tag's names and "Other midfielder..." both offer only these.
func _can_play_midfield(sim: MatchSim, r: Dictionary) -> bool:
	return sim.tag_target_ok(1 - _my_side, str(r["id"]))


## Whether one of your players, on the ground or the bench, is listed as a midfielder.
func _listed_midfielder(sim: MatchSim, r: Dictionary) -> bool:
	var id := str(r["id"])
	var p := sim._on_ground(1 - _my_side, id)
	if p.is_empty():
		for b in (sim.squads[1 - _my_side] as Squad).bench:
			if str(b["id"]) == id:
				p = b
	return str(p.get("own_role", p.get("role", ""))) == "MID"


## A side's players, best rated first.
func _roster_side(side: int) -> Array:
	var roster: Array = _res.get("roster", [[], []])
	if roster.size() <= side:
		return []
	var out: Array = roster[side].duplicate()
	out.sort_custom(func(a, b): return int(a["overall"]) > int(b["overall"]))
	return out


# ---------------------------------------------------------------------------
# Match stats at a break
# ---------------------------------------------------------------------------
## The match so far in full, over the break: team and player stats for both
## clubs, any quarter on its own. Close (or Back) returns to your calls.
func _show_break_stats(players_first := false) -> void:
	_close_report()
	var box := UiKit.modal_box(_over, SHEET_MAX_W if _stats_wide() else 640.0, 0.0, _wash())
	var overlay: Control = box["overlay"]
	overlay.name = "BreakStatsSheet"
	_report_overlay = overlay
	_shut_bench()
	var v: VBoxContainer = box["body"]
	v.add_child(UiKit.sheet_title("Match stats"))
	var box_score := _stats_page(v, true, players_first)
	box_score.name = "BreakBoxScore"
	var close := UiKit.btn("Back to our calls", UiKit.NAME, true)
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(_close_report)
	box["footer"].add_child(close)


## The gap (px) between a club's voted players on a PC (_votes_side); a phone
## uses VOTES_STEP.
const BEST_ROW_GAP_PC := 2


## Best so far, on the break: the three best of each side by match rating so
## far (yours first), each with the numbers that stand out, as full time's best
## players read, but no votes (they come at full time); "All player stats"
## opens the full table.
func _best_so_far() -> Control:
	var box := UiKit.vbox(UiKit.Space.PAD)
	box.name = "BestSoFar"
	# Your club first, then theirs, each under its own name, best rated first.
	# Allegiance (director 2026-10-13): each side carries its club's colour (bar,
	# guernsey, name, rating) where it reads; see UiKit.club_heading.
	# One screen, both clubs: the pair helper gives the away side its second ink
	# when the two first inks look alike (a clash guernsey).
	var inks := UiKit.club_ink_pair(str(_res["home"]), str(_res["away"]))
	# No votes yet: the coaches give theirs once, at full time (director,
	# 2026-11-08). The break ranks each side by match rating so far.
	for side in [_my_side, 1 - _my_side]:
		var code := str(_res["home"] if side == 0 else _res["away"])
		var players := MatchNotes.best_so_far(_res, side, 3)
		var wrap := _votes_side(code, inks[side], players, {}, _pc_break)
		wrap.name = "BestSide_%d" % side
		(wrap.find_child("ClubName", true, false) as Node).name = "BestClub_%d" % side
		(wrap.get_child(1) as Node).name = "BestSideBox_%d" % side
		box.add_child(wrap)
	var all := UiKit.text_action("All player stats", UiKit.BODY)
	all.name = "BestSoFarAll"
	all.custom_minimum_size = Vector2(0, 48)
	all.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	all.pressed.connect(func(): _show_break_stats(true))
	box.add_child(all)
	return box


## A heading over its lines, or nothing when there are none.
func _glance_section(v: VBoxContainer, title: String, node_name: String, lines: Array, traits := false) -> void:
	if lines.is_empty():
		return
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(UiKit.section(title))
	var box := UiKit.vbox(UiKit.Space.TIGHT)
	box.name = node_name
	for t in lines:
		var l: Control = TraitLink.line(str(t), UiKit.BODY, UiKit.TEXT) if traits else _say(str(t), UiKit.BODY, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(l)
	v.add_child(box)


## A heading over named players and their lines, or nothing when there are none.
func _glance_people(v: VBoxContainer, title: String, node_name: String, people: Array) -> void:
	if people.is_empty():
		return
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(UiKit.section(title))
	var box := UiKit.vbox(UiKit.Space.CLOSE)
	box.name = node_name
	for p in people:
		var row := UiKit.vbox(0)
		row.add_child(_say(str(p["name"]), UiKit.BODY, UiKit.TEXT, true))
		row.add_child(_say(str(p["line"]), UiKit.SMALL, UiKit.MUTED))
		box.add_child(row)
	v.add_child(box)


## Closes the report sheet.
func _close_report() -> void:
	if _report_overlay != null and is_instance_valid(_report_overlay):
		_report_overlay.queue_free()
	_report_overlay = null


## The plan your side is playing right now, as the engine has it.
func _current_plan(sim: MatchSim) -> String:
	var plan := str((sim.tactics[_my_side] as Dictionary).get("gameplan", ""))
	if plan == "":
		plan = str(_last_tactics.get("gameplan", ""))
	return plan if plan != "" else "balanced"


## Starts the next quarter with your calls: applies them, shows them on the
## setup line, clears the clock word and plays on.
func _simulate_next_quarter(t: Dictionary) -> void:
	_last_tactics = t.duplicate()
	_apply_quarter_tactics(t)
	# The loose man as the sim has him now: one moved into the midfield at Start has
	# already handed the job on (MatchSim._pillar_switch), while the calls still name him.
	var shown := t.duplicate()
	shown["interceptor_id"] = str(GameState.pending_sim.interceptor[_my_side])
	_show_setup(shown)
	_set_clock_word("")
	GameState.pending_sim.begin_quarter()
	_advance_segment()


## Simulate on to the end of the quarter or the next moment, then play it.
func _advance_segment() -> void:
	var sim: MatchSim = GameState.pending_sim
	_legs_seen = _legs_now(sim)
	if sim.continue_quarter():
		_res = sim.end_quarter()
	else:
		_res = sim.result()
	_stamp_match_meta()
	_append_new_events()
	# Your calls are in force from here, so the rings are up for the bounce.
	_refresh_rings()
	_pitch.play()
	_sync_controls()


## Sets both sides' calls and rotations for the quarter: yours from the break,
## the rival's from its own coach.
func _apply_quarter_tactics(t: Dictionary) -> void:
	var sim: MatchSim = GameState.pending_sim
	# A loose defender you picked yourself stays your call; one left as the
	# assistant set it stays his to change at the breaks.
	if bool(t.get("interceptor_set", false)):
		sim.coach_interceptor(_my_side, str(t.get("interceptor_id", "")))
	sim.set_tactics(_my_side, t)
	# Rotations are the assistant's (director, 2026-11-03): the season plan
	# and the legs set them each quarter (MatchSim.auto_rotation).
	sim.set_rotation_policy(_my_side, sim.auto_rotation(_my_side, GameState.fitness_plan(str(GameState.my_club))))
	# The rival coach plays its usual game, protects a lead, chases a
	# deficit, and tags your best midfielder after half time.
	sim.set_tactics(1 - _my_side, sim.ai_tactics(1 - _my_side))
	# Every club rotates as a competent coach would, the rival included.
	var rival := str((sim.squads[1 - _my_side] as Squad).code)
	sim.set_rotation_policy(1 - _my_side, sim.auto_rotation(1 - _my_side, GameState.fitness_plan(rival)))


## The player you play through, with his job this match: the slot he fills on
## the ground (or filled last, off it) - "Matthew Jefferson our key forward target".
func _focus_player(id: String) -> Dictionary:
	var sim: MatchSim = GameState.pending_sim
	if sim != null:
		var sq: Squad = sim.squads[_my_side]
		for p in sq.ground + sq.bench:
			if str(p["id"]) == id:
				return p
	for r in _roster_side(_my_side):
		if str(r["id"]) == id:
			return r
	return {}


## The player you play through and his job, in words.
func _focus_text(id: String) -> String:
	var p := _focus_player(id)
	return MatchNotes.focus_role_text(GameDB.player_display_name_by_id(id, "our player"), str(p.get("role", "")))


## Under a Play through control: his job and what it does for him; the
## general description with nobody picked; that it waits while he is off the spot.
func _focus_waits(slot: String, id: String, swap := "") -> bool:
	if id == "":
		return false
	if slot == "focus_mid" and _pillar_swap_ok(id, swap):
		return false
	var sim: MatchSim = GameState.pending_sim
	if sim == null:
		return false
	for p in (sim.squads[_my_side] as Squad).ground:
		if str(p["id"]) == id:
			return not (MatchSim.FOCUS_SLOT_ROLES[slot] as Array).has(str(p["role"]))
	return true


## Ours, on the ground or the bench, in the back line: who can play loose
## (MatchSim.set_interceptor's own test).
func _in_defence(sim: MatchSim, id: String) -> bool:
	for p in (sim.squads[_my_side] as Squad).ground + (sim.squads[_my_side] as Squad).bench:
		if str(p["id"]) == id:
			return str(p.get("role", "")) == "DEF"
	return false


## On our ground now.
func _on_my_ground(id: String) -> bool:
	var sim: MatchSim = GameState.pending_sim
	if sim == null:
		return false
	return not sim._on_ground(_my_side, id).is_empty()


## The switch MatchSim._pillar_switch makes: the pillar on the ground up forward or
## down back and able to play midfield, the other on the ground in the midfield, no ruck.
func _pillar_swap_ok(pid: String, oid: String) -> bool:
	if pid == "" or oid == "" or pid == oid or not _on_my_ground(pid) or not _on_my_ground(oid):
		return false
	var pillar := _focus_player(pid)
	var other := _focus_player(oid)
	return ["FWD", "DEF"].has(str(pillar.get("role", ""))) and Traits.plays(pillar, "MID") 			and str(other.get("role", "")) == "MID" and not Traits.plays(other, "RUCK")


## The note under a Play through control for this player and slot.
func _focus_note_text(slot: String, id: String) -> String:
	if id == "":
		return MatchNotes.focus_slot_note(slot, "", false, false)
	var who := GameDB.player_display_name_by_id(id, "our player")
	var on := false
	var working := false
	var sim: MatchSim = GameState.pending_sim
	if sim != null:
		for p in (sim.squads[_my_side] as Squad).ground:
			if str(p["id"]) == id:
				on = true
				working = (MatchSim.FOCUS_SLOT_ROLES[slot] as Array).has(str(p["role"]))
	return MatchNotes.focus_slot_note(slot, who, working, not on)


## "High Press · tagging Walsh": your calls for this quarter, one line.
func _show_setup(t: Dictionary) -> void:
	if _setup_line == null or not is_instance_valid(_setup_line):
		return
	var bits := PackedStringArray(["Our plan: " + CoachReport.plan_label(str(t.get("gameplan", "balanced")))])
	var tag_id := str(t.get("tag_id", ""))
	if tag_id != "":
		bits.append("tagging " + GameDB.player_display_name_by_id(tag_id, "their player"))
	for slot in MatchNotes.FOCUS_ORDER:
		var fid := str(t.get(slot, ""))
		if fid != "":
			bits.append("%s %s" % [GameDB.player_display_name_by_id(fid, "our player"),
					str(MatchNotes.FOCUS_SLOT_TEXT[slot][1])])
	var legacy := str(t.get("focus_id", ""))
	if legacy != "":
		bits.append(_focus_text(legacy))
	var intercept_id := str(t.get("interceptor_id", ""))
	var sim_loose = GameState.pending_sim
	if intercept_id != "" and (sim_loose == null or _in_defence(sim_loose, intercept_id)):
		bits.append(GameDB.player_display_name_by_id(intercept_id, "our defender") + " loose behind the ball")
	if bool(t.get("spare_accountable", false)):
		# Whoever is on him now: the named forward, or his stand-in if he's off.
		var sim_now = GameState.pending_sim
		var on_him: Dictionary = sim_now._spare_minder(_my_side) if sim_now != null else {}
		var who := GameDB.player_display_name(on_him) if not on_him.is_empty() 				else GameDB.player_display_name_by_id(str(t.get("spare_minder_id", "")), "a forward")
		bits.append(who + " on their spare")
	NameInk.set_line(_setup_line, "  ·  ".join(bits), _names())
	_setup_line.visible = true


## Copies the fixture's clubs, label and venue onto the result.
func _stamp_match_meta() -> void:
	_res["home"] = GameState.pending_match["home"]
	_res["away"] = GameState.pending_match["away"]
	_res["label"] = GameState.pending_match["label"]
	_res["venue"] = str(GameState.pending_match.get("venue", ""))


## Sends the events not yet played to the oval.
func _append_new_events() -> void:
	var all_events: Array = _res.get("events", [])
	var new_events := all_events.slice(_event_cursor)
	_event_cursor = all_events.size()
	if not new_events.is_empty():
		_pitch.append_events(new_events, _res.get("timeline", []))


# ---------------------------------------------------------------------------
# Playback hooks
# ---------------------------------------------------------------------------
## Tired and hurt players carry a short mark on the oval and in the bench's drawer
## (PlayerMarks): the hurt from the injuries played so far, either side; the
## tired from your own side's legs, in a match you coach.
func _refresh_marks() -> void:
	var injuries: Array = _res.get("injuries", [])
	var energy := {}
	var sim_now = GameState.pending_sim if _interactive else null
	if sim_now != null:
		injuries = sim_now.injuries
		# The sim has run ahead of the oval: its legs now are the end of the stretch
		# still playing, so the marks use the legs from when that stretch began.
		energy = _legs_now(sim_now) if _pitch.current_index() >= _pitch.events.size() else _legs_seen
	_pitch.set_marks(PlayerMarks.build(_pitch.events, _pitch.current_index(), injuries, energy))


## Your side's legs in the sim right now: id -> energy.
func _legs_now(sim: MatchSim) -> Dictionary:
	var out := {}
	for r in sim.legs(_my_side):
		out[str(r["id"])] = float(r["energy"])
	return out


## The ring on the oval: the players of yours you have made a call on or
## promised a run (MatchRings). Calls change at the breaks and at the moments,
## so it is read again with every event: a few lookups, and the view only
## redraws when the set moved. Only a match you coach has calls to show.
func _refresh_rings() -> void:
	if _pitch == null:
		return
	_refresh_marks()
	if _interactive and GameState.pending_sim != null:
		_pitch.set_rings(MatchRings.ids(GameState.pending_sim, _my_side, GameState.my_list))
	else:
		_pitch.set_rings([])


## An event as it plays: the crowd first, then the rings, scoreboard, momentum,
## live stats and feed lines; a goal flashes the score and may bring a close-up.
func _on_event(ev: Dictionary) -> void:
	var shown_usec := Time.get_ticks_usec()     # row 6.51: the crowd's gap is measured from here
	# The crowd first, so the roar and the siren start on the tick, not after the
	# feed and the scoreboard are built (about 6 ms later, measured). A goal skipped
	# past still counts toward the run the crowd is riding; it makes no sound.
	if _crowd != null:
		var heard_as := str(ev.get("kind", ""))
		# A tackle paid as holding the ball is the crowd's "BALL!".
		if heard_as == "free" and str(ev.get("free_cause", "")) == "holding_ball":
			heard_as = "ball"
		_crowd.event(heard_as, int(ev.get("side", 0)), shown_usec, not _skipping, int(ev.get("q", 0)))
	var event_index := _playback_event_index
	_playback_event_index += 1
	# Skipping to the break releases a quarter's events at once: the rings and
	# the meter are painted once at the end, not for every event.
	if not _skipping:
		_refresh_rings()
	_update_scoreboard(ev)
	_track_momentum(ev)
	_track_live_stats(ev)
	_feed_add(ev)
	# A career best at a goal is that goal's one extra line: no battle or
	# story line stacks on it.
	if not _career_high_feed(ev) or str(ev.get("kind", "")) != "goal":
		_duel_feed(ev)
		_story_feed(ev)
	_press_feed(event_index, ev)
	_call_feed(event_index, ev)
	if str(ev.get("kind", "")) == "goal":
		_flash_score(int(ev.get("side", 0)))
		if not _skipping and _pitch != null:
			_pitch.goal_3d(int(ev.get("side", 0)), str(ev.get("name", "")), int(ev.get("num", 0)))
		_track_run(int(ev.get("side", 0)))
	# A man's stat card, on a big day only; a goal's waits for its replay, while the
	# players walk back (director, 2026-12-08). The count is kept through a skip.
	var carded := _card_due(ev)
	if not carded.is_empty() and not _skipping and _pitch != null 			and (str(ev.get("kind", "")) == "goal" or not _pitch.waiting_on_replay()):
		_pitch.after_goal_replay(_show_stat_card.bind(carded))
	_queue_broadcast(ev, event_index)


## Where the live oval has each man right now, by his id, in a call scene's metres (x
## across, y toward the goal your side kicks at): the scene shows the same ground the
## coach was watching (director, 2026-11-12: "Why not show people in their actual
## positions?"). Read only.
func _live_spots() -> Dictionary:
	var out := {}
	if _pitch == null or _pitch.director == null:
		return out
	var sgn := MatchDirector._dir(_my_side)
	for token in _pitch.director.tokens:
		var p: Vector2 = token.get("pos", Vector2.ZERO)
		out[str(token.get("pid", ""))] = Vector2(p.y, p.x) * sgn
	return out


## A vignette reads the positions the presentation has already staged. It
## cannot alter those positions, the event log, the score or any match RNG.
func _broadcast_snapshot(ev: Dictionary) -> Dictionary:
	if _pitch == null or _pitch.director == null:
		return {}
	var d: MatchDirector = _pitch.director
	var ball: Vector2 = d.ball.get("pos", Vector2.ZERO)
	var actor_pos := ball
	var actor_id := d.actor
	if actor_id >= 0 and actor_id < d.tokens.size():
		actor_pos = d.tokens[actor_id].get("pos", ball)
	var at: Vector2 = actor_pos if str(ev.get("kind", "")) == "mark" else ball
	var nearby := 0
	for token in d.tokens:
		if (token.get("pos", Vector2.ZERO) as Vector2).distance_to(at) <= 8.0:
			nearby += 1
	return {"actor_pos": actor_pos, "ball_pos": ball, "nearby": nearby}


## Trigger selection is deterministic and presentation-only. Categories are
## sparse, with enough football between them that a watched game does not
## become a highlights reel interrupting itself.
func _queue_broadcast(ev: Dictionary, event_index: int) -> void:
	if _skipping or _finished or _broadcast_pending or _broadcast_busy or _pitch == null:
		return
	# Vignettes off (Settings): no replays. They decide nothing.
	if not GameState.vignettes_on():
		return
	var prev_ev := {}
	var next_ev := {}
	if event_index > 0 and event_index - 1 < _pitch.events.size():
		prev_ev = _pitch.events[event_index - 1]
	if event_index + 1 < _pitch.events.size():
		next_ev = BroadcastVignette.next_play_event(_pitch.events, event_index)
	var snap := _broadcast_snapshot(ev)
	var kind := BroadcastVignette.pick_kind(ev, prev_ev, next_ev, snap)
	if kind == "":
		return
	var special := kind == BroadcastVignette.AFTER_SIREN
	var cat := BroadcastVignette.category(kind)
	if cat == "speccy":
		# MatchSim now owns whether the mark was actually spectacular and
		# enforces the 0/1/2 distribution. Presentation only guards the hard cap.
		if _broadcast_speccies >= 2:
			return
	elif _broadcast_seen.has(cat):
		return
	if not special and (_broadcast_count >= 3 or event_index - _broadcast_last_event < 70):
		return
	if cat == "speccy":
		_broadcast_speccies += 1
	else:
		_broadcast_seen[cat] = true
	if not special:
		_broadcast_count += 1
		_broadcast_last_event = event_index
	_broadcast_pending = true
	_pitch.pause()
	_show_broadcast.call_deferred(kind, ev.duplicate(true), snap)



## Opens a queued close-up over the oval, then plays on when it finishes.
func _show_broadcast(kind: String, ev: Dictionary, snap: Dictionary) -> void:
	if not _broadcast_pending or _finished:
		_broadcast_pending = false
		return
	_broadcast_pending = false
	_broadcast_busy = true
	var overlay := UiKit.cover(_over)
	overlay.name = "BroadcastVignetteOverlay"
	_dock(overlay)
	overlay.color = Color(0.015, 0.018, 0.02, 1.0)
	_broadcast_overlay = overlay
	# STYLE-06 (row 6.34): the cut to the close-up eases in with the figures
	# instead of the oval snapping to black (motion rule: a screen eases in).
	if UiKit.motion_on():
		overlay.modulate.a = 0.0
		overlay.create_tween().tween_property(overlay, "modulate:a", 1.0, UiKit.Motion.DUR_FAST) 				.set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)
	var vignette := BroadcastVignette.new()
	vignette.name = "BroadcastVignette"
	overlay.add_child(vignette)
	vignette.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vignette.setup(kind, ev, snap, _res)
	vignette.finished.connect(_finish_broadcast)


## Closes the close-up, then opens full time if it was waiting, or plays on.
func _finish_broadcast() -> void:
	if _broadcast_overlay != null and is_instance_valid(_broadcast_overlay):
		var gone := _broadcast_overlay
		gone.name = "BroadcastVignetteLeaving"
		if UiKit.motion_on():
			# Back to the oval the same way: the cover eases off over the ground,
			# which is already playing again under it; it takes no taps while it goes.
			gone.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var tw := gone.create_tween()
			tw.tween_property(gone, "modulate:a", 0.0, UiKit.Motion.DUR_FAST) 					.set_trans(UiKit.Motion.TRANS_OUT).set_ease(UiKit.Motion.EASE_OUT)
			tw.tween_callback(gone.queue_free)
		else:
			gone.queue_free()
	_broadcast_overlay = null
	_broadcast_busy = false
	if _broadcast_finish_waiting:
		_broadcast_finish_waiting = false
		_on_finished()
		return
	if not _finished and _coach_overlay == null and _moment_overlay == null and _pitch != null:
		_pitch.play()
		_sync_controls()


## "Carlton have kicked three in a row." - a fact from the goals in the log.
func _track_run(side: int) -> void:
	if side == _run_side:
		_run_len += 1
	else:
		_run_side = side
		_run_len = 1
	if _run_len >= RUN_LINE:
		var code := str(_res["home"] if side == 0 else _res["away"])
		_feed_text(MatchNotes.run_line(code, _run_len), true, "RunLine")


## A goal in the feed: a card with the coach's colour for it down the side, "Goal" and the kicker in
## large type, then the minute and the score it made, the scorer's side in full ink. Nothing else in
## the feed looks like it.
func _goal_row(ev: Dictionary, stamp: String) -> Control:
	var side := int(ev.get("side", 0))
	var code := str(_res["home"] if side == 0 else _res["away"])
	var row := UiKit.hbox(UiKit.GAP)
	row.name = "GoalRow"
	row.set_meta("feed_kind", "goal")
	var face := UiKit.style(UiKit.PANEL_ALT, 0, 4)
	face.set_border_width_all(0)
	row.draw.connect(func() -> void: row.draw_style_box(face, Rect2(Vector2.ZERO, row.size)))
	var stripe := ColorRect.new()
	stripe.custom_minimum_size = Vector2(4, 0)
	row.add_child(stripe)
	var v := UiKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(v)
	var who := str(ev.get("name", ""))
	var head := MatchNotes.goal_head(who, code)
	# The scorer's club is the event's own, whatever the index knows.
	var names := _names().duplicate()
	if who != "":
		names[who] = code
	var tone := MatchNotes.feed_tone(ev, _my_side)
	row.set_meta("tone", tone)
	# One colour for the whole row, its bar and the scorer's name included (row 161).
	var head_col := MatchNotes.feed_ink(tone, str(_res["home"] if _my_side == 0 else _res["away"]))
	stripe.color = head_col
	var hl := NameInk.label(head, names, UiKit.NAME, head_col, true, false, true)
	hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(hl)
	var g: Array = ev.get("goals", [0, 0])
	var b: Array = ev.get("behinds", [0, 0])
	var made := HFlowContainer.new()
	made.add_theme_constant_override("h_separation", UiKit.Space.ROOM)
	made.add_theme_constant_override("v_separation", 0)
	made.mouse_filter = Control.MOUSE_FILTER_IGNORE
	made.add_child(UiKit.line(stamp, UiKit.SECONDARY, UiKit.MUTED))
	for s in 2:
		var line := "%s %s" % [GameDB.club_short(str(_res["home"] if s == 0 else _res["away"])),
				UiKit.scoreline(int(g[s]), int(b[s]))]
		made.add_child(UiKit.line(line, UiKit.SECONDARY, UiKit.TEXT if s == side else UiKit.MUTED, s == side))
	v.add_child(made)
	v.add_child(UiKit.spacer(UiKit.Space.THIN))
	return row


## The scoring side's score swells for a moment on a goal.
func _flash_score(side: int) -> void:
	var l: Label = _score_home if side == 0 else _score_away
	if l == null or not is_instance_valid(l) or _skipping or not UiKit.motion_on():
		return
	Feel.moved.append("score")
	l.pivot_offset = l.size / 2.0
	l.scale = Vector2(1.35, 1.35)
	var tw := create_tween()
	tw.tween_property(l, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Takes the score, quarter and minute from an event and repaints the scoreboard.
func _update_scoreboard(ev: Dictionary) -> void:
	if ev.has("goals") and ev.has("behinds"):
		var g: Array = ev["goals"]
		var b: Array = ev["behinds"]
		_shown_goals = [int(g[0]), int(g[1])]
		_shown_behinds = [int(b[0]), int(b[1])]
	_shown_q = int(ev.get("q", _shown_q))
	_shown_min = int(ev.get("min", _shown_min))
	if str(ev.get("kind", "")) == "final":
		_clock_word = "full"
	elif _clock_word != "" and (_skipping or (_pitch != null and _pitch.playing)):
		# The ball is in play (a match watched, not coached, has no break sheet to
		# say so; nor has a skip to full time).
		_clock_word = ""
	_paint_scoreboard()


## The sides have changed ends: the next period is starting, so the clock shows
## it from its first minute rather than the last minute of the one before.
## The period is the pitch's own count (2 for the second quarter, 5 for extra
## time), not one more than shown: a substitute's change logged at the break
## already shows the next quarter.
func _on_ends_changed(period: int) -> void:
	if _finished or _skipping:
		return
	_shown_q = period
	_shown_min = (_shown_q - 1) * QUARTER_MINUTES
	_paint_scoreboard()


## Paints both scores, the clock and the line saying who leads.
func _paint_scoreboard() -> void:
	if _tally.size() < 2:
		return
	var pts := [_shown_goals[0] * 6 + _shown_behinds[0], _shown_goals[1] * 6 + _shown_behinds[1]]
	for side in 2:
		(_tally[side] as ScoreBug.Tally).show_points(pts[side], pts[side] > pts[1 - side])
		(_score_lines[side] as Label).text = "%d.%d" % [_shown_goals[side], _shown_behinds[side]]
	_fit_scores()
	_paint_clock()
	if _lead != null and is_instance_valid(_lead):
		var said := MatchNotes.lead_text(str(_res["home"]), str(_res["away"]), pts,
				func(c): return GameDB.club_short(str(c)))
		var at := said.rfind(" by ")
		_lead.text = said if at < 0 else said.substr(0, at)
		_lead_by.text = "" if at < 0 else said.substr(at + 1)
		_lead_by.visible = at >= 0


## Both scores at one size: the largest at which the longer one, with its goals and behinds,
## fits its side of the board (row 6.29; a phone's 28.18 (186) ran past the band's clipped
## edge). They step down together, so neither club's score reads smaller.
func _fit_scores() -> void:
	if _score_band == null or not is_instance_valid(_score_band) or _tally.size() < 2:
		return
	# A PC's band is its column's width; a phone's never runs past the screen's edge.
	var band := _score_band.size.x if _pc else minf(_score_band.size.x, UiKit.view_width(self) - 2.0 * _score_band.global_position.x)
	var half := (band - 2.0 * SCORE_BAND_PAD - BOARD_MIDDLE_W) / 2.0
	var plates := SCORE_SIZES[-1]
	var line := UiKit.NAME
	for s: int in SCORE_SIZES:
		var small := UiKit.NUMBER if s >= 40 else (UiKit.HEADING if s >= 32 else UiKit.NAME)
		var most := 0.0
		for side in 2:
			most = maxf(most, ScoreBug.Tally.width_of(str((_tally[side] as ScoreBug.Tally).points), s) + UiKit.Space.CLOSE
					+ UiKit.DISPLAY.get_string_size((_score_lines[side] as Label).text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(small)).x)
		if most <= half or s == SCORE_SIZES[-1]:
			plates = s
			line = small
			break
	for side in 2:
		(_tally[side] as ScoreBug.Tally).set_size_role(plates)
		UiKit.set_font_size(_score_lines[side], line)


## The stoppage the clock names ("pre", "q1", "q2", "q3", "full"), or "" once
## the ball is in play again.
func _set_clock_word(word: String) -> void:
	if _clock_word == word:
		return
	_clock_word = word
	_paint_clock()


## The clock between the scores: the stoppage's name while one is on, else the
## minute of the quarter. A stoppage's name is longer than a minute: it steps
## down in size, then to its shorter form, until it fits between the scores.
## The scores never give up room to it.
func _paint_clock() -> void:
	if _bug != null and is_instance_valid(_bug):
		var words: Array = CLOCK_WORDS.get(_clock_word, [])
		_bug.show_score(_shown_goals[0] * 6 + _shown_behinds[0], _shown_goals[1] * 6 + _shown_behinds[1],
				_clock_text(_shown_q, _shown_min) if words.is_empty() else str(words[words.size() - 1]))
	if _pitch != null:
		# the big screen's quarter box takes the break's shortest name ("3/4 time"), as the score bug does
		var words3d: Array = CLOCK_WORDS.get(_clock_word, [])
		_pitch.show_score_3d(_shown_goals, _shown_behinds,
				_clock_text(_shown_q, _shown_min) if words3d.is_empty() else str(words3d[words3d.size() - 1]))
	if _clock == null or not is_instance_valid(_clock):
		return
	if _clock_word == "":
		_clock.text = _clock_text(_shown_q, _shown_min)
		UiKit.set_font_size(_clock, UiKit.SCORE)
		return
	# The two names' boards lean the same way, so the gap between them is a little wider than the
	# clock's own column all the way down.
	var room := BOARD_MIDDLE_W + ScoreBug.NameBoard.SLANT - UiKit.Space.CLOSE
	var words: Array = CLOCK_WORDS[_clock_word]
	for w in words:
		for fs: int in [UiKit.SCORE, UiKit.NUMBER, UiKit.HEADING, UiKit.NAME, UiKit.BODY]:
			if UiKit.DISPLAY.get_string_size(str(w), HORIZONTAL_ALIGNMENT_LEFT, -1, UiKit.px(fs)).x <= room:
				_clock.text = str(w)
				UiKit.set_font_size(_clock, fs)
				return
	_clock.text = str(words[words.size() - 1])
	UiKit.set_font_size(_clock, UiKit.BODY)


## "Q3 12'": the minute of the quarter, like a ground's clock. MatchSim
## stamps each quarter 30 minutes on from the last; extra time counts its
## own minutes from zero.
func _clock_text(q: int, minute: int) -> String:
	if q >= 5:
		return "ET %d'" % clampi(minute - 120, 0, 99)
	var into := clampi(minute - (q - 1) * QUARTER_MINUTES, 0, QUARTER_MINUTES)
	return "Q%d %d'" % [q, EraFootball.clock_minutes(into, GameState.season_year)]


## Adds an event's feed line: a goal row, a break line or a play line with its clock.
func _feed_add(ev: Dictionary) -> void:
	var kind := str(ev.get("kind", ""))
	if QUIET_KINDS.has(kind) and not bool(ev.get("substitute", false)):
		return
	var line := MatchNotes.feed_line(ev, str(_res["home"]), str(_res["away"]))
	if line.is_empty():
		return
	var stamp := _clock_text(int(ev.get("q", 1)), int(ev.get("min", 0)))
	if str(line["tier"]) == "goal":
		_feed.add_child(_goal_row(ev, stamp))
		ProblemReport.note_feed("%s  %s" % [stamp, str(line["text"])])
		_trim_feed()
	elif str(line["tier"]) == "break":
		_feed_text(str(line["text"]), true, "BreakLine")
	else:
		_feed_text(str(line["text"]), false, "PlayLine", stamp)


## The players of both clubs in this match, by name, so a name in a sentence can
## wear his club's colour (NameInk). Built from the squads, never from the text.
func _names() -> Dictionary:
	if not _name_index.is_empty():
		return _name_index
	var lists := []
	var codes := []
	var sim: MatchSim = GameState.pending_sim
	if sim != null and sim.squads.size() == 2:
		for sq in sim.squads:
			lists.append((sq as Squad).list + (sq as Squad).ground + (sq as Squad).bench)
			codes.append(str((sq as Squad).code))
	else:
		var roster: Array = _res.get("roster", [])
		for side in range(mini(2, roster.size())):
			lists.append(roster[side])
			codes.append(str(_res["home"]) if side == 0 else str(_res["away"]))
	_name_index = NameInk.from_squads(lists, codes)
	return _name_index


## A line whose words change later: always tinted-capable.
func _say_live(text: String, fs: int, col: Color, ids := []) -> RichTextLabel:
	var r := NameInk.rich(fs, col)
	NameInk.set_line(r, text, _names_named(ids) if not ids.is_empty() else _names())
	return r


## A line of the match's talk: plain, or with each player's name in his club's ink.
## `ids`: the players the line means, so a surname two clubs share still wears
## his club's ink (see _names_named).
func _say(text: String, fs: int, col: Color, bold := false, ids := []) -> Control:
	return NameInk.label(text, _names_named(ids) if not ids.is_empty() else _names(), fs, col, bold)


## Adds a line of text to the feed: grey throughout, its names included, each still a
## tap (row 161, director 2026-11-10 and 2026-12-06); only a goal row carries a club
## colour or red (_goal_row). `stamp` is the clock when it happened ("Q2 14'"), in a column
## of its own at the left, which every line's words start clear of.
func _feed_text(text: String, strong: bool, node_name: String, stamp := "") -> void:
	if _feed == null:
		return
	var l := NameInk.label(text, _names(), UiKit.BODY, MatchNotes.feed_ink("neutral", ""), strong, false, true)
	l.name = node_name
	# Siblings cannot share a name, so the row's kind rides as metadata.
	l.set_meta("feed_kind", node_name)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var clear := StyleBoxEmpty.new()
	clear.content_margin_left = UiKit.px(FEED_STAMP_W)
	l.add_theme_stylebox_override("normal", clear)
	if stamp != "":
		var at := UiKit.line(stamp, UiKit.SECONDARY, UiKit.MUTED)
		at.name = "Stamp"
		at.position.y = float(UiKit.px(UiKit.BODY) - UiKit.px(UiKit.SECONDARY)) * 0.76
		l.add_child(at)
	_feed.add_child(l)
	ProblemReport.note_feed(text if stamp == "" else "%s  %s" % [stamp, text])
	_trim_feed()


## Drops the oldest rows past the limit and scrolls to the newest line.
func _trim_feed() -> void:
	while _feed.get_child_count() > FEED_LIMIT:
		var first := _feed.get_child(0)
		_feed.remove_child(first)
		first.queue_free()
	# Wait a frame: the scroll range only grows once the new row is laid out.
	await get_tree().process_frame
	if is_instance_valid(_feed_scroll):
		_feed_scroll.scroll_vertical = int(_feed_scroll.get_v_scroll_bar().max_value)
		# The newest row taller than the feed's room (a two-line row under a
		# two-line plan): open on its first line, never hide it as cut.
		var last := _feed.get_child(_feed.get_child_count() - 1) as Control if _feed.get_child_count() > 0 else null
		if last != null and last.size.y > _feed_scroll.size.y:
			_feed_scroll.scroll_vertical = int(last.position.y)
		_hide_cut_rows()


## While the feed sits at its newest line, a row whose top has scrolled out of
## view is not drawn, so the feed never opens on the tail of a wrapped line
## (at a larger text size a two-line row showed only its last word). Scrolled
## back up by the coach, every row shows as it is.
func _hide_cut_rows() -> void:
	if not is_instance_valid(_feed_scroll) or not is_instance_valid(_feed):
		return
	var bar := _feed_scroll.get_v_scroll_bar()
	var top := float(_feed_scroll.scroll_vertical)
	var following := top >= bar.max_value - bar.page - 1.0
	for c in _feed.get_children():
		if c is CanvasItem:
			var cut := following and (c as Control).position.y < top - 0.5
			(c as CanvasItem).modulate.a = 0.0 if cut else 1.0


## The oval has run out of events: a moment, the break or extra time in your
## match, else full time (after any close-up), with the ceremony or the
## farewell first.
func _on_finished() -> void:
	# A quarter/final can be released in the same PitchView frame as a close-up
	# candidate. Let the vignette finish before opening the next modal.
	if _broadcast_pending or _broadcast_busy:
		_broadcast_finish_waiting = true
		return
	if _fulltime_shown:
		return
	if _interactive and not _skipping and GameState.pending_sim != null \
			and not GameState.pending_sim.pending_moment.is_empty():
		_sync_controls()
		_show_moment()
		return
	# Skip sims the rest of the match first, then drains the pitch. Without
	# this flag the quarter-end signal reopens the coach box.
	if _interactive and not _skipping and GameState.pending_sim != null \
			and GameState.pending_sim.current_quarter <= 4:
		_sync_controls()
		_show_coach_box()
		return
	# A level final plays on: extra time is rolled now and fed to the pitch.
	if _interactive and not _skipping and GameState.pending_sim != null \
			and GameState.pending_sim.needs_extra_time():
		_legs_seen = _legs_now(GameState.pending_sim)
		_res = GameState.pending_sim.run_extra_time()
		_stamp_match_meta()
		_append_new_events()
		_pitch.play()
		_sync_controls()
		return
	_skipping = false
	_finished = true
	# A match skipped to its end never painted the meter on the way (_track_momentum):
	# it says who had the run of play at the siren, not the "Even" it started on.
	_paint_momentum()
	_live_break = 5
	_paint_live_stats()
	if _crowd != null:
		_crowd.full_time()
	_fulltime_shown = true
	_close_coach()
	if _res.has("goals") and _res.has("behinds"):
		var end_q := 4
		var end_min := 4 * QUARTER_MINUTES
		var evs: Array = _res.get("events", [])
		if bool(_res.get("extra_time", false)) and not evs.is_empty():
			end_q = 5
			end_min = int((evs[evs.size() - 1] as Dictionary).get("min", 128))
		_update_scoreboard({
			"q": end_q, "min": end_min, "kind": "final",
			"goals": _res["goals"], "behinds": _res["behinds"],
		})
	if _interactive:
		GameState.finish_interactive_match(_res)
	_sync_controls()
	# The Grand Final: the premiership ceremony comes first (director, 2026-11-25:
	# the cup, then a legend's farewell, then full time, still). Full time is
	# built under it, hidden, and opens when it is done.
	var flag := PremiershipCeremony.facts(_res)
	if not flag.is_empty():
		_show_fulltime(false, true)
		_open_ceremony(flag)
		return
	# Full time is built at once (its controls exist and work the moment the siren goes);
	# a milestone game's farewell plays over it on its own layer, and its Continue (or
	# Back) shows full time underneath. Its motion waits for the farewell to end.
	_show_fulltime(_farewell.is_empty())
	if not _farewell.is_empty():
		_open_farewell()


## The Norm Smith on the dais, then the premiership ceremony, over the space
## under the scoreboard (awards season spec 4.6); full time waits under them,
## hidden.
func _open_ceremony(flag: Dictionary) -> void:
	var ov: Variant = _ft_box.get("overlay")
	if is_instance_valid(ov) and ov is Control:
		(ov as Control).visible = false
	_norm = NormSmithBeat.open(_over, _res)
	if _norm == null:
		_open_cup(flag)
		return
	_norm.next.connect(func() -> void:
		var was := _norm
		_norm = null
		_open_cup(flag)
		NormSmithBeat.hand_over(was, _ceremony), CONNECT_ONE_SHOT)


## The premiership ceremony, after the Norm Smith.
func _open_cup(flag: Dictionary) -> void:
	_ceremony = PremiershipCeremony.open(_over, flag, {"pulse": [_score_home, _score_away]})
	_ceremony.done.connect(_after_ceremony, CONNECT_ONE_SHOT)


## Continue (or Back) on the ceremony: a legend's farewell if there is one,
## then full time, still.
func _after_ceremony() -> void:
	_ceremony = null
	var ov: Variant = _ft_box.get("overlay")
	if is_instance_valid(ov) and ov is Control:
		(ov as Control).visible = true
	if not _farewell.is_empty():
		_open_farewell()
	else:
		_ft_play_pending()


## A milestone man's farewell over full time; full time's motion waits for it.
func _open_farewell() -> void:
	var v := FarewellVignette.open(get_tree().root, _farewell["ms"], _farewell["man"],
			GameState.my_club, str(_farewell["opp"]), _farewell["mine"], _farewell["theirs"],
			"Full time", str(GameState.pending_match.get("weather", "")) == "wet")
	v.offset_top = _over.offset_top   # under the scoreboard, as every scene (T3.R42)
	v.clip_contents = true            # its stand's roof stays off the scoreboard
	_farewell = {}
	# Its Continue (or Back) lets the result land; so does it going any other way.
	v.done.connect(_ft_play_pending, CONNECT_ONE_SHOT)
	v.tree_exiting.connect(_ft_play_pending, CONNECT_ONE_SHOT)
	var wv: WeakRef = weakref(v)   # not the node: it frees itself when it ends
	_farewell_ref = wv
	tree_exiting.connect(func():            # Back out of the match: it goes too
		var n = wv.get_ref()
		if n != null:
			n.finish_now())


## The pre-season practice match (GameState.prepare_practice_match): played
## for its own sake, so it carries no ladder, finals, debut or milestone talk.
func _is_practice(m: Dictionary) -> bool:
	return str(m.get("label", "")) == "Practice match"


## Who the scene after the siren honours, and both sides' players: {} unless your
## side has a milestone man (FarewellVignette.caption) who is in the side today.
func _farewell_for(match: Dictionary) -> Dictionary:
	# Vignettes off (Settings) means no scene at all, this one included.
	if GameState.season == null or GameState.my_club == "" or not GameState.vignettes_on():
		return {}
	var ms: Dictionary = GameState.banner_context(match).get("milestone", {})
	if FarewellVignette.caption(ms) == "":
		return {}
	var sq := GameState.my_squad()
	var mine: Array = sq.ground + sq.bench
	var man := {}
	for p in mine:
		if str(p.get("id", "")) == str(ms.get("id", "")):
			man = p
	if man.is_empty():
		return {}
	var opp := str(match["away"]) if str(match["home"]) == GameState.my_club else str(match["home"])
	var season: Season = GameState.season
	var theirs: Array = []
	if season.lists.has(opp):
		var osq := Squad.new(opp, season.lists[opp], false, opp, season.selections.get(opp, {}))
		theirs = osq.ground + osq.bench
	return {"ms": ms, "man": man, "opp": opp, "mine": mine, "theirs": theirs}


# ---------------------------------------------------------------------------
# Full time
# ---------------------------------------------------------------------------
## Full time is one review with two tabs - the Summary (the one coaching
## report) and Stats - and one way out: Continue. Back on Stats returns to
## Summary. Review match (Sim round) opens the same screen. `play_now` false:
## the result's motion waits (_ft_play_pending) while the farewell plays over it.
func _show_fulltime(play_now := true, still := false) -> void:
	# A PC's Stats tab holds the score and the team numbers side by side, so the
	# sheet is wider there; the Summary keeps its own reading width inside it.
	var box := UiKit.modal_box(_over, SHEET_MAX_W if _stats_wide() else 640.0, 0.0, _wash())
	var overlay: Control = box["overlay"]
	overlay.name = "FullTime"
	_ft_box = box
	_ft_tab = "summary"
	# The tabs sit above the scrolling body, so they never scroll away.
	var outer: Node = (box["body"] as Control).get_parent().get_parent()
	_ft_tabs = UiKit.hbox(UiKit.Space.SLIM)
	_ft_tabs.name = "ReviewTabs"
	outer.add_child(_ft_tabs)
	outer.move_child(_ft_tabs, 0)
	var wash_col := UiKit.team_wash() if _wash() == UiKit.AUTO_COLOUR else _wash()
	UiKit.edge_fade(box["body"].get_parent() as ScrollContainer, Color(wash_col, 0.2))

	var home: String = _res["home"]
	var away: String = _res["away"]
	var mine := GameState.my_club != "" and (home == GameState.my_club or away == GameState.my_club)
	# On a PC the two actions sit side by side at the sheet's right, one row tall, so the
	# stats page keeps the height (a phone stacks them).
	var actions: Control = box["footer"]
	if _stats_wide():
		var row := HBoxContainer.new()
		row.name = "FullTimeActions"
		row.alignment = BoxContainer.ALIGNMENT_END
		row.add_theme_constant_override("separation", UiKit.Space.PAD)
		actions.add_child(row)
		actions = row
	if mine and (_interactive or _review):
		var train := UiKit.btn("Training", UiKit.BODY)
		train.name = "FullTimeTraining"
		train.custom_minimum_size = Vector2(240 if _stats_wide() else 0, 48)
		train.pressed.connect(func():
			overlay.queue_free()
			Router.replace("training"))
		actions.add_child(train)
	# The week is over: back to the hub, where next week starts.
	var leave := UiKit.btn("Continue", UiKit.HEADING, true)
	leave.name = "FullTimeContinue"
	leave.custom_minimum_size = Vector2(240 if _stats_wide() else 0, 48)
	_club_fill_button(leave)
	leave.pressed.connect(func(): Router.back())
	UiKit.feel(leave, "end")     # the end of the match: the siren
	actions.add_child(leave)
	_render_ft()
	# The result lands, then the ladder move (FullTimeMotion). What is still to
	# come is hidden now, so it never shows at rest and then pops.
	var f := _ft_motion_facts()
	if still:
		f["still"] = true   # after the premiership ceremony: no second slam
	FullTimeMotion.prepare(f)
	if play_now:
		FullTimeMotion.play(f)
	else:
		_ft_pending = f


## Plays full time's held motion, once.
func _ft_play_pending() -> void:
	if _ft_pending.is_empty():
		return
	var f := _ft_pending
	_ft_pending = {}
	FullTimeMotion.play(f)


## What full time's motion moves, and the result it tells (FullTimeMotion.play).
func _ft_motion_facts() -> Dictionary:
	if _ft_box.is_empty() or not is_instance_valid(_ft_box["overlay"]):
		return {}
	var overlay: Control = _ft_box["overlay"]
	var s: Array = _res["score"]
	var home := str(_res["home"])
	var away := str(_res["away"])
	var mine := GameState.my_club != "" and (home == GameState.my_club or away == GameState.my_club)
	var me := 0 if home == GameState.my_club else 1
	var diff := int(s[0]) - int(s[1])
	var winner := -1 if diff == 0 else (0 if diff > 0 else 1)
	var result := "draw"
	if winner >= 0:
		result = ("win" if winner == me else "loss") if mine else "neutral"
	# The flash is the winner's colour as their name is written (club_ink reads on
	# the dark sheet; Collingwood's black wash flashed 6 levels, unseen): yours
	# on a win, none on a loss or a draw.
	var flash := Color(0, 0, 0, 0)
	if result == "win":
		flash = UiKit.club_ink(GameState.my_club)
	elif result == "neutral":
		flash = UiKit.club_ink(home if winner == 0 else away)
	var rows := []
	for side in [0, 1]:
		var r := overlay.find_child("FinalScore_%d" % side, true, false)
		if r != null:
			rows.append(r)
	var f := {
		"area": overlay,   # a tap here puts it all at rest (the skip rule)
		"verdict": overlay.find_child("Verdict", true, false),
		"rows": rows,
		"finals": overlay.find_child("FinalsOutcome", true, false),
		"shell": _ft_box["shell"],
		"scroll": (_ft_box["body"] as Control).get_parent() as ScrollContainer,
		"result": result,
		"margin": absi(diff),
		"final": str(_res.get("tag", "")) != "",
		"flash": flash,
	}
	# The ladder line counts only when the spot changed ("Still 5th" stays still).
	var ladder := overlay.find_child("LadderMove", true, false)
	var now := GameState.my_position()
	if ladder != null and _pos_before > 0 and now > 0 and now != _pos_before:
		var line := GameState.ladder_move_line(_pos_before)
		var at := GameState.ordinal(now)
		f["ladder"] = ladder
		f["from"] = _pos_before
		f["to"] = now
		f["say"] = func(p: int) -> String: return line.replace(at, GameState.ordinal(p))
	return f


## The full-time tabs, as key and label.
func _ft_tab_list() -> Array:
	return [["summary", "Summary"], ["stats", "Stats"]]


## Draws the tab row and the chosen tab's page; Stats takes the screen.
func _render_ft() -> void:
	var v: VBoxContainer = _ft_box["body"]
	UiKit.clear(v)
	UiKit.clear(_ft_tabs)
	for t in _ft_tab_list():
		var key := str(t[0])
		var b := UiKit.tab(str(t[1]), key == _ft_tab)
		b.name = "ReviewTab_" + key
		b.custom_minimum_size.y = 48
		b.pressed.connect(func():
			_ft_tab = key
			_render_ft())
		_ft_tabs.add_child(b)
	# A PC: the Summary reads over the oval, the score and the feed still beside
	# it; the Stats tab is the one page of every number, and takes the screen.
	if _ft_tab == "stats":
		_undock(_ft_box["overlay"])
	else:
		_dock(_ft_box["overlay"])
	match _ft_tab:
		"stats":
			_ft_stats(v)
		_:
			if _stats_wide():
				var inner := UiKit.vbox(UiKit.GAP)
				v.add_child(UiKit.reading_column(inner, 640.0))
				_ft_summary(inner)
			else:
				_ft_summary(v)
	var sc := v.get_parent() as ScrollContainer
	if sc != null:
		sc.scroll_vertical = 0


## The match story at the top of the Summary: the hero and his game, the
## turning point, and why it was won or lost. Read from MatchStory; it never
## changes the result. Returns what it told (MatchStory.told_facts), so the
## sections below say each fact once.
func _ft_story(v: VBoxContainer, me: int) -> Dictionary:
	var st := MatchStory.build(_res, me)
	if st.is_empty():
		return {}
	var box := UiKit.vbox(UiKit.Space.TIGHT)
	box.name = "MatchStory"
	box.add_child(UiKit.spacer(UiKit.GAP))
	# Best players above already gives a player's numbers: the hero's line
	# keeps only what it adds (director's bug report, 2026-11-06).
	var shown := {}
	var votes := MatchNotes.coaches_votes(_res)
	for side in [0, 1]:
		for p in MatchNotes.standouts_by_votes(_res, side, 99, votes):
			shown[str(p["id"])] = str(p["line"])
	var hero: Dictionary = st["hero"]
	if not hero.is_empty():
		box.add_child(UiKit.section("Hero of the match"))
		var hl := UiKit.lbl(str(hero["name"]), UiKit.NAME,
				UiKit.club_name_colour(UiKit.club_ink(str(hero["club"]))), true)
		hl.name = "MatchHero"
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(hl)
		var hero_line := MatchStory.line_less(hero, str(shown.get(str(hero["id"]), "")))
		if hero_line != "":
			var gl := UiKit.lbl(hero_line, UiKit.BODY, UiKit.TEXT)
			gl.name = "MatchHeroLine"
			gl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(gl)
	# A loss: your best player too (director, 2026-11-03).
	if int(st["margin"]) < 0:
		var mb := MatchStory.my_best(_res, me)
		if not mb.is_empty():
			var mb_line := MatchStory.line_less(mb, str(shown.get(str(mb["id"]), "")))
			var ml := UiKit.lbl("Our best: %s" % str(mb["name"]) + (", " + mb_line.left(1).to_lower() + mb_line.substr(1) if mb_line != "" else ""),
					UiKit.BODY, UiKit.TEXT)
			ml.name = "MatchMyBest"
			ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(ml)
	if str(st["turning_point"]) != "":
		box.add_child(UiKit.section("Turning point"))
		var tl := UiKit.lbl(str(st["turning_point"]), UiKit.BODY, UiKit.TEXT)
		tl.name = "TurningPoint"
		tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(tl)
	var why: Array = st["reasons"]
	if not why.is_empty():
		box.add_child(UiKit.section("Why we won" if bool(st["won"])
				else ("Why it was a draw" if bool(st["drawn"]) else "Why we lost")))
		var rv := UiKit.vbox(UiKit.Space.TIGHT)
		rv.name = "WhyReasons"
		for r in why:
			var rl := UiKit.lbl(str(r["text"]), UiKit.BODY, UiKit.TEXT)
			rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rv.add_child(rl)
		box.add_child(rv)
	_ft_calls(box, me)
	v.add_child(box)
	return MatchStory.told_facts(st)


## Our calls (row 144): each call beside what it added to the margin or took
## off it, then theirs and the players and the bounce, adding up to the final
## margin on the last row. Read from MatchStory.calls; nothing when the result
## carries no impact ledger (a match saved before it was kept).
func _ft_calls(box: VBoxContainer, me: int) -> void:
	var c := MatchStory.calls(_res, me)
	if c.is_empty():
		return
	box.add_child(UiKit.section("Our calls"))
	var note := UiKit.lbl("What each call added to our margin, in points.", UiKit.SMALL, UiKit.MUTED)
	note.name = "CallsStoryNote"
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(note)
	var grid := GridContainer.new()
	grid.name = "CallsStory"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", UiKit.Space.COLUMN)
	grid.add_theme_constant_override("v_separation", UiKit.Space.TIGHT)
	for r in c["rows"]:
		var pts := int(r["pts"])
		var nm := UiKit.lbl(str(r["name"]), UiKit.BODY, UiKit.TEXT if str(r["kind"]) == "call" else UiKit.MUTED)
		nm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(nm)
		var fig := UiKit.line("%+d" % pts, UiKit.BODY, UiKit.GOOD if pts > 0 else UiKit.BAD, true)
		fig.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		grid.add_child(fig)
	var m := int(c["margin"])
	var total := UiKit.lbl("Final margin", UiKit.BODY, UiKit.TEXT, true)
	total.name = "CallsStoryMargin"
	grid.add_child(total)
	var mf := UiKit.line("%+d" % m if m != 0 else "0", UiKit.BODY, UiKit.margin_colour(m > 0) if m != 0 else UiKit.TEXT, true)
	mf.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grid.add_child(mf)
	box.add_child(grid)


## The Summary tab: the result, what it means, how it went, the best
## players, a few numbers and your week.
func _ft_summary(v: VBoxContainer) -> void:

	var s: Array = _res["score"]
	var home: String = _res["home"]
	var away: String = _res["away"]
	var mine := GameState.my_club != "" and (home == GameState.my_club or away == GameState.my_club)
	var me := 0 if home == GameState.my_club else 1
	var margin := absi(int(s[0]) - int(s[1]))
	var winner := -1 if int(s[0]) == int(s[1]) else (0 if int(s[0]) > int(s[1]) else 1)

	var head := "Full time  ·  %s" % str(_res.get("label", "Match"))
	if bool(_res.get("extra_time", false)):
		head += "  ·  after extra time"
	v.add_child(UiKit.ellipsis(head, UiKit.SECONDARY, VOTES_SUB))

	# The result first, big: who won and by how much.
	var verdict := "Draw"
	var col := UiKit.TEXT
	if winner >= 0 and mine:
		verdict = ("Won by %d" if winner == me else "Lost by %d") % margin
		col = UiKit.margin_colour(winner == me)
	elif winner >= 0:
		verdict = "%s by %d" % [GameDB.club_name(home if winner == 0 else away), margin]
	var vl := UiKit.lbl(verdict, UiKit.TITLE, col, true)
	vl.name = "Verdict"
	v.add_child(vl)
	var score_inks := UiKit.club_ink_pair(home, away)
	for side in [0, 1]:
		var row := UiKit.hbox(UiKit.GAP)
		row.name = "FinalScore_%d" % side
		# Both clubs read in full text; the winner is bold, the loser plain, and
		# each name carries its club's colour (a red club's is white).
		var nm := UiKit.ellipsis(GameDB.club_name(home if side == 0 else away), UiKit.NAME,
				UiKit.readable_ink(UiKit.club_name_colour(score_inks[side]), UiKit.tinted("sheet", _wash_col())), winner != 1 - side)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var fig := UiKit.figure(UiKit.scoreline(int(_res["goals"][side]), int(_res["behinds"][side])),
				UiKit.SCORE, UiKit.TEXT)
		row.add_child(fig)
		# The same right edge as the votes below: clear of the scrollbar.
		var edge := Control.new()
		edge.name = "ScoreGutter"
		edge.custom_minimum_size.x = VOTES_GUTTER
		row.add_child(edge)
		v.add_child(row)

	# Best players and the coaches' votes, first under the result (director's
	# review 2026-11-04: they were below the fold). Yours first, then their
	# best, each club in its colour with its crest.
	_ft_best_players(v, me, mine, winner)

	# The match story: the hero, the turning point and why.
	var told_above := {}
	if mine:
		told_above = _ft_story(v, me)

	# What it means: finals, the ladder, who is next. (Nothing, for a practice match.)
	if mine and not _is_practice(_res):
		# A clear section gap after the votes, so the ladder lines do not run on.
		v.add_child(UiKit.spacer(UiKit.GAP * 2))
		var outlook := GameState.finals_outcome_line(_res)
		if outlook != "":
			var tag_now := str(_res.get("tag", ""))
			var slots: Dictionary = GameState.season.finals.get("slots", {})
			var through: bool = str(slots.get("W_" + tag_now, "")) == GameState.my_club
			var ol := UiKit.lbl(outlook, 20 if tag_now == "GF" else UiKit.BODY,
					UiKit.EMPH if through else UiKit.MUTED, true)
			ol.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ol.name = "FinalsOutcome"
			ol.set_meta("through", through)   # it stamps when you go through (FullTimeMotion)
			v.add_child(ol)
		# A debut is said once, here, in the fuller words ("kicked a goal on
		# debut"); the payoff lines below leave it out (director, 2026-11-06).
		var debut_ids := {}
		if Milestones.shown():
			var ms_texts := []
			for e in Milestones.summary_items(GameState, _res):
				if str(e.get("kind", "")) == "debut" and str(e.get("id", "")) != "":
					debut_ids[str(e["id"])] = true
					var kicked := int(((_res.get("players", {}) as Dictionary).get(str(e["id"]), {}) as Dictionary).get("goals", 0))
					ms_texts.append(Firsts.debut_line(str(e.get("name", "")), kicked))
				else:
					ms_texts.append(str(e.get("text", "")))
			if not ms_texts.is_empty():
				# A heading, then the milestone in plain weight: the ladder and the next game follow it.
				v.add_child(UiKit.section("Milestones"))
				var msl := UiKit.lbl(" ".join(ms_texts), UiKit.BODY, UiKit.TEXT)
				msl.name = "MilestoneLine"
				msl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				v.add_child(msl)
		if (_interactive or _review) and str(_res.get("tag", "")) == "":
			var moved := GameState.ladder_move_line(_pos_before)
			if moved != "":
				var ml := UiKit.lbl(moved, UiKit.BODY, VOTES_SUB)
				ml.name = "LadderMove"
				v.add_child(ml)
			var nxt := GameState.next_fixture_line()
			if nxt != "":
				var nl := UiKit.lbl(nxt, UiKit.NAME, UiKit.TEXT, true)
				nl.name = "NextFixture"
				v.add_child(nl)
		# The people it was about: a debut, a first goal, a promised run done.
		# Said only when the facts kept on the players say it; otherwise silent.
		if _interactive or _review:
			var told := []
			for it in GameState.payoff_items(_res):
				if not (str(it["kind"]) == "debut" and debut_ids.has(str(it["id"]))):
					told.append(str(it["text"]))
			told = told.slice(0, Firsts.MAX_LINES)
			if not told.is_empty():
				v.add_child(UiKit.spacer(UiKit.GAP))
				var payoffs := UiKit.vbox(UiKit.Space.TIGHT)
				payoffs.name = "PayoffLines"
				for line in told:
					var pl := UiKit.lbl(str(line), UiKit.BODY, UiKit.TEXT)
					pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
					payoffs.add_child(pl)
				v.add_child(payoffs)

	# The Grand Final's best on ground, from either side.
	var medal := GameState.norm_smith_for(_res)
	if not medal.is_empty():
		v.add_child(UiKit.spacer(UiKit.GAP))
		v.add_child(UiKit.section("Norm Smith Medal"))
		var mc := UiKit.club_ink(str(medal["club"]))
		var ml := UiKit.lbl("%s (%s)" % [str(medal["name"]), GameDB.club_name(str(medal["club"]))],
				UiKit.NAME, UiKit.club_name_colour(mc), true)
		ml.name = "NormSmithMedal"
		ml.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(ml)
		var ms := UiKit.lbl(str(medal["line"]), UiKit.BODY, UiKit.TEXT)
		ms.name = "NormSmithLine"
		ms.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(ms)

	# How it went: the few things that decided it, in football words, less
	# what the story above already said (director, 2026-11-06).
	var hiw_gap := UiKit.spacer(UiKit.GAP)
	v.add_child(hiw_gap)
	var hiw_head := UiKit.section("How it went")
	hiw_head.name = "HowItWentHead"
	v.add_child(hiw_head)
	var factors := VBoxContainer.new()
	factors.name = "MatchFactors"
	factors.add_theme_constant_override("separation", UiKit.Space.TIGHT)
	var shown_factors := MatchNotes.match_factors(_res, me if mine else 0, told_above)
	# What is now said on the screen, for the notes below to leave out.
	var said_now := told_above.duplicate()
	for it in MatchNotes.match_factor_items(_res, me if mine else 0):
		if shown_factors.has(str(it["text"])):
			said_now[str(it["fact"])] = true
	for f in shown_factors:
		var fl := _say(str(f), UiKit.BODY, UiKit.TEXT)
		fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		factors.add_child(fl)
	# The one who got away (P-16): what a former player of yours did against
	# you, when he played most of it or kicked a goal.
	if mine:
		var opp_code := str(_res["away"] if me == 0 else _res["home"])
		var gone := FormerPlayers.report_lines(_res, me, GameState.former_players(opp_code))
		for i in range(gone.size()):
			var gl := NameInk.label(str(gone[i]["text"]), _names(), UiKit.BODY, UiKit.TEXT)
			gl.name = "FormerAgainst_%d" % i
			factors.add_child(gl)
	v.add_child(factors)
	# Everything was said above: no empty heading. The node stays, hidden.
	if factors.get_child_count() == 0:
		hiw_gap.visible = false
		hiw_head.visible = false
		factors.visible = false

	# The coach's side of it: who needs a lift, and what to work on. Only
	# for your match, and only what the result above does not already say.
	if mine and (_res.get("quarter_teams", []) as Array).size() >= 2:
		var g := CoachReport.glance(CoachReport.match_report(_res, me), true)
		_glance_people(v, "Needs a lift", "ReportLift", g["lift"])
		_glance_section(v, "Coaching notes", "ReportNotes",
				CoachReport.notes_not_told(g["notes"], said_now).slice(0, 2))

	# Your calls, quarter by quarter: what each was about and how that went.
	if mine and (_interactive or _review):
		var did := MatchNotes.full_time_calls(_res, me, told_above, 5)
		if not did.is_empty():
			_glance_section(v, "Our calls by quarter", "FullTimeCalls", did)

	# A handful of numbers worth a glance; the full table is a tap away.
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(_key_stats_view(me if mine else 0))

	# Your week: who is hurt, who improved.
	if mine and (_interactive or _review):
		var week := UiKit.vbox(UiKit.Space.TIGHT)
		week.name = "YourWeek"
		var hurt := GameState.my_new_injuries()
		if not hurt.is_empty():
			var inj := UiKit.lbl("Injured: " + ", ".join(hurt), UiKit.BODY, UiKit.BAD, true)
			inj.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			week.add_child(inj)
		# One line per sitting, the first headed "Medical panel:". A cleared
		# player is good news: body ink; a career ended is the injury red.
		var panel := GameState.my_medical_rows()
		for i in range(panel.size()):
			var ok := bool(panel[i]["cleared"])
			var md := UiKit.lbl(("Medical panel: " if i == 0 else "") + str(panel[i]["text"]),
					UiKit.BODY, UiKit.TEXT if ok else UiKit.BAD, not ok)
			md.name = "YourMedical_%d" % i
			md.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			week.add_child(md)
		var report: Dictionary = GameState.last_training_report
		if str(report.get("home", "")) == home and str(report.get("away", "")) == away:
			# Who improved, and how, lives in Training (a tap below); here
			# just that it happened.
			var rises: Array = (report.get("auto", {}) as Dictionary).get("rises", [])
			if not rises.is_empty():
				var gl := UiKit.lbl("%d %s at training." % [rises.size(),
						"player improved" if rises.size() == 1 else "players improved"], UiKit.SMALL, UiKit.TEXT)
				gl.name = "TrainingCount"
				week.add_child(gl)
		if week.get_child_count() > 0:
			v.add_child(UiKit.spacer(UiKit.GAP))
			v.add_child(UiKit.section("Our week"))
			v.add_child(week)


## The votes lists at the break and at full time are one piece: a club's
## crest (and its name, at the break), then every player the coaches voted for,
## best-voted first, each a white name with his votes on the same baseline at
## the right, and his two best numbers under it. One line over both clubs says
## what the votes are (_votes_header). Club colour is the bar and the crest
## only, so a name can never pass for a button.
const VOTES_BAR_W := 5.0        # the club's bar down its block
## The crest's height.
const VOTES_MARKER := 44.0      # the crest's height: about 32 px wide
## The colour of the stat line under a name.
const VOTES_SUB := Color("cfcabe")   # the stat line under a name: a step dimmer than the name
## The gutter at the right of the votes.
const VOTES_GUTTER := 8.0       # plus the row's 8 gap: 16 clear of the scrollbar and the card's edge; the score lines use it too
## The spacing between blocks and rows.
const VOTES_STEP := 12          # one spacing step between blocks and rows


## One club's block: its crest (and name when `named`), then its voted players.
func _votes_side(code: String, ink: Color, players: Array, votes: Dictionary, pc := false, named := true) -> Control:
	var side_box := UiKit.vbox(UiKit.Space.TIGHT if pc else VOTES_STEP)
	var rows_box := UiKit.vbox(BEST_ROW_GAP_PC if pc else VOTES_STEP)
	var sh := UiKit.club_heading(code, null, UiKit.BODY if pc else UiKit.NAME, 22.0 if pc else VOTES_MARKER, ink, false, named)
	side_box.add_child(sh)
	var shown := 0
	for p in players:
		shown += 1
		var row := UiKit.vbox(0)
		row.name = "BestRow_%s" % str(p["id"])
		if pc and shown == 3:
			row.set_meta("best_third", true)
		# Name and votes share one line, bottom-aligned so their baselines meet.
		var top := UiKit.hbox(UiKit.GAP)
		var pn := UiKit.lbl(str(p["name"]), UiKit.BODY if pc else UiKit.NAME, UiKit.TEXT, true)
		pn.name = "StandoutName"
		pn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pn.size_flags_vertical = Control.SIZE_SHRINK_END
		top.add_child(pn)
		var fig := _votes_figure(votes, str(p["id"]))
		fig.size_flags_vertical = Control.SIZE_SHRINK_END
		top.add_child(fig)
		var gap := Control.new()
		gap.name = "VotesGutter"
		gap.custom_minimum_size.x = VOTES_GUTTER
		top.add_child(gap)
		row.add_child(top)
		# The line sits on the sheet's wash (the opponent's colour) and near its
		# club's bar; lift it only as far as 4.5:1 against both needs.
		var sub_ink := UiKit.readable_ink(VOTES_SUB, UiKit.tinted("sheet", ink))
		sub_ink = UiKit.readable_ink(sub_ink, UiKit.tinted("sheet", _wash_col()))
		var sub := UiKit.lbl(str(p["line"]), UiKit.SECONDARY, sub_ink)
		sub.name = "StandoutLine"
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(sub)
		rows_box.add_child(row)
	# At full time a club neither coach voted for still has its block, saying so.
	if players.is_empty() and not votes.is_empty():
		var none := UiKit.lbl("No votes", UiKit.BODY, UiKit.MUTED)
		none.name = "NoVotes"
		rows_box.add_child(none)
	side_box.add_child(rows_box)
	return UiKit.club_section_body(code, side_box, ink, VOTES_BAR_W)


## What the votes are, said once over both clubs: who voted, how the list runs.
## Hidden in a season before the coaches voted (2003, EraRules coaches_votes;
## director 2026-11-13: "Hide before 2003"): the best players still show.
func _votes_header() -> Control:
	var l := UiKit.lbl("Coaches' votes: each coach gives his best five 5, 4, 3, 2, 1", UiKit.BODY, UiKit.TEXT)
	l.name = "VotesHeading"
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.visible = EraRules.on("coaches_votes")
	return l


## A player's coaches' votes at the right of his row, as the AFL publishes
## them: every player either coach voted for, with his total ("10 votes",
## "1 vote"). Hidden on a row with none (Best so far at a break). Plain text
## colour: club colour says who, not how well.
func _votes_figure(votes: Dictionary, id: String) -> Label:
	var n := int(votes.get(id, 0))
	var l := UiKit.line("%d vote%s" % [n, "" if n == 1 else "s"] if n > 0 else "", UiKit.BODY, UiKit.TEXT, true)
	l.name = "StandoutVotes"
	l.visible = n > 0 and EraRules.on("coaches_votes")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	return l


## Best players, from the coaches' votes, as the AFL publishes them (director,
## 2026-11-08: "One ranked list"): every player either coach voted for, from
## both clubs in one list, most votes first (his side's match-rating order
## breaks a tie). Each name is in its club's colour beside its club's bar.
func _ft_best_players(v: VBoxContainer, _me: int, _mine: bool, _winner: int) -> void:
	v.add_child(UiKit.spacer(UiKit.GAP))
	v.add_child(UiKit.section("Best players"))
	v.add_child(_votes_header())
	var best_box := UiKit.vbox(VOTES_STEP)
	best_box.name = "BestPlayers"
	var votes := MatchNotes.coaches_votes(_res)
	var inks := UiKit.club_ink_pair(str(_res["home"]), str(_res["away"]))
	for r in _ranked_votes(votes):
		best_box.add_child(_ranked_row(r, votes, inks[int(r["side"])]))
	v.add_child(best_box)


## Both clubs' voted players in one list: most votes first; a tie keeps each
## side's own order (match rating) and, between sides, the home club first.
func _ranked_votes(votes: Dictionary) -> Array:
	var all := []
	for side in [0, 1]:
		var k := 0
		for p in MatchNotes.standouts_by_votes(_res, side, 99, votes):
			var r: Dictionary = (p as Dictionary).duplicate()
			r["side"] = side
			r["order"] = k
			k += 1
			all.append(r)
	all.sort_custom(func(a, b):
		var va := int(votes.get(str(a["id"]), 0))
		var vb := int(votes.get(str(b["id"]), 0))
		if va != vb:
			return va > vb
		if int(a["order"]) != int(b["order"]):
			return int(a["order"]) < int(b["order"])
		return int(a["side"]) < int(b["side"]))
	return all


## One row of the ranked list: the club's bar, the name in the club's colour
## with the votes at the right, and the player's two best stats under it.
func _ranked_row(p: Dictionary, votes: Dictionary, ink: Color) -> Control:
	var side := int(p["side"])
	var code := str(_res["home"] if side == 0 else _res["away"])
	var row := UiKit.vbox(0)
	row.name = "BestRow_%s" % str(p["id"])
	row.set_meta("side", side)
	var top := UiKit.hbox(UiKit.GAP)
	var name_ink := UiKit.readable_ink(UiKit.club_name_colour(ink), UiKit.tinted("sheet", _wash_col()))
	var pn := UiKit.lbl(str(p["name"]), UiKit.NAME, name_ink, true)
	pn.name = "StandoutName"
	pn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pn.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(pn)
	var fig := _votes_figure(votes, str(p["id"]))
	fig.size_flags_vertical = Control.SIZE_SHRINK_END
	top.add_child(fig)
	var gap := Control.new()
	gap.name = "VotesGutter"
	gap.custom_minimum_size.x = VOTES_GUTTER
	top.add_child(gap)
	row.add_child(top)
	var sub_ink := UiKit.readable_ink(VOTES_SUB, UiKit.tinted("sheet", ink))
	sub_ink = UiKit.readable_ink(sub_ink, UiKit.tinted("sheet", _wash_col()))
	var sub := UiKit.lbl("%s  ·  %s" % [GameDB.club_short(code), str(p["line"])], UiKit.SECONDARY, sub_ink)
	sub.name = "StandoutLine"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(sub)
	var wrap := UiKit.club_section_body(code, row, ink, VOTES_BAR_W)
	wrap.name = "BestRank_%s" % str(p["id"])
	return wrap


## The key stats: both clubs side by side, the larger figure in bold.
func _key_stats_view(me: int) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "KeyStats"
	var codes := [str(_res["home"]), str(_res["away"])]
	var h0 := UiKit.hbox(UiKit.Space.TIGHT)
	h0.add_child(_qcell(GameDB.club_short(codes[me]), 64, UiKit.MUTED, UiKit.SMALL, true))
	var gap := UiKit.line("", UiKit.SMALL, UiKit.MUTED)
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h0.add_child(gap)
	h0.add_child(_qcell(GameDB.club_short(codes[1 - me]), 64, UiKit.MUTED, UiKit.SMALL, true))
	v.add_child(h0)
	for row in MatchNotes.key_stats(_res, me):
		var h := UiKit.hbox(UiKit.Space.TIGHT)
		var a := int(row[1])
		var b := int(row[2])
		h.add_child(_qcell(str(a), 64, UiKit.TEXT, UiKit.BODY, a > b))
		var lab := UiKit.ellipsis(str(row[0]), UiKit.SMALL, UiKit.MUTED)
		lab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(lab)
		h.add_child(_qcell(str(b), 64, UiKit.TEXT, UiKit.BODY, b > a))
		v.add_child(h)
	return v


## A PC (landscape, roomy) shows the score and the team numbers side by side on one
## page, so nothing needs scrolling to reach the stats (director, 2026-10-14: "having to
## scroll down to see the stats part is bad"); a phone stacks them and scrolls.
func _stats_wide() -> bool:
	return ScreenLayout.roomy(UiKit.view_width(self), UiKit.view_height(self))


## The sheet on a PC grows with the screen (the canvas the player's window gives, which
## ScreenLayout sizes: a 2560x1440 window is a 1280x720 canvas at twice the pixels), up
## to its margins.
const SHEET_MAX_W := 4096.0
## The columns of a PC stats page: the score (box score), the team numbers and, at full
## time, what the calls did. This is the score column's share of the page.
const SCORE_SHARE := 1.1
## The team numbers' share of the page.
const TEAM_SHARE := 1.4
## The calls column's share of the page.
const CALLS_SHARE := 0.9


## The score (the worm, the quarters and who kicked them), the team numbers and, at full time, what our
## calls did: side by side on a PC, each as wide as its share of the page, the calls under the score
## where three columns don't fit; one above the other on a phone.
func _stats_page(host: VBoxContainer, live: bool, players_first: bool, calls: Control = null) -> BoxScore:
	var bs := BoxScore.new()
	# The scoreboard stays over a phone's sheets, so there the page opens on the worm.
	bs.show_score = not _stacked
	var msv := MatchStatsView.new()
	msv.players_first = players_first
	if not _stats_wide():
		host.add_child(bs.setup(_res, live))
		host.add_child(UiKit.spacer(UiKit.GAP))
		host.add_child(msv.setup(_res, _my_side, live))
		if calls != null:
			host.add_child(UiKit.spacer(UiKit.GAP))
			host.add_child(calls)
		return bs
	var w := UiKit.view_width(self)
	var three := calls != null and w >= WHOLE_BREAK_W
	var shares := SCORE_SHARE + TEAM_SHARE + (CALLS_SHARE if three else 0.0)
	bs.compact = true
	msv.compact = true
	# The width the team numbers will have: how many columns of groups they stand in.
	msv.room = (w - 24.0 - 40.0 - float(UiKit.Space.GUTTER) * (2.0 if three else 1.0)) * TEAM_SHARE / shares
	var cols := UiKit.hbox(UiKit.Space.GUTTER)
	cols.name = "StatsColumns"
	var left := UiKit.vbox(UiKit.Space.COLUMN)
	left.add_child(bs.setup(_res, live))
	var parts := [[left, SCORE_SHARE], [msv.setup(_res, _my_side, live), TEAM_SHARE]]
	if three:
		parts.append([calls, CALLS_SHARE])
	elif calls != null:
		left.add_child(calls)
	for p in parts:
		var c: Control = p[0]
		c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		c.size_flags_stretch_ratio = float(p[1])
		c.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		cols.add_child(c)
	host.add_child(cols)
	return bs


## The Stats tab: the box score (BoxScore), then team and player stats a tab apart
## (MatchStatsView, the same view as at the breaks), and what your calls did - on a
## PC a third column beside them, so the whole page shows at once.
func _ft_stats(v: VBoxContainer) -> void:
	var box := UiKit.vbox(UiKit.GAP)
	box.name = "MatchStats"
	v.add_child(box)
	_stats_page(box, false, false, _calls_view(0) if _interactive else null)


## A centred cell of fixed width.
func _qcell(text: String, w: int, col: Color, fs: int, bold := false) -> Label:
	var l := UiKit.line(text, fs, col, bold)
	l.custom_minimum_size = Vector2(w, 0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


## Router back hook. A live match cannot be abandoned half way (the rest of
## the round is already on the ladder), so back is swallowed until full time.
func handle_back() -> bool:
	# The Norm Smith, then the premiership ceremony: Back leaves each, as
	# Continue does.
	if _norm != null and is_instance_valid(_norm):
		_norm.go_on()
		return true
	if _ceremony != null and is_instance_valid(_ceremony):
		_ceremony.finish_now()
		return true
	# A legend's farewell: Back leaves it, as its Continue does, and full time
	# comes up (director, 2026-11-26).
	var fw: Object = _farewell_ref.get_ref() if _farewell_ref != null else null
	if fw is FarewellVignette and (fw as FarewellVignette).is_open():
		(fw as FarewellVignette).finish_now()
		return true
	# The bench's drawer on the oval shuts first.
	if _pitch != null and _pitch.close_bench():
		return true
	# A player list opened from the break closes first.
	if _sheet_overlay != null and is_instance_valid(_sheet_overlay):
		_close_sheet()
		return true
	# An open report closes first, live or at full time.
	if _report_overlay != null and is_instance_valid(_report_overlay):
		_close_report()
		return true
	# A call's sheet on the break closes next, the top one first; the break stays.
	if not _break_sheets.is_empty():
		_close_top_break_sheet()
		return true
	# In the full-time review, Stats and Report go back to Summary.
	if _fulltime_shown and _ft_tab != "summary" and not _ft_box.is_empty() \
			and is_instance_valid(_ft_box["overlay"]):
		_ft_tab = "summary"
		_render_ft()
		return true
	if _interactive and not _finished:
		_feed_hint("Finish the match first. Skip to full time jumps ahead.")
		return true
	return false


## A hint line in the feed.
func _feed_hint(text: String) -> void:
	_feed_text(text, false, "Hint")


## Queues a relayout on a resize; on leaving, pauses the oval and frees any farewell left on the root.
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _pitch != null and is_inside_tree():
		if not _reflow_queued:
			_reflow_queued = true
			_reflow.call_deferred()
	elif what == NOTIFICATION_EXIT_TREE and _pitch != null:
		_pitch.pause()
		# A farewell shown at full time lives on the root: leaving by Back must not
		# leave it standing over the next screen.
		var tree := get_tree()
		if tree != null:
			var fv := tree.root.find_child("FarewellVignette", true, false)
			if fv != null:
				var holder := fv.get_parent()
				(holder if holder is CanvasLayer else fv).queue_free()


## Lays the screen out again for a new size, remaking the scoreboard.
func _reflow() -> void:
	_reflow_queued = false
	if not is_inside_tree() or _pitch == null or _root == null or _body == null:
		return
	if _margin != null:
		UiKit.apply_insets(_margin, 10)
	var stack := UiKit.view_width(self) < 640.0
	# The scoreboard is made again for the new width, in its new place.
	if _board != null and is_instance_valid(_board):
		if _board.get_parent() != null:
			_board.get_parent().remove_child(_board)
		_board.queue_free()
	if stack != _stacked or (not stack and _wide_break()) != _pc:
		_pitch.get_parent().remove_child(_pitch)
		_side_panel.get_parent().remove_child(_side_panel)
		_root.remove_child(_body)
		_body.queue_free()
		_mount_body(stack)
		_root.add_child(_body)
	else:
		_orient_pitch(stack)
		_fit_side_panel()
	_board = _scoreboard()
	_place_board()
	_sync_bug()
	_paint_scoreboard()
	_paint_live_stats()
	_fit_docked.call_deferred()



## Injuries and the odd turning point in the feed (MatchNotes.story_feed_line).
func _story_feed(ev: Dictionary) -> void:
	var text := MatchNotes.story_feed_line(_duel_mem, ev)
	if text != "":
		_feed_text("%s  %s" % [_clock_text(int(ev.get("q", 1)), int(ev.get("min", 0))), text],
				false, "StoryLine")


## A career best for one of yours, in bold so a once-in-a-career moment is
## not lost among routine lines (MatchNotes.career_high_lines). True when a
## line was added.
func _career_high_feed(ev: Dictionary) -> bool:
	var sim = GameState.pending_sim
	var extra := int(ev.get("q", 1)) == 4 and (bool(_res.get("extra_time", false))
			or (_interactive and sim != null and sim.needs_extra_time()))
	var lines := MatchNotes.career_high_lines(_duel_mem, ev, _res, extra)
	for text in lines:
		_feed_text("%s  %s" % [_clock_text(int(ev.get("q", 1)), int(ev.get("min", 0))), str(text)],
				true, "CareerHighLine")
	return not lines.is_empty()


## The High Press taking hold, once a side a match: the first time the
## side whose plan it is defends after setting it (V2, press pilot).
func _press_feed(event_index: int, ev: Dictionary) -> void:
	var presser := MatchNotes.press_trigger(_res.get("timeline", []), event_index, ev, _press_said)
	if presser < 0:
		return
	_press_said[presser] = true
	var code := str(_res["home"] if presser == 0 else _res["away"])
	_feed_text("%s  %s" % [_clock_text(int(ev.get("q", 1)), int(ev.get("min", 0))), MatchNotes.press_line(code)],
			false, "PressLine")


## A side's game plan starting, carrying on over a break or ending, and a short
## call running out (P-12, MatchNotes.call_lines). A break's line comes after
## the break's own score line. A plan dropped at the break is said at the
## next bounce, once the break's calls are made, without the new quarter's clock.
func _call_feed(event_index: int, ev: Dictionary) -> void:
	var lines := MatchNotes.call_lines(_res.get("timeline", []), event_index, ev, _call_mem,
			str(_res["home"]), str(_res["away"]))
	var unstamped := int(_call_mem.get("break_lines", 0))
	for i in range(lines.size()):
		var stamp := "" if i < unstamped else "%s  " % _clock_text(int(ev.get("q", 1)), int(ev.get("min", 0)))
		_feed_text(stamp + str(lines[i]), false, "CallLine")


## The battle in the feed, rarely (MatchNotes.duel_feed_line).
func _duel_feed(ev: Dictionary) -> void:
	var text := MatchNotes.duel_feed_line(_duel_mem, ev)
	if text != "":
		_feed_text("%s  %s" % [_clock_text(int(ev.get("q", 1)), int(ev.get("min", 0))), text],
				false, "DuelLine")
