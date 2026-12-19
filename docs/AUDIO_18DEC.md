# Audio and camera work, 18 Dec

## Files
15 music tracks, 2 weather loops, 48 voice takes, converted to OGG; list in `assets/audio/AUDIO_MANIFEST.md`.
The source folders were only read. The sources are 44.1 kHz stereo and were kept at that rate. Spare test tracks not copied.

## Wired (`scripts/soundtrack.gd`)
- One music slot: dragon > boss > fight > short piece > arena > festival > dungeon > shrine > menagerie > night > day.
  2 s crossfades, loop seams included; never more than two music streams. The old festival and day/raid music players are off.
- The brief's 120 s "jingles" are cut short in game: fanfare 6 s, pet adopt 10 s, victory 15 s, resub parade 30 s, tune 90 s.
- Voices: random take, one at a time, late after 8 s is dropped, music ducks 6 dB. Music -14 dB (cap), voices -6 dB.
- Rain and snow loops, 2 s fades, about 12 dB under the music.
- M opens the sound panel (all audio, music, voices, ambience), saved to `user://settings.json`. The game had no audio
  settings before, so this is new.
- "At the shrine" means a hero standing at the chapel. The candle shrine no longer appears.
- A victory theme plays after a raid, a delve that comes home, the arena beast and a lord's death, not after every skirmish.

## Missing
Not made yet, skipped or covered by a fallback: abyss, shadow hall, coven and season beds, sub feast, tavern 2 and 3,
spell and other stings, landmark bell, candle, defeat sting (the old one still plays), training ground.
No trigger for the shadow hall or coven beds. The game has no "wind" weather, so the wind loop plays for snow.

## Tested (visible run, test folder, saving off)
Every track found, crossfade and loop-seam volumes, ducking, voice queue, weather fades, settings save and mute, arena
and dragon priority, crier sequence. 78.3 FPS with the new player against 78.1 without (same run, switched off and on).
OBS and TikTok LIVE Studio were open and using a few percent of the GPU; the sound maker showed no GPU use when checked.

Not tested: nobody has listened to it. Not triggered live: fights, bosses, dungeon floors, festival, shrine, menagerie
welcome, season change, and the feast, joke, street, statue, phoenix, adoption, resub and scout lines from their events.
Nothing against real Twitch.

## Cameras
| measure (test folder) | before | after |
|---|---|---|
| Side panes: frames where the followed one trembles over 1.5 px | 10.1% | 0.2% |
| Side-to-side swings, all cameras, 150 s | 35 | 2 |
| Director cuts under 1.5 s after the previous one | 8 of 20 | 1 of 13 (the first) |

Each is one run, so the town differed between them. The main camera's follow-tremble test showed no clear difference.
Camera shake from blows is now off (`SHAKE` in `rts_camera.gd`).
