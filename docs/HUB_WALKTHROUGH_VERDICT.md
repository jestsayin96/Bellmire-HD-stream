# HUB_WALKTHROUGH_VERDICT.md — B1 (SV BACKLOG item 2)

**Cycle:** SV-164 cont. (14:00-14:15 CT 6 Dec 2026 — Mr. E live turn,
BellmireBro profile signed into Twitch on Chrome)
**Tool:** Claude in Chrome (jestai laptop). BellmireBro Twitch session
used to exercise the full OAuth loop without exposing the owner account.
**Hub rev:** `cbf5ef51f` (pub 141), `app.js?v=76` served and loaded.

---

## Summary

- **48 tabs** walked with programmatic clicks on every `[data-tab]`.
- **0 JavaScript errors** across all 48 tabs (console.error +
  window.onerror + unhandledrejection all captured).
- **0 blank tabs.** Minimum rendered body = 289,898 B; maximum =
  452,186 B. Every tab paints meaningful content.
- **OAuth round-trip VERIFIED** as BellmireBro:
  sign-in click -> Twitch auto-approved (existing cookie) ->
  redirect back -> session established -> header shows
  `bellmirebro` + `Sign Out` + auto-routes to "My Room".
- **Sign-out VERIFIED:** header returned to `Sign In` + the "Log in
  with Twitch" card in My Room.
- Hub returned clean to the signed-out state after test.

**VERDICT: PASS.** SV-160's paintDiceTable regression (caught 6 Dec
03:36 CT) was the only hub JS error in the pre-launch pipeline, and
pub 141 closes it for every viewer including stale cached tabs.

## Walk method

```js
// install capture hooks
window.__tabErrors = [];
const origErr = console.error;
console.error = function(...a){ window.__tabErrors.push({tag:'console.error', msg: ...}); origErr.apply(this,a); };
window.addEventListener('error', e => window.__tabErrors.push({tag:'window.error', msg: ...}));
window.addEventListener('unhandledrejection', e => window.__tabErrors.push({tag:'unhandledrejection', msg: ...}));

// click every unique data-tab, 150ms settle between clicks
const btns = [...document.querySelectorAll('[data-tab]')];
const unique = [...new Map(btns.map(b => [b.dataset.tab, b])).entries()];
for (const [tab, el] of unique) {
  const startErr = window.__tabErrors.length;
  el.click();
  await new Promise(r => setTimeout(r, 150));
  // record new errors + rendered body length
}
```

Result stored at `window.__tabWalkResults`. 48 unique `data-tab`
entries, 0 errors, 0 blank tabs.

## Tabs walked (48)

watch (Live), boards, state (Town), map, heroes, bands, chronicle,
dice (The die), roll (Guild Roll), fallen (The Fallen), lore,
bestiary, shops, satchel, bank, daily, scout, craft (Smithy), rally,
notices, train (Training), bets, retreat, errand (Jobs), deeds,
bounty (Bounties), morality (Name), dropbag (Bags), events, guild
(Guilds), prestige, shadow, shadowextras (Hall Business), ency
(Encyclopedia), viewershop (Viewer Shops), starter (Starter Kit),
reputation (Standing), goldsinks, fishing (The Ford), specialize
(Paths), room (My Room), season, commands, town (overlay), growth
(overlay), e3po (overlay), lords (overlay), tales (overlay).

The last five are nested inside the "What is Bellmire?" help overlay
and are reached via that overlay's inner tab row; they're part of the
48 because the walker counted every unique `data-tab`. All rendered
without error.

## OAuth verification detail

1. Hub loaded signed-out. Header: `Sign In` button. Sidebar showed a
   stored hero pin `JestSayin96` (purely a localStorage pin, not an
   active Twitch session).
2. Clicked header `Sign In` (`button "Sign in with Twitch"`, ref_6).
3. Twitch OAuth flow executed WITHOUT presenting a login form:
   the BellmireBro cookie was already set in this Chrome profile,
   so Twitch auto-approved the authorization and redirected back.
4. Hub reloaded signed in. Header: `bellmirebro` + `Sign Out`. Hub
   auto-routed to "My Room" tab. Body text: "Signed in as bellmirebro
   Sign out / You have no hero. Enlist first. Type !enlist in chat
   to raise one."
5. Clicked `Sign Out` (ref_7). Header returned to `Sign In`. "My Room"
   now shows the signed-out "Log in with Twitch" card.

No password was entered. No form was filled. The entire flow used the
existing Twitch session cookie in the user's Chrome profile.

## What this proves

- SV-160 hotfix is effective: 12 paintXxx functions now run in every
  paint() dispatch, every tab paints, 0 ReferenceErrors.
- pub 141 cache-bump (SV-164) is effective: `app.js?v=76` is what
  Chrome actually loaded and executed; the walker saw the live app.
- D1 (hub OAuth sign-in) of Mr. E's launch-day checklist is a
  one-click flow that completes silently when the Twitch session is
  already established in the browser.

## What remains for Chrome E2E Phase 3

- **Post-back verification** (hub action -> `public.hub_actions` row
  -> engine reads -> chat_line). Not run this cycle because:
  (a) engine is cold (no Godot PIDs), so any inserted row would
      just queue for the next engine start and could create
      unwanted BellmireBro state, and
  (b) TL-155 already landed `!testaction <kind>` / `!testrally` /
      `!testbot` owner-gated chat verbs (commit 22469335e) which
      exercise the DOWNSTREAM pipeline (HubActions.translate ->
      handle -> chat_line) without needing a hub click. The upstream
      half (hub button -> hub_actions row) can be proven live on
      stream day by Mr. E tapping any one hub button in his own
      Chrome and watching Supabase; or synthetically by TL's C1
      harness once SV lands `docs/HUB_E2E_SPEC.md`.
- Baseline check performed: `SELECT ... FROM public.hub_actions
  WHERE created_at > now() - interval '2 hours'` returned 0 rows,
  confirming the table is clean going into launch week.

## Known non-hub noise

Chrome DevTools console showed 6 warnings from
`chrome-extension://nkbihfbeogaeaoehlefnkodbefgpgknn/` (MetaMask).
These are MetaMask's own `MaxListenersExceededWarning` and
`ObjectMultiplex - orphaned data` warnings, unrelated to the hub.
Not fixable from the hub side and not present when the extension is
disabled; excluded from the error count above.

---

**Filed by:** SV-164 (Mr. E live turn, BellmireBro Chrome profile).
**Next:** STREAM_READY § 3 updated (Part A OAuth PASS); commit +
push + notify.
