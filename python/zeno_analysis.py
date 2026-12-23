#!/usr/bin/env python3
"""Summarize Zeno telemetry or compare checkpoints from two recorded runs."""

import argparse
from pathlib import Path
import re
import sys


CHECKPOINT = re.compile(
    r"\s*Tick\s+(\d+)\s*\|\s*Entities:\s*(\d+)\s*\|"
    r"\s*Rollbacks:\s*(\d+)\s*\|\s*State Hash:\s*([0-9a-fA-F]{8})\s*"
)
DEMO = """  Tick    0 | Entities: 51 | Rollbacks: 0 | State Hash: 57CF3364
  Tick   60 | Entities: 51 | Rollbacks: 1 | State Hash: A231FE99
  Tick  120 | Entities: 51 | Rollbacks: 1 | State Hash: C1284B77
"""


def parse_checkpoints(content, source):
    frames = {}
    previous_tick = previous_rollbacks = None
    for number, line in enumerate(content.splitlines(), 1):
        match = CHECKPOINT.fullmatch(line)
        if not match:
            if re.match(r"\s*Tick\b", line) and (
                re.match(r"\s*Tick\s+[+\-]?\d", line)
                or any(label in line for label in ("Entities:", "Rollbacks:", "State Hash:"))
            ):
                raise ValueError(f"{source}:{number}: malformed checkpoint")
            continue
        tick, entities, rollbacks = map(int, match.groups()[:3])
        if tick in frames:
            raise ValueError(f"{source}:{number}: duplicate checkpoint tick {tick}")
        if previous_tick is not None and tick < previous_tick:
            raise ValueError(f"{source}:{number}: checkpoint tick {tick} follows {previous_tick}")
        if previous_rollbacks is not None and rollbacks < previous_rollbacks:
            raise ValueError(
                f"{source}:{number}: rollback count decreased from {previous_rollbacks} "
                f"to {rollbacks} at tick {tick}"
            )
        frames[tick] = (entities, rollbacks, match[4].upper())
        previous_tick, previous_rollbacks = tick, rollbacks
    if not frames:
        raise ValueError(f"{source}: no checkpoints found")
    return frames


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("trace", nargs="?", type=Path, help="stdout from the simulation command")
    parser.add_argument("reference", nargs="?", type=Path, help="optional second simulation log")
    args = parser.parse_args()
    try:
        content = args.trace.read_text(encoding="utf-8") if args.trace else DEMO
        frames = parse_checkpoints(content, args.trace or "demo")
        print(f"Sampled checkpoints: {len(frames)}")
        print(f"Unique state hashes: {len({record[2] for record in frames.values()})}")
        print(f"Max cumulative rollbacks: {max(record[1] for record in frames.values())}")
        if args.reference is None:
            label = "Synthetic demo" if args.trace is None else "Single trace"
            print(f"{label}: determinism not verified without a second trace.")
            return 0

        reference = parse_checkpoints(args.reference.read_text(encoding="utf-8"), args.reference)
        missing = frames.keys() - reference.keys()
        extra = reference.keys() - frames.keys()
        if missing or extra:
            raise ValueError(
                f"checkpoint coverage differs (missing in reference: {len(missing)}; "
                f"extra in reference: {len(extra)})"
            )
        for tick in sorted(frames):
            if frames[tick] != reference[tick]:
                raise ValueError(f"checkpoint mismatch at tick {tick}: {frames[tick]} != {reference[tick]}")
        print(f"Matched all {len(frames)} recorded checkpoints.")
        return 0
    except (OSError, ValueError) as exc:
        print(f"Zeno analysis: {exc}", file=sys.stderr)
        return 1


if __name__ == "__main__":
    raise SystemExit(main())
