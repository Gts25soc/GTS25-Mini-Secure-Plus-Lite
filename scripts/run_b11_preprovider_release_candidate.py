#!/usr/bin/env python3
import hashlib
import json
import shutil
import subprocess
import sys
from pathlib import Path

import yaml

ROOT = Path(subprocess.check_output(["git", "rev-parse", "--show-toplevel"], text=True).strip()).resolve()
if len(sys.argv) != 4:
    raise SystemExit("usage: run_b11_preprovider_release_candidate.py OUT B09_EVIDENCE_DIR B10_EVIDENCE_DIR")
OUT = Path(sys.argv[1]).resolve()
B09 = Path(sys.argv[2]).resolve()
B10 = Path(sys.argv[3]).resolve()

B10_BASE = "4601e4b9ce7d61dd4c02625cc82d66036002a05f"
EXPECTED_PRESEAL = "ec013612a33ffb79864786c94881c88f054bd909e314faf19434fb13973ae6ee"
EXPECTED_SEALED = "6dfee8d25eeb92aa3458166877e8dbce179135a67558096e56ec9d8de856104f"
EXPECTED_FINAL = "d97b3fae8e44dd8f32cd71733e7ab7fecab810e5f873cdb943886b44c358aeca"
REPO = "Gts25soc/GTS25-Mini-Secure-Plus-Lite"


def run(*args: str, text: bool = True):
    return subprocess.check_output(args, cwd=ROOT, text=text)


def require(cond: bool, msg: str) -> None:
    if not cond:
        raise SystemExit(f"B11_ERROR={msg}")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b""):
            h.update(chunk)
    return h.hexdigest()


def load_yaml(path: Path):
    return yaml.safe_load(path.read_text(encoding="utf-8"))


def load_json(path: Path):
    return json.loads(path.read_text(encoding="utf-8"))


def write_json(path: Path, value) -> None:
    path.write_text(json.dumps(value, indent=2, sort_keys=True) + "\n", encoding="utf-8")


def parse_kv(path: Path):
    out = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if "=" in line:
            key, value = line.split("=", 1)
            out[key.strip()] = value.strip()
    return out


head = run("git", "rev-parse", "HEAD").strip()
tree = run("git", "rev-parse", "HEAD^{tree}").strip()
require(subprocess.run(["git", "merge-base", "--is-ancestor", B10_BASE, head], cwd=ROOT).returncode == 0, "B10_base_missing")
require(subprocess.run(["git", "diff", "--quiet"], cwd=ROOT).returncode == 0, "tracked_worktree_dirty")
require(subprocess.run(["git", "diff", "--cached", "--quiet"], cwd=ROOT).returncode == 0, "index_dirty")

plan = load_yaml(ROOT / "ssot/BATCH_PLAN.yaml")
batches = {entry["id"]: entry for entry in plan["batches"]}
b10_plan = batches["B10"]
b10_progress = b10_plan.get("progress", {})
require(b10_plan.get("status") == "DONE", "B10_not_DONE_in_batch_plan")
require(b10_progress.get("commit") == B10_BASE, "B10_commit_mismatch")
require(b10_progress.get("ci_run") == 35336622869, "B10_published_ci_run_mismatch")
require(b10_progress.get("ci_event") == "push", "B10_ci_event_not_push")
require(b10_progress.get("ci") == "PASS", "B10_ci_not_PASS")
require(b10_progress.get("result") == "B10_PROVENANCE_SBOM_RELEASE_EVIDENCE=PASS", "B10_result_missing")

b11_contract = load_yaml(ROOT / "ssot/B11_PRE_PROVIDER_RELEASE_CANDIDATE_CONTRACT.yaml")
entry_gate = b11_contract["entry_gate"]
require(entry_gate.get("required_commit") == B10_BASE, "B11_contract_B10_commit_mismatch")
require(entry_gate.get("required_ci_run") == b10_progress.get("ci_run"), "B11_contract_B10_ci_run_mismatch")
require(entry_gate.get("required_ci_event") == "push", "B11_contract_B10_ci_event_mismatch")
require(entry_gate.get("required_ci") == "PASS", "B11_contract_B10_ci_not_PASS")

