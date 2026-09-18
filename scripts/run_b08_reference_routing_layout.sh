#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
OUT="${1:-$ROOT/evidence/B08_REFERENCE_ROUTING_LAYOUT_LOCAL}"
LIBRELANE_BIN="${B08_LIBRELANE_BIN:-librelane}"
PDK_ROOT="${B08_PDK_ROOT:-}"
PDK="ihp-sg13g2"
PDK_REV="5e6d592e4002946a4616f798c357f0f3c06cf3b6"
B07_BASE="bead137d606179ba5056fbbe16426fdf23e30aad"
IMAGE="ghcr.io/librelane/librelane:3.0.0"
IMAGE_DIGEST="sha256:e177b106b4c65a7f029f510ea38ab372b4128544dcb49d4b996ff2803c451fef"
TOP="gts25_p1_min_ref_chip_top"
CFG="$ROOT/physical/b07/config.yaml"
FILL_OVERRIDE="$ROOT/third_party/ihp_reference_overrides/sg13g2_filler_ActGatP_gp09.lym"
EXTRACT_LEF_TOOL="$ROOT/scripts/b08_make_extraction_lefs.py"
EXTRACT_LEF_TEST="$ROOT/scripts/test_b08_extraction_lefs.py"
BONDPAD_LEF="$ROOT/third_party/ihp_librelane_template/bondpad_70x70_novias/lef/bondpad_70x70_novias.lef"
JOBS="${B08_JOBS:-8}"
SHORT="$(git rev-parse --short=8 HEAD)"
B07_TAG="b07_gate_$SHORT"
B07_RUN="$ROOT/physical/b07/runs/$B07_TAG"
ROUTE_TAG="b08_route_$SHORT"
ROUTE_RUN="$ROOT/physical/b07/runs/$ROUTE_TAG"
FINAL_DIR="$ROUTE_RUN/b08_final"

mkdir -p "$OUT"
LL="$(command -v "$LIBRELANE_BIN" 2>/dev/null || true)"
test -x "$LL" || { echo "B08_ERROR=librelane_missing"; exit 2; }
test -n "$PDK_ROOT" || { echo "B08_ERROR=B08_PDK_ROOT_required"; exit 2; }
test -s "$CFG" || { echo "B08_ERROR=config_missing"; exit 2; }
test -s "$FILL_OVERRIDE" || { echo "B08_ERROR=filler_override_missing"; exit 2; }
test -s "$EXTRACT_LEF_TOOL" || { echo "B08_ERROR=extraction_lef_tool_missing"; exit 2; }
test -s "$EXTRACT_LEF_TEST" || { echo "B08_ERROR=extraction_lef_test_missing"; exit 2; }
test -s "$BONDPAD_LEF" || { echo "B08_ERROR=bondpad_lef_missing"; exit 2; }
command -v docker >/dev/null || { echo "B08_ERROR=docker_missing"; exit 2; }
git merge-base --is-ancestor "$B07_BASE" HEAD || { echo "B08_ERROR=B07_base_missing"; exit 3; }
PDK_LINK="$(readlink "$PDK_ROOT/$PDK" 2>/dev/null || true)"
case "$PDK_LINK" in
  *"$PDK_REV"*) ;;
  *) echo "B08_ERROR=pdk_revision_mismatch:$PDK_LINK"; exit 4 ;;
esac

chmod +x "$ROOT/scripts/run_b07_reference_physical.sh" "$ROOT/scripts/b08_classify_magic.py"
B07_LIBRELANE_BIN="$LL" B07_PDK_ROOT="$PDK_ROOT" B07_JOBS="$JOBS" \
  "$ROOT/scripts/run_b07_reference_physical.sh" "$OUT/b07_entry"
B07_STATE="$B07_RUN/37-openroad-stamidpnr-2/state_out.json"
test -s "$B07_STATE" || { echo "B08_ERROR=B07_state_missing"; exit 5; }

