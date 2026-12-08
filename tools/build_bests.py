#!/usr/bin/env python3
"""
Build data/player_bests_2026.csv: every real 2026 player's best game for goals,
disposals, marks and tackles before the career starts, so the game can say a
career best for a man whose AFL games were played before the save (director,
2026-12-08: "Collect their real bests").

Source: each player's AFL Tables page (afltables.com/afl/stats/players/<L>/<slug>.html),
which lists every senior game he has played. The slug comes from
data/player_history_2026.csv (tools/build_history.py). Games to the end of the
data season (2026, finals included) count; the first game to reach a best keeps it.

Output columns: club,num,slug,games,goals,disposals,marks,tackles
  games   his senior games to the end of 2026
  a stat  "n:year:label", e.g. "9:2019:Round 21"; label "" when the round is not
          one the game names. Every player has a row, in the history file's order
          (two men can share a number); a man with no senior game, no page or a
          page that disagrees with the history file has games 0 and empty stats.

Usage
-----
    python3 tools/build_bests.py              # fetch (cached) and write
    python3 tools/build_bests.py --offline    # cache only, no network

Pages are cached in data/cache/ (git-ignored), one request per player with the
same polite wait as build_history.py. Stdlib only.
"""

from __future__ import annotations

import argparse
import csv
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATA = os.path.join(ROOT, "data")
HISTORY = os.path.join(DATA, "player_history_2026.csv")
OUT = os.path.join(DATA, "player_bests_2026.csv")
LAST_SEASON = 2026
sys.path.insert(0, os.path.join(ROOT, "tools"))

from build_history import fetch  # noqa: E402  (cached, patient fetch)

# AFL Tables column -> the game's statistic.
STATS = {"GL": "goals", "DI": "disposals", "MK": "marks", "TK": "tackles"}
FINALS = {"WF": "Wildcard Final", "QF": "Qualifying Final", "EF": "Elimination Final",
          "SF": "Semi Final", "PF": "Preliminary Final", "GF": "Grand Final"}

TABLE = re.compile(r"<th colspan=\"?\d+\"?[^>]*>([^<]*?) - (\d{4})</th></tr>\s*<tr[^>]*>(.*?)</tr>\s*</thead>"
                   r"\s*<tbody>(.*?)</tbody>", re.S)
CELL = re.compile(r"<t[dh][^>]*>(.*?)</t[dh]>", re.S)
ROW = re.compile(r"<tr[^>]*>(.*?)</tr>", re.S)


def _text(cell: str) -> str:
    return re.sub(r"<[^>]+>", "", cell).replace("&nbsp;", "").strip()


def round_label(rd: str) -> str | None:
    """The game's name for an AFL Tables round cell; None when it has none."""
    if rd.isdigit():
        return "Opening Round" if rd == "0" else "Round %d" % int(rd)
    return FINALS.get(rd)


def parse_games(body: str) -> list[dict]:
    """Every senior game on a player page, oldest first: {year, rd, <stat>: n}."""
    out = []
    for _team, year, head, rows in TABLE.findall(body):
        cols = [_text(c) for c in CELL.findall(head)]
        if "Rd" not in cols or any(k not in cols for k in STATS):
            continue
        for row in ROW.findall(rows):
            cells = [_text(c) for c in CELL.findall(row)]
            if len(cells) != len(cols):
                continue
            game = {"year": int(year), "rd": cells[cols.index("Rd")]}
            for k, stat in STATS.items():
                v = cells[cols.index(k)]
                game[stat] = int(v) if v.isdigit() else 0
            out.append(game)
    return out


def bests(games: list[dict]) -> dict:
    """stat -> (n, year, label) over the games, the first to reach it kept."""
    out = {}
    for stat in STATS.values():
        top = None
        for g in games:
            if top is None or g[stat] > top[stat]:
                top = g
        out[stat] = (top[stat], top["year"], round_label(top["rd"]) or "")
    return out


def main() -> int:
    ap = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    ap.add_argument("--offline", action="store_true", help="cache only, no network")
    args = ap.parse_args()

    with open(HISTORY, newline="", encoding="utf-8") as fh:
        hist = list(csv.DictReader(fh))
    out_rows = []
    missing, odd_rounds, short = [], set(), []
    for i, h in enumerate(hist):
        slug = h["slug"].strip()
        row = {"club": h["club"], "num": h["num"], "slug": slug, "games": 0}
        row.update({stat: "" for stat in STATS.values()})
        out_rows.append(row)
        if not slug:
            # No page linked. A man with senior games on file needs one, or he gets no bests.
            if h["career"] not in ("", "?"):
                short.append("%s %s: no page linked, history has games" % (h["club"], h["num"]))
            continue
        body = fetch("https://afltables.com/afl/stats/players/%s/%s.html" % (slug[0], slug),
                     "player_%s.html" % slug, args.offline)
        if body is None:
            missing.append(slug)
            continue
        games = [g for g in parse_games(body) if g["year"] <= LAST_SEASON]
        for g in games:
            if round_label(g["rd"]) is None:
                odd_rounds.add(g["rd"])
        # The history file's games to 2025 must be on the page too, or the page
        # is another man's or a table went unread.
        known = sum(int(s.split(":")[3]) for s in h["career"].split(";") if s and s != "?")
        to_2025 = sum(1 for g in games if g["year"] < LAST_SEASON)
        if h["career"] != "?" and to_2025 != known:
            short.append("%s: page %d, history %d" % (slug, to_2025, known))
            continue
        if not games:
            continue
        b = bests(games)
        row["games"] = len(games)
        for stat in STATS.values():
            row[stat] = "%d:%d:%s" % b[stat]
        if (i + 1) % 50 == 0:
            print("  %d of %d" % (i + 1, len(hist)), file=sys.stderr, flush=True)

    # A run with a page missing never replaces a good file.
    if not missing:
        with open(OUT, "w", newline="\n", encoding="utf-8") as fh:
            w = csv.DictWriter(fh, fieldnames=["club", "num", "slug", "games"] + list(STATS.values()),
                               lineterminator="\n")
            w.writeheader()
            w.writerows(out_rows)
    print("players %d, with games %d, pages missing %d, games not matching history %d%s"
          % (len(hist), sum(1 for r in out_rows if r["games"]), len(missing), len(short),
             "; file NOT written" if missing else ""))
    for line in missing:
        print("  missing: " + line)
    for line in short:
        print("  " + line)
    if odd_rounds:
        print("  rounds with no name (best says the year only): " + ", ".join(sorted(odd_rounds)))
    return 1 if missing or short else 0


if __name__ == "__main__":
    sys.exit(main())
