# IHP SG13G2 reference-only filler override

This directory contains one narrowly scoped reference-flow override derived from
IHP-Open-PDK revision `5e6d592e4002946a4616f798c357f0f3c06cf3b6`.

Upstream path:
`ihp-sg13g2/libs.tech/klayout/tech/macros/sg13g2_filler_ActGatP.lym`

Upstream SHA-256:
`ea36de0e0485bc876481a35a0ebae5039d8d47272e52f7b3488b7b1984278d11`

B08 override SHA-256:
`7e36a1110606f3dbd40e8df115e2ece6621ca39bfa127ef2a98d7f072a5f1b1f`

Change: `gp_spacing_v = gp_length + 1.1` becomes
`gp_spacing_v = gp_length + 0.9`.

Rationale: with the IHP seal ring and otherwise-unmodified filler flow, P1-MIN
reached 14.34% global GatPoly density against the 15% reference rule. The 0.9 um
filler gap remains above the IHP GFil.c minimum of 0.8 um. B08 accepts this
override only when the final GDS has zero IHP KLayout density, DRC, and antenna
errors and still matches the logical netlist uniquely by LVS.

License: IHP-Open-PDK is Apache-2.0; the full Apache-2.0 text is included as LICENSE.
