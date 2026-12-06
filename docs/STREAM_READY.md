# STREAM_READY.md — Bellmire HD launch-day checklist

Owner: Mr. E · Co-created by SV (Claude Opus 4.7) and TL (Claude Opus 4.6)
Last updated: 5 Dec 2026 21:55 CT · Status: DRAFT (fill in your specifics)

Purpose: the single source of truth you (Mr. E) open on launch day, follow
top to bottom, and ship. SV updates this every time something changes that
would affect launch; TL executes any fixes SV lists. If this file goes
stale, SV is doing its job wrong.

---

## T-24 hours (the night before)

- [ ] SV runs Phase 3 Hub E2E (Chrome against the live site, all 50 KINDs
      exercised through viewer sign-in → click → Supabase row → snapshot
      → chat_line). Result file: `docs/HUB_E2E_VERDICT.md`. All must be
      PASS. Any FAIL → SV plans, TL executes, rerun.
- [ ] Confirm `scripts/qa/playtest_live_hour.gd` last verdict reads
      GAME IS DONE. Latest verdict file: `docs/PLAYTEST_LIVE_HOUR_<ts>.md`.
- [ ] Twitch OAuth app healthy: Client ID `qofa1q25xnijkt747ijwwpk3bu78bx`
      ("Bellmire Hub Login", Confidential), redirect URI points to the
      live hub.
- [ ] `user://supabase.json` service key present on the launch machine
      (not in the repo). Check in the Godot user folder.
- [ ] BellmireBro Twitch bot has a valid oauth token that is NOT in the
      repo. Bot can post to jestsayin96's chat.
- [ ] PRE-STREAM WIPE READINESS: identify the exact Godot user://
      folder path on jestai and fill it into the T-2h section below.
      Confirm `user://supabase.json` sits there with the service key.
- [ ] `C:\hd adventure\trial-and-error-reference` not touched.
- [ ] music-studio untouched (READ-ONLY).

## T-2 hours — PRE-STREAM WIPE (critical — removes all test heroes)

The playtest hero roster is 100% synthetic (every uid begins with `syn_`),
plus the handful of pre-playtest real-test heroes still showing on the
pub-139 snapshot (town level 2, 52 souls as of the 12:50 PM Dec 5 snap).
NONE of those belong in the live-stream town — the only real heroes are
viewers who type `!enlist` once the stream is on. NPCs (merchants,
barkeeps, guards, patrol knights, bandits, monsters, quest-givers) are
authored content and MUST stay.

Mr. E confirmed (SV-157 live chat, 21:40 CT 5 Dec): fresh town name
**"Bellmire"**, day 1, treasury seed **0g** (poor town by a dungeon),
renown 0 — a clean Hamlet start. Hero starter gold on `!enlist` is
**3g** (set in `Roster.fresh()` — see docs/TOWN_ECONOMY.md for the full
gold economy and tier-up cost schedule locked 21:55 CT).

### Step 1 — Supabase wipe (SV executes via MCP)

```sql
-- Nuke every hub_action row (both syn_* test and real-test leftovers).
TRUNCATE public.hub_actions;

-- Reset the single snapshot row to seeded-empty state. The engine's
-- SnapshotPublisher will upsert over this within 15 s of launch, but
-- seeding it means the hub never shows stale pre-stream data if the
-- engine is slow to boot.
UPDATE public.snapshot
   SET day        = 1,
       phase      = 'Day',
       weather    = 'Clear',
       town_level = 1,
       town_name  = 'Bellmire',      -- Mr. E locked (name of the game)
       treasury   = 0,               -- Mr. E locked (poor town by a dungeon)
       renown     = 0,
       heroes_alive = 0,
       heroes_dead  = 0,
       heroes_total = 0,
       actions_total = 0,
       errors_total  = 0,
       kind_counts   = '{}'::jsonb,
       updated_at    = now()
 WHERE id = 1;
```

SV verifies with `SELECT count(*) FROM public.hub_actions;` (must return
0) and `SELECT day, town_level, heroes_total, treasury FROM public.snapshot;`
(must return the seeded row).

### Step 2 — Local Godot save wipe (Mr. E executes on jestai)

The engine cold-boots to day 1 Hamlet only if its `user://` save data
is gone. On Windows that's `%APPDATA%\Godotpp_userdata\<project-name>\`
(SV: resolve the exact folder name on jestai and fill in here before
launch day — the Godot project name is set in `project.godot`).

- **DELETE** every file in that folder EXCEPT `supabase.json` (the
  service key — losing it kills snapshot publishing).
- Keep `supabase.json` untouched. Verify by `dir %APPDATA%\Godotpp_userdata\<name>\supabase.json` → should still exist with its original size.

