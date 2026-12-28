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
| Made-up players: young men a dormant best-suited one, grown men real tiers from their ratings (`MadeUpDNA`) | built 21 Dec |
| How each DNA makes him play, his tendencies, in his words (the DNA sheet) | all 19 in his words, 17 Dec (below) |
| What a tier is worth: the boost ladder, ageing, sons | his rules, 17 Dec (below); plan in `docs/specs/dna-tiers.spec.md`; sons built 21 Dec; the ladder, each DNA's acts and ratings, bigger one only, past 99 and kept for life built 21 Dec as the brain's data (`data/brain/dna.json`, `BrainRules.dna_boost`), read by no match until the brain |
| Screens show the DNA and its tier, a dormant one greyed, in place of the old Football DNA (`PlayerDNA`, `UiKit.dna_block`) | built 18 Dec; his look call (18 Dec): "Fix the Basketball line" (old traits show no tier) and "remove (est.) from the speed" |
| The old Football DNA and the 13 Dec roles retire from the game | built 21 Dec ("Now, before the brain"): screens, match engine, training and careers; matches play on ratings alone until the brain ("No DNA edges until the brain"); the six synergies went with them ("They go with the old DNA") |
| The brain plays each DNA | the centre ball-up built 22 and 23 Dec, on test grounds only (row 232): a per-match table (`BrainDNA`) and every choice the man weighing his options by what each is worth to his side, his DNA pulling up its own option, each DNA's thing by its own pull measured to 12 for 10 ("no scripting, no dice rolls, a proper sports AI"; "12 for 10, measured", 22 Dec); boosts and the Tagger's take-off count in the ball-up. An Interceptor already leaves his man for the kick he reads coming (his words, 22 Dec). The rest of a match waits for row 233 |

**No season match reads `p["dna"]` yet: only the brain's centre ball-up does, and it plays no season match until row 233.** How each DNA makes a player play is in his own words under "How each
DNA makes him play" below: build only from those words, and never ask him again what they already answer. Where
the boost starts is under "What a tier is worth" below (his ladder, +2 to +10) and moves only on his say. Which
rating(s) each DNA's boost lands on he picked for all 19 (17 and 18 Dec, below). Anything he has not ruled, such as a
DNA's exact moment, stays `value: null` with a gap in the brain, like every other unsourced number
(`.claude/skills/footybrain/SKILL.md` §3).

## The data

