# AUDIO AUDIT — 4 Dec 2026 18:30 CT (SV-132)

Written in response to Mr. E's 17:26 CT call: "wolves don't sound like
wolves, magic is generic buzz, swords don't clash."

## 1. GROUND TRUTH ON DISK

`assets/audio/` holds a complete library — no synthesis, no placeholders:

| Dir | Files | Nature |
|-----|------:|--------|
| `amb/` | 8 | Positional ambience (river, market, forge, town_wind, ...) |
| `music/` | 22 | Beds + stings + festival + old RandomMind fallbacks |
| `rpg/` | 344 | The modern library — voices, monsters, animals, magic, combat, ui/econ |
| `sfx/` | 42 | Kenney UI/impact/coin/knife (pre-RPG era) |

All CC0 per `assets/audio/LICENSE.txt` (Kenney + RandomMind + custom).

## 2. ONE AUDIO SYSTEM, CODE-DRIVEN

`scripts/sfx.gd` (661 lines) owns the entire audio layer:
- `const SETS` (95 kinds) — maps each named kind to 1-6 file candidates.
- `const MUSIC` + `MUSIC_OLD` — mood beds (day/night/raid/delve/festival).
- `const BEDS` — 3 positional loops.
- `const STINGS` — victory + defeat.
- `AMBIENCE` — `amb/town_wind.ogg`.
- Call API: `Sfx.at(kind, pos, db)` for 3D, `Sfx.play(kind, db)` for 2D,
  `Sfx.victory()` / `Sfx.defeat()` / `Sfx.sting()`.

**No `AudioStreamGenerator` anywhere.** No procedural audio. All playback
is file-backed via `AudioStreamOggVorbis`. Zero `AudioStreamPlayer` nodes
in `.tscn` files — everything is instantiated in code from sfx.gd's pool.

Sfx is instantiated once by the town in `_ready`; `Sfx.live()` returns
null outside the town (test harness), and the static callers all no-op
when live is null — so there is no silent-crash surface here.

## 3. CALL SITES (55 total)

| Source | Lines | What's played | Verdict |
|--------|------:|---------------|---------|
| `animal.gd:450` | voice-table `vk` (dog_bark/whine, cat_meow, horse_neigh, boar_grunt, ...) | CORRECT — all map to existing `rpg/` files via SETS |
| `bestiary.gd:853-864` via `monster.gd:989,1000` | prefix match: dragon→dragon_roar, orc→orc_roar, skeleton→skeleton_rattle, etc. (15 creature types + 6 family fallbacks) | CORRECT — comprehensive mapping, no silent callers |
| `chatcmd.gd:5494` | UI event kind (menu_select, potion_drink, level_up) | CORRECT — all in SETS |
| `daylight.gd:124` | DAY_AIR = bird_chirp/crow_caw; NIGHT_AIR = owl_hoot/cricket_chirp | CORRECT |
| `delve.gd:4569-4630` (combat) | Ranger→bow_draw+arrow_shot+hit_impact; dagger/rogue→dagger_stab; else→sword_swing; hit on hard target→sword_clash, else hit_impact; shield_bash occasional | CORRECT — this is well-wired |
| `delve.gd:4569` (AMB) | bat_screech, spider_skitter, skeleton_rattle, ghost_wail | CORRECT |
| `delve.gd:3534,3684` (trap trigger) via `spec["sfx"]` from TRAP_DEFS | **MISMATCH — see §4** |
| `delve.gd:2404,2419,2740` (monster back-hits) | hardcoded "hit" (= impactPlate_light) | **MISMATCH — see §4** |
| `raids.gd:166-192` (war cries) | goblin→goblin_screech, orc→orc_roar, troll→troll_roar, skeleton→skeleton_rattle | CORRECT |
| `raids.gd:637,642,891,697,704,708` (raid melee) | "swing"/"hit_impact"/"sword_clash"/"horse_neigh" | CORRECT |
| `raids.gd:1393,1410` (crossbow) | "swing" → "hit_impact" | **MINOR MISMATCH — see §4** |
| `spells.gd:140` | `SOUND.get(actual, "spell")` | **FALLBACK MISMATCH — see §4** |
| `townsfolk.gd:436,495` | `voice_sex() + "_attack_yell"`, `voice_kind()` | CORRECT — male_/female_ voices in SETS |

## 4. MISMATCHES — WHERE SOUNDS GO GENERIC

### 4a. Dungeon traps (`delve.gd:3383-3391`)

Trap specs still carry pre-RPG kind strings from the Kenney era:

| Trap | Current sfx | Plays | Should be |
|------|-------------|-------|-----------|
| SpikeTrap | `"swing"` | `sfx/knifeSlice.ogg` | consider `sword_swing` or new `spikes_snap` |
| PressurePlate | `"ui"` | `sfx/click1.ogg` | OK — a plate click is a click |
| FireTrap | `"spell"` | `sfx/impactGlass_light_*.ogg` (glass tink) | **`fireball`** — crackling fire file exists |
| DartTrap | `"swing"` | `sfx/knifeSlice.ogg` | **`arrow_shot`** — a dart IS an arrow |
| BladeTrap | `"swing"` | `sfx/knifeSlice.ogg` | **`sword_swing`** |
| PitTrap | `"hit"` | `sfx/impactPlate_light.ogg` | OK or new `wood_crack` |
| PoisonDart | `"swing"` | `sfx/knifeSlice.ogg` | **`arrow_shot`** with pitch trim |
| Portcullis | `"hit"` | `sfx/impactPlate_light.ogg` (light tap) | NEW SOUND — heavy metallic clang (gap below) |
| SwarmTrap | `"swing"` | `sfx/knifeSlice.ogg` | **`spider_skitter`** or **`goblin_screech`** |

