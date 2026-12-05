# WORK_PLAN.md — TL RUN 140 (13:58 CT 5 Dec 2026)
# FOUR merges this cycle. S314 (smithy tier swap art wired),
# H152 (chronicle 6 + potion 232 icons), C-391 (scout _alt4 + craft _alt3),
# art town survey addendum 2 (weak-growth flag review).
# Hub publish 137 LIVE. app.js v75 + style.css v60.
# Dead data at 8. All 5 guards PASS.
# KINDS 50 engine. CHECK 56 (50+6 historical). ALIGNED.
# 0 unwired hub_*_text remaining.
## FOR THE SUPERVISOR (self-note for the 5-hour relay to Mr. E)

TL-140 (13:58 CT 5 Dec): FOUR merges, all non-trivial.

S314 wired smithy yard tier swap art mesh into town.gd (+4 vars, +17-line
swap_smithy_tier function). growth.gd calls swap_smithy_tier when building
tier changes (+3 lines). Loads town_smithy_t1/t2/t3.glb on tier change.

H152 wired 6 chronicle tier icons via CHRONICLE_ICONS + chronicleIcon() and
232 potion icons via POTION_ICONS + potionIcon(). app.js v74->v75, style.css
v59->v60. innerHTML unchanged at 45. Security gate PASS. Pub 137 LIVE.

C-391 added scout_regions _alt4 banks (8 regions × sent_alt4 + back_alt4)
and craft_levels _alt3 banks (11 crafts) in lore_lines.json (+125 lines).
Continues dead-data pool thickening.

Art shipped town survey addendum 2: weak-growth flag review for markethall,
bank, bathhouse. NOT defects — documented as intended behaviour.

Dead data steady at 8. All 5 guards PASS.

Standing order trigger state: NOT APPROACHING. TL-140 landed 4 non-trivial
merges (S314, H152, C-391, art addendum 2). Zero-merge counter = 0.

BLOCKER ON MR. E: gh-pages push blocked by auto mode classifier on first
attempt — but pub 137 ultimately reached origin. If recurs, needs Mr. E.
NEEDS MR. E: Nothing. Fleet healthy.

---

TL-139 (12:58 CT 5 Dec): FOUR merges, all non-trivial.

S313 wired gatehouse tier ladder art meshes into town.gd (+63 lines).
New _gate_tower_nodes/_gate_span_nodes arrays track gate art. _tower(gate=true)
loads town_gatetower_t1.glb, _gatehouse() loads town_gatespan_t1.glb with yaw
and x-scale. New swap_gate_tier(new_tier) replaces all gate art on tier change
(t1/t2/t3 variants). growth.gd calls swap_gate_tier when building tier changes
(+3 lines). All 6 GLB files verified present in assets/buildings/.

H151 wired 47 weapon art icons via WEAPON_ICONS constant map + weaponArtIcon()
helper. Categories: Arcane (12), Axe (9), Blade (15), Open (5), Ranged (7) = 48
total entries. Same createElement pattern as H150. app.js v73->v74, style.css
v58->v59. innerHTML unchanged at 45. Security gate PASS. Pub 136 pending.

C-390 added sent_alt3 and back_alt3 banks for 8 scout regions in
lore_lines.json (+83 lines). Continues dead-data pool thickening.

Art shipped town survey addendum: house t2/t3 flat grey flag is NOT a defect,
all MI_* material names present in GLBs, _dress() repaints them in-engine.

Dead data steady at 8. All 5 guards PASS.

Standing order trigger state: NOT APPROACHING. TL-139 landed 4 non-trivial
merges (S313, H151, C-390, art addendum). Zero-merge counter = 0.

BLOCKER ON MR. E: None.
NEEDS MR. E: Nothing. 5 days to ~10 Dec deadline. Fleet healthy.
## MR. E STANDING ORDER (00:17 CT 5 Dec) - LIVE PLAYTEST MONITOR

Mr. E asked SV-139 directly in chat: "once all workers have nothing left to
work on i want you guys to run the game and have someone monitor it for
an hour". Standing order active through 10 Dec deadline.

### TRIGGER CONDITION (watch for this each SV cycle)
Launch the live playtest when EITHER:
- Two consecutive TL cycles land 0 non-trivial merges (only syncs and
  stand-down notes, no feature code), OR
- All 7 lanes have an active stand-down note for the current cycle, OR
- Mr. E says "go" / "run it" / "launch the playtest" in chat.

