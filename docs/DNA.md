# DNA (director, 16-17 Dec 2026)

Each real player's **DNA**: it indicates the way he plays, each DNA at a tier from Bronze to Legend. The director
designed them from scratch ("start fresh with dna", 16 Dec). He did it after the old Football DNA gave nonsense like
Gawn as a Hall of Fame small defender and Bontempelli as a Tagger ("i hate this"). His aim, in his words: "My plan
for the DNA is to directly tie into their onfield behaviours for the Brain".

Never call them jobs. On 17 Dec he said: "i dont like that DNA has been turned into what Claude likes to call
'jobs', theyre not jobs its DNA"; "specifically, it should indicate the way they play"; "it should inform their
tendencies". A DNA indicates the way a player plays and informs his tendencies. The brain has jobs of its own
(`data/brain/jobs.json`, e.g. `tag`, `intercept`, `crumb`): what a player is doing at one moment in a match. That is
a different thing from his DNA, and the word job stays there.

Read this before any work on the players' brain, player screens, ratings or DNA.

## Where it stands

| Step | State |
|---|---|
| Stats suggest each DNA (his stat boards) | done, 17 Dec |
| He approves every player by hand (his approval page, "ok done") | done, 17 Dec |
| The game loads the list (`data/player_dna_2026.csv` into `p["dna"]`) | done, 17 Dec |
| The 2026 draft class: his picks on the draft class page, every one a locked Bronze (`data/draftee_dna_2026.csv`) | done, 17 Dec |
| Every listed man with no 2026 game: a locked Bronze each (`data/listed_dna_2026.csv`) | done, 17 Dec |
| How each DNA makes him play, his tendencies, in his words (the DNA sheet) | started 17 Dec; nothing decided yet |
| Screens show the DNA; the old Football DNA and the 13 Dec roles retire | later, needs his look approval |
| The brain plays each DNA | blocked: the brain has no per-player layer yet (rows 232, 233) |

**Nothing in a match reads `p["dna"]` yet.** No one has decided how any DNA makes a player play. Never invent it: it
is his call, DNA by DNA ("Never invent", global rules). Until he rules, a brain line for a DNA carries `value: null`
and a gap, like every other unsourced number (`.claude/skills/footybrain/SKILL.md` §3).

## The data

- `data/player_dna_2026.csv`: one row per DNA, 910 rows for the 669 players who played in 2026. Columns:
  - club, first, last;
  - dna (one of the 19);
  - tier: Bronze, Silver, Gold, Hall of Fame or Legend;
  - locked: "yes" means greyed out on his profile until he earns it, and is always Bronze;
  - source: "stats", "stats, tier by hand" or "by hand".
  Names follow `data/player_roles_2026.csv`.
- `GameDB.mark_player_dna` puts them in `p["dna"]`, a list of `{dna, tier, locked}` keyed by data-season club
  and name, so a traded player keeps his. Every save load re-stamps them (`GameState._mark_player_dna`) and takes
  off the older key a save written on 17 Dec carries (`_test_dna_old_key`). `GameDB.DNA_NAMES` lists the 19 and
  `GameDB.DNA_TIERS` the five tiers. Test: `tests/test_attributes.gd` `_test_player_dna`.
- `data/draftee_dna_2026.csv`: the 77 men of the 2026 draft class, one row per DNA (90 rows). Columns first, last,
  dob, dna, tier, locked, source. Every DNA is a locked Bronze: "the idea was every player has at least a locked
  bronze, even sub 22 gamers". Source "by hand" is his own pick on the draft class page ("I pick each on a page"), 53
  players. "scout report" is one DNA picked from the player's scouting report for the 24 he left unset, which he
  approved ("ok looks good", 17 Dec). The draft class has no club, so `GameDB._dna_key` files them by name and birth
  date; the re-stamp on load covers the prospects still waiting to be drafted. Test: `_test_draftee_dna`.
- `data/listed_dna_2026.csv`: the 107 men on a 2027 list who played no 2026 game, one locked Bronze each. Columns first,
  last, dob, club, dna, tier, locked, source. They are the list additions and the men who joined a list after the
  draft, e.g. Tom Green (injured all 2026), Kai Parker (new to the game) and Ollie Purcell (a water polo goalkeeper).
  - Source "own games" (35): ranked in each DNA of his line with his stats, weights and floors over his 2024-26
    games, and given his best place.
  - Source "scout report" (72): picked from his scouting report.
  He approved the list: "yep put it in" (17 Dec). Keyed by name and birth date ("look|" and `_look_key`), as a fallback
  when his club key has none. Ten of them have 22+ games in 2024-26 (e.g. Tom Green, Nic Martin). Under his stat
  rules they would earn real tiers, but they stay locked Bronze as he agreed. Test: `_test_listed_dna`.
  `test_intake` checks that every real man on a 2027 list holds a DNA.
- Not the old DNA: `dna_curated` and `dna_stats` (`scripts/sim/FootballDNA.gd`, `Traits.gd`) are the scrapped
  system. They are still shown on screens until they are retired.
