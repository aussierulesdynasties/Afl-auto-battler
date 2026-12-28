class_name TraitLink
extends RefCounted
## One way for a DNA's or a trait's name to explain itself (director,
## 2026-10-19: "can we hover on traits and it shows us their effects?"). On a
## computer, hovering the name shows its effect; on every device, tapping it opens
## a small sheet with what it does in exact terms and what earns it (a DNA: how
## it plays, in the director's words). Close, Back or a tap outside returns you to
## the screen exactly as it was.
##
## Three entry points, all ending in `open`:
##  - a name that is a label of its own: `tappable(label, key)`;
##  - a trait named inside a sentence: `line(text, size, colour)`, which
##    finds every name and makes it a tap (taps and swipes are NameLink's);
##  - anything else: `open(from, key)`.
## Names read as taps by weight, never an underline. Look-up only; no effect on the game.

## The start of a trait link's url, before the key.
const SCHEME := "trait:"
## The trait sheet's node name.
const SHEET_NAME := "TraitInfo"


## Every name that can be tapped: {shown label -> key}.
static func names() -> Dictionary:
	var out := {}
	for group in [Traits.DEFS, Traits.EARNED]:
		for key in group:
			out[Traits.label(str(key))] = str(key)
	out[Traits.label("wet_weather")] = "wet_weather"
	return out


## True for a key this knows (a DNA, a trait, the wet-weather player or Unicorn).
static func known(key: String) -> bool:
	return not PlayerDNA.parse_key(key).is_empty() or names().values().has(key)


## What the name says when hovered: the effect alone.
static func tip(key: String) -> String:
	var dna := PlayerDNA.sheet_lines(key)
	return str(dna[2]) if not dna.is_empty() else Traits.text(key)


## What earns a trait, in football words and exact thresholds; "" when nothing earns it.
static func earn_text(key: String) -> String:
	if Traits.EARNED.has(key):
		return str((Traits.EARNED[key] as Dictionary).get("earn", ""))
	if key == "wet_weather":
		return "Earned with Contested ball %d and kicking and handballing together %d or better." % [
				int(Traits.WET_WEATHER["contested_ball"]), int(Traits.WET_WEATHER["disposal"])]
	var d: Dictionary = Traits.DEFS.get(key, {})
	if d.has("max"):
		return "A player has it when %s is %d or lower." % [GameState.train_stat_label(str(d["stat"])), int(d["max"])]
	return ""


## The sheet's words, top to bottom: [title, kind, effect, rule lines...].
static func sheet_lines(key: String) -> Array:
	# A player's DNA: its name, "Football DNA, <tier>", how it plays in the director's words (PlayerDNA.WORDS).
	var dna := PlayerDNA.sheet_lines(key)
	if not dna.is_empty():
		return dna
	var out := [Traits.label(key)]
	# A weakness says so in words, not in BAD alone.
	out.append("Weakness" if Traits.is_bad(key) else "Trait")
	out.append(Traits.text(key))
	var e := earn_text(key)
	if e != "":
		out.append(e)
	return out


## BBCode for `text` with each trait name a bold tap, the rest escaped.
## `players` ({shown name -> id}, optional) makes his names bold taps to his profile too.
static func markup(text: String, players := {}, lit := {}) -> String:
	var ids := names()
	for k in players:
		ids[str(k)] = NameLink.SCHEME + str(players[k])
	var keys: Array = ids.keys()
	keys.sort_custom(func(a, b): return str(a).length() > str(b).length())
	var spans := []
	for k in keys:
		var key := str(k)
		var from := 0
		while key != "":
			var i := text.find(key, from)
			if i < 0:
				break
			from = i + key.length()
			var j := i + key.length()
			if (i > 0 and _letter(text[i - 1])) or (j < text.length() and _letter(text[j])):
				continue
			var free := true
			for s in spans:
				if i < int(s[1]) and j > int(s[0]):
					free = false
			if free:
				spans.append([i, j, str(ids[k])])
	spans.sort_custom(func(a, b): return int(a[0]) < int(b[0]))
	var out := ""
	var at := 0
	for s in spans:
		out += _escape(text.substr(at, int(s[0]) - at))
		var meta := str(s[2]) if str(s[2]).begins_with(NameLink.SCHEME) else SCHEME + str(s[2])
		var shown := text.substr(int(s[0]), int(s[1]) - int(s[0]))
		var inner := "[b]%s[/b]" % _escape(shown)
		# `lit` ({shown name -> colour}): only that name takes the state colour.
		if lit.has(shown):
			inner = "[color=#%s]%s[/color]" % [(lit[shown] as Color).to_html(false), inner]
		# A player id with [ or ] in it must not close the link early (F-062).
		out += "[url=%s]%s[/url]" % [NameLink.target(meta), inner]
		at = int(s[1])
	return out + _escape(text.substr(at))


