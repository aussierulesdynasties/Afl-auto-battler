# State leagues, first slice part one: evidence (row 128, 2026-12-06)

What this part builds, from the slice the director approved ("Build it, real stats"): state men rated from
their real 2026 stats, the VFL, SANFL and WAFL seasons played beside the AFL on their real 2026 draws, and
every state match decided by a quick result model measured from the full match engine. Part two (a career
at a state club, the AFL job letter, state boards and sacking, the Forge, list turnover) follows in its own PR.

## Ratings (tools/state_leagues/rate.py, data/state_leagues/state_attributes_2026.csv)

1,720 state-only men rated on the AFL scale from their 2026 stats, lowered by the measured gap between the
leagues. A man with few games is pulled toward the level of his age and club. Average overall rating:

| League | Regular men | Few games | No games |
|---|---|---|---|
| VFL | 58.2 | 48.5 | 49.3 |
| SANFL | 59.7 | 51.2 | 52.0 |
| WAFL | 57.6 | 48.3 | 47.9 |
| AFL (for scale) | 68.6 | | |

Every state club's picked side rates below the average AFL man (tests/test_state_seasons.gd, `_test_ratings`).

## The draws (tools/state_leagues/build.py, data/state_leagues/*_fixture_2026.csv)

The real 2026 draws: VFL 21 rounds and 198 games, SANFL 19 and 90, WAFL 20 and 90; every club plays 18.
Each round is played in the AFL week its real date fell in, counted back from the AFL's last round, so a
longer or shorter AFL year keeps the same gap to its end. Finals follow one a week: the VFL's top ten with
wildcards (five weeks, its Grand Final in the AFL's preliminary final week), the SANFL's and WAFL's final
five (four weeks). From 2027 the same draw is played with the clubs shuffled by the season's seed.

## The quick result model (tools/audit/state_quick_impl.gd, tools/state_leagues/quick_fit.py)

Measured from 3,000 full-engine matches between state-rated sides, played on GitHub through audit.yml
(four jobs of 750 seeded matches, seeds 1001 to 4000, about 7.5 minutes a job). A first local run of 362
matches gave home 4.4, slope 2.58 and total slope 2.10; the larger run settles them at the figures below.
A side's strength is the average rating of the side the game's picker names.

| Number | Value | Meaning |
|---|---|---|
| home | 3.0 | points the home side gains |
| slope | 3.07 | points of margin per point of strength gap |
| margin_sd | 28.1 | spread of the margin |
| total_base | 131.5 | match total at average strength (57.76) |
| total_slope | 1.46 | extra total per point of average strength |
| total_sd | 26.1 | spread of the total |
| accuracy | 0.558 | goals over scoring shots |

Finding, not tuned: the full engine scores about 66 points a side between state-rated sides (VFL 130.9 a
match, SANFL 136.6, WAFL 128.2), against real 2026 averages of 88.7 (VFL), 74.8 (SANFL) and 76.1 (WAFL)
points per team per game. The quick model copies the engine, so the coach's own full-engine state games and
the quick ones score on one scale. Matching the real totals would be an engine question for the director.

## Cost to Sim the week

Measured inside the game's own week (StateLeagues.spent_usec around every state round played):

| Run | AFL weeks | Whole week | State leagues | Share |
|---|---|---|---|---|
| tests/test_state_seasons.gd `_test_career_weeks` | 6 | 18.1 s | 0.51 s | 2.9% |
| The same, run again | 6 | 30.8 s | 1.22 s | 4.1% |
| A whole season, Melbourne, seed 777 (scratch probe) | 29 | 146.2 s | 4.29 s | 3.0% |

The PC was at 96% load from other sessions' Godot runs, so the absolute times are high; the share is the
figure. The target is under 5%. A standalone club's men do not change within a season, so its strength is
worked out once a season and kept; a reserves side's is worked out the week it plays. In the whole-season
run all three state seasons finished with a premier (VFL Werribee, SANFL North Adelaide, WAFL South
Fremantle) before the AFL's season ended.

## Part two: a state career, and the cost once state men develop

Part two gives the state men the game's development: match XP, a week's training, spending and ageing.
Done every week in all three leagues, that took 15.6% of Sim the week, then 11.6% after same-result
speed-ups to trait search and ageing. The director's ruling (2026-12-06, "Your league weekly"): the league
a state coach coaches in develops every week; the other leagues, and all three in an AFL career, bank
their matches and ageing and pay them at once when their season ends, by the same rules.

Measured with a scratch probe (eight AFL weeks from the 2027 start, seed 4242) and the suites. "His
matches" are the state coach's own games on the full engine, his week's match as an AFL coach's is, so they
are counted apart from the leagues' cost:

| Career | Weeks | Sim the week | His matches | State leagues | Share |
|---|---|---|---|---|---|
| AFL career (probe) | 8 | 17.6 s | - | 0.73 s | 4.3% |
| AFL career (state_seasons suite) | 6 | 11.1 s | - | 0.47 s | 4.5% |
| SANFL coach, Glenelg (probe) | 8 | 19.6 s | 2.5 s | 0.94 s | 5.0% |
| VFL coach, Werribee (probe) | 8 | 17.1 s | 2.2 s | 1.00 s | 6.3% |
| VFL coach, Werribee, his whole season (state_career suite) | 28 | 41.1 s | 6.4 s | 3.1 s | 8.2% |

The whole VFL season runs higher because its last weeks fall in the AFL finals, when the AFL plays four
or two matches a week while the VFL still plays a full week. Other sessions'
Godot runs were loading the PC; the share is the figure.

## Not exercised

- The screens of a state career (the start choice, the club picker, the State Hub): part 2b.
- A coach taking a club mid-season in a league that is banking its season (it pays the bank when he
  arrives): the code is in, no test reaches it.
- An AFL man's state games write nothing back to him (stats, form, injuries): as approved for this slice.
- Tasmania's VFL side stays standalone after the AFL's Tasmania enters in 2028.
