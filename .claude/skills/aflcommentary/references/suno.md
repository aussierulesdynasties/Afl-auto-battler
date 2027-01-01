# Recording on Suno

Read 28 December 2026. Nothing here has been tried by us in Suno, so the voice test comes first.

## Settings

Create > Speech (beta) > Advanced. Background music Off. Variety all the way left. Vocal gender set. Paste Tone and Script
from the recording list.

## How our prompts are built, and why

| Choice | Why |
|---|---|
| "Australian accent" first and last in Tone | Suno warns that accents wander, and gives British to Australian as its example |
| "No background music." and "No singing." in Tone | Music has leaked in with the switch off |
| Same Tone every time for a mood | Changing it changes the voice more |
| One line per paragraph with a blank line between | Gives gaps to cut at |
| A throwaway first and last line | Starts are slow and endings get clipped |
| 25 lines, or 40 names, under 3,000 characters | Longer scripts get rushed, dropped or read twice |
| Numbers in words | Digits are misread |
| No brackets, tags or directions in Script | They may be read aloud |
| Normal spelling first, sound spelling only for a name that fails | There's no pronunciation control |

## The voice test

Record the test take three times with nothing changed. Listen back to back. If all three sound like the same Australian,
carry on. If not, stop before spending a month's downloads: Speech can't lock a voice between takes, and that's the
biggest risk in the plan.

## Then

1. Record one voice at a time, all of one mood in a sitting.
2. Listen to the whole take before downloading. Downloads are capped by the month: 20 on Pro, 60 on Premier, 120 on
   Platinum. The free plan has none. Making takes is cheap, so make several and download one.
3. Reject a take with a dropped, doubled or changed line, music, echo, a wandering accent, or a different man.
4. Save it as the take's name, WAV if offered: `caller-001.wav`.
5. `python .claude/skills/aflcommentary/scripts/cut_take.py caller-001.wav`. It refuses when the gaps don't match the
   lines. A match doesn't prove the words, so listen to the clips.

## If the voice drifts

A fixed-voice tool saves one designed voice and reuses it. ElevenLabs and the free local Qwen3-TTS were the two best on
paper. ElevenLabs costs money: no spend without the director's written yes. The scripts and the cutter work the same.
