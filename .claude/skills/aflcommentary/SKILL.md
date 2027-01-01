---
name: aflcommentary
description: The game's three commentary voices (the caller, the stats man, the boundary rider) - who they are, how a real AFL call is built, the 2026 rules traps, the Suno method, and the files that make the recording list. Use it whenever you write, change or review a commentary line, add a player, ground, coach, occasion, DNA or Game Plan to the recordings, rebuild the recording list, cut a Suno take into clips, or build the code that picks which line plays. Extends docs/specs/live-commentary.spec.md, footybrain and writing-skills:de-ai.
---

# aflcommentary: three voices calling the match

The director records the voices on Suno. We write every line. The match engine decides which line is true, and only a
true line plays. A plain "Marsh. Goal." at the right instant beats a clever sentence two seconds late.

## The three voices

| | The caller | The stats man | The boundary rider |
|---|---|---|---|
| Who | Calls it as he sees it. Excitable, fair, friendly | Dry, exact, teaches a little, predicts from the quarters so far | Professional, warm. Facts and context only |
| Owns | Live play, names, the score | Dead time: one number and what it means | Injuries, milestones, the ladder, who a win matters to |
| Sentence | Clipped present tense | Full, short, flat | Full, plain, ends on the fact |
| Emotion | Climbs to the goal, then lets the crowd have it | Flatter than the moment | Calmer than the moment |
| Never | Takes a side, judges a kick before it lands | Says a player's name (the caller does), says "momentum" | Diagnoses, guesses weeks, says how bad it looks |

## Before you write a line

1. What must be true for this line to play? If the game can't know it, don't write it.
2. Is it one of the caller's short beats, or a dead-ball line? Live beats are one to six words.
3. Would it be wrong in a different match? "Again" needs a first time. "Lead" needs a lead. "Late" needs the clock.
4. Read `references/rules-and-words.md` for 2026 rules and words that give a writer away.
5. Say it aloud. Then run the line past the checks in `references/craft.md`.

## Where names go

A name is its own clip. It starts or ends the line, never sits inside it, so there is one join.
`Daicos.` + `Gets it out the front.` Lines that need this say `name>` (name first) or `>name` (name last).
A player with no recorded name is called by number: `Number twenty-four.`

## Files

| File | What it is |
|---|---|
| `lines/caller.txt`, `stats.txt`, `boundary.txt` | Every line. Format in `references/line-files.md` |
| `lines/coaches.txt`, `towns.txt`, `extra_players.txt` | Names the game's own files don't hold |
| `scripts/tones.json` | Each voice's Tone text for Suno, by mood, and the voice test |
| `scripts/build_recording_page.py` | Makes `docs/commentary/recording-list.html` and `takes.json` |
| `scripts/page.html` | The page's template |
| `scripts/cut_take.py` | Cuts a downloaded take into named clips |

After any change to a line, a tone or the names: `python .claude/skills/aflcommentary/scripts/build_recording_page.py`.
Commit `takes.json` with it. A take that's in `takes.json` never changes, so recordings stay matched. New lines go into new
takes at the end. The one exception is `--fresh`, which repacks everything: never once a take has been recorded.

The director edits prompts on the page. Before changing lines, read his edits (the page's database, or "Copy all my changes")
and bring them in with `--import changes.json`. His wording wins.

## References

- `references/craft.md`: what the great callers did, the shapes of a call, energy, silence, turn-taking, checks
- `references/rules-and-words.md`: 2026 rules, score and margin wording, words to use, phrases to leave alone
- `references/stats-benchmarks.md`: what a lead is worth, par for a quarter, set shots
- `references/boundary.md`: injury wording and what she may claim
- `references/suno.md`: the recording method, step by step, and what can go wrong
- `references/line-files.md`: the format of the line files
- `docs/research/AFL_COMMENTARY_VOICES_RESEARCH.md`: the full research, with sources

## Standing rules

- DNA is written from the director's own words in `docs/DNA.md`. Never "jobs". Never say a higher tier does it more often.
- Never say which Game Plan is better. Say what it gives and what it costs.
- Original lines only. No broadcast transcripts and no real caller's catchphrase.
- Commentary reads the match and never touches it. Anything important is also on the screen, for a muted phone.