- `data/player_dna_2026.csv`: one row per DNA, 972 rows for the 669 players who played in 2026. Columns:
  - club, first, last;
  - dna (one of the 19);
  - tier: Bronze, Silver, Gold, Hall of Fame or Legend;
  - locked: "yes" means greyed out on his profile until he earns it, and is always Bronze;
  - source: "stats", "stats, tier by hand", "by hand" or "twin" (his twin rule, under "Sons").
  Names follow the retired 13 Dec roles list (`data/player_roles_2026.csv`, removed 21 Dec).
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
- `data/listed_dna_2026.csv`: the 115 men on a 2027 list who played no 2026 game, one locked Bronze each. Columns first,
  last, dob, club, dna, tier, locked, source. They are the list additions and the men who joined a list after the
  draft, e.g. Tom Green (injured all 2026), Kai Parker (new to the game) and Ollie Purcell (a water polo goalkeeper).
  - Source "own games" (33): ranked in each DNA of his line with his stats, weights and floors over his 2024-26
    games, and given his best place.
  - Source "scout report" (82): picked from his scouting report.
  He approved the list: "yep put it in" (17 Dec), and eight late Category B rookies on 28 Dec (question box, "Put all
  eight in"): Roarty, Williams, Craig-Peters, Boyle, Byrne, Leach, Edwards and Carr. Keyed by name and birth date ("look|" and `_look_key`), as a fallback
  when his club key has none. Ten of them have 22+ games in 2024-26 (e.g. Tom Green, Nic Martin). Under his stat
  rules they would earn real tiers, but they stay locked Bronze as he agreed. Test: `_test_listed_dna`.
  `test_intake` checks that every real man on a 2027 list holds a DNA.
- Not the old DNA: `dna_curated` and `dna_stats` (`FootballDNA.gd`) were the scrapped system. Retired 21 Dec ("Now,
  before the brain"): the code, its data and its six synergies are gone, and a save's old keys are ignored. The
  traits kept beside the DNA are Unicorn, Fine Wine, Wet-weather, Hothead and Basketball background (`Traits.gd`).
- Not the 13 Dec roles: `p["roles"]` (`data/player_roles_2026.csv`) was a separate, older list. Retired 21 Dec with
  the old DNA. The Utilities and Unicorns stay (`GameDB.UTILITIES`, `GameDB.UNICORNS`).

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
they also play fwd"; no cap on DNA ("leave it uncapped for now"; for later careers, see "Dormant, and learning new DNA" below); "any mid can earn any" mid DNA.

## Dormant, and learning new DNA (18 Dec 2026)

- A locked DNA is **dormant**: "all players have a dna, some dormant, others active". The screens say "Dormant"
  where an active one shows its tier, and grey it out. Asked what unlocks one, he answered: "i do not understand, i
  cant help but think youre over complicating it". The rule is the one that set them: a DNA and its tier are earned
  on the stats ("How a DNA and its tier were earned", below; "they can learn new dnas ... if they skill in different
  stats"), so a dormant DNA wakes, or a tier rises, when his stats earn it. Nothing falls: "He keeps his DNA and boost
  for life" ("What a tier is worth"). Built when the brain plays seasons. His profile already says, under each
  dormant DNA, what wakes it (`PlayerDNA.wake_line`, 21 Dec; none for a Tagger, picked by hand).
- **Learning new DNA**: "they can learn new dnas (max of 4) if they skill in different stats or learn a new position
  later in their career". Unicorn, Fine Wine, Wet-weather, Hothead and Basketball background are not DNA: "these
  dont count toward the max dna count". Today 8 players hold 4, none more. The bar (21 Dec, box): "Higher bar: Silver level". He
  learns a new one only when his last 3 seasons' stats rank him at the Silver level (top 14% of his line, the line he
  played most) in that DNA's stats, and it arrives at Bronze. Example: a Wing who moves to half back and whose
  rebound 50s and metres gained reach the top 14% of defenders learns Dasher at Bronze, if he holds fewer than 4.
  Built when the brain plays seasons.
- **Made-up young men** (future draft classes, international prospects, state-league depth): asked which DNA one
  is born with, he picked "His best-suited one": one dormant DNA, of those his line can hold, the one his ratings suit
  best (a made-up midfielder with Contested ball 72, Vision 60, Pressure 55 gets a dormant Contested Bull). Which
  rating each DNA uses is the one he picked (18 Dec, "What a tier is worth"). A son still inherits his father's DNA.
  Built 21 Dec (`MadeUpDNA.young`, called by `Prospects.generate_class` and `Prospects.generate_expansion_list`,
  so draft classes, international prospects and state-league depth). His answers in the question box (21 Dec):
  - A DNA that boosts two or three ratings: "Average them" (Playmaker with Kicking 50, Handballing 50, Vision 80
    suits him at 60, so Contested ball 72 makes him a Contested Bull).
  - Tagger never comes from ratings ("I pick them by hand"); his words: "just randomly assign a couple taggers every
    draft it doesnt matter". Two made-up mids of each generated draft class, at random, get a dormant Tagger in place
    of their best-suited one (`MadeUpDNA.taggers`).
  - A made-up son: "Both". His own best-suited one, and his father's DNA on top (`FamilyTies`).
- **Made-up grown men** (expansion clubs' lists): he picked "Real tier from his ratings": his ratings are
  compared with every real man in his line, and the best get tiers at the real list's shares (Legend the top 2%, Hall
  of Fame 5%, Gold 7%, Silver 14%, Bronze the top third), the rest a dormant DNA. Same rating per DNA as the young
  men. Built 21 Dec (`MadeUpDNA.grown`, called by `Expansion.foundation_list`: a Forge club's first list, a new
  club's made-up list, and the made-up men who top up a real foundation list such as Gold Coast's in the older
  starts; and by the expansion list `GameState` makes). Each DNA his line can hold is ranked against every real man
  of the loaded start who can hold it; his place among them sets the tier. Question box (21 Dec), more than 4
  earned: "Up to 4, best tiers". Example: a made-up man with Patrick Cripps's ratings is a Legend Contested Bull.
- **The Club Forge's player** (21 Dec 2026, "update club forge with dna options"). He is an 18-year-old draft kid, so
  the line above does not reach him: "you know thats impossible, 22 games is required". Question box: "He picks up
  to 4, dormant" (1 to 4 of the DNA his positions can hold, each a locked Bronze); "He must pick one" (Save waits for
  one, like the weakness); "Yes, Tagger is pickable". His line is the one his position and height make (191 cm and up
  a key forward or key defender), so the Line column above decides what he can pick, and no Two Way Runner for a man
  who also plays in defence. Built: `PlayerDNA.forge_choices`, `Prospects.make_custom`, the Forge's Football DNA rows
  (his words and each DNA's tier boost). A Forge player saved before this has none until he is edited.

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

## How each DNA makes him play (his DNA sheet, 17 Dec 2026)

He went through all 19 on his DNA sheet page on 17 Dec and said how each one plays. Every quote below is his, spelling
and all; " / " marks a new line in his comment. This is settled: never ask him again how a DNA plays, and never build
from anything that is not in his words here. Nothing here is in the game yet.

Rules that cover every DNA:

- **A DNA is a tendency, never a must.** "DNA doesnt mean they NEVER do something else, theyre still footballers and
  they still need to adapt to the game in front of them".
- **Every tier does it the same amount; a higher tier is better at it.** "i think locked bronze through to legend all
  do it the same amount, one is just better than another at it". This replaced the option he had picked earlier that
  day ("How often he does it"): never build from that option.
- **A locked Bronze**: "a locked bronze still does these behaviours, but without the efficacy boost".
- **Two DNA on one player**: "good question. the player has to react to the game state, if an interceptor is not in a
  good position to influence an aerial contest like he would like to, but he is a brick wall too, he would revert to
  brick wall tendency. conversely, if its his opponent getting targeted, hes more than happy to brick up and shut it
  down, if his teammates opponent is the one getting targeted he'd try to assist. i dont see these as pulling in
  opposite directions, they make him a more complete player".
- **Boosts his words name so far** (the builder's list, shown to him on the sheet): Tap Ruck, Tagger, Sharpshooter,
  Mosquito, Distributor and Brick Wall. Later he picked what gets better for all 19 ("What a tier is worth" below:
  Playmaker, Two Way Runner, the Tagger, Mobile Ruck and Contested Bull, then the other 14 on 18 Dec).
- **Sizes get tuned.** "idk, we need to tune what a bronze vs legend boost looks like, what would you suggest? whats
  it like in 2k". He then set where the sizes start ("What a tier is worth" below). The builder's first answer on
  the sheet page (small steps from Bronze to Gold, bigger at Hall of Fame and Legend) is dead: he picked it, typed
  "wait", and the real numbers for the 18 DNA that have a picked stat did not back it.
- **The sheet is where each DNA starts.** "while we develop the brain, if a DNA is not playing the way its fantasy
  describes we can retune, rename, reallocate until the game a) plays organically like football and b) the DNA
  elements naturally tie into the sim". A retune, rename or reallocation is still his call.
- **The brain.** "yeah uhhh, the whole brain is not written essentially, even the ruck contest will likely need to be
  reworked now".

A check for tuning, not a rule: in 2026 the top tiers also did it more (running bounces a game: Legend Dashers 3.3,
Hall of Fame 1.9, Gold 0.9, Silver 0.7, Bronze 0.8, locked Bronze 0.6). With every tier trying it the same amount,
that gap has to come from how often it is on for him and comes off.

His words on each DNA:

- **Tap Ruck**: "increased likelihood of a) winning the hitout and b) hitting it to advantage" (17 Dec, sheet
  comment, of the tap itself).
- **Mobile Ruck**: "this is right, after the tap he will hunt the ball or run with his mids to create an option or
  lay a block, while another ruck may be more defensively minded" (17 Dec, sheet comment); "contested ball after
  the clearance / this is the big one" (16 Dec, picking his stat); "Mobile ruck is not a mid." (15 Dec).
- **Tagger**: "sticks to his man and limits his impact, a permanent slight debuff while hes on him" (17 Dec,
  question box); "everywhere he goes. he never goes to the bench unless his taggee does" (17 Dec, sheet comment);
  "its not just putting a player on an other player, for the full 4 quarters the tagger will be doing everything in
  his power to niggle, disturb, and make sure his taggee has a horrible day. it needs a boost to his defensive
  tenaciousness somehow" (17 Dec, sheet comment); "regular midfield role / or forward, whatever flex position they
  may or may not have is also fine / for example langdon can tag, does it maybe once or twice a season, but usually
  hes a mid" (17 Dec, sheet comment, when the coach sets no tag); "the tag is set and permanent for the whole game"
  (DIRECTOR_BIBLE 2.58); "Star players are never taggers" (16 Dec); "rare chance for a player to break a tag and
  actually play better" and "coach can speak to them at half time, rally the group to help out the tagged player"
  (17 Dec, late, chat); "the better the player and the worse the tagger compounds to a max rate of 5/20" (18 Dec,
  question box). What the tag takes off his man and what he gets himself: "The Tagger" under "What a tier is worth".
- **Contested Bull** (Inside Mid): "the inside mid is more likely to engage the contest, get the ground ball and
  either scrub a quick clearance, or handball to the playmaker" (13 Dec, of an Inside mid); "yes" (17 Dec, sheet
  comment, of his 13 Dec line); "contested bulls think only about getting the ball in tight places" (17 Dec, sheet
  comment).
