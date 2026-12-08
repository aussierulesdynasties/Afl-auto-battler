#!/usr/bin/env python3
"""Writes the position logs in this folder (footballing-brain N2).

Three short scripted passages, one a ground, for the behaviour harness
(tools/balance.sh behaviour --logs tests/fixtures/poslog) and its suite
(tests/test_behaviour_probe.gd). They are made up: 36 men steered by the
script below, not a match and not real footage (header "kind": "synthetic"),
so their marks against real AFL mean nothing. Between them they carry every
event the log knows (tools/balance/poslog.gd).

No random numbers: the same script writes the same bytes.

    python3 -I tests/fixtures/poslog/make_fixtures.py
"""
import json
import math
import os

HERE = os.path.dirname(os.path.abspath(__file__))
SOURCE = "tests/fixtures/poslog/make_fixtures.py"

# Where each of a side's 18 stands, as a share of the goal line's distance (x,
# toward the goal it attacks) and of the half width (y): ruck and two followers,
# wing-centre-wing, half-forwards, forwards, half-backs, backs.
HOME = [(-0.03, 0.00), (-0.08, 0.10), (-0.08, -0.10),
        (-0.05, 0.55), (-0.10, 0.00), (-0.05, -0.55),
        (0.45, 0.45), (0.45, 0.00), (0.45, -0.45),
        (0.80, 0.30), (0.88, 0.00), (0.80, -0.30),
        (-0.45, 0.45), (-0.45, 0.00), (-0.45, -0.45),
        (-0.80, 0.30), (-0.88, 0.00), (-0.80, -0.30)]
FOLLOWERS = [0, 1, 2, 18, 19, 20]
TAKES = ("gather", "mark", "free")
DISPOSALS = ("kick", "handball")


def side_of(i):
    return 0 if i < 18 else 1


def top_speed(i):
    """Each man's flat-out speed, 6.0 to 8.5 m/s, fixed by his number."""
    return 6.0 + 2.5 * ((i * 0.618) % 1.0)


