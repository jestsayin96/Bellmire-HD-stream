# TOWN_ECONOMY.md — Bellmire HD gold economy & town-upgrade rules

Owner: Mr. E · Designed by SV (Claude Opus 4.7) on 5 Dec 2026 ~21:55 CT
during live conversation. Mr. E's standing directive: grindy game, no
hand-outs, viewers feel each milestone is earned. References: WoW
(1,000g mount at level 40 = huge), Star Citizen (UEC curve across
hundreds of hours).

Status: DESIGN LOCKED by Mr. E on 5 Dec 2026. TL implements after the
playtest-V2 verdict lands and we're back out of monitoring mode.

---

## Starting state (the launch wipe writes these)

| Thing | Value | Source |
|---|---|---|
| Town treasury | **0 gold** | Mr. E ("poor town next to a dungeon") |
| Town name | **"Bellmire"** | Mr. E ("literally the name of the game") |
| Hero starter gold on `!enlist` | **3 gold** | Mr. E ("3-4 gold starting off") |
| Town level | 1 (a crossing) | engine default |
| Day | 1, phase Day, weather Clear | engine default |
| Renown | 0 | engine default |

Note: the engine today initializes `treasury := 400` and `town_name := "a crossing"`.
The launch wipe (STREAM_READY.md T-2h) sets treasury to 0 and town_name to "Bellmire"
via Supabase UPDATE. The engine code SHOULD also be changed so a cold-boot (no save
file) matches these values — TL task after playtest verdict.

---

## Town upgrade — hybrid gate (score + gold)

Today's engine (economy.gd L70-135) upgrades purely on SCORE:

```
town_score() = population() * 3 + renown * 2
```

...where `population()` counts only NPC trades (SOULS list), not viewer heroes.
Thresholds live in `const TOWN_LEVELS` (L78-93) as `{at, name}` rows. Comment
at L70: "Earned by holding people and being worth talking about; GOLD LEFT OUT
ON PURPOSE."

Mr. E's directive reverses that last clause: gold MUST matter for growth or
viewers won't feel each tier was earned. New rule:

**A tier rise fires only when BOTH are true:**
1. `town_score() >= TOWN_LEVELS[next].at` (the existing gate — unchanged)
2. `treasury >= UPGRADE_COSTS[next]` (the new gate)

When both hit, the upgrade EVENT fires:
- Treasury deducts the cost (`economy.treasury -= UPGRADE_COSTS[next]`)
- `town_tiers.changes(a, b)` runs (already exists, S171) — mesh swap, Chronicle crier line, feed row
- Snapshot publisher sees the new `town_level` on its next 15 s tick
- BellmireBro posts a chat line (optional, TL decides — "📜 Bellmire has risen to a village. The treasury paid 3,500 gold to the masons.")

When the score gate is met but gold isn't, the hub shows a "ready to grow"
state: "Bellmire can rise to a village — treasury needs 3,500 gold (currently
has 1,840)." That tells viewers what to work toward.

Score can still make the town FALL BACK (existing behaviour — if NPCs die or
renown drops, score can drop below the current-tier `at`). A treasury drain
from a disaster does NOT demote the town — only loss of pop/renown does.

---

## UPGRADE_COSTS schedule (gold)

| From → To | Tier name | Gold cost | Rationale |
|---|---|---|---|
| 1 → 2 | a hamlet | **500** | first milestone, teaches viewers treasury matters |
| 2 → 3 | a guild post | **1,500** | guild hall needs timber + stone |
| 3 → 4 | a village | **3,500** | houses, wells, a square |
| 4 → 5 | a market-day town | **7,500** | market hall, scales, weights |
| 5 → 6 | a chapel town | **15,000** | stone chapel is a serious build |
| 6 → 7 | a crafters' row | **30,000** | smithies, kilns, mills all at once |
| 7 → 8 | a garrison town | **60,000** | barracks + armoury |
| 8 → 9 | a market town | **110,000** | trade hall, counting house |
| 9 → 10 | a walled heart | **200,000** | inner wall ring |
| 10 → 11 | a walled town | **350,000** | outer wall |
| 11 → 12 | a city in all but charter | **600,000** | keep, gates, mint |

Multiplier ~2x per tier. Total gold needed to reach tier 12 from tier 1 =
**1,382,000 gold** (sum of the column). At the playtest's synthetic farm rate
(~543 g/day) that's 2,546 game-days (~64 wall-hours continuous). Real viewers
earn much slower (tiny fraction of the hero count), so this comfortably spans
many months of casual streaming — which is the grindy arc Mr. E asked for.

Curve tuning: easier to loosen than tighten later. If viewers hit tier 3 in
the first stream and are visibly bored waiting for tier 4, we halve the top
half. If tier 2 takes a month and feels punishing, we scale the bottom half
down. Mr. E's standing call: if in doubt, more grind.

