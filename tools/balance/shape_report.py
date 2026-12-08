#!/usr/bin/env python3
"""Report of the shape harness (tools/balance.sh shape, TODO row 201).

Reads the worker lines (<run>/a_*.jsonl, and b_*.jsonl for a paired run), each
with the "shape" block tools/balance/shape_probe.gd writes, and prints:

1. The team shape per phase (both sides pooled, one value per match and phase),
   each measure marked against afl_shape_rates.json:
   IN   within 10% of the reference's range (lo..hi);
   NEAR within 20% of it;
   OUT  outside that;
   -    no published reference (the spec says why).
   Each ground is marked on its own (footballing-brain N2; director, 2026-12-05,
   "Stretch to each ground", "Real size"): a length reference is the paper's
   value x the ground's real length / the paper ground's, a width reference x
   its real width / the paper ground's, an area by both, a count of men never
   stretched. The header names each ground's stretch. A match line with no
   "ground" and "field" (a run from before N2) is on the fallback oval.
2. Kicks: length, share of 40 m and longer, switches, backward kicks.
3. A paired run: the called side's change, B - A, with its standard error over
   the paired matches, per phase and measure, and |B-A| > 2 se marked "sig".

Usage: python shape_report.py --run <run dir> [--a=label] [--b=label]
       python shape_report.py --a-run <baseline dir> --run <call dir> --a=label --b=label
         (a shared baseline: both single-arm runs on the same seeds)
"""
import argparse
import glob
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))

PHASES = [
    ("centre", "Centre bounce (at the bounce)"),
    ("stoppage", "Ball-up or throw-in (at the throw)"),
    ("stp_50", "Ball-up or throw-in in either 50"),
    ("stp_mid", "Ball-up or throw-in in midfield"),
    ("kickin", "Kick-in (at the kick)"),
    ("set_shot", "Set shot (at the kick)"),
    ("att_d50", "Our ball, in our defensive 50"),
    ("att_dmid", "Our ball, our half outside the 50"),
    ("att_amid", "Our ball, their half outside the 50"),
    ("att_f50", "Our ball, in our forward 50"),
    ("def_d50", "Their ball, in our defensive 50"),
    ("def_dmid", "Their ball, our half outside the 50"),
    ("def_amid", "Their ball, their half outside the 50"),
    ("def_f50", "Their ball, in their defensive 50"),
    ("con_d50", "Loose ball, in our defensive 50"),
    ("con_dmid", "Loose ball, our half outside the 50"),
    ("con_amid", "Loose ball, their half outside the 50"),
    ("con_f50", "Loose ball, in our forward 50"),
]

MEASURES = [
    ("len", "Length, deepest to furthest man (m)"),
    ("wid", "Width, widest pair across (m)"),
    ("len_p", "Length, 10th-90th percentile (m)"),
    ("wid_p", "Width, 10th-90th percentile (m)"),
    ("area", "Area of the 18 (convex hull, m2)"),
    ("spread", "Spread, mean distance to the team's centre (m)"),
    ("cen_x", "Team centre on the ground (m from centre, + is toward our goal)"),
    ("cen_dx", "Team centre ahead of the ball (m, - is behind)"),
    ("cen_gap", "Distance between the two teams' centres (m)"),
    ("behind", "Men behind the ball (of 18)"),
    ("own_10", "Own men within 10 m of the ball"),
    ("opp_10", "Opponents within 10 m of the ball"),
    ("own_20", "Own men within 20 m of the ball"),
    ("in_zone", "Both teams' men in the ball's quarter of the ground"),
    ("near_opp", "Mean distance to nearest opponent (m)"),
    ("free_5", "Men with no opponent within 5 m"),
    ("carrier_opp", "Ball carrier: nearest opponent (m)"),
]


def load(run, arm):
    rows = {}
    for f in sorted(glob.glob(os.path.join(run, arm + "_*.jsonl"))):
        for line in open(f, encoding="utf-8"):
            line = line.strip()
            if line:
                try:
                    r = json.loads(line)
                except ValueError:  # a run stopped mid-write leaves half a line
                    continue
                if "shape" in r:
                    rows[r["i"]] = r
    return rows


def bucket_means(r, side):
    """{phase: {measure: mean}} for one side of one match."""
    out = {}
    for ph, pair in r["shape"]["buckets"].items():
        s = pair[side]
        n = s.get("n", 0)
        if n <= 0:
            continue
        m = {}
        for key, _ in MEASURES:
            if key == "carrier_opp":
                cn = s.get("carrier_n", 0)
                if cn > 0:
                    m[key] = s[key] / cn
            elif key in s:
                m[key] = s[key] / n
        m["_n"] = n
        out[ph] = m
    return out


