# B02 RTL dependency and tapeout-top audit — 2026-09-16

## Status
`B02_RTL_AUDIT=PASS`

## Tapeout candidate
- Top module: `gts25_p1_min_serial_top`
- Frozen RTL source count: `5`

## Frozen source set
1. `rtl/gts25/gts25_axi_burst_check.sv`
2. `rtl/gts25/gts25_axi_burst_guard.sv`
3. `rtl/gts25/gts25_p1_min_core.sv`
4. `rtl/gts25/gts25_p1_min_serial_frontend.sv`
5. `rtl/gts25/gts25_p1_min_serial_top.sv`

`rtl/gts25/gts25_p1_min_top.sv` remains a verification wrapper and is not part of the intended serial tapeout hierarchy.

## Provenance checks
- `gts25_axi_burst_check.sv` was verified against the recorded source blob `c8e505c0f4d12e2da0de6f1a561761a87da08942`.
- `gts25_axi_burst_guard.sv` was restored to and verified against the exact recorded source blob `5f5733e7367034ed323494c55ded3fd8fa682750`.

## Dependency audit
The audit script rejects the frozen source set if it finds banned dependency patterns including stub/proxy naming, Verilog includes, DPI/DPI-C, black-box markers, `$readmem*`, `$fopen`, or `$system`.

## Structural closure
GitHub Actions workflow `B02 RTL Dependency Audit` run `35114102372` completed successfully. The audit resolved the expected hierarchy:

`gts25_p1_min_serial_top`
- `gts25_p1_min_serial_frontend`
- `gts25_p1_min_core`
  - `gts25_axi_burst_guard`
    - `gts25_axi_burst_check`

Yosys `hierarchy -check` and `check -assert` completed with `0 problems`.

## Functional non-regression
The same CI run replayed B01 before the dependency audit:
- `P1_MIN_REGRESSION=PASS` — 10/10
- `P1_MIN_SERIAL_REGRESSION=PASS` — 8/8
- generic synthesis/check remained PASS

## Audit result
- `TAPEOUT_TOP=gts25_p1_min_serial_top`
- `SOURCE_COUNT=5`
- `B02_RTL_AUDIT=PASS`

## Non-claims
B02 does not establish protocol robustness, comprehensive functional coverage, PDK mapping, foundry cell count, die area, STA closure, DRC/LVS closure, or tapeout readiness. Those remain later gates.
