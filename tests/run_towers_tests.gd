extends SceneTree
## godot --headless --path . --script tests/run_towers_tests.gd
## The floodlight towers' beams (scripts/ui/match/Oval3DTowers.gd): they throw the men's shadows on the phone and PC,
## and none on the web build's renderer (Compatibility), where a shadowed light is drawn far too bright (Godot issue
## 90259). Checked on four bare beams, so no ground model is needed.
## Seeded by design: nothing random runs.

var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_t("_test_rule")
	_t("_test_beams_follow_the_renderer")
	print(Ran.line("Towers", self))
	quit(0 if _failures.is_empty() else 1)


func _test_rule() -> void:
	_check(Oval3DTowers.beams_cast_shadows("mobile"), "The phone's renderer draws the beams' shadows")
	_check(Oval3DTowers.beams_cast_shadows("forward_plus"), "The PC's renderer draws the beams' shadows")
	_check(not Oval3DTowers.beams_cast_shadows("gl_compatibility"), "The web build's renderer draws none")


## set_shadows switches the beams themselves, which the towers build shadowed.
func _test_beams_follow_the_renderer() -> void:
	var t := Oval3DTowers.new()
	root.add_child(t)
	for i in 4:
		var b := DirectionalLight3D.new()
		b.shadow_enabled = true
		t.add_child(b)
		t.beams.append(b)
	for case in [["gl_compatibility", false], ["mobile", true], ["forward_plus", true]]:
		t.set_shadows(4, case[0])
		var shadowed := t.beams.filter(func(b): return b.shadow_enabled).size()
		_check(shadowed == (4 if case[1] else 0), "%s: %d of 4 beams shadowed" % [case[0], shadowed])
	t.queue_free()


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
