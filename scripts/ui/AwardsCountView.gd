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
## 2026-12-06: "A: top 10, one line"). A wide screen's rows take what height
## its board has, up to ROW_H_WIDE.
const ROW_H := 32
const ROW_H_WIDE := 48
## On a phone narrower than this (px), the club and "ineligible" go under the
## name, so no name is cut to a few letters (director, 2026-12-06, "B: two
## lines"; phones 360 wide and up keep one line).
const NARROW_W := 360.0
## A board row's height on a narrow phone: the name over the club.
const ROW_H_NARROW := 46
## The widths of the rank, the total and the latest gain (px, at the standard text size).
const RANK_W := 26.0
const TOTAL_W := 28.0
const GAIN_W := 22.0
## A man's guernsey on his row: a phone's, and one with his number on it (a wide screen's,
## and a phone's rows with the height for it).
const CREST := [26.0, 34.0]
## The bar along a row's foot, as long as his votes are of the leader's.
const BAR_H := 4.0
## The least a wide row's bar is long on its line, after the votes. With less room it runs along the
## row's foot, as it does on a phone.
const BAR_LEAST := 130.0
## What a wide screen's board has over and under its rows: its heading and two lines.
const UNDER_BOARD := 92.0
## What a phone's page has round its board's rows, at the standard text size: on your club's
## count, on a Brownlow round read at a glance, and what a game read out adds to that.
const PHONE_REST := [190.0, 250.0, 84.0]
## The most a phone's row takes where its page has the height to spare.
const ROW_H_ROOMY := 44
## A count this wide has two columns: the round at the left, the board at the right.
const SPLIT_W := 700.0
## The left column's share of the width.
const ROUND_SHARE := 0.4
## The honour's art beside the round: a phone's, and a wide screen's.
const ART_H := [64.0, 190.0]
## The honour's art as the count opens: the most it takes.
const ART_OPEN := 440.0
## What a wide screen's left column holds beside the art while no game is read out, and the
## least art worth standing over the round there.
const ASIDE_REST := 290.0
const ART_OVER := 200.0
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
## The height the count has before it scrolls, and its width (0: not known), set by whoever
## opens it.
var room := 0.0
var across := 0.0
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
## id -> his bar's length on the board last drawn, so it grows from there.
var _bar_at := {}
## id -> his guernsey number, looked up once a night.
var _nums := {}
## How wide the widest name with its club ("names") and the most votes ("votes") of the whole count stand,
## and the text size they were measured at ("at"): a wide board's votes keep one line all night.
var _widest := {}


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


## Lays the count out for `area`, the width and height it has before it scrolls. True when
## that is a change.
func fit(area: Vector2) -> bool:
	var was := Vector2(across, room)
	across = area.x
	room = area.y
	return not was.is_equal_approx(area)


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
		_stop_slot.add_child(_stop_plate(stop_lines[_line]))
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

## Rebuilds the page: the honour as the count opens; then the round being read with how far
## the count is, its latest game, and the board with the read's stop line at its head. A
## wide screen puts the round at the left and the board at the right.
func render() -> void:
	UiKit.clear(_page)
	_stop_slot = null
	if rounds == 0 and matches == 0:
		_opening_card()
		_was_at = {}
		_bar_at = {}
		return
	var at_left := _page
	var at_right := _page
	if _split():
		var columns := UiKit.hbox(UiKit.Space.BROAD)
		columns.name = "CountColumns"
		_page.add_child(columns)
		at_left = UiKit.vbox(UiKit.Space.PAD)
		at_right = UiKit.vbox(UiKit.GAP)
		for c in [[at_left, ROUND_SHARE], [at_right, 1.0 - ROUND_SHARE]]:
			(c[0] as Control).size_flags_horizontal = Control.SIZE_EXPAND_FILL
			(c[0] as Control).size_flags_stretch_ratio = float(c[1])
			columns.add_child(c[0])
	_round_heading(at_left)
	# The last round read stays up under the final count; Skip to the result
	# shows the final board alone, the round's own "Final count" its heading. A round
	# read at a glance shows its board alone: its games are not read out.
	if _game_up():
		_latest_game(at_left)
	_board_section(at_right, at_left, "" if skipped else ("Final count" if done() else "Leaderboard"))
	var now := {}
	for r in AwardsCount.board(steps, rounds, matches, order):
		now[str(r["id"])] = int(r["total"])
	_shown = now


