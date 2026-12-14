"""
The steps the 2026 start's ratings take after attributes.py's recipes, in the
order the game takes them (docs/RATING_REBUILD.md §2, "The 2026 start's own
steps"). Only the 2026 start has them: the past starts are the recipes alone.

  1  Three seasons Each skill but Speed is his own over 2024-26 (director, 12
                   and 14 Dec 2026): his skills as the recipes rate each
                   season, one of under 6 games left out (unless he has no
                   other), each season weighed 2026 half, 2025 0.3, 2024 0.2,
                   times its games out of 22 (Durability, the games he
                   played, on those shares alone, short seasons too). Kicking and Handballing are, each season, 60% the
                   recipe and 40% his kicks or handballs a game (5+ games),
                   the league's 98th percentile reading 92 (1 Dec). A player
                   with no season in 2024-26 keeps his last one.
  2  Old spread    Marking, Endurance and Work Rate keep the new order of the
                   players and the 30 Nov file's spread of values
                   (start_2026/spread_30nov.csv), on a 1-92 scale. A Speed
                   over 70 keeps 22/28 of what is over 70.
  3  Roles         start_2026/roles.csv: the players not rated at Wheelo's
                   position (and a second line set with it), with whose call
                   it was; the 14 Wings (director, 12 Dec 2026).
  4  Picks         start_2026/picks.csv: the director's own overalls (12 and
                   13 Dec 2026), the only players landed on an overall: his
                   weighted skills but Speed move together, whole points,
                   until the game's overall reads it, then the last point on
                   one skill where a whole-point move steps over it.

Nobody else is moved to fit an overall (director, 14 Dec 2026: "skills come
from real data, and the overall follows from them"). The 12 Dec step that landed
every player on a three-season overall is out ("Yes, stop it"; "we decided on 3
already"), and with it the 1 Dec list's moves, which were fitted to one too.

Speed comes from the speed records on the director's PC (C:/kt/speed). A
rebuild where they are not keeps the file's Speed and speed_src (kept_speed),
so it gives the same file anywhere.

The picks' overalls are the game's own (scripts/sim/Rating.gd: its scale,
weights, position averages and dual roles).
"""
from __future__ import annotations

import csv
import json
import math
import os
import re
from bisect import bisect_left, bisect_right

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
TABLES = os.path.join(HERE, "start_2026")
RATING_GD = os.path.join(ROOT, "scripts", "sim", "Rating.gd")

SEASON = 2026
SPREAD_SKILLS = ["endurance", "work_rate", "marking"]
VOLUME = {"kicking": "Kicks", "handballing": "Handballs"}
VOLUME_SHARE, VOLUME_GAMES, LEAGUE_GAMES = 0.4, 5, 12
SEASON_SHARES = {2026: 0.5, 2025: 0.3, 2024: 0.2}   # season -> share
SHORT_SEASON = 6        # games: a shorter season is left out, unless it is all he has
FULL_SEASON = 22        # games: a season of fewer counts for that share of its share


def key(r) -> tuple:
    return r["club"], r["first"], r["last"]


