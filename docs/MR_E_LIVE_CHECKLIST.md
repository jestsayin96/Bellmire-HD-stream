# MR_E_LIVE_CHECKLIST.md — Launch-Day Pre-Flight + Go-Live

**Written:** SV-165 (10 Dec 2026, re-wake from blackout).
**Target:** You go live on Twitch in under 45 min of pre-flight.
**Call me if you hit a FAIL** — I'm in chat watching.

Hub serves clean right now (pub 141 `cbf5ef51f`, `app.js?v=76`,
`paintDiceTable` present, all three paths HTTP 200 — SV-165 verified
at wake). Game last green: 684 actions / 0 errors on 5 Dec playtest.

---

## THE TIMELINE (45-min pre-flight → Go Live)

### T-45 — Automatable pre-flight (SV in chat has already done this)
- [x] Hub `/`, `/app.js`, `/index.html` all HTTP 200
- [x] `app.js?v=76` served (no stale cache)
- [x] gh-pages HEAD `cbf5ef51f` (pub 141)
- [x] `main` + `laptop` 0 drift
- [x] No ghost Godot running
- [x] Supabase healthy (1 WARN non-blocking, 0 ERR)
- [x] `public.hub_actions` clean baseline (0 rows in last 2h at wake)

**You do nothing here. These flip red only if something broke.**

### T-30 — You launch the game interactively
On jestai (this laptop):
1. Open Godot 4.7.2 editor OR double-click `project.godot` in
   `C:\hd adventure\jests-hd-medieval-adventure` (laptop worktree
   is where live play runs — snapshot_pub pushes to Supabase from here).
2. **NOT headless.** Press F5 (Play) with `Town.tscn` as main scene,
   or use the normal Windows build (`Godot_v4.7.2-stable_win64.exe`).
3. Watch the stdout / Output panel for:
   - [ ] `TWITCH joined #jestsayin96` (twitch_chat.gd read-side up)
   - [ ] EventSub WebSocket connection line (twitch_eventsub.gd)
   - [ ] Supabase snapshot first push ("[snap] +N keys" or similar
         around 15s in)

**FAIL ladder:**
- Godot won't start → check `D:\1game\Godot_v4.7.2-stable_win64.exe`
  path still valid; otherwise point Steam/wherever to the 4.7.2 build.
- `TWITCH joined` never prints → `twitch_chat.gd` config not loaded;
  check `user://twitch.cfg` exists.
- EventSub connect line never appears → BellmireBro bot token
  missing or expired; see § Token Verification below.
- Snapshot never pushes → Supabase service key missing; see
  § Supabase Verification below.

### T-20 — Chat → BellmireBro reply (D2)
In your **own** Twitch chat (`twitch.tv/jestsayin96`, as JestSayin96):
1. Type `!testbot` (owner-only verb, TL-155 landed this — commit
   `22469335e`).
2. **Expected:** BellmireBro posts a reply within ~2 s showing
   roster / queue / away status.

If PASS → the `Send Chat Message` scope + bot token + rate-limited
queue all work.

**FAIL:**
- Nothing in chat → bot token expired or `eventsub = false` in
  twitch.cfg. See § Token Verification.
- Reply but as "TwitchBot" or similar → bot_user_id in twitch.cfg
  doesn't match BellmireBro's user_id (138821183? — check).

### T-15 — Hub action → engine (D1 + Phase 3 Part B)
BellmireBro's hub profile is already signed in on this laptop's
Chrome (set up Sat 6 Dec). Verify the OAuth loop still holds:
1. Open `https://jestsayin96.github.io/Bellmire-HD-stream/` in Chrome
   (not the built-in browser — real Chrome with the saved session).
2. If already signed in: skip to step 4.
3. Else click **Sign in with Twitch** in the header — expect
   auto-approval from the saved cookie (no password prompt).
4. **AS A TEST,** go to the Daily or Starter Kit tab and click one
   benign action button (checkin / claim-starter). This writes a row
   to `public.hub_actions`.
5. Watch the Godot Output for the engine picking up that row and
   emitting a `chat_line`. You should also see BellmireBro reply
   in your Twitch chat.

PASS = full loop (hub button → Supabase row → engine chat_line →
Twitch chat reply).

**FAIL:**
- Hub sign-in fails → run SV's walkthrough (`docs/HUB_WALKTHROUGH_VERDICT.md`)
  for context; probably Twitch session expired on Chrome.
