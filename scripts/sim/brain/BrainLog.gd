class_name BrainLog
extends RefCounted
## The brain's position log (footballing-brain N3 step B, TODO row 232): where
## the 36 men and the ball are ten times a second, in the position-log format
## piece 2 already reads (tools/balance/poslog.gd, version 1), so the same
## checks and pictures work on a brain passage as on the match engine's.
##
## The world only hands it things (begin, frame, event, job) and never reads
## it back: what a log holds can never change what happens. It is read by
## tools and tests only. It never loads anything from tools/.
##
## Header: kind and source "brain", the label (clubs, ground, seed), the ground
## by name at its published size (data/grounds.json), its goal line, home
## kicking to +x, and the 36 men {id, side, name, num, slot, club, hand} with
## home as side 0. Frames: {t, q, p, b, bs, h, poss} every 0.1 s, the world as
## it stands after that step; places to the millimetre, times to the
## millisecond. Job changes {t, i, job, why} go to a file of their own beside
## the position log (*.jobs.jsonl), which piece 2 does not read.
## Rows are kept in memory until written.

const VERSION := 1
const HZ := 10
## Resolution of the log: places to the millimetre, times to the millisecond.
## A setting of the log, not football.
const MM := 0.001
const MS := 0.001
const KIND := "brain"
const SOURCE := "brain"
## One quarter yet: a brain passage is played in the first quarter.
const QUARTER := 1
const SUFFIX := ".poslog.jsonl"
const JOBS_SUFFIX := ".jobs.jsonl"
## The position log's event words, and those that must name their man: the
## same lists as poslog.EVENTS and poslog.NAMED (a test keeps them the same;
## this file never loads tools/). The world writes only these to the log.
const EVENTS := ["gather", "kick", "handball", "mark", "free", "hitout", "bounce", "throwup", "clearance",
		"tackle", "spoil", "intercept", "turnover", "goal", "behind", "inside50", "rebound50", "interchange",
		"setup", "end"]
const NAMED := ["gather", "mark", "free", "kick", "handball"]

var _header := {}
var _rows: Array = []
var _jobs: Array = []
## Each man's side in the log, 0 (home) or 1 (away).
var _sides := PackedInt32Array()


## Start the log: the ground `on`, the world's `label` and `dice_seed`, and its
## `roster` (36 x {id, side, slot, number, name, club, hand}; side 1 is home).
func begin(on: BrainGround, label: String, dice_seed: int, roster: Array) -> void:
	_rows.clear()
	_jobs.clear()
	_sides.clear()
	var players: Array = []
	for r in roster:
		var side := 0 if int(r["side"]) == 1 else 1
		_sides.append(side)
		players.append({"id": str(r["id"]), "side": side, "name": str(r["name"]), "num": int(r["number"]),
				"slot": str(r["slot"]), "club": str(r["club"]), "hand": str(r["hand"])})
	_header = {"poslog": VERSION, "hz": HZ, "kind": KIND, "label": label, "seed": dice_seed, "source": SOURCE,
			"ground": on.name, "field": [on.length, on.width], "goal_x": on.goal_x, "attack": [1, -1],
			"players": players}


## A frame at `t`: the men at `places`, the ball at `ball_at` in `mode`
## (BrainBall.Mode), held by man `holder` or -1.
func frame(t: float, places: PackedVector2Array, ball_at: Vector3, mode: int, holder: int) -> void:
	var p: Array = []
	p.resize(places.size() * 2)
	for i in places.size():
		p[2 * i] = snappedf(places[i].x, MM)
		p[2 * i + 1] = snappedf(places[i].y, MM)
	var h := holder if mode == BrainBall.Mode.HELD else -1
	_rows.append({"t": snappedf(t, MS), "q": QUARTER, "p": p,
			"b": [snappedf(ball_at.x, MM), snappedf(ball_at.y, MM), snappedf(ball_at.z, MM)],
			"bs": _state(mode), "h": h, "poss": _sides[h] if h >= 0 and h < _sides.size() else -1})


## Something that happened at `t` (`kind`, one of EVENTS), by man `who` or
## nobody (-1); one of NAMED always names its man.
func event(t: float, kind: String, who: int) -> void:
	var row := {"t": snappedf(t, MS), "e": kind}
	if who >= 0:
		row["i"] = who
	_rows.append(row)


## Man `who`'s job changed to `job_name` at `t`, for `why`.
func job(t: float, who: int, job_name: String, why: String) -> void:
	_jobs.append({"t": snappedf(t, MS), "i": who, "job": job_name, "why": why})


func header() -> Dictionary:
	return _header


## The frames and events, in time order.
func rows() -> Array:
	return _rows


func jobs() -> Array:
	return _jobs


## The position log as its file holds it: the header, then a row a line.
func text() -> String:
	var lines := PackedStringArray([JSON.stringify(_header)])
	for row in _rows:
		lines.append(JSON.stringify(row))
	return "\n".join(lines) + "\n"


## The job changes as their file holds them, a row a line ("" when none).
func jobs_text() -> String:
	var lines := PackedStringArray()
	for row in _jobs:
		lines.append(JSON.stringify(row))
	return "\n".join(lines) + "\n" if not lines.is_empty() else ""


## Write the log to `path` (a name ending .poslog.jsonl) and, when there are
## job changes, them beside it (.jobs.jsonl). "" when written, else why not.
func write(path: String) -> String:
	if not path.ends_with(SUFFIX):
		return "a position log's file name ends %s: %s" % [SUFFIX, path]
	if _header.is_empty():
		return "the log was never begun"
	var fault := _store(path, text())
	if fault != "" or _jobs.is_empty():
		return fault
	return _store(path.trim_suffix(SUFFIX) + JOBS_SUFFIX, jobs_text())


static func _store(path: String, body: String) -> String:
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return "cannot write %s" % path
	f.store_string(body)
	f.close()
	return ""


## The position log's word for a ball mode: the throw-up is in the air, so it
## is "flight" like a kick.
static func _state(mode: int) -> String:
	match mode:
		BrainBall.Mode.HELD:
			return "held"
		BrainBall.Mode.UP, BrainBall.Mode.FLIGHT:
			return "flight"
		BrainBall.Mode.LOOSE:
			return "loose"
	return "dead"