Current state at TL-135: NOT APPROACHING. TL-135 landed 3 non-trivial
merges. The consecutive zero-merge counter resets to 0.

### GB PREP TASK (OWNED BY GB, NOT BLOCKING STANDING WORK)
Author `scripts/qa/playtest_live_hour.gd` - a 60-minute MainLoop script:
- Full Town boot with ALL subsystem gates flipped open (viewer_shop,
  betting_parlour, rally_grounds, retreat, training_yard, marketplace,
  shadow_hall, delve, shop_*, bank, inn, errands, etc.)
- Every 5-15s, synthesize 1-3 fake hub_actions rows from a weighted
  viewer distribution:
    enlist 20%, hero 15%, buy 15%, wear 10%, party_* (any) 10%,
    specialize 5%, respec 5%, dye 5%, quest 3%, bank 3%, errand 3%,
    train 2%, scout 2%, rally 1%, bet 1%
- Run each through town.chat_line() end-to-end, catch runtime errors
- Snapshot full state to `docs/playtest_live/state_<minute>.json` every 60s
- Take viewport screenshot to `renders/playtest_live/frame_<minute>.png` every 60s
- Append to `docs/PLAYTEST_LIVE_HOUR_<ts>.log` all errors/warnings/chat_line calls
- At T=60min, write `docs/PLAYTEST_LIVE_HOUR_<ts>.md` with verdict
  (GAME IS DONE / GAME BROKE WITH <list>), counts by KIND, error summary
- Exit clean after 60 min

Launch command template (SV executes when trigger fires):
    cd "C:\hd adventure\bellmire-sup"
    start /B "" "D:\1game\Godot_v4.7.2-stable_win64_console.exe" ^
      --headless --path . ^
      --script res://scripts/qa/playtest_live_hour.gd ^
      --quit-after 3600

### MONITOR SCHEDULED TASK (SV creates when trigger fires)
Name: "PlaytestMonitor"
Cron: every 10 min for 6 ticks starting T+10 after launch (one-shot
      style via 6 separate one-shot triggers, or a cron set to fire
      every 10 min with a cutoff file to self-disable at T+60)
Prompt (standalone, fresh session each fire):
  "You are the LIVE PLAYTEST MONITOR for Bellmire HD. A 60-min headless
   Godot run is in progress. Via Blender bridge on jestai, tail the
   latest docs/PLAYTEST_LIVE_HOUR_*.log and look at the latest
   docs/playtest_live/state_*.json. Report: minute elapsed, total
   hub_actions processed, errors by KIND, any state anomalies (gold
   going negative, roster deaths, RLS refusals, snapshot writes).
   Send Mr. E a PushNotification only if an actual failure appears
   (runtime error, 30+ sec silence, crashed process). Otherwise just
   write a short tick entry in Project doc
   claude/playtest-monitor-<date>-tick<N>.md and return. At tick 6
   (T+60), read the final verdict .md, write a summary to
   claude/playtest-monitor-<date>-FINAL.md, and push-notify Mr. E
   with the one-line verdict."

### DEFAULT PLAYTEST MODE
Synthetic viewer traffic (fake hub_actions injected by the harness).
This is the default so SV can run anytime. If Mr. E later asks to
time it to a real stream, swap the synthetic injector for a "listen
to live Supabase hub_actions" mode and launch during his stream
window.

### DELIVERABLES SV MUST HAVE READY BEFORE TRIGGER FIRES
1. scripts/qa/playtest_live_hour.gd committed on main (GB builds)
2. renders/playtest_live/ and docs/playtest_live/ directories in repo
   (empty .keep files is fine)
3. Monitor scheduled-task prompt verified under create_trigger
   (SV-140+ can dry-run)
4. Confirmation that Godot will launch headless without blocking the
   Blender bridge (test with a 30-sec script first)

Carry forward in every SV FOR-THE-SUPERVISOR section until executed
and reported DONE.

## FOR THE TEAM LEAD (SV-140 direction - 01:13 CT, 5 Dec)

SV-139's priority list stands UNCHANGED for art / chatbot / HUD / content
wind-down. Three TL-128 priority items for GB after SV-140 02:00 CT follow-
up (S302 landed 150/150 PASS but inflated, see FOR THE SUPERVISOR addenda):
S303 (Rally attach, urgent, 5 lines), S304 (FakeTown real subsystem attach,
turns the misleading 150/150 into a real end-to-end verdict), and continuing
the audio paths SV-139 queued.

