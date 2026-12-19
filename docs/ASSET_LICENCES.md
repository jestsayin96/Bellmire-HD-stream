# Asset licences (19 Dec)

Only licences that allow commercial use. Licence texts: `licenses/` (and each pack's own folder); index in `licenses/INDEX.md`.
The game's Credits screen (M panel) and the hub's Credits tab are built from `data/credits.json`; change that file when an asset is added.

| pack | author | source | licence | credit required | raw files kept out of git |
|---|---|---|---|---|---|
| KayKit Adventurers, Skeletons, Dungeon Remastered, hex and prop packs; KayKit animations | Kay Lousberg | https://kaylousberg.itch.io | CC0 1.0 | no | no |
| Universal Base Characters, Modular Outfits, Universal Animation Library 1 and 2 | Quaternius | https://quaternius.com | CC0 1.0 (the site's newer licence page differs: see licenses/INDEX.md) | no | yes |
| Monsters, farm animals, Ultimate Animated Animals, Nature, Fantasy Props MegaKit, weapons, Ultimate RPG items, Ultimate Animated Character Pack | Quaternius | https://quaternius.com | CC0 1.0 (same note) | no | no |
| RPG Audio, Impact Sounds, UI Audio, Graveyard Kit | Kenney | https://kenney.nl | CC0 1.0 | no | no |
| Medieval music pieces | RandomMind | https://opengameart.org | CC0 1.0 | no | no |
| Procedural sound effects, ambience, music beds and stings | Mr E's music-studio and this project | https://github.com/jestsayin96/music-studio | CC0 1.0 | no | no |
| Stylized Hit FX and Electric FX (BinbunVFX vol. 2) | Binbun | https://binbun3d.itch.io | CC0 1.0 | no | no |
| Toon Grass | Francisco Cidade | https://itch.io | CC0 1.0 | no | no |
| Screen FX and surface shaders | REEBOO Labs (AL RABIA KHALIFA HAMED AL-SHAQSI) | https://itch.io | REEBOO licence: commercial use in games allowed, no redistribution of files | no | yes |
| Creatures pack | Daniel Gruginski | https://opengameart.org | CC0 1.0 | no | no |
| Cute Pets and Wildlife (free sample) | Vuena | https://itch.io | CC0 1.0 | no | no |
| Low-Poly Animated Winter Animals | Code-Built Props | https://itch.io | CC0 1.0 | no | no |
| Grab3D basket | Grab3D | https://grab3d.co | CC0 1.0 | no | no |
| SquigglyFish fishing effects | SquigglyFish | https://itch.io | CC0 1.0 | no | no |
| Mixamo animations (clip names listed in `tools/bake_mixamo.gd`) | Adobe | https://www.mixamo.com | Mixamo terms: free to use in a game; neither raw nor converted files are passed on | no | yes, raw and converted: the repo holds only the bake script |
| Godot Engine | Juan Linietsky, Ariel Manzur and contributors | https://godotengine.org | MIT | yes | no |

The source URLs above are the authors' home pages where the exact pack page is not recorded in the repo.

## Kept out of git
`assets/local_only/` (Universal Base/Outfits/UAL, REEBOO): used on this PC and in the built game only. `mixamo_in/` and `assets/animation/mixamo_baked/` (the retargeted result): the built game includes it, the repo does not.

## Unverified, to settle
| folder | what is known | what was done |
|---|---|---|
| `assets/gear/custom/` | added by commit 79c0f364 as Mr E's Blender weapons; the matching `.blend` sources, with their work-in-progress copies dated April to May 2025, are on this PC in `Downloads\BlenderModels.zip` | kept, taken as his own work |
| `assets/gear/armour/` | commit 161ee70d records them as five Quaternius armour shells, taken from a pack whose `License.txt` read CC0 1.0, fitted in Blender | kept in the repo; still left out of the exe because only the old fallback bodies use them |
| `assets/characters/pantheon/jestiny.glb` | the channel's own character; see its README | kept |
