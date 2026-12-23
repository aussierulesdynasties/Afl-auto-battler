class_name AwardsCountView
extends VBoxContainer
## The awards-night count (T5.Q23b), round by round from the votes each round
## really gave (AwardsCount.gd): the Brownlow, or your club's best and fairest.
## Watched live or a round at a time; the board holds only the votes read so
## far. It adds up the record and never works out a vote. Presentation only.
##
## Brownlow night (awards season spec 4.4; director 2026-12-05, "Rounds at a
## glance, slow finish" and all four stops): live, each round lands whole
## until the last SLOW_ROUNDS, which are read a game at a time. A read that
## changes the story stops on a line over the board: an ineligible man on top,
## a leader who can't be caught, a new leader, and your players polling.

## The position moved: a game or a round read, Watch or Pause.
signal moved

## The live waits are 15% quicker than first built (director, 2026-12-06:
## "speed it up a touch, like 15% faster"): each is the old one / 1.15.
## A round read at a glance, live: the board settles and is read (was 3.0).
const ROUND_BEAT := 2.6
## The run home: the season's last rounds are read a game at a time.
const SLOW_ROUNDS := 4
## A game's votes in the run home, read out live, long enough to read its three names (was 2.0).
const GAME_PACE := 1.74
## The pause after each round of the run home, live, before the next is read (was 1.0).
const ROUND_PAUSE := 0.87
## Your club's count, live: one game at a time.
const CLUB_PACE := 2.0
## Each stop line holds the count this long, live (was 1.5).
const STOP_HOLD := 1.3
## A board row slides to its new place over this long.
const SLIDE := 0.35
## Players on the board; level players at the cut are summed up under it.
const BOARD_ROWS := 10
## A board row is read, not tapped: one line a man, so the top ten, the
## game just read and the stop line fit a phone without scrolling (director,
## 2026-12-06: "A: top 10, one line").
const ROW_H := 32
## On a phone narrower than this (px), the club and "ineligible" go under the
## name, so no name is cut to a few letters (director, 2026-12-06, "B: two
## lines"; phones 360 wide and up keep one line).
const NARROW_W := 360.0
## A board row's height on a narrow phone: the name over the club.
const ROW_H_NARROW := 46
## The rank column's width (px).
const RANK_W := 34.0
## The total column's width (px).
const TOTAL_W := 30.0
## The latest gain column's width (px).
const GAIN_W := 30.0
## A game's votes: the points, right-aligned so the names line up.
const POINTS_W := 12.0
## The honour's art height on the opening card (px).
const ART_H := 120.0
## The order stops play in when several come on one read (spec 4.4).
const STOP_ORDER := ["ineligible", "caught", "leader", "ours"]

## "votes" (the Brownlow) or "bf" (your club's best and fairest).
var kind := "votes"
## AwardsCount.brownlow_steps or club_steps.
var steps: Array = []
## Steps read in full, and games read of the next.
var rounds := 0
## Games read of the next step.
var matches := 0
## Read on by itself (Watch) or a round a tap.
var live := false
## Skip to the result was taken: the final board alone, no round on it.
var skipped := false
## Who is listed first among level totals (ids, A to Z by name): never the
## final placings, which would give the result away part way through.
var order: Array = []
## id -> his Brownlow eligibility as stored with the season's awards; a player
## not in them falls back to his flag in the lists.
var eligible := {}
## The count's title.
var title := ""
## The line under the title.
var subtitle := ""
## The honour's picture on the opening card (HonoursArt id), and its lines.
var art := ""
## The opening card's lines.
var opening: Array = []
## The last read's stops, in order: [{kind, text, club}].
var stop_lines: Array = []

## The page's column, rebuilt by render.
var _page: VBoxContainer
## The one-shot timer that reads the next game live.
var _clock: Timer
## Live: puts the next stop line up, one STOP_HOLD after the last.
var _line_clock: Timer
## The stop line's one slot on the page now, or null.
var _stop_slot: VBoxContainer
## The stop line in the slot: live, each replaces the last one STOP_HOLD on.
var _line := 0
## The last read was a tap (Next round, Skip round): its first line alone, no hold.
var _tapped := false
## id -> ineligible, looked up once a night.
var _out_cache := {}
## What has been said once already: the last outright leader ("leader"), the
## can't-be-caught line ("caught"), ineligible men shown on top ("out": {id}).
var _flags := {}
## id -> total on the board last drawn, so a total counts up from there.
var _shown := {}
## id -> the board row he was drawn in last, so a row slides from there.
var _was_at := {}