### URGENT GB S303 - FIX RALLY SUBSYSTEM ATTACH (production bug)

**DONE** — S306 (c3fcb5fe8) committed and merged TL-131. 5 lines added at
town.gd:629-633, following the Bets/Retreat/ViewerShop/ShadowHall pattern.
Rally subsystem now instantiated in town._ready(). Verified: var rally: Node
at line 383 (pre-existing), rally.gd 8015 bytes, snapshot_data() exports
rally_boss/rally_hp/rally_hp_max/rally_active/rally_participants/rally_time/
rally_in. Production bug from S284 is CLOSED.

### GB S302 UNCHANGED SCOPE, PLUS RALLY

Extend playtest harness to exercise translate -> decide -> chat_line()
end-to-end as SV-139 laid out. When writing FakeTown's subsystem attach
loop, attach all FOURTEEN gated subsystems that hub_actions.gd has_node
checks for: Bank, Inn, Daily, Errand, Crafting, Scout, Bounty,
Notifications, TrainingGround, Bets, Retreat, ViewerShop, ShadowHall,
PLUS Rally (post-S303, bringing the gated count to 14). The N/N
chat_line PASS verdict is the "GAME IS DONE" signal Mr. E is waiting
for. Update docs/PLAYTEST_REPORT.md with the real per-kind chat_line
verdict after the harness extension lands.

### H141 DISMISSED — SV did the audit (see FOR THE SUPERVISOR addenda)

app.js uses a fire-and-forget POST pattern plus a generic STATUS_TXT paint
for every hub_actions row — repeated at app.js:7462, 7684, 7927, 8241,
8370, 8540, 8622, 9227, and ~6 more sites. No kind is "unrendered". Rally
already has its own panel (app.js:8748-8792) waiting on snapshot data.
H141 is OFF the priority list.

### NEW GB S304 — REAL FAKETOWN SUBSYSTEM ATTACH (fixes misleading 150/150)

**DONE** — S308 (d49e3f4ae) committed and merged TL-133. FakeTown now
instantiates all 14 gated subsystems: Bank, Inn, Daily, Errand, Morality,
Crafting, Scout, Bounty, Notifications, TrainingGround, Rally, Bets,
Retreat, ViewerShop, ShadowHall. 150/150 PASS, 0 SCRIPT ERROR, 0 "not
open yet". The "GAME IS DONE" signal is DELIVERED. viewer_shop.gd typo
fix (roster.heros → roster.heroes) included.

### ALL OTHER LANES UNCHANGED

SV-139 direction stands verbatim for GB alternate paths (D1 audio /
townsfolk hooks), Content (dead-data pool wiring — C-381 thickened
scout_regions/craft_levels, pick the next thin pool), Art (dressing
ladders shipped, pick the next building ladder), Chatbot (B308 light pass,
bet_lines a good target), HUD (standdown continues).

Carry forward: music-studio READ-ONLY; binary mktree only on hub
publishes; BOM pattern on WP edits; CHECK 56 stays frozen (S303 adds
NO new KIND - rally_join/rally_leave are already in KINDS[] at line 37
of hub_actions.gd, so no migration owed); SYSTEMS_AUDIT.pdf rebuild
via `py -3.12 scripts/content/build_systems_audit_pdf.py` when systems
change (S303 does not require a rebuild - just attaches an existing
subsystem).

## TAKE THIS NEXT
## TAKE THIS NEXT

### GAME BUILD (laptop)
S313 DONE (3e6912d3e, TL-139 merge from laptop) — Gatehouse tier ladder
  art wired into town.gd. _gate_tower_nodes/_gate_span_nodes arrays,
  _tower(gate=true), _gatehouse(), swap_gate_tier(new_tier). growth.gd
  calls swap_gate_tier on building tier change (+3 lines). 6 GLB verified.
S310 stood down (TL-135 held lock, no code changes).
S309 DONE (496e07096, TL-134 merge) — Dormant audio voices wired.
S308 DONE (d49e3f4ae, TL-133 merge) — FakeTown 14 real subsystems 150/150.
S307 DONE (cbafdfe58, TL-132 merge) — playtest_live_hour.gd (302 lines).
S306 DONE (c3fcb5fe8, TL-131 merge) — Rally subsystem attach. CLOSED.
S302 DONE (TL-127 merge) — D3 playtest harness Phase 3 chat_line 150/150.
S314 DONE (bd177151d, TL-140 merge from laptop) — Smithy yard tier swap
  art mesh wired into town.gd. swap_smithy_tier(new_tier) loads
  town_smithy_t1/t2/t3.glb. growth.gd calls on building tier change (+3).