def mean_sd(v):
    if not v:
        return float("nan"), float("nan")
    mu = sum(v) / len(v)
    sd = math.sqrt(sum((x - mu) ** 2 for x in v) / max(1, len(v) - 1))
    return mu, sd


def mark(value, ref):
    if not ref or ref.get("lo") is None:
        return "-"
    # The director's pass mark (rule 2.86): IN within 10% of the real range's
    # ends (74-78 m passes from 66.6 to 85.8 m), NEAR within 20%, else OUT.
    lo, hi = ref["lo"], ref["hi"]
    if lo - abs(lo) * 0.1 <= value <= hi + abs(hi) * 0.1:
        return "IN"
    if lo - abs(lo) * 0.2 <= value <= hi + abs(hi) * 0.2:
        return "NEAR"
    return "OUT"


def ground_stretch(field, refs):
    """(length stretch, width stretch) of a ground against the paper's ground (refs["marvel"]).

    field is the ground's real size [length, width] in metres (data/grounds.json);
    None or empty is the fallback oval (refs["fallback"])."""
    base = refs["marvel"]
    size = field if field else refs["fallback"]
    return (size[0] / base[0], size[1] / base[1])


def stretched(ref, field, refs):
    """A reference as it stands on a ground: {"lo", "hi", "paper", "src"}.

    A phase reference holds the paper's own value, how far its reading can be out
    (err) and its stretch kind: len, wid, area (both) or none (a count of men).
    lo..hi is (paper -+ err) x the stretch, to 0.1; paper is the paper's value x
    the stretch. A reference that already has lo and hi (the kicks) is returned
    as it is; None stays None."""
    if not ref or "paper" not in ref:
        return ref
    kl, kw = ground_stretch(field, refs)
    k = {"len": kl, "wid": kw, "area": kl * kw, "none": 1.0}[ref.get("stretch", "none")]
    err = ref.get("err", 0)
    return {"lo": round((ref["paper"] - err) * k, 1), "hi": round((ref["paper"] + err) * k, 1),
            "paper": round(ref["paper"] * k, 3), "src": ref.get("src", "")}


def ground_key(row):
    """(ground, field) a match line is marked on; ("", None) is the fallback oval:
    a line with no ground, or a ground with no published size."""
    field = row.get("field") or None
    ground = row.get("ground") or ""
    if not ground or not field:
        return ("", None)
    return (ground, (float(field[0]), float(field[1])))


def ground_title(key, refs):
    """A ground with its stretch, as the report's header names it."""
    ground, field = key
    kl, kw = ground_stretch(field, refs)
    if not field:
        size = refs["fallback"]
        return (f"fallback oval {size[0]:.1f} x {size[1]:.1f} m (length is goal line to goal line):"
                f" length x{kl:.5f}, width x{kw:.5f}")
    return f"{ground} {field[0]:.1f} x {field[1]:.1f} m: length x{kl:.5f}, width x{kw:.5f}"


def by_ground(rows):
    """[(key, [match lines])]: named grounds in name order, the fallback oval last."""
    groups = {}
    for r in rows:
        groups.setdefault(ground_key(r), []).append(r)
    return sorted(groups.items(), key=lambda kv: (kv[0][0] == "", kv[0][0]))


def fmt(x, nd=1):
    return "-" if x is None or (isinstance(x, float) and math.isnan(x)) else f"{x:.{nd}f}"


def ref_text(ref):
    if not ref or ref.get("lo") is None:
        return "-"
    if ref["lo"] == ref["hi"]:
        return fmt(ref["lo"])
    return f"{fmt(ref['lo'])}..{fmt(ref['hi'])}"


