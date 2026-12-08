extends RefCounted
## Scores every position log in a folder (tools/balance.sh behaviour --logs DIR,
## footballing-brain N2): each `*.poslog.jsonl`, in name order, is read and
## checked by poslog.gd and scored by behaviour_probe.gd. A bad log is refused
## with its fault named; the others are still scored.

const POSLOG_PATH := "res://tools/balance/poslog.gd"
const PROBE_PATH := "res://tools/balance/behaviour_probe.gd"
const SUFFIX := ".poslog.jsonl"


## {rows: one a good log, {log, ground, field, goal_x, kind, label, seed, source,
## secs, behaviour: behaviour_probe.measure's totals}; errors: ["<log>: <fault>"]}.
static func score_dir(dir: String) -> Dictionary:
	var out := {"rows": [], "errors": []}
	var d := DirAccess.open(dir)
	if d == null:
		out["errors"].append("%s: cannot open the folder" % dir)
		return out
	var names := []
	for f in d.get_files():
		if str(f).ends_with(SUFFIX):
			names.append(str(f))
	names.sort()
	if names.is_empty():
		out["errors"].append("%s: no %s file in the folder" % [dir, SUFFIX])
		return out
	var poslog = load(POSLOG_PATH)
	var probe = load(PROBE_PATH)
	for name in names:
		var log: Dictionary = poslog.read(dir.path_join(name))
		if str(log["error"]) != "":
			out["errors"].append("%s: %s" % [name, str(log["error"])])
			continue
		var head: Dictionary = log["header"]
		var totals: Dictionary = probe.measure(log)
		out["rows"].append({"log": name, "ground": str(head["ground"]), "field": head["field"],
				"goal_x": head["goal_x"], "kind": str(head["kind"]), "label": str(head["label"]),
				"seed": head["seed"], "source": str(head["source"]), "secs": totals["secs"],
				"behaviour": totals})
	return out
