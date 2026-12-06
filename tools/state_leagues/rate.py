#!/usr/bin/env python3
"""
Ratings for the state league men (TODO row 128, first slice; director
2026-12-06, question box: "Build it, real stats").

  data/state_leagues/state_attributes_2026.csv
      sid,apos,speed_src,<the 18 attributes>: one row per state-only man on a
      senior list (the file's list column), on the AFL's own 1-99 scale.

How a man is rated, in order:
  1. His position: the AFL position his 2026 numbers are nearest to (the past
     starts' nearest-neighbour rule, tools/wheelo/attributes.py), his listed
     line counting as it does there; with no games, his listed line and his
     height (POS_NO_GAMES).
  2. On the AFL's scale: each attribute his league records, from the past
     starts' AFL Tables recipes (TABLES_RECIPES), his counts a game against the
     AFL's 2nd-98th percentiles (AFL Tables 2025, the last season it holds).
  3. Lowered by the gap: the 2026 men who played both leagues are rated the
     same way from their state numbers, and the gap is how far that reads
     above their real AFL attributes (data/attributes_2026.csv), one gap per
     attribute pooled over every league that records it; a league with
     LEAGUE_MIN men or more also gets its own offset (its men's average left
     over after the pooled gap).
  4. An attribute his league does not record: the AFL position average, moved
     by how far his recorded attributes sit from theirs. Speed follows the
     director's estimate rule (no GPS for state men); Durability is his share
     of his club's games; Strength his weight for height where the source
     gives a weight, else the position average.
  5. Few games are pulled toward his club and age level: his value counts his
     games, the prior counts SHRINK_GAMES (the game's own short-season lean),
     so a man with no games is his prior. The prior is his league's average
     at his position (men with REGULAR games or more), moved by his club's
     regulars' average offset and by the measured offset of men his age;
     a man with fewer than REGULAR games also by the measured level of his
     league's men with 1 to REGULAR-1 games (men outside the side sit below it).

    python3 tools/state_leagues/rate.py            # writes the file, prints the gap report
    python3 tools/state_leagues/rate.py --check    # report only
Stdlib only.
"""
from __future__ import annotations

import csv
import os
import sys
from collections import defaultdict

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(ROOT, "tools", "wheelo"))
import attributes as A  # noqa: E402
import model as M  # noqa: E402

DATA = os.path.join(ROOT, "data")
SL = os.path.join(DATA, "state_leagues")
OUT = os.path.join(SL, "state_attributes_2026.csv")
LEAGUES = ["vfl", "sanfl", "wafl"]
SCALE_YEAR = 2025           # the last AFL Tables season (counts a game)
GAP_MIN_GAMES = 5           # a dual man counts toward the gap from this many state games
LEAGUE_MIN = 30             # a league's own offset needs this many dual men
REGULAR = 8                 # games for a man to set his league's and club's level
SHRINK_GAMES = M.SHRINK_GAMES
STAT_COLS = ["gm", "gl", "bh", "di", "ki", "hb", "mk", "tk", "ho", "cl", "if50", "rb", "cm", "ff", "fa"]
AGE_BANDS = [(0, 19, "19 and under"), (20, 21, "20-21"), (22, 24, "22-24"), (25, 99, "25 and over")]
LINE_POS = {"DEF": "DEF", "MID": "MID", "FWD": "FWD", "RUCK": "RUC", "RUC": "RUC"}
# A man with no games: his listed line and height decide (no numbers to read).
POS_NO_GAMES = [  # (line or "", min height, position): first match wins
    ("RUC", 0, "Ruck"), ("DEF", 192, "Key Defender"), ("DEF", 0, "Gen. Defender"),
    ("FWD", 192, "Key Forward"), ("FWD", 0, "Gen. Forward"), ("MID", 0, "Midfielder"),
    ("", 200, "Ruck"), ("", 192, "Key Defender"), ("", 188, "Gen. Defender"), ("", 0, "Midfielder"),
]
BODY = {"speed", "strength", "durability"}   # not stats: no gap, no fill offset


def read(path):
    with open(path, newline="", encoding="utf-8") as fh:
        return list(csv.DictReader(fh))


def num(v):
    try:
        return float(v)
    except (TypeError, ValueError):
        return None


def kept(rows) -> set:
    """The stat columns a league records (a column with any value among men who played)."""
    return {c for c in STAT_COLS if any(r.get(c, "") != "" for r in rows if (num(r.get("gm")) or 0) > 0)}


