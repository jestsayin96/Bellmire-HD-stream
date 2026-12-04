## TL-101 — 3 merges + hub publish 102 — 2026-12-03 23:58 CT

Three merges to main:
- B298 (chatbot): hub-router stub rewords — store/take/upgrade in commands.json,
  chatcmd.gd HUB_ROUTE, COMMANDS.md. 48 commands unchanged.
- H114 (hub): commands panel — CMD_TEXT from LORE_FROZEN.hub_commands_text,
  CMD_GROUPS (48 commands / 7 groups), renderCommands() with search/filter/copy,
  el()-only DOM (1349 el(), 31 innerHTML page-owned). app.js v58, style.css v45.
  Security gate PASS.
- U302 (hud-ui): dropbag chip fix staged — HUD_GATE_U302.md stand-down log +
  _u302_bags.gd test harness. Patch ready, needs Godot verify.

Hub publish 102 (gh-pages 50d270c9d): commands panel live, 7-entry mktree,
  curl verified root+app.js+style.css+og.png all 200 OK.
Dead data 26 (was 27; H114 wired hub_commands_text, -1).


- S279 (2026-12-03T22:32:48-06:00) — crafting system foundation (System 26): crafting.gd 127 lines, wraps forge/armoury/brew/oil/repair, 7 craft stats per hero, hub_actions craft kind (22nd), all 5 gates pass, commit 870902480
## D-S278 — Achievements (System 32) foundation — 2026-12-03 21:17 CT

**New file: `scripts/achievements.gd`** (165 lines, class Achievements)

- 14 deed definitions: daily check-in (4), errands (3), prestige (3),
  morality (2), shadow hall (1), hidden (1).
- Per-hero tracking in `h["deeds"]` dict (deed_id -> earned timestamp).
- Auto-scan `check_all(user_id)`: compares hero stats to thresholds,
  awards newly-met deeds. Called every snapshot cycle.
- Title system: deeds can unlock wearable titles; `set_title()` / `available_titles()`.
- Recent deeds list (`h["deeds_recent"]`, last 5) for hub panel.
- `hero_snapshot()` + `deed_progress()` helpers for snapshot_pub.gd.

**Wiring:**
- `town.gd`: +1 var declaration, +5 lines setup (load + add_child pattern).
- `snapshot_pub.gd`: +14 lines — calls `check_all()` then publishes
  `deeds_earned`, `deeds_total`, `title`, `deeds_recent` per hero.

**Gate:** Parse 0 errors (RC 0). TWITCH_PARSE OK (8 checks).
  offfloor/townwalk timed out on material loading (no errors, same as S277).

# Build Progress

D-S276: morality + shadow hall foundation (System 44)
D-S277 | 2026-12-03 | seasons & prestige (System 30) foundation: season.gd (104 lines), deterministic epoch-based season clock, XP ↔ prestige banking, tier ladder, wired town.gd + snapshot_pub.gd (6 fields)
  - scripts/morality.gd: class Morality extends Node — score tracking
    (MIN -100 to MAX 100), alignment tiers (shadow/shady/neutral/good/virtuous),
    shadow hall join/leave, jail with severity-scaled duration.
  - town.gd: wired var morality: Morality, node setup after dropbag.
  - snapshot_pub.gd: _sheet() publishes morality, alignment, shadow_hall,
    jailed fields to hub profile.
  - Parse: 0 errors. Gate: clean headless.
