#!/usr/bin/env python3
"""Tests of the behaviour report (tools/balance/behaviour_report.py, footballing-brain N2).

Run: python3 -I tools/balance/test_behaviour_report.py
(-I leaves the script's folder off sys.path, so it is put back below.)

Every expected number here is worked out by hand from the totals the test
writes, or is a published reference with its source in
afl_behaviour_rates.json / afl_shape_rates.json.
"""
import json
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)

import behaviour_report as br  # noqa: E402

SHAPE_REFS = json.load(open(os.path.join(HERE, "afl_shape_rates.json"), encoding="utf-8"))
REFS = json.load(open(os.path.join(HERE, "afl_behaviour_rates.json"), encoding="utf-8"))
GROUNDS = json.load(open(os.path.join(HERE, "..", "..", "data", "grounds.json"), encoding="utf-8"))["grounds"]

MCG = [160.0, 141.0]


def team(disposals=0, gen=(0, 0, 0, 0), stop=(0, 0, 0, 0), pressure=(0, 0, 0, 0, 0), mk=(0, 0.0, 0.0),
         move=(0, 0.0, 0.0), events=None):
    return {"disposals": disposals, "tip": {"gen": list(gen), "stop": list(stop)}, "pressure": list(pressure),
            "marked_kicks": {"n": mk[0], "len": mk[1], "len2": mk[2]},
            "move": {"n": move[0], "speed": move[1], "speed2": move[2], "hist": [0] * 11},
            "events": events or {}}


def sums(n=0, **kw):
    s = {"n": n}
    s.update(kw)
    return s


def row(teams, buckets=None, top=None, ground="MCG", field=None, log="a.poslog.jsonl"):
    return {"log": log, "ground": ground, "field": MCG if field is None and ground == "MCG" else field,
            "kind": "synthetic", "label": "test", "secs": 10.0,
            "behaviour": {"teams": teams, "buckets": buckets or {}, "top_speed": top if top is not None else [0.0] * 36,
                          "centre": [sums(), sums()]}}


