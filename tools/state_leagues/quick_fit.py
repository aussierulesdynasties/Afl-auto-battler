"""Fit the state leagues' quick result model from full-engine state matches (TODO row 128).

Reads the "SQ" lines that tools/audit/state_quick_impl.gd prints (state sides rated from real
2026 stats, played on the full match engine) and writes data/state_leagues/quick_model.csv,
which StateSeason reads to play every state match except the coach's own:

  margin (home minus away points) = home + slope * (home strength - away strength) + N(0, margin_sd)
  total points = total_base + total_slope * (average strength - total_centre) + N(0, total_sd)
  goals = points scored at the measured goal accuracy

A side's strength is the average rating of the side the game's picker names. Every number is
measured, so the coach's full-engine games and the quick games score on one scale.

  python tools/state_leagues/quick_fit.py <audit.log> [<audit.log> ...]
"""
import csv
import os
import statistics as st
import sys

OUT = os.path.join(os.path.dirname(__file__), "..", "..", "data", "state_leagues", "quick_model.csv")


def read(paths):
    rows = []
    for path in paths:
        with open(path, encoding="utf-8", errors="replace") as f:
            for line in f:
                p = line.split()
                if len(p) != 8 or p[0] != "SQ":
                    continue
                hg, hb = map(int, p[6].split("."))
                ag, ab = map(int, p[7].split("."))
                rows.append({"hs": float(p[4]), "as": float(p[5]),
                             "hp": 6 * hg + hb, "ap": 6 * ag + ab, "g": hg + ag, "b": hb + ab})
    return rows


def ols(x, y):
    xm, ym = st.mean(x), st.mean(y)
    b = sum((a - xm) * (c - ym) for a, c in zip(x, y)) / sum((a - xm) ** 2 for a in x)
    a0 = ym - b * xm
    res = [c - (a0 + b * a) for a, c in zip(x, y)]
    return a0, b, st.pstdev(res), xm


def fit(rows):
    gap = [r["hs"] - r["as"] for r in rows]
    margin = [r["hp"] - r["ap"] for r in rows]
    home, slope, margin_sd, _ = ols(gap, margin)
    mean_str = [(r["hs"] + r["as"]) / 2 for r in rows]
    total = [r["hp"] + r["ap"] for r in rows]
    t0, tslope, total_sd, centre = ols(mean_str, total)
    goals = sum(r["g"] for r in rows)
    behinds = sum(r["b"] for r in rows)
    return {
        "home": home, "slope": slope, "margin_sd": margin_sd,
        "total_centre": centre, "total_base": t0 + tslope * centre, "total_slope": tslope,
        "total_sd": total_sd, "accuracy": goals / max(1, goals + behinds),
    }


def main():
    rows = read(sys.argv[1:])
    if len(rows) < 100:
        sys.exit("need at least 100 SQ lines, got %d" % len(rows))
    m = fit(rows)
    src = "full engine, %d state matches (tools/audit/state_quick_impl.gd)" % len(rows)
    with open(OUT, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f, lineterminator="\r\n")
        w.writerow(["key", "value", "source"])
        for k in ("home", "slope", "margin_sd", "total_centre", "total_base", "total_slope",
                  "total_sd", "accuracy"):
            w.writerow([k, "%.4f" % m[k], src])
    for k, v in m.items():
        print("%-13s %.3f" % (k, v))
    print("matches", len(rows), "->", os.path.normpath(OUT))


if __name__ == "__main__":
    main()
