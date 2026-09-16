# B01 dedicated GTS25 server replay — 2026-09-16

## Status
`B01_BASELINE=PASS`

## Server workspace
- Workspace: `/home/gts25/GTS25_ACTIVE/GTS25-Mini-Secure-Plus-Lite`
- Branch tested: `b01/workspace-regression-20260916`
- Tested commit: `9a66e73a01b0f652b6527a38497a88868c09d7e3`

## Tool versions
- Git: `2.43.0`
- Verilator: `5.020`
- Yosys: `0.33` (`2584903a060`)

## Results
- `P1_MIN_REGRESSION=PASS` — 10/10 directed core tests passed.
- `P1_MIN_SERIAL_REGRESSION=PASS` — 8/8 end-to-end serial tests passed.
- Yosys hierarchy/synthesis/check completed with `0 problems`.
- Generic synthesis statistic: `2795` cells.
- Memories: `0`; memory bits: `0`.
- No latch was inferred in the reported combinational processes.
- Final marker: `B01_BASELINE=PASS`.

## Raw evidence location on the GTS25 server
`/home/gts25/GTS25_ACTIVE/GTS25-Mini-Secure-Plus-Lite/evidence/B01_BASELINE_SERVER/`

This B01 evidence is a route-independent RTL/synthesis baseline only and is not a claim of PDK mapping, die area, timing closure, DRC/LVS closure, physical-design readiness, or tapeout readiness.