---

## Supporting economics (unchanged from engine)

These already exist and we're NOT changing them — listed here so the grindy
economy is readable in one place:

- `BASE_PRICE` (economy.gd L12): food 4g · wood 5g · stone 7g · ore 11g · gear 38g · potion 26g
- `WORK_BONUS = 2` · `WORK_DC = 10` · `WORK_MEAN = 0.85` — produce-beat math
- `DIS_SPECS` (L39-54) — disaster costs eat into treasury (volcano -120g, meteor rebuild -260g, etc.). Disasters start at `DIS_MIN_LEVEL = 2` and `DIS_MIN_DAY = 6`.
- `DICE_MAX_PER_LEVEL = 25` — "a crossing stakes 25g at most; a city in all but charter 300g" (dice/betting cap scales with tier, so treasury growth feeds betting pool size)
- `SHOP_MAX_LEVEL = 4` — smithy stock rarity cap scales with tier
- `REPAIR_BASE = 40` · `REPAIR_MULT = [0, 1, 2, 4, 8, 15]` — hero repair cost scales with item tier (a legendary repair = 600g, drains viewer purses)

These create natural gold sinks (repair, dice house cut 10%, disaster
recovery) that slow treasury accumulation and make the upgrade thresholds
feel heavier.

---

## Implementation notes for TL

1. **New const in economy.gd** (near TOWN_LEVELS):
   ```gdscript
   const UPGRADE_COSTS := [0, 500, 1500, 3500, 7500, 15000, 30000, 60000,
                           110000, 200000, 350000, 600000]
   ```
   (Index-aligned with TOWN_LEVELS; UPGRADE_COSTS[0] = 0 placeholder.)

2. **Change `level_for(score)` to `level_for(score, treasury)`** — require both
   thresholds. Call sites in town.gd / growth.gd / wherever the daily tier
   check runs, pass the current treasury. On a tier rise, deduct:
   ```gdscript
   treasury -= UPGRADE_COSTS[new_level - 1]
   ```

3. **Expose "ready to grow but can't afford" to snapshot.** Add a field to
   `SnapshotPublisher.build_payload()`:
   ```gdscript
   "next_tier_gold_needed": max(0, UPGRADE_COSTS[town_level] - treasury)
   # 0 when at max tier OR already affordable
   ```
   Hub reads this and renders the "Bellmire can rise... needs N gold" banner.

4. **Change engine defaults** so a cold-boot matches the launch wipe:
   - `economy.gd` L15: `var treasury := 400` → `var treasury := 0`
   - `economy.gd` L96: `var town_name := "a crossing"` → `var town_name := "Bellmire"`
     (Or keep "a crossing" for grammatical slots but render the display name as
     "Bellmire" at the hub layer — TL picks whichever is less invasive.)

5. **Hero starter gold = 3**: in `roster.gd` `fresh()` (L280), ensure the
   returned hero dict carries `"gold": 3`. Grep for existing gold initialization
   first — if already set to some other number, change to 3.

6. **No downgrade on treasury drain.** The tier rise requires treasury; the
   tier HOLDING does not. A disaster that empties the treasury does not demote
   the town. Code review: find where `level_for()` is called daily; make
   sure the daily check uses the EXISTING tier as a floor when treasury is
   below the cost it took to get here.

7. **Chronicle / BellmireBro posts.** `town_tiers.changes()` already produces
   the feed row for the tier rise. Verify the crier line mentions the cost
   paid ("the treasury paid 3,500 gold") — that's what makes viewers feel
   their grind mattered.

---

## Open questions (for a later Mr. E ping, not now)

- Should the chatbot post a town-level celebration (free text, no bits) in
  jestsayin96's own chat when Bellmire rises a tier? If yes, needs a line in
  `data/commands.json` + wiring.
- Should viewers be able to DONATE gold personally to the treasury (e.g.
  `!donate 50`)? Would speed up tier rises for coordinated viewer events.
  Pro: viewer agency; Con: whales skip the grind.
- Renown has no upper bound visible in the current code. At tier 12 renown
  must be at least ~560 (from `at=1140 - population*3` with max NPC pop ~190).
  If renown is easy to farm, tier 12 could feel light even with the gold
  gate. Monitor in a long test run.

---

## Hard rules this doc does NOT override

- The hard rules in WORK_PLAN.md stand.
- Scope decisions (what the game IS) still require Mr. E.
- This design doc is a GOLD/TIER rebalance, not a new feature. If TL's
  implementation grows into something structurally new (a brand-new system,
  a new Supabase table), that gets Mr. E's sign-off first.

---

End of design. If Mr. E reads this and any number feels wrong, reply with
the one(s) to change and SV updates in place.