- **Playmaker** (Inside/Outside): "the playmaker (daicos) who collects it on the run and bursts away either by hand
  or foot or with run and carry" (13 Dec, of a Playmaker); "good example. they get it on the move and push it
  forward with aggressive ball movement" (17 Dec, sheet comment, of his 13 Dec line); "playmakers think about how
  they can generate a score from their posesssion" (17 Dec, sheet comment); "he shouldnt be standing flat footed
  waiting for anything" (13 Dec).
- **Engine** (Outside Mid): "mostly wingmen and outside mids, they provide shape around the contest and run hard to
  create options either side of the ball" (17 Dec, sheet comment); "it should reflect gut running" (17 Dec).
- **Two Way Runner** (defensive mid): "yes this is something a two way runner would do. / contested bulls think
  only about getting the ball in tight places, playmakers think about how they can generate a score from their
  posesssion, two way runners think about how they can facilitate both processes with supporting pressure, blocking
  at stoppages and getting fast back in defence to lend a hand" (17 Dec, sheet comment); "defensive midfielders
  will often lay body blocks/shepherds allowing their inside mids or playmakers easier access to the ball" (13
  Dec); "two way runner cant be achievable by mid/def, otherwise its not fair" (17 Dec); "two way runners can
  disrupt taggers at stoppages" (17 Dec, late, chat). Option text he ticked in
  the 17 Dec question box, not his words: Runs back to defend. Blocks for his own mids.
- **Sharpshooter**: "takes tougher shots and has a higher chance of hitting them. sometimes burns a teammate but
  has license to do so. is less impacted by weather and fatigue than other players" (17 Dec, sheet comment). Option
  text he ticked in the 17 Dec question box, not his words: Fogarty takes the shot where another forward would pass
  to the man 25 out or kick it to the goal square. The higher the tier, the more often.
- **Mosquito** (pressure forward): "increased propensity to go for tackles in the front half. recovers quickly when
  he forces a turnover and turns defence into offence" (17 Dec, sheet comment).
- **Goalsneak**: "doesnt fly for marks, uses his body, wits and often his speed to win clean looks at goal. reads
  the crumbs well, hitting f50 stoppages at pace for a quick snap at goal. / they are a bit like sharpshooters in
  that htey will take a risky shot from the boundary / a good goalsneak kicks 2 a game, but on his best days he can
  kick a bag of 5 or more" (17 Dec, sheet comment); "Goalsneak is meant to be crumber" (15 Dec).