## Builds the page's column and the clocks.
func _init() -> void:
	add_theme_constant_override("separation", 0)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_page = UiKit.vbox(UiKit.GAP)
	_page.name = "CountPage"
	add_child(_page)
	_clock = Timer.new()
	_clock.name = "CountClock"
	_clock.one_shot = true
	_clock.timeout.connect(_tick)
	add_child(_clock)
	_line_clock = Timer.new()
	_line_clock.name = "CountLineClock"
	_line_clock.one_shot = true
	_line_clock.timeout.connect(_next_line)
	add_child(_line_clock)


## Where the count has got to, for the save.
func position() -> Dictionary:
	return {"round": rounds, "match": matches, "skipped": skipped}


## Back to a saved position, never past the end. A save from before Brownlow
## night may hold the old Rising Star break's keys: they are passed over.
func restore(at: Dictionary) -> void:
	rounds = clampi(int(at.get("round", 0)), 0, steps.size())
	matches = 0
	if rounds < steps.size():
		matches = clampi(int(at.get("match", 0)), 0, maxi(0, (steps[rounds]["matches"] as Array).size() - 1))
	# A save from before the glance rounds may stop part-way through one: the
	# rest of that round is read with it, as a glance round is.
	if kind == "votes" and rounds < glance_rounds() and matches > 0:
		rounds += 1
		matches = 0
	skipped = bool(at.get("skipped", false)) and rounds >= steps.size()
	stop_lines = []
	_was_at = {}
	_flags = flags_at(steps, rounds, matches, kind, _ineligible, glance_rounds())


## Every round read: the board is the final count.
func done() -> bool:
	return rounds >= steps.size()


## The round being read, or the one just read (-1 before Round 1).
func current() -> int:
	return rounds if matches > 0 else rounds - 1


## How many of the first steps are read at a glance, a round a beat: on the
## Brownlow every round before the last SLOW_ROUNDS; your club's count none.
func glance_rounds() -> int:
	return maxi(0, steps.size() - SLOW_ROUNDS) if kind == "votes" else 0


## Watch, or Pause a count being watched.
func watch() -> void:
	if live:
		live = false
		_clock.stop()
		_line_clock.stop()
		_changed()
		return
	if done():
		return
	live = true
	_tick()


## A round at a tap: the rest of the round being read, or the next round
## whole. A count being watched stops.
func next_round() -> void:
	live = false
	_clock.stop()
	_line_clock.stop()
	_read(_to_boundary, true)
	_changed()


## The round being read, or the next, at once; a count being watched reads on.
func skip_round() -> void:
	_line_clock.stop()
	_read(_to_boundary, true)
	_changed()
	if live:
		if done():
			live = false
			_changed()
		else:
			_clock.start(_wait())


## The rest of the count at once: the final board, with no stops.
func skip_all() -> void:
	live = false
	_clock.stop()
	_line_clock.stop()
	rounds = steps.size()
	matches = 0
	skipped = true
	stop_lines = []
	_was_at = {}
	_changed()


## Live only: reads the next item, stops at the end, redraws and waits for the next.
func _tick() -> void:
	if not live:
		return
	_read(_item, false)
	if done():
		live = false
	_changed()
	if live:
		_clock.start(_wait())


## Moves the count with `move` and works out the stops that read made. Live,
## its lines take the one slot in turn, STOP_HOLD apart; a tap shows the first
## line alone, at once.
func _read(move: Callable, tapped: bool) -> void:
	var r0 := rounds
	var m0 := matches
	move.call()
	stop_lines = stops_between(steps, r0, m0, rounds, matches, _flags, kind, _ineligible, GameState.my_club) \
			if (rounds != r0 or matches != m0) else []
	_tapped = tapped
	_line = 0
	if live and not tapped and stop_lines.size() > 1:
		_line_clock.start(STOP_HOLD)


## Live: the next stop line takes the slot.
func _next_line() -> void:
	if _line + 1 >= stop_lines.size():
		return
	_line += 1
	if is_instance_valid(_stop_slot):
		UiKit.clear(_stop_slot)
		_stop_slot.add_child(_stop_label(stop_lines[_line]))
	if _line + 1 < stop_lines.size():
		_line_clock.start(STOP_HOLD)


## How long, live, before the next read: the beat, and STOP_HOLD for each
## line the last read stopped on (a tapped read holds for none).
func _wait() -> float:
	var hold := 0.0 if _tapped else STOP_HOLD * stop_lines.size()
	if kind == "bf":
		return CLUB_PACE + hold
	var just_read := rounds - 1 if matches == 0 else rounds
	if matches == 0 and just_read >= 0 and just_read < glance_rounds():
		return ROUND_BEAT + hold  # a round read at a glance
	if matches == 0:
		return ROUND_PAUSE + GAME_PACE + hold  # a round of the run home just ended
	return GAME_PACE + hold


