#!/usr/bin/env python3
"""Cut one Suno take into named clips.

  python .claude/skills/aflcommentary/scripts/cut_take.py caller-001.wav [--take caller-001] [--out DIR] [--force] [--replace]

The take's id comes from the file name unless --take gives it. The names come from docs/commentary/takes.json, in order.
The first and last lines of every script are warm-ups and are thrown away. Needs ffmpeg.

A take has a known number of lines, so the cuts go in the longest silences (one fewer than the lines). It refuses to cut
when the shortest gap it would cut at is barely longer than the longest pause it would leave inside a line: that is what
a dropped, doubled or run-together line looks like. A count that matches does not prove the words: listen to each clip.
"""
import argparse, json, re, statistics, subprocess, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[4]
QUIET, MIN_GAP, CLEAR = "-40dB", 0.12, 1.2   # a silence; the shortest one counted; how much longer a cut must be than a pause
PRE, POST = 0.04, 0.12                        # breath kept either side of a clip
LOUD, PEAK = -18.0, -1.5                      # one gain for the whole take, so a goal stays louder than a quiet word


def ff(*a):
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostdin", "-y", *a], capture_output=True, text=True, errors="replace")
    if r.returncode: sys.exit(r.stderr[-800:])
    return r.stderr


def main():
    p = argparse.ArgumentParser(); p.add_argument("wav"); p.add_argument("--take"); p.add_argument("--out"); p.add_argument("--force", action="store_true"); p.add_argument("--replace", action="store_true")
    a = p.parse_args(); src = Path(a.wav)
    take = a.take or re.sub(r"(-test)-?\d*$", r"\1", src.stem)
    book = json.loads((ROOT / "docs/commentary/takes.json").read_text(encoding="utf-8"))
    if take not in book: sys.exit(f"No take called {take}. Name the file after its take, or pass --take.")
    lines, clips = book[take]["lines"], book[take]["clips"]
    out = Path(a.out or src.with_suffix(""))
    if out.exists() and any(out.glob("*.wav")) and not a.replace: sys.exit(f"{out} already has clips. Use --out for another folder, or --replace.")
    out.mkdir(parents=True, exist_ok=True)
    m = json.loads(re.findall(r"\{[^{}]*\}", ff("-i", str(src), "-af", f"loudnorm=I={LOUD}:TP={PEAK}:print_format=json", "-f", "null", "-"))[-1])
    gain = min(LOUD - float(m["input_i"]), PEAK - float(m["input_tp"]))
    lev = f"volume={gain:.2f}dB"
    log = ff("-i", str(src), "-af", f"{lev},silencedetect=noise={QUIET}:d={MIN_GAP}", "-f", "null", "-")
    h, mi, s = re.search(r"Duration: (\d+):(\d+):([\d.]+)", log).groups(); dur = int(h) * 3600 + int(mi) * 60 + float(s)
    st = [max(0.0, float(x)) for x in re.findall(r"silence_start: (-?[\d.]+)", log)]
    en = [float(x) for x in re.findall(r"silence_end: ([\d.]+)", log)]; en += [dur] * (len(st) - len(en))
    gaps = list(zip(st, en))
    start = gaps[0][1] if gaps and gaps[0][0] < 0.05 else 0.0
    end = gaps[-1][0] if gaps and gaps[-1][1] > dur - 0.05 else dur
    inner = [(x, y) for x, y in gaps if x > start and y < end]
    want = len(lines) + 1                      # the lines and two warm-ups, so one fewer cuts than pieces
    ranked = sorted(inner, key=lambda g: g[0] - g[1])
    if len(ranked) < want: sys.exit(f"{take}: only {len(ranked) + 1} pieces for {want + 1} lines. Lines are missing or run together. Nothing cut.")
    low = ranked[want - 1][1] - ranked[want - 1][0]
    nxt = ranked[want][1] - ranked[want][0] if len(ranked) > want else 0.0
    print(f"{take}: {want + 1} lines, shortest gap {low:.2f}s, longest pause inside a line {nxt:.2f}s, gain {gain:+.1f} dB")
    if nxt and low / nxt < CLEAR and not a.force:
        sys.exit("The gaps and the pauses are too alike to tell apart. A line may be missing or doubled. Nothing cut. Listen, then use --force if it's right.")
    cuts = sorted(ranked[:want]); segs = list(zip([start] + [y for _, y in cuts], [x for x, _ in cuts] + [end]))[1:-1]
    rate = [(b - x) / (len(l) + 6) for (x, b), l in zip(segs, lines)]; mid = statistics.median(rate)
    for (x, b), l, c, r in zip(segs, lines, clips, rate):
        x0, b0 = max(0, x - PRE), min(dur, b + POST); d = b0 - x0
        ff("-ss", f"{x0:.3f}", "-i", str(src), "-t", f"{d:.3f}", "-af", f"{lev},afade=t=in:d=0.005,afade=t=out:st={d - 0.03:.3f}:d=0.03", "-ac", "1", "-ar", "48000", "-c:a", "pcm_s16le", str(out / f"{c}.wav"))
        if not 0.45 < r / mid < 2.2: print(f"  check {c}: {b - x:.2f}s is an odd length for \"{l}\"")
    print(f"  {len(clips)} clips in {out}")


if __name__ == "__main__": main()
