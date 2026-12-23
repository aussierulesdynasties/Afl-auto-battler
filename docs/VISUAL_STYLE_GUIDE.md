# Visual style guide: the look of Aussie Rules Dynasties

The rules for how this game looks. Written for the Claude sessions who build it
and decided by the director. It replaces nothing in CLAUDE.md; it makes those rules concrete
enough to build from and to test against. The evidence and the reasoning are in
[docs/research/VISUAL_AUDIT_2026-10-10.md](research/VISUAL_AUDIT_2026-10-10.md). When this
guide and a screen disagree, the screen is wrong. When this guide and the director disagree, the
director is right and this guide changes. Where this guide and CLAUDE.md disagree, CLAUDE.md governs
(director, 2026-11-04).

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
| BG | `#121110` | the page |
| PANEL | `#1b1a17` | a grouped surface; no border, RADIUS corners |
| PANEL_ALT | `#24221e` | a surface on a surface; rare |
| INK | `#0d0c0b` | inputs and wells |
| LINE | `#363229` | rules and outlines |
| TEXT | `#f1eee6` | every ordinary word and figure |
| MUTED | `#b4afa4` | the line under a name, metadata, inactive tabs (director, 2026-11-25; was `#a39e93`) |
| FAINT | `#6e695f` | disabled only |
| GOOD / BAD | `#8cc49a` / `#e38b73` | a genuine state (form, injury, over the cap); never information, never decoration |
| ACCENT | red | the primary action when no club colour applies (main menu, Settings). Red is no longer the only primary fill (director, 2026-11-04): see 2.2 |
| Club colour | per club, `team_colour()` | atmosphere and the one primary action; see 2.2 |
| Role colours | DEF teal, MID green, RUCK gold, FWD red-orange | as ink only, in a fixed-width column; never a box |

Dark is the only appearance: light mode was removed (director, 2026-11-26).

### 2.2 Where colour goes

- **Atmosphere:** the club's colour as a wash (ClubDuel, MatchPoster, the match scoreboard), a
  gradient from the club colour to the page at the head of a screen, the guernsey stripes behind
  the title only (ClubBackdrop: full colour to 48, gone by 64; director, 2026-11-25), a 2 px club rule under a
  heading, the club's guernsey marker. Both clubs on match day. This is where "not boring" lives.
- **The primary action:** one button per screen, filled in the club colour (ACCENT when there is
  no club), white or near-black ink by luminance. Never two filled buttons on one screen.
  Director, 2026-11-04: the primary may be filled in club colour. Risk: a red club's fill can clash
  with BAD, so each club's fill needs a contrast check and a collision check against BAD before it ships.
  The check is `tests/run_contrast_tests.gd` (row V4), over every club and every Club Forge colour: the
  fill is 3:1 or more against the page and a panel, 4.5:1 under its label, and 25 or more (CIE76) from
  BAD. `UiKit.primary_fill` moves a club colour along its own hue just far enough to meet them.
- **Surfaces are one scale:** INK, BG, PANEL, PANEL_ALT, SURFACE, each lighter than the last
  (`UiKit.elevation()`). The same test holds every text token and club ink to 4.5:1 on every step.
- **Selection:** TEXT ink and a 2 px TEXT outline on the chosen option; MUTED ink and nothing
  else on the rest. Selection is never a fill and never the club colour, so a chosen option can
  never be mistaken for the thing to do next.
- **State:** GOOD and BAD only when the game is telling the truth about a state that changed.
- **Allegiance and sections (director, 2026-10-13; design bible, fourth pillar):** wherever a
  player or a club appears, his side is obvious at a glance: the club colour as a rule, a bar, a
  tint or the heading's ink, with the guernsey marker beside it for clubs whose colour is too dark
  for the page. Sections are set apart by weight, size and club colour, not by spacing alone. A
  screen whose text is all one colour and one weight fails review. A club colour that fails
  contrast is never used as ink, and a red club's colour is never placed where it could be read
  as BAD (it may fill the primary button, director 2026-11-04, once the collision check in the primary-action rule passes).
- **Bold:** headings, names and the one fact per block the coach should not miss. MUTED is for
  what he can safely skip, never for something he decides on.
- **Everything else:** TEXT, MUTED, PANEL.

### 2.3 Type

The face is ARD Signwriter (Regular, Bold, Display with its painted shade). The roles are the
only sizes a screen may use; literal sizes are a defect and a test fails them.

| Role | Size | Face | Use |
|---|---|---|---|
| TITLE | 24 | Display | the screen's title or its one big fact; shade on |
| HEADING | 18 | Bold | a section |
| NAME | 16 | Bold | a player or club leading a row; button text |
| BODY | 15 | Regular | sentences |
| SECONDARY | 14 | Regular, MUTED | the line under a name |
| FINE | 13 | Regular, MUTED | stamps and fine print only, never a fact the player decides on |
| RATING | 30 | Display | a rating as a figure |
| SCORE | 24 | Display | a match score |
| NUMBER | 22 | Display | a figure in a list row |

