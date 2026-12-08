#!/usr/bin/env python3
"""Report of the behaviour harness (tools/balance.sh behaviour, footballing-brain N2).

Reads the lines tools/balance/behaviour_score.gd writes (<run>/a_*.jsonl, one a
position log, each with the "behaviour" totals of behaviour_probe.gd) and prints,
for each ground on its own:

1. Time on the ball, opponents within 3 m of the carrier and marked-kick length,
   marked against afl_behaviour_rates.json; the carrier's speed at disposal as a
   spread (the paper's "on the move" was coded by eye and has no speed, so that
   share is printed and never marked).
2. Team shape: men in the ball's zone (the main score) and length and width (a
   rough check), marked against afl_shape_rates.json stretched to the ground.
3. Each player's top speed, with the published peak speed as a check, not marked.
4. Section D: the game's counts from the log's events, beside a real team's
   game, not marked.

Marks are shape_report.mark: IN within 10% of the real value, NEAR within 20%,
OUT beyond that, "-" not marked.

Usage: python behaviour_report.py --run <run dir>
"""
import argparse
import glob
import json
import math
import os
import statistics
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:      # python3 -I leaves the script's folder off the path
    sys.path.insert(0, HERE)

from shape_report import PHASES, by_ground, fmt, ground_stretch, ground_title, mark, ref_text, stretched  # noqa: E402,F401

PRESSURE_LABELS = ["No opponent within 3 m", "1 opponent within 3 m", "2 opponents within 3 m",
                   "3 opponents within 3 m", "More than 3 opponents within 3 m"]
SHAPE_ROUGH = [("len", "Length, deepest to furthest man (m)"), ("wid", "Width, widest pair across (m)")]
IN_ZONE_LABEL = "Both teams' men in the ball's quarter of the ground"
SPEED_BANDS = ["0-1", "1-2", "2-3", "3-4", "4-5", "5-6", "6-7", "7-8", "8-9", "9-10", "10+"]


def load_refs(rates=None, shape_rates=None):
    """(behaviour references, shape references): the two files, every entry naming its source."""
    with open(rates or os.path.join(HERE, "afl_behaviour_rates.json"), encoding="utf-8") as f:
        refs = json.load(f)
    with open(shape_rates or os.path.join(HERE, "afl_shape_rates.json"), encoding="utf-8") as f:
        shape_refs = json.load(f)
    return refs, shape_refs


def _share(count, disposals):
    """Percent of all disposals; None when there are none."""
    return 100.0 * count / disposals if disposals > 0 else None


def _disposals(teams):
    return sum(t["disposals"] for t in teams)


def pressure_shares(teams):
    """Percent of all disposals made with 0, 1, 2, 3 and more than 3 opponents within 3 m."""
    d = _disposals(teams)
    return [_share(sum(t["pressure"][k] for t in teams), d) for k in range(5)]


def tip_shares(teams):
    """Time on the ball: percent of all disposals in each band, {"gen": general play,
    "stop": after a mark or free}. Both kinds share the one total, as the paper's do."""
    d = _disposals(teams)
    return {kind: [_share(sum(t["tip"][kind][k] for t in teams), d) for k in range(4)] for kind in ("gen", "stop")}


def general_within_2s(teams):
    """Percent of all disposals made in general play within 2 s of the take."""
    return _share(sum(t["tip"]["gen"][0] + t["tip"]["gen"][1] for t in teams), _disposals(teams))


def _mean_sd(n, total, total2):
    if n <= 0:
        return None, None
    mu = total / n
    return mu, math.sqrt(max(0.0, total2 / n - mu * mu))


def move_summary(teams):
    """The carrier's speed at disposal: {"n", "mean", "sd", "hist"} (m/s; hist is the
    count in each 1 m/s band, the last 10 and over)."""
    n = sum(t["move"]["n"] for t in teams)
    mu, sd = _mean_sd(n, sum(t["move"]["speed"] for t in teams), sum(t["move"]["speed2"] for t in teams))
    hist = [sum(t["move"]["hist"][k] for t in teams) for k in range(len(SPEED_BANDS))] if teams else [0] * len(SPEED_BANDS)
    return {"n": n, "mean": mu, "sd": sd, "hist": hist}