class Passage:
    def __init__(self, name, ground, field, goal_x, label, seed, last):
        self.name, self.ground, self.field, self.goal_x = name, ground, field, goal_x
        self.label, self.seed, self.last = label, seed, last
        self.script = {}     # tenth -> [(verb, args)], in the order written

    def at(self, tenth, verb, **args):
        self.script.setdefault(tenth, []).append((verb, args))

    def home(self, i):
        fx, fy = HOME[i % 18]
        x, y = fx * self.goal_x, fy * self.field[1] * 0.5 * 0.85
        if side_of(i) == 1:      # the other side kicks the other way and stands goal side of its man
            return (-x + 2.5, -y + 1.5)
        return (x, y)

    def on_ground(self, x, y):
        """(x, y) pulled inside the oval: 1 m in from the goal lines, 2 m in from the boundary at the wings."""
        r = math.hypot(x / (self.goal_x - 1.0), y / (self.field[1] * 0.5 - 2.0))
        return (x / r, y / r) if r > 1.0 else (x, y)

    def write(self):
        rows = []
        first = self.script[0][0][1]["at"]       # every passage starts with a bounce or a throw-up
        ball = [first[0], first[1], 0.0]
        pos = []
        for i in range(36):
            hx, hy = self.home(i)
            pos.append(list(self.on_ground(hx + 0.3 * ball[0], hy + 0.3 * ball[1])))
        for n, i in enumerate(FOLLOWERS):        # the rucks and followers ring the ball
            ang = 2.0 * math.pi * n / len(FOLLOWERS)
            pos[i] = [ball[0] + (2.5 + 0.5 * n) * math.cos(ang), ball[1] + (2.5 + 0.5 * n) * math.sin(ang)]
        state, holder, poss = "loose", -1, -1
        anchor, anchor_t, aim, arrive = list(ball), 0, None, 0
        carry, chasers, gap, leads, placed = {}, [], 1.0, {0: "ball", 18: "ball"}, False
        for k in range(self.last + 1):
            if k > 0:
                if placed:           # a set-up: every man is put back where he starts
                    pos = [list(self.home(i)) for i in range(36)]
                    placed = False
                else:
                    self._move(pos, ball, holder, carry, chasers, gap, leads)
            # Before the frame: a man takes the ball, or the umpire puts it in play.
            for verb, a in self.script.get(k, []):
                if verb in TAKES:
                    holder, poss, state = a["who"], side_of(a["who"]), "held"
                    leads = {i: to for i, to in leads.items() if to != "ball" and i != holder}
                elif verb in ("bounce", "throwup"):
                    state, holder, poss = "loose", -1, -1
                    anchor, anchor_t, aim, arrive = [a["at"][0], a["at"][1], 0.0], k, None, k
            # The ball: in the holder's hands, else on its way from where it last was.
            if state == "held":
                ball = [pos[holder][0], pos[holder][1], 1.0]
            elif aim is not None:
                to = pos[aim] if isinstance(aim, int) else aim
                f = min(1.0, max(0.0, (k - anchor_t) / float(max(1, arrive - anchor_t))))
                rise = 0.0
                if state == "flight":
                    rise = min(12.0, 0.15 * math.hypot(to[0] - anchor[0], to[1] - anchor[1])) * 4.0 * f * (1.0 - f)
                ball = [anchor[0] + (to[0] - anchor[0]) * f, anchor[1] + (to[1] - anchor[1]) * f,
                        (1.0 if state == "flight" else 0.0) + rise]
            else:
                ball = list(anchor)
            frame_pos = []
            for p in pos:
                frame_pos += [round(p[0], 2), round(p[1], 2)]
            rows.append({"t": round(k / 10.0, 1), "q": 1, "p": frame_pos,
                         "b": [round(ball[0], 2), round(ball[1], 2), round(ball[2], 2)],
                         "bs": state, "h": holder, "poss": poss})
            # After the frame: what happened at this moment, in the order written.
            for verb, a in self.script.get(k, []):
                if verb == "lead":
                    leads[a["who"]] = a["to"]
                elif verb == "carry":
                    carry[a["who"]] = a["to"]
                elif verb == "chase":
                    chasers, gap = a["who"], a.get("gap", 1.0)
                elif verb == "loose":
                    state, holder = "loose", -1
                    anchor, anchor_t, aim, arrive = list(ball), k, a["to"], a["arrive"]
                else:
                    row = {"t": round(k / 10.0, 1), "e": verb}
                    if "who" in a:
                        row["i"] = a["who"]
                    rows.append(row)
                    if verb in DISPOSALS:
                        carry.pop(a["who"], None)
                        state, holder = "flight", -1
                        anchor, anchor_t, aim, arrive = list(ball), k, a["to"], a["arrive"]
                    elif verb in ("goal", "behind"):
                        state, holder, poss = "dead", -1, -1
                        anchor, aim = list(ball), None
                    elif verb == "setup":
                        placed = True
                        anchor, aim = [0.0, 0.0, 0.0], None
                        carry, chasers, leads = {}, [], {}
        players = [{"id": ("h%02d" % (i + 1)) if i < 18 else ("a%02d" % (i - 17)), "side": side_of(i)}
                   for i in range(36)]
        head = {"poslog": 1, "hz": 10, "kind": "synthetic", "label": self.label, "seed": self.seed,
                "source": SOURCE, "ground": self.ground, "field": self.field, "goal_x": self.goal_x,
                "attack": [1, -1], "players": players}
        with open(os.path.join(HERE, self.name + ".poslog.jsonl"), "w", encoding="utf-8", newline="\n") as f:
            for obj in [head] + rows:
                f.write(json.dumps(obj, separators=(",", ":")) + "\n")
        return len(rows)

    def _move(self, pos, ball, holder, carry, chasers, gap, leads):
        """One 0.1 s step: every man toward where he is headed, no faster than he can run."""
        for i in range(36):
            if i == holder:
                to, pace = carry.get(i, pos[i]), 0.8
            elif i in chasers:
                ang = 0.7 + 2.0 * math.pi * chasers.index(i) / len(chasers)
                to, pace = (ball[0] + gap * math.cos(ang), ball[1] + gap * math.sin(ang)), 1.0
            elif i in leads:
                to, pace = (ball if leads[i] == "ball" else leads[i]), 1.0
            else:
                hx, hy = self.home(i)
                to, pace = self.on_ground(hx + 0.3 * ball[0], hy + 0.3 * ball[1]), 0.55
            dx, dy = to[0] - pos[i][0], to[1] - pos[i][1]
            dist = math.hypot(dx, dy)
            step = min(dist, top_speed(i) * pace * 0.1)
            if dist > 1e-9:
                pos[i][0] += dx / dist * step
                pos[i][1] += dy / dist * step


def mcg():
    """A centre bounce won and taken forward by hand and by foot: two marked kicks and a goal."""
    p = Passage("passage_mcg", "MCG", [160.0, 141.0], 80.0, "centre bounce to a goal", 1, 165)
    p.at(0, "bounce", at=(0.0, 0.0))
    p.at(4, "hitout", who=0)
    p.at(4, "loose", to=1, arrive=9)
    p.at(4, "lead", who=1, to="ball")
    p.at(9, "gather", who=1)
    p.at(9, "clearance", who=1)
    p.at(9, "carry", who=1, to=(25.0, 8.0))
    p.at(9, "chase", who=[19, 22], gap=1.0)
    p.at(9, "lead", who=4, to=(14.0, 2.0))
    p.at(12, "tackle", who=19)
    p.at(15, "handball", who=1, to=4, arrive=18)
    p.at(18, "gather", who=4)
    p.at(18, "carry", who=4, to=(40.0, -5.0))
    p.at(18, "chase", who=[20], gap=2.0)
    p.at(18, "lead", who=7, to=(45.0, 8.0))
    p.at(34, "kick", who=4, to=7, arrive=50)
    p.at(34, "inside50", who=4)
    p.at(34, "chase", who=[], gap=1.0)
    p.at(50, "mark", who=7)
    p.at(50, "lead", who=10, to=(62.0, -6.0))
    p.at(78, "kick", who=7, to=10, arrive=92)
    p.at(92, "mark", who=10)
    p.at(92, "lead", who=9, to=(70.0, 12.0))
    p.at(104, "kick", who=10, to=9, arrive=112)
    p.at(112, "mark", who=9)
    p.at(148, "kick", who=9, to=(80.0, 0.0), arrive=155)
    p.at(155, "goal", who=9)
    p.at(157, "setup")
    p.at(165, "end")
    return p