### 4b. Monster return-hits (`delve.gd:2404, 2419, 2740`)

Three hardcoded `Sfx.at("hit", ...)` calls play the Kenney impactPlate
when a monster's blow lands on a delver. Should be `hit_impact` to use the
RPG library, or `sword_clash` if the monster swings a blade.

### 4c. Spell fallback (`spells.gd:140`)

`Sfx.at(String(SOUND.get(actual, "spell")), hand, -2.0)` falls back to
`"spell"` = `sfx/impactGlass_light_*.ogg` — a glass tink. Every current
spell (bolt/chain/fire/frost/heal/renew/mend/ward/smite) is in SOUND, so
the fallback shouldn't fire today — but if any future spell forgets a
SOUND entry it plays glass. **Fix:** change default to `"mana_charge"`
(more spell-like) and audit for any unmapped `actual` strings.

### 4d. Raid crossbow (`raids.gd:1393, 1410`)

Crossbow fire uses `"swing"` (knife slice) then `"hit_impact"`. A crossbow
is closer to an arrow — rewire to `"bow_draw"` at 1393 and `"arrow_shot"`
at 1410, matching delve.gd's ranger pattern.

## 5. FILE-CONTENT RISK (OUTSIDE SCOPE — EAR CHECK NEEDED)

Mr. E's complaint "wolves don't sound like wolves" cannot be a wiring bug
— `wolf_growl` and `wolf_howl` are wired to `rpg/wolf_growl_[0-1].ogg` and
`rpg/wolf_howl_[0-1].ogg` respectively, correctly. Same for every monster
and animal kind. If a wolf doesn't sound like a wolf on stream, the file
contents on disk are mislabeled — these were all generated with Music
Studio v3.5.2 (per sfx.gd comment) and some may have come out wrong.

**This is file-content audit, not a code audit.** Only Mr. E (or a
computer-use session on jestai's Music Studio GUI) can verify by ear.
`docs/AUDIO_GAPS.md` lists suspected bad files for regeneration.

## 6. MUSIC

Every mood maps correctly:
- `day` → `music/bellmire_day.ogg`
- `night` → `music/bellmire_night.ogg`
- `raid` → `music/bellmire_raid.ogg`
- `delve` → `music/bellmire_delve.ogg`
- `festival` → `music/day_minstrel_dance.ogg` (RandomMind CC0)
- stings: `music/sting_victory.ogg`, `music/sting_defeat.ogg`

No music hooks are missing. The 22 files include 6 generated-for-Bellmire
beds + 2 stings + 14 RandomMind CC0 fallbacks (used via MUSIC_OLD when a
generated file is missing).

## 7. RECOMMENDED ORDER (for game-build lane)

1. **Rewire delve traps** (§4a) — 9 small string swaps in delve.gd. One
   lane cycle. Ship as `S297-traps-audio`.
2. **Rewire delve monster back-hits** (§4b) — 3 string swaps. Same cycle.
3. **Change spell fallback** (§4c) — 1 line. Same cycle.
4. **Rewire raid crossbow** (§4d) — 2 string swaps. Same cycle.
5. **File-content ear audit** (§5) — Mr. E's seat, via Music Studio GUI.
   See `docs/AUDIO_GAPS.md`.

Rollback tag `audio-audit-baseline-sv132` planted before any wiring, so
any swap is a `git revert` away.

## 8. WHAT SHOULD HAVE A SOUND AND DOESN'T

- Portcullis crash (currently "hit"; sounds like a light tap). NEW FILE.
- A dedicated "spikes_snap" for SpikeTrap (currently a knife slice). Optional — could ship with sword_swing.
- A dedicated "wood_crack" for PitTrap (currently impactPlate). Optional.

These three go in `docs/AUDIO_GAPS.md` for Mr. E's Music Studio pass.

## 9. WHAT WAS NOT AUDITED

- Hub `web/app.js` audio (the viewer-side hub makes no sound today; all
  audio is engine-side).
- `tools/_d22a_test.gd` / `tools/_d22b_test.gd` / `tools/_sfx_test.gd`
  — these are the test harness, not shipped play.
- Menu/UI chat lane sounds (chatcmd.gd:5494 uses dynamic kind — all seen
  kinds resolve in SETS, no silent callers measured in this pass).

Ship Date: 4 Dec 2026 18:30 CT  |  SV-132


## 4 Dec 2026 22:30 CT re-check (content)

sfx.gd is 661 lines; const SETS has 95 kinds (audit above said 661 lines / 95 kinds); AudioStreamPlayer appears 31 times across scripts/*.gd. Structure unchanged: code-driven, file-backed, no generator. S297 audio-wiring edits landed since this audit was drafted; AUDIO_GAPS.md targets not yet re-checked against them.
