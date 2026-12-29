@echo off
rem Playable mode. Works on a COPY of the live saves; Twitch and the hub are off; nothing is saved.
setlocal
set "REPO=%~dp0."
set "LIVE=%APPDATA%\Godot\app_userdata\Jests HD Medieval Adventure"
for %%I in ("%~dp0..\jests_play_userdata\appdata") do set "BOX=%%~fI"
set "COPY=%BOX%\Godot\app_userdata\Jests HD Medieval Adventure"
if not exist "%COPY%" mkdir "%COPY%"
rem only game saves are copied, never a login or key file
for %%F in (roster settings town_stats supporters guilds reputation exchange gold_sinks town_signs) do if exist "%LIVE%\%%F.json" copy /y "%LIVE%\%%F.json" "%COPY%\%%F.json" >nul
set "APPDATA=%BOX%"
set JESTS_PLAY=1
set JESTS_NO_TWITCH=1
set JESTS_NO_PERSIST=1
if "%GODOT%"=="" set "GODOT=D:\1game\Godot_v4.7.2-stable_win64.exe"
"%GODOT%" --path "%REPO%" res://Boot.tscn %*
