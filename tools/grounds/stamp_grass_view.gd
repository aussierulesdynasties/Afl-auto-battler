extends SceneTree
## Stamps a grass-view grid of the first layout (no model hash) with the hash of the model on this machine, its cells
## untouched (Oval3DTurf.read_grass_view): only for a grid known to be baked for that model by this repo's bake script.
## Optus's and Marvel's were stamped (13 Dec 2026): their cast triangle counts match today's bake. The MCG's was not: it
## was a draft bake that also cast the open_ground meshes (799,528 triangles against 500,653), so it was baked again with
## tools/grounds/bake_grass_view.gd. When in doubt, bake again; never stamp a grid whose bake can't be shown.
##   godot --headless --path . --script tools/grounds/stamp_grass_view.gd -- slug [slug ...]
## Then publish it with tools/ground_assets.sh (docs/GROUND_ASSETS.md).


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var turf: Script = load("res://scripts/ui/match/Oval3DTurf.gd")
	var magic: Array = turf.get_script_constant_map()["GRASS_VIEW_MAGIC"]
	var bad := 0
	for slug in OS.get_cmdline_user_args():
		var path: String = turf.call("grass_view_path", slug)
		var b := FileAccess.get_file_as_bytes(path)
		var g: Dictionary = turf.call("read_grass_view", b)
		var model: String = turf.call("grass_view_model_hash", slug)
		if g.is_empty() or model == "":
			push_error("%s: no grid or no model here" % slug)
			bad += 1
			continue
		if g["model"] != "":
			print("%s already names its model %s" % [slug, str(g["model"]).left(12)])
			continue
		var out := PackedByteArray(magic)
		out.append_array(model.hex_decode())
		out.append_array(b)
		var check: Dictionary = turf.call("read_grass_view", out)
		if check.get("cells") != g["cells"] or check.get("model") != model:
			push_error("%s: the stamped grid does not read back the same" % slug)
			bad += 1
			continue
		var fa := FileAccess.open(path, FileAccess.WRITE)
		fa.store_buffer(out)
		fa.close()
		print("%s stamped with model %s, cells unchanged (%d)" % [slug, model.left(12), (g["cells"] as PackedByteArray).size()])
	quit(1 if bad > 0 else 0)