- **Gorilla**: "looks for body contact with his defender, crashes the packs and brings the ball to ground. a blunt
  instrument, pure strength and offensive brutality" (17 Dec, sheet comment).
- **Ruckcraft**: "this is it / some key forwards have learned to make it a strength of theirs, and turn f50
  stoppages into scores" (17 Dec, sheet comment); "backup while the main rests, or, if youre running dual ruck he
  will take forward 50 ruck contests too" (17 Dec, question box); "something only a kpf can earn" (16 Dec).
- **Aerial Threat**: "a player who knows his best weapon is his leap and his hands. he runs and jumps toward the
  ball carrier to claim a mark, using his pace and leap to create distance from defenders." (17 Dec, sheet
  comment); "exactly. his leading patterns are erratic and he will sometimes use decoy leads to open room behind
  him for other forwards like a Gorilla to impact" (17 Dec, sheet comment, of the 13 Dec Key forward option he
  picked).
- **Interceptor**: "is quick to react to an opponents forward entry, often leaping into action before his direct
  opponent and impacting another marking contest either for an intercept mark or spoil, they look to create an
  aerial outnumber whenever possible" (17 Dec, sheet comment); "if Howes is a good interceptor he will attempt to
  read where Neale is intending to pass and try to intercept it / if hes not a good interceptor he will just try to
  sure up Morris, he would only attack Neale if he could realistically stop him with a high likelihood" (22 Dec,
  question box, of a back 20 m in front of a man running clear with the ball).
- **Backline General**: "he takes the long kick if that is the better option. DNA doesnt mean they NEVER do
  something else, theyre still footballers and they still need to adapt to the game in front of them" (17 Dec,
  sheet comment, of the long kick down the line); "yeah, he does the high percentage play, the team thing, if
  defending a high ball near the boundary he will spoil it over the boundary, hes often the last man in defence
  standing goalside of his opponent" (17 Dec, sheet comment, of the spoil); "i mean, i guess... he looks to get his
  dashers and distributors into the game. he knows his own athletic limitations, his leadership and game sense
  allow him to pick the best options to clear the danger. a capable all rounder in the background who provides
  support for the back 6" (17 Dec, sheet comment, of the safe kick); "kick retention and 1%ers" (16 Dec, picking
  his stats). Option text he ticked in the 17 Dec question box, not his words: In a marking contest he punches it
  clear instead of trying to mark it; With the ball he picks the short or sideways kick to a free team-mate over
  the long kick down the line.
- **Brick Wall**: "a 1v1 specialist, he will ground aerial forwards with his elite body work, and give Gorillas
  trouble too. Can be burnt with speed by leading forwards, but sitting under a slow entry you can be confident he
  will at least halve the contest / he takes on the most powerful opponent forward" (17 Dec, sheet comment).
- **Dasher**: "in defensive 50 he looks to move the ball with pace, either with a raking boot to take bulk metres,
  or running it out with leg speed and overlapping handballs / is less defensively minded than his other backmen,
  more of an offensive backline player who looks to attack and move the ball forward at all costs" (17 Dec, sheet
  comment).
- **Distributor**: "more often than not a distributor is responsible for your kick ins. in rebound 50 scenarios he
  will bite off ambitious kicks that other players would not dare, and he can hit them more often. / you feel safe
  when the ball is in his hands" (17 Dec, sheet comment).
- **Lockdown**: "wrong. its not a tag, its similar but not as specific a role. its a mindset, he ddoesnt look to
  get involved in rebound 50s and he doesnt crash packs with the keys, he sticks to ground level and applies
  pressure, sort of like a contested bull but in the backline, plays on dangerous goalsneaks or sharpshooters" (17
  Dec, sheet comment); "Lockdown = lockdown small defender" (15 Dec).

Struck by him on the sheet. Never build these:

- "a Defensive mid goes head to head with the other team's best mid": "i never said this". It reached the brain
  session on 13 Dec inside a brief and was recorded as his words (`DIR-2026-12-13-ROLES17`, held brain branch).
- "He stays goal side of his key forward and takes the one-on-one contest himself" (a builder's draft for Brick
  Wall): "no. this is not a real football idea."
- "Hardwick (Lockdown small) right on his man, wherever he goes" (text of an option he picked on 13 Dec): "wrong. its
  not a tag".