## One read: a whole round at a glance, else one game.
func _item() -> void:
	if rounds >= steps.size():
		return
	if matches == 0 and rounds < glance_rounds():
		rounds += 1
		return
	matches += 1
	if matches >= (steps[rounds]["matches"] as Array).size():
		rounds += 1
		matches = 0


## Moves to the next round's start.
func _to_boundary() -> void:
	if rounds < steps.size():
		rounds += 1
		matches = 0


## Redraws the page and emits moved.
func _changed() -> void:
	render()
	moved.emit()


# ---------------------------------------------------------------------------
# The stops (spec 4.4). Pure: the same steps give the same stops, so a night
# picked up again rebuilds what it has said from the start (flags_at), and the
# season measurement (live_seconds) counts them without a screen.

## The stops a read from (r0, m0) to (r1, m1) makes, in STOP_ORDER, as
## [{kind, text, club}]. `flags` holds what has been said once and is updated.
## `out` (id -> bool) says a player is ineligible. Your club's count ("bf",
## spec 4.5) stops only when a man hits the front or can't be caught: every
## man in it is yours, and none is ineligible.
static func stops_between(st: Array, r0: int, m0: int, r1: int, m1: int, flags: Dictionary,
		count_kind: String, out: Callable, my_club: String) -> Array:
	if count_kind not in ["votes", "bf"]:
		return []
	var club_count := count_kind == "bf"
	if club_count:
		out = func(_id: String) -> bool: return false
	var t := AwardsCount.totals(st, r1, m1)
	var found := []
	var top := 0
	for id in t:
		top = maxi(top, int(t[id]["total"]))
	if top <= 0:
		return found
	var on_top := []
	for id in t:
		if int(t[id]["total"]) == top:
			on_top.append(str(id))
	on_top.sort()
	# An ineligible man on top, outright or level: once each.
	var shown_out: Dictionary = flags.get("out", {})
	for id in on_top:
		if out.call(id) and not shown_out.has(id):
			shown_out[id] = true
			found.append({"kind": "ineligible", "club": str(t[id]["club"]),
					"text": "%s leads, but he can't win it." % _name(id)})
	flags["out"] = shown_out
	# The eligible leader no eligible player can reach: once.
	var sealed := ""
	if not bool(flags.get("caught", false)):
		sealed = caught(st, r1, m1, t, out, 5 if club_count else 3)
		if sealed != "":
			flags["caught"] = true
			found.append({"kind": "caught", "club": str(t[sealed]["club"]), "text": "%s can't be caught." % _name(sealed)})
	# A new outright leader; a level top changes nothing. When the same read
	# makes him uncatchable, "can't be caught" says it alone (director,
	# 2026-12-06).
	if on_top.size() == 1 and on_top[0] != str(flags.get("leader", "")):
		flags["leader"] = on_top[0]
		if on_top[0] != sealed:
			found.append({"kind": "leader", "club": str(t[on_top[0]]["club"]),
					"text": "%s hits the front." % _name(on_top[0])})
	# Your players best on ground in this read: 3 votes in one game (director,
	# 2026-12-06: "Only 3-vote games"). The Ours line under the board shows
	# every vote.
	var best := [] if club_count else _ours_best_between(st, r0, m0, r1, m1, my_club)
	if not best.is_empty():
		var parts := []
		for id in best:
			parts.append("3 votes: %s" % _name(str(id)))
		found.append({"kind": "ours", "club": my_club, "text": "%s (ours)" % ", ".join(parts)})
	return found


## The eligible player who can't be caught after reading to (r, m), or "":
## his total is above every other eligible player's total plus `per` (the most
## one game gives a man: 3 umpires' votes, 5 in your club's count) for each
## game that player's club has left to read, and above `per` for each game of
## the club with the most left (a player yet to poll); only while a game is
## left. `t` is AwardsCount.totals there.
static func caught(st: Array, r: int, m: int, t: Dictionary, out: Callable, per := 3) -> String:
	var left := games_left(st, r, m)
	var most := 0
	for c in left:
		most = maxi(most, int(left[c]))
	if most <= 0:
		return ""  # every game read: the final board says it
	var lead := ""
	var best := -1
	for id in t:
		if out.call(str(id)):
			continue
		var tot := int(t[id]["total"])
		if tot > best or (tot == best and str(id) < lead):
			best = tot
			lead = str(id)
	if lead == "" or best <= per * most:
		return ""
	for id in t:
		if str(id) == lead or out.call(str(id)):
			continue
		if int(t[id]["total"]) + per * int(left.get(str(t[id]["club"]), 0)) >= best:
			return ""
	return lead


