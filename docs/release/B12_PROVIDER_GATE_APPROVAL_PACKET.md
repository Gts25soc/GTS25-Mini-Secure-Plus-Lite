# B12 Provider / Legal / Commercial Approval Packet

## Objective

Move GTS25-P1-MIN Lite from the completed B11 pre-provider engineering release candidate into an authorized fabrication route, without accepting legal terms, spending money, disclosing restricted IP, or submitting a tapeout before human approval.

## Current verified truth

- B00-B11 engineering execution is complete.
- Canonical B11 validated release head: `4baf4617e8209adf5f977a67f769a001b1e9edf0`.
- B11 exact-head GitHub Actions run: `35337902829` — PASS.
- Exact-head B02/B05/B06/B07/B08/B09/B10/B11 workflows: PASS.
- Final normalized reference GDS SHA-256: `d97b3fae8e44dd8f32cd71733e7ab7fecab810e5f873cdb943886b44c358aeca`.
- Reference KLayout density / DRC / antenna errors: 0 / 0 / 0.
- Reference LVS: unique match.
- This is reference/open-PDK evidence, not production-foundry signoff and not a tapeout authorization.
- GitHub artifact retention was quota-blocked but non-gating; exact-head logs, manifests and deterministic regeneration remain the evidence.

## Provider routes to pursue

### 1. ChipIN / DLI sponsored route — first priority

Use this route first if TSCI can obtain eligible startup/MSME support with MPW/fabrication liabilities covered before they become payable. ChipIN publicly provides centralized design/fab/MPW access and DLI provides design-infrastructure/MPW support to eligible Indian startups/MSMEs.

Before calling this a zero-company-cash route, obtain written confirmation of eligibility, scope of support, who pays the fabrication/provider invoices, and whether any reimbursement requires TSCI to pre-pay.

### 2. IHP private-IP low-cost MPW — parallel RFQ

IHP publicly states that private-IP participation in its low-cost MPW program is available at 20% below standard MPW pricing. IHP's published 2026 standard SG13G2 price is EUR 7,300/mm2. The exact private-IP quote, minimum billable area, next eligible run, restricted/commercial PDK, signoff deck, NDA and participation terms must be requested in writing.

The B11 open-PDK GDS is reference evidence only. The final B13 flow must be rerun using the provider-authorized production/restricted collateral required by IHP.

### 3. ChipFoundry chipIgnite — commercial fallback

ChipFoundry publicly lists USD 14,950 base pricing per chipIgnite tapeout. It can remain the schedule-controlled fallback if TSCI accepts its platform/IO/migration constraints and commercial terms. Current shuttle availability and payment milestones must be reconfirmed before reservation.

### Blocked: proprietary P1 through Tiny Tapeout

Do not submit proprietary P1 to Tiny Tapeout. Its current terms require submitted designs/documentation to use Apache-2.0-compatible licensing, conflicting with TSCI's frozen private-by-default foreground-IP policy. A separate open derivative would require explicit founder approval.

## Proposed B12 action

Authorize only the following non-binding work initially:

1. Request written eligibility/support details from ChipIN/DLI.
2. Request a private-IP MPW RFQ and NDA/PDK-access package from IHP.
3. Request current shuttle/quote/platform constraints from ChipFoundry as fallback.
4. Compare legal, technical, schedule and cost terms.
5. Prepare the selected provider migration/signoff gap list for B13.

No NDA acceptance, licence acceptance, reservation, purchase order, payment, public RTL release or tapeout submission is authorized by this packet.

## Main risks

- Production/restricted PDK rules can differ from the open-PDK reference flow, requiring physical rework.
- Provider terms may affect IP, confidentiality, publication, export-control or jurisdiction obligations.
- Minimum billable area and MPW slot terms may change actual cost materially.
- Package/pad/ESD/sealring requirements may force top-level changes.
- Missing a tape-in deadline can move the program to a later shuttle.
- A sponsored route is not truly zero-company-cash if TSCI must pre-pay and wait for reimbursement.

## Rollback / stop path

Until an authorized signatory accepts terms or an authorized approver commits funds, B12 can be stopped with no fabrication commitment. Keep the B11 release frozen, preserve its hashes/evidence, and do not advance B13.

## Evidence available

- B11 exact-head CI PASS and release identity.
- B09 reproducible RTL-to-GDS evidence.
- B10 CycloneDX 1.7 SBOM, provenance and licence inventory.
- Reference GDS identities and physical verification evidence.
- Frozen five-file P1-MIN RTL source set.
- Provider handoff checklist and known-limitations document.

## Evidence still missing

- Selected provider/foundry.
- NDA and licence terms.
- Authorized production/restricted PDK and exact revision.
- Provider signoff deck/rule versions.
- Written MPW/wafer quote and minimum billable area.
- Confirmed slot/tape-in deadline.
- Package/pad/bonding constraints required for submission.
- Funding/payment authorization.
- Named company signatory and final tapeout submitter.

## Decision tracker

- DONE: B00-B11 engineering and pre-provider release candidate.
- DONE: B12 route research and non-binding preparation.
- BLOCKED: legal/licence acceptance.
- BLOCKED: production/restricted PDK access.
- BLOCKED: commercial commitment/payment.
- BLOCKED: B13 production signoff and tapeout submission.
- NEXT: founder authorizes non-binding provider outreach/RFQs and identifies which route(s) may receive TSCI technical package information under approved confidentiality controls.

## Approval requested

Approve B12 **non-binding provider outreach and RFQ preparation** for ChipIN/DLI + IHP in parallel, with ChipFoundry retained as fallback. This approval does **not** authorize signing, accepting PDK/NDA terms, paying, reserving a slot, releasing proprietary RTL, or submitting the tapeout.
