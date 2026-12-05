---
command: intake:document-features
verified: 63385645d
sources:
  - scripts/ui/*.gd
  - scripts/ui/stats/*.gd
  - scripts/ui/match/*.gd
  - scripts/state/*.gd
  - scripts/sim/*.gd
  - scripts/core/*.gd
related:
  - domain/user-model.md
  - architecture/api-reference.md
  - architecture/data-model.md
  - architecture/file-tree.md
  - domain/glossary.md
  - security/authorization.md
  - flows/user-flow.md
  - operations/analytics-events.md
  - system-description.md
---
# Features

AFL Auto-Battler is a single-player, offline AFL coaching game in Godot 4: you coach one club through drafts, seasons, match days and off-seasons. This doc lists what the code does today, area by area, and nothing planned.

**Sources of truth:** the 20 screens behind `scripts/core/Router.gd::go` (table in [file-tree.md](../architecture/file-tree.md)), `scripts/state/GameState.gd` (every write to a career goes through it or a helper it hands itself to), the rules in `scripts/sim/`, and the boundary operations in [api-reference.md](../architecture/api-reference.md#operations). Trust the code over this doc.

How to read an entry: one line on what it does, then what the player sees, then the files. Systems with their own owner doc get a short entry and a link: [RELATIONSHIPS.md](../systems/RELATIONSHIPS.md), [STATS_AND_AWARDS.md](../systems/STATS_AND_AWARDS.md), [HISTORICAL_STARTS.md](../systems/HISTORICAL_STARTS.md), [FOOTBALL_DNA.md](../systems/FOOTBALL_DNA.md) and [RATING_REBUILD.md](../RATING_REBUILD.md). The coach's own states (in a job, sacked, career over) are in [user-model.md](user-model.md). Rule numbers in brackets are the Director Bible rulings the code's own comments cite.

## Summary

| Feature | Area | Key files |
|---|---|---|
| Main menu and Continue | Start a career | `scripts/ui/Main.gd` |
| New career: year, dataset, redraft or real lists | Start a career | `scripts/ui/Main.gd`, `scripts/core/Datasets.gd` |
| Challenge starts | Start a career | `scripts/state/Challenge.gd` |
| Difficulty dials and career switches | Start a career | `scripts/sim/DifficultyDials.gd` |
| New-club starts and the years without you | Start a career | `scripts/ui/Main.gd`, `scripts/state/PremadeHistory.gd` |
| The appointment interview | Start a career | `scripts/ui/InterviewScene.gd`, `scripts/sim/Archetypes.gd` |
| Patch notes and How to play | Start a career | `scripts/core/PatchNotes.gd` |
| League redraft and the opening draft | Recruiting and the list | `scripts/ui/DraftScene.gd`, `scripts/sim/Draft.gd` |
| National Draft night | Recruiting and the list | `scripts/ui/DraftScene.gd`, `scripts/ui/DraftSpotsSheet.gd` |
| Combine and the pre-draft meeting | Recruiting and the list | `scripts/ui/CombineScreen.gd`, `scripts/sim/Combine.gd` |
| Draft-night trades | Recruiting and the list | `scripts/ui/DraftTradeSheet.gd` |
| Rookie Draft and the rookie list | Recruiting and the list | `scripts/ui/RookieDraftSheet.gd`, `scripts/state/RookieList.gd` |
| Mid-season draft and the carnival | Recruiting and the list | `scripts/state/MidseasonDraft.gd` |
| Scouting list | Recruiting and the list | `scripts/ui/ScoutingScene.gd`, `scripts/state/ScoutingList.gd` |
| My list | Recruiting and the list | `scripts/ui/ListScene.gd`, `scripts/sim/ListProfile.gd` |
| Player profile | Recruiting and the list | `scripts/ui/PlayerSheet.gd` |
| Captaincy and culture | Recruiting and the list | `scripts/ui/CaptaincySheet.gd`, `scripts/sim/Captaincy.gd` |
| Merger and list cut | Recruiting and the list | `scripts/ui/MergerCutScene.gd` |
| Search and shortlist | Recruiting and the list | `scripts/ui/HubSearch.gd` |
| The hub | The week at the hub | `scripts/ui/HubScene.gd` |
| The week's jobs | The week at the hub | `scripts/state/WeekChecklist.gd` |
| Story cards and the big call | The week at the hub | `scripts/sim/StoryEngine.gd`, `scripts/state/BigCalls.gd` |
| Monthly training report | The week at the hub | `scripts/state/TrainingReport.gd` |
| League news, power rankings and tips | The week at the hub | `scripts/ui/NewsFront.gd`, `scripts/sim/PowerRankings.gd`, `scripts/sim/Tipping.gd` |
| "When I sim the week" orders | The week at the hub | `scripts/sim/SimOrders.gd`, `scripts/ui/SimOrdersSheet.gd` |
| Season skip | The week at the hub | `scripts/sim/SkipOrders.gd`, `scripts/ui/HubScene.gd` |
| This week's opponent | The week at the hub | `scripts/ui/WeekPreview.gd`, `scripts/sim/Matchup.gd` |
| First-visit intros and football words | The week at the hub | `scripts/ui/FirstVisitIntro.gd`, `scripts/ui/FootballWords.gd` |
| Training | Training and fitness | `scripts/ui/TrainingScene.gd`, `scripts/sim/Growth.gd` |
| Season fitness plan | Training and fitness | `scripts/sim/Conditioning.gd`, `scripts/ui/SeasonPlanSheet.gd` |
| Pre-season | Training and fitness | `scripts/ui/PreSeasonScene.gd`, `scripts/sim/PreSeason.gd` |
| Growth, potential and ageing | Training and fitness | `scripts/sim/Growth.gd`, `scripts/sim/Potential.gd` |
| Reserves form | Training and fitness | `scripts/sim/ReservesForm.gd` |
| Team selection | Match day | `scripts/ui/SelectionScene.gd`, `scripts/ui/TeamBuilder.gd` |
| Game plans and Coaching | Match day | `scripts/ui/CoachingScene.gd`, `scripts/sim/PlanFit.gd` |
| Match preview | Match day | `scripts/ui/MatchPreviewScene.gd` |
| Play match and the pre-match scene | Match day | `scripts/ui/MatchKickoff.gd`, `scripts/core/Banners.gd` |
| Live match view | Match day | `scripts/ui/MatchScene.gd`, `scripts/ui/PitchView.gd` |
| Match-day calls with odds | Match day | `scripts/sim/GateOdds.gd`, `scripts/ui/MatchScene.gd` |
| Quarter-break talks | Match day | `scripts/sim/BreakTalks.gd` |
| Half-time report and the rival coach | Match day | `scripts/sim/CoachReport.gd`, `scripts/sim/RivalRead.gd` |
| Injuries, concussion panel and the tribunal | Match day | `scripts/sim/Injuries.gd`, `scripts/sim/MedicalPanel.gd`, `scripts/sim/TribunalFines.gd` |
| Weather | Match day | `scripts/sim/Weather.gd` |
| Full time | Match day | `scripts/ui/match/BoxScore.gd`, `scripts/core/Headlines.gd` |
| Press conference | Match day | `scripts/ui/PressScene.gd`, `scripts/sim/MediaConference.gd` |
| Milestones and farewells | Match day | `scripts/sim/Milestones.gd`, `scripts/ui/match/FarewellVignette.gd` |
| Fixture and special rounds | The season and finals | `scripts/sim/Season.gd`, `scripts/sim/GatherRound.gd` |
| Ladder | The season and finals | `scripts/sim/Season.gd`, `scripts/ui/stats/StatsLadder.gd` |
| Finals series | The season and finals | `scripts/sim/Season.gd`, `scripts/ui/FinalsBracket.gd` |
| Premiership ceremony | The season and finals | `scripts/ui/match/PremiershipCeremony.gd` |
| Season stats | The season and finals | `scripts/ui/StatsHubScene.gd` |
| Awards | The season and finals | `scripts/sim/Awards.gd`, `scripts/ui/SeasonAwards.gd` |
| Season review | The season and finals | `scripts/ui/SeasonReviewScene.gd` |
| Almanac, honour board, achievements and club pages | The season and finals | `scripts/ui/AlmanacScene.gd`, `scripts/ui/ClubPage.gd` |
| Off-season screen | Off-season | `scripts/ui/OffseasonScene.gd` |
| Re-signing | Off-season | `scripts/state/GameState.gd` |
| Releases and delistings | Off-season | `scripts/state/GameState.gd` |
| Free agency | Off-season | `scripts/state/GameState.gd` |
| Trades and trade requests | Off-season | `scripts/state/GameState.gd`, `scripts/sim/TradeRequests.gd` |
| Undo | Off-season | `scripts/state/RecruitUndo.gd` |
| Retirements and career ends | Off-season | `scripts/sim/Retirement.gd`, `scripts/state/CareerEnd.gd` |
| Staff and the coaching world | Off-season | `scripts/ui/StaffScene.gd`, `scripts/sim/CoachMarket.gd` |
| The rollover | Off-season | `scripts/state/GameState.gd` |
| Opinion, temperament and bonds | People and club life | `scripts/sim/Opinion.gd`, `scripts/ui/RelationsView.gd` |
| Promises and backing a kid | People and club life | `scripts/sim/Promises.gd`, `scripts/sim/Backing.gd` |
| The Council and factions | People and club life | `scripts/sim/Council.gd`, `scripts/sim/Factions.gd` |
| Club culture | People and club life | `scripts/sim/Culture.gd` |
| The board | People and club life | `scripts/sim/ClubLife.gd` |
| Club memory and career stories | People and club life | `scripts/sim/Remembered.gd`, `scripts/sim/CareerTale.gd` |
| Club budget | People and club life | `scripts/sim/ClubBudget.gd` |
| Archetypes and standing | The coach's career | `scripts/sim/Archetypes.gd`, `scripts/sim/Promises.gd` |
| Coach arcs and club moves | The coach's career | `scripts/sim/CoachArcs.gd`, `scripts/state/ClubMoves.gd` |
| Sacking, reprieves and retiring | The coach's career | `scripts/state/ClubMoves.gd` |
| The coach's record | The coach's career | `scripts/sim/CoachLedger.gd`, `scripts/ui/stats/StatsCoach.gd` |
| Create a player | Club Forge | `scripts/ui/ClubForgeScene.gd`, `scripts/ui/PlayerPreview.gd` |
| Create a club | Club Forge | `scripts/sim/ClubForge.gd` |
| Following your prospect | Club Forge | `scripts/state/OwnProspect.gd` |
| Legacy seasons 1990 to 2026 | Modes and history | `scripts/core/Datasets.gd`, `scripts/core/EraRules.gd`, `scripts/sim/EraFootball.gd` |
| New clubs: Tasmania and Canberra | Modes and history | `scripts/sim/Expansion.gd`, `scripts/state/ExpansionBuild.gd` |
| Mergers and Legacy rollovers | Modes and history | `scripts/state/LegacyRollover.gd` |
| Real year events | Modes and history | `scripts/sim/YearEvents.gd` |
| Essendon's 2016 top-up players | Modes and history | `scripts/ui/TopUpSheet.gd` |
| Settings | Settings, saves and device | `scripts/ui/OptionsSheet.gd` |
| Saves and backups | Settings, saves and device | `scripts/state/GameState.gd`, `scripts/state/CareerSave.gd` |
| Report a problem | Settings, saves and device | `scripts/core/ProblemReport.gd` |
| Back button | Settings, saves and device | `scripts/core/Router.gd` |
| Keeping the save in a browser | Settings, saves and device | `scripts/core/WebStorage.gd` |
| Ground packs | Settings, saves and device | `scripts/ui/match/GroundPacks.gd` |
| Menu music and sound | Settings, saves and device | `scripts/core/MusicManager.gd`, `scripts/core/AudioLevels.gd` |

## Start a career

### Main menu and Continue
The title screen: Continue, New career, Club Forge, How to play and Settings.
Continue shows only when a save exists. A save the game can't read (from a newer or older build, or damaged) is named and only New career is offered, with a warning that it overwrites the file. Restore last good save shows when a `.bak` exists.
Implemented in `scripts/ui/Main.gd::_show_home`, `scripts/ui/Main.gd::_on_continue` (OP-015), `scripts/ui/Main.gd::_confirm_restore` (OP-016).

### New career: year, dataset, redraft or real lists
The coach picks a start year and how the lists are made: a League redraft from an empty league, or the real lists of that season.
The year step lists the Legacy seasons (1990, 2000, 2010, 2020, 2026) and the new-club starts. The setup sets player names (real or generated) and the difficulty dials. Nothing changes until the career starts; starting over a saved career asks first.
Implemented in `scripts/ui/Main.gd::_show_year_step`, `scripts/ui/Main.gd::_show_setup`, `scripts/ui/Main.gd::_start_new_career`, `scripts/ui/Main.gd::_confirm_new_career`, `scripts/state/GameState.gd::begin_draft`, `scripts/state/GameState.gd::begin_real_lists`, `scripts/core/Datasets.gd`.

### Challenge starts
One optional constraint for your club only (ruling 115): Youth only (no trades for or signings of players over 24), Rebuild (the bottom club of the real 2026 ladder with its three best gone) or Your goal (a goal you set; the club annual marks the season you meet it).
The challenge row shows only on today's start. Picking Rebuild forces real lists. Youth and Rebuild refuse the moves they rule out with a reason. The Youth rule has one gap at a new club (F-052).
Implemented in `scripts/state/Challenge.gd::block_reason`, `scripts/state/Challenge.gd::strip_best`, `scripts/ui/Main.gd::_on_pick_challenge`, `scripts/ui/Main.gd::_challenge_state`.

### Difficulty dials and career switches
Two named dials at New career: board patience and rival recruiting, three steps each, sized in `data/difficulty_dials.json`. Two switches: Controversies (real penalties land) and the Supplements saga (Essendon 2013 and 2016).
Difficulty never changes how players develop and gives rivals no hidden information. Board patience sets how many poor seasons lead to a warning and a sacking; rival recruiting sets the trade margin.
Implemented in `scripts/sim/DifficultyDials.gd::step`, `scripts/state/GameState.gd::difficulty_rules`, `scripts/ui/Main.gd::_dial_choice`, `scripts/sim/YearEvents.gd::switched_on`.

### New-club starts and the years without you
Taking Tasmania or Canberra (or waiting for a joining club at the 2026 draft) plays the years before the club enters without you, under a cover, then opens Choose your club.
A shipped history can stand in for the years, so a later start opens quickly. The challenge is held back until your first season.
Implemented in `scripts/ui/Main.gd::_play_until_club`, `scripts/ui/Main.gd::_play_years_without_you`, `scripts/state/GameState.gd::begin_sim_ahead`, `scripts/state/GameState.gd::sim_ahead_step`, `scripts/state/GameState.gd::begin_from_history`, `scripts/state/PremadeHistory.gd::pick`, `scripts/ui/WaitWords.gd`.

### The appointment interview
Once the club is taken and before the first pick, the coach gives his name and answers seven questions from the press. At the end his two archetypes are named with everything they do.
It can't be skipped: the draft and the hub send you to it while `interview_due` is set.
Implemented in `scripts/ui/InterviewScene.gd::_reveal`, `scripts/sim/Archetypes.gd::score_interview`, `scripts/state/GameState.gd::finish_interview`.

### Patch notes and How to play
What changed in this version, in football words, shown once the first time a new version opens; the version line at the foot of the menu opens it again. How to play opens the stat guide.
Implemented in `scripts/core/PatchNotes.gd::due`, `scripts/ui/Main.gd::_patch_notes_once`, `scripts/ui/Main.gd::_show_help`, `scripts/ui/StatGuide.gd`.

## Recruiting and the list

### League redraft and the opening draft
A redraft start: every club starts empty, the order is shuffled and picks snake until every list is equal. You pick on your turns; rivals pick between them from the same pool under the same cap.
Implemented in `scripts/sim/Draft.gd::_init_league_draft`, `scripts/sim/Draft.gd::is_user_turn`, `scripts/sim/Draft.gd::pick_block_reason`, `scripts/ui/DraftScene.gd::_on_pick`, `scripts/ui/DraftScene.gd::_on_club_chosen`.

### National Draft night
The yearly intake draft. The board shows the class with your scouts' read as ranges, the fit marks for your coach's style, and "Plays like" a real player. You pick, pass, or let the game pick.
Before it opens, a sheet warns when some of your picks have no senior list spot. A pick you can't make is refused with the reason (list full, cap). Recruiter words come only from what anyone at the draft can see.
Implemented in `scripts/state/GameState.gd::begin_intake_draft`, `scripts/state/GameState.gd::finish_intake_draft`, `scripts/state/GameState.gd::draft_list_spots`, `scripts/ui/DraftSpotsSheet.gd`, `scripts/sim/DraftFit.gd::marks`, `scripts/sim/PlaysLike.gd::line`, `scripts/sim/DraftScouting.gd`, `scripts/ui/DraftNight.gd`.

### Combine and the pre-draft meeting
The Combine's tests (20 m sprint, 2 km time trial, running vertical jump, kicking) as results with units, the same for every club. The recruiting panel's meeting says what the list does well, where it is short, and names a few prospects, with no order of preference.
Implemented in `scripts/sim/Combine.gd::result`, `scripts/ui/CombineScreen.gd`, `scripts/sim/RecruitMeeting.gd::notes`.

### Draft-night trades
Picks only, this draft's and the next two, never players. The night waits while the sheet is open. Rival offers for your pick sit at the top with Accept and No thanks; their answer to your offer is in words, never a value.
Implemented in `scripts/ui/DraftTradeSheet.gd`, `scripts/state/GameState.gd::make_night_offers`, `scripts/state/GameState.gd::evaluate_trade` (`trade_night_picks_only`).

### Rookie Draft and the rookie list
Every club has a senior list and a rookie list inside its one list. At the Rookie Draft your turn shows the best eight left: Pick or Pass. Starting the next week without picking passes.
Implemented in `scripts/state/RookieList.gd::_take`, `scripts/state/RookieList.gd::senior_spot_free`, `scripts/state/RookieList.gd::upgrade`, `scripts/ui/RookieDraftSheet.gd`.

### Mid-season draft and the carnival
In a draft year, the hub names three prospects who starred at the Under-18 carnival (words only), and a mid-season draft follows the AFL's rules with no trade period (ruling 4.44).
Implemented in `scripts/state/MidseasonDraft.gd::after_round`, `scripts/state/MidseasonDraft.gd::choose`, `scripts/state/MidseasonDraft.gd::_take`.

### Scouting list
A shortlist of the coming class kept all season, reached from My list. Each week a listed player is watched and your read of him narrows. It changes what a club knows, never the match. Every club keeps one.
Implemented in `scripts/state/ScoutingList.gd::add`, `scripts/state/ScoutingList.gd::week`, `scripts/ui/ScoutingScene.gd`.

### My list
How the side stacks up (six strengths in words against this week's league), the best 23 on an oval, and every player in one line. A tap opens his profile.
Implemented in `scripts/ui/ListScene.gd::_build`, `scripts/sim/ListProfile.gd::profile`, `scripts/ui/FormationView.gd`.

### Player profile
One sheet for any player, opened by tapping his name anywhere: who he is, his state, how good and how much room, his season, his attributes, his relationships, Football DNA and career. Read-only apart from an action the host offers. Ratings: [RATING_REBUILD.md](../RATING_REBUILD.md); DNA: [FOOTBALL_DNA.md](../systems/FOOTBALL_DNA.md).
Implemented in `scripts/ui/PlayerSheet.gd`, `scripts/ui/NameLink.gd`, `scripts/sim/PlayerProfile.gd`, `scripts/sim/CareerRecord.gd`.

### Captaincy and culture
Name a captain and up to two vice-captains; the sheet shows what the pick would cost. The club's culture (standards, togetherness, ambition) sits under it in words.
Implemented in `scripts/ui/CaptaincySheet.gd`, `scripts/sim/Captaincy.gd::preview`, `scripts/ui/CultureSection.gd`.

### Merger and list cut
When a Legacy season has fewer list spots than your list (first the Fitzroy merger), you pick who goes. The hub sends you here until the list fits; reaching Round 1 without it has the club cut by its own rule.
Implemented in `scripts/ui/MergerCutScene.gd::_confirm`, `scripts/state/GameState.gd::merger_cut_left`, `scripts/state/GameState.gd::merger_delist`, `scripts/state/GameState.gd::_merger_cut_by_club`.

### Search and shortlist
Search any player or club from the hub. An empty field shows your shortlist; a held finger adds or removes a name. Look-up only.
Implemented in `scripts/ui/HubSearch.gd`.

## The week at the hub

### The hub
The season's home: your next match as a poster, the ladder, the week's cards and news, and Play match or Sim the week.
Play opens the match preview. Sim the week may stop to ask first. A pending delist, interview or press conference sends you to it first. When sacked, the hub shows only the sacked card ([user-model.md](user-model.md)).
Implemented in `scripts/ui/HubScene.gd::_build`, `scripts/ui/HubScene.gd::_on_play_match`, `scripts/ui/HubScene.gd::_on_sim_round`, `scripts/ui/MatchPoster.gd`, `scripts/state/GameState.gd::advance`.

### The week's jobs
Routine jobs for the week, each one tap from its screen. Guidance, never a block: Play and Sim work with jobs left, and Play says how many.
Implemented in `scripts/state/WeekChecklist.gd::items`, `scripts/ui/HubScene.gd::_week_jobs_card`.

### Story cards and the big call
The week's story cards from `data/stories`, each choice with its gain and its cost; the most pressing "big call" when no coach-arc beat is due. A card marked private is never dealt to a player shown under his real name.
Implemented in `scripts/sim/StoryEngine.gd`, `scripts/sim/StoryDeck.gd`, `scripts/state/ClubStories.gd::_apply`, `scripts/state/BigCalls.gd::pick`, `scripts/ui/EventCardView.gd`.

### Monthly training report
After every fourth round: who improved most and by how much, who went backwards, how the reserves did and who can learn a new position. Opens once over the hub, then one tap from Training.
Implemented in `scripts/state/TrainingReport.gd::build`, `scripts/ui/TrainingReportSheet.gd`, `scripts/ui/HubScene.gd::_show_training_report`.

### League news, power rankings and tips
The round's news as a website front page (lead story, secondary stories, briefs), the papers' pre-season power rankings for every club, and five journalists' tips for your match from the teams' form.
Implemented in `scripts/ui/NewsFront.gd`, `scripts/core/LeagueStories.gd`, `scripts/state/LeagueNews.gd`, `scripts/sim/PowerRankings.gd::blurbs`, `scripts/sim/Tipping.gd::panel`.

### "When I sim the week" orders
Standing orders the assistant follows each simmed week (selection, how cards are answered, or ask), each with what it does and costs. A tap sets it.
Implemented in `scripts/sim/SimOrders.gd::questions`, `scripts/ui/SimOrdersSheet.gd`.

### Season skip
A long press on the skip button plays the rest of the season's matches after a short survey (game plan, youth). It skips matches only, never the off-season.
Implemented in `scripts/sim/SkipOrders.gd::questions`, `scripts/ui/HubScene.gd::_on_skip_season`, `scripts/ui/HoldPress.gd`, `scripts/state/GameState.gd::skip_season`.

### This week's opponent
The opponent in two or three football facts, and the Assistant's report on their coach, from what the match engine will use. No number shown.
Implemented in `scripts/sim/Matchup.gd::facts`, `scripts/ui/WeekPreview.gd`, `scripts/sim/RivalRead.gd`.

### First-visit intros and football words
A short intro the first time a main screen opens (while tips are on), and a long press on a football word opens its exact rule.
Implemented in `scripts/ui/FirstVisitIntro.gd`, `scripts/state/GameState.gd::intro_due`, `scripts/ui/FootballWords.gd`, `scripts/ui/WordPress.gd`.

## Training and fitness

### Training
Every listed player's XP, his training plan (which spends the XP after each game), his stat focus and any position he is learning.
Growth is XP earned: two-thirds from matches, one-third from training. Bulk plans apply to a group by long press.
Implemented in `scripts/ui/TrainingScene.gd::_build`, `scripts/sim/Growth.gd::match_xp`, `scripts/sim/Growth.gd::train_xp`, `scripts/state/GameState.gd::_grant_match_xp`.

### Season fitness plan
The club's season plan (Peak for September, Fast start, Steady, Develop and manage) shapes fresh or heavy legs over the year. The sheet shows the plan against what your high-performance staff deliver, and lets you change it at revision points only.
Implemented in `scripts/sim/Conditioning.gd::revise`, `scripts/ui/SeasonPlanSheet.gd`, `scripts/ui/SeasonLine.gd`.

### Pre-season
Eight weeks between the off-season and Round 1 (rule 69a): player meetings (stat focus, a position to learn), the fitness plan, then one action a week (Running, Game plan drilling or Team bonding), a time trial and a practice match.
Implemented in `scripts/ui/PreSeasonScene.gd::_build`, `scripts/sim/PreSeason.gd::new_state`, `scripts/state/GameState.gd::_practice_finish`.

### Growth, potential and ageing
Potential is set once when a player enters the game and never moves. Development pulls toward it; ageing and retirement run at the rollover, by the same rules for every club. Details: [RATING_REBUILD.md](../RATING_REBUILD.md).
Implemented in `scripts/sim/Growth.gd::season_change`, `scripts/sim/Potential.gd::assign`, `scripts/sim/Prospects.gd::age_league`.

### Reserves form
Each week your club plays, every fit player left out has a reserves game. Team selection marks the three in-form reserves and the three out-of-form players in the side.
Implemented in `scripts/sim/ReservesForm.gd::marks`, `scripts/sim/ReservesForm.gd::record`.

## Match day

### Team selection
Your match-day 23 on the oval. The best side is picked until you move someone; then it is yours until you choose an Auto-pick strategy again. An injured or suspended player can't go in, and the screen says why.
Implemented in `scripts/ui/SelectionScene.gd::_apply_strategy`, `scripts/ui/TeamBuilder.gd`, `scripts/ui/match/BenchDrawer.gd`, `scripts/sim/Ratings.gd`.

### Game plans and Coaching
The standing game plan, each plan beside the list strength it runs on, how we win and how we get beaten, form, list and cap, the board and the staff. Facts, never advice.
Implemented in `scripts/ui/CoachingScene.gd::_how_we_play`, `scripts/ui/PlanTiles.gd`, `scripts/sim/PlanFit.gd`, `scripts/state/GameState.gd::set_club_plan`.

### Match preview
This week's facts on their own page between Play match and the setup. Continue starts the match; Back returns to the hub with nothing started.
Implemented in `scripts/ui/MatchPreviewScene.gd::_on_continue`, `scripts/ui/WeekPreview.gd`.

### Play match and the pre-match scene
The one way into your live match: the pre-match scene runs while the match is set up, then the setup (plan, matchups) and Start. The run-through banner's rhyme is presentation only.
Implemented in `scripts/ui/MatchKickoff.gd::start`, `scripts/ui/match/PreMatchVignette.gd`, `scripts/core/Banners.gd`.

### Live match view
Scoreboard, the oval (2D, or 3D on capable devices), commentary and playback controls. Your match is simulated a quarter at a time around the coach box; any other result replays its recorded log. The view never decides what happens. 3D: [OVAL3D_ANIMATION.md](../systems/OVAL3D_ANIMATION.md).
Implemented in `scripts/ui/MatchScene.gd::_build`, `scripts/ui/PitchView.gd`, `scripts/ui/match/Oval3D.gd`, `scripts/ui/ChemistryMeter.gd`, `scripts/sim/MatchSim.gd`.

### Match-day calls with odds
At the coach's moments (a tag, a late centre ball-up, a set shot) each option shows its upside, downside and size as percentages, never which is better. Every figure comes from the constant the sim uses.
Implemented in `scripts/sim/GateOdds.gd`, `scripts/ui/MatchScene.gd::_show_moment`, `scripts/ui/match/DecisionVignette.gd`.

### Quarter-break talks
At every break the coach may sit down with one player, and at half time address the group. Each is a two-dice roll plus the coach's edge, for the next quarter only; a double one always backfires. Rival coaches do the same.
Implemented in `scripts/sim/BreakTalks.gd::edge`, `scripts/sim/MatchSim.gd::_auto_talks`, `scripts/ui/match/TalkDice.gd`.

### Half-time report and the rival coach
The assistant's half-time report (who is up and down, the plan the opposition has used) and the rival coach's read, in words, never numbers.
Implemented in `scripts/sim/CoachReport.gd::half_time_report`, `scripts/sim/RivalRead.gd`.

### Injuries, concussion panel and the tribunal
Injuries are rolled in the match and the player goes off. Five concussions in five years send a player to a medical check that can retire him. Reports go to the MRO; suspensions and the real 2025 fine scale apply to every club.
Implemented in `scripts/sim/Injuries.gd::apply_match`, `scripts/sim/MatchSim.gd::_check_injuries`, `scripts/sim/MedicalPanel.gd::result_line`, `scripts/state/GameState.gd::_medical_retire`, `scripts/state/GameState.gd::_process_discipline`, `scripts/sim/TribunalFines.gd::next_amount`, `scripts/ui/HubScene.gd::_tribunal_card`.

### Weather
One condition per match (perfect, wet, windy or hot) from the ground and the month, the same every time it's asked, so the week's forecast is what's played. The condition changes play; how it looks does not.
Implemented in `scripts/sim/Weather.gd::condition`.

### Full time
The box score and stats, a headline only when the facts support it, and a comeback line only when the scores show one.
Implemented in `scripts/ui/match/BoxScore.gd`, `scripts/ui/match/MatchStatsView.gd`, `scripts/core/Headlines.gd`, `scripts/core/ComebackTelling.gd`, `scripts/sim/MatchStory.gd`.

### Press conference
After your match, a full-screen press room. Five journalists ask from the match's facts; each answer shows its odds, and the result lands on the board or the playing group.
Implemented in `scripts/ui/PressScene.gd::_answer`, `scripts/sim/MediaConference.gd::pick`.

### Milestones and farewells
Games and goals milestones for your players and games coached for you, said once; a farewell scene for a retiring player.
Implemented in `scripts/sim/Milestones.gd::record_round`, `scripts/ui/HubScene.gd::_milestone_card`, `scripts/ui/match/FarewellVignette.gd`.

## The season and finals

### Fixture and special rounds
24 rounds with the same games for every club (18 to 21 clubs). A real Legacy season plays its real fixture. One round a season is Gather Round; Sir Doug Nicholls Round and the marquee games are labels, never bonuses.
Implemented in `scripts/sim/Season.gd::build_fixture`, `scripts/sim/RealFixture.gd`, `scripts/sim/SeasonRules.gd`, `scripts/sim/GatherRound.gd`, `scripts/core/SirDougRound.gd`, `scripts/core/MarqueeGames.gd`.

### Ladder
The full ladder in its true order with the real tiebreaks, sortable and filterable on Season stats; a snapshot on the hub.
Implemented in `scripts/sim/Season.gd::ladder_sorted`, `scripts/ui/stats/StatsLadder.gd`, `scripts/ui/HubScene.gd::_ladder_section`.

### Finals series
After the last home-and-away round, the season's own finals system (wildcard round from 2026, final eight, McIntyre systems before that) with replays where the era had them. The bracket names later matches by the slot they wait on.
Implemented in `scripts/sim/Season.gd::start_finals`, `scripts/sim/Season.gd::complete_finals_week`, `scripts/state/GameState.gd::ensure_finals`, `scripts/ui/FinalsBracket.gd`, `scripts/sim/RealFinals.gd`.

### Premiership ceremony
The flag, the cup and streamers in the premiers' colours, once; premiership tattoos for some of the winning 23.
Implemented in `scripts/ui/match/PremiershipCeremony.gd`, `scripts/ui/PremiershipStreamers.gd`, `scripts/core/PremiershipInk.gd`.

### Season stats
The whole season: ladder, every player's numbers, the awards races, the fixture and results, ratings and your own record. Details: [STATS_AND_AWARDS.md](../systems/STATS_AND_AWARDS.md).
Implemented in `scripts/ui/StatsHubScene.gd`, `scripts/ui/stats/StatsPlayers.gd`, `scripts/sim/StatBook.gd`.

### Awards
Awards night: the Brownlow counted round by round (watched live or a round at a time), the Coleman, Rising Star, Golden Fist, All-Australian team and your club's best and fairest under its real name. Coach of the Year is given when the home-and-away season ends. Details: [STATS_AND_AWARDS.md](../systems/STATS_AND_AWARDS.md).
Implemented in `scripts/sim/Awards.gd::season_awards`, `scripts/sim/AwardsCount.gd`, `scripts/ui/AwardsCountView.gd`, `scripts/ui/SeasonAwards.gd`, `scripts/sim/CoachOfYear.gd::pick`, `scripts/core/BestAndFairest.gd`, `scripts/state/GameState.gd::_close_season_awards`.

### Season review
Who won the flag, how your list went, the final ladder and your awards, then the way into the National Draft.
Implemented in `scripts/ui/SeasonReviewScene.gd::_build`, `scripts/ui/SeasonReviewScene.gd::_on_intake_draft`.

### Almanac, honour board, achievements and club pages
The almanac keeps one page a season, written at the season's end. The honour board lists players who left your club with 150 games or an honour. 100 achievements, two per club and others. Every club has a page (tap its name) with public facts and its trophies.
Implemented in `scripts/sim/Almanac.gd`, `scripts/ui/AlmanacScene.gd`, `scripts/sim/HonourBoard.gd::rows`, `scripts/sim/Achievements.gd::check_season`, `scripts/ui/ClubPage.gd`, `scripts/ui/ClubTrophies.gd`, `scripts/ui/ClubLink.gd`.

## Off-season

### Off-season screen
Between the Grand Final and the National Draft: contracts, free agency, trades and the club budget, on one screen in stages.
Open only while `offseason_open()` holds. Every action below refuses outside it with a reason (INV-10).
Implemented in `scripts/ui/OffseasonScene.gd::_build`, `scripts/state/GameState.gd::open_offseason`, `scripts/state/GameState.gd::offseason_open`.

### Re-signing
Offer an out-of-contract player terms. He may accept, counter, or walk; a counter opens talks. Refusing to re-sign him lets him go. The cap is checked, with held room kept (INV-9).
Implemented in `scripts/state/GameState.gd::offer_contract`, `scripts/state/GameState.gd::resign_player`, `scripts/state/GameState.gd::contract_talks`, `scripts/state/GameState.gd::refuse_resign`, `scripts/ui/OffseasonScene.gd::_open_talks`.

### Releases and delistings
Delist a player, confirmed first. The list can't go below the minimum (INV-8).
Implemented in `scripts/state/GameState.gd::release_player`, `scripts/ui/OffseasonScene.gd::_confirm_release`.

### Free agency
The market of released and out-of-contract players. You make an offer; rivals bid too, and compensation picks follow by the rules. Open only in the off-season.
Implemented in `scripts/state/GameState.gd::offer_free_agent`, `scripts/state/GameState.gd::free_agent_terms`, `scripts/state/GameState.gd::_open_market`, `scripts/state/GameState.gd::_close_free_agency`, `scripts/ui/OffseasonScene.gd::_agents`.

### Trades and trade requests
Build a trade of players and picks with any club; the answer comes in words with a reason. Rivals put offers to you (accept or decline), you can mark untouchables and put a player on the table. Some players ask to be traded home or to get a game; only the clubs they name can trade for them. A draftee still on the contract he was drafted on never asks (row 225), and no club values him below what his draft spot is worth in this year's draft (row 226).
Implemented in `scripts/state/GameState.gd::evaluate_trade`, `scripts/state/GameState.gd::make_trade`, `scripts/state/GameState.gd::accept_trade_offer`, `scripts/state/GameState.gd::decline_trade_offer`, `scripts/state/GameState.gd::set_untouchable`, `scripts/state/GameState.gd::put_on_trade_table`, `scripts/sim/TradeRequests.gd::asks`, `scripts/sim/TradeRequests.gd::first_contract`, `scripts/sim/Contracts.gd::draft_spot_floor`, `scripts/sim/TradeValue.gd`, `scripts/sim/AiReasons.gd`.

### Undo
A delisting, a free-agent signing or a re-signing can be undone until the week moves on. Trades keep their confirm step instead.
Implemented in `scripts/state/RecruitUndo.gd::valid`, `scripts/state/RecruitUndo.gd::undo`, `scripts/state/GameState.gd::undo_recruit`, `scripts/ui/OffseasonScene.gd::_undo_row`.

### Retirements and career ends
Each off-season the ageing rules decide who retires, before anyone is gone, so any club can talk a veteran into one more season (once a career). In a Legacy career a young real player whose real career ended soon gets a card the week your season ends, so you are never surprised.
Implemented in `scripts/sim/Retirement.gd::answer`, `scripts/state/GameState.gd::_decide_retirements`, `scripts/state/CareerEnd.gd::card`, `scripts/state/CareerEnd.gd::answered`, `scripts/ui/OffseasonScene.gd::_retiring`.

### Staff and the coaching world
Six coaching jobs at every club plus a list manager and a head of high performance. After the season your open jobs show a shortlist (appoint or auto-fill). Around the league, coaches develop, move, retire, and retired players may become coaches.
Implemented in `scripts/ui/StaffScene.gd::_vacancy_card`, `scripts/ui/CoachSheet.gd`, `scripts/sim/CoachMarket.gd::offseason`, `scripts/sim/CoachPathway.gd::make_coach`, `scripts/sim/Coaches.gd::seed`, `scripts/sim/CoachEffects.gd`.

### The rollover
The National Draft ends and the next season starts: contracts tick down, new lists are set, the fixture is drawn and the board sets a goal.
Implemented in `scripts/state/GameState.gd::start_next_season`, `scripts/state/GameState.gd::_start_next_season`, `scripts/state/GameState.gd::start_season`.

## People and club life

### Opinion, temperament and bonds
Every player has an opinion of his coach with its reasons, one or two temperaments, and bonds (mates, rivals for a spot, mentor and protege, family). The profile and Team selection show them and what leaving him out would cost. Details: [RELATIONSHIPS.md](../systems/RELATIONSHIPS.md).
Implemented in `scripts/sim/Opinion.gd`, `scripts/sim/Temperament.gd`, `scripts/sim/Bonds.gd`, `scripts/sim/FamilyTies.gd`, `scripts/ui/RelationsView.gd`.

### Promises and backing a kid
Promise a young player a run of senior games, a game this week, games in a new position, or a win to the board; cards can promise more. Each ends kept, broken or lapsed, and that moves the coach's record and standing (INV-13).
Implemented in `scripts/sim/Promises.gd::made`, `scripts/sim/Promises.gd::settle`, `scripts/sim/Promises.gd::card_made`, `scripts/sim/Backing.gd`, `scripts/state/GameState.gd::_start_backing`.

### The Council and factions
Eight seats run each club's football department with the senior coach, each with an agenda and loyalty. Unhappy players with a shared grievance can form a group whose pressure builds. Details: [RELATIONSHIPS.md](../systems/RELATIONSHIPS.md).
Implemented in `scripts/sim/Council.gd`, `scripts/sim/Factions.gd`, `scripts/ui/StaffScene.gd::_council_lines`.

### Club culture
Three slow strands (standards, togetherness, ambition), shown in words with the dated reasons behind them.
Implemented in `scripts/sim/Culture.gd::effect_line`, `scripts/ui/CultureSection.gd`.

### The board
Each season the board sets a goal from where your list ranks; results move its confidence. Poor seasons bring a warning, then the sack ([user-model.md](user-model.md)). Player morale and the weekly event card sit here too.
Implemented in `scripts/sim/ClubLife.gd::season_end`, `scripts/state/GameState.gd::_board_season_end`, `scripts/state/GameState.gd::_board_after_round`.

### Club memory and career stories
What the club remembers about a player, the one who got away lining up against you, players meeting old clubs, and a player's career told in up to five sentences. All read from what the save kept; nothing invented.
Implemented in `scripts/sim/Remembered.gd`, `scripts/sim/FormerPlayers.gd`, `scripts/sim/OldClubLines.gd`, `scripts/sim/CareerTale.gd`, `scripts/sim/CareerFacts.gd`.

### Club budget
Each off-season the board gives the same budget and the coach spreads it over three departments at four levels each.
Implemented in `scripts/sim/ClubBudget.gd::remaining_m`, `scripts/ui/OffseasonScene.gd::_change_budget`.

## The coach's career

### Archetypes and standing
Every senior coach holds a Strategic and a Philosophical archetype. They drift over seasons and set where Respect and Authority start; what you do moves them. Rival coaches have standing too.
Implemented in `scripts/sim/Archetypes.gd::drift`, `scripts/sim/Promises.gd::standing`, `scripts/sim/Promises.gd::move`.

### Coach arcs and club moves
Arcs come to the hub as event cards from real game state: a rival board's letter, being poached, a move between clubs. The season you leave is played out at the club you leave.
Implemented in `scripts/sim/CoachArcs.gd`, `scripts/state/ClubArcs.gd`, `scripts/state/ClubMoves.gd::season_close`, `scripts/ui/HubScene.gd::_letter_card`.

### Sacking, reprieves and retiring
Covered in [user-model.md](user-model.md#blocking-states): the sacked card's job offers, reprieves, and Retire from coaching.
Implemented in `scripts/state/ClubMoves.gd::take_job`, `scripts/state/ClubMoves.gd::retire_coach`, `scripts/ui/HubScene.gd::_sacked_card` (F-049).

### The coach's record
Season stats > Coach: your seasons in charge, the draftees who won your best and fairest or made the All-Australian team, and the board's verdict on each season.
Implemented in `scripts/sim/CoachLedger.gd::verdicts`, `scripts/ui/stats/StatsCoach.gd`.

## Club Forge

### Create a player
Shape a prospect (position, height, play style, strengths, foot, number, look) on the 3D footballer, and bring him into a new career. His rating, potential, club and pick are never chosen here; he enters the first National Draft class.
Implemented in `scripts/ui/ClubForgeScene.gd::_player_form`, `scripts/ui/PlayerPreview.gd`, `scripts/sim/Prospects.gd::make_custom`, `scripts/state/GameState.gd::add_custom_prospect`.

### Create a club
A club from a real football place (name, ground, colours, guernsey) that joins a new career as an extra club and drafts its list like everyone else.
Implemented in `scripts/sim/ClubForge.gd::make_club`, `scripts/ui/ClubForgeScene.gd::_on_save_club`, `scripts/state/GameState.gd::create_club`.

### Following your prospect
Your prospect's story through the career: where he is drafted and whether he becomes a star, journeyman, role player or bust. Both Forge rows come into every start (INV-12).
Implemented in `scripts/state/OwnProspect.gd::check`, `scripts/ui/Main.gd::_bring_forged`.

## Modes and history

### Legacy seasons 1990 to 2026
Start from a real season's lists. Each season after plays by its own era's rules (list sizes, rookie list, free agency, bench and sub) and its own era's football, tuned to that year's averages. Details: [HISTORICAL_STARTS.md](../systems/HISTORICAL_STARTS.md).
Implemented in `scripts/core/Datasets.gd`, `scripts/core/EraRules.gd::value`, `scripts/sim/EraFootball.gd::rates_for`, `scripts/core/SecondTier.gd`.

### New clubs: Tasmania and Canberra
A new club builds its list the AFL's way: approaches to rivals' out-of-contract players, extra and traded picks, home-state prospects and sign-on money. Your club's approach comes as a card.
Implemented in `scripts/sim/Expansion.gd`, `scripts/state/ExpansionBuild.gd::approach`, `scripts/state/ExpansionBuild.gd::resolve`, `scripts/state/GameState.gd::set_canberra`.

### Mergers and Legacy rollovers
In a Legacy career each year's real draft class, each new club's real state-league foundation and the Fitzroy merger. The sim makes the picks, careers and retirements from there.
Implemented in `scripts/state/LegacyRollover.gd::foundation`, `scripts/state/LegacyRollover.gd::_merge`, `scripts/state/LegacyRollover.gd::real_class`.

### Real year events
The league's real events 1990 to 2026 fire in their own season as front-page stories; the clubs named get a card where it is a coach's call. With Controversies on, real penalties land (a fine, lost picks, a finals ban, a trade ban).
Implemented in `scripts/sim/YearEvents.gd::fire`, `scripts/sim/YearEvents.gd::finals_banned`, `scripts/sim/YearEvents.gd::trade_banned`.

### Essendon's 2016 top-up players
When you coach Essendon in 2016 with the saga on, you sign up to ten top-up players from those no club has signed. A rival Essendon signs its own.
Implemented in `scripts/ui/TopUpSheet.gd`, `scripts/sim/YearEvents.gd::top_up`, `scripts/sim/YearEvents.gd::settle_top_up`.

## Settings, saves and device

### Settings
From the main menu and the hub: text size, mute and volume, vibration, reduced motion, screen shake, screen size and fullscreen, graphics, battery saver, match speed and view, figures, vignettes, tutorials, and "Ask before Sim the week". Display changes apply at once.
Implemented in `scripts/ui/OptionsSheet.gd::open`, `scripts/core/AudioLevels.gd`, `scripts/ui/match/Oval3DQuality.gd`.

### Saves and backups
The career saves at each screen change and when the app is backgrounded (not mid-match). Options offers Back up career, Load a backup, earlier saves to restore, and Delete career behind a confirmation. Details: [data-model.md](../architecture/data-model.md).
Implemented in `scripts/state/GameState.gd::autosave`, `scripts/state/GameState.gd::export_career` (OP-014), `scripts/state/GameState.gd::import_career` (OP-013), `scripts/state/GameState.gd::restore_saved_career` (OP-016), `scripts/state/GameState.gd::delete_saved_career` (OP-017), `scripts/state/CareerSave.gd`, `scripts/ui/SaveFiles.gd`.

### Report a problem
Copies a plain-text note (build, career seed, where the career is, the screen, the last twenty feed lines) to the clipboard. Nothing is sent.
Implemented in `scripts/core/ProblemReport.gd::copy` (OP-020).

### Back button
Android Back, Escape, the mouse back button and the browser's back all go through one back stack; a screen may handle Back itself first.
Implemented in `scripts/core/Router.gd::go` (OP-023), OP-005 to OP-009.

### Keeping the save in a browser
The web build asks the browser once to keep the save; if it refuses, the menu says so once.
Implemented in `scripts/core/WebStorage.gd::ask`, `scripts/core/WebStorage.gd::answer` (OP-010).

### Ground packs
Ground models for the 3D oval are downloaded on demand when a build doesn't ship them, checked by size and hash. Settings shows their state.
Implemented in `scripts/ui/match/GroundPacks.gd` (OP-018, OP-019), `scripts/ui/OptionsSheet.gd::_grounds`.

### Menu music and sound
Quiet menu music that carries across screens and pauses for matches; button sounds and a light buzz on phones.
Implemented in `scripts/core/MusicManager.gd`, `scripts/ui/Feel.gd`.

## State machines

Routes cite [api-reference.md](../architecture/api-reference.md#operations). A step taken by a tap inside the game is `none (in-game)` with its screen; a step the game takes itself at a season step is `none`. Every write here runs inside the one local game. The only caller is the local player through a screen, the game itself, or a headless run (tests, audits, histories). No code checks who it is. Load and restore (OP-013, OP-015, OP-016) can put any of these back to a saved value through `scripts/state/GameState.gd::_restore_career`, and `reset` clears them. That row applies to every machine below and is not repeated.

Writer counts come from `git grep` over `scripts/`, each hit mapped to its function. They are floors: a field set through another name isn't counted.

### Season
State fields: `Season.round_index`, `Season.finals` (`week`, `slots`, `replay`, `premier`, `runner_up`, `done`); states: home-and-away round n, finals week n, replay week, done (end state).

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| round n | round n+1 | The round is played (simmed or your match) | none (in-game): Hub | local player, or the game in a skip | `scripts/sim/Season.gd::play_round`, `scripts/state/GameState.gd::finish_interactive_match` |
| last round done | finals week 1 | The finals are needed and none exist | none | the game | `scripts/state/GameState.gd::ensure_finals` calls `scripts/sim/Season.gd::start_finals` only when `is_regular_done()` (INV-14) |
| finals week n | same week, result in | A final is recorded | none (in-game): Hub, Match | local player or the game | `scripts/sim/Season.gd::record_final` (sets `replay_due` on a drawn final where the era replays) |
| finals week n | week n+1, or replay week | Every match of the week is in | none | the game | `scripts/sim/Season.gd::complete_finals_week` |
| Grand Final week | done | The Grand Final is decided | none | the game | `scripts/sim/Season.gd::complete_finals_week` sets `premier`, `runner_up`, `done` |
| (load) | finals cleared | The saved bracket's size is wrong for the era | OP-015, OP-016, OP-013 | local player | `scripts/state/GameState.gd::_restore_career` |
| opening off-season | done | A real-lists start opens on the off-season | none (in-game): Main | local player | `scripts/state/GameState.gd::open_first_offseason` sets `finals = {"done": true}` |

`GameState.season` itself is replaced by `_restore_career`, `reset`, `open_first_offseason`, `close_first_offseason`, `_start_next_season` and `start_season`. A finals ban from a real year event drops the club from the bracket (`scripts/sim/YearEvents.gd::finals_banned`). Once `done`, no writer changes the season's results; the next season replaces it.

### Draft
State fields: `Draft.pick_index`, `Draft.intake_mode`, `Draft.league_mode`, `GameState.draft`; states: league redraft, opening draft (real lists), National Draft (intake), finished (`is_finished()`, end state). The Rookie Draft and the mid-season draft are their own steps (`RookieList`, `MidseasonDraft`).

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| none | league redraft | New career, redraft | none (in-game): Main | local player | `scripts/state/GameState.gd::begin_draft`, `scripts/sim/Draft.gd::_init_league_draft` |
| none | opening draft | New career, real lists | none (in-game): Main | local player | `scripts/state/GameState.gd::begin_real_lists` |
| off-season | National Draft | Run the draft | none (in-game): SeasonReview, Hub | local player (settles a sacking first) | `scripts/state/GameState.gd::begin_intake_draft`, `scripts/sim/Draft.gd::build_intake` |
| pick n | pick n+1 | You pick, a rival picks, a matched bid, or a skipped pick | none (in-game): DraftScene | local player on your turn; the game for rivals | `scripts/sim/Draft.gd::_draft_pick`, `scripts/sim/Draft.gd::_take_matched`, `scripts/sim/Draft.gd::_skip_current_pick` (guard: `pick_block_reason`) |
| National Draft | finished | The last pick | none (in-game): DraftScene | local player | `scripts/state/GameState.gd::finish_intake_draft` |
| finished | none | Next season | none (in-game): DraftScene | local player | `scripts/state/GameState.gd::start_next_season` |

### Footballer: list status
State fields on the player: `club`, the list that holds him (a club list, `free_agents`, `draftee_pool`), `rookie_list`, `contract_years`, `talks`, `retiring`, `retired`; states: prospect, listed (senior or rookie), out of contract, in talks, free agent, retiring, retired (end state).

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| (new) | prospect | A class, depth pool, foundation list, international or Forge prospect is made | none | the game; your Forge prospect at New career | `scripts/sim/Prospects.gd::generate_class`, `generate_depth_pool`, `generate_expansion_list`, `make_custom`; `scripts/sim/InternationalProspects.gd::_make`; `scripts/state/GameState.gd::add_custom_prospect`; `scripts/state/LegacyRollover.gd::real_class` |
| prospect | listed | Drafted (any draft), or a passed-over prospect signed at the season's start | none (in-game): DraftScene, RookieDraftSheet, Hub | local player or the game | `scripts/state/GameState.gd::_assign_draftee`, `_place_real_draft`, `finish_intake_draft`, `_sign_passed_over`; `scripts/state/RookieList.gd::_take`; `scripts/state/MidseasonDraft.gd::_take` |
| free agent | prospect (pool) | An unsigned free agent with a real career ahead goes into the draft pool | none | the game | `scripts/state/GameState.gd::_relist` (`_drop_listed_from_pool` removes a second copy of the same real man) |
| listed | listed (other club) | Trade, a request met, a forced or new-club move | none (in-game): Offseason, DraftTradeSheet | local player or the game | `scripts/state/GameState.gd::make_trade`, `_join`, `_collect_trade_requests`; `scripts/state/ExpansionBuild.gd::_sign`, `forced_trade` (F-052) |
| listed | out of contract | `contract_years` ticks down to its last season | none | the game | `scripts/state/GameState.gd::_close_contracts` |
| out of contract | listed or free agent | The rollover with nothing decided: re-signed for two seasons if the cap allows, otherwise released | none | the game | `scripts/state/GameState.gd::_close_contracts` |
| out of contract | in talks | A counter offer | none (in-game): Offseason | local player | `scripts/state/GameState.gd::offer_contract` |
| out of contract / in talks | listed | Re-signed | none (in-game): Offseason | local player or the game | `scripts/state/GameState.gd::_resign`, `offer_contract`; `scripts/state/ClubStories.gd::_extend` |
| listed / out of contract | free agent | Released, delisted, not re-signed | none (in-game): Offseason | local player or the game | `scripts/state/GameState.gd::release_player`, `_release`, `_real_delistings`, `career_end_delist`, `refuse_resign`; `scripts/state/Challenge.gd::strip_best` |
| free agent | listed | Signed | none (in-game): Offseason | local player or the game | `scripts/state/GameState.gd::offer_free_agent`, `_sign_fa`, `_close_free_agency`; `scripts/sim/YearEvents.gd::_sign_top_up` |
| listed (rookie) | listed (senior) | Upgrade | none | the game | `scripts/state/RookieList.gd::upgrade`, `mark_real_types` |
| listed | retiring | The ageing rules decide, or a real career ends | none (in-game): Offseason card | the game; local player may talk him round | `scripts/state/GameState.gd::_decide_retirements`, `scripts/state/CareerEnd.gd::answered`, `scripts/state/LegacyRollover.gd::canon_week` |
| retiring | retired | The rollover | none | the game | `scripts/sim/Prospects.gd::age_league` |
| listed | retired | Medical panel fails | none | the game | `scripts/state/GameState.gd::_medical_retire` |
| any | undone | Undo before the week moves | none (in-game): Offseason | local player | `scripts/state/RecruitUndo.gd::undo` |

Writers found: `club` about 35 sites (GameState, ExpansionBuild, LegacyRollover, OwnProspect, Prospects, InternationalProspects, GameDB loaders); `free_agents` 16; `draftee_pool` 21; `contract_years` 28; `talks` 6 (all in GameState: `offer_contract`, `offer_free_agent`, `refuse_resign`, `_migrate_money_units`); `rookie_list` 7; `retiring` 4; `retired` 1. Each maps to a row above. `LegacyRollover` writes `rookie_list` as `true` where the readers expect a category (F-044).

### Footballer: availability
State fields: `injury_weeks`, `suspension_weeks`; states: fit, injured, suspended, retired on medical advice (end state).

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| fit | injured | Hurt in a match, a practice match or a story card | none | the game | `scripts/sim/Injuries.gd::apply_match`, `roll_match`; `scripts/state/GameState.gd::_practice_finish`; `scripts/state/ClubStories.gd::_apply` |
| injured | fit | Weeks tick down | none | the game | `scripts/sim/Injuries.gd::tick` |
| fit | suspended | MRO or tribunal | none (in-game): Hub tribunal card | the game | `scripts/state/GameState.gd::_process_discipline`, `_recompute_mro_player` |
| suspended | fit | Weeks served | none | the game | `scripts/state/GameState.gd::_process_discipline` |
| injured | retired (medical) | Fifth concussion in five years and the panel fails him | none | the game | `scripts/sim/MedicalPanel.gd::result_line`, `scripts/state/GameState.gd::_medical_retirees`, `_medical_retire` |

### AI coach
State fields on a coach record: `status`, `club`, `job`, `free_from`; states: club, free, away, out, retired (end state). The Coaches.gd header leaves `retired` out (F-051).

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| (new) | club, free, away | The coaching world is seeded | none (in-game): Main | the game at career start | `scripts/sim/Coaches.gd::seed`, `seed_era`; `scripts/sim/CoachMarket.gd::_foundation_coach`, `_generate` |
| (new) | out | A retiring player goes into coaching | none | the game | `scripts/sim/CoachPathway.gd::make_coach` |
| out | free | He finishes his pathway | none | the game | `scripts/sim/CoachPathway.gd::enter_market` (sets `free_from`) |
| free / away | club | Appointed (by a rival, or by you from the shortlist) | none (in-game): Staff | the game; local player for your club's jobs | `scripts/sim/CoachMarket.gd::_appoint` |
| club | free | Sacked, left, or released by you | none (in-game): Staff | the game; local player for your assistants | `scripts/sim/CoachMarket.gd::_leave_job` |
| any | retired | Retires in the coaching off-season | none | the game | `scripts/sim/CoachMarket.gd::offseason` |

`CoachMarket._block` writes a short-lived placeholder that `_unblock` removes in the same pass; it is not a state. Your own coach's states are in [user-model.md](user-model.md); `ClubMoves.retire_coach` acts on your record, not an AI coach.

### Trade offer
State field: `GameState.trade_offers[i].status`; states: open, accepted, declined, off. Accepted, declined and off are end states.

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| (new) | open | A rival makes an offer: off-season, draft night, a story, or your player on the table | none | the game; local player starts the table | `scripts/state/GameState.gd::_make_trade_offers`, `make_night_offers`, `_story_offers`, `put_on_trade_table` |
| open | accepted | Accept | none (in-game): Offseason, DraftTradeSheet | local player | `scripts/state/GameState.gd::accept_trade_offer` |
| open | off | Accept fails (the assets moved), the assets went, or the player made untouchable | none (in-game): Offseason | local player or the game | `scripts/state/GameState.gd::accept_trade_offer`, `open_trade_offers`, `set_untouchable` |
| open | declined | No thanks | none (in-game): Offseason, DraftTradeSheet | local player | `scripts/state/GameState.gd::decline_trade_offer` (a story offer stays) |

The list is emptied when each off-season opens (`open_offseason`, `open_first_offseason`, `offseason_without_you`) and on load and reset.

### New-club target player
State field: `GameState.expansion[code].targets[i].status`; states: asked, kept, joining, joined, stayed. Joined and stayed are end states.

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| (new) | asked | Late in the season before entry, and again in the first season | none | the game | `scripts/state/ExpansionBuild.gd::week`, `approach` |
| asked | kept / asked | Your club's card about your player | none (in-game): Hub card | local player | `scripts/state/ExpansionBuild.gd::card`, `keep`, `let_go` |
| (new) | joining | A real move written into a Legacy season | none | the game | `scripts/state/LegacyRollover.gd::canon_offseason` |
| asked / joining | joined or stayed | The season ends | none | the game | `scripts/state/ExpansionBuild.gd::resolve`, `_settle` (no challenge check: F-052) |

### Club
State fields: `enter` year (GameDB), `GameState.expansion`, `GameState.merger_cut_due`, `canberra_on`; states: not yet in the league, building (the year before entry), playing, merged (Fitzroy), list cut due.

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| (data) | not yet in / playing | The dataset loads | none | the game | `scripts/core/GameDB.gd::_load_club_rows`, `_load_club_years` |
| not yet in | (entry year set) | Canberra switched on or off, or a career's entry years applied | none (in-game): Main | local player | `scripts/state/GameState.gd::set_canberra`, `scripts/state/GameState.gd::_apply_entry_years`, both through `scripts/core/GameDB.gd::set_enter_year` |
| not yet in | building | The season before entry: its record is made on first use | none | the game | `scripts/state/ExpansionBuild.gd::state` |
| building | playing | The rollover into its entry year; playing is read from `enter_year`, not stored | none | the game | `scripts/state/GameState.gd::_start_next_season` |
| playing | merged | The Fitzroy merger in a Legacy career | none | the game | `scripts/state/LegacyRollover.gd::_merge` |
| playing | list cut due | A season with fewer spots than the list | none | the game | `scripts/state/GameState.gd::_flag_list_cut`, `_start_next_season` |
| list cut due | playing | You pick who goes, or the club cuts by its rule at Round 1 | none (in-game): MergerCutScene | local player, or the game | `scripts/state/GameState.gd::merger_delist`, `_merger_cut_by_club` |

### Promise
State fields: for the four standing kinds, the state they always used (`p["backed"]`, `p["expects_game"]`, `p["dev_talk"]`, `board["promise"]`); for card promises, `GameState.coach_word.open`. Each promise ends kept, broken or lapsed (end states), recorded in `coach_word`.

| From | To | Trigger | Routes | Who may call | Mechanism |
|------|----|---------|--------|--------------|-----------|
| (none) | open | Back a kid, promise a position's games, a card's choice (a game, a win, or a card promise) | none (in-game): Selection, Training, Hub card | local player | `scripts/state/GameState.gd::_start_backing`, `dev_talk`; `scripts/state/ClubStories.gd::_apply`; `scripts/sim/Promises.gd::made`, `card_made` |
| open | kept / broken | After your round, on the promise's own test | none | the game | `scripts/state/GameState.gd::_board_after_round`, `_finish_role_trial`, `_dev_promise_broken`; `scripts/sim/Promises.gd::check_open` |
| open | lapsed | The season turns, or the board's new season opens | none | the game | `scripts/state/GameState.gd::_start_next_season`, `_dev_promises_lapse`, `_open_board_season` |
| open (card) | kept / broken | The season ends | none | the game | `scripts/sim/Promises.gd::card_season_end` |

Every ending goes through `scripts/sim/Promises.gd::settle`.

## Project invariants

INV-1 to INV-6 are the default access-control invariants (`references/intake/access-control.md`). These are this game's own.

| Id | Invariant | Evidence of intent | Operations that must uphold it | Findings |
|----|-----------|--------------------|-------------------------------|----------|
| INV-7 | A match's XP is given once | `scripts/state/GameState.gd::_xp_grant_key` ("so it is never granted twice"), read in `_grant_match_xp` | in-game: `finish_interactive_match`, `_finish_interactive_final`, the simmed round; OP-013, OP-015, OP-016 restore the key | none |
| INV-8 | A club's list stays between `Contracts.min_list()` and `max_list()` | `scripts/sim/Contracts.gd::min_list`, `max_list` and the file header; `_verdict` codes `trade_list_under`, `trade_list_over`; `scripts/state/GameState.gd::release_player` ("Your list cannot go below"); `scripts/sim/Draft.gd::pick_block_reason`; `scripts/state/RookieList.gd` header | in-game: release, trades, every draft, rookie moves, free agency | none |
| INV-9 | No signing takes a club over its cap less the room it must hold | `scripts/state/GameState.gd::fits_cap` ("Nobody goes over the cap to fill a list"), the cap check in `offer_contract`; `tests/test_draft.gd::_test_cap_guard` | in-game: re-signing, free agency, trades, drafts | none |
| INV-10 | Re-signing, releases, free agency, trades and undo happen only in the off-season; draft-night trades are picks only | the guards in `scripts/state/GameState.gd::offer_contract`, `release_player`, `offer_free_agent` ("Free agency is only open in the off-season."), `evaluate_trade` (`trade_closed`, `trade_night_picks_only`); `scripts/state/RecruitUndo.gd::valid` | in-game: the Off-season screen and DraftTradeSheet | none (the career-over gap is a Gotcha in [user-model.md](user-model.md)) |
| INV-11 | A challenge limits only what comes into your club, on every path a player arrives by | `scripts/state/Challenge.gd` header, `block_reason` ("Called wherever your club acquires a player: trades, free agency and every draft"), `MAX_AGE` | in-game: trades, free agency, every draft, the rookie list, new-club approaches | F-052 |
| INV-12 | Every start offers the Forge prospect and the Forge club and brings them in | CLAUDE.md "Every mode hosts the Club Forge" (director, 2026-11-15); `scripts/ui/Main.gd::_bring_forged` on every path of `_start_new_career`; `tests/run_career_ui_tests.gd::_test_forge_on_every_start` | in-game: every New career start | none |
| INV-13 | One open promise of a kind per man (or the board), and each ends kept, broken or lapsed through `Promises.settle` | `scripts/sim/Promises.gd` header ("the one door they all go through"), `card_made` ("One open promise of a kind to each man (or to the board)"), `settle` accepts only the three outcomes | in-game: Selection, Training, Hub cards; the round and season steps | none |
| INV-14 | Finals start only after the last home-and-away round, and only the Grand Final names the premier | `scripts/sim/Season.gd::is_regular_done`, `scripts/state/GameState.gd::ensure_finals`, `scripts/sim/Season.gd::complete_finals_week` | in-game: the hub's round step and finals weeks | none |
| INV-15 | Every club gets every buff or cost the player's club gets | CLAUDE.md "Every club gets it, and options are equal" (director, 2026-11-09). Checked where a system's own comment claims it: `scripts/sim/BreakTalks.gd` header, `scripts/sim/MatchSim.gd::_auto_talks`, `scripts/sim/MatchSim.gd::_rival_ballup`, `scripts/sim/Promises.gd` header (`club_standing`), `scripts/state/GameState.gd::AI_TRAIT_REACH`, `scripts/state/ScoutingList.gd` header | the game's own round, match and off-season steps | none |

How INV-15 was checked: each claim site has a rival code path that runs the same rule. Two sites say in their own comments where the rival side differs, so these are not breaks: rival clubs make no promises, so only drops move their standing (`Promises.gd`), and a rival's players are neutral to their coach in a break talk (`BreakTalks.gd`). That the effects are equal in size was not measured.

## Gotchas for implementers

- `Promises.settle` has no guard against settling the same promise twice. INV-13 holds because each caller removes or ends the promise's own state as it settles it (`check_open` and `card_season_end` rebuild `coach_word.open` without it). A new caller must do the same.
- Your coach's states (sacked, career over) don't block the recruiting calls by themselves. They hold because the off-season is held ([user-model.md](user-model.md#gotchas-for-implementers)).
- The Youth challenge is checked in `GameState` and the draft and rookie screens, not in a shared choke point. A new way for a player to arrive must call `Challenge.block_reason` itself (F-052 is the one found that doesn't).
- Most state here is plain dictionaries on the player or in `GameState`, not typed fields. Search for the string key (`"status"`, `"contract_years"`) as well as the variable, and expect the same key name on different things (a coach's `status`, a trade offer's `status`, a target's `status`).
- The match view never decides an event: `MatchSim` writes the log first and the 2D and 3D views replay it. A display change can't change a result; a sim change can change the view.
- What the coach says or picks can change the sim; how a club looks or sounds never does. Weather is the one exception.

## Accuracy audit

2026-12-03, against 63385645d (tree clean apart from this doc, the tracker and the `related:` links). Human-voice pass by hand.

- Features: each entry was read against the first comment block of its script (gathered for every script under `scripts/`) and the functions named were checked to exist. 89 features in the 12 areas confirmed at the checkpoint (which estimated about 93; some planned entries were folded into their neighbours); every summary row has a subsection and every subsection a row.
- State machines: writer searches with `git grep` over `scripts/` for `round_index`, `finals`, `pick_index`, `intake_mode`, `league_mode`, `GameState.draft =`, `season =`, `["club"]`, `free_agents`, `draftee_pool`, `contract_years`, `talks`, `rookie_list`, `retiring`, `retired`, `injury_weeks`, `suspension_weeks`, coach `status`, `job`, `free_from`, `trade_offers` and their `status`, the expansion targets' `status`, `enter`, `merger_cut_due`, `expansion`, `canberra_on`, and every `Promises.made`, `settle` and `card_made` call. Each hit maps to a row; `CoachMarket._block` is a placeholder removed in the same pass.
- Routes: every OP id cited exists in the inventory. In-game steps have no inventory row, by the owner's boundary-only ruling. No route reaches a transition its caller list leaves out (INV-6).
- Invariants: each cited symbol was read. INV-11 was checked on every arrival path; the new-club approaches skip it (F-052, found by reading, not run). INV-15 was recorded as one project rule citing CLAUDE.md, by the owner's call of 2026-12-03, and checked only where a comment claims it.
- Not checked: whether `ExpansionBuild.forced_trade` brings an over-24 player to a Youth-challenge club; the size of rival-side effects under INV-15; screen empty and error states beyond the refusals named.
- Findings raised: F-051, F-052.
