# STREAM_READY.md — Bellmire HD launch-day checklist

Owner: Mr. E · Co-created by SV (Claude Opus 4.7) and TL (Claude Opus 4.6)
Last updated: 11 Dec 2026 ~21:10 CT (SV-180 Sprint E walk)
Status: READY — paths resolved, wipe SQL rewritten against real schema,
Sprint D (OAuth re-auth) walked below

Purpose: the single source of truth you (Mr. E) open on launch day, follow
top to bottom, and ship. SV updates this every time something changes that
would affect launch; TL executes any fixes SV lists. If this file goes
stale, SV is doing its job wrong.

---

## T-24 hours (the night before)

- [x] **Hub E2E coverage** — `docs/HUB_KIND_COVERAGE.md` captures the 56
      KINDs the engine accepts (= Supabase `hub_actions_kind_check`
      CHECK constraint, verified SV-180). No rerun needed unless the
      constraint changes.
- [x] **Latest playtest verdict** — `scripts/qa/playtest_live_hour.gd`
      last verdict GAME IS DONE. See the `PLAYTEST_LIVE_HOUR_*.md` series
      under `docs/`.
- [x] **Twitch OAuth app healthy** — Client ID
      `qofa1q25xnijkt747ijwwpk3bu78bx` ("Bellmire Hub Login", Confidential),
      redirect URI points to the live hub. EventSub 8/14 subs confirmed
      live at last session (bits/cheer/subs/gift/follow/raid/redemptions/
      power_ups all subscribing OK).
- [x] **`user://supabase.json` present on jestai** — verified SV-180:
      120 bytes, last written 01 Dec 2026 14:18. Lives at
      `C:\Users\Jestsayin96\AppData\Roaming\Godot\app_userdata\Jests HD Medieval Adventure\supabase.json`
      (the launch-day wipe MUST NOT touch this file).
- [x] **BellmireBro bot token healthy** — `user://twitch_bot_token.json`
      present (263 bytes); engine prints `TWITCH_EVENTSUB bot token valid
      (bellmirebro), N min left` on boot and refreshes automatically.
- [ ] **Sprint D — poll + prediction re-auth** (expand EventSub coverage
      from 8/14 → 12/14). One-command CLI helper shipped SV-179-D:
      `node tools\twitch_broadcaster_auth\broadcast_auth.cjs`.
      Walkthrough in the "Sprint D" section below. Can be done any time
      before T-30; not a blocker.
- [x] **`C:\hd adventure\trial-and-error-reference` untouched.**
- [x] **music-studio untouched (READ-ONLY).**

## T-2 hours — PRE-STREAM WIPE (critical — removes all test heroes)

The playtest hero roster is 100% synthetic (every uid begins with `syn_`),
plus a handful of real-test leftovers. NONE of those belong in the live
stream — the only real heroes are viewers who type `!enlist` once the
stream is on. NPCs (merchants, barkeeps, guards, patrol knights, bandits,
monsters, quest-givers) are engine-authored content and come back on
every boot; they are NOT in the Supabase snapshot.

Mr. E confirmed (SV-157 live chat, 5 Dec): fresh town name
**"Bellmire"**, day 1, treasury seed **0g** (poor town by a dungeon),
renown 0 — a clean Hamlet start. Hero starter gold on `!enlist` is
**3g** (set in `Roster.fresh()` — see docs/TOWN_ECONOMY.md).

### Supabase schema note (SV-180 verified)

`public.snapshot` has THREE columns: `id` (int, pk=1), `updated_at`
(timestamptz), **`payload` (jsonb)**. The whole town state lives inside
`payload` — there are NO individual `day` / `town_level` / `treasury`
columns. Older drafts of this file assumed a multi-column snapshot
schema; that SQL would have failed. The SQL below is tested against the
real schema.

The 27 top-level keys the engine's SnapshotPublisher writes (SV-180):
`v`, `game`, `generated_at`, `town`, `heroes`, `fallen`, `parties`,
`shops`, `shops_open`, `shops_listings`, `orders`, `bags`, `chronicle`,
`quest_board`, `quest_starters`, `bounty_board`, `errand_board`,
`bet_round`, `caravan`, `commands`, `guild_roll`, `rally_active`,
`rank_feed`, `rolls`, `shadow_duels_today`, `shadow_hall_members`.

