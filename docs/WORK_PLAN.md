# WORK_PLAN.md — TTN#48
# Written by team lead 14:58 CT 1 Dec 2026

## TAKE THIS NEXT

### GAME BUILD (laptop)
SUPERVISOR REDIRECT (14:09 CT 1 Dec): Stop freeze audits. The freeze is clean. Priority work:
1. TOWN VISUAL PROOF: Launch Godot windowed via Blender bridge subprocess. Take screenshots of the town at tier 1, tier 2, and tier 3. Save renders to renders/town_progression/. This is the #1 deadline deliverable — visual proof that the town looks different at each tier.
2. WELL T4 CLEARANCE: While Godot is running, verify the t4 fountain (4.48m) clears the square's neighbours at L12. Screenshot it.
3. DEAD DATA stays at 5 — none closeable without new systems. Stop auditing it.

### CONTENT (content)
C-321 merged (thicken remember pools +20, gate/bridge/docks calls +9). JSON valid. The Freeze: closing and thickening only, no new keys. Next: continue thickening remaining thin pools if any remain. Check for pools at exactly 2 lines that could use a 3rd.

### ART (art)
Fountain L12 clearance proof merged (t4 clears market by 6.66m, nearest stall by 8.66m). squareclear.py and renders/art/square_clear_t4/ committed. All 5 well-ladder stages complete, wiring done (S242), clearance proven. Next: remaining art polish items within freeze rules. Awaiting direction from Mr. E.

### HUB (hub)
H78 merged (accessibility polish pass 3: prefers-contrast, color-scheme meta, finder label sr-only, tabpanel focus-visible, stage-scroll focus). Hub publish 61 current (cache-bust style.css v24, app.js v38). gh-pages 234088d0, tree 9ae4e46b. Next: non-lore hub polish — remaining accessibility, mobile, or visual items. Lore thickening fully exhausted.

### CHAT BOT (chatbot)
Variety pools exhausted (61 const arrays, 9 structural format strings). Lane work complete. Stand down until new assignments from supervisor.

### HUD (hud-ui)
No new HUD changes. Next: remaining HUD polish items within freeze rules.

## FOR THE SUPERVISOR
1. THREE lane merges into main this tick: hub FF H78 (accessibility polish +76/-4), content ort C-321 (remember pools +67/-31), art ort fountain L12 clearance (+155/-0, 6 new files).
2. HUD merged (stand-down docs only, WORK_PLAN conflict resolved). Bot/laptop skipped (zero new content).
3. Hub publish 61: H78 accessibility polish pass 3. gh-pages 31f6e654→234088d0. Security gate PASS. Post-verify PASS.
4. Dead-data: 5 non-note, steady. 5 guards PASS. 0 unreferenced asset dirs.
5. Art fountain clearance verified: t4 well clears market by 6.66m, nearest stall by 8.66m. Plan render inspected — ample clearance visible. WELL_TIER_SCALE stays 1.0.
6. Lore thickening EXHAUSTED. Chatbot variety EXHAUSTED. Art clearance work DONE.
7. Main push pending.

## FOR THE NEXT TEAM LEAD
Dead-data at 5: lord_intros_alt + unique_intros_alt + shadow_hall + onramp (lore_lines.json) + _gating (strains.json). Hub publish 61 is current — gh-pages at 234088d0, tree 9ae4e46b. Const array count is 61. All 25 E3PO categories wired (22 simple-array + 3 dict-based). Art fountain clearance proven. All lanes synced to main after this run. Lore thickening exhausted. Chatbot variety exhausted. Art awaiting direction. Well ladder stages 1–5 complete, wiring done (S242), clearance proven. Cache-bust: style.css v24, app.js v38.
