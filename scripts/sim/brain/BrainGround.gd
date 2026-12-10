class_name BrainGround
extends RefCounted
## The ground one brain match plays on, at its real size (footballing-brain N3,
## TODO row 232). One per world, no statics.
##
## Frame: the origin is the midpoint of the two goals, x runs along the line
## through them (+x is one goal, -x the other), y across, in metres. This is
## the traced boundaries' own frame (data/ground_boundaries.json, "frame").
##
## - Size: the published length and width from data/grounds.json.
## - Shape: the ground's boundary line in data/ground_boundaries.json, a
##   Fourier radius stretched to the published size (see PICKS). The line is
##   traced from an aerial, or for a ground on fit_boundary.py's published-size
##   list an ellipse of its published length and width: Marvel (the director's
##   pick of 29 Nov; the shut roof hides its painted line) and the MCG (his
##   words of 11 Dec, "the dimensions of the ground are easily googlable").
## - A ground with no line in that file is not played: ok() is false and
##   problems names it. Giving it one is fit_boundary.py's job, not this
##   file's.
## - A ground with no published size is not played either: has_known_size() is
##   false and the fallback oval's size is a gap (the standard oval is not a
##   ground).
## - A ground is not played from a data copy the validator refused
##   (BrainData.ok() false), as BrainRules.warm() refuses one.
## Never GroundModels.field_for, MatchMotion.use_field or its statics.

## NOT RULED (agent's reading of plan:265-266, "the boundary's shape ... scaled
## to that size", listed so the director can rule):
const PICKS := [
	"a traced boundary is stretched by separate x and y factors so its full length and width match the published figures",
	"the published length and width are read as boundary to boundary",
	"the goal lines' half distance (goal_x) is scaled by the x factor",
	"on a published-size ground the goal lines sit 1.3 m inside its ends, as on every ground with no traced line (MatchMotion.GOAL_IN): the MCG's are 157.4 m apart, its arcs 3.7 m from the centre square",
]

## Angles sampled round a traced boundary to measure its length and width. A
## numerical setting (how finely the curve is read), not football.
const SAMPLES := 3600

var name := ""
var slug := ""
## Published length and width in metres (0 when not known).
var length := 0.0
var width := 0.0
## Half the distance between the two goal lines.
var goal_x := 0.0
## The Fifty Metre Arc's radius about the centre of each Goal Line.
var arc_m := NAN
## Centre square side, ten metre circle and centre circle diameters.
var square_m := NAN
var ten_circle_m := NAN
var centre_circle_m := NAN
## Why this ground cannot be played, as sentences ([] when it can).
var problems: Array = []

var _shaped := false
var _coef := PackedFloat64Array()
var _sx := 1.0
var _sy := 1.0


## The ground called `ground_name` (data/grounds.json's key), its traced shape
## read under `shape_slug` (data/ground_boundaries.json's key; "" for none).
func _init(ground_name: String, shape_slug: String, data: BrainData) -> void:
	name = ground_name
	slug = shape_slug
	if not data.ok():
		problems.append("%s: the brain's data did not read clean: %s" % [ground_name, str(data.errors)])
	arc_m = data.need("fifty_arc_m")
	square_m = data.need("centre_square_m")
	ten_circle_m = data.need("ten_metre_circle_m")
	centre_circle_m = data.need("centre_circle_m")
	var row = data.grounds.get(ground_name, null)
	if row is Dictionary and (row as Dictionary).has("length") and (row as Dictionary).has("width"):
		length = float(row["length"])
		width = float(row["width"])
	if length <= 0.0 or width <= 0.0:
		problems.append("%s: no published length and width (the fallback oval's size is a gap)" % ground_name)
		return
	var shape = data.boundaries.get(shape_slug, null) if shape_slug != "" else null
	if shape is Dictionary and (shape as Dictionary).get("boundary", null) is Array \
			and float((shape as Dictionary).get("goal_x", 0.0)) > 0.0:
		_coef = PackedFloat64Array(shape["boundary"])
		_shaped = _coef.size() >= 3 and _coef.size() % 2 == 1
	if _shaped:
		var lo := Vector2(INF, INF)
		var hi := Vector2(-INF, -INF)
		for i in SAMPLES:
			var t := TAU * float(i) / float(SAMPLES)
			var p := Vector2(cos(t), sin(t)) * _radius(t)
			lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
			hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
		_sx = length / (hi.x - lo.x)
		_sy = width / (hi.y - lo.y)
		goal_x = float(shape["goal_x"]) * _sx
	else:
		problems.append("%s: no boundary line, so nothing gives its shape (gap: the shape of a ground with no line)" % ground_name)
		return
	for id in ["fifty_arc_m", "centre_square_m", "ten_metre_circle_m", "centre_circle_m"]:
		if data.missing.has(id):
			problems.append("%s: no sourced %s" % [ground_name, id])


## The ground `ground_name`, its traced shape found by the game's own ground ->
## model table (GroundModels.GROUNDS; a constant, read only).
static func named(ground_name: String, data: BrainData) -> BrainGround:
	return BrainGround.new(ground_name, str(GroundModels.GROUNDS.get(ground_name, "")), data)


func has_known_size() -> bool:
	return length > 0.0 and width > 0.0


func has_shape() -> bool:
	return _shaped


## The x and y stretch applied to the traced shape (1, 1 when untraced).
func stretch() -> Vector2:
	return Vector2(_sx, _sy)


## True when the ground can be played.
func ok() -> bool:
	return problems.is_empty()


## The centre of the Goal Line at the +x end (side 1) or -x end (side -1).
func goal_centre(side: int) -> Vector2:
	return Vector2(goal_x * signf(float(side)), 0.0)


## True inside the boundary line, the goal lines and the behind lines.
func on_ground(p: Vector2) -> bool:
	if not _shaped or absf(p.x) > goal_x:
		return false
	var q := Vector2(p.x / _sx, p.y / _sy)
	return q.length() <= _radius(atan2(q.y, q.x))


## True on the ground and within the Fifty Metre Arc at the goal on `side`.
func in_fifty(p: Vector2, side: int) -> bool:
	return on_ground(p) and p.distance_to(goal_centre(side)) <= arc_m


## True strictly inside the centre square (a man on its line is not inside).
func in_centre_square(p: Vector2) -> bool:
	var h := square_m * 0.5
	return absf(p.x) < h and absf(p.y) < h


## True strictly inside the ten metre circle. A man on its line is not
## inside: the nearest a mid may start is 5 m from the middle (phases.json
## mid_nearest_m, Law 13.2(b)), and the centre square counts its line the same
## way.
func in_ten_metre_circle(p: Vector2) -> bool:
	return p.length() < ten_circle_m * 0.5


## The boundary's distance from the origin along angle `t` (radians from +x),
## in real metres.
func boundary_at(t: float) -> float:
	if not _shaped:
		return 0.0
	var d := Vector2(cos(t), sin(t))
	# Along d in real metres is along (d.x / sx, d.y / sy) in the traced frame.
	var q := Vector2(d.x / _sx, d.y / _sy)
	var r := _radius(atan2(q.y, q.x))
	return r / q.length()


## The traced Fourier radius at angle t (the series data/ground_boundaries.json
## stores: r = c0 + sum c(2k-1) cos kt + c(2k) sin kt).
func _radius(t: float) -> float:
	var r := _coef[0]
	var k := 1
	while 2 * k < _coef.size():
		r += _coef[2 * k - 1] * cos(k * t) + _coef[2 * k] * sin(k * t)
		k += 1
	return r
