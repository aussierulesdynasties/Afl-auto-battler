class_name NavIcons
extends RefCounted
## The icon above each word on the hub's foot (row V7; director 2026-11-04:
## "one icon with its word on each button of the hub's navigation row", AI-assisted
## candidates the director passes or rejects). Line icons on the same 24-unit grid
## and stroke as the event-card chips (StakeIcons), drawn in the word's ink.

## The shapes. Lucide 0.460.0 (ISC; assets/ui/icons/LICENSE-lucide.txt) where
## Lucide has the thing and it reads at 20 px; the rest drawn for this game.
const SHAPES := {
	# Lucide, as drawn.
	"trophy": '<path d="M6 9H4.5a2.5 2.5 0 0 1 0-5H6" /> <path d="M18 9h1.5a2.5 2.5 0 0 0 0-5H18" /> <path d="M4 22h16" /> <path d="M10 14.66V17c0 .55-.47.98-.97 1.21C7.85 18.75 7 20.24 7 22" /> <path d="M14 14.66V17c0 .55.47.98.97 1.21C16.15 18.75 17 20.24 17 22" /> <path d="M18 2H6v7a6 6 0 0 0 12 0V2Z" />',
	"arrow-left-from-line": '<path d="m9 6-6 6 6 6" /> <path d="M3 12h14" /> <path d="M21 19V5" />',
	"user-round": '<circle cx="12" cy="8" r="5" /> <path d="M20 21a8 8 0 0 0-16 0" />',
	# Drawn for this game on the same grid: Lucide's own dumbbell and chevrons
	# clog or shrink at 20 px, so these are simpler or bigger versions.
	# A dumbbell side on: the bar, a tall plate and a collar at each end.
	"dumbbell": '<path d="M8 12h8" /> <rect x="4" y="4" width="4" height="16" rx="1" /> <rect x="16" y="4" width="4" height="16" rx="1" /> <path d="M1.5 9v6" /> <path d="M22.5 9v6" />',
	# Two chevrons the full height of the grid.
	"chevrons-right": '<path d="m4 20 8-8-8-8" /> <path d="m12 20 8-8-8-8" />',
	# A whistle: the mouthpiece, the round chamber and the pea (a dot) inside it.
	"whistle": '<path d="M8.5 7H21a1 1 0 0 1 1 1v4a1 1 0 0 1-1 1h-6.3A7.5 7.5 0 1 1 8.5 7z" /> <circle cx="8.5" cy="14.5" r=".8" />',
	# A table from above with the people round it.
	"table": '<circle cx="12" cy="12" r="4.5" /> <circle cx="12" cy="3" r="1.6" /> <circle cx="19.8" cy="7.5" r="1.6" /> <circle cx="19.8" cy="16.5" r="1.6" /> <circle cx="12" cy="21" r="1.6" /> <circle cx="4.2" cy="16.5" r="1.6" /> <circle cx="4.2" cy="7.5" r="1.6" />',
}

## Each word on the foot -> its icon, as the director chose them on 2026-12-06.
## A button's words start with the key ("Coaching · 2", "Sim to Round 1").
const ICONS := {
	"Training": "dumbbell",
	"My list": "user-round",
	"Coaching": "whistle",
	"Inner Circle": "table",
	"Sim": "chevrons-right",
	"Season review": "trophy",
	"Main menu": "arrow-left-from-line",
}

## My list is your club's guernsey (director 2026-12-06: "have the player
## wearing the guernsey of the chosen club", then "remove the head"): the club's
## own guernsey, the one the ladder shows (UiKit.club_marker), filling the grid.
const WEARS_GUERNSEY := "user-round"

## The guernseys drawn so far, by club and size.
static var _dressed := {}


## The icon name for a button's words, or "" when the word has none.
static func name_for(words: String) -> String:
	for key in ICONS:
		if words.begins_with(str(key)):
			return str(ICONS[key])
	return ""


