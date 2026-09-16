# GTS25 Mini Secure+ Lite — Source Provenance

Migration date: 2026-09-16

Canonical Lite repository: `Gts25soc/GTS25-Mini-Secure-Plus-Lite`

Source repository used for the initial split: `Gts25soc/GTS25-Mini-Secure-Plus`

Source branch: `stage1/ssot-founder-freeze-20260916`

The Lite program is intentionally independent from the full GTS25 Mini Secure+ SoC program. The initial migration copied the Lite-specific SSOT, P1-MIN RTL, simulations and evidence that had been developed on the source branch.

## Required RTL reused from the full SoC repository

| Lite path | Source repository path | Source blob SHA | Reason |
|---|---|---|---|
| `rtl/gts25/gts25_axi_burst_check.sv` | same path | `c8e505c0f4d12e2da0de6f1a561761a87da08942` | Required policy checker instantiated by P1-MIN guard |
| `rtl/gts25/gts25_axi_burst_guard.sv` | same path | `5f5733e7367034ed323494c55ded3fd8fa682750` | Required policy/telemetry engine instantiated by P1-MIN core |

No CVA6, Linux, NVDLA full core, ISP, MIPI, DDR, codec, Ethernet PHY, full camera SoC top, or `*_stub` module was intentionally imported into the Lite P1-MIN baseline.

## Migration rule

Any future source copied from `GTS25-Mini-Secure-Plus` must record the exact source repository, branch or commit, source path, ownership/licence status, reason for reuse, and verification evidence before it is accepted into the Lite tapeout top.

The full SoC repository remains the canonical home for the regular GTS25 Mini Secure+ development. This Lite repository is canonical only for the zero/least-cost P1-MIN tapeout program.
