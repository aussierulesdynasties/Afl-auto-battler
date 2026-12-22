extends Control
## Club Forge (ARD-M7-009): the main menu's creative destination.
## Create a player (ARD-M7-008): a prospect the coach shapes - position,
## height, play style, strengths, foot, number and look - and can bring into a
## new career, where he enters the first National Draft like anyone else. His
## OVR, POT, club and pick are never chosen here.
## Create a club: a club from a real football place - its name, ground,
## colours and guernsey - that joins a new career as an extra club and drafts
## its list in the League Draft like everyone else (ClubForge).
## Both are kept in settings, outside any career (GameState.forge_player and
## forge_club), and brought in from New career.

## The positions a forged player can take, with their names.
const ROLES := [["FWD", "Forward"], ["MID", "Midfield"], ["DEF", "Defence"], ["RUCK", "Ruck"]]
## Each play style's name.
const STYLE_LABELS := {
	"key_forward": "Key forward", "small_forward": "Small forward", "defensive_forward": "Defensive forward",
	"leading_forward": "Leading forward", "inside": "Inside midfielder", "outside": "Outside runner",
	"tagger": "Tagger", "playmaker": "Playmaker", "key_defender": "Key defender", "rebounder": "Small defender",
	"lockdown": "Lockdown defender", "interceptor": "Interceptor", "tap_ruck": "Tap ruck", "mobile_ruck": "Mobile ruck",
}
## Each strength or weakness's name.
const TRAIT_LABELS := {
	"marking": "Marking", "kicking": "Kicking", "goalkicking": "Goalkicking", "contested": "Contested ball",
	"pressure": "Pressure", "reading": "Reading the play", "running": "Running", "vision": "Vision",
	"ruckwork": "Ruckwork",
}
## Each hair style's name.
const HAIR_LABELS := {
	"bald": "Bald", "buzz": "Buzz cut", "short_crop": "Short crop", "crew": "Crew cut", "swept_back": "Swept back",
	"mullet": "Mullet", "curly_short": "Short curls", "afro": "Afro", "long": "Long", "tied_back": "Tied back",
	"dreadlocks": "Dreadlocks", "short_spikes": "Short spikes", "quiff": "Quiff", "slicked_side": "Slicked side part",
	"tight_curls": "Tight curls", "shaggy": "Shaggy", "surfer": "Surfer", "faux_hawk": "Faux hawk",
	"undercut": "Undercut", "shoulder_length": "Shoulder length",
}
## Each beard's name.
const BEARD_LABELS := {
	"clean": "Clean shaven", "stubble_light": "Light stubble", "stubble_heavy": "Heavy stubble",
	"moustache": "Moustache", "short_beard": "Short beard", "full_beard": "Full beard", "goatee": "Goatee",
	"beard_moustache": "Beard and moustache",
}
## The bandaging and tattoo levels.
const LEVEL_LABELS := [["0", "None"], ["1", "Light"], ["2", "Heavy"]]
## The states a forged club can come from.
const STATES := [["VIC", "Victoria"], ["SA", "South Australia"], ["WA", "Western Australia"],
		["NSW", "New South Wales"], ["QLD", "Queensland"], ["TAS", "Tasmania"], ["ACT", "ACT"],
		["NT", "Northern Territory"]]
## Each guernsey design's name.
const DESIGN_LABELS := {
	"plain": "Plain", "stripes": "Stripes", "hoops": "Hoops", "sash": "Sash", "yoke": "Yoke",
	"band": "Chest band", "chevrons": "Chevrons", "panels": "Panels", "chevron": "V", "sides": "Side panels",
	"tiers": "Tiers", "shoulders": "Shoulders",
}

## The page's column.
var _root: VBoxContainer
## The player being made.
var _spec := {}
## The club being made.
var _club := {}
## The state the club form lists places from.
var _club_state := "VIC"
## The open form: "", "player" or "club".
var _form := ""   # "", "player" or "club"
## The line that says why a save was refused.
var _problem: Label
## The page's scroll.
var _scroll: ScrollContainer
## The form the scroll was built for.
var _scroll_form := ""
## The view width at the last build.
var _built_width := 0.0


## The looks the figures don't draw yet stay off the form until they do.
const SHOW_UNDRAWN_LOOKS := false

## Builds the page frame, loads the saved player and rebuilds on a resize.
func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	UiKit.apply_insets(margin, 12)
	add_child(margin)
	_root = UiKit.vbox(UiKit.Space.ROOM)
	margin.add_child(_root)
	_spec = GameState.forge_player()
	get_viewport().size_changed.connect(_on_resize)
	_build()


## Rebuilds, unless only a phone keyboard changed the height.
func _on_resize() -> void:
	# A phone keyboard shrinks the height only; rebuilding would drop the field.
	if not UiKit.keyboard_resize(self, _built_width):
		_build()


## Back closes the form first, then leaves the Forge.
func handle_back() -> bool:
	if _form != "":
		_form = ""
		_spec = GameState.forge_player()
		_club = GameState.forge_club()
		_build()
		return true
	return false


## Builds the page: the player or club form, or both home cards (side by side on a wide view),
## keeping the scroll place on the same form.
func _build() -> void:
	if not is_inside_tree():
		return
	# A pick rebuilds the form; keep the thumb where it was on the same form.
	_built_width = UiKit.view_width(self)
	var keep := UiKit.scroll_place(_scroll) if is_instance_valid(_scroll) and _scroll_form == _form else 0
	UiKit.clear(_root)
	_root.add_child(UiKit.top_bar("Club Forge", true, null, func(): return handle_back()))
	var body := UiKit.vbox(UiKit.GAP)
	body.name = "ForgeBody"
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if _form == "player":
		_player_form(body)
	elif _form == "club":
		_club_form(body)
	elif ScreenLayout.wide_view(UiKit.view_width(self), UiKit.view_height(self), 760.0):
		# A wide screen: your player and your club side by side, not two
		# bars stretched across the page (director: no full-width bars on PC).
		var cols := UiKit.hbox(UiKit.Space.APART)
		cols.name = "ForgeHomeColumns"
		body.add_child(cols)
		for half in [_home, _club_home]:
			var col := UiKit.vbox(UiKit.GAP)
			col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cols.add_child(col)
			half.call(col)
	else:
		_home(body)
		_club_home(body)
	_scroll = UiKit.scroll(body)
	_scroll_form = _form
	if _form == "club":
		_root.add_child(_club_workspace(_scroll))
	elif _form == "player":
		_root.add_child(_player_workspace(_scroll))
	else:
		_root.add_child(_scroll)
	if keep > 0:
		UiKit.restore_scroll(_scroll, keep)