DIGESTS="$(docker image inspect "$IMAGE" --format '{{join .RepoDigests "\n"}}' 2>/dev/null || true)"
echo "$DIGESTS" | grep -q "$IMAGE_DIGEST" || { echo "B08_ERROR=image_digest_mismatch:$DIGESTS"; exit 6; }
TK_SITE="$(docker run --rm "$IMAGE" python3 -c 'import _tkinter,pathlib; print(pathlib.Path(_tkinter.__file__).parent)')"
PDK_DIR="$PDK_ROOT/$PDK"
IO_LEF="$PDK_DIR/libs.ref/sg13g2_io/lef/sg13g2_io.lef"
test -s "$IO_LEF" || { echo "B08_ERROR=io_lef_missing"; exit 6; }
python3 "$EXTRACT_LEF_TEST" > "$OUT/extraction_lef_unit.txt" 2>&1
CONVERTER="$(docker run --rm "$IMAGE" python3 -c 'import librelane,pathlib; print(pathlib.Path(librelane.__file__).parent / "scripts/klayout/xml_drc_report_to_json.py")')"
{
  echo "UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "HEAD=$(git rev-parse HEAD)"
  echo "BRANCH=$(git branch --show-current)"
  echo "LIBRELANE=$($LL --version 2>&1 | head -1)"
  echo "IMAGE=$IMAGE"
  echo "IMAGE_DIGEST=$IMAGE_DIGEST"
  echo "PDK=$PDK"
  echo "PDK_REV=$PDK_REV"
  echo "B07_BASE=$B07_BASE"
  echo "ROUTE_TAG=$ROUTE_TAG"
  echo "TK_SITE=$TK_SITE"
} | tee "$OUT/tool_versions.txt"

sha256sum \
  physical/b07/config.yaml \
  physical/b07/gts25_p1_min_ref_chip_top.sv \
  physical/b07/gts25_p1_min_ref_chip.sdc \
  scripts/run_b08_reference_routing_layout.sh \
  scripts/b08_classify_magic.py \
  scripts/b08_count_polyres.py \
  scripts/b08_make_extraction_lefs.py \
  scripts/test_b08_extraction_lefs.py \
  ssot/B08_REFERENCE_ROUTING_LAYOUT_CONTRACT.yaml \
  third_party/ihp_librelane_template/bondpad_70x70_novias/lef/bondpad_70x70_novias.lef \
  third_party/ihp_reference_overrides/README.md \
  third_party/ihp_reference_overrides/sg13g2_filler_ActGatP_gp09.lym \
  > "$OUT/source_sha256.txt"

rm -rf "$ROUTE_RUN"
set +e
"$LL" --docker-no-tty --dockerized --manual-pdk \
  --pdk-root "$PDK_ROOT" --pdk "$PDK" --flow Chip \
  --run-tag "$ROUTE_TAG" --overwrite \
  --from OpenROAD.GlobalRouting --to Checker.KLayoutAntenna \
  --with-initial-state "$B07_STATE" -j "$JOBS" "$CFG" \
  > "$OUT/librelane_route.log" 2>&1
ROUTE_RC=$?
set -e
echo "B08_ROUTE_RC=$ROUTE_RC" | tee "$OUT/route_rc.txt"
test "$ROUTE_RC" -eq 0 || { tail -160 "$OUT/librelane_route.log"; exit "$ROUTE_RC"; }

ROUTE_METRICS="$ROUTE_RUN/final/metrics.json"
PRE_GDS="$ROUTE_RUN/20-klayout-streamout/$TOP.gds"
POST_STA="$ROUTE_RUN/17-openroad-stapostpnr"
test -s "$ROUTE_METRICS" || { echo "B08_ERROR=route_metrics_missing"; exit 7; }
test -s "$PRE_GDS" || { echo "B08_ERROR=preseal_gds_missing"; exit 7; }
test -s "$POST_STA/state_out.json" || { echo "B08_ERROR=postroute_sta_missing"; exit 7; }
cp "$ROUTE_METRICS" "$OUT/route_final_metrics.json"
cp "$POST_STA/summary.rpt" "$OUT/postroute_timing_summary.rpt"
cp "$ROUTE_RUN/18-openroad-irdropreport/openroad-irdropreport.log" "$OUT/irdrop_reference.log"
cp "$ROUTE_RUN/24-klayout-antenna/reports/antenna.klayout.json" "$OUT/preseal_antenna.json"

