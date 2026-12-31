#!/usr/bin/env python3
"""Our own chunk planner: read scene/film.json, emit the matrix JSON."""
import json
import os
import sys
from pathlib import Path

scene = Path(sys.argv[1])
chunk = max(1, int(sys.argv[2]))

for name in ("film.json", "scene.blood", "sounds.csv"):
    if not (scene / name).is_file():
        sys.exit(f"scene/{name} is missing. Add the film files to scene/ "
                 "before dispatching (see scene/README.md).")

frames = int(json.loads((scene / "film.json").read_text())["frames"])
include = []
start = 0
i = 0
while start < frames:
    end = min(frames - 1, start + chunk - 1)
    include.append({"chunk": i, "start": start, "end": end})
    start = end + 1
    i += 1

print(f"{frames} frames -> {len(include)} chunks of up to {chunk}")
with open(os.environ["GITHUB_OUTPUT"], "a") as f:
    f.write(f"frames={frames}\n")
    f.write("matrix=" + json.dumps({"include": include}) + "\n")