def kick_summary(rows, sides=None):
    tot = {}
    for r in rows.values():
        for side in (sides(r) if sides else (0, 1)):
            for k, v in r["shape"]["kicks"][side].items():
                tot[k] = tot.get(k, 0) + v
    n = tot.get("n", 0)
    if n == 0:
        return {}
    mu = tot["len"] / n
    return {"n": n, "len": mu, "len_sd": math.sqrt(max(0.0, tot["len2"] / n - mu * mu)),
            "long40": tot["long40"] / n, "switch": tot["switch"] / n, "back": tot["back"] / n,
            "across": tot["across"] / n, "gain": tot["gain"] / n, "into_f50": tot["into_f50"] / n}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--run", required=True)
    ap.add_argument("--a", default="base")
    ap.add_argument("--b", default="")
    ap.add_argument("--rates", default=os.path.join(HERE, "afl_shape_rates.json"))
    ap.add_argument("--a-run", default="", help="take arm A from another run dir (its a_*.jsonl) and arm B"
                    " from --run's a_*.jsonl: one shared baseline for many single-arm call runs")
    args = ap.parse_args()
    refs = json.load(open(args.rates, encoding="utf-8")) if os.path.exists(args.rates) else {}
    if "marvel" not in refs or "fallback" not in refs:
        raise SystemExit(f"{args.rates}: needs the paper ground's size (marvel) and the fallback oval's (fallback)")
    if args.a_run:
        A = load(args.a_run, "a")
        B = load(args.run, "a")
    else:
        A = load(args.run, "a")
        B = load(args.run, "b")
    grounds = by_ground(A.values())
    print(f"# Team shape against real AFL ({len(A)} matches, arm A: {args.a})\n")
    print("Each value is the mean over matches of that match's mean in the phase, both sides pooled;"
          " sd is across matches. Reference: afl_shape_rates.json (each entry names its source).\n")
    print("Each ground is marked on its own. A length reference is the paper's value x the ground's real"
          f" length / {refs['marvel'][0]}, a width reference x its real width / {refs['marvel'][1]}, an area by"
          " both (real size: data/grounds.json); a count of men is never stretched. Grounds:\n")
    for gkey, rows in grounds:
        print(f"- {ground_title(gkey, refs)} ({len(rows)} match{'' if len(rows) == 1 else 'es'})")
    print()
    counts = {"IN": 0, "NEAR": 0, "OUT": 0, "-": 0}
    for gkey, rows in grounds:
        print(f"## {ground_title(gkey, refs)}\n")
        for ph, title in PHASES:
            vals = {}
            for r in rows:
                for side in (0, 1):
                    m = bucket_means(r, side).get(ph)
                    if m:
                        for key in m:
                            vals.setdefault(key, []).append(m[key])
            if not vals:
                continue
            print(f"### {title}\n")
            print("| measure | sim | sd | real | mark | source |")
            print("|---|---|---|---|---|---|")
            for key, label in MEASURES:
                if key not in vals:
                    continue
                mu, sd = mean_sd(vals[key])
                ref = stretched(refs.get("phases", {}).get(ph, {}).get(key)
                                or refs.get("phases", {}).get("*", {}).get(key), gkey[1], refs)
                mk = mark(mu, ref)
                counts[mk] += 1
                print(f"| {label} | {fmt(mu)} | {fmt(sd)} | {ref_text(ref)} | {mk} | {(ref or {}).get('src', '')} |")
            print(f"\n_{sum(vals['_n']):.0f} snapshots._\n")
    ks = kick_summary(A)
    if ks:
        print("## Kicks in general play (and kick-ins), every ground together\n")
        print("| measure | sim | real | mark | source |")
        print("|---|---|---|---|---|")
        kref = refs.get("kicks", {})
        for key, label in [("len", "Mean kick length (m)"), ("len_sd", "Kick length sd (m)"),
                           ("long40", "Share 40 m and longer"), ("switch", "Share that switch play"),
                           ("back", "Share kicked backward"), ("across", "Mean move across the ground (m)"),
                           ("gain", "Mean ground made (m)"), ("into_f50", "Share that enter the forward 50")]:
            ref = kref.get(key)
            mk = mark(ks[key], ref)
            counts[mk] += 1
            nd = 3 if key in ("long40", "switch", "back", "into_f50") else 1
            print(f"| {label} | {fmt(ks[key], nd)} | {ref_text(ref)} | {mk} | {(ref or {}).get('src', '')} |")
        print(f"\n_{ks['n']} kicks. A switch: the ball crosses the centre line of the ground lengthways,"
              " from 10 m or more off it, moving 25 m or more across._\n")
    print(f"**Marks:** IN {counts['IN']}, NEAR {counts['NEAR']}, OUT {counts['OUT']}, no reference {counts['-']}.\n")
    if not B:
        return
    pairs = [i for i in A if i in B]
    print(f"# The call: B ({args.b}) against A ({args.a}), the called side, {len(pairs)} paired matches\n")
    print("B - A is the mean over paired matches of the called side's per-match mean; se from the"
          " paired differences; sig when |B-A| > 2 se.\n")
    for ph, title in PHASES:
        lines = []
        for key, label in MEASURES:
            d = []
            av = []
            for i in pairs:
                s = A[i].get("called", i % 2)
                ma = bucket_means(A[i], s).get(ph, {})
                mb = bucket_means(B[i], s).get(ph, {})
                if key in ma and key in mb:
                    d.append(mb[key] - ma[key])
                    av.append(ma[key])
            if len(d) < 3:
                continue
            mu, sd = mean_sd(d)
            se = sd / math.sqrt(len(d))
            lines.append(f"| {label} | {fmt(mean_sd(av)[0])} | {fmt(mean_sd(av)[0] + mu)} | {mu:+.2f} | {se:.2f} |"
                         f" {'sig' if abs(mu) > 2 * se else ''} |")
        if lines:
            print(f"## {title}\n")
            print("| measure | A | B | B-A | se | |")
            print("|---|---|---|---|---|---|")
            print("\n".join(lines) + "\n")
    called = lambda r: (r.get("called", r["i"] % 2),)
    ka = kick_summary({i: A[i] for i in pairs}, called)
    kb = kick_summary({i: B[i] for i in pairs}, called)
    if ka and kb:
        print("## The called side's kicks\n")
        print("| measure | A | B | B-A |")
        print("|---|---|---|---|")
        for key in ("len", "long40", "switch", "back", "across", "gain"):
            nd = 3 if key in ("long40", "switch", "back") else 1
            print(f"| {key} | {fmt(ka[key], nd)} | {fmt(kb[key], nd)} | {kb[key] - ka[key]:+.{nd}f} |")
        print()
    pa = [A[i]["shape"]["pair"] for i in pairs if "pair" in A[i]["shape"] and "pair" in B[i]["shape"]]
    pb = [B[i]["shape"]["pair"] for i in pairs if "pair" in A[i]["shape"] and "pair" in B[i]["shape"]]
    if pa:
        print("## The named pair (our man to his opponent, open play)\n")
        print("Our man: the tagger (in the no-tag arm, the man who would tag) or the defender switched on to"
              " their best forward (in the no-switch arm, the same defender).\n")
        print("| measure | A | B | B-A | se |")
        print("|---|---|---|---|---|")
        for key, nk, lab in (("dist", "n", "Distance to his man (m)"), ("within5", "n", "Share of time within 5 m"),
                             ("goal", "n", "Distance to the goal he defends (m)"),
                             ("def_dist", "def_n", "Distance to his man, his side defending (m)"),
                             ("def_within5", "def_n", "Share within 5 m, his side defending"),
                             ("held_dist", "held_n", "Distance, his side defending, match-up on (m)"),
                             ("held_within5", "held_n", "Share within 5 m, his side defending, match-up on")):
            d = [b[key] / b[nk] - a[key] / a[nk] for a, b in zip(pa, pb) if a.get(nk) and b.get(nk)]
            av = [a[key] / a[nk] for a in pa if a.get(nk)]
            bv = [b[key] / b[nk] for b in pb if b.get(nk)]
            if not bv:
                continue
            # Each arm's own mean over the matches that have the measure (the match-up rows
            # exist in A only where its own match-ups happen to pair these two); B-A over
            # the matches both have, and only when most of them do.
            a_txt = fmt(mean_sd(av)[0], 2) if av else "-"
            if len(d) * 2 >= len(pb):
                mu, sd = mean_sd(d)
                diff = f"{mu:+.2f} | {sd / math.sqrt(max(1, len(d))):.2f}"
            else:
                diff = "- | -"
            print(f"| {lab} | {a_txt} | {fmt(mean_sd(bv)[0], 2)} | {diff} |")
        print()
    ta = [A[i]["shape"]["tag"][A[i].get("called", i % 2)] for i in pairs]
    tb = [B[i]["shape"]["tag"][B[i].get("called", i % 2)] for i in pairs]
    na, nb = sum(t["n"] for t in ta), sum(t["n"] for t in tb)
    if na or nb:
        print("## The tag (called side's tagger to his man, open play)\n")
        for lab, ts, n in (("A", ta, na), ("B", tb, nb)):
            if n:
                print(f"- {lab}: mean {sum(t['dist'] for t in ts) / n:.1f} m, within 5 m"
                      f" {sum(t['within5'] for t in ts) / n:.0%} of {n} samples")
            else:
                print(f"- {lab}: no tag on")
        print()


if __name__ == "__main__":
    main()
