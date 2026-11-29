#!/usr/bin/env python3
"""
Production Football DNA inputs for the 2026 start (director, master sign-off on
#2344, 2026-11-29): each listed player's real 2026 numbers a game, which
Accumulator, Line-breaker and Rebounding defender read in the first season
(FootballDNA.gd). From the second season the game reads its own stats.

  data/football_dna_2026.csv   club, first, last, games, possessions,
                               metres_gained, bounces, rebound50s

A player is found in the Wheelo 2026 season by Matcher (club, then full name
with the nickname table and middle initials dropped: "Bailey J. Williams",
"de Goey", "Leo"/"Leonardo" Lombard, "Harry"/"Harrison" Petty, "Will"/"William"
Edwards), and his Champion Data row by the same PlayerId. A player with fewer
than MIN_GAMES games has no row: his production DNA waits for a season.

Stdlib only. Run: python3 tools/wheelo/football_dna.py
"""
from __future__ import annotations

import csv
import json
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import wheelo as W  # noqa: E402

STATS_JSON = os.path.join(ROOT, "docs", "research", "wheelo", "afl_player_stats_2026.json")
OUT = os.path.join(ROOT, "data", "football_dna_2026.csv")
# The same games a production DNA needs from the game's own seasons (sign-off
# Part 4: "requiring 8+ games played that season").
MIN_GAMES = 8
FIELDS = ["club", "first", "last", "games", "possessions", "metres_gained", "bounces", "rebound50s"]


def _lists():
    """Every listed player of the 2026 start: (club, first, last)."""
    out = []
    with open(os.path.join(ROOT, "data", "players_2026.csv"), newline="") as f:
        for r in csv.DictReader(f):
            out.append((r["club"], r["first"], r["last"]))
    with open(os.path.join(ROOT, "data", "list_additions_2026.csv"), newline="") as f:
        for r in csv.DictReader(f):
            out.append((r["club"], r["first"], r["last"]))
    return out


def build():
    data = json.load(open(STATS_JSON))["Data"]
    by_id = {data["PlayerId"][i]: i for i in range(len(data["PlayerId"]))}
    m = W.Matcher(2026)
    rows, missed = [], []
    for club, first, last in _lists():
        r = m.find(first, last, club)
        if r is None:
            continue
        i = by_id.get(r.get("PlayerId"))
        if i is None:
            missed.append("%s %s (%s)" % (first, last, club))
            continue
        games = float(data["Matches"][i] or 0)
        if games < MIN_GAMES:
            continue
        rows.append({"club": club, "first": first, "last": last, "games": int(games),
                     "possessions": round(float(data["TotalPossessions"][i] or 0), 2),
                     "metres_gained": round(float(data["MetresGained"][i] or 0), 1),
                     "bounces": round(float(data["Bounces"][i] or 0), 2),
                     "rebound50s": round(float(data["Rebound50s"][i] or 0), 2)})
    return rows, missed


def main():
    rows, missed = build()
    with open(OUT, "w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=FIELDS, lineterminator="\n")
        w.writeheader()
        w.writerows(rows)
    print("wrote %s: %d players" % (os.path.relpath(OUT, ROOT), len(rows)))
    if missed:
        print("in Wheelo but not in the Champion Data file:", "; ".join(missed))


if __name__ == "__main__":
    main()