## Club code -> games it has left to read after (r, m).
static func games_left(st: Array, r: int, m: int) -> Dictionary:
	var left := {}
	for i in range(r, st.size()):
		var ms: Array = st[i]["matches"]
		for j in range(m if i == r else 0, ms.size()):
			for side in ["home", "away"]:
				var c := str(ms[j].get(side, ""))
				if c != "":
					left[c] = int(left.get(c, 0)) + 1
	return left


## [[id, votes]] for your club's players who polled from (r0, m0) to (r1, m1),
## the most first (then by id).
static func _ours_between(st: Array, r0: int, m0: int, r1: int, m1: int, my_club: String) -> Array:
	var got := {}
	var r := r0
	var m := m0
	while r < st.size() and (r < r1 or (r == r1 and m < m1)):
		var ms: Array = st[r]["matches"]
		if m < ms.size():
			for v in ms[m]["votes"]:
				if str(v[2]) == my_club:
					got[str(v[0])] = int(got.get(str(v[0]), 0)) + int(v[1])
		m += 1
		if m >= ms.size():
			r += 1
			m = 0
	var list := []
	for id in got:
		list.append([id, int(got[id])])
	list.sort_custom(func(a, c): return int(a[1]) > int(c[1]) if int(a[1]) != int(c[1]) else str(a[0]) < str(c[0]))
	return list


## Your players with 3 votes in one game read from (r0, m0) up to (r1, m1),
## in the order read, each once.
static func _ours_best_between(st: Array, r0: int, m0: int, r1: int, m1: int, my_club: String) -> Array:
	var best := []
	var r := r0
	var m := m0
	while r < st.size() and (r < r1 or (r == r1 and m < m1)):
		var ms: Array = st[r]["matches"]
		if m < ms.size():
			for v in ms[m]["votes"]:
				if str(v[2]) == my_club and int(v[1]) >= 3 and not best.has(str(v[0])):
					best.append(str(v[0]))
		m += 1
		if m >= ms.size():
			r += 1
			m = 0
	return best


## What the count has said by (r, m), read from the start the way Watch reads
## it (a round at a glance, then a game at a time): a night picked up again
## never says a once-only line twice.
static func flags_at(st: Array, r: int, m: int, count_kind: String, out: Callable, glance: int) -> Dictionary:
	var flags := {}
	var at := [0, 0]
	while at[0] < r or (at[0] == r and at[1] < m):
		var nxt := _step(st, at[0], at[1], glance)
		if nxt[0] > r or (nxt[0] == r and nxt[1] > m):
			nxt = [r, m]
		stops_between(st, at[0], at[1], nxt[0], nxt[1], flags, count_kind, out, "")
		at = nxt
	return flags


## The position one live read on from (r, m).
static func _step(st: Array, r: int, m: int, glance: int) -> Array:
	if r >= st.size():
		return [r, m]
	if m == 0 and r < glance:
		return [r + 1, 0]
	var n := (st[r]["matches"] as Array).size()
	return [r + 1, 0] if m + 1 >= n else [r, m + 1]


## The live length of a whole count watched from Round 1, and its stops by
## kind: {seconds, stops: {kind: n}}. For the season measurement.
static func live_seconds(st: Array, out: Callable, my_club: String, count_kind := "votes") -> Dictionary:
	var glance := maxi(0, st.size() - SLOW_ROUNDS) if count_kind == "votes" else 0
	var flags := {}
	var secs := 0.0
	var kinds := {}
	var at := [0, 0]
	while at[0] < st.size():
		var nxt := _step(st, at[0], at[1], glance)
		var lines := stops_between(st, at[0], at[1], nxt[0], nxt[1], flags, count_kind, out, my_club)
		for l in lines:
			kinds[l["kind"]] = int(kinds.get(l["kind"], 0)) + 1
		var hold := STOP_HOLD * lines.size()
		if nxt[0] >= st.size():
			secs += hold  # the final board: only its lines hold it
			break
		if count_kind == "bf":
			secs += CLUB_PACE + hold
		elif nxt[1] == 0 and nxt[0] - 1 < glance:
			secs += ROUND_BEAT + hold
		elif nxt[1] == 0:
			secs += ROUND_PAUSE + GAME_PACE + hold
		else:
			secs += GAME_PACE + hold
		at = nxt
	return {"seconds": secs, "stops": kinds}


