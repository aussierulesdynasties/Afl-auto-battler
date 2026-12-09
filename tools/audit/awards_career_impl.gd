extends RefCounted
## Brownlow and Coaches award over a multi-season career, through the real
## GameState.advance() / start_next_season() path (development, ageing, drafts,
## trades). Measurement only. Run with APPDATA pointed at a scratch folder.
## AUDIT_CLUB (default CAR), AUDIT_YEARS (default 8).
## godot --headless --path . --script tools/audit/run_audit.gd -- awards_career_impl

const PARTS := ["disposals", "goals", "marks", "inside50", "tackles", "clearances", "one_percenters", "hitouts", "clangers"]


func _name(p: Dictionary) -> String:
	return "%s %s" % [str(p.get("first", "")), str(p.get("last", ""))]


func _all_players() -> Dictionary:
	var out := {}
	for c in GameState.season.lists:
		for p in GameState.season.lists[c]:
			out[str(p["id"])] = p
	return out


func run() -> void:
	var club := OS.get_environment("AUDIT_CLUB")
	if club == "":
		club = "CAR"
	var years := int(OS.get_environment("AUDIT_YEARS")) if OS.get_environment("AUDIT_YEARS") != "" else 8
	GameDB.reload()
	GameState.reset()
	GameState.autosave_enabled = false
	GameState.start_season(club, GameDB.club_list(club))
	print("| year | award | place | name | club | type | OVR | age | pts | goals/g | disp/g | marks/g | i50/g | clear/g | 1%/g |")
	print("|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|")
	for y in range(years):
		var sums := {}
		var guard := 0
		while not GameState.season.is_season_over() and guard < 40:
			guard += 1
			GameState.advance()
			for res in GameState.last_results:
				if res.has("tag"):
					continue
				var st: Dictionary = res.get("players", {})
				for id in st:
					var s: Dictionary = sums.get(id, {"g": 0})
					s["g"] = int(s["g"]) + 1
					for k in PARTS:
						s[k] = float(s.get(k, 0.0)) + float((st[id] as Dictionary).get(k, 0.0))
					sums[id] = s
		var aw: Dictionary = GameState.season_awards
		var everyone := _all_players()
		for key in ["brownlow", "coaches_award"]:
			var rows: Array = aw.get(key, [])
			for i in range(mini(5, rows.size())):
				var r: Dictionary = rows[i]
				var p: Dictionary = everyone.get(str(r["id"]), {})
				var s: Dictionary = sums.get(str(r["id"]), {"g": 1})
				var g := float(maxi(1, int(s["g"])))
				print("| %d | %s | %d | %s | %s | %s | %d | %.0f | %d | %.1f | %.1f | %.1f | %.1f | %.1f | %.1f |" % [
						int(aw.get("year", 0)), "Brownlow" if key == "brownlow" else "Coaches", i + 1,
						_name(p) if not p.is_empty() else str(r["id"]), str(r["club"]),
						PlayerProfile.player_type(p) if not p.is_empty() else "?",
						int(p.get("overall", 0)), float(p.get("age", 0.0)),
						int(r["votes"]) if key == "brownlow" else int(r["coaches"]),
						float(s.get("goals", 0.0)) / g, float(s.get("disposals", 0.0)) / g,
						float(s.get("marks", 0.0)) / g, float(s.get("inside50", 0.0)) / g,
						float(s.get("clearances", 0.0)) / g, float(s.get("one_percenters", 0.0)) / g])
		if y < years - 1 and not GameState.start_next_season():
			print("start_next_season failed after %d" % int(aw.get("year", 0)))
			break
		print("year %d done" % int(aw.get("year", 0)))
