#!/usr/bin/env bash
set -euo pipefail

ROOT="$(git rev-parse --show-toplevel)"
OUT="${1:-$ROOT/evidence/B05_SYNTHESIS_LOCAL}"
TOP="gts25_p1_min_serial_top"
mkdir -p "$OUT/pdk"

SOURCES=(
  rtl/gts25/gts25_axi_burst_check.sv
  rtl/gts25/gts25_axi_burst_guard.sv
  rtl/gts25/gts25_p1_min_core.sv
  rtl/gts25/gts25_p1_min_serial_frontend.sv
  rtl/gts25/gts25_p1_min_serial_top.sv
)

for f in "${SOURCES[@]}"; do
  test -f "$ROOT/$f" || { echo "MISSING_SOURCE=$f"; exit 2; }
done

{
  echo "UTC=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  echo "HEAD=$(git -C "$ROOT" rev-parse HEAD)"
  echo "BRANCH=$(git -C "$ROOT" branch --show-current)"
  echo "YOSYS=$(yosys -V)"
  echo "TOP=$TOP"
  echo "SOURCE_COUNT=${#SOURCES[@]}"
} | tee "$OUT/tool_versions.txt"

# B04 is the mandatory entry gate. B05 must never generate area numbers from
# RTL that no longer passes the directed/random/formal verification closure.
bash "$ROOT/scripts/run_b04_verification.sh" "$OUT/b04_replay" 2>&1 | tee "$OUT/b04_replay.log"
grep -q 'B04_VERIFICATION=PASS' "$OUT/b04_replay.log"

SRC_LIST=""
for f in "${SOURCES[@]}"; do
  SRC_LIST+=" $ROOT/$f"
done
printf '%s\n' "${SOURCES[@]}" > "$OUT/tapeout_sources.txt"
sha256sum "${SOURCES[@]/#/$ROOT/}" > "$OUT/source_sha256.txt"

# 1) Technology-independent flattened synthesis. These metrics are structural
# evidence only; they are not timing, power, die-size or tapeout claims.
yosys -Q -l "$OUT/generic_synth.log" -p "
  read_verilog -sv $SRC_LIST;
  hierarchy -check -top $TOP;
  synth -top $TOP -flatten;
  check -assert;
  stat;
  write_json $OUT/generic_netlist.json;
  write_verilog -noattr $OUT/generic_netlist.v
"

python3 - "$OUT/generic_netlist.json" "$TOP" "$OUT/generic_metrics.json" <<'PY'
import json, sys
from collections import Counter
src, top, dst = sys.argv[1:]
with open(src, encoding='utf-8') as f:
    data = json.load(f)
mod = data['modules'][top]
cells = mod.get('cells', {})
types = Counter(c.get('type', '') for c in cells.values())
ff_count = sum(n for t, n in types.items() if 'DFF' in t.upper())
port_bits = {'input': 0, 'output': 0, 'inout': 0}
for p in mod.get('ports', {}).values():
    d = p.get('direction', 'inout')
    port_bits[d] = port_bits.get(d, 0) + len(p.get('bits', []))
result = {
    'top': top,
    'flattened_generic_cell_count': len(cells),
    'generic_ff_cell_count': ff_count,
    'port_bits': port_bits,
    'cell_types': dict(sorted(types.items())),
    'claim_class': 'technology_independent_structural_metric'
}
with open(dst, 'w', encoding='utf-8') as f:
    json.dump(result, f, indent=2, sort_keys=True)
print(json.dumps(result, indent=2, sort_keys=True))
PY

# 2) Candidate-node reference mapping. Pin both repository revision and Liberty
# checksum so the result is reproducible. IHP currently labels the open PDK as
# preview/early-access; therefore this mapping is B05 planning evidence only.
IHP_COMMIT="5e6d592e4002946a4616f798c357f0f3c06cf3b6"
IHP_LIB_REL="ihp-sg13g2/libs.ref/sg13g2_stdcell/lib/sg13g2_stdcell_typ_1p20V_25C.lib"
IHP_LIB="$OUT/pdk/sg13g2_stdcell_typ_1p20V_25C.lib"
IHP_LIB_MD5="d26d48fd28a86da25e19c34a9180512f"
IHP_LIB_SHA256="7677a8918689f452e80405ad16a83e744709342574f2aedcc507c2758986b396"
IHP_URL="https://raw.githubusercontent.com/IHP-GmbH/IHP-Open-PDK/$IHP_COMMIT/$IHP_LIB_REL"