- Row lands in `hub_actions` but engine ignores → `snapshot_pub.gd`
  isn't polling; restart Godot.
- Engine processes but BellmireBro doesn't post → broadcaster/bot
  token mismatch; see § Token Verification.

### T-10 — Channel-point redemption (D3)
Spend 500 of your own channel points on your own rewards:
1. In Twitch chat UI, click the channel-points button → redeem
   **Spotlight my hero**.
2. **Expected:** EventSub fires → engine handles → spotlight lane
   triggers on the game screen for ~15 s (lane highlight in OBS
   overlay too, see D4 below).

**IMPORTANT:** If you have no hero enlisted, the reward's prompt
tells viewers "Raise one first with !enlist." Either `!enlist`
yourself first or use `!testaction enlist` (C2 owner verb, 22469335e).

**FAIL:**
- Points deducted but nothing happens in game → EventSub subscription
  for `channel.channel_points_custom_reward_redemption.add` not
  active. Check `user://twitch_rewards.json` exists and maps all 7
  reward keys.
- Points not deducted → the reward wasn't created by Bellmire's own
  client_id. (Fightoverlay and other apps' rewards are intentionally
  ignored — never touched.)

### T-5 — OBS overlay (D4)
In OBS:
1. **Sources:** Game Capture / Window Capture pointed at the Godot
   window (confirm you see the Town render live).
2. **Hub overlay** (if you use it): browser source pointed at
   `https://jestsayin96.github.io/Bellmire-HD-stream/` with a tab-
   anchor to whatever view you want (Live, Chronicle, etc.).
3. **Spotlight test:** redeem one more channel point reward and
   confirm the spotlight banner / lane shows on the OBS preview,
   not just in the game window.
4. Audio levels: Godot capturing game audio, mic separate, bus mix
   balanced (your earlier tune: Music -14 dB, Sfx -12 dB,
   Ambience -20 dB — see `scripts/sfx.gd`).

### T-0 — GO LIVE
1. OBS → **Start Streaming**.
2. Open **Chat** in the OBS browser/widget or on second monitor.
3. Watch for the first viewer `!enlist`. First real hub_action
   should land within 60 s of stream live — the launch-day protocol
   guard from STREAM_READY § 9.

### T+1 min — First-5-minute monitor
Keep an eye on:
- Godot Output for any `ERROR` / `SCRIPT ERROR` / `Traceback`
- BellmireBro's reply latency (should be <2 s; if >5 s, rate limit
  is tightening — queue may be clogged)
- Supabase snapshot cadence (should be ~15 s; miss means engine
  stuttering)
- Chat: are viewers seeing their actions reflected?

If anything looks wrong, call me in this chat and I'll help triage
in real time.

---

## § Token Verification

Bellmire needs TWO Twitch OAuth tokens on this laptop:

| File | Account | Scopes |
|------|---------|--------|
| `user://twitch_token.json`     | JestSayin96 (broadcaster) | `bits:read`, `channel:read:subscriptions`, `moderator:read:followers`, `channel:read:redemptions` |
| `user://twitch_bot_token.json` | BellmireBro (bot)         | `user:write:chat` (Send Chat Message)         |

**Where `user://` lives on Windows:**
`C:\Users\Jestsayin96\AppData\Roaming\Godot\app_userdata\Jests HD Medieval Adventure\`

Check both files exist and were modified recently (refresh happens
every ~4 h). If either is missing / stale, Godot's Output will show
`401` lines and you'll need to re-run the OAuth flow for that account
through Twitch dev console (`dev.twitch.tv`), app client_id in
`user://twitch.cfg`.

Refresh tokens are **single-use** (public client). Never edit these
files by hand — Godot writes them atomically via .tmp → rename.

---

## § Supabase Verification

- Project: `paaukwaffaamazgrndbv`
- Live tables: `public.hub_actions`, `public.snapshot`
- Service key: `user://supabase.json` on this laptop. NOT in the
  repo. If missing, snapshot push 401s and the hub goes stale.
- Dashboard: https://supabase.com/dashboard/project/paaukwaffaamazgrndbv
- CHECK constraint on hub_actions: **56 kinds, FROZEN.** Any new KIND
  the engine tries to write beyond those 56 will 400. The 56 cover
  all shipping actions — no gap identified.

