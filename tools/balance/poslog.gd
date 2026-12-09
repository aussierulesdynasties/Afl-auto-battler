extends RefCounted
## The position log of the behaviour harness (tools/balance.sh behaviour,
## footballing-brain N2): where the 36 men and the ball are, ten times a second,
## and what happened. A file `*.poslog.jsonl`, one JSON object a line, in time order:
##
##   header  {"poslog":1, "hz":10, "kind", "label", "seed", "source", "ground",
##            "field":[length, width], "goal_x", "attack":[1,-1], "players":[36 x {"id","side"}]}
##           field is the ground's real size in metres (data/grounds.json), never a
##           3D model's field (a named ground's field must match it, and a named
##           ground must be in that file); goal_x the goal line's distance from the centre;
##           attack the way each side kicks along x; a log with no known ground has
##           ground "" and plays on the fallback oval.
##   frame   {"t", "q", "p":[72 numbers: x, y of player 0..35], "b":[x, y, z],
##            "bs": held|flight|loose|dead, "h": the holder's number or -1,
##            "poss": the side with the ball, or -1}, every 0.1 s
##   event   {"t", "e": one of EVENTS, "i": the man's number}, written after the
##           frame of its moment. A gather, kick, handball, mark or free names its man;
##           an event with no man counts for neither side. "bounce" is a centre
##           bounce, "throwup" a ball-up or throw-in around the ground; "setup" says
##           the men were placed (after a goal, at a break), so the step across it is
##           no run.
##
## read, parse and write refuse a bad log with the fault named: check() returns ""
## for a good log, else the first fault. Metres and seconds throughout.

const VERSION := 1
const HZ := 10
const STEP_MS := 100
const PLAYERS := 36
const A_SIDE := 18
const HEADER := ["poslog", "hz", "kind", "label", "seed", "source", "ground", "field", "goal_x", "attack",
		"players"]
const BALL_STATES := ["held", "flight", "loose", "dead"]
const EVENTS := ["gather", "kick", "handball", "mark", "free", "hitout", "bounce", "throwup", "clearance",
		"tackle", "spoil", "intercept", "turnover", "goal", "behind", "inside50", "rebound50", "interchange",
		"setup", "end"]
## The events that must name their man: the probe times a possession from the
## first three to the same man's kick or handball.
const NAMED := ["gather", "mark", "free", "kick", "handball"]
## Where a named ground's real size is read (real_size).
const SHAPE_PATH := "res://tools/balance/shape_probe.gd"


## The log in the file at `path`: {header, rows, error}; error is "" for a good log.
static func read(path: String) -> Dictionary:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {"header": {}, "rows": [], "error": "cannot open %s" % path}
	var text := f.get_as_text()
	f.close()
	return parse(text)


## The log in `text`: {header, rows, error}. A line that is not a JSON object is
## named by its line; a log that parses is then checked.
static func parse(text: String) -> Dictionary:
	var out := {"header": {}, "rows": [], "error": ""}
	var rows := []
	var n := 0
	var seen := 0
	for raw in text.split("\n"):
		n += 1
		var line := raw.strip_edges()
		if line == "":
			continue
		var json := JSON.new()
		if json.parse(line) != OK or not (json.data is Dictionary):
			out["error"] = "line %d: not a JSON object" % n
			return out
		seen += 1
		if seen == 1:
			out["header"] = json.data
		else:
			rows.append(json.data)
	out["rows"] = rows
	if seen == 0:
		out["error"] = "the log is empty"
		return out
	out["error"] = check(out)
	return out


## Write `log` ({header, rows}) to `path`. Returns "" when written, else the
## fault: a bad log is never written.
static func write(path: String, log: Dictionary) -> String:
	var fault := check(log)
	if fault != "":
		return fault
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "cannot write %s" % path
	f.store_string(JSON.stringify(log["header"]) + "\n")
	for row in log["rows"]:
		f.store_string(JSON.stringify(row) + "\n")
	f.close()
	return ""


## "" for a good log, else its first fault, named.
static func check(log: Dictionary) -> String:
	if not (log.get("header") is Dictionary) or not (log.get("rows") is Array):
		return "a log is {header, rows}"
	var head: Dictionary = log["header"]
	var fault := _check_header(head)
	if fault != "":
		return fault
	var sides := sides_of(head)
	var last_frame := -1      # the last frame's time, ms; -1 before the first
	var last_row := -1
	var n := 1
	for row in log["rows"]:
		n += 1
		if not (row is Dictionary) or not _is_num(row.get("t")):
			return "line %d: a row is a frame or an event with a time t" % n
		var ms := roundi(float(row["t"]) * 1000.0)
		if ms < last_row:
			return "line %d: out of order: t=%s comes after t=%s" % [n, _num(ms / 1000.0), _num(last_row / 1000.0)]
		if row.has("e"):
			if last_frame < 0:
				return "line %d: out of order: the event '%s' comes before the first frame" % [n, str(row["e"])]
			fault = _check_event(row)
		else:
			if last_frame >= 0 and ms - last_frame != STEP_MS:
				return "line %d: frame step is %s s at t=%s, expected %s s" % [n, _num((ms - last_frame) / 1000.0),
						_num(ms / 1000.0), _num(STEP_MS / 1000.0)]
			fault = _check_frame(row, sides)
			last_frame = ms
		if fault != "":
			return "line %d: %s" % [n, fault]
		last_row = ms
	if last_frame < 0:
		return "the log has no frame"
	return ""