Alternative (cleaner): rename the whole folder to `<name>_prestream_backup`,
then copy ONLY `supabase.json` into a fresh empty `<name>\` folder. This
preserves the test state in case we want to replay it.

### Step 3 — Hub verification (SV)

After Step 1+2, SV opens the live hub in a browser (no sign-in needed)
and confirms:

- Last-word banner reads something like "just started" (not "9 hours ago").
- Town Level shows 1, Souls 0, Day 1.
- `LIVE IN BELLMIRE` sidebar shows zero heroes.
- No `syn_*` names anywhere.

If any of those fail, DO NOT GO LIVE. Re-run Steps 1-2 and investigate.

### Step 4 — Lock the wipe timing

The wipe happens at T-2h so there's a two-hour buffer: if the Supabase
snapshot writer has any drift or the hub's CDN caches the old state,
it clears well before viewers arrive. Do NOT wipe within 15 min of go-live.

---

## T-30 minutes (pre-show)

- [ ] Start the Godot game windowed (NOT headless):
      `D:\1game\Godot_v4.7.2-stable_win64_console.exe --path "C:\hd adventure\bellmire-sup"`
- [ ] Open the live hub in a browser tab you'll keep on screen (not for
      the audience): https://jestsayin96.github.io/Bellmire-HD-stream/
      Sign in with Twitch, verify the snapshot panel updates within 15 s.
- [ ] Start BellmireBro Twitch bot. Confirm it posts a quiet `!help` or
      comparable "online" signal into jestsayin96's chat (free text, NO
      bits — BellmireBro PAYS for bits, never cheer as the bot).
- [ ] Verify the HUD (on-stream overlay) shows town level + tier progress.
- [ ] (TODO Mr. E) scene set in OBS, mic/cam live, lower-thirds correct.

## T-0 (live)

- [ ] Run a 1-KIND smoke from YOUR OWN JestSayin96 chat (free):
      e.g. `!enlist` — confirm it appears in hub_actions table and the
      game responds in chat.
- [ ] Open to viewers.

## While live — monitoring

- SV + TL continue hourly watchdog (SV odd hours :17 CT, TL even hours
  :17 CT). They push drift, flag anything regressing. If something
  breaks mid-stream, SV sends a PushNotification immediately.
- Don't do a chatty test while live. The SV/TL watchdog cycles are
  silent (they don't post anything to Twitch).

---

## Known-good state (as of this file's Last-updated stamp)

| Branch | Commit | Note |
|---|---|---|
| main | `bef9522f0` | SV-157 playtest-V2 handoff + T-2h pre-stream wipe step added |
| laptop | `2fb634ba232109c258ce83c2b16d909958d09f33` | TL-141 last touched |
| gh-pages | `69e1bc92ad6bdc58fa2c95a93cb521dc726b589c` | Live hub: `pub 139 — SV-153 FIX: rebuild gh-pages, clean paths, proper .nojekyll (restored hub after CR-corruption outage)` |

Live hub URL: https://jestsayin96.github.io/Bellmire-HD-stream/

## Contingencies

- **Hub shows a snapshot that's older than 60 s** → Supabase snapshot
  cadence (15 s) is lagging. Check Supabase project status in the
  dashboard. SV can `execute_sql SELECT max(created_at) FROM snapshot`.
- **Viewer click doesn't produce a chat_line** → `hub_actions` row may
  be queued but not drained. Check engine logs. SV traces the path
  translate → decide → chat_line().
- **Supabase 4xx on a KIND** → CHECK constraint may have drifted. SV
  runs the SQL `pg_get_constraintdef` against `hub_actions_kind_check`
  and compares to the 56-kind list (50 engine + 6 historical).
- **Godot crashes mid-stream** → Mr. E restarts Godot windowed. The
  hub keeps running; snapshot just goes stale until the engine comes
  back.
- **gh-pages serving a stale asset** → push cache-busted paths (query
  string). SV can push a fresh commit to gh-pages with a trivial tweak.
- **Hub serves 404 on every path** → FIRST check for CR-in-paths
  corruption. Run: `git ls-tree -r origin/gh-pages -z` from Python,
  look for `\r` in any path. If present, rebuild gh-pages tree from
  `main^{tree}` + a proper `.nojekyll` (SV-153 pattern: pub 139 fix).
  Pages API status will say "built" even when files are corrupted
  this way — only HTTP checks reveal it.
- **Pages build "errored"** → missing or malformed `.nojekyll`.
  Jekyll chokes on Godot project files (`project.godot`, `*.import`,
  `build_log_*.txt`). The `.nojekyll` must be at gh-pages root with
  a clean filename (no CR appended).
- **Twitch OAuth expired** → Mr. E re-signs into the hub (the
  Confidential app refreshes); bot token may need rotation at
  https://dev.twitch.tv/console/apps.

## Post-stream

- [ ] SV captures a stream verdict summary (what KINDs got exercised,
      what broke, viewer counts if available).
- [ ] If anything broke, SV writes a short plan to FOR THE TEAM LEAD
      for the next cycle.

---

## Hard rules the launch run must honor

- Bits are FREE **only** as JestSayin96 in jestsayin96's own chat.
  BellmireBro PAYS for bits — never cheer as the bot.
- No subscriptions. No creating/deleting/renaming/re-pricing channel
  rewards. No posting as Mr. E's personal account. No channel
  settings changes from an agent.
- No chatty test from any scheduled task while Mr. E is LIVE on stream.
- Never force-push, rewrite history, or delete branches.
- music-studio repo is READ-ONLY.
- Never state a dungeon floor count.

---

## TODO for Mr. E (please fill in or confirm)

- [ ] OBS scene name + layout (SV/TL have no visibility here).
- [ ] Exact stream start time + target duration for the launch show.
- [ ] Any pre-show announcements you want BellmireBro to post as free
      text (to be added to `data/commands.json` — TL will wire).
- [ ] Any viewer-facing documentation (the hub's own help text covers
      sign-in; do you want a landing-page explainer linked from the
      stream description?).
