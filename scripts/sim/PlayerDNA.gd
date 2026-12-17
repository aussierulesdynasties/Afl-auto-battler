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


## How each DNA makes him play, in the director's words from his DNA sheet (docs/DNA.md, "How each DNA makes him
## play", 17 Dec 2026; Contested Bull's second line and Playmaker's 13 Dec). Spelling and capitals tidied, the words
## his. Shown when a DNA is tapped (TraitLink). Never write a line here that is not his.
const WORDS := {
	"Tap Ruck": ["Increased likelihood of winning the hitout and hitting it to advantage."],
	"Mobile Ruck": ["After the tap he will hunt the ball or run with his mids to create an option or lay a block, while another ruck may be more defensively minded."],
	"Tagger": ["Sticks to his man and limits his impact.",
		"For the full 4 quarters the tagger will be doing everything in his power to niggle, disturb, and make sure his taggee has a horrible day."],
	"Contested Bull": ["Contested bulls think only about getting the ball in tight places.",
		"More likely to engage the contest, get the ground ball and either scrub a quick clearance, or handball to the playmaker."],
	"Playmaker": ["They get it on the move and push it forward with aggressive ball movement.",
		"Playmakers think about how they can generate a score from their possession."],
	"Engine": ["They provide shape around the contest and run hard to create options either side of the ball."],
	"Two Way Runner": ["Two way runners think about how they can facilitate both processes with supporting pressure, blocking at stoppages and getting fast back in defence to lend a hand."],
	"Sharpshooter": ["Takes tougher shots and has a higher chance of hitting them.",
		"Sometimes burns a teammate but has license to do so. Is less impacted by weather and fatigue than other players."],
	"Mosquito": ["Increased propensity to go for tackles in the front half.",
		"Recovers quickly when he forces a turnover and turns defence into offence."],
	"Goalsneak": ["Doesn't fly for marks, uses his body, wits and often his speed to win clean looks at goal.",
		"Reads the crumbs well, hitting F50 stoppages at pace for a quick snap at goal."],
	"Gorilla": ["Looks for body contact with his defender, crashes the packs and brings the ball to ground.",
		"A blunt instrument, pure strength and offensive brutality."],
	"Ruckcraft": ["Some key forwards have learned to make it a strength of theirs, and turn F50 stoppages into scores.",
		"Backup while the main rests, or, if you're running dual ruck he will take forward 50 ruck contests too."],
	"Aerial Threat": ["A player who knows his best weapon is his leap and his hands.",
		"He runs and jumps toward the ball carrier to claim a mark, using his pace and leap to create distance from defenders."],
	"Interceptor": ["Is quick to react to an opponent's forward entry, often leaping into action before his direct opponent and impacting another marking contest either for an intercept mark or spoil.",
		"They look to create an aerial outnumber whenever possible."],
	"Backline General": ["He does the high percentage play, the team thing.",
		"He looks to get his dashers and distributors into the game. He knows his own athletic limitations, his leadership and game sense allow him to pick the best options to clear the danger."],
	"Brick Wall": ["A 1v1 specialist, he will ground aerial forwards with his elite body work, and give Gorillas trouble too.",
		"Can be burnt with speed by leading forwards, but sitting under a slow entry you can be confident he will at least halve the contest."],
	"Dasher": ["In defensive 50 he looks to move the ball with pace, either with a raking boot to take bulk metres, or running it out with leg speed and overlapping handballs."],
	"Distributor": ["More often than not a distributor is responsible for your kick ins.",
		"In rebound 50 scenarios he will bite off ambitious kicks that other players would not dare, and he can hit them more often. You feel safe when the ball is in his hands."],
	"Lockdown": ["It's a mindset. He sticks to ground level and applies pressure, sort of like a contested bull but in the backline, plays on dangerous goalsneaks or sharpshooters."],
}
## What a dormant DNA does, his words (17 Dec 2026), on its tap sheet.
const DORMANT_WORDS := "Still does these behaviours, but without the efficacy boost."
## The start of a DNA's tap key (TraitLink): "dna:Playmaker|Legend".
const KEY_SCHEME := "dna:"


## Its tap key for TraitLink: "dna:<name>|<tier as shown>".
static func key(d: Dictionary) -> String:
	return KEY_SCHEME + name_of(d) + "|" + tier_of(d)


## [name, tier as shown] from a tap key; [] for a key that is not a DNA's.
static func parse_key(k: String) -> Array:
	if not k.begins_with(KEY_SCHEME):
		return []
	var parts := k.substr(KEY_SCHEME.length()).split("|")
	if parts.size() != 2 or not WORDS.has(parts[0]):
		return []
	return [parts[0], parts[1]]


## The tap sheet's lines: [name, "Football DNA, Legend", his first line, his other lines..., the dormant note].
static func sheet_lines(k: String) -> Array:
	var nt := parse_key(k)
	if nt.is_empty():
		return []
	var words: Array = WORDS[nt[0]]
	var out := [str(nt[0]), "Football DNA, %s" % (str(nt[1]) if str(nt[1]) != DORMANT else DORMANT.to_lower())]
	out.append_array(words)
	if str(nt[1]) == DORMANT:
		out.append(DORMANT_WORDS)
	return out
