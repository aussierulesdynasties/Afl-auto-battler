class_name SeasonPosterJumper
extends RefCounted
## The front of a club's jumper as flat shapes, for the premiers' ground of a season's poster (SeasonPoster):
## director, 2027-01-02, "Make sure the design is actually like the clubs jumper". The places are measured off
## the jumpers the match wears (data/kits_today.csv, filmed by tools/visual/capture_guernseys3d.gd). The club
## badges are left off: the men wear them. Nothing here draws; it answers with colours and corners.
##
## Places are in half a chest's width: x from -1 (the left of the picture) to 1, y down from the shoulder; the
## hem is near 3.5.

## How far past the chest a shape runs, so that it always reaches the picture's edge.
const OUT := 1.5
const TOP := -1.0
const FOOT := 5.0
## A club's own shapes: [ink, kind, numbers...], laid in order over ink 0. "today" says which of its jumper's
## colours in kits_today.csv each ink is (-1 for the club's own in clubs.csv); "up" is how much higher the shapes sit
## than on the man, to be clear of the huddle. A jumper of another year, or a made-up club's, has its own.
const CLUBS := {
	"ADE": {"today": [0, 1, 2], "on": [[1, "band", 1.28, 1.67], [2, "band", 1.67, 2.1], [1, "band", 2.6, 3.08], [2, "band", 3.08, 3.56]]},
	"BRL": {"today": [0, 2, 1], "on": [[1, "band", TOP, 1.07]]},
	"CAR": {"today": [0, 1], "on": []},
	"CANB": {"today": [0, 1, 2], "on": []},
	"COL": {"today": [0, 1], "on": [[1, "stripe", 0.0, 0.14, 0.62], [1, "stripe", 0.44, 0.72, 0.62], [1, "stripe", 0.92, OUT, 0.9]]},
	"ESS": {"today": [0, 1], "on": [[1, "sash"]]},
	"FRE": {"today": [0, 2], "up": 0.35, "on": [[1, "vee", 1.21, 1.4, 0.77], [1, "vee", 1.58, 1.77, 0.77], [1, "vee", 1.95, 2.14, 0.77]]},
	"GEE": {"today": [1, 0], "on": [[1, "band", TOP, 0.5], [1, "band", 0.78, 1.07], [1, "band", 1.35, 1.64], [1, "band", 1.92, 2.21],
			[1, "band", 2.49, 2.78], [1, "band", 3.06, FOOT]]},
	"GCS": {"today": [0], "on": []},
	"GWS": {"today": [1, 0, 2], "on": [[1, "band", TOP, 1.03], [2, "shape", "giants"]]},
	"HAW": {"today": [1, -1], "on": [[1, "stripe", 0.21, 0.62, TOP], [1, "stripe", 0.87, OUT, TOP]]},
	"MEL": {"today": [0, 1], "on": [[1, "yoke", 1.45, 0.87]]},
	"NTH": {"today": [1, 0], "on": [[1, "stripe", 0.22, 0.72, TOP], [1, "stripe", 1.06, OUT, TOP]]},
	"PAD": {"today": [0, 1, 2], "up": 0.55, "on": [[2, "vee", 1.55, 2.05, 1.95], [1, "vee", 2.13, 2.57, 1.95]]},
	"RIC": {"today": [0, 1], "on": [[1, "sash"]]},
	"STK": {"today": [0, 2, 1], "on": [[2, "panel", -OUT, -0.28], [1, "panel", -0.28, 0.28]]},
	"SYD": {"today": [1, 0], "on": [[1, "shape", "opera_house"]]},
	"TAS": {"today": [0, 2, 1], "on": [[1, "band", 1.46, 1.8], [2, "band", 1.88, 2.22]]},
	"WCE": {"today": [0, 1], "on": [[1, "shape", "wing_left"], [1, "shape", "wing_right"]]},
	"WBD": {"today": [0, 2, 1], "on": [[1, "band", 1.25, 1.62], [2, "band", 1.78, 2.17]]},
}
## A guernsey design (GameDB.GUERNSEY_DESIGNS) a made-up club or an earlier year wears, as the club above whose
## jumper is cut that way. Any other is its plain colour.
const DESIGNS := {"stripes": "COL", "hoops": "GEE", "sash": "ESS", "yoke": "MEL", "band": "WBD", "chevrons": "FRE",
		"panels": "STK", "chevron": "PAD", "sides": "STK", "tiers": "ADE", "shoulders": "BRL", "map": "TAS",
		"lowhoops": "ADE", "giants": "GWS", "wings": "WCE", "twohoops": "WBD"}