## The side (0 or 1) of each of the header's players, in order.
static func sides_of(head: Dictionary) -> Array:
	var out := []
	for p in head.get("players", []):
		out.append(int((p as Dictionary).get("side", -1)) if p is Dictionary else -1)
	return out


static func _check_header(head: Dictionary) -> String:
	for key in HEADER:
		if not head.has(key):
			return "header is missing \"%s\"" % key
	if not _is_num(head["poslog"]) or int(head["poslog"]) != VERSION:
		return "header poslog is %s, expected %d" % [str(head["poslog"]), VERSION]
	if not _is_num(head["hz"]) or float(head["hz"]) != float(HZ):
		return "header hz is %s, expected %d" % [str(head["hz"]), HZ]
	if not (head["players"] is Array) or (head["players"] as Array).size() != PLAYERS:
		var got := (head["players"] as Array).size() if head["players"] is Array else 0
		return "header lists %d players, expected %d" % [got, PLAYERS]
	var count := [0, 0]
	for side in sides_of(head):
		if side != 0 and side != 1:
			return "header players each need a side, 0 or 1"
		count[side] += 1
	if count[0] != A_SIDE:
		return "header players are %d and %d a side, expected %d a side" % [count[0], count[1], A_SIDE]
	var field = head["field"]
	if not (field is Array) or field.size() != 2 or not _is_num(field[0]) or not _is_num(field[1]) \
			or float(field[0]) <= 0.0 or float(field[1]) <= 0.0:
		return "header field is [length, width] in metres"
	# A named ground's field is its real size (shape_probe.real_size, data/grounds.json).
	var ground := str(head["ground"])
	if ground != "":
		var real: Array = load(SHAPE_PATH).real_size(ground)
		if real.is_empty():
			return "header ground '%s' has no real size in data/grounds.json" % ground
		if not is_equal_approx(float(field[0]), float(real[0])) or not is_equal_approx(float(field[1]), float(real[1])):
			return "header field is %s x %s m but %s is %s x %s m (data/grounds.json)" % [_num(float(field[0])),
					_num(float(field[1])), ground, _num(float(real[0])), _num(float(real[1]))]
	if not _is_num(head["goal_x"]) or float(head["goal_x"]) <= 0.0:
		return "header goal_x is the goal line's distance from the centre, in metres"
	var attack = head["attack"]
	if not (attack is Array) or attack.size() != 2 or not _is_num(attack[0]) or not _is_num(attack[1]) \
			or absf(float(attack[0])) != 1.0 or float(attack[1]) != -float(attack[0]):
		return "header attack is [1, -1] or [-1, 1]: the way each side kicks along x"
	return ""


static func _check_frame(row: Dictionary, sides: Array) -> String:
	var at := "frame at t=%s" % _num(float(row["t"]))
	var p = row.get("p")
	if not (p is Array) or p.size() != PLAYERS * 2:
		return "%s has %d position numbers, expected %d" % [at, p.size() if p is Array else 0, PLAYERS * 2]
	for v in p:
		if not _is_num(v):
			return "%s has a position that is not a number" % at
	var b = row.get("b")
	if not (b is Array) or b.size() != 3 or not _is_num(b[0]) or not _is_num(b[1]) or not _is_num(b[2]):
		return "%s needs the ball b as [x, y, z]" % at
	if not BALL_STATES.has(str(row.get("bs", ""))):
		return "%s has ball state bs '%s', expected one of %s" % [at, str(row.get("bs", "")), ", ".join(BALL_STATES)]
	if not _is_num(row.get("h")) or int(row["h"]) < -1 or int(row["h"]) >= PLAYERS:
		return "%s needs the holder h, a man's number or -1" % at
	if not _is_num(row.get("poss")) or int(row["poss"]) < -1 or int(row["poss"]) > 1:
		return "%s needs poss, the side with the ball: 0, 1 or -1" % at
	var held := str(row["bs"]) == "held"
	var h := int(row["h"])
	if held != (h >= 0):
		return "%s: a held ball names its holder h, and no other ball does" % at
	if held and int(row["poss"]) != int(sides[h]):
		return "%s: poss is %d but the ball is held by side %d's man %d" % [at, int(row["poss"]), int(sides[h]), h]
	return ""


static func _check_event(row: Dictionary) -> String:
	var kind := str(row["e"])
	if not EVENTS.has(kind):
		return "unknown event '%s'" % kind
	if row.has("i"):
		if not _is_num(row["i"]) or int(row["i"]) < 0 or int(row["i"]) >= PLAYERS:
			return "event '%s' names man %s, expected 0 to %d" % [kind, str(row["i"]), PLAYERS - 1]
	elif NAMED.has(kind):
		return "event '%s' needs its man i" % kind
	return ""


static func _is_num(v) -> bool:
	return typeof(v) == TYPE_INT or typeof(v) == TYPE_FLOAT


static func _num(x: float) -> String:
	return String.num(x, 3)