- "A tier is how often he does it" (the option he picked on 17 Dec, replaced the same day by "all do it the same
  amount, one is just better than another at it").

The other role options he picked on 13 Dec (ruck, forward and defender roles, held brain branch) are older than this
sheet. Where they differ, his 17 Dec words stand.

One difference from the rules book: 2.58 says the tagger is never rotated to the bench while the tag is on. On 17 Dec
he said "he never goes to the bench unless his taggee does". Only he edits the rules book.

A holder tries his DNA's thing more often than a player without it (18 Dec): "Try it more often". It replaces his
first pick that day, "Same, no boost", after he was told that left the DNA changing only how well, never how often.
Example: Francis Evans (Bronze Mosquito) and Jason Horne-Francis (no Mosquito) both have Pressure 55. In the front
half Evans goes for more tackles than Horne-Francis, and tackles like a 57; Horne-Francis tackles like a 55. How much
more often (21 Dec, box): "A bit: 12 of 20". Where a man without it tries it in 10 of 20 chances, a holder tries it
in 12: a fifth more often, the same at every tier.

## What a tier is worth (17 and 18 Dec 2026)

He asked for the tier boost to be planned properly. The plan, with its requirements, tests and open list, is
`docs/specs/dna-tiers.spec.md`. Built 21 Dec ("yes build the tier boost"), as the brain's data and its reader,
with no match reading it until the brain ("No DNA edges until the brain"): `data/brain/dna.json` holds the ladder,
each DNA's acts with the ratings they boost, and the rules below, each line sourced to his words
(`DIR-2026-12-17-DNA-*`, `-12-18-DNA-*`, `-12-21-DNA-TRIES`). `BrainRules.boosted_rating(p, rating, acts)` gives a
rating as it counts in the acts happening ("Distributor/ambitious_kick" for Luke Ryan: Kicking 86, Vision 35), the
bigger boost only, never capped; `BrainRules.tag_takes_off` gives what a Tagger takes off his man. Ten seasons of ageing
leave a DNA as it was (`tests/test_attributes.gd` `_test_dna_kept_for_life`). The real 2026 numbers
per DNA and tier, the target for tuning, are `tools/balance/afl_dna_tier_rates.json` (21 Dec). His profile shows
the boost beside each rating it lifts (21 Dec, his look OK).

His words:

- **Ageing.** "dna is also sort of insulation against the effects of aging, you dont unlearn class".
- **Sons.** "and his sons inherit the dna"; "its not a new detail we've discussed this a few times". Built 21 Dec:
  a made-up son arrives with each of his father's DNA as a locked Bronze (`FamilyTies.inherit_dna`, below under
  "Sons").
- **Basketball background.** "basketball background is just for comedic effect, no gameplay impact". The
  switched-off old engine still lets it trim a player's clangers a little (`MatchSim.BASKETBALL_SPACE`); the brain
  gives it nothing. Who has it (18 Dec): "only pendles should have the basketball one", then "pendles and then one
  every draft with invented characters", and of sons "and father son yeah". Scott Pendlebury is the one real player
  (`Traits.BASKETBALL_REAL`, Legend, in `p["basketball"]`); each draft class gives it to one made-up player
  (`Traits.roll_basketball`, the same draw and tiers as before); a son still inherits it (`FamilyTies`).

Options he picked in the question box. The label is quoted; the rest is the option's wording, not his words:

- **Where the boost starts**: "15 Dec ladder, then tune". Bronze +2, Silver +4, Gold +6, Hall of Fame +8, Legend
  +10 on the rating the DNA uses, in its own moment only. A locked Bronze gets +0. Then tuned DNA by DNA against
  real 2026 numbers, each change on his say.
- **Two of his DNA boost the same act**: "The bigger one only".
- **A boost takes a rating past 99**: "Let it run past 99", inside a match only; his profile shows his own rating
  with the boost beside it.
- **Ageing**: "He keeps his DNA and boost for life". Ratings age as they do now; the DNA, the tier and the boost
  never fade.
- **Playmaker**: "Both". The boost goes on the kick or handball itself, and on Vision, when he gets it on the move
  and sends it forward (Marcus Bontempelli, Legend: Kicking 65 to 75, Handballing 60 to 70, Vision 81 to 91).
- **Two Way Runner**: "All three". Pressure when he tackles, chases or corrals in support; Strength on the block at
  a stoppage; Work Rate on the run back to defend (Sam Walsh, Legend: 77 to 87, 61 to 71, 42 to 52).
- **Mobile Ruck** (18 Dec): "Winning it when he hunts it". The boost goes on Contested ball when he goes after the
  ball after the tap (Luke Jackson, Legend: 65 to 75). His block and his run with the mids get no tier boost.
- **Contested Bull** (18 Dec): "Winning it in tight". The boost goes on Contested ball when he goes in for it at a
  stoppage or on the ground (Patrick Cripps, Legend: 87 to 97). His handball out gets no tier boost.
- **The other 14 DNA** (18 Dec), the rating(s) each boost lands on, in that DNA's own moment (his pick, then the
  example he was shown):
  - Tap Ruck: "Ruck,Vision" at the hitout (Brodie Grundy, Hall of Fame: Ruck 83 to 91, Vision 55 to 63).
  - Engine: "Both", Work Rate and Endurance when he runs to make an option (Josh Daicos, Legend: 61 to 71, 83 to 93).
  - Sharpshooter: "Goalkicking and Forward craft" on a shot (Darcy Fogarty, Legend: 86 to 96, 74 to 84). His weather
    and fatigue line stays a separate effect.
  - Mosquito: "Both", Pressure and Speed in the front half (Beau McCreery, Legend: 76 to 86, 83 to 93).
  - Goalsneak: "Forward craft" (Ben Keays, Legend: 49 to 59); his snap stays at his own Goalkicking.
  - Gorilla: "Strength" in the body contact (Riley Thilthorpe, Legend: 57 to 67); his marks stay his own.
  - Ruckcraft: "Both", Ruck and Forward craft when he rucks (Jake Riccardi, Hall of Fame: 17 to 25, 57 to 65).
  - Aerial Threat: "Both", Marking and Speed on the lead (Jack Gunston, Legend: 86 to 96, 47 to 57).
  - Interceptor: "Reading the play" (Aliir Aliir, Legend: 94 to 104); his mark or spoil stays his own.
  - Backline General: "Both", Vision and Reading the play when he picks how to clear it (Harris Andrews, Legend: 20
    to 30, 90 to 100).
  - Brick Wall: "One-on-one,Strength,Contested marking" in a one-on-one (Jacob Weitering, Legend: 91 to 101, 59 to
    69, 65 to 75).
  - Dasher: "Kicking,Speed" moving it out of defence (Lachie Ash, Legend: 75 to 85, 90 to 100); his handballs stay
    his own.
  - Distributor: "Both", Kicking and Vision on the ambitious kick (Luke Ryan, Legend: 76 to 86, 25 to 35).
  - Lockdown: "Both", Pressure and Contested ball (Brayden Maynard, Hall of Fame: 45 to 53, 24 to 32).
