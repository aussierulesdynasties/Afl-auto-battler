"""Screen source rules, moved from the Godot suites on 2026-11-12, rule for rule:

- font-size-one-place  (text_size _test_one_place): only UiKit sets a font size on a control.
- colour-cue           (text_size _test_colour_has_words): where only GOOD/BAD colour would carry
                        a state, a word, mark or number says it too (P-10); each line is listed.
- type-role            (career_ui _test_type_roles): every literal text size is a UiKit role.
- raw-club-ink         (matchday _test_club_ink_all, part 2): no screen paints a name label in a
                        raw club ink (UiKit.club_name_colour).
- green-decoration     (test_matchday _test_no_green_decoration): green is a state, not an accent.
"""
import re

from common import Finding, gd_const_ints, gd_files, is_comment, read

UIKIT = "scripts/ui/UiKit.gd"


def check_font_size_one_place(root):
    """Only UiKit sets a font size on a control; everything else asks it, so the text size
    reaches every word."""
    files = gd_files(root, "scripts")
    out = []
    if len(files) <= 50:
        out.append(Finding("scripts", 0, "font-size-one-place", "the scripts are not all read (%d)" % len(files)))
    for path in files:
        if path.endswith("/ui/UiKit.gd"):
            continue
        for n, line in enumerate(read(root, path).split("\n"), 1):
            if "add_theme_font_size_override" in line:
                out.append(Finding(path, n, "font-size-one-place",
                                   "a font size set outside UiKit: ask UiKit for the size (UiKit.set_font_size) instead"))
    return out


