#!/usr/bin/env python3
"""Every line the three commentators record, from the scripts and the game's own data.

Run from the repo root:  python .claude/skills/aflcommentary/scripts/build_recording_page.py [--import changes.json] [--fresh]
A take never changes once it is in takes.json: its number, its lines and its clip names stay put, so a recording made last
month still matches. New lines and names go into new takes at the end. A line taken out of the scripts stays in its take
and is reported. --fresh packs everything again from nothing: only before anything has been recorded.
--import takes the text that "Copy all my changes" gives on the page and puts the reworded lines into the scripts.
Reads  .claude/skills/aflcommentary/lines/*.txt, page.html and tones.json, data/*.csv, data/grounds.json
Writes docs/commentary/recording-list.html (the page) and docs/commentary/takes.json (clip names, for cut_take.py)
"""
import argparse, csv, json, re, unicodedata
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
SKILL = ROOT / ".claude/skills/aflcommentary"
OUT = ROOT / "docs/commentary"
LINES_PER_TAKE, NAMES_PER_TAKE, CHARS_PER_TAKE = 25, 40, 2400

ap = argparse.ArgumentParser(); ap.add_argument("--fresh", action="store_true"); ap.add_argument("--import", dest="changes")
ARGS = ap.parse_args()
LEDGER = OUT / "takes.json"
kept = {} if ARGS.fresh or not LEDGER.exists() else json.loads(LEDGER.read_text(encoding="utf-8"))

ONES = ("zero one two three four five six seven eight nine ten eleven twelve thirteen fourteen fifteen sixteen "
        "seventeen eighteen nineteen").split()
TENS = "x x twenty thirty forty fifty sixty seventy eighty ninety".split()
ORD = {"one": "first", "two": "second", "three": "third", "five": "fifth", "eight": "eighth", "nine": "ninth",
       "twelve": "twelfth"}