Small sizes: ARD Signwriter is a sign face and thins out under 14 px. ARD Regular stays for small
body text, no Barlow pairing and no A/B (director, 2026-11-04). SECONDARY is 14 and nothing the
player decides on is set in FINE. Nothing renders under 13 at Standard: `UiKit.px()` lifts any
smaller size to `MIN_TEXT` (director, 2026-11-25).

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

## 3. Components: the whole kit

What exists and when to use it. If the kit lacks something, the answer is usually typography or
a rule, not a new component.

| Component | Looks like | Use |
|---|---|---|
| Primary button | club-colour fill, bold NAME text | the one action; last in the column, where the thumb is |
| Secondary button | 1 px outline over a dark well, TEXT text, no shadow (director 2026-11-04, "Secondary buttons are outlines") | other actions; at most three visible |
| Danger button | BAD outline and text | release, delete, reset |
| Text action | bold TEXT, no surface (`UiKit.text_action`) | "Change", "Undo", "Skip to full time", "Assistant's report ›" beside a fact |
| Section link | a heading whose row is the way in: title left, "Season stats ›" MUTED right (`UiKit.section_link`) | a section that opens a whole screen |
| Choice (grid) | the chosen one a 2 px TEXT outline on the lifted surface; the rest outlined like a secondary button (`UiKit.choice_grid`) | plans, names, anything with long labels or more than five options |
| Choice (segmented) | one line of short words, the current one underlined (`UiKit.segmented`; `UiKit.strip` if it must scroll) | two to five short options: One ruck · Dual ruck, Composed · Fire them up · Calm them, finals weeks |
| Tabs | text with a 2 px underline under the current one, one row only (`UiKit.tab`) | sections of a screen; more than five means a picker |
| Picker | a flat INK field with a chevron | choosing one of many (a stat, a venue) |
| Editorial row | name in NAME, secondary line under it, figure at the right in NUMBER, 1 px rule | every list of people or clubs |
| Leaderboard row | rank, club marker, full name, club code, one Display figure | stats |
| Panel | PANEL surface, no border | real grouping only |
| Club marker | the club's guernsey, 22 px; code on the chest from 32 px | wherever a club is named in a row |
| Trait line | "Ball magnet · Big-game player" in SECONDARY, Hothead in BAD | a player's traits |
| Role tag | role code in its colour, fixed-width column | lists |
| Figure | Display cut, shade on | a score, a rating, a position ("9th") |
| Poster / duel | ClubDuel wash with both clubs | the hub hero, the match scoreboard, a final |
| Top bar | back glyph, TITLE centred, one right control | every screen below the hub |
| Nav bar | words on one INK bar under a 2 px rule in your club colour, no boxes (`UiKit.nav_bar`) | the hub's and the pre-season's foot |
| Sheet | PANEL over the screen, Done as the primary | settings, a player, a filter |

Banned: raised tiles, pills, chips, badges, progress bars for anything but a genuine progress,
decorative icon rows, stat boxes, cards inside cards, a tile grid used as navigation, two-row tab strips,
decorative dividers, any control whose only job is to look like a control.
Navigation icons are allowed (director, 2026-11-04): one icon with its word on each button of the
hub's navigation row. They are AI-assisted candidates; the session checks them itself and the director approves
or rejects each set.
Event-card stake chips are allowed (director, 2026-11-12, row 167): "Gain and Cost as chips (icon
and number, sentence on tap)"; the Cost row is now Consequence, 2026-12-02). Only on an event card's Gain and Consequence rows; the ban above stands everywhere else.
The press odds bar is a genuine split of the odds, like the match screen's team-stats split bars (Bible 2.106).

## 4. Screen templates

Every screen is one of these. A screen that is none of them is probably two screens.

### 4.1 Hub (home)
Order: the hero (match poster), the two or three facts that matter this week in BODY, the
decision (Pick the side, Play match), your standing (one Display figure and a line), one row of
four navigation buttons (icon and word) pinned at the foot. Settings in the top bar. Nothing else on the first
viewport. Quiet weeks look quiet.

### 4.2 List (people or clubs)
A title, one line of context, one row of tabs or a segmented filter, a search field when the
list is longer than a screen, then editorial rows. The name never truncates: it wraps to two lines
and the controls yield. Long-press for multi-select; tap for the sheet. On PC width the row gains
columns, never a second visual grammar.

### 4.3 Board (selection, shape)
The board first and biggest. Names on tokens must be readable at 390 px or the token shows a
number and the name goes in a line below the board. Controls after the board; the primary action
last.

### 4.4 Decision sheet (coach's break, contract, event)
What happened in two lines, the choice as a segmented control or at most three secondary buttons
each stating its upside, downside, size and odds in plain words (bible §4, director 2026-10-18),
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
