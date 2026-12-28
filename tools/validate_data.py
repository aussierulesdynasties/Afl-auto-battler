#!/usr/bin/env python3
"""
Integrity check for data/players_2026.csv and the bio columns of
data/players_enriched_2026.csv.

Re-sums every club's per-player stats and compares them against the club
aggregate ("N players used") totals that AFL Tables publishes at the foot of
each club table on https://afltables.com/afl/stats/2026.html.

This catches transcription errors: a mis-read digit in any player row shows up
as a column-level mismatch for that club. The published totals are embedded
below as captured from the source page.

    python3 tools/validate_data.py

The bio check guards identity: heights and birth dates are looked up by
name, and AFL history reuses names (Jack Henry 1944 and 2018), so every row
must fit a 2026 list and the known namesakes must carry their own facts.

Exit code 0 = every available check passed, 1 = at least one mismatch.
"""

from __future__ import annotations

import collections
import csv
import json
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CSV_PATH = os.path.join(ROOT, "data", "players_2026.csv")
ENRICHED_PATH = os.path.join(ROOT, "data", "players_enriched_2026.csv")
sys.path.insert(0, os.path.join(ROOT, "tools"))
import enrich_from_open_sources as enrich  # noqa: E402

# Every 2026 player AFL Tables disambiguates from a namesake (its player page
# carries a number: Jack_Henry1.html), with the date of birth and height from
# that page. A name-only join once gave each of these someone else's height.
# Heights are his club's published list (Footywire, 11 Dec 2026) where it lists
# him: AFL Tables keeps the figure from early in a career and does not update it.
# (first, last, club, dob, height_cm)
NAMESAKES = [
    ("Archie", "Roberts", "ESS", "2005-11-18", 184),
    ("Arthur", "Jones", "WBD", "2003-07-18", 180),
    ("Bailey", "Williams", "WBD", "1997-10-10", 190),
    ("Bailey", "Williams", "WCE", "2000-04-17", 201),
    ("Billy", "Wilson", "CAR", "2005-06-16", 183),
    ("Callum", "Brown", "GWS", "2000-08-15", 188),
    ("Charlie", "Cameron", "BRL", "1994-07-05", 180),
    ("Charlie", "West", "COL", "2006-02-01", 194),
    ("Harry", "Jones", "ESS", "2001-02-25", 196),
    ("Jack", "Buckley", "GWS", "1997-12-17", 195),
    ("Jack", "Carroll", "STK", "2002-12-20", 188),
    ("Jack", "Dalton", "HAW", "2007-04-05", 178),
    ("Jack", "Graham", "WCE", "1998-02-25", 181),
    ("Jack", "Henry", "GEE", "1998-08-29", 192),
    ("Jack", "Ross", "RIC", "2000-09-03", 187),
    ("Jack", "Williams", "WCE", "2003-12-01", 198),
    ("Jamie", "Elliott", "COL", "1992-08-21", 178),
    ("Luke", "Trainor", "RIC", "2006-04-10", 193),
    ("Matthew", "Kennedy", "WBD", "1997-04-06", 188),
    ("Maurice", "Rioli", "RIC", "2002-09-01", 179),
    ("Sam", "Butler", "HAW", "2003-02-10", 184),
    ("Tom", "Lynch", "RIC", "1992-10-31", 199),
    ("Will", "Hayes", "COL", "2006-05-16", 180),
]
# AFL heights outside this are a data error, not a player (Caleb Daniel 168,
# Mason Cox 211 are the real extremes).
HEIGHT_RANGE = (160, 215)

EXPECTED_FIELDS = 29

# Column order of the published totals row. "DA" is the disposal *average* and
# is deliberately skipped (it is derived, not additive).
TOTAL_COLS = [
    "ki", "mk", "hb", "di", "DA", "gl", "bh", "ho", "tk", "rb", "if50",
    "cl", "cg", "ff", "fa", "br", "cp", "up", "cm", "mi", "onepct", "bo", "ga",
]

# club -> (players_used, totals row in TOTAL_COLS order, "x" marks the DA slot)
PUBLISHED = {
    "GWS": (37, "4820 1987 3958 8778 x 300 230 790 1405 954 1236 818 1374 379 483 63 3101 5422 170 266 1100 192 214"),
    "HAW": (40, "5584 2439 3929 9513 x 356 265 1071 1459 967 1416 929 1424 460 457 86 3254 5939 243 333 1011 197 262"),
    "MEL": (37, "4970 2035 3572 8542 x 346 232 974 1405 925 1362 879 1300 431 411 86 3200 5072 247 311 987 242 263"),
    "NTH": (36, "4895 2302 3733 8628 x 280 195 710 1287 916 1117 815 1252 458 475 67 2773 5609 215 322 886 177 201"),
    "PAD": (39, "4967 2209 2863 7830 x 255 224 927 1257 866 1156 838 1318 435 428 61 2859 4720 191 301 932 152 199"),
    "RIC": (41, "4405 1891 3320 7725 x 209 177 660 1166 938 1082 768 1296 428 431 15 2800 4680 199 229 957 154 152"),
    "STK": (36, "5148 2270 3835 8983 x 293 230 702 1302 894 1201 859 1297 432 392 71 2993 5740 204 294 960 231 213"),
    "SYD": (36, "5142 1948 4414 9556 x 406 264 981 1537 1047 1509 941 1503 518 481 102 3467 5729 239 341 1235 370 298"),
    "WCE": (40, "4555 1927 3252 7807 x 226 212 788 1326 873 1133 796 1323 460 475 31 2917 4717 180 223 911 187 162"),
    "WBD": (39, "5213 2124 3747 8960 x 298 226 742 1420 981 1288 961 1360 469 466 62 3210 5499 188 289 1271 200 224"),
}

