#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
ENTRY_HEAD="$(git rev-parse HEAD)"
ENTRY_TREE="$(git rev-parse "$ENTRY_HEAD^{tree}")"
ENTRY_SHORT="$(git rev-parse --short=8 "$ENTRY_HEAD")"
OUT="${1:-$ROOT/evidence/B09_RTL_TO_GDS_REPRO_LOCAL}"
OUT="$(realpath -m "$OUT")"
B08_BASE="08190866f910add005b45c1755cf4adf3bb15761"
LIBRELANE_BIN="${B09_LIBRELANE_BIN:-librelane}"
PDK_ROOT="${B09_PDK_ROOT:-}"
JOBS="${B09_JOBS:-8}"
OPENSTA_IMAGE="${B09_OPENSTA_IMAGE:-gts25/opensta:3c32e3a2}"

EXPECTED_VERILATOR_PKG="5.020-1"
EXPECTED_YOSYS_PKG="0.33-5build2"
EXPECTED_OPENSTA_VERSION="3.1.0"
EXPECTED_PDK_REV="5e6d592e4002946a4616f798c357f0f3c06cf3b6"
EXPECTED_PRESEAL="ec013612a33ffb79864786c94881c88f054bd909e314faf19434fb13973ae6ee"
EXPECTED_SEALED="6dfee8d25eeb92aa3458166877e8dbce179135a67558096e56ec9d8de856104f"
EXPECTED_FINAL="d97b3fae8e44dd8f32cd71733e7ab7fecab810e5f873cdb943886b44c358aeca"

mkdir -p "$OUT"
test -n "$PDK_ROOT" || { echo "B09_ERROR=B09_PDK_ROOT_required"; exit 2; }
git merge-base --is-ancestor "$B08_BASE" "$ENTRY_HEAD" || { echo "B09_ERROR=B08_base_missing"; exit 3; }
test -z "$(git status --porcelain --untracked-files=normal | grep -v '^?? evidence/' || true)" || {
  echo "B09_ERROR=dirty_checkout_at_entry"; git status --short; exit 4;
}
VERILATOR_PKG="$(dpkg-query -W -f='${Version}' verilator 2>/dev/null || true)"
YOSYS_PKG="$(dpkg-query -W -f='${Version}' yosys 2>/dev/null || true)"
OPENSTA_VERSION="$(docker run --rm "$OPENSTA_IMAGE" -version 2>&1 | head -1)"
PDK_LINK="$(readlink "$PDK_ROOT/ihp-sg13g2" 2>/dev/null || true)"

[ "$VERILATOR_PKG" = "$EXPECTED_VERILATOR_PKG" ] || { echo "B09_ERROR=verilator_pkg:$VERILATOR_PKG"; exit 5; }
[ "$YOSYS_PKG" = "$EXPECTED_YOSYS_PKG" ] || { echo "B09_ERROR=yosys_pkg:$YOSYS_PKG"; exit 5; }
[ "$OPENSTA_VERSION" = "$EXPECTED_OPENSTA_VERSION" ] || { echo "B09_ERROR=opensta_version:$OPENSTA_VERSION"; exit 5; }
case "$PDK_LINK" in *"$EXPECTED_PDK_REV"*) ;; *) echo "B09_ERROR=pdk_revision:$PDK_LINK"; exit 5;; esac

{
  echo "UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "HEAD=$ENTRY_HEAD"
  echo "TREE=$ENTRY_TREE"
  echo "BRANCH=$(git branch --show-current)"
  echo "OS=$(. /etc/os-release; echo "$PRETTY_NAME")"
  echo "VERILATOR=$(verilator --version)"
  echo "VERILATOR_PKG=$VERILATOR_PKG"
  echo "YOSYS=$(yosys -V)"
  echo "YOSYS_PKG=$YOSYS_PKG"
  echo "OPENSTA_IMAGE=$OPENSTA_IMAGE"
  echo "OPENSTA_VERSION=$OPENSTA_VERSION"
  echo "LIBRELANE=$($LIBRELANE_BIN --version 2>&1 | head -1)"
  echo "PDK_REV=$EXPECTED_PDK_REV"
} | tee "$OUT/tool_versions.txt"
echo "B09_STAGE=B01_BASELINE"
bash "$ROOT/scripts/run_b01_baseline.sh" "$OUT/b01_replay" > "$OUT/b01_replay.log" 2>&1
grep -q 'B01_BASELINE=PASS' "$OUT/b01_replay/result.txt"

echo "B09_STAGE=B06_REFERENCE_STA_CHAIN"
export OPENSTA_IMAGE
bash "$ROOT/scripts/run_b06_reference_sta.sh" "$OUT/b06_replay" > "$OUT/b06_replay.log" 2>&1
grep -q 'B06_REFERENCE_STA=PASS' "$OUT/b06_replay/result.txt"
grep -q 'B05_ENTRY_GATE=PASS' "$OUT/b06_replay/result.txt"

echo "B09_STAGE=B08_REFERENCE_ROUTING_LAYOUT_CHAIN"
B08_LIBRELANE_BIN="$LIBRELANE_BIN" \
B08_PDK_ROOT="$PDK_ROOT" \
B08_JOBS="$JOBS" \
bash "$ROOT/scripts/run_b08_reference_routing_layout.sh" "$OUT/b08_replay" > "$OUT/b08_replay.log" 2>&1
grep -q 'B08_REFERENCE_ROUTING_LAYOUT=PASS' "$OUT/b08_replay/result.txt"

