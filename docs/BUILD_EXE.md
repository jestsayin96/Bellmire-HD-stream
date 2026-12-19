# Building the Windows executable

One command, from the repo folder (needs Godot 4.7.2 and its export templates, already installed on this PC):

```powershell
& "D:\1game\Godot_v4.7.2-stable_win64_console.exe" --headless --path . --export-release "Windows Desktop" "..\builds\BellmireHD\BellmireHD.exe"
```

- Output: `C:\hd adventure\builds\BellmireHD\` (outside the repo; `builds/` is also git-ignored).
- `README_LAUNCH.txt` beside the exe says where `twitch.cfg` goes. The exe holds no config, tokens or saves.
- Left out by the preset: `local/`, notes, snapshots, render folders, `opencode.json`, `assets/gear/armour` (unverified
  licence, only used by the old fallback bodies).
- After a change, rebuild with the same command; keep `README_LAUNCH.txt`.

## Checked 19 Dec
About 1.45 GB, one file. From a clean copy with an empty profile and Twitch off: reaches the town, no script errors,
quits with exit code 0 (50 s for start plus 1800 frames). The M panel and audio were not checked by hand in the exe.