## The count opens on the honour itself, large, over its title and what is to come (beside
## them on a wide screen).
func _opening_card() -> void:
	_page.add_child(card(art, title, subtitle, opening, Vector2(_across(), room), _split()))


## An honour with nothing read yet: its picture as large as `area` lets it be, its name, what
## it is for and the `lines` of what is to come, under it or (`split`) beside it.
static func card(id: String, head: String, sub: String, lines: Array, area: Vector2, split: bool) -> Control:
	var words := UiKit.vbox(UiKit.Space.CLOSE)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var t := UiKit.heading(head, UiKit.HEADING_MAX)
	t.name = "CountTitle"
	var said := [_words(sub, UiKit.TEXT, UiKit.NAME, true)]
	for line in lines:
		var l := _words(str(line), UiKit.TEXT, UiKit.NAME)
		l.name = "CountOpening"
		said.append(l)
	said.push_front(t)
	for l in said:
		StatsSide.balance(l, (area.x - UiKit.Space.APART) / 2.0 if split else area.x, UiKit.HEADING_MAX if l == t else UiKit.NAME,
				Control.SIZE_SHRINK_BEGIN if split else Control.SIZE_SHRINK_CENTER)
		words.add_child(l)
	if not split:
		for l in words.get_children():
			(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# What the words leave is the picture's.
	var side := minf(minf(ART_OPEN, area.y), area.x * 0.45)
	if not split:
		side = minf(minf(ART_OPEN, area.x * 0.9), area.y - (96.0 + 50.0 * lines.size()) * UiKit.text_scale - UiKit.Space.PAD)
	var holder := CenterContainer.new()
	holder.name = "CountArt"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(HonoursArt.view(id, maxf(side, 96.0), GameState.my_club, 0, "") if HonoursArt.has_art(id) \
			else HonoursArt.frame(maxf(side, 96.0)))
	var out: BoxContainer = UiKit.hbox(UiKit.Space.APART) if split else UiKit.vbox(UiKit.Space.PAD)
	out.custom_minimum_size.y = area.y
	out.alignment = BoxContainer.ALIGNMENT_CENTER
	if split:
		holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	out.add_child(holder)
	out.add_child(words)
	return out


## The honour, its title and the round being read, "Round 7" big; a block for each round,
## those read filled in; and "of 24 · game 4 of 9" under them. A final goes by its name.
func _round_heading(v: Container) -> void:
	var split := _split()
	var big := "Final count"
	var small := "All %d %s read" % [steps.size(), "rounds" if kind == "votes" else "games"]
	var part := 0.0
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
				part = float(matches) / n
			else:
				parts.append("all %d games" % n)
		else:
			var m: Dictionary = (st["matches"] as Array)[0]
			parts.append("v %s" % GameDB.club_name(str(m["away"])))
		small = " · ".join(parts)
	# With no game read out a wide screen's column has the height to stand the honour over
	# its round, large.
	var over := room - ASIDE_REST * UiKit.text_scale if split and not _game_up() else 0.0
	var stood := over >= ART_OVER
	var row: BoxContainer = UiKit.vbox(UiKit.Space.CLOSE) if stood else UiKit.hbox(UiKit.Space.PAD)
	v.add_child(row)
	var side: float = ART_H[1 if split else 0]
	if stood:
		side = minf(over, ART_OPEN)
	elif split and room > 0.0:
		side = clampf(room * 0.3, 96.0, side)
	var pic := HonoursArt.view(art, side, GameState.my_club, 0, title)
	pic.name = "CountArt"
	pic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.add_child(pic)
	var words := UiKit.vbox(0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(words)
	var head := UiKit.heading(title, UiKit.SECTION_HEAD if split else UiKit.HEADING)
	head.name = "CountTitle"
	words.add_child(head)
	var h := UiKit.figure(big, UiKit.HERO if split and big.length() < 12 else UiKit.RATING)
	h.name = "CountRound"
	h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(h)
	var s := _words(small, UiKit.TEXT, UiKit.NAME if split else UiKit.BODY)
	s.name = "CountRoundLine"
	if kind == "bf" or split:
		words.add_child(s)
	if stood:
		for l in [head, h, s]:
			(l as Label).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var track := Track.new(steps.size(), rounds, part, steps.size() - glance_rounds() if kind == "votes" else 0)
	v.add_child(track)
	if s.get_parent() == null:
		v.add_child(s)


## The game just read: its clubs, then its votes, the most first.
func _latest_game(v: Container) -> void:
	var at := current()
	if at < 0:
		return
	var ms: Array = steps[at]["matches"]
	var idx := (matches if at == rounds else ms.size()) - 1
	if idx < 0 or idx >= ms.size():
		return
	var game := _game(ms[idx], kind == "votes")
	game.name = "CountLatest"
	v.add_child(game)
	UiKit.reveal(game)


## One game: "Carlton v Essendon" with their guernseys, then its votes a line each, the most
## first ("3  Name  Club"), on the Brownlow your club's names in bold and each club's
## short name in that club's ink (your club's own count: every name is yours).
func _game(m: Dictionary, teams: bool) -> Control:
	var split := _split()
	var v := UiKit.vbox(UiKit.Space.TIGHT if split else UiKit.Space.SLIM)
	if teams:
		var line := HFlowContainer.new()
		line.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for side in ["home", "away"]:
			var code := str(m[side])
			if side == "away":
				line.add_child(UiKit.line("v", UiKit.BODY, UiKit.TEXT))
			var club := UiKit.hbox(UiKit.Space.TIGHT)
			club.add_child(StatsSide.guernsey(code, 0, 26.0 if split else 20.0))
			club.add_child(UiKit.line(GameDB.club_short(code), UiKit.NAME if split else UiKit.BODY, StatsSide.code_ink(code), true))
			line.add_child(club)
		v.add_child(line)
	var votes := UiKit.vbox(UiKit.Space.TIGHT if split else 0)
	votes.name = "Votes"
	votes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(votes)
	var list: Array = m.get("votes", [])
	# Your club's count: its five votes run on, a line or two, so the top
	# ten fits a phone (director, 2026-12-06, "Option 1: compact").
	if kind == "bf" and not list.is_empty() and not split:
		var run := HFlowContainer.new()
		run.add_theme_constant_override("h_separation", UiKit.Space.PAD)
		run.add_theme_constant_override("v_separation", 0)
		run.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for vote in list:
			run.add_child(_vote(vote, UiKit.BODY))
		votes.add_child(run)
		return v
	if list.is_empty():
		votes.add_child(UiKit.line("No votes", UiKit.BODY, UiKit.TEXT))
	for vote in list:
		votes.add_child(_vote(vote, UiKit.NAME if split else UiKit.BODY))
	return v


## One man's votes in a game: how many, his name and (on the Brownlow) his club. A line that
## wraps: a long name with a long club puts the club under it, not past the page's edge.
func _vote(vote: Array, fs: int) -> Control:
	var club := str(vote[2])
	var mine := kind == "votes" and club == GameState.my_club
	var one: Container = HFlowContainer.new() if kind == "votes" else UiKit.hbox(UiKit.Space.TIGHT)
	if one is HFlowContainer:
		one.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
		one.add_theme_constant_override("v_separation", 0)
	one.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pts := UiKit.line(str(int(vote[1])), fs, UiKit.TEXT, true)
	pts.custom_minimum_size.x = float(UiKit.px(fs)) * 0.75
	pts.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	one.add_child(pts)
	one.add_child(UiKit.line(GameState.award_name({"id": str(vote[0])}), fs, UiKit.TEXT, mine))
	if kind == "votes":
		one.add_child(UiKit.line(GameDB.club_short(club), UiKit.SECONDARY, StatsSide.code_ink(club), true))
	return one


## The board's head: its heading (none where "": the page has said it), and over it, while the
## count is being read, the stop line's one slot. The slot holds its place between reads, so the
## board under it never jumps.
func _board_head(box: Container, heading: String) -> void:
	var stack := MarginContainer.new()
	stack.name = "CountHead"
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(stack)
	var row := UiKit.hbox(UiKit.Space.CLOSE)
	row.size_flags_vertical = Control.SIZE_SHRINK_END
	stack.add_child(row)
	var h: Control = UiKit.spacer(0) if heading == "" else UiKit.heading(heading, UiKit.HEADING)
	if heading != "":
		h.name = "CountBoardHeading"
	if _split():
		h.size_flags_horizontal = Control.SIZE_FILL
		h.custom_minimum_size.x = float(_places(_lane(1.0 - ROUND_SHARE))["end"]) - UiKit.Space.CLOSE \
				- ceilf(StatsSide.wide("Votes", UiKit.SECONDARY))
	else:
		h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(h)
	# What the figures are, at the end of their columns.
	var unit := UiKit.line("Votes", UiKit.SECONDARY, UiKit.TEXT, true)
	unit.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(unit)
	row.add_child(UiKit.spacer(0))
	(row.get_child(2) as Control).custom_minimum_size.x = ceilf(GAIN_W * UiKit.text_scale)
	if skipped or (done() and stop_lines.is_empty()):
		return
	_stop_slot = UiKit.vbox(0)
	_stop_slot.name = "CountStops"
	_stop_slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Room for two lines, so a stop that wraps never moves the board. Your
	# club's count keeps one: its stops are short, and its top ten fits a
	# phone only so (director, 2026-12-06, "Option 1: compact").
	_stop_slot.custom_minimum_size.y = ceilf(float(UiKit.HEADING) * UiKit.text_scale * 1.3 * (1.0 if kind == "bf" or _split() else 2.0)) \
			+ UiKit.Space.CLOSE * 2
	stack.add_child(_stop_slot)
	if _line < stop_lines.size():
		_stop_slot.add_child(_stop_plate(stop_lines[_line]))


## One stop line on a plate of the club's colour, over the board's heading: the club's
## guernsey and what happened.
func _stop_plate(line: Dictionary) -> Control:
	var club := str(line.get("club", ""))
	var known := GameDB.clubs.has(club)
	var ink := UiKit.club_ink(club) if known else UiKit.HEAD
	var plate := PanelContainer.new()
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var face := StyleBoxFlat.new()
	face.bg_color = UiKit.PANEL.lerp(ink, StatsSide.MINE)
	face.border_color = ink
	face.border_width_left = StatsSide.EDGE
	face.set_content_margin_all(UiKit.Space.TIGHT)
	face.content_margin_left = StatsSide.EDGE + UiKit.Space.CLOSE
	plate.add_theme_stylebox_override("panel", face)
	var h := UiKit.hbox(UiKit.GAP)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(h)
	if known and UiKit.text_scale < 1.2:
		h.add_child(StatsSide.guernsey(club, 0, 28.0))
	var l := _words(str(line.get("text", "")), UiKit.TEXT, UiKit.HEADING, true)
	l.name = "CountStop_" + str(line.get("kind", ""))
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	StatsSide.company(l, (_lane(1.0 - ROUND_SHARE) if _split() else _across()) - face.content_margin_left - UiKit.Space.TIGHT
			- (28.0 + UiKit.GAP if known and UiKit.text_scale < 1.2 else 0.0), UiKit.HEADING)
	h.add_child(l)
	UiKit.reveal(plate)
	return plate


## The board from the votes read so far, level totals sharing a rank. A tie is
## never split at the cut; your club's best is shown under it when he is not
## on it. A wide screen has your players' lines in `aside`, the round's column.
func _board_section(v: Container, aside: Container, heading: String) -> void:
	var rows := AwardsCount.board(steps, rounds, matches, order)
	var box := UiKit.vbox(0)
	box.name = "CountBoard"
	_board_head(box, heading)
	box.add_child(_gap(UiKit.Space.TIGHT))
	v.add_child(box)
	if rows.is_empty():
		box.add_child(_words("No votes yet.", UiKit.TEXT, UiKit.BODY))
		return
	var shown := mini(BOARD_ROWS, rows.size())
	while shown < rows.size() and int(rows[shown]["total"]) == int(rows[shown - 1]["total"]) \
			and int(rows[shown - 1]["total"]) != int(rows[0]["total"]):
		shown -= 1
	var most := maxi(1, int(rows[0]["total"]))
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
		var row := _row(rows[i], i % 2 == 1, most, _lane(1.0 - ROUND_SHARE))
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
					UiKit.TEXT, UiKit.SECONDARY)
			more.name = "CountMore"
			box.add_child(_gap(UiKit.Space.CLOSE))
			box.add_child(more)
	if kind != "votes":
		return
	if done():
		_most_votes(box, rows)
	if GameState.my_club == "":
		return
	var under: Container = aside if _split() else box
	_ours_line(under)
	if mine_on:
		return
	for r in rows:
		if str(r["club"]) == GameState.my_club:
			under.add_child(_gap(UiKit.GAP))
			under.add_child(_words("Our leading vote-getter", UiKit.TEXT, UiKit.BODY if _split() else UiKit.SECONDARY, true))
			var row := _row(r, false, most, _lane(ROUND_SHARE if _split() else 1.0))
			row.name = "CountRowMine"
			under.add_child(row)
			break


## One player on the board, on one line: his rank, his guernsey, his name, his total and
## what the round being read gave him, over a bar as long as his votes are of the leader's
## (`most`). On the Brownlow's board his club, and "ineligible" for a player suspended this
## season, follow the name; a name too long for its room gives its first name's letter alone.
## Your club's own count leaves the club off and marks none out as yours (every name is yours).
## A wide screen's row, `w` px long, has the votes close after the name, in one line down the
## board, and the bar after them.
func _row(r: Dictionary, band: bool, most: int, w: float) -> Control:
	var club := str(r["club"])
	var id := str(r["id"])
	var split := _split()
	var at := _places(w) if split else {}
	var beside := split and float(at["bar"]) >= BAR_LEAST
	var mine := kind == "votes" and club == GameState.my_club
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var flat := StatsSide.row_style(club, band, mine)
	flat.content_margin_left = StatsSide.EDGE + (UiKit.Space.ROOM if split else UiKit.Space.TIGHT)
	flat.content_margin_right = UiKit.Space.TIGHT
	p.add_theme_stylebox_override("panel", flat)
	p.custom_minimum_size.y = _row_h()
	var share := float(int(r["total"])) / most
	var bar := Bar.new(UiKit.club_ink(club), share, ceilf(BAR_H * (2.5 if beside else (1.5 if split else 1.0))))
	if not beside:
		p.add_child(bar)
	var from := float(_bar_at.get(id, share))
	if not is_equal_approx(from, share):
		UiKit.drift(bar, func(at: float) -> void: bar.share = lerpf(from, share, at), UiKit.Motion.DUR_COUNT)
	_bar_at[id] = share
	var inner := MarginContainer.new()
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_theme_constant_override("margin_bottom", 0 if beside else int(BAR_H) + (UiKit.Space.SLIM if split else 0))
	p.add_child(inner)
	var h := UiKit.hbox(UiKit.Space.PAD if split else UiKit.Space.SNUG)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner.add_child(h)
	var rank := UiKit.line(("=%d" if bool(r.get("shared", false)) else "%d") % int(r["rank"]),
			UiKit.BODY, UiKit.TEXT, true)
	rank.name = "Rank"
	rank.custom_minimum_size.x = ceilf(RANK_W * UiKit.text_scale)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rank.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(rank)
	# On your club's count every guernsey is yours: it is there for his number, where a row has
	# the height to read it.
	var numbered: bool = split or (kind == "bf" and _row_h() - BAR_H - UiKit.Space.TIGHT >= CREST[1])
	if kind == "votes" or numbered:
		h.add_child(StatsSide.guernsey(club, _num(id) if numbered else 0, _crest(numbered)))
	var full := GameState.award_name({"id": id})
	var says := PackedStringArray([full])
	var last := full.get_slice(" ", full.get_slice_count(" ") - 1)
	if full.contains(" "):
		says.append("%s. %s" % [full.left(1), full.substr(full.find(" ") + 1)])
		says.append(last)
	var who := UiKit.fit_line(says, UiKit.NAME, UiKit.TEXT, mine or int(r["rank"]) == 1)
	who.name = "Name"
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	elif split:
		var his := UiKit.hbox(UiKit.GAP)
		his.mouse_filter = Control.MOUSE_FILTER_IGNORE
		his.custom_minimum_size.x = float(at["names"])
		who.size_flags_horizontal = Control.SIZE_FILL
		who.custom_minimum_size.x = minf(ceilf(StatsSide.wide(full, UiKit.NAME)) + 1.0, float(at["names"]) - _after_name(id, club))
		his.add_child(who)
		h.add_child(his)
		after = his
	else:
		h.add_child(who)
	if kind == "votes":
		# A phone's one line has room for the club's letters; its guernsey says it at the
		# largest text.
		if two or split or UiKit.text_scale < 1.2:
			var c := UiKit.line(GameDB.club_short(club) if two or split else club, UiKit.SECONDARY, StatsSide.code_ink(club), true)
			c.name = "Club"
			c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			after.add_child(c)
		if _ineligible(id):
			var flag := UiKit.line("ineligible", UiKit.SECONDARY, UiKit.TEXT)
			flag.name = "Ineligible"
			flag.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			after.add_child(flag)
	var total := UiKit.figure(str(int(r["total"])), UiKit.NUMBER if split else UiKit.HEADING)
	total.name = "Total"
	total.custom_minimum_size.x = float(at["votes"]) if split else ceilf(TOTAL_W * UiKit.text_scale)
	total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	total.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(total)
	var gain := UiKit.line("+%d" % int(r["last"]) if int(r["last"]) > 0 and not skipped else "",
			UiKit.BODY if split or _row_h() >= ROW_H_ROOMY else UiKit.SECONDARY, UiKit.TEXT, true)
	gain.name = "Latest"
	gain.custom_minimum_size.x = ceilf(GAIN_W * UiKit.text_scale)
	gain.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	gain.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(gain)
	if beside:
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
	var was := int(_shown.get(id, int(r["total"])))
	if was != int(r["total"]):
		UiKit.count_up(total, int(r["total"]), func(n: int) -> String: return str(n),
				UiKit.Motion.DUR_COUNT, was)
	return p


## Where a wide row `w` px long has its parts: "names", how wide his name and club may stand (the widest
## of everyone who polls in this count, or what the row has); "votes", how wide his votes; "end", where they
## end from the row's left edge; and "bar", what that leaves for his bar.
func _places(w: float) -> Dictionary:
	if float(_widest.get("at", 0.0)) != UiKit.text_scale:
		var names := 0.0
		var votes := ceilf(TOTAL_W * UiKit.text_scale)
		var all := AwardsCount.totals(steps, steps.size(), 0)
		for id in all:
			names = maxf(names, StatsSide.wide(GameState.award_name({"id": id}), UiKit.NAME) + _after_name(id, str(all[id]["club"])))
			votes = maxf(votes, ceilf(StatsSide.figure_wide(str(int(all[id]["total"])), UiKit.NUMBER)))
		_widest = {"at": UiKit.text_scale, "names": ceilf(names) + 1.0, "votes": votes}
	var from := StatsSide.EDGE + UiKit.Space.ROOM + ceilf(RANK_W * UiKit.text_scale) + _crest(true) + UiKit.Space.PAD * 2.0
	var figures := UiKit.Space.PAD + float(_widest["votes"])
	var gain := UiKit.Space.PAD + ceilf(GAIN_W * UiKit.text_scale)
	var names_w := minf(float(_widest["names"]), w - from - figures - gain - UiKit.Space.TIGHT)
	var end := from + names_w + figures
	return {"names": names_w, "votes": _widest["votes"], "end": end, "bar": w - end - gain - UiKit.Space.PAD - UiKit.Space.TIGHT}


## How much of a wide row what follows his name takes: his club, and "ineligible".
func _after_name(id: String, club: String) -> float:
	if kind != "votes":
		return 0.0
	var w := UiKit.GAP + ceilf(StatsSide.wide(GameDB.club_short(club), UiKit.SECONDARY))
	return w + UiKit.GAP + ceilf(StatsSide.wide("ineligible", UiKit.SECONDARY)) if _ineligible(id) else w


## How large a man's guernsey stands on his row, with his number on it or without.
func _crest(numbered: bool) -> float:
	return minf(CREST[1 if numbered else 0], _row_h() - BAR_H - UiKit.Space.CLOSE)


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
		# A line never ends inside a name, or between it and its votes.
		parts.append(("%s %d" % [_name(str(o[0])), int(o[1])]).replace(" ", "\u00a0"))
	var l := _words("Ours: " + ", ".join(parts), StatsSide.mine_ink(), UiKit.BODY if _split() else UiKit.SECONDARY, true)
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


## A board row's height, grown with the coach's text size: a share of the height the board
## has, up to ROW_H_WIDE on a wide screen and ROW_H_ROOMY on a phone. It is the same from round
## to round, so the board never jumps, until the run home's games need the room.
func _row_h() -> float:
	var h := ROW_H_NARROW if kind == "votes" and _narrow() else ROW_H
	var tall := ceilf(float(h) * UiKit.text_scale)
	if room <= 0.0:
		return tall
	if _split():
		return clampf(floorf((room - UNDER_BOARD * UiKit.text_scale) / BOARD_ROWS), tall, ROW_H_WIDE * UiKit.text_scale)
	var rest: float = PHONE_REST[0]
	var men := BOARD_ROWS
	if kind == "votes":
		# Your best man takes a row of his own under the Brownlow's board.
		men += 1
		rest = PHONE_REST[1] + (PHONE_REST[2] if _game_up() else 0.0)
	return clampf(floorf((room - rest * UiKit.text_scale) / men), tall, maxf(tall, ROW_H_ROOMY * UiKit.text_scale))


## Whether the page shows the game just read: never at a glance, nor after Skip to the result.
func _game_up() -> bool:
	return not skipped and current() >= glance_rounds()


## The count's width.
func _across() -> float:
	if across > 0.0:
		return across
	return size.x if size.x > 0.0 else UiKit.view_width(self) - 2.0 * UiKit.Space.BROAD


## How wide one of a wide screen's two columns is, `share` of the count.
func _lane(share: float) -> float:
	return floorf((_across() - UiKit.Space.BROAD) * share)


## Whether the count has two columns: the round at the left, the board at the right.
func _split() -> bool:
	return _across() >= SPLIT_W


## A player's guernsey number, 0 when he has none.
func _num(id: String) -> int:
	if not _nums.has(id):
		_nums[id] = int(StatsAwards._find(id).get("num", 0))
	return int(_nums[id])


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


## How far the count is: a block for each round or game, those read filled in, the one being
## read as far as its games go. The run home, read a game at a time, stands apart at the end.
class Track extends Control:
	## A block's height, and the gap before the run home.
	const HIGH := 8.0
	const APART := 8.0
	## How many blocks, how many are full, how much of the next is, and how many the run home has.
	var _of := 1
	var _read := 0
	var _part := 0.0
	var _slow := 0

	## A track of `of` blocks: `read` full, `part` of the next, the last `slow` set apart.
	func _init(of: int, read: int, part: float, slow: int) -> void:
		name = "CountTrack"
		_of = maxi(1, of)
		_read = read
		_part = part
		_slow = slow if slow < of else 0
		custom_minimum_size.y = HIGH
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## The blocks, end to end across the width.
	func _draw() -> void:
		var gap := 2.0 if _of > 12 else 4.0
		var apart := APART if _slow > 0 else 0.0
		var w := (size.x - gap * (_of - 1) - apart) / _of
		for i in range(_of):
			var x := i * (w + gap) + (apart if i >= _of - _slow else 0.0)
			draw_rect(Rect2(x, 0.0, w, HIGH), UiKit.SURFACE)
			var full := 1.0 if i < _read else (_part if i == _read else 0.0)
			if full > 0.0:
				draw_rect(Rect2(x, 0.0, w * full, HIGH), UiKit.HEAD)


## A man's votes along the foot of his row, or on its line after them, as long as they are of the leader's.
class Bar extends Control:
	## How long it is, 0 to 1.
	var share := 0.0:
		set(v):
			share = v
			queue_redraw()
	## Its colour and height.
	var _ink := Color.WHITE
	var _high := 4.0

	## A bar in `ink`, `of` the leader's, `high` px high.
	func _init(ink: Color, of: float, high: float) -> void:
		name = "Bar"
		_ink = ink
		_high = high
		custom_minimum_size.y = high
		share = of
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Along the row's foot.
	func _draw() -> void:
		draw_rect(Rect2(0.0, size.y - _high, size.x, _high), Color(UiKit.INK, 0.5))
		draw_rect(Rect2(0.0, size.y - _high, size.x * clampf(share, 0.0, 1.0), _high), _ink)
