"""Boundary rules: what may never reach the sim or the state, and two export settings. Moved
from the Godot suites on 2026-11-12, rule for rule (each names the suite it came from).
"""
import os
import subprocess

from common import Finding, gd_files, read

# [rule, files (or a folder walk), banned substrings, why]. A walk is ("dir", recursive).
BANNED = [
    ("no-coach-effects", ["scripts/sim/Prospects.gd", "scripts/sim/MatchSim.gd", "scripts/sim/ClubLife.gd",
                          "scripts/sim/Potential.gd", "scripts/sim/Season.gd"],
     ["Coaches.", "GameState.coaches", "club_staff("],
     "development, matches and morale do not read coaches yet (from test_coaches _test_no_effects_yet)"),
    ("no-family-in-sim", [("scripts/sim", False), ("scripts/state", False)], ["PlayerRelations"],
     "no simulation or state script reads family ties (from family _test_relations)"),
    ("no-culture-sheet", [("scripts", True)], ["CultureSheet"],
     "nothing in the game opens the old Culture sheet (from roles _test_culture_ui_tests)"),
    ("old-club-lines-presentation", ["scripts/sim/MatchSim.gd"], ["OldClubLines", "old_club_lines"],
     "old club lines are presentation only: the match never reads them (from matchup _test_old_club_rules)"),
]

# Files a rule leaves out, each with its ruling. Bonds.gd reads family ties to make family bonds,
# whose fallout reaches opinion: the owner's relationship brief (2026-11-26) asks for family
# bonds by name and supersedes the bio-only ruling (2026-10-13). MatchSim still never reads them.
# FamilyTies.gd asks whether a real player's own family is known, so that it makes up no brother for him
# (owner, 2026-12-31).
EXEMPT = {"no-family-in-sim": ["scripts/sim/Bonds.gd", "scripts/sim/FamilyTies.gd"]}

PRESETS = "export_presets.cfg"
# [rule, must contain, must not contain, why]
PRESET_LINES = [
    ("web-keyboard", "html/experimental_virtual_keyboard=true", "html/experimental_virtual_keyboard=false",
     "the web export has the phone keyboard switched on (godotengine/godot#99602; from keyboard _test_preset)"),
    ("android-backup", "user_data_backup/allow=true", None,
     "the Android export turns on the system's own backup of the save (from career_ui _test_menu_and_career)"),
]


def _files(root, spec):
    out = []
    for s in spec:
        if isinstance(s, tuple):
            out += gd_files(root, s[0], recursive=s[1])
        else:
            out.append(s)
    return out


def check(root, banned=None):
    out = []
    for rule, spec, words, why in (BANNED if banned is None else banned):
        for path in _files(root, spec):
            if path.replace(os.sep, "/") in EXEMPT.get(rule, []):
                continue
            text = read(root, path)
            if not text:
                out.append(Finding(path, 0, rule, "file not found or empty: update tools/lint/boundaries.py"))
                continue
            for n, line in enumerate(text.split("\n"), 1):
                for w in words:
                    if w in line:
                        out.append(Finding(path, n, rule, "%s: names %s" % (why, w)))
    return out


def check_presets(root):
    text = read(root, PRESETS)
    out = []
    for rule, need, never, why in PRESET_LINES:
        if need not in text:
            # Point at the key's line when it is there with another value.
            at = text.find(need.split("=")[0] + "=")
            out.append(Finding(PRESETS, text.count("\n", 0, at) + 1 if at >= 0 else 0, rule,
                               "missing %s: %s" % (need, why)))
        if never and never in text:
            out.append(Finding(PRESETS, text.count("\n", 0, text.find(never)) + 1, rule, "%s is set: %s" % (never, why)))
    return out


# Folders Godot never imports: their .gdignore stops the editor writing *.import sidecars there,
# which conflicted in merges with no meaning (9 at once in #1330's merge of main, 2026-11-11).
NO_IMPORT = ["captures", "docs"]


def _tracked(root, folder):
    """Files under folder: the tracked ones in a git checkout, else every file on disk."""
    r = subprocess.run(["git", "ls-files", "--", folder], cwd=root, capture_output=True, text=True)
    if r.returncode == 0 and os.path.exists(os.path.join(root, ".git")):
        return [f for f in r.stdout.split("\n") if f]
    out = []
    for dirpath, _dirs, files in os.walk(os.path.join(root, folder)):
        out += [os.path.relpath(os.path.join(dirpath, f), root).replace(os.sep, "/") for f in files]
    return out


def check_no_import_sidecars(root):
    out = []
    for folder in NO_IMPORT:
        if not os.path.isdir(os.path.join(root, folder)):
            continue
        if not os.path.isfile(os.path.join(root, folder, ".gdignore")):
            out.append(Finding(folder + "/.gdignore", 0, "no-import-sidecars",
                               "missing: Godot would import %s/ and write .import files there" % folder))
        for f in sorted(_tracked(root, folder)):
            if f.endswith(".import"):
                out.append(Finding(f, 0, "no-import-sidecars",
                                   "a Godot import sidecar under %s/: git rm --cached it (.gitignore keeps it out)" % folder))
    return out


def _gdignored(root, path):
    d = os.path.dirname(path)
    while d:
        if os.path.isfile(os.path.join(root, d, ".gdignore")):
            return True
        d = os.path.dirname(d)
    return False


def check_csv_kept(root):
    """Every game CSV is kept as a plain file. Without importer="keep" Godot imports a CSV as a
    translation: the export then leaves the CSV out (the game reads it with FileAccess), and the
    threaded translation import crashed the CI editor import (signal 11, 2026-11-14)."""
    out = []
    for f in sorted(_tracked(root, ".")):
        if not f.endswith(".csv") or _gdignored(root, f):
            continue
        side = os.path.join(root, f + ".import")
        if not os.path.isfile(side):
            out.append(Finding(f, 0, "csv-kept", "no .import sidecar: add one with importer=\"keep\" (copy any data/legacy one)"))
        elif 'importer="keep"' not in read(root, f + ".import"):
            out.append(Finding(f + ".import", 0, "csv-kept", "a CSV sidecar must say importer=\"keep\", not a translation"))
    return out


CHECKS = [check, check_presets, check_no_import_sidecars]