## Where only GOOD/BAD (or win/loss) colour would carry a state, a word, mark or number says it
## too (P-10). Each such line in the screens names its second cue here: [part of the line, the
## cue that says the same thing, how many lines it is on]. The count pins each part to its
## lines, so a new line that happens to contain one still has to be read and counted.
COLOUR_CUES = {
    "ChemistryMeter.gd": [["UiKit.BAD if points > 0 else UiKit.TEXT", "the words beside the figure say it is worse", 1]],
    "CultureSection.gd": [["(UiKit.GOOD if up else UiKit.BAD)", "the arrow points up or down and the words beside it say rose or fell", 1]],
    "DealParts.gd": [["return UiKit.GOOD if yes else UiKit.BAD", "the mark beside their answer, which says it in words", 1]],
    "DepartmentMoney.gd": [
        ["return UiKit.BAD", "the tax's block and dot sit beside its row, which says Tax and the amount", 1],
        ["l.name == \"BudgetFine\"", "the mark beside the line that says what we were fined", 2]],
    "BenchDrawer.gd": [["UiKit.BAD if mark == PlayerMarks.HURT", "the line under the name says Injured: ... or Tired: ..., beside his mark", 1]],
    "PreSeasonScene.gd": [["UiKit.TEXT if ok else UiKit.BAD", "the medical panel line says cleared / not cleared", 1]],
    "CaptaincySheet.gd": [["UiKit.BAD if changed", "why the change isn't allowed, in words", 1]],
    "EventCardView.gd": [
        ["UiKit.GOOD if str(c.get(\"kind\", \"gain\")) == \"gain\" else UiKit.BAD", "the chip sits under its column's word, Gain or Consequence, and its tip says it in words", 1],
        ["UiKit.BAD if kind == \"cost\"", "the column's own heading: Consequence or Gain", 1]],
    "ClubPage.gd": [["UiKit.GOOD if us > them", "Won / Lost / Drew", 1]],
    "StateHubScene.gd": [["UiKit.GOOD if bool(h[\"met\"]) else UiKit.BAD", "the line says Goal met. / Goal missed: ... in words", 1]],
    "FullTimeMotion.gd": [["margin_colour(up)", "the ladder line says Up / Down in words", 1]],
    "MergerCutScene.gd": [
        ["UiKit.BAD if marked", "a line is drawn through his name and his button says Keep", 1],
    ],
    "CoachParts.gd": [
        ["return UiKit.BAD", "the word beside it: Ready to walk", 1],
        ["UiKit.GOOD if v >= Council.LOYAL_LINE", "the word beside it: Loyal to you", 1]],
    "CoachingScene.gd": [
        ["\"WinLine\", \"up\", UiKit.GOOD", "the headings: How we win / How we get beaten", 1],
        ["\"hot\", \"up\", UiKit.GOOD", "the headings: In good form / In poor form", 1],
        ["UiKit.TEXT if room >= 0 else UiKit.BAD", "under the cap / over the cap", 1],
        ["UiKit.GOOD if at >= 3", "the job security word itself", 1],
        ["UiKit.BAD if Presidents.at_risk", "the sentence itself: He's turned on you", 1]],
    "InnerCircleScene.gd": [
        ["return UiKit.GOOD if shown", "an opinion: its word stands beside the name (Trusts you, Wary of you)", 1],
        ["return UiKit.GOOD if state", "an ambition: its line says He got it or It has gone sour", 1],
        ["str(g[\"word\"])", "a group: the words are Want an answer, Knocked back or Final word", 1]],
    "StaffScene.gd": [["\"Broken_\", UiKit.BAD]", "the line says You broke a promise to him", 1]],
    "DraftScene.gd": [
        ["Traits.is_bad(str(t))", "the weakness mark", 1],
        ["\"On our list\"", "On our list, pick N", 1],
        ["int(st[\"short\"]) > 0", "the need word (short of ...)", 1],
        ["UiKit.BAD if short > 0", "the need word (short of ...)", 1],
        ["UiKit.BAD if _draft.is_user_turn()", "the line says why he can't be picked", 1],
        ["UiKit.BAD if before_draft", "the line says why he can't be picked", 1],
        ["_draft.is_valid()", "the status line in words", 1]],
    "PlayerCondition.gd": [
        ["fat_c := UiKit.BAD", "the fatigue word beside the number (Workload.label)", 1],
        ["mor_c := UiKit.BAD", "the morale word beside the number (ClubLife.mood)", 1],
        ["form_c = UiKit.GOOD", "the form number beside the season's number", 1],
        ["form_c = UiKit.BAD", "the form number beside the season's number", 1]],
    "ClubForgeScene.gd": [["UiKit.GOOD if side == \"strengths\"", "the key says Strength or Weakness and is ticked", 1]],
    "DraftSpotsSheet.gd": [
        ["str(line[2]) == \"bad\"", "the line says who will pass", 1],
        ["UiKit.BAD if passes", "will pass / has a spot, under the figure", 1]],
    "DraftTradeSheet.gd": [["UiKit.GOOD if yes and not empty", "the club's answer in words, over the gauge's Says yes", 1]],
    "HubScene.gd": [
        ["UiKit.BAD if v.get_child_count() == 0", "the line says where the board stands and what it wants", 1],
        ["UiKit.TEXT if ok else UiKit.BAD", "the medical panel line says cleared / not cleared", 1],
        ["\"You have retired\" if retired", "You have retired / You have been sacked", 1],
        ["UiKit.BAD if hurt", "the note names the injury", 2],
        ["UiKit.GOOD if done", "Done / To do", 1],
        ["later >= now + 0.5", "Team rating and In three years, two figures side by side", 1],
        ["return UiKit.GOOD", "the form line's words", 1],
        ["return UiKit.BAD", "the form line's words", 1],
        ["margin_colour(won)", "Won by / Lost by / Drew", 2],
        ["UiKit.GOOD if won else UiKit.BAD", "Challenge won / lost; Cleared or the ban in words", 2]],
    "ListScene.gd": [
        ["concussion_text(p), UiKit.BAD", "the concussion in words", 1],
        ["\"Out %s\"", "Out N weeks", 1],
        ["\"Unhappy\"", "Unhappy", 1]],
    "MatchScene.gd": [
        ["UiKit.TEXT if ok else UiKit.BAD", "the medical panel line says cleared / not cleared", 1],
        ["margin_colour(worth > 0.0)", "the signed +/- points", 1],
        ["bool(f[2])", "the legs word", 1]],
    "OffseasonScene.gd": [
        ["UiKit.BAD if believed < 1.0", "the line says he half believes the promise, or that it means more to him", 1],["UiKit.GOOD if points > 0 else UiKit.BAD)", "the points beside the words say up or down", 1],
        ["var ink: Color = UiKit.GOOD if side > 0 else (UiKit.BAD if side < 0 else UiKit.label_ink())", "the words beside the bar say his opinion and whether his players cost more or less", 1],
        
        ["room >= 0 else UiKit.BAD", "cap room / over the cap by", 1],
        ["UiKit.BAD if over", "cap room / over the cap", 2],
        ["UiKit.BAD if room < 0", "cap room / over the cap", 1],
        ["UiKit.BAD if bad", "the mark beside the line that says breach", 1],
        ["[insult, UiKit.BAD]", "the mark beside the line that says what would insult him", 1],
        ["UiKit.GOOD if yes else UiKit.TEXT", "the club's answer in words", 1],
        ["talk[\"stays\"]", "his reason in words", 1],
        ["return [\"Going around again\"", "the row says Going around again", 1],
        ["return [\"Re-signed\"", "the row says Re-signed", 1],
        ["return [\"Talks broke down\"", "the row says Talks broke down", 1],
        ["over <= 0 else UiKit.BAD", "none, over the cap", 1]],
    "OptionsSheet.gd": [["UiKit.BAD if bad", "the status line in words", 1]],
    "PlayerSheet.gd": [
        ["weeks > 0", "Out for N weeks", 1],
        ["return UiKit.GOOD", "the rating's number", 1],
        ["return UiKit.BAD", "the rating's number", 1],
        ["Contracts.REFUSE_BELOW", "the words over the bar say what he thinks, and its mark is where he starts to refuse", 1],
        ["ink = UiKit.GOOD", "the ambition's status says He got it in words", 1],
        ["ink = UiKit.BAD", "the ambition's status says It has gone sour in words", 1]],
    "PressScene.gd": [
        ["chance if well else 100 - chance", "a tick or a cross stands before each figure", 1],
        ["return [\"development\" if more", "more or less in the words, beside a line going up or down", 1],
        ["return [what, UiKit.GOOD if up", "+ or - in the words, beside a thumb up or down", 1],
        ["UiKit.GOOD if k == 0", "each part of the bar has its marked figure under it", 1],
        ["ink = UiKit.GOOD if up", "a thumb up or down, and what it moved from and to", 2]],
    "SeasonReviewScene.gd": [
        ["UiKit.LINE if last.is_empty()", "Goal met: / Goal missed:, with a tick or a cross", 1],
        ["middle - tall if m > 0.0", "a win stands up from the line, a loss hangs down", 1],
        ["UiKit.GOOD if _step >= 3", "the word beside it and how many steps are filled", 1]],
    "StatsCoach.gd": [["UiKit.GOOD if _met", "a tick for met, a cross for missed", 2]],
    "StatsFixture.gd": [
        ["UiKit.MUTED if mine == the", "the block points up for a win and down for a loss", 1],
        ["ink = UiKit.TEXT if by == 0", "the word itself: Won, Lost or Drew", 1]],
    "TeamBuilder.gd": [
        ["_key_words([[key[1][0]", "the line is the key's own words: Carrying a load / Needs a break, Above season / Below season", 1],
        ["and said == \"0\"", "the figure itself, 0, and the key on the ground: 0 is fresh", 1],
        ["UiKit.BAD if cold", "his Form figure itself, and the key on the ground: Rating a game / Below season", 1],
        ["start_note != \"\"", "the note in words", 1],
        ["UiKit.GOOD if fresh", "the word Fresh after the 0", 1],
        ["fill.color = UiKit.BAD", "his Form figure beside the bar, well below his season's (director, 2026-11-25)", 1]],
    "TrainingReportSheet.gd": [["UiKit.GOOD if now > was else UiKit.BAD", "the signed change, +2 or -1", 1]],
    "TrainingScene.gd": [
        ["rise.size() > 0", "the rise mark and its words", 2],
        ["Traits.is_bad(trait_keys[0])", "the weakness mark", 1],
        ["\"Injured %d wk%s\"", "Injured N wks", 1]],
    "TraitLink.gd": [["Traits.is_bad(key)", "the sheet says Weakness", 1]],
    "UiKit.gd": [
        ["BAD if danger", "the button's words", 1],
        ["BAD if Traits.is_bad(key)", "the weakness mark (dna_label)", 1],
        ["func margin_colour(", "callers write Won by / Lost by", 1],
        ["GOOD if win else BAD", "callers write Won by / Lost by", 1],
        ["return GOOD", "the marker itself says Gain", 1],
        ["return BAD", "the marker itself says Consequence or Cost", 1]],
    "UiParts.gd": [
        ["UiKit.GOOD if risen", "the rise mark before the figure", 1],
        ["UiKit.GOOD if good", "the letter in the square: W, L or D", 1]],
    "WeekPreview.gd": [
        ["UiKit.BAD if bad", "the note in words", 2]],
}
## A colour chosen by a state: "GOOD if", "else BAD", "return GOOD", "= BAD", a margin colour,
## or handed back beside its words as [text, GOOD].
COLOUR_ONLY = re.compile(r"\b(GOOD|BAD)\s+if\b|\belse\s+(UiKit\.)?(GOOD|BAD)\b|margin_colour\(|return\s+(UiKit\.)?(GOOD|BAD)\b"
                         r"|=\s*(UiKit\.)?(GOOD|BAD)\s*$|\b(GOOD|BAD)\s*\]")


