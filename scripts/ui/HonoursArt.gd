class_name HonoursArt
extends RefCounted
## The honours artwork (premiership cup and flag, medals, trophies), read only
## through assets/honours/honours.json - never a hard-coded path. Each honour
## can carry a mask (R = the club's primary colour, G = its secondary) that
## the manifest's tint shader applies, and the flag a box its year is set in.
## Until an honour has art, its name stands in for the picture.
##
##   {"version": 1, "shader": "honours_tint.gdshader",
##    "uniforms": {"mask": "mask_tex", "primary": "primary", "secondary": "secondary"},
##    "honours": {"premiership_flag": {"png": "...", "mask": "...", "year_box": [x, y, w, h],
##                                     "size": [512, 512], "base_y": 470}, ...}}
##
## Paths are relative to assets/honours/; "mask", "year_box", "base_y",
## "shader" and "uniforms" are optional. Every picture is a square with the
## piece centred; a standing piece (cup, flag, statuette) gives "base_y", the
## pixel row its foot sits on, so a shelf stands them on one line. Medals
## have none and are centred.

## The folder the honours pictures and their manifest are in.
const DIR := "res://assets/honours/"
## The manifest file listing each honour's picture.
const MANIFEST := DIR + "honours.json"

## The guernsey in an award's frame (frame()), as a share of its height.
const FRAMED := 0.74
## The plain guernsey that keeps the winner's place: slate, which no club wears.
const UNNAMED := Color("343e4e")

