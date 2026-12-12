"""
The steps the 2026 start's ratings take after attributes.py's recipes, in the
order the game took them (docs/RATING_REBUILD.md §2, "The 2026 start's own
steps"). Only the 2026 start has them: the past starts are the recipes alone.

  1  Old spread    Marking, Endurance and Work Rate keep the new order of the
                   players and the 30 Nov file's spread of values
                   (start_2026/spread_30nov.csv), on a 1-92 scale. A Speed
                   over 70 keeps 22/28 of what is over 70.
  2  His list      start_2026/hand_set.csv, step "list": each player the
                   director gave or passed a number for, his weighted skills
                   moved together until his overall read it (1 Dec 2026).
  3  Volume        Kicking and Handballing are 60% the recipe and 40% his
                   kicks or handballs a game (5+ games in 2026), the league's
                   98th percentile reading 92.
  4  Roles         start_2026/roles.csv: the players not rated at Wheelo's
                   position (and a second line set with it), with whose call
                   it was.
  5  Landing       hand_set.csv, step "landing": the last point that put a
                   player on the signed-off 1 Dec list.
  6  Three seasons Every skill but Speed moves by the difference between
                   three seasons (the rated one half, the two before a
                   quarter each, each by its games) and one, where that lifts
                   his overall; never where it lowers it (director, 4 Dec).
                   Only for a player with a 2026 season, as it was built.
  7  After         hand_set.csv, step "after": McCluggage 84 (4 Dec), the
                   rucks' own hit-out numbers and Gawn 93 (11 Dec).

start_2026/heights.csv holds the heights these ratings were worked out on,
where the club lists of 11 Dec 2026 have since changed them: Strength and Work
Rate read height.

The overalls here (the list's numbers, step 6's test) are on the 1 Dec scale,
70 + 1.15 a point, whatever scale the game shows. The weights and position
averages are the game's own (scripts/sim/Rating.gd). hand_set.csv's changes
were worked out on the 1 Dec weights: new weights need them worked out again.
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
SEASON_SHARES = [(0, 0.5), (1, 0.25), (2, 0.25)]   # seasons back -> share


def key(r) -> tuple:
    return r["club"], r["first"], r["last"]


def table(name: str) -> list:
    with open(os.path.join(TABLES, name), newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


# ------------------------------------------------------- the game's OVR --
class Overall:
    """Rating.of_attrs on the 1 Dec 2026 scale, with Rating.gd's weights,
    position averages, slopes and dual roles."""
    K, MID, LOW, HIGH = 1.15, 70.0, 25.0, 99.0

    def __init__(self, path: str = RATING_GD):
        with open(path, encoding="utf-8") as fh:
            src = fh.read()

        def const(name):
            at = re.search(r"^const %s := " % name, src, re.M).end()
            return json.JSONDecoder().raw_decode(src, at)[0]   # these dictionaries are written as JSON
        self.weights, self.mu = const("WEIGHTS"), const("MU")
        self.factor, self.blends = const("FACTOR"), const("BLENDS")
        self.main = float(re.search(r"^const BLEND_MAIN := ([\d.]+)", src, re.M).group(1))

    def of(self, a: dict, role: str) -> int:
        if role in self.blends:
            p, q = self.blends[role]
            v = self.main * self.of(a, p) + (1.0 - self.main) * self.of(a, q)
        else:
            raw = sum(w * float(a[k]) for k, w in self.weights[role].items()) / 100.0
            v = self.MID + self.K * self.factor.get(role, 1.0) * (raw - self.mu[role])
            v = max(self.LOW, min(self.HIGH, v))
        return int(math.floor(v + 0.5))


# ------------------------------------------------------------ the steps --
def rated_heights(players: list):
    """Put back the heights the ratings were worked out on."""
    was = {key(r): r["height_cm"] for r in table("heights.csv")}
    for r, body, _year, _got in players:
        if key(r) in was:
            body["height_cm"] = was[key(r)]


def three_seasons(A, year: int, pid, m: dict) -> dict:
    """His metrics over three seasons, in place of attributes.two_seasons:
    each stat by its season's share times his games, shot quality by that times
    his shots. A player with one season keeps it as it is."""
    if pid is None or year > A.W.LAST:
        return m
    parts = []
    for back, share in SEASON_SHARES:
        prev = A.season(year - back).by_pid.get(pid) if year - back >= A.W.FIRST else None
        if prev is not None:
            parts.append((share * (prev.get("games") or 0.0), prev))
    if len(parts) < 2:
        return m
    out = dict(m)
    for k in {k for _w, p in parts for k in p if k != "games" and not k.startswith("_")}:
        got = [(w * (p.get("_shots") or 0.0) if k == "shot_quality" else w, p[k])
               for w, p in parts if p.get(k) is not None]
        total = sum(w for w, _v in got)
        if total > 0:
            out[k] = sum(w * v for w, v in got) / total
    for k in ("games", "_shots", "_off_n", "_def_n"):
        out[k] = sum(p.get(k) or 0.0 for _w, p in parts)
    return out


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


def hand_set(by_key: dict, step: str):
    for t in table("hand_set.csv"):
        if t["step"] != step:
            continue
        row = by_key[(t["club"], t["first"], t["last"])]
        for change in t["changes"].split():
            k, by = re.fullmatch(r"([a-z_]+)([+-]\d+)", change).groups()
            row[k] += int(by)


def volume(rows: list, season):
    for k, stat in VOLUME.items():
        league = sorted(w[stat] for w in season.rows
                        if (w.get("Matches") or 0) >= LEAGUE_GAMES and w.get(stat) is not None)
        top = league[int(0.98 * (len(league) - 1))]
        for r in rows:
            w = r["_p"]["row"]
            if r["src"] == SEASON and w and (w.get("Matches") or 0) >= VOLUME_GAMES and w.get(stat) is not None:
                of_volume = max(1.0, min(96.0, 1 + 91 * w[stat] / top))
                r[k] = round((1 - VOLUME_SHARE) * r[k] + VOLUME_SHARE * of_volume)


def roles(by_key: dict):
    for t in table("roles.csv"):
        row = by_key[(t["club"], t["first"], t["last"])]
        row["apos"] = t["role"]
        row["line2"] = t["line2"] or row["line2"]


def raise_only(rows: list, one: dict, three: dict, skills: list):
    """one, three: {player: his skills from the recipes on one season, on three}."""
    overall = Overall()
    for r in rows:
        if r["src"] != SEASON:
            continue
        up = {k: max(1, min(99, r[k] + three[key(r)][k] - one[key(r)][k])) for k in skills if k != "speed"}
        if overall.of(dict(r, **up), r["apos"]) > overall.of(r, r["apos"]):
            r.update(up)


def finish(A, rows: list, three_rows: list):
    """Take rows (attributes.rate's, on one season) through the steps, in
    place. three_rows: the same players rated on three_seasons."""
    one = {key(r): {k: r[k] for k in A.ATTRS} for r in rows}
    three = {key(r): r for r in three_rows}
    by_key = {key(r): r for r in rows}
    old_spread(rows)
    hand_set(by_key, "list")
    volume(rows, A.season(SEASON))
    roles(by_key)
    hand_set(by_key, "landing")
    raise_only(rows, one, three, A.ATTRS)
    hand_set(by_key, "after")
