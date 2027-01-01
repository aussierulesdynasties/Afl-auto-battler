class_name PastCoaches
extends RefCounted
## The senior coaches a club has had in this career, newest first, and the way to any coach's page
## (director, 2027-01-01, "Yes" to "You'd tap the senior coach's name on a club's page. The club's past
## coaches would be listed there too"). A coach who has retired is read from the archive. Look-up only.

## The sheet's node name.
const SHEET_NAME := "PastCoachesSheet"
## The start of a coach link's url, before his id (NameLink takes the tap).
const SCHEME := "coach:"


## BBCode for `shown` as a tappable name.
static func url(shown: String, cid: String) -> String:
	return "[url=%s%s]%s[/url]" % [SCHEME, NameLink.target(cid), shown]


## A coach's record by id, in the game or put away; {} for neither.
static func find(cid: String) -> Dictionary:
	return GameState.coaches.get(cid, GameState.coach_archive.get(cid, {}))


## Opens coach `cid`'s page over `host`. Null when the save no longer has him.
static func open_coach(host: Control, cid: String) -> Control:
	var c := find(cid)
	if c.is_empty() or host == null:
		return null
	var sheet := CoachSheet.open(host, c)
	sheet.set_meta("club_link", true)
	return ClubLink.keep(host, sheet)


## The club's past senior coaches, newest first: [{"name", "cid" ("" for you, or a coach you were before),
## "from", "to", "flags"}]. The one there now, and one who never coached a game, are not past coaches.
static func of(code: String) -> Array:
	var out := []
	for book in [GameState.coaches, GameState.coach_archive]:
		for cid in book:
			for s in (book[cid] as Dictionary).get("stints", []):
				if str(s[0]) == code and str(s[1]) == "SC" and int(s[3]) > 0 and int(s[3]) >= int(s[2]):
					out.append({"name": GameDB.player_display_name(book[cid]), "cid": str(cid), "from": int(s[2]), "to": int(s[3])})
	out.append_array(_yours(code))
	for m in out:
		m["flags"] = GameState.honour_roll.filter(func(e): return e is Dictionary and str(e.get("premier", "")) == code \
				and int(e.get("year", 0)) >= int(m["from"]) and int(e.get("year", 0)) <= int(m["to"])).size()
	out.sort_custom(func(a, b): return int(a["from"]) > int(b["from"]))
	return out


## Your own time there once it is over, and the coaches' you were before this one, whose seasons the
## club's book keeps under their names (ClubEras.new_you).
static func _yours(code: String) -> Array:
	var out := []
	var since := Heirs.since(GameState)
	for s in ClubMoves.record(GameState)["clubs"]:
		if str(s["code"]) == code and int(s["to"]) > 0 and int(s["to"]) >= since:
			out.append({"name": "You", "cid": "", "from": int(s["from"]), "to": int(s["to"])})
	for r in ClubEras.seasons(GameState.club_eras, code):
		if not str(r["cid"]).begins_with("was_you"):
			continue
		if not out.is_empty() and out[-1].get("was", "") == r["cid"] and int(out[-1]["to"]) == int(r["year"]) - 1:
			out[-1]["to"] = int(r["year"])
		else:
			out.append({"name": str(r["coach"]), "cid": "", "was": str(r["cid"]), "from": int(r["year"]), "to": int(r["year"])})
	return out


## What the row on the club's page says it holds: "Chris Fagan", "3 coaches".
static func holds(men: Array) -> String:
	return str(men[0]["name"]) if men.size() == 1 else "%d coaches" % men.size()


## "2033 to 2041, seven flags".
static func line(m: Dictionary) -> String:
	var n := int(m["flags"])
	return CoachTale.span(m) + ("" if n == 0 else ", %s flag%s" % [DraftClasses.count_word(n), "" if n == 1 else "s"])


## The list, each man a tap to his page.
static func build(host: Control, code: String) -> Control:
	var v := UiKit.vbox(UiKit.Space.SLIM)
	v.name = "PastCoaches"
	var ink := UiKit.club_ink(code)
	for m in of(code):
		var b := UiParts.link_row(str(m["name"]), line(m), "", ink)
		b.name = "PastCoach_%d" % int(m["from"])
		b.least = 56.0
		v.add_child(b)
		var cid := str(m["cid"])
		if cid == "":
			# Your own time is told on your own page.
			b.disabled = true
			b.row.get_child(-1).visible = false
			continue
		b.pressed.connect(func(): open_coach(host, cid))
	return v


## A coach's magnet board: the ground with players on it.
class Board extends Control:
	var _ink := UiKit.TEXT

	func _init(code: String) -> void:
		_ink = UiKit.club_ink(code)
		custom_minimum_size = Vector2(34, 40)
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var ring := PackedVector2Array()
		for i in 33:
			var a := TAU * i / 32.0
			ring.append(size * 0.5 + Vector2(cos(a) * 13.0, sin(a) * 17.0))
		draw_polyline(ring, UiKit.MUTED, 2.0, true)
		for at in [Vector2(0, -9), Vector2(-6, 0), Vector2(6, 0), Vector2(0, 9)]:
			draw_circle(size * 0.5 + at, 2.6, _ink)