### Step 1 — Supabase wipe (SV executes via MCP)

```sql
-- Nuke every hub_action row (both syn_* test and real-test leftovers).
TRUNCATE public.hub_actions;

-- Seed the single snapshot row to a clean day-1 Hamlet shape. The
-- engine's SnapshotPublisher will upsert over this within 15 s of
-- launch; seeding means the hub never shows stale pre-stream data
-- if the engine is slow to boot. Every top-level key the engine
-- writes is included (as its empty-state value) so the hub never
-- reads a missing key between wipe and first engine upsert.
UPDATE public.snapshot
   SET payload = jsonb_build_object(
         'v', 1,
         'game', 'Bellmire HD',
         'generated_at', (extract(epoch from now()) * 1000)::bigint,
         'town', jsonb_build_object(
           'day', 1,
           'name', 'Bellmire',
           'level', 1,
           'score', 0,
           'souls', 0,
           'renown', 0,
           'treasury', 0,
           'weather', 'clear',
           'day_phase', 'day',
           'raids_turned', 0,
           'tiers', '[]'::jsonb,
           'district_life', '{}'::jsonb,
           'shops', '[]'::jsonb,
           'next_level_at', 250,
           'next_tier_gold_needed', 0
         ),
         'heroes', '[]'::jsonb,
         'fallen', '[]'::jsonb,
         'parties', '[]'::jsonb,
         'shops', '[]'::jsonb,
         'shops_open', '[]'::jsonb,
         'shops_listings', '[]'::jsonb,
         'orders', '[]'::jsonb,
         'bags', '{}'::jsonb,
         'chronicle', '[]'::jsonb,
         'quest_board', '[]'::jsonb,
         'quest_starters', '[]'::jsonb,
         'bounty_board', '[]'::jsonb,
         'errand_board', '[]'::jsonb,
         'bet_round', '{}'::jsonb,
         'caravan', '{}'::jsonb,
         'commands', '[]'::jsonb,
         'guild_roll', '{}'::jsonb,
         'rally_active', false,
         'rank_feed', '[]'::jsonb,
         'rolls', '[]'::jsonb,
         'shadow_duels_today', 0,
         'shadow_hall_members', '[]'::jsonb
       ),
       updated_at = now()
 WHERE id = 1;
```

SV verifies after both statements:

```sql
SELECT count(*) AS n FROM public.hub_actions;                    -- must be 0
SELECT payload->'town'->>'day'      AS day,
       payload->'town'->>'name'     AS name,
       payload->'town'->>'level'    AS lvl,
       payload->'town'->>'treasury' AS gold,
       payload->'town'->>'souls'    AS souls,
       jsonb_array_length(payload->'heroes') AS heroes_n,
       jsonb_array_length(payload->'fallen') AS fallen_n
  FROM public.snapshot WHERE id = 1;
-- expected: day=1  name=Bellmire  lvl=1  gold=0  souls=0  heroes_n=0  fallen_n=0
```

### Step 2 — Local Godot save wipe (Mr. E executes on jestai)

The engine cold-boots to day 1 Hamlet only if its `user://` save data
is gone. On jestai that folder is:

```
C:\Users\Jestsayin96\AppData\Roaming\Godot\app_userdata\Jests HD Medieval Adventure\
```

**Keep (do NOT delete):**
- `supabase.json` — the service key (losing it kills snapshot publishing)
- `twitch.cfg` — client_id + broadcaster_user_id (small, no secret)
- `twitch_bot_token.json` — BellmireBro bot token (hard to re-mint)

**Delete every other file in that folder:**
- `roster.json`, `snapshot_heroes.json`, `director.log`, `twitch_rewards.json`,
  `twitch_token.json`, `d70_viewers.json`, anything else present.

Why delete `twitch_token.json`? Because Mr. E may want Sprint D to
run on this reboot (the broadcaster token re-auth that enables poll +
prediction subs) — and even without Sprint D, the engine will mint a
fresh broadcaster token from the browser prompt on next boot.

Safer alternative: rename the whole folder to `Jests HD Medieval Adventure_prestream_backup`, create a fresh empty folder with the same
original name, and copy `supabase.json`, `twitch.cfg`, and
`twitch_bot_token.json` into it. The rest the engine recreates.

### Step 3 — Hub verification (SV)

After Step 1+2, SV opens the live hub in a browser (no sign-in needed)
and confirms:

- Last-word banner reads something like "just started" (not "N hours ago").
- Town Level shows 1, Souls 0, Day 1.
- `LIVE IN BELLMIRE` sidebar shows zero heroes.
- No `syn_*` names anywhere.

If any of those fail, DO NOT GO LIVE. Re-run Steps 1-2 and investigate.

### Step 4 — Lock the wipe timing

The wipe happens at T-2h so there's a two-hour buffer: if the Supabase
snapshot writer has any drift or the hub's CDN caches the old state,
it clears well before viewers arrive. Do NOT wipe within 15 min of go-live.

---

## Sprint D (+ SV-180-F-D) — Poll, prediction, and community-challenge OAuth re-auth (~5 min)

The broadcaster token currently held in `user://twitch_token.json` was
minted without three of the broadcaster scopes the engine's handlers
want, so 4 EventSub subscriptions return 403 at startup:
`channel.poll.begin`, `channel.poll.end`, `channel.prediction.begin`,
`channel.prediction.end`. SV-180-F-D added 2 more subs on top
(`channel.goal.begin`, `channel.goal.end` for Twitch community
challenges) that need the same re-auth to land. All 6 handlers are
wired dormant; they'll fire the moment the subs succeed.

**A CLI helper does the whole re-auth in one command.** SV-179-D
built `tools/twitch_broadcaster_auth/broadcast_auth.cjs` (Node, no
npm install — jestai has Node 26 with built-in fetch). SV-180-F-D
bumped it from 7 scopes to 8 so this one re-auth covers both sprints.
It runs Twitch's device-code grant with the full 8-scope list,
validates the result, backs up the old token, and writes the new one
in the exact JSON shape the engine already reads.

Current (5) scopes carried by the live token:
`bits:read`, `channel:manage:redemptions`, `channel:read:redemptions`,
`channel:read:subscriptions`, `moderator:read:followers`.

Target (8) scope list: all 5 above, plus `channel:read:polls`,
`channel:read:predictions`, and `channel:read:goals`.

**Walkthrough:**

1. Sign in to Twitch as **JestSayin96** (NOT BellmireBro — the
   broadcaster token belongs to JestSayin96) in any browser.
2. From the repo root on jestai, run:

   ```
   node tools\twitch_broadcaster_auth\broadcast_auth.cjs
   ```

   The helper prints a verification URL (`https://www.twitch.tv/activate`
   or similar) and a 6-char `user_code`. It then polls Twitch quietly.
3. Open the URL in the signed-in browser, enter the `user_code`,
   approve the 8 scopes you see on screen.
4. The helper finishes on its own within seconds of approval. It
   validates the new token end-to-end and REFUSES to commit unless
   every requested scope is present. On success it prints the next
   steps. On any failure it exits non-zero and nothing is written.
5. Close and restart Godot. Watch `godot.log` for:
   `TWITCH_EVENTSUB subscribed 14 of 16` (hype_train stays failed —
   Partner-only, not a scope issue; so 14 is the ceiling until Mr E
   hits Partner). Pre-F-D this read "12 of 14"; F-D added 2 goal subs.
6. Smoke test: Mr E starts a 15-second poll in jestsayin96 chat.
   BellmireBro should ACK. Same for a prediction. Then a Twitch
   community challenge (any type) — BellmireBro should ACK its begin
   and end lines.

**Rollback (if the restart looks wrong):**

```
copy "C:\Users\Jestsayin96\AppData\Roaming\Godot\app_userdata\Jests HD Medieval Adventure\twitch_token.json.prev" ^
     "C:\Users\Jestsayin96\AppData\Roaming\Godot\app_userdata\Jests HD Medieval Adventure\twitch_token.json"
```

Then restart Godot. The 8-of-14 state comes back.

Note: **Do NOT touch `user://twitch_bot_token.json`.** That's the
BellmireBro bot token (user:bot, user:read:chat, user:write:chat). The
helper does not touch it and neither should Mr E — only the
broadcaster token (JestSayin96's) needs re-minting.

---

## T-30 minutes (pre-show)

- [ ] Start the Godot game windowed (NOT headless):
      `C:\hd adventure\Godot_v4.7.2-stable_win64.exe --path "C:\hd adventure\jests-hd-medieval-adventure"`
      (laptop branch — this is where the engine lives; the `main`
      branch in `bellmire-sup` is the hub.)
- [ ] Open the live hub in a browser tab you'll keep on screen (not for
      the audience): https://jestsayin96.github.io/Bellmire-HD-stream/
      Sign in with Twitch, verify the snapshot panel updates within 15 s.
