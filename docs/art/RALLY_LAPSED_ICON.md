# RALLY LAPSED ICON - the fifth rally state (hubicons29)

Written 5 Dec 2026 ~05:55 CT by the ART firing. Generator: `tools/art/hubicons29.py` (derived from hubicons5.py; primitives only, no external assets, no licence line).

## WHAT I CHECKED FOR FIRST
- WORK_PLAN ART row says "next building tier ladder": there is none. All 26 `town_*_t1..t3.glb` exist, every `*_TIER_MESHES` flag in town.gd is true, street dressing (awning/bench/produce/flower box/lantern/banner/carts) is done, and `house_trim` is a code-only sub-feature container (growth.gd:1234), not a mesh.
- Hub icon gap scan: app.js `paintRally()` statusMap has open / won / lost / lapsed, but `places/` carries rally_called, rally_fighting, rally_won, rally_lost only. LAPSED HAD NO PICTURE.

## The icon
`rally_lapsed` (places/, 128px, common rim). The clock ran out and nobody came to a head, so wear is NEGLECT, not damage (rule 2): banner faded and hanging limp on a leaning pole, shields unmarked and dusty (nobody fought), horn on the ground never blown, fire ring of stones holding cold ash, a sandglass on a stump run through.
Opaque 0.217, span 0.77, subject fraction (plinth hidden) 0.172, gate 0.05.

## Fit proof / checks
Front / side / back sheet `renders/art/hub29_icons/_views_front_side_back.png` looked at: banner, shields, horn, ash ring and sandglass all read from every side.
Blank and border asserted in the generator at 256 and 128, then both shipped PNGs (assets + web) re-opened with a raw PNG reader: 128x128, opaque 0.217, border alpha 0.
SAID PLAINLY: the banner reads pinkish-grey rather than clearly faded, and the sandglass is small at 128px; at dashboard distance the cold ash ring and unblown horn carry it.

## Wiring (hub build)
paintRally() currently shows NO rally icons at all. Suggested: status open -> places/rally_called (rally_fighting once hp < 100), won -> rally_won, lost -> rally_lost, lapsed -> rally_lapsed. Key = `icons/places/<key>.png`, page-constant keys only, never snapshot text.
