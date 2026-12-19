class_name Bestiary
extends RefCounted
## What haunts each depth. Ported from the old game's bestiary.gd (TYPES,
## STRAINS, BOSS_DEFS, DEPTHS, next_boss - numbers and canon unchanged) and
## widened with the six owned Quaternius creatures the old game never used
## (rat, spider, frog, snake, wasp, imp, puglin). Bosses are canon - the eight
## lords from NOTES.md - so none are invented here.
##
## Size is given as a REAL HEIGHT in metres ("h"); Monster scales each body to
## it from its measured bounds (the source files range from a 0.9 m puglin to a
## 7 m rat). Strain scale multiplies the height.

const SKL := "res://addons/kaykit_character_pack_skeletons/Characters/gltf/"
const QUAT := "res://addons/quaternius_monsters/"
const MON := "res://assets/monsters/"
const ADV := "res://addons/kaykit_character_pack_adventures/Assets/gltf/"
## SV-184: the Jestiny pantheon lives under assets/characters/pantheon/ because
## she is a nemesis character (not a monster), generated via ComfyUI Pixal3D &
## TRELLIS.2 from jestiny_01_front.png, decimated with gltfpack to 28K faces +
## 1024 textures. Static body (no armature) - Monster gives it a procedural
## step-and-rock gait in _process() when _ap == null.
const PAN := "res://assets/characters/pantheon/"

const A_KAY := {"idle": "Idle", "walk": "Walking_A", "run": "Running_A", "attack": "1H_Melee_Attack_Chop",
                "cast": "Spellcast_Shoot", "die": "Death_A", "hit": "Hit_A"}
const A_BAT := {"idle": "Bat_Flying", "walk": "Bat_Flying", "run": "Bat_Flying", "attack": "Bat_Attack", "attack2": "Bat_Attack2", "die": "Bat_Death", "hit": "Bat_Hit"}
const A_SLIME := {"idle": "Slime_Idle", "walk": "Slime_Walk", "run": "Slime_Walk", "attack": "Slime_Attack", "die": "Slime_Death"}
const A_BONES := {"idle": "Skeleton_Idle", "walk": "Skeleton_Running", "run": "Skeleton_Running", "attack": "Skeleton_Attack", "die": "Skeleton_Death", "rise": "Skeleton_Spawn"}
const A_DRAGON := {"idle": "Dragon_Flying", "walk": "Dragon_Flying", "run": "Dragon_Flying", "attack": "Dragon_Attack", "attack2": "Dragon_Attack2", "die": "Dragon_Death", "hit": "Dragon_Hit"}
const A_RAT := {"idle": "Rat_Idle", "walk": "Rat_Walk", "run": "Rat_Run", "attack": "Rat_Attack", "die": "Rat_Death"}
const A_SPIDER := {"idle": "Spider_Idle", "walk": "Spider_Walk", "run": "Spider_Walk", "attack": "Spider_Attack", "die": "Spider_Death"}
const A_FROG := {"idle": "Frog_Idle", "walk": "Frog_Jump", "run": "Frog_Jump", "attack": "Frog_Attack", "die": "Frog_Death"}
const A_SNAKE := {"idle": "Snake_Idle", "walk": "Snake_Walk", "run": "Snake_Walk", "attack": "Snake_Attack", "die": "Snake_Death"}
const A_WASP := {"idle": "Wasp_Flying", "walk": "Wasp_Flying", "run": "Wasp_Flying", "attack": "Wasp_Attack", "die": "Wasp_Death"}
## Imp and Puglin ship rigged but with NO animations. Their rig is the
## Quaternius Universal rig, so they borrow the owned Universal Animation
## Library (UAL1/UAL2 in assets/monsters) - Monster grafts it on at load.
const A_UAL := {"idle": "Idle", "walk": "Walk", "run": "Jog_Fwd", "attack": "Sword_Attack",
                "cast": "Spell_Simple_Shoot", "die": "Death01", "hit": "Hit_Chest", "ual": true}

## hp/atk/spd are MULTIPLIERS on the floor's base difficulty (old game);
## scale = real-size normaliser; lift = hover height for flyers
const TYPES := {
    "minion":  {"name": "skeleton minion", "path": SKL + "Skeleton_Minion.glb", "anims": A_KAY, "hp": 0.8, "atk": 0.9, "spd": 4.2, "h": 1.6, "lift": 0.0, "hand": ADV + "axe_1handed.gltf", "off": ADV + "shield_round.gltf", "family": "undead"},
    "warrior": {"name": "skeleton warrior", "path": SKL + "Skeleton_Warrior.glb", "anims": A_KAY, "hp": 1.2, "atk": 1.1, "spd": 3.9, "h": 1.8, "lift": 0.0, "hand": ADV + "axe_2handed.gltf", "off": "", "family": "undead"},
    "cutpurse":{"name": "skeleton rogue", "path": SKL + "Skeleton_Rogue.glb", "anims": A_KAY, "hp": 0.9, "atk": 1.2, "spd": 4.8, "h": 1.6, "lift": 0.0, "hand": ADV + "dagger.gltf", "off": ADV + "dagger.gltf", "family": "undead"},
    "warlock": {"name": "skeleton mage", "path": SKL + "Skeleton_Mage.glb", "anims": A_KAY, "hp": 0.8, "atk": 1.5, "spd": 3.6, "h": 1.8, "lift": 0.0, "hand": ADV + "staff.gltf", "off": "", "casts": true, "family": "undead"},
    "slime":   {"name": "slime", "path": QUAT + "Slime.glb", "anims": A_SLIME, "hp": 1.4, "atk": 0.7, "spd": 2.4, "h": 1.0, "lift": 0.0, "family": "ooze"},
    "bat":     {"name": "cave bat", "path": QUAT + "Bat.glb", "anims": A_BAT, "hp": 0.5, "atk": 0.8, "spd": 6.2, "h": 0.9, "lift": 1.8, "family": "beast"},
    "bones":   {"name": "risen bones", "path": QUAT + "Skeleton.glb", "anims": A_BONES, "hp": 1.0, "atk": 1.0, "spd": 4.4, "h": 1.8, "lift": 0.0, "hand": ADV + "sword_1handed.gltf", "off": ADV + "shield_badge.gltf", "family": "undead"},
    "rat":     {"name": "giant rat", "path": MON + "Rat.glb", "anims": A_RAT, "hp": 0.6, "atk": 0.7, "spd": 5.6, "h": 0.55, "lift": 0.0, "family": "beast"},
    "spider":  {"name": "cave spider", "path": MON + "Spider.glb", "anims": A_SPIDER, "hp": 1.0, "atk": 1.2, "spd": 4.6, "h": 0.7, "lift": 0.0, "family": "beast"},
    "frog":    {"name": "bog frog", "path": MON + "Frog.glb", "anims": A_FROG, "hp": 1.1, "atk": 0.9, "spd": 3.4, "h": 0.8, "lift": 0.0, "family": "beast"},
    "snake":   {"name": "pit viper", "path": MON + "Snake.glb", "anims": A_SNAKE, "hp": 0.7, "atk": 1.3, "spd": 4.0, "h": 0.9, "lift": 0.0, "family": "beast"},
    "adder":   {"name": "scar adder", "path": MON + "Snake_Angry.glb", "anims": A_SNAKE, "hp": 0.9, "atk": 1.5, "spd": 4.4, "h": 1.0, "lift": 0.0, "family": "beast"},
    "wasp":    {"name": "blood wasp", "path": MON + "Wasp.glb", "anims": A_WASP, "hp": 0.4, "atk": 1.1, "spd": 6.8, "h": 0.6, "lift": 1.5, "family": "beast"},
    "imp":     {"name": "imp", "path": MON + "Imp.glb", "anims": A_UAL, "hp": 0.7, "atk": 1.3, "spd": 5.0, "h": 1.3, "lift": 0.6, "casts": true, "family": "fiend"},
    "puglin":  {"name": "puglin", "path": MON + "Puglin.glb", "anims": A_UAL, "hp": 0.9, "atk": 0.9, "spd": 4.4, "h": 0.9, "lift": 0.0, "family": "fiend"},
}
## ---- Work plan 2, L1: new creatures from CC0 bodies already owned (KayKit
## Skeletons + its own weapon set, KayKit Adventurers, the Quaternius dragon and
## slime). Nothing here is a lord; each is named in the old game's plain voice
## and fits the scar: the guild's own dead, the bone garrison, the wyrm's brood.
const SKA := "res://addons/kaykit_character_pack_skeletons/Assets/gltf/"
const ADVC := "res://addons/kaykit_character_pack_adventures/Characters/gltf/"
const A_SKL := {"idle": "Idle", "walk": "Walking_D_Skeletons", "run": "Running_A", "attack": "1H_Melee_Attack_Chop",
                "cast": "Spellcast_Shoot", "die": "Death_C_Skeletons", "hit": "Hit_A", "rise": "Skeletons_Awaken_Floor",
                "summon": "Spellcast_Summon"}
const A_BOW := {"idle": "2H_Ranged_Aiming", "walk": "Walking_D_Skeletons", "run": "Running_A", "attack": "2H_Ranged_Shoot",
                "die": "Death_C_Skeletons", "hit": "Hit_A", "rise": "Skeletons_Awaken_Floor"}
const A_GUARD := {"idle": "Blocking", "walk": "Walking_D_Skeletons", "run": "Running_A", "attack": "Block_Attack",
                  "die": "Death_C_Skeletons", "hit": "Block_Hit", "rise": "Skeletons_Awaken_Floor"}