## The icon for a button's words, `px` square in `ink`, or null for a word with
## none. My list is your club's guernsey when there is a club and a `holder`
## (the button) to draw it under.
static func texture(words: String, px: int, ink: Color, holder: Node = null) -> Texture2D:
	var name := name_for(words)
	if name == "":
		return null
	var club := UiKit.my_club()
	if name == WEARS_GUERNSEY and holder != null and GameDB.clubs.has(club):
		return _guernsey(holder, px, club)
	return StakeIcons.draw("nav:" + name, str(SHAPES[name]), px, ink)


## `club`'s guernsey. It is a shader, so it is drawn once in a small picture under
## `holder` at the guernsey picture's own size (256 px, so nothing is lost drawing
## it), then shrunk to the icon's size and kept, so the next screen has it at once.
static func _guernsey(holder: Node, px: int, club: String) -> Texture2D:
	# The icon is `px` layout units; a phone draws each unit as several real pixels
	# (three on a 1170-pixel-wide phone), so the picture is made at the real size.
	var real := maxi(px, roundi(px * _pixels_per_unit()))
	var key := "%s|%d" % [club, real]
	if _dressed.has(key):
		return _dressed[key]
	var s := maxi(BAKE, real * 2)
	var vp := SubViewport.new()
	vp.name = "NavGuernsey"
	vp.size = Vector2i(s, s)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# club_marker draws the guernsey 2 px smaller than asked (the old flag's frame).
	var shirt := UiKit.club_marker(club, s + 2.0)
	shirt.name = "NavShirt"
	# No club code on the chest: at 20 px it would be a smudge (the ladder drops it under 32).
	shirt.code = ""
	shirt.size = Vector2(s, s)
	vp.add_child(shirt)
	holder.add_child(vp)
	_keep(vp, holder, key, real)
	return vp.get_texture()


## The size the guernsey is drawn at before it is shrunk: its picture's own size.
const BAKE := 256


## Real pixels per layout unit in the game's window (ScreenLayout sets its layout size).
static func _pixels_per_unit() -> float:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return 1.0
	var units := tree.root.content_scale_size
	if units.x <= 0:
		return 1.0
	return float(tree.root.size.x) / float(units.x)


## Once the picture has been drawn, keeps it as an ordinary texture exactly `px`
## real pixels square (so the button draws it pixel for pixel), puts it on the button and frees
## the picture. Without a renderer (headless tests) there is nothing to keep: the
## live picture stays.
static func _keep(vp: SubViewport, holder: Node, key: String, px: int) -> void:
	# Headless (the tests) draws nothing, and asking for the picture only logs an error.
	if DisplayServer.get_name() == "headless":
		return
	var tree := Engine.get_main_loop() as SceneTree
	var guard := 0
	while is_instance_valid(vp) and not vp.is_inside_tree() and guard < 600:
		await tree.process_frame
		guard += 1
	if not is_instance_valid(vp) or not vp.is_inside_tree():
		return
	for i in range(3):
		await tree.process_frame
	if not is_instance_valid(vp):
		return
	var img := vp.get_texture().get_image()
	if img == null or img.is_empty() or img.is_invisible():
		return
	img.convert(Image.FORMAT_RGBA8)
	# Drawn over a see-through picture, each edge pixel's colour comes out already
	# darkened by its own transparency, and the button darkens it again: the white
	# trim on the sides broke into dots. Undo the first darkening.
	var data := img.get_data()
	for i in range(0, data.size(), 4):
		var a := data[i + 3]
		if a > 0 and a < 255:
			for c in range(3):
				data[i + c] = mini(255, roundi(data[i + c] * 255.0 / a))
	img.set_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, data)
	# The see-through pixels take their neighbours' colour so the shrink blends
	# the edge into the trim, not into black; then one high-quality shrink.
	img.fix_alpha_edges()
	img.resize(px, px, Image.INTERPOLATE_LANCZOS)
	var tex := ImageTexture.create_from_image(img)
	_dressed[key] = tex
	if is_instance_valid(holder) and holder is Button and (holder as Button).icon == vp.get_texture():
		(holder as Button).icon = tex
	vp.queue_free()
