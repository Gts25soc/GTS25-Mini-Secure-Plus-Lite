# B13 Production Migration & Tapeout Checklist

B13 is **prepared but blocked**. Do not execute production implementation or submit anything until B12 has selected and authorized a provider route.

## 1. Provider input freeze
- [ ] Provider/foundry selected
- [ ] NDA accepted by authorized TSCI signatory
- [ ] PDK licence accepted by authorized TSCI signatory
- [ ] Exact production/restricted PDK revision recorded
- [ ] DRC/LVS/ERC/antenna/density/extraction deck versions recorded
- [ ] Approved EDA/tool versions recorded
- [ ] Standard-cell + IO/pad + ESD + sealring collateral identified
- [ ] Submission format/layer map recorded
- [ ] Package/bare-die and bonding-table requirements recorded
- [ ] Shuttle/slot and all deadlines recorded
- [ ] Quote/funding/payment authorization recorded

## 2. Gap analysis from B11
- [ ] Compare process layers and design rules
- [ ] Compare standard-cell libraries
- [ ] Compare IO/pad ring and ESD rules
- [ ] Compare power-grid rules and voltage domains
- [ ] Compare clock/reset requirements
- [ ] Compare sealring/dicing/keepout requirements
- [ ] Compare minimum die/reticle/billable area
- [ ] Compare package/bonding constraints
- [ ] Compare accepted stream-out format and hierarchy
- [ ] Document every required RTL/top-level/physical change

## 3. RTL / logical requalification
- [ ] Preserve frozen functional intent
- [ ] Re-run B01-B04 regression on migrated top
- [ ] Re-run structural/lint/formal gates
- [ ] Re-run synthesis with provider libraries
- [ ] Re-run provider-corner STA
- [ ] Record all waivers explicitly

## 4. Provider physical implementation
- [ ] Floorplan on provider rules
- [ ] IO/pad ring finalized
- [ ] PDN finalized
- [ ] Placement clean
- [ ] CTS clean
- [ ] Routing clean
- [ ] Post-route timing clean
- [ ] Density clean
- [ ] Antenna clean
- [ ] ERC clean
- [ ] DRC clean
- [ ] LVS unique match / provider-accepted equivalent
- [ ] Extraction and final timing complete

## 5. Submission freeze
- [ ] Final GDS/OASIS generated
- [ ] Final database SHA-256 recorded
- [ ] Submission manifest generated
- [ ] Package GDS/bonding table supplied if required
- [ ] Provider checklist complete
- [ ] Known limitations/waivers complete
- [ ] Legal/commercial terms still valid
- [ ] Final TSCI tapeout authorization signed/recorded

## 6. Submission
- [ ] Submit only after explicit human authorization
- [ ] Capture upload/submission timestamp
- [ ] Capture provider submission/reference number
- [ ] Capture provider verification feedback
- [ ] Resolve any rejection/verification issue
- [ ] Record final acceptance

## Current route-specific notes

### ChipIN Shuttle IX
Publicly announced for SCL 180 nm fabrication in January 2027. The published timeline requires participating institutions to request a Silicon Number by **24 September 2026**, initial design by **31 October 2026**, final fab-ready GDS by **16 November 2026**, package GDS/bonding table by **18 November 2026**, and ChipIN submission to SCL by **30 November 2026**. TSCI eligibility/participating-institution status is not yet confirmed.

### IHP SG13G2
Technically closest to the B11 reference flow. Current public IHP material says selected runs may allow a 0.8 mm² minimum, while other SG13G2 runs can require a larger minimum area (the public table lists 10 mm² for certain non-priority/minimum-area cases). Therefore **do not assume 0.8 mm² applies to TSCI until IHP quotes the specific run**.

### ChipFoundry chipIgnite
Commercial fallback using the SKY130/SkyWater platform. This requires a real platform migration, not direct reuse of the IHP reference GDS.

## Done when
B13 is complete only after provider-required production checks pass, the final submission database is frozen and hashed, TSCI gives explicit tapeout authorization, the design is submitted, and the provider records acceptance.
