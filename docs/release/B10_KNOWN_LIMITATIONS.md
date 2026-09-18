# B10 Known Limitations

- This package is for the GTS25-P1-MIN Lite proof-ASIC path.
- It does not claim production foundry signoff, certified silicon readiness, or tapeout authorization.
- IHP SG13G2 open collateral is used only for reference/open-PDK implementation evidence.
- Raw GDS timestamps are nondeterministic; B09 compares normalized GDS identities while preserving all physical DRC/LVS/antenna gates.
- The B08 Magic DEF/LEF extraction path uses generated extraction-only no-OBS LEF views; routing/foundry LEFs remain unchanged, illegal-overlap feedback is required to be zero, and LVS remains a unique-match gate.
- B10 generated provenance/SBOM evidence is intentionally not committed into the source tree. The gating evidence is the exact-head GitHub Actions log/job summary plus deterministic regeneration from the recorded source commit and its `evidence_sha256.txt` digest. The `B10_PROVENANCE_SBOM_RELEASE_CI` artifact is best-effort retention when account storage quota allows.
- Provider-restricted PDK collateral, commercial agreements, mask/foundry submission rights, and final tapeout authorization remain human/provider gates in B12/B13.
- The full CCTV SoC with CPU/ISP/VPU/NPU/DDR/MIPI is outside this Lite proof-ASIC release scope.