## The player card: a button to create one, or the saved player with Edit and Remove.
func _home(body: VBoxContainer) -> void:
	body.add_child(_heading("Your player"))
	var saved := GameState.forge_player()
	if saved.is_empty():
		var none := UiKit.lbl("Create a prospect and bring him into a new career. He enters the first National Draft like any other kid: where he goes, and what he becomes, is up to the clubs and to him.",
				UiKit.BODY, UiKit.MUTED)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(none)
		var make := UiKit.btn("Create a player", UiKit.NAME, true)
		make.name = "ForgeCreatePlayer"
		make.custom_minimum_size.y = 48
		make.pressed.connect(func():
			_spec = _default_spec()
			_form = "player"
			_build())
		body.add_child(make)
		return
	var who := UiKit.lbl("%s %s" % [saved["first"], saved["last"]], UiKit.H1, UiKit.TEXT, true)
	who.name = "ForgePlayerName"
	body.add_child(who)
	var bits := PackedStringArray([STYLE_LABELS.get(str(saved.get("style", "")), _role_label(str(saved["role"]))),
			"%d cm" % int(saved["height_cm"]), "%s foot" % ("Left" if str(saved.get("foot", "R")) == "L" else "Right")])
	var line := UiKit.lbl(" · ".join(bits), UiKit.BODY, UiKit.MUTED)
	line.name = "ForgePlayerLine"
	body.add_child(line)
	var dna := _dna_words(saved.get("dna", []))
	if dna != "":
		var dl := UiKit.lbl(dna, UiKit.BODY, UiKit.MUTED)
		dl.name = "ForgePlayerDNA"
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(dl)
	var note := UiKit.lbl("Bring him into a career from New career.", UiKit.SMALL, UiKit.MUTED)
	body.add_child(note)
	body.add_child(UiKit.spacer(UiKit.GAP))
	var edit := UiKit.btn("Edit", UiKit.NAME)
	edit.name = "ForgeEditPlayer"
	edit.custom_minimum_size.y = 44
	edit.pressed.connect(func():
		_spec = saved.duplicate(true)
		_form = "player"
		_build())
	body.add_child(edit)
	var drop := UiKit.btn("Remove", UiKit.NAME)
	drop.name = "ForgeRemovePlayer"
	drop.flat = true
	drop.custom_minimum_size.y = 44
	drop.pressed.connect(func():
		GameState.set_forge_player({})
		_build())
	body.add_child(drop)


## Create a player: the prospect himself above the form (PlayerPreview: the 3D footballer
## the oval draws), front on and from behind, with his name and what he plays, changing
## as you build him.
## Beside the form on a wide screen.
func _player_workspace(form: ScrollContainer) -> Control:
	var wide := ScreenLayout.wide_view(UiKit.view_width(self), UiKit.view_height(self), 760.0)
	# The player you are making is the page's hero on a big screen.
	var big := wide and UiKit.view_width(self) >= 1100.0
	# The 3D footballer, only in a build with the 3D view (the itch builds leave it out until 3D 1.0).
	var preview: PlayerPreview = null
	if GameState.three_d_in_build():
		preview = PlayerPreview.new()
		preview.name = "ForgePlayerPreview"
		preview.spec = _spec
		# On a phone tall enough that his hair reads at a glance (the 3D footballer, ruling 2.76).
		preview.custom_minimum_size = Vector2(420, 530) if big else (Vector2(260, 330) if wide else Vector2(190, 240))
	var name_l := UiKit.lbl("", UiKit.H1 if wide else UiKit.H2, UiKit.TEXT, true)
	name_l.name = "ForgePlayerPreviewName"
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var line := UiKit.lbl("", UiKit.SMALL, UiKit.MUTED)
	line.name = "ForgePlayerPreviewLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ppv = {"name": name_l, "line": line}
	_refresh_player_preview()
	var out: BoxContainer
	if wide:
		out = UiKit.hbox(UiKit.Space.WIDE)
		var side := UiKit.vbox(UiKit.Space.ROOM)
		side.name = "ForgePlayerPanel"
		side.custom_minimum_size.x = 420 if big else 260
		if preview != null:
			side.add_child(preview)
		side.add_child(name_l)
		side.add_child(line)
		out.add_child(side)
	else:
		out = UiKit.vbox(UiKit.GAP)
		var strip := UiKit.hbox(UiKit.Space.ROOM)
		strip.name = "ForgePlayerPanel"
		if preview != null:
			strip.add_child(preview)
		var words := UiKit.vbox(UiKit.Space.SLIM)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_child(name_l)
		words.add_child(line)
		strip.add_child(words)
		out.add_child(strip)
	out.add_child(form)
	out.size_flags_vertical = Control.SIZE_EXPAND_FILL
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return out


## Keeps the player preview current while the player form is open.
func _process(_delta: float) -> void:
	if _form == "player":
		_refresh_player_preview()


## Updates the preview's name and its style and height line.
func _refresh_player_preview() -> void:
	var name_l = _ppv.get("name")
	if name_l == null or not is_instance_valid(name_l):
		return
	var full := ("%s %s" % [str(_spec.get("first", "")).strip_edges(), str(_spec.get("last", "")).strip_edges()]).strip_edges()
	(name_l as Label).text = full if full != "" else "Your player"
	var bits := PackedStringArray([STYLE_LABELS.get(str(_spec.get("style", "")), _role_label(str(_spec.get("role", "MID")))),
			"%d\u00a0cm" % int(_spec.get("height_cm", 184))])   # never "cm" alone on a line
	if int(_spec.get("number_pref", 0)) > 0:
		bits.append("No.\u00a0%d" % int(_spec["number_pref"]))   # never "No." alone at a line's end
	(_ppv["line"] as Label).text = " · ".join(bits)


## A blank player: a midfielder, 184 cm, right foot, with a default look.
func _default_spec() -> Dictionary:
	return {"first": "", "last": "", "nickname": "", "role": "MID", "role2": "", "height_cm": 184,
			"style": "", "strengths": [], "weaknesses": [], "dna": [], "foot": "R", "number_pref": 0, "fav_club": "",
			"look": {"skin": 1, "hair": 1, "hair_style": "short_crop", "beard": "clean", "socks": "tall",
					"headband": false, "bandage": 0, "tattoos": []}}