- Withdrawn, never build from it: "Small early, big late" for the ladder's shape. He picked it, then typed "wait".

Worked example: Luke Ryan is a Legend Distributor with Kicking 76 and Vision 25. On the Distributor's ambitious kick
out of defence he kicks like an 86 and sees it like a 35; everywhere else he is a 76 and a 25. A locked Bronze Distributor takes the same kicks at his own
Kicking.

### The Tagger (17 Dec late and 18 Dec)

The one DNA that works on an opponent. His words are in the Tagger and Two Way Runner entries above. The options he
picked in the question box (label quoted; the rest is the option's wording, not his words):

- **What the debuff touches**: "His skills, not his body". While the Tagger is on him, his man's footy skills count
  lower: winning it, marking, kicking, handballing, goalkicking, seeing and reading the play. His Speed, Endurance,
  Strength and Work Rate stay his own.
- **How big**: "Your ladder, flipped". Bronze takes 2 off each skill, Silver 4, Gold 6, Hall of Fame 8, Legend 10.
  A start, tuned like every other DNA. A locked Bronze Tagger takes nothing off his man and gets no Pressure boost,
  his words (18 Dec): "another brain thing. he will still do the tagging actions but with no stat bonus. brain
  will make him follow the taggee around like theyre attached by a cable".
- **Breaking the tag, what "actually play better" is**: "The tag flips". What the Tagger was taking off, his man
  now gets on top.
- **How long**: "The rest of the match". Once broken it stays broken to the final siren. The Tagger keeps following
  him ("the tag is set and permanent for the whole game").
- **What decides it**: "The two men, and help lifts it". The chance is rare for everyone, a little better for a
  better player and a little worse against a better Tagger. A half-time rally that works, and a Two Way Runner
  disrupting the Tagger at stoppages, lift it.
- **How rare**: his words, not a pick: "the better the player and the worse the tagger compounds to a max rate of
  5/20". He typed it into a box that asked how often Bontempelli breaks Berry's tag in 20 matches with no rally and
  no Two Way Runner helping. 5 in 20 is the top on his own; help can take it higher (his 18 Dec pick, below).
- **The rally**: "Instead of the usual speech". At half time the coach picks one: the usual speech, which lifts the
  whole side for the third quarter, or the rally. Every club's coach has it. It works or it doesn't (his 18 Dec
  words, below), not on the 21 Nov half-time roll as the box had read it.
- **The Tagger's own boost**: "Pressure". While he is on his man his Pressure counts higher by his tier. With no tag
  set he plays his regular midfield role and gets no boost.

The details (18 Dec, early morning). Picks unless marked as his words:

- **Who tags**, his words: "you're right. only taggers can tag. i will handpick more taggers so each team has about
  1 decent one". A box earlier he had typed that a man with no Tagger DNA "works slightly, like half as much as a
  bronze tagger"; the line above replaced it.
- **His handpicked Taggers** (18 Dec, on his Tagger page, 14 changes): Adelaide James Peatling, Alex Neal-Bullen, Sam Berry (Bronze); Brisbane Jarrod Berry (Silver); Carlton George
  Hewett (Bronze); Collingwood Edward Allan (Bronze); Essendon Will Setterfield (Bronze); Fremantle Corey Wagner
  (Bronze); GWS Toby Bedford (Gold); Geelong Oisin Mullin (Gold, was Silver); Gold Coast Touk Miller (locked
  Bronze); Hawthorn Finn Maginness, Conor Nash (Silver); Melbourne Ed Langdon, Jack Viney (Bronze); North Melbourne
  Finn O'Sullivan (Bronze); Port Adelaide Willem Drew (Hall of Fame); St Kilda Marcus Windhager (Silver); Sydney James
  Jordon (Gold); West Coast Brady Hough (Bronze). Richmond and the Western Bulldogs: none. He saw each midfielder's
  real tags from DFS Australia's tagger list (dfsaustralia.com/afl-taggers, 2023-26, the link he sent) on the page.
- **His full Tagger list** (19 Dec, pasted from his Tagger page, 47 changes; it replaces the list above): 63
  Taggers, every club at least one. Adelaide James Peatling, Sam Berry (Bronze), Ben Keays, Alex Neal-Bullen, Hugh
  Bond, Max Michalanney (locked Bronze); Brisbane Jarrod Berry (Silver); Carlton George Hewett (Bronze), Lachlan
  Cowan, Cooper Lord (locked Bronze); Collingwood Edward Allan (Bronze), Beau McCreery, Harry Perryman (locked
  Bronze); Essendon Will Setterfield (Bronze), Andrew McGrath, Archer Day-Wicks (locked Bronze); Fremantle Corey
  Wagner, Jaeger O'Meara, Hayden Young (Bronze), Judd McVee (locked Bronze); GWS Toby Bedford (Gold), Ryan Angwin
  (Bronze), Xavier O'Halloran, Conor Stone (locked Bronze); Geelong Oisin Mullin (Gold), Mark O'Connor (Silver), Mark
  Blicavs (Bronze), Tom Atkins, Jack Bowes (locked Bronze); Gold Coast Nick Holman, Touk Miller, Alex Davies, Wil
  Powell (locked Bronze); Hawthorn Finn Maginness, Conor Nash (Silver), Sam Butler (locked Bronze); Melbourne Ed
  Langdon, Jack Viney (Bronze), Koltyn Tholstrup, Tom Sparrow (Silver); North Melbourne Finn O'Sullivan (Silver), Jy
  Simpkin (Bronze), Luke Parker, Bailey Scott, George Wardlaw (locked Bronze); Port Adelaide Willem Drew (Hall of
  Fame), Miles Bergman (Bronze), Jase Burgoyne, Jackson Mead (locked Bronze); Richmond Jack Ross (locked Bronze); St
  Kilda Marcus Windhager (Silver), Hugh Boxshall, Hugo Garcia, Liam Stocker (locked Bronze); Sydney James Jordon
  (Legend), James Rowbottom (Bronze), Jai Serong, Braeden Campbell (locked Bronze); West Coast Brady Hough (Silver),
  Milan Murdock, Deven Robertson, Jack Graham (locked Bronze); Western Bulldogs Harvey Gallagher (locked Bronze).
- **When he is "on him"**: "Only when Berry is close". The debuff and the Tagger's Pressure boost apply only while
  the Tagger is close enough to tackle his man or contest the ball with him. 20 m clear, his man plays at his own
  ratings.
- **The skills his first pick did not name**: he ticked "Contested marking" and "Forward craft"; both also count
  lower. One-on-one and Pressure stay his man's own, and so do Ruck, Discipline and Durability.
- **The better player**: "His overall rating". **The worse tagger**: "His Tagger tier", not his Pressure.
- **The low end**: "About 1 in 20", a low-overall mid under a Legend Tagger with no help; between that and 5 in 20,
  "Even steps".
- **How it breaks**, his words: "it can happen without the coach rev up, the coach rev up brings the teammates to
  help him break the tag and improves the likelihood with no guarantee that the player will break it. The player
  can naturally break if if the tag is ineffective, if the player has a big quarter say 10 disposal and a goal,
  they can break it if they are much better player". Then the pick "It opens a chance to break": a big quarter
  gives him a chance at the quarter's end; no big quarter, no chance. What a big quarter is, his words: "if he has
  his normal average output, if the tag does not limit him".
- **Help**: "Help can go past 5 in 20". The Two Way Runner, his words: "two way runners cant break a tag perse, but
  they can help the tagged player break it, if that makes sense, and yes A: by tier" (option A: a Bronze lifts the
  chance by a quarter, a Legend doubles it).