## Shapes with corners of their own. Sydney's yoke ends in the sails of the Opera House.
const SHAPES := {
	"giants": [-OUT, 1.19, 0.7, 1.19, 0.61, 1.48, 0.4, 1.76, -0.63, 1.75, -0.89, 2.0, -0.43, 2.01, -0.34, 1.93, 0.14, 1.95,
			-0.52, 2.74, -0.88, 2.59, -OUT, 2.35],
	"opera_house": [-OUT, TOP, OUT, TOP, OUT, 1.19, 1.01, 1.19, 0.957, 1.26, 0.59, 1.495, 0.515, 1.495, 0.53, 1.385, 0.575, 1.33,
			0.575, 1.28, 0.44, 1.29, 0.36, 1.32, 0.27, 1.32, 0.225, 1.26, 0.15, 1.225, 0.02, 1.18, -0.1, 1.15, -0.2, 1.14,
			-0.2, 1.18, -0.15, 1.23, -0.15, 1.305, -0.24, 1.3, -0.335, 1.26, -0.42, 1.26, -0.4, 1.368, -0.46, 1.365, -0.54, 1.34,
			-0.615, 1.345, -0.6, 1.465, -0.67, 1.465, -1.0, 1.2, -OUT, 1.2],
	"wing_left": [-OUT, TOP, -0.17, TOP, -0.17, 0.38, -0.19, 0.62, -0.24, 0.86, -0.31, 1.04, -0.41, 1.21, -0.54, 1.35, -0.69, 1.48,
			-0.81, 1.6, -0.9, 1.72, -0.95, 1.86, -0.97, 2.05, -OUT, 2.05],
}


## The club's jumper: {"inks": [Color, ...], "on": [[ink index, PackedVector2Array], ...]}. Ink 0 is the jumper itself.
static func front(club: String) -> Dictionary:
	var g := GameDB.club_guernsey(club)
	var today: Array = (g.get("today", {}) as Dictionary).get("colours", [])
	var cut: Dictionary = CLUBS[club] if CLUBS.has(club) and not today.is_empty() else CLUBS.get(DESIGNS.get(str(g["design"]), ""), {})
	var inks := [g["base"], g["pattern"], g["pattern2"]]
	var used := 1
	var on := []
	for s: Array in cut.get("on", []):
		used = maxi(used, int(s[0]) + 1)
		for corners in _corners(s):
			on.append([int(s[0]), Transform2D(0.0, Vector2(0.0, -float(cut.get("up", 0.0)))) * corners])
	if not today.is_empty():
		for i in (cut["today"] as Array).size():
			# The cloth's own colour where it has one: a black or a white is the club's plain one.
			if int(cut["today"][i]) < 0:
				continue
			var cloth: Color = today[int(cut["today"][i])]
			if cloth.ok_hsl_s >= 0.4:
				inks[i] = cloth
		used = maxi(used, (cut["today"] as Array).size())
	return {"inks": inks.slice(0, used), "on": on}


## The corners of one shape of CLUBS, or of both halves of one that is the same on each side.
static func _corners(s: Array) -> Array:
	match str(s[1]):
		"band":
			return [_box(-OUT, OUT, s[2], s[3])]
		"panel":
			return [_box(s[2], s[3], TOP, FOOT)]
		"stripe":
			return [_box(-s[3], s[3], s[4], FOOT)] if s[2] == 0.0 else [_box(-s[3], -s[2], s[4], FOOT), _box(s[2], s[3], s[4], FOOT)]
		"yoke":
			return [PackedVector2Array([Vector2(-OUT, TOP), Vector2(OUT, TOP), Vector2(OUT, s[2] - OUT * s[3]), Vector2(0.0, s[2]),
					Vector2(-OUT, s[2] - OUT * s[3])])]
		"vee":
			var up: float = OUT * s[4]
			return [PackedVector2Array([Vector2(-OUT, s[2] - up), Vector2(0.0, s[2]), Vector2(OUT, s[2] - up), Vector2(OUT, s[3] - up),
					Vector2(0.0, s[3]), Vector2(-OUT, s[3] - up)])]
		"sash":
			# From the right of the picture at the shoulder to the left hip.
			var along := Vector2(-1.64, 2.63)
			var across := along.orthogonal().normalized() * 0.3
			var from := Vector2(0.71, 0.0) - along
			var to := Vector2(0.71, 0.0) + along * 2.0
			return [PackedVector2Array([from + across, from - across, to - across, to + across])]
	var right := str(s[2]) == "wing_right"
	var raw: Array = SHAPES["wing_left" if right else str(s[2])]
	var out := PackedVector2Array()
	for i in range(0, raw.size(), 2):
		out.append(Vector2(-raw[i] if right else raw[i], raw[i + 1]))
	# A wing is one long curve: its corners are cut until it is.
	for turn in (3 if str(s[2]).begins_with("wing") else 0):
		var round_it := PackedVector2Array()
		for i in out.size():
			var next := out[(i + 1) % out.size()]
			round_it.append_array([out[i].lerp(next, 0.25), out[i].lerp(next, 0.75)])
		out = round_it
	return [out]


static func _box(x0: float, x1: float, y0: float, y1: float) -> PackedVector2Array:
	return PackedVector2Array([Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1)])
