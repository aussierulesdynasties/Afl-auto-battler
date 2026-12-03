"""Fails if a picture that a ground model's import writes next to it is not pinned (docs/GROUND_ASSETS.md).

    python3 -I tools/check_ground_pictures.py                # after tools/ground_assets.sh fetch (CI preflight)
    python3 -I tools/check_ground_pictures.py --lock FILE    # against another copy of the lock

A ground model whose .import says gltf/embedded_image_handling=1 ("Extract Textures") makes Godot's
import write every picture inside the model next to it, as <model>_<picture name>.<ext>, and the
imported scene loads those files. Like every ground file they must be pinned in
tools/ground_assets.lock, with their .import committed here. If one is not, a checkout that loses it
(anything that clears untracked files) keeps its import cache, the import never writes the picture
again, and the model fails to load ("Resource file not found"). That happened to the MCG's two seat
pictures and to all 46 backdrop models on 2026-12-03.

For each pinned model that extracts its pictures, this reads the pictures inside it and fails unless
each one has a pinned file next to the model, and that file's .import is committed. A pinned file is
found by its bytes (its sha256 in the lock is the picture's), or else by the name the import gives it:
<model>_<picture name, any file extension dropped>[_<number> when two pictures share a name].<ext>.
It needs the models in place, not the pictures.
"""
import argparse
import collections
import hashlib
import json
import re
import struct
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
EXTRACT = "gltf/embedded_image_handling=1"


def file_stem(name):
    """The picture's name as the import writes it in a file name (Godot: get_basename, validate_filename)."""
    if "." in name:
        name = name.rsplit(".", 1)[0]
    return re.sub(r'[:/\\?*"|%<>]', "_", name)


def pinned(lock):
    """path -> sha256 for every file the lock pins."""
    out = {}
    for line in Path(lock).read_text(encoding="utf-8").splitlines():
        sha, sep, path = line.partition("  ")
        if sep and len(sha) == 64:
            out[path] = sha
    return out


def tracked():
    """Every file git tracks under assets/grounds/."""
    res = subprocess.run(["git", "-C", str(ROOT), "ls-files", "-z", "--", "assets/grounds"],
        capture_output=True, check=True)
    return {p for p in res.stdout.decode("utf-8").split("\0") if p}


def pictures(glb):
    """(name, sha256) of every picture stored inside a binary glTF."""
    with open(glb, "rb") as f:
        magic, _version, _length, json_len, json_type = struct.unpack("<4sIIII", f.read(20))
        if magic != b"glTF" or json_type != 0x4E4F534A:
            raise ValueError("not a binary glTF")
        doc = json.loads(f.read(json_len))
        bin_start = 20 + json_len + 8
        out = []
        for i, image in enumerate(doc.get("images", [])):
            if "bufferView" not in image:
                continue  # a file beside the model, which the import does not write
            view = doc["bufferViews"][image["bufferView"]]
            f.seek(bin_start + view.get("byteOffset", 0))
            data = f.read(view["byteLength"])
            out.append((image.get("name") or str(i), hashlib.sha256(data).hexdigest()))
    return out


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--lock", default=str(ROOT / "tools" / "ground_assets.lock"))
    args = ap.parse_args()
    pins = pinned(args.lock)
    files = tracked()
    problems = []
    models = pics = 0
    for imp in sorted(p for p in files if p.endswith(".glb.import")):
        glb = imp[:-len(".import")]
        if glb not in pins:
            continue
        if EXTRACT not in (ROOT / imp).read_text(encoding="utf-8").splitlines():
            continue
        if not (ROOT / glb).is_file():
            problems.append(f"{glb}: not in place, so its pictures can't be read: run tools/ground_assets.sh fetch")
            continue
        models += 1
        prefix = glb[:-len(".glb")] + "_"
        beside = collections.defaultdict(list)  # sha256 -> pinned files next to the model
        for path, sha in pins.items():
            if path.startswith(prefix) and "/" not in path[len(prefix):]:
                beside[sha].append(path)
        inside = collections.defaultdict(list)  # sha256 -> names of the pictures inside the model
        for name, sha in pictures(ROOT / glb):
            inside[sha].append(name)
        found = []  # the pinned file of each picture
        unmatched = []  # pictures no pinned file has the bytes of
        for sha, names in sorted(inside.items(), key=lambda kv: kv[1]):
            pics += len(names)
            have = sorted(beside.get(sha, []))
            found += have[:len(names)]
            unmatched += names[len(have):]
        spare = sorted(set(p for ps in beside.values() for p in ps) - set(found))
        stems = collections.Counter(file_stem(name) for ns in inside.values() for name in ns)
        for name in sorted(unmatched):
            stem = file_stem(name)
            named = [p for p in spare if re.fullmatch(re.escape(prefix + stem) + r"(_\d+)?\.[^./]+", p)]
            if named:
                found.append(named[0])
                spare.remove(named[0])
            else:
                number = "_<number>" if stems[stem] > 1 else ""
                problems.append(f"{glb}: its picture '{name}' is not pinned "
                                f"(the import writes it as {prefix}{stem}{number}.<ext>)")
        for path in sorted(found):
            if path + ".import" not in files:
                problems.append(f"{path}: pinned, but its .import is not committed")
    if problems:
        print("Ground models' pictures that a cleaned checkout would lose (docs/GROUND_ASSETS.md):")
        for p in problems:
            print("  " + p)
        print("Fix: import the model, then publish the pictures the import writes next to it")
        print("(tools/ground_assets.sh publish \"why\" PATH...) and commit their .import files.")
        return 1
    print(f"Every picture ground models extract on import is pinned ({models} models, {pics} pictures).")
    return 0


if __name__ == "__main__":
    sys.exit(main())