## The player form: name, positions, height, play style, strengths and weaknesses, foot, number,
## favourite club, look, and Save (blocked until he has a weakness).
func _player_form(body: VBoxContainer) -> void:
	var cols := 2 if UiKit.view_width(self) < 520.0 else 4
	# A player saved before the Forge had DNA has none yet.
	if not _spec.get("dna") is Array:
		_spec["dna"] = []
	body.add_child(_heading("Name"))
	var first := UiKit.search_field(str(_spec["first"]), "First name")
	first.name = "ForgeFirst"
	first.clear_button_enabled = false
	first.text_changed.connect(func(t): _spec["first"] = t)
	body.add_child(first)
	var last := UiKit.search_field(str(_spec["last"]), "Last name")
	last.name = "ForgeLast"
	last.clear_button_enabled = false
	last.text_changed.connect(func(t): _spec["last"] = t)
	body.add_child(last)
	var nick := UiKit.search_field(str(_spec.get("nickname", "")), "Nickname (optional)")
	nick.name = "ForgeNickname"
	nick.clear_button_enabled = false
	nick.text_changed.connect(func(t): _spec["nickname"] = t)
	body.add_child(nick)

	body.add_child(_heading("Position"))
	body.add_child(UiKit.choice_grid("ForgeRole", ROLES, str(_spec["role"]), cols, func(k):
		_spec["role"] = k
		if str(_spec["role2"]) == k:
			_spec["role2"] = ""
		_spec["style"] = ""
		var band: Array = Prospects.CUSTOM_HEIGHT[k]
		_spec["height_cm"] = clampi(int(_spec["height_cm"]), int(band[0]), int(band[1]))
		_drop_ruckwork()
		_drop_dna()
		_build()))
	var second := [["", "None"]]
	for r in ROLES:
		if str(r[0]) != str(_spec["role"]):
			second.append(r)
	body.add_child(_sub("Second position"))
	body.add_child(UiKit.choice_grid("ForgeRole2", second, str(_spec["role2"]), cols, func(k):
		_spec["role2"] = k
		_drop_ruckwork()
		_drop_dna()
		_build()))

	body.add_child(_sub("Height"))
	# 191 cm makes a key forward or key defender, whose DNA differ: crossing it redraws the DNA picks.
	body.add_child(_stepper("ForgeHeight", "height_cm", "%d cm", Prospects.CUSTOM_HEIGHT[str(_spec["role"])], "",
			func(before: int):
				var was := PlayerDNA.forge_choices(str(_spec["role"]), str(_spec["role2"]), float(before))
				if was != PlayerDNA.forge_choices(str(_spec["role"]), str(_spec["role2"]), float(_spec["height_cm"])):
					_drop_dna()
					_build()))

	body.add_child(_heading("Play style"))
	var styles := [["", "None"]]
	for k in Prospects.CUSTOM_STYLES[str(_spec["role"])]:
		styles.append([k, STYLE_LABELS[k]])
	body.add_child(UiKit.choice_grid("ForgeStyle", styles, str(_spec["style"]), cols, func(k): _spec["style"] = k))
	body.add_child(_sub("Strengths (up to two)"))
	body.add_child(_toggles("ForgeStrength", "strengths", "weaknesses", cols))
	body.add_child(_sub("Weakness (one, and a second if you like)"))
	body.add_child(_toggles("ForgeWeakness", "weaknesses", "strengths", cols))
	body.add_child(_sub("Dominant foot"))
	body.add_child(UiKit.choice_grid("ForgeFoot", [["R", "Right"], ["L", "Left"]], str(_spec["foot"]), 2,
			func(k): _spec["foot"] = k))
	body.add_child(_sub("Preferred number (if it's free)"))
	body.add_child(_stepper("ForgeNumber", "number_pref", "%d", [0, 99], "Any"))
	# FL-005: the club he followed as a kid. Flavour only; nothing reads it.
	body.add_child(_sub("Favourite club growing up"))
	var fav := UiKit.option()
	fav.name = "ForgeFavClub"
	fav.custom_minimum_size.y = 44
	var codes := [""]
	fav.add_item("Not recorded")
	var named := []
	for code in TradeRequests.CLUB_STATES:
		if str(code) != "TAS":
			named.append([GameDB.club_name(str(code)), str(code)])
	named.sort()
	for n in named:
		fav.add_item(str(n[0]))
		codes.append(str(n[1]))
	fav.select(maxi(0, codes.find(str(_spec.get("fav_club", "")))))
	fav.item_selected.connect(func(i: int): _spec["fav_club"] = codes[i])
	body.add_child(fav)

	_dna_form(body)

	body.add_child(_heading("Look"))
	var look: Dictionary = _spec["look"]
	# A cut folded into its twin (Appearance.HAIR_RETIRED) shows as that twin.
	look["hair_style"] = Appearance.HAIR_RETIRED.get(str(look["hair_style"]), look["hair_style"])
	body.add_child(_sub("Skin tone"))
	body.add_child(_swatches("ForgeSkin", Appearance.SKIN, look, "skin"))
	body.add_child(_sub("Hair colour"))
	body.add_child(_swatches("ForgeHairColour", Appearance.HAIR, look, "hair"))
	body.add_child(_sub("Hair"))
	body.add_child(UiKit.choice_grid("ForgeHair", _pairs(Appearance.HAIR_STYLES, HAIR_LABELS), str(look["hair_style"]), cols,
			func(k): look["hair_style"] = k))
	# Facial hair, socks, headband, bandaging and tattoos come back here once
	# the figures draw them: a control that changes nothing reads as broken
	# (director's bug report, 2026-10-09). Saved looks keep their values.
	if SHOW_UNDRAWN_LOOKS:
		body.add_child(_sub("Facial hair"))
		body.add_child(UiKit.choice_grid("ForgeBeard", _pairs(Appearance.BEARDS, BEARD_LABELS), str(look["beard"]), cols,
				func(k): look["beard"] = k))
		body.add_child(_sub("Socks"))
		body.add_child(UiKit.choice_grid("ForgeSocks", [["tall", "Tall"], ["short", "Short"]], str(look["socks"]), 2,
				func(k): look["socks"] = k))
		body.add_child(_sub("Headband"))
		body.add_child(UiKit.choice_grid("ForgeHeadband", [["off", "Off"], ["on", "On"]], "on" if bool(look["headband"]) else "off", 2,
				func(k): look["headband"] = k == "on"))
		# No freckles or scars: the director's call, unnecessary detail.
		for f in [["bandage", "Bandaging", LEVEL_LABELS]]:
			body.add_child(_sub(str(f[1])))
			var key := str(f[0])
			body.add_child(UiKit.choice_grid("Forge_" + key, f[2], str(int(look.get(key, 0))), 3,
					func(k): look[key] = int(k)))
		body.add_child(_sub("Tattoos"))
		var ink := "0" if (look["tattoos"] as Array).is_empty() else ("1" if (look["tattoos"] as Array).size() == 1 else "2")
		body.add_child(UiKit.choice_grid("ForgeTattoos", LEVEL_LABELS, ink, 3, func(k):
			var n := {"0": 0, "1": 1, "2": 3}[k] as int
			var tats := []
			for i in n:
				tats.append({"place": Appearance.TATTOO_PLACES[i * 2 % Appearance.TATTOO_PLACES.size()], "design": "design_%d" % (i + 1)})
			look["tattoos"] = tats))

	body.add_child(UiKit.spacer(UiKit.Space.ROOM))
	_problem = UiKit.lbl("", UiKit.SMALL, UiKit.BAD)
	_problem.name = "ForgeProblem"
	_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problem.visible = false
	body.add_child(_problem)
	var save := UiKit.btn("Save player", UiKit.NAME, true)
	save.name = "ForgeSavePlayer"
	save.custom_minimum_size.y = 48
	save.pressed.connect(_on_save)
	# T8.Q12: Save stays blocked until he has his one compulsory weakness, and
	# (director, 21 Dec 2026: "He must pick one") at least one Football DNA.
	var no_weak := (_spec["weaknesses"] as Array).is_empty()
	var no_dna := (_spec["dna"] as Array).is_empty()
	save.disabled = no_weak or no_dna
	if no_weak:
		var need := UiKit.lbl("Pick one weakness to save him.", UiKit.SMALL, UiKit.MUTED)
		need.name = "ForgeNeedWeakness"
		need.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(need)
	if no_dna:
		var need_dna := UiKit.lbl("Pick one Football DNA to save him.", UiKit.SMALL, UiKit.MUTED)
		need_dna.name = "ForgeNeedDNA"
		need_dna.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(need_dna)
	body.add_child(save)