- [ ] Confirm BellmireBro is in jestsayin96's chat (the engine's
      `TwitchChat` autojoins on boot). No manual "online" post — the
      chat ACK queue in `twitch_eventsub.gd` will carry every viewer
      interaction once they arrive.
- [ ] Verify the HUD (on-stream overlay) shows town level + tier progress.
- [ ] (Mr. E) OBS scene set, mic/cam live, lower-thirds correct.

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

## Known-good state (SV-180, 11 Dec 2026 21:10 CT)

| Branch | Commit | Note |
|---|---|---|
| main | `39119397c` (10436) | SV-177 e13: Twitch avatar overlay on signed-in viewer's hero row + CSP widening |
| laptop | `463ccedab` (10466) | SV-179-A: 84 new ask topics for BellmireBro (21 → 105 total) |
| gh-pages | `80f271820` | Live hub: pub 147 (v=81 / v=65) |

Live hub URL: https://jestsayin96.github.io/Bellmire-HD-stream/

Supabase project: `paaukwaffaamazgrndbv`. Tables: `public.hub_actions`
(queue of viewer actions), `public.snapshot` (single row id=1 holding
the current town state as `payload` jsonb). Kind constraint has 56
frozen KINDs (see `docs/HUB_KIND_COVERAGE.md` and the snippet in the
wipe section above).

## Contingencies

- **Hub shows a snapshot that's older than 60 s** → Supabase snapshot
  cadence (15 s) is lagging. Check Supabase project status in the
  dashboard. SV can `execute_sql SELECT updated_at FROM public.snapshot
  WHERE id=1;`.
- **Viewer click doesn't produce a chat_line** → `hub_actions` row may
  be queued but not drained. Check engine logs. SV traces the path
  translate → decide → chat_line().
- **Supabase 4xx on a KIND** → CHECK constraint may have drifted. SV
  runs `SELECT pg_get_constraintdef(oid) FROM pg_constraint WHERE
  conname='hub_actions_kind_check'` and compares to the 56-kind list.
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
- **Twitch broadcaster OAuth expired mid-stream** → the engine
  auto-refreshes every 15 min before expiry. On a 401 it force-refreshes.
  If refresh fails (single-use refresh token was burned), Mr. E
  re-mints per Sprint D and drops the new JSON into
  `user://twitch_token.json`.
- **BellmireBro bot token expired** → same re-mint flow but for
  `user://twitch_bot_token.json`, scopes `user:bot`, `user:read:chat`,
  `user:write:chat`.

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
  rewards — the 6 Bellmire rewards (delve/fish/join/patch/rally/
  spotlight) were renamed `Bellmire: X` in SV-177 and should NOT be
  touched again. No posting as Mr. E's personal account. No channel
  settings changes from an agent.
- No chatty test from any scheduled task while Mr. E is LIVE on stream.
- Never force-push, rewrite history, or delete branches.
- music-studio repo is READ-ONLY.
- Never state a dungeon floor count.

---

## TODO for Mr. E (please fill in or confirm)

- [ ] OBS scene name + layout (SV/TL have no visibility here).
- [ ] Exact stream start time + target duration for the launch show.
- [ ] Upload `assets/bellmire_reward_icon.png` (112×112, 21 KB) to
      each of the 6 renamed Bellmire rewards via Twitch Creator
      Dashboard → Viewer Rewards → each `Bellmire:` reward → Edit →
      Change Image. Twitch Helix has NO public API for reward images
      so this must be done manually. (SV-177 e12 shipped the file;
      SV can't upload it for you.)
- [ ] Confirm all 6 renamed rewards show the `Bellmire:` prefix in
      the Twitch channel-point panel.
- [ ] (Optional) Sprint D re-auth (section above) if you want poll +
      prediction ACKs live. Not a launch blocker.
- [ ] Any pre-show announcements you want BellmireBro to post as free
      text (to be added to `data/commands.json` — SV/TL will wire).
- [ ] Any viewer-facing documentation (the hub's own help text covers
      sign-in; do you want a landing-page explainer linked from the
      stream description?).