## The shadow under a standing piece runs on to its picture's edge and stops there in a
## straight cut: drawn with this it has faded out before it gets that far. Only the shadow (it
## is painted pure black) is touched.
const FADE := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float shadow = 1.0 - step(0.012, max(c.r, max(c.g, c.b)));
	float keep = smoothstep(0.0, 0.2, min(UV.x, 1.0 - UV.x)) * smoothstep(0.0, 0.05, 1.0 - UV.y);
	c.a *= mix(1.0, keep, shadow);
	COLOR = c * COLOR;
}
"""

static var _manifest = null
## The fade's one material, and the tint shader with the same fade, made as first asked for.
static var _fade_mat: ShaderMaterial
static var _tint_fade: Shader


## The manifest, read once and kept; empty when the file is missing or not a dictionary.
static func manifest() -> Dictionary:
	if _manifest == null:
		_manifest = {}
		if FileAccess.file_exists(MANIFEST):
			var parsed = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
			if parsed is Dictionary:
				_manifest = parsed
	return _manifest


## Forget the cached manifest (tests, or art arriving mid-run).
static func reload() -> void:
	_manifest = null


## The manifest's entry for honour id; empty when none.
static func entry(id: String) -> Dictionary:
	var e = (manifest().get("honours", {}) as Dictionary).get(id, {})
	return e if e is Dictionary else {}


## The honour's picture, if the manifest has one that loads.
static func texture(id: String) -> Texture2D:
	var png := str(entry(id).get("png", ""))
	if png == "" or not ResourceLoader.exists(DIR + png):
		return null
	return load(DIR + png) as Texture2D


## True when honour id has a picture.
static func has_art(id: String) -> bool:
	return texture(id) != null


## The honour at `height` pixels, in `club`'s colours, with `year` in the
## flag's year box. Without art, `name` stands in, at the same size.
static func view(id: String, height: float, club: String, year: int, name: String) -> Control:
	var tex := texture(id)
	if tex == null:
		return _stand_in(id, height, name)
	var e := entry(id)
	var scale := height / float(maxi(1, tex.get_height()))
	var art := TextureRect.new()
	art.name = "Art_" + id
	art.texture = tex
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	# 512 px art drawn at 96: the mipmaps keep it from shimmering.
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var size := Vector2(round(tex.get_width() * scale), height)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.material = _tint(e, club)
	if art.material == null and e.has("base_y"):
		art.material = _faded()
	var box: Array = e.get("year_box", [])
	if year > 0 and box.size() == 4:
		var year_px := maxi(8, int(float(box[3]) * scale * 0.7))
		var y := UiKit.lbl(str(year), year_px, UiKit.TEXT, true)
		y.name = "Year"
		y.autowrap_mode = TextServer.AUTOWRAP_OFF
		y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		y.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		y.position = Vector2(float(box[0]), float(box[1])) * scale
		y.size = Vector2(float(box[2]), float(box[3])) * scale
		y.mouse_filter = Control.MOUSE_FILTER_IGNORE
		art.add_child(y)
	# A standing piece's foot goes on the bottom edge (the shelf line); the
	# transparent margin under it hangs below, unseen.
	var slot := Control.new()
	slot.name = "Honour_" + id
	slot.custom_minimum_size = size
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art.size = size
	if e.has("base_y"):
		art.position.y = (float(tex.get_height()) - float(e["base_y"])) * scale
	slot.add_child(art)
	return slot


## An award with no picture of its own: a frame, `side` px high, round its winner's guernsey
## (`hung`, FRAMED of its height). Until he is named a plain dark one keeps the place.
static func frame(side: float, hung: Control = null) -> Control:
	var f := Frame.new(side)
	var g := hung if hung != null else UiKit.colour_marker([UNNAMED], roundf(side * FRAMED))
	if hung == null:
		g.name = "Waiting"
	f.add_child(g)
	g.size = g.custom_minimum_size
	g.position = ((f.custom_minimum_size - g.size) * 0.5).round()
	return f


## The tint for a masked honour, or null to show it as drawn.
static func _tint(e: Dictionary, club: String) -> Material:
	var mask_png := str(e.get("mask", ""))
	var shader_path := DIR + str(manifest().get("shader", ""))
	if mask_png == "" or not ResourceLoader.exists(DIR + mask_png) \
			or not ResourceLoader.exists(shader_path) or club == "":
		return null
	var u: Dictionary = manifest().get("uniforms", {})
	var colours := GameDB.club_colours(club)
	var m := ShaderMaterial.new()
	m.shader = _tinted_fade(load(shader_path)) if e.has("base_y") else load(shader_path)
	m.set_shader_parameter(str(u.get("mask", "mask_tex")), load(DIR + mask_png))
	m.set_shader_parameter(str(u.get("primary", "primary")), colours[0])
	m.set_shader_parameter(str(u.get("secondary", "secondary")), colours[1])
	return m


## The material a standing piece is drawn with as painted: its shadow fades out at the sides.
static func _faded() -> ShaderMaterial:
	if _fade_mat == null:
		_fade_mat = ShaderMaterial.new()
		var sh := Shader.new()
		sh.code = FADE
		_fade_mat.shader = sh
	return _fade_mat


## The tint shader with FADE's fade on the picture's shadow: the same words with the picture's
## alpha (`art.a`) faded where it is painted black.
static func _tinted_fade(tint: Shader) -> Shader:
	if _tint_fade == null:
		_tint_fade = Shader.new()
		_tint_fade.code = tint.code.replace("vec2 m = texture(mask_tex, UV).rg;", """vec2 m = texture(mask_tex, UV).rg;
	float shadow = 1.0 - step(0.012, max(art.r, max(art.g, art.b)));
	float keep = smoothstep(0.0, 0.2, min(UV.x, 1.0 - UV.x)) * smoothstep(0.0, 0.05, 1.0 - UV.y);
	art.a *= mix(1.0, keep, shadow);""")
	return _tint_fade


## The honour's name in the picture's place: a square of quiet type.
static func _stand_in(id: String, height: float, name: String) -> Control:
	var l := UiKit.lbl(name, UiKit.SECONDARY if height < 160.0 else UiKit.HEADING, UiKit.TEXT, true)
	l.name = "StandIn_" + id
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.custom_minimum_size = Vector2(height * (0.75 if id == "premiership_flag" else 1.0), height)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## A thin dark timber frame with a gold bead round a deep mount, its shadow on the wall behind it, as a
## club room hangs a guernsey.
class Frame extends Control:
	## Its width and its timber, as shares of its height.
	const WIDE := 0.86
	const TIMBER := 0.028
	## How far its shadow falls, as a share of its height, and in how many steps it fades.
	const FALL := 0.05
	const SOFT := 8
	## The mount: near black at the edge, lit behind the guernsey.
	const MOUNT := Color("14181f")
	const LIT_MOUNT := Color("343b46")
	## The timber where the light falls and in its own shade, and the bead.
	const LIT := Color("8a5f3a")
	const WOOD := Color("6b4527")
	const SHADE := Color("422a17")
	const BEAD := Color("d0aa5f")

	## A frame `side` px high.
	func _init(side: float) -> void:
		name = "Frame"
		custom_minimum_size = Vector2(roundf(side * WIDE), roundf(side))
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	## Four mitred lengths of timber, the bead inside them, and the mount.
	func _draw() -> void:
		var w := custom_minimum_size.x
		var h := custom_minimum_size.y
		var t := maxf(3.0, roundf(h * TIMBER))
		for i in SOFT:
			var out := h * FALL * (1.0 - float(i) / SOFT)
			draw_rect(Rect2(-out * 0.5, h * FALL * 0.5 - out * 0.3, w + out, h + out * 0.6), Color(0.0, 0.0, 0.0, 0.075))
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(w, 0), Vector2(w - t, t), Vector2(t, t)]), LIT)
		draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(t, t), Vector2(t, h - t), Vector2(0, h)]), WOOD)
		draw_colored_polygon(PackedVector2Array([Vector2(w, 0), Vector2(w, h), Vector2(w - t, h - t), Vector2(w - t, t)]), WOOD)
		draw_colored_polygon(PackedVector2Array([Vector2(0, h), Vector2(t, h - t), Vector2(w - t, h - t), Vector2(w, h)]), SHADE)
		var bead := maxf(1.0, roundf(h * 0.008))
		draw_rect(Rect2(t, t, w - 2.0 * t, h - 2.0 * t), BEAD)
		var mount := Rect2(t + bead, t + bead, w - 2.0 * (t + bead), h - 2.0 * (t + bead))
		draw_rect(mount, MOUNT)
		# The light on it: four corners in the dark, the middle lit.
		var c := mount.get_center()
		var ring := PackedVector2Array([mount.position, Vector2(mount.end.x, mount.position.y), mount.end, Vector2(mount.position.x, mount.end.y)])
		for i in 4:
			draw_polygon(PackedVector2Array([ring[i], ring[(i + 1) % 4], c]), PackedColorArray([MOUNT, MOUNT, LIT_MOUNT]))
