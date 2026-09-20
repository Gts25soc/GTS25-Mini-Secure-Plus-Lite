# B12A — GTS25-P1-MIN Lite → SCL 180 nm Migration Plan

## Goal

Port the already verified B11 functional RTL to the **authorized SCL 180 nm Shuttle-IX flow** while preserving functionality and regenerating every physical/signoff result under SCL rules.

## Phase S0 — onboarding
- obtain Silicon Number form + numbering table;
- confirm TSCI is accepted as a Shuttle-IX PI;
- obtain authorized SCL 180 nm PDK and tool-access instructions;
- choose 4-metal or 6-metal only after SCL guidance;
- obtain current package/die-size table.

## Phase S1 — collateral audit
- inventory SCL standard cells, Liberty corners, LEF/GDS/CDL/SPICE;
- identify IO/pad/ESD cells and seal-ring collateral;
- record PDK/version hashes or provider release IDs without committing restricted files;
- map required DRC/LVS/antenna/density/extraction tools/runsets.

## Phase S2 — logic remap
- preserve the five-file frozen RTL source set;
- synthesize gts25_p1_min_serial_top against SCL digital library;
- compare mapped cell count/area/timing to B11 reference;
- no RTL functional changes unless change control is opened.

## Phase S3 — top-level physical integration
- choose current-supported die size;
- insert SCL I/O/power/ground/ESD pads;
- insert Silicon Number + PCI block;
- implement seal ring tied to ground;
- establish PDN and top-metal pad connectivity;
- use 0.005 µm layout grid;
- set final chip origin to (0,0).

## Phase S4 — implementation/signoff
- floorplan / placement / CTS / routing;
- dummy fill;
- DRC with dummy fill;
- antenna with dummy fill;
- density;
- LVS;
- ERC if required by current SCL rules;
- extraction and provider-corner post-route STA;
- legal-device and legal-layer reports;
- stream-out logs.

## Phase S5 — initial submission
Target: **31 October 2026**.
Package:
- GDSII;
- Silicon Number/PCI evidence;
- DTSF;
- PIS;
- final DRC/density/antenna evidence available at initial submission level;
- legal-device/IP lists;
- stream-out log;
- checksum/hash manifest.

## Phase S6 — ChipIN verification closure
- receive verification report by scheduled 5 November;
- resolve every reported issue;
- rerun all affected signoff checks;
- freeze final fab-ready GDS by 16 November.

## Phase S7 — package/bonding
- finalize package GDS and bonding table by 18 November;
- confirm pin mapping, supplies and ESD;
- final human tapeout authorization remains mandatory before submission is treated as authorized.

## Hard rule

The clean IHP B11 GDS is **not** submitted to SCL. Only the functionally equivalent design reimplemented and signed off with authorized SCL 180 nm collateral may become the Shuttle-IX candidate.
