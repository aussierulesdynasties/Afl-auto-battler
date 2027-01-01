class_name NameInk
extends RefCounted
## A player's name in running text wears his club's colour, so whose side he is
## on reads at a glance without "(Giants)" after it (design bible, readability:
## "a player's or club's allegiance is obvious at a glance"; director
## 2026-10-14, tester feedback).
##
## Appearance only. The club comes from the players' records for the screen
## (a match's squads, or a club's list), never from the sentence: build an index
## once with `from_squads` / `from_clubs`, then hand it to `label` with any
## line that names players. A name two clubs both carry is left plain rather
## than guessed. The colour is UiKit.club_ink (4.5:1 on the dark page); the
## weight and size are the line's own.

## Surnames that are also everyday words at the start of a sentence: a lone
## surname that is one of these is not tinted (the full name still is).
const COMMON_WORDS := ["Day", "Young", "Long", "Short", "Hall", "Will", "Rich", "Bird",
		"Free", "Wood", "Hill", "Gray", "Grey", "Brown", "Green", "White", "Black"]


## A name is never broken across two lines: its spaces are no-break spaces in the
## text shown ("Jacob van Rooyen" wraps before Jacob, never inside; the
## lead's capture check, 2026-10-18). `plain` metadata keeps the ordinary words for anything reading them.
const NBSP := "\u00A0"


## {name text -> club code} for the players in `squads`: an Array of Arrays of
## player dictionaries ("id", and the display name from GameDB), one per side,
## with `codes` the club for each side. Full names, and the surname alone where
## no one else in the index shares it.
static func from_squads(squads: Array, codes: Array) -> Dictionary:
	var lists := []
	for i in range(mini(squads.size(), codes.size())):
		lists.append({"club": str(codes[i]), "players": squads[i]})
	return _index(lists)


## The same from clubs' lists in the game data.
static func from_clubs(codes: Array) -> Dictionary:
	var lists := []
	for c in codes:
		lists.append({"club": str(c), "players": GameDB.club_list(str(c))})
	return _index(lists)


## The same from the season's lists (GameState.season.lists: code -> players),
## which follow trades and re-drafts; `codes` limits it to some clubs (all when
## empty).
static func from_lists(season_lists: Dictionary, codes := []) -> Dictionary:
	var lists := []
	for c in (codes if not codes.is_empty() else season_lists.keys()):
		if season_lists.has(c):
			lists.append({"club": str(c), "players": season_lists[c]})
	return _index(lists)


## `index` for one line known to name the players `ids` (their ids, on
## `season_lists`: code -> players): each of them holds his full name in it, for
## his own club and id, even when another player carries the same name (which
## `_index` leaves out). `index` itself is returned when it already says so;
## otherwise a copy, `index` untouched.
static func naming(index: Dictionary, ids: Array, season_lists: Dictionary) -> Dictionary:
	var out := index
	for code in season_lists:
		for p in season_lists[code]:
			var id := str(p.get("id", ""))
			if id == "" or not ids.has(id):
				continue
			var full := GameDB.player_display_name(p)
			if full == "" or full == "Player":
				continue
			if str(out.get(full, "")) == str(code) and str(out.get("#" + full, "")) == id:
				continue
			if is_same(out, index):
				out = index.duplicate()
			out[full] = str(code)
			out["#" + full] = id
	return out


## Every player's full name, and his surname when it is long and not a common word, to his club
## and id, across lists; names two players share are left out, and the clubs are added.
static func _index(lists: Array) -> Dictionary:
	var out := {}
	var clash := {}
	for entry in lists:
		var club := str(entry["club"])
		for p in entry["players"]:
			var full := GameDB.player_display_name(p)
			if full == "" or full == "Player":
				continue
			_add(out, clash, full, club, str(p.get("id", "")))
			var parts := full.split(" ", false)
			if parts.size() >= 2:
				var sur: String = parts[parts.size() - 1]
				if sur.length() >= 3 and not COMMON_WORDS.has(sur):
					_add(out, clash, sur, club, str(p.get("id", "")))
	for k in clash:
		out.erase(k)
		out.erase("#" + str(k))
	_add_clubs(out)
	# Your nemesis has cards of his own: a player who shares half his name doesn't colour it.
	var nemesis := str(Nemesis.rec(GameState).get("name", ""))
	if nemesis != "" and not out.has(nemesis):
		out[nemesis] = ""
	# Nor does one who shares half the name of an old player of yours who coaches now (OldPlayers).
	for c in GameState.coaches.values():
		if OldPlayers.knows_you(c) and not out.has(GameDB.player_display_name(c)):
			out[GameDB.player_display_name(c)] = ""
	return out