- **The rally**: when it works, "Doubles it"; then his words "binary works or it doesnt, not all coach actions will
  work the same way". When it does not work, his words "c: coach has limited action points during breaks": the
  break is wasted and the chance is unchanged. Its odds are left for coach actions: "dont stress about the rally
  chances, just implement it and note the gaps for later / coach actions are a different area, i want to focus
  only on dna and then brain".
- **A hurt Tagger**: "Tag ends, plays free". His man goes back to his own ratings, no flip; the coach can set a new
  tag at the next break.
- **The rules book's old tag sizes** (below): "Retire them".

Worked example: Jarrod Berry (Silver Tagger, Pressure 52) goes to Marcus Bontempelli (Contested ball 76, Contested
marking 47, Kicking 65, Handballing 60, Vision 81, Forward craft 35, Speed 74, Endurance 80). While Berry is close to
him, Berry's Pressure plays as 56 and Bontempelli's skills play as 72, 43, 61, 56, 77 and 31; his Speed and
Endurance do not change. When Bontempelli runs onto a loose ball 20 m clear of Berry, he kicks like a 65. If he has
his usual quarter despite Berry, he gets a chance to break the tag at the quarter's end. If he breaks it, those
skills play as 80, 51, 69, 64, 85 and 39 to the final siren, with Berry still following him.

The rules book (2.58, sizes of 10 Nov) still holds the old engine's sizes: the tagger "keeps about 60% of usual
ball share and gives up 40% of his own midfield game"; the tagged man's "chance of being picked as the carrier is
multiplied by 66% with the lowest-Pressure non-specialist on him, down to 50% with the highest, 42% with a Tagger,
and tired legs add up to 13 points"; "hold scales with the tagger's Pressure". He picked "Retire them" on 18 Dec:
his DNA rulings replace them. 2.58 also keeps tags to opposition midfielders ("no one tags ruckmen, this isnt a
football thing"). Only he edits the rules book.

Not said yet about the Tagger: how close "close" is in metres (tuned with the brain); a Tagger who is tagged
himself; how the rally and a Two Way Runner combine when both help; the Two Way Runner's steps between Bronze and
Legend. The rally's odds wait for coach actions, which he keeps out of the DNA work.

Sons (18 Dec, question box): a son arrives with each of his father's DNA as a "Locked Bronze" (Scott Pendlebury's son
is a locked Bronze Playmaker). A past father's son gets "The DNA his dad played". 20 Dec: "if they already have real
sons in the afl, you cant just add extra fictional ones": the 57 men in `data/past_fathers.csv` with a real AFL son
(column `real_sons`, e.g. Peter Daicos: Josh and Nick) never father a made-up son (`PastFathers.entries`). A made-up
son needs a father of 43 to 56 on draft night, so from the 2027 start the fathers who matter are the 674 born 1971 or
later; all played from the late 1990s on. Question box, "Yes, dad's DNA": each keeps the DNA the director's boards gave him
and a made-up son of his gets each as a locked Bronze. On his approval page (the 157 of them with 250+ games) he
changed 60 men's DNA, and his picks win (Nathan Buckley: Contested Bull, Two Way Runner, Mosquito, Goalsneak). His
position calls (20-21 Dec) set the lines they were ranked in: "tom hawkins is key fwd/ruck ... hes not a ruck, hes a
key fwd with ruckcraft", "chris tarrant was key def/key fwd", "bryce gibbs was def/mid", "shaun higgins played
mid/fwd", "dale thomas played mid/back", "adam cooney was a mid/fwd", "Ryan Griffen never played key forward ever once
in his career". All 674 are in `data/past_fathers_dna.csv` (one row per DNA; source "director" or "stats"), read by
`PastFathers.dna(id)`.

