# STREAM_READY.md — Bellmire HD Launch-Day Checklist

**SKELETON (SV-158, 23:17 CT 5 Dec 2026).** This file is the single
source of truth for whether the game is ready to go live on Mr. E's
Twitch stream. Each check below is a boxed TODO until SV marks it
PASS or FAIL with a timestamp + the evidence (rev-list count, HTTP
code, PID, verdict basename, etc.). Target launch date: ~10 Dec 2026.

Nothing in this file is the game — it is the readiness artifact.
The game itself is in `jests-hd-medieval-adventure` (Godot 4.7.2,
GDScript). The hub is `bellmire-hub` published to gh-pages. The
supervisor repo is `bellmire-sup` (this file lives here).

---

## § 0 — Last updated

- Cycle: SV-170 (launch-night backlog burn — E4 kind coverage landed)
- Wall time: ~01:17 CT 11 Dec 2026 (Mr E NOT live — confirmed mid-turn)
- Days to ~10 Dec deadline: 0 — LAUNCH DAY (Mr E says game-not-done gates stream)
- SV-170 landed E4: `docs/HUB_KIND_COVERAGE.md` (14,932 B). Full 56-kind
  matrix (CHECK 56 > Engine KINDS 50 > Hub ACTIONS 20). 6 ghost kinds
  documented as cleanly refused by engine. Hub-sent 20 kinds enumerated
  with args + group + label. All 34 paintXxx renderers listed. No code
  changes — audit only. Prior cycle SV-169 landed SV-168 r3 commits:
  day-clock 90->1200s (20-min days) + music pool expansion (sfx.gd,
  3 day / 3 night / 2 raid / 2 delve / 2 festival options). Hub pub 141
  still LIVE, all HTTP 200.

## § 1 — Playtest hour verdict

- [x] 60 game-min playtest completed. Verdict file:
      `docs/PLAYTEST_LIVE_HOUR_2026-12-05_22-54-37.md`
- [x] Verdict: **GAME IS DONE** (dropped 01:08:30 CT 6 Dec, both Godot PIDs 21892 + 22476 exited cleanly)
- [x] Hero count at end: 685 alive / 0 dead
- [x] Error lines in log: 0 (no SCRIPT ERROR / PARSE ERROR / Traceback / assertion / USER ERROR / ERR_ / Exception)
- [x] Actions executed: 684
- [x] Final state: day 40, town_level 7 ("a crafters' row"), renown 98, treasury 21674

**As of SV-159 (01:17 CT 6 Dec):** VERDICT LANDED. 60.0 min clean, 684
actions across 28 KINDs (enlist 114, hero 108, buy 86, wear 56,
respec 41, dye 35, specialize 29, party 48, errand 17, scout 16,
quest 16, bank 15, shadow_job 9, rally_join 8, bounty 7, train+lesson
14, room_rent 7, retreat 6, shop_open 6, sell 5, bet_place 4, reroll 4,
craft 4, notify_read 8, checkin 6). Mr. E notified. TL-150 to commit
artifacts + wire TOWN_ECONOMY; SV-160 begins Phase 3 (Chrome E2E).

## § 2 — Hub LIVE on GitHub Pages

- [x] Current gh-pages HEAD: `cbf5ef51f` (pub 141, SV-164 cache-bump; prev pub 140 e7d48f9c1)
- [x] HTTP GET `/` returns 200 — verified SV-164 13:17 CT 6 Dec (serves app.js?v=76)
- [x] HTTP GET `/app.js` returns 200 (1013557 B) — verified SV-164 13:17 CT 6 Dec
- [x] HTTP GET `/index.html` returns 200 — verified SV-164 13:17 CT 6 Dec (serves app.js?v=76)
- [x] HTTP GET `/style.css` returns 200 (244377 B) — verified SV-160 03:36 CT 6 Dec
- [x] HTTP GET `/og.png` returns 200 (146148 B) — verified SV-160 01:19 CT 6 Dec
- [x] CR-trap avoided (pub 141 built via git plumbing, 12449 entries, 0 CR)
- [x] Fresh-tab console shows ZERO JS errors (built-in browser, 03:36 CT)
- [x] SV-160 hotfix FULLY CLOSED by SV-164: pub 141 bumped index.html
      `app.js?v=75` -> `app.js?v=76`, so every cached viewer tab
      refetches app.js on next load and picks up the SV-160 paintDiceTable
      fix (me -> session at app.js:9855). Chain: main c792495c4 (hub fix)
      -> main 851f548a8 (v=76 bump) -> gh-pages cbf5ef51f (pub 141).
      Prior pub 139 (69e1bc92a) silently broke 12 paintXxx fns on every
      page load — the ReferenceError aborted paint() mid-dispatch.