Quick live-test: redeem a channel point, watch the Table Editor for
`public.hub_actions` to see the row land. Snapshot's `updated_at`
should bump within 15 s.

---

## § Twitch App Verification

Twitch dev console: https://dev.twitch.tv/console

Bellmire has two apps:

1. **Bellmire Hub Login** (Confidential)
   - Client ID: `qofa1q25xnijkt747ijwwpk3bu78bx`
   - Redirect: the hub's OAuth callback (gh-pages)
   - Used by: the public hub page viewers sign in to
   - Confirm: still listed, status Active

2. **Bellmire engine** (Public, the one `twitch_eventsub.gd` uses)
   - Client ID: in `user://twitch.cfg` under `[twitch] client_id`
   - This is what signs the broadcaster + bot token refresh calls
   - Confirm: still listed, status Active

If either is suspended / deleted → you re-register via dev console.
Keep the client_id the same — hardcoded in config.

---

## § Rewards Registered?

The 7 Bellmire rewards (defined in `twitch_eventsub.gd` REWARDS):
`spotlight` (500), `delve` (400), `fish` (150), `join` (300),
`patch` (250), `rally` (600), `roll` (750). Registered by key under
Bellmire's own client_id (not fightoverlay).

Reward IDs (Twitch-assigned, written when first created) live at
`user://twitch_rewards.json`. On first run with EventSub enabled,
Bellmire creates any missing reward via Helix
`POST /channel_points/custom_rewards`.

Verify on your Twitch channel page: the reward tiles should be
visible in the viewer-facing channel points panel. If not: the
engine hasn't registered them → check Godot Output for Helix 4xx
lines on first startup.

**Forbidden words rule:** no Bellmire reward title may contain
any of: `boss monster spawn raid mob goblin horde loot drop chest
treasure invade titan` — these are fightoverlay's trigger words
and we never step on them.

---

## § The 10-Dec DAY-OF ROLLBACK LADDER

If something breaks live:

1. **Hub went 404 while OBS browser source was pointing at it** →
   SV takes it, applies CR-trap recovery per STREAM_READY § 10.
   You keep streaming the game window; viewers can still type
   `!enlist` etc. (anonymous IRC reads don't depend on the hub).

2. **BellmireBro stopped replying** → Godot Output will show
   `401` or `429`. Kill Godot, restart; token refresh runs on
   startup. If still broken: run the Twitch re-auth flow for the
   bot token (separate from broadcaster).

3. **Engine crashes** → Godot Output has the trace. Save/copy it,
   restart Godot with F5 — the state persists in Supabase, so
   viewers' heroes come back.

4. **Spotlight overlay doesn't show in OBS** → OBS source
   configuration, not a game bug. Check Game Capture / Window
   Capture is on the right window, allow transparency / allow
   click-through as needed.

5. **Nothing's working** → `End Streaming`, DM me from this chat,
   I'll triage. The hub stays live independent of your stream.

---

## § What this checklist does NOT cover (you decide separately)

- Scene composition, intro screen, outro screen
- Mic check, cam framing, your personal stream kit
- Social media announce / go-live post
- When to call it a night (a healthy first stream is 2-3 h, not 8)

---

## § Appendix: What viewers will do (so you can anticipate)

**Chat commands they can type:**
Every `!` command in `scripts/chatcmd.gd`. Expect the obvious ones
first: `!enlist`, `!hero`, `!stats`. BellmireBro replies in chat.
Repeated spam is rate-limited per-user (3s).

**Hub actions they can click:**
56 KINDs across all tabs. Representative: enlist, buy, wear,
specialize, party-join, quest-accept, bank-deposit, rally-join,
bet-place, retreat, daily-checkin. Each writes a row to
`public.hub_actions`, engine picks it up, chat_line and/or
snapshot update follows.

**Channel point redemptions:**
7 Bellmire rewards (above). spotlight + rally also fire the
visual spotlight lane on the game screen.

**Bits cheers:** route to `spotlight(uid, "bits", ...)` — handled
by the spotlight lane. **BITS RULE: Bits are FREE as JestSayin96
in your own chat. BellmireBro's account PAYS for bits, so never
use BellmireBro to test bits.**

**Follows + subs:** Chronicle line only (follows), spotlight +
Chronicle (subs).

---

*Filed by SV-165 at launch-day re-wake. Call me in chat with any
question — I'm up and watching.*
