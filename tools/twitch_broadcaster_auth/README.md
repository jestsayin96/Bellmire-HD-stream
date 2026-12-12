# tools/twitch_broadcaster_auth/

Standalone CLI helper that mints a NEW `user://twitch_token.json` for
Bellmire HD's broadcaster side, with the 8-scope list Sprints D + F-D
need (the 5 currently held + `channel:read:polls` +
`channel:read:predictions` + `channel:read:goals`).

Built for Sprint D of SV-179; see
`docs/STREAM_READY.md` → "Sprint D" for the user-facing walkthrough and
`claude/supervisor-dec12-SV177-178-179A-FULL-HANDOFF.md` for context.

## When to run it

- EventSub shows `subscribed 8 of 14` in `godot.log`, with
  `channel.poll.begin/end` and `channel.prediction.begin/end` failing
  with HTTP 403 "subscription missing proper authorization".
- You want BellmireBro to ACK polls and predictions in chat.

## When NOT to run it

- Mid-stream. Restart timing is the controlled variable; do this
  pre-show or well after.
- If `user://twitch_token.json` was already updated this session —
  rolling forward on top of a fresh token is fine, but you lose the
  rollback copy.

## Running it

From the repo root on jestai:

```
node tools\twitch_broadcaster_auth\broadcast_auth.cjs
```

The script prints a URL + 6-char `user_code`. Open the URL in any
browser signed in as **JestSayin96**, type the code, approve the
8 scopes. The script watches for the approval and finishes.

## What it does, in order

1. Resolves `client_id` from `local/twitch.cfg` at runtime. No argv,
   no env, no logging of the value beyond its first 4 chars.
2. POSTs to `https://id.twitch.tv/oauth2/device` with the 8-scope
   list. Prints the user code and URL.
3. Polls `https://id.twitch.tv/oauth2/token` every ~5s for approval.
4. On a successful mint, GETs `https://id.twitch.tv/oauth2/validate`
   and verifies every requested scope is in the returned list.
   Refuses to commit if any scope is missing.
5. Copies the old `user://twitch_token.json` to `twitch_token.json.prev`
   (a one-step rollback path).
6. Writes the new JSON atomically via tempfile + rename, using the
   same key shape the engine already reads
   (`access_token`, `refresh_token`, `expires_in`, `obtained_at`,
   `scope` as an array of strings, `token_type`).

## Safety notes

- The script NEVER prints `access_token` or `refresh_token` — not on
  success, not on failure. Only the `user_code`, which Twitch hands
  out as a human-entry secret that expires in ~30 minutes.
- There is no `client_secret` in play. The engine's refresh path at
  `scripts/twitch_eventsub.gd` line 227 doesn't send a secret, so the
  OAuth app is Public, and a public client's device grant accepts a
  bare `client_id`.
- Hard-fails loudly if Twitch returns no `refresh_token` (would mean
  the engine dies at the 4-hour expiry).

## Rollback

```
copy "C:\Users\Jestsayin96\AppData\Roaming\Godot\app_userdata\Jests HD Medieval Adventure\twitch_token.json.prev" ^
     "C:\Users\Jestsayin96\AppData\Roaming\Godot\app_userdata\Jests HD Medieval Adventure\twitch_token.json"
```

Then close and reopen Godot. `godot.log` should show
`TWITCH_EVENTSUB subscribed 8 of 14` again.

## Why not touch `music-studio/desktop/twitch-auth.cjs`?

That file is in the `music-studio` subtree which is READ-ONLY per
Mr E's standing orders. Its `SCOPES` constant is the bot token's
scope set anyway, not the broadcaster's, so copying it in place
would have been wrong. This helper lives in its own folder under
`tools/` and is written against the engine's existing token schema.

## Why not add the device-code flow to `scripts/twitch_eventsub.gd`?

That would have been Path 2 from the SV-179-D directive. SV picked
the CLI helper because:

- The engine is currently running with a healthy 8-of-14 token.
  Editing the engine means another Godot restart on top of the
  re-auth restart, and risks a parse error that takes the ACK
  stream offline longer than needed.
- Keeping the auth flow out-of-process means it can be rerun
  cheaply any time (e.g. if the bot ever needs its own expanded
  scope set, this tool copies trivially and changes the SCOPES
  constant).
- The engine already handles refresh correctly against whatever
  scope list the on-disk token carries — no engine change required
  for the subscriptions to start succeeding on the next boot.
