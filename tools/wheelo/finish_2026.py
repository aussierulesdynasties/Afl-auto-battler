"""
The steps the 2026 start's ratings take after attributes.py's recipes, in the
order the game takes them (docs/RATING_REBUILD.md §2, "The 2026 start's own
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
                   it was; the 14 Wings (director, 12 Dec 2026).
  5  Landing       hand_set.csv, step "landing": the last point that put a
                   player on the signed-off 1 Dec list.
  6  After         hand_set.csv, step "after": McCluggage (4 Dec) and the
                   rucks' own hit-out numbers (11 Dec). The shape of their
                   skills stays; their overall is step 7's.
  7  Three seasons Every player with a season in 2024-26 lands on his
                   three-season overall (director, 12 Dec 2026): his skills
                   as the recipes rate each season, one of under 6 games left out
                   (unless he has no other), each season weighed 2026 half,
                   2025 0.3, 2024 0.2, times its games out of 22; his games
                   (Durability, on the season shares alone) a tenth of it;
                   each position's regulars keeping the average they read on
                   12 Dec (AVERAGE_12DEC); a Wing on his Wing weights alone,
                   games aside.
                   Speed is never moved: every other weighted skill moves
                   together, whole points, until the game's overall reads it,
                   then the last point on one skill where a whole-point move
                   steps over it. A player with no season in 2024-26 keeps
                   steps 1-6.
  8  Picks         start_2026/picks.csv: the director's own overalls (12 Dec
                   2026), landed the same way, last.

start_2026/heights.csv holds the heights these ratings were worked out on,
where the club lists of 11 Dec 2026 have since changed them: Strength and Work
Rate read height.

Speed comes from the speed records on the director's PC (C:/kt/speed). A
rebuild where they are not keeps the file's Speed and speed_src (kept_speed),
so it gives the same file anywhere.

The overalls of steps 7 and 8 are the game's own (scripts/sim/Rating.gd: its
scale, weights, position averages and dual roles). hand_set.csv's numbers are
on the 1 Dec scale (70 + 1.15 a point) and its changes were worked out on the
1 Dec weights; for a player step 7 lands, only the shape they give his skills
(and a Speed they move) is left of them.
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
# Step 7, the three seasons (director, 12 Dec 2026).
SEASON_SHARES = {2026: 0.5, 2025: 0.3, 2024: 0.2}   # season -> share
SHORT_SEASON = 6        # games: a shorter season is left out, unless it is all he has
FULL_SEASON = 22        # games: a season of fewer counts for that share of its share
GAMES_SHARE = 0.1       # Durability's part of the three-season overall
REGULAR_GAMES = 12      # 2026 games (the players file's gm) that make a regular
# Each position's regulars' average overall in the file of 12 Dec 2026, the
# last before step 7 (Rating.gd's scale, unrounded; a dual role the blend of
# its two). Step 7 keeps it. The Wings' is the 78 their average sum was set to
# read that day (Rating.gd MU, 50.58); they were left out until the new Work
# Rate (14 Dec 2026) lifted all 14 by about 2.6, Langdon's card to 89.
AVERAGE_12DEC = {"Key Defender": 79.274, "Gen. Defender": 79.552, "Midfielder": 79.74, "Mid-Forward": 76.056,
                 "Forward-Mid": 83.579, "Gen. Forward": 79.727, "Key Forward": 78.983, "Ruck": 80.169, "Wing": 78.0}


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
def rated_heights(players: list):
    """Put back the heights the ratings were worked out on."""
    was = {key(r): r["height_cm"] for r in table("heights.csv")}
    for r, body, _year, _got in players:
        if key(r) in was:
            body["height_cm"] = was[key(r)]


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


def seasons_rated(A) -> dict:
    """{season: {player: (his skills as the recipes rate that season, its
    games)}} for the seasons of SEASON_SHARES: each season's listed players
    rated together, as attributes.rate rates a season (two_seasons' lean on
    the one before included), on the club lists' heights (the three seasons
    were worked out on them, not on heights.csv)."""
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
        out[year] = {key(r): ({k: r[k] for k in A.ATTRS}, float(r["_p"]["games"])) for r in rows}
    return out


def three_season_skills(A, seasons: dict, k: tuple) -> dict | None:
    """His skills over three seasons (step 7), or None with no season."""
    have = {y: seasons[y][k] for y in seasons if k in seasons[y]}
    have = {y: v for y, v in have.items() if v[1] >= SHORT_SEASON} or have
    share = {y: SEASON_SHARES[y] * min(1.0, g / FULL_SEASON) for y, (_a, g) in have.items()}
    total = sum(share.values())
    if total <= 0:
        return None
    a = {x: sum(share[y] * float(have[y][0][x]) for y in have) / total for x in A.ATTRS}
    a["durability"] = sum(SEASON_SHARES[y] * float(have[y][0]["durability"]) for y in have) / sum(
        SEASON_SHARES[y] for y in have)
    return a


def three_season_line(o: Overall, a: dict, role: str) -> float:
    """His three-season overall at role before each position's regulars are
    put back on their average: a tenth of it his games, a dual role the blend
    of its two. A Wing's is his overall on his Wing weights, games aside."""
    if role in o.blends:
        p, q = o.blends[role]
        return o.main * three_season_line(o, a, p) + (1.0 - o.main) * three_season_line(o, a, q)
    if role == "Wing":
        return o.line(o.raw(a, role), role)
    raw = (1.0 - GAMES_SHARE) * o.raw(a, role) + GAMES_SHARE * float(a["durability"])
    return o.line(raw, role)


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


def three_seasons(A, rows: list) -> dict:
    """Step 7: {player: his three-season overall}, each player landed on his."""
    o = Overall()
    seasons = seasons_rated(A)
    regular = {key(r) for r in A.read(os.path.join(A.DATA, A.STARTS[str(SEASON)][1]))
               if int(r.get("gm") or 0) >= REGULAR_GAMES}
    line = {}
    for r in rows:
        a = three_season_skills(A, seasons, key(r))
        if a is not None:
            a["speed"] = r["speed"]
            line[key(r)] = three_season_line(o, a, r["apos"])
    shift = {}
    for role, avg in AVERAGE_12DEC.items():
        v = [line[key(r)] for r in rows if r["apos"] == role and key(r) in regular and key(r) in line]
        shift[role] = avg - sum(v) / len(v)
    target = {}
    for r in rows:
        if key(r) in line:
            v = line[key(r)] + shift.get(r["apos"], 0.0)
            target[key(r)] = int(max(o.low, min(o.high, math.floor(v + 0.5))))
            if not land(o, r, target[key(r)]):
                raise ValueError("%s %s %s cannot read %d" % (key(r) + (target[key(r)],)))
    return target


def picks(by_key: dict):
    """Step 8: the director's own overalls, landed last."""
    o = Overall()
    for t in table("picks.csv"):
        row = by_key[key(t)]
        if not land(o, row, int(t["overall"])):
            raise ValueError("%s %s %s cannot read %s" % (key(t) + (t["overall"],)))


def finish(A, rows: list):
    """Take rows (attributes.rate's, on one season) through the steps, in
    place."""
    by_key = {key(r): r for r in rows}
    old_spread(rows)
    hand_set(by_key, "list")
    volume(rows, A.season(SEASON))
    roles(by_key)
    hand_set(by_key, "landing")
    hand_set(by_key, "after")
    kept_speed(A, by_key)
    three_seasons(A, rows)
    picks(by_key)