def counts(r: dict, keep: set) -> dict:
    """His row as an AFL Tables row (A.tables_inputs reads these names)."""
    out = {"gm": r.get("gm", "")}
    for c in STAT_COLS[1:]:
        out[c] = r.get(c, "") if c in keep else ""
    return out


def unit(S, m: dict, k: str):
    """A metric on the AFL's 0..1 scale, with no lean (the lean comes in step 5)."""
    v = m.get(k)
    if v is None or k not in S.scale:
        return None
    lo, hi = S.scale[k]
    mode = S.MODES[k]
    x = v / hi if mode.startswith("count") else ((v - lo) / (hi - lo) if hi > lo else 0.5)
    if mode.startswith("count") and hi <= 0:
        x = 0.0
    x = max(0.0, min(M.XMAX, x))
    return 1.0 - x if mode.endswith("inv") else x


def recorded(S, m: dict) -> dict:
    """{attribute: 1-99} for the attributes his numbers record."""
    out = {}
    for k, rec in A.TABLES_RECIPES.items():
        got = [(unit(S, m, mk), w) for mk, w in rec]
        got = [(x, w) for x, w in got if x is not None]
        if got:
            out[k] = M.scale_attr(sum(x * w for x, w in got) / sum(w for _x, w in got))
    return out


def age_of(dob: str, year: int = 2026) -> int:
    try:
        return year - int(dob[:4])
    except ValueError:
        return 24


def band(age: int) -> str:
    for lo, hi, nm in AGE_BANDS:
        if lo <= age <= hi:
            return nm
    return AGE_BANDS[-1][2]


class Rater:
    def __init__(self):
        self.S = A.TablesSeason(SCALE_YEAR)
        self.train = A.position_train(A.tables_tier(SCALE_YEAR))
        afl = read(os.path.join(DATA, "attributes_2026.csv"))
        self.afl = {(r["club"], r["first"], r["last"]): r for r in afl}
        self.avg = defaultdict(dict)        # AFL position -> attribute -> average
        by = defaultdict(lambda: defaultdict(list))
        for r in afl:
            for k in A.ATTRS:
                by[r["apos"]][k].append(float(r[k]))
        for pos, d in by.items():
            for k, v in d.items():
                self.avg[pos][k] = sum(v) / len(v)
        self.avg["Forward-Mid"] = self.avg.get("Forward-Mid") or self.avg["Mid-Forward"]
        # The AFL list's weight-for-height line (attributes.py rate()).
        body = [(num(r.get("height_cm")), num(r.get("weight_kg")))
                for r in read(os.path.join(DATA, "players_enriched_2026.csv"))]
        body = [(h, w) for h, w in body if h and w]
        mh = sum(h for h, _w in body) / len(body)
        mw = sum(w for _h, w in body) / len(body)
        slope = sum((h - mh) * (w - mw) for h, w in body) / sum((h - mh) ** 2 for h, _w in body)
        res = sorted(w - (mw + slope * (h - mh)) for h, w in body)
        self.w4h = (mh, mw, slope, M._pct(res, 0.02), M._pct(res, 0.98))
        self.leagues = {lg: read(os.path.join(SL, "%s_players_2026.csv" % lg)) for lg in LEAGUES}
        self.keep = {lg: kept(rows) for lg, rows in self.leagues.items()}
        self.lscale = {lg: M.season_scale([counts(r, self.keep[lg]) for r in rows], self.keep[lg])
                       for lg, rows in self.leagues.items()}

    def position(self, r: dict, lg: str) -> str:
        line = LINE_POS.get(r.get("pos", "").upper(), "")
        gm = num(r.get("gm")) or 0
        h = num(r.get("height_cm")) or 185.0
        if gm >= 1:
            keep = self.keep[lg] & set(M.POS_FEATURES)
            v = M.pos_vector(counts(r, keep), (line, "") if line else None, keep, self.lscale[lg])
            train = [(tv, p) for tv, p in self._train_for(keep)]
            return M.knn_position(train, v)
        for want, tall, pos in POS_NO_GAMES:
            if want == line and h >= tall:
                return pos
        return "Midfielder"

    def _train_for(self, keep: set):
        """The AFL training set on only the stats this league keeps (the
        vectors were built on the full tier; columns dropped by position)."""
        key = tuple(sorted(keep))
        if not hasattr(self, "_tcache"):
            self._tcache = {}
        if key not in self._tcache:
            full = [k for k in M.POS_FEATURES if k in A.TABLES_TIERS[A.tables_tier(SCALE_YEAR)]]
            idx = [i for i, k in enumerate(full) if k in keep]
            n = len(full)
            self._tcache[key] = [([tv[i] for i in idx] + tv[n:], p) for tv, p in self.train]
        return self._tcache[key]

    def raw(self, r: dict, lg: str) -> dict:
        """Step 2: {attribute: 1-99 on the AFL's scale} for what his league records."""
        m = A.tables_inputs(counts(r, self.keep[lg]), self.keep[lg])
        return recorded(self.S, m)

    def strength(self, r: dict, pos: str) -> float:
        h, w = num(r.get("height_cm")), num(r.get("weight_kg"))
        if not h or not w:
            return self.avg[pos]["strength"]
        mh, mw, slope, lo, hi = self.w4h
        x = (w - (mw + slope * (h - mh)) - lo) / (hi - lo)
        return float(M.scale_attr(x))

    def speed(self, pos: str) -> int:
        return min(A.SPEED_EST_CAP, int(A.SPEED_BASE.get(pos, 56)))