## A player's name as the awards give it.
static func _name(id: String) -> String:
	return GameState.award_name({"id": id})


# ---------------------------------------------------------------------------
# The page.

## Rebuilds the page: the title, then the subtitle and opening card, or the
## round, its latest game, the read's stop lines and the board.
func render() -> void:
	UiKit.clear(_page)
	_stop_slot = null
	var head := UiKit.heading(title, UiKit.TITLE)
	head.name = "CountTitle"
	head.add_theme_color_override("font_color", StatsSide.mine_ink())
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_page.add_child(head)
	# The subtitle opens the night; once the count runs its room goes to the
	# board, so the run home fits a phone.
	if rounds == 0 and matches == 0:
		_page.add_child(_words(subtitle, UiKit.MUTED, UiKit.SECONDARY))
		_opening_card()
		_was_at = {}
		return
	# The last round read stays up under the final count; Skip to the result
	# shows the final board alone, under its own "Final count". A round read at
	# a glance shows its board alone: its games are not read out.
	var games := not skipped and current() >= glance_rounds()
	_round_heading()
	if games:
		_latest_game()
	_stops()
	_board_section("" if skipped else ("Final count" if done() else "Leaderboard"))
	var now := {}
	for r in AwardsCount.board(steps, rounds, matches, order):
		now[str(r["id"])] = int(r["total"])
	_shown = now


## The stop line's one slot over the board while a count is being read: it
## holds its place between reads, so the board under it never jumps.
func _stops() -> void:
	if skipped or (done() and stop_lines.is_empty()):
		return
	_stop_slot = UiKit.vbox(0)
	_stop_slot.name = "CountStops"
	_stop_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Room for two lines, so a stop that wraps never moves the board. Your
	# club's count keeps one: its stops are short, and its top ten fits a
	# phone only so (director, 2026-12-06, "Option 1: compact").
	_stop_slot.custom_minimum_size.y = ceilf(float(UiKit.HEADING) * UiKit.text_scale * 1.4 * (1.0 if kind == "bf" else 2.0))
	_page.add_child(_stop_slot)
	if _line < stop_lines.size():
		_stop_slot.add_child(_stop_label(stop_lines[_line]))


## One stop line, bold, in the club's colour where it reads.
func _stop_label(line: Dictionary) -> Label:
	var club := str(line.get("club", ""))
	var ink := StatsSide.mine_ink() if club == GameState.my_club else StatsSide.ink(club)
	var l := _words(str(line.get("text", "")), ink, UiKit.HEADING, true)
	l.name = "CountStop_" + str(line.get("kind", ""))
	UiKit.reveal(l)
	return l


## The opening card: the honour's art and its lines.
func _opening_card() -> void:
	var holder := CenterContainer.new()
	holder.name = "CountArt"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(HonoursArt.view(art, ART_H, GameState.my_club, 0, title))
	_page.add_child(holder)
	for line in opening:
		var l := _words(str(line), UiKit.TEXT, UiKit.BODY)
		l.name = "CountOpening"
		_page.add_child(l)


## "Round 7" big, "of 24 · game 4 of 9" under it; a final by its name.
func _round_heading() -> void:
	var big := "Final count"
	var small := "All %d %s read" % [steps.size(), "rounds" if kind == "votes" else "games"]
	if not skipped and current() >= 0:
		var st: Dictionary = steps[current()]
		big = _short(str(st["label"]))
		var parts := []
		if kind == "votes":
			parts.append("of %d" % steps.size())
			var extra := str(st["label"]).get_slice(" · ", 1) if str(st["label"]).contains(" · ") else ""
			if extra != "":
				parts.append(extra)
			var n := (st["matches"] as Array).size()
			if matches > 0:
				parts.append("game %d of %d" % [matches, n])
			else:
				parts.append("all %d games" % n)
		else:
			var m: Dictionary = (st["matches"] as Array)[0]
			parts.append("v %s" % GameDB.club_name(str(m["away"])))
		small = " · ".join(parts)
	var h := UiKit.heading(big, UiKit.RATING)
	h.name = "CountRound"
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var s := _words(small, UiKit.MUTED, UiKit.SECONDARY)
	s.name = "CountRoundLine"
	# Your club's count: the opponent beside the game, so the top ten fits.
	if kind == "bf" and current() >= 0 and not skipped:
		h.autowrap_mode = TextServer.AUTOWRAP_OFF
		var row := UiKit.hbox(UiKit.Space.CLOSE)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_child(h)
		s.size_flags_vertical = Control.SIZE_SHRINK_END
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(s)
		_page.add_child(row)
		return
	_page.add_child(h)
	_page.add_child(s)


