#!/usr/bin/env python3
import argparse
import hashlib
import json
from pathlib import Path


def sha256(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def lef_counts(lines: list[str]) -> dict[str, int]:
    return {
        "macros": sum(1 for line in lines if line.strip().startswith("MACRO ")),
        "pins": sum(1 for line in lines if line.strip().startswith("PIN ")),
        "obs": sum(1 for line in lines if line.strip() == "OBS"),
    }


def strip_obs(src: Path, dst: Path) -> dict[str, object]:
    lines = src.read_text(encoding="utf-8").splitlines()
    before = lef_counts(lines)
    out: list[str] = []
    in_obs = False
    removed = 0
    for line in lines:
        text = line.strip()
        if not in_obs and text == "OBS":
            in_obs = True
            removed += 1
            continue
        if in_obs:
            if text == "END":
                in_obs = False
            continue
        out.append(line)
    if in_obs:
        raise ValueError(f"unterminated OBS block in {src}")
    after = lef_counts(out)
    if removed == 0 or before["obs"] != removed:
        raise ValueError(f"expected OBS blocks in {src}")
    if before["macros"] != after["macros"] or before["pins"] != after["pins"]:
        raise ValueError(f"macro/PIN counts changed while stripping OBS from {src}")
    if after["obs"] != 0:
        raise ValueError(f"OBS block remains in generated extraction LEF {dst}")
    dst.parent.mkdir(parents=True, exist_ok=True)
    dst.write_text("\n".join(out) + "\n", encoding="utf-8")
    return {
        "source": str(src.resolve()),
        "source_sha256": sha256(src),
        "output": str(dst.resolve()),
        "output_sha256": sha256(dst),
        "before": before,
        "after": after,
        "obs_blocks_removed": removed,
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--io-src", required=True)
    parser.add_argument("--bondpad-src", required=True)
    parser.add_argument("--out-dir", required=True)
    parser.add_argument("--manifest", required=True)
    args = parser.parse_args()

    io_src = Path(args.io_src).resolve()
    bond_src = Path(args.bondpad_src).resolve()
    out_dir = Path(args.out_dir).resolve()
    manifest = Path(args.manifest).resolve()
    if not io_src.is_file() or not bond_src.is_file():
        raise SystemExit("B08_ERROR=extraction_lef_source_missing")

    records = [
        strip_obs(io_src, out_dir / "sg13g2_io.extraction_no_obs.lef"),
        strip_obs(bond_src, out_dir / "bondpad_70x70_novias.extraction_no_obs.lef"),
    ]
    data = {
        "schema": 1,
        "purpose": "Magic DEF/LEF extraction-only views; routing/foundry LEFs remain unchanged",
        "records": records,
    }
    manifest.parent.mkdir(parents=True, exist_ok=True)
    manifest.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8")
    print(json.dumps(data, indent=2, sort_keys=True))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
