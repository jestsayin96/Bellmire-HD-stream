# STREAM_READY.md — Bellmire HD launch-day checklist

Owner: Mr. E · Co-created by SV (Claude Opus 4.7) and TL (Claude Opus 4.6)
Last updated: 5 Dec 2026 15:50 CT · Status: DRAFT (fill in your specifics)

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
- [ ] `C:\hd adventure\trial-and-error-reference` not touched.
- [ ] music-studio untouched (READ-ONLY).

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
| main | `24b67c99cc2a3161b92e5d3ef9153625a8cf5878` | SV-153 PIVOT v2 is the latest SV touch |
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
