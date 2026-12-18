#!/usr/bin/env python3

# SPDX-FileCopyrightText: 2026 United Security Providers AG, Switzerland
#
# SPDX-License-Identifier: GPL-3.0-only

"""Fill, check or update the example command outputs of a scenario using a `make test` transcript.

An output block is the fenced block of an `example` / `expected command output` <details> section following an
{{exec}} block; it gets the output of the last attempt of that exec block (matched by step and line).
Volatile values (timestamps, IDs, IPs, pod hashes, ...) are ignored when comparing outputs.

usage: tools/fill-outputs.py [--check | --update] <scenario> [transcript]
         (default)  replace TODO-OUTPUT placeholders only
         --check    report outputs differing from the transcript (exit 1 if any)
         --update   also rewrite outputs differing from the transcript
       transcript defaults to local/test/out/<scenario>/transcript.log
"""

import difflib
import glob
import os
import re
import sys

PLACEHOLDER = "TODO-OUTPUT"
SUMMARIES = {f"<summary>{kind} command output</summary>" for kind in ("example", "expected")}
BLOCK_RE = re.compile(r"^  \$ \[step (\d+) line (\d+) \((\w+)\), attempt \d+\]$")
END_RE = re.compile(r"^(  [!+-] |=== )")
FENCE_RE = re.compile(r"^\s*```")
EXEC_END_RE = re.compile(r"^\s*```\{\{exec")
# go module paths in log lines may reveal internal hosts: [host/group/module@v1.2.3/... -> [.../module@v1.2.3/...
MODULE_RE = re.compile(r"\[[\w.-]+(?:/[\w.-]+)*/([\w.-]+@v[\w.-]+/)")
VOLATILE = [
    r"\d{4}-\d\d-\d\d[ T][\d:.]+Z?",                    # log timestamps
    r"\w{3}, \d\d \w{3} \d{4} [\d:]+ GMT",              # http dates
    r"[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}",
    r"-[a-z0-9]{8,10}-[a-z0-9]{5}\b",                   # pod name hashes
    r"\d{1,3}(?:\.\d{1,3}){3}(?::\d+)?",                # ip addresses (and ports)
    r"(?<=_id=\")\d+|(?<=duration=)\d+",                # access log counters
    r"(?<=\]\[)\d+(?=\]\[)",                            # log thread ids
    r"\b\d+(?:\.\d+)?(?:ms|s|m|h|d)\b",                 # ages / durations
]
VOLATILE_RE = re.compile("|".join(VOLATILE))


def normalize(lines):
    return [VOLATILE_RE.sub("#", line).rstrip() for line in lines]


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
            buf.append(MODULE_RE.sub(r"[.../\1", line))
    if key:
        outputs[key] = buf
    return outputs


def output_blocks(lines):
    """yield (exec fence line, first, end) of each output block, lines[first:end] being its content"""
    fence = exec_line = None
    in_output = False
    for i, line in enumerate(lines):
        if line.strip() in SUMMARIES:
            in_output = exec_line is not None
        elif FENCE_RE.match(line) and fence is None:
            fence = i + 1
        elif FENCE_RE.match(line):
            if EXEC_END_RE.match(line):
                exec_line = fence
            elif in_output:
                yield exec_line, fence, i
                exec_line, in_output = None, False
            fence = None


def process(path, step, outputs, mode):
    lines = open(path).read().split("\n")
    changed = missing = differ = 0
    for exec_line, first, end in reversed(list(output_blocks(lines))):
        doc = lines[first:end]
        placeholder = doc == [PLACEHOLDER]
        if not placeholder and mode == "fill":
            continue
        out = outputs.get((step, exec_line))
        if out is None:
            print(f"  missing: {path}:{first} (no output recorded for exec block at line {exec_line})")
            missing += 1
            continue
        while out and out[-1] == "":
            out = out[:-1]
        if not placeholder and normalize(doc) == normalize(out):
            continue
        if not placeholder:
            differ += 1
            print(f"  differs: {path}:{first} (exec block at line {exec_line})")
            sys.stdout.writelines(f"    {d}\n" for d in difflib.unified_diff(doc, out, "doc", "run", lineterm="", n=0))
        if mode != "check":
            lines[first:end] = out
            changed += 1
    if changed:
        open(path, "w").write("\n".join(lines))
    return changed, missing, differ


def main():
    args = sys.argv[1:]
    mode = {"--check": "check", "--update": "update"}.get(args[0] if args else None, "fill")
    if mode != "fill":
        args = args[1:]
    if len(args) not in (1, 2):
        sys.exit(__doc__.split("usage: ")[1])
    scenario = args[0].rstrip("/")
    root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
    transcript = args[1] if len(args) == 2 else os.path.join(root, "local/test/out", os.path.basename(scenario), "transcript.log")
    outputs = read_outputs(transcript)
    failed = 0
    for path in sorted(glob.glob(os.path.join(scenario, "step*", "info.md"))):
        step = int(re.search(r"step(\d+)", os.path.basename(os.path.dirname(path)))[1])
        changed, missing, differ = process(path, step, outputs, mode)
        failed += missing + (differ if mode == "check" else 0)
        print(f"{path}: {'differ' if mode == 'check' else 'changed'} {differ if mode == 'check' else changed}")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