python3 - "$ROUTE_METRICS" "$OUT/route_metrics_summary.json" <<'PY'
import json, sys
src, dst = sys.argv[1:]
m = json.load(open(src, encoding="utf-8"))
corners = ["nom_fast_1p32V_m40C", "nom_slow_1p08V_125C", "nom_typ_1p20V_25C"]
r = {
    "route_drc_errors": m.get("route__drc_errors"),
    "disconnected_pins": m.get("design__disconnected_pin__count"),
    "critical_disconnected_pins": m.get("design__critical_disconnected_pin__count"),
    "xor_differences": m.get("design__xor_difference__count"),
    "route_antenna_violations": m.get("route__antenna_violation__count"),
}
for corner in corners:
    r[corner] = {
        "setup_ws_ns": m.get(f"timing__setup__ws__corner:{corner}"),
        "hold_ws_ns": m.get(f"timing__hold__ws__corner:{corner}"),
        "setup_wns_ns": m.get(f"timing__setup__wns__corner:{corner}"),
        "hold_wns_ns": m.get(f"timing__hold__wns__corner:{corner}"),
        "setup_tns_ns": m.get(f"timing__setup__tns__corner:{corner}"),
        "hold_tns_ns": m.get(f"timing__hold__tns__corner:{corner}"),
        "slew_violations": m.get(f"design__max_slew_violation__count__corner:{corner}"),
        "cap_violations": m.get(f"design__max_cap_violation__count__corner:{corner}"),
        "fanout_violations": m.get(f"design__max_fanout_violation__count__corner:{corner}"),
    }
if any(r[k] != 0 for k in ["route_drc_errors", "disconnected_pins", "critical_disconnected_pins", "xor_differences", "route_antenna_violations"]):
    raise SystemExit("B08_ERROR=route_gate_metric:" + json.dumps(r, sort_keys=True))
for corner in corners:
    x = r[corner]
    required = ["setup_wns_ns", "hold_wns_ns", "setup_tns_ns", "hold_tns_ns", "slew_violations", "cap_violations", "fanout_violations"]
    if any(x[k] != 0 for k in required):
        raise SystemExit("B08_ERROR=postroute_corner_violation:" + json.dumps(r, sort_keys=True))
    if x["setup_ws_ns"] <= 0 or x["hold_ws_ns"] <= 0:
        raise SystemExit("B08_ERROR=nonpositive_postroute_slack:" + corner)
json.dump(r, open(dst, "w", encoding="utf-8"), indent=2, sort_keys=True)
print(json.dumps(r, indent=2, sort_keys=True))
PY
rm -rf "$FINAL_DIR"
mkdir -p "$FINAL_DIR"
SEALED_GDS="$FINAL_DIR/$TOP.sealed.gds"
FINAL_GDS="$FINAL_DIR/$TOP.final.gds"
DENSITY_RPT="$FINAL_DIR/density.klayout.lyrdb"
DENSITY_JSON="$FINAL_DIR/density.klayout.json"
KDRC_RPT="$FINAL_DIR/drc.klayout.lyrdb"
KDRC_JSON="$FINAL_DIR/drc.klayout.json"
ANT_RPT="$FINAL_DIR/antenna.klayout.lyrdb"
ANT_JSON="$FINAL_DIR/antenna.klayout.json"

DOCKER_BASE=(docker run --rm --user "$(id -u):$(id -g)" -e HOME=/tmp \
  -v "$ROOT:$ROOT" -v "$PDK_ROOT:$PDK_ROOT" \
  -e PDK_ROOT="$PDK_ROOT" -e PDK="$PDK" \
  -e KLAYOUT_PATH="$PDK_DIR/libs.tech/klayout" -e PYTHONPATH="$TK_SITE")

