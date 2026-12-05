# BUILDING WORLD-BOUNDS AUDIT + BATHHOUSE SIGNATURE (art lane, 30 Nov 2026, ~05:00 CST)

## What was checked first
My first audit read glTF accessor min/max. That ignores node transforms, so every modular-kit mesh read 2-3 m wide
(bathhouse_t1 "2.26 m" against the real 6.3 m). It was thrown away. The real audit imports each GLB into headless Blender
and measures WORLD bounds (`tools/art/_glb_worldbounds.py`, output `renders/art/_worldbounds.json`).

## Result (all 68 town_*.glb)
- Every tiered mesh stands on z=0 (within 0.05 m) EXCEPT the four old single-tier specials `town_stables/guild/bathhouse/mage_tower.glb`,
  which sit 3.5-4.1 m BELOW ground (Y-up assumption). No script in scripts/*.gd references them. Superseded by the `_t1/_t2/_t3` ladders. Safe to delete.
- Tallest: town_hall_t3 22.4 m, windmill_t3 17.1, mage_tower_t2/t3 16.2 (spire included). t1->t2 mage jump is 9.5 -> 16.2 m.
- guild_t1 and bathhouse_t1 share one shell (6.26x9.56x6.35); they differed only by crates.

| mesh | W x D x H (m) | floor z | note |
|---|---|---|---|
| town_barracks_t1.glb | 7.54x5.5x6.21 | 0.0 |  |
| town_barracks_t2.glb | 14.39x10.12x11.16 | 0.0 |  |
| town_barracks_t3.glb | 17.18x12.45x11.34 | 0.0 |  |
| town_bathhouse.glb | 8.02x9.41x10.93 | -4.01 | BURIED 4.01 m - old Y-up build, SUPERSEDED, unreferenced |
| town_bathhouse_t1.glb | 6.26x9.56x6.35 | -0.05 |  |
| town_bathhouse_t2.glb | 8.25x9.68x8.06 | -0.05 |  |
| town_bathhouse_t3.glb | 8.25x9.68x8.06 | -0.05 |  |
| town_chapel_t1.glb | 9.65x8.51x7.07 | -0.0 |  |
| town_chapel_t2.glb | 9.95x17.83x13.03 | -0.0 |  |
| town_chapel_t3.glb | 9.95x19.59x19.29 | -0.01 | tallest class |
| town_granary_t1.glb | 8.19x6.11x6.33 | -0.0 |  |
| town_granary_t2.glb | 8.25x9.68x8.96 | 0.0 |  |
| town_granary_t3.glb | 8.25x9.68x12.09 | 0.0 |  |
| town_guild.glb | 6.36x9.66x9.22 | -3.55 | BURIED 3.55 m - old Y-up build, SUPERSEDED, unreferenced |
| town_guild_t1.glb | 6.26x9.56x6.35 | -0.05 |  |
| town_guild_t2.glb | 8.25x9.68x11.19 | -0.05 |  |
| town_guild_t3.glb | 8.25x9.93x11.19 | -0.05 |  |
| town_hall_t1.glb | 5.48x6.96x5.46 | 0.0 |  |
| town_hall_t2.glb | 8.25x11.05x11.34 | 0.0 |  |
| town_hall_t3.glb | 13.8x15.71x22.41 | 0.0 | tallest class |
| town_house_a_t1.glb | 6.84x8.15x4.36 | 0.0 |  |
| town_house_a_t2.glb | 8.25x9.68x7.17 | 0.0 |  |
| town_house_a_t3.glb | 8.25x9.68x11.14 | 0.0 |  |
| town_house_b_t1.glb | 5.24x7.33x4.66 | 0.0 |  |
| town_house_b_t2.glb | 5.51x7.59x9.23 | 0.0 |  |
| town_house_b_t3.glb | 5.51x7.59x13.09 | 0.0 |  |
| town_house_c_t1.glb | 7.04x8.15x4.71 | 0.0 |  |
| town_house_c_t2.glb | 9.95x10.33x8.71 | 0.0 |  |
| town_house_c_t3.glb | 9.95x10.33x12.25 | 0.0 |  |
| town_house_d_t1.glb | 6.44x10.55x4.71 | 0.0 |  |
| town_house_d_t2.glb | 8.25x11.85x8.07 | 0.0 |  |
| town_house_d_t3.glb | 8.25x11.85x11.14 | 0.0 |  |
| town_inn_t1.glb | 7.59x7.14x6.32 | 0.0 |  |
| town_inn_t2.glb | 13.39x9.99x11.16 | 0.0 |  |
| town_inn_t3.glb | 15.32x12.16x11.16 | 0.0 |  |
| town_mage_tower.glb | 5.02x11.04x7.95 | -1.91 | BURIED 1.91 m - old Y-up build, SUPERSEDED, unreferenced |
| town_mage_tower_t1.glb | 6.26x7.56x9.47 | -0.05 |  |
| town_mage_tower_t2.glb | 6.75x6.75x16.21 | -0.05 | tallest class |
| town_mage_tower_t3.glb | 9.95x8.45x16.21 | -0.05 | tallest class |
| town_market_t1.glb | 4.2x2.96x2.31 | -0.01 |  |
| town_market_t2.glb | 6.7x3.76x2.36 | -0.0 |  |
| town_market_t3.glb | 10.5x6.62x2.99 | -0.0 |  |
| town_market_t4.glb | 14.73x9.3x4.36 | -0.01 |  |
| town_mine_t1.glb | 4.02x3.62x3.96 | -0.01 |  |
| town_mine_t2.glb | 10.96x4.9x4.25 | -0.0 |  |
| town_mine_t3.glb | 12.36x5.4x8.69 | -0.0 |  |
| town_sawmill_t1.glb | 8.19x9.87x6.32 | -0.0 |  |
| town_sawmill_t2.glb | 9.62x9.73x8.01 | -0.0 |  |
| town_sawmill_t3.glb | 9.62x13.73x8.02 | -0.01 |  |
| town_stables.glb | 9.48x9.84x10.91 | -4.05 | BURIED 4.05 m - old Y-up build, SUPERSEDED, unreferenced |
| town_stables_t1.glb | 8.26x8.34x3.54 | -0.05 |  |
| town_stables_t2.glb | 9.95x10.33x9.17 | -0.05 |  |
| town_stables_t3.glb | 10.83x12.08x9.17 | -0.05 |  |
| town_wall_t1.glb | 1.0x1.0x0.98 | -0.5 |  |
| town_wall_t2.glb | 1.0x1.0x0.95 | -0.5 |  |
| town_wall_t3.glb | 1.0x1.0x1.0 | -0.5 |  |
| town_watermill_t1.glb | 5.67x6.16x3.92 | 0.0 |  |
| town_watermill_t2.glb | 8.25x9.68x8.01 | -0.0 |  |
| town_watermill_t3.glb | 8.25x9.68x12.09 | 0.0 |  |
| town_well_t1.glb | 1.54x1.89x1.72 | -0.26 |  |
| town_well_t2.glb | 2.09x2.09x2.42 | -0.3 |  |
| town_well_t3.glb | 2.52x2.52x1.64 | 0.0 |  |
| town_windmill_t1.glb | 5.4x5.24x4.52 | -0.0 |  |
| town_windmill_t2.glb | 5.07x5.07x11.69 | -0.0 |  |
| town_windmill_t3.glb | 5.65x5.43x17.11 | 0.0 | tallest class |
| town_workshop_t1.glb | 6.34x6.1x4.98 | 0.0 |  |
| town_workshop_t2.glb | 9.13x12.74x7.32 | -0.0 |  |
| town_workshop_t3.glb | 9.95x14.13x13.2 | 0.0 |  |

## Bathhouse signature (fix for the shared shell)
`specialtiergen.py` gained `tub()`. Bathhouse: t1 one small patched wooden tub; t2 two tubs plus a second chimney (furnace stack);
t3 three stone-lined basins. Water surface uses MI_WindowGlass. All tubs sit inside the plot (max x 4.0 / 4.12 / 4.17 m vs plot half 4.01; the
8.25 m roof overhang was already there). Re-rendered front/side/back/hero x3 + side-by-side; every render asserted non-blank, border==0, >6% of frame.
Looked at the side-by-side and t3 hero: upright, front toward camera. HONEST VERDICT: the tubs are small and the roof overhang hides them from the
front, so at game camera the bathhouse still reads close to the guild. A taller signature (steam vent, bathhouse sign-board, lean-to boiler) is the next step.

## Wiring (game build)
Nothing new. town_bathhouse_t1/t2/t3.glb were re-exported in place, same names and door markers.