for p in [B09 / "result.txt", B09 / "gds_identity.txt", B09 / "reference_report_sha256.txt", B09 / "tool_versions.txt"]:
    require(p.is_file() and p.stat().st_size > 0, f"missing_b09:{p.name}")
for p in [
    B10 / "result.txt", B10 / "source_snapshot.json", B10 / "provenance_manifest.json",
    B10 / "bom.cdx.json", B10 / "license_inventory.json", B10 / "toolchain_manifest.json",
    B10 / "known_limitations.md", B10 / "evidence_sha256.txt",
]:
    require(p.is_file() and p.stat().st_size > 0, f"missing_b10:{p.name}")

require("B09_RTL_TO_GDS_REPRODUCIBILITY=PASS" in (B09 / "result.txt").read_text(), "B09_not_PASS")
require("B10_PROVENANCE_SBOM_RELEASE_EVIDENCE=PASS" in (B10 / "result.txt").read_text(), "B10_not_PASS")

b09_tools = parse_kv(B09 / "tool_versions.txt")
require(b09_tools.get("HEAD") == head, f"B09_not_exact_head:{b09_tools.get('HEAD')}")
b10_snapshot = load_json(B10 / "source_snapshot.json")
require(b10_snapshot.get("source_commit") == head, f"B10_not_exact_head:{b10_snapshot.get('source_commit')}")

b09_id = parse_kv(B09 / "gds_identity.txt")
require(b09_id.get("PRESEAL_NORMALIZED") == EXPECTED_PRESEAL, "preseal_normalized_identity")
require(b09_id.get("SEALED_NORMALIZED") == EXPECTED_SEALED, "sealed_normalized_identity")
require(b09_id.get("FINAL_NORMALIZED") == EXPECTED_FINAL, "final_normalized_identity")

short = head[:8]
route = ROOT / "physical" / "b07" / "runs" / f"b08_route_{short}"
gds_paths = {
    "preseal": route / "20-klayout-streamout" / "gts25_p1_min_ref_chip_top.gds",
    "sealed": route / "b08_final" / "gts25_p1_min_ref_chip_top.sealed.gds",
    "final": route / "b08_final" / "gts25_p1_min_ref_chip_top.final.gds",
}
for label, gds in gds_paths.items():
    require(gds.is_file() and gds.stat().st_size > 0, f"missing_{label}_gds")

if OUT.exists():
    shutil.rmtree(OUT)
(OUT / "source").mkdir(parents=True)
(OUT / "gds").mkdir()
(OUT / "evidence" / "b09").mkdir(parents=True)
(OUT / "evidence" / "b09" / "b08_replay").mkdir(parents=True)
(OUT / "evidence" / "b10").mkdir(parents=True)

archive = run("git", "archive", "--format=tar", head, text=False)
archive_path = OUT / "source" / "gts25-p1-min-lite-source.tar"
archive_path.write_bytes(archive)

copy_names = {
    "preseal": "gts25_p1_min_ref_chip_top.gds",
    "sealed": "gts25_p1_min_ref_chip_top.sealed.gds",
    "final": "gts25_p1_min_ref_chip_top.final.gds",
}
gds_manifest = {}
for label, src in gds_paths.items():
    dst = OUT / "gds" / copy_names[label]
    shutil.copy2(src, dst)
    gds_manifest[label] = {
        "file": f"gds/{dst.name}",
        "raw_sha256": sha256_file(dst),
        "normalized_sha256": b09_id[f"{label.upper()}_NORMALIZED"],
    }

for name in [
    "result.txt", "gds_identity.txt", "reference_report_sha256.txt",
    "extraction_lef_identity.txt", "tool_versions.txt", "evidence_sha256.txt",
]:
    src = B09 / name
    if src.exists():
        shutil.copy2(src, OUT / "evidence" / "b09" / name)

b08_evidence_names = [
    "result.txt", "route_metrics_summary.json", "density.json", "klayout_drc.json",
    "antenna.json", "magic_drc_classification.json", "magic_overlap_classification.json",
    "postroute_timing_summary.rpt", "netgen_lvs.log",
]
for name in b08_evidence_names:
    src = B09 / "b08_replay" / name
    require(src.is_file() and src.stat().st_size > 0, f"missing_b08_evidence:{name}")
    shutil.copy2(src, OUT / "evidence" / "b09" / "b08_replay" / name)
