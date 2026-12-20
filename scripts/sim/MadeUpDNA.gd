class_name MadeUpDNA
extends RefCounted
## DNA for made-up players (director, 18 Dec 2026, question box; "Build them
## next", 21 Dec; docs/DNA.md "Dormant, and learning new DNA"). Real players'
## DNA come from his files (GameDB.mark_player_dna); a generated man gets his
## here, once, when he is made.
##
## - Made-up young men (draft classes, international prospects, state-league
##   depth): "His best-suited one". One dormant DNA (a locked Bronze), of
##   those his line can hold, the one his ratings suit best. His example: a
##   made-up midfielder with Contested ball 72, Vision 60, Pressure 55 gets a
##   dormant Contested Bull. A son also inherits his father's DNA
##   (FamilyTies, after this): "Both" (21 Dec).
## - Made-up grown men (expansion clubs' lists, the Forge's club): "Real tier
##   from his ratings". Each DNA his line can hold is ranked against every
##   real man of the loaded start who can hold it, and he takes the tier his
##   place earns at the real list's shares (Legend the top 2%, Hall of Fame
##   5%, Gold 7%, Silver 14%, Bronze the top third); "Up to 4, best tiers"
##   (21 Dec). With none earned, a dormant best-suited one.
## - How well he suits a DNA: the average of the rating(s) its tier boosts,
##   his 18 Dec picks ("What a tier is worth"); "Average them" (21 Dec). A
##   Playmaker with Kicking 50, Handballing 50 and Vision 80 suits it at 60.
## - Tagger is never earned from ratings ("I pick them by hand"); each made-up
##   draft class gets a couple at random instead (21 Dec: "just randomly
##   assign a couple taggers every draft it doesnt matter").
## Look-up only, apart from the three makers (young, taggers, grown). Kept
## free of every autoload but GameDB (DNA_NAMES, the real players).

## The rating(s) each DNA's tier boosts (docs/DNA.md, "What a tier is worth",
## his 17-18 Dec picks), as attribute keys. Tagger's is his own Pressure.
const RATINGS := {
	"Tap Ruck": ["ruck", "vision"],
	"Mobile Ruck": ["contested_ball"],
	"Tagger": ["pressure"],
	"Contested Bull": ["contested_ball"],
	"Playmaker": ["kicking", "handballing", "vision"],
	"Engine": ["work_rate", "endurance"],
	"Two Way Runner": ["pressure", "strength", "work_rate"],
	"Sharpshooter": ["goalkicking", "forward_craft"],
	"Mosquito": ["pressure", "speed"],
	"Goalsneak": ["forward_craft"],
	"Gorilla": ["strength"],
	"Ruckcraft": ["ruck", "forward_craft"],
	"Aerial Threat": ["marking", "speed"],
	"Interceptor": ["reading_play"],
	"Backline General": ["vision", "reading_play"],
	"Brick Wall": ["one_on_one", "strength", "contested_marking"],
	"Dasher": ["kicking", "speed"],
	"Distributor": ["kicking", "vision"],
	"Lockdown": ["pressure", "contested_ball"],
}

## The DNA each of his DNA lines can hold (his stat boards, docs/DNA.md "His 19
## DNA"): Sharpshooter is both forward lines' ("Key fwd ranked on their own"),
## Ruckcraft only a key forward's ("something only a kpf can earn"). Tagger is
## left out: never from ratings (TAGGERS_A_CLASS).
const LINE_DNA := {
	"Ruck": ["Tap Ruck", "Mobile Ruck"],
	"Mid": ["Contested Bull", "Playmaker", "Engine", "Two Way Runner"],
	"Fwd": ["Sharpshooter", "Mosquito", "Goalsneak"],
	"Key fwd": ["Sharpshooter", "Gorilla", "Ruckcraft", "Aerial Threat"],
	"Key def": ["Interceptor", "Backline General", "Brick Wall"],
	"Def": ["Dasher", "Distributor", "Lockdown"],
}

## His DNA line(s) from his AFL position (Rating.apos_of).
const APOS_LINES := {
	"Ruck": ["Ruck"], "Midfielder": ["Mid"], "Wing": ["Mid"], "Mid-Forward": ["Mid", "Fwd"],
	"Forward-Mid": ["Mid", "Fwd"], "Gen. Forward": ["Fwd"], "Key Forward": ["Key fwd"],
	"Key Defender": ["Key def"], "Gen. Defender": ["Def"],
}

## The real list's tier shares (docs/DNA.md "How a DNA and its tier were
## earned"): his place among the real men, best first, as a share of them.
const SHARES := [["Legend", 0.02], ["Hall of Fame", 0.05], ["Gold", 0.07], ["Silver", 0.14],
		["Bronze", 1.0 / 3.0]]

## The most DNA a made-up grown man holds, his best tiers ("Up to 4, best
## tiers", 21 Dec; "max of 4", 18 Dec).
const MAX_DNA := 4

## Made-up Taggers in each generated draft class ("a couple taggers every
## draft", 21 Dec).
const TAGGERS_A_CLASS := 2


## His DNA lines: his position's, then his second, learned and utility lines
## (Rating.second_lines), a forward or defensive one counted key for a key
## position man, a ruck, or a man of key-position height.
static func lines(p: Dictionary) -> Array:
	var apos := Rating.apos_of(p)
	var out: Array = (APOS_LINES.get(apos, ["Mid"]) as Array).duplicate()
	var key := apos in ["Key Forward", "Key Defender", "Ruck"] \
			or float(p.get("height_cm", 0.0)) >= Rating.KEY_POS_CM
	for l in Rating.second_lines(p):
		var line := ""
		match str(l):
			"MID": line = "Mid"
			"RUCK": line = "Ruck"
			"FWD": line = "Key fwd" if key else "Fwd"
			"DEF": line = "Key def" if key else "Def"
		if line != "" and not out.has(line):
			out.append(line)
	return out


