class_name Oval3DMirror
extends Node
## What a ground's wet paving and its front glass mirror (director, 2026-12-08: "build the reflection pass"; Marvel's
## open items E1 and D6). The Mobile renderer has no screen reflections, so the scene is drawn again:
## - Wet paving: rain leaves a film of water on flat paving, and the film mirrors what stands on it (the columns, the
##   glass, the sign). The square is drawn a second time, at half size, by a camera that is the match camera turned
##   upside down under the paving; the stands' shader (oval3d_stand.gdshader `mirror`) shows that picture in the film,
##   by the water's own share for the angle it is seen at. It runs only while it rains and the camera stands outside
##   under the open sky, above the paving: never inside the bowl, so never during play at Marvel (whose roof is shut
##   in the rain).
## - Front glass: one wide picture of what faces the glass (the sky, the towers over the square), taken from the glass
##   looking out each time the light changes, not every frame; the glass (`facing`) shows the part of it each pane's
##   mirrored ray points at.

## The flat paving that mirrors when wet, by ground: its height in the model's own metres
## (Marvel: tools/grounds/marvel/landmarks.py PLAZA_Z, the south plaza before Stadium Square).
const PAVING := {"marvel": 8.6}
## The front glass, by ground, in the model's own frame (as it loads, before GroundModels.fit_transform): where its
## picture is taken from (just outside the glass, at its mid height, looking straight out from the model's middle),
## and how far from there the glass that shows it reaches. Marvel: Stadium Square's leaning glass
## (tools/grounds/marvel/landmarks.py: the front's middle, SQ_C, 2 m out from the glass at 21 m up).
const GLASS := {"marvel": [Vector3(31.0, 21.0, 147.5), 110.0]}
## The mirror's picture against the match's, a side.
const SCALE := 0.5
## The glass's picture: 134 degrees across, 100 up and down.
const FACING_SIZE := Vector2i(2048, 1024)
const FACING_FOV := 100.0
## The match film's own layer (Oval3D._film): the film redraws the whole picture, so these cameras leave it out.
const FILM_LAYER := 1 << 14

var turf: Oval3DTurf
## The paving's height in the world.
var height := 0.0
var on := false
## The mirror camera's own picture, and the copy of it the paving reads (oval3d_mirror.gdshader says why).
var _view: SubViewport
var _copy: SubViewport
var _cam: Camera3D
## The same pair for the glass, and the frames its picture is still to be taken over (a new light settles over a few).
var _face_view: SubViewport
var _face_copy: SubViewport
var _face_cam: Camera3D
var _face_frames := 0


## Whether `ground` (a slug) has paving or glass that mirrors.
static func has(ground: String) -> bool:
	return PAVING.has(ground) or GLASS.has(ground)


func _init(t: Oval3DTurf) -> void:
	turf = t
	name = "Mirror"
	if PAVING.has(t.ground):
		height = (GroundModels.fit_transform(t.ground) * Vector3(0.0, float(PAVING[t.ground]), 0.0)).y
		var pair := _pair(Vector2i(64, 36), 0.035)
		_view = pair[0]
		_copy = pair[1]
		_cam = pair[2]
	if GLASS.has(t.ground):
		var pair := _pair(FACING_SIZE, 0.0)
		_face_view = pair[0]
		_face_copy = pair[1]
		_face_cam = pair[2]
		var fit := GroundModels.fit_transform(t.ground)
		var at: Vector3 = GLASS[t.ground][0]
		_face_cam.fov = FACING_FOV
		_face_cam.far = 4000.0
		_face_cam.near = 1.0
		_face_cam.position = fit * at
		_face_cam.basis = Basis.looking_at((fit.basis * Vector3(at.x, 0.0, at.z)).normalized(), Vector3.UP)