## Every club's name in the same index: in its colours and a tap to its page
## (ClubLink; rulings no. 113, "reached by tapping any club name"). All clubs,
## so "North Melbourne" claims its words before "Melbourne" can. A ground named
## for a city ("Adelaide Oval") is held as plain words so its city is not read
## as the club. A player's name already in the index keeps its place.
static func _add_clubs(out: Dictionary) -> void:
	for code in GameDB.clubs:
		var name := GameDB.club_name(str(code))
		if name.length() >= 3 and not out.has(name):
			out[name] = str(code)
			out["#" + name] = ClubLink.SCHEME + str(code)
	for code in GameDB.clubs:
		var ground := str((GameDB.clubs[code] as Dictionary).get("ground", ""))
		for g in [ground, GameDB.ground_shown(ground)]:
			if g != "" and not out.has(g):
				out[g] = ""


## `key` is a name that is his club's; "#<key>" beside it is his id, so a tap on
## the name can open his profile (NameLink). Keys starting "#" are not names.
## A surname two players of one club share keeps the club's ink but opens no one.
static func _add(out: Dictionary, clash: Dictionary, key: String, club: String, id := "") -> void:
	if out.has(key) and str(out[key]) != club:
		clash[key] = true
	if out.has("#" + key) and str(out["#" + key]) != id:
		out["#" + key] = ""
	elif id != "":
		out["#" + key] = id
	out[key] = club


## The colour of a player's name in running text: his club's ink, red clubs
## included (rulings: "Every name in running text is in club ink (UiKit.club_ink,
## never club_name_colour)"; director 2026-11-12, "sanders uncoloured?" of an
## Essendon player drawn white). Only a club heading's name turns white
## (UiKit.club_name_colour), so a player at Essendon, Melbourne, St Kilda,
## Sydney or Gold Coast still shows whose he is.
static func player_ink(club: String) -> Color:
	return UiKit.club_ink(club)


## `text` as BBCode: each name in `index` wrapped in its club's ink, the rest
## escaped. Empty when the text names no one in the index. `clubs` false leaves
## club names as plain words (a button, whose own tap is the point).
## `as_club` true puts each player in exactly his club's name colour, red clubs
## included (a list of club moves where every name wears its colours; director
## 2026-11-12, row 176: "no colour coding on names").
## `flat` true leaves every name in the line's own colour, still a tap (the match
## feed: one colour per line, director 2026-12-06, row 161).
static func markup(text: String, index: Dictionary, clubs := true, as_club := false, flat := false) -> String:
	var spans := spans_in(text, index)
	var out := ""
	var at := 0
	var named := false
	for s in spans:
		var shown := text.substr(int(s[0]), int(s[1]) - int(s[0]))
		var id := str(index.get("#" + shown, ""))
		if str(s[2]) == "" or (not clubs and id.begins_with(ClubLink.SCHEME)):
			continue   # plain words: a ground, or a club where clubs are off
		named = true
		out += _escape(text.substr(at, int(s[0]) - at))
		# A club's own name: its strongest real colour (ClubLink.colour); a
		# player's name: his club's ink (player_ink), or with `as_club` exactly his
		# club's name colour.
		var col := ClubLink.colour(str(s[2])) if id.begins_with(ClubLink.SCHEME) or as_club else player_ink(str(s[2]))
		# A name never splits over two lines, except a club's of three words (Greater Western
		# Sydney), which is wider than a narrow column and would break inside a word.
		var ink := _escape(shown)
		if shown.count(" ") < 2 or not id.begins_with(ClubLink.SCHEME):
			ink = ink.replace(" ", NBSP)
		if not flat:
			ink = "[color=#%s]%s[/color]" % [col.to_html(false), ink]
		out += NameLink.url(ink, id) if id != "" else ink
		at = int(s[1])
	if not named:
		return ""
	return out + _escape(text.substr(at))