def measure_gap(R: Rater):
    """Step 3. {attribute: pooled gap}, {league: offset}, and the report rows."""
    diffs = defaultdict(list)
    per_man = []
    for link in read(os.path.join(SL, "afl_links_2026.csv")):
        gm = num(link.get("gm")) or 0
        if gm < GAP_MIN_GAMES:
            continue
        real = R.afl.get((link["afl_club"], link["first"], link["last"]))
        if real is None:
            continue
        lg = link["league"].lower()
        raw = R.raw(link, lg)
        d = {k: raw[k] - float(real[k]) for k in raw}
        for k, v in d.items():
            diffs[k].append(v)
        per_man.append((lg, d))
    gap = {k: sum(v) / len(v) for k, v in diffs.items()}
    left = defaultdict(list)
    for lg, d in per_man:
        if d:
            left[lg].append(sum(v - gap[k] for k, v in d.items()) / len(d))
    offset = {lg: (sum(v) / len(v) if len(v) >= LEAGUE_MIN else 0.0) for lg, v in left.items()}
    counts_ = {lg: len(v) for lg, v in left.items()}
    return gap, offset, counts_, {k: len(v) for k, v in diffs.items()}


def rate_all(R: Rater, gap: dict, offset: dict):
    men = []
    for lg, rows in R.leagues.items():
        club_games = defaultdict(float)
        for r in rows:
            club_games[r["club"]] = max(club_games[r["club"]], num(r.get("gm")) or 0.0)
        for r in rows:
            if r.get("list") != "senior":
                continue
            pos = R.position(r, lg)
            gm = num(r.get("gm")) or 0.0
            a = {}
            if gm > 0:
                raw = R.raw(r, lg)
                rec = {k: v - gap.get(k, 0.0) - offset.get(lg, 0.0) for k, v in raw.items()}
                off = (sum(v - R.avg[pos][k] for k, v in rec.items()) / len(rec)) if rec else 0.0
                for k in A.ATTRS:
                    if k in BODY:
                        continue
                    a[k] = rec[k] if k in rec else R.avg[pos][k] + off
            cg = club_games[r["club"]]
            men.append({"r": r, "lg": lg, "pos": pos, "gm": gm, "age": age_of(r.get("dob", "")),
                        "own": a, "dur": min(1.0, gm / cg) if cg else 0.0})
    # Step 5's prior: league level at a position, club offset, age offset (regulars).
    lv = defaultdict(lambda: defaultdict(list))
    for m in men:
        if m["gm"] >= REGULAR:
            for k, v in m["own"].items():
                lv[(m["lg"], m["pos"])][k].append(v)
    league_pos = {key: {k: sum(v) / len(v) for k, v in d.items()} for key, d in lv.items()}

    def lp(lg, pos, k):
        got = league_pos.get((lg, pos), {}).get(k)
        if got is not None:
            return got
        vals = [d[k] for (l2, _p), d in league_pos.items() if l2 == lg and k in d]
        return sum(vals) / len(vals)

    def level(m):
        own = m["own"]
        return sum(v - lp(m["lg"], m["pos"], k) for k, v in own.items()) / len(own)
    club_off, age_off = defaultdict(list), defaultdict(list)
    for m in men:
        if m["gm"] >= REGULAR:
            club_off[m["r"]["club"]].append(level(m))
            age_off[(m["lg"], band(m["age"]))].append(level(m))
    club_off = {c: sum(v) / len(v) for c, v in club_off.items()}
    age_off = {k: sum(v) / len(v) for k, v in age_off.items() if len(v) >= 5}
    # A man outside the regulars sits below them: his prior also carries the
    # measured level of his league's men with 1 to REGULAR-1 games.
    fringe = defaultdict(list)
    for m in men:
        if 0 < m["gm"] < REGULAR:
            fringe[m["lg"]].append(level(m))
    fringe = {lg: sum(v) / len(v) for lg, v in fringe.items()}
    out = []
    for m in men:
        prior_shift = club_off.get(m["r"]["club"], 0.0) + age_off.get((m["lg"], band(m["age"])), 0.0)
        if m["gm"] < REGULAR:
            prior_shift += fringe.get(m["lg"], 0.0)
        a = {}
        for k in A.ATTRS:
            if k in BODY:
                continue
            prior = lp(m["lg"], m["pos"], k) + prior_shift
            own = m["own"].get(k)
            v = prior if own is None else (own * m["gm"] + prior * SHRINK_GAMES) / (m["gm"] + SHRINK_GAMES)
            a[k] = int(round(max(1.0, min(99.0, v))))
        a["speed"] = R.speed(m["pos"])
        a["strength"] = int(round(max(1.0, min(99.0, R.strength(m["r"], m["pos"])))))
        a["durability"] = M.scale_attr(m["dur"]) if m["gm"] > 0 else 1
        row = {"sid": m["r"]["sid"], "apos": m["pos"], "speed_src": "est"}
        row.update({k: a[k] for k in A.ATTRS})
        row["_m"] = m
        out.append(row)
    return out, {"club": club_off, "age": age_off, "fringe": fringe}


