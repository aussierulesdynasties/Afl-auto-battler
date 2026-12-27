#!/usr/bin/env python3
"""Real 2026 numbers for each DNA and tier: what the real holders of each DNA, tier by tier, averaged a game in
2026 on the stats the director picked for that DNA (docs/DNA.md, "His 19 DNA and the stats he picked"; plan
docs/specs/dna-tiers.spec.md, phase 1, "the real 2026 per-tier reference file"). It is the target the brain's
matches are checked against, DNA by DNA, when the boosts are tuned ("15 Dec ladder, then tune", 17 Dec). Nothing
in the game reads it.

    python tools/balance/build_dna_tier_rates.py

Reads data/player_dna_2026.csv (every real player's DNA and tier, his approvals) and
docs/research/wheelo/afl_player_stats_2026.json (Wheelo Ratings' Champion Data download, per-game figures, the
same file the DNA boards were cut from). Writes tools/balance/afl_dna_tier_rates.json.

A tier's figure is the plain mean over its holders with 10 or more 2026 games (the tiers were cut on 2024 to 2026;
2026 is the target season). A rate stat a player has no tries for ("NA") leaves him out of that stat only. A
locked (dormant) DNA counts as its own row, "Locked". Tagger has no picked stat ("I pick them by hand"): its row
lists its holders only. Each row names its players, so a tier of one or two men can be seen for what it is.
His floors (e.g. Contested possession % counted from 15 possessions a game) are not applied, and a rate is not
weighted by tries, so a small tier's rate stat can swing on one man. "Locked" holds both kinds of dormant DNA: one
earned by no one's stats and one held back by under 22 games in 2024 to 2026.
"""
import csv
import json
import os
import re
import statistics as st
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
MIN_GAMES = 10
TIERS = ["Locked", "Bronze", "Silver", "Gold", "Hall of Fame", "Legend"]

# The stats he picked for each DNA (17 Dec 2026, his stat boards), in the order of docs/DNA.md's table, with the
# boards' own words for each.
PICKS = {
    "Tap Ruck": ["HitoutsToAdvantage", "HitoutsWinPercentage"],
    "Mobile Ruck": ["PostClearanceContestedPossessions"],
    "Tagger": [],
    "Contested Bull": ["ContestedPossessionRate", "StoppageClearances", "GroundBallGets", "HardBallGets"],
    "Playmaker": ["GoalAssists", "xThreatPerKick", "ScoreLaunches"],
    "Engine": ["TimeOnGround", "UncontestedPossessions", "UncontestedMarks", "HandballReceives"],
    "Two Way Runner": ["PressureActsDefensiveHalf", "BackHalfShare"],
    "Sharpshooter": ["xScoreRatingPerShot", "GoalAccuracy"],
    "Mosquito": ["TacklesInside50", "PressureActs"],
    "Goalsneak": ["CrumbingPossessions", "GroundBallGetsForward50", "Goals_Avg"],
    "Gorilla": ["ContestOffensiveOneOnOnes", "ContestOffensiveWinPercentage", "ContestedMarks"],
    "Ruckcraft": ["RuckContests", "HitoutsToAdvantage"],
    "Aerial Threat": ["MarksOnLead", "MarksInside50"],
    "Interceptor": ["InterceptMarks", "UncontestedMarks", "Intercepts", "Rebound50s"],
    "Backline General": ["OnePercenters", "DisposalRetentionPercentage", "RetentionRating"],
    "Brick Wall": ["ContestDefensiveOneOnOnes", "ContestDefensiveLossPercentage"],
    "Dasher": ["Rebound50s", "Bounces"],
    "Distributor": ["KickingEfficiency", "KickIns"],
    "Lockdown": ["GroundBallGetsDefensive50", "ContestDefensiveLossPercentage"],
}
LABEL = {
    "HitoutsToAdvantage": "Hitouts to advantage", "HitoutsWinPercentage": "Hitouts won %",
    "PostClearanceContestedPossessions": "Contested ball after the clearance",
    "ContestedPossessionRate": "Contested possession %", "StoppageClearances": "Stoppage clearances",
    "GroundBallGets": "Ground ball gets", "HardBallGets": "Hard ball gets", "GoalAssists": "Goal assists",
    "xThreatPerKick": "Threat per kick", "ScoreLaunches": "Score launches", "TimeOnGround": "Time on ground %",
    "UncontestedPossessions": "Uncontested possessions", "UncontestedMarks": "Uncontested marks",
    "HandballReceives": "Handball receives", "PressureActsDefensiveHalf": "Pressure acts in the back half",
    "BackHalfShare": "Share of his pressure in the back half %",
    "xScoreRatingPerShot": "Scores above expected, per shot", "GoalAccuracy": "Goal accuracy %",
    "TacklesInside50": "Tackles inside 50", "PressureActs": "Pressure acts",
    "CrumbingPossessions": "Crumbing possessions", "GroundBallGetsForward50": "Ground ball gets inside forward 50",
    "Goals_Avg": "Goals", "ContestOffensiveOneOnOnes": "One-on-one contests in attack",
    "ContestOffensiveWinPercentage": "One-on-ones won in attack %", "ContestedMarks": "Contested marks",
    "RuckContests": "Ruck contests", "MarksOnLead": "Marks on the lead", "MarksInside50": "Marks inside 50",
    "InterceptMarks": "Intercept marks", "Intercepts": "Intercepts", "Rebound50s": "Rebound 50s",
    "OnePercenters": "One-percenters", "DisposalRetentionPercentage": "Disposals his side keeps %",
    "RetentionRating": "Retention rating", "ContestDefensiveOneOnOnes": "One-on-one contests in defence",
    "ContestDefensiveLossPercentage": "One-on-ones lost in defence % (lower is better)", "Bounces": "Bounces",
    "KickingEfficiency": "Kicking efficiency %", "KickIns": "Kick-ins",
    "GroundBallGetsDefensive50": "Ground ball gets in defensive 50",
}
CLUB = {"Adelaide": "ADE", "Brisbane": "BRL", "Carlton": "CAR", "Collingwood": "COL", "Essendon": "ESS",
        "Fremantle": "FRE", "Gold Coast": "GCS", "Geelong": "GEE", "Greater Western Sydney": "GWS",
        "Hawthorn": "HAW", "Melbourne": "MEL", "North Melbourne": "NTH", "Port Adelaide": "PAD",
        "Richmond": "RIC", "St Kilda": "STK", "Sydney": "SYD", "Western Bulldogs": "WBD", "West Coast": "WCE"}


