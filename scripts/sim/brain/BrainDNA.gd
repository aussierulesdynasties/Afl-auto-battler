class_name BrainDNA
extends RefCounted
## One match's DNA table (docs/specs/dna-tiers.spec.md phase 2, TODO row 232): what
## each man named for the match, the bench included, holds, worked out once when the
## match is made, so nothing is looked up by name while the ball is live and an
## interchange needs no new work. One per match, no statics but the builder: matches
## played side by side share nothing.
##
## Each man's line (by his player id): the DNA he holds, locked or not; for each act
## of his DNA the boost on each rating it uses (BrainRules.dna_boost: his tier's
## ladder number, 0 for a locked one, the bigger only); and, for a Tagger, what he
## takes off the man he is set to tag (BrainRules.tag_takes_off). Nothing in a line
## is his club's, so the same two lists with the clubs swapped give the same lines
## (FR-12, AC-13).
##
## A tag is set by hand (tagger id -> his man's id): no coach sets one yet (row 233).
## Only a man holding the Tagger DNA, locked or not, can be set to tag (FR-26), and
## only on a man of the other side named for the match; any other is refused by name
## and leaves no tag. With no tag set a Tagger plays as any man does, with no boost and
## nothing taken off anybody (FR-21).
##
## How a DNA pulls a man's choices (dna.json rules, DIR-2026-12-21-DNA-TRIES): a holder
## tries his DNA's thing 12 times in 20 where a man without it tries 10, locked or not, at
## every tier (FR-1, DIR-2026-12-17-DNA-SAME). Nobody rolls for it: each man weighs his
## options by what each is worth to his side (BrainPlayer), and a holder makes more of the
## options that are his DNA's thing, each thing by its own pull (pull()), set so the counts
## come out 12 for 10 over ball-ups of all 18 clubs (DIR-2026-12-22-DNA-PULL; tools/brain/dna_pulls.gd).
## A Bronze and a Legend weigh alike (AC-6).

## Player id -> {"dna": {name: true}, "boost": {"Name/act": {rating: n}}, "takes": {rating: n}}.
var men := {}
## Tagger id -> the id of the man he is set to tag, the tags that stand.
var tags := {}
## Why a tag was refused, or a number is missing, [] when none was.
var problems: Array = []
## How often a holder tries his DNA's thing, and a man without it, as shares: the check each
## pull is measured against, not a setting.
var holder_share := NAN
var other_share := NAN
## Each DNA thing's pull, "Dna/thing" -> how many times its worth a holder makes of it.
var pulls := {}

## The DNA things a pull is set for (dna.json rules pulls).
const PULLS := ["Playmaker/runs on", "Playmaker/forward on the move", "Playmaker/gets the tap",
		"Contested Bull/feeds his playmaker", "Contested Bull/goes in", "Mobile Ruck/goes in",
		"Two Way Runner/blocks", "Two Way Runner/backs up", "Interceptor/reads the pass"]


## The table for `home` v `away` (FormationView.assign lists, the bench included) with
## the tags `set_tags` (tagger id -> his man's id).
static func of_match(home: Array, away: Array, set_tags: Dictionary = {}) -> BrainDNA:
	var t := BrainDNA.new()
	var side_of := {}
	for s in 2:
		for e in (home if s == 0 else away):
			var p = (e as Dictionary).get("player", null)
			if p is Dictionary:
				var id := str((p as Dictionary).get("id", ""))
				t.men[id] = _line_of(p)
				side_of[id] = s
	for tagger in set_tags:
		var id := str(tagger)
		var him := str(set_tags[tagger])
		if not t.men.has(id) or not t.men.has(him):
			t.problems.append("dna: the tag %s on %s names a man not in the match" % [id, him])
		elif side_of[id] == side_of[him]:
			t.problems.append("dna: the tag %s on %s is on his own side" % [id, him])
		elif not (t.men[id]["dna"] as Dictionary).has("Tagger"):
			t.problems.append("dna: %s holds no Tagger DNA, so he cannot be set to tag" % id)
		else:
			t.tags[id] = him
	var holder = BrainRules.dna_tries(true)
	var other = BrainRules.dna_tries(false)
	if holder == null or other == null:
		t.problems.append("dna: no sourced holder_tries, non_holder_tries or tries_out_of")
	else:
		t.holder_share = float(holder)
		t.other_share = float(other)
	t.pulls = BrainRules.dna_pulls()
	for th in PULLS:
		if not t.pulls.has(th):
			t.problems.append("dna: no sourced pull for %s" % th)
	return t


## One man's line (see the class notes).
static func _line_of(p: Dictionary) -> Dictionary:
	var has := {}
	var boost := {}
	var takes := {}
	var held = p.get("dna", [])
	for d in (held if held is Array else []):
		if not (d is Dictionary):
			continue
		var name := str((d as Dictionary).get("dna", ""))
		if name == "":
			continue
		has[name] = true
		for act in BrainRules.dna_acts(name):
			var on := {}
			for rating in BrainRules.dna_act_ratings(act):
				on[rating] = BrainRules.dna_boost(p, rating, [act])
			boost[act] = on
		if name == "Tagger":
			for rating in Attributes.KEYS:
				var off := BrainRules.tag_takes_off(p, str(rating))
				if off > 0.0:
					takes[str(rating)] = off
	return {"dna": has, "boost": boost, "takes": takes}


## True when man `id` holds DNA `name`, locked or not.
func holds(id: String, name: String) -> bool:
	return men.has(id) and (men[id]["dna"] as Dictionary).has(name)


## How much higher `rating` counts for man `id` while the acts `acts` ("Name/act")
## happen: the biggest of them (FR-8), 0 for none.
func boost(id: String, rating: String, acts: Array) -> float:
	if not men.has(id):
		return 0.0
	var best := 0.0
	for act in acts:
		var on = (men[id]["boost"] as Dictionary).get(act, null)
		if on is Dictionary:
			best = maxf(best, float((on as Dictionary).get(rating, 0.0)))
	return best


## How much lower `rating` counts for the man Tagger `tagger` is set on while he is
## close to him (FR-20), 0 for a locked Tagger or a body rating.
func takes_off(tagger: String, rating: String) -> float:
	if not men.has(tagger):
		return 0.0
	return float((men[tagger]["takes"] as Dictionary).get(rating, 0.0))


## The id of the man set to tag man `id`, "" for nobody.
func tagger_of(id: String) -> String:
	for t in tags:
		if tags[t] == id:
			return t
	return ""


## How much more man `id` makes of an option that is any of `things` ("Dna/thing"): the pull
## of the thing whose DNA he holds, locked or not, at every tier (the larger if he holds two);
## 1 when he holds none.
func pull(id: String, things: Array) -> float:
	var most := 1.0
	for th in things:
		if holds(id, str(th).get_slice("/", 0)):
			most = maxf(most, float(pulls.get(str(th), 1.0)))
	return most
