# Bellmire debug commands (fleet-only)

Owner-only chat verbs that exercise the hub → game pipeline without going through
Twitch IRC. These are NEVER reachable from live viewers: the dispatcher
(`scripts/chatcmd.gd`) gates them on the owner's Twitch numeric user id
`138821183`, or on any user id starting with `local_` (Mr E's keyboard via the
local chat box).

All three verbs landed in commit `22469335e` (TL-155 C2). This document is
hand-written against the authoritative source; `COMMANDS.md` stays generated
from `data/commands.json` and intentionally excludes owner-only verbs.

## The owner gate

Every verb below starts with the same two-line gate:

```gdscript
if user_id != "138821183" and not user_id.begins_with("local_"):
    return ""
```

A non-owner viewer sends the verb → the bot returns `""` → the dispatcher
publishes nothing. The gate is enforced in every single verb, not at a
higher level, so any future debug verb added to the dispatcher MUST repeat
this same gate.

Standing rule: debug verbs NEVER reach live Twitch IRC during a stream.
The gate is what makes that true; if ever a hero account owner id shows
up on stream, the gate needs re-review before shipping.

## `!testaction <kind>`

**Purpose:** fire a hub-action `kind` through `HubActions.translate` as if the
hub had queued it, without having to click through the hub UI.

**Source:** `scripts/chatcmd.gd`, under `"testaction":`.

**Argument:** a hub-action kind name. 56 kinds are valid; the authoritative
list is `HubActions.KINDS`.

**Behaviour:**

- `!testaction` (no arg) →
  `testaction: name a kind (56 valid in HubActions.KINDS).`
- `!testaction <bad_kind>` →
  `testaction: '<bad_kind>' is not a valid kind.`
- `!testaction <kind>` where `HubActions.translate(kind, {})` returns
  a `refuse` key →
  `testaction [<kind>]: refused -- <reason>`
- `!testaction <kind>` where the translate returns a `line` key →
  re-dispatches that line as if typed, after clearing `_last[user_id]` so
  rate-limiting doesn't swallow the chain.
- `!testaction <kind>` where the translate returns anything else
  (a bypass dict) →
  `testaction [<kind>]: bypass -- <dict-repr>`

**Example:**
```
!testaction enlist      # chains into the enlist command
!testaction rally_join  # should return a bypass dict (rally queued)
!testaction nope        # 'nope' is not a valid kind.
```

**When to use:** verifying a hub-action KIND registers, translates, and
either chains or refuses as designed. Faster than exercising the hub UI
for each KIND under test.

## `!testrally`

**Purpose:** a one-key shortcut that runs `HubActions.translate("rally_join", {})`
and prints the resulting bypass dict. Equivalent to
`!testaction rally_join` when `rally_join` returns a bypass.

**Source:** `scripts/chatcmd.gd`, under `"testrally":`.

**Argument:** none.

**Behaviour:**
`testrally [rally_join]: bypass -- <dict-repr>`

**When to use:** exercising the rally join path end-to-end without stepping
through the hub, especially useful during the C2 verdict pass since a
`rally_join` is one of the most common actions and its KIND's bypass shape
is worth eyeballing.

## `!testbot`

**Purpose:** quick status readout of the three live-game state pieces
whose health gate the whole run: the hero roster, the delve queue, and the
away list.

**Source:** `scripts/chatcmd.gd`, under `"testbot":`.

**Argument:** none.

**Behaviour:**
`testbot: roster=<OK|null> queue=<N> away=<N>`

- `roster=OK` means `roster` reference is non-null; `null` means autoload didn't resolve or was freed.
- `queue=N` is `delve_queue.size()`.
- `away=N` is `away.size()`.

**When to use:** sanity ping from a fresh chat session that the bot is
actually hearing you AND that the three roster/queue/away references are
alive. If this answers, you have a working chat→bot→chat round-trip; if it
doesn't, either the bot isn't signed in, the Send Chat Message scope is
missing, or the dispatcher never reached the owner gate.

## Adjacent: `!testbits`, `!testsub`, `!testpoints`

Three related debug verbs live in the same dispatcher but are gated
**local-only** (user id must start with `local_`), not owner-plus-local.
They fake a cheer / sub / channel-point redemption from Mr E's keyboard
via the local chat box; Twitch viewers (whose ids are not `local_*`) can
never reach them.

These are L17 harness verbs for the spotlight overlay path; see
`_test_spot` in the same file for the shape.

- `!testbits <amount>` — fake a cheer of `<amount>` bits.
- `!testsub <tier>` — fake a sub at `<tier>` (1/2/3/prime).
- `!testpoints <reward_title>` — fake a channel-point redemption with
  that title.

Not strictly C2 debug verbs, but they live beside `testaction`/`testrally`/
`testbot` and share the same no-live-viewer-reachable guarantee by virtue
of the local-only gate.

## Audit rules for new debug verbs

If a new debug verb is added to the dispatcher before launch:

1. Repeat the owner-OR-local gate verbatim at the top of the arm.
2. Never surface the verb in `data/commands.json` or any player-facing
   doc; `COMMANDS.md` will auto-exclude it because it's not in the data.
3. Add a stanza here under the same heading pattern as the three verbs
   above, citing the source line and example output.
4. If the verb can mutate game state (e.g. a new `testaction` that
   ONLY runs `handle` instead of just reporting translate's output),
   call that out in **bold** so it isn't used by accident mid-stream.