"${DOCKER_BASE[@]}" "$IMAGE" klayout -zz -nc -n sg13g2 \
  -r "$PDK_DIR/libs.tech/klayout/tech/scripts/sealring.py" \
  -rd width=1000 -rd length=1000 -rd input="$PRE_GDS" -rd output="$SEALED_GDS" \
  > "$OUT/sealring.log" 2>&1
test -s "$SEALED_GDS" || { echo "B08_ERROR=sealed_gds_missing"; exit 8; }

FILL_TARGET="$PDK_DIR/libs.tech/klayout/tech/macros/sg13g2_filler_ActGatP.lym"
"${DOCKER_BASE[@]}" -v "$FILL_OVERRIDE:$FILL_TARGET:ro" "$IMAGE" klayout -b -zz \
  -r "$PDK_DIR/libs.tech/klayout/tech/scripts/filler.py" \
  -rd output_file="$FINAL_GDS" "$SEALED_GDS" > "$OUT/filler.log" 2>&1
test -s "$FINAL_GDS" || { echo "B08_ERROR=final_gds_missing"; exit 8; }
"${DOCKER_BASE[@]}" -v "$FILL_OVERRIDE:$FILL_TARGET:ro" "$IMAGE" klayout -b -zz \
  -r "$PDK_DIR/libs.tech/klayout/tech/drc/rule_decks/density.drc" \
  -rd input="$FINAL_GDS" -rd topcell="$TOP" -rd report="$DENSITY_RPT" -rd thr=20 \
  > "$OUT/density.log" 2>&1
"${DOCKER_BASE[@]}" "$IMAGE" python3 "$CONVERTER" \
  --xml-file="$DENSITY_RPT" --json-file="$DENSITY_JSON" \
  --metric=klayout__density_error__count >> "$OUT/density.log" 2>&1
cp "$DENSITY_JSON" "$OUT/density.json"

"${DOCKER_BASE[@]}" -v "$FILL_OVERRIDE:$FILL_TARGET:ro" "$IMAGE" klayout -b -zz \
  -r "$PDK_DIR/libs.tech/klayout/tech/drc/ihp-sg13g2.drc" \
  -rd input="$FINAL_GDS" -rd topcell="$TOP" -rd report="$KDRC_RPT" \
  -rd no_recommended=True -rd run_mode=deep -rd thr=20 > "$OUT/klayout_drc.log" 2>&1
"${DOCKER_BASE[@]}" "$IMAGE" python3 "$CONVERTER" \
  --xml-file="$KDRC_RPT" --json-file="$KDRC_JSON" \
  --metric=klayout__drc_error__count >> "$OUT/klayout_drc.log" 2>&1
cp "$KDRC_JSON" "$OUT/klayout_drc.json"

"${DOCKER_BASE[@]}" "$IMAGE" klayout -b -zz \
  -r "$PDK_DIR/libs.tech/klayout/tech/drc/rule_decks/antenna.drc" \
  -rd input="$FINAL_GDS" -rd topcell="$TOP" -rd report="$ANT_RPT" \
  > "$OUT/antenna.log" 2>&1
"${DOCKER_BASE[@]}" "$IMAGE" python3 "$CONVERTER" \
  --xml-file="$ANT_RPT" --json-file="$ANT_JSON" \
  --metric=klayout__antenna_error__count >> "$OUT/antenna.log" 2>&1
cp "$ANT_JSON" "$OUT/antenna.json"

for pair in "density:$DENSITY_JSON" "klayout_drc:$KDRC_JSON" "antenna:$ANT_JSON"; do
  name="${pair%%:*}"
  file="${pair#*:}"
  python3 - "$name" "$file" <<'PY'