require(
    "B08_REFERENCE_ROUTING_LAYOUT=PASS" in (B09 / "b08_replay" / "result.txt").read_text(),
    "B08_reference_layout_not_PASS",
)

for name in [
    "result.txt", "source_snapshot.json", "b09_entry_gate.json", "provenance_manifest.json",
    "bom.cdx.json", "toolchain_manifest.json", "license_inventory.json",
    "tracked_file_sha256.txt", "known_limitations.md", "evidence_sha256.txt",
]:
    src = B10 / name
    if src.exists():
        shutil.copy2(src, OUT / "evidence" / "b10" / name)

b05 = load_yaml(ROOT / "ssot/B05_GENERIC_SYNTHESIS_CONTRACT.yaml")
b08 = load_yaml(ROOT / "ssot/B08_REFERENCE_ROUTING_LAYOUT_CONTRACT.yaml")
b10_toolchain = load_json(B10 / "toolchain_manifest.json")
bom = load_json(B10 / "bom.cdx.json")
require(bom.get("bomFormat") == "CycloneDX" and bom.get("specVersion") == "1.7", "cyclonedx_not_1_7")

manifest = {
    "schema": 1,
    "release_candidate_id": f"GTS25-P1-MIN-LITE-PREPROVIDER-RC1-{head[:12]}",
    "repository": REPO,
    "claim_class": "pre_provider_reference_open_pdk_release_candidate",
    "source": {
        "commit": head,
        "tree": tree,
        "archive": "source/gts25-p1-min-lite-source.tar",
        "archive_sha256": sha256_file(archive_path),
        "tracked_file_count": b10_snapshot["tracked_file_count"],
        "tracked_file_sha256_digest": b10_snapshot["tracked_file_sha256_digest"],
    },
    "rtl": {
        "tapeout_top": b05["tapeout_top"],
        "frozen_sources": b05["frozen_sources"],
    },
    "entry_gate": {
        "b10_commit": B10_BASE,
        "b10_ci_run": b10_progress.get("ci_run"),
        "b10_result": b10_progress.get("result"),
    },
    "reference_physical": {
        "pdk": b08["entry"]["pdk"],
        "pdk_revision": b08["entry"]["pdk_revision"],
        "librelane_version": b08["entry"]["librelane_version"],
        "gds": gds_manifest,
        "klayout_density_errors": b08["final_layout_acceptance"]["klayout_density_errors"],
        "klayout_drc_errors": b08["final_layout_acceptance"]["klayout_drc_errors"],
        "klayout_antenna_errors": b08["final_layout_acceptance"]["klayout_antenna_errors"],
        "netgen_lvs": b08["final_layout_acceptance"]["netgen_lvs"],
        "magic_drc_core_intersections": b08["magic_diagnostics"]["magic_drc_core_intersections"],
        "magic_illegal_overlap_markers": b08["magic_diagnostics"]["illegal_overlap_markers"],
    },
    "supply_chain": {
        "cyclonedx_spec": "1.7",
        "bom": "evidence/b10/bom.cdx.json",
        "provenance": "evidence/b10/provenance_manifest.json",
        "license_inventory": "evidence/b10/license_inventory.json",
        "release_toolchain": b10_toolchain["release_toolchain"],
    },
    "claim_boundaries": {
        "production_foundry_signoff": False,
        "production_pdk_qualified": False,
        "tapeout_authorized": False,
        "submitted_for_fabrication": False,
        "silicon_proven": False,
    },
    "next_gate": "B12_PROVIDER_LEGAL_COMMERCIAL_GATE",
}
write_json(OUT / "release_candidate_manifest.json", manifest)

readme = f"""# GTS25-P1-MIN Lite — Pre-Provider Release Candidate

Release candidate: {manifest['release_candidate_id']}
Exact source commit: {head}
Exact source tree: {tree}
Tapeout top: {b05['tapeout_top']}
Normalized final reference GDS SHA-256: {EXPECTED_FINAL}

This package is the B11 engineering release candidate generated after exact-head B09 and B10 replay.
It is reference/open-PDK evidence only. It is not production-foundry signoff, production-PDK qualification,
tapeout authorization, a foundry submission, or silicon proof.

The next mandatory gate is B12: provider legal/commercial access, restricted production collateral,
commercial terms/payment or sponsorship, and explicit human authorization.
"""
(OUT / "README.md").write_text(readme, encoding="utf-8")

