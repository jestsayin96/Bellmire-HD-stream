# Every test or soak launch goes through here: its own user data folder (never the real one), no Twitch, no hub.
# usage: powershell -File tools\test_run.ps1 [extra godot args]
$repo = Split-Path -Parent $PSScriptRoot
$box = Join-Path (Split-Path -Parent $repo) 'jests_test_userdata\appdata'
New-Item -ItemType Directory -Force $box | Out-Null
$env:APPDATA = $box
$env:JESTS_NO_TWITCH = '1'
$godot = if ($env:GODOT) { $env:GODOT } else { 'D:\1game\Godot_v4.7.2-stable_win64_console.exe' }
& $godot --path $repo @args