def marked_kick_summary(teams):
    """Marked kicks only (afl_behaviour_rates.json marked_kick.definition): {"n", "mean", "sd"} of their length (m)."""
    n = sum(t["marked_kicks"]["n"] for t in teams)
    mu, sd = _mean_sd(n, sum(t["marked_kicks"]["len"] for t in teams), sum(t["marked_kicks"]["len2"] for t in teams))
    return {"n": n, "mean": mu, "sd": sd}


def phase_means(rows, key):
    """{phase: {"mean", "n"}}: one value a side a log (its sum over its snapshots),
    then their mean; n is the snapshots behind it."""
    acc = {}
    for r in rows:
        for ph, pair in r["behaviour"]["buckets"].items():
            for s in pair:
                n = s.get("carrier_n", 0) if key == "carrier_opp" else s.get("n", 0)
                if n <= 0 or key not in s:
                    continue
                a = acc.setdefault(ph, {"vals": [], "n": 0})
                a["vals"].append(s[key] / n)
                a["n"] += n
    return {ph: {"mean": sum(a["vals"]) / len(a["vals"]), "n": a["n"]} for ph, a in acc.items()}


def speed_summary(top):
    """{"n", "max", "median"} of the players' top speeds (m/s)."""
    if not top:
        return {"n": 0, "max": None, "median": None}
    return {"n": len(top), "max": max(top), "median": statistics.median(top)}


def _point(value):
    """A single published value as a reference to mark against."""
    return None if value is None else {"lo": value, "hi": value}


def _count(x):
    return str(int(round(x)))


def _n(count, word):
    """"1 log", "3 logs"."""
    return f"{_count(count)} {word}{'' if int(round(count)) == 1 else 's'}"


def _behaviour_table(rows, refs, counts):
    """Time on the ball, on the move, pressure and marked kicks: side 0, side 1, both."""
    sides = [[r["behaviour"]["teams"][s] for r in rows] for s in (0, 1)]
    both = sides[0] + sides[1]
    groups = [sides[0], sides[1], both]
    out = ["| measure | side 0 | side 1 | both | real | mark | source |", "|---|---|---|---|---|---|---|"]

    def line(label, vals, real, src, marked=True, nd=1):
        mk = mark(vals[2], _point(real)) if marked and real is not None and vals[2] is not None else "-"
        counts[mk] += 1
        out.append(f"| {label} | {fmt(vals[0], nd)} | {fmt(vals[1], nd)} | {fmt(vals[2], nd)} |"
                   f" {'-' if real is None else real} | {mk} | {src} |")

    tob = refs["time_on_ball"]
    tips = [tip_shares(g) for g in groups]
    for kind, title, key in (("gen", "General play", "general"), ("stop", "After a mark or free", "after_mark_or_free")):
        for k, band in enumerate(tob["bands"]):
            line(f"{title}, {band}", [t[kind][k] for t in tips], tob[key][k], tob["src"])
    line("General play, within 2 s", [general_within_2s(g) for g in groups], refs["general_within_2s"]["value"],
         refs["general_within_2s"]["src"])
    otm = refs["on_the_move"]
    # No speed divides "on the move" from "stationary" (speed_cut is null), so the share is not worked out.
    line("Disposals on the move", [None, None, None], otm["value"], otm["src"], marked=False)
    moves = [move_summary(g) for g in groups]
    line("Carrier's speed at disposal, mean (m/s)", [m["mean"] for m in moves], None, "", marked=False, nd=2)
    line("Carrier's speed at disposal, sd (m/s)", [m["sd"] for m in moves], None, "", marked=False, nd=2)
    press = [pressure_shares(g) for g in groups]
    for k, label in enumerate(PRESSURE_LABELS):
        line(label, [p[k] for p in press], refs["pressure"]["values"][k], refs["pressure"]["src"])
    kicks = [marked_kick_summary(g) for g in groups]
    mk_ref = refs["marked_kick"]
    line("Marked kick length (m)", [k["mean"] for k in kicks], mk_ref["mean"], mk_ref["src"])
    line("Marked kick length, sd (m)", [k["sd"] if k["n"] > 1 else None for k in kicks], mk_ref["sd"], mk_ref["src"])
    d = [_disposals(g) for g in groups]
    timed = sum(sum(t["tip"]["gen"]) + sum(t["tip"]["stop"]) for t in both)
    out.append("")
    out.append(f"_Shares are percent of all disposals: {_count(d[2])} ({_count(d[0])} and {_count(d[1])}), {_count(timed)} of"
               f" them timed from a logged gather, mark or free. {_n(kicks[2]['n'], 'marked kick')}."
               f" Side 0 and side 1 are each log's own two sides, added over the ground's logs._")
    out.append("")
    hist = moves[2]["hist"]
    out.append(f"On the move: the real {otm['value']}% is not marked. {otm['gap']}")
    out.append("")
    out.append("| carrier's speed at disposal (m/s) | " + " | ".join(SPEED_BANDS) + " |")
    out.append("|---|" + "---|" * len(SPEED_BANDS))
    out.append("| percent of disposals | " + " | ".join(fmt(_share(h, moves[2]["n"])) for h in hist) + " |")
    out.append("")
    return out


