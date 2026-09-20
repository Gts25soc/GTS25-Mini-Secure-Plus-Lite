# B12 Provider Route & Migration Matrix

Status: non-binding preparation only. No provider terms, licence, payment or submission is authorized.

| Route | Public process/platform facts | Fit to B11 reference | Main migration work | Current gate |
|---|---|---|---|---|
| ChipIN/DLI sponsored | ChipIN provides Indian/overseas foundry MPW access for eligible startups/MSMEs; current C2S SCL shuttles use 180 nm, while DLI support may involve identified service providers/foundry access. | Funding/access fit can be excellent, but exact production process is not yet selected. | Obtain supported foundry/PDK first; remap standard cells/IO/PDN; rerun synthesis, STA, P&R and all provider signoff. | Confirm TSCI eligibility, fiscal coverage and provider/process. |
| IHP private-IP low-cost MPW | IHP SG13G2 130 nm; private-IP participation publicly stated at 20% below standard MPW pricing. | Closest technical match to the B11 IHP SG13G2 open-PDK reference. | Replace open early-access collateral with provider-authorized production/restricted collateral; rerun provider signoff and close any rule/pad/ESD deltas. | Obtain NDA, private-IP participation terms, PDK/signoff access, quote and run slot. |
| ChipFoundry chipIgnite | SKY130 open-source PDK / 130 nm SkyWater platform; base price publicly listed at USD 14,950. | Same broad node class but different foundry, cells, IO platform and design wrapper. | Port RTL into supported chipIgnite platform; remap/implement on SKY130, adopt IO/wrapper constraints, rerun platform signoff. | Confirm current shuttle, project/platform fit and commercial terms. |
| Tiny Tapeout | Public/open design program; current terms require Apache-2.0-compatible design/documentation licensing. | Technically possible only as a separate open derivative, not proprietary P1 baseline. | Separate clean open-source derivative and fresh governance/IP review. | BLOCKED unless founder approves public derivative. |

## Migration principle

The B11 GDS is evidence that the frozen RTL can reproducibly reach clean reference GDS on the pinned IHP open-PDK flow. It is **not** assumed to be directly submit-ready for any B12 provider. B13 must start from the selected provider's authorized PDK, IO/pad/seal/package rules, signoff decks and submission format.

## Route-selection information to request before deciding

1. Exact process/node and PDK revision.
2. Whether proprietary/private RTL and GDS remain confidential.
3. Required NDA and PDK licence.
4. Standard-cell, IO/pad, ESD, sealring and package requirements.
5. Required DRC/LVS/ERC/antenna/density decks and approved tools.
6. Minimum billable area and how the reference ~1 mm² die maps to billing.
7. MPW tape-in date and design-freeze milestones.
8. Complete price, deposit, taxes, shipping and optional service charges.
9. What happens if a shuttle is delayed/cancelled.
10. Exact deliverables received after fabrication and whether packaging is optional.

## Public sources checked 2026-09-18

- ChipIN MPW services: https://c2s.gov.in/MPW_Services.jsp
- DLI design infrastructure / MPW support: https://www.chips-dli.gov.in/DLI/EDANew
- IHP private/open-silicon MPW: https://dk.ihp-microelectronics.com/OpenSourceRequest.php
- IHP schedule/pricing: https://www.ihp-microelectronics.com/services/research-and-prototyping-service/mpw-prototyping-service/schedule-price-list
- IHP OpenPDK status: https://www.ihp-microelectronics.com/services/research-and-prototyping-service/fast-design-enablement/open-source-pdk
- chipIgnite FAQ: https://chipfoundry.io/faqs
- Tiny Tapeout terms: https://tinytapeout.com/terms/
