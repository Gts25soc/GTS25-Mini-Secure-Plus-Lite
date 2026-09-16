# GTS25 Mini Secure+ Lite

Independent low/zero-cost tapeout program for the **GTS25-P1-MIN** proof ASIC.

This repository is intentionally separate from `Gts25soc/GTS25-Mini-Secure-Plus`. The regular/full GTS25 Mini Secure+ SoC continues in that repository; this Lite repository is canonical only for the zero-company-cash / least-cost proof-tapeout program.

## Immediate milestone

**TAPEOUT_ACCEPTED** — final route-specific design data accepted by the selected MPW/foundry for fabrication.

Packaged silicon, camera integration and STQC certification are later phases and are not required for the current exit.

## Canonical repository/workspace

- GitHub: `Gts25soc/GTS25-Mini-Secure-Plus-Lite`
- Branch: `main`
- Intended server directory: `/home/gts25/GTS25_ACTIVE/GTS25-Mini-Secure-Plus-Lite`
- Historical migration source worktree: `/home/gts25/GTS25_ACTIVE/worktrees/p1_min_stage2`

## Reused full-SoC RTL

Only explicitly required blocks are copied from the regular SoC baseline. Initial required dependencies are:

- `rtl/gts25/gts25_axi_burst_check.sv`
- `rtl/gts25/gts25_axi_burst_guard.sv`

See `PROVENANCE.md` and `docs/ip/IP_Ledger.yaml` before importing any additional full-SoC source.

## Current tapeout top candidate

`rtl/gts25/gts25_p1_min_serial_top.sv`

It intentionally excludes CVA6/Linux, DDR, MIPI, ISP, H.264/H.265, full NPU, Ethernet PHY and production key storage from the first Lite tapeout.