def check_colour_cues(root, cues=None):
    cues = COLOUR_CUES if cues is None else cues
    out = []
    counted = {}
    found = 0
    for path in gd_files(root, "scripts/ui"):
        file = path.rsplit("/", 1)[-1]
        for n, line in enumerate(read(root, path).split("\n"), 1):
            if is_comment(line) or not COLOUR_ONLY.search(line):
                continue
            found += 1
            for cue in cues.get(file, []):
                if cue[0] in line:
                    counted[(file, cue[0])] = counted.get((file, cue[0]), 0) + 1
                    break
            else:
                out.append(Finding(path, n, "colour-cue",
                                   "a state shown by colour alone: add its word or mark, then list the line in "
                                   "COLOUR_CUES (tools/lint/screens.py): %s" % line.strip()))
    if found <= 30:
        out.append(Finding("scripts/ui", 0, "colour-cue", "the screens' state colours are not all read (%d)" % found))
    for file in cues:
        for cue in cues[file]:
            n = counted.get((file, cue[0]), 0)
            if n != cue[2]:
                out.append(Finding("scripts/ui/" + file, 0, "colour-cue",
                                   "%s is on %d lines, listed for %d in COLOUR_CUES: read each line, then fix its "
                                   "count or drop it" % (cue[0], n, cue[2])))
    return out