def ovr(row) -> float:
    """A quick read for the report: the attribute average at his position's
    AFL weights is in the game (Rating.gd); here the plain mean of the
    attributes that position weighs most is enough to rank."""
    return sum(row[k] for k in A.ATTRS if k != "durability") / (len(A.ATTRS) - 1)


def write(rows):
    cols = ["sid", "apos", "speed_src"] + A.ATTRS
    with open(OUT, "w", newline="", encoding="utf-8") as fh:
        wr = csv.DictWriter(fh, fieldnames=cols, lineterminator="\n", extrasaction="ignore")
        wr.writeheader()
        wr.writerows(sorted(rows, key=lambda r: r["sid"]))
    imp = OUT + ".import"
    if not os.path.exists(imp):
        with open(imp, "w", newline="\n", encoding="utf-8") as fh:
            fh.write(A.IMPORT)


def main():
    R = Rater()
    gap, offset, men_n, attr_n = measure_gap(R)
    rows, prior = rate_all(R, gap, offset)
    print("gap (state reading minus real AFL, attribute points), dual men with %d+ state games:" % GAP_MIN_GAMES)
    for k in A.ATTRS:
        if k in gap:
            print("  %-18s %+6.1f  (%d men)" % (k, gap[k], attr_n[k]))
    print("league offsets:", {lg: "%+.1f (%d men)" % (offset.get(lg, 0.0), n) for lg, n in men_n.items()})
    print("club offsets (regulars):", {c: round(v, 1) for c, v in sorted(prior["club"].items())})
    print("age offsets:", {k: round(v, 1) for k, v in sorted(prior["age"].items())})
    print("outside the regulars:", {k: round(v, 1) for k, v in sorted(prior["fringe"].items())})
    print("rated %d senior-list men" % len(rows))
    for sid in ("WER_charlie_lazzaro", "BOX_jack_baldwin", "ADR_ned_atkinson", "CLA_samuel_alvarez"):
        for r in rows:
            if r["sid"] == sid:
                print("  %-22s %-13s %s" % (sid, r["apos"], " ".join("%s %d" % (k[:4], r[k]) for k in A.ATTRS)))
    if "--check" not in sys.argv:
        write(rows)
        print("wrote", os.path.relpath(OUT, ROOT))


if __name__ == "__main__":
    main()