curl --fail --location --silent --show-error "$IHP_URL" -o "$IHP_LIB"
echo "$IHP_LIB_MD5  $IHP_LIB" | md5sum -c - | tee "$OUT/ihp_lib_checksum.txt"
echo "$IHP_LIB_SHA256  $IHP_LIB" | sha256sum -c - | tee -a "$OUT/ihp_lib_checksum.txt"

# Use -noabc first so mapping is performed only once against the candidate
# Liberty after sequential-cell mapping.
yosys -Q -l "$OUT/ihp_sg13g2_typ_synth.log" -p "
  read_verilog -sv $SRC_LIST;
  hierarchy -check -top $TOP;
  synth -top $TOP -flatten -noabc;
  read_liberty -lib $IHP_LIB;
  dfflibmap -liberty $IHP_LIB;
  abc -liberty $IHP_LIB;
  clean;
  check -assert;
  stat -liberty $IHP_LIB;
  write_json $OUT/ihp_sg13g2_typ_netlist.json;
  write_verilog -noattr $OUT/ihp_sg13g2_typ_netlist.v
"

python3 - "$IHP_LIB" "$OUT/ihp_sg13g2_typ_netlist.json" "$OUT/ihp_sg13g2_typ_synth.log" "$TOP" "$OUT/ihp_area_metrics.json" <<'PY'
import json, math, re, sys
lib_path, netlist_path, log_path, top, dst = sys.argv[1:]
lib_text = open(lib_path, encoding='utf-8', errors='ignore').read()
net = json.load(open(netlist_path, encoding='utf-8'))
log = open(log_path, encoding='utf-8', errors='ignore').read()
lib_cells = {m.group(1).strip().strip('"') for m in re.finditer(r'\bcell\s*\(\s*([^\)]+)\s*\)', lib_text)}
mod = net['modules'][top]
used = sorted({c.get('type', '').lstrip('\\') for c in mod.get('cells', {}).values()})
unknown = [t for t in used if t not in lib_cells]
area_matches = re.findall(r'Chip area for (?:top )?module [^:]+:\s*([0-9.eE+\-]+)', log)
if not area_matches:
    area_matches = re.findall(r'Chip area[^:]*:\s*([0-9.eE+\-]+)', log)
if not area_matches:
    raise SystemExit('B05_ERROR=no_complete_chip_area_reported')
area_um2 = float(area_matches[-1])
if area_um2 <= 0:
    raise SystemExit('B05_ERROR=nonpositive_area')
if unknown:
    print('B05_UNKNOWN_MAPPED_CELL_TYPES=' + ','.join(unknown))
    raise SystemExit(3)
utils = [0.45, 0.55, 0.65]
boxes = []
for u in utils:
    box_area = area_um2 / u
    boxes.append({
        'target_utilization': u,
        'core_box_area_um2': box_area,
        'equivalent_square_side_um': math.sqrt(box_area),
        'equivalent_square_side_mm': math.sqrt(box_area) / 1000.0,
    })
result = {
    'top': top,
    'candidate': 'IHP_SG13G2_130nm',
    'corner': 'typ_1p20V_25C',
    'pdk_revision': '5e6d592e4002946a4616f798c357f0f3c06cf3b6',
    'standard_cell_area_um2': area_um2,
    'standard_cell_area_mm2': area_um2 / 1_000_000.0,
    'mapped_cell_count': len(mod.get('cells', {})),
    'mapped_cell_types': used,
    'unknown_mapped_cell_types': unknown,
    'planning_core_boxes': boxes,
    'claim_class': 'reference_standard_cell_mapping_only',
    'excludes': [
        'IO pads and ESD', 'pad ring', 'SRAM/macros', 'clock tree', 'power grid',
        'routing whitespace', 'tap/filler/decap', 'density fill', 'package',
        'timing closure', 'power integrity', 'DRC/LVS/antenna signoff'
    ]
}
with open(dst, 'w', encoding='utf-8') as f:
    json.dump(result, f, indent=2, sort_keys=True)
print(json.dumps(result, indent=2, sort_keys=True))
PY

{
  echo "B04_ENTRY_GATE=PASS"
  echo "GENERIC_SYNTHESIS=PASS"
  echo "IHP_REFERENCE_LIBERTY_CHECKSUM=PASS"
  echo "IHP_REFERENCE_MAPPING=PASS"
  echo "B05_GENERIC_SYNTHESIS_AND_AREA_FIT=PASS"
} | tee "$OUT/result.txt"
