extends SceneTree
## The ruck contest's two moves (tools/oval3d/gaits/bake_ruck_pair.py's OUT.json) into the files the game reads:
## assets/oval3d/ruck_contest_clips.res (an AnimationLibrary) and assets/oval3d/ruck_contest_clips.moves.json, both private
## (docs/EPIC_ASSETS.md).
##   godot --headless --path . --script tools/oval3d/gaits/bake_ruck_pair.gd -- OUT.json
const OUT_RES := "res://assets/oval3d/ruck_contest_clips.res"
const OUT_JSON := "res://assets/oval3d/ruck_contest_clips.moves.json"


func _init() -> void:
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
	var lib := AnimationLibrary.new()
	for name in d["clips"]:
		var c: Dictionary = d["clips"][name]
		var an := Animation.new()
		an.length = ((c["q"] as Array).size() - 1) / float(d["fps"])
		for b in range((d["bones"] as Array).size()):
			var t := an.add_track(Animation.TYPE_ROTATION_3D)
			an.track_set_path(t, NodePath("Skeleton3D:" + str(d["bones"][b])))
			for k in range((c["q"] as Array).size()):
				var q: Array = c["q"][k][b]
				an.rotation_track_insert_key(t, k / float(d["fps"]), Quaternion(q[0], q[1], q[2], q[3]).normalized())
		var tp := an.add_track(Animation.TYPE_POSITION_3D)
		an.track_set_path(tp, NodePath("Skeleton3D:pelvis"))
		for k in range((c["hip"] as Array).size()):
			an.position_track_insert_key(tp, k / float(d["fps"]), Vector3(c["hip"][k][0], c["hip"][k][1], c["hip"][k][2]))
		lib.add_animation(name, an)
	print("SAVED ", error_string(ResourceSaver.save(lib, OUT_RES)))
	var f := FileAccess.open(OUT_JSON, FileAccess.WRITE)
	f.store_string(JSON.stringify(d["moves"]))
	f.close()
	quit()