## The game just read: its clubs, then its votes, the most first.
func _latest_game() -> void:
	var at := current()
	if at < 0:
		return
	var ms: Array = steps[at]["matches"]
	var idx := (matches if at == rounds else ms.size()) - 1
	if idx < 0 or idx >= ms.size():
		return
	var game := _game(ms[idx], kind == "votes")
	game.name = "CountLatest"
	_page.add_child(game)
	UiKit.reveal(game)


## One game: "Carlton v Essendon", then its votes a line each, the most first
## ("3  Name  Club"), on the Brownlow your club's names in bold and each club's
## short name in that club's ink (your club's own count: every name is yours).
func _game(m: Dictionary, teams: bool) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	if teams:
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", 0)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		line.add_child(UiKit.line(GameDB.club_name(str(m["home"])), UiKit.SECONDARY, StatsSide.code_ink(str(m["home"])), true))
		line.add_child(UiKit.line(" v ", UiKit.SECONDARY, UiKit.MUTED))
		line.add_child(UiKit.line(GameDB.club_name(str(m["away"])), UiKit.SECONDARY, StatsSide.code_ink(str(m["away"])), true))
		v.add_child(line)
	var votes := UiKit.vbox(0)
	votes.name = "Votes"
	votes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var list: Array = m.get("votes", [])
	# Your club's count: its five votes run on, a line or two, so the top
	# ten fits a phone (director, 2026-12-06, "Option 1: compact").
	if kind == "bf" and not list.is_empty():
		var run := HFlowContainer.new()
		run.add_theme_constant_override("h_separation", 0)
		run.add_theme_constant_override("v_separation", 0)
		run.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for i in range(list.size()):
			var w := "%d %s" % [int(list[i][1]), GameState.award_name({"id": str(list[i][0])})]
			run.add_child(UiKit.line(w + ("  ·  " if i < list.size() - 1 else ""), UiKit.BODY, UiKit.TEXT))
		votes.add_child(run)
		v.add_child(votes)
		return v
	if list.is_empty():
		votes.add_child(UiKit.line("No votes", UiKit.BODY, UiKit.MUTED))
	for vote in list:
		var club := str(vote[2])
		var mine := kind == "votes" and club == GameState.my_club
		# A line that wraps: a long name with a long club puts the club under
		# it rather than past the phone's edge.
		var one := HFlowContainer.new()
		one.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
		one.add_theme_constant_override("v_separation", 0)
		one.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var pts := UiKit.line(str(int(vote[1])), UiKit.BODY, UiKit.TEXT, true)
		pts.custom_minimum_size.x = POINTS_W
		pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		one.add_child(pts)
		one.add_child(UiKit.line(GameState.award_name({"id": str(vote[0])}), UiKit.BODY,
				UiKit.TEXT, mine))
		if kind == "votes":
			one.add_child(UiKit.line(GameDB.club_short(club), UiKit.SECONDARY, StatsSide.code_ink(club), mine))
		votes.add_child(one)
	v.add_child(votes)
	return v