## The names found, as [start, end, club] in text order. Longer names claim
## their place first ("Tom Stewart" before "Stewart").
static func spans_in(text: String, index: Dictionary) -> Array:
	var spans := []
	if index.is_empty() or text.is_empty():
		return spans
	# Only the names whose first word is a word of the text can be in it: look
	# those up instead of trying every name in the league (2,400 of them; sorting
	# and searching them all took 6 ms a line, most of a card sheet's opening).
	var keys: Array = []
	var by_word := _by_first_word(index)
	var seen := {}
	for word in _words(text):
		if not seen.has(word):
			seen[word] = true
			keys.append_array(by_word.get(word, []))
	keys.append_array(by_word.get("", []))
	keys.sort_custom(func(a, b): return str(a).length() > str(b).length())
	for k in keys:
		var key := str(k)
		if key.begins_with("#"):
			continue
		var surname := not key.contains(" ") and not str(index.get("#" + key, "")).begins_with(ClubLink.SCHEME)
		var from := 0
		while true:
			var i := text.find(key, from)
			if i < 0:
				break
			from = i + key.length()
			if not _edge(text, i - 1, true) or not _edge(text, i + key.length(), false):
				continue
			# "Caleb Serong" with Caleb off the lists is not the Serong still on one.
			if surname and _after_first_name(text, i, index, by_word):
				continue
			var free := true
			for s in spans:
				if i < int(s[1]) and i + key.length() > int(s[0]):
					free = false
					break
			if free:
				spans.append([i, i + key.length(), str(index[k])])
	spans.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	return spans


## Whether the word just before `at` is some player's first name, so what stands at `at` is the
## surname of someone called that. `by_word` is _by_first_word(index).
static func _after_first_name(text: String, at: int, index: Dictionary, by_word: Dictionary) -> bool:
	if at < 2 or text[at - 1] != " ":
		return false
	var start := at - 1
	while start > 0 and _letter(text.unicode_at(start - 1)):
		start -= 1
	var word := text.substr(start, at - 1 - start)
	if word == "":
		return false
	for k in by_word.get(word, []):
		if str(k).begins_with(word + " ") and str(index.get(k, "")) != "" \
				and not str(index.get("#" + str(k), "")).begins_with(ClubLink.SCHEME):
			return true
	return false


## Whether the character at `at` ends a word (so a name there is a whole word).
static func _edge(text: String, at: int, before: bool) -> bool:
	if at < 0 or at >= text.length():
		return true
	# An apostrophe after a name ("Worrell's") still ends it.
	return not _letter(text.unicode_at(at))


## True for a letter (including accented ones) or a digit, by character code.
static func _letter(ch: int) -> bool:
	return (ch >= 65 and ch <= 90) or (ch >= 97 and ch <= 122) or ch >= 192 or (ch >= 48 and ch <= 57)


## The text's words: each run of letters (as `_edge` counts them).
static func _words(text: String) -> PackedStringArray:
	var out := PackedStringArray()
	var start := -1
	for i in range(text.length() + 1):
		var letter := i < text.length() and _letter(text.unicode_at(i))
		if letter and start < 0:
			start = i
		elif not letter and start >= 0:
			out.append(text.substr(start, i - start))
			start = -1
	return out


## The last index looked up, its size then, and its names by first word.
static var _cached_index: Dictionary = {}
static var _cached_size := -1
static var _cached_by_word: Dictionary = {}


## The index's names (not its "#" ids) grouped by their first word: a name found
## in a text starts at a word edge, so its first word is a whole word of the
## text ("O'Brien" under "O"). A name that starts with no letter goes under "".
## Kept for the index last asked about, as a screen asks about one index for
## every line it draws; rebuilt when another index comes, or this one grows.
static func _by_first_word(index: Dictionary) -> Dictionary:
	if is_same(index, _cached_index) and index.size() == _cached_size:
		return _cached_by_word
	var by_word := {}
	for k in index:
		var key := str(k)
		if key.begins_with("#"):
			continue
		var n := 0
		while n < key.length() and _letter(key.unicode_at(n)):
			n += 1
		var first := key.substr(0, n)
		if not by_word.has(first):
			by_word[first] = []
		(by_word[first] as Array).append(k)
	_cached_index = index
	_cached_size = index.size()
	_cached_by_word = by_word
	return by_word


## t with its square brackets escaped for BBCode.
static func _escape(t: String) -> String:
	var out := ""
	for ch in t:
		out += "[lb]" if ch == "[" else ("[rb]" if ch == "]" else ch)
	return out


