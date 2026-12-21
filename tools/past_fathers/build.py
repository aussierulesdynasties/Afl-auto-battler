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
                 data/past_fathers_sons.csv names each such son with his birth
                 date (son_dobs), so the game can give him his father's DNA.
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
## Each real son of a man in OUT, with his birth date (son_dobs).
SONS_OUT = os.path.join(ROOT, "data", "past_fathers_sons.csv")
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
    sons = {}
    for f_id, son in son_links(men):
        got = sons.setdefault(f_id, [])
        if son["name"] not in got:
            got.append(son["name"])
    return {k: ";".join(sorted(v)) for k, v in sons.items()}


def _links():
    """(father name, son dict) for every sourced father-son link. The son dict has
    name, first, last, club (his drafting or listed club), year (his draft year, 0
    when unknown) and dob ("" when the source gives none)."""
    links = []
    for era in ERAS:
        for r in rows("data", "legacy", era, "drafts.csv"):
            m = re.search(r"\(\s*(.+?)\s*\)", r["flag_detail"]) if r["flag"] == "father_son" else None
            if m:
                links.append((m.group(1), {"name": "%s %s" % (r["first"].strip(), r["last"].strip()),
                                           "first": r["first"].strip(), "last": r["last"].strip(),
                                           "club": r["club"].strip(), "year": int(r["year"]), "dob": ""}))
    for r in rows("data", "player_relations.csv"):
        if r["relation"].strip() == "son of":
            links.append(("%s %s" % (r["other_first"].strip(), r["other_last"].strip()),
                          {"name": "%s %s" % (r["first"].strip(), r["last"].strip()),
                           "first": r["first"].strip(), "last": r["last"].strip(),
                           "club": r["club"].strip(), "year": 0, "dob": r["dob"].strip()}))
    return links


def _too_young(dad, son):
    """Whether `dad` was born too late to be `son`'s father: under 15 years before the son's birth date, or, with no
    birth date, before his draft year less 31 (15 years, and a draftee is at least 16)."""
    born = int(str(dad["dob"])[:4]) if str(dad.get("dob", ""))[:4].isdigit() else 0
    if born == 0:
        return False
    if son["dob"][:4].isdigit():
        return int(son["dob"][:4]) - born < 15
    return son["year"] > 0 and son["year"] - born < 31


def son_links(men):
    """(father id, son dict) for the men in `men` with a real son in the AFL, each link
    once (a son named twice, by a draft and by player_relations.csv, keeps the first)."""
    links = _links()
    by_name = {}
    for m in men:
        by_name.setdefault(("%s %s" % (m["first"], m["last"])).lower(), []).append(m)
    out = []
    seen = set()
    for dad, son in links:
        same = by_name.get(dad.lower(), [])
        if len(same) > 1:   # namesakes: the one who played for the son's club
            club = HEIR.get(SAME_CLUB.get(son["club"], son["club"]), SAME_CLUB.get(son["club"], son["club"]))
            same = [m for m in same if club in {HEIR.get(c, c) for c in m["clubs"]}]
        # A father is at least 15 years older than his son, who is at least 16 at his draft: Matthew Richardson
        # (Richmond, 1992 draft) is the son of an Alan Richardson who is not in OUT, never of Collingwood's
        # Alan Richardson, born 1965.
        same = [m for m in same if not _too_young(m, son)]
        if len(same) == 1 and (same[0]["id"], son["name"]) not in seen:
            seen.add((same[0]["id"], son["name"]))
            out.append((same[0]["id"], son))
    return out


def son_dobs(men):
    """Rows for data/past_fathers_sons.csv: each real son of a man in `men` with his
    birth date, so the game finds him by name and birth date (PastFathers.father_of),
    never by name alone (two Callum Browns, two Josh Kennedys are on the lists). The
    birth date is the source's own (player_relations.csv), else the list rows that
    name him at his drafting club in or after his draft year (data/legacy/<era>/lists.csv
    and the 2026 lists; each date they give),
    else the one birth date every list row of that name gives. A son none of these
    finds is left out and printed (one who has not reached a list yet)."""
    listed = {}   # (first, last) lower -> [(year, club, dob)]
    for era in ERAS:
        for r in rows("data", "legacy", era, "lists.csv"):
            if r["dob"].strip() != "":
                listed.setdefault((r["first"].strip().lower(), r["last"].strip().lower()), []).append(
                    (int(r["year"]), SAME_CLUB.get(r["club"].strip(), r["club"].strip()), r["dob"].strip()))
    for name in ("players_enriched_2026.csv", "list_additions_2026.csv", "draftees_2026.csv"):
        for r in rows("data", name):
            if r.get("dob", "").strip() != "":
                listed.setdefault((r["first"].strip().lower(), r["last"].strip().lower()), []).append(
                    (2026, SAME_CLUB.get(r.get("club", "").strip(), r.get("club", "").strip()), r["dob"].strip()))
    out = []
    for f_id, son in son_links(men):
        dobs = [son["dob"]] if son["dob"] != "" else []
        how = "player_relations.csv"
        seen = listed.get((son["first"].lower(), son["last"].lower()), [])
        if not dobs:
            club = SAME_CLUB.get(son["club"], son["club"])
            at_club = sorted({d for (y, c, d) in seen if c == club and y >= son["year"]})
            anywhere = sorted({d for (y, c, d) in seen})
            if at_club:   # two dates at his own club are one man written two ways (Jake Waterman)
                dobs, how = at_club, "list at his drafting club"
            elif len(anywhere) == 1:
                dobs, how = anywhere, "the one list birth date of his name"
        if not dobs:
            print("no birth date for %s, son of %s" % (son["name"], f_id))
        for dob in dobs:
            out.append({"father_id": f_id, "first": son["first"], "last": son["last"], "dob": dob, "how": how})
    out.sort(key=lambda r: (r["father_id"], r["last"], r["first"], r["dob"]))
    return out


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
    sons_rows = son_dobs(out)
    for m in out:
        m["real_sons"] = sons.get(m["id"], "")
        del m["clubs"]
    return out, sons_rows


def text(out):
    buf = io.StringIO(newline="")
    w = csv.DictWriter(buf, fieldnames=["id", "first", "last", "dob", "last_season", "games", "source", "real_sons"],
                       lineterminator="\n")
    w.writeheader()
    w.writerows(out)
    return buf.getvalue()


def sons_text(sons_rows):
    buf = io.StringIO(newline="")
    w = csv.DictWriter(buf, fieldnames=["father_id", "first", "last", "dob", "how"], lineterminator="\n")
    w.writeheader()
    w.writerows(sons_rows)
    return buf.getvalue()


def main():
    men, sons_rows = build()
    files = [(OUT, text(men)), (SONS_OUT, sons_text(sons_rows))]
    if "--check" in sys.argv:
        bad = 0
        for path, body in files:
            name = os.path.relpath(path, ROOT).replace(os.sep, "/")
            with open(path, encoding="utf-8", newline="") as f:
                if f.read() != body:
                    print("%s is stale: run python tools/past_fathers/build.py" % name)
                    bad = 1
                else:
                    print("%s matches the data" % name)
        return bad
    for path, body in files:
        with open(path, "w", encoding="utf-8", newline="") as f:
            f.write(body)
        print("wrote %d rows to %s" % (body.count("\n") - 1, os.path.relpath(path, ROOT).replace(os.sep, "/")))
    return 0


if __name__ == "__main__":
    sys.exit(main())