def _shape_tables(rows, field, shape_refs, counts):
    """Men in the ball's zone (the main shape score), then length and width (a rough check)."""
    phases = shape_refs.get("phases", {})
    out = ["### Team shape: men in the ball's zone (the main shape score)", "",
           "| phase | measure | sim | real | mark | source |", "|---|---|---|---|---|---|"]
    zone = phase_means(rows, "in_zone")
    for ph, title in PHASES:
        if ph not in zone:
            continue
        ref = stretched(phases.get(ph, {}).get("in_zone"), field, shape_refs)
        # The centre ball-up's count is reported, never marked (footballing-brain N2).
        mk = "-" if ph == "centre" else mark(zone[ph]["mean"], ref)
        counts[mk] += 1
        out.append(f"| {title} | {IN_ZONE_LABEL} | {fmt(zone[ph]['mean'])} | {ref_text(ref)} | {mk} |"
                   f" {(ref or {}).get('src', '')} |")
    if not zone:
        out.append("| - | - | - | - | - | |")
    out += ["", "_A count of men is never stretched. The centre bounce is reported, not marked._", "",
            "### Team shape: length and width (a rough check: one match, on one ground)", "",
            "| phase | measure | sim | real | mark | source |", "|---|---|---|---|---|---|"]
    means = {key: phase_means(rows, key) for key, _ in SHAPE_ROUGH}
    any_row = False
    for ph, title in PHASES:
        for key, label in SHAPE_ROUGH:
            if ph not in means[key]:
                continue
            any_row = True
            ref = stretched(phases.get(ph, {}).get(key), field, shape_refs)
            mk = mark(means[key][ph]["mean"], ref)
            counts[mk] += 1
            out.append(f"| {title} | {label} | {fmt(means[key][ph]['mean'])} | {ref_text(ref)} | {mk} |"
                       f" {(ref or {}).get('src', '')} |")
    if not any_row:
        out.append("| - | - | - | - | - | |")
    snaps = sum(z["n"] for z in zone.values())
    out += ["", f"_{_count(snaps)} snapshots (one a side: open play every 0.5 s, and each bounce or throw-up)._", ""]
    return out


def _speed_table(rows, refs):
    out = ["### Top speed of each player (m/s)", "", "| log | players 0 to 35 |", "|---|---|"]
    every = []
    for r in rows:
        top = r["behaviour"]["top_speed"]
        every += top
        out.append(f"| {r['log']} | " + " ".join(f"{v:.2f}" for v in top) + " |")
    s = speed_summary(every)
    peak = refs["peak_speed"]
    out += ["", "| measure | sim | real | mark | source |", "|---|---|---|---|---|",
            f"| Fastest man | {fmt(s['max'], 2)} | - | - | |",
            f"| Median of the {s['n']} top speeds | {fmt(s['median'], 2)} | - | - | |",
            f"| A quarter's peak speed, averaged over a team | - | {peak['lo']}..{peak['hi']} | - | {peak['src']} |",
            "", f"_{peak['note']}_", ""]
    return out


