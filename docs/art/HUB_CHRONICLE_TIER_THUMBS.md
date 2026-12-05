# HUB CHRONICLE TIER THUMBS (1 Dec 2026, ~20:00 CT, ART)

WORK_PLAN asked for a "Chronicle sprite that updates per tier, not stuck at Lv2/Wall T1".
FINDING: the stale "LV 2 - WALL T1 - A WELL, A FEW ROOFS" is HUD TEXT in the game build,
not a sprite. It is not an art asset and not in my lane. What art CAN supply is the picture
the Chronicle should sit beside: one real town vignette per building tier.

## What shipped
web/icons/chronicle/town_t1.png, town_t2.png, town_t3.png   (320x160, opaque)
web/icons/chronicle/town_t1_sm.png ... town_t3_sm.png        (128x64, opaque)
Source: the dressed three-tier town plan renders (renders/art/town_plan_t123/town_t{N}_tq.png),
cropped to the town centre (60% width, 2:1) and box-filtered down. Tier 1 = patched thatch and
timber, tier 2 = terracotta tile on stone feet, tier 3 = larger tiled houses with a tower.
Side-by-side proof: renders/art/chronicle_tiers/sheet_t1_t2_t3.png. Generator: tools/art/chronicle_thumbs.py.

## Checks
- every PNG asserted opaque (>99%) and not flat (std > 0.03); verify.json beside the PNGs
- all six: opaque 1.0, std ~0.22. First crop (50% wider) had black ellipse corners and
  buildings too small at 128 px; re-cropped tighter and looked again before keeping.
- Border: these are full-frame ground scenes, so "border clear" does not apply; the
  frame edge is ground, no black corners in the kept crop.
- LOOKED at the three side by side: tier wear reads at 320 px. At 128 px the T2/T3 gap is
  roof size and count; T1 vs T2 is the roof colour. Worst case = T2 vs T3 small.

## WIRING (not mine)
- HUB: show web/icons/chronicle/town_t{tier}.png next to the Chronicle/tier block. app.js
  already maps town level -> tier key (1-4 -> 1, 5-8 -> 2, 9-12 -> 3).
- HUD/GAME BUILD: the stale Lv2/Wall T1 banner string must be refreshed after show_level()
  (see TOWN_PROGRESSION_PROOF_ART_READ.md). Only three building tiers exist; the HUD's four
  tier words (Hamlet/Village/Town/City) have no fourth town picture.
- HUB commit must also pick up web/icons/buildings/ (46 PNGs, still unpublished on main:web).