const CC0M := "res://assets/monsters/cc0/"
const A_CC_BITE := {"idle": "Idle", "walk": "Walk", "run": "Run", "attack": "Bite", "die": "Death", "hit": "Hit"}
const A_CC_HYDRA := {"idle": "Idle", "walk": "Walk", "run": "Run", "attack": "Bite", "attack2": "TripleBite", "die": "Death", "hit": "Hit"}
const A_CC_CRAWL := {"idle": "Idle", "walk": "Crawl", "run": "Crawl", "attack": "Lunge", "die": "Death", "hit": "Hit"}
const A_CC_OOZE := {"idle": "Idle", "walk": "Crawl", "run": "Crawl", "attack": "Lash", "die": "Death", "hit": "Hit"}
const A_QM := {"idle": "Idle", "walk": "Walk", "run": "Run", "attack": "Punch", "die": "Death", "hit": "HitReact"}
const A_QM_FLY := {"idle": "Flying_Idle", "walk": "Flying_Idle", "run": "Fast_Flying", "attack": "Headbutt", "die": "Death", "hit": "HitReact"}
const A_QM_BLOB := {"idle": "Idle", "walk": "Walk", "run": "Walk", "attack": "Bite_Front", "die": "Death", "hit": "HitRecieve"}
const NEW_TYPES := {
    "bowman":     {"name": "bone bowman", "path": SKL + "Skeleton_Minion.glb", "anims": A_BOW, "hp": 0.7, "atk": 1.0, "spd": 3.8, "h": 1.6, "lift": 0.0,
                   "hand": SKA + "Skeleton_Crossbow.gltf", "off": "", "family": "undead",
                   "ways": {"ranged": 8.5, "shot": "bolt_bone"}, "homes": ["barracks", "keep", "prison"]},
    "sentinel":   {"name": "bone sentinel", "path": SKL + "Skeleton_Warrior.glb", "anims": A_GUARD, "hp": 1.3, "atk": 0.9, "spd": 3.2, "h": 1.9, "lift": 0.0,
                   "hand": SKA + "Skeleton_Blade.gltf", "off": SKA + "Skeleton_Shield_Large_A.gltf", "family": "undead",
                   "ways": {"guard": 3}, "homes": ["keep", "treasury", "barracks"]},
    "gravecaller":{"name": "gravecaller", "path": SKL + "Skeleton_Mage.glb", "anims": A_SKL, "hp": 0.9, "atk": 1.2, "spd": 3.4, "h": 1.85, "lift": 0.0,
                   "hand": SKA + "Skeleton_Staff.gltf", "off": "", "casts": true, "family": "undead", "tint": Color(0.80, 0.90, 0.76), "glow": Color(0.12, 0.50, 0.25),
                   "ways": {"ranged": 7.0, "raise": 2}, "homes": ["crypt", "shrine", "tomb"]},
    "lost":       {"name": "lost delver", "paths": [ADVC + "Knight.glb", ADVC + "Barbarian.glb", ADVC + "Rogue_Hooded.glb"], "path": ADVC + "Knight.glb",
                   "anims": A_KAY, "hp": 1.1, "atk": 1.2, "spd": 4.2, "h": 1.75, "lift": 0.0,
                   "hand": ADV + "sword_1handed.gltf", "off": "", "family": "the fallen", "tint": Color(0.80, 0.86, 0.94), "glow": Color(0.12, 0.20, 0.32),
                   "ways": {"grudge": true}, "homes": ["prison", "fogbound", "keep"]},
    "whelp":      {"name": "grave-whelp", "path": QUAT + "Dragon.glb", "anims": A_DRAGON, "hp": 1.0, "atk": 1.3, "spd": 4.6, "h": 2.3, "lift": 1.0,
                   "family": "wyrm", "tint": Color(0.86, 1.0, 0.86),
                   "ways": {"breath": 2.8}, "homes": ["firepit", "crypt", "keep"]},
    "emberwhelp": {"name": "ember whelp", "path": QUAT + "Dragon.glb", "anims": A_DRAGON, "hp": 0.9, "atk": 1.5, "spd": 4.8, "h": 2.2, "lift": 1.0,
                   "family": "wyrm", "tint": Color(1.0, 0.36, 0.20), "glow": Color(0.55, 0.12, 0.02),
                   "ways": {"breath": 2.6, "breath_st": "burning", "breath_el": "fire"}, "homes": ["firepit", "keep"]},
    "frostwhelp": {"name": "frost whelp", "path": QUAT + "Dragon.glb", "anims": A_DRAGON, "hp": 1.2, "atk": 1.1, "spd": 4.0, "h": 2.4, "lift": 1.0,
                   "family": "wyrm", "tint": Color(0.42, 0.74, 1.0), "glow": Color(0.06, 0.24, 0.55),
                   "ways": {"breath": 2.6, "breath_st": "slowed", "breath_el": "frost"}, "homes": ["crypt", "flooded"]},
    "bogwhelp": {"name": "bog whelp", "path": QUAT + "Dragon.glb", "anims": A_DRAGON, "hp": 1.4, "atk": 1.0, "spd": 3.6, "h": 2.5, "lift": 1.0,
                   "family": "wyrm", "tint": Color(0.40, 0.78, 0.18), "glow": Color(0.10, 0.28, 0.02),
                   "ways": {"breath": 2.8, "breath_st": "slowed", "breath_el": ""}, "homes": ["flooded", "grassland"]},
    "ashwhelp": {"name": "ash whelp", "path": QUAT + "Dragon.glb", "anims": A_DRAGON, "hp": 0.8, "atk": 1.2, "spd": 5.4, "h": 2.0, "lift": 1.0,
                   "family": "wyrm", "tint": Color(0.30, 0.29, 0.31), "glow": Color(0.30, 0.10, 0.05),
                   "ways": {"breath": 3.0, "breath_st": "blinded", "breath_el": ""}, "homes": ["prison", "workshop"]},
    "slimeling":  {"name": "slimeling", "path": QUAT + "Slime.glb", "anims": A_SLIME, "hp": 0.35, "atk": 0.5, "spd": 3.6, "h": 0.5, "lift": 0.0,
                   "family": "ooze", "homes": []},
    # ---- Dec 15 CC0 batch (Creatures_Godot, Daniel Gruginski, CC0): rigged + animated bodies, coat PNG laid on by Monster ("skin")
    "centipede":  {"name": "giant centipede", "path": CC0M + "Centipede.glb", "anims": A_CC_BITE, "hp": 0.9, "atk": 1.3, "spd": 5.4, "h": 0.32, "lift": 0.0,
                   "skin": {"Body": CC0M + "T_Centipede.png"}, "family": "beast", "ways": {"venom": 5.0}, "homes": ["wood", "grassland", "fogbound"]},
    "ooze":       {"name": "dungeon ooze", "path": CC0M + "Ooze.glb", "anims": A_CC_OOZE, "hp": 1.6, "atk": 0.9, "spd": 2.2, "h": 1.2, "lift": 0.0,
                   "skin": {"Body": CC0M + "T_Ooze.png", "Contents": CC0M + "T_OozeContents.png"}, "family": "ooze", "ways": {"splits": 2}, "homes": ["flooded", "mess"]},
    "orc":        {"name": "orc brute", "path": CC0M + "quat/Orc.gltf", "anims": A_QM, "hp": 1.6, "atk": 1.3, "spd": 3.4, "h": 2.0, "lift": 0.0,
                   "family": "beast", "homes": ["barracks", "mess", "keep"]},
    "skullorc":   {"name": "skull orc", "path": CC0M + "quat/OrcSkull.gltf", "anims": A_QM, "hp": 1.5, "atk": 1.4, "spd": 3.6, "h": 2.0, "lift": 0.0,
                   "family": "undead", "homes": ["barracks", "keep", "prison"]},
    "fiend":      {"name": "horned fiend", "path": CC0M + "quat/Fiend.gltf", "anims": A_QM, "hp": 1.7, "atk": 1.5, "spd": 4.0, "h": 2.1, "lift": 0.0,
                   "family": "fiend", "homes": ["prison", "keep"]},
    "bluefiend":  {"name": "pit fiend", "path": CC0M + "quat/BlueFiend.gltf", "anims": A_QM, "hp": 2.2, "atk": 1.7, "spd": 3.8, "h": 2.3, "lift": 0.0,
                   "family": "fiend", "homes": ["prison", "treasury"]},
    "tribal":     {"name": "cave raider", "path": CC0M + "quat/Tribal.gltf", "anims": A_QM, "hp": 1.0, "atk": 1.2, "spd": 4.4, "h": 1.7, "lift": 0.0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "wraith":     {"name": "wraith", "path": CC0M + "quat/Wraith.gltf", "anims": A_QM_FLY, "hp": 1.1, "atk": 1.4, "spd": 4.6, "h": 1.9, "lift": 1.0,
                   "family": "undead", "homes": ["treasury", "keep"]},
    "q_alien": {"name": "void stalker", "path": CC0M + "quat/big/Alien.gltf", "anims": A_QM, "hp": 1.3, "atk": 1.3, "spd": 4.2, "h": 1.8, "lift": 0,
                   "family": "fiend", "homes": ["prison", "keep"]},
    "q_birb": {"name": "carrion bird", "path": CC0M + "quat/big/Birb.gltf", "anims": A_QM, "hp": 0.8, "atk": 1.0, "spd": 4.8, "h": 1.3, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_bunny": {"name": "fang hare", "path": CC0M + "quat/big/Bunny.gltf", "anims": A_QM, "hp": 0.6, "atk": 0.9, "spd": 5.4, "h": 1.0, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_cactoro": {"name": "cactus brute", "path": CC0M + "quat/big/Cactoro.gltf", "anims": A_QM, "hp": 1.5, "atk": 1.2, "spd": 3.0, "h": 1.8, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_dino": {"name": "scale-back", "path": CC0M + "quat/big/Dino.gltf", "anims": A_QM, "hp": 1.8, "atk": 1.5, "spd": 3.8, "h": 2.2, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_fish": {"name": "gulper", "path": CC0M + "quat/big/Fish.gltf", "anims": A_QM, "hp": 1.1, "atk": 1.1, "spd": 3.6, "h": 1.4, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_frog": {"name": "toad hulk", "path": CC0M + "quat/big/Frog.gltf", "anims": A_QM, "hp": 1.4, "atk": 1.1, "spd": 3.4, "h": 1.6, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_monkroose": {"name": "gibbering ape", "path": CC0M + "quat/big/Monkroose.gltf", "anims": A_QM, "hp": 1.4, "atk": 1.3, "spd": 4.6, "h": 1.9, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_mushking": {"name": "fungal king", "path": CC0M + "quat/big/MushroomKing.gltf", "anims": A_QM, "hp": 2.0, "atk": 1.4, "spd": 2.8, "h": 2.4, "lift": 0,
                   "family": "ooze", "homes": ["flooded", "mess"]},
    "q_ninja": {"name": "shadow cutthroat", "path": CC0M + "quat/big/Ninja.gltf", "anims": A_QM, "hp": 1.0, "atk": 1.6, "spd": 5.4, "h": 1.8, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_yeti": {"name": "cave yeti", "path": CC0M + "quat/big/Yeti.gltf", "anims": A_QM, "hp": 2.0, "atk": 1.5, "spd": 3.6, "h": 2.3, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_cat": {"name": "cave cat", "path": CC0M + "quat/blob/Cat.gltf", "anims": A_QM_BLOB, "hp": 0.5, "atk": 0.9, "spd": 5.8, "h": 0.8, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_dog": {"name": "feral hound", "path": CC0M + "quat/blob/Dog.gltf", "anims": A_QM_BLOB, "hp": 0.7, "atk": 1.0, "spd": 5.6, "h": 0.9, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_chicken": {"name": "cockatrice chick", "path": CC0M + "quat/blob/Chicken.gltf", "anims": A_QM_BLOB, "hp": 0.4, "atk": 0.8, "spd": 5.0, "h": 0.7, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_pigeon": {"name": "plague pigeon", "path": CC0M + "quat/blob/Pigeon.gltf", "anims": A_QM_BLOB, "hp": 0.3, "atk": 0.7, "spd": 5.2, "h": 0.6, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_gelg": {"name": "green gel", "path": CC0M + "quat/blob/GreenBlob.gltf", "anims": A_QM_BLOB, "hp": 1.0, "atk": 0.8, "spd": 2.2, "h": 0.9, "lift": 0,
                   "family": "ooze", "homes": ["flooded", "mess"]},
    "q_gelp": {"name": "pink gel", "path": CC0M + "quat/blob/PinkBlob.gltf", "anims": A_QM_BLOB, "hp": 1.0, "atk": 0.8, "spd": 2.2, "h": 0.9, "lift": 0,
                   "family": "ooze", "homes": ["flooded", "mess"]},
    "q_gels": {"name": "spiked gel", "path": CC0M + "quat/blob/GreenSpikyBlob.gltf", "anims": A_QM_BLOB, "hp": 1.3, "atk": 1.1, "spd": 2.4, "h": 1.0, "lift": 0,
                   "family": "ooze", "homes": ["flooded", "mess"]},
    "q_mushnub": {"name": "mushnub", "path": CC0M + "quat/blob/Mushnub.gltf", "anims": A_QM_BLOB, "hp": 0.6, "atk": 0.8, "spd": 3.4, "h": 0.8, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_mushnub2": {"name": "great mushnub", "path": CC0M + "quat/blob/Mushnub_Evolved.gltf", "anims": A_QM_BLOB, "hp": 1.2, "atk": 1.2, "spd": 3.4, "h": 1.2, "lift": 0,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_wizard": {"name": "gutter wizard", "path": CC0M + "quat/blob/Wizard.gltf", "anims": A_QM_BLOB, "hp": 0.7, "atk": 1.5, "spd": 3.4, "h": 1.4, "lift": 0,
                   "family": "fiend", "casts": true, "homes": ["prison", "keep"]},
    "q_alpaking": {"name": "alpaking", "path": CC0M + "quat/fly/Alpaking.gltf", "anims": A_QM_FLY, "hp": 1.4, "atk": 1.2, "spd": 4.0, "h": 1.5, "lift": 0.9,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_alpaking2": {"name": "alpaking tyrant", "path": CC0M + "quat/fly/Alpaking_Evolved.gltf", "anims": A_QM_FLY, "hp": 2.2, "atk": 1.6, "spd": 4.0, "h": 1.9, "lift": 0.9,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_armabee": {"name": "armoured bee", "path": CC0M + "quat/fly/Armabee.gltf", "anims": A_QM_FLY, "hp": 0.8, "atk": 1.1, "spd": 5.0, "h": 1.0, "lift": 0.8,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_armabee2": {"name": "war bee", "path": CC0M + "quat/fly/Armabee_Evolved.gltf", "anims": A_QM_FLY, "hp": 1.5, "atk": 1.5, "spd": 5.0, "h": 1.4, "lift": 0.9,
                   "family": "beast", "homes": ["wood", "grassland", "fogbound"]},
    "q_ghost": {"name": "ghost", "path": CC0M + "quat/fly/Ghost.gltf", "anims": A_QM_FLY, "hp": 0.9, "atk": 1.2, "spd": 4.2, "h": 1.8, "lift": 1.0,
                   "family": "undead", "homes": ["treasury", "keep", "prison"]},
    "q_hywirl": {"name": "hywirl", "path": CC0M + "quat/fly/Hywirl.gltf", "anims": A_QM_FLY, "hp": 1.0, "atk": 1.2, "spd": 4.8, "h": 1.5, "lift": 1.0,
                   "family": "undead", "homes": ["treasury", "keep", "prison"]},
    "q_glub": {"name": "glub", "path": CC0M + "quat/fly/Glub.gltf", "anims": A_QM_FLY, "hp": 0.8, "atk": 0.9, "spd": 4.2, "h": 1.1, "lift": 0.8,
                   "family": "ooze", "homes": ["flooded", "mess"]},
    "q_glub2": {"name": "great glub", "path": CC0M + "quat/fly/Glub_Evolved.gltf", "anims": A_QM_FLY, "hp": 1.5, "atk": 1.3, "spd": 4.2, "h": 1.5, "lift": 0.9,
                   "family": "ooze", "homes": ["flooded", "mess"]},
    "q_goleling": {"name": "goleling", "path": CC0M + "quat/fly/Goleling.gltf", "anims": A_QM_FLY, "hp": 1.6, "atk": 1.2, "spd": 3.0, "h": 1.3, "lift": 0.9,
                   "family": "undead", "homes": ["treasury", "keep", "prison"]},
    "q_goleling2": {"name": "stone goleling", "path": CC0M + "quat/fly/Goleling_Evolved.gltf", "anims": A_QM_FLY, "hp": 2.4, "atk": 1.6, "spd": 3.0, "h": 1.8, "lift": 0.9,
                   "family": "undead", "homes": ["treasury", "keep", "prison"]},
    "q_squidle": {"name": "squidle", "path": CC0M + "quat/fly/Squidle.gltf", "anims": A_QM_FLY, "hp": 1.3, "atk": 1.2, "spd": 4.0, "h": 1.5, "lift": 1.0,
                   "family": "ooze", "homes": ["flooded", "mess"]},
    "bloodleech": {"name": "giant leech", "path": CC0M + "Leech.glb", "anims": A_CC_CRAWL, "hp": 1.0, "atk": 1.1, "spd": 3.0, "h": 0.14, "lift": 0.0,
                   "skin": {"Body": CC0M + "T_Leech.png"}, "family": "beast", "ways": {"venom": 4.0}, "homes": ["flooded", "fogbound"]},
    "hydra":      {"name": "hydra", "path": CC0M + "Hydra.glb", "anims": A_CC_HYDRA, "hp": 2.2, "atk": 1.5, "spd": 3.4, "h": 2.6, "lift": 0.0,
                   "skin": {"Body": CC0M + "T_Hydra.png", "Fins": CC0M + "T_HydraFins.png"}, "family": "wyrm", "ways": {"guard": 1}, "homes": ["flooded", "firepit"]},
    "broodmother":{"name": "broodmother", "path": CC0M + "Broodmother.glb", "anims": A_CC_BITE, "hp": 1.8, "atk": 1.3, "spd": 3.2, "h": 1.8, "lift": 0.0,
                   "skin": {"Body": CC0M + "T_Broodmother.png"}, "family": "beast",
                   "ways": {"venom": 4.0, "summon": {"type": "broodling", "every": 12.0, "most": 3, "line": "Spiderlings pour out from under the broodmother."}},
                   "homes": ["wood", "fogbound"]},
    "broodling":  {"name": "spiderling", "path": CC0M + "Spiderling.glb", "anims": A_CC_BITE, "hp": 0.3, "atk": 0.5, "spd": 5.4, "h": 0.35, "lift": 0.0,
                   "skin": {"Body": CC0M + "T_Spiderling.png"}, "family": "beast", "homes": []},
    # ---- L27a: the roster widened from the same owned CC0 bodies (KayKit Skeletons
    # + its weapon set, KayKit Adventurers, Quaternius, assets/monsters). Variants
    # earn their place with a different silhouette (height/weapons), a tint/glow the
    # stream can read, and their own ways and homes. No lords; plain old-game voice.
    "hewer":      {"name": "marrow hewer", "path": SKL + "Skeleton_Warrior.glb", "anims": A_SKL, "hp": 1.1, "atk": 1.3, "spd": 3.8, "h": 1.85, "lift": 0.0,
                   "hand": SKA + "Skeleton_Axe.gltf", "off": SKA + "Skeleton_Shield_Small_A.gltf", "family": "undead",
                   "ways": {"pack": 1}, "homes": ["barracks", "firepit"]},
    "cutthroat":  {"name": "pale cutthroat", "path": SKL + "Skeleton_Rogue.glb", "anims": A_SKL, "hp": 0.8, "atk": 1.5, "spd": 5.2, "h": 1.6, "lift": 0.0,
                   "hand": SKA + "Skeleton_Blade.gltf", "off": SKA + "Skeleton_Blade.gltf", "family": "undead", "tint": Color(0.90, 0.86, 0.96), "glow": Color(0.10, 0.05, 0.18),
                   "ways": {"grudge": true}, "homes": ["treasury", "prison"]},
    "silkmother": {"name": "silk mother", "path": MON + "Spider.glb", "anims": A_SPIDER, "hp": 1.5, "atk": 1.2, "spd": 3.8, "h": 1.3, "lift": 0.0,
                   "family": "beast", "tint": Color(0.45, 0.42, 0.50), "glow": Color(0.15, 0.45, 0.20),
                   "ways": {"venom": 5.0, "summon": {"type": "spiderling", "every": 13.0, "most": 2, "line": "Spiderlings spill from the silk mother's back."}},
                   "homes": ["wood", "fogbound"]},
    "spiderling": {"name": "spiderling", "path": MON + "Spider.glb", "anims": A_SPIDER, "hp": 0.3, "atk": 0.5, "spd": 5.2, "h": 0.35, "lift": 0.0,
                   "family": "beast", "homes": []},
    ## S54: the first PACK-VARIANT miniboss (Mr. E, 19 Nov 21:50 directive part 2). Art's body, recolour
    ## and fit (docs/art/MONSTER_VARIANTS.md, pass 4): h 6.60 is art's register `height`, the glb is native
    ## scale because Monster normalises to `h`. THE ONE IDEA: the pack keeps IT alive - it calls puglins,
    ## and while any it called still stands it takes only `ward` of every blow (the Ossuary Lord's arms,
    ## Delve._call_tick + Delve._ward). Kill the adds, not the boss. homes [] - it is not a random draw;
    ## its floor route waits on content's lines and the supervisor's scale ruling.
    "broodglut": {"name": "Broodglut", "path": MON + "minibosses/broodglut.glb", "anims": A_UAL, "hp": 2.4, "atk": 1.5, "spd": 3.6, "h": 6.60,
                   "span": 10.4063, "lift": 0.0, "family": "fiend",
                   "ways": {"summon": {"type": "puglin", "every": 11.0, "most": 3, "line": "Puglins boil out from under Broodglut - and it shrugs off every blow while they stand."}, "ward": 0.5},
                   "homes": []},
    ## S56: the SECOND pack-variant miniboss (art's register: h 6.20, theme `cells`, Imp body, palette 3).
    ## THE ONE IDEA: it is still in irons and every one knocked off makes it faster - `irons` sheds one
    ## at each hp mark (Delve._lord_tick) and each adds `gain` to its pace; the collar mesh goes at the
    ## last mark and the cuffs (one mesh, Imp_Chains) at the fourth, so the state is SEEN. homes [] -
    ## not a random draw until content writes its lines.
    "lastcuff":  {"name": "Lastcuff", "path": MON + "minibosses/lastcuff.glb", "anims": A_UAL, "hp": 2.2, "atk": 1.4, "spd": 2.6, "h": 6.20,
                   "span": 6.4807, "lift": 0.0, "family": "fiend",
                   "ways": {"irons": {"at": [0.85, 0.70, 0.55, 0.40, 0.25], "gain": 0.22, "meshes": {"3": "Imp_Chains", "4": "Imp_SpikedCollar"}}},
                   "homes": []},
    ## S57: the THIRD bestiary-carried miniboss, the Leech (Gulworth). h 2.32 is art's CANON height and
    ## _fit_leech_register.json pairs.leech.creature_h (ratio 0.95), copied not re-derived. THE ONE IDEA,
    ## art's own: "IT WILL NOT LET A WOUND CLOSE" - while it stands unbroken, every point of healing the
    ## party spends goes into its BASIN instead (Delve._mend), and it drinks the basin back into itself
    ## at `rate` hp/s (Delve._lord_tick). At `tip` of its hp the basin is tipped: it empties for good and
    ## the party's healing lands again. homes [] - not a random draw; the MB_DIR shrine elite is unchanged.
    ## S60: `span` 2.2581 is ART'S, COPIED NOT RE-DERIVED - _fit_leech_register.json pairs.leech.span_x,
    ## measured 20 Nov 06:4x CT with the same instrument as the variants' span_x (lordgen.world_bounds,
    ## glb at creature_h 2.32). IT IS THE PROPS, NOT THE BODY: per-mesh, `leech_bone` (basin rim, tripod,
    ## pale tool) spans 2.2581 while `leech_body` is only 1.706 - the corridor term is 0.552 m wider than
    ## the creature, and a gate that measured the body alone would under-report it. Gorged x1.35 draws
    ## 3.048 m against the 11.0 m clear, so the span term passes it; it now gets the same check as the rest.
    "leech":     {"name": "The Leech", "path": MON + "minibosses/leech.glb", "anims": A_UAL, "hp": 2.0, "atk": 1.1, "spd": 2.4, "h": 2.32,
                   "span": 2.2581, "lift": 0.0, "family": "fiend",
                   "ways": {"basin": {"rate": 4.0, "tip": 0.30, "line": "The Leech's basin goes over - what it drank runs out across the floor."}},
                   "homes": []},
    ## SV-184: Jestiny, the paid-raid nemesis (bits tier 4, 7500 bits, 2-week global CD).
    ## SV-191-A: h 2.0 made her read at 0.9m (native mesh) on live verify, visibly smaller
    ## than the corgis. Mr E wants her 3 chibis tall (~4m). h 4.0 asks Monster to normalize
    ## the mesh to 4m; scale 4.0 + y_offset 0.44 are the raids.gd._spawn_jestiny override
    ## applied after add_child in case the AABB measurement fails for this static glb.
    ## Static body (no armature); anims {} signals that so Monster takes the procedural
    ## step-and-rock gait path. homes [] - she is NOT a random dungeon draw; she enters
    ## only through raids.gd._spawn_jestiny on a bits_summon cheer. family "pantheon" so
    ## she is not mis-sorted into undead/beast/fiend by anything that filters by family.
    ## SV-203-G: scale 4.0 -> 2.8, y_offset 0.44 -> 1.1 (first pass).
    ## SV-204-4b: scale 2.8, y_offset 2.6 (second pass - still clipping).
    ## SV-205-A: scale 0.85, y_offset 1.71 (3.4 m target via mesh AABB math).
    ## SV-206-B: Blender-bridge head rework shipped. 8,001 verts above neck
    ## threshold z=0.14 were uniformly scaled 0.7x toward that pivot. New
    ## native height 0.802 m (was 0.898; crown dropped from +0.460 to +0.364).
    ## Backup copy at jestiny.glb.sv205_backup. Refit y_offset:
    ##   _body.scale  = 4.0 / 0.802 = 4.988
    ##   feet drop    = 0.438 * 4.988 * 0.85 = 1.857 m
    ##   y_offset     = 1.857 + 0.05 hover = 1.91 (feet at ground + 5 cm)
    ##   final height = 0.802 * 4.988 * 0.85 = 3.40 m (target still met)
    "jestiny":   {"name": "Jestiny", "path": PAN + "jestiny.glb", "anims": {}, "hp": 2.0, "atk": 1.5, "spd": 3.5, "h": 4.0,
                   "lift": 0.0, "family": "pantheon", "own_body": true,
                   "scale": 0.85, "y_offset": 1.91,
                   "ways": {}, "homes": []},
    "scarrat":    {"name": "scar rat", "path": MON + "Rat.glb", "anims": A_RAT, "hp": 0.8, "atk": 0.9, "spd": 5.4, "h": 0.8, "lift": 0.0,
                   "family": "beast", "tint": Color(0.72, 0.88, 0.62), "glow": Color(0.20, 0.50, 0.12),
                   "ways": {"venom": 4.0, "pack": 2}, "homes": ["mess", "prison", "flooded"]},
    "lurker":     {"name": "fen lurker", "path": MON + "Frog.glb", "anims": A_FROG, "hp": 1.6, "atk": 1.2, "spd": 3.0, "h": 1.5, "lift": 0.0,
                   "family": "beast", "tint": Color(0.45, 0.58, 0.40), "glow": Color(0.08, 0.25, 0.10),
                   "ways": {"venom": 3.0}, "homes": ["flooded", "grassland"]},
    "pitwyrm":    {"name": "pit wyrm", "path": QUAT + "Dragon.glb", "anims": A_DRAGON, "hp": 1.8, "atk": 1.5, "spd": 2.6, "h": 4.0, "lift": 0.6,
                   "family": "wyrm", "tint": Color(0.70, 0.55, 0.45), "glow": Color(0.45, 0.15, 0.05),
                   "ways": {"breath": 2.4}, "homes": ["firepit", "keep"]},
    "ashwight":   {"name": "ash wight", "path": ADVC + "Mage.glb", "anims": A_KAY, "hp": 0.9, "atk": 1.4, "spd": 3.6, "h": 1.75, "lift": 0.0,
                   "hand": ADV + "staff.gltf", "off": "", "casts": true, "family": "the fallen", "tint": Color(0.76, 0.74, 0.72), "glow": Color(0.28, 0.10, 0.03),
                   "ways": {"ranged": 7.5}, "homes": ["shrine", "firepit"]},
    "gloombat":   {"name": "gloom bat", "path": QUAT + "Bat.glb", "anims": A_BAT, "hp": 0.8, "atk": 1.1, "spd": 6.0, "h": 1.2, "lift": 1.8,
                   "family": "beast", "tint": Color(0.40, 0.36, 0.55), "glow": Color(0.35, 0.20, 0.65),
                   "ways": {"pack": 2}, "homes": ["fogbound", "crypt"]},
}
## what the old creatures do and where they are at home (L1). `ways` are the
## creature's habits in a fight (Delve reads them): ranged = keeps this far
## off and shoots; splits = an ooze divides into two slimelings when it dies;
## venom = a bite that keeps hurting; pack = comes with this many of its kind;
## guard = harder to hit; raise = calls up to N dead; breath = splashes the
## heroes beside its mark; grudge = goes for the weakest delver.
const WAYS := {
    "minion": {}, "warrior": {}, "cutpurse": {"grudge": true}, "warlock": {"ranged": 7.0},
    "slime": {"splits": 2}, "bat": {"pack": 1}, "bones": {}, "rat": {"pack": 2},
    "spider": {"venom": 4.0}, "frog": {}, "snake": {"venom": 3.0}, "adder": {"venom": 5.0},
    "wasp": {"venom": 2.0, "pack": 2}, "imp": {"ranged": 6.5}, "puglin": {"pack": 1},
}
## homes are FloorGen theme keys: a creature is three times as likely on a floor
## dressed as one of its homes
const HOMES := {
    "minion": ["barracks", "crypt", "prison"], "warrior": ["barracks", "keep"], "cutpurse": ["treasury", "prison"],
    "warlock": ["shrine", "crypt"], "slime": ["flooded", "mess", "confection"], "bat": ["fogbound", "wood"],
    "bones": ["crypt", "keep"], "rat": ["mess", "prison", "workshop"], "spider": ["wood", "fogbound"],
    "frog": ["flooded", "grassland"], "snake": ["grassland", "wood"], "adder": ["firepit"],
    "wasp": ["grassland", "confection"], "imp": ["firepit", "shrine"], "puglin": ["workshop", "confection"],
}

static func def_of(k: String) -> Dictionary:
    if TYPES.has(k):
        var d: Dictionary = (TYPES[k] as Dictionary).duplicate(true)
        d["ways"] = (WAYS.get(k, {}) as Dictionary).duplicate()
        if k in CHARGERS:
            d["ways"]["charge"] = true
        if k in SHIELDED:
            d["ways"]["shield"] = true
        d["homes"] = HOMES.get(k, [])
        return d
    return Bestiary.own_body(k, (NEW_TYPES[k] as Dictionary).duplicate(true))

## SYSTEM 10: the twelve creatures that shared a mesh with a cousin stand up in THEIR OWN BODY
## (assets/monsters/creatures/, art lane D76; fit proven in docs/art/SYSTEM10_CREATURE_FIT.md -
## every body is authored at its bestiary h, scale factor 1.000, so nothing is resized here).
## The bodies are STATIC (no armature): the clip names do not apply, the body carries its own
## weapon and shield, and art painted it so the creature's own tint is dropped (a non-plain
## strain still tints it - make() decides). Monster gives an unrigged body a procedural gait,
## lunge and fall so it never slides as a statue. A missing file keeps the shared animated mesh.
const CREATURE_DIR := "res://assets/monsters/creatures/"
static func own_body(k: String, d: Dictionary) -> Dictionary:
    var p := CREATURE_DIR + k + ".glb"
    if not ResourceLoader.exists(p) or String(d.get("path", "")).ends_with("Dragon.glb"):
        return d            # a wyrm stays the winged dragon (the old pit wyrm model read as a pale horse)
    d["shared_path"] = String(d.get("path", ""))
    d["path"] = p
    d["anims"] = {}
    d["hand"] = ""
    d["off"] = ""
    d.erase("tint")
    d.erase("glow")
    d["own_body"] = true
    return d

static func all_keys() -> Array:
    var out: Array = TYPES.keys()
    out.append_array(NEW_TYPES.keys())
    return out

const DRAGON := {"name": "gravewyrm", "path": QUAT + "Dragon.glb", "anims": A_DRAGON, "hp": 1.0, "atk": 1.0, "spd": 3.0, "h": 3.0, "lift": 2.2, "family": "wyrm"}

## Strains (old game, numbers unchanged). Measured: they IMPROVED survival
## (83% vs 63%) - do not soften them. `glow` added: the strain is readable at
## stream distance, not only in the name.
## L27b: the LIVE table is data/strains.json, loaded at class init; this const
## is the fallback when the file is missing or broken. `particle` names a tell
## Monster spawns (ember rises, drip falls, wisp drifts, spark flickers,
## spore hangs slow).
const STRAINS_FALLBACK := {
    "plain":        {"label": "", "hp": 1.00, "atk": 1.00, "spd": 1.00, "scale": 1.00, "tint": Color(1, 1, 1), "glow": Color(0, 0, 0)},
    "hollowed":     {"label": "hollowed", "hp": 0.75, "atk": 0.95, "spd": 1.10, "scale": 0.92, "tint": Color(0.86, 0.90, 0.84), "glow": Color(0, 0, 0)},
    "drowned":      {"label": "drowned", "hp": 1.35, "atk": 0.90, "spd": 0.80, "scale": 1.05, "tint": Color(0.52, 0.78, 0.82), "glow": Color(0.2, 0.6, 0.7), "particle": "drip"},
    "emberbound":   {"label": "emberbound", "hp": 0.90, "atk": 1.40, "spd": 1.15, "scale": 1.00, "tint": Color(1.00, 0.58, 0.32), "glow": Color(1.0, 0.4, 0.1), "particle": "ember"},
    "gorged":       {"label": "gorged", "hp": 1.60, "atk": 1.10, "spd": 0.75, "scale": 1.35, "tint": Color(0.86, 0.84, 0.46), "glow": Color(0, 0, 0)},
    "wraithtouched":{"label": "wraithtouched", "hp": 0.85, "atk": 1.25, "spd": 1.30, "scale": 0.98, "tint": Color(0.68, 0.55, 0.95), "glow": Color(0.6, 0.4, 1.0), "particle": "wisp"},
    # L1: two strains the scar itself would make. Scarborn: grown too near the
    # wild magic - its glow wanders through every colour, as the scar's motes do.
    # Mossbacked: the drowned of the buried meadows and woods, grown over.
    "scarborn":     {"label": "scarborn", "hp": 0.95, "atk": 1.20, "spd": 1.10, "scale": 1.02, "tint": Color(0.92, 0.80, 1.00), "glow": Color(0.9, 0.3, 0.8), "wild": true},
    "mossbacked":   {"label": "mossbacked", "hp": 1.30, "atk": 0.95, "spd": 0.85, "scale": 1.08, "tint": Color(0.62, 0.82, 0.50), "glow": Color(0, 0, 0)},
    # L27b deep strains (fallback copies of the json)
    "duskforged":   {"label": "duskforged", "hp": 1.45, "atk": 1.35, "spd": 0.60, "scale": 1.15, "tint": Color(0.45, 0.42, 0.52), "glow": Color(0.3, 0.18, 0.5), "particle": "spark"},
    "sporeblown":   {"label": "sporeblown", "hp": 1.25, "atk": 1.05, "spd": 0.90, "scale": 1.05, "tint": Color(0.78, 0.82, 0.58), "glow": Color(0.35, 0.5, 0.1), "particle": "spore"},
    "veilstruck":   {"label": "veilstruck", "hp": 0.60, "atk": 1.15, "spd": 1.50, "scale": 0.95, "tint": Color(0.75, 0.80, 0.95), "glow": Color(0.4, 0.7, 0.9), "particle": "wisp"},
}
static var strains_from_json := false
static var STRAINS: Dictionary = _load_strains()

## data/strains.json is the authority; the const above only catches a missing
## or broken file. Colors come as [r, g, b].
static func _load_strains() -> Dictionary:
    strains_from_json = false
    var f := FileAccess.open("res://data/strains.json", FileAccess.READ)
    if f == null:
        return STRAINS_FALLBACK
    var parsed: Variant = JSON.parse_string(f.get_as_text())
    if typeof(parsed) != TYPE_DICTIONARY or not (parsed as Dictionary).has("strains"):
        push_warning("Bestiary: data/strains.json unreadable - using the built-in strain table")
        return STRAINS_FALLBACK
    var out := {}
    for e in ((parsed as Dictionary)["strains"] as Array):
        var s: Dictionary = e
        var id := String(s.get("id", ""))
        if id == "":
            continue
        var d := {
            "label": String(s.get("label", id)),
            "hp": float(s.get("hp", 1.0)), "atk": float(s.get("atk", 1.0)),
            "spd": float(s.get("spd", 1.0)), "scale": float(s.get("scale", 1.0)),
            "tint": _col(s.get("tint", [1, 1, 1])), "glow": _col(s.get("glow", [0, 0, 0])),
        }
        if bool(s.get("wild", false)):
            d["wild"] = true
        if String(s.get("particle", "")) != "":
            d["particle"] = String(s["particle"])
        out[id] = d
    if not out.has("plain"):
        out["plain"] = STRAINS_FALLBACK["plain"]
    strains_from_json = true
    return out

static func _col(v: Variant) -> Color:
    if v is Array and (v as Array).size() >= 3:
        var a: Array = v
        return Color(float(a[0]), float(a[1]), float(a[2]))
    return Color(1, 1, 1)

static var no_strains := false

## the old bands, unchanged, then the scar's own strains: on a meadow or wood
## floor the drowned come up mossbacked; from floor 8 half the plain are scarborn
static func strain_for_theme(floor_no: int, theme: String) -> String:
    var s := strain_for(floor_no)
    if no_strains:
        return s
    if s == "drowned" and theme in ["grassland", "wood"]:
        return "mossbacked"
    if s == "plain" and floor_no >= 8 and randi() % 2 == 0:
        return "scarborn"
    return s

static func strain_for(floor_no: int) -> String:
    if no_strains:
        return "plain"
    var roll := randi() % 100
    if floor_no <= 2:
        return "plain" if roll < 85 else "hollowed"
    if floor_no <= 5:
        if roll < 55: return "plain"
        if roll < 75: return "hollowed"
        return "drowned"
    # L27b: the deep bands widened to roll the new strains. The plain share is
    # untouched (30 / 15); the new strains' shares came out of the non-plain
    # pool. BALANCE CHANGE flagged for Mr. E - the deep mix shifts.
    if floor_no <= 9:
        if roll < 30: return "plain"
        if roll < 44: return "drowned"
        if roll < 58: return "emberbound"
        if roll < 72: return "wraithtouched"
        if roll < 84: return "gorged"
        if roll < 93: return "duskforged"
        return "sporeblown"
    if roll < 15: return "plain"
    if roll < 32: return "emberbound"
    if roll < 49: return "wraithtouched"
    if roll < 63: return "gorged"
    if roll < 73: return "drowned"
    if roll < 83: return "duskforged"
    if roll < 91: return "sporeblown"
    return "veilstruck"

## The eight lords (canon). Lesser hold floors ending in 5, greater every 10th.
## They rotate from two bags. `scale` multiplies the body's real-size scale.
const BOSS_DEFS := {
    "hollow_king":  {"title": "The Hollow King", "body": "warlock", "h": 4.2, "hp": 150.0, "atk": 15.0, "spd": 3.4, "tint": Color(1.0, 0.72, 0.45), "hand": ADV + "staff.gltf", "off": "", "wscale": 1.25, "glow": 1.0, "aura": Color(0.55, 0.75, 1.0), "note": "wreathed in cold fire"},
    "grubmother":   {"title": "The Grubmother", "body": "slime", "h": 4.5, "hp": 230.0, "atk": 10.0, "spd": 1.8, "tint": Color(0.62, 0.95, 0.45), "aura": Color(0.5, 1.0, 0.3), "note": "vast, slow, and patient"},
    "rattling_host":{"title": "The Rattling Host", "body": "warrior", "h": 4.4, "hp": 165.0, "atk": 14.0, "spd": 4.1, "tint": Color(0.92, 0.92, 0.86), "hand": ADV + "axe_2handed.gltf", "off": "", "wscale": 1.2, "glow": 0.6, "aura": Color(0.9, 0.9, 0.8), "note": "a hundred dead men in one harness"},
    "nightwing":    {"title": "Nightwing", "body": "bat", "h": 3.2, "hp": 110.0, "atk": 19.0, "spd": 6.6, "tint": Color(0.52, 0.40, 0.72), "aura": Color(0.5, 0.3, 0.9), "note": "too fast to see coming"},
    "gravewyrm":    {"title": "The Gravewyrm", "body": "dragon", "h": 9.0, "hp": 260.0, "atk": 22.0, "spd": 3.0, "tint": Color(0.90, 1.18, 1.95), "aura": Color(0.6, 1.0, 0.6), "note": "the thing the dungeon was built to hold"},
    "ossuary_lord": {"title": "The Ossuary Lord", "body": "bones", "h": 7.0, "hp": 330.0, "atk": 18.0, "spd": 2.5, "tint": Color(0.98, 0.90, 0.60), "hand": ADV + "sword_2handed.gltf", "off": ADV + "shield_spikes.gltf", "wscale": 1.2, "glow": 0.7, "aura": Color(1.0, 0.85, 0.4), "note": "it does not hurry; it does not need to"},
    "pale_duchess": {"title": "The Pale Duchess", "body": "cutpurse", "h": 4.6, "hp": 200.0, "atk": 27.0, "spd": 5.7, "tint": Color(0.80, 0.62, 0.95), "hand": ADV + "dagger.gltf", "off": ADV + "dagger.gltf", "wscale": 1.3, "glow": 0.8, "aura": Color(0.85, 0.5, 1.0), "note": "she opens throats, not doors"},
    "mourncoil":    {"title": "Mourncoil", "body": "dragon", "h": 10.0, "hp": 300.0, "atk": 24.0, "spd": 2.8, "tint": Color(0.85, 1.7, 3.6), "aura": Color(0.5, 0.85, 1.0), "note": "frost comes off it in sheets"},
    "emberdrake":    {"title": "The Emberdrake", "body": "dragon", "h": 9.0, "hp": 280.0, "atk": 26.0, "spd": 3.2, "tint": Color(1.0, 0.24, 0.12), "glow": 0.8, "aura": Color(1.0, 0.35, 0.05), "note": "the floor is warm a corridor before it"},
    "bog_wyrm":      {"title": "The Bog Wyrm", "body": "dragon", "h": 9.6, "hp": 340.0, "atk": 19.0, "spd": 2.4, "tint": Color(0.32, 0.66, 0.12), "glow": 0.8, "aura": Color(0.55, 0.9, 0.1), "note": "it has been under the water a long time"},
    "ashwing":       {"title": "Ashwing", "body": "dragon", "h": 8.4, "hp": 240.0, "atk": 23.0, "spd": 3.8, "tint": Color(0.26, 0.25, 0.28), "glow": 0.8, "aura": Color(1.0, 0.55, 0.2), "note": "what is left of whatever it was"},
    "stormwyrm":     {"title": "The Stormwyrm", "body": "dragon", "h": 9.4, "hp": 290.0, "atk": 25.0, "spd": 3.4, "tint": Color(0.48, 0.28, 1.0), "glow": 0.8, "aura": Color(0.85, 0.75, 1.0), "note": "the air tastes of metal"},
}
const LESSER := ["hollow_king", "grubmother", "rattling_host", "nightwing"]
const GREATER := ["gravewyrm", "ossuary_lord", "pale_duchess", "mourncoil", "emberdrake", "bog_wyrm", "ashwing", "stormwyrm"]
## a lord stands this much taller than its canon height: a floor lord is an event
const LORD_SCALE := 1.2
static var _spent: Array = []
static var pending_title := ""
static var pending_pick := ""    # a viewer chose which lord rises next (Phase B)

static func is_boss_floor(floor_no: int) -> bool:
    return floor_no > 0 and floor_no % 5 == 0

static func next_boss(floor_no: int) -> Dictionary:
    if not is_boss_floor(floor_no):
        return {}
    var pool_k: Array = GREATER if floor_no % 10 == 0 else LESSER
    var fresh := []
    for k in pool_k:
        if not _spent.has(k):
            fresh.append(k)
    if fresh.is_empty():
        for k in pool_k:
            _spent.erase(k)
        fresh = pool_k.duplicate()
        # a fresh bag never opens with the lord that closed the last one
        if fresh.size() > 1:
            fresh.erase(_last_lord)
    var pick_k: String = fresh[randi() % fresh.size()]
    if pending_pick != "" and pool_k.has(pending_pick):
        pick_k = pending_pick
        pending_pick = ""
    _spent.append(pick_k)
    _last_lord = pick_k
    var out: Dictionary = (BOSS_DEFS[pick_k] as Dictionary).duplicate()
    out["id"] = pick_k
    # L29b: rarely the lord that rises is one of the written versions of ITSELF, not a new lord.
    # A lord the crowd has already named keeps that name - a rare draw never overwrites it.
    if pending_title == "":
        var uq := lord_unique_for(pick_k, force_lord_unique if force_lord_unique >= 0.0 else randf())
        if not uq.is_empty():
            out["uniq"] = uq
    if pending_title != "":
        out["title"] = pending_title
        out["note"] = "named by the crowd above"
        pending_title = ""
    return out
static var _last_lord := ""

static func boss_body(b: Dictionary) -> Dictionary:
    var body := String(b.get("body", "warrior"))
    if body == "dragon":
        return DRAGON
    if NEW_TYPES.has(body):
        return NEW_TYPES[body]
    return TYPES[body]

## ---- L2: each lord fights the way its canon note says it does. Delve reads
## these like any creature's ways. nova = a ring of its power on everyone near
## (slow = the heroes swing at half pace for that long); summon = calls its kind,
## up to `most`; shed = drops dead men from the harness as its hp falls past each
## mark; swoop = crosses the room onto the weakest and hits harder; enrage = below
## `at` of its hp it swings faster and harder; ward = takes that share of damage
## while anything it called still stands.
const LORD_WAYS := {
    "hollow_king":  {"ranged": 6.0, "nova": {"every": 9.0, "r": 6.0, "dmg": 0.6, "line": "Cold fire rolls off the Hollow King."}},
    "grubmother":   {"summon": {"type": "slimeling", "every": 9.0, "most": 4, "line": "The Grubmother's brood spills out of her."}},
    "rattling_host":{"shed": {"at": [0.66, 0.33], "type": "bones", "n": 2, "line": "Dead men drop out of the harness."}},
    "nightwing":    {"swoop": {"every": 7.0, "mult": 1.6}, "summon": {"type": "bat", "every": 14.0, "most": 2, "line": "Bats pour out of the dark around Nightwing."}},
    "gravewyrm":    {"breath": 4.0, "enrage": {"at": 0.3, "swing": 0.6, "atk": 1.3}},
    "ossuary_lord": {"summon": {"type": "bones", "every": 12.0, "most": 2, "rise": true, "line": "The Ossuary Lord calls its bones up out of the floor."}, "ward": 0.5},
    "pale_duchess": {"venom": 4.0, "grudge": true, "enrage": {"at": 0.35, "swing": 0.55, "atk": 1.25}},
    "mourncoil":    {"breath": 3.0, "nova": {"every": 8.0, "r": 7.0, "dmg": 0.5, "slow": 3.0, "line": "Frost comes off Mourncoil in sheets."}},
    "emberdrake":   {"breath": 4.0, "breath_st": "burning", "breath_el": "fire", "enrage": {"at": 0.35, "swing": 0.6, "atk": 1.3}},
    "bog_wyrm":     {"breath": 3.5, "breath_st": "slowed", "breath_el": "", "venom": 5.0, "summon": {"type": "bogwhelp", "every": 16.0, "most": 2, "line": "Bog whelps haul themselves out of the Wyrm's wallow."}},
    "ashwing":      {"breath": 4.5, "breath_st": "blinded", "breath_el": "", "swoop": {"every": 8.0, "mult": 1.5}},
    "stormwyrm":    {"breath": 3.0, "breath_st": "slowed", "breath_el": "", "nova": {"every": 7.0, "r": 7.0, "dmg": 0.55, "line": "The Stormwyrm's hide cracks with lightning."}},
}

## ---- L2: rare uniques. Not lords and never on a lord's floor: a named thing
## that turns up now and then (UNIQUE_CHANCE of an ordinary floor from floor 2),
## from a bag, never the same one twice running. Each has a name card, the boss
## bar and a mechanic. The last is the scar's own: a delver from the memorial,
## kept below (only once someone has fallen there).
const UNIQUE_CHANCE := 0.12
const UNIQUES := {
    "gnawbone":   {"title": "Gnawbone", "body": "rat", "h": 1.5, "min": 2, "hp": 4.0, "atk": 1.3, "tint": Color(0.78, 0.70, 0.58), "aura": Color(0.85, 0.65, 0.35),
                   "note": "the rats' queen, fat on what the delvers dropped",
                   "ways": {"summon": {"type": "rat", "every": 8.0, "most": 4, "line": "Gnawbone's children come squealing."}}},
    "mother_silk":{"title": "Mother Silk", "body": "spider", "h": 1.6, "min": 3, "hp": 4.0, "atk": 1.3, "tint": Color(0.86, 0.86, 0.92), "aura": Color(0.80, 0.85, 1.0),
                   "note": "every thread in the dark is hers",
                   "ways": {"venom": 6.0, "summon": {"type": "spider", "every": 11.0, "most": 3, "line": "Spiders drop from Mother Silk's threads."}}},
    "weeping_bowman":{"title": "The Weeping Bowman", "body": "bowman", "h": 2.3, "min": 4, "hp": 3.5, "atk": 1.2, "tint": Color(0.62, 0.80, 0.86), "aura": Color(0.45, 0.75, 0.90),
                   "hand": SKA + "Skeleton_Crossbow.gltf", "note": "it never stops drawing",
                   "ways": {"ranged": 11.0, "shot": "bolt_bone", "volley": true}},
    "cinderjack": {"title": "Cinderjack", "body": "imp", "h": 1.9, "min": 6, "hp": 3.5, "atk": 1.4, "tint": Color(1.0, 0.62, 0.38), "aura": Color(1.0, 0.45, 0.15),
                   "note": "the firepits let him out",
                   "ways": {"ranged": 7.0, "nova": {"every": 7.5, "r": 5.0, "dmg": 0.55, "line": "Cinderjack goes up like a struck match."}}},
    "kept":       {"title": "%s, Kept by the Scar", "body": "lost", "h": 2.0, "min": 3, "hp": 4.5, "atk": 1.4, "tint": Color(0.80, 0.86, 0.96), "aura": Color(0.55, 0.70, 1.0),
                   "hand": ADV + "sword_1handed.gltf", "note": "fell below, and the scar did not let go",
                   "ways": {"grudge": true, "enrage": {"at": 0.4, "swing": 0.6, "atk": 1.3}}},
}
## the memorial (Roster.fallen), set by Delve before each floor is built
static var memorial: Array = []
static var _last_unique := ""
## test hook: only this unique may be drawn
static var only_unique := ""

static func unique_for(floor_no: int, roll: float) -> Dictionary:
    if is_boss_floor(floor_no) or floor_no < 2 or roll >= UNIQUE_CHANCE:
        return {}
    var below: Array = []
    for f in memorial:
        if String((f as Dictionary).get("killed_by", "")) == "the dark below":
            below.append(f)
    var keys: Array = []
    for k in UNIQUES:
        if only_unique != "" and k != only_unique:
            continue
        if floor_no >= int(UNIQUES[k]["min"]) and (k != _last_unique or only_unique != "") and (k != "kept" or not below.is_empty()):
            keys.append(k)
    if keys.is_empty():
        return {}
    var k: String = keys[randi() % keys.size()]
    _last_unique = k
    var u: Dictionary = (UNIQUES[k] as Dictionary).duplicate(true)
    u["id"] = k
    if k == "kept":
        var f: Dictionary = below[randi() % below.size()]
        u["title"] = String(u["title"]) % String(f["name"])
        u["note"] = "a %s of the guild who fell below, and the scar did not let go" % String(f.get("class", "delver"))
        var cls := String(f.get("class", "knight"))
        var body := "Knight"
        if cls in ["barbarian", "warden"]:
            body = "Barbarian"
        elif cls in ["rogue", "duelist", "ranger"]:
            body = "Rogue_Hooded"
        elif cls in ["mage", "sage", "cleric"]:
            body = "Mage"
        u["path"] = ADVC + body + ".glb"
        if Roster.CLASSES.has(cls):
            u["path"] = ADVC + String(Roster.CLASSES[cls]["model"])
    return u

## a unique as a spawnable def: like a lord, scaled to this floor
static func unique_def(u: Dictionary, floor_no: int) -> Dictionary:
    var out: Dictionary = make(String(u["body"]), "plain")
    out["name"] = u["title"]
    out["h"] = float(u["h"])
    out["lift"] = float(out.get("lift", 0.0)) * float(u["h"]) / maxf(0.1, float(def_of(String(u["body"]))["h"]))
    out["tint"] = u["tint"]
    out["glow"] = Color(0, 0, 0)
    out["boss"] = true
    out["unique"] = true
    out["id"] = u["id"]
    out["note"] = u["note"]
    out["aura"] = u["aura"]
    if u.has("hand"):
        out["hand"] = u["hand"]
    if u.has("path"):
        out["path"] = u["path"]
    out["ways"] = (u["ways"] as Dictionary).duplicate(true)
    out["boss_hp"] = (14.0 + float(floor_no) * Delve.HP_PER_FLOOR) * float(u["hp"])
    out["boss_atk"] = (6.0 + float(floor_no) * Delve.ATK_PER_FLOOR) * float(u["atk"])
    return out

## which creatures live at which depth (old bands, the new creatures woven in
## where they fit: vermin up top, venom in the middle, fiends deep)
const DEPTHS := [
    # L50: the census found the repetition was ENTIRELY in the shallows - the deep bands
    # average 5.7-6.6 distinct kinds a floor, but 1-2 managed only 3.5 from a pool of five,
    # with one kind taking half the floor. That is the first thing any viewer ever sees.
    # Widened with the two gentlest creatures already in the next band up (puglin 0.9/0.9,
    # spider), NOT with anything from the deep roster: L27a's rule that the shallows stay
    # innocent of pitwyrm/silkmother/ashwight/cutthroat, and that fodder is summon-only, is
    # untouched and still enforced by _l27a_test.
    [1, 2,  ["slime", "bat", "minion", "rat", "frog", "puglin", "spider"]],
    [3, 4,  ["minion", "bones", "bat", "slime", "rat", "spider", "puglin", "bowman", "centipede", "q_birb", "q_bunny", "q_cat", "q_dog", "q_chicken", "q_pigeon", "q_gelg", "q_gelp", "q_mushnub"]],
    [5, 5,  ["warrior", "bones", "warlock", "spider", "bowman", "sentinel"]],
    [6, 7,  ["warrior", "cutpurse", "bones", "snake", "wasp", "puglin", "bowman", "sentinel", "gravecaller", "hewer", "scarrat", "lurker", "centipede", "orc", "tribal", "q_birb", "q_bunny", "q_cat", "q_dog", "q_chicken", "q_pigeon", "q_gelg", "q_gelp", "q_mushnub", "q_cactoro", "q_fish", "q_frog", "q_gels", "q_armabee", "q_glub"]],
    [8, 9,  ["warrior", "warlock", "bones", "bat", "adder", "imp", "sentinel", "gravecaller", "lost", "cutthroat", "ashwight", "gloombat", "silkmother", "scarrat", "centipede", "ooze", "orc", "tribal", "skullorc", "q_birb", "q_bunny", "q_cat", "q_dog", "q_chicken", "q_pigeon", "q_gelg", "q_gelp", "q_mushnub", "q_cactoro", "q_fish", "q_frog", "q_gels", "q_armabee", "q_glub", "q_alien", "q_monkroose", "q_ninja", "q_mushnub2", "q_wizard", "q_ghost", "q_hywirl", "q_goleling", "q_squidle"]],
    [10, 24,["warrior", "warlock", "cutpurse", "bones", "adder", "imp", "wasp", "bowman", "sentinel", "gravecaller", "lost", "whelp", "emberwhelp", "frostwhelp", "bogwhelp", "ashwhelp", "hewer", "cutthroat", "silkmother", "pitwyrm", "ashwight", "gloombat", "centipede", "ooze", "bloodleech", "orc", "tribal", "skullorc", "fiend", "wraith", "q_birb", "q_bunny", "q_cat", "q_dog", "q_chicken", "q_pigeon", "q_gelg", "q_gelp", "q_mushnub", "q_cactoro", "q_fish", "q_frog", "q_gels", "q_armabee", "q_glub", "q_alien", "q_monkroose", "q_ninja", "q_mushnub2", "q_wizard", "q_ghost", "q_hywirl", "q_goleling", "q_squidle", "q_dino", "q_mushking", "q_yeti", "q_alpaking", "q_armabee2", "q_glub2"]],
    [25, 99,["warrior", "warlock", "cutpurse", "bones", "adder", "imp", "wasp", "bowman", "sentinel", "gravecaller", "lost", "whelp", "emberwhelp", "frostwhelp", "bogwhelp", "ashwhelp", "hewer", "cutthroat", "silkmother", "pitwyrm", "ashwight", "gloombat", "ooze", "bloodleech", "hydra", "broodmother", "orc", "skullorc", "fiend", "bluefiend", "wraith", "q_birb", "q_bunny", "q_cat", "q_dog", "q_chicken", "q_pigeon", "q_gelg", "q_gelp", "q_mushnub", "q_cactoro", "q_fish", "q_frog", "q_gels", "q_armabee", "q_glub", "q_alien", "q_monkroose", "q_ninja", "q_mushnub2", "q_wizard", "q_ghost", "q_hywirl", "q_goleling", "q_squidle", "q_dino", "q_mushking", "q_yeti", "q_alpaking", "q_armabee2", "q_glub2", "q_alpaking2", "q_goleling2"]],
]

static func pool(floor_no: int) -> Array:
    for band in DEPTHS:
        if floor_no >= int(band[0]) and floor_no <= int(band[1]):
            return band[2]
    return ["warrior", "bones"]

## the depth's pool, with every creature at home on this theme counted thrice
static func pool_for(floor_no: int, theme := "") -> Array:
    var out: Array = pool(floor_no).duplicate()
    if theme == "":
        return out
    for k in pool(floor_no):
        if (def_of(String(k)).get("homes", []) as Array).has(theme):
            out.append(k)
            out.append(k)
    return out

## S58: THE SPAN TERM - the second half of the supervisor's 01:16 corridor ruling. A body that
## carries `span` (art's T-pose span_x at its bestiary h, copied out of
## renders/art/variants/_register.json, not re-derived) may not be drawn wider than the corridor
## clear, which is READ out of FloorGen (G * HALL_W - 2 * WALL_IN = 11.0 m), never a literal. An
## upscale that would cross it is REFUSED - the body is drawn at its own h - and counted, so a test
## can see the refusal. Downscales always pass. A body with no span is unchanged.
static var span_refused := 0
static var corridor_clear_override := -1.0   # test hook: < 0 reads FloorGen

static func corridor_clear() -> float:
    if corridor_clear_override >= 0.0:
        return corridor_clear_override
    return float(FloorGen.G) * float(FloorGen.HALL_W) - 2.0 * float(FloorGen.WALL_IN)

static func span_scale(d: Dictionary, k: float) -> float:
    if k <= 1.0 or not d.has("span"):
        return k
    if float(d["span"]) * k > corridor_clear():
        span_refused += 1
        d["upscale_refused"] = k
        return 1.0
    return k

## families that fight differently (round two): these rush from a distance, these hold a shield up in front
const CHARGERS := ["orc", "skullorc", "q_dino", "q_yeti", "centipede", "scarrat", "pitwyrm", "hewer", "q_dog"]
const SHIELDED := ["minion", "warrior", "sentinel", "tribal"]

static func make(type_key: String, strain_key := "plain") -> Dictionary:
    var out: Dictionary = def_of(type_key)
    if out.has("paths"):
        var ps: Array = out["paths"]
        out["path"] = ps[randi() % ps.size()]
    var st: Dictionary = STRAINS[strain_key]
    out["type"] = type_key
    out["strain"] = strain_key
    var label := String(st["label"])
    if label != "":
        out["name"] = "%s %s" % [label, String(out["name"])]
    out["hp"] = float(out["hp"]) * float(st["hp"])
    out["atk"] = float(out["atk"]) * float(st["atk"])
    out["spd"] = float(out["spd"]) * float(st["spd"])
    out["h"] = float(out["h"]) * span_scale(out, float(st["scale"]))
    # a creature with a look of its own keeps it on a plain strain
    if strain_key != "plain" or not out.has("tint"):
        out["tint"] = st["tint"]
    if strain_key != "plain" or not out.has("glow"):
        out["glow"] = st["glow"]
    out["wild"] = bool(st.get("wild", false))
    if st.has("particle"):
        out["particle"] = String(st["particle"])
    if not out.has("ways"):
        out["ways"] = {}
    return out

static func pick(floor_no: int, theme := "") -> Dictionary:
    var p := pool_for(floor_no, theme)
    return make(String(p[randi() % p.size()]), strain_for_theme(floor_no, theme))

## ---- L45 (Mr. E): A LORD DEEP DOWN MUST BE MEANINGFULLY HARDER THAN A SHALLOW ONE.
## Until now boss_def() never saw the floor, so the same lord hit exactly as hard wherever it
## was met - only WHICH lord changed with depth. Uniques already scaled (unique_def); lords did
## not. depth_step() is how many lord-floors deep we are, counting from the first one, so it is
## open-ended by construction - no floor count is stated or implied anywhere.
static func depth_step(floor_no: int) -> int:
    return maxi(0, int(floor(float(floor_no) / 5.0)) - 1)

## the curve, kept in one place so the test and the Chronicle read the same numbers
const LORD_HP_PER_STEP := 0.16      # +16% hp a lord-floor deeper (round two balance; was 28)
const LORD_ATK_PER_STEP := 0.08     # +8% damage (was 22)
const LORD_ADD_EVERY := 2           # one extra add per summon every 2 steps

static func lord_hp_mult(floor_no: int) -> float:
    return 1.0 + LORD_HP_PER_STEP * float(depth_step(floor_no))

static func lord_atk_mult(floor_no: int) -> float:
    return 1.0 + LORD_ATK_PER_STEP * float(depth_step(floor_no))

## L45: the MECHANICS get worse with depth too, not just the numbers - more things crawl out of
## it, they come faster, and what shields it holds harder. Mutated on a duplicate; the canon
## table LORD_WAYS is never written to.
static func scale_ways(ways: Dictionary, floor_no: int) -> Dictionary:
    var step := depth_step(floor_no)
    if step <= 0 or ways.is_empty():
        return ways
    for k in ["summon", "shed"]:
        if ways.has(k):
            var w: Dictionary = ways[k]
            if w.has("most"):
                w["most"] = int(w["most"]) + int(step / LORD_ADD_EVERY)
            if w.has("n"):
                w["n"] = int(w["n"]) + int(step / LORD_ADD_EVERY)
            if w.has("every"):
                w["every"] = maxf(3.0, float(w["every"]) * pow(0.92, float(step)))
    for k in ["nova", "swoop"]:
        if ways.has(k):
            var w2: Dictionary = ways[k]
            if w2.has("every"):
                w2["every"] = maxf(3.0, float(w2["every"]) * pow(0.93, float(step)))
            if w2.has("dmg"):
                w2["dmg"] = float(w2["dmg"]) * (1.0 + 0.10 * float(step))
    if ways.has("ward"):
        ways["ward"] = minf(0.80, float(ways["ward"]) + 0.04 * float(step))
    if ways.has("enrage"):
        var en: Dictionary = ways["enrage"]
        en["at"] = minf(0.55, float(en.get("at", 0.3)) + 0.03 * float(step))   # rages sooner
    for k in ["breath", "venom", "ranged"]:
        if ways.has(k):
            ways[k] = maxf(2.0, float(ways[k]) * pow(0.95, float(step)))       # comes round faster
    return ways

## a boss as a spawnable def: its body, scaled up, armed, haloed, named.
## L45: floor_no scales it - 0 keeps the canon numbers (the bestiary line-up tools pass nothing).
static func boss_def(b: Dictionary, floor_no := 0) -> Dictionary:
    var out: Dictionary = (boss_body(b) as Dictionary).duplicate(true)
    out["name"] = b["title"]
    out["h"] = float(b["h"]) * LORD_SCALE
    out["tint"] = b["tint"]
    out["boss"] = true
    out["note"] = b.get("note", "")
    out["aura"] = b.get("aura", Color(1, 0.8, 0.4))
    out["lift"] = float(out.get("lift", 0.0)) * float(out["h"]) / float(boss_body(b)["h"]) * 0.5
    if String(b.get("body", "")) == "dragon":
        out["lift"] = 0.0       # the great wyrms stand on the ground; a hero reaches about their ankle
    if b.has("hand"):
        out["hand"] = b["hand"]
        out["off"] = b.get("off", "")
        out["wscale"] = b.get("wscale", 1.0)
        out["wglow"] = b.get("glow", 0.0)
    # D97: the lord stands up in ITS OWN BODY (assets/monsters/lords/, art lane). Art built each
    # one at its canon height (renders/art/lords/_report.json size z == BOSS_DEFS h, all eight),
    # so h above is already art's number - nothing re-derived. Static meshes: no armature, no
    # KayKit props, art's own paint. A lord with no model on disk is NAMED, not silently swapped.
    # Mr E 16 Dec: every great wyrm is the one winged dragon, told apart by size and colour (the static coiled
    # lord models for the Gravewyrm and Mourncoil are not used)
    var winged := String(b.get("body", "")) == "dragon"
    var lp := "" if winged else lord_model(String(b.get("id", "")))
    if lp != "":
        out["path"] = lp
        out["anims"] = {}
        out["hand"] = ""
        out["off"] = ""
        out["lift"] = 0.0
        out["tint"] = Color(1, 1, 1)
        out["glow"] = Color(0, 0, 0)
        out["particle"] = ""
        out["lord_model"] = true
    elif not winged and String(b.get("id", "")) != "" and not lord_no_model.has(String(b.get("id", ""))):
        lord_no_model.append(String(b.get("id", "")))
    # D97: the lord's numbers come OUT OF data/bosses.json (lesser / greater) where the writer
    # gave one; BOSS_DEFS is only the fallback for a stat the file does not carry.
    var fr := lord_file_row(String(b.get("id", "")))
    if fr.has("shape"):
        out["shape"] = String(fr["shape"])
    if fr.has("speed"):
        out["spd"] = float(fr["speed"])
    # L45: hp, damage and the mechanics all take the depth curve
    out["boss_hp"] = lord_canon(b, "hp") * lord_hp_mult(floor_no)
    out["boss_atk"] = lord_canon(b, "atk") * lord_atk_mult(floor_no)
    out["id"] = b.get("id", "")
    out["depth_step"] = depth_step(floor_no)
    out["ways"] = scale_ways((LORD_WAYS.get(String(b.get("id", "")), {}) as Dictionary).duplicate(true), floor_no)
    # L29b: if next_boss drew a written variant of this lord, it is applied LAST, over a lord
    # that is otherwise complete - so a unique is always a real lord first.
    var uq: Dictionary = (b.get("uniq", {}) as Dictionary)
    if not uq.is_empty():
        out = apply_lord_unique(out, b, uq, floor_no)
    return out

## ---- L29b: RARE UNIQUES. NOT new lords - modified versions of the EIGHT, and the content
## writer has already WRITTEN all of them (data/bosses.json: lesser_uniques, greater_uniques).
## That file is theirs: this READS it and never writes it, and keeps no second copy of a variant
## anywhere in this script. A variant keeps its lord's shape - the same body, the same LORD_WAYS
## mechanic, the same bag, the same L45 depth curve - and twists only what the writer skewed
## (hp / speed / attack) plus how it LOOKS, so a rare one is recognisable on stream before
## anybody has read the name card.
const LORD_UNIQUE_CHANCE := 0.18
const BOSSES_JSON := "res://data/bosses.json"
## the cold scar-light every rare one carries, whatever lord it is a version of
const UNIQ_LIGHT := Color(0.86, 0.93, 1.0)
## test hooks: a roll below the chance forces one (negative = roll); a name pins the draw
static var force_lord_unique := -1.0
static var only_lord_unique := ""
static var _last_uniq := ""
static var _uniq_by_lord: Dictionary = {}
static var _uniq_orphans: Array = []

## ---- D97: the lords' own rows in data/bosses.json (lesser / greater), and their bodies.
const LORD_DIR := "res://assets/monsters/lords/"
static var lord_no_model: Array = []
static var _bosses_raw: Dictionary = {}
static var _lord_rows: Dictionary = {}
static var lord_row_orphans: Array = []
static func bosses_raw() -> Dictionary:
    if not _bosses_raw.is_empty():
        return _bosses_raw
    var f := FileAccess.open(BOSSES_JSON, FileAccess.READ)
    if f == null:
        return _bosses_raw
    var raw = JSON.parse_string(f.get_as_text())
    f.close()
    if typeof(raw) == TYPE_DICTIONARY:
        _bosses_raw = raw
    return _bosses_raw
static func lord_model(lord_id: String) -> String:
    if lord_id == "":
        return ""
    var p := LORD_DIR + lord_id + ".glb"
    return p if ResourceLoader.exists(p) else ""
## the writer's row for a lord, matched on its canon title with or without "The "
static func lord_file_row(lord_id: String) -> Dictionary:
    if _lord_rows.is_empty():
        for k in ["lesser", "greater"]:
            for v in (bosses_raw().get(k, []) as Array):
                if typeof(v) != TYPE_DICTIONARY:
                    continue
                var nm := String((v as Dictionary).get("name", ""))
                var hit := ""
                for lk in BOSS_DEFS:
                    var t := String((BOSS_DEFS[lk] as Dictionary)["title"])
                    if t == nm or t.trim_prefix("The ") == nm:
                        hit = String(lk)
                        break
                if hit == "":
                    lord_row_orphans.append(nm)
                    continue
                var row: Dictionary = (v as Dictionary).duplicate()
                row["bag"] = k
                _lord_rows[hit] = row
    return (_lord_rows.get(lord_id, {}) as Dictionary)
## a lord's canon stat: the file's number when the writer gave one, else BOSS_DEFS
static func lord_canon(b: Dictionary, stat: String) -> float:
    var fr := lord_file_row(String(b.get("id", "")))
    var fk: String = {"hp": "hp", "atk": "attack", "spd": "speed"}.get(stat, stat)
    if fr.has(fk):
        return float(fr[fk])
    return float(b.get(stat, 0.0))

## every written variant, filed under the lord it modifies. Loaded once. A variant is matched to
## its lord by that lord's own canon title, which is how the writer names them ("The Hollow King,
## Thrice-Kindled"). No title is a prefix of another, so the match is unambiguous.
static func lord_uniques() -> Dictionary:
    if not _uniq_by_lord.is_empty():
        return _uniq_by_lord
    var f := FileAccess.open(BOSSES_JSON, FileAccess.READ)
    if f == null:
        push_warning("L29b: %s could not be read - no rare uniques will rise" % BOSSES_JSON)
        return _uniq_by_lord
    var raw = JSON.parse_string(f.get_as_text())
    f.close()
    if typeof(raw) != TYPE_DICTIONARY:
        push_warning("L29b: %s did not parse - no rare uniques will rise" % BOSSES_JSON)
        return _uniq_by_lord
    for k in ["lesser_uniques", "greater_uniques"]:
        for v in ((raw as Dictionary).get(k, []) as Array):
            if typeof(v) != TYPE_DICTIONARY:
                continue
            var vd: Dictionary = v as Dictionary
            var nm := String(vd.get("name", ""))
            var lord_id := ""
            for lk in BOSS_DEFS:
                if nm.begins_with(String((BOSS_DEFS[lk] as Dictionary)["title"])):
                    lord_id = String(lk)
                    break
            if lord_id == "":
                # written for something that is not one of the eight: it is never spawned, and
                # uniq_orphans() reports it so the miss is visible instead of silent.
                _uniq_orphans.append(nm)
                continue
            if not _uniq_by_lord.has(lord_id):
                _uniq_by_lord[lord_id] = []
            (_uniq_by_lord[lord_id] as Array).append(vd)
    return _uniq_by_lord

## written variants that match no canon lord - should be empty; reported, not swallowed
static func uniq_orphans() -> Array:
    lord_uniques()
    return _uniq_orphans

## THE SPAWN RULE: rare, drawn only from this lord's own variants, and never the same one twice
## running, so a repeat inside one session still looks like a different rare thing.
static func lord_unique_for(lord_id: String, roll: float) -> Dictionary:
    var pool: Array = (lord_uniques().get(lord_id, []) as Array)
    if pool.is_empty():
        return {}
    if only_lord_unique != "":
        for v in pool:
            if String((v as Dictionary).get("name", "")) == only_lord_unique:
                _last_uniq = only_lord_unique
                return (v as Dictionary).duplicate(true)
        return {}
    if roll >= LORD_UNIQUE_CHANCE:
        return {}
    var fresh: Array = []
    for v in pool:
        if String((v as Dictionary).get("name", "")) != _last_uniq:
            fresh.append(v)
    if fresh.is_empty():
        fresh = pool
    var pick: Dictionary = fresh[randi() % fresh.size()] as Dictionary
    _last_uniq = String(pick.get("name", ""))
    return pick.duplicate(true)

## Apply a written variant to an already-built lord def. The lord's shape is KEPT: same body,
## same ways, same depth curve. Only the writer's own skew is applied, and the visible modifier.
static func apply_lord_unique(out: Dictionary, b: Dictionary, uq: Dictionary, floor_no: int) -> Dictionary:
    out["name"] = String(uq.get("name", out.get("name", "")))
    out["note"] = String(uq.get("shape", out.get("note", "")))
    out["rare"] = true                  # boss_bar ALREADY reads this - no UI file is touched
    out["lord_unique"] = true
    out["lord_title"] = String(b.get("title", ""))
    var canon_hp := maxf(1.0, lord_canon(b, "hp"))
    var ratio := 1.0
    if uq.has("hp"):
        ratio = float(uq["hp"]) / canon_hp
        out["boss_hp"] = float(uq["hp"]) * lord_hp_mult(floor_no)
    if uq.has("attack"):
        out["boss_atk"] = float(uq["attack"]) * lord_atk_mult(floor_no)
    if uq.has("speed"):
        out["spd"] = float(uq["speed"])
    # THE VISIBLE MODIFICATION, and it is two things so it reads at a glance and on a still:
    # the skew is carried in its SIZE (a swollen one is bigger, a famished one leaner - a cube
    # root so even the widest skew stays a believable version of the same lord), and every rare
    # one takes a cold scar-light in its tint, its aura and its weapon that no plain lord has.
    var size := clampf(pow(ratio, 0.34), 0.82, 1.18)
    out["h"] = float(out.get("h", 1.0)) * size
    out["lift"] = float(out.get("lift", 0.0)) * size
    out["uniq_size"] = size
    out["tint"] = (out.get("tint", Color(1, 1, 1)) as Color).lerp(UNIQ_LIGHT, 0.30)
    out["aura"] = (out.get("aura", Color(1, 0.8, 0.4)) as Color).lerp(UNIQ_LIGHT, 0.40)
    if out.has("hand"):
        out["wglow"] = maxf(float(out.get("wglow", 0.0)), 1.1)
    return out

## ---- S2 (sound): each creature's voice from the RPG sound library (Sfx kinds), heard on
## spawn, on death and - for a lord - on arrival. Matched on what the creature IS (its type,
## its body, its name, its model), most specific first; its family is the fallback.
const VOICES := [
    ["dragon", "dragon_roar"], ["wyrm", "dragon_roar"], ["whelp", "dragon_roar"], ["drake", "dragon_roar"], ["ashwing", "dragon_roar"],
    ["minotaur", "minotaur_bellow"], ["troll", "troll_roar"], ["giant_", "giant_footstep"], ["ogre", "giant_footstep"],
    ["orc", "orc_roar"], ["goblin", "goblin_screech"], ["puglin", "goblin_screech"],
    ["demon", "demon_growl"], ["imp", "demon_growl"],
    ["wraith", "wraith_whisper"], ["ghost", "ghost_wail"], ["spirit", "ghost_wail"], ["zombie", "zombie_moan"], ["ghoul", "zombie_moan"],
    ["skeleton", "skeleton_rattle"], ["bone", "skeleton_rattle"], ["gravecaller", "skeleton_rattle"], ["sentinel", "skeleton_rattle"],
    ["slime", "slime_squish"], ["ooze", "slime_squish"],
    ["spider", "spider_skitter"], ["bat", "bat_screech"],
    ["viper", "snake_hiss"], ["adder", "snake_hiss"], ["snake", "snake_hiss"],
    ["frog", "frog_ribbit"], ["wasp", "insect_buzz"], ["rat", "cat_hiss"],
]
const FAMILY_VOICE := {"undead": "skeleton_rattle", "ooze": "slime_squish", "fiend": "demon_growl", "wyrm": "dragon_roar", "beast": "wolf_growl",
    "the fallen": "wraith_whisper"}   # D100: S2 found the ash wight voiceless - the fallen whisper

static func voice_of(d: Dictionary) -> String:
    # the lost delver is one of us, not a creature - a man's grunt
    if String(d.get("type", d.get("body", ""))) == "lost":
        return "male_grunt"
    var words := " ".join([d.get("type", ""), d.get("body", ""), d.get("id", ""), d.get("name", ""), String(d.get("path", "")).get_file()]).to_lower()
    for pair in VOICES:
        if words.contains(String(pair[0])):
            return String(pair[1])
    return String(FAMILY_VOICE.get(String(d.get("family", "")), ""))

## SV-176 e13 (original) / e14 (this version): preload every monster /
## weapon .glb at boot AND instantiate a throwaway copy of each one so
## Godot's full prep chain runs once per type (shader compile, texture
## upload, material setup, animation-library parse, mesh index build) -
## not just the PackedScene bytes. e13's load()-only version left the
## instantiate() cost on the hot path, which is why floor loads still
## hit 500-1000 ms per new monster type after that fix. e14 pays the
## FULL cost at boot, so mid-game Monster.new's _ready chain is warm
## at every layer.
##
## Pass `host` (town) so instantiated nodes briefly enter the scene
## tree - that is what forces Godot to run _ready / fire resource
## loaders. Each throwaway is free'd inside the same call, so the net
## node-count delta is zero.
##
## Boot cost: ~3-8 s. Idempotent via _preloaded; no-op after first call.
static var _preloaded := false

static func preload_all(host: Node = null) -> void:
    if _preloaded:
        return
    _preloaded = true
    var paths: Dictionary = {}
    var monster_paths: Dictionary = {}
    for key in TYPES:
        var v: Dictionary = TYPES[key]
        var mp: String = String(v.get("path", ""))
        if mp != "":
            monster_paths[mp] = true
            paths[mp] = true
        for pk in ["hand", "off"]:
            var p: String = String(v.get(pk, ""))
            if p != "":
                paths[p] = true
        if v.has("paths"):
            for p2 in (v["paths"] as Array):
                monster_paths[String(p2)] = true
                paths[String(p2)] = true
    for key in BOSS_DEFS:
        var v2: Dictionary = BOSS_DEFS[key]
        for pk in ["hand", "off"]:
            var p: String = String(v2.get(pk, ""))
            if p != "":
                paths[p] = true
    for key in UNIQUES:
        var v3: Dictionary = UNIQUES[key]
        for pk in ["hand", "off"]:
            var p: String = String(v3.get(pk, ""))
            if p != "":
                paths[p] = true
    # Imp / puglin graft their animations from the Universal Animation
    # Library at Monster._graft_ual time; preload the libs too.
    paths["res://assets/monsters/UAL1.glb"] = true
    paths["res://assets/monsters/UAL2.glb"] = true
    monster_paths["res://assets/monsters/UAL1.glb"] = true
    monster_paths["res://assets/monsters/UAL2.glb"] = true
    # SV-184: Jestiny is a NEW_TYPES entry (not iterated above - preload_all walks
    # TYPES only). Her .glb is on the critical path of the 7500-bit Summon raid,
    # so the first spawn cannot be the one that pays the load cost. Add it here.
    paths["res://assets/characters/pantheon/jestiny.glb"] = true
    monster_paths["res://assets/characters/pantheon/jestiny.glb"] = true
    # 1) warm the PackedScene cache for EVERY path.
    var loaded := 0
    var cached_scenes: Array = []
    for p in paths:
        var sp: String = String(p)
        if ResourceLoader.exists(sp):
            cached_scenes.append(load(sp))
            loaded += 1
    # 2) instantiate + free each MONSTER .glb once so meshes / anims /
    #    materials / textures / shaders go through Godot's full prep.
    #    Weapons are small and cheap; skip the instantiate step for
    #    them (just the PackedScene cache from step 1 is enough).
    var warmed := 0
    if host != null:
        for p in monster_paths:
            var sp2: String = String(p)
            if not ResourceLoader.exists(sp2):
                continue
            var ps: PackedScene = load(sp2) as PackedScene
            if ps == null:
                continue
            var inst: Node = ps.instantiate()
            # Add to host so _ready fires on children (AnimationPlayers,
            # MeshInstance3Ds), triggering material + shader preparation.
            host.add_child(inst)
            # Walk once so Godot touches every mesh surface; then free.
            var stack: Array = [inst]
            while not stack.is_empty():
                var c: Node = stack.pop_back()
                if c is MeshInstance3D:
                    var mi: MeshInstance3D = c
                    if mi.mesh:
                        for i in range(mi.mesh.get_surface_count()):
                            mi.mesh.surface_get_material(i)
                for g in c.get_children():
                    stack.append(g)
            inst.queue_free()
            warmed += 1
    print("[BESTIARY] preloaded %d .glbs, instantiated %d monster bodies" % [loaded, warmed])
    # Keep cached_scenes alive for the rest of the run so they don't
    # get freed by resource-cache eviction between floor loads.
    _scene_refs = cached_scenes

static var _scene_refs: Array = []
