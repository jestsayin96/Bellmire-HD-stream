# World reset, 18 Dec. **Not run on the live files. It waits for your yes.**

Tool: `tools/world_reset.gd`. The per-hero dry run on a copy of today's saves is in
[RESET_DRY_RUN_18DEC.md](RESET_DRY_RUN_18DEC.md). Heroes are numbered there, not named.

## What it does
- Every hero back to level 1 with the starting kit: plain steel, leather, 50 gold, 1 potion, 2 oil, fresh stat rolls.
- **Keeps** name, Twitch ID, calling, path, people, voice, look, avatar.
- **Keeps** what channel points bought (`points_bought`: familiar and its name and hat, cloak dye, coven).
- Clears bank, potions above 3, oil, materials, brews, bounties, errands, reputation, guild and order membership,
  pets not bought with points, gold-spend totals, Exchange listings, town stats, dice history, dropped bags.
- Keeps the memorial of the fallen and the bits patrons.
- `--apply` copies every save file to `reset_backup_<time>/` first, and removes the `.bak` and `.day` copies so an
  old one cannot be restored over the new world.
- It refuses any folder outside the test folder unless `--live` is given.

## Channel-point audit: what each old reward leaves behind
| reward | lasting mark |
|---|---|
| Spotlight, Delving, Fishing, Join the delve, Teleport | none |
| Rally | 10-minute boost |
| Roll for me | a town effect, not on the hero |
| Reclaim my bag | gives back the hero's own gear |
| Patch up my hero | **one potion**, not marked as bought. Choice made: each hero keeps the potions they hold, up to 3 |
| New rewards (rename, dye, coven) | recorded in `points_bought`, kept |

No channel-point reward has ever sold a change of calling, so there is nothing to refund there.

## Change of calling
**300 gold, once every 7 days** (was 200, any time). A path, once chosen, still locks the calling. The reset clears
the 7-day wait.

## To run it for real (after you say yes, with the game closed)
Dry run on the real saves, writes nothing:

```powershell
& "D:\1game\Godot_v4.7.2-stable_win64_console.exe" --headless --path "C:\hd adventure\jests-hd-medieval-adventure" -s tools/world_reset.gd -- --dir "$env:APPDATA\Godot\app_userdata\Jests HD Medieval Adventure" --live
```

Add `--apply` to that line to do it.

The hub's saved snapshot and request queue are in Supabase and are not touched; the game republishes the snapshot
when it next runs.

## Added by Phase B
`supporters.json` (bits, subs, gifts, plaques, drinks, titles, the bell tower) is not touched by the reset, and the
hub claim uses no new database columns or kinds.
