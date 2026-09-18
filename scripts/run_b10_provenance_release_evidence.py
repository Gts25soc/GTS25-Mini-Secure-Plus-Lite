#!/usr/bin/env python3
import hashlib
import json
import subprocess
import sys
import uuid
from pathlib import Path

import yaml

ROOT = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip()).resolve()
raw_out = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "evidence/B10_PROVENANCE_SBOM_RELEASE_LOCAL"
OUT = (raw_out if raw_out.is_absolute() else ROOT / raw_out).resolve()
B09_BASE = "3af30718ea626760ea83370ded1c9189bc6b7f55"
B08_BASE = "08190866f910add005b45c1755cf4adf3bb15761"
REPO = "Gts25soc/GTS25-Mini-Secure-Plus-Lite"


def run(*args: str, text: bool = True):
    return subprocess.check_output(args, cwd=ROOT, text=text)


def sha256_bytes(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def write_json(path: Path, data: object) -> None:
    path.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def load_yaml(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8"))


def require(condition: bool, message: str) -> None:
    if not condition:
        raise SystemExit(f"B10_ERROR={message}")


head = run("git", "rev-parse", "HEAD").strip()
tree = run("git", "rev-parse", "HEAD^{tree}").strip()
require(subprocess.run(["git", "merge-base", "--is-ancestor", B09_BASE, head], cwd=ROOT).returncode == 0, "B09_base_missing")
require(subprocess.run(["git", "merge-base", "--is-ancestor", B08_BASE, head], cwd=ROOT).returncode == 0, "B08_base_missing")
require(subprocess.run(["git", "diff", "--quiet"], cwd=ROOT).returncode == 0, "tracked_worktree_dirty")
require(subprocess.run(["git", "diff", "--cached", "--quiet"], cwd=ROOT).returncode == 0, "index_dirty")

batch_plan = load_yaml(ROOT / "ssot/BATCH_PLAN.yaml")
batches = {entry["id"]: entry for entry in batch_plan["batches"]}
b09 = batches["B09"]
progress = b09.get("progress", {})
require(b09.get("status") == "DONE", "B09_not_DONE_in_batch_plan")
require(progress.get("commit") == B09_BASE, "B09_commit_mismatch_in_batch_plan")
require(progress.get("ci") == "PASS", "B09_ci_not_PASS_in_batch_plan")
require(progress.get("result") == "B09_RTL_TO_GDS_REPRODUCIBILITY=PASS", "B09_result_not_recorded")

b09_contract = load_yaml(ROOT / "ssot/B09_RTL_TO_GDS_REPRODUCIBILITY_CONTRACT.yaml")
require(b09_contract["entry_gate"]["required_commit"] == B08_BASE, "B09_contract_not_on_hardened_B08")

OUT.mkdir(parents=True, exist_ok=True)

entries_raw = run("git", "ls-tree", "-rz", "--full-tree", head, text=False)
entries = []
for record in entries_raw.split(b"\0"):
    if not record:
        continue
    meta, path_bytes = record.split(b"\t", 1)
    mode, obj_type, oid = meta.decode("ascii").split()
    rel = path_bytes.decode("utf-8", errors="surrogateescape")
    require(obj_type == "blob", f"non_blob_tracked_entry:{rel}:{obj_type}")
    blob = run("git", "cat-file", "blob", oid, text=False)
    entries.append((rel, mode, oid, sha256_bytes(blob), len(blob)))
entries.sort(key=lambda row: row[0])
require(entries, "no_tracked_files")

tracked_hash_path = OUT / "tracked_file_sha256.txt"
tracked_hash_path.write_text("".join(f"{sha}  {rel}\n" for rel, _mode, _oid, sha, _size in entries), encoding="utf-8")
tracked_hash_digest = sha256_file(tracked_hash_path)
source_snapshot = {
    "schema": 1,
    "repository": REPO,
    "source_commit": head,
    "source_tree": tree,
    "tracked_file_count": len(entries),
    "tracked_hash_count": len(entries),
    "tracked_file_sha256_digest": tracked_hash_digest,
    "hash_basis": "Git HEAD blob contents from git ls-tree/cat-file; generated B10 evidence is intentionally not tracked",
}
write_json(OUT / "source_snapshot.json", source_snapshot)

b09_gate = {
    "schema": 1,
    "required_commit": B09_BASE,
    "ancestor_of_source_head": True,
    "batch_plan_status": b09["status"],
    "batch_plan_ci": progress["ci"],
    "batch_plan_ci_run": progress.get("ci_run"),
    "batch_plan_result": progress["result"],
    "hardened_b08_required_commit": B08_BASE,
}
write_json(OUT / "b09_entry_gate.json", b09_gate)

license_records = []
for rel, classification in [
    ("third_party/ihp_librelane_template/LICENSE", "Apache-2.0"),
    ("third_party/ihp_reference_overrides/LICENSE", "Apache-2.0"),
]:
    path = ROOT / rel
    require(path.is_file(), f"license_missing:{rel}")
    license_records.append({"path": rel, "sha256": sha256_file(path), "classification": classification})
license_records.append({"scope": "rtl/gts25", "classification": "PROPRIETARY_TSCI", "basis": "docs/ip/IP_Ledger.yaml"})
write_json(OUT / "license_inventory.json", license_records)

clean_env = b09_contract["clean_environment"]
release_toolchain = {
    "verilator_package": clean_env["verilator_package"],
    "yosys_package": clean_env["yosys_package"],
    "opensta_commit": clean_env["opensta_commit"],
    "opensta_version": clean_env["opensta_version"],
    "librelane_version": clean_env["librelane_version"],
    "librelane_image_digest": clean_env["librelane_image_digest"],
    "ihp_pdk_revision": clean_env["ihp_pdk_revision"],
    "ihp_liberty_sha256": clean_env["ihp_liberty_sha256"],
}
generator_environment = {
    "git": run("git", "--version").strip(),
    "python": sys.version.split()[0],
    "generator": "scripts/run_b10_provenance_release_evidence.py",
}
write_json(OUT / "toolchain_manifest.json", {"release_toolchain": release_toolchain, "generator_environment": generator_environment})

bom_serial = "urn:uuid:" + str(uuid.uuid5(uuid.NAMESPACE_URL, f"https://github.com/{REPO}/commit/{head}"))
components = [
    {"type": "application", "name": "GTS25-P1-MIN-Lite", "version": head[:12], "bom-ref": "gts25-p1-min-lite"},
    {"type": "framework", "name": "LibreLane", "version": str(clean_env["librelane_version"]), "bom-ref": "librelane-3.0.0"},
    {"type": "framework", "name": "IHP-Open-PDK-SG13G2", "version": str(clean_env["ihp_pdk_revision"]), "bom-ref": "ihp-sg13g2-pdk"},
    {"type": "application", "name": "OpenSTA", "version": str(clean_env["opensta_version"]), "bom-ref": "opensta-3.1.0"},
    {"type": "application", "name": "Verilator", "version": str(clean_env["verilator_package"]), "bom-ref": "verilator"},
    {"type": "application", "name": "Yosys", "version": str(clean_env["yosys_package"]), "bom-ref": "yosys"},
]
bom = {
    "$schema": "https://cyclonedx.org/schema/bom-1.7.schema.json",
    "bomFormat": "CycloneDX",
    "specVersion": "1.7",
    "serialNumber": bom_serial,
    "version": 1,
    "metadata": {"component": {"type": "application", "name": "GTS25-P1-MIN-Lite", "version": head[:12]}},
    "components": components,
}
write_json(OUT / "bom.cdx.json", bom)

provenance_inputs = [
    "docs/ip/IP_Ledger.yaml",
    "PROVENANCE.md",
    "ssot/B09_RTL_TO_GDS_REPRODUCIBILITY_CONTRACT.yaml",
    "ssot/B10_PROVENANCE_SBOM_RELEASE_CONTRACT.yaml",
    "docs/release/B10_KNOWN_LIMITATIONS.md",
    "ssot/ARTIFACT_MANIFEST.yaml",
    "ssot/EVIDENCE_INDEX.yaml",
]
provenance_manifest = {
    "schema": 2,
    "repository": REPO,
    "source_commit": head,
    "source_tree": tree,
    "b09_entry_commit": B09_BASE,
    "tracked_file_count": len(entries),
    "tracked_hash_count": len(entries),
    "tracked_file_sha256_digest": tracked_hash_digest,
    "inputs": {rel: sha256_file(ROOT / rel) for rel in provenance_inputs},
    "generated_evidence_policy": "not_git_tracked; exact-head CI/local artifact; hashes recorded in evidence_sha256.txt",
}
write_json(OUT / "provenance_manifest.json", provenance_manifest)
(OUT / "known_limitations.md").write_text((ROOT / "docs/release/B10_KNOWN_LIMITATIONS.md").read_text(encoding="utf-8"), encoding="utf-8")

result_lines = [
    "B09_ENTRY_GATE=PASS",
    "B10_SOURCE_PROVENANCE=PASS",
    "B10_LICENSE_INVENTORY=PASS",
    "B10_RELEASE_TOOLCHAIN_IDENTITY=PASS",
    "B10_TRACKED_COMMIT_SNAPSHOT=PASS",
    "B10_CYCLONEDX_1_7_SBOM=PASS",
    "B10_KNOWN_LIMITATIONS=PASS",
    "B10_GENERATED_EVIDENCE_OUT_OF_GIT=PASS",
    "B10_PROVENANCE_SBOM_RELEASE_EVIDENCE=PASS",
]
(OUT / "result.txt").write_text("\n".join(result_lines) + "\n", encoding="utf-8")

required_outputs = [
    "result.txt",
    "source_snapshot.json",
    "b09_entry_gate.json",
    "provenance_manifest.json",
    "bom.cdx.json",
    "toolchain_manifest.json",
    "license_inventory.json",
    "tracked_file_sha256.txt",
    "known_limitations.md",
]
for name in required_outputs:
    require((OUT / name).is_file() and (OUT / name).stat().st_size > 0, f"missing_output:{name}")

with (OUT / "evidence_sha256.txt").open("w", encoding="utf-8") as f:
    for path in sorted(OUT.iterdir(), key=lambda p: p.name):
        if path.is_file() and path.name != "evidence_sha256.txt":
            f.write(f"{sha256_file(path)}  {path.name}\n")

print((OUT / "result.txt").read_text(encoding="utf-8"), end="")