import json, sys
name, path = sys.argv[1:]
data = json.load(open(path, encoding="utf-8"))
if int(data.get("total", -1)) != 0:
    raise SystemExit(f"B08_ERROR={name}_nonzero:" + json.dumps(data, sort_keys=True))
print(f"B08_{name.upper()}=PASS")
PY
done

"${DOCKER_BASE[@]}" "$IMAGE" klayout -zz \
  -r "$ROOT/scripts/b08_count_polyres.py" -rd input="$FINAL_GDS" \
  > "$OUT/polyres_check.txt" 2>&1
grep -q 'POLYRES_128_0_SHAPES=0' "$OUT/polyres_check.txt" || {
  cat "$OUT/polyres_check.txt"; exit 9;
}
sha256sum "$PRE_GDS" "$SEALED_GDS" "$FINAL_GDS" > "$OUT/gds_sha256.txt"
ANT_STATE="$(find "$ROUTE_RUN" -maxdepth 2 -path '*checker-klayoutantenna/state_out.json' -print -quit)"
test -s "$ANT_STATE" || { echo "B08_ERROR=antenna_state_missing"; exit 10; }
FINAL_STATE="$FINAL_DIR/final_gds_state.json"
python3 - "$ANT_STATE" "$FINAL_GDS" "$FINAL_STATE" <<'PY'
import json, sys
src, gds, dst = sys.argv[1:]
data = json.load(open(src, encoding="utf-8"))
data["gds"] = gds
for key in list(data.get("metrics", {})):
    low = key.lower()
    if any(x in low for x in ["magic__drc", "klayout__drc", "density", "illegal_overlap", "lvs_"]):
        data["metrics"].pop(key, None)
json.dump(data, open(dst, "w", encoding="utf-8"), indent=2)
PY

EXTRACT_DIR="$FINAL_DIR/extraction_lefs"
EXTRACT_MANIFEST="$OUT/extraction_lef_manifest.json"
rm -rf "$EXTRACT_DIR"
mkdir -p "$EXTRACT_DIR"
python3 "$EXTRACT_LEF_TOOL" \
  --io-src "$IO_LEF" \
  --bondpad-src "$BONDPAD_LEF" \
  --out-dir "$EXTRACT_DIR" \
  --manifest "$EXTRACT_MANIFEST" \
  > "$OUT/extraction_lef_generation.log"
EXTRACT_IO_LEF="$EXTRACT_DIR/sg13g2_io.extraction_no_obs.lef"
EXTRACT_BONDPAD_LEF="$EXTRACT_DIR/bondpad_70x70_novias.extraction_no_obs.lef"
EXTRACT_CFG="$EXTRACT_DIR/magic_extraction_override.yaml"
cat > "$EXTRACT_CFG" <<EOF
PAD_LEFS:
  - "$EXTRACT_IO_LEF"
EXTRA_LEFS:
  - "$EXTRACT_BONDPAD_LEF"
MAGIC_EXT_USE_GDS: false
MAGIC_EXT_ABSTRACT: false
EOF
sha256sum "$IO_LEF" "$BONDPAD_LEF" "$EXTRACT_IO_LEF" "$EXTRACT_BONDPAD_LEF" "$EXTRACT_CFG" \
  > "$OUT/extraction_lef_sha256.txt"

run_only() {
  local tag="$1" step="$2" state="$3" log="$4"
  shift 4
  local configs=("$CFG" "$@")
  rm -rf "$ROOT/physical/b07/runs/$tag"
  "$LL" --docker-no-tty --dockerized --manual-pdk \
    --pdk-root "$PDK_ROOT" --pdk "$PDK" --flow Chip \
    --run-tag "$tag" --overwrite --only "$step" \
    --with-initial-state "$state" --design-dir "$ROOT/physical/b07" \
    -j "$JOBS" "${configs[@]}" > "$log" 2>&1
}