## A camera's own view inside the copy of it that materials read: the renderer cannot read a picture while it draws
## into it, and these cameras draw the same materials that show their picture. A view is drawn before the one that
## holds it. `blur` is the copy's upright smear, as a share of its height (oval3d_mirror.gdshader).
func _pair(size: Vector2i, blur: float) -> Array:
	var view := SubViewport.new()
	view.use_hdr_2d = true    # the scene's light as it is, before the film's tone
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.size = size
	var cam := Camera3D.new()
	cam.cull_mask = 0xFFFFF & ~FILM_LAYER
	view.add_child(cam)
	var copy := SubViewport.new()
	copy.use_hdr_2d = true
	copy.disable_3d = true
	copy.render_target_update_mode = SubViewport.UPDATE_DISABLED
	copy.size = size
	var rect := TextureRect.new()
	rect.texture = view.get_texture()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/ui/match/oval3d_mirror.gdshader")
	m.set_shader_parameter("blur", blur)
	rect.material = m
	copy.add_child(rect)
	copy.add_child(view)
	add_child(copy)
	return [view, copy, cam]


func _ready() -> void:
	for c: Camera3D in [_cam, _face_cam]:
		if c != null:
			c.current = true
	RenderingServer.frame_pre_draw.connect(_place)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_place):
		RenderingServer.frame_pre_draw.disconnect(_place)


## Before each frame is drawn: the glass's picture if it is due, and the paving's mirror if it is wanted.
func _place() -> void:
	var main: Camera3D = turf.oval.get("camera") if turf.oval != null else null
	var out := main != null and main.is_inside_tree() and not turf.roof_on()
	if _face_view != null and _face_frames > 0 and out:
		_face_frames -= 1
		_face_view.render_target_update_mode = SubViewport.UPDATE_ONCE
		_face_copy.render_target_update_mode = SubViewport.UPDATE_ONCE
	if _view == null:
		return
	var want := out and turf.weather == VignetteWeather.WET and main.global_position.y > height + 0.2
	if want != on:
		on = want
		_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
		_copy.render_target_update_mode = _view.render_target_update_mode
		_push_mirror()
	if not on:
		return
	var size := Vector2i((Vector2(main.get_viewport().size) * SCALE).ceil())
	if size != _view.size:
		_view.size = size
		_copy.size = size
	# the match camera mirrored in the paving, then turned over so it is still a camera (a mirrored one draws every
	# face inside out): its picture is the mirror's, upside down, and the shader reads it that way up
	var t := main.global_transform
	var b := t.basis
	_cam.global_transform = Transform3D(Basis(_flip(b.x), -_flip(b.y), _flip(b.z)),
			Vector3(t.origin.x, 2.0 * height - t.origin.y, t.origin.z))
	_cam.fov = main.fov
	_cam.keep_aspect = main.keep_aspect
	_cam.near = main.near
	_cam.far = main.far


static func _flip(v: Vector3) -> Vector3:
	return Vector3(v.x, -v.y, v.z)


## A new look (Oval3DTurf._glass_sky calls it for each): the materials take the mirror as it stands, and the glass's
## picture is taken again.
func push() -> void:
	if _view != null:
		_push_mirror()
	if _face_view == null:
		return
	_face_frames = 3
	# a ray's direction to its place in the picture: the camera's turn, then its lens
	var to_picture := _face_cam.get_camera_projection() * Projection(Transform3D(_face_cam.basis.inverse(), Vector3.ZERO))
	for m in turf._stand_mats:
		if m.has_meta("glass"):
			m.set_shader_parameter("facing", true)
			m.set_shader_parameter("facing_tex", _face_copy.get_texture())
			m.set_shader_parameter("facing_to", to_picture)
			m.set_shader_parameter("facing_at", _face_cam.position)
			m.set_shader_parameter("facing_reach", float(GLASS[turf.ground][1]))


func _push_mirror() -> void:
	for m in turf._stand_mats:
		m.set_shader_parameter("mirror", on)
		if on:
			m.set_shader_parameter("mirror_tex", _copy.get_texture())
			m.set_shader_parameter("mirror_y", height)
