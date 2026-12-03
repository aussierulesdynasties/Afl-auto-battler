---
command: intake:document-glossary
verified: ddf65a2e4
sources:
  - scripts/sim/Attributes.gd
  - scripts/sim/Rating.gd
  - scripts/sim/Ratings.gd
  - scripts/sim/Potential.gd
  - scripts/sim/FootballDNA.gd
  - scripts/sim/Traits.gd
  - scripts/sim/Roles.gd
  - scripts/sim/Archetypes.gd
  - scripts/sim/CoachReport.gd
  - scripts/sim/GateOdds.gd
  - scripts/sim/Opinion.gd
  - scripts/sim/Trust.gd
  - scripts/sim/Temperament.gd
  - scripts/sim/Bonds.gd
  - scripts/sim/Promises.gd
  - scripts/sim/Backing.gd
  - scripts/sim/Council.gd
  - scripts/sim/Factions.gd
  - scripts/sim/Culture.gd
  - scripts/sim/Ambitions.gd
  - scripts/sim/Leadership.gd
  - scripts/sim/TeamFamiliarity.gd
  - scripts/sim/Squad.gd
  - scripts/sim/Contracts.gd
  - scripts/state/RookieList.gd
  - scripts/state/Challenge.gd
  - scripts/core/EraRules.gd
  - scripts/core/CopyRules.gd
  - scripts/ui/FootballWords.gd
  - scripts/ui/TraitLink.gd
  - scripts/ui/ClubPage.gd
related:
  - domain/features.md
  - domain/user-model.md
  - architecture/data-model.md
  - flows/user-flow.md
  - system-description.md
---
# Glossary

This glossary covers the football words the game shows and the code names that sit behind them. The game speaks AFL: a list is a club's players, a rookie is a rookie-list signing and not a draftee, and a tag is a stopping job. The code often names the same thing differently (`Traits` for Football DNA, `defensive` for High Press), so each entry gives both.

**Sources of truth (read these if this doc and the code disagree):**
- The player's own dictionary, built at run time from the live catalogs: `scripts/ui/FootballWords.gd::entries`. It reads `scripts/ui/StatGuide.gd::STATS` and `scripts/ui/StatGuide.gd::TOPICS`, `scripts/sim/CoachReport.gd::PLAN_PARTS` and `scripts/sim/CoachReport.gd::PEP_EFFECTS`, and `scripts/ui/TraitLink.gd::names`. A long press on a word opens its rule (`scripts/ui/WordPress.gd`). This glossary never repeats that rule text; it points to the catalog.
- Word choice and the banned list: `docs/VISUAL_STYLE_GUIDE.md` section 5.1 (owner doc) and `scripts/core/CopyRules.gd::WORDS`.
- Code to label maps: `scripts/sim/CoachReport.gd::PLAN_NAMES`, `scripts/sim/CoachReport.gd::PEP_NAMES`, `scripts/sim/Archetypes.gd::NAME`, `scripts/sim/Traits.gd::DEFS`, `scripts/sim/Council.gd::ROLE_WORD`, `scripts/sim/Bonds.gd::WHAT`, `scripts/sim/Culture.gd::STRANDS`, `scripts/sim/Promises.gd::KIND_WORDS`.

> Shapes, ids and full enum value lists are in [data-model.md](../architecture/data-model.md). How these terms make up what the player does is in [features.md](features.md). The coach as the one actor, and the sacked and career-over states, are in [user-model.md](user-model.md). The DNA kinds one by one are in the owner doc `docs/systems/FOOTBALL_DNA.md`, and the relationship systems in `docs/systems/RELATIONSHIPS.md`.

## Terms