Built 21 Dec: when `FamilyTies` makes a draftee a man's son, the son gets each of his father's DNA he does not hold
yet as a locked Bronze (`FamilyTies.inherit_dna`); one he holds keeps his own tier. The father is a past father
(`PastFathers.dna`) or a man who retired in this career (his DNA is on his retirement card, `departed_names`, from
`GameState._departed_card`). A brother gets none (twins are the 19 Dec rule, below). Test: `tests/run_family_tests.gd`
`_test_sons_inherit_dna` (a made-up son of Nathan Buckley; a son of Scott Pendlebury, a locked Bronze Playmaker).

Real sons and twins (19 Dec): "if hes a son of a real player whose in our game he needs the same DNA, thats the
entire point". Question box, "Locked Bronze, like game sons": a real son whose father is in the game (a past father or
a man in any start's list) gets each of his father's DNA he does not already hold as a locked Bronze; a DNA he holds
keeps his own tier. In every start (Tom Liberatore, in the 2020 start, gets Tony Liberatore's Tagger). A father rated
in more than one start (21 Dec): "sons should get the dna of the best form of their father"; question box, how best
form is judged: "Strongest DNA". Built 21 Dec: `data/past_fathers_sons.csv` (built by `tools/past_fathers/build.py`)
names each real son of a past father with his birth date, so he is found by name and birth date (Gavin Brown's Callum,
not the other Callum Brown). `GameDB.mark_player_dna` gives him each DNA of his father's best form he lacks
(`PastFathers.best_form_dna`): every start's `player_dna` file that rates the father in a season he played is one form (Gary Ablett senior's is
1990, never his son's 2010 at Geelong), and the strongest
wins, by his best DNA first (one he earned beats a locked one, then the higher tier), then his next best, then more
DNA, and the later start on a tie. Marcus Ashcroft is a locked Bronze Dasher in 1990 and Contested Bull Bronze, Engine
Silver, Two Way Runner Silver in 2000, so Will Ashcroft (Playmaker Silver, Engine Gold) adds Contested Bull and Two Way
Runner as locked Bronze and keeps his Gold Engine. A real draftee of an older start's class gets it when his class is
made (`LegacyRollover.real_class`). Test: `tests/run_family_tests.gd` `_test_real_sons_inherit_dna`. Then: "on that note any identicaly twins like the King brothers need to share dna".
Box "Same DNA, own tiers": each twin gets his brother's DNA he lacks as a locked Bronze (Ben King adds Ruckcraft, Max
King adds Aerial Threat); box "Yes, McKays share too". Done for the 2027 start (source "twin", 6 rows).

## The older starts (21 Dec 2026)

The 1990, 2000, 2010 and 2020 starts carry DNA too: `data/legacy/<year>/player_dna_<year>.csv` (the columns above),
named "player_dna" in each start's row of `Datasets`. Each man holds what he had on the first day of that start:
"Ranked on form to date", "Last 3 seasons, like 2026", so Scott Pendlebury in the 2010 start is a Bronze Contested
Bull. His lines are the start's ratings position, with his position calls. The stats are AFL Tables' with his
past-fathers board picks; 1990 ranks mids and defenders on his basics board and forwards and rucks on his forwards
board (21 Dec; Goalsneak on "goals per kick", his stat). He chose "Skip the page" for an approval page, so the stats'
DNA went in as ranked. His 19 old Taggers ("some other legendary taggers in our game not in 2027 lists", 19 Dec) hold
Tagger in every start they are in: "Bronze, all of them" (21 Dec, question box; source "by hand"). The McKay twins
share in 2020 (source "twin"). A man on a list with no game before the start (a list addition), and any other real man the files name
nowhere, gets his best-suited DNA, dormant ("Yes, give them one", 21 Dec; `GameDB.mark_player_dna`, `MadeUpDNA.best_suited`). Real
sons in these starts get their father's best form like everywhere else (Tom Liberatore, above). A real son's
father who was only ever a list addition is written into his start's file with that best-suited DNA, source "best
suited" (`tools/past_fathers/fathers_dna.gd`): Chris Naish (1990, Mosquito), so Patrick Naish carries it; Jim
Buckley and Melbourne's Nathan Brown too ("Fix them", 21 Dec).

## Open

- The three old trait lines in the brain's rule file (tagger, interceptor, crumber, from before the DNA): "Remove
  them" (21 Dec, box). Removed; the DNA is the one place that says how a Tagger, Interceptor or Goalsneak plays. The
  brain's own jobs `tag`, `intercept` and `crumb` (`jobs.json`) stay: they are what a player is doing at one moment.
