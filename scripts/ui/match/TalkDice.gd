class_name TalkDice
extends Control
## Two dice for a quarter-break talk (BreakTalks): they tumble for a moment,
## then land on the roll the match already made. Looks only: the faces shown
## while tumbling are a flourish, the landed faces are the sim's.

## A die's side in px.
const SIDE := 52.0
## The gap between the two dice in px.
const GAP := 14.0
## Seconds the dice tumble before they land.
const TUMBLE := 0.9
## Seconds between tumbling faces.
const STEP := 0.07
## Pips on a face, in thirds of the face (0..2 each way).
const PIPS := {
	1: [[1, 1]], 2: [[0, 0], [2, 2]], 3: [[0, 0], [1, 1], [2, 2]],
	4: [[0, 0], [2, 0], [0, 2], [2, 2]], 5: [[0, 0], [2, 0], [1, 1], [0, 2], [2, 2]],
	6: [[0, 0], [2, 0], [0, 1], [2, 1], [0, 2], [2, 2]],
}

## The two faces showing, 1 to 6.
var faces := [1, 1]
## The dice's border colour.
var edge := Color.WHITE
## Each die's turn in radians while it tumbles; 0 at rest.
var _tilt := [0.0, 0.0]
## Each die's lift in px while it tumbles; 0 at rest.
var _hop := [0.0, 0.0]
## True once the dice show their landed faces.
var _landed := true


## Sizes the pair, takes no tap and starts hidden.
func _init() -> void:
	custom_minimum_size = Vector2(SIDE * 2.0 + GAP + 12.0, SIDE + 16.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false


## Show these faces at rest, with no roll (a talk already made).
func show_faces(values: Array) -> void:
	faces = [int(values[0]), int(values[1])]
	_tilt = [0.0, 0.0]
	_hop = [0.0, 0.0]
	_landed = true
	visible = true
	queue_redraw()


## Tumble, then land on `values`; `done` runs once they have landed. With
## Reduced motion on (or no motion, as in a headless run) they land at once.
func roll(values: Array, done: Callable = Callable()) -> void:
	if not UiKit.motion_on():
		show_faces(values)
		if done.is_valid():
			done.call()
		return
	Feel.moved.append("dice")
	visible = true
	_landed = false
	var steps := int(TUMBLE / STEP)
	var tw := create_tween()
	for i in steps:
		var left := 1.0 - float(i) / float(steps)
		tw.tween_callback(func():
			faces = [randi_range(1, 6), randi_range(1, 6)]
			_tilt = [randf_range(-0.5, 0.5) * left, randf_range(-0.5, 0.5) * left]
			_hop = [absf(sin(float(i) * 1.3)) * 10.0 * left, absf(cos(float(i) * 1.1)) * 10.0 * left]
			queue_redraw())
		tw.tween_interval(STEP)
	tw.tween_callback(func():
		show_faces(values)
		if done.is_valid():
			done.call())


## True once the dice have landed (or never rolled).
func is_landed() -> bool:
	return _landed


## Draws the two dice as rounded cream faces with dark pips, each turned and lifted by its tumble.
func _draw() -> void:
	var y0 := 8.0
	for k in 2:
		var x0 := 6.0 + float(k) * (SIDE + GAP)
		var centre := Vector2(x0 + SIDE / 2.0, y0 + SIDE / 2.0 - float(_hop[k]))
		draw_set_transform(centre, float(_tilt[k]), Vector2.ONE)
		var r := Rect2(-SIDE / 2.0, -SIDE / 2.0, SIDE, SIDE)
		var face := StyleBoxFlat.new()
		face.bg_color = Color("f4f1e8")
		face.set_corner_radius_all(9)
		face.set_border_width_all(3)
		face.border_color = edge
		face.draw(get_canvas_item(), r)
		var pip := SIDE * 0.095
		var step := SIDE * 0.27
		for p in PIPS.get(int(faces[k]), []):
			draw_circle(Vector2((float(p[0]) - 1.0) * step, (float(p[1]) - 1.0) * step), pip, Color("161512"))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
