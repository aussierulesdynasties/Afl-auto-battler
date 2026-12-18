extends SceneTree
## godot --headless --path . --script tests/run_grass_view_tests.gd
## The grass-view grids (tools/grounds/bake_grass_view.gd, Oval3DTurf.grass_view): a grid is baked for one model, so each
## ground's grid must carry the hash of the model on this machine; a grid baked for another model FAILS here, before it
## merges (at run time a debug build only warns and keeps the grid on). Both file layouts read: the first (no hash) and
## the one with the model's hash.
## Seeded by design: nothing random runs; the grids are fixed files.

## Oval3DTurf, loaded by path once the autoloads exist (naming it at compile time hangs a --script run).
var _turf: Script
var _checks := 0
var _failures: Array[String] = []


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	_turf = load("res://scripts/ui/match/Oval3DTurf.gd")
	_t("_test_both_layouts_read")
	_t("_test_grids_match_their_models")
	print(Ran.line("Grass view", self))
	quit(0 if _failures.is_empty() else 1)


## A small grid in each layout: the same cells and place come back, and only the new one names its model.
func _test_both_layouts_read() -> void:
	var cells := PackedByteArray()
	for i in 2 * 3 * 4:
		cells.append(i * 10)
	var body := PackedFloat32Array([-5.0, 1.0, 7.5, 2.0]).to_byte_array()
	body.append_array(PackedInt32Array([2, 3, 4, 32]).to_byte_array())
	body.append_array(cells.compress(FileAccess.COMPRESSION_ZSTD))
	var old: Dictionary = _turf.call("read_grass_view", body)
	var hash := "ab".repeat(32)
	var new := PackedByteArray(_turf.get_script_constant_map()["GRASS_VIEW_MAGIC"])
	new.append_array(hash.hex_decode())
	new.append_array(body)
	var got: Dictionary = _turf.call("read_grass_view", new)
	for g: Dictionary in [old, got]:
		_check(g.get("cells", PackedByteArray()) == cells and g.get("dims") == Vector3i(2, 3, 4)
				and g.get("at") == Vector3(-5.0, 1.0, 7.5) and is_equal_approx(float(g.get("cell", 0.0)), 2.0),
				"A grid reads back its cells, size and place (%s)" % ("hashed" if g == got else "first layout"))
	_check(old.get("model", "x") == "", "The first layout names no model")
	_check(got.get("model", "") == hash, "The hashed layout names its model (%s)" % str(got.get("model", "")).left(12))
	_check((_turf.call("read_grass_view", PackedByteArray([1, 2, 3])) as Dictionary).is_empty(), "A short file reads as no grid")


## Every ground with a grid: the grid was baked for the model on this machine (tools/ground_assets.sh fetch brings both).
func _test_grids_match_their_models() -> void:
	var seen := 0
	var names := {}   # slug -> the ground's name, which the bake takes
	var grounds: Dictionary = load("res://scripts/ui/match/GroundModels.gd").get_script_constant_map()["GROUNDS"]
	for n in grounds:
		names[grounds[n]] = n
	for slug in DirAccess.get_directories_at("res://assets/grounds"):
		var path: String = _turf.call("grass_view_path", slug)
		if not FileAccess.file_exists(path):
			continue
		var now: String = _turf.call("grass_view_model_hash", slug)
		if now == "":
			continue
		seen += 1
		var g: Dictionary = _turf.call("read_grass_view", FileAccess.get_file_as_bytes(path))
		_check(not g.is_empty(), "%s's grid reads" % slug)
		_check(g.get("model", "") == now,
				("%s's grid was baked for another model (grid %s, model here %s). Fix: godot --headless --path . --script "
				+ "tools/grounds/bake_grass_view.gd -- \"%s\", then tools/ground_assets.sh check, tools/ground_assets.sh publish, "
				+ "and commit tools/ground_assets.lock (docs/GROUND_ASSETS.md)") % [
				slug, str(g.get("model", "")).left(12) if g.get("model", "") != "" else "no hash", now.left(12),
				names.get(slug, slug)])
	if seen == 0:
		print("SKIP: no ground model with a grid on this machine (tools/ground_assets.sh fetch)")
		_check(true, "skipped")


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition:
		_failures.append(message)
		push_error(message)


## Runs one test function; it must make at least one check (tests/functions_ran.gd).
const Ran := preload("res://tests/functions_ran.gd")
func _t(test: String, args := []) -> Variant:
	return await Ran.one(self, test, args)