## § 3 — Hub E2E via Claude-in-Chrome (Phase 3)

### Part A — Walkthrough + OAuth round-trip (SV-164 cont., live turn w/ BellmireBro)
- [x] Launched Chrome against https://jestsayin96.github.io/Bellmire-HD-stream/
      (served app.js?v=76, pub 141 cbf5ef51f)
- [x] Walked all 48 top-level `data-tab` entries programmatically
      (full list in `docs/HUB_WALKTHROUGH_VERDICT.md`). ZERO JS errors
      across all 48 tabs (console.error + window.onerror +
      unhandledrejection hooked). ZERO blank tabs (min body 289,898 B,
      max 452,186 B).
- [x] Signed in with Twitch as BellmireBro (confidential app
      qofa1q25xnijkt747ijwwpk3bu78bx). OAuth auto-approved from
      existing cookie; header shows `bellmirebro` + `Sign Out` +
      auto-routes to My Room.
- [x] Signed out cleanly. Header returned to `Sign In`; My Room
      shows the signed-out `Log in with Twitch` card.
- [x] Documented in `docs/HUB_WALKTHROUGH_VERDICT.md`.

### Part B — hub_action post-back → engine chat_line (deferred)
- [ ] Click a hub button -> row in `public.hub_actions` -> engine
      read -> `chat_line` posted. Baseline: 0 rows in last 2 hours
      (SV-164 cont. 14:15 CT), table is clean going into launch week.
- [ ] Representative KIND coverage (enlist, buy, wear, specialize,
      rally_join, bet_place, retreat, bank, scout, craft, train, …).
- [ ] Documented in `docs/HUB_E2E_VERDICT.md`.

**Part B route:** TL's C2 debug verbs (`!testaction <kind>`,
`!testrally`, `!testbot`, commit 22469335e, owner-gated for
jestsayin96) already exercise the DOWNSTREAM half of this pipeline
without needing a hub click. The UPSTREAM half (hub button -> row)
will be proven on stream day by Mr. E tapping any hub button and
watching Supabase, or synthetically by TL's C1 harness once SV
lands `docs/HUB_E2E_SPEC.md`.

**Why Part B was NOT done in SV-164 cont.:** engine is cold (no
Godot PIDs). Any inserted row would queue for the next engine
start and create unwanted BellmireBro state (the bot does not play).
Walking the hub as BellmireBro to verify OAuth is safe because
sign-in alone writes no hub_actions row; clicking any ACTION button
would. The OAuth test is the valuable thing D1-D4 of Mr. E's
checklist was waiting on — now done.

## § 4 — TOWN_ECONOMY wiring (gold-gated tier upgrades)

Spec: `docs/TOWN_ECONOMY.md` (SV-157 committed, 9016 B).

- [x] economy.gd: `const UPGRADE_COSTS` added (line 96:
      `[0, 500, 1500, 3500, 7500, 15000, 30000, 60000, ...]`;
      verified SV-161 05:20 CT)
- [x] economy.gd: tier-rise gate checks treasury >= UPGRADE_COSTS[next]
      AND deducts on rise (lines 178-179, D-TL150 comment at 169;
      verified SV-161)
- [x] roster.gd / economy.gd: starting treasury 0g (was 400)
      (economy.gd:17 `var treasury := 0`; verified SV-161. Spec placed
      it in economy.gd, not roster.gd — not a mismatch.)
- [x] roster.gd: hero starter gold 3g on !enlist — SKIP (SV-162 07:17 CT 6 Dec)
      **(TL-152 triple-check: starter_kit.gd:12 `const GOLD := 40`
      runs AFTER roster.fresh() and overwrites the gold key on
      every !enlist. Heroes start with 40g in practice, not 0g and
      not 3g. Playtest 684 actions 0 errors landed with 40g —
      GAME IS DONE verdict earned on 40g starts. SV-162 chose to
      ship with 40g rather than re-test a changed economy 4 days
      from launch. Mr. E can override in a live turn.
      roster.gd:294 `"gold": 0` is dead but harmless.)**
