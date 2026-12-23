# Visual style guide: the look of Aussie Rules Dynasties

The rules for how this game looks. Written for the Claude sessions who build it
and decided by the director. It replaces nothing in CLAUDE.md; it makes those rules concrete
enough to build from and to test against. The evidence and the reasoning are in
[docs/research/VISUAL_AUDIT_2026-10-10.md](research/VISUAL_AUDIT_2026-10-10.md). When this
guide and a screen disagree, the screen is wrong. When this guide and the director disagree, the
director is right and this guide changes. Where this guide and CLAUDE.md disagree, CLAUDE.md governs
(director, 2026-11-04).

**Nothing here is golden** (director, 2026-12-23: "nothing designed in the game is golden, if you think something can be
wholly improved, you can explore that"; "the style guide is also not golden, all current visuals are yours to dismantle or
adapt"). Sections 2, 3 and 4 were rewritten that day with the readability pass, which rebuilt every menu screen; what he
decided earlier about facts, honesty and club colour stands.

The one test, from CLAUDE.md: without the AFL names and logos, would the screen still look like
this game? If it could belong to any sports-management app, it has drifted.

## 1. Identity in five sentences

1. The game is a football club's evening: a warm near-black page, ink type, the club's colours as
   the light in the room.
2. Its voice is the hand-painted scoreboard and signage of a suburban ground: one typeface, drawn
   for the game, carries every word and figure.
3. Football facts are shown as a coach would say them, in words first and in a figure only when
   the figure is the point.
4. The people and the ground are the art: pre-rendered footballers in real club kit on a ground
   drawn to real dimensions, never diagrams dressed up.
5. Everything else is quiet. One hero element per screen, one decision per screen, the rest
   earns its place by being read.

## 2. Tokens (UiKit.gd owns these; screens never invent a colour or a size)

### 2.1 Colour

| Token | Dark | Job |
|---|---|---|
| INK | `#0c0b0a` | wells, inputs, the plate a figure is painted on, the foot's bar |
| BG | `#121110`, tinted by your club | the page |
| PANEL | `#211f1c` | a grouped surface; no border, RADIUS corners |
| PANEL_ALT | `#2d2b26` | a card, or a row you can press |
| SURFACE | `#3a3831` | the picked option |
| KEY | `#44423a` | a button |
| LINE / OUTLINE | `#4e493d` / `#787166` | rules between rows / the edge of an option you can pick |
| TEXT | `#f4f1ea` | every ordinary word and figure |
| MUTED | `#c4bfb4` | the line under a name, captions, inactive tabs; never a fact he decides on |
| FAINT | `#8b8579` | disabled only |
| HEAD | `#e8cf9c` | painted headings and a star's plate; nothing else |
| GOOD / BAD | `#8cc49a` / `#eb8e7c` | a genuine state (form, injury, over the cap); never information, never decoration |
| ACCENT | red | the primary action when no club colour applies (main menu, Settings). Red is no longer the only primary fill (director, 2026-11-04): see 2.2 |
| Club colour | per club, `team_colour()` | atmosphere and the one primary action; see 2.2 |
| Role colours | DEF teal, MID green, RUCK gold, FWD red-orange | as ink only, in a fixed-width column; never a box |

Each surface is a step you can see on a phone in daylight, and never sits inside another of its own step. Dark is the
only appearance: light mode was removed (director, 2026-11-26).

### 2.2 Where colour goes

- **Atmosphere:** the club's colour as a wash (ClubDuel, MatchPoster, the match scoreboard), a
  gradient from the club colour to the page at the head of a screen, the guernsey stripes behind
  the title only (ClubBackdrop: full colour to 48, gone by 64; director, 2026-11-25), a 2 px club rule under a
  heading, the club's guernsey marker. Both clubs on match day. This is where "not boring" lives.
- **A yellow is never dark:** its only dark shades are brown and olive, so a club's yellow is never a wide dark band and
  never a see-through tint. It is a bright line, as on a guernsey: the double trim between the header's stripes, which
  keeps clear of every word on the title bar (`ClubBackdrop.mind`), and the edge of a card or a sheet. Where a big area
  has to be yellow it runs from gold to amber (`ClubDuel`, `ClubBackdrop.shade`). A yellow club's row is lit in off-white
  (`UiKit.row_wash`), and Richmond's page is near-black, not a deep yellow (`UiKit.CLUB_GROUND_SHARE`).
- **The primary action:** one button per screen, filled in the club colour (ACCENT when there is
  no club), white or near-black ink by luminance. Never two filled buttons on one screen.
  Director, 2026-11-04: the primary may be filled in club colour. Risk: a red club's fill can clash
  with BAD, so each club's fill needs a contrast check and a collision check against BAD before it ships.
  The check is `tests/run_contrast_tests.gd` (row V4), over every club and every Club Forge colour: the
  fill is 3:1 or more against the page and a panel, 4.5:1 under its label, and 25 or more (CIE76) from
  BAD. `UiKit.primary_fill` moves a club colour along its own hue just far enough to meet them.
- **Surfaces are one scale:** INK, BG, PANEL, PANEL_ALT, SURFACE, KEY, each lighter than the last
  (`UiKit.elevation()`). The same test holds every text token and club ink to 4.5:1 on every step.
- **Selection:** the chosen option is lifted (SURFACE), outlined 2 px in TEXT and ticked; the rest are
  outlined on the page. Never the club colour, so a chosen option can never be mistaken for the thing
  to do next.
- **State:** GOOD and BAD only when the game is telling the truth about a state that changed.
- **Allegiance and sections (director, 2026-10-13; design bible, fourth pillar):** wherever a
  player or a club appears, his side is obvious at a glance: the club colour as a rule, a bar, a
  tint or the heading's ink, with the guernsey marker beside it for clubs whose colour is too dark
  for the page. Sections are set apart by weight, size and club colour, not by spacing alone. A
  screen whose text is all one colour and one weight fails review. A club colour that fails
  contrast is never used as ink, and a red club's colour is never placed where it could be read
  as BAD (it may fill the primary button, director 2026-11-04, once the collision check in the primary-action rule passes).
- **One ink per club:** `UiKit.CLUB_INKS`, the colours the director picked by hand, is the only source: a club's words,
  the wash behind its row, its bars and the line down its edge are all that one ink, lifted just far enough to read on
  each surface. Two colours for one club on one screen fails review. In a list or a sentence a red club stays red
  (`NameInk`); only a club's own heading turns white (`UiKit.club_name_colour`). `UiKit.club_ink` reads on a card without
  being told; words on a picked option or a button pass that face (`club_ink(code, UiKit.SURFACE)`).
- **A sheet's wash** is the club's colour over its top band only, never lighter than club ink reads on under the title
  (`UiKit.sheet_wash`). `tests/run_contrast_tests.gd` holds it, and the words on a header's stripes, to 4.5:1 for every club.
- **Bold:** headings, names and the one fact per block the coach should not miss. MUTED is for
  what he can safely skip, never for something he decides on.
- **Everything else:** TEXT, MUTED, PANEL.

### 2.3 Type

The face is ARD Signwriter (Regular, Bold, Display with its painted shade). The roles are the
only sizes a screen may use; literal sizes are a defect and a test fails them.

| Role | Size | Face | Use |
|---|---|---|---|
| HERO | 52 | Display | the one figure a screen is about (your place on the ladder) |
| RATING | 34 | Display | a rating as a figure |
| TITLE | 28 | Display | the screen's title or its one big fact; shade on |
| SCORE | 26 | Display | a match score |
| NUMBER | 24 | Display | a figure in a list row, a number on a plate |
| SECTION_HEAD | 22 | Display | a section, with its rule and club tab (`UiKit.section`) |
| HEADING | 20 | Bold | a group inside a section, a question |
| NAME | 18 | Bold | a player or club leading a row; button text |
| BODY | 16 | Regular | sentences, and every fact he decides on |
| SECONDARY | 14 | Regular, MUTED | the line under a name |
| FINE | 13 | Regular, MUTED | captions under figures and stamps, never a fact he decides on |

Every step can be told from the next at a glance: the old scale (15, 16, 18, 24) put nearly every word within
3 px, so nothing led. At most three sizes in one block, and the biggest is what the coach came for.

Small sizes: ARD Signwriter 0.4 (23 Dec 2026) has a lighter, wider reading cut for them, and a B and D that no
longer read as 8 and 0 (`tools/typeface/reading_cut.py`); it draws → ← and accented capitals itself
(`tools/typeface/more_marks.py`), so no character falls back to another face. ARD Regular stays for small
body text, no Barlow pairing and no A/B (director, 2026-11-04). SECONDARY is 14 and nothing the
player decides on is set in FINE. Nothing renders under 13 at Standard: `UiKit.px()` lifts any
smaller size to `MIN_TEXT` (director, 2026-11-25).

One line that may not fit says something shorter, whole (`UiKit.person_line`: "Andrew Brayshaw", "A. Brayshaw",
"Brayshaw"; `UiKit.facts_line` drops its last facts). A name never ends in "…" and never breaks in the middle.

Rules: sentence case always, except AFL conventions (OVR, POT, Grand Final, club codes); no
letter-spacing; no all-caps labels; digits in tables are tabular; the Display cut is for scores,
ratings, titles and the "v" between two clubs, never for body copy.

### 2.4 Space and shape

- GAP 8 between rows; SECTION 18 between sections; page gutter 16 on a phone, 12 inside a
  sheet, 10 around the oval only.
- RADIUS 6, nothing rounder. Panels have no border. Rules are 1 px LINE.
- No drop shadows, no top-edge highlights, no glassmorphism. Gradients and glows are allowed when
  deliberate (director, 2026-11-04; CLAUDE.md governs): the club wash in 2.2, a glow on the one
  hero element, never at the cost of readability.
- Thumb targets are at least 44 px tall; a scrollbar rail is 20 px wide with a 6 px thumb that grows to 10 px under the pointer or when held.
- Whatever can scroll keeps the bar's lane clear at all times and shows its bar: rows measured without the lane wrap
  again when the bar comes on, and print over each other. Nothing ends below the window's foot without a bar to say so.
- A page with more below eases out over its last 36 px (`UiKit.scroll`), so a row cut by the edge reads as going on, not
  as broken. The ease thins as the end comes up and is gone at the end: the last row is never faded (director, 2026-11-07).
- Lines of a paragraph stand 3 px apart (`UiKit.LINE_AIR`), the same with coloured names in it as without.
- The largest text is a layout, not a stretch: a bar with too little room beside its name runs under it
  (`UiParts.BAR_LEAST`, `BAR_ROOMY`), and on a phone Gain stands over Consequence (`UiParts.one_column`).
- On a PC a list of facts is one line each, read down one column: the name, its bar and figure, then what it means. The
  words get their room first and the bar takes what they leave (a player's Stats page).
- A heading's count or fact stands right beside it on one baseline (`UiKit.section_row`), never at the far side of the page.
- A screen's title stands in the middle of the page from 700 px wide, at the left beside Back on a phone (`UiKit.top_bar`).

## 3. Components: the whole kit

The code is `scripts/ui/UiKit.gd` (tokens and single controls) and `scripts/ui/UiParts.gd` (made-up parts). Use them;
don't copy them. A thing looks like what it does: a row that opens, an option you pick and a button that acts are
three different looks.

| You need | Part | Looks like |
|---|---|---|
| The one action of a screen | `UiKit.btn(words, size, true)` | club-colour fill, bold; last in the column, where the thumb is |
| Another action | `UiKit.btn` | a solid KEY face, bold TEXT |
| Release, delete, reset | `UiKit.danger_btn` | BAD edge and words |
| A lesser action beside a fact | `UiKit.text_action` | bold words with a chevron or an underline, 44 px to press |
| A section | `UiKit.section`, `section_row(words, fact)`, `section_link` when it opens a screen | a rule, the club's tab, the painted heading |
| A group inside a section | `UiKit.subhead` | bold HEADING |
| A row that opens something | `UiParts.link_row(title, detail, side, edge)` | a card face, bold name, detail under it, chevron |
| A player on a list | `UiParts.player_row` | the club's edge, his number on a guernsey, bold name, who he is under it, his state in its ink |
| His ratings | `UiParts.rating_plates`, `UiKit.plate(value, caption)` | painted figures on dark plates with their word; a star's plate is cream |
| The top of a player's page | `UiParts.player_head` | number, name, club, plates |
| One option out of a few | `UiKit.choice_grid`, `segmented`, `UiParts.figure_choices` | outlined; the picked one lifted and ticked |
| Pages of one screen | `UiKit.strip`, `UiKit.tab` | words, the current one underlined in the club's colour; the first heading below draws no second rule (`UiKit.under_tabs`) |
| A question that wants an answer | `UiParts.ask_card` with one `answer_box` for each answer | the asker's club edge, the words, each answer over what it gains and costs |
| What an answer gains and costs | `UiKit.stake_row`; `UiParts.stakes` for a choice's two sides | Gain in GOOD, Consequence in BAD, the figure bold |
| A share, a rank, a stat | `UiParts.bar_row`, `stat_cell`, `stat_strip`, `UiKit.meter` | the word, the figure, a bar on one scale |
| A few facts in a row | `UiParts.fact_line`, `fact_pair` | each word with its figure in bold |
| Results | `UiParts.form_pills` | W, L and D on small painted squares |
| A ladder | `UiKit.ladder_table` | your club's row lit in its colour, the finals line drawn |
| A page with nothing on it yet | `UiParts.nothing_yet` | the ground at dusk, what is missing painted on a sign, and under it when it comes |
| A football word explained | `UiParts.meaning` | the word painted, what it does, its rules as points |
| A sheet over the screen | `UiKit.modal_box` and `UiParts.foot` | the club's top edge; the page scrolls, the foot stays |
| Top bar, nav bar | `UiKit.top_bar`, `UiKit.nav_bar` | back, painted title, one control; the hub's four doors with an icon and a word each |
| Two clubs facing | ClubDuel, MatchPoster | both clubs' washes and guernseys |

Banned: soft rounded cards, pills used as decoration, badges, a bar that measures nothing, decorative icon rows, empty stat
boxes, two surfaces of one step inside each other, a tile grid used as navigation, two-row tab strips, small labels over
titles, a paragraph where a figure would do, an outlined empty box for a real action, a number without its word.
Navigation icons are allowed (director, 2026-11-04): one icon with its word on each button of the
hub's navigation row. They are AI-assisted candidates; the session checks them itself and the director approves
or rejects each set.
Event-card stake chips are allowed (director, 2026-11-12, row 167): "Gain and Cost as chips (icon
and number, sentence on tap)"; the Cost row is now Consequence, 2026-12-02). Only on an event card's Gain and Consequence rows; the ban above stands everywhere else.
The press odds bar is a genuine split of the odds, like the match screen's team-stats split bars (Bible 2.106).

## 4. Screen templates

Every screen is one of these. A screen that is none of them is probably two screens.

### 4.1 Hub (home)
Order: this week's match, then what asks for an answer (events first), the week's jobs as big rows, the opposition, your
place (one HERO figure with the ladder round it), the news as a front page, one row of four navigation buttons (icon and
word) pinned at the foot. Settings in the top bar. On a PC the week is the lead column and the club stands beside it.
Quiet weeks look quiet.

### 4.2 List (people or clubs)
A title, one line of context, one row of tabs or a segmented filter, a search field when the
list is longer than a screen, then `player_row`s. The name never truncates: it drops to an initial,
then a surname, and the controls yield. Long-press for multi-select; tap for the sheet. On PC width the row gains
columns, never a second visual grammar.

### 4.3 Board (selection, shape)
The board first and biggest. Names on tokens must be readable at 390 px or the token shows a
number and the name goes in a line below the board. Controls after the board; the primary action
last.

### 4.4 Decision sheet (coach's break, contract, event)
What happened in two lines, then each choice in its own box
stating its upside, downside, size and odds in plain words (bible §4, director 2026-10-18),
never which is better, one primary action. Off the gate, no numbers unless the number is the
decision (a cost, a term).

### 4.5 Leaderboard (stats)
A picker for the stat, one toggle (totals or per game), then leaderboard rows. One stat at a time
on a phone. PC width may show a table with words in its header. Team comparisons show three facts
per view with a bar against the league's best. The box score's worm is the model: one football
fact made visual, real notation ("4.2"), no abbreviations.

### 4.6 Match (live)
The club-duel scoreboard, the oval, one line of your plan, the transport. The oval has an
identity (PitchView, since #598): tokens are discs in the club's home kit (base colour, the design
in the pattern colour), never under 18 px, the number in white with a dark edge or dropped; the
carrier and your ringed players named under their tokens; a short ball trail; the stand beyond a
fence band and the turf's edge in shadow. Overlays (breaks, calls, close-ups) use the decision
sheet and the vignette rules.

### 4.7 Occasion (awards, trophy room, finals, off-season wrap)
Club colour as a full wash, the Display cut big, the honours art large, one beat at a time,
building to one final frame (director, 2026-11-25: the premiership's "Full goosebumps"). A
skippable, readable culmination.

## 5. Copy

- Write what a coach, recruiter, commentator or supporter would say. No engine words
  (modifier, coefficient, roll, tick).
- At a decision gate (a call, a card, a contract, a pick, a plan) each option states its
  upside, its downside, the size and the odds, in football words and as percentages
  ("their shots 25% more accurate", "misses 17% of the time"), and never which option is
  better (director, 2026-10-18; bible §4). Off the gate, a number appears only when it
  helps the player understand or decide: a score, a rating, a contract, a ladder position,
  a margin, a real football rate.
- Every line is scrutable: the player can see the effect it names.
- Sentence case. Short. Nothing repeated that context already shows.
- Labels name football things: Ladder, Players, Awards, Fixture, Trophies; never "Analytics",
  "Dashboard", "Stats hub" on a screen.

### 5.1 Voice: the senior coach's briefing

Director, 2026-11-10: option B of [the copy voice report](research/COPY_VOICE_RESEARCH_2026-11-10.md)
(DIRECTOR_BIBLE 3.B.38). One coach voice on every screen, the coach's own notes to the group; no
line is signed by a staff member.

- **Person.** "We / our / us" for the club and its players. "You" only for what happens to the
  coach personally: the sack, a job offer, a player's opinion of you, a promise you made, a choice
  that is yours alone ("re-signings and the draft stay yours"). "His opinion of us" or "the board
  sacks us" says something false.
- **Length.** Body sentences 4 to 12 words, one cause or one fact each. A line that needs two
  facts gets a line break, not a comma or a bracket.
- **Tense.** Past for what happened, imperative for what to do on a control, "right now" over
  "always". No superlatives.
- **Buttons.** 1 to 4 words, a verb naming the outcome, the same words the body uses ("Stack the
  centre bounce", never a second name).
- **Headers.** 1 to 4 words, a noun or a place, no verb, no full stop.
- **Gates.** `Gain: <one effect, one number>` and `Consequence: <one effect, one number>` (director 2026-12-02:
  "change the word 'cost' to 'consequence'"), one unit per
  line; a second effect goes on its own line. "We" is the subject where one is needed ("We win
  18% more centre clearances").
- **Numbers.** OVR, POT and the opinion score stay as numbers (director, 2026-11-10); a 0-100
  meter reads "%d out of 100", never "/100".
- **The match feed** keeps a broadcaster's voice, set apart from the coach's (director,
  2026-11-10), and is the one place "!" may appear. Journalists keep their own personalities.
- **"Sim the week"** keeps the word "sim" (director, 2026-11-10); "simming" does not: "Ask before Sim the week".
- **"Auto-pick"** stays the name of the Team selection button (director, 2026-11-12: "Auto pick. I
  already answered this question"); the lines that name the button keep it, allowed by file in
  `tools/lint/copy_voice.py` (its ALLOW list).
- **Words.** The AFL's own nouns: centre bounce, stoppage, clearance, inside 50, pressure acts,
  best 23, senior list, rookie list, delist, list spot, trade period, free agency. Replace roster
  (list), playbook (game plan), starter (best 23, or the player he replaces), payroll (salary
  cap), overtime (extra time), franchise (club).
- **Banned.** The list lives in one place, `scripts/core/CopyRules.gd` (should, recommend, need
  to, consider, probability, chance of success, modifier, simulation, simming, Auto-pick,
  projection, roster, starter, payroll, best choice; "/100", "|", "_" in visible text; "!" outside
  the feed). Every UI test and `tools/visual/screen_lint.gd` read it, and
  the `copy-voice` lint (`tools/lint/copy_voice.py`, its ALLOW list) walks the copy sources for it.

Models (keep, or match the shape): "Our midfield is winning the stoppages: clearances 14 to 9."
"Usually 28 touches. Tagged, about 19." "Nothing promised, nothing owed." "Three poor seasons and
the board ran out of patience. Your time at Fremantle is over." "Each plan suits some lists more than others.
We can change it before any match." "We're short of rucks. Others will fill in." "Won't re-sign
with us. His opinion of you: 31 out of 100."

## 6. Motion

- A screen eases in over 0.18 s; a headline reveals; a figure counts up to its real value in
  under a second.
- Relaxed motion is allowed (director, 2026-11-04): sheets slide in, figures count up, screens
  transition. It stays short and eased; nothing shakes except the approved match haptics and shake,
  the full-time sheet's 3 px shake on a close or finals win and the premiership's "Premiers" stamp,
  and nothing bounces without the director's yes (approved: the ladder move's 1.08 pop; director,
  2026-11-25). It ships behind the `ui_motion` switch first.
- **Weight follows rarity** (director, 2026-11-25: "a Premiership happens at most once a season...
  don't hold back to weekly-match restraint"). A weekly result stays restrained. Extra weight (a
  heavier slam and recoil, the 3 px shake) goes only to a close win (under 12 points) and a finals
  win; a loss of 40 or more sinks instead. A once-a-season moment gets the full multi-beat build:
  the premiership reaches its final frame at 6.3 s. Why: the extra weight stays special because
  most weeks don't get it.
- **Celebration is for wins** (director, 2026-11-25: "don't play the celebratory land sting on a
  loss"; no flash on a loss either). On every result reveal the land sting and the club-colour
  flash play only for a win. A loss gets neither. Why: both read as celebration.
- **A celebration plays once per result** (director, 2026-11-26). A screen that opens straight
  after a ceremony or reveal opens still: no slam, flash, shake or sting (the full-time sheet after
  the premiership ceremony). Why: playing it again repeats the payoff and blunts it.
- **Skip from the first frame** (director, 2026-11-25 and 2026-11-26). In every animated sequence
  (the full-time sheet, ceremonies, award reveals, farewells), Continue and Android Back leave from
  the first frame, and a tap anywhere else jumps to the final frame and waits for Continue. Prove
  it with a real tap at the first frame.
- Particles only for two moments (director, 2026-11-04): club-colour streamers for the premiership
  and 24 gold sparkles on a Brownlow winner reveal. Nowhere else.
- Headless runs (tests, captures) see the final state at once (`UiKit.motion_on()`).
- Motion in the vignettes is judged as a played clip at game speed, never from stills.

## 7. Art: the figures, the ground, the occasions

### 7.1 Figures
- Finished pre-rendered sheets from the pipeline repo (the 3D players are MetaHuman); recoloured per club and
  player by `figure.gdshader`; numbers printed by the shader; hair as overlays. Code never edits
  a sheet or `VignetteFigures.gd`.
- Render resolution is 2x the drawn size on a 1x canvas (200 px per metre); scenes draw at the
  device's pixel density. A figure is never magnified more than 1.5x on screen.
- Sheets are split by body or move family; a draw is identified to the shader explicitly, not by
  texture size; strips are found by name.
- Every strip carries its contact markers (foot plants, ball release, ball contact, gather, mark,
  tackle), its ball anchors per frame, its rendered side and its timing limits. Scenes read them;
  nothing is hand-measured in code.
- Grounding: a planted foot is within 1 cm of the turf; a contact shadow sits under the boots;
  the soft ellipse is secondary.
- No twins: two figures are never on the same frame of the same move at the same moment; idle
  figures watch the play.
- A kick's foot matches the player; a mirrored kick is a left-foot kick and nothing else.
- Faces stay unlikenessed; real players show their curated row or the neutral look, never a
  guess.
- Any change to how figures look starts as a sample at game scale beside today's, with a 2x
  crop and a clip, through the session's own frame check, then the director.

### 7.2 The ground and the crowd
- Real AFL dimensions through the scene's camera; posts, square, arcs, circles, mown stripes,
  apron, fence, stand. Both clubs' colours in the crowd and on the boards.
- Venue plates (pre-rendered backdrops from the vignette rig) replace the painted stand where a
  venue has one; the painted stand is the fallback. A plate is an impression of a ground, never a
  labelled copy of a real venue's marks.
- Weather is restrained: it never covers the ball or a name.

### 7.3 Occasions
- Media room, awards stage, trophy room: dressed with props rendered through the same camera and
  light (Blender, with Tripo for sculpted shapes); never a runtime mesh.
- Honours art is the Blender set in `assets/honours`, one framing, one light.

### 7.4 Scenes
- A scene is staging data (beats, who, where, which move, which markers, camera keys, words)
  plus a capture tool; code only for what is truly scene-specific.
- Every scene plays only moves the sheets hold; a new move is an art request.
- Presentation reads the match log and changes nothing.

## 8. Licences and provenance

- Fonts: SIL OFL or owned (ARD Signwriter), licence file beside the font.
- Figures: MetaHuman (Epic licence, private repo, docs/EPIC_ASSETS.md); the 2D sheets are our renders. Props: our Blender files, Tripo on a paid plan (owned,
  private), rendered only; Hunyuan3D as geometry reference. Motion: owned footage, CMU, Tripo
  presets as reference.
- Banned: non-commercial models (Qwen-Image 2.1, Anima, GVHMR, free DeepMotion, QuickMagic,
  Cascadeur free), broadcast footage as derivation, any likeness.
- Nothing ships without a row in the pipeline repo's provenance file: source, licence, task id,
  credits.

## 9. Tools and what they are allowed to do

| Tool | Allowed | Not allowed |
|---|---|---|
| Blender (pipeline repo) | every shipped figure, prop render, plate, honour | nothing |
| Tripo (Studio, director's Chrome; API when credits exist) | sculpted props, venue impressions, locomotion reference; one at a time, private | player bodies as a shortcut past motion, text-to-motion for ball skills, shipping a mesh |
| ComfyUI / SDXL (local) | concept boards, texture tiles to be repainted, mood references | figure frames, anything shipped |
| Hunyuan3D (local) | geometry reference for props | shipped meshes |
| Ollama text models | copy lint, a second review of a small change, test ideas | judging a look, writing code that lands unreviewed |
| Ollama vision model (qwen3.5) | a truncation and overflow pre-pass on capture sheets, verified by eye | art QC of any kind |
| Godot capture tools, capture.yml | every review image and clip | nothing |

## 10. Proof: what every visual change ships with

- The before/after at the sizes the game is played at: phone 390 (and 360 when a layout
  changes), PC 1920x1080 and 4K when a wide layout is touched; dark first, light when touched.
- 2x crops of anything with contact points; a clip for anything that moves.
- The right art loaded, proven (not a fallback).
- A real tap on any new or changed touch flow.
- **The screen lint, before any capture reaches the director.** Run `tools/run_screen_lint.sh <yourname>`
  (hub, draft and pre-bounce pane at 390x844 and 1280x720; headless, no capture needed) and fix every FIX
  line: tap targets under 44 px at phone width, text under 13 px, the same fact drawn twice, text under 4.5:1
  against its panel. Lines marked "eyeball" (counts that share words but differ, like "26 prospects left" next
  to "8 available") are yours to judge. For a screen the script does not reach, run
  `tools/visual/screen_lint.gd` with `--screen res://scenes/X.tscn` and `--setup` (see its header). Contrast
  is computed from the panel colours in the scene tree, not from a rendered frame, so it cannot see colour a
  `_draw()` paints: your own look at the frame still stands. Say in the report that the lint ran and its result.
- Tests: no literal font sizes; no truncated names; every move a scene asks for exists on the
  sheet; the figure checks; the floors.
- The session's own frame check before the director sees anything, and no critic agents (director,
  2026-11-05): all visual work goes straight to him after it; one decision per question,
  recommended option first, labelled images sent in the same turn.
- Green CI is not approval of a look. The director approves a look in the game, on a device.

## 11. Decisions this guide still needs from the director

All answered on 2026-10-10 and recorded in the audit §9: ARD Signwriter at every size (no
Barlow pairing); selection is ink and a 2 px outline (no club tint); the match view keeps tokens,
now in each club's kit, with mini figures only as a prototype on the director's phone; venue plates
after the media room and stage props; UI phases first. New taste questions go to the director as
A/B captures, one decision per question.