| Term | Definition | Where in code |
|---|---|---|
| Academy and father-son players | A club's own academy or father-son man. Where the rules list him before the draft, a rival's bid on him is matched with one of the club's picks. A club at or over 44 lists none. | `scripts/sim/Draft.gd::real_slots`, `scripts/sim/Draft.gd::pick_matched`; the rule in the `scripts/state/RookieList.gd` header |
| Almanac, honour board and achievements | The career's record books. The almanac keeps each season's entry. The honour board lists every player who left your club with 150 games, a best and fairest, a Brownlow or a flag for you. Achievements are a fixed list checked each season. | `scripts/sim/Almanac.gd::season_entry`, `scripts/sim/HonourBoard.gd::qualifies`, `scripts/sim/Achievements.gd::DEFINITIONS`; screen key `almanac` |
| Ambitions (a player's) | What a player wants from his season, read at season start for every club's players by the same rules. Goals: `games`, `milestone`, `wins`, `leader`, `contract`. States: `active`, `met`, `soured`, `lapsed`. Not the culture strand of the same name. | `scripts/sim/Ambitions.gd::GOALS`, `scripts/sim/Ambitions.gd::STATES` |
| Archetypes (`coach_arch`) | The senior coach's two archetypes: one Strategic (Defence and System `DS`, Territory and Attack `TA`, Contest and Clearance `CC`, Possession and Control `PC`) and one Philosophical (Hardline Disciplinarian `HARD`, Analytical Tactician `ANA`, Father Figure `FATH`, The Gambler `GAMB`). Every senior coach holds one of each and their effects stack. A Strategic archetype's upside grows only while his side plays the plan he knows best. Not a player's type (see Player type). | `scripts/sim/Archetypes.gd::STRATEGIC`, `scripts/sim/Archetypes.gd::PHILOSOPHICAL`, `scripts/sim/Archetypes.gd::NAME`, `scripts/sim/Archetypes.gd::PLAN`; scores in `scripts/state/GameState.gd::coach_arch` |
| Attributes | A player's 18 ratings, each 1 to 99 on one league-wide scale, in four groups: Physical, Technical, Footy IQ and Mental. They are the only truth about a player; OVR is worked out from them. The long-press sheet shows each one as a "Rating". | `scripts/sim/Attributes.gd::KEYS`, `scripts/sim/Attributes.gd::PHYSICAL`, `scripts/sim/Attributes.gd::TECHNICAL`, `scripts/sim/Attributes.gd::FOOTY_IQ`, `scripts/sim/Attributes.gd::MENTAL` |
| Auto-pick | The Team selection button that picks the side for you. The word is on the banned list and kept only where the copy lint allows it (style guide 5.1). | `scripts/core/CopyRules.gd::WORDS`; `tools/lint/copy_voice.py` |
| Awards | Season awards built from a running per-player tally. Brownlow Medal: 3-2-1 votes in every home-and-away match, finals excluded. Coleman Medal: most home-and-away goals. Also Rising Star, All-Australian, the club best and fairest (named per club) and Coach of the Year. | `scripts/sim/Awards.gd`, `scripts/core/BestAndFairest.gd::award_name`, `scripts/sim/CoachOfYear.gd::score`; owner doc `docs/systems/STATS_AND_AWARDS.md` |
| Backing a kid | A promise of a run: a young player is told he has the next few senior games. Each backing is a ledger entry on the player, `p["backed"]`, whose state is `active`, then `done`, `broken` (left out while fit) or `lapsed` (the season ended first). | `scripts/sim/Backing.gd::can_back`, `scripts/sim/Backing.gd::RUN_GAMES` |
| Best 23 (`best23`) | Your saved match-day side: 18 on the ground and 5 on the interchange, chosen from Auto-pick in any week. Several code names still say 22 (`select_22`, `in_best22`, `_best22`) because they predate the fifth interchange. The club page heads the same side "Best 22" (F-053). In a Legacy season the bench follows that year's interchange rule. | `scripts/state/GameState.gd::best23`, `scripts/sim/Ratings.gd::select_22`, `scripts/sim/Ratings.gd::INTERCHANGE`, `scripts/sim/Ratings.gd::bench` |
| Big call | The hub's weekly "one big call" when no coach-arc beat is due: the most pressing of backing a young player, captaincy, press answers and assistant approaches. It is kept for the rest of the week. | `scripts/state/BigCalls.gd::candidates`, `scripts/state/BigCalls.gd::pick` |
| Bonds | Ties between players, kept on both sides: `mate` (close mate), `rival` (rival for the spot), `mentor` and `protege`, `ally` (leadership ally) and `family`. Only active ties are stored. Dropping, trading, delisting or backing one man reaches the other. | `scripts/sim/Bonds.gd::KINDS`, `scripts/sim/Bonds.gd::WHAT`, `scripts/sim/Bonds.gd::ACTIONS`; `scripts/state/GameState.gd::bonds` |
| Breakout | A development jump that carries a player beyond his POT, more likely when he is young. | `scripts/sim/Potential.gd::BREAKOUT_CHANCE`, `scripts/sim/Growth.gd::BREAKOUTS_PER_CLUB` |
| Captaincy | A captain and up to two vice-captains, three leaders in all. Co-captains are two or three captains. Same rules for every club. | `scripts/sim/Captaincy.gd::MAX_LEADERS`; `scripts/state/GameState.gd::captaincy` |
| Challenge (`challenge.kind`) | A career that starts with one constraint: `youth` (no trades for, or signings of, players over 24), `rebuild` (the bottom club of the real 2026 ladder with its three best gone) or `goal` (a goal the coach sets himself). | `scripts/state/Challenge.gd::KINDS`, `scripts/state/Challenge.gd::block_reason`; F-052 |
| Club budget | The fixed departmental budget the board gives each off-season, split across Recruiting, Development and High performance at one of four levels: Minimal, Standard, Strong, Elite. | `scripts/sim/ClubBudget.gd::AREA_LABEL`, `scripts/sim/ClubBudget.gd::LEVELS` |
| Club Forge | Where you create a player (your Forge prospect, who enters the first National Draft class like anyone else) and a club (an extra member of the competition that drafts its list in the League Draft). | `scripts/sim/ClubForge.gd`, `scripts/state/OwnProspect.gd::is_own`, `scripts/state/GameState.gd::add_custom_prospect`, `scripts/state/GameState.gd::custom_prospect_id`; screen key `forge` |
| Coach (you) | The senior coach of one club in one career, the game's only actor. | `scripts/state/GameState.gd::my_club`; see [user-model.md](user-model.md) |
| Coach arcs | The coach's career arcs. A beat of an active arc comes to the hub as one more event card, beside the story deck. | `scripts/sim/CoachArcs.gd::KINDS` |
| Coach style (internal) | A senior coach's match-day tendency: `balanced`, `stubborn`, `reactive`, `gambler`, `cautious`. The names are never shown about a real coach; the copy says what he does instead. Not the Gambler archetype. | `scripts/sim/Coaches.gd::STYLES`, `scripts/sim/MatchSim.gd::COACH_STYLES` |
| Coaching jobs | The six coaching jobs at every club: senior coach `SC`, senior assistant `SA`, midfield `MID`, forwards `FWD`, backline `DEF`, development `DEV`. Club staff are worked out from the coach records, never stored. | `scripts/sim/Coaches.gd::JOBS`, `scripts/sim/Council.gd::ROLE_WORD` |
| Combine | The National Draft Combine: the 20 m sprint, the 2 km time trial, the running vertical jump and the kicking test. Results are measured, so every club sees the same numbers. A prospect who missed testing has no result. | `scripts/sim/Combine.gd::TESTS` |
| Consequence (code `cost`) | The downside line of a decision gate, shown as "Consequence:". The code keys still say `cost`. | `scripts/sim/GateOdds.gd::COST`, `scripts/sim/CoachReport.gd::PLAN_PARTS`; see Gate |
| Council | The eight people who run a club's football department: the six coaching jobs, a List manager (`LM`) and a Head of high performance (`HP`). Each brings an agenda and a manner (`blunt`, `measured`, `warm`). At your club you are the senior coach, so seven sit around your table. | `scripts/sim/Council.gd::SEATS`, `scripts/sim/Council.gd::SEAT_JOB`, `scripts/sim/Council.gd::OFFICE_LABEL`, `scripts/sim/Council.gd::MANNERS`; agendas in `data/relations/agendas.json` |
| Culture | A club's three slow strands: Standards, Togetherness (`together`) and Ambition. Shown in words, never as a meter. Every club moves by the same rules. | `scripts/sim/Culture.gd::STRANDS`, `scripts/sim/Culture.gd::BANDS`; stored in `scripts/state/GameState.gd::relations` |
| Dataset | The real league season a career starts from, one season of real lists, ratings and draft class. The save keeps its id. | `scripts/core/Datasets.gd::_TABLE`, `scripts/core/Datasets.gd::DEFAULT`; ids in [data-model.md](../architecture/data-model.md) |
| Delisting and departures | A player taken off a list. How he left is one of `retired`, `delisted`, `rookie_delisted`, `catb_delisted`, and his name is kept for the records. | `scripts/core/GameDB.gd::departures`, `scripts/state/GameState.gd::departed_names` |
| Difficulty dials | Board patience and rival recruiting, each with three named steps chosen at New career. They change how long the board waits and how hard rivals bargain over trades with you. They never change development, and rivals get no hidden information or rating boost. | `scripts/sim/DifficultyDials.gd::DIALS`; sizes in `data/difficulty_dials.json` |
| Draft fit | The prospects in a National Draft class who suit the way your coach wants to play, by his two archetypes. Each archetype marks six a class, with your scouts' read as a range. It never says take him. | `scripts/sim/DraftFit.gd::marks`, `scripts/sim/DraftFit.gd::MARKED` |
| Draftee | A National Draft pick. In this game a draftee goes on the senior list and is not a rookie. | `scripts/state/RookieList.gd` header |
| Drafts | The draft family: the league redraft that opens a `redraft` career, the National Draft, the Rookie Draft, the Under-18 carnival week (after round 10, words only) and the mid-season rookie draft (after round 11, reverse-ladder order). | `scripts/sim/Draft.gd`, `scripts/state/MidseasonDraft.gd::CARNIVAL_AFTER`, `scripts/state/MidseasonDraft.gd::DRAFT_AFTER`, `scripts/state/RookieList.gd`; screen key `draft` |
| Era rules | The rules that change with the real season in a Legacy career: `rookie_list`, `free_agency`, `midseason_draft`, `medical_sub`, `substitutes`, `cat_b_rookie`, `coaches_votes`, `rising_star`, `match_review`, `last_disposal`. Each is read for a year. | `scripts/core/EraRules.gd::SWITCHES`, `scripts/core/EraRules.gd::on`; `data/legacy/era_rules.csv` |
| Factions | Groups of unhappy players who act together. A group moves from `forming` to `demanding` to `ultimatum`; the coach answers `meet`, `refuse` or `split`. Left too long or broken up, its leader asks to be traded at season's end. | `scripts/sim/Factions.gd::STATES`, `scripts/sim/Factions.gd::ANSWERS` |
| Fictional identity | A generated player's optional nickname and one interest outside footy. Presentation only; real players get neither. | `scripts/core/FictionalIdentity.gd::nickname` |
| Football DNA (code `Traits`, `trait`) | How a player plays, beside his OVR (how good he is). Each kind has five tiers, Bronze, Silver, Gold, Hall of Fame and Legend; career games gate the tier (25, 50, 100, 200, 300). A player holds five at most, plus the kinds that come on top (Unicorn, Wet-weather player, Fine Wine) and Hothead. The screens always say "Football DNA"; "trait" survives only in code. | `scripts/sim/Traits.gd::DEFS`, `scripts/sim/Traits.gd::ON_TOP`, `scripts/sim/Traits.gd::EARNED`, `scripts/sim/FootballDNA.gd::TIERS`, `scripts/sim/FootballDNA.gd::GAMES`, `scripts/sim/FootballDNA.gd::CURATED`; the sheet `scripts/ui/TraitLink.gd::open`; kinds in `docs/systems/FOOTBALL_DNA.md` |
| Football words | The in-game dictionary: a long press on a football word opens its exact rule. Look-up only. | `scripts/ui/FootballWords.gd::entries`, `scripts/ui/FootballWords.gd::find_in`, `scripts/ui/WordPress.gd` |
| Form (reserves form) | Every fit player left out turns out in the reserves each week, with a game line rated on the senior scale. Team selection marks the three players in the side in the worst form and the three reserves in the best. Display only. | `scripts/sim/ReservesForm.gd::marks` |
| Free agency | The off-season market for out-of-contract players. You get two offers that rivals answer; the second is your final offer. A free agent who would not make your best 23 refuses while a club that would play him has an offer in. Legacy seasons have it only from its era. | `scripts/sim/Contracts.gd::FA_ROUNDS`, `scripts/sim/Contracts.gd::free_agent_terms`; `free_agency` in `scripts/core/EraRules.gd::SWITCHES` |
| Game plan (`club_plan`) | The club's standing plan; every match starts with it. Five plans, each shown under a name that differs from its key: Balanced (`balanced`), Attack Corridor (`attacking`), High Press (`defensive`), Win Contest (`contest`), Controlled Tempo (`controlled`). | `scripts/sim/CoachReport.gd::PLAN_NAMES`, `scripts/sim/CoachReport.gd::PLAN_PARTS`, `scripts/state/GameState.gd::CLUB_PLANS`, `scripts/state/GameState.gd::club_plan`, `scripts/sim/MatchSim.gd::PLANS` |
| Gate (decision gate) | A choice where each option states its Gain and its Consequence, with the size and odds as percentages in football words, and never which option is better. Match-day calls, plans, pep talks and tags are gates. | `scripts/sim/GateOdds.gd::GAIN`, `scripts/sim/GateOdds.gd::COST`; grammar in style guide 5.1 |
| Gather Round | One home-and-away round a season played as a shared league event at the host city's grounds. | `scripts/sim/GatherRound.gd::round_of` |
| Growth and XP | Development. A senior game, training and a reserves game each add XP, and growth turns it into attribute points at his potential's pace. | `scripts/sim/Growth.gd::PACE`; see features.md "Growth, potential and ageing" |
| Hothead | The one bad DNA kind, earned when discipline is poor (its line in `DEFS` is a maximum of 29). It comes on top of the five. | `scripts/sim/Traits.gd::DEFS`, `scripts/sim/Traits.gd::is_bad` |
| Injuries and the medical panel | Injuries are rolled by kind and severity. A player with five or more concussions inside five years must pass a medical retirement check. | `scripts/sim/Injuries.gd::KINDS`, `scripts/sim/MedicalPanel.gd::sits`, `scripts/sim/MedicalPanel.gd::CLEAR_CHANCE` |
| Leadership (rating) | How much a dressing room follows a player, 1 to 99, shown beside his other ratings. Not playing quality: OVR and attributes never feed it, and naming him captain does not raise it. Worked out when read, never stored. Not the Leadership DNA kind, and not a bond's `ally`. | `scripts/sim/Leadership.gd::ROLE_WORDS` (file header) |
| Legacy | A career that starts from a real season between 1990 and 2026. Each year brings that year's real draft class, each new club's foundation and the Fitzroy merger, while the sim makes the picks. | `scripts/state/LegacyRollover.gd::MERGED`; screen key `merger_cut` for the merger's list cut |
| Line (code `role`) | Where a player plays: `RUCK`, `MID`, `DEF` or `FWD`, with `WING` as a selection slot only. Stored on the player as `role`. A side has 1 ruck, 5 mids, 6 backs and 6 forwards on the ground. | `scripts/sim/Rating.gd::line_of`, `scripts/sim/Rating.gd::LINE_OF`, `scripts/sim/Ratings.gd::GROUND_SLOTS` |
| List (senior list) | A club's players. Senior and Category A players together run from 37 to 44 in the game's league; a Legacy season reads its own year's limits. The senior list holds 44 less the Category A spots. Your own list is `my_list`. | `scripts/sim/Contracts.gd::MIN_LIST`, `scripts/sim/Contracts.gd::MAX_LIST`, `scripts/state/RookieList.gd::SENIOR_SPOTS`, `scripts/state/GameState.gd::my_list`; screen key `list` (My list) |
| List costs | What the list's one-sided options cost: re-signing a man under his ask stings him, and a release leaves dead money. Each cost lasts the coming season, and every club pays by the same rules. | `scripts/sim/ListCosts.gd`, `scripts/sim/ListStings.gd` |
| Match-day side | The 18 on the ground and the bench picked for a match, plus one substitute in Legacy seasons that had one. It is rolled up into the team strengths the match engine uses. | `scripts/sim/Squad.gd::ground`, `scripts/sim/Squad.gd::bench`, `scripts/sim/Ratings.gd::select_side`, `scripts/state/GameState.gd::current_side` |
| Milestones | Player games 50 to 300 by fifties, player goals 100, 200 and 300, and coach games 50 to 300. | `scripts/sim/Milestones.gd::PLAYER_GAMES` |
| MRO fines | What a player has paid in match review fines, on the real 2025 scale. | `scripts/sim/TribunalFines.gd` |
| Opinion (code `Trust`) | What a player thinks of his coach and why. A permanent part (-100 to 100, never drifts) plus short live marks that fade. Shown as "Opinion of you: N out of 100", with bands from "Trusts you completely" to "Stopped listening". `Trust` is the class's older name. | `scripts/sim/Opinion.gd::BANDS`, `scripts/sim/Opinion.gd::change`, `scripts/sim/Opinion.gd::player_key`, `scripts/sim/Trust.gd`; stored in `scripts/state/GameState.gd::relations` |
| OVR (Overall) | How good a player is at a position, worked out from his attributes whenever it is read and never saved. A snapshot such as a pick in the draft history keeps an "overall" of its own. | `scripts/sim/Rating.gd::POSITIONS`; `scripts/sim/Rating.gd` header |
| Pep talk | A pre-match word to the group: Stay composed (`steady`), Fire them up (`fire_up`), Calm the group (`calm`), Bring the heat (`heat`). | `scripts/sim/CoachReport.gd::PEP_NAMES`, `scripts/sim/CoachReport.gd::PEP_EFFECTS` |
| Pick ownership | Who holds a draft pick. A pick with no entry belongs to its own club. | `scripts/state/GameState.gd::pick_owner`, `scripts/sim/Draft.gd::comp_picks`; key format in [data-model.md](../architecture/data-model.md) |
| Plan fluency | How much of a plan's upside a side keeps at its fluency. Not Team Chemistry. | `scripts/sim/PreSeason.gd::familiar_mult` |
| Player type | A player's training archetype, such as "Inside midfielder", "Key forward" or "Ruck". Not the coach's archetypes. A prospect's type sets his rookie baseline. | `scripts/sim/PlayerProfile.gd::player_type`, `scripts/sim/Prospects.gd::types` |
| Plays like | "Plays like: <real AFL player>" for a draft prospect, worked out from facts so a fictional player can be pictured. | `scripts/sim/PlaysLike.gd::profile` |
| Position (rated) | The positions OVR is rated at (Key Defender, Gen. Defender, Midfielder, Mid-Forward, Forward-Mid and the rest). Each maps to a line. | `scripts/sim/Rating.gd::POSITIONS`, `scripts/sim/Rating.gd::LINE_OF` |
| POT (Potential) | A player's projected natural peak, set once when he enters the game and never moved. Not a cap: development is pulled toward it, and a breakout can pass it. | `scripts/sim/Potential.gd::ROLE_CAP`, `scripts/sim/Potential.gd::DRAFT_POT`; `scripts/sim/Potential.gd` header |
| Power rankings | The papers' pre-season rankings: a line or two on each club, built from its own facts. Words only. | `scripts/sim/PowerRankings.gd::blurbs` |
| Pre-draft meeting | Before the National Draft, the recruiting panel says what the list does well, where it is short and which prospects caught its eye, with no order of preference. | `scripts/sim/RecruitMeeting.gd::notes` |
| Pre-season | Eight weeks between the off-season and Round 1: player meetings, the season fitness plan, then seven weeks of one action each (Running, Game plan drilling or Team bonding) and a quiet eighth week. | `scripts/sim/PreSeason.gd::ACTIONS`; screen key `preseason` |
| Promise | Every promise you make a player: a run of games (`run`), a game this week (`game`), games in a new position (`dev_games`) or a win promised to the board (`win`). Keeping or breaking it moves Respect and Authority. | `scripts/sim/Promises.gd::KINDS`, `scripts/sim/Promises.gd::KIND_WORDS`; `scripts/state/GameState.gd::coach_word` |
| Quarter-break talks | At every break the coach may sit down with one player, and at half time he may also address the group. Each lands for the next quarter only. | `scripts/sim/BreakTalks.gd` |
| Re-signing | Contract talks with your own player, with a limited number of offers. An offer too far under his ask insults him; a player whose opinion of you is low may refuse. | `scripts/sim/Contracts.gd::MAX_OFFERS`, `scripts/sim/Contracts.gd::REFUSE_BELOW`, `scripts/sim/Contracts.gd::REFUSE_ODDS` |
| Respect and Authority (`coach_standing`) | The senior coach's two scores out of 100. Backing players and keeping your word builds Respect; ruthless drops build Authority; a broken promise costs Respect. The archetype only sets where they start. Every rival senior coach has the same. | `scripts/state/GameState.gd::coach_standing`, `scripts/state/GameState.gd::club_standing`; `scripts/sim/Promises.gd` header |
| Retirement persuasion | Asking a veteran whose game is still healthy to go around again, once a career. His answer follows his record. Rivals ask by the same rules. | `scripts/sim/Retirement.gd::can_ask` |
| Rivalries and marquee games | Established club rivalries and recurring fixture traditions (ANZAC Day, King's Birthday, Dreamtime at the 'G and the rest). Presentation only; neither changes a match. | `scripts/core/Rivalries.gd::are_rivals`, `scripts/core/MarqueeGames.gd::TRADITIONS` |
| Role (match-day job) | A job beyond a player's line, kept to what the match engine rewards: Wing (two of the five midfield spots) and Tagger. Not the `role` key, which is his line. | `scripts/sim/Roles.gd::on_wing`, `scripts/sim/Roles.gd::is_tagger` |
| Rookie list (`rookie_list`, `list_type`) | The second list inside a club's list. Category A rookies (`"A"`, up to 6) are on the rookie wage and come from the Rookie Draft and mid-season rookie draft. Category B rookies (`"B"`, up to 2) sit outside the 44; a real-lists career starts with its real ones, and no draft signs one. The data files spell it `list_type` `rookie` or `cat_b`. | `scripts/state/RookieList.gd::CAT_A_SPOTS`, `scripts/state/RookieList.gd::CAT_B_SPOTS`, `scripts/state/RookieList.gd::is_rookie`, `scripts/state/RookieList.gd::is_cat_b`, `scripts/core/GameDB.gd::LIST_TYPES_CSV`; F-044 |
| Season fitness plan | The club's season plan for conditioning: Peak for September, Steady all year, Fast start, Develop and manage. | `scripts/sim/Conditioning.gd::PLANS`, `scripts/sim/Conditioning.gd::PLAN_LABEL` |
| Season skip | Plays out the rest of the season's matches after a short survey. It never skips the off-season. | `scripts/sim/SkipOrders.gd::KEYS` |
| Second tier | The real league below the seniors for each season: the AFL Reserves, the VFA and VFL with their alignments, the SANFL and WAFL. | `scripts/core/SecondTier.gd::KINDS` |
| Sim the week (`sim_orders`) | Letting the assistant run the week from standing orders the coach set once: Selection (`youth`), The week's questions (`questions`), Press conferences (`press`). "Sim" stays in "Sim the week"; "simming" and "simulation" are banned. | `scripts/sim/SimOrders.gd::KEYS`, `scripts/state/GameState.gd::sim_orders`, `scripts/core/CopyRules.gd::WORDS` |
| Sir Doug Nicholls Round | One fixed mid-season round each season, labelled as the tribute round. Never a mechanic. | `scripts/core/SirDougRound.gd::round_of` |
| Start mode (`start_mode`) | How a career's lists begin: `redraft` (a league redraft) or `real` (the real lists). | `scripts/state/GameState.gd::start_mode` |
| Story cards | The week's story cards, from `data/stories/<category>.json`. A card marked private is never dealt to a player shown under his real name. | `scripts/sim/StoryDeck.gd::CATEGORIES` |
| Synergy | Switches on while a line of the selected 18 carries the right mix of Football DNA, and off while one of those players is on the bench or off hurt. | `scripts/sim/Traits.gd::SYNERGIES`, `scripts/sim/Traits.gd::LINE_NAMES` |
| Tag and tagger | Tagging an opponent in the coach box puts a tagger on him, who takes more of the ball off him. Tagger is also a match-day job and a curated DNA kind. | `scripts/sim/Roles.gd::TAG_TOUCHES`, `scripts/sim/Roles.gd::is_tagger`, `scripts/sim/FootballDNA.gd::CURATED` |
| Team Chemistry (code `TeamFamiliarity`) | Teammates play better the longer they play together, so a new arrival has growing pains. A player carries `team_fam` (50 to 100) only while he is short of 100. Not plan fluency. | `scripts/sim/TeamFamiliarity.gd::value`, `scripts/ui/ChemistryMeter.gd` |
| Team strengths | The handful of numbers a match-day side is rolled up into for the match engine. | `scripts/sim/Squad.gd::strength`; `Team strengths` in `scripts/ui/StatGuide.gd::TOPICS` |
| Temperament | How a player takes what you do, one or two of eight per player. A real player's comes from his football record. Other systems read it to size their own moves; the match never does. | `scripts/sim/Temperament.gd::KEY`, `scripts/sim/Temperament.gd::scale`; `data/relations/temperaments.json` |
| Tipping | Five press-room journalists each tip a winner and a margin for your match, from the match's own facts. | `scripts/sim/Tipping.gd::panel` |
| Trade request | A player asks to be traded at season's end, to go home or to get a game, naming the clubs he would go to. A request nobody meets lapses when the trade period closes. | `scripts/sim/TradeRequests.gd::asks`, `scripts/sim/TradeRequests.gd::KEEP` |
| Trade value | What a player is worth to a particular club: his football now plus what he could become, weighted by where the club is in its cycle. | `scripts/sim/TradeValue.gd::now_rating`, `scripts/sim/TradeValue.gd::future_rating` |
| Undo | Undoing a delisting, a free-agent signing or a re-signing until the week advances. Trades keep their confirm step instead. | `scripts/state/RecruitUndo.gd::undo` |
| Untouchable | Players you mark so rivals stop asking for them in the offers they put to you. | `scripts/state/GameState.gd::untouchable` |
| Weather | A match's condition: Perfect day, Wet, Windy or Hot. The condition affects play; how it looks never does (CLAUDE.md). | `scripts/sim/Weather.gd::CONDITIONS`, `scripts/sim/Weather.gd::LABELS` |
| Workload ("legs") | Load carried between weeks from on-ground effort, applied once a completed week. No random rolls, and no change to injuries or permanent ratings. | `scripts/sim/Workload.gd::value`, `scripts/sim/Workload.gd::MAX_LOAD` |
| `.ardsave` | The career save file. | `scripts/state/CareerSave.gd::VERSION`; see [data-model.md](../architecture/data-model.md) |
| `best23`, `select_22`, `in_best22`, `_best22` | Code names for Best 23. | see Best 23 |
| `cid`, `<CLUB>_<num>` | A coach record's id and a player's id. | see [data-model.md](../architecture/data-model.md) |
| `coach_arch` | Code name for the coach's Archetypes scores. | see Archetypes |
| `coach_standing`, `club_standing` | Code names for Respect and Authority. | see Respect and Authority |
| `CopyRules` | The one banned-word list every UI test and the copy lint read. | `scripts/core/CopyRules.gd::WORDS`, `scripts/core/CopyRules.gd::MARKS`, `scripts/core/CopyRules.gd::check` |
| `cost` | Code name for Consequence. | see Consequence |
| `defensive`, `attacking`, `contest`, `controlled`, `balanced` | Code keys of the five game plans. | see Game plan |
| `DS`, `TA`, `CC`, `PC`, `HARD`, `ANA`, `FATH`, `GAMB` | Code keys of the eight archetypes. | see Archetypes |
| `GameState` | The autoload that holds the whole career in memory and saves it. | see [data-model.md](../architecture/data-model.md) |
| `relations` | The one map of opinion and culture: `p:<id>` for a player's opinion of you, `k:<club>:<strand>` for a culture strand. | `scripts/state/GameState.gd::relations`, `scripts/sim/Opinion.gd::player_key` |
| `role` | Code name for a player's Line; also used for three other things (see Notes). | see Line |
| `Router` keys | The screen keys `go()` opens (`hub`, `list`, `selection`, `coaching`, `press`, `merger_cut` and the rest), each mapped to a scene. | `scripts/core/Router.gd::SCENES`; see [api-reference.md](../architecture/api-reference.md) |
| `TeamFamiliarity`, `team_fam` | Code names for Team Chemistry. | see Team Chemistry |
| `Traits`, `trait`, `TraitLink` | Code names for Football DNA and its sheet. | see Football DNA |
| `Trust` | The older class name for Opinion. | see Opinion |

## Notes for implementers

### Code name vs football word

The screen word wins in copy. The code name is what you grep for.

| Football word on screen | Code name | Note |
|---|---|---|
| Football DNA | `Traits`, `trait`, `TraitLink` | No screen says "trait"; the code comments still do |
| Opinion of you | `Trust`, `Opinion`, `relations["p:<id>"]` | `Trust` extends `Opinion` so older callers keep working |
| Team Chemistry | `TeamFamiliarity`, `team_fam` | |
| Consequence | `cost` (`GateOdds.COST`, `PLAN_PARTS["cost"]`, `ListCosts`, `FA_COST`) | The gate line changed wording; the keys did not |
| High Press, Attack Corridor, Win Contest, Controlled Tempo, Balanced | `defensive`, `attacking`, `contest`, `controlled`, `balanced` | `Archetypes.PLAN` maps `DS`, `TA`, `CC`, `PC` to these keys |
| Best 23 | `best23`, `select_22`, `in_best22`, `_best22` | The 22 names predate the fifth interchange; the club page heading still says Best 22 (F-053) |
| Line (ruck, midfield, defence, forward line) | `role` (`RUCK`, `MID`, `DEF`, `FWD`) | `real_pos` holds the short form `RUC`, `MID`, `DEF`, `FWD` (`Ratings.ROLE_SHORT_TO_POS`) |
| Category A / Category B rookie | `rookie_list` `"A"`/`"B"`; `list_type` `rookie`/`cat_b`; switch `cat_b_rookie` | Three spellings of one idea |
| Respect and Authority | `coach_standing`, `club_standing` | |
| Togetherness | `together` | Culture strand key |
| Selection (sim order) | `youth` | `SimOrders.SHORT` |

### Overloaded terms

1. **role** means four things: a player's line (`p["role"]`), a match-day job (`Roles.gd`: wing, tagger), a contract role for free agency (`Contracts.ROLE_WEIGHT`: `ground`, `bench`, `depth`) and a staff job's words (`Council.ROLE_WORD`, also `Leadership.ROLE_WORDS` and `Captaincy.ROLE_WORDS`). Check which one a `role` variable holds before using it.
2. **archetype** means the coach's two archetypes (`Archetypes.gd`), a player's training type (`PlayerProfile.player_type`) and a prospect's type baseline (`Prospects.gd`).
3. **trait** in code is Football DNA on screen, plus Hothead and the on-top kinds. Write "Football DNA" in any copy.
4. **Trust** and **Opinion** are one class under two names.
5. **Game plan keys** differ from their names (table above). Only `balanced` matches.
6. **gambler** is a coach style (`Coaches.STYLES`, never shown about a real coach) and **The Gambler** is a Philosophical archetype (`GAMB`). They are separate rules.
7. **cost** is the code word for what the screen calls Consequence.
8. **Team Chemistry** (`TeamFamiliarity`) and **plan fluency** (`PreSeason.familiar_mult`) both grow with time together and are separate systems.
9. **tagger** is a match-day job (`Roles.is_tagger`), a curated DNA kind (`FootballDNA.CURATED`) and the player you send to a tag in the coach box.
10. **Rookie list** is spelled three ways (table above). A National Draft pick is a draftee, not a rookie.
11. **Ambition** is a player's season goals (`Ambitions.gd`) and one of the three culture strands (`Culture.STRANDS`).
12. **Leadership** is a 1-99 rating (`Leadership.gd`), a curated DNA kind (`leadership` in `FootballDNA.CURATED`) and the sense of a bond's `ally`.
13. **Sim**: "Sim the week" keeps it; "simulation" and "simming" are banned (`CopyRules.WORDS`).
14. **Best 22 and Best 23** name the same side; see F-053.

### Rendering conventions

- Stored codes stay in English keys; every label comes from a map (`PLAN_NAMES`, `PEP_NAMES`, `Archetypes.NAME`, `Traits.DEFS[k]["label"]`, `Weather.LABELS`, `Conditioning.PLAN_LABEL`, `ClubBudget.AREA_LABEL`). Show the label, never the key.
- A 0-100 meter reads "N out of 100"; OVR, POT and opinion stay numbers (style guide 5.1).
- Copy passes `CopyRules.check`. A new football word that should explain itself on a long press belongs in a catalog `FootballWords.entries` already reads, not in a new list.

## Accuracy audit

- 2026-12-03, at `ddf65a2e4`. Each entry was checked against the symbol it cites: every cited symbol was found with a definition grep, catalog values were read from the constants (`PLAN_NAMES`, `PEP_NAMES`, `Archetypes.NAME`, `Coaches.JOBS`, `Coaches.STYLES`, `EraRules.SWITCHES`, `Factions.STATES`, `Bonds.KINDS`, `Promises.KINDS`, `Ambitions.STATES`, `Weather.LABELS`, `Conditioning.PLAN_LABEL`, `ClubBudget.LEVELS`, `RookieList.CAT_A_SPOTS`, `Ratings.INTERCHANGE`), and definitions were taken from each file's header comment. The trait wording was checked by grepping every quoted string under `scripts/` and `data/` for "trait": none reaches a screen. Best 23 was checked through `ClubPage._best22`, `GameState.current_side`, `GameState._as_selection` and `Ratings.select_22` (18 on the ground plus `INTERCHANGE` 5 on the bench). Raised F-053.
