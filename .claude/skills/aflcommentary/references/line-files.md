# The line files

```
## goal_calm | calm | - | Goal, settled | Any goal that isn't a big moment
That's a goal.
```

`## id | mood | slot | title | when it plays`, then one take of the line per row. `#` starts a comment.

- **id** names the clips: `goal_calm_01`. Never rename a section that has been recorded.
- In a counted section (`runs`, `goal_tally`) the order of the lines is their meaning. Don't reorder them.
- **mood** picks the Tone from `tones.json`. Caller: play, big, calm. Stats man: dry. Boundary: warm, steady.
- **slot** `-` stands alone. `name>` plays after a name, `>name` before one. The same for `club`. `name>town` and `club>coach` go between two
  recordings. A line about one side or one man needs a slot, or nobody knows who it's about.
- **when** is the trigger in plain words. The code's condition must match it exactly.

Blanks are filled when the list is built, one recording for each value, always in words: `{club}` `{ground}` `{margin}`
`{n:6-24}` `{crowd}` `{games}` `{goals}` `{streak}` `{place}` `{part}` `{injury}` `{weeks}`.

Names come from the game's data, plus `coaches.txt`, `towns.txt` and `extra_players.txt`.