## The board from the votes read so far, level totals sharing a rank. A tie is
## never split at the cut; your club's best is shown under it when he is not
## on it.
func _board_section(heading: String) -> void:
	var rows := AwardsCount.board(steps, rounds, matches, order)
	var box := UiKit.vbox(0)
	box.name = "CountBoard"
	box.add_child(_gap(10))
	if heading != "":
		var h := _words(heading, UiKit.TEXT, UiKit.HEADING, true)
		h.name = "CountBoardHeading"
		box.add_child(h)
		box.add_child(_gap(4))
	_page.add_child(box)
	if rows.is_empty():
		box.add_child(_words("No votes yet.", UiKit.MUTED, UiKit.BODY))
		return
	var shown := mini(BOARD_ROWS, rows.size())
	while shown < rows.size() and int(rows[shown]["total"]) == int(rows[shown - 1]["total"]) \
			and int(rows[shown - 1]["total"]) != int(rows[0]["total"]):
		shown -= 1
	var mine_on := false
	# The rows sit in a plain control, a row height apart, so each can slide
	# from where it was on the last board to its new place.
	var row_h := _row_h()
	var lane := Control.new()
	lane.name = "CountRows"
	lane.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lane.clip_contents = true
	lane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lane.custom_minimum_size.y = row_h * shown
	box.add_child(lane)
	var slide := UiKit.motion_on() and not _was_at.is_empty()
	var at := {}
	for i in range(shown):
		var id := str(rows[i]["id"])
		var row := _row(rows[i], i % 2 == 1)
		row.name = "CountRow_%d" % (i + 1)
		lane.add_child(row)
		at[id] = i
		var to := row_h * i
		# Anchored across the lane's width, so a row is as wide as the board from
		# the first frame, before any resize.
		row.anchor_left = 0.0
		row.anchor_right = 1.0
		row.offset_left = 0.0
		row.offset_right = 0.0
		row.offset_top = to
		row.offset_bottom = to + row_h
		if slide and int(_was_at.get(id, -1)) != i:
			var was := int(_was_at.get(id, -1))
			# A new man slides in from under the board's edge (the lane clips).
			# It moves by its top and bottom offsets, never `position`: setting
			# position before the first layout fixes the row's width at its
			# smallest, so it ran past the lane and lost its club and total.
			var from := row_h * was if was >= 0 else row_h * shown
			row.offset_top = from
			row.offset_bottom = from + row_h
			# While it moves, a row is solid in the sheet's own colour, and a
			# man climbing passes over the ones he climbs past: two names never
			# show through each other. It goes back to its own fill on arrival.
			var flat := row.get_theme_stylebox("panel") as StyleBoxFlat
			var fill := flat.bg_color if flat != null else Color.TRANSPARENT
			if flat != null:
				flat.bg_color = UiKit.PANEL
			row.z_index = 1 if was < 0 or was > i else 0
			var t := row.create_tween()
			t.tween_property(row, "offset_top", to, SLIDE) \
					.set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)
			t.parallel().tween_property(row, "offset_bottom", to + row_h, SLIDE) \
					.set_trans(UiKit.Motion.TRANS_IN).set_ease(UiKit.Motion.EASE_IN)
			t.tween_callback(func() -> void:
				row.z_index = 0
				if flat != null:
					flat.bg_color = fill)
		mine_on = mine_on or str(rows[i]["club"]) == GameState.my_club
	_was_at = at
	if shown < rows.size():
		var next := int(rows[shown]["total"])
		var level := 0
		for r in rows.slice(shown):
			if int(r["total"]) == next:
				level += 1
		if shown + level > BOARD_ROWS:
			var more := _words("%d more on %d %s." % [level, next, "vote" if next == 1 else "votes"],
					UiKit.MUTED, UiKit.SECONDARY)
			more.name = "CountMore"
			box.add_child(more)
	if kind == "votes":
		if GameState.my_club != "":
			_ours_line(box)
		if done():
			_most_votes(box, rows)
	if kind == "votes" and not mine_on and GameState.my_club != "":
		for r in rows:
			if str(r["club"]) == GameState.my_club:
				box.add_child(_gap(8))
				box.add_child(_words("Your leading vote-getter", UiKit.MUTED, UiKit.SECONDARY))
				var row := _row(r, false)
				row.name = "CountRowMine"
				box.add_child(row)
				break


## One player on the board, on one line: rank, name, total, and what the
## round being read gave him. On the Brownlow's board his club, and
## "ineligible" for a player suspended this season, follow the name, which is
## cut short ("...") when the three will not fit; your club's own count leaves
## the club off and marks none out as yours (every name is yours).
func _row(r: Dictionary, band: bool) -> Control:
	var club := str(r["club"])
	var id := str(r["id"])
	var mine := kind == "votes" and club == GameState.my_club
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flat := StatsSide.row_style(club, band, mine)
	flat.content_margin_left = StatsSide.RULE_INSET
	flat.content_margin_right = UiKit.Space.TIGHT
	p.add_theme_stylebox_override("panel", flat)
	p.custom_minimum_size.y = _row_h()
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(h)
	var rank := UiKit.line(("=%d" if bool(r.get("shared", false)) else "%d") % int(r["rank"]),
			UiKit.BODY, UiKit.TEXT, true)
	rank.name = "Rank"
	rank.custom_minimum_size.x = RANK_W
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rank.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(rank)
	var who := UiKit.ellipsis(GameState.award_name({"id": id}), UiKit.NAME, UiKit.TEXT,
			mine or int(r["rank"]) == 1)
	who.name = "Name"
	who.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	# On a narrow phone the club and "ineligible" sit on a line under the name.
	var two := kind == "votes" and _narrow()
	var after: Control = h
	if two:
		var both := UiKit.vbox(0)
		both.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.alignment = BoxContainer.ALIGNMENT_CENTER
		both.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(who)
		var under := UiKit.hbox(UiKit.Space.CLOSE)
		under.mouse_filter = Control.MOUSE_FILTER_IGNORE
		both.add_child(under)
		h.add_child(both)
		after = under
	else:
		h.add_child(who)
	if kind == "votes":
		var c := UiKit.line(GameDB.club_short(club), UiKit.SECONDARY, StatsSide.code_ink(club), mine)
		c.name = "Club"
		c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		after.add_child(c)
		if _ineligible(id):
			var flag := UiKit.line("ineligible", UiKit.SECONDARY, UiKit.MUTED)
			flag.name = "Ineligible"
			flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			after.add_child(flag)
	var total := UiKit.line(str(int(r["total"])), StatsAwards.FIGURE_SIZE, UiKit.TEXT, true)
	total.name = "Total"
	total.custom_minimum_size.x = TOTAL_W
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(total)
	var gain := UiKit.line("+%d" % int(r["last"]) if int(r["last"]) > 0 and not skipped else "",
			UiKit.SECONDARY, UiKit.MUTED)
	gain.name = "Gain"
	gain.custom_minimum_size.x = GAIN_W
	gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gain.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(gain)
	var was := int(_shown.get(id, int(r["total"])))
	if was != int(r["total"]):
		UiKit.count_up(total, int(r["total"]), func(n: int) -> String: return str(n),
				UiKit.Motion.DUR_COUNT, was)
	return p


