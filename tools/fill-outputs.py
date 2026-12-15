#!/usr/bin/env python3

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

"""Replace TODO-OUTPUT placeholders in a scenario's step markdown with recorded command outputs.

Each TODO-OUTPUT line gets the output of the closest {{exec}} block above it, taken from the
last attempt of that block in a `make test` transcript (blocks are matched by step and line).

usage: tools/fill-outputs.py <scenario> [transcript]   (default: local/test/out/<scenario>/transcript.log)
"""

import glob
import os
import re
import sys

PLACEHOLDER = "TODO-OUTPUT"
BLOCK_RE = re.compile(r"^  \$ \[step (\d+) line (\d+) \((\w+)\), attempt \d+\]$")
END_RE = re.compile(r"^(  [!+-] |=== )")
FENCE_RE = re.compile(r"^\s*```")
EXEC_END_RE = re.compile(r"^\s*```\{\{exec")


def read_outputs(transcript):
    """(step, fence line) -> output lines of the last attempt"""
    outputs, key, buf = {}, None, []
    for line in open(transcript).read().split("\n"):
        m = BLOCK_RE.match(line)
        if m or END_RE.match(line):
            if key:
                outputs[key] = buf
            key, buf = ((int(m[1]), int(m[2])) if m else None), []
        elif key and not line.startswith("    > "):
            buf.append(line)
    if key:
        outputs[key] = buf
    return outputs


def fill(path, step, outputs):
    lines = open(path).read().split("\n")
    filled = missing = 0
    fence = block_start = None
    for i, line in enumerate(lines):
        if FENCE_RE.match(line) and fence is None:
            fence = i + 1
        elif FENCE_RE.match(line):
            if EXEC_END_RE.match(line):
                block_start = fence
            fence = None
        elif line == PLACEHOLDER:
            out = outputs.get((step, block_start))
            if out is None:
                print(f"  missing: {path}:{i + 1} (no output recorded for exec block at line {block_start})")
                missing += 1
                continue
            while out and out[-1] == "":
                out = out[:-1]
            lines[i] = "\n".join(out)
            filled += 1
    if filled:
        open(path, "w").write("\n".join(lines))
    return filled, missing


def main():
    if len(sys.argv) not in (2, 3):
        sys.exit(__doc__.split("usage: ")[1])
    scenario = sys.argv[1].rstrip("/")
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    transcript = sys.argv[2] if len(sys.argv) == 3 else os.path.join(root, "local/test/out", os.path.basename(scenario), "transcript.log")
    outputs = read_outputs(transcript)
    total_missing = 0
    for path in sorted(glob.glob(os.path.join(scenario, "step*", "info.md"))):
        step = int(re.search(r"step(\d+)", os.path.basename(os.path.dirname(path)))[1])
        filled, missing = fill(path, step, outputs)
        total_missing += missing
        print(f"{path}: filled {filled}")
    return 1 if total_missing else 0


if __name__ == "__main__":
    sys.exit(main())