## True for a letter.
static func _letter(ch: String) -> bool:
	return ch.to_lower() != ch.to_upper()


## t with its opening square brackets escaped for BBCode.
static func _escape(t: String) -> String:
	return t.replace("[", "[lb]")


## A wrapping line of `text` whose trait names explain themselves on a tap.
static func line(text: String, size: int, colour: Color, players := {}, lit := {}) -> RichTextLabel:
	var r := NameInk.rich(size, colour)
	r.text = markup(text, players, lit)
	r.set_meta("plain", text)
	r.set_meta("trait_link", true)
	NameLink.wire(r)
	return r


## Make a label that names one trait explain itself: a tooltip on hover, the
## sheet on a tap. A press that turns into a swipe does nothing, so it still
## scrolls the page.
static func tappable(c: Control, key: String) -> Control:
	c.set_meta("name_link_wired", true)
	c.set_meta("trait_key", key)
	c.mouse_filter = Control.MOUSE_FILTER_PASS
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.tooltip_text = tip(key)
	var down := [Vector2.INF]
	c.gui_input.connect(func(ev: InputEvent) -> void:
		if not (ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT):
			return
		var at: Vector2 = (ev as InputEventMouseButton).global_position
		if ev.is_pressed():
			down[0] = at
		elif down[0] != Vector2.INF and at.distance_to(down[0]) <= 12.0:
			down[0] = Vector2.INF
			open(c, key))
	return c


## Open the sheet over the screen `from` is on. Null for a name it does not know.
## One sheet at a time: opening another replaces it.
static func open(from: Node, key: String) -> Control:
	if not known(key) or from == null or not from.is_inside_tree():
		return null
	var host: Control = null
	var n: Node = from
	while n != null and not (n is Window):
		if n is Control:
			host = n
		n = n.get_parent()
	if host == null:
		return null
	for c in host.get_children():
		if c.name == SHEET_NAME:
			c.queue_free()
			c.name = "TraitInfoClosing"
	# A plain sheet: washed in its own colour there is no wash, and no line round it.
	var box := UiKit.modal_box(host, 480.0, 0.0, UiKit.PANEL)
	var face := (box["shell"] as Control).get_theme_stylebox("panel") as StyleBoxFlat
	face.set_border_width_all(0)
	face.set_corner_radius_all(0)   # the wash is painted square, so the foot's corners match the top's
	var overlay: Control = box["overlay"]
	overlay.name = SHEET_NAME
	overlay.set_meta("trait_link", true)
	UiKit.close_on_outside_tap(box)
	var rows := sheet_lines(key)
	# A weakness is named in BAD, a DNA in its tier's ink, any other trait in your club's.
	var dna := PlayerDNA.parse_key(key)
	var ink := UiKit.BAD if Traits.is_bad(key) else UiKit.AUTO_COLOUR
	if not dna.is_empty():
		ink = UiKit.DNA_TIER_INK.get(str(dna[1]), UiKit.MUTED)
	var said := UiParts.meaning(box["body"], str(rows[0]), str(rows[1]), rows.slice(2, 3), ink)
	(said[0] as Label).name = "TraitTitle"
	(said[2] as Label).name = "TraitEffect"
	for i in range(3, rows.size()):   # a paragraph each, at the same left edge
		var rule := UiKit.lbl(str(rows[i]), UiKit.BODY, UiKit.TEXT)
		rule.name = "TraitRule%d" % (i - 3)
		(box["body"] as Container).add_child(rule)
	var close := UiKit.btn("Close", UiKit.NAME)
	close.name = "TraitClose"
	close.pressed.connect(func() -> void: overlay.queue_free())
	UiParts.foot(box["footer"], null, [close], false)
	return overlay


## Back closes an open trait sheet before the screen sees it. True when it did.
static func close_open(scene: Node) -> bool:
	if scene == null:
		return false
	for c in scene.get_children():
		if c.name == SHEET_NAME and not c.is_queued_for_deletion():
			c.queue_free()
			return true
	return false