# Player counts published for every club (totals rows for the first eight clubs
# were not captured, but the "N players used" figures were).
PLAYER_COUNTS = {
    "ADE": 38, "BRL": 35, "CAR": 39, "COL": 35, "ESS": 41, "FRE": 32,
    "GEE": 32, "GCS": 36, "GWS": 37, "HAW": 40, "MEL": 37, "NTH": 36,
    "PAD": 39, "RIC": 41, "STK": 36, "SYD": 36, "WCE": 40, "WBD": 39,
}

CLUB_ORDER = list(PLAYER_COUNTS)

NUMERIC_FIELDS = [c for c in TOTAL_COLS if c != "DA"]


def check_identity_rules() -> list[str]:
    """The matcher never takes a namesake: unit cases from real collisions."""
    problems = []
    old = {"born_date": "1922-01-21", "debut_date": "10-07-1944", "height": "168"}
    new = {"born_date": "1998-08-29", "debut_date": "28-03-2018", "height": "191"}
    wbd = {"born_date": "1997-10-10", "debut_date": "11-05-2016", "height": "187"}
    wce = {"born_date": "2000-04-17", "debut_date": "22-08-2020", "height": "199"}
    west = {"born_date": "1884-05-19", "debut_date": "22-07-1903", "height": ""}
    cases = [
        ("Jack Henry by birth date", enrich.resolve_identity([old, new], "1998-08-29"), new),
        ("Jack Henry, no birth date: only one fits 2026", enrich.resolve_identity([old, new], ""), new),
        ("A historical namesake's birth date is not trusted", enrich.resolve_identity([old, new], "1922-01-21"), new),
        ("Two current Bailey Williams, by birth date", enrich.resolve_identity([wbd, wce], "2000-04-17"), wce),
        ("Two current Bailey Williams, no birth date: no guess", enrich.resolve_identity([wbd, wce], ""), None),
        ("Only an 1884 namesake: unknown, not his height", enrich.resolve_identity([west], "2006-02-01"), None),
        ("Birth date matches no record: unknown", enrich.resolve_identity([wbd], "2001-01-01"), None),
    ]
    for label, got, want in cases:
        if got is not want:
            problems.append(f"identity rule: {label}")
    if enrich.clean_measure("-1") != "" or enrich.clean_measure("0") != "" or enrich.clean_measure("191") != "191":
        problems.append("identity rule: -1 / 0 heights must read as unknown")
    if enrich.age_on("2005-11-18") != "20" or enrich.age_on("1998-08-29") != "28":
        problems.append("identity rule: age_on is off")
    return problems


def check_fictional_identity() -> list[str]:
    """data/fictional_identity.json (FL-005): cosmetic nicknames for the
    fictional surnames and harmless interests. Every surname key is one the
    game generates, nicknames are short single words, interests are lower-case
    phrases with no full stop (the profile adds it), and the shares are 0-1."""
    problems: list[str] = []
    path = os.path.join(ROOT, "data", "fictional_identity.json")
    with open(path, encoding="utf-8") as f:
        d = json.load(f)
    with open(os.path.join(ROOT, "scripts", "core", "GameDB.gd"), encoding="utf-8") as f:
        gd = f.read()
    block = gd[gd.index("const FICTIONAL_LAST_NAMES"):]
    block = block[:block.index("]")]
    surnames = set(re.findall(r'"([^"]+)"', block))
    for last, opts in d["nicknames"].items():
        if last not in surnames:
            problems.append(f"fictional identity: {last} is not a fictional surname")
        for n in opts:
            if not (2 <= len(n) <= 16) or " " in n:
                problems.append(f"fictional identity: nickname {n!r} for {last} is not one short word")
    for i in d["interests"]:
        if i != i.strip() or i.endswith(".") or not i[:1].islower():
            problems.append(f"fictional identity: interest {i!r} should be a lower-case phrase without a full stop")
    for k in ("nickname_share", "interest_share"):
        if not 0 <= float(d[k]) <= 1:
            problems.append(f"fictional identity: {k} out of range")
    print(f"  fictional identity: {len(d['nicknames'])} surnames with a nickname, {len(d['interests'])} interests")
    return problems


def check_bio() -> list[str]:
    """Heights, birth dates and debuts in the enriched CSV fit a 2026 list."""
    problems: list[str] = []
    with open(ENRICHED_PATH, newline="", encoding="utf-8") as fh:
        rows = list(csv.DictReader(fh))
    print(f"\n{ENRICHED_PATH}")
    for r in rows:
        who = f"{r['first']} {r['last']} ({r['club']})"
        try:
            h = float(r["height_cm"])
        except ValueError:
            h = 0.0
        if not HEIGHT_RANGE[0] <= h <= HEIGHT_RANGE[1]:
            problems.append(f"{who}: height {r['height_cm']!r} is missing or impossible")
        if not enrich.plausible_dob(r["dob"]):
            problems.append(f"{who}: born {r['dob']!r}, not a 2026 list player")
        elif r["age"] != enrich.age_on(r["dob"]):
            problems.append(f"{who}: age {r['age']} does not match born {r['dob']}")
        if r["debut"] and not enrich.plausible_record({"born_date": r["dob"], "debut_date": r["debut"]}):
            problems.append(f"{who}: debut {r['debut']} is impossible for born {r['dob']} (a namesake's record)")
    for first, last, club, dob, height in NAMESAKES:
        hits = [r for r in rows if r["first"] == first and r["last"] == last and r["club"] == club]
        if len(hits) != 1 or hits[0]["dob"] != dob or hits[0]["height_cm"] != str(height):
            got = [(r["dob"], r["height_cm"]) for r in hits]
            problems.append(f"namesake {first} {last} ({club}): want born {dob}, {height} cm; got {got}")
    print(f"  {len(rows)} players; {len(NAMESAKES)} AFL Tables namesakes pinned")
    return problems