## Saves the player and closes the form, or shows why he cannot be saved.
func _on_save() -> void:
	var why := Prospects.forge_problem(_spec)
	if why != "":
		_problem.text = why
		_problem.visible = true
		return
	GameState.set_forge_player(_spec)
	_form = ""
	_build()


## A section heading with a 2 px rule above it (director, 2026-10-13,
## readability: sections feel distinct). Forging a club, the rule is the club's
## own most vivid colour that shows on the page; a player, or a colour that
## would read as BAD or the primary action, gets a quiet TEXT rule.
func _heading(text: String, club := false) -> Control:
	var v := UiKit.vbox(UiKit.Space.TIGHT)
	v.add_child(UiKit.spacer(UiKit.Space.ROOM))
	var rule := ColorRect.new()
	rule.name = "SectionRule"
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rule.color = Color(UiKit.TEXT, 0.4)
	if club and _club is Dictionary and _club.has("kit"):
		var best := 0.0
		for c in _kit_colours():
			var col: Color = c
			var warm := col.h < 0.09 or col.h > 0.96
			if not warm and col.s > best and col.s > 0.3 and UiKit.contrast(col, UiKit.BG) >= 3.0:
				best = col.s
				rule.color = col
	v.add_child(rule)
	v.add_child(UiKit.lbl(text, UiKit.H2, UiKit.TEXT, true))
	return v


## A small muted line.
func _sub(text: String) -> Label:
	return UiKit.lbl(text, UiKit.SMALL, UiKit.MUTED)


## A position's name.
func _role_label(role: String) -> String:
	for r in ROLES:
		if str(r[0]) == role:
			return str(r[1])
	return role


## Each key with its label, the key itself when it has none.
func _pairs(keys: Array, labels: Dictionary) -> Array:
	var out := []
	for k in keys:
		out.append([k, labels.get(k, k)])
	return out


## − value + for a number in [lo, hi]; `zero_label` names 0 when 0 means "none".
## `changed` (optional) is called with the value before each step.
func _stepper(node_name: String, key: String, fmt: String, band: Array, zero_label := "", changed := Callable()) -> Control:
	var h := UiKit.hbox(UiKit.GAP)
	h.name = node_name
	var value := UiKit.lbl("", UiKit.BODY, UiKit.TEXT, true)
	value.name = node_name + "Value"
	value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var show := func():
		var v := int(_spec[key])
		value.text = zero_label if v == 0 and zero_label != "" else fmt % v
	for d in [-1, 1]:
		var b := UiKit.btn("−" if d < 0 else "+", UiKit.HEADING)
		b.name = node_name + ("Down" if d < 0 else "Up")
		b.custom_minimum_size = Vector2(56, 44)
		b.pressed.connect(func():
			var before := int(_spec[key])
			_spec[key] = clampi(before + d, int(band[0]), int(band[1]))
			show.call()
			if changed.is_valid():
				changed.call(before))
		if d < 0:
			h.add_child(b)
			h.add_child(value)
		else:
			h.add_child(b)
	show.call()
	return h


## Ruckwork belongs to a ruck: once neither position is RUCK its toggle is
## hidden, so a pick of it is dropped rather than left counting unseen.
func _drop_ruckwork() -> void:
	if str(_spec["role"]) == "RUCK" or str(_spec["role2"]) == "RUCK":
		return
	for key in ["strengths", "weaknesses"]:
		(_spec[key] as Array).erase("ruckwork")


## Drops any Football DNA his positions and height no longer allow (PlayerDNA.forge_choices).
func _drop_dna() -> void:
	var can := PlayerDNA.forge_choices(str(_spec["role"]), str(_spec["role2"]), float(_spec["height_cm"]))
	var keep: Array = []
	for d in _spec.get("dna", []):
		if can.has(str(d)):
			keep.append(str(d))
	_spec["dna"] = keep


