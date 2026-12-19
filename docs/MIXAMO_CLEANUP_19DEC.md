# Mixamo cleanup, 19 Dec

Result: no Mixamo file, raw or converted, is in any commit that would be pushed. Nothing was pushed.

## What was found
| file | commit | what it was |
|---|---|---|
| `assets/anim_mixamo/ubc_moves.res` | `ffd7521b` (its only file) | 50 retargeted clips (Mixamo, plus a few KayKit ones in the same file) |

Nothing else Mixamo-derived was in the 13 unpushed commits (no other animation, model or clip-named files).
Already on GitHub and **not** Mixamo: five shield `.fbx` files under `assets/gear/shields/` (Quaternius, CC0, commit
`b290520c`), and `docs/RUNNING.md`, which only shares its name with a clip.

## What was done
- `git branch backup-before-mixamo-cleanup` (local only, at the old tip `f366670f`).
- `git filter-branch --index-filter` over `origin/laptop..laptop`, `--prune-empty`: the commit that held the file
  disappeared and the later commits were rewritten. `refs/original` was deleted.
- The clips are now made by `tools/bake_mixamo.gd` into `assets/animation/mixamo_baked/` (git-ignored). The game loads
  them from there and, without them, plays the stand-ins and warns once.
- The export preset leaves out all of `tools/` (before: only `tools/_*`); the game only ever loads underscore tools.

## New commit hashes (origin/laptop `dfe51606` .. laptop)
| was | now | subject |
|---|---|---|
| 06cfee6f | 06cfee6f | phase A: welding and batching (unchanged) |
| 3751cdd2 | 3751cdd2 | phase A: raid stalls (unchanged) |
| 2535eabe | 2535eabe | phase C: retarget and wiring (unchanged, code only) |
| ffd7521b | removed | the clip library |
| 51d52ced | 19e69850 | phase B |
| d1f673ab | 5628ffda | phase D |
| da908f33 | ae8f7738 | phase F: cooldowns |
| 6c46500a | 6bac95c8 | phase E |
| ede4ed86 | 9aacbe20 | heroes, weapon errors, ignore file |
| 549a40cc | cbf7b340 | proofs |
| b78d100d | c5c43fa4 | balance and report |
| 085e1fa2 | c5f6b521 | soak counters |
| f366670f | 797606ab | round two report |
| new | fbacf6f3 | Mixamo cleanup |

This report is the commit after `fbacf6f3`.

## Verification
- `git log --all --stat -- assets/anim_mixamo` shows one commit, `ffd7521b`, on `backup-before-mixamo-cleanup` only.
- `git rev-list --objects` over every ref except that backup: 0 objects named `anim_mixamo`, `ubc_moves` or `mixamo_baked`.
- **Still on this PC:** the old objects remain reachable from the backup branch (and the reflog). A normal
  `git push origin laptop` does not send them. Do not use `git push --all` or `--mirror`. When you are happy, delete the
  backup with `git branch -D backup-before-mixamo-cleanup`.
- Clean bake (folder deleted first): 50 clips, compared key by key with the original: no differences.
- One dungeon fight, headless, with the folder: 0 script errors, no warning. With the folder moved away: 0 script
  errors, one warning, no missing-clip lines.
- Exe rebuilt at `C:\hd adventure\builds\BellmireHD\BellmireHD.exe`: contains the baked file; clean copy with an empty
  profile reaches the town, 0 script errors, no missing-clips warning, exit 0.
- Not checked: the animations by eye after the move (the data is identical), and the exe on screen.

## Public-repo scan of everything unpushed
| branch | unpushed commits | forbidden files (`twitch.cfg`, `.env`, `.fbx`, `.exe`, `.pck`, `builds/`, saves) | secrets or tokens |
|---|---|---|---|
| laptop | 13 plus this report | none | none |
| hub | 1 | none | none |

The scan is pattern based (file names, token shapes, secret-like assignments, gmail addresses). `C:\hd adventure\...`
paths appear in docs and tools; none carries a password. `mixamo_in\` was not touched.

## To push
```powershell
git -C "C:\hd adventure\jests-hd-medieval-adventure" push origin laptop
```

```powershell
git -C "C:\hd adventure\bellmire-hub" push origin hub
```

Pushing the hub is not deploying it: click through My Room first.