## "Ours: Smith 2, Jones 1": your players who polled in the round being
## read, so far; nothing when none did.
func _ours_line(box: Control) -> void:
	var at := current()
	if at < 0 or skipped:
		return
	var upto := matches if at == rounds else (steps[at]["matches"] as Array).size()
	var ours := _ours_between(steps, at, 0, at, upto, GameState.my_club) if at == rounds \
			else _ours_between(steps, at, 0, at + 1, 0, GameState.my_club)
	if ours.is_empty():
		return
	var parts := []
	for o in ours:
		parts.append("%s %d" % [_name(str(o[0])), int(o[1])])
	var l := _words("Ours: " + ", ".join(parts), StatsSide.mine_ink(), UiKit.SECONDARY, true)
	l.name = "CountOurs"
	box.add_child(_gap(4))
	box.add_child(l)


## Under the final count: an ineligible man with more votes than the medallist
## is named, so the medal going past him reads as the rule, not a mistake. Level
## with the medallist, the medal does not go past him: nothing is said.
func _most_votes(box: Control, rows: Array) -> void:
	var best_in := -1
	for r in rows:
		if not _ineligible(str(r["id"])):
			best_in = int(r["total"])
			break
	for r in rows:
		if int(r["rank"]) != 1:
			break
		if _ineligible(str(r["id"])) and int(r["total"]) > best_in:
			var l := _words("Most votes: %s, %d (ineligible)." % [_name(str(r["id"])), int(r["total"])],
					UiKit.TEXT, UiKit.SECONDARY)
			l.name = "CountMostVotes"
			box.add_child(_gap(4))
			box.add_child(l)


## Is he ineligible for the Brownlow (suspended this season)? As stored with
## the season's awards when he is in them, so a later change to his flag never
## rewrites the night.
func _ineligible(id: String) -> bool:
	if eligible.has(id):
		return not bool(eligible[id])
	if not _out_cache.has(id):
		_out_cache[id] = _ineligible_in_lists(id)
	return bool(_out_cache[id])


## His flag in the season's lists, else in the database.
func _ineligible_in_lists(id: String) -> bool:
	var season: Season = GameState.season
	if season != null:
		for code in season.lists:
			for p in season.lists[code]:
				if str(p["id"]) == id:
					return bool(p.get("brownlow_ineligible", false))
	var q = GameDB.player_by_id(id)
	return q is Dictionary and bool((q as Dictionary).get("brownlow_ineligible", false))


## A board row's height, grown with the coach's text size.
func _row_h() -> float:
	var h := ROW_H_NARROW if kind == "votes" and _narrow() else ROW_H
	return ceilf(float(h) * UiKit.text_scale)


## True on a phone narrower than NARROW_W: the Brownlow board's rows take two lines.
func _narrow() -> bool:
	var vp := get_viewport() if is_inside_tree() else null
	return vp != null and vp.get_visible_rect().size.x < NARROW_W


## "Round 7 · Gather Round" -> "Round 7".
static func _short(label: String) -> String:
	return label.get_slice(" · ", 0)


## An empty control h px tall that ignores the mouse.
static func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## A word-wrapped label.
static func _words(text: String, colour: Color, font_size := UiKit.BODY, bold := false) -> Label:
	var label := UiKit.lbl(text, font_size, colour, bold)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return label