def norm(s):
    return re.sub(r"[^a-z]", "", s.lower())


def num(v):
    try:
        return None if v in (None, "NA", "") else float(v)
    except (TypeError, ValueError):
        return None


def load_stats():
    with open(os.path.join(ROOT, "docs", "research", "wheelo", "afl_player_stats_2026.json"), encoding="utf-8") as f:
        d = json.load(f)["Data"]
    rows = {}
    for i in range(len(d["Player"])):
        r = {k: d[k][i] for k in d}
        v = {c: num(r.get(c)) for c in LABEL if c in d}
        mk, cm = num(r.get("Marks")), num(r.get("ContestedMarks"))
        v["UncontestedMarks"] = mk - (cm or 0.0) if mk is not None else None
        pa, pd = num(r.get("PressureActs")), num(r.get("PressureActsDefensiveHalf"))
        v["BackHalfShare"] = 100.0 * pd / pa if pa and pd is not None else None
        v["_games"] = num(r.get("Matches")) or 0.0
        club = CLUB.get(str(r["Team"]), "")
        name = str(r["Player"])
        parts = name.split(" ")
        for k in {(club, norm(name)), (club, norm(parts[0] + parts[-1])), (club, "last:" + norm(parts[-1]))}:
            rows.setdefault(k, []).append(v)
    return rows


def find(rows, club, first, last):
    for k in [(club, norm(first + last)), (club, "last:" + norm(last))]:
        hit = rows.get(k, [])
        if len(hit) == 1:
            return hit[0]
    return None


def main():
    rows = load_stats()
    out = {}
    missing = []
    with open(os.path.join(ROOT, "data", "player_dna_2026.csv"), encoding="utf-8") as f:
        dna_rows = list(csv.DictReader(f))
    holders = {name: {t: [] for t in TIERS} for name in PICKS}
    for r in dna_rows:
        v = find(rows, r["club"], r["first"], r["last"])
        if v is None:
            missing.append("%s %s %s" % (r["club"], r["first"], r["last"]))
            continue
        if v["_games"] < MIN_GAMES:
            continue
        tier = "Locked" if r["locked"] == "yes" else r["tier"]
        holders[r["dna"]][tier].append(("%s %s" % (r["first"], r["last"]), v))
    for name, stats in PICKS.items():
        tiers = {}
        for t in TIERS:
            men = holders[name][t]
            row = {"players": len(men), "names": sorted(m[0] for m in men)}
            for c in stats:
                vals = [m[1][c] for m in men if m[1].get(c) is not None]
                row[c] = round(st.mean(vals), 3) if vals else None
            tiers[t] = row
        out[name] = {"stats": [{"stat": c, "label": LABEL[c]} for c in stats], "tiers": tiers}
    doc = {
        "about": "Real 2026 numbers per DNA and tier: each tier's real holders (data/player_dna_2026.csv, 10 or more "
                 "2026 games) and their mean a game on the stats he picked for that DNA (his floors not applied). The target for tuning each "
                 "boost (docs/specs/dna-tiers.spec.md, phase 1). Built by tools/balance/build_dna_tier_rates.py; "
                 "nothing in the game reads it.",
        "source": "docs/research/wheelo/afl_player_stats_2026.json (Wheelo Ratings, Champion Data, 2026)",
        "min_games": MIN_GAMES,
        "dna": out,
    }
    with open(os.path.join(ROOT, "tools", "balance", "afl_dna_tier_rates.json"), "w", encoding="utf-8",
              newline="\n") as f:
        json.dump(doc, f, ensure_ascii=False, indent=1)
        f.write("\n")
    print("wrote tools/balance/afl_dna_tier_rates.json; %d DNA rows matched no 2026 stats line" % len(missing))
    for m in missing:
        print("  no stats line:", m)
    return 0


if __name__ == "__main__":
    sys.exit(main())
