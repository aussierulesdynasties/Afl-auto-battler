#!/usr/bin/env python3
"""Build data/kickoff_by_venue.json: how often each AFL ground hosted a day, twilight or
night match in 2026, for the match scenes' time of day (scripts/ui/match/VignetteKickoff.gd).
Looks only: the simulation never reads it.

Source: data/raw/fixtures_2026.json (Squiggle, every 2026 match with its local start time).
A start before 16:00 local is a day match, 16:00 to 17:59 twilight, 18:00 or later night.
Squiggle's venue names are mapped to the keys of data/grounds.json; a ground that is not
in grounds.json keeps its Squiggle name. A ground with fewer than MIN_GAMES matches is
listed with its count but the game uses the league-wide share for it.

Grounds the AFL has left (Legacy mode's 1990s: Waverley Park, Victoria Park, Princes Park...)
take their shares from data/raw/fixtures_1990s.json (Squiggle, 1990-1999), by the same
rule, under their keys in data/grounds.json. A ground already in the 2026 table keeps its
2026 share.

    python tools/visual/build_kickoff_shares.py            # rewrite the file
    python tools/visual/build_kickoff_shares.py --check    # exit 1 if the file is stale
"""
import json
import sys
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SRC = ROOT / "data" / "raw" / "fixtures_2026.json"
OLD = ROOT / "data" / "raw" / "fixtures_1990s.json"
OUT = ROOT / "data" / "kickoff_by_venue.json"
SLOTS = ["day", "twilight", "night"]
MIN_GAMES = 6
NAMES = {
    "M.C.G.": "MCG",
    "Docklands": "Marvel Stadium",
    "Perth Stadium": "Optus Stadium",
    "S.C.G.": "SCG",
    "Gabba": "The Gabba",
    "Kardinia Park": "GMHBA Stadium",
    "Carrara": "People First Stadium",
    "Sydney Showground": "Engie Stadium",
    # The 1990s grounds, under data/grounds.json's keys (GameDB.GROUND_KEYS).
    "Princes Park": "Ikon Park",
    "Western Oval": "Whitten Oval",
    "Subiaco": "Subiaco Oval",
    "W.A.C.A.": "WACA",
}


def slot_of(localtime: str) -> str:
    hour = int(localtime[11:13])
    if hour < 16:
        return "day"
    return "twilight" if hour < 18 else "night"


# The director's five times of day (2026-11-30: "morning, early afternoon, mid afternoon, dusk/twilight, night" at every
# ground): a day match splits by its start, before 13:00 morning (the AFL's earliest starts, 12:00-12:45; drawn as a
# morning game, Oval3DSunClock.KICKOFF), 13:00-14:59 early afternoon, 15:00-15:59 mid afternoon.
DAY_TIMES = ["morning", "early_afternoon", "mid_afternoon"]


def day_time_of(localtime: str) -> str:
    hour = int(localtime[11:13])
    return "morning" if hour < 13 else "early_afternoon" if hour < 15 else "mid_afternoon"


def shares(counts: Counter) -> dict:
    n = sum(counts[s] for s in SLOTS)
    out = {s: round(counts[s] / n, 3) for s in SLOTS}
    d = sum(counts[t] for t in DAY_TIMES)
    if d > 0:
        out["day_times"] = {t: round(counts[t] / d, 3) for t in DAY_TIMES}
    out["games"] = n
    return out


def build() -> dict:
    games = json.loads(SRC.read_text(encoding="utf-8"))["games"]
    by_venue = defaultdict(Counter)
    league = Counter()
    for g in games:
        s = slot_of(g["localtime"])
        by_venue[NAMES.get(g["venue"], g["venue"])][s] += 1
        league[s] += 1
        if s == "day":
            t = day_time_of(g["localtime"])
            by_venue[NAMES.get(g["venue"], g["venue"])][t] += 1
            league[t] += 1
    old = defaultdict(Counter)
    for g in json.loads(OLD.read_text(encoding="utf-8"))["games"]:
        s = slot_of(g["date"])
        old[NAMES.get(g["venue"], g["venue"])][s] += 1
        if s == "day":
            old[NAMES.get(g["venue"], g["venue"])][day_time_of(g["date"])] += 1
    for v, c in old.items():
        if v not in by_venue:
            by_venue[v] = c
    venues = {v: shares(c) for v, c in sorted(by_venue.items())}
    return {
        "_about": "Share of 2026 AFL matches at each ground that started by day (before 16:00 local), "
                  "at twilight (16:00 to 17:59) or at night (18:00 on), and its day matches' split into morning (before 13:00), "
                  "early afternoon (13:00 to 14:59) and mid afternoon (15:00 on), from data/raw/fixtures_2026.json "
                  "(Squiggle); a ground the AFL has left, its 1990-1999 matches (data/raw/fixtures_1990s.json). Built by tools/visual/build_kickoff_shares.py; do not edit by hand. Looks "
                  "only: the match scenes pick their sky from it and the simulation never reads it.",
        "min_games": MIN_GAMES,
        "default": shares(league),
        "venues": venues,
    }


def main() -> int:
    text = json.dumps(build(), indent=1) + "\n"
    if "--check" in sys.argv:
        if not OUT.exists() or OUT.read_text(encoding="utf-8") != text:
            print("data/kickoff_by_venue.json is stale: run tools/visual/build_kickoff_shares.py")
            return 1
        return 0
    OUT.write_text(text, encoding="utf-8", newline="\n")
    print("wrote", OUT)
    return 0


if __name__ == "__main__":
    sys.exit(main())