def marvel():
    """A throw-up on the wing, a turnover, a rebound, a free kick and a behind."""
    p = Passage("passage_marvel", "Marvel Stadium", [160.0, 129.0], 80.0, "wing throw-up to a behind", 2, 150)
    p.at(0, "throwup", at=(-20.0, 40.0))
    p.at(3, "hitout", who=18)
    p.at(3, "loose", to=19, arrive=8)
    p.at(3, "lead", who=19, to="ball")
    p.at(8, "gather", who=19)
    p.at(8, "clearance", who=19)
    p.at(8, "carry", who=19, to=(-35.0, 30.0))
    p.at(8, "chase", who=[1, 2, 4], gap=1.0)
    p.at(8, "lead", who=20, to=(-30.0, 34.0))
    p.at(22, "tackle", who=1)
    p.at(24, "handball", who=19, to=20, arrive=27)
    p.at(27, "gather", who=20)
    p.at(27, "carry", who=20, to=(-45.0, 20.0))
    p.at(27, "chase", who=[2], gap=1.5)
    p.at(27, "lead", who=13, to=(-38.0, 12.0))
    p.at(31, "kick", who=20, to=13, arrive=44)
    p.at(31, "inside50", who=20)
    p.at(31, "chase", who=[], gap=1.0)
    p.at(44, "mark", who=13)
    p.at(44, "intercept", who=13)
    p.at(44, "turnover", who=20)
    p.at(44, "lead", who=3, to=(-8.0, 36.0))
    p.at(66, "kick", who=13, to=3, arrive=82)
    p.at(66, "rebound50", who=13)
    p.at(82, "mark", who=3)
    p.at(82, "carry", who=3, to=(10.0, 36.0))
    p.at(82, "lead", who=6, to=(22.0, 30.0))
    p.at(82, "lead", who=32, to=(22.0, 31.0))
    p.at(82, "lead", who=23, to=(20.0, 34.0))
    p.at(86, "kick", who=3, to=6, arrive=101)
    p.at(101, "spoil", who=32)
    p.at(101, "loose", to=23, arrive=106)
    p.at(101, "lead", who=23, to="ball")
    p.at(101, "chase", who=[6], gap=0.8)
    p.at(106, "gather", who=23)
    p.at(112, "tackle", who=6)
    p.at(113, "free", who=6)
    p.at(113, "chase", who=[], gap=1.0)
    p.at(120, "kick", who=6, to=(80.0, 5.0), arrive=147)
    p.at(147, "behind", who=6)
    p.at(150, "end")
    return p


def fallback():
    """A throw-up inside 50 on a ground with no name: a crowded handball, a run and two short kicks."""
    p = Passage("passage_no_ground", "", [172.6, 134.8], 85.0, "forward-50 throw-up", 3, 83)
    p.at(0, "throwup", at=(60.0, -20.0))
    p.at(3, "hitout", who=0)
    p.at(3, "loose", to=2, arrive=7)
    p.at(3, "lead", who=2, to="ball")
    p.at(3, "chase", who=[19, 20, 18, 34], gap=0.8)
    p.at(7, "gather", who=2)
    p.at(7, "lead", who=1, to=(55.0, -12.0))
    p.at(12, "handball", who=2, to=1, arrive=17)
    p.at(17, "gather", who=1)
    p.at(17, "carry", who=1, to=(50.0, 15.0))
    p.at(17, "chase", who=[19], gap=2.5)
    p.at(17, "lead", who=9, to=(72.0, 14.0))
    p.at(45, "kick", who=1, to=9, arrive=55)
    p.at(45, "chase", who=[], gap=1.0)
    p.at(55, "mark", who=9)
    p.at(55, "lead", who=11, to=(76.0, -8.0))
    p.at(57, "interchange", who=5)
    p.at(70, "kick", who=9, to=11, arrive=79)
    p.at(79, "mark", who=11)
    p.at(83, "end")
    return p


def main():
    for passage in (mcg(), marvel(), fallback()):
        n = passage.write()
        print("%s.poslog.jsonl: %d rows" % (passage.name, n))


if __name__ == "__main__":
    main()
