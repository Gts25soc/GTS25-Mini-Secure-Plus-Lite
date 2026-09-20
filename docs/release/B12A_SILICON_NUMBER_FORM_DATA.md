# B12A — Shuttle IX Silicon Number Form Data (Known vs Missing)

This sheet is preparation only. Values marked **TBD** must be copied from the current ChipIN/SCL Shuttle-IX form or confirmed by ChipIN; do not infer numbering/process codes.

## Known company/design information

| Field | Prepared value | Confidence |
|---|---|---|
| Organization | Techno Support Core Innovation Pvt. Ltd. / Techno Support Core Innovations Pvt. Ltd. | Confirm official C2S spelling before form submission |
| State | Karnataka | Known |
| Organization category | Startup / MSME | Listed by ChipIN supported-organizations page |
| Design / ASIC name | GTS25-P1-MIN Lite | Frozen program name |
| RTL top | gts25_p1_min_serial_top | Frozen |
| Design type | Digital proof ASIC / security-policy-evidence controller | Frozen intent |
| Foundry | SCL Mohali | Shuttle IX announcement |
| Technology | 180 nm | Shuttle IX announcement |
| Functional input signals | 4 | Exact RTL |
| Functional output signals | 2 | Exact RTL |
| Functional signal pins | 6 | Exact RTL |
| Memory macros | None in B11 frozen reference flow | Verified reference |
| Third-party hard IP | None declared in B11 frozen source set | Verify again after SCL migration |
| Target database | GDSII | Official Shuttle IX requirement |

## Design description for form / email

**GTS25-P1-MIN Lite is a small deterministic digital proof ASIC implementing TSCI-owned security/policy/evidence control logic with a serial register interface, allowed/denied transaction policy handling, sticky fault/evidence counters and an alert output. It contains no application CPU and no production media/AI accelerator.**

## Current functional pins

1. serial_clock_i — input
2. reset_n_i — input
3. chip_select_n_i — input
4. serial_data_i — input
5. serial_data_o — output
6. alert_o — output

Power, ground, pad/ESD, silicon-number/PCI and package-related pins are **not yet frozen** and must be derived from the authorized SCL PDK and current packaging rules.

## Must be obtained from current Silicon Numbering Table / ChipIN

- Institution/organization code
- Project/design code rules
- Process code
- Metal-stack code (4-metal vs 6-metal)
- Core-voltage/process-option code
- I/O-voltage code
- Device-option codes
- Packaging code, if present in Silicon Number form
- Any PI/project identifier required by C2S
- Whether TSCI already has an organization-specific code or prior Silicon Number

## Provider decisions still required

- 4-metal vs 6-metal
- exact 1.8 V / 3.3 V I/O/core library selection
- minimum/current supported die size for Shuttle IX
- package and pin count
- power/ground/ESD pad strategy
- seal-ring implementation
- whether SCL/ChipIN provides a reference digital pad ring or mandatory I/O kit

## Form submission rule

Do not send a completed Silicon Number Generation Form until every coded field has been taken from the **current Shuttle-IX Silicon Numbering Table** or confirmed by ChipIN/SCL.
