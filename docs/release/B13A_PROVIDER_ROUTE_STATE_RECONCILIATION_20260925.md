# GTS25 Lite B13A Provider Route State Reconciliation

**Date:** 2026-09-25
**Program:** GTS25-Mini-Secure-Plus-Lite
**Scope:** documentation / SSOT reconciliation only
**Execution authority changed:** NO
**Payment authority changed:** NO
**Provider/PDK licence accepted:** NO
**Tapeout submission authorized:** NO

## Purpose

B12A (SCL 180 nm Shuttle-IX onboarding) and B13 (final production tapeout preparation) were both created from the B12 provider/legal/commercial lineage, but B13 did not contain the later B12A onboarding commits.

This reconciliation joins those two non-conflicting histories and updates stale execution/route SSOT to the state verified as of 2026-09-25.

It does **not** complete B12 and does **not** start B13 production execution.

## Lineage reconciled

The source branches were:

- B11 release lineage:
  - `b11/pre-provider-release-candidate-20260918`
  - tip: `9bb1e1b42238d363cdd88020db50142500086e18`
  - validated engineering release head remains `4baf4617e8209adf5f977a67f769a001b1e9edf0`
- B12 provider/legal/commercial gate:
  - `b12/provider-legal-commercial-gate-20260918`
  - tip: `3faa392d70318ac4f727e856da57915e8e424b07`
- B12A SCL180 Shuttle-IX onboarding:
  - `b12a/scl180-shuttle-ix-onboarding-20260920`
  - tip: `ceeead05e285c8d89d33820660c075ca484ebb82`
- B13 production preparation:
  - `b13/final-production-tapeout-preparation-20260920`
  - tip/baseline: `bacfcaf59043fd801bdbef3d85719ad595b6086d`

The reconciliation branch is based on B13 and includes B12A by a normal Git merge. Historical B12/B12A/B13 branches remain unchanged.

## Verified engineering state

B01 through B11 are completed engineering gates.

The frozen reference design remains:

- top: `gts25_p1_min_serial_top`
- reference flow: IHP SG13G2 open/reference engineering flow
- normalized final reference GDS:
  `d97b3fae8e44dd8f32cd71733e7ab7fecab810e5f873cdb943886b44c358aeca`
- reference KLayout DRC errors: 0
- reference antenna errors: 0
- reference density errors: 0
- reference LVS: `UNIQUE_MATCH`

These values remain **reference/open-PDK evidence only**, not SCL/IHP production-foundry signoff.

## B12 remains a human/legal/commercial gate

The following remain false/unresolved:

- provider selected;
- production/restricted PDK access authorized;
- provider NDA accepted by authorized human;
- PDK licence accepted;
- written slot/quote approved;
- company payment/sponsorship authority;
- final tapeout submitter authority;
- final tapeout authorization.

Therefore B13 production execution remains blocked.

## ChipIN Shuttle-IX state

The official public Shuttle-IX page states:

- announcement: 2026-09-16;
- Silicon Number request deadline: 2026-09-24;
- initial design submission: 2026-10-31;
- final fab-ready GDS: 2026-11-16;
- package GDS/bonding table: 2026-11-18;
- planned SCL fabrication: January 2027.

Public reference:

`https://c2s.gov.in/MPW-IX_through_ChipIN.jsp`

The repo records non-binding outreach sent on 2026-09-20, before the deadline.

However, the B12A evidence also records:

- attachments sent: false;
- no completed `Silicon_Number_Generation_Form` submission evidence;
- no verified Silicon Number;
- no verified Shuttle-IX slot;
- no verified ChipIN participation acceptance.

Therefore as of 2026-09-25 the Shuttle-IX route is:

`AT_RISK_DEADLINE_PASSED_WAITING_CHIPIN`

This does **not** mean the route is definitively rejected. It means the repository cannot claim the deadline requirement was completed and must wait for provider confirmation, an exception, or another eligible shuttle.

## IHP private route state

The non-binding private-IP RFQ was sent on 2026-09-20.

The recorded automatic reply states the named IHP contact has no email access until 2026-09-29.

No quote, private-IP licence, production PDK, slot, payment obligation or tape-in commitment is recorded.

The IHP route therefore remains:

`SENT_WAITING_PROVIDER_RESPONSE`

## ChipFoundry fallback

A non-binding fallback RFQ is prepared but not sent in the current evidence.

No price, reservation, deposit or shuttle commitment is authorized by this reconciliation.

Any current schedule/price must be re-confirmed immediately before a future human decision.

## TAPEOUT_EXECUTION reconciliation

The old `TAPEOUT_EXECUTION.yaml` still described early P1-MIN definition/area-fit work as active or pending.

That state is obsolete because B01-B11 completed:

- dependency/top freeze;
- RTL hardening;
- verification;
- synthesis and area evidence;
- STA;
- floorplan/place/CTS;
- route/layout checks;
- reproducibility;
- provenance/SBOM;
- pre-provider release candidate.

The current stage is therefore updated to:

`STAGE_3_PROVIDER_GATE_AND_MIGRATION_PREPARATION`

The engineering design remains frozen while provider-specific inputs are unresolved.

## Safe next actions

Safe actions that do not cross B12 authority are:

1. retrieve and record any provider response from the authorized sender mailbox;
2. prepare a non-binding status/exception follow-up for human sending if required;
3. compare written provider terms without accepting them;
4. populate the B13 migration gap only after exact provider/PDK inputs are received and authorized;
5. keep the B11 source/design frozen;
6. keep all provider-specific production checks blocked until B12 exits.

## Hard stops

Do not:

- claim a Shuttle-IX slot;
- claim ChipIN eligibility/acceptance without written confirmation;
- accept NDA or PDK terms autonomously;
- access/use restricted production PDK collateral without authorization;
- make payment/deposit/reservation;
- disclose proprietary RTL/GDS outside authorized confidentiality scope;
- run or claim provider production signoff from open/reference evidence;
- submit GDS/OASIS to any provider;
- claim tapeout accepted.

## Exit condition

This reconciliation batch is complete when:

- both B12A and B13 lineages are present on one controlled branch;
- all affected YAML files parse;
- stale early engineering actions are reconciled to B01-B11 evidence;
- B12 remains human-gated;
- B13 remains blocked;
- all authorization booleans remain false;
- no historical provider/tapeout branch is mutated.
