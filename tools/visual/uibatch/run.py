#!/usr/bin/env python3
"""Throwaway batch runner for the UI pass: runs its share of a capture list, two tools at a time.
usage: run.py <set> <shard> <shards> [name,name...]"""
import os, subprocess, sys, time
from concurrent.futures import ThreadPoolExecutor
here = os.path.dirname(os.path.abspath(__file__))
sets, shard, shards = sys.argv[1].split("+"), int(sys.argv[2]), int(sys.argv[3])
only = set(filter(None, (sys.argv[4] if len(sys.argv) > 4 else "").split(",")))
godot = os.path.expanduser("~/godot/godot")
jobs = []
for s in sets:
    for line in open(os.path.join(here, s + ".txt")):
        line = line.rstrip("\n")
        if line.strip() and not line.startswith("#"):
            parts = (line.split("|") + ["", ""])[:4]
            if not only or parts[0] in only:
                jobs.append((s, *parts))
mine = jobs[shard::shards]
if sets == ["phone"] and any("FILM=" in j[4] for j in mine):
    open("override.cfg", "w").write("[display]\n\nwindow/size/viewport_width=780\nwindow/size/viewport_height=1688\n")

def one(job):
    s, name, tool, args, env = job
    d = os.path.join(os.getcwd(), "out", s, name)
    os.makedirs(d, exist_ok=True)
    sub = lambda t: t.replace("@O", d + "/s").replace("@D", d)
    w, h, k = ("390", "844", "2") if s.startswith("phone") else ("1280", "720", "1.5")
    e = dict(os.environ, CAP_SCALE=k, CAP_W=w, CAP_H=h, CAP_OUT=d + "/s", CAP_DIR=d, XDG_DATA_HOME=os.path.join(os.getcwd(), "data", s, name),
             LIBGL_ALWAYS_SOFTWARE="1", LP_NUM_THREADS="2")
    for kv in env.split():
        a, b = kv.split("=", 1)
        e[a] = sub(b)
    os.makedirs(e["XDG_DATA_HOME"], exist_ok=True)
    film = ["--write-movie", d + "/film.avi", "--fixed-fps", "30", "--resolution", e["FILM"]] if "FILM" in e else []
    t = time.time()
    with open(os.path.join(d, "log.txt"), "w") as log:
        try:
            rc = subprocess.run([godot, "--path", ".", "--audio-driver", "Dummy", "--rendering-method", "gl_compatibility", *film, "--script",
                                 f"tools/visual/{tool}.gd", "--", *sub(args).split()], stdout=log, stderr=subprocess.STDOUT, env=e,
                                timeout=float(e.get("CAP_TIMEOUT", "480"))).returncode
        except subprocess.TimeoutExpired:
            rc = "timeout"
    if film: subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", d + "/film.avi", "-an", "-c:v", "libx264", "-crf", "20", "-pix_fmt", "yuv420p", d + "/film.mp4"]); os.path.exists(d + "/film.mp4") and os.remove(d + "/film.avi")
    n = sum(f.endswith(".png") for _, _, fs in os.walk(d) for f in fs)
    print(f"{s}/{name}: rc={rc} {n} pictures {time.time()-t:.0f}s", flush=True)

with ThreadPoolExecutor(2) as pool:
    list(pool.map(one, mine))