## Football DNA (director, 21 Dec 2026: "He picks up to 4, dormant", "He must pick one", Tagger pickable): one
## row per DNA his positions can hold. Each row shows what the DNA makes him do (the director's own words,
## PlayerDNA.WORDS) and the rating its tier would boost (PlayerDNA.BOOSTS, his ladder +2\u00a0Bronze to +10\u00a0Legend);
## the lines above them say what every pick costs and how it starts. Never which is better.
func _dna_form(body: VBoxContainer) -> void:
	var mine: Array = _spec["dna"]
	body.add_child(_heading("Football DNA"))
	for words in ["Pick one to four. He tries each one more often.",
			"Every pick starts dormant: no boost yet.",
			"Each pick fills one of his four DNA places."]:
		var l := UiKit.lbl(words, UiKit.SMALL, UiKit.TEXT)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(l)
	var count := UiKit.lbl("%d of %d picked" % [mine.size(), PlayerDNA.MOST], UiKit.SMALL, UiKit.MUTED)
	count.name = "ForgeDNACount"
	body.add_child(count)
	var list := UiKit.vbox(UiKit.Space.ROOM)
	list.name = "ForgeDNA"
	body.add_child(list)
	for d in PlayerDNA.forge_choices(str(_spec["role"]), str(_spec["role2"]), float(_spec["height_cm"])):
		var row := UiKit.vbox(UiKit.Space.TIGHT)
		row.name = "ForgeDNARow_" + str(d).replace(" ", "")
		var on := mine.has(d)
		var b := UiKit.btn(str(d), UiKit.BODY)
		b.name = "ForgeDNA_" + str(d).replace(" ", "")
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		UiKit.paint_choice(b, on)
		# Four picked: the rest wait until one comes off.
		b.disabled = not on and mine.size() >= PlayerDNA.MOST
		b.pressed.connect(func():
			if mine.has(d):
				mine.erase(d)
			elif mine.size() < PlayerDNA.MOST:
				mine.append(d)
			_build())
		row.add_child(b)
		var does := UiKit.lbl(str((PlayerDNA.WORDS[d] as Array)[0]), UiKit.SMALL, UiKit.TEXT)
		does.name = row.name + "_Does"
		does.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(does)
		var size := "Once active, boosts %s: +2\u00a0Bronze to +10\u00a0Legend." % _and_list(PlayerDNA.BOOSTS[d])
		if d == "Tagger":
			# The one DNA that works on an opponent (docs/DNA.md, "The Tagger": "Your ladder, flipped").
			size = "Once active, boosts Pressure: +2\u00a0Bronze to +10\u00a0Legend. Takes as much off his man's skills."
		var boost := UiKit.lbl(size, UiKit.SMALL, UiKit.MUTED)
		boost.name = row.name + "_Boost"
		boost.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(boost)
		list.add_child(row)


## "Kicking, Handballing and Vision".
static func _and_list(words: Array) -> String:
	if words.size() <= 1:
		return "".join(words)
	return "%s and %s" % [", ".join(words.slice(0, words.size() - 1)), words[-1]]


## His picked Football DNA as the home card shows it: "Contested Bull, dormant · Engine, dormant"; "" for none.
static func _dna_words(names: Variant) -> String:
	if not names is Array:
		return ""
	var bits := PackedStringArray()
	for d in PlayerDNA.forge_dna(names):
		bits.append(PlayerDNA.label(d))
	return " · ".join(bits)


