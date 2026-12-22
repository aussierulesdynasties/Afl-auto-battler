extends SceneTree
## On the measuring branch only, never merged: films the ball-ups named after "--" (seeds, separated by commas), each with
## tools/brain/film_brain_centre.gd in a Godot of its own on this display, at ten pictures a second (real pace).
##   -- SEEDS --out DIR   (the Capture workflow adds --out)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	await process_frame
	var args := OS.get_cmdline_user_args()
	var out := args[args.find("--out") + 1]
	DirAccess.make_dir_recursive_absolute(out)
	var bad := 0
	for sd in args[0].split(","):
		var said: Array = []
		var to := out.path_join("s" + sd)
		var code := OS.execute(OS.get_executable_path(), ["--path", ".", "--rendering-method", "gl_compatibility",
				"--script", "tools/brain/film_brain_centre.gd", "--", "COL", "BRL", "MCG", sd, to], said, true)
		var text := "".join(PackedStringArray(said))
		for line in text.split("\n"):
			if line.begins_with("FILM"):
				print(line)
		print("seed ", sd, " exit ", code)
		if code != 0:
			bad += 1
			print(text.right(3000))
			continue
		said = []
		code = OS.execute("ffmpeg", ["-loglevel", "error", "-y", "-framerate", "10", "-i", to.path_join("frames/frame_%04d.png"),
				"-vf", "scale=trunc(iw/2)*2:trunc(ih/2)*2", "-c:v", "libx264", "-crf", "16", "-pix_fmt", "yuv420p", to + ".mp4"], said, true)
		print("film ", sd, " exit ", code, " ", "".join(PackedStringArray(said)))
		bad += int(code != 0)
	quit(mini(bad, 1))
