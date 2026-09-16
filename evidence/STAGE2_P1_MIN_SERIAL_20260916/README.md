# Stage 2 P1-MIN Serial Frontend Evidence — 2026-09-16

Scope: route-independent functional proof of the low-pin-count serial tapeout wrapper around the GTS25-P1-MIN policy/evidence core.

## Implemented
- `rtl/gts25/gts25_p1_min_serial_frontend.sv`
- `rtl/gts25/gts25_p1_min_serial_top.sv`
- `sim/tb/tb_gts25_p1_min_serial_top.sv`
- `sim/scripts/run_verilator_p1_min_serial_selfcheck.sh`

## Protocol
- synchronous, MSB-first
- opcode `0x01` = read
- opcode `0x02` = write
- 16-bit register address
- 32-bit data phase
- external signals: serial clock, chip select, data in, data out, reset, alert

## Verification result
Verilator 5.020 regression: PASS.
Eight end-to-end serial tests passed: VERSION, BUILD_ID, allowed read, below-base deny, alert assertion, last denied address, event sequence, sticky-alert clear.

## Generic synthesis result
Yosys 0.33 generic synthesis/check: PASS with 0 structural problems.
Generic post-ABC hierarchy total: 2,339 primitive cells, 0 memories.
This is not a foundry-standard-cell area and must not be used directly as an MPW die-size quotation basis.

## Known warnings
Lint currently reports unused observability signals in `gts25_p1_min_core.sv` and one partially-used serial write shift register bit. These are non-fatal and must be cleaned or waived before RTL freeze.

## Non-claims
This evidence does not claim PDK mapping, physical-design closure, DRC/LVS signoff, tapeout readiness, fabricated silicon, or working silicon.