## Up to two of the traits, never one already picked on the other side.
func _toggles(node_name: String, key: String, other: String, cols: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = node_name
	grid.columns = cols
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for k in Prospects.CUSTOM_TRAITS:
		if k == "ruckwork" and str(_spec["role"]) != "RUCK" and str(_spec["role2"]) != "RUCK":
			continue
		var b := UiKit.btn(TRAIT_LABELS[k], UiKit.SECONDARY)
		b.name = "%s_%s" % [node_name, k]
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		UiKit.paint_choice(b, (_spec[key] as Array).has(k))
		b.pressed.connect(func():
			var mine: Array = _spec[key]
			if mine.has(k):
				mine.erase(k)
			elif mine.size() < 2 and not (_spec[other] as Array).has(k):
				mine.append(k)
			_build())
		grid.add_child(b)
	return grid


## A row of colour swatches; the chosen one outlined.
func _swatches(node_name: String, colours: Array, look: Dictionary, key: String) -> HBoxContainer:
	var h := UiKit.hbox(UiKit.Space.CLOSE)
	h.name = node_name
	for i in colours.size():
		var b := Button.new()
		b.name = "%s_%d" % [node_name, i]
		b.custom_minimum_size = Vector2(44, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var on := int(look.get(key, 0)) == i
		var sb := UiKit.style(colours[i], 0, UiKit.RADIUS, UiKit.TEXT if on else Color.TRANSPARENT)
		if on:
			sb.set_border_width_all(3)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func():
			look[key] = i
			_build())
		h.add_child(b)
	return h


# ---------------------------------------------------------------------------
# Create a club
# ---------------------------------------------------------------------------
## The abbreviation last suggested from a place.
var _auto_code := ""
## True once the coach picks a colour or design, so a place no longer sets them.
var _kit_touched := false
## The colours section.
var _colour_box: VBoxContainer
## The guernsey design section.
var _kit_box: VBoxContainer
## The live preview's crest and words.
var _pv := {}
## The player preview's name and line labels.
var _ppv := {}
## The director's flow (2026-10-07): name the club, pick the design, then
## pick a colour (the brush) and tap the part of the guernsey to paint.
var _brush := ""
## The club colour each guernsey part takes.
const PART_KEY := {"body": "primary", "pattern": "secondary", "trim": "accent"}
## Each guernsey part's name.
const PART_LABEL := {"body": "Main colour", "pattern": "Pattern colour", "trim": "Trim colour"}


## The club card: a button to create one, or the saved club with Edit and Remove.
func _club_home(body: VBoxContainer) -> void:
	body.add_child(_heading("Your club", true))
	var saved := GameState.forge_club()
	if saved.is_empty():
		var none := UiKit.lbl("Make a club from a real football place: its name, its ground, its colours and its guernsey. It joins a new career as an extra club and drafts its list in the League Draft like everyone else.",
				UiKit.BODY, UiKit.MUTED)
		none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		body.add_child(none)
		var make := UiKit.btn("Create a club", UiKit.NAME)
		make.name = "ForgeCreateClub"
		make.custom_minimum_size.y = 48
		make.pressed.connect(func():
			_club = _default_club()
			_club_state = "VIC"
			_auto_code = ""
			_kit_touched = false
			_form = "club"
			_build())
		body.add_child(make)
		return
	var head := UiKit.hbox(UiKit.Space.ROOM)
	head.add_child(UiKit.colour_marker(_club_colours(saved), 30.0, str(saved.get("design", "plain")), str(saved.get("code", ""))))
	var title := UiKit.lbl(str(saved.get("name", "")), UiKit.H1, UiKit.TEXT, true)
	title.name = "ForgeClubTitle"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.add_child(title)
	body.add_child(head)
	var loc := ClubForge.location(str(saved.get("location", "")))
	var ground := str(saved.get("ground", "")) if str(saved.get("ground", "")) != "" else str(loc.get("ground", ""))
	var line := UiKit.lbl(" · ".join(PackedStringArray([str(saved.get("short", "")), str(saved.get("code", "")), ground])),
			UiKit.BODY, UiKit.MUTED)
	line.name = "ForgeClubLine"
	body.add_child(line)
	body.add_child(UiKit.lbl("Bring it into a career from New career.", UiKit.SMALL, UiKit.MUTED))
	body.add_child(UiKit.spacer(UiKit.GAP))
	var edit := UiKit.btn("Edit club", UiKit.BODY)
	edit.name = "ForgeEditClub"
	edit.custom_minimum_size.y = 44
	edit.pressed.connect(func():
		_club = saved.duplicate(true)
		_club_state = str(loc.get("state", "VIC"))
		_auto_code = ""
		_kit_touched = true
		_form = "club"
		_build())
	body.add_child(edit)
	var drop := UiKit.btn("Remove", UiKit.BODY)
	drop.name = "ForgeRemoveClub"
	drop.flat = true
	drop.custom_minimum_size.y = 44
	drop.pressed.connect(func():
		GameState.set_forge_club({})
		_build())
	body.add_child(drop)


## A blank club in navy, white and gold, plain design.
func _default_club() -> Dictionary:
	return {"name": "", "short": "", "code": "", "location": "", "ground": "",
			"primary": ClubForge.palette_hex("navy"), "secondary": ClubForge.palette_hex("white"),
			"accent": ClubForge.palette_hex("gold"), "design": "plain", "kit": "p/s/a"}


## The club form: state, place and ground, names, guernsey design and colours.
func _club_form(body: VBoxContainer) -> void:
	body.add_child(_heading("Home", true))
	var home := GridContainer.new()
	home.name = "ForgeHome"
	home.columns = 1 if UiKit.view_width(self) < 520.0 else 3
	home.add_theme_constant_override("h_separation", UiKit.GAP)
	home.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	body.add_child(home)
	var state := UiKit.option()
	state.name = "ForgeState"
	for s in STATES:
		state.add_item(str(s[1]))
		state.set_item_metadata(state.item_count - 1, str(s[0]))
		if str(s[0]) == _club_state:
			state.select(state.item_count - 1)
	state.item_selected.connect(func(i: int):
		_club_state = str(state.get_item_metadata(i))
		_build())
	home.add_child(state)
	var place := UiKit.option()
	place.name = "ForgePlace"
	place.add_item("Choose a place")
	place.set_item_metadata(0, "")
	for loc in ClubForge.locations():
		if str(loc.get("state", "")) == _club_state:
			place.add_item(str(loc["place"]))
			place.set_item_metadata(place.item_count - 1, str(loc["id"]))
			if str(loc["id"]) == str(_club["location"]):
				place.select(place.item_count - 1)
	place.item_selected.connect(func(i: int):
		var id := str(place.get_item_metadata(i))
		if id != "":
			_pick_place(id))
	home.add_child(place)
	var here := ClubForge.location(str(_club["location"]))
	if not here.is_empty():
		var grounds := ClubForge.grounds(here)
		var ground := UiKit.option()
		ground.name = "ForgeGround"
		for g in grounds:
			ground.add_item(str(g))
			if str(g) == str(_club["ground"]):
				ground.select(ground.item_count - 1)
		ground.disabled = grounds.size() < 2
		ground.item_selected.connect(func(i: int):
			_club["ground"] = grounds[i]
			_refresh_preview())
		home.add_child(ground)

	body.add_child(_heading("Name", true))
	body.add_child(_field("ForgeClubName", "name", "Club name", ClubForge.NAME_MAX))
	body.add_child(_field("ForgeClubNickname", "short", "Nickname, like the Magpies", ClubForge.SHORT_MAX))
	body.add_child(_field("ForgeClubCode", "code", "Abbreviation, like COL", 4))

	_one_colour_each()
	body.add_child(_heading("Guernsey", true))
	_kit_box = UiKit.vbox(UiKit.Space.CLOSE)
	_kit_box.name = "ForgeKit"
	body.add_child(_kit_box)
	_rebuild_kit()
	body.add_child(_heading("Colours", true))
	_colour_box = UiKit.vbox(UiKit.GAP)
	_colour_box.name = "ForgeColours"
	body.add_child(_colour_box)
	_rebuild_paint()
	body.add_child(UiKit.spacer(UiKit.Space.ROOM))


## The club as it will look, kept in view while the form scrolls: beside it
## on a wide screen, above it on a phone. Save sits with it, so it is always
## one tap away.
func _club_workspace(form: ScrollContainer) -> Control:
	var wide := ScreenLayout.wide_view(UiKit.view_width(self), UiKit.view_height(self), 760.0)
	var crest := GuernseyCrest.make(Color.WHITE, Color.WHITE, Color.WHITE, "plain", "", 200.0 if wide else 84.0)
	crest.name = "ForgePreview"
	var name_l := UiKit.lbl("", UiKit.H1 if wide else UiKit.H2, UiKit.TEXT, true)
	name_l.name = "ForgePreviewName"
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var line := UiKit.lbl("", UiKit.SMALL, UiKit.MUTED)
	line.name = "ForgePreviewLine"
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problem = UiKit.lbl("", UiKit.SMALL, UiKit.BAD)
	_problem.name = "ForgeProblem"
	_problem.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_problem.visible = false
	var save := UiKit.btn("Save club", UiKit.NAME, true)
	save.name = "ForgeSaveClub"
	save.custom_minimum_size = Vector2(120, 48)
	save.pressed.connect(_on_save_club)
	_pv = {"crest": crest, "name": name_l, "line": line}
	var out: BoxContainer
	if wide:
		out = UiKit.hbox(UiKit.Space.WIDE)
		var side := UiKit.vbox(UiKit.Space.ROOM)
		side.name = "ForgePreviewPanel"
		side.custom_minimum_size.x = 260
		var centre := CenterContainer.new()
		centre.mouse_filter = Control.MOUSE_FILTER_IGNORE
		centre.add_child(crest)
		side.add_child(centre)
		_paintable(crest)
		side.add_child(_sub("Pick a colour, then tap the part of the guernsey to paint it."))
		side.add_child(name_l)
		side.add_child(line)
		side.add_child(UiKit.spacer(UiKit.Space.CLOSE))
		side.add_child(_problem)
		side.add_child(save)
		out.add_child(side)
		out.add_child(form)
	else:
		out = UiKit.vbox(UiKit.GAP)
		var strip := UiKit.hbox(UiKit.Space.ROOM)
		strip.name = "ForgePreviewPanel"
		strip.add_child(crest)
		# Save sits under the name, not beside it, so the name keeps the
		# strip's full width and stays on one line on a 390 px phone.
		var words := UiKit.vbox(UiKit.Space.SLIM)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_child(name_l)
		words.add_child(line)
		words.add_child(UiKit.spacer(UiKit.Space.TIGHT))
		save.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		words.add_child(save)
		strip.add_child(words)
		out.add_child(strip)
		out.add_child(_problem)
		out.add_child(form)
	out.size_flags_vertical = Control.SIZE_EXPAND_FILL
	out.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refresh_preview()
	return out


## Updates the club preview's crest, paintable guernsey, name and line, and hides the problem line.
func _refresh_preview() -> void:
	var crest = _pv.get("crest")
	if crest == null or not is_instance_valid(crest):
		return
	var cols := _kit_colours()
	crest.primary = cols[0]
	crest.secondary = cols[1]
	crest.accent = cols[2]
	crest.design = str(_club["design"])
	crest.code = str(_club["code"]).strip_edges()
	crest.queue_redraw()
	var canvas = _pv.get("paint")
	if canvas != null and is_instance_valid(canvas):
		canvas.primary = cols[0]
		canvas.secondary = cols[1]
		canvas.accent = cols[2]
		canvas.design = str(_club["design"])
		canvas.code = crest.code
		canvas.queue_redraw()
	var name := str(_club["name"]).strip_edges()
	(_pv["name"] as Label).text = name if name != "" else "Your club"
	var bits := PackedStringArray()
	for key in ["short", "code", "ground"]:
		var v := str(_club.get(key, "")).strip_edges()
		if v != "":
			bits.append(v)
	(_pv["line"] as Label).text = " · ".join(bits) if not bits.is_empty() else "Choose a place to start"
	if is_instance_valid(_problem):
		_problem.visible = false


## The guernsey's colours in the order the crest draws them: the guernsey,
## its pattern, the trim.
func _kit_colours() -> Array:
	var kit := str(_club["kit"]).split("/")
	var by := {"p": _club["primary"], "s": _club["secondary"], "a": _club["accent"]}
	var out := []
	for i in range(3):
		var t := str(kit[i]) if i < kit.size() else "psa"[i]
		out.append(Color.from_string(str(by.get(t, "#FFFFFF")), Color.WHITE))
	return out


## The paint flow keeps the club's colours in guernsey order - main,
## pattern, trim - so painting a part is painting one colour.
func _one_colour_each() -> void:
	var cols := _kit_colours()
	_club["primary"] = "#" + (cols[0] as Color).to_html(false).to_upper()
	_club["secondary"] = "#" + (cols[1] as Color).to_html(false).to_upper()
	_club["accent"] = "#" + (cols[2] as Color).to_html(false).to_upper()
	_club["kit"] = "p/s/a"


## A guernsey you paint: the part under the pointer is outlined; a click or
## tap paints it with the chosen colour.
func _paintable(c: GuernseyCrest) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	c.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseMotion:
			var part := c.part_at((ev as InputEventMouseMotion).position)
			if part == "pattern" and str(_club["design"]) == "plain":
				part = ""
			if part != c.highlight:
				c.highlight = part
				c.queue_redraw()
		elif ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed \
				and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			var part := c.part_at((ev as InputEventMouseButton).position)
			if part != "":
				_paint_part(part)
				c.accept_event())
	c.mouse_exited.connect(func():
		c.highlight = ""
		c.queue_redraw())