TEXT_CALL = re.compile(r"UiKit\.(lbl|line|ellipsis|figure|heading|btn|name_label|set_font_size)\(")
SIZE_ARG = re.compile(r"[,(]\s*(\d{1,2})\s*[,)]")
SIZE_OVERRIDE = re.compile(r'font_size", (\d{1,2})')


def check_type_roles(root):
    """Type roles (docs/VISUAL_STYLE_GUIDE.md §2.3): a screen never sets a font size that is not
    one of UiKit's roles (UiKit.SIZES)."""
    sizes = gd_const_ints(read(root, UIKIT), "SIZES")
    files = gd_files(root, "scripts/ui")
    out = []
    if len(files) <= 20:
        out.append(Finding("scripts/ui", 0, "type-role", "the type-role check did not see the screens (%d files)" % len(files)))
    for path in files:
        if path.endswith("UiKit.gd"):
            continue
        for n, line in enumerate(read(root, path).split("\n"), 1):
            if is_comment(line):
                continue
            hits = []
            if TEXT_CALL.search(line):
                hits += [int(m.group(1)) for m in SIZE_ARG.finditer(line)]
            hits += [int(m.group(1)) for m in SIZE_OVERRIDE.finditer(line)]
            for h in hits:
                if h >= 6 and h not in sizes:
                    out.append(Finding(path, n, "type-role", "text size %d is not a UiKit role (UiKit.SIZES: %s)"
                                       % (h, ", ".join(str(s) for s in sizes))))
    return out


def check_raw_club_ink(root):
    """No screen script hands a raw club ink to a name label or its font colour (found
    2026-10-18: a Melbourne name read as the primary-action red)."""
    out = []
    for path in gd_files(root, "scripts/ui"):
        for n, ln in enumerate(read(root, path).split("\n"), 1):
            t = ln.strip()
            if t.startswith("#"):
                continue
            if (("lbl(" in t or "line(" in t or "ellipsis(" in t or "font_color" in t)
                    and ("UiKit.club_ink(" in t or "UiKit.club_ink_second(" in t)
                    and "club_name_colour(" not in t):
                out.append(Finding(path, n, "raw-club-ink",
                                   "a name label painted in a raw club ink: wrap it in UiKit.club_name_colour(...)"))
    return out


def check_green_decoration(root):
    """Green is a state (won, met, rising), not the game's accent: no screen paints a selection
    or a highlight with a green surface (#263025). Top-level scripts/ui only, as the suite read."""
    out = []
    for path in gd_files(root, "scripts/ui", recursive=False):
        text = read(root, path)
        for n, ln in enumerate(text.split("\n"), 1):
            if "263025" in ln:
                out.append(Finding(path, n, "green-decoration", "a green highlight surface (263025) in the UI"))
    return out


CHECKS = [check_font_size_one_place, check_colour_cues, check_type_roles, check_raw_club_ink, check_green_decoration]