def check_afl_ladders() -> list[str]:
    """tools/balance/afl_ladders.json (real-AFL reference): every season has
    16-18 clubs, every premier and finals club is on that year's ladder
    (2020 has no ladder here, so its clubs are only checked against its own
    finals), and every finals winner is one of the two clubs or a draw."""
    import json

    path = os.path.join(ROOT, "tools", "balance", "afl_ladders.json")
    if not os.path.exists(path):
        return []
    problems: list[str] = []
    with open(path, encoding="utf-8") as f:
        doc = json.load(f)
    for year, rows in doc.get("seasons", {}).items():
        if not 16 <= len(rows) <= 18:
            problems.append(f"afl_ladders {year}: {len(rows)} clubs")
    finals = doc.get("finals", {})
    for year, games in finals.items():
        for hi, lo, win in games:
            if win not in (hi, lo, "draw"):
                problems.append(f"afl_ladders {year}: winner {win} is not {hi} or {lo}")
        clubs = {c for g in games for c in g[:2]}
        prem = doc.get("premiers", {}).get(year)
        if not prem:
            problems.append(f"afl_ladders {year}: no premier")
            continue
        if prem["club"] not in clubs:
            problems.append(f"afl_ladders {year}: premier {prem['club']} not in that year's finals")
        n = len(doc["seasons"].get(year, [])) or 18
        if not 1 <= prem["ladder_position"] <= n:
            problems.append(f"afl_ladders {year}: premier ladder position {prem['ladder_position']}")
    for year in doc.get("seasons", {}):
        if year not in doc.get("premiers", {}) or year not in finals:
            problems.append(f"afl_ladders {year}: season without premiers or finals")
    print(f"  afl ladders: {len(doc.get('seasons', {}))} seasons, {len(finals)} finals series checked")
    return problems


# GameDB.GUERNSEY_DESIGNS, without the coach's suit and the Tasmania map.
DESIGNS = {"plain", "stripes", "hoops", "sash", "yoke", "band", "chevrons", "panels",
           "chevron", "sides", "tiers", "shoulders"}


