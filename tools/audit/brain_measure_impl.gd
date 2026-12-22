extends RefCounted
## On the measuring branch only, never merged: runs tools/audit/brain_measure.sh (many ball-ups of
## the players' brain, four copies at once) and prints all it says.


func run() -> void:
	var out: Array = []
	var code := OS.execute("bash", ["tools/audit/brain_measure.sh"], out, true)
	print("".join(PackedStringArray(out)))
	print("MEASURE EXIT ", code)
