# HUB TOWN MAP - T1 / T2 / T3 (1 Dec 2026, ~22:50 CT, ART)

WORK_PLAN ART row: "town map layout for hub". (Its first half, the stale Chronicle sprite, was settled earlier:
the Lv2/Wall T1 string is HUD text, see HUB_CHRONICLE_TIER_THUMBS.md.)

## What shipped
web/icons/map/map_t1_512.png, map_t2_512.png, map_t3_512.png   (512x512, opaque)
web/icons/map/map_t1_256.png, map_t2_256.png, map_t3_256.png   (256x256, opaque)
web/icons/map/sheet_t1_t2_t3.png (side by side proof), verify.json
Source: renders/art/town_plan_t123/town_t{N}_top.png (the dressed plan view of the real shipped glbs, identical slots
per tier so only the buildings change). Generator: tools/art/townmap_hub.py.

## Checks
- Opaque 1.0 and std 0.055-0.08 on all six (asserted, fails loudly).
- BORDER: first pass left black corners (the ground is a disc). Caught on the contact sheet. Corners now filled with the
  ground colour sampled from the disc ring; asserted corner luminance > 0.15 (all ~0.53).
- LOOKED at the three side by side: T1 reads as muted thatch and turf, T2 and T3 as terracotta tile. Worst case = T2 vs T3
  at 256 px: the gap is building height and the hall/chapel mass, which a plan view flattens. The 512 is the one for a dashboard.

## Honest limits
- This is the representative art plan, NOT town.gd's own coordinates. It shows what each tier looks like, not where a
  given viewer's house stands. A real per-town map needs the game to export its layout (game build / hub, not art).
- Three building tiers exist; HUD has four tier words, so no fourth map.

## WIRING (not mine)
- HUB: show web/icons/map/map_t{tier}.png on the town panel; tier key mapping is the same as the chronicle thumbs (1-4 -> 1, 5-8 -> 2, 9-12 -> 3).
- Hub commit must also pick up web/icons/chronicle/, web/icons/buildings/ and the gear icons (still unpublished on main:web).