## The DNA his lines can hold, in DNA_NAMES order: "key position players
## cannot be small defenders by definition" (no Lockdown with a key line), and
## no Two Way Runner for a man who also defends ("otherwise its not fair").
static func can_hold(p: Dictionary) -> Array:
	var ls := lines(p)
	var any := {}
	for l in ls:
		for d in LINE_DNA[l]:
			any[d] = true
	var out: Array = []
	for d in GameDB.DNA_NAMES:
		if not any.has(d):
			continue
		if d == "Lockdown" and (ls.has("Key fwd") or ls.has("Key def")):
			continue
		if d == "Two Way Runner" and (ls.has("Def") or ls.has("Key def")):
			continue
		out.append(d)
	return out


## How well his ratings suit `dna`: the average of the rating(s) its tier
## boosts. -1 for a man with no ratings.
static func suits(p: Dictionary, dna: String) -> float:
	var a: Dictionary = p.get("attr", {})
	if a.is_empty():
		return -1.0
	var keys: Array = RATINGS[dna]
	var total := 0.0
	for k in keys:
		total += float(a.get(k, 0.0))
	return total / keys.size()


## The DNA his ratings suit best, of those he can hold (the first in DNA_NAMES
## order on a tie). "" for a man with no ratings.
static func best_suited(p: Dictionary) -> String:
	var best := ""
	var best_score := -1.0
	for d in can_hold(p):
		var s := suits(p, d)
		if s > best_score:
			best = d
			best_score = s
	return best


## A dormant DNA: a locked Bronze.
static func dormant(dna: String) -> Dictionary:
	return {"dna": dna, "tier": "Bronze", "locked": true}


## Each made-up young man in `list` with no DNA yet gets his best-suited one,
## dormant. A real man, or one who already holds DNA, is left alone.
static func young(list: Array) -> void:
	for p in list:
		if not bool(p.get("generated", false)) or not (p.get("dna", []) as Array).is_empty():
			continue
		var best := best_suited(p)
		if best != "":
			p["dna"] = [dormant(best)]


## TAGGERS_A_CLASS made-up midfielders of a generated class, picked at random
## with `rng`, get Tagger as their dormant DNA in place of their best-suited
## one. A class with fewer midfielders gets as many as it has. A man holding
## more than that one dormant DNA (a son, his father's) is never picked.
static func taggers(cls: Array, rng: RandomNumberGenerator) -> void:
	var mids: Array = []
	for p in cls:
		var held: Array = p.get("dna", [])
		if held.size() > 1 or (held.size() == 1 and not bool((held[0] as Dictionary).get("locked", false))):
			continue
		if bool(p.get("generated", false)) and lines(p).has("Mid"):
			mids.append(p)
	for i in mini(TAGGERS_A_CLASS, mids.size()):
		var at := rng.randi_range(0, mids.size() - 1)
		var p: Dictionary = mids[at]
		mids.remove_at(at)
		p["dna"] = [dormant("Tagger")]


## For each DNA, how well each real man in `real` who can hold it suits it,
## best first: the board a made-up grown man is ranked on. Generated men and
## men with no ratings are left out.
static func real_boards(real: Array) -> Dictionary:
	var out := {}
	for d in RATINGS:
		out[d] = []
	for p in real:
		if bool(p.get("generated", false)) or (p.get("attr", {}) as Dictionary).is_empty():
			continue
		for d in can_hold(p):
			(out[d] as Array).append(suits(p, d))
	for d in out:
		(out[d] as Array).sort()
		(out[d] as Array).reverse()
	return out


## The tier `score` earns on `board` (best first): his place is one more than
## the real men above him, and the first share his place is inside wins.
## "" outside the top third or on an empty board. Example: on a board of 100
## real men, second place (2%) is a Legend, fifth a Hall of Fame, 14th a
## Silver, 33rd a Bronze, 34th nothing.
static func tier_on(score: float, board: Array) -> String:
	if board.is_empty():
		return ""
	var above := 0
	for s in board:
		if float(s) > score:
			above += 1
		else:
			break
	var place := float(above + 1) / board.size()
	for sh in SHARES:
		if place <= float(sh[1]) + 1e-9:
			return str(sh[0])
	return ""


## Each made-up grown man in `list` takes the tiers his ratings earn against
## the real men of the loaded start (`real`, GameDB.players when empty): his
## MAX_DNA best, highest tier first; with none earned, his best-suited one,
## dormant. Replaces any DNA he was made with.
static func grown(list: Array, real: Array = []) -> void:
	var boards := real_boards(real if not real.is_empty() else GameDB.players)
	for p in list:
		if not bool(p.get("generated", false)):
			continue
		var earned: Array = []
		for d in can_hold(p):
			var t := tier_on(suits(p, d), boards[d])
			if t != "":
				earned.append([GameDB.DNA_TIERS.find(t), GameDB.DNA_NAMES.find(d), d, t])
		earned.sort_custom(func(a, b): return int(a[0]) > int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1])))
		var dna: Array = []
		for e in earned.slice(0, MAX_DNA):
			dna.append({"dna": str(e[2]), "tier": str(e[3]), "locked": false})
		if dna.is_empty():
			var best := best_suited(p)
			if best != "":
				dna.append(dormant(best))
		p["dna"] = dna