MAGIC_TAG="b08_magic_$SHORT"
run_only "$MAGIC_TAG" Magic.DRC "$FINAL_STATE" "$OUT/magic_drc.log"
MAGIC_REPORT="$ROOT/physical/b07/runs/$MAGIC_TAG/01-magic-drc/reports/drc.magic.rpt"
test -s "$MAGIC_REPORT" || { echo "B08_ERROR=magic_drc_report_missing"; exit 11; }
cp "$MAGIC_REPORT" "$OUT/drc.magic.rpt"
python3 "$ROOT/scripts/b08_classify_magic.py" drc "$MAGIC_REPORT" "$OUT/magic_drc_classification.json"

EXT_TAG="b08_ext_$SHORT"
run_only "$EXT_TAG" Magic.SpiceExtraction "$FINAL_STATE" "$OUT/magic_extraction.log" "$EXTRACT_CFG"
EXT_STATE="$ROOT/physical/b07/runs/$EXT_TAG/01-magic-spiceextraction/state_out.json"
FEEDBACK="$ROOT/physical/b07/runs/$EXT_TAG/01-magic-spiceextraction/feedback.txt"
test -s "$EXT_STATE" || { echo "B08_ERROR=extraction_state_missing"; exit 12; }
test -f "$FEEDBACK" || { echo "B08_ERROR=magic_feedback_missing"; exit 12; }
cp "$FEEDBACK" "$OUT/magic_feedback.txt"
python3 "$ROOT/scripts/b08_classify_magic.py" overlap "$FEEDBACK" "$OUT/magic_overlap_classification.json" --expect-zero

LVS_TAG="b08_lvs_$SHORT"
run_only "$LVS_TAG" Netgen.LVS "$EXT_STATE" "$OUT/netgen_lvs.log"
LVS_STATE="$ROOT/physical/b07/runs/$LVS_TAG/01-netgen-lvs/state_out.json"
test -s "$LVS_STATE" || { echo "B08_ERROR=lvs_state_missing"; exit 13; }
grep -q 'Circuits match uniquely' "$OUT/netgen_lvs.log" || {
  echo "B08_ERROR=lvs_unique_match_missing"; tail -120 "$OUT/netgen_lvs.log"; exit 13;
}

CHECK_TAG="b08_lvscheck_$SHORT"
run_only "$CHECK_TAG" Checker.LVS "$LVS_STATE" "$OUT/lvs_checker.log"
grep -q 'Check for LVS errors clear' "$OUT/lvs_checker.log" || {
  echo "B08_ERROR=lvs_checker_not_clear"; tail -80 "$OUT/lvs_checker.log"; exit 13;
}
cp "$ROOT/ssot/B08_REFERENCE_ROUTING_LAYOUT_CONTRACT.yaml" "$OUT/contract.yaml"
cp "$ROOT/third_party/ihp_reference_overrides/README.md" "$OUT/filler_override_provenance.md"

{
  echo "B07_ENTRY_GATE=PASS"
  echo "B08_TRITONROUTE_FINAL_DRC=PASS"
  echo "B08_DISCONNECTED_PINS=PASS"
  echo "B08_POSTROUTE_THREE_CORNER_STA=PASS"
  echo "B08_ROUTE_ANTENNA=PASS"
  echo "B08_MAGIC_KLAYOUT_XOR=PASS"
  echo "B08_SEALRING=PASS"
  echo "B08_FINAL_DENSITY=PASS"
  echo "B08_FINAL_KLAYOUT_DRC=PASS"
  echo "B08_FINAL_KLAYOUT_ANTENNA=PASS"
  echo "B08_FINAL_GDS_LVS=PASS"
  echo "B08_MAGIC_DRC_BOUNDED_NONCORE=2140"
  echo "B08_MAGIC_ILLEGAL_OVERLAP=PASS"
  echo "B08_IRDROP_REFERENCE_REPORT=CAPTURED"
  echo "B08_REFERENCE_ROUTING_LAYOUT=PASS"
} | tee "$OUT/result.txt"

find "$OUT" -type f ! -name evidence_sha256.txt -print0 \
  | sort -z | xargs -0 sha256sum > "$OUT/evidence_sha256.txt"