def _section_d(rows, refs):
    out = ["### Section D: the game's counts, from the log's events (not marked)", "",
           "| stat | side 0 | side 1 | real, a team a game | source |", "|---|---|---|---|---|"]
    for entry in refs["section_d"].values():
        got = [sum(r["behaviour"]["teams"][s]["events"].get(e, 0) for r in rows for e in entry["events"]) for s in (0, 1)]
        out.append(f"| {entry['label']} | {_count(got[0])} | {_count(got[1])} | {entry['value']} | {entry['src']} |")
    out += ["", f"_{refs['section_d_note']}_", ""]
    return out


def render(rows, refs, shape_refs):
    """The whole report as text."""
    grounds = by_ground(rows)
    base = shape_refs["marvel"]
    out = [f"# Player behaviour against real AFL ({_n(len(rows), 'position log')})", "",
           "Marks: IN within 10% of the real value, NEAR within 20%, OUT beyond that, - not marked."
           " References: afl_behaviour_rates.json and afl_shape_rates.json (each entry names its source).", "",
           "Each ground is marked on its own. A length reference is the paper's value x the ground's real length /"
           f" {base[0]}, a width reference x its real width / {base[1]}; a count of men is never stretched. Grounds:", ""]
    for gkey, grows in grounds:
        out.append(f"- {ground_title(gkey, shape_refs)} ({_n(len(grows), 'log')})")
    out.append("")
    counts = {"IN": 0, "NEAR": 0, "OUT": 0, "-": 0}
    for gkey, grows in grounds:
        secs = sum(float(r.get("secs", 0.0)) for r in grows)
        out += [f"## {ground_title(gkey, shape_refs)}", "",
                f"_{_n(len(grows), 'log')} ({', '.join(str(r['log']) for r in grows)}), {secs:.1f} s of play._", "",
                "### Time on the ball, pressure and marked kicks", ""]
        out += _behaviour_table(grows, refs, counts)
        out += _shape_tables(grows, gkey[1], shape_refs, counts)
        out += _speed_table(grows, refs)
        out += _section_d(grows, refs)
    out += [f"**Marks:** IN {counts['IN']}, NEAR {counts['NEAR']}, OUT {counts['OUT']}, not marked {counts['-']}.", "",
            "## Sources", ""]
    for key, text in refs["sources"].items():
        out.append(f"- {key}: {text}")
    for key in ("Alexander 2019 Fig 2", "Alexander 2021 (median)"):
        if key in shape_refs.get("sources", {}):
            out.append(f"- {key}: {shape_refs['sources'][key]}")
    return "\n".join(out) + "\n"


def load(run):
    """The scored logs of a run, in log-name order."""
    rows = []
    for path in sorted(glob.glob(os.path.join(run, "a_*.jsonl"))):
        with open(path, encoding="utf-8") as f:
            for text in f:
                text = text.strip()
                if not text:
                    continue
                try:
                    r = json.loads(text)
                except ValueError:  # a run stopped mid-write leaves half a line
                    continue
                if "behaviour" in r:
                    rows.append(r)
    return sorted(rows, key=lambda r: str(r.get("log", "")))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run", required=True)
    ap.add_argument("--rates", default=os.path.join(HERE, "afl_behaviour_rates.json"))
    ap.add_argument("--shape-rates", default=os.path.join(HERE, "afl_shape_rates.json"))
    args = ap.parse_args()
    refs, shape_refs = load_refs(args.rates, args.shape_rates)
    rows = load(args.run)
    if not rows:
        raise SystemExit(f"{args.run}: no scored position log (a_*.jsonl with a behaviour block)")
    sys.stdout.write(render(rows, refs, shape_refs))


if __name__ == "__main__":
    main()
