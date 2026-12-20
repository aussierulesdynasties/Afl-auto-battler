"""Builds data/past_fathers.csv: real past players who can be the father of a
made-up father-son draftee (director, 2026-12-07: "Retired, real ages, plus
past greats").

A row is a man who played 100 or more senior games for one club and was on no
list after 2025. Nothing is typed in by hand: every cell is read from files
already in the repo.

  name, dob      data/legacy/<era>/lists.csv (the newest list row that names him)
  games          data/legacy/<era>/season_stats.csv, `gm` summed by club
                 (seasons 1987-2025), plus data/legacy/1990s/careers_before_1990.csv
                 for seasons before 1987
  last_season    the last year he is on a list or has a game
  real_sons      his real sons in the AFL (director, 2026-12-20: "if they already
                 have real sons in the afl, you cant just add extra fictional
                 ones"): a father-son pick in data/legacy/<era>/drafts.csv
                 ("Father-Son ( Name )") or a "son of" row in
                 data/player_relations.csv, matched by the father's name (the
                 drafting club breaks a tie between namesakes). Such a man is
                 never a made-up draftee's father (PastFathers.entries).
  left out       anyone on a 2026 list (data/player_history_2026.csv slug, or the
                 same name and birth date in data/players_enriched_2026.csv
                 or data/list_additions_2026.csv):
                 the game retires those men itself.

Club codes are the game's: Footscray (FOO) is the Western Bulldogs (WBD) and the
Brisbane Bears (BRB) are Brisbane (BRL), as in data/legacy/*/history_*.csv.
Fitzroy stays FIT; the game counts its games for Brisbane (FamilyTies.FS_HEIR).

Run from the repo root:  python tools/past_fathers/build.py [--check]
--check fails if the file on disk is not what the data gives.
"""
import csv
import io
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ERAS = ["1990s", "2000s", "2010s", "2020s"]
OUT = os.path.join(ROOT, "data", "past_fathers.csv")
FS_GAMES = 100
LAST_REAL = 2025
SAME_CLUB = {"FOO": "WBD", "BRB": "BRL"}
HEIR = {"FIT": "BRL"}
SOURCE = "afltables.com/afl/stats/"


def rows(*parts):
    with open(os.path.join(ROOT, *parts), encoding="utf-8", newline="") as f:
        return list(csv.DictReader(f))


def real_sons(men):
    """{id: "Son One;Son Two"} for the men in `men` who have a real son in the AFL."""
    links = []  # (father name, son name, son's club)
    for era in ERAS:
        for r in rows("data", "legacy", era, "drafts.csv"):
            m = re.search(r"\(\s*(.+?)\s*\)", r["flag_detail"]) if r["flag"] == "father_son" else None
            if m:
                links.append((m.group(1), "%s %s" % (r["first"].strip(), r["last"].strip()), r["club"].strip()))
    for r in rows("data", "player_relations.csv"):
        if r["relation"].strip() == "son of":
            links.append(("%s %s" % (r["other_first"].strip(), r["other_last"].strip()),
                          "%s %s" % (r["first"].strip(), r["last"].strip()), r["club"].strip()))
    by_name = {}
    for m in men:
        by_name.setdefault(("%s %s" % (m["first"], m["last"])).lower(), []).append(m)
    sons = {}
    for dad, son, club in links:
        same = by_name.get(dad.lower(), [])
        if len(same) > 1:   # namesakes: the one who played for the son's club
            club = HEIR.get(SAME_CLUB.get(club, club), SAME_CLUB.get(club, club))
            same = [m for m in same if club in {HEIR.get(c, c) for c in m["clubs"]}]
        if len(same) == 1:
            got = sons.setdefault(same[0]["id"], [])
            if son not in got:
                got.append(son)
    return {k: ";".join(sorted(v)) for k, v in sons.items()}


def build():
    who = {}      # afltables_id -> {"first", "last", "dob", "year"}
    last = {}     # afltables_id -> last season
    games = {}    # afltables_id -> {club: games}
    for era in ERAS:
        for r in rows("data", "legacy", era, "lists.csv"):
            aid = r["afltables_id"].strip()
            if aid == "":
                continue
            year = int(r["year"])
            last[aid] = max(last.get(aid, 0), year)
            if r["dob"].strip() != "" and year >= who.get(aid, {"year": 0})["year"]:
                who[aid] = {"first": r["first"].strip(), "last": r["last"].strip(),
                            "dob": r["dob"].strip(), "year": year}
        for r in rows("data", "legacy", era, "season_stats.csv"):
            aid = r["afltables_id"].strip()
            gm = int(float(r["gm"] or 0))
            if aid == "" or gm <= 0:
                continue
            club = SAME_CLUB.get(r["club"], r["club"])
            by = games.setdefault(aid, {})
            by[club] = by.get(club, 0) + gm
            last[aid] = max(last.get(aid, 0), int(r["year"]))
    for r in rows("data", "legacy", "1990s", "careers_before_1990.csv"):
        aid = r["afltables_id"].strip()
        gm = int(float(r["games"] or 0))
        if aid == "" or gm <= 0 or int(r["year"]) >= 1987:
            continue   # 1987 on is in season_stats.csv
        club = SAME_CLUB.get(r["club"], r["club"])
        by = games.setdefault(aid, {})
        by[club] = by.get(club, 0) + gm
    listed_slugs = {r["slug"].strip() for r in rows("data", "player_history_2026.csv")}
    listed_people = {(r["first"].strip().lower(), r["last"].strip().lower(), r["dob"].strip())
                     for r in rows("data", "players_enriched_2026.csv")}
    # Men on a 2026 list who played no 2026 game (the list additions).
    listed_people |= {(r["first"].strip().lower(), r["last"].strip().lower(), r["dob"].strip())
                      for r in rows("data", "list_additions_2026.csv")}
    out = []
    for aid in sorted(games):
        if aid not in who or last.get(aid, 0) > LAST_REAL:
            continue
        w = who[aid]
        slug = aid.rsplit("/", 1)[-1].replace(".html", "")
        if slug in listed_slugs or (w["first"].lower(), w["last"].lower(), w["dob"]) in listed_people:
            continue
        heir = {}
        for club, n in games[aid].items():
            c = HEIR.get(club, club)
            heir[c] = heir.get(c, 0) + n
        if max(heir.values()) < FS_GAMES:
            continue
        by = games[aid]
        out.append({"id": "past_" + slug, "first": w["first"], "last": w["last"], "dob": w["dob"],
                    "last_season": last[aid],
                    "games": ";".join("%s:%d" % (c, by[c]) for c in sorted(by, key=lambda c: (-by[c], c))),
                    "source": SOURCE + aid, "clubs": list(by)})
    sons = real_sons(out)
    for m in out:
        m["real_sons"] = sons.get(m["id"], "")
        del m["clubs"]
    return out


def text(out):
    buf = io.StringIO(newline="")
    w = csv.DictWriter(buf, fieldnames=["id", "first", "last", "dob", "last_season", "games", "source", "real_sons"],
                       lineterminator="\n")
    w.writeheader()
    w.writerows(out)
    return buf.getvalue()


def main():
    body = text(build())
    if "--check" in sys.argv:
        with open(OUT, encoding="utf-8", newline="") as f:
            if f.read() != body:
                print("data/past_fathers.csv is stale: run python tools/past_fathers/build.py")
                return 1
        print("data/past_fathers.csv matches the data")
        return 0
    with open(OUT, "w", encoding="utf-8", newline="") as f:
        f.write(body)
    print("wrote %d men to data/past_fathers.csv" % (body.count("\n") - 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