def table(name: str) -> list:
    with open(os.path.join(TABLES, name), newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


# ------------------------------------------------------- the game's OVR --
class Overall:
    """Rating.of_attrs, with Rating.gd's scale, weights, position averages,
    slopes and dual roles."""

    def __init__(self, path: str = RATING_GD):
        with open(path, encoding="utf-8") as fh:
            src = fh.read()

        def const(name):
            at = re.search(r"^const %s := " % name, src, re.M).end()
            return json.JSONDecoder().raw_decode(src, at)[0]   # these dictionaries are written as JSON
        self.weights, self.mu = const("WEIGHTS"), const("MU")
        self.factor, self.blends = const("FACTOR"), const("BLENDS")
        self.main = const("BLEND_MAIN")
        self.k, self.mid = const("K"), const("MID")
        self.low, self.high = const("OVR_MIN"), const("OVR_MAX")

    def raw(self, a: dict, role: str) -> float:
        return sum(w * float(a[k]) for k, w in self.weights[role].items()) / 100.0

    def line(self, raw: float, role: str) -> float:
        """The scale, unrounded and not kept within its ends."""
        return self.mid + self.k * self.factor.get(role, 1.0) * (raw - self.mu[role])

    def of(self, a: dict, role: str) -> int:
        if role in self.blends:
            p, q = self.blends[role]
            v = self.main * self.of(a, p) + (1.0 - self.main) * self.of(a, q)
        else:
            v = max(self.low, min(self.high, self.line(self.raw(a, role), role)))
        return int(math.floor(v + 0.5))


# ------------------------------------------------------------ the steps --
def volume(rows: list, season):
    """Kicking and Handballing take his kicks or handballs a game that season."""
    for k, stat in VOLUME.items():
        league = sorted(w[stat] for w in season.rows
                        if (w.get("Matches") or 0) >= LEAGUE_GAMES and w.get(stat) is not None)
        top = league[int(0.98 * (len(league) - 1))]
        for r in rows:
            w = r["_p"]["row"]
            if w and (w.get("Matches") or 0) >= VOLUME_GAMES and w.get(stat) is not None:
                of_volume = max(1.0, min(96.0, 1 + 91 * w[stat] / top))
                r[k] = (1 - VOLUME_SHARE) * r[k] + VOLUME_SHARE * of_volume


def seasons_rated(A) -> dict:
    """{season: {player: (his skills that season, its games)}} for the seasons
    of SEASON_SHARES: each season's listed players rated together, as
    attributes.rate rates a season (two_seasons' lean on the one before
    included)."""
    players, _missed = A.listed_players(str(SEASON))
    out = {}
    for year in SEASON_SHARES:
        s = A.season(year)
        items = []
        for r, body, own, got in players:
            if own == year:
                items.append((r, body, year, got))
                continue
            g = s.find(r["first"], r["last"], r["club"])
            if g is None or g["id"] != got["id"]:     # he was at another club that season
                g = next((x for x in (s.find(r["first"], r["last"], c) for c in s.club_games)
                          if x and x["id"] == got["id"]), None)
            if g and g["games"] > 0:
                items.append((r, body, year, g))
        rows, _info = A.rate(items, [], year, None)
        volume(rows, s)
        out[year] = {key(r): ({k: r[k] for k in A.ATTRS}, float(r["_p"]["games"])) for r in rows}
    return out


def three_seasons(A, rows: list):
    """Step 1: every skill but Speed his own over three seasons, unrounded."""
    seasons = seasons_rated(A)
    for r in rows:
        have = {y: seasons[y][key(r)] for y in seasons if key(r) in seasons[y]}
        if not have:
            continue
        told = {y: v for y, v in have.items() if v[1] >= SHORT_SEASON} or have
        share = {y: SEASON_SHARES[y] * min(1.0, g / FULL_SEASON) for y, (_a, g) in told.items()}
        for k in A.ATTRS:
            # Durability is the games he played, so a short season counts in full.
            by = {y: SEASON_SHARES[y] for y in have} if k == "durability" else share
            if k != "speed":
                r[k] = sum(by[y] * have[y][0][k] for y in by) / sum(by.values())


def old_spread(rows: list):
    old = {k: [] for k in SPREAD_SKILLS}
    for t in table("spread_30nov.csv"):
        old[t["skill"]] += [int(t["value"])] * int(t["players"])
    for k, was in old.items():
        now = sorted(r[k] for r in rows)
        for r in rows:
            place = (bisect_left(now, r[k]) + bisect_right(now, r[k]) - 1) / 2 / (len(now) - 1)
            r["_" + k] = round(1 + (was[round(place * (len(was) - 1))] - 1) * 91 / 98)
        for r in rows:
            r[k] = r.pop("_" + k)
    for r in rows:
        if r["speed"] > 70:
            r["speed"] = round(70 + (r["speed"] - 70) * 22 / 28)


def roles(by_key: dict):
    for t in table("roles.csv"):
        row = by_key[(t["club"], t["first"], t["last"])]
        row["apos"] = t["role"]
        row["line2"] = t["line2"] or row["line2"]


def kept_speed(A, by_key: dict):
    """Speed and speed_src as the file has them, where this machine has no
    speed records (C:/kt/speed is on the director's PC): nothing after this
    moves Speed, so the rebuild gives the file's Speed anywhere."""
    if A.M.speed_records():
        return
    for t in A.read(os.path.join(A.DATA, A.STARTS[str(SEASON)][4])):
        row = by_key.get(key(t))
        if row is not None:
            row["speed"], row["speed_src"] = int(t["speed"]), t["speed_src"]


def land(o: Overall, row: dict, target: int) -> bool:
    """Move his weighted skills but Speed together, whole points within
    1-99, until his overall reads target; then the last point on one skill
    where the move steps over it. False if he could not be put on it."""
    role = row["apos"]
    w = o.weights[role]
    skills = sorted((k for k in w if k != "speed"), key=lambda k: (-w[k], k))
    was = {k: row[k] for k in skills}

    def moved(d):
        return dict(row, **{k: max(1, min(99, was[k] + d)) for k in skills})
    best = min(range(-98, 99), key=lambda d: (abs(o.of(moved(d), role) - target), abs(d)))
    row.update(moved(best))
    gap = target - o.of(row, role)
    if gap == 0:
        return True
    for n in range(1, 10):
        for k in skills:
            v = row[k] + (n if gap > 0 else -n)
            if 1 <= v <= 99 and o.of(dict(row, **{k: v}), role) == target:
                row[k] = v
                return True
    return False


def picks(by_key: dict):
    """Step 4: the director's own overalls, landed last."""
    o = Overall()
    for t in table("picks.csv"):
        row = by_key[key(t)]
        if not land(o, row, int(t["overall"])):
            raise ValueError("%s %s %s cannot read %s" % (key(t) + (t["overall"],)))


def finish(A, rows: list):
    """Take rows (attributes.rate's, on one season) through the steps, in
    place."""
    by_key = {key(r): r for r in rows}
    three_seasons(A, rows)
    old_spread(rows)
    for r in rows:
        r.update({k: int(r[k] + 0.5) for k in A.ATTRS})
    roles(by_key)
    kept_speed(A, by_key)
    picks(by_key)
