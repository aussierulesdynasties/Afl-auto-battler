# DNA tiers: specification and implementation plan

Status: phase 1 built 21 Dec (the data, its reader and the real 2026 per-tier file); sons and the profile's boost and
wake lines built 21 Dec. Workshop held 2026-12-17 (fullstack-dev-skills: game-developer + feature-forge) on
the director's words "plan it properly" and "cmon use the skills". Section 3 holds his answers. Anything marked DRAFT
is the builder's reading: it is his to check and must not be built.

His brief (2026-12-17, on his DNA sheet): "idk, we need to tune what a bronze vs legend boost looks like, what would
you suggest? whats it like in 2k".

Read first: `docs/DNA.md` (how each of his 19 DNA makes a player play, in his words).

---

## 1. Overview

**Today.** Every real player carries his DNA (`p["dna"]`: the DNA, its tier, locked or not). Nothing in a match reads
it, and no match is played at all until the brain plays them (work-list row 233). What a tier is worth is set nowhere.

**New.** A DNA does two things.

1. **Tendency: how he looks to play.** The same at every tier, locked or not.
2. **Boost: how well it comes off.** In the DNA's own moment, the ratings that DNA uses count higher. Everywhere else
   he plays at his own ratings. A boost never changes how often he tries it.

| Level | Tendency | Boost at the start (then tuned) |
|---|---|---|
| Does not hold the DNA | less often than a holder ("Try it more often", 18 Dec): 10 in 20 where a holder tries 12 ("A bit: 12 of 20", 21 Dec) | 0 |
| Locked Bronze | yes | 0 |
| Bronze | yes | +2 |
| Silver | yes | +4 |
| Gold | yes | +6 |
| Hall of Fame | yes | +8 |
| Legend | yes | +10 |