## Paints a guernsey part with the brush (none on a plain design's pattern), or asks for a colour first.
func _paint_part(part: String) -> void:
	if part == "pattern" and str(_club["design"]) == "plain":
		return
	if _brush == "":
		_problem.text = "Pick a colour first, then tap the guernsey."
		_problem.visible = true
		return
	_club[PART_KEY[part]] = _brush
	_kit_touched = true
	_rebuild_kit()
	_rebuild_paint()
	_refresh_preview()


## The palette (the colour you paint with, outlined), a guernsey to paint on
## a phone (on a wide screen the preview beside the form is it), and what
## each part wears, each also a tap target.
func _rebuild_paint() -> void:
	if not is_instance_valid(_colour_box):
		return
	UiKit.clear(_colour_box)
	var wide := ScreenLayout.wide_view(UiKit.view_width(self), UiKit.view_height(self), 760.0)
	var grid := GridContainer.new()
	grid.name = "ForgePalette"
	var room := UiKit.view_width(self) - 40.0 - (280.0 if wide else 0.0)
	grid.columns = clampi(int((room + 6.0) / 50.0), 4, 15)
	grid.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	grid.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for c in ClubForge.PALETTE:
		var hex := str(c[2])
		var on := _brush.to_lower() == hex.to_lower()
		var b := Button.new()
		b.name = "ForgeColour_" + str(c[0])
		b.tooltip_text = str(c[1])
		b.custom_minimum_size = Vector2(44, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		var sb := UiKit.style(Color.html(hex), 0, UiKit.RADIUS, UiKit.TEXT if on else Color(UiKit.TEXT, 0.18))
		sb.set_border_width_all(3 if on else 1)
		for st in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(st, sb)
		b.pressed.connect(func():
			_brush = hex
			if is_instance_valid(_problem):
				_problem.visible = false
			_rebuild_paint())
		grid.add_child(b)
	_colour_box.add_child(grid)
	var brush_name := _colour_name(_brush, "")
	_colour_box.add_child(_sub(("Painting with %s: tap the part of the guernsey to colour it." % brush_name)
			if brush_name != "" else "Pick a colour, then tap the part of the guernsey to colour it."))
	if not wide:
		var cols := _kit_colours()
		var canvas := GuernseyCrest.make(cols[0], cols[1], cols[2], str(_club["design"]),
				str(_club["code"]).strip_edges(), 200.0)
		canvas.name = "ForgePaint"
		_paintable(canvas)
		_pv["paint"] = canvas
		var centre := CenterContainer.new()
		centre.add_child(canvas)
		_colour_box.add_child(centre)
	var parts := GridContainer.new()
	parts.name = "ForgeParts"
	parts.columns = 1 if UiKit.view_width(self) < 520.0 else 3
	parts.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	parts.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	for part in ["body", "pattern", "trim"]:
		if part == "pattern" and str(_club["design"]) == "plain":
			continue
		var key: String = PART_KEY[part]
		var b := _swatch_button("ForgePart_" + part, str(PART_LABEL[part]), _colour_name(str(_club[key]), "Colour"),
				Color.from_string(str(_club[key]), Color.WHITE), false)
		b.pressed.connect(_paint_part.bind(part))
		parts.add_child(b)
	_colour_box.add_child(parts)


## The design, shown as the guernsey itself in the club's colours, then which
## colour is the guernsey and which the pattern.
func _rebuild_kit() -> void:
	if not is_instance_valid(_kit_box):
		return
	UiKit.clear(_kit_box)
	var narrow := UiKit.view_width(self) < 520.0
	var designs := GridContainer.new()
	designs.name = "ForgeDesign"
	designs.columns = 4 if narrow else 6
	designs.add_theme_constant_override("h_separation", UiKit.Space.CLOSE)
	designs.add_theme_constant_override("v_separation", UiKit.Space.CLOSE)
	var cols := _kit_colours()
	for d in ClubForge.DESIGNS:
		var b := Button.new()
		b.name = "ForgeDesign_" + str(d)
		b.tooltip_text = str(DESIGN_LABELS.get(d, d))
		b.custom_minimum_size = Vector2(0, 78)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		UiKit.paint_choice(b, str(_club["design"]) == str(d))
		var face := UiKit.vbox(UiKit.Space.SLIM)
		face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		face.alignment = BoxContainer.ALIGNMENT_CENTER
		var centre := CenterContainer.new()
		centre.add_child(GuernseyCrest.make(cols[0], cols[1], cols[2], str(d), "", 44.0))
		face.add_child(centre)
		var label := UiKit.lbl(str(DESIGN_LABELS.get(d, d)), UiKit.SMALL, UiKit.MUTED)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		face.add_child(label)
		_ignore_mouse(face)
		b.add_child(face)
		b.pressed.connect(func():
			_club["design"] = str(d)
			_kit_touched = true
			_rebuild_kit()
			_rebuild_paint()
			_refresh_preview())
		designs.add_child(b)
	_kit_box.add_child(designs)


## A choice that carries its colour: a swatch, then its words.
func _swatch_button(node_name: String, title: String, colour_name: String, colour: Color, on: bool) -> Button:
	var b := Button.new()
	b.name = node_name
	b.custom_minimum_size = Vector2(0, 48 if title != "" else 44)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	UiKit.paint_choice(b, on)
	var face := UiKit.hbox(UiKit.GAP)
	face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	face.add_theme_constant_override("separation", UiKit.GAP)
	var pad := Control.new()
	pad.custom_minimum_size.x = 2
	face.add_child(pad)
	var chip := Panel.new()
	chip.custom_minimum_size = Vector2(22, 22)
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := UiKit.style(colour, 0, 4, Color(UiKit.TEXT, 0.35))
	sb.set_border_width_all(1)
	chip.add_theme_stylebox_override("panel", sb)
	face.add_child(chip)
	var words := UiKit.vbox(0)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if title != "":
		words.add_child(UiKit.lbl(title, UiKit.SMALL, UiKit.MUTED))
	words.add_child(UiKit.ellipsis(colour_name, UiKit.SECONDARY, UiKit.TEXT if on else UiKit.MUTED, on))
	face.add_child(words)
	_ignore_mouse(face)
	b.add_child(face)
	return b


## Lets touches pass through n and everything under it.
func _ignore_mouse(n: Node) -> void:
	if n is Control:
		(n as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in n.get_children():
		_ignore_mouse(c)


## A place fills in what the coach hasn't made his own: the name (while it is
## still the last place's), the abbreviation (while it is still the one we
## suggested), the ground, and - until a colour or design is picked - the
## place's traditional colours and pattern from the library.
func _pick_place(id: String) -> void:
	var before := ClubForge.location(str(_club["location"]))
	var loc := ClubForge.location(id)
	var name := str(_club["name"]).strip_edges()
	if name == "" or name == str(before.get("place", "")):
		_club["name"] = str(loc.get("place", ""))
	var code := str(_club["code"]).strip_edges()
	if code == "" or code == _auto_code:
		_auto_code = _suggest_code(str(loc.get("place", "")))
		_club["code"] = _auto_code
	_club["location"] = id
	_club["ground"] = str(loc.get("ground", ""))
	if not _kit_touched:
		_club.merge(ClubForge.preset(loc), true)
	_build()


## Initials for a place of two or more words (Port Melbourne: PM), else its
## first three letters (Norwood: NOR).
func _suggest_code(place: String) -> String:
	var words := place.replace("-", " ").split(" ", false)
	var out := ""
	if words.size() >= 2:
		for w in words:
			out += w.left(1)
	else:
		out = place.left(3)
	return out.to_upper().left(4)


## Sets the guernsey's colour order, filling the third with the unused colour.
func _set_kit(kit: Array) -> void:
	for t in ["p", "s", "a"]:
		if not kit.slice(0, 2).has(t):
			kit[2] = t
	_club["kit"] = "/".join(kit.slice(0, 3))
	_kit_touched = true


## Saves the club and closes the form, or shows why it cannot be saved.
func _on_save_club() -> void:
	var why := ClubForge.club_problem(_club)
	if why != "":
		_problem.text = why
		_problem.visible = true
		return
	GameState.set_forge_club(_club)
	_form = ""
	_build()


## A text field for one club key, capitals for the abbreviation, refreshing the preview.
func _field(node_name: String, key: String, placeholder: String, longest: int) -> LineEdit:
	var f := UiKit.search_field(str(_club[key]), placeholder)
	f.name = node_name
	f.clear_button_enabled = false
	f.max_length = longest
	f.text_changed.connect(func(t: String):
		if key == "code":
			var up := t.to_upper()
			if up != t:
				f.text = up
				f.caret_column = up.length()
			t = up
		_club[key] = t
		_refresh_preview())
	return f


## A palette colour's name, or fallback.
func _colour_name(hex: String, fallback: String) -> String:
	for c in ClubForge.PALETTE:
		if str(c[2]).to_lower() == hex.to_lower():
			return str(c[1])
	return fallback


## A club's three colours, white where unset.
func _club_colours(spec: Dictionary) -> Array:
	var out := []
	for key in ["primary", "secondary", "accent"]:
		out.append(Color.from_string(str(spec.get(key, "")), Color.WHITE))
	return out