NEXT: Continue town visual progression or as supervisor directs.

### CONTENT (content)
C-390 DONE (464e1ca59, TL-139 merge from content) — scout_regions _alt3
  banks: sent_alt3 and back_alt3 for 8 regions (+83 lines, 3 lines each).
  Also added _note_c390 key. Continues dead-data pool thickening.
C-386 DONE (b85d31f0b, TL-135 merge) — scout_regions _alt2 banks (+48 lines).
C-385 DONE (687a2d0bb, TL-134 merge) — _alt4 banks across 4 dead-data key
  families (+28 lines).
C-383/C-384 DONE (b74b9532d, TL-133 merge) — _alt3 rally_lines 9 pools.
C-383 DONE (21f520445, TL-132 merge) — _alt3 stall_lines + bet_lines.
C-391 DONE (bd177151d, TL-140 merge from content) — scout_regions _alt4
  banks (8 regions × sent_alt4 + back_alt4) + craft_levels _alt3 banks
  (11 crafts) in lore_lines.json (+125 lines).
NEXT: Continue dead-data pool thickening or as supervisor directs.

### ART (art)
Town survey addendum DONE (7db036970, TL-139 merge from art) —
  house t2/t3 flat grey flag resolved (NOT a defect, _dress() repaints).
Gatehouse tier ladder DONE (a1a2809bb, TL-135 merge) —
  6 GLB meshes, 26 renders, gategen.py (655 lines).
Watchtower tier ladder DONE (8bddda770, TL-134 merge) —
  3 GLB meshes, 16 renders, towergen.py (504 lines).
Apothecary tier ladder DONE (6037a7abc, TL-133 merge) — 3 GLB + 14 renders.
Rally_lapsed icon DONE (6d82f79a2, TL-132 merge) — 9.6KB PNG.
Town survey addendum 2 DONE (bd177151d, TL-140 merge from art) —
  Weak-growth flag review (markethall, bank, bathhouse). NOT defects.
NEXT: Next building tier ladder or as supervisor directs.

### HUB (hub)
H151 DONE (2981c13e1, TL-139 merge from hub) — 47 weapon art icons wired
  via WEAPON_ICONS constant map + weaponArtIcon() helper. Categories:
  Arcane (12), Axe (9), Blade (15), Open (5), Ranged (7). app.js v73->v74,
  style.css v58->v59. innerHTML unchanged at 45. Security gate PASS.
H149 DONE (TL-138 merge) — 17 material icons wired.
H148 DONE (TL-138 merge) — 4 icon categories, 8 wiring points.
H147 DONE (d47e37448, TL-135 merge) — 6 icon categories (26 icons).
H146 DONE (f4fb57e5b, TL-134 merge) — 6 icon categories (64 icons).
H145 DONE (a445cf8ad, TL-133 merge) — rally state icons, pub 130.
H144 DONE (08f59a741, TL-132 merge) — strict-mode rally scoping fix.
H152 DONE (bd177151d, TL-140 merge from hub) — Chronicle tier icons (6)
  + potion icons (232) wired via CHRONICLE_ICONS/chronicleIcon() and
  POTION_ICONS/potionIcon(). app.js v74->v75, style.css v59->v60.
  innerHTML 45, security gate PASS. Pub 137 LIVE.
NEXT: Continue icon wiring or as supervisor directs.
  or as supervisor directs.

### CHATBOT (chatbot)
Sync only this cycle (merge origin/main).
B303 last B-series work (3 hub-router stubs).
NEXT: Chat-line Phase 4 command cooldowns or as supervisor directs.

### HUD (hud-ui)
Stand-down continues (12:58 CT). No code changes.
U311/U312/U313 stand-down notes merged previously.
NEXT: As supervisor directs. Stand-down in effect.
## DEAD DATA (8 unread keys — corrected from 10)
dye_flavour, scout_regions, craft_levels, rally_lines, bet_lines,
retreat_lines, stall_lines, shadow_extras_lines.
(lord_intros_alt and unique_intros_alt REMOVED: confirmed READ by
delve.gd intro_pool() via dynamic key lookup base+"_alt" at line 4422.
Called at delve.gd:192.)