def words(n):
    if n < 20: return ONES[n]
    if n < 100: return TENS[n // 10] + ("-" + ONES[n % 10] if n % 10 else "")
    return ONES[n // 100] + " hundred" + (" and " + words(n % 100) if n % 100 else "")


def ordinal(n):
    head, sep, last = re.match(r"(.*?)([- ]?)(\w+)$", words(n)).groups()
    last = ORD.get(last) or (last[:-1] + "ieth" if last.endswith("y") else last + "th")
    return head + sep + last


def rows(path):
    with open(ROOT / "data" / path, encoding="utf-8-sig") as f:
        return list(csv.DictReader(f))


def slug(s):
    s = unicodedata.normalize("NFKD", s).encode("ascii", "ignore").decode().lower()
    return re.sub(r"[^a-z0-9]+", "_", s).strip("_")


def cap(s): return s[0].upper() + s[1:]


# ---- what the game knows ----
clubs = [r["name"] for r in rows("clubs.csv")]
SAY_CLUB = {"Greater Western Sydney": "GWS"}
clubs = [SAY_CLUB.get(c, c) for c in clubs] + ["Fitzroy", "Footscray"]
THE = {"MCG", "SCG", "WACA"}
home_grounds = [r["ground"] for r in rows("clubs.csv")]
g = json.loads((ROOT / "data/grounds.json").read_text(encoding="utf-8"))["grounds"]
grounds = list(dict.fromkeys(home_grounds + [k for k in g]))
grounds = [("the " + x) if x in THE else (x[0].lower() + x[1:] if x.startswith("The ") else x) for x in grounds]
towns = [t["place"] for t in json.loads((ROOT / "data/forge_locations.json").read_text(encoding="utf-8"))["locations"]]
towns = list(dict.fromkeys(p for t in towns for p in t.split(" / ")))
bases = [t["ground"] for t in json.loads((ROOT / "data/forge_locations.json").read_text(encoding="utf-8"))["locations"]]
grounds += [b.replace("Number 1 ", "Number One ") for b in dict.fromkeys(bases) if b not in grounds]
def names_in(f): return [x.strip() for x in (SKILL / "lines" / f).read_text(encoding="utf-8").splitlines() if x.strip() and x[0] != "#"]

people = {}
for f in ["players_2026", "list_additions_2026", "list_signings_2026", "national_draft_2026", "draftees_2026"]:
    for r in rows(f + ".csv"):
        people.setdefault((r["first"], r["last"]), 1)
for n in names_in("extra_players.txt"): people.setdefault(tuple(n.split(" ", 1)), 1)
today = sorted(people)  # players who retired or were cut after 2026 stay in: the 2026 lists still have them
key = lambda s: slug(s)
def uniq(xs):
    seen, out = set(), []
    for x in sorted((x.strip() for x in xs if x and x.strip()), key=key):
        if key(x) not in seen: seen.add(key(x)); out.append(x)
    return out
surnames = uniq(l for _, l in today)
count = Counter(key(l) for _, l in today)
full = uniq(f"{a} {b}" for a, b in today if count[key(b)] > 1)
src = (ROOT / "scripts/core/GameDB.gd").read_text(encoding="utf-8")
made = re.search(r"const FICTIONAL_LAST_NAMES := \[(.*?)\n\]", src, re.S).group(1)
made = re.findall(r'"([^"]+)"', made)
intl = json.loads((ROOT / "data/international_prospects.json").read_text(encoding="utf-8"))
for c in intl["countries"]:
    for grp in c["groups"]:
        made += grp.get("last") or grp.get("lasts") or grp.get("surnames") or []
have = {key(x) for x in surnames}
made = [x for x in uniq(made) if key(x) not in have]
have |= {key(x) for x in made}
past = [r["last"] for f in ("legacy/entry_lists.csv", "legacy/classes.csv", "past_fathers_sons.csv") for r in rows(f)]
past = [x for x in uniq(past) if key(x) not in have]

# ---- fillers for the {templates} ----
kinds = re.search(r"const WORDING := \{(.*?)\}", (ROOT / "scripts/sim/Injuries.gd").read_text(encoding="utf-8"), re.S)
injury = [b for a, b in re.findall(r'"(\w+)": "([^"]+)"', kinds.group(1)) if a != "concussion"]
parts = [a for a, _ in re.findall(r'"(\w+)": "([^"]+)"', kinds.group(1)) if a != "concussion"]
FILL = {
    "club": clubs, "ground": grounds,
    "margin": ["One point in it."] + [cap(words(n)) + " points the difference." for n in range(2, 61)],
    "crowd": [words(n) + " thousand" for n in range(5, 101, 5)],
    "games": [ordinal(n) for n in (50, 100, 150, 200, 250, 300, 350, 400)],
    "goals": [ordinal(n) for n in (100, 200, 300, 400, 500, 600, 700, 800)],
    "streak": [words(n) for n in range(3, 13)],
    "place": [ordinal(n) for n in range(1, 21)],
    "part": parts, "injury": injury,
    "weeks": ["one week"] + [words(n) + " weeks" for n in range(2, 13)],
}
FILL["crowd"][-1] = "one hundred thousand"


def expand(line):
    m = re.search(r"\{(\w+)(?::(\d+)-(\d+))?\}", line)
    if not m: return [(line, "")]
    if m.group(2):
        vals = [(words(n), str(n)) for n in range(int(m.group(2)), int(m.group(3)) + 1)]
    else:
        vals = [(v, slug(v)) for v in FILL[m.group(1)]]
    if line.strip() == m.group(0): return [(v, s) for v, s in vals]
    return [(cap(line.replace(m.group(0), v)), s) for v, s in vals]


# ---- clips ----
VOICES = json.loads((SKILL / "scripts/tones.json").read_text(encoding="utf-8"))
SLOT = {"-": "", "name>": "after the player's name", ">name": "before the player's name",
        "club>": "after the club's name", ">club": "before the club's name",
        "name>town": "after the player's name, before the town's", "club>coach": "after the club's name, before the coach's",
        ">town": "before the town's name", ">coach": "before the coach's name"}
if ARGS.changes:
    ch = json.loads(Path(ARGS.changes).read_text(encoding="utf-8"))
    for tid, text in ch.get("scripts", {}).items():
        t = kept.get(tid)
        if not t: print("no such take:", tid); continue
        if t["mood"].startswith("names"): print(tid, "is a list of names: a changed name is a spelling for Suno, so the game's name stays"); continue
        ps = [x.strip() for x in re.split(r"\n\s*\n", text) if x.strip()][1:-1]
        if len(ps) != len(t["lines"]): print(tid, "has", len(ps), "lines, not", len(t["lines"]), "- left alone"); continue
        for line in ch.get("spellings", {}).get(t["voice"], {}).get("text", "").split("\n"):
            if line.count("=") == 1:
                real, sound = [x.strip() for x in line.split("=")]
                if real and sound: ps = [x.replace(sound, real) for x in ps]
        f = SKILL / f"lines/{t['voice']}.txt"; src = f.read_text(encoding="utf-8")
        for i, (a, b) in enumerate(zip(t["lines"], ps)):
            if a == b: continue
            sid = t["sids"][i]
            pat = re.compile(r"(^## " + re.escape(sid) + r" \|.*?\n(?:(?!## ).*\n)*?)" + re.escape(a) + r"$", re.M)
            src, n = pat.subn(lambda m: m.group(1) + b, src, count=1)
            if n: t["lines"][i] = b; print(tid, "|", a, "->", b)
            else: print(tid, "| BY HAND, made from a pattern or used elsewhere:", a, "->", b)
        f.write_text(src, encoding="utf-8", newline="\n")

sections = []
for voice in ("caller", "stats", "boundary"):
    text = (SKILL / f"lines/{voice}.txt").read_text(encoding="utf-8")
    for block in re.split(r"^## ", text, flags=re.M)[1:]:
        head, *body = block.strip().split("\n")
        sid, mood, slot, title, when = [x.strip() for x in head.split("|")]
        assert mood in VOICES[voice]["moods"] and slot in SLOT, head
        clips = []
        for i, line in enumerate(b for b in body if b.strip()):
            for t, tag in expand(line):
                clips.append((t, f"_{tag}" if tag else "", i + 1))
        assert clips, head
        sections.append(dict(voice=voice, mood=mood, pack="lines", sid=sid, title=title, when=when, slot=SLOT[slot], clips=clips))


def add(voice, mood, pack, title, when, items, stem, slot=""):
    sections.append(dict(voice=voice, mood=mood, pack=pack, title=title, when=when, slot=slot, sid=stem,
                         clips=[(t if t[-1] in ".!" else t + ("!" if mood == "big" or mood == "names_big" else "."),
                                 "_" + slug(tag), 0) for t, tag in items]))


same = lambda xs: [(x, x) for x in xs]
nums = [(f"Number {words(n)}.", str(n)) for n in range(1, 51)]
add("caller", "names", "names", "Surnames, in play", "Every time a player gets the ball", same(surnames), "name_play")
add("caller", "names_big", "names", "Surnames, big moment", "Goals and great marks", same(surnames), "name_big")
add("caller", "names", "names", "Full names, in play", "Two players with that surname are on the ground", same(full), "full_play")
add("caller", "names_big", "names", "Full names, big moment", "The same, for goals and great marks", same(full), "full_big")
add("boundary", "names", "names", "Surnames", "Before her report on a player", same(surnames), "name")
add("boundary", "names", "names", "Full names", "Two players with that surname are playing", same(full), "full")
add("caller", "names", "words", "Jumper numbers, one to fifty", "A player whose name has not been recorded", nums, "number")
add("boundary", "names", "words", "Jumper numbers, one to fifty", "A player whose name has not been recorded", nums, "number")
add("caller", "names", "words", "Clubs", "Scores, and the opening", same(clubs), "club")
add("boundary", "names", "words", "Clubs", "Before a ladder or form line", same(clubs), "club")
add("stats", "dry", "words", "Clubs", "Before a number or a remark about one side", same(clubs), "club")
add("caller", "names", "words", "Counting, for reading the score", "Full score at the breaks: goals, behinds, total",
    [("No goals.", "0g"), ("Nothing.", "0")] + [(cap(words(n)) + ".", str(n)) for n in range(1, 161)], "count")
seniors = names_in("coaches.txt")
senior_keys = {key(x) for x in seniors} | {"colin_kinnear", "michael_malthouse", "ash_hansen"}
staff = uniq(r["name"] for r in rows("coaches_2026.csv") if key(r["name"].strip()) not in senior_keys)
by_last = lambda xs: sorted(xs, key=lambda n: key(n.split(" ", 1)[1]))
add("caller", "names", "coaches", "Senior coaches since 1990", "When the coach is mentioned", same(by_last(seniors)), "coach")
add("boundary", "names", "coaches", "Senior coaches since 1990", "Before or after her line on the coach", same(by_last(seniors)), "coach")
add("boundary", "names", "coaches", "Assistant coaches, 2026", "The same, for the coaches the game can hire", same(by_last(staff)), "coach")
add("boundary", "names", "places", "Cities and towns", "Where a player's from", same(names_in("towns.txt")), "place")
add("caller", "names", "made", "Made-up players, in play", "Future draftees the game invents", same(made), "name_play")
add("caller", "names_big", "made", "Made-up players, big moment", "The same, for goals and great marks", same(made), "name_big")
add("boundary", "names", "made", "Made-up players", "Before her report on a player", same(made), "name")
add("caller", "names", "made", "Towns, for clubs you make", "A created club's name", same(towns), "town")
base_only = [t for t in towns if key(t) not in {key(x) for x in names_in("towns.txt")}]
add("boundary", "names", "made", "Towns, for clubs you make", "A created club's name", same(base_only), "place")
add("caller", "names", "past", "Past players, in play", "Legacy careers from 1990", same(past), "name_play")

old = uniq(r.get("name") or r.get("Name") for r in rows("legacy/ground_names.csv"))
now = {key(g).removeprefix("the_").replace("_", "") for g in grounds}
old = [x for x in old if key(x).removeprefix("the_").replace("_", "") not in now]
add("caller", "calm", "past", "Old ground names", "Legacy careers from 1990",
    [("We're at " + (x[0].lower() + x[1:] if x.startswith("The ") else x), x) for x in old], "open_ground")

# ---- takes: one press of Create each ----
takes = [dict(t, id=i) for i, t in kept.items() if not i.endswith("-test")]
used = {c for t in takes for c in t["clips"]}
where = {(t["voice"], t["mood"], sid, l): c for t in takes for sid, l, c in zip(t["sids"], t["lines"], t["clips"])}
live = set()


def clip_name(voice, sid, tag, i):
    """A name nobody has used: a reworded line gets the next free number, never the old line's."""
    base = f"{voice}_{sid}"
    if i == 0:
        name, n = base + tag, 2
        while name in used: name, n = f"{base}{tag}_{n}", n + 1
    else:
        name = f"{base}_{i:02d}{tag}"
        while name in used: i += 1; name = f"{base}_{i:02d}{tag}"
    used.add(name); return name


order = {"lines": 0, "words": 1, "names": 2, "coaches": 3, "places": 4, "made": 5, "past": 6}
groups = {}
for s in sections:
    fresh = []
    for t, tag, i in s["clips"]:
        k = (s["voice"], s["mood"], s["sid"], t); live.add(k)
        if k not in where: where[k] = clip_name(s["voice"], s["sid"], tag, i); fresh.append((t, where[k]))
    if fresh: groups.setdefault((s["voice"], order[s["pack"]], s["pack"], s["mood"]), []).append(dict(s, clips=fresh))
new = []
for (voice, _, pack, mood), secs in sorted(groups.items(), key=lambda kv: (list(VOICES).index(kv[0][0]), kv[0][1])):
    limit = NAMES_PER_TAKE if mood.startswith("names") else LINES_PER_TAKE
    cur = None
    for s in secs:
        for n, (t, c) in enumerate(s["clips"]):
            full_up = cur and (len(cur["lines"]) >= limit or sum(map(len, cur["lines"])) + 2 * len(cur["lines"]) + len(t) > CHARS_PER_TAKE)
            tidy = cur and n == 0 and len(cur["lines"]) >= limit - 3 and not mood.startswith("names")
            if not cur or full_up or tidy:
                cur = dict(voice=voice, pack=pack, mood=mood, lines=[], clips=[], sids=[], parts=[]); new.append(cur)
            if not cur["parts"] or cur["parts"][-1][0] != s["title"]:
                cur["parts"].append([s["title"], s["when"], s["slot"], 0])
            cur["parts"][-1][3] += 1
            cur["lines"].append(t); cur["clips"].append(c); cur["sids"].append(s["sid"])
no = Counter({v: max([int(t["id"].rsplit("-", 1)[1]) for t in takes if t["voice"] == v] or [0]) for v in VOICES})
for t in new:
    no[t["voice"]] += 1
    t["id"] = f"{t['voice']}-{no[t['voice']]:03d}"
    names = [p[0] for p in t["parts"]]
    t["title"] = names[0] if len(names) == 1 else f"{names[0]} to {names[-1][0].lower() + names[-1][1:]}"
    if t["mood"].startswith("names") and len(t["lines"]) > 1:
        a, b = t["lines"][0].rstrip(".!"), t["lines"][-1].rstrip(".!")
        t["title"] = f"{names[0]}: {a} to {b}" if len(names) == 1 else t["title"]
gone = [(t["id"], l) for t in takes for sid, l in zip(t["sids"], t["lines"]) if (t["voice"], t["mood"], sid, l) not in live]
takes += new
tests = []
for v, d in VOICES.items():
    if f"{v}-test" in kept: tests.append(dict(kept[f"{v}-test"], id=f"{v}-test")); continue
    want = d["test"]
    allc = {l: (c, sid) for t in takes if t["voice"] == v for sid, l, c in zip(t["sids"], t["lines"], t["clips"])}
    miss = [w for w in want if w not in allc]
    assert not miss, (v, miss)
    tests.append(dict(id=f"{v}-test", voice=v, pack="test", mood=d["test_mood"], title="Voice test", lines=want,
                      clips=[f"test_{allc[w][0]}" for w in want], sids=[allc[w][1] for w in want],
                      parts=[["Voice test", "Record this same take three times before anything else", "", len(want)]]))
takes = tests + takes
seen = Counter(c for t in takes for c in t["clips"]); dup = [c for c in seen if seen[c] > 1]
assert not dup, dup[:5]

EASY = set("Armstrong Ashcroft Butts Carmichael Elliott Humphrey Humphries Johnston Mackenzie Mackinlay Macrae McCreery McGlade McGrath "
           "McKay McKenna McStay O'Brien O'Connell O'Connor O'Donnell O'Driscoll O'Sullivan Pickett Reid Roberts Robertson Watson Weightman "
           "Wiltshire Jackson Dickson Lawson Hewett Stewart Matthews Knight".split())
HARD = r"[^\x00-\x7f]|-|'| |aic|avs|elli|acca|ugle|wang|yeo|oea|cz|sz|ij|oe|ei|ae|uy|iu|dj|ts|kh|ck[aeiou]|[bcdfghjklmnpqrstvwxz]{4}|[aeiou]{3}|o$|i$|u$|ic$"
tricky = [x for x in surnames if x not in EASY and re.search(HARD, x, re.I)]  # the page asks for a closer listen to these
OUT.mkdir(parents=True, exist_ok=True)
for t in takes: assert len("\n\n".join(t["lines"])) < 2900, t["id"]
(OUT / "takes.json").write_text(json.dumps({t["id"]: {k: v for k, v in t.items() if k != "id"} for t in takes},
                                           ensure_ascii=False, indent=0), encoding="utf-8", newline="\n")
if gone: print(len(gone), "recorded lines no longer in the scripts:", gone[:8])
data = dict(voices=VOICES, tricky=tricky, takes=[{k: t[k] for k in ("id", "voice", "pack", "mood", "title", "lines", "parts")} for t in takes])
page = (SKILL / "scripts/page.html").read_text(encoding="utf-8")
blob = json.dumps(data, ensure_ascii=False, separators=(",", ":")).replace("<", "\\u003c")
(OUT / "recording-list.html").write_text(page.replace("/*DATA*/null", blob), encoding="utf-8", newline="\n")
tot = Counter((t["voice"], t["pack"]) for t in takes); ln = Counter()
for t in takes: ln[(t["voice"], t["pack"])] += len(t["lines"])
for k in sorted(tot): print(f"{k[0]:9} {k[1]:8} takes {tot[k]:4}  lines {ln[k]:5}")
print("takes", len(takes), "lines", sum(ln.values()), "| senior coaches", len(seniors), "staff", len(staff), "surnames", len(surnames), "full", len(full), "made", len(made), "past", len(past), "grounds", len(grounds), "towns", len(towns))
