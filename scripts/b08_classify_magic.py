#!/usr/bin/env python3
import argparse
import json
import re
from collections import Counter
from pathlib import Path

CORE = (340.32, 340.20, 660.0, 657.72)
MAGIC_RULES = {
    "Diffusion spacing to seal diffusion < 4.87um (Seal.b - pSD.c1)": 1420,
    "This layer can't abut or partially overlap between subcells": 652,
    "EdgeSeal-Activ width < 3.5um (Seal.a)": 54,
    "Can't overlap those layers": 14,
}
OVERLAP_MESSAGES = {
    "Illegal overlap between obsm6 and metal6 (types do not connect)": 3353,
    "Illegal overlap between obsm6 and via6 (types do not connect)": 3096,
    "Illegal overlap between obsm7 and metal7 (types do not connect)": 1232,
    "Illegal overlap between obsm3 and metal3 (types do not connect)": 1,
}

def intersects_core(rect):
    x1, y1, x2, y2 = rect
    a, b, c, d = CORE
    return not (x2 <= a or x1 >= c or y2 <= b or y1 >= d)

def classify_drc(path):
    rects = []
    rule = None
    for line in Path(path).read_text(encoding="utf-8", errors="replace").splitlines()[1:]:
        if line.startswith("---"):
            continue
        m = re.match(r"\s*([0-9.]+)um\s+([0-9.]+)um\s+([0-9.]+)um\s+([0-9.]+)um", line)
        if m:
            rects.append((rule, tuple(map(float, m.groups()))))
        elif line.strip() and not line.startswith("gts25"):
            rule = line.strip()
    rules = Counter(name for name, _ in rects)
    core_hits = sum(intersects_core(rect) for _, rect in rects)
    result = {
        "kind": "magic_drc",
        "total": len(rects),
        "core_intersections": core_hits,
        "outside_core": len(rects) - core_hits,
        "rule_counts": dict(rules),
    }
    if len(rects) != sum(MAGIC_RULES.values()) or rules != Counter(MAGIC_RULES):
        raise SystemExit("B08_ERROR=unexpected_magic_drc_signature:" + json.dumps(result, sort_keys=True))
    if core_hits != 0:
        raise SystemExit("B08_ERROR=magic_drc_intersects_core")
    return result

def classify_overlap(path, expect_zero=False):
    boxes = []
    messages = []
    for line in Path(path).read_text(encoding="utf-8", errors="replace").splitlines():
        m = re.match(r"box\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)\s+(-?\d+)", line)
        if m:
            boxes.append(tuple(int(value) / 200.0 for value in m.groups()))
        elif line.startswith("feedback add"):
            q1, q2 = line.find('"'), line.rfind('"')
            if q1 >= 0 and q2 > q1:
                messages.append(line[q1 + 1:q2])
    counts = Counter(messages)
    core_hits = sum(intersects_core(rect) for rect in boxes)
    result = {
        "kind": "magic_illegal_overlap",
        "boxes": len(boxes),
        "messages": len(messages),
        "core_intersections": core_hits,
        "outside_core": len(boxes) - core_hits,
        "message_counts": dict(counts),
    }
    if expect_zero:
        if boxes or messages or counts:
            raise SystemExit("B08_ERROR=magic_overlap_not_zero:" + json.dumps(result, sort_keys=True))
        return result
    if len(boxes) != 7682 or counts != Counter(OVERLAP_MESSAGES):
        raise SystemExit("B08_ERROR=unexpected_magic_overlap_signature:" + json.dumps(result, sort_keys=True))
    if core_hits != 0:
        raise SystemExit("B08_ERROR=magic_overlap_intersects_core")
    return result

def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("kind", choices=["drc", "overlap"])
    parser.add_argument("input")
    parser.add_argument("output")
    parser.add_argument("--expect-zero", action="store_true")
    args = parser.parse_args()
    if args.expect_zero and args.kind != "overlap":
        raise SystemExit("B08_ERROR=expect_zero_only_valid_for_overlap")
    result = classify_drc(args.input) if args.kind == "drc" else classify_overlap(args.input, args.expect_zero)
    Path(args.output).write_text(json.dumps(result, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(json.dumps(result, indent=2, sort_keys=True))

if __name__ == "__main__":
    main()
