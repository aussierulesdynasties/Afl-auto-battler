class_name PlayerDNA
extends RefCounted
## A player's DNA as the screens show it (director, 18 Dec 2026: "Build the
## screens that show each player's DNA and tier"). p["dna"] is GameDB's list of
## {dna, tier, locked} (docs/DNA.md). A locked DNA is dormant: "all players have
## a dna, some dormant, others active" (18 Dec); "a locked bronze still does these
## behaviours, but without the efficacy boost" (17 Dec). His DNA replace the old
## Football DNA (CLAUDE.md, DNA), so the screens show these in its place; the
## traits that are not DNA (Unicorn, Fine Wine, wet weather, Basketball
## background, a weakness) stay on screen through `other_traits`. Look-up only.

## The word a dormant DNA shows in place of its tier.
const DORMANT := "Dormant"


## His DNA, active first and the highest tier first, then the dormant, each in the
## file's order within its tier. [] for a man with none (a generated player).
static func of(p: Dictionary) -> Array:
	var rows: Array = []
	for d in p.get("dna", []):
		if d is Dictionary and GameDB.DNA_NAMES.has(str(d.get("dna", ""))):
			var rank := -1 if dormant(d) else GameDB.DNA_TIERS.find(str(d.get("tier", "")))
			rows.append([rank, rows.size(), d])
	rows.sort_custom(func(a, b): return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
	var out: Array = []
	for r in rows:
		out.append(r[2])
	return out


## True for a dormant DNA (a locked one).
static func dormant(d: Dictionary) -> bool:
	return bool(d.get("locked", false))


## Its name.
static func name_of(d: Dictionary) -> String:
	return str(d.get("dna", ""))


## Its tier as shown: "Legend", or "Dormant" for a locked one.
static func tier_of(d: Dictionary) -> String:
	return DORMANT if dormant(d) else str(d.get("tier", ""))


## "Contested Bull, Legend"; "Engine, dormant".
static func label(d: Dictionary) -> String:
	return "%s, %s" % [name_of(d), tier_of(d) if not dormant(d) else DORMANT.to_lower()]


## True for a Legend that is active.
static func legend(d: Dictionary) -> bool:
	return not dormant(d) and str(d.get("tier", "")) == "Legend"


## The old trait keys that are not Football DNA: what the screens still show
## beside his DNA (Unicorn, Fine Wine, wet weather, Basketball background, a
## weakness such as Hothead). Traits.of without FootballDNA's lines and curated.
static func other_traits(p: Dictionary) -> Array:
	var out: Array = []
	for t in Traits.of(p):
		if not old_dna(str(t)):
			out.append(str(t))
	return out


## True for a key of the old Football DNA (FootballDNA's lines and curated),
## which his DNA replaced on screen.
static func old_dna(key: String) -> bool:
	return FootballDNA.LINES.has(key) or FootballDNA.CURATED.has(key)
