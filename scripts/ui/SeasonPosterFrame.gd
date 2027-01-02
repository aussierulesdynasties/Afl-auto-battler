class_name SeasonPosterFrame
extends Control
## One season's poster on a page, at any size: the picture kept on this device, or the poster's own
## ground and words until it has been drawn (SeasonPoster), once, one poster at a time. Drawing takes a
## moment and the picture never changes, so it is kept in DIR under a name made from the page itself;
## a picture that is gone is only drawn again.

## The picture is there.
signal shown

## Where the pictures are kept, and how many: past that the ones longest untouched go.
const DIR := "user://season_posters/"
const KEEP := 80
## The look they were drawn in. Raise it when SeasonPoster draws them differently, and each is drawn again.
const LOOK := 7
## The light over a premiers' gold poster: how long one crossing takes, and how long until the next (s).
const CROSS := 1.7
const REST := 4.5

## The frame whose poster is being drawn now: one that left the screen halfway no longer counts.
static var drawer: SeasonPosterFrame
## The frame that goes before the others while it has no picture: the one opened large.
static var first: SeasonPosterFrame

## The page (Almanac.season_entry).
var entry := {}
## Its picture once it has one.
var picture: Texture2D
## The picture is made no wider than this (px, 0: as drawn): a row of small ones keeps small ones.
var most_wide := 0


func _init(e: Dictionary, w := 0.0, px_wide := 0) -> void:
	entry = e
	most_wide = px_wide
	custom_minimum_size = Vector2(w, w * SeasonPoster.SIZE.y / SeasonPoster.SIZE.x)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	clip_contents = true


func _ready() -> void:
	set_process(SeasonPoster.can())


## Waits until it is on the screen and no other is being drawn, then finds its picture or draws it.
func _process(_delta: float) -> void:
	if is_instance_valid(first) and first != self and first.picture == null and first.is_visible_in_tree():
		return
	if is_instance_valid(drawer) or not is_visible_in_tree() or not get_viewport_rect().intersects(get_global_rect()):
		return
	set_process(false)
	_find()


func _find() -> void:
	var img := _kept()
	if img == null:
		drawer = self
		# The page it stands on comes up first.
		await get_tree().create_timer(0.05).timeout
		var poster := SeasonPoster.new()
		add_child(poster)
		await poster.draw_page(entry)
		drawer = null
		img = poster.picture.get_image() if poster.picture != null else null
		poster.queue_free()
		if img == null:
			return
		_keep(img)
	_show(img)


## The picture at the size this frame needs it.
func _show(img: Image) -> void:
	if most_wide > 0 and img.get_width() > most_wide:
		img.resize(most_wide, roundi(most_wide * float(SeasonPoster.SIZE.y) / SeasonPoster.SIZE.x), Image.INTERPOLATE_LANCZOS)
	img.generate_mipmaps()
	picture = ImageTexture.create_from_image(img)
	if SeasonPoster.ending(entry) == "flag":
		_gleam()
	queue_redraw()
	shown.emit()


## Light crosses the premiers' gold now and then, as on a card turned in the hand (director, 2027-01-02).
## Nothing moves with reduced motion on, and nothing is drawn again between two crossings.
func _gleam() -> void:
	var shine := ShaderMaterial.new()
	shine.shader = preload("res://scripts/ui/foil_shine.gdshader")
	shine.set_shader_parameter("at", -0.35)
	material = shine
	if not UiKit.motion_on():
		return
	var t := create_tween().set_loops()
	t.tween_interval(0.4)
	t.tween_property(shine, "shader_parameter/at", 1.35, CROSS).from(-0.35)
	t.tween_interval(REST)


## The name its picture is kept under: another season, or the same one told another way, has another.
static func file(e: Dictionary) -> String:
	var told := [LOOK]
	for key in ["club", "year", "ladder", "of", "w", "l", "d", "finals_tag", "flag", "runner_up"]:
		told.append(str(e.get(key, "")))
	told.append(JSON.stringify(e.get(SeasonPosters.KEY, {})))
	return DIR + "|".join(told.map(func(t): return str(t))).md5_text() + ".webp"


func _kept() -> Image:
	var path := file(entry)
	if not FileAccess.file_exists(path):
		return null
	var img := Image.new()
	return img if img.load_webp_from_buffer(FileAccess.get_file_as_bytes(path)) == OK else null


func _keep(img: Image) -> void:
	DirAccess.make_dir_recursive_absolute(DIR)
	img.save_webp(file(entry), true, 0.9)
	var all := Array(DirAccess.get_files_at(DIR))
	if all.size() > KEEP:
		all.sort_custom(func(a, b): return FileAccess.get_modified_time(DIR + a) < FileAccess.get_modified_time(DIR + b))
		for f in all.slice(0, all.size() - KEEP):
			DirAccess.remove_absolute(DIR + str(f))


func _draw() -> void:
	var all := Rect2(Vector2.ZERO, size)
	if picture != null:
		draw_texture_rect(picture, all, false)
		return
	draw_rect(all, SeasonPoster.ground_colour(str(entry.get("club", "")),
			float(SeasonPoster.ENDS[SeasonPoster.ending(entry)]["colour"])).darkened(0.45))
	var said := SeasonPoster.painted(entry)
	var px := 100
	var wide := SeasonPoster.PAINT.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	px = int(px * minf(size.x * 0.9 / wide, size.y * 0.2 / px))
	draw_string(SeasonPoster.PAINT, Vector2(0.0, size.y * 0.72), said, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, Color(1, 1, 1, 0.55))


## How tall and wide a poster stands in `room`, whole.
static func fit(room: Vector2) -> Vector2:
	var whole := Vector2(SeasonPoster.SIZE)
	return whole * minf(room.x / whole.x, room.y / whole.y)
