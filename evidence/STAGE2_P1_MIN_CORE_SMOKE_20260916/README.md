# Stage 2 P1-MIN core smoke evidence — 2026-09-16

## Scope
This evidence covers the first route-independent P1-MIN core/register proof. It is not the final tapeout top and does not yet include the low-pin-count serial frontend, padframe, PDK-specific cells, DFT, physical design, DRC/LVS, or foundry signoff.

## Sources under test
- rtl/gts25/gts25_axi_burst_check.sv
- rtl/gts25/gts25_axi_burst_guard.sv
- rtl/gts25/gts25_p1_min_core.sv
- rtl/gts25/gts25_p1_min_top.sv
- sim/tb/tb_gts25_p1_min_top.sv

## Tool versions
- Verilator 5.020
- Yosys 0.33

## Regression result
`sim/scripts/run_verilator_p1_min_selfcheck.sh` completed with:

- T01_VERSION PASS
- T02_BUILD_ID PASS
- T03_ALLOWED_READ PASS
- T04_DENY_BELOW_BASE PASS
- T05_LAST_DENIED_ADDR PASS
- T06_EVENT_SEQUENCE PASS
- T07_STICKY_ALERT PASS
- T08_CLEAR_STICKY PASS
- T09_POLICY_UPDATE_REJECTED PASS
- T10_SELFTEST PASS
- `P1_MIN_REGRESSION=PASS`

## Generic synthesis result
Yosys generic synthesis completed with zero `check` problems.

Current generic mapped statistics after flatten/synth:
- cells: 1659
- flip-flop family cells: 312
- memories: 0
- memory bits: 0

These are generic Yosys cell counts, not foundry standard-cell counts and not a die-area estimate.

## Important limitations
- The current `gts25_p1_min_top` is a register-level verification top. The low-pin-count synchronous serial frontend in `ssot/P1_MIN_ARCHITECTURE.yaml` is still TO_IMPLEMENT.
- The self-test currently proves the control/evidence self-test register path only; it is not yet the final multi-case policy known-answer self-test described by the architecture target.
- No PDK-specific synthesis, STA, power, placement, routing, DRC, LVS, antenna, density/fill, or stream-out has been performed.
- No tapeout-readiness claim is permitted from this evidence alone.
