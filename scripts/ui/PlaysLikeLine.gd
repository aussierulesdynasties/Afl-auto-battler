class_name PlaysLikeLine
## The one line "Plays like: <real AFL player>" under a draft prospect
## (director, 2026-11-12; the rule is scripts/sim/PlaysLike.gd). Its own line,
## never part of his name: the earlier ruling that a display name carries no
## "plays like" stands (GameDB.player_display_name).


## The line for `p`, named "PlaysLike_<id>"; null when there is nobody to
## compare him with. It wraps rather than cuts on a phone.
static func make(p: Dictionary, fs := UiKit.SECONDARY, colour := UiKit.TEXT) -> Label:
	var text := PlaysLike.line(p)
	if text == "":
		return null
	var l := UiKit.lbl(text, fs, colour)
	l.name = "PlaysLike_" + str(p.get("id", ""))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## The same line for a row that never wraps, his name as short as the room asks; null as in make().
static func fitted(p: Dictionary) -> Label:
	var who := PlaysLike.name_of(p)
	if who == "":
		return null
	var ways := PackedStringArray()
	for form in UiKit.name_forms(who):
		ways.append(PlaysLike.LABEL + str(form))
	# A long surname in the narrowest row at a large text size.
	ways.append("Like " + ways[-1].trim_prefix(PlaysLike.LABEL))
	var l := UiKit.fit_line(ways, UiKit.SECONDARY, UiKit.TEXT)
	l.name = "PlaysLike_" + str(p.get("id", ""))
	return l
