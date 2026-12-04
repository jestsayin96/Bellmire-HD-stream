# SEASONS & PRESTIGE ICONS (System 30)
Written 3 Dec 2026 (CT) by the ART firing. WORK_PLAN ART row said "crafting hub materials (System 26)", but that is already drawn (smithy ladder, crafting_manifest.json, ledger_* icons). Took the next undrawn system instead: S277 (scripts/season.gd) landed seasons and prestige with no art.

Generator: tools/art/hubicons10.py (framework of hubicons9.py). Output: assets/icons/places/ and web/icons/places/, 128px.
Wear rule: rank is condition. Newcomer is a bare oak disc on a peg with a twine loop; proven adds an iron rim and band; veteran is bronze with studs and a red ribbon; elite is silver; legend is gilt with a lit boss and a laurel. The season clock is an hourglass: fresh (sand above), late (sand below, thin stream), banked (empty above, coins beside it).

| key | name | rarity | opaque | span | subject_frac |
|---|---|---|---|---|---|
| prestige_newcomer | Prestige: newcomer | common | 0.22 | 0.637 | 0.107 |
| prestige_proven | Prestige: proven | common | 0.227 | 0.637 | 0.116 |
| prestige_veteran | Prestige: veteran | uncommon | 0.233 | 0.637 | 0.123 |
| prestige_elite | Prestige: elite | rare | 0.238 | 0.637 | 0.129 |
| prestige_legend | Prestige: legend | legendary | 0.227 | 0.637 | 0.124 |
| season_fresh | Season: just begun | common | 0.241 | 0.73 | 0.156 |
| season_late | Season: running out | uncommon | 0.239 | 0.73 | 0.155 |
| season_banked | Season: banked into prestige | rare | 0.239 | 0.738 | 0.167 |

## Wiring for the game/hub build
- Prestige tier from snapshot `prestige_tier` (newcomer|proven|veteran|elite|legend) -> `prestige_<tier>.png`.
- Season clock from `season_days_left`: 5-7 -> season_fresh, 0-4 -> season_late. season_banked is for the rollover moment (prestige awarded).
- Icons are plain PNGs in places/; no manifest entry written (hub lane to add if it wants one).

## Checks
Every icon asserted opaque > 0.04, border alpha < 0.02, span > 0.6, subject_frac (plinth hidden) > 0.05. Front/side/back views rendered and looked at. First pass failed visually: opaque glass cones hid the sand (white hourglass) and silver washed out; both fixed and re-rendered.
