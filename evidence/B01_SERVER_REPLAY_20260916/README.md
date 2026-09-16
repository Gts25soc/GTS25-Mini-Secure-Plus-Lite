# B01 dedicated GTS25 server replay — 2026-09-16

## Status
`B01_BASELINE=PASS`

## Server workspace
- Host user shown in captured terminal: `gts25@gts25`
- Workspace: `/home/gts25/GTS25_ACTIVE/GTS25-Mini-Secure-Plus-Lite`
- Branch: `b01/workspace-regression-20260916`
- Tested commit: `9a66e73a01b0f652b6527a38497a88868c09d7e3`

## Tool versions
- Git: `2.43.0`
- Verilator: `5.020` (Debian package revision shown by the server)
- Yosys: `0.33` (`2584903a060`)

## Functional replay
- Core P1-MIN regression: `P1_MIN_REGRESSION=PASS`, 10/10 directed tests passed.
- Serial end-to-end regression: `P1_MIN_SERIAL_REGRESSION=PASS`, 8/8 tests passed.

## Generic synthesis replay
- Top: `gts25_p1_min_serial_top`
- Yosys hierarchy resolved the intended hierarchy through `gts25_p1_min_core`, `gts25_axi_burst_guard`, `gts25_axi_burst_check`, and `gts25_p1_min_serial_frontend`.
- `check` reported `0 problems`.
- Generic cells reported after synthesis: `2795`.
- Memories: `0`; memory bits: `0`.
- No latch was inferred in the reported combinational processes.
- Final script marker: `B01_BASELINE=PASS`.

## Local raw evidence
The baseline script wrote raw logs, tool versions, source SHA-256 values and result markers under:
`/home/gts25/GTS25_ACTIVE/GTS25-Mini-Secure-Plus-Lite/evidence/B01_BASELINE_SERVER/`

## Non-claims
This B01 replay does not establish a foundry cell count, die area, timing closure, PDK mapping, DRC/LVS closure, physical-design readiness, or tapeout readiness.
