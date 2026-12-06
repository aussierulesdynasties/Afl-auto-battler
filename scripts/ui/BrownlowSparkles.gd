class_name BrownlowSparkles
extends Control
## The Brownlow medallist's 24 gold sparkles (row V3; visual ruling V-R5,
## director 2026-11-04: particles only for the premiership streamers and the
## Brownlow winner reveal). They twinkle once over the stage after the last
## medallist has walked on and are gone in under three seconds: the node frees
## itself, and nothing plays again until the reveal is opened another time. A
## finger goes straight through them. A look only: it changes nothing.

## Sparkles, exactly (V3).
const COUNT := 24
## The whole show, in seconds; the last sparkle has faded by then.
const DURATION := 2.6
## The last sparkle starts this long after the first.
const STAGGER := 1.1
## Each sparkle's life: it grows, holds a glint and fades.
const LIFE := 1.3
## The medal's gold (AwardWinnerVignette), lifted to read as light.
const GOLD := Color(1.0, 0.83, 0.42)
## The glint at the heart of each sparkle.
const CORE := Color(1.0, 0.97, 0.86)
## The fixed seed, so the show is the same every time.
const SEED := 20261206

## Seconds since the show began.
var _t := 0.0
## The sparkles: place (share of the size), delay, size, turn.
var _bits: Array = []


## Sparkles over `host`, or null when motion is off (Reduced motion, a headless
## run): then nothing is added at all.
static func play_over(host: Control) -> BrownlowSparkles:
	if host == null or not is_instance_valid(host) or not UiKit.motion_on():
		return null
	var s := BrownlowSparkles.new()
	s.name = "BrownlowSparkles"
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(s)
	s.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Feel.moved.append("sparkles")
	return s


## Lays the 24 out from the fixed seed: spread across the width, mostly in the
## upper two thirds, where the room's light is.
func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = SEED
	for i in COUNT:
		_bits.append({
			"x": (float(i) + rng.randf_range(0.1, 0.9)) / float(COUNT),
			"y": rng.randf_range(0.08, 0.68),
			"delay": rng.randf_range(0.0, STAGGER),
			"r": rng.randf_range(5.0, 11.0),
			"turn": rng.randf_range(-0.8, 0.8),
		})


## The sparkles in play: how many were laid out (always COUNT).
func count() -> int:
	return _bits.size()


## Moves the show on by delta.
func _process(delta: float) -> void:
	seek(_t + delta)


## Puts the show at `t` seconds (tests and captures); at DURATION it is over.
func seek(t: float) -> void:
	_t = t
	if _t >= DURATION:
		set_process(false)
		queue_free()
		return
	queue_redraw()


## Seconds since the show began.
func elapsed() -> float:
	return _t


## Each sparkle as a four-point star: it swells in, glints, and fades as it turns.
func _draw() -> void:
	for b in _bits:
		var since: float = _t - float(b["delay"])
		if since <= 0.0 or since >= LIFE:
			continue
		var k := since / LIFE
		var grow := smoothstep(0.0, 0.25, k) * (1.0 - 0.35 * k)
		var alpha := 1.0 - smoothstep(0.55, 1.0, k)
		var r: float = float(b["r"]) * grow
		if r <= 0.5:
			continue
		var at := Vector2(float(b["x"]) * size.x, float(b["y"]) * size.y)
		var spin: float = float(b["turn"]) * since
		var pts := PackedVector2Array()
		for p in 8:
			var a := spin + TAU * float(p) / 8.0
			var len := r if p % 2 == 0 else r * 0.28
			pts.append(at + Vector2(cos(a), sin(a)) * len)
		var c := GOLD
		c.a = alpha
		draw_colored_polygon(pts, c)
		var core := CORE
		core.a = alpha
		draw_circle(at, r * 0.18, core)