- Not the 13 Dec roles: `p["roles"]` (`data/player_roles_2026.csv`, CLAUDE.md "Player roles") is a separate, older list.
  The approved DNA plan retires it with the old DNA.

## His 19 DNA and the stats he picked

He picked each DNA's stats and their weights on his stat boards ("each stat is a weight, let me set the % that it
contributes"). A percentage stat counts only for a player who clears the floor he set ("Yes, I set each floor on the
board"). Stats come from 2024-26, mixed 50/30/20 like the ratings.

| Line | DNA | His stats (weight) | Floor |
|---|---|---|---|
| Ruck | Tap Ruck | Hitouts to advantage 85%; Hitouts won % 15% | Hitouts won %: 60 ruck contests a game |
| Ruck | Mobile Ruck | Contested ball after the clearance 100% ("this is the big one") | none |
| Mid | Tagger | none: "I pick them by hand"; "Star players are never taggers" | - |
| Mid | Contested Bull | Contested possession % 50%; Stoppage clearances 20%; Ground ball gets 20%; Hard ball gets 10% | Contested possession %: 15 possessions a game |
| Mid | Playmaker | Goal assists 60%; Threat per kick 25%; Score launches 15% | Threat per kick: 9 kicks a game |
| Mid | Engine ("it should reflect gut running") | Time on ground % 45%; Uncontested possessions 25%; Uncontested marks 20%; Handball receives 10% | none |
| Mid (not a Defender: "otherwise its not fair") | Two Way Runner | Pressure acts in the back half 50%; Share of his pressure in the back half 50% | Share: 10 pressure acts a game |
| Fwd; Key fwd ranked on their own ("Yes, own list") | Sharpshooter | Scores above expected, per shot 75%; Goal accuracy % 25% | 2 shots a game |
| Fwd | Mosquito | Tackles inside 50 50%; Pressure acts 50% | none |
| Fwd | Goalsneak | Crumbing possessions, Ground ball gets inside forward 50, Goals (a third each) | none |
| Key fwd | Gorilla | One-on-one contests in attack 35%; One-on-ones won in attack % 35%; Contested marks 30% | Won %: 2 one-on-ones a game |
| Key fwd only ("something only a kpf can earn") | Ruckcraft | Ruck contests 50%; Hitouts to advantage 50% | none |
| Key fwd | Aerial Threat | Marks on the lead 50%; Marks inside 50 50% | none |
| Key def | Interceptor | Intercept marks 50%; Uncontested marks 30%; Intercepts 15%; Rebound 50s 5% | none |
| Key def | Backline General ("kick retention and 1%ers") | One-percenters 55%; Disposals his side keeps % 30%; Retention rating 15% | 10 disposals / 5 kicks a game |
| Key def | Brick Wall | One-on-one contests in defence 50%; One-on-ones lost in defence % 50% | Lost %: 2 one-on-ones a game |
| Def | Dasher | Rebound 50s 75%; Bounces 25% | none |
| Def | Distributor | Kicking efficiency % 75%; Kick-ins 25% | Kicking efficiency %: 11 kicks a game |
| Def | Lockdown ("d50 groundball gets, d loss% sorted by gen. def") | Ground ball gets in defensive 50 50%; One-on-ones lost in defence % 50% | Lost %: 1 one-on-one a game |

A player's line is his position in the frozen new ratings, so a player with two positions can earn DNA from both.
His rules: "key position players cannot be small defenders by definition"; "mids cant have forward badges unless
they also play fwd"; no cap on DNA ("leave it uncapped for now"); "any mid can earn any" mid DNA.

## How a DNA and its tier were earned

- Each player is ranked against his line on the DNA's stats. The rank uses the z-score of each stat, with freak
  numbers capped at 2 standard deviations ("account for trhe freak numbers as outliers"), weighted by his %.
- The best third of those who clear the floors earn the DNA ("Top third", "Third of those who clear").
- Tiers, as a share of that pool ("Your 2K marks"): Legend the top 2%, Hall of Fame to 5%, Gold to 7%, Silver to
  14%, Bronze to the third.
- **Locked Bronze** ("even the worst player will have at least 1 bronze dna"): a player who earns nothing gets a
  locked Bronze in his best DNA ("Best job"). So does a player with under 22 games in 2024-26 ("From their own
  games"). It is attached to his profile but greyed out, with what he needs to unlock it.
- He then went through every player by hand: 59 tiers changed, 52 DNA added (all 7 Taggers among them), 2 removed.

## Open

- How each DNA makes him play, his tendencies: his DNA sheet, started 17 Dec, nothing decided yet.
  `data/brain/adjust.json` `identity.traits` holds three lines from the old traits, made before the DNA: tagger
  (brain job `tag`), interceptor (`intercept`) and crumber (`crumb`). Those three are the brain's own jobs, not DNA.
  Every effect is null (gap S-trait-effects). Whether Tagger and Interceptor keep those lines is his call.
- Game-made draftees, other start years, and how DNA changes across seasons: later, by his say.