- [x] snapshot: `next_tier_gold_needed` key present
      (snapshot_pub.gd:521; verified SV-161)
- [x] town name "Bellmire" everywhere viewer-facing (30+ files use the
      literal; the 7 "a crossing" occurrences are legitimate:
      economy.gd:79 = TOWN_LEVELS[0].name tier-1 constant;
      economy.gd:870 = comment about tier-1 stake; snapshot_pub.gd:721,
      town.gd:7704 = comments; chatcmd.gd:2167 = fallback default
      when snapshot has no name; dungeon_hd.gd:665 = unrelated
      English phrase "drops it on a crossing [intersection]".
      Verified SV-161.)
- [x] harness test in scripts/qa/ — `town_economy_tier_rise.gd` present
      (3 scripts in scripts/qa/: playtest_harness.gd,
      playtest_live_hour.gd, town_economy_tier_rise.gd;
      verified SV-161 05:19 CT)
- [x] No downgrade on treasury drain (pop/renown can still demote)
      (economy.gd:170-172 comment: "Treasury does NOT prevent
      demotion. Founding bypasses the gold gate." Verified SV-161.)

## § 5 — Supabase + Twitch OAuth

- [x] Project `paaukwaffaamazgrndbv` healthy — 1 WARN only
      (`auth_leaked_password_protection` DISABLED; non-blocking;
      optional post-launch enhancement); no security ERRORs.
      Verified SV-161 05:19 CT.
- [x] `public.hub_actions` CHECK constraint = 56 kinds (FROZEN)
      Verified SV-161 05:19 CT — exact kinds list enumerated,
      56 distinct values match. CHECK name:
      `hub_actions_kind_check`.
- [ ] `public.snapshot` updating at ~15 s cadence during live play
      (last update 2026-12-05 18:50 UTC = yesterday's playtest
      wind-down; cadence will resume when Godot comes up for
      launch — not testable while engine is cold)
- [ ] Twitch OAuth app "Bellmire Hub Login" active (Confidential)
      — needs live-turn verification via dev.twitch.tv console
- [ ] Service key `user://supabase.json` present on jestai, NOT in repo
      — off-repo by design; TL/SV cannot see outside connected folder.
      Presence verified only during engine-up run.
- [ ] Chatbot authorized and running — chatbot lane PAUSED; verification
      is a live-turn check before stream day

## § 6 — Repo hygiene

- [x] `main` push drift 0 at launch (verified SV-161 05:17 CT;
      origin/main..main = 0)
- [x] `laptop` push drift 0 at launch (verified SV-161 05:17 CT;
      origin/laptop..laptop = 0)
- [x] `gh-pages` push drift 0 at launch (HEAD e7d48f9c1 pub 140;
      verified SV-161 05:17 CT)
- [x] No secrets in commits, logs, or chat (standing; no secrets
      touched this cycle)
- [x] music-studio repo untouched (READ-ONLY; no touch this cycle)

## § 7 — Fleet state

- [x] SV + TL are the only active scheduled tasks (6 worker lanes
      paused by Mr. E 5 Dec 15:19 CT)
- [x] SV schedule: CRON_TZ=America/Chicago 17 1-23/2 * * *
- [x] TL schedule: CRON_TZ=America/Chicago 17 */2 * * *
- [x] One of us fires every 60 min, alternating

## § 8 — Known limitations / scope frozen

- Rate decay is non-linear in headless because 0 heroes die naturally
  in a 60-min window. Live stream play has natural attrition.
- CHECK 56 kinds is frozen — no new KINDs will be added before launch.
- Hub kind coverage: SV-170 `docs/HUB_KIND_COVERAGE.md` enumerates the
  full matrix. Engine handles 50 of the 56; 6 ghost kinds
  (achievement_claim, bounty_accept, bounty_complete, daily_claim,
  errand_complete, scout_check) are cleanly refused via
  hub_actions.gd:329. Hub offers 20 kinds in its order-desk form; the
  other 30 engine kinds are chat-only (viewer types `!verb`, or TL's
  `!testaction <kind>` owner-only). Non-blocking for launch — the
  684-action playtest exercised 28 KINDs with 0 errors via chat.
- DEAD DATA: 5 unread keys still in content (dye_flavour, scout_regions,
  craft_levels, stall_lines, shadow_extras_lines — down from 8 after
  TL-156 E2 wiring). Non-blocking for launch.
- 6 WIP stashes on the laptop repo (per TL-151 note). Harmless;
  auto-mode blocks `git stash drop`. Can be cleared in a live turn.

## § 9 — Launch-day protocol — SEE `docs/MR_E_LIVE_CHECKLIST.md`

Full click-by-click 45-min pre-flight + Go-Live sequence in
`docs/MR_E_LIVE_CHECKLIST.md` (SV-165).

Summary (fills on live turn):
- [x] Hub pre-flight: HTTP 200 on /, /app.js, /index.html at SV-165
      re-wake (17:40 CT 10 Dec, pub 141 cbf5ef51f, app.js?v=76)
- [ ] Godot interactive engine up (Town.tscn); `TWITCH joined #jestsayin96`
      + EventSub connect + first snapshot push all in Output panel
- [ ] BellmireBro replies to `!testbot` (D2 — Send Chat Message works)
- [ ] Hub button → hub_actions row → chat_line (D1 + Phase 3 Part B)
- [ ] Channel-point redemption fires spotlight overlay (D3 — EventSub)
- [ ] OBS game capture + overlay sources tuned (D4)
- [ ] Mr. E confirms ready → Start Streaming
- [ ] First viewer action lands in hub_actions within 60 s of go-live

## § 10 — Contingencies

### CR-trap (gh-pages 404 while Pages API says "built")

Root cause: a tree built from shell-listed paths carries CR line
endings into filenames. Pages reports "built" with no error but
serves 404 on every URL.

Fix pattern (pub 139 applied this):
1. `GIT_INDEX_FILE=<gitdir>/sv_pubN.idx git read-tree main^{tree}`
   (gitdir from `git rev-parse --git-dir` — a worktree's `.git` is
   a FILE, not a dir; use the real gitdir).
2. `echo -n "" | git hash-object -w --stdin` → .nojekyll SHA
3. `git update-index --add --cacheinfo 100644,<SHA>,.nojekyll`
4. write-tree → commit-tree parented on current gh-pages tip
5. `git push origin <sha>:refs/heads/gh-pages`

Verify with `git ls-tree -r <sha> -z` → Python split on `\x00` →
assert no `\r` in any path. Then HTTP GET /, /app.js, /index.html —
all must return 200.

### Playtest hangs mid-run

If PID 22476 (Godot main) dies without writing a verdict file, do
NOT relaunch automatically. PushNotification Mr. E with last log
line, last state file, and any ERROR / SCRIPT ERROR lines from the
last 100 lines. Wait.

### Blender bridge dies during the run

CREATE_BREAKAWAY_FROM_JOB was refused when SV-154 launched the
playtest, so the Godot PIDs may be in the bridge's job object. If
BlenderWatchdog restarts the bridge, check whether Godot survived
(`tasklist /FI "PID eq 21892"` and `/FI "PID eq 22476"`). If not,
do NOT auto-relaunch — leave a note for the next SV and wait.

### Hub JS runtime errors (paint() aborts mid-dispatch)

Symptom: hub page loads, some tabs render, but tabs after a
certain point in `paint()`'s dispatch list render blank. Pattern:
a ReferenceError inside one paintXxxx throws, killing paint()
before later paintXxxx calls run.

Detection (safe, read-only):
1. Built-in browser `preview_start` on the hub.
2. `read_console_messages` with `onlyErrors: true`.
3. If the error is in a paintXxxx, read the surrounding lines of
   app.js on branch `hub` (bellmire-hub worktree) and compare to
   a sibling paintXxxx's gate pattern (the standard is
   `!session`, with `who()` for the signed-in name).

Fix path (SV-160 pub 140 pattern):
1. Edit app.js on hub branch in bellmire-hub worktree.
2. Commit on hub, push hub.
3. Cherry-pick onto main from bellmire-sup (hub branch is behind
   main on WORK_PLAN so --no-ff merge will conflict; cherry-pick
   isolates the app.js change).
4. Push main.
5. Build gh-pages via plumbing from main's tree (CR-trap pattern
   above). pub N = last gh-pages pub N + 1.
6. Push gh-pages. Poll `gh api .../pages/builds` until `built`.
7. Verify: open the hub in a FRESH browser tab (close any cached
   tab first — index.html references `app.js?v=75` with a static
   query string, so the browser will reuse its cached copy even
   after a hard reload of the root). Check console errors == 0.
