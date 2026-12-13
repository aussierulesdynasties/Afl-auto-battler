# Player rating rebuild (approved 2026-11-25)

The director's rulings are Director Bible rule 4.2.30a; this file is the approved blueprint with his five
amendments written in. Where this file and the bible disagree, the bible wins.

## 0. Earlier rulings replaced

| Earlier ruling | Replaced by |
|---|---|
| 11-15 rulings 2 and 20: skills and OVR rated against his AFL position | One league-wide scale (mandate 2) |
| 11-15 ruling 2: OVR = official AFL Player Rating | OVR worked out from attributes (mandate 3); real players' OVRs will move |
| 11-15 ruling 10: Goalkicking = goals a game | Finishing becomes **Goalkicking**; goals a game moves to **Forward craft** |
| 11-17: past-peak take-back of 40-100% | Age curves for each attribute (§4), applied a little each round |
| `data/ovr_overrides.csv` (23 rows) | Deleted, not converted. The POT override rows stay. |
| 11-15 "No invented stats", for speed only | Speed estimate for players with no GPS record (§2): position base plus a bounces and pressure bump, capped at 68 |
| Calibration (15 team stats within ±7% of real AFL) | Goes red when the data changes in Phase 4; the sim is retuned. Balance stays his call. |
| 11-25 out-of-position cut (§2) | No cut: OVR and play are attribute-driven (director ruling on #2344, 30 Nov 2026); `Rating.cut` and `Rating.line_cut` return 0 since #2415 |
| 11-26 stretch curve `Rating.STRETCH` (§3) | One league slope, each position on its own average (director, master sign-off on #2344, 29 Nov; #2372); weights and averages re-set 1 Dec (#2415) |

## 1. Teardown list

**Files deleted**
- `data/engine_scale.csv`, `tools/wheelo/engine_scale.py`, `tools/wheelo/engine_targets.csv` (Phase 4).
- `tools/wheelo/fit.py`, `fit_copy_pool.gd`, `copy_pool.py`, `data/copy_pool.csv` (Phase 3).
- `tools/wheelo/weights_pre2012.json`, `weights_report.py` (Phase 3).
- `data/ovr_overrides.csv`, `data/rating_stats_2026.csv` (replaced by `data/attributes_2026.csv`) (Phase 3/4).
- The rating mirror in `tools/sim_harness.py`; its 5 importers re-pointed (Phase 8).

**Code removed**
- `Skills.gd` whole (`engine`, `_load_scale`, `migrate`), replaced by `Attributes.gd`.
- `Prospects`: `fit_attributes`, `UNRATED_KEYS`, `project` (RANK_BANDS, readiness), copy-pool shaping.
- `Ratings.gd`: `derive_all`, `METRIC_SPECS`, `ATTR_BLENDS`, `ROLE_BLENDS`, `rate_on_record/honours/rehab`,
  `HONOURS_*`, `ROLE_WEIGHTS`, `LINE_FIT`, `rate_overall`, `overall_per_point`, `ATTR_ADJUSTMENTS`,
  `ROLE_CORRECTIONS`. Team selection stays, re-pointed.
- `GameDB`: `_load_rating_stats`, `_apply_rating_stats`, `set_player_ovr`, `_rate_few_games`, `baseline_overall`.
- `GameState`: `_recompute_ratings` and the `season_start_ov` bookkeeping.
- `Potential`: `outlook`, `reachable_peak`, `AGE_HEADROOM`, `ROLE_CAP`. `assign` stays.
- `Growth`: OVR-point pricing and OVR breakouts (rebuilt on attributes), the dead `over_gains`.
- `MatchSim`: the `STAR_OVR` read of stored OVR (uses derived OVR). `Squad`: the `team_star` term.

**Player and save fields removed:** `overall`, `value`, `rates`, `norm`, `role_scores`, `attr_unrecorded`,
`season_start_ov`, `baseline_overall`.

## 2. Attributes: 18, 1-99, one scale for every position

**Scale.** Rate stats: the league's 2nd percentile is 1, its 98th is 99. Per-game counts: zero is 1, the 98th
percentile 99. A stat a season does not record is left out. Height and weight stay as measured body facts.

| Group | Attribute | Real-player recipe (Wheelo) | What it drives in the match |
|---|---|---|---|
| Physical | Speed | GPS top speed, 32.5 km/h = 70 up to 36.0+ km/h = 98 (`C:/kt/speed`); no GPS, a combine 20 m time: 2.80 s = 90 up to 3.10 s = 50; neither: estimate (below) | Open-field separation, line-breaking runs, chase-down tackles (tackling 20%) |
| | Endurance | Time on ground 40 + uncontested possessions 30 + pressure acts 30, the blend re-scaled onto the 2nd-98th percentile 1-99 (director, 2026-11-27: "re-scale the blended result back onto the league's 2nd–98th percentile (1–99) scale so elite gut-runners still reach 95–99") | How fast he tires (`MatchSim:5899`, `Workload:65`); tackling 20% |
| | Strength | Weight for height 50 + contested possessions a game 50 | Breaking tackles, one-on-one and ruck contests |
| | Work Rate | Uncontested possessions 50 + uncontested marks 30 + pressure acts 20 (director, 14 Dec 2026), against what his position, height and weight usually produce | How hard he runs when the ball isn't coming to him: spread, link-up, second efforts |
| Technical | Kicking | Efficiency 50 + metres gained per kick 50 | Kick range, ball use, disposal (56%) |
| | Handballing | Efficiency 60 + handball metres gained 40 | Holding the ball, disposal (44%) |
| | Marking | Uncontested marks a game | Marks off kicks, kick-or-handball choice |
| | Contested marking | Contested marks 50 + attacking one-on-one win % 50 | Attacking side of aerial contests |
| | One-on-one defence | Defensive one-on-one loss % (inverted) 50 + spoils 30 + one-percenters 20 | Spoils, defending packs and leads |
| | Contested ball | CP 30 + ground ball gets 20 + clearances 35 + CP rate 15 | Clearances, centre attendances, wet fumbles |
| | Goalkicking | xScore rating per shot from 2021, goals per shot before | Whether the shot goes in |
| | Ruck | Hitouts 35 + to advantage 30 + win % 20 + ruck clearances 15 | Hitouts |
| Footy IQ | Vision | Goal assists 40 + score involvements 25 + launches 15 + inside 50s 20 | Inside-50 delivery, setting up shots |
| | Reading the play | Intercept possessions a game | Intercepts, roaming, back-half ball use |
| | Pressure | Pressure acts 70 + tackles 30 | Tackling 60%, zone pressure, minders |
| | Forward craft | Goals a game 50 + marks inside 50 30 + marks on the lead 20 | Which forward is the danger and gets the shot |
| Mental and durability | Discipline | Frees against 70 + clangers 30 (inverted) | Clangers, frees, 50s, reports |
| | Durability | Share of club games played | Injury chance (`Injuries:45`), soreness |

**Dropped:** `star` (OVR's job; Squad's contest composite becomes 0.48 mid contest, 0.27 ruck, 0.25 mid
disposal), `carry` (its reads go to Speed and Work Rate), `accuracy` (now Goalkicking). Endurance stays: Work Rate
and time on ground correlate only 0.20 across 2026, so the card grows to 18 (director, 2026-11-25: "Keep **both**
**Speed** and **Work Rate**").

**Speed, Strength and Work Rate (director, 2026-11-25, locked: "Stop overcomplicating the regressions and stop
asking tuning micro-questions").** Speed with a GPS record: the straight line above, his best record. Without one:
Small (Gen Def, Gen Fwd) 62, Mid (Mid, Mid-Fwd) 56, Key (KD, KF) 45, Ruck 32, plus 0 to +10 from bounces and pressure
acts a game, capped at 68 so no estimate passes a measured sprinter; no height penalty; his card marks it estimated.
Strength: weight for height is his weight against the list's line for his height (84.2 kg at 188 cm, +0.89 kg a cm),
2nd percentile 1, 98th 99. Work Rate: the blend's residual after position, height and weight (least squares over
12+ game players), 2nd percentile 1, 98th 99. Uncontested possessions =
contested possessions x (100 - CP rate) / CP rate. A combine 20 m time with no GPS (132 listed players): a straight
line, 2.80 s = 90 and 3.10 s = 50, whatever his position (director, question box). Speed records spell clubs as a
code, a name or not at all: a name two listed players share matches only a record whose club is his.

**Work Rate's mix (director, 14 Dec 2026).** Asked what Work Rate does in the brain: "a: but we need to rework the
weights i guess" (a = how hard he runs when the ball isn't coming to him). His idea: "i guess uncontested marks would be
a decent metric too, maybe? shows ability to get into space". Shown two mixes with names: "a: but needs to be tuned a bit,
89 is too high for langdon". The mix is uncontested possessions 50 (handball receives plus uncontested marks: the two add
up to it at 0.997 over 2026), uncontested marks 30 again, pressure acts 20 (out since 29 Nov, back on this answer). It
replaces inside 50s and rebound 50s 80, bounces 20. Seasons before 2012: uncontested possessions 50, uncontested marks 30.
Check, never a setting: the AFL published the average km a game of each club's top five runners in 2020 and 2021
(afl.com.au news 511202 and 686230, 180 entries). Take one of them and a club-mate outside the five: the mix rates the
runner higher 71 times in 100, the old mix 61, a coin toss 50; uncontested marks alone 68, bounces alone 52.
Langdon: the new mix lifted all 14 Wings by about 2.6, because Wings were the one position step 7 did not hold on its
average. They are now (`AVERAGE_12DEC`), and his card is 86, not 89 (84 before). Ratings benchmark, 31 targets: average
gap 2.6 (2.2 before). 300 of 724 overalls move, 232 of them by 1 and 16 by 3 or 4; the league's average card stays 76.2.

**The 2026 start's own steps (`tools/wheelo/finish_2026.py`, 12 Dec 2026).** `data/attributes_2026.csv` is the recipes
above and then these, in this order. Until 12 Dec they lived only in the file, so a rebuild undid them. Past starts are
the recipes alone.

| Step | What it does | Decided |
|---|---|---|
| Old spread | Marking, Endurance and Work Rate keep the new order of the players on the 30 Nov file's spread, 1-92; a Speed over 70 keeps 22/28 of what is over 70 | 1 Dec, #2415 |
| His list | 72 players' weighted skills moved together until the overall read the number the director gave or passed | 1 Dec, #2415 |
| Volume | Kicking and Handballing: 60% the recipe, 40% kicks or handballs a game (5+ games) | 1 Dec, #2415 |
| Roles | 67 players rated at a position other than Wheelo's: 7 his calls, 14 Wings (his call, 12 Dec; the four Champion Data lists as defenders keep the back line as their second), 42 by the shape of their skills, 4 in the file only | 1 Dec, #2415; 12 Dec |
| Landing | 36 players' last point or two onto the signed-off list, on one skill (two take more) | 1 Dec, #2415 |
| After | McCluggage's skills up 9; five rucks' Ruck on their own hit-out numbers. The shape stays; the overall is the three seasons' (Gawn 95) | 4 Dec, #2521; 11 Dec, #2650 |
| Three seasons | Every player with a season in 2024-26 (720 of 724) lands on his three-season overall. His skills are as the recipes rate each season; a season of under 6 games is left out unless it is all he has; 2026 weighs half, 2025 0.3, 2024 0.2, each times its games out of 22; his games (Durability) are a tenth of the overall; each position's regulars (12+ games in 2026) keep the average they read on 12 Dec, the Wings 78 (14 Dec); a Wing reads his Wing weights alone. Speed never moves: his other weighted skills move together, whole points, until the game's overall reads it, then a last point on one skill. Replaces the 4 Dec lift-only raise (#2521) | 12 Dec |
| Picks | The director's own overalls, landed the same way, last: Dawson 89, Xerri 84, Elliott 83, Idun 83, McCreery 81, Hill 80 and Acres 76 (both Wings) (`picks.csv`) | 12 Dec |

The one-off decisions are tables in `tools/wheelo/start_2026/`, a reason on each row. `heights.csv` there holds the
heights these ratings were worked out on, for the 178 players whose height the 11 Dec club lists changed.
`python3 tools/wheelo/attributes.py 2026 --diff` shows how a rebuild differs from the file (nothing, as of 12 Dec).
Speed comes from the speed records in `C:/kt/speed`; where they are not, a rebuild keeps the file's Speed and
speed_src, so it gives the same file anywhere. Change a 2026 rating in these tables or steps, never in the file alone.
The list's skill moves were worked out on the 1 Dec weights. For the 720 players the three seasons land, the list,
landing and after rows now leave only the shape they give his skills (and any Speed they move); their overalls
(on the 1 Dec scale) no longer decide his.

**In-match modifiers:** fitness (energy ×0.80-1.05), form, wet weather and opponent pressure. **No out-of-position
cut (director ruling on #2344, 30 Nov 2026):** a player in another line plays with his own attributes; `Rating.cut`
and `Rating.line_cut` return 0 (#2415). Which position a spot counts as still follows "The line decides"
(`Rating.spot_position`). The cut below is the 2026-11-25 record, replaced. **Out of position (amendment, replaced):** cuts Footy IQ and Technical attributes only, never Speed,
Strength or Endurance (nor Work Rate, a Physical attribute, nor Discipline or Durability); the cut grows with
positional distance. Sizes (director, question box): 5% a step along KD, GD, Mid, Mid-Fwd, Gen Fwd, KF, at most 25%;
into or out of the ruck 25%; except KD to KF or KF to KD (swingman) 10%, and KD or KF moved to Mid 20%. Each
Technical and Footy IQ attribute plays at (1 - cut) while he is there. Which position a spot counts as (director, 2026-11-25, question box: "The line decides"): in each line, whichever position of that line is closest to his own (forward line KF, Gen Fwd or Mid-Fwd; midfield Mid or Mid-Fwd; back line KD or GD; ruck Ruck), so no cut inside his own line. A KD or KF anywhere in the midfield takes 20% (same day: "20%, as you ruled").

**Lines.** His line is his AFL position's: KD and GD back, Mid and Mid-Fwd midfield, Gen Fwd and KF forward, Ruck ruck (in 2026 the club listing agrees for every player). Since #2415 there are eight positions: a Mid-Forward counts in the midfield and the forward line, a Forward-Mid in the forward line (`Rating.LINE_OF`, `Rating.LINE_POSITIONS`). Since 12 Dec 2026 there are nine: the Wing (director) is a midfield position
on its own weights, next to Midfielder in `Rating.ORDER`; in the back line a Wing counts as a Gen. Defender, up
forward as a Mid-Forward. A Wing by position is a natural wing (`Roles.is_wing`) and takes a wing spot before the
rest of the midfield (`Roles.mark_wings`); a generated player is never one. His second line (director, 2026-11-25, question box: "Where CD rated him"): a line Champion Data rated him in for a season of 5+ games in the three seasons before the data season, other than his own, the one with more games if two (`line2` in the attributes files). Wheelo keeps no position for 2012 or 2014-18, nor before 2012, so the 1990-2020 starts have none.

| From \ to | KD | GD | Mid | Mid-Fwd | Gen Fwd | KF | Ruck |
|---|---|---|---|---|---|---|---|
| KD | 0 | 5 | 20 | 15 | 20 | 10 | 25 |
| GD | 5 | 0 | 5 | 10 | 15 | 20 | 25 |
| Mid | 10 | 5 | 0 | 5 | 10 | 15 | 25 |
| Mid-Fwd | 15 | 10 | 5 | 0 | 5 | 10 | 25 |
| Gen Fwd | 20 | 15 | 10 | 5 | 0 | 5 | 25 |
| KF | 10 | 20 | 20 | 10 | 5 | 0 | 25 |
| Ruck | 25 | 25 | 25 | 25 | 25 | 25 | 0 |

## 3. Derived positional OVR

OVR(player, position) = 78 + K × FACTOR × (Σ weight × attribute ÷ 100 − MU[position]), rounded, within 46-99
(`Rating.of_attrs`, `Rating.stretch`); his AFL position's weights, or the spot's. K = 0.828, one league slope
(director, master sign-off on #2344, 2026-11-29; weights and averages re-set 1 Dec 2026, #2415; rescaled 12 Dec 2026). MU is the mean
weighted sum of that position's 2026 regulars on these weights, so a position's average regular reads 78
(`Rating.MU`). A Key Forward climbs at 0.80 of the slope (`Rating.FACTOR`; director, 30 Nov: key forwards were
over-rated). The two dual roles are blends (`Rating.BLENDS`, `BLEND_MAIN` 0.7): a Mid-Forward is rated 70% as a
Midfielder and 30% as a Gen. Forward, a Forward-Mid the other way round (director, 1 Dec: "70/30"); their columns
below are those blends. The Wing's MU (50.58) is its 14 players' mean weighted sum on their three-season skills
(12 Dec 2026). Example (`Rating.gd`): Max Gawn's Ruck sum of 69.1 reads 78 + 0.828 × 20.2 = 95 (93 on the 1 Dec scale, his number, director 11 Dec 2026). Worked out
when shown or used, never saved, never fed back. A point of XP costs its weight times the slope
(`Growth.xp_per_point`). Durability weighs 0 (priced in Worth instead).

Replaced by #2372 (2026-11-30), kept as the record: OVR(player, position) was the stretch of Σ weight × attribute ÷ 100, rounded; his primary position or the slot's.
Worked out when shown or used, never saved, never fed back. The stretch (director, 2026-11-26, question box: "Keep
the 17 attributes untouched on the 1–99 scale, and apply a clean monotonic stretch curve inside `Rating.ovr()`") is
a straight line between [weighted sum, OVR] points 53→62, 60→72, 67→81, 72→90 and 87→99 (`Rating.STRETCH`), and
the end segments' slopes past the ends, within 1-99. Past 72 the climb flattens so the best season on record
(Jonathan Brown 2006, 86.8) reads 99 and greats spread out (my call; his words gave "~72+ raw → ~89–92"). Example: a
weighted sum of 63.5 reads 72 + 3.5 × 9 ÷ 7 = 76.5, OVR 77. A point of XP costs its weight times the stretch's slope
where he is (`Growth.xp_per_point`). Durability weighs 0 (priced in Worth instead). Work Rate has no starting weight; Phase 4 measures one.

| Attribute | KD | GD | Mid | Wing | Mid-Fwd | Fwd-Mid | Gen Fwd | KF | Ruck |
|---|---|---|---|---|---|---|---|---|---|
| Speed | 8 | 6 | 8 | 14 | 8.3 | 8.7 | 9 |  |  |
| Endurance | 2 | 2 | 7 | 18 | 5.5 | 3.5 | 2 | 2 | 5 |
| Strength | 11 |  | 3 |  | 2.1 | 0.9 |  | 8 | 4 |
| Work Rate |  | 8 | 11 | 22 | 9.2 | 6.8 | 5 |  | 10 |
| Kicking | 11 | 11 | 14 | 14 | 12.2 | 9.8 | 8 | 5 | 6 |
| Handballing | 8 | 5 | 11 | 4 | 7.7 | 3.3 |  |  | 6 |
| Marking | 11 | 10 | 4 | 8 | 5.5 | 7.5 | 9 | 13 | 5 |
| Contested marking | 10 | 2 |  |  | 2.4 | 5.6 | 8 | 22 | 10 |
| One-on-one defence | 17 | 12 |  |  |  |  |  |  |  |
| Contested ball |  |  | 24 |  | 16.8 | 7.2 |  |  | 15 |
| Goalkicking |  |  | 2 |  | 5.3 | 9.7 | 13 | 22 |  |
| Ruck |  |  |  |  |  |  |  |  | 29 |
| Vision |  | 4 | 3 | 8 | 4.2 | 5.8 | 7 |  | 6 |
| Reading the play | 17 | 22 |  | 4 |  |  |  |  |  |
| Pressure | 3 | 14 | 11 | 6 | 13.1 | 15.9 | 18 | 1 | 4 |
| Forward craft |  |  |  |  | 5.4 | 12.6 | 18 | 25 |  |
| Discipline | 2 | 4 | 2 | 2 | 2.3 | 2.7 | 3 | 2 |  |

These are the director's weights of 1 Dec 2026 (his per-weight notes on #2344, recalculated; `Rating.WEIGHTS`, #2415),
and the Wing's of 12 Dec 2026; each position sums to 100. They replace the 2026-11-25 starting table and its Phase 4 measuring plan (per position,
+10 on one attribute for every player there, 1,000 paired matches, the margin each attribute buys its weight). Phase 8 recalibrates colour cuts and grades to the stretched scale. Thresholds on it
(director, 2026-11-26): star and extension 85, news 79, replacement player 71, POT to learn a third position 91, POT
caps 96 for midfielders and 94 for everyone else.

Rescaled 12 Dec 2026 (director: 'Use one real scale', after the 31-player Ratings benchmark): every OVR, POT,
hand-set potential and threshold moved by new = 78 + 0.72 x (old - 70), so the game plays as before; against the
benchmark targets OVRs now average about 2.6 points off (6.1 before).

## 4. Generation, progression, economy

**Draftees.** One of the 12 types each. Ranges: each attribute's 10th-90th percentile among real
first-season players of that type, aged 18-20, Wheelo 2012-25. A first season counts toward every type he held in
any season of his career; a ruck's counts at any debut age (director, 2026-11-25, question box: "Type he held
later", "Any debut age"). Built by `tools/wheelo/league.py` into `data/draftee_ranges.csv`. A draftee's attributes are built bottom-up
(director, 2026-11-26, question box: "Generate draftee attributes bottom-up from archetype rookie baselines with
independent per-attribute variance plus a pick-tier offset so derived starting OVRs land around ~58–64 for Pick 1,
~52–58 for First Rounders (2–18), and ~44–52 for later picks"; "do NOT draw a target OVR first"; on the 12 Dec scale about 69–74, 65–69 and 59–65). His type's
baseline is the middle of each p10-p90 range; every attribute but Discipline moves up or down the same amount so
the baseline reads his pick's level (`Prospects.PICK_LEVEL`: pick 1 71.5, picks 2-18 68.6 down to 65.8, picks 19-60 64.3
down to 60, an unranked man a late pick); then each attribute moves on its own, uniform within ± 0.2 of its range
(`SPREAD`); then his class's strength shift. His OVR is read from the result. POT by pick (`Potential.DRAFT_POT`,
his words: "Pick 1 POT to ~84–90, Picks 2–5 to ~80–86, First Round (6–18) to ~74–82, and Rounds 2–3 to ~64–76 (with
rare late-pick gems)"; on the 12 Dec scale 88–92, 85–90, 81–87 and 74–82): uniform in the pick's band; a pick from 19 on is a gem 1 in 30 and draws 85-90; plus his
class's ceiling. A player under 22 is never retired for a low OVR. The line within each tier, the 0.2, the gem odds
and band are my calls. The Forge, expansion lists,
depth pools and state leagues use the same ranges.

**Progression.** XP (2/3 matches, 1/3 training, VFL half) buys attribute points; the plan picks which; a point
costs more the higher the attribute. No gains once derived OVR at his primary position reaches POT (11-23).
Age curves a little each round: Endurance, Durability, technical and Footy IQ measured year on year in Wheelo
2012-25 (`data/age_curves.csv`, same script); Discipline XP only. Speed grows to 23, holds to 26, −1.5 a season from 27, −3 from 31; Strength grows to
26, holds to 31, −1 a season from 32 (director, 2026-11-25, question box: "Blueprint curves").
Breakouts: same rate, +4 to +6 on his three most heavily weighted attributes. Types retested each season.

**Economy.** Worth = 0.50 × OVR at his best position + 0.20 × Form + 0.30 × POT − 1.08 a year past 29 (the durability factor on the part above `Rating.SCALE_ZERO`), with a
**Durability factor (amendment)** so injury-prone players take a contract and trade discount: 0.85 at Durability 20
or less, 1.00 at 75, 1.05 at 95 or more, straight lines between (director, 2026-11-28, decision 6). Form = last 10 `MatchNotes.match_rating` against his position's league
average, on the OVR scale; under 5 games, Form = OVR.

| Consumer | Uses |
|---|---|
| Contracts | Asking salary from Worth |
| Trades | Now and future kept apart (director, 2026-11-28, ratings decision 3, option B; supersedes "(Worth ÷ 70)^5"): `TradeValue.value` = (phase weight × now + phase weight × future) × contract × durability factor. Now = curve(0.8 × OVR + 0.2 × Form, less 0.72 a year past 30) × availability (last season's games, current injury) × fit; future = curve(part of the way to POT) × runway × cover; curve = ((rating − 27.6) ÷ 50.4)^5, which is (rating ÷ 70)^5 on the 1 Dec scale. The durability factor (0.85 at 20, 1.00 at 75, 1.05 at 95) multiplies the total once, outside the curve, so rebuilders and contenders take the same discount. |
| Draft ranking | OVR·(1−w) + POT·w (w 0.25 and 0.65), from fogged attributes |
| AI selection | Best 0.8 × OVR at the slot + 0.2 × Form; ruck and key posts by position OVR |
| Scouting blur | ±6 per attribute at full uncertainty, scout tiers ×1.25/1.00/0.80/0.65; shown OVR from fogged attributes |

**Past starts (director, 2026-11-25, question box: "Nearest stats").** The 1990, 2000 and 2010 starts rate the
1989, 1999 and 2009 seasons from AFL Tables: each attribute uses the closest count the season kept (kicks for Kicking,
handballs for Handballing, marks for Marking, goals per shot for Goalkicking, goals and marks inside 50 for Forward
craft, tackles for Pressure, hitouts for Ruck, frees against and clangers for Discipline, contested possessions and
clearances for Contested ball, contested marks for Contested marking, one percenters for One-on-one defence, goal
assists and inside 50s for Vision, % of game played 40 and uncontested possessions 30 for Endurance, AFL Tables keeping no pressure acts), a game, on that season's league scale; an
attribute the season never recorded takes his position's average. The 2020 start (2019 season) is in Wheelo.

## 5. Phases (each its own PR, green CI, auto-merge)

Director, 2026-11-25: "Fold Phase 2 into Phase 4—skip any temporary bridges or backward-compatibility
detours." "i dont care about old saves": no save upgrader, no frozen curves; a career saved before Phase 4 does not
load after it. Lists and weight tables for his review go in `REVIEW.md` at the repo root (gitignored).

| # | What lands | Proof |
|---|---|---|
| 1 | `Attributes.gd` (one list, groups, labels) replaces the 6 copies; `Rating.ovr(p)` wraps the OVR reads (still returns stored OVR) | Suites green; paired balance zero change |
| 2 | Folded into 4 (director, 2026-11-25) | |
| 3 | Wheelo rewritten for 18 attributes, league-wide: `attributes_2026.csv` (`tools/wheelo/attributes.py`); fitters, copy pool, weights, `rating_stats`, `ovr_overrides` deleted; 2027 lists in `REVIEW.md` | His read of the lists |
| 4 | Lands with 3, 6 and 7 as one PR: draftees, the Forge, progression and the past starts all fit skills to an OVR today, which mandate 1 forbids, and "skip any temporary bridges" rules out keeping them until 6 and 7. The swap: 18 attributes load on one league-wide scale (`engine_scale.csv` and `Skills.engine` deleted), sim reads them directly, out-of-position cut, OVR derived and dropped from saves, sim retuned, weights measured (table in `REVIEW.md`) | Calibration, balance table, his playtest |
| 5 | Economy and AI: Worth with Durability, contracts, trades, draft ranking, selection, blur | Draft, contract, trade suites |
| 6 | Generation: type ranges, classes, Forge, expansion, depth pools, state leagues | Intake and Forge-on-every-start tests |
| 7 | Progression: XP into attributes, POT cap, age curves, breakouts, trait retest | Multi-season audit |
| 8 | UI and words: card in four groups, colour cuts, grades, PlaysLike, Roles, story thresholds; `.hist` careers regenerated | Real taps; captures to him |

### Where it stands (re-checked 2026-12-02 against main)

All three PRs below merged: #2239 (`74eb5379b`, phases 2-4, 6, 7), #2240 (`c1735ee10`) and #2242 (`5a80bef31`,
phase 8). Since then: #2372 ratings lock, Football DNA and synergies x2.5; #2415 step 6.2 (new ratings, dual roles,
POT and Football DNA lists, Big Game); #2442 build 0.1.38. Still open: calibration, the paired balance table and
his playtest (TODO row 200). The table below is the 2026-11-27 record.

**Phase 5 (economy and AI), checked in the code 2026-12-02.** No PR names it, but most of it landed in #2372, on the
derived OVR (`Rating.ovr`, from #2239). A search of `scripts/` for the old model (`ROLE_WEIGHTS`, `scale_overall`,
`position_stretch`, `derive_all`, `ovr_overrides`) finds only a stale comment (`Potential.gd` line 35); stored
`overall` and `value` are dropped from saves (`CareerSave.SKIP_PLAYER_KEYS`).

| Consumer (§4) | In the code | State |
|---|---|---|
| Worth with Durability | `Contracts::worth` (0.50 OVR + 0.20 Form + 0.30 POT, −1.08 a year past 29, × `Contracts::durability_factor` 0.85/1.00/1.05); Form from `Contracts::form` / `note_form` (#2372) | Done |
| Contracts | `Contracts::asking_salary` = `asking_at(worth)`; `asking_after` (#2372); `Ratings::value_of` reads `Rating.ovr` | Done |
| Trades | `TradeValue::value` = (phase weights × now + future) × `contract_factor` × durability factor; `now_rating` takes 0.2 Form, −0.72 a year past 30; `curve` ((r − 27.6) ÷ 50.4)^5 (#2372; (r ÷ 70)^5 before the 12 Dec rescale) | Done |
| Draft ranking | `Draft::_worth`, `DraftScouting::scouted_worth`: OVR·(1−w) + POT·w, `AI_POT_WEIGHT_LEAGUE` 0.25, `AI_POT_WEIGHT_INTAKE` 0.65 (older code, now on `Rating.ovr`) | Done, but on a fogged OVR, not fogged attributes (next row) |
| Scouting blur | Tiers `ClubBudget.SCOUT_UNCERTAINTY` [1.25, 1.00, 0.80, 0.65] (#208). `DraftScouting::projection` blurs the derived OVR (`OVR_SD` 1.58) and POT (`POT_SD` 2.52); no ±6 per attribute, no OVR from fogged attributes | Left |
| AI selection | `Ratings::select_22` → `_line_order` → `line_rating` → `Rating::at_line`: OVR at the slot (#2372). Form is not in it (order = OVR × `Workload.selection_factor`); the ruck is picked on the Ruck attribute then OVR (`Ratings::by_ruck`), not Ruck OVR | Slot OVR done; Form 0.2 and ruck by Ruck OVR left |

Not checked: whether the draft, contract and trade suites (Phase 5's proof) were re-read against these formulas.

### Where it stood (2026-11-27, 18:30 AEDT)

| PR | Branch | Holds | State |
|---|---|---|---|
| #2239 | `claude/rating-rebuild-phase4` | Phases 1, 3, 4, 6, 7 | Ready, auto-merge on, head 966a8c86 |
| #2240 | `claude/endurance-blend` | #2239 plus Endurance 40/30/30 (re-scaled p2-p98), draft-night trades (seller uses his own board, 1% margin), the ruck pillar fix ("Midfield spot only") | Draft; landed through #2242 |
| #2242 | `claude/rating-phase8-ui` | #2240 whole plus Phase 8 (card, colour cuts 85/52/33, PlaysLike, words), regenerated histories | Ready, auto-merge on; red on `promises` |

`promises` (main's #2233) passes 79/79 on #2239 and #2240: its test now reads the rebuilt OVR, lets a backed run
wait out the kid's injuries, and reads rival drops after round 3.

Still open:
- #2240's paired `tools/balance.sh match 1000` table has not been run.
- Calibration, the balance table and his playtest (Phase 4's proof) are his call.
- #2239 and #2240 stay open after #2242 lands (squash-only repo); he closes them.