## A line of coach-facing text: a plain Label (UiKit.lbl) unless it names a
## player in `index`, then a RichTextLabel set the same (face, size, colour,
## wrap) with each name in its club's ink. Taps and swipes pass through it as
## they do a Label. `plain` rides on it as metadata for anything that reads the
## words. `flat`: names in the line's own colour (markup).
static func label(text: String, index: Dictionary, fs := UiKit.BODY, color := UiKit.AUTO_COLOUR, bold := false,
		as_club := false, flat := false) -> Control:
	var bb := markup(text, index, true, as_club, flat)
	if bb == "":
		return UiKit.lbl(text, fs, color, bold)
	if color == UiKit.AUTO_COLOUR:
		color = UiKit.TEXT
	var r := rich(fs, color, bold)
	r.text = bb
	r.set_meta("plain", text)
	return r


## An empty RichTextLabel set up like UiKit.lbl, for a line whose words change
## (set them with `set_line`). `fs` is a role, grown with the text size; a size
## read back from a control that already has it passes `scaled`.
static func rich(fs := UiKit.BODY, color := UiKit.AUTO_COLOUR, bold := false, wrap := true, scaled := false) -> RichTextLabel:
	if color == UiKit.AUTO_COLOUR:
		color = UiKit.TEXT
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# A name in a line opens his profile on a tap (NameLink) unless the line sits
	# inside a button, whose own tap it must not take. The club's ink says it is a
	# name; no underline.
	r.meta_underlined = false
	r.tree_entered.connect(func() -> void: _link_names(r))
	r.add_theme_font_override("normal_font", UiKit.BOLD if bold else UiKit.FONT)
	r.add_theme_font_override("bold_font", UiKit.BOLD)
	UiKit.set_font_size(r, fs, "normal_font_size", scaled)
	UiKit.set_font_size(r, fs, "bold_font_size", scaled)
	r.add_theme_color_override("default_color", color)
	r.add_theme_constant_override("line_separation", UiKit.LINE_AIR)
	return r


## Meta on a container whose whole area is one tap: names inside it open nothing.
const NO_LINKS := "name_links_off"


## Wires the names in r as links, unless r sits inside a button or a container marked NO_LINKS.
static func _link_names(r: RichTextLabel) -> void:
	var n := r.get_parent()
	while n != null:
		if n is BaseButton or n.has_meta(NO_LINKS):
			return
		n = n.get_parent()
	NameLink.wire(r)


## Set a `rich` line's words, each name in the index in its club's ink.
static func set_line(r: RichTextLabel, text: String, index: Dictionary) -> void:
	var bb := markup(text, index)
	r.text = bb if bb != "" else _escape(text)
	r.set_meta("plain", text)


## A button whose words name players: the names drawn in their clubs' ink over
## the button's own text, which stays as it is (its size, its `text`, what a
## screen reader or a test reads) with its colour made clear. Nothing changes
## for a button naming no one in the index. Call after the button is styled.
static func dress_button(b: Button, index: Dictionary) -> void:
	var bb := markup(b.text, index, false)
	if bb == "":
		return
	var fs := b.get_theme_font_size("font_size")
	var r := rich(fs, b.get_theme_color("font_color"), false, b.autowrap_mode != TextServer.AUTOWRAP_OFF, true)
	r.add_theme_font_override("normal_font", b.get_theme_font("font"))
	r.add_theme_constant_override("line_separation", b.get_theme_constant("line_spacing"))
	r.text = bb
	r.set_meta("plain", b.text)
	# Set as the button sets its own words (centred, as a plain answer is).
	r.horizontal_alignment = b.alignment
	var margin := 0.0
	var sb := b.get_theme_stylebox("normal")
	if sb != null:
		margin = sb.get_content_margin(SIDE_LEFT)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(col)
	col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	col.offset_left = margin
	col.offset_right = -margin
	col.add_child(r)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color",
			"font_hover_pressed_color", "font_disabled_color"]:
		b.add_theme_color_override(k, Color(0, 0, 0, 0))


## The words a line shows, whichever kind of label carries it.
static func plain(c: Control) -> String:
	if c.has_meta("plain"):
		return str(c.get_meta("plain"))
	if c is Label:
		return (c as Label).text
	if c is RichTextLabel:
		return (c as RichTextLabel).get_parsed_text()
	return ""