CURRENT_HEAD="$(git rev-parse HEAD)"
[ "$CURRENT_HEAD" = "$ENTRY_HEAD" ] || {
  echo "B09_ERROR=head_moved_during_replay:entry=$ENTRY_HEAD:current=$CURRENT_HEAD"
  exit 9
}
RUN="$ROOT/physical/b07/runs/b08_route_$ENTRY_SHORT"
PRESEAL="$RUN/20-klayout-streamout/gts25_p1_min_ref_chip_top.gds"
SEALED="$RUN/b08_final/gts25_p1_min_ref_chip_top.sealed.gds"
FINAL="$RUN/b08_final/gts25_p1_min_ref_chip_top.final.gds"
for f in "$PRESEAL" "$SEALED" "$FINAL"; do test -s "$f" || { echo "B09_ERROR=missing_gds:$f"; exit 6; }; done
norm_hash() {
  python3 "$ROOT/scripts/gds_normalized_hash.py" "$1" | awk -F= '/^NORMALIZED_SHA256=/{print $2}'
}
PRESEAL_NORM="$(norm_hash "$PRESEAL")"
SEALED_NORM="$(norm_hash "$SEALED")"
FINAL_NORM="$(norm_hash "$FINAL")"
[ "$PRESEAL_NORM" = "$EXPECTED_PRESEAL" ] || { echo "B09_ERROR=preseal_identity:$PRESEAL_NORM"; exit 7; }
[ "$SEALED_NORM" = "$EXPECTED_SEALED" ] || { echo "B09_ERROR=sealed_identity:$SEALED_NORM"; exit 7; }
[ "$FINAL_NORM" = "$EXPECTED_FINAL" ] || { echo "B09_ERROR=final_identity:$FINAL_NORM"; exit 7; }

{
  echo "PRESEAL_RAW=$(sha256sum "$PRESEAL" | awk '{print $1}')"
  echo "PRESEAL_NORMALIZED=$PRESEAL_NORM"
  echo "SEALED_RAW=$(sha256sum "$SEALED" | awk '{print $1}')"
  echo "SEALED_NORMALIZED=$SEALED_NORM"
  echo "FINAL_RAW=$(sha256sum "$FINAL" | awk '{print $1}')"
  echo "FINAL_NORMALIZED=$FINAL_NORM"
} | tee "$OUT/gds_identity.txt"

check_hash() {
  local file="$1" expected="$2" actual
  actual="$(sha256sum "$file" | awk '{print $1}')"
  [ "$actual" = "$expected" ] || { echo "B09_ERROR=report_hash:$file:$actual"; exit 8; }
  printf '%s  %s\n' "$actual" "$file"
}
{
  check_hash "$OUT/b08_replay/route_metrics_summary.json" 1c5cea078ac373fd3c6cd68ccf068a7b8c6eef9462b74ca65908c90932f958f8
  check_hash "$OUT/b08_replay/density.json" 2758b906fc3aee1932906d7efd06700142db73435a68e8b00115db7b7dd5a190
  check_hash "$OUT/b08_replay/klayout_drc.json" 16a4c1bd56dba2a84bd60ec6feef11855c30202dcf2e79356d38e886277702ff
  check_hash "$OUT/b08_replay/antenna.json" f01ff77f960de1c363eb3a998c11a91fb7eda97e9524c646fab097e066294e8e
  check_hash "$OUT/b08_replay/magic_drc_classification.json" a1b407f02815dd0444feb17665458de624d785fd79c8943517f48ad0ca0395c6
  check_hash "$OUT/b08_replay/magic_overlap_classification.json" a40199e3834d69848e9a75fa5387153b706e74db050ce8150385e3cee4efddd6
  check_hash "$OUT/b08_replay/postroute_timing_summary.rpt" ae72f04f2549fe70cf79c5978d5392806f400dd1664c3192907a9e40dcf78394
} | tee "$OUT/reference_report_sha256.txt"

{
  check_hash "$RUN/b08_final/extraction_lefs/sg13g2_io.extraction_no_obs.lef" bee1d6cd1e6af0a8a9876f7482fd2872370422d9fb2f96336c9f7a64e835d421
  check_hash "$RUN/b08_final/extraction_lefs/bondpad_70x70_novias.extraction_no_obs.lef" c9deb0752432900e19378574ddbe479f4706facc030d0b6062377cbbf8c526be
} | tee "$OUT/extraction_lef_identity.txt"

{
  echo "B08_ENTRY_COMMIT=PASS"
  echo "B01_CLEAN_REPLAY=PASS"
  echo "B02_B03_B04_B05_VIA_B06_CHAIN=PASS"
  echo "B06_CLEAN_REPLAY=PASS"
  echo "B07_B08_VIA_B08_CHAIN=PASS"
  echo "B08_CLEAN_REPLAY=PASS"
  echo "B09_PRESEAL_NORMALIZED_GDS_IDENTITY=PASS"
  echo "B09_SEALED_NORMALIZED_GDS_IDENTITY=PASS"
  echo "B09_FINAL_NORMALIZED_GDS_IDENTITY=PASS"
  echo "B09_DETERMINISTIC_REPORT_IDENTITY=PASS"
  echo "B09_EXTRACTION_LEF_IDENTITY=PASS"
  echo "B09_RTL_TO_GDS_REPRODUCIBILITY=PASS"
} | tee "$OUT/result.txt"

FINAL_HEAD="$(git rev-parse HEAD)"
[ "$FINAL_HEAD" = "$ENTRY_HEAD" ] || {
  echo "B09_ERROR=head_moved_before_evidence_freeze:entry=$ENTRY_HEAD:current=$FINAL_HEAD"
  exit 10
}
find "$OUT" -type f ! -name evidence_sha256.txt -print0 | sort -z | xargs -0 sha256sum > "$OUT/evidence_sha256.txt"