def check_player_origin() -> list[str]:
    """data/player_origin_2026.csv (tools/build_player_origin.py): one row per
    player in data/players_2026.csv, each state a known one or blank, a source
    wherever a state is set. Coverage is printed."""
    problems: list[str] = []
    states = {"VIC", "SA", "WA", "NSW", "QLD", "TAS", "NT", "ACT", "INT", ""}
    with open(os.path.join(ROOT, "data", "player_origin_2026.csv"), encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    with open(os.path.join(ROOT, "data", "players_2026.csv"), encoding="utf-8", newline="") as f:
        players = {(r["club"], r["num"]) for r in csv.DictReader(f)}
    with open(os.path.join(ROOT, "data", "players_enriched_2026.csv"), encoding="utf-8", newline="") as f:
        loaded = {(r["club"], r["num"], r["first"], r["last"]) for r in csv.DictReader(f)}
    for r in rows:
        if (r["club"], r["num"], r["first"], r["last"]) not in loaded:
            problems.append(f"player origin {r['club']} {r['num']} {r['first']} {r['last']}: no such player in players_enriched_2026.csv (the game matches on club, number and name)")
    seen = {(r["club"], r["num"]) for r in rows}
    if seen != players:
        problems.append(f"player origin: {len(players - seen)} players missing, {len(seen - players)} not on a list")
    for r in rows:
        who = f"{r['club']} {r['num']} {r['first']} {r['last']}"
        if r["state"] not in states:
            problems.append(f"player origin {who}: state {r['state']!r} is not one of VIC SA WA NSW QLD TAS NT ACT INT or blank")
        if r["state"] and not r["source"]:
            problems.append(f"player origin {who}: a state with no source")
    have = sum(1 for r in rows if r["state"])
    print(f"  player origin: {have} of {len(rows)} players have a state ({100 * have // max(1, len(rows))}%)")
    return problems


def check_list_types() -> list[str]:
    """data/list_types_2026.csv: the rookie-listed players among those with a
    2026 game (DraftGuru's 2026 lists). Each row names a player in
    players_enriched_2026.csv by club, first and last name (GameDB matches on
    those), once, as rookie or cat_b, with a source."""
    problems: list[str] = []
    with open(os.path.join(ROOT, "data", "list_types_2026.csv"), encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    with open(ENRICHED_PATH, encoding="utf-8", newline="") as f:
        loaded = {(r["club"], r["first"].lower(), r["last"].lower()) for r in csv.DictReader(f)}
    seen: set = set()
    for r in rows:
        key = (r["club"], r["first"].lower(), r["last"].lower())
        who = f"{r['club']} {r['first']} {r['last']}"
        if key in seen:
            problems.append(f"list type {who}: listed twice")
        seen.add(key)
        if key not in loaded:
            problems.append(f"list type {who}: no such player in players_enriched_2026.csv")
        if r["list"] not in ("rookie", "cat_b"):
            problems.append(f"list type {who}: list {r['list']!r} is not rookie or cat_b")
        if not r["source_url"].startswith("http") or not r["checked"]:
            problems.append(f"list type {who}: needs a source URL and a checked date")
    print(f"  list types: {len(rows)} rookie-listed players with a 2026 game")
    return problems


# traded, a free agent, a player another club delisted and then signed as a
# delisted free agent, or one it took in a pre-draft selection.
MOVE_KINDS = ("traded", "free_agent", "delisted_free_agent", "pre_draft")


def check_club_moves() -> list[str]:
    """data/club_moves_2026.csv: players who changed club in the 2026 trade
    period and free agency. Each one is a player on a 2026 list at his from
    club (the 2026 season record, players_2026.csv, is not edited), the to club
    is another real club, the kind is known, the date is inside the trade
    period, a source is given, no player appears twice, and nobody who moved
    is also in departures_2026.csv (a player on a new list is not leaving)."""
    problems: list[str] = []
    path = os.path.join(ROOT, "data", "club_moves_2026.csv")
    with open(path, encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    with open(ENRICHED_PATH, encoding="utf-8", newline="") as f:
        listed = {(r["first"], r["last"], r["dob"]): r["club"] for r in csv.DictReader(f)}
    with open(os.path.join(ROOT, "data", "list_additions_2026.csv"), encoding="utf-8", newline="") as f:
        for r in csv.DictReader(f):
            listed[(r["first"], r["last"], r["dob"])] = r["club"]
    with open(os.path.join(ROOT, "data", "departures_2026.csv"), encoding="utf-8", newline="") as f:
        departed = {(r["first"], r["last"], r["dob"]) for r in csv.DictReader(f)}
    seen: set = set()
    for r in rows:
        key = (r["first"], r["last"], r["dob"])
        who = f"{r['first']} {r['last']}"
        if key in seen:
            problems.append(f"club move {who}: listed twice")
        seen.add(key)
        if listed.get(key) != r["from_club"]:
            problems.append(f"club move {who}: not on {r['from_club']}'s 2026 list (the data has {listed.get(key)!r})")
        if r["to_club"] not in CLUB_ORDER or r["to_club"] == r["from_club"]:
            problems.append(f"club move {who}: to club {r['to_club']!r} is not another club")
        if r["kind"] not in MOVE_KINDS:
            problems.append(f"club move {who}: kind {r['kind']!r} is not one of {', '.join(MOVE_KINDS)}")
        # DraftGuru lists a delisted free agent's or pre-draft signing, not its date.
        undated = r["kind"] in ("delisted_free_agent", "pre_draft") and r["announced"] == ""
        if not undated and not "2026-10-01" <= r["announced"] <= "2026-11-30":
            problems.append(f"club move {who}: announced {r['announced']!r} is outside the 2026 trade period and free agency")
        if r["list"] not in ("", "senior", "rookie", "cat_b"):
            problems.append(f"club move {who}: list {r['list']!r} is not senior, rookie or cat_b")
        if not r["source_url"].startswith("http") or not r["checked"]:
            problems.append(f"club move {who}: needs a source URL and a checked date")
        if key in departed:
            problems.append(f"club move {who}: also in departures_2026.csv")
    print(f"  club moves: {len(rows)} players changed club")
    return problems


SIGNING_KINDS = ("relisted", "rookie_draft", "signed", "upgraded")


def check_list_signings() -> list[str]:
    """data/list_signings_2026.csv: who joined a 2027 list after the 2026
    National Draft. A re-listed man was delisted (not retired) by his from
    club in departures_2026.csv; an upgraded man was a rookie on the same club's
    2026 list; anyone else is on no 2026 list. Each club is
    a real club, the kind and list are known, a source and checked date are
    given, and no player appears twice."""
    problems: list[str] = []
    path = os.path.join(ROOT, "data", "list_signings_2026.csv")
    if not os.path.exists(path):
        return problems
    with open(path, encoding="utf-8", newline="") as f:
        rows = list(csv.DictReader(f))
    with open(ENRICHED_PATH, encoding="utf-8", newline="") as f:
        listed = {(r["first"], r["last"], r["dob"]) for r in csv.DictReader(f)}
    with open(os.path.join(ROOT, "data", "list_additions_2026.csv"), encoding="utf-8", newline="") as f:
        listed |= {(r["first"], r["last"], r["dob"]) for r in csv.DictReader(f)}
    with open(os.path.join(ROOT, "data", "departures_2026.csv"), encoding="utf-8", newline="") as f:
        departed = {(r["first"], r["last"], r["dob"]): r for r in csv.DictReader(f)}
    with open(os.path.join(ROOT, "data", "list_types_2026.csv"), encoding="utf-8", newline="") as f:
        rookies = {(r["first"], r["last"], r["dob"], r["club"]) for r in csv.DictReader(f)}
    seen: set = set()
    for r in rows:
        key = (r["first"], r["last"], r["dob"])
        who = f"{r['first']} {r['last']}"
        if key in seen:
            problems.append(f"signing {who}: listed twice")
        seen.add(key)
        if r["club"] not in CLUB_ORDER:
            problems.append(f"signing {who}: club {r['club']!r} is not a club")
        if r["kind"] not in SIGNING_KINDS:
            problems.append(f"signing {who}: kind {r['kind']!r} is not one of {', '.join(SIGNING_KINDS)}")
        if r["list"] not in ("senior", "rookie", "cat_b"):
            problems.append(f"signing {who}: list {r['list']!r} is not senior, rookie or cat_b")
        if r["kind"] == "relisted":
            d = departed.get(key)
            if d is None or d["kind"] == "retired" or d["club"] != r["from_club"]:
                problems.append(f"signing {who}: re-listed, but not delisted by {r['from_club']} in departures_2026.csv")
        elif r["kind"] == "upgraded":
            if (*key, r["club"]) not in rookies or key in departed or r["list"] != "senior":
                problems.append(f"signing {who}: upgraded, but not a 2026 rookie of {r['club']} still there, or not to the senior list")
        elif key in listed:
            problems.append(f"signing {who}: on a 2026 list, so not new (a delisted man taken back is 'relisted')")
        if not r["source_url"].startswith("http") or not r["checked"]:
            problems.append(f"signing {who}: needs a source URL and a checked date")
    up = sum(r["kind"] == "upgraded" for r in rows)
    print(f"  list signings: {len(rows) - up} joined a list after the 2026 National Draft, {up} rookies upgraded")
    return problems


def check_trade_volume() -> list[str]:
    """tools/balance/afl_trade_volume.json: real AFL trade volume per year
    (DraftGuru). Counts must be sane: at least one player moved per player
    trade, player trades plus pick-only trades equal the total, 18 clubs at
    most, and a player-initiated count (when given) cannot exceed the players."""
    problems: list[str] = []
    path = os.path.join(ROOT, "tools", "balance", "afl_trade_volume.json")
    with open(path, encoding="utf-8") as f:
        years = json.load(f)["years"]
    for y, v in years.items():
        if v["player_trades"] + v["pick_only_trades"] != v["total_trades"]:
            problems.append(f"trade volume {y}: player + pick-only trades != total")
        if v["players_moved"] < v["player_trades"]:
            problems.append(f"trade volume {y}: players moved {v['players_moved']} < player trades {v['player_trades']}")
        if not 10 <= v["total_trades"] <= 100:
            problems.append(f"trade volume {y}: {v['total_trades']} trades is not a sane year")
        if not 1 <= v["clubs_in_a_trade"] <= 18:
            problems.append(f"trade volume {y}: {v['clubs_in_a_trade']} clubs in a trade")
        pi = v.get("player_initiated")
        if pi is not None and not 0 <= pi <= v["players_moved"]:
            problems.append(f"trade volume {y}: player-initiated {pi} out of range")
    print(f"  trade volume: {len(years)} years checked")
    return problems


def check_forge_locations() -> list[str]:
    """data/forge_locations.json (Club Forge location library, ARD-M7-009):
    unique ids, the required fields, a ground and a source on every entry, the
    mandatory Northern Territory places present, ACT entries as districts, no
    place an AFL club already represents, and no coordinates."""
    import json

    path = os.path.join(ROOT, "data", "forge_locations.json")
    if not os.path.exists(path):
        return []
    problems: list[str] = []
    with open(path, encoding="utf-8") as f:
        places = json.load(f).get("locations", [])
    afl = {"adelaide", "brisbane", "carlton", "collingwood", "essendon", "fremantle",
           "geelong", "gold coast", "greater western sydney", "hawthorn", "melbourne",
           "north melbourne", "port adelaide", "richmond", "st kilda", "sydney",
           "west coast", "western bulldogs", "tasmania", "canberra"}
    required = ("id", "place", "state", "ground", "heritage", "sources")
    seen: set[str] = set()
    for e in places:
        who = e.get("id", "?")
        for k in required:
            if not e.get(k):
                problems.append(f"forge location {who}: missing {k}")
        if who in seen:
            problems.append(f"forge location {who}: duplicate id")
        seen.add(who)
        if e.get("place", "").strip().lower() in afl:
            problems.append(f"forge location {who}: an AFL club already represents it")
        if e.get("state") == "ACT" and "canberra" == e.get("place", "").strip().lower():
            problems.append(f"forge location {who}: ACT entries are districts")
        for t in e.get("pattern_tags", []):
            if t not in DESIGNS:
                problems.append(f"forge location {who}: pattern tag {t!r} is not a guernsey design")
        for k in ("lat", "lng", "latitude", "longitude"):
            if k in e:
                problems.append(f"forge location {who}: no coordinates ({k})")
    for must in ("darwin", "alice-springs"):
        if must not in seen:
            problems.append(f"forge location {must}: mandatory place missing")
    print(f"  forge locations: {len(places)} entries checked")
    return problems


def check_role_rates() -> list[str]:
    """tools/balance/afl_role_rates.json (real 2026 per-game rates by role):
    all four roles present with players, and every rate in a sane range;
    kicks plus handballs equal disposals."""
    import json

    path = os.path.join(ROOT, "tools", "balance", "afl_role_rates.json")
    if not os.path.exists(path):
        return []
    problems: list[str] = []
    with open(path, encoding="utf-8") as f:
        doc = json.load(f)
    ranges = {"disposals": (5, 35), "kicks": (2, 20), "handballs": (1, 20), "marks": (1, 8),
              "tackles": (0.5, 6), "goals": (0, 3), "hitouts": (0, 30), "inside_50s": (0.3, 6),
              "clearances": (0, 6), "rebound_50s": (0, 6), "frees_for": (0.2, 2.5),
              "frees_against": (0.2, 2.5)}
    for role in ("DEF", "MID", "FWD", "RUCK"):
        r = doc.get("roles", {}).get(role)
        if not r or int(r.get("players", 0)) < 10:
            problems.append(f"afl_role_rates {role}: missing or too few players")
            continue
        rates = r["per_game"]
        for k, (lo, hi) in ranges.items():
            v = rates.get(k)
            if v is None or not lo <= float(v) <= hi:
                problems.append(f"afl_role_rates {role} {k}: {v} outside {lo}-{hi}")
        if abs(float(rates.get("kicks", 0)) + float(rates.get("handballs", 0)) - float(rates.get("disposals", 0))) > 0.1:
            problems.append(f"afl_role_rates {role}: kicks plus handballs differ from disposals")
    if float(doc.get("roles", {}).get("RUCK", {}).get("per_game", {}).get("hitouts", 0)) < 10:
        problems.append("afl_role_rates RUCK: hitouts below 10 a game")
    print("  afl role rates: 4 roles checked")
    return problems


def check_team_rates() -> list[str]:
    """tools/balance/afl_team_rates.json (real 2026 per-team-per-match
    averages): every stat present and inside a sane range, min <= mean <= max,
    and kicks plus handballs equal disposals."""
    import json

    path = os.path.join(ROOT, "tools", "balance", "afl_team_rates.json")
    if not os.path.exists(path):
        return []
    problems: list[str] = []
    with open(path, encoding="utf-8") as f:
        rates = json.load(f).get("per_team_match", {})
    ranges = {"disposals": (300, 430), "kicks": (160, 260), "handballs": (100, 200),
              "marks": (60, 120), "contested_marks": (5, 14), "tackles": (40, 75),
              "inside_50s": (40, 70), "clearances": (28, 45), "hitouts": (25, 50),
              "frees_for": (12, 26), "goals": (8, 18), "behinds": (6, 14),
              "rebound_50s": (30, 50)}
    for k, (lo, hi) in ranges.items():
        v = rates.get(k)
        if not v:
            problems.append(f"afl_team_rates {k}: missing")
            continue
        if not lo <= v["mean"] <= hi:
            problems.append(f"afl_team_rates {k}: mean {v['mean']} outside {lo}-{hi}")
        if not v["min"] <= v["mean"] <= v["max"]:
            problems.append(f"afl_team_rates {k}: min, mean and max out of order")
    if rates and abs(rates["kicks"]["mean"] + rates["handballs"]["mean"] - rates["disposals"]["mean"]) > 0.1:
        problems.append("afl_team_rates: kicks plus handballs differ from disposals")
    print("  afl team rates: %d stats checked" % len(rates))
    return problems


def check_brain_rules() -> list[str]:
    """data/brain/ (footballing-brain N1): every source code a line cites is in
    sources.json; every behaviour code is in the source register of
    docs/research/AFL_PLAYER_BEHAVIOUR_RESEARCH.md; a method code names a real
    heading of the methods research and a repo code a real file; no number
    without a source; every gap line is still null and names a known gap; the
    positions, plans, ratings and rated positions are the game's own."""
    folder = os.path.join(ROOT, "data", "brain")
    if not os.path.isdir(folder):
        return []
    problems: list[str] = []

    def read(*parts: str) -> str:
        with open(os.path.join(ROOT, *parts), encoding="utf-8") as f:
            return f.read()

    files = ["sources", "body", "phases", "slots", "jobs", "on_ball", "adjust", "dna"]
    d = {}
    for name in files:
        path = os.path.join(folder, name + ".json")
        if not os.path.exists(path):
            problems.append(f"data/brain/{name}.json: missing")
            continue
        with open(path, encoding="utf-8") as f:
            d[name] = json.load(f)
    if problems:
        return problems
    codes = d["sources"].get("codes", {})
    gaps = d["sources"].get("gaps", {})

    # --- the register -------------------------------------------------------
    research = read("docs", "research", "AFL_PLAYER_BEHAVIOUR_RESEARCH.md")
    register: set[str] = set()
    for row in research.split("# Source register", 1)[-1].splitlines():
        m = re.match(r"^\| (.+?) \| .+ \|$", row)
        if m and m.group(1) not in ("Code", "---"):
            register.update(c.strip() for c in m.group(1).split(","))
    methods = read("docs", "research", "FOOTBALL_AI_METHODS_RESEARCH.md")
    headings = {h.lstrip("#").strip() for h in methods.splitlines() if h.startswith("#")}
    behaviour = 0
    for code, row in codes.items():
        kind = row.get("kind")
        if kind == "behaviour":
            behaviour += 1
            if code not in register:
                problems.append(f"data/brain/sources.json {code}: not in the research source register")
        elif kind == "method":
            if row.get("section") not in headings:
                problems.append(f"data/brain/sources.json {code}: no heading '{row.get('section')}' in {row.get('doc')}")
        elif kind == "director":
            if not row.get("words") or not row.get("date"):
                problems.append(f"data/brain/sources.json {code}: a ruling needs his words and the date")
        elif kind == "repo":
            if not os.path.exists(os.path.join(ROOT, *str(row.get("path", "?")).split("/"))):
                problems.append(f"data/brain/sources.json {code}: no file {row.get('path')}")
        else:
            problems.append(f"data/brain/sources.json {code}: unknown kind {kind}")
    for code in sorted(register - set(codes)):
        problems.append(f"data/brain/sources.json: register code {code} was not copied in")
    for i in range(1, 12):
        if f"F{i}" not in gaps:
            problems.append(f"data/brain/sources.json: research gap F{i} is missing")

    # --- the lines ----------------------------------------------------------
    banned = re.compile(r"(?i)\bspots?\b")
    named: dict[str, set[str]] = {"ratings": set(), "rated_positions": set()}
    counts = {"lines": 0, "gaps": 0}
    # BrainRules.LINE_KEYS: the only keys a line may carry.
    line_keys = {"id", "text", "value", "unit", "range", "src", "gap", "note", "job", "until", "side"}

    def is_num(v) -> bool:
        return isinstance(v, (int, float)) and not isinstance(v, bool)

    def walk(node, path: str) -> None:
        if isinstance(node, dict):
            if any(k in node for k in ("text", "src", "value", "range", "gap")):
                counts["lines"] += 1
                src = node.get("src", [])
                for code in src:
                    if code not in codes:
                        problems.append(f"{path}: unknown source {code}")
                if "gap" in node:
                    counts["gaps"] += 1
                    if node["gap"] not in gaps:
                        problems.append(f"{path}: unknown gap {node['gap']}")
                    if node.get("value") is not None:
                        problems.append(f"{path}: a gap line holds a number")
                value = node.get("value")
                if "value" in node and value is None and "gap" not in node:
                    problems.append(f"{path}: a null value names no gap")
                if (is_num(value) or "range" in node) and not src:
                    problems.append(f"{path}: a number with no source")
                if "value" not in node and "range" not in node and not src and "gap" not in node:
                    problems.append(f"{path}: a line with no source")
                for k, v in node.items():
                    if isinstance(v, str) and banned.search(v):
                        problems.append(f"{path}: banned word")
                    # A number sits under value or range only, beside its source.
                    if k not in line_keys:
                        problems.append(f"{path}: a line has no '{k}'")
                    elif k == "range":
                        if not (isinstance(v, list) and len(v) == 2 and all(is_num(x) for x in v)):
                            problems.append(f"{path}: a range is two numbers")
                    elif k == "src":
                        if not (isinstance(v, list) and all(isinstance(x, str) for x in v)):
                            problems.append(f"{path}: src is a list of source codes")
                    elif k == "value":
                        if v is not None and not is_num(v):
                            problems.append(f"{path}: value is not a number")
                    elif not isinstance(v, str):
                        problems.append(f"{path}: '{k}' is words, never a number or a list")
                return
            for k, v in node.items():
                if k in named:
                    named[k].update(v.keys() if isinstance(v, dict) else v if isinstance(v, list) else [])
                walk(v, f"{path}/{k}")
        elif isinstance(node, list):
            for i, v in enumerate(node):
                walk(v, f"{path}/{i}")
        elif isinstance(node, str):
            if banned.search(node):
                problems.append(f"{path}: banned word")
        else:
            problems.append(f"{path}: a bare number or null outside a line")

    for name in files[1:]:
        walk(d[name], f"data/brain/{name}.json")

    # --- the game's own lists -------------------------------------------------
    slots = set(re.findall(r'\{"key": "(\w+)"', read("scripts", "ui", "FormationView.gd")))
    if set(d["slots"]) != slots:
        problems.append("data/brain/slots.json: keys differ from FormationView.SLOTS: %s"
                        % sorted(set(d["slots"]) ^ slots))
    phases = {"P%d" % i for i in range(1, 13)}
    if set(d["phases"]) != phases:
        problems.append("data/brain/phases.json: keys are not P1 to P12")
    for key, row in d["slots"].items():
        if set(row.get("phases", {})) != phases:
            problems.append(f"data/brain/slots.json {key}: phases are not P1 to P12")
    sim = read("scripts", "sim", "MatchSim.gd")
    block = sim.split("const PLANS := {", 1)[-1].split("\n}", 1)[0]
    plans = set(re.findall(r'^\t"(\w+)": \{', block, re.M)) | {"balanced"}
    if set(d["adjust"].get("plans", {})) != plans:
        problems.append("data/brain/adjust.json: plans differ from MatchSim.PLANS plus balanced: %s"
                        % sorted(set(d["adjust"].get("plans", {})) ^ plans))

    def const_list(text: str, name: str) -> set[str]:
        m = re.search(r"const %s := \[(.*?)\]" % name, text, re.S)
        return set(re.findall(r'"([^"]+)"', m.group(1))) if m else set()

    ratings = const_list(read("scripts", "sim", "Attributes.gd"), "KEYS")
    positions = const_list(read("scripts", "sim", "Rating.gd"), "POSITIONS")
    for what, have, known in (("rating", named["ratings"], ratings),
                              ("rated position", named["rated_positions"], positions)):
        if not have:
            problems.append(f"data/brain: names no {what}")
        for n in sorted(have - known):
            problems.append(f"data/brain: unknown {what} {n}")
    # dna.json: his 19 DNA (GameDB.DNA_NAMES), the ladder's five tiers and a locked one, each act a moment
    # and its ratings (director 17-18 Dec 2026).
    gamedb = read("scripts", "core", "GameDB.gd")
    dna_names = const_list(gamedb, "DNA_NAMES")
    tiers = const_list(gamedb, "DNA_TIERS")
    if set(d["dna"].get("dna", {})) != dna_names:
        problems.append("data/brain/dna.json: DNA differ from GameDB.DNA_NAMES: %s"
                        % sorted(set(d["dna"].get("dna", {})) ^ dna_names))
    if set(d["dna"].get("ladder", {})) != tiers | {"Locked"}:
        problems.append("data/brain/dna.json: ladder tiers are not GameDB.DNA_TIERS and Locked")
    for tier, row in d["dna"].get("ladder", {}).items():
        if not isinstance(row, dict) or isinstance(row.get("value"), bool) or not isinstance(row.get("value"), (int, float)):
            problems.append(f"data/brain/dna.json ladder {tier}: needs its number")
    for name, row in d["dna"].get("dna", {}).items():
        acts = dict(row.get("acts", {}))
        if not acts:
            problems.append(f"data/brain/dna.json {name}: lists no acts")
        if "takes_off" in row:
            acts["takes_off"] = row["takes_off"]
        for act_id, act in acts.items():
            if not isinstance(act.get("when"), dict) or not act.get("ratings"):
                problems.append(f"data/brain/dna.json {name}/{act_id}: needs its moment and its ratings")
    loader = read("scripts", "sim", "brain", "BrainRules.gd")
    if const_list(loader, "DNA_NAMES") != dna_names or const_list(loader, "DNA_TIERS") != tiers:
        problems.append("BrainRules.DNA_NAMES or DNA_TIERS differs from GameDB's")
    if const_list(loader, "SLOT_KEYS") != slots:
        problems.append("BrainRules.SLOT_KEYS differs from FormationView.SLOTS")
    if const_list(loader, "LINE_KEYS") != line_keys:
        problems.append("BrainRules.LINE_KEYS differs from this check's line keys")
    if const_list(loader, "PLAN_KEYS") != plans:
        problems.append("BrainRules.PLAN_KEYS differs from MatchSim.PLANS plus balanced")
    print("  brain rules: %d lines, %d gaps still null, %d behaviour codes in the register"
          % (counts["lines"], counts["gaps"], behaviour))
    return problems


def main() -> int:
    with open(CSV_PATH, newline="", encoding="utf-8") as fh:
        reader = csv.DictReader(fh)
        header = reader.fieldnames or []
        rows = list(reader)

    problems: list[str] = []

    if len(header) != EXPECTED_FIELDS:
        problems.append(f"header has {len(header)} fields, expected {EXPECTED_FIELDS}")

    malformed = [i for i, r in enumerate(rows, start=2)
                 if len(r) != EXPECTED_FIELDS or None in r.values()]
    if malformed:
        problems.append(f"{len(malformed)} malformed row(s), first at line {malformed[0]}")

    counts = collections.Counter(r["club"] for r in rows)

    print(f"{CSV_PATH}")
    print(f"  {len(rows)} players across {len(counts)} clubs\n")

    # --- structural checks -------------------------------------------------
    print("Club roster sizes (vs AFL Tables 'N players used'):")
    for code in CLUB_ORDER:
        got, want = counts.get(code, 0), PLAYER_COUNTS[code]
        flag = "OK" if got == want else f"MISMATCH (expected {want})"
        if got != want:
            problems.append(f"{code}: {got} players, expected {want}")
        print(f"  {code}: {got:>3}  {flag}")

    unknown = set(counts) - set(CLUB_ORDER)
    if unknown:
        problems.append(f"unknown club codes: {sorted(unknown)}")

    # --- aggregate checks --------------------------------------------------
    sums: dict[str, collections.Counter] = collections.defaultdict(collections.Counter)
    for r in rows:
        for f in NUMERIC_FIELDS:
            try:
                sums[r["club"]][f] += int(r[f])
            except (ValueError, KeyError):
                problems.append(
                    f"{r['club']} {r['last']}: non-integer {f}={r.get(f)!r}")

    checks = mismatches = 0
    print("\nColumn aggregates (vs published club totals):")
    for club, (n_used, totals) in PUBLISHED.items():
        exp = totals.split()
        bad = []
        for col, ev in zip(TOTAL_COLS, exp):
            if col == "DA":
                continue
            checks += 1
            got, want = sums[club][col], int(ev)
            if got != want:
                mismatches += 1
                bad.append(f"{col}: got {got} want {want} ({got - want:+d})")
        status = "OK" if not bad else "MISMATCH " + "; ".join(bad)
        print(f"  {club}: {status}")
        for b in bad:
            problems.append(f"{club} aggregate {b}")

    print(f"\n  {checks - mismatches}/{checks} aggregate checks passed")

    # --- bio / identity checks ---------------------------------------------
    problems.extend(check_afl_ladders())
    problems.extend(check_role_rates())
    problems.extend(check_team_rates())
    problems.extend(check_trade_volume())
    problems.extend(check_player_origin())
    problems.extend(check_club_moves())
    problems.extend(check_list_signings())
    problems.extend(check_list_types())
    problems.extend(check_forge_locations())
    problems.extend(check_identity_rules())
    problems.extend(check_bio())
    problems.extend(check_fictional_identity())
    problems.extend(check_brain_rules())

    if problems:
        print(f"\n{len(problems)} problem(s) found:")
        for p in problems:
            print(f"  - {p}")
        return 1

    print("\nAll checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