class BehaviourReport(unittest.TestCase):
    def test_pressure_counts(self):
        # 100 disposals a side: none 36, one 29, two 18, three 10, more 7.
        t = team(100, pressure=(36, 29, 18, 10, 7))
        self.assertEqual(br.pressure_shares([t]), [36.0, 29.0, 18.0, 10.0, 7.0])
        # Two teams add before they divide: 30 + 40 of 200.
        u = team(100, pressure=(40, 20, 20, 10, 10))
        self.assertEqual(br.pressure_shares([t, u])[0], 38.0)

    def test_shares_of_all_disposals(self):
        # The paper's bands are shares of every disposal, general play and after a
        # mark or free together: 37 of 100, never 37 of the 74 in general play.
        t = team(100, gen=(37, 26, 7, 4), stop=(1, 3, 3, 19))
        got = br.tip_shares([t])
        self.assertEqual(got["gen"], [37.0, 26.0, 7.0, 4.0])
        self.assertEqual(got["stop"], [1.0, 3.0, 3.0, 19.0])
        # A disposal with no logged take still counts in the total.
        v = team(200, gen=(37, 26, 7, 4), stop=(1, 3, 3, 19))
        self.assertEqual(br.tip_shares([v])["gen"][0], 18.5)
        self.assertEqual(br.general_within_2s([t]), 63.0)

    def test_on_the_move(self):
        # Four disposals at 2, 4, 6 and 8 m/s: mean 5.0, sd sqrt(5).
        t = team(4, move=(4, 20.0, 120.0))
        got = br.move_summary([t])
        self.assertEqual(got["n"], 4)
        self.assertAlmostEqual(got["mean"], 5.0)
        self.assertAlmostEqual(got["sd"], 5.0 ** 0.5)
        # The paper coded "dynamic" by eye and gives no speed, so the share on the
        # move has no cut here and is never marked.
        self.assertIsNone(REFS["on_the_move"]["speed_cut"])
        self.assertEqual(REFS["on_the_move"]["value"], 89.39)
        text = br.render([row([t, team()])], REFS, SHAPE_REFS)
        line = [ln for ln in text.splitlines() if ln.startswith("| Disposals on the move")]
        self.assertEqual(len(line), 1)
        self.assertIn("| 89.39 | - |", line[0])

    def test_marked_kicks_only(self):
        # Ten kicks, two of them marked kicks of 20 and 40 m: the length is over the two.
        t = team(10, mk=(2, 60.0, 2000.0), events={"kick": 10})
        got = br.marked_kick_summary([t])
        self.assertEqual(got["n"], 2)
        self.assertAlmostEqual(got["mean"], 30.0)
        self.assertAlmostEqual(got["sd"], 10.0)

    def test_men_in_zone_both_teams(self):
        # in_zone counts both teams' men; each side files it under its own phase.
        b = {"att_amid": [sums(2, in_zone=34.0, len=160.0, wid=120.0), sums()],
             "def_dmid": [sums(), sums(2, in_zone=34.0, len=150.0, wid=100.0)]}
        got = br.phase_means([row([team(), team()], b)], "in_zone")
        self.assertEqual(got["att_amid"]["mean"], 17.0)
        self.assertEqual(got["def_dmid"]["mean"], 17.0)
        self.assertEqual(got["att_amid"]["n"], 2)

    def test_length_and_width(self):
        b = {"att_amid": [sums(2, in_zone=34.0, len=160.0, wid=120.0), sums(2, in_zone=34.0, len=170.0, wid=130.0)]}
        rows = [row([team(), team()], b)]
        # One value a side a log (80 and 85; 60 and 65), then their mean.
        self.assertAlmostEqual(br.phase_means(rows, "len")["att_amid"]["mean"], 82.5)
        self.assertAlmostEqual(br.phase_means(rows, "wid")["att_amid"]["mean"], 62.5)

    def test_mcg_stretch(self):
        # Director, 2026-12-05, "Stretch to each ground": length x real length / 159.5,
        # width x real width / 128.8. The MCG is 160 x 141 m (data/grounds.json).
        self.assertEqual([GROUNDS["MCG"]["length"], GROUNDS["MCG"]["width"]], [160, 141])
        ph = SHAPE_REFS["phases"]["att_d50"]
        self.assertEqual(br.stretched(ph["wid"], MCG, SHAPE_REFS)["paper"], 76.630)
        self.assertEqual(br.stretched(ph["len"], MCG, SHAPE_REFS)["paper"], 82.257)
        # Area by both: 5230 x (160 / 159.5) x (141 / 128.8).
        self.assertAlmostEqual(br.stretched(ph["area"], MCG, SHAPE_REFS)["paper"], 5230 * 160 / 159.5 * 141 / 128.8, places=3)

    def test_marvel_stretch(self):
        # The paper's ground is 159.5 x 128.8; data/grounds.json has Marvel at 160 x 129,
        # so the rule applied to the letter gives x1.00313 by x1.00155, not x1 (reported
        # as a deviation from the plan's "unstretched at Marvel").
        self.assertEqual(SHAPE_REFS["marvel"], [159.5, 128.8])
        m = GROUNDS["Marvel Stadium"]
        kl, kw = br.ground_stretch([m["length"], m["width"]], SHAPE_REFS)
        self.assertEqual((m["length"], m["width"]), (160, 129))
        self.assertEqual((round(kl, 5), round(kw, 5)), (1.00313, 1.00155))
        # On the paper's own ground nothing moves.
        self.assertEqual(br.ground_stretch([159.5, 128.8], SHAPE_REFS), (1.0, 1.0))
        ph = SHAPE_REFS["phases"]["att_d50"]
        self.assertEqual(br.stretched(ph["len"], [159.5, 128.8], SHAPE_REFS)["paper"], 82.0)

    def test_men_in_zone_not_stretched(self):
        z = SHAPE_REFS["phases"]["att_d50"]["in_zone"]
        got = br.stretched(z, MCG, SHAPE_REFS)
        self.assertEqual((got["lo"], got["hi"], got["paper"]), (15.5, 16.5, 16))
        self.assertEqual(br.stretched(SHAPE_REFS["phases"]["stp_50"]["in_zone"], [175.0, 122.0], SHAPE_REFS)["paper"], 23)

    def test_fallback_oval_keeps_the_old_references(self):
        # With no ground (the fallback oval, 170.0 m goal line to goal line by 134.8 m)
        # the stretched references are the ones the file held before N2.
        old = {"att_d50": {"len": (85.3, 89.5), "wid": (71.2, 75.4), "area": (5666.6, 6001.3), "cen_x": (-36.2, -32.0)},
               "def_amid": {"len": (81.0, 85.3), "wid": (68.0, 72.2), "area": (5365.5, 5700.1), "cen_x": (0.0, 4.3)},
               "con_d50": {"len": (65.0, 69.3), "wid": (35.6, 39.8), "area": (2777.5, 3112.2), "cen_x": (-38.4, -34.1)}}
        for ph, measures in old.items():
            for key, (lo, hi) in measures.items():
                got = br.stretched(SHAPE_REFS["phases"][ph][key], None, SHAPE_REFS)
                self.assertEqual((got["lo"], got["hi"]), (lo, hi), "%s %s" % (ph, key))
        self.assertEqual(SHAPE_REFS["fallback"], [170.0, 134.8])

    def test_top_speeds(self):
        # 36 players: one at 10.0, twenty at 8.0, fifteen at 6.0. Fastest 10.0, median 8.0.
        top = [10.0] + [8.0] * 20 + [6.0] * 15
        got = br.speed_summary(top)
        self.assertEqual((got["n"], got["max"], got["median"]), (36, 10.0, 8.0))
        text = br.render([row([team(), team()], top=top)], REFS, SHAPE_REFS)
        speeds = [ln for ln in text.splitlines() if ln.startswith("| a.poslog.jsonl |")]
        self.assertEqual(len(speeds), 1)
        self.assertEqual(speeds[0].count("10.00"), 1)
        self.assertEqual(speeds[0].count("8.00"), 20)
        self.assertEqual(speeds[0].count("6.00"), 15)

    def test_pass_mark_edges(self):
        # shape_report.mark: within 10% IN, within 20% NEAR, edges inclusive.
        ref = {"lo": 25.0, "hi": 25.0}
        self.assertEqual(br.mark(27.5, ref), "IN")
        self.assertEqual(br.mark(22.5, ref), "IN")
        self.assertEqual(br.mark(27.6, ref), "NEAR")
        self.assertEqual(br.mark(30.0, ref), "NEAR")
        self.assertEqual(br.mark(20.0, ref), "NEAR")
        self.assertEqual(br.mark(30.1, ref), "OUT")
        self.assertEqual(br.mark(19.9, ref), "OUT")
        self.assertEqual(br.mark(25.0, None), "-")

    def test_empty_log_prints_a_dash(self):
        text = br.render([row([team(), team()])], REFS, SHAPE_REFS)
        for label in ("| General play, 0-1 s |", "| No opponent within 3 m |", "| Marked kick length (m) |"):
            line = [ln for ln in text.splitlines() if ln.startswith(label)]
            self.assertEqual(len(line), 1, label)
            cells = [c.strip() for c in line[0].strip("|").split("|")]
            self.assertEqual(cells[1:4], ["-", "-", "-"], line[0])
            self.assertEqual(cells[5], "-", line[0])
        self.assertNotIn("nan", text)

    def test_section_d_is_not_marked(self):
        t = team(3, events={"kick": 2, "handball": 1, "mark": 1, "tackle": 1})
        text = br.render([row([t, team()])], REFS, SHAPE_REFS)
        self.assertIn("## Section D", text)
        kicks = [ln for ln in text.splitlines() if ln.startswith("| Kicks |")]
        self.assertEqual(len(kicks), 1)
        cells = [c.strip() for c in kicks[0].strip("|").split("|")]
        self.assertEqual(cells[1:3], ["2", "0"])
        self.assertEqual(cells[3], "212.3")
        self.assertNotIn("IN", cells)
        self.assertNotIn("OUT", cells)

    def test_each_ground_on_its_own(self):
        # Two logs on two grounds are two sections, each with its own stretch in its header.
        b = {"att_d50": [sums(1, in_zone=16.0, len=82.257, wid=76.63), sums()]}
        rows = [row([team(), team()], b, log="a.poslog.jsonl"),
                row([team(), team()], b, ground="", field=[172.6, 134.8], log="b.poslog.jsonl")]
        text = br.render(rows, REFS, SHAPE_REFS)
        self.assertIn("MCG 160.0 x 141.0 m: length x1.00313, width x1.09472", text)
        self.assertIn("fallback oval 170.0 x 134.8 m (length is goal line to goal line): length x1.06583, width x1.04658", text)
        widths = [ln for ln in text.splitlines() if ln.startswith("| Our ball, in our defensive 50 | Width")]
        self.assertEqual(len(widths), 2)
        self.assertIn("| 74.4..78.8 | IN |", widths[0])       # (70 -+ 2) x 141 / 128.8
        self.assertIn("| 71.2..75.4 | IN |", widths[1])       # the fallback oval's old band; 76.63 is within 10%

    def test_every_reference_names_its_source(self):
        # The report reads the same two files this test does.
        refs, shape_refs = br.load_refs()
        self.assertEqual(refs, REFS)
        self.assertEqual(shape_refs, SHAPE_REFS)
        srcs = REFS["sources"]
        for key in ("time_on_ball", "on_the_move", "pressure", "marked_kick", "peak_speed"):
            self.assertIn(REFS[key]["src"], srcs, key)
        for key, ref in REFS["section_d"].items():
            self.assertIn(ref["src"], srcs, key)
        # The figures read from the paper's Table 2 (Elite), percent of total disposals.
        self.assertEqual(REFS["time_on_ball"]["general"], [36.57, 25.52, 6.83, 4.32])
        self.assertEqual(REFS["time_on_ball"]["after_mark_or_free"], [0.85, 3.27, 3.35, 19.15])
        self.assertEqual(REFS["pressure"]["values"], [35.58, 29.03, 18.06, 9.61, 7.71])
        self.assertEqual((REFS["marked_kick"]["mean"], REFS["marked_kick"]["sd"]), (25.0, 11.8))

    def test_behaviour_rows_marked_on_both_sides(self):
        # Side 0: 37 of its 100 disposals in general play inside 1 s; side 1: none of
        # its 100. Both sides: 37 of 200 = 18.5%, against the paper's 36.57: 18.5 is
        # below 36.57 x 0.8 = 29.256, so OUT (side 0's own 37.0 would be IN).
        text = br.render([row([team(100, gen=(37, 0, 0, 0)), team(100)])], REFS, SHAPE_REFS)
        got = _cells(text, "General play, 0-1 s")
        self.assertEqual(len(got), 1)
        self.assertEqual(got[0][1:6], ["37.0", "0.0", "18.5", "36.57", "OUT"])
        # 0.0 against 25.52 is OUT too: a row is marked by its value, never IN by default.
        self.assertEqual(_cells(text, "General play, 1-2 s")[0][3:6], ["0.0", "25.52", "OUT"])

    def test_time_on_ball_rows_against_their_own_references(self):
        # Each band is printed beside its own published value (WOODS19 Table 2): the four
        # general-play bands beside the general figures, the four after a mark or free
        # beside theirs. 100 disposals: 37, 26, 7, 4 in general play (each within 10% of
        # 36.57, 25.52, 6.83, 4.32: IN); 1, 3, 3, 19 after (1.0 is within 20% of 0.85 but
        # not 10%: NEAR; 3.0 within 10% of 3.27: IN; 3.0 below 3.35 x 0.9 = 3.015: NEAR;
        # 19.0 within 10% of 19.15: IN).
        text = br.render([row([team(100, gen=(37, 26, 7, 4), stop=(1, 3, 3, 19)), team()])], REFS, SHAPE_REFS)
        for title, key, mine, marks in (("General play", "general", ["37.0", "26.0", "7.0", "4.0"],
                                          ["IN", "IN", "IN", "IN"]),
                                         ("After a mark or free", "after_mark_or_free", ["1.0", "3.0", "3.0", "19.0"],
                                          ["NEAR", "IN", "NEAR", "IN"])):
            for k, band in enumerate(REFS["time_on_ball"]["bands"]):
                got = _cells(text, f"{title}, {band}")
                self.assertEqual(len(got), 1, band)
                self.assertEqual(got[0][3:6], [mine[k], str(REFS["time_on_ball"][key][k]), marks[k]], f"{title}, {band}")

    def test_pressure_rows_against_their_own_references(self):
        # 100 disposals with 36, 29, 18, 10 and 7 opponents within 3 m, each beside the
        # paper's own band (35.58, 29.03, 18.06, 9.61, 7.71): all within 10%, so all IN.
        text = br.render([row([team(100, pressure=(36, 29, 18, 10, 7)), team()])], REFS, SHAPE_REFS)
        want = [["36.0", "35.58", "IN"], ["29.0", "29.03", "IN"], ["18.0", "18.06", "IN"], ["10.0", "9.61", "IN"],
                ["7.0", "7.71", "IN"]]
        for k, label in enumerate(br.PRESSURE_LABELS):
            got = _cells(text, label)
            self.assertEqual(len(got), 1, label)
            self.assertEqual(got[0][3:6], want[k], label)

    def test_marked_kick_length_against_the_mean(self):
        # Two marked kicks of 20 and 30 m: mean 25.0 against SPEN19's 25.0 (IN); sd 5.0
        # against its 11.8 (5.0 is below 11.8 x 0.8 = 9.44: OUT).
        text = br.render([row([team(2, mk=(2, 50.0, 1300.0)), team()])], REFS, SHAPE_REFS)
        self.assertEqual(_cells(text, "Marked kick length (m)")[0][3:6], ["25.0", "25.0", "IN"])
        self.assertEqual(_cells(text, "Marked kick length, sd (m)")[0][3:6], ["5.0", "11.8", "OUT"])

    def test_speed_bands_in_order(self):
        # One disposal at 7.5 m/s: the 7-8 band holds all of it, every other band none.
        t = team(1, move=(1, 7.5, 56.25))
        t["move"]["hist"][7] = 1
        text = br.render([row([t, team()])], REFS, SHAPE_REFS)
        heads = _cells(text, "carrier's speed at disposal (m/s)")
        self.assertEqual(heads[0][1:], br.SPEED_BANDS)
        got = _cells(text, "percent of disposals")
        self.assertEqual(len(got), 1)
        self.assertEqual(got[0][1:], ["0.0"] * 7 + ["100.0"] + ["0.0"] * 3)

    def test_men_in_zone_marked_except_the_centre(self):
        # A throw-up in either 50 with 23 men in the ball's zone, against Alexander 2021's
        # 23 (a count, never stretched: 22.5..23.5): IN.
        b = {"stp_50": [sums(1, in_zone=23.0), sums(1, in_zone=23.0)],
             "centre": [sums(1, in_zone=23.0), sums(1, in_zone=23.0)]}
        refs = json.loads(json.dumps(SHAPE_REFS))
        # The centre bounce is reported, never marked, even where a reference would mark it.
        refs["phases"]["centre"] = {"in_zone": dict(refs["phases"]["stp_50"]["in_zone"])}
        text = br.render([row([team(), team()], b)], REFS, refs)
        stp = _cells(text, "Ball-up or throw-in in either 50")
        self.assertEqual(len(stp), 1)
        self.assertEqual(stp[0][2:5], ["23.0", "22.5..23.5", "IN"])
        centre = _cells(text, "Centre bounce (at the bounce)")
        self.assertEqual(len(centre), 1)
        self.assertEqual(centre[0][2:5], ["23.0", "22.5..23.5", "-"])

    def test_shape_mean_is_one_value_a_side_a_log(self):
        # Side 0: one snapshot with 10 men in the zone; side 1: three with 60 in all
        # (20 each). One value a side a log: (10 + 20) / 2 = 15.0, never the pooled 70 / 4 = 17.5.
        b = {"att_amid": [sums(1, in_zone=10.0), sums(3, in_zone=60.0)]}
        got = br.phase_means([row([team(), team()], b)], "in_zone")
        self.assertEqual(got["att_amid"]["mean"], 15.0)
        self.assertEqual(got["att_amid"]["n"], 4)

    def test_grounds_not_pooled_in_the_behaviour_table(self):
        # An MCG log with all 100 disposals in general play inside 1 s and a fallback-oval
        # log with none: each ground's table shows its own log (100.0, then 0.0), never
        # the two pooled (50.0).
        rows = [row([team(100, gen=(100, 0, 0, 0)), team()], log="a.poslog.jsonl"),
                row([team(100), team()], ground="", field=[172.6, 134.8], log="b.poslog.jsonl")]
        got = _cells(br.render(rows, REFS, SHAPE_REFS), "General play, 0-1 s")
        self.assertEqual(len(got), 2)
        self.assertEqual([c[3] for c in got], ["100.0", "0.0"])


def _cells(text, label):
    """The cells of each table row of `text` whose first cell is `label`."""
    out = []
    for ln in text.splitlines():
        if ln.startswith(f"| {label} |"):
            out.append([c.strip() for c in ln.strip().strip("|").split("|")])
    return out


if __name__ == "__main__":
    unittest.main(verbosity=1)
