# Hub deploy 121

Prepared, checked, **not pushed**. Branch `deploy-hub-121` (commit `a3ca3442`) in `C:\hd adventure\hub-deploy`, built from
`origin/main` at `0a3036ae` (deploy-hub-120).

## Files (7, all hub files)
| file | what changes for a viewer |
|---|---|
| `index.html` | new Skills and Credits tabs; script and style versions bumped to 121 |
| `app.js` | My Room lists your hero's abilities with rest timers; a signed-in viewer is no longer told they have no hero before the town's data arrives |
| `skills.js` (new) | draws the Skills tab |
| `data/abilities.js` (new) | the 15 classes' abilities and paths |
| `data/credits.js` (new) | the list behind the Credits tab |
| `style.css` | styles for the new lists |
| `data/commands.json` | 15 chat answers for "what does a knight get" and the like |

Nothing else differs between `origin/main` and `hub`, so no file was left out. This report and its pictures are on
`hub` only.

## Fixed while preparing it
`style.css` had changed but `index.html` still asked for `style.css?v=75`, so returning visitors would have kept the old
styles. Bumped to `?v=121` on `hub` (commit `053186ed`) before building the deploy branch.

## Checks
- `git diff --stat origin/main deploy-hub-121`: exactly the seven files.
- Added lines scanned for secrets, tokens, `twitch.cfg`, `.env`, `.fbx`, `.exe`, `.pck`, local paths, Mixamo and the
  baked-animation folder: no hits.
- The deploy folder as it is, served on localhost, signed out, reading the live town: no console errors; 15 class chips;
  `style.css?v=121`; My Room asks you to sign in.
- A throwaway copy with every server call faked and a made-up signed-in hero (nothing left this PC):
  - all 52 tab buttons clicked, no script errors;
  - Skills: 15 classes, 2 abilities each, 30 in all;
  - My Room: the knight's abilities, one counting down, one ready;
  - an old-style snapshot (no `cooldowns`): both show ready, no errors;
  - phone width (375 px): no sideways scroll.
- Pictures I looked at: `docs/hub_deploy_121/`.

No sign-in was done, so the real Twitch sign-in and the order queue were not exercised.

## Worth knowing
- **The rest timers will usually say "ready".** The game publishes about once a minute and abilities rest 7 to 30 seconds,
  so most timers have run out by the time a viewer sees them. Nothing is wrong on screen, but it is not truly live.
  Making it live needs the game to publish more often in a fight (not done).
- Timers need the new game build; with an older one the list shows everything as ready.
- The Skills tab and chat answers say paths open at level 10, which is true of the current game code.

## To deploy (you run this)
```powershell
git -C "C:\hd adventure\hub-deploy" push origin deploy-hub-121:main
```

## To roll back
Run these one at a time; the result on `main` is exactly the tree of `0a3036ae`, with no force push:
```powershell
git -C "C:\hd adventure\hub-deploy" fetch origin
```
```powershell
git -C "C:\hd adventure\hub-deploy" switch -c rollback-hub-121 origin/main
```
```powershell
git -C "C:\hd adventure\hub-deploy" revert --no-edit a3ca3442
```
```powershell
git -C "C:\hd adventure\hub-deploy" push origin rollback-hub-121:main
```

`hub` itself is two commits ahead of `origin/hub` (the version bump and this report):
```powershell
git -C "C:\hd adventure\bellmire-hub" push origin hub
```