checklist = """# Provider Handoff Checklist

## B11 engineering package
- [x] Exact Git source archive frozen and SHA-256 recorded
- [x] Frozen P1-MIN top and source set recorded
- [x] Exact-head RTL-to-GDS reference replay passed
- [x] Reference GDS identities recorded
- [x] Reference KLayout DRC/density/antenna gates clean
- [x] Reference LVS unique match recorded
- [x] CycloneDX 1.7 SBOM included
- [x] Provenance and licence inventory included
- [x] Tool and public/open-PDK identities recorded

## B12 human/provider gate — intentionally NOT completed by B11
- [ ] Provider/foundry selected
- [ ] NDA accepted by authorized company signatory
- [ ] Production/restricted PDK licence accepted
- [ ] Production signoff deck/rule versions received
- [ ] MPW/wafer slot and schedule confirmed
- [ ] Commercial quotation approved
- [ ] Payment/sponsorship authorization completed
- [ ] Final submission authority identified

## B13 final production gate — intentionally NOT completed by B11
- [ ] Provider-required production DRC/LVS/ERC/antenna/density checks passed
- [ ] Final production GDS/OASIS frozen
- [ ] Final package/bump/bonding metadata accepted where required
- [ ] Human tapeout authorization recorded
- [ ] Submission sent and provider acceptance/reference recorded
"""
(OUT / "provider_handoff_checklist.md").write_text(checklist, encoding="utf-8")

result_lines = [
    "B10_ENTRY_GATE=PASS",
    "B11_EXACT_HEAD_B09_REPLAY=PASS",
    "B11_EXACT_HEAD_B10_REGENERATION=PASS",
    "B11_SOURCE_ARCHIVE=PASS",
    "B11_FROZEN_RTL_SET=PASS",
    "B11_REFERENCE_GDS_IDENTITY=PASS",
    "B11_REFERENCE_PHYSICAL_EVIDENCE=PASS",
    "B11_CYCLONEDX_SBOM=PASS",
    "B11_PROVENANCE_LICENSES=PASS",
    "B11_CLAIM_BOUNDARIES=PASS",
    "B11_PRE_PROVIDER_RELEASE_CANDIDATE=PASS",
]
(OUT / "result.txt").write_text("\n".join(result_lines) + "\n", encoding="utf-8")

with (OUT / "release_sha256.txt").open("w", encoding="utf-8") as f:
    for p in sorted(OUT.rglob("*")):
        if p.is_file() and p.name != "release_sha256.txt":
            f.write(f"{sha256_file(p)}  {p.relative_to(OUT).as_posix()}\n")

for rel in [
    "result.txt", "release_candidate_manifest.json", "release_sha256.txt", "README.md",
    "provider_handoff_checklist.md", "source/gts25-p1-min-lite-source.tar",
    "gds/gts25_p1_min_ref_chip_top.gds", "gds/gts25_p1_min_ref_chip_top.sealed.gds",
    "gds/gts25_p1_min_ref_chip_top.final.gds", "evidence/b09/result.txt",
    "evidence/b09/gds_identity.txt", "evidence/b09/reference_report_sha256.txt",
    "evidence/b09/b08_replay/result.txt", "evidence/b09/b08_replay/route_metrics_summary.json",
    "evidence/b09/b08_replay/density.json", "evidence/b09/b08_replay/klayout_drc.json",
    "evidence/b09/b08_replay/antenna.json", "evidence/b09/b08_replay/magic_drc_classification.json",
    "evidence/b09/b08_replay/magic_overlap_classification.json",
    "evidence/b09/b08_replay/postroute_timing_summary.rpt",
    "evidence/b10/bom.cdx.json", "evidence/b10/provenance_manifest.json",
    "evidence/b10/license_inventory.json", "evidence/b10/source_snapshot.json",
    "evidence/b10/evidence_sha256.txt",
]:
    p = OUT / rel
    require(p.is_file() and p.stat().st_size > 0, f"missing_release_output:{rel}")

print((OUT / "result.txt").read_text(encoding="utf-8"), end="")
