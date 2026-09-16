# B01 independent regression baseline — 2026-09-16

## Scope
Independent replay of the current GTS25-P1-MIN Lite RTL from the dedicated Lite repository using GitHub-hosted Ubuntu. This is a route-independent RTL/synthesis baseline only.

## Tested source identity
- Repository: `Gts25soc/GTS25-Mini-Secure-Plus-Lite`
- PR: `#1`
- First engineering replay head: `ddb35dfef00285e91c3dfdd86eab0bbee10c20de`
- First workflow run: `35113215503`
- Latest successful workflow head: `35f5a8d2c9b2aa82e272d7bce1ccca02aa1772ed`
- Latest successful workflow run: `35113717149`

## Environment
- Runner: Ubuntu 24.04.5 LTS
- Git: 2.55.0
- Verilator: 5.020
- Yosys: 0.33

## Results
- Core regression: `P1_MIN_REGRESSION=PASS` — 10/10 directed tests passed.
- Serial regression: `P1_MIN_SERIAL_REGRESSION=PASS` — 8/8 end-to-end serial tests passed.
- Generic Yosys synthesis/check: PASS; `check` reported 0 problems.
- Generic hierarchy statistic after `synth`: 2,795 generic cells.
- Generic sequential primitives reported: 422 `$_DFFE_PN0P_`, 7 `$_DFFE_PN0N_`, 10 `$_DFF_PN0_`.
- Memories: 0; memory bits: 0.
- No combinational latch was inferred in the reported processes.
- Baseline script terminated with `B01_BASELINE=PASS`.
- Latest GitHub Actions baseline job conclusion: `success`.

## CI infrastructure note
The first workflow run was marked failed only because `actions/upload-artifact` hit the account artifact-storage quota after the engineering checks had passed. The workflow now makes artifact upload optional/non-blocking and publishes the engineering result in the job summary. GitHub Actions officially supports `continue-on-error` for non-gating steps.

## Non-claims
This evidence does **not** prove foundry standard-cell count, die area, timing closure, PDK mapping, DRC/LVS, power integrity, fabrication readiness, working silicon, camera readiness, or STQC certification.

## Remaining B01 gate
Replay `scripts/run_b01_baseline.sh` from the dedicated GTS25 server workspace `/home/gts25/GTS25_ACTIVE/GTS25-Mini-Secure-Plus-Lite`. Until that server replay is captured, B01 status is `CI_PASS_SERVER_REPLAY_PENDING`, not `DONE`.