**What it is for.** His aim: "My plan for the DNA is to directly tie into their onfield behaviours for the Brain". A
DNA "should indicate the way they play" and "inform their tendencies". The boost is counted in the same points as the
ratings, so what a tier is worth can be read straight off. A veteran keeps his class as his body goes ("you dont
unlearn class"), and a son carries his father's DNA.

## 2. Reused, reworked, new

| | What |
|---|---|
| Reused | `p["dna"]` and its loader (`GameDB._load_player_dna`, `mark_player_dna`, read again on every save load); `GameDB.DNA_NAMES`, `GameDB.DNA_TIERS`; the 18 ratings (`Attributes.KEYS`); the brain's rule-file format and both of its checkers; the balance tool's per-role tables as the pattern for a per-DNA table; `FamilyTies` (the game already makes sons) |
| Reworked | The brain's ruck contest (decision 14); `data/brain/adjust.json` `identity.traits` (three old trait lines with no effect set; removed 21 Dec on his "Remove them"); what a son gets from his father (today `FamilyTies` passes down only the old Basketball background, never a DNA); the Basketball background itself, which the switched-off old engine lets trim a player's clangers a little (`MatchSim.BASKETBALL_SPACE` 0.05), against decision 8 |
| New | `data/brain/dna.json`: per DNA, his words as sourced lines, the acts it covers, the ratings its boost uses, and the ladder; a per-match DNA table in the brain; a "by DNA and tier" table in the balance report; a real 2026 per-tier reference file |
| Not touched here | Who holds which DNA and at what tier. The old Football DNA (`dna_curated`, `dna_stats`, `Traits`, `FootballDNA`) and the 13 Dec roles retire "Now, before the brain" (21 Dec), in their own change |

## 3. Decisions (2026-12-17 unless dated)

"Words" = he typed it. "Pick" = an option he chose in the question box: the label is quoted, the rest of the row is
the option's wording, written by the builder.

| # | Matter | His answer | Kind |
|---|---|---|---|
| 1 | What a tier is | "i think locked bronze through to legend all do it the same amount, one is just better than another at it" | Words |
| 2 | Locked Bronze | "a locked bronze still does these behaviours, but without the efficacy boost" | Words |
| 3 | Where the boost starts | "15 Dec ladder, then tune": +2, +4, +6, +8, +10 from Bronze to Legend on the rating the DNA uses, in its own moment only; then tuned DNA by DNA against real 2026 numbers, each change on his say. On 15 Dec, for the DNA list he later restarted, he had picked "How he plays, plus a boost" and "+2 to +10" | Pick |
| 4 | Two of his DNA boost the same act | "The bigger one only" | Pick |
| 5 | A boost takes a rating past 99 | "Let it run past 99". The option read: inside a match only; his profile shows his own rating with the boost beside it | Pick |
| 6 | Ageing | "dna is also sort of insulation against the effects of aging, you dont unlearn class"; then "He keeps his DNA and boost for life" (ratings age as they do now; the DNA, the tier and the boost never fade) | Words, then pick |
| 7 | Sons | "and his sons inherit the dna"; "its not a new detail we've discussed this a few times" | Words |
| 8 | Basketball background | "basketball background is just for comedic effect, no gameplay impact" | Words |
| 9 | What a higher-tier Playmaker does better | "Both": the boost goes on the kick or handball itself, and on Vision, when he gets it on the move and sends it forward | Pick |
| 10 | What a higher-tier Two Way Runner does better | "All three": Pressure when he tackles, chases or corrals in support; Strength on the block at a stoppage; Work Rate on the run back to defend | Pick |
| 11 | A DNA is a tendency, never a must | "DNA doesnt mean they NEVER do something else, theyre still footballers and they still need to adapt to the game in front of them" | Words |
| 12 | Two DNA on one player | "the player has to react to the game state ... i dont see these as pulling in opposite directions, they make him a more complete player" (whole comment in `docs/DNA.md`) | Words |
| 13 | Tuning | "idk, we need to tune what a bronze vs legend boost looks like"; "while we develop the brain, if a DNA is not playing the way its fantasy describes we can retune, rename, reallocate until the game a) plays organically like football and b) the DNA elements naturally tie into the sim" | Words |
| 14 | The brain | "yeah uhhh, the whole brain is not written essentially, even the ruck contest will likely need to be reworked now" | Words |
| 15 | Withdrawn | He picked "Small early, big late" for the ladder's shape, then typed "wait". Never recorded as a rule, and the real numbers did not back it (appendix). Do not use it | - |
| 16 | Tagger: what the debuff touches | "His skills, not his body": while the Tagger is on him, his man's footy skills count lower (winning it, marking, kicking, handballing, goalkicking, seeing and reading the play); his Speed, Endurance, Strength and Work Rate stay his own | Pick |
| 17 | Tagger: how big | "Your ladder, flipped": Bronze takes 2 off each skill, Silver 4, Gold 6, Hall of Fame 8, Legend 10; a start, then tuned | Pick |
| 18 | Breaking a tag | "rare chance for a player to break a tag and actually play better" | Words |
| 19 | What "actually play better" is | "The tag flips": what the Tagger was taking off, his man now gets on top | Pick |
| 20 | How long a broken tag lasts | "The rest of the match": once broken it stays broken to the final siren (18 Dec) | Pick |
| 21 | What decides it | "The two men, and help lifts it": rare for everyone, a little better for a better player, a little worse against a better Tagger; a half-time rally that works and a Two Way Runner disrupting the Tagger at stoppages lift it (18 Dec) | Pick |
| 22 | How rare | "the better the player and the worse the tagger compounds to a max rate of 5/20" (18 Dec, typed into a box that asked how often the tag breaks in 20 matches with no rally and no Two Way Runner helping) | Words |
| 23 | The rally | "coach can speak to them at half time, rally the group to help out the tagged player"; then "Instead of the usual speech": at half time the coach picks the usual speech or the rally (18 Dec) | Words, then pick |
| 24 | Two Way Runners and taggers | "two way runners can disrupt taggers at stoppages" | Words |
| 25 | The Tagger's own boost | "it needs a boost to his defensive tenaciousness somehow"; then "Pressure": while he is on his man his Pressure counts higher by his tier (18 Dec) | Words, then pick |
| 26 | Mobile Ruck: what a higher tier is better at | "Winning it when he hunts it": the boost goes on Contested ball when he goes after the ball after the tap; his block and his run with the mids get none (18 Dec) | Pick |
| 27 | Contested Bull: what a higher tier is better at | "Winning it in tight": the boost goes on Contested ball when he goes in for it at a stoppage or on the ground; his handball out gets none (18 Dec) | Pick |
| 28 | Tagger: when he is "on him" | "Only when Berry is close": the debuff and the Tagger's boost apply only while the Tagger is close enough to tackle his man or contest the ball with him; 20 m clear, his man kicks at his own rating (18 Dec) | Pick |
| 29 | Tagger: the skills his pick did not name | Ticked "Contested marking" and "Forward craft": both also count lower. One-on-one and Pressure not ticked; the box said Ruck, Discipline and Durability stay his own unless he said otherwise, and he did not (18 Dec) | Pick |
| 30 | Breaking the tag: the "better player" | "His overall rating" (18 Dec) | Pick |
| 31 | Breaking the tag: the "worse tagger" | "His Tagger tier", not his Pressure (18 Dec) | Pick |
| 32 | Breaking the tag: the low end | "About 1 in 20": a low-overall mid under a Legend Tagger, no help; between that and 5 in 20, "Even steps" (18 Dec) | Pick |
| 33 | Breaking the tag: how it happens | "it can happen without the coach rev up, the coach rev up brings the teammates to help him break the tag and improves the likelihood with no guarantee that the player will break it. The player can naturally break if if the tag is ineffective, if the player has a big quarter say 10 disposal and a goal, they can break it if they are much better player"; then "It opens a chance to break" (a big quarter gives him a chance at the quarter's end; no big quarter, no chance); what a big quarter is: "if he has his normal average output, if the tag does not limit him" (18 Dec) | Words, then pick, then words |
| 34 | Help past 5 in 20 | "Help can go past 5 in 20": 5 in 20 is the top on his own; the rally and a Two Way Runner can take it higher (18 Dec). Overturns the earlier DRAFT reading that 5 in 20 was the ceiling with help | Pick |
| 35 | The rally | A rally that works "Doubles it"; then "binary works or it doesnt, not all coach actions will work the same way"; a rally that does not work: "c: coach has limited action points during breaks" (the break is wasted, his chance unchanged). Overturns the earlier DRAFT reading that the rally runs on the 21 Nov five-result roll. Its odds: "dont stress about the rally chances, just implement it and note the gaps for later / coach actions are a different area, i want to focus only on dna and then brain" (18 Dec) | Words and picks |
| 36 | The Two Way Runner's help | "two way runners cant break a tag perse, but they can help the tagged player break it, if that makes sense, and yes A: by tier" (option A: Bronze lifts the chance by a quarter, 2 in 20 to 2.5, up to Legend doubling it, 2 in 20 to 4) (18 Dec) | Words and pick |
| 37 | A hurt Tagger | "Tag ends, plays free": his man goes back to his own ratings, no flip; the coach can set a new tag at the next break (18 Dec) | Pick |
| 38 | Who can tag | "you're right. only taggers can tag. i will handpick more taggers so each team has about 1 decent one" (18 Dec). Overturns his answer a box earlier ("it works slightly, like half as much as a bronze tagger, not worth doing really but can work if youre desperate") | Words |
| 39 | The rules book's 10 Nov tag sizes (2.58) | "Retire them": his DNA rulings replace them (18 Dec). Only he edits the rules book | Pick |
| 40 | A locked Bronze Tagger | "another brain thing. he will still do the tagging actions but with no stat bonus. brain will make him follow the taggee around like theyre attached by a cable" (18 Dec). He takes nothing off his man and gets no Pressure boost; the brain keeps him on his man | Words |

Older rulings this rests on. His words: "yes every club gets it" (9 Nov); "I can't have you just fiddling with dials
anonymously, nothing happens without my say so." (15 Dec); a locked DNA is "attached to their player
profile/identity, but greyed out, with a UI element showing what he needs to achieve to activate it" (17 Dec).
Options he picked: the pass mark "Within 10%" (17 Nov); "No hidden bonuses" (5 Dec).

## 4. How it plays

### 4.1 Worked examples (real players, real ratings)

- **One rating.** Brodie Grundy is a Hall of Fame Tap Ruck with Ruck 83. At the hitout he rucks like a 91. Jarrod
  Witts (Silver, Ruck 81) rucks like an 85.
- **Two ratings (decision 9).** Marcus Bontempelli is a Legend Playmaker: Kicking 65, Handballing 60, Vision 81. When
  he gets it on the move and sends it forward he kicks like a 75 or handballs like a 70, and sees the play like a 91.
- **Three acts (decision 10).** Sam Walsh is a Legend Two Way Runner: Pressure 77, Strength 61, Work Rate 42. His
  supporting pressure counts as 87, his block at a stoppage as 71, his run back to defend as 52.
- **Own moment only.** Luke Ryan is a Legend Distributor with Kicking 76. His words on a Distributor: "in rebound 50
  scenarios he will bite off ambitious kicks that other players would not dare, and he can hit them more often".
  There Ryan kicks like an 86 and sees it like a 35 (Vision 25). Everywhere else he is a 76 and a 25.
- **Locked Bronze.** A locked Bronze Distributor takes the same ambitious kicks, at his own Kicking.
- **Past 99.** Jacob Weitering is a Legend Brick Wall with One-on-one 91: he defends a one-on-one as a 101.
- **Ageing.** Scott Pendlebury is 38 and a Legend Playmaker: Kicking 44, Handballing 66, Vision 60 today. His ratings
  keep falling as they do now. His DNA, his tier and his +10 never do.
- **Two DNA, one rating.** Ryan is also a Gold Dasher (+6), and the Dasher's boost lands on Kicking (18 Dec), so
  a long kick as he runs it out of defence gets +10, not +16.

### 4.2 What gets better, DNA by DNA

The quote is his, from `docs/DNA.md`. "Picked" rows are decisions 9, 10, 26 and 27 and, for the Tagger, the picks among
decisions 16 to 25 (rows 18, 22 and 24 there are his own words). Every other rating is the builder's
rating he picked in the question box on 18 Dec 2026 (the label quoted where it is more than the rating's name). Every
DNA now has its rating(s); the Tagger's are in 4.3. Each boost lands only in that DNA's own moment, his ladder size.

| DNA | His words | Rating | State |
|---|---|---|---|
| Tap Ruck | "increased likelihood of a) winning the hitout and b) hitting it to advantage" | Ruck and Vision ("Ruck,Vision", 18 Dec) | Picked |
| Mobile Ruck | "after the tap he will hunt the ball or run with his mids to create an option or lay a block" | Contested ball, when he hunts it after the tap | Picked |
| Tagger | "a permanent slight debuff while hes on him"; "it needs a boost to his defensive tenaciousness somehow" | His own Pressure up; his man's footy skills down | Picked (4.3) |
| Contested Bull | "contested bulls think only about getting the ball in tight places" | Contested ball, when he goes in for it at a stoppage or on the ground | Picked |
| Playmaker | "they get it on the move and push it forward with aggressive ball movement" | Kicking or Handballing, and Vision | Picked |
| Engine | "run hard to create options either side of the ball" | Work Rate and Endurance ("Both", 18 Dec) | Picked |
| Two Way Runner | "supporting pressure, blocking at stoppages and getting fast back in defence to lend a hand" | Pressure, Strength, Work Rate | Picked |
| Sharpshooter | "takes tougher shots and has a higher chance of hitting them" | Goalkicking and Forward craft (18 Dec) | Picked |
| Mosquito | "increased propensity to go for tackles in the front half" | Pressure and Speed ("Both", 18 Dec) | Picked |
| Goalsneak | "reads the crumbs well, hitting f50 stoppages at pace for a quick snap at goal" | Forward craft (18 Dec) | Picked |
| Gorilla | "looks for body contact with his defender, crashes the packs and brings the ball to ground" | Strength (18 Dec) | Picked |
| Ruckcraft | "if youre running dual ruck he will take forward 50 ruck contests too" | Ruck and Forward craft ("Both", 18 Dec) | Picked |
| Aerial Threat | "he runs and jumps toward the ball carrier to claim a mark, using his pace and leap to create distance from defenders" | Marking and Speed ("Both", 18 Dec) | Picked |
| Interceptor | "is quick to react to an opponents forward entry" | Reading the play (18 Dec) | Picked |
| Backline General | "his leadership and game sense allow him to pick the best options to clear the danger" | Vision and Reading the play ("Both", 18 Dec) | Picked |
| Brick Wall | "a 1v1 specialist, he will ground aerial forwards with his elite body work" | One-on-one, Strength and Contested marking ("One-on-one,Strength,Contested marking", 18 Dec) | Picked |
| Dasher | "either with a raking boot to take bulk metres, or running it out with leg speed and overlapping handballs" | Kicking and Speed ("Kicking,Speed", 18 Dec) | Picked |
| Distributor | "he will bite off ambitious kicks that other players would not dare, and he can hit them more often" | Kicking and Vision ("Both", 18 Dec) | Picked |
| Lockdown | "he sticks to ground level and applies pressure, sort of like a contested bull but in the backline" | Pressure and Contested ball ("Both", 18 Dec) | Picked |

### 4.3 The Tagger (decisions 16 to 25 and 28 to 39)

The one DNA that works on an opponent. Jarrod Berry (Silver Tagger, Pressure 52) goes to Marcus Bontempelli
(Contested ball 76, Marking 50, Contested marking 47, Kicking 65, Handballing 60, Goalkicking 60, Vision 81,
Reading the play 33, Forward craft 35, Speed 74, Endurance 80).

- **Who tags.** Only a man who holds the Tagger DNA can be set to tag (decision 38). The director handpicked more
  Taggers on 18 Dec, then set his full list on 19 Dec (63 in all, every club at least one; docs/DNA.md "His full
  Tagger list"). A locked Bronze Tagger follows his man "like theyre attached by a
  cable" but takes nothing off him and gets no Pressure boost (decision 40).
- **While Berry is close to him** (close enough to tackle him or contest the ball with him; decision 28). Berry's
  Pressure plays as 56. Bontempelli's footy skills each play 4 lower: Contested ball 72, Marking 46, Contested
  marking 43, Kicking 61, Handballing 56, Goalkicking 56, Vision 77, Reading the play 29, Forward craft 31. His
  Speed, Endurance, Strength, Work Rate, One-on-one, Pressure, Ruck, Discipline and Durability do not change.
- **Bontempelli 20 m clear of Berry.** He plays at his own ratings: a kick there is a 65.
- **No tag set.** Berry plays his regular midfield role: no boost, nothing off anyone.
- **Breaking the tag** (decisions 30 to 33). It comes out of the play, not a bare roll. If Bontempelli has his
  normal average output in a quarter despite Berry, the tag did not limit him, and at the quarter's end he gets a
  chance to break it. No such quarter, no chance. The chance is higher the higher his overall and the lower Berry's
  Tagger tier. Over a season of tagged matches with no help, it lands between 1 in 20 (a low-overall mid under a
  Legend Tagger) and 5 in 20 (a high-overall player under a Bronze), in even steps between.
- **The flip.** Once broken, his skills play 4 higher than his own (Contested ball 80, Kicking 69, Handballing 64,
  Vision 85 and so on) to the final siren. Berry keeps following him.
- **Help** (decisions 34 to 36). A Two Way Runner can't break a tag himself but helps Bontempelli break it by
  disrupting Berry at stoppages: Ed Richards (Bulldogs, Bronze) lifts his chance by a quarter (2 in 20 to 2.5); a
  Legend would double it (2 in 20 to 4). At half time the coach can give the rally instead of the usual speech: it
  works or it doesn't. When it works it doubles his chance; when it doesn't, the break is wasted and his chance is
  unchanged. Help can take the chance past 5 in 20.
- **Berry is hurt and goes off** (decision 37). The tag ends and Bontempelli plays free at his own ratings, no flip.
  The coach can set a new tag at the next break.
- **The rules book's old sizes** (2.58, 10 Nov: the tagger "keeps about 60% of usual ball share"; the tagged man
  picked as the carrier 66% down to 42%) retire (decision 39). The director edits the rules book himself.

## 5. Functional requirements (EARS)

- **FR-1 Tendency.** While a player holds a DNA, locked or not, the brain shall weigh that DNA's way of playing the
  same at every tier.
- **FR-2 Never a must.** While a holder's tendency does not suit the game in front of him, the brain shall let him
  choose another action.
- **FR-3 Boost.** While a player holds an unlocked DNA, when an act that DNA covers is decided, the brain shall add
  his tier's boost to each rating that DNA uses for that act.
- **FR-4 Same amount.** The brain shall choose whether he tries his DNA's act before any boost is added, so a boost
  never changes how often he tries it. Where the boost is on a rating that chooses (the Playmaker's Vision), it
  changes which option he finds, not how often he looks.
- **FR-5 Ladder.** The brain shall read each tier's boost from data. At the start: Bronze 2, Silver 4, Gold 6, Hall
  of Fame 8, Legend 10.
- **FR-6 Locked.** While a DNA is locked, the brain shall apply its tendency and a boost of 0.
- **FR-7 Own moment only.** While he is doing anything his DNA does not cover, the brain shall use his own ratings.
- **FR-8 Bigger one only.** When two of his DNA boost the same rating in one act, the brain shall apply the larger
  boost and no other.
- **FR-9 Past 99.** The brain shall not cap a boosted rating at 99.
- **FR-10 No DNA, no boost.** While a player does not hold a DNA, the brain shall give him no boost from it.
- **FR-11 Two tendencies.** While a player holds two DNA, the brain shall choose between their tendencies from the
  game state (his Interceptor and Brick Wall example in `docs/DNA.md`).
- **FR-12 Every club.** The brain shall apply all of this to every club alike.
- **FR-13 Ageing.** The game shall never remove a DNA, lower a tier or shrink a boost because of a player's age.
  Ratings shall age as they do today.
- **FR-14 Sons.** When a player's son enters a draft class, the game shall give the son his father's DNA, each a
  locked Bronze ("Locked Bronze", 18 Dec). A past father's made-up son inherits "The DNA his dad played" (18 Dec;
  20 Dec "Yes, dad's DNA"); a past father with a real AFL son fathers no made-up son (docs/DNA.md, Sons). Built in
  phase 4.
- **FR-15 Basketball background.** The Basketball background shall change nothing in a match.
- **FR-16 His say.** Where a boost number is changed, the data shall carry his words and the date as its source.
- **FR-17 The table.** When the balance tool plays matches, it shall report, for each DNA and tier, the stats he
  picked for that DNA per game beside the real 2026 numbers, marked IN when within 10% (the pass mark he picked, "Within 10%") and OUT
  otherwise. The brain's own documents add a NEAR band at 20%; that band is not his words (DRAFT).
- **FR-18 Effects that are not a rating.** Where his words name an effect that is not a rating boost (Sharpshooter
  "is less impacted by weather and fatigue than other players"; Mosquito "recovers quickly when he forces a
  turnover"), the data shall hold it with no value until he says how it works.
- **FR-19 Tagger's boost.** While an unlocked Tagger is close to the man he is set to tag (close enough to tackle him
  or contest the ball with him), the brain shall add his tier's boost to his Pressure. Being close to his man is the
  Tagger's own moment (FR-7).
- **FR-20 Tagger's debuff.** While an unlocked Tagger is close to the man he is set to tag, the brain shall take
  his tier's ladder number (Bronze 2 to Legend 10) off that man's Contested ball, Marking, Contested marking,
  Kicking, Handballing, Goalkicking, Vision, Reading the play and Forward craft, and shall leave his other nine
  ratings as they are. When the man is clear of the Tagger, he plays at his own ratings.
- **FR-21 No tag.** While no tag is set, the brain shall play a Tagger in his regular role with no boost and no
  debuff.
- **FR-22 Breaking the tag.** When a quarter ends in which a tagged player had his normal average output despite
  the tag, the brain shall give him a chance to break it; after any other quarter, none. The chance shall rise with
  his overall rating and fall with the Tagger's tier, in even steps, sized so that with no help the tag breaks in
  1 match in 20 for a low-overall mid under a Legend Tagger and 5 in 20 for a high-overall player under a Bronze.
- **FR-23 The flip.** When a player breaks the tag, the brain shall end the debuff, add the same number to each of
  those skills until the final siren, and keep the Tagger following him.
- **FR-24 Help.** While a Two Way Runner disrupts the Tagger at stoppages, the brain shall lift the tagged player's
  chance of breaking the tag by the runner's tier: a quarter more for a Bronze, double for a Legend. After a
  half-time rally that works, it shall double that chance. Help may take the chance past 5 in 20. A Two Way Runner
  never breaks a tag himself.
- **FR-25 The rally.** When a side has a tagged player at half time, the game shall let its coach give the rally in
  place of the usual half-time speech (his pick: "Instead of the usual speech"), for every club alike. It either
  works or it does not; when it does not, the break is wasted and the tagged man's chance is unchanged. How often
  it works, and what decides it, belong to coach actions, outside this plan (decision 35).
- **FR-26 Only Taggers tag.** The game shall let a coach set a tag only with a man who holds the Tagger DNA, locked or
  not.
- **FR-27 A hurt Tagger.** When a Tagger goes off hurt for the match, the brain shall end the tag; his man plays at
  his own ratings with no flip, and the coach may set a new tag at the next break.
- **FR-28 A locked Tagger.** While a locked Bronze Tagger is set to tag, the brain shall keep him following his man
  all match "like theyre attached by a cable", shall take nothing off his man and shall give him no Pressure boost
  (decision 40).

DRAFT readings, not requirements until he says (open 3 and 4):

- "His normal average output" is his own average disposals and goals a quarter, from his season so far (his
  example: "a big quarter say 10 disposal and a goal").
- The Two Way Runner's lift steps evenly from Bronze (a quarter more) to Legend (double).
- The Two Way Runner disrupts the Tagger on his own, as a tendency, when a team-mate is tagged: no coach call.
- The rally is not offered once the tag is broken.

- A holder tries his DNA's thing more often than a player without it ("Try it more often", 18 Dec, open 1); how much
  more often: "A bit: 12 of 20" (21 Dec), a fifth more often than a non-holder.
- When a boosted player contests a boosted opponent, or two holders of one DNA meet (two Tap Rucks at a hitout),
  each brings his own boosted rating and nothing more is added.
- A DNA goes with the player wherever he lines up: its moment either comes up there or it does not.

## 6. Non-functional requirements

- **Values live in data.** No boost number in code. Every number sits in `data/brain` with a source. One with no
  ruling holds no value, and the reader returns nothing rather than a stand-in.
- **Cheap at run time.** DNA names, tiers and acts become fixed numbers when the data loads. When a match starts,
  the DNA of every man named for the match (bench included, so an interchange needs no new work) is worked out
  once into a table of boost per act and rating. A contest reads one table entry: no text matching and nothing
  created while the ball is live.
- **Threads.** The table belongs to its match and is never shared between matches. Rule data is loaded on the main
  thread before background matches start.
- **Same result everywhere.** The same seed gives the same match on PC and phone. A DNA look-up draws no random
  number.
- **Saves.** DNA is read again from the data on load. A player with no DNA entry must not crash anything.
- **Nothing hidden.** A boost that changes a contest must be able to be shown to the person playing (phase 4).
- **Cost is measured and reported, not a gate** (his 5 Dec words on the brain: "i dont care. build it, optimise
  later").
- **Security.** Offline, no accounts, no network: nothing to secure beyond the data checks.

## 7. Acceptance criteria (Given / When / Then)

Phase in brackets. Examples that lean on a DRAFT rating or moment say so.

- **AC-1 Ladder (2).** Given Brodie Grundy (Hall of Fame Tap Ruck, Ruck 83). When he contests a centre hitout. Then
  his Ruck counts as 91 and his Vision as 63 (Vision 55) on where he hits it.
- **AC-2 Two ratings (2).** Given Marcus Bontempelli (Legend Playmaker; Kicking 65, Handballing 60, Vision 81). When
  he gets it on the move and sends it forward. Then his kick counts as 75 or his handball as 70, and his Vision as
  91.
- **AC-3 Three acts (2 for the pressure and the block, 3 for the run back).** Given Sam Walsh (Legend Two Way
  Runner; Pressure 77, Strength 61, Work Rate 42). Then his supporting pressure counts as 87, his block at a
  stoppage as 71 and his run back to defend as 52.
- **AC-4 Own moment only (3).** Given Luke Ryan (Legend Distributor, Kicking 76). When he kicks out of defensive 50.
  Then his Kicking counts as 86 and his Vision 35. When he kicks anywhere else. Then they count as 76 and 25. ("Out of defensive 50" is the
  builder's reading of his "in rebound 50 scenarios" and "kick ins": DRAFT.)
- **AC-5 Locked (2).** Given a locked Bronze holder. When his DNA's moment comes. Then he shows the tendency and
  every rating counts unchanged.
- **AC-6 Same amount (2).** Given one match situation played twice on the same seed, the holder a Bronze the first
  time and a Legend the second. Then he chooses the same act both times; only how it comes off may differ.
- **AC-7 Bigger one only (3).** Given a player whose two DNA boost one rating in one act, at +10 and +6. Then the
  boost is 10.
- **AC-8 Past 99 (3).** Given Jacob Weitering (Legend Brick Wall, One-on-one 91). When he defends a one-on-one. Then
  it counts as 101, his Strength 69 (59) and his Contested marking 75 (65).
- **AC-9 Ageing (1).** Given any DNA holder. When a season rolls over. Then his DNA and tiers are unchanged and his
  ratings changed exactly as they would without DNA.
- **AC-10 Sons (4).** Given a father with DNA. When his son enters a draft class. Then the son holds each DNA his
  father holds, each a locked Bronze. (Scott Pendlebury, Legend Playmaker: his son arrives a locked Bronze
  Playmaker.)
- **AC-11 Basketball background (2).** Given two players alike in everything but a Basketball background. When each
  plays the same brain match on the same seed. Then every number is the same.
- **AC-12 No DNA (2).** Given a player with no DNA entry or an empty one. When he plays. Then nothing crashes and
  every rating counts unchanged.
- **AC-13 Every club (2).** Given the same two lists with the club names swapped. Then every player's line in the
  per-match DNA table is identical.
- **AC-14 Data checks (1).** Given a boost number with no source, a DNA name outside his 19, or a tier outside the
  five. When the data checks run. Then they fail.
- **AC-15 The table (3).** Given 1,000 matches. Then the report lists, for each DNA and tier, the picked stats per
  game beside the real 2026 numbers, each marked IN or OUT.
- **AC-16 Same seed (2).** Given one seed. When the match is played twice. Then both results are identical.
- **AC-17 Tagger's debuff (2).** Given Jarrod Berry (Silver Tagger) set to tag Marcus Bontempelli (Contested ball
  76, Contested marking 47, Kicking 65, Handballing 60, Vision 81, Forward craft 35, Speed 74, Endurance 80,
  Pressure 74). While Berry is close to him. Then those skills count as 72, 43, 61, 56, 77 and 31, and his Speed,
  Endurance and Pressure count as 74, 80 and 74. When he is 20 m clear of Berry. Then his Kicking counts as 65.
- **AC-18 Tagger's boost (2).** Given Berry (Pressure 52). While he is on the man he is set to tag. Then his
  Pressure counts as 56. Given no tag is set. Then it counts as 52 and nobody's skills change.
- **AC-19 The flip (3).** Given Bontempelli breaks Berry's tag in the second quarter. Then his skills count as 80,
  69, 64 and 85 until the final siren, and Berry still follows him.
- **AC-20 How rare (3).** Given 1,000 matches with a tag set and no rally or Two Way Runner helping. Then a
  high-overall player under a Bronze Tagger breaks it in about 5 matches in 20, a low-overall mid under a Legend in
  about 1 in 20, and pairings between land in even steps between. A tag breaks only at the end of a quarter in which
  the tagged man had his normal average output.
- **AC-21 The rally (3; the coach's own screen in 4).** Given a side with a tagged player at half time. Then its
  coach is offered the usual speech or the rally, one in place of the other, whichever club it is. When the rally
  works, the tagged man's chance in the second half is double what it would be; when it does not, it is unchanged.
- **AC-22 The Two Way Runner (3).** Given a tagged player who would break the tag 2 matches in 20. When a Bronze Two
  Way Runner on his side disrupts the Tagger at stoppages. Then about 2.5 in 20; with a Legend, about 4 in 20.
- **AC-23 Only Taggers (2).** Given a man with no Tagger DNA. When the coach tries to set him to tag. Then the game
  does not allow it, for every club.
- **AC-24 Hurt Tagger (3).** Given Berry goes off hurt in the second quarter while tagging Bontempelli. Then
  Bontempelli's skills count at his own ratings for the rest of the match, with no flip.

## 8. Error handling

| Condition | What the game does |
|---|---|
| A player has no DNA entry (a game-made player) or an empty one | No tendency, no boost, no crash |
| A DNA name outside the 19, or a tier outside the five | The data checks fail the build. In a match it is ignored and named in the report |
| A boost with no value set | No boost. Never a stand-in number |
| The rating a boost lands on is missing on an old save | The rating's usual default, as today, then the boost |
| Two of his DNA boost one rating in one act | The bigger boost only |
| A holder comes on from the bench, or goes off injured | His line is already in the match's table; it applies while he is on the ground |
| The Tagger or his man is on the bench | Nothing comes off his man and the Tagger gets no boost: both apply only while he is on him. The tag stays his: "he never goes to the bench unless his taggee does" (17 Dec); the rules book (2.58) has a benched midfielder keep the tag (relayed there, not his words) |
| The Tagger is hurt and cannot go on | The tag ends; his man plays at his own ratings, no flip; a new tag can be set at the next break (FR-27) |
| A man with no Tagger DNA is set to tag | Not allowed (FR-26). An old save with such a tag set drops the tag and names it in the report |
| A club has no Tagger | It cannot set a tag (Richmond and the Western Bulldogs today, his 18 Dec picks) |
| A tier no real player holds (no Legend Tap Ruck today) | The ladder still defines it. The table shows "no real players" and does not judge it |
| A dataset with no DNA file | As today: players untouched |

## 9. Implementation plan

Each phase ends with its suites and both data checks green. A phase that changes play also needs the balance table.

- **Phase 0, now, documents only.**
  - [x] This spec merged; his 17 Dec tier rules in `docs/DNA.md`.
  - [ ] He checks section 4.2 and answers the open list as each item is needed.
- **Phase 1, data, no change to play.**
  - [x] `data/brain/dna.json`: each DNA's lines from his words (new `DIR-` codes), the acts it covers, the ratings
        his words or picks name, and the ladder. Anything DRAFT stays without a value. Reader:
        `BrainRules.dna_boost`, `boosted_rating`, `tag_takes_off` (21 Dec).
  - [x] Both checkers learn the DNA section (names against `GameDB.DNA_NAMES`, tiers against `DNA_TIERS`), with a
        fault in the broken fixture and the test pins moved.
  - [x] The real 2026 per-tier reference file, from the stats he picked, re-checked (the appendix is a first cut):
        `tools/balance/afl_dna_tier_rates.json`, built by `tools/balance/build_dna_tier_rates.py` (21 Dec).
  - [x] AC-9 (`_test_dna_kept_for_life`: ten seasons of `Growth.age_step`, the step a season rollover runs), AC-14 (`_test_dna_file_is_checked`).
- **Phase 2, the centre ball-up.** Row 232 runs from the throw to the first clearance kick and is held in another
  session's draft. This phase adds DNA to that build when he says; it does not start it. Fully inside it: Tap Ruck.
  Partly inside it: Mobile Ruck, Contested Bull, Playmaker (the first kick), Two Way Runner (the pressure and the
  block; the run back comes later), Tagger (his boost and what he takes off his man; breaking the tag and the rally
  come in phase 3). The ruck contest is reworked around them (decision 14).
  - [x] The per-match DNA table (`BrainDNA.of_match`); tendencies and boosts at the ball-up (23 Dec). Each DNA's pull is
        measured over all 18 clubs with `tools/brain/dna_pulls.gd` (`data/brain/dna.json` `rules.pulls`).
  - [x] AC-1, AC-2, AC-3 (pressure and block), AC-5, AC-6, AC-11, AC-12, AC-13, AC-16, AC-17, AC-18, AC-23: a named check
        for each in `tests/test_brain_dna.gd`.
  - [ ] One real-pace film to him: he says whether each ball-up DNA reads as real footy.
- **Phase 3, every match (row 233).** The other DNA as the brain reaches each part of the game, each asked of him
  first.
  - [ ] AC-3 (run back), AC-4, AC-7, AC-8, AC-15, AC-19, AC-20, AC-21 (every club's coach).
  - [ ] Tuning rounds: a row that is OUT goes to him with the table; a boost changes only on his say; he watches a
        film of each tuned DNA.
- **Phase 4, later, each on his say.**
  - [x] Screens show DNA and its boost: his own rating with the boost beside it (decision 5's option; look approval).
        Profile built 21 Dec (`PlayerSheet.attr_bar`, `BrainRules.dna_rating_boosts`); his look OK 21 Dec ("Looks good, merge it").
  - [ ] The half-time screen offers the rally beside the usual speech, each with its upside, downside, size and
        odds (AC-21; look approval).
  - [x] The old Football DNA and the 13 Dec roles retire (21 Dec, "Now, before the brain").
  - [ ] The old engine's Basketball edge goes (decision 8): still in `MatchSim.gd` (`BASKETBALL_SPACE`), which no
        match runs while the engine is off.
  - [x] Sons inherit their father's DNA (`FamilyTies`; AC-10). Built 21 Dec, ahead of the rest of phase 4.
  - [ ] Unlocking a locked Bronze; tiers changing across seasons. The profile already says what wakes each dormant
        DNA (`PlayerDNA.wake_line`, 21 Dec); the waking itself comes when the brain plays seasons.

## 10. Out of scope

- Who holds which DNA, at what tier, and who can earn one.
- How a locked Bronze is unlocked, and how a tier rises in later seasons.
- DNA for game-made draftees other than sons.
- Any screen (phase 4 names what the screens must show).
- The tagger and the bench: the rules book (2.58) and his 17 Dec words differ; `docs/DNA.md` records it.
- Coach actions: how often the rally works and what decides it ("coach actions are a different area, i want to
  focus only on dna and then brain / coach actions will tie into other systems like relationships and club politics
  which arent within the scope of this session"; 18 Dec), and his "limited action points during breaks".

## 11. Risks

- **Counting twice.** Tiers were cut on the stats he picked (Legend the top 2% of the pool, Hall of Fame to 5%, Gold
  to 7%, Silver to 14%, Bronze to a third), and ratings come from stats too. A boost on top can overshoot. The table
  in FR-17 is the check.
- **Two or three ratings.** Playmaker lifts two ratings and Two Way Runner three, where a Tap Ruck lifts one. The
  same +10 is then worth more on some DNA than others. The table will show it; the fix is his call.
- **The Tagger is worth more than its tier.** It takes its number off nine of his man's ratings whenever
  he is close to him, all match, and lifts the Tagger's own Pressure, where a Tap Ruck lifts one rating at the
  hitout. A broken tag swings the other way just as hard, for the rest of the match. The table in FR-17 has no
  real numbers for the Tagger (he picked no stat for it), so it is tuned on his say from the films.
- **Thin tiers.** Many top tiers hold one or two real players (Tap Ruck has one each at Silver, Gold and Hall of
  Fame and no Legend). One man's season is not a target.
- **Shape.** In the real 2026 numbers (appendix) about half the DNA rise in roughly even steps from Bronze to
  Legend, a few gain most early, a few hardly differ by tier, and only the Dasher's running bounces jump at the top.
  Even steps fits about half of them, not all.
- **Rules book.** His 25 Nov ratings rule says two players with the same Kicking kick the same, "modified only by
  live match state". The DNA boost adds to that list. He was shown this when he picked the ladder. The rules book
  still reads the old way, and only he edits it.
- **No matches yet.** Nothing can be tuned until the brain plays whole matches (row 233).
- **Old numbers in code.** The old Football DNA's effects are still in `MatchSim`. Retiring them must not leave both
  systems acting on one player.

## 12. Open (his to answer, each asked when the build needs it)

1. Answered 18 Dec: "Try it more often" (replacing "Same, no boost" the same day). A holder tries it more often than
   a non-holder; how much: "A bit: 12 of 20" (21 Dec).
2. Answered 18 Dec: every DNA's rating(s), in 4.2.
3. The Tagger, still not said: how close "close" is in metres (tuned with the brain); a Tagger who is tagged
   himself; how the rally and a Two Way Runner combine when both help (they multiply, add, or the bigger only);
   the Two Way Runner's steps between Bronze and Legend. Coach-action gaps (the rally's odds and what decides them)
   wait for that area (section 10).
4. A boosted player against a boosted opponent, two holders of one DNA in one contest, and a holder playing out of
   his usual position (the three DRAFT readings under section 5).
5. Answered 18 Dec: a son arrives with his father's DNA as locked Bronzes. Answered 20 Dec: the past fathers who can
   have a made-up son keep the DNA the director's boards gave them (docs/DNA.md, Sons); his approval of the 157 big names is next.
6. How the two effects in FR-18 work.
7. How few real players a tier can hold before its real numbers stop being a target on their own.

## Appendix: real 2026 numbers, a first cut

Each DNA's main picked stat per game in 2026, each tier as a multiple of Bronze. Players with 10 or more games in
2026 only; the tiers themselves were cut on 2024 to 2026. A builder's first cut, not yet re-checked: phase 1 makes
the proper reference file. (n1) and (n2) mean one or two players in that tier. Tagger has no picked stat.

| DNA | Stat | Locked | Silver | Gold | Hall of Fame | Legend |
|---|---|---|---|---|---|---|
| Tap Ruck | Hitouts to advantage | 1.09 | 0.99 (n1) | 1.28 (n1) | 1.30 (n1) | none |
| Mobile Ruck | Contested ball after the clearance | 0.62 | 1.17 | none | 1.27 (n1) | 1.36 (n1) |
| Contested Bull | Contested possession % | 0.97 | 1.12 | 1.12 | 1.14 | 1.27 |
| Playmaker | Goal assists | 0.92 | 1.29 | 1.46 | 1.50 | 1.71 |
| Engine | Time on ground % | 0.94 | 1.00 | 1.03 | 1.04 | 1.04 |
| Two Way Runner | Pressure in the back half | 0.76 | 1.10 | 1.24 | 1.15 | 1.24 |
| Sharpshooter | Score above expected per shot | 1.72 | 1.46 | 1.91 | 2.55 (n2) | 2.82 (n2) |
| Mosquito | Tackles inside 50 | 0.95 | 1.08 | 1.51 | 1.56 (n2) | 1.77 (n2) |
| Goalsneak | Crumbing | 0.88 | 0.90 | 1.04 | 1.15 (n2) | 1.29 |
| Gorilla | One-on-one in attack | 0.87 (n2) | 0.94 | 1.34 (n2) | none | 1.09 (n1) |
| Ruckcraft | Ruck contests | 0.66 | 2.35 | 4.36 | 4.23 (n1) | none |
| Aerial Threat | Marks on the lead | 0.58 | 1.09 | 1.24 (n2) | 1.74 (n2) | 2.10 (n1) |
| Interceptor | Intercept marks | 0.73 | 1.15 | 1.20 | 1.28 | 1.49 (n1) |
| Backline General | One-percenters | 0.97 | 0.94 | 0.69 (n2) | 1.30 (n2) | 1.25 (n1) |
| Brick Wall | One-on-one in defence | 0.99 | 1.08 | none | 0.93 (n1) | 1.09 (n1) |
| Dasher | Rebound 50s | 0.70 | 1.22 | 1.33 | 1.44 | 1.60 (n2) |
| Dasher | Running bounces | 0.70 | 0.86 | 1.15 | 2.46 | 4.28 (n2) |
| Distributor | Kicking efficiency % | 1.05 (n1) | 1.02 | 0.99 | 1.09 (n2) | 1.17 (n1) |
| Lockdown | Ground-ball gets in defensive 50 | 0.99 | 1.33 (n1) | 1.11 (n1) | 1.43 (n2) | none |

## Builder notes (not for him)

- His earlier words on sons inheriting DNA were searched for on 17 Dec in the rules book, `docs/DNA.md`, the memory
  notes and every saved session: only that day's line was found. The one older trace is `FamilyTies.gd`, which
  quotes a 29 Nov sign-off ("inherited by his father-son children") and applies it to the Basketball background.
  Search again before asking him anything about sons.
- 2K has five badge tiers and publishes no sizes; the ladder here is his 15 Dec pick, picked again on 17 Dec.
