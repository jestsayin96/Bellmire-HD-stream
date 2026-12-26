## PORTED VERBATIM from the old game (trial-and-error, read only). Pure data + rules, no Twitch connection.
class_name Roster
extends Node

# Persistent viewer characters for Jests Medieval Adventure.
#
# Keyed by Twitch USER-ID, never display name: viewers rename themselves and a
# name key would orphan their hero. The id arrives in the IRC tags as `user-id`.
#
# S161 / RULING sup-nov27-0209 (Mr. E): RESPAWN WITH CORPSE RUN. Permadeath is struck.
# A hero who falls wakes in town - same hero, gear, level. Death costs gear
# durability (threshold: >25 full, 1-25 half, 0 broken) and drops carried gold and
# consumables in a bag on the floor (`bags`, 1 h owner-only, then finders keepers,
# gone at 2 h). `fallen` stays as the war record (`!memorial`), not a graveyard.
#
# No Twitch dependency in here on purpose - this is pure data and rules so it
# can be driven from a fake chat feed and tested headless.

const SafeFile := preload("res://scripts/safe_file.gd")
const SAVE_PATH := "user://roster.json"
# Proper D&D abilities. Scores run 3-18 from 4d6-drop-lowest; the MODIFIER is
# floor((score - 10) / 2), so 10-11 is +0 and 18 is +4. Every derived number
# uses the modifier, never the raw score.
const STATS := ["str", "dex", "con", "int", "wis", "cha"]
const STAT_FULL := {
    "str": "Strength", "dex": "Dexterity", "con": "Constitution",
    "int": "Intelligence", "wis": "Wisdom", "cha": "Charisma",
}

static func modifier(score: int) -> int:
    return int(floor((float(score) - 10.0) / 2.0))

static func sign_str(n: int) -> String:
    return ("+%d" % n) if n >= 0 else str(n)

# Eight callings from five models. A class is a MODEL plus a weapon FAMILY plus
# an offhand plus a stat profile - so Rogue+crossbow+quiver reads as a Ranger
# and Rogue+twin-blades reads as a Duelist without needing new meshes.
## L6: heroes wear the KayKit Adventurers 2.0 bodies (CC0, assets/characters/kaykit_adv2), baked by
## tools/_bake_adv2.gd into scenes with the shared animation library. Relative to the
## KayKit 1.0 folder the hero loader prefixes (it resolves to res://assets/...).
const ADV2 := "../../../../assets/characters/kaykit_adv2/hero_"
const CLASSES := {
    "knight":    {"hp": 72, "atk": 11, "spd": 4.2, "model": ADV2 + "Knight.tscn",
                  "family": "blade", "offhand": "shield_square.gltf",
                  "primary": "str", "blurb": "Stout, shielded. Hard to kill, slow to finish a fight."},
    "warden":    {"hp": 80, "atk": 10, "spd": 3.9, "model": ADV2 + "Knight.tscn",
                  "family": "axe", "offhand": "shield_round_barbarian.gltf",
                  "primary": "str", "blurb": "The wall the dungeon breaks on."},
    "barbarian": {"hp": 88, "atk": 13, "spd": 4.4, "model": ADV2 + "Barbarian.tscn",
                  "family": "axe", "offhand": "",
                  "primary": "str", "blurb": "The most meat. Swings heavy, guards nothing."},
    "rogue":     {"hp": 48, "atk": 15, "spd": 5.4, "model": ADV2 + "Rogue.tscn",
                  "family": "blade", "offhand": "",
                  "primary": "dex", "blurb": "Fast and sharp, but folds under a real hit."},
    "duelist":   {"hp": 52, "atk": 16, "spd": 5.1, "model": ADV2 + "Rogue.tscn",
                  "family": "blade", "offhand": "dagger.gltf",
                  "primary": "dex", "blurb": "Two blades, no patience."},
    "ranger":    {"hp": 55, "atk": 14, "spd": 4.9, "model": ADV2 + "Ranger.tscn",
                  "family": "ranged", "offhand": "quiver.gltf", "offhand_bone": "chest",
                  "primary": "dex", "blurb": "Kills things before they arrive."},
    "mage":      {"hp": 42, "atk": 19, "spd": 4.0, "model": ADV2 + "Mage.tscn",
                  "family": "arcane", "offhand": "",
                  "primary": "int", "blurb": "Hits hardest. Dies hardest."},
    "sage":      {"hp": 50, "atk": 9, "spd": 4.0, "model": ADV2 + "Mage.tscn",
                  "family": "arcane", "offhand": "spellbook_open.gltf",
                  "primary": "wis",
                  "blurb": "Mends the party faster than the dark can open it."},
    "cleric":    {"hp": 60, "atk": 12, "spd": 4.1, "model": ADV2 + "Mage.tscn",
                  "family": "arcane", "offhand": "shield_round.gltf",
                  "primary": "wis", "blurb": "Keeps the party upright longer than it deserves."},
    # ---- L4: six more callings, built the old way (a body + a family + an
    # offhand + a stat profile), each with one thing it does in a fight
    # (Delve reads "ability") and a cloak colour so it reads at stream distance.
    "paladin":   {"hp": 70, "atk": 11, "spd": 4.1, "model": ADV2 + "Knight.tscn",
                  "family": "blade", "offhand": "shield_badge_color.gltf", "kind": "sword",
                  "primary": "str", "ability": "smite", "cape": Color(0.92, 0.86, 0.62),
                  "blurb": "Lays hands on the fallen, and hits the dead twice as hard."},
    "necromancer": {"hp": 44, "atk": 17, "spd": 4.0, "model": ADV2 + "Mage.tscn",
                  "family": "arcane", "offhand": "spellbook_closed.gltf", "kind": "staff",
                  "primary": "int", "ability": "drain", "cape": Color(0.10, 0.16, 0.12),
                  "blurb": "Reads the scar's own grammar. Drinks back what it spends."},
    "monk":      {"hp": 58, "atk": 13, "spd": 5.6, "model": ADV2 + "Rogue.tscn",
                  "family": "open", "offhand": "", "kind": "quarterstaff",
                  "primary": "dex", "ability": "flurry", "cape": Color(0.90, 0.55, 0.18),
                  "blurb": "Fast hands, no armour, no fear of the dark."},
    "druid":     {"hp": 54, "atk": 12, "spd": 4.1, "model": ADV2 + "Mage.tscn",
                  "family": "arcane", "offhand": "", "kind": "staff",
                  "primary": "wis", "ability": "thorns", "cape": Color(0.22, 0.48, 0.20),
                  "blurb": "Brought the meadow down with them. Thorns take the crowd."},
    "warlock":   {"hp": 46, "atk": 17, "spd": 4.3, "model": ADV2 + "Rogue_Hooded.tscn",
                  "family": "arcane", "offhand": "spellbook_closed.gltf", "kind": "wand",
                  "primary": "cha", "ability": "hex", "cape": Color(0.36, 0.14, 0.46),
                  "blurb": "Struck a bargain with something below. Marks a thing for everyone."},
    "bard":      {"hp": 52, "atk": 12, "spd": 4.8, "model": ADV2 + "Rogue.tscn",
                  "family": "blade", "offhand": "", "kind": "dagger",
                  "primary": "cha", "ability": "inspire", "cape": Color(0.70, 0.12, 0.16),
                  "blurb": "Sings the party steady. Everyone swings truer while they stand."},
}
## ---- L5: the peoples of the valley. The old game names none (its folk read
## as valley humans), so these are new: the common five, plus one only this
## world has - the scarkin, born too near the scar. 5e-style ability bonuses
## (capped at 20), one trait each that Delve reads, and a look (Gear dresses it).
## darkvision: no disadvantage when the oil is gone. lucky: a natural 1 is rolled again.
const SPECIES := {
    "human":    {"bonus": {"str": 1, "dex": 1, "con": 1, "int": 1, "wis": 1, "cha": 1}, "trait": "",
                 "weight": 34, "blurb": "valley-born, like most of Bellmire"},
    "elf":      {"bonus": {"dex": 2, "int": 1}, "trait": "darkvision", "weight": 12,
                 "scale": Vector3(0.96, 1.05, 0.96), "skin": Color(1.0, 0.96, 0.92), "parts": ["ears"],
                 "blurb": "out of the old woods past the fields; sees in the dark"},
    "dwarf":    {"bonus": {"con": 2, "wis": 1}, "trait": "darkvision", "weight": 14,
                 "scale": Vector3(1.12, 0.86, 1.12), "skin": Color(1.0, 0.86, 0.78), "parts": ["beard"],
                 "blurb": "down from the hill mines; sees in the dark"},
    "halfling": {"bonus": {"dex": 2, "cha": 1}, "trait": "lucky", "weight": 12,
                 "scale": Vector3(0.80, 0.78, 0.80), "skin": Color(1.0, 0.94, 0.88), "parts": [],
                 "blurb": "from the field-farms; a natural 1 is rolled again"},
    "orc":      {"bonus": {"str": 2, "con": 1}, "trait": "darkvision", "weight": 14,
                 "scale": Vector3(1.10, 1.06, 1.10), "skin": Color(0.62, 0.80, 0.54), "parts": ["tusks"],
                 "blurb": "came over the west road and stayed; sees in the dark"},
    "scarkin":  {"bonus": {"cha": 2, "int": 1}, "trait": "darkvision", "weight": 8,
                 "scale": Vector3(1.0, 1.0, 1.0), "skin": Color(0.84, 0.74, 0.98), "parts": ["shard"],
                 "blurb": "born too near the scar; its light in the eyes, its dark no bother"},
}

func _any_species() -> String:
    var total := 0
    for k in SPECIES:
        total += int(SPECIES[k]["weight"])
    var r := rng.randi() % total
    for k in SPECIES:
        r -= int(SPECIES[k]["weight"])
        if r < 0:
            return k
    return "human"

func _with_species(stats: Dictionary, species: String) -> Dictionary:
    var b: Dictionary = SPECIES.get(species, {}).get("bonus", {})
    for k in b:
        stats[k] = mini(20, int(stats.get(k, 10)) + int(b[k]))
    return stats

static func species_of(h: Dictionary) -> String:
    return String(h.get("species", "human"))

## ---- S2: the voice a hero shouts and dies in ("male" / "female"), kept on the hero once
## chosen. The KayKit bodies that read one way decide it (the Rogue and the hooded Rogue are
## women, the Knight, the Barbarian and the Mage men); for any other body (the Ranger) a
## stable coin-flip on the hero, so a hero never changes voice between delves.
static func voice_of(h: Dictionary) -> String:
    if h.has("voice"):
        return String(h["voice"])
    var model := String((CLASSES.get(String(h.get("class", "")), {}) as Dictionary).get("model", "")).get_file()
    var v := "female" if model.contains("Rogue") else ("male" if model.contains("Knight") or model.contains("Barbarian") or model.contains("Mage") else ("female" if hash(String(h.get("id", h.get("name", "")))) % 2 == 0 else "male"))
    h["voice"] = v
    return v

static func has_trait(h: Dictionary, t: String) -> bool:
    return String(SPECIES.get(species_of(h), {}).get("trait", "")) == t

## L4: the casters throw bolts from range; the healers mend
const CASTERS := ["mage", "sage", "cleric", "necromancer", "druid", "warlock"]

# Only four weapon meshes per family exist, so the top tiers reuse a mesh and
# separate themselves by SIZE and GLOW instead. A dragontooth blade is the same
# geometry as a runed one, bigger and lit from within.
const FAMILIES := {
    "blade":  ["dagger.gltf", "sword_1handed.gltf", "sword_2handed.gltf", "sword_2handed_color.gltf"],
    "axe":    ["axe_1handed.gltf", "axe_1handed.gltf", "axe_2handed.gltf", "axe_2handed.gltf"],
    "arcane": ["wand.gltf", "wand.gltf", "staff.gltf", "staff.gltf"],
    "ranged": ["crossbow_1handed.gltf", "crossbow_1handed.gltf", "crossbow_2handed.gltf", "crossbow_2handed.gltf"],
}

# tiered goods. index is the tier the viewer owns; 0 means nothing bought yet.
const WEAPONS := [
    {"name": "bare hands", "cost": 0,    "atk": 0,  "scale": 0.0, "glow": 0.0, "dice": [1, 4]},
    {"name": "plain steel", "cost": 60,  "atk": 4,  "scale": 1.0, "glow": 0.0, "dice": [1, 6]},
    {"name": "fine steel",  "cost": 160, "atk": 9,  "scale": 1.05, "glow": 0.0, "dice": [1, 8]},
    {"name": "runed",       "cost": 420, "atk": 16, "scale": 1.12, "glow": 0.5, "dice": [1, 10]},
    {"name": "dragontooth", "cost": 1100,"atk": 26, "scale": 1.25, "glow": 1.0, "dice": [1, 12]},
    # L3: found only below (Gear.WEAPONS carries the same row) - no smith makes it
    {"name": "scarforged",  "cost": 0,   "atk": 34, "scale": 1.3, "glow": 1.3, "found": true, "dice": [2, 8]},
]
# "ac" is the 5E armour bonus on top of 10 + DEX. Armour used to give hit
# points only, which is not how D&D works: better armour should make you
# harder to HIT, not spongier.
const ARMOUR := [
    {"name": "rags", "cost": 0, "hp": 0, "ac": 0},
    {"name": "leather", "cost": 50, "hp": 10, "ac": 1},
    {"name": "chainmail", "cost": 150, "hp": 26, "ac": 3},
    {"name": "plate", "cost": 400, "hp": 48, "ac": 5},
    {"name": "warded plate", "cost": 1000, "hp": 80, "ac": 7},
    {"name": "scarwoven mail", "cost": 0, "hp": 110, "ac": 8, "found": true},
]
## the forge's best: the found-only tiers above are never sold
static func forged_max(list: Array) -> int:
    var top := 0
    for i in range(list.size()):
        if not bool((list[i] as Dictionary).get("found", false)):
            top = i
    return top
# WHAT THE TOWN CAN MAKE. His design: levelling the town "unlocks more gear
# and stuff potions". A hamlet's smith does not forge warded plate - the top
# tiers are gated behind Bellmire itself growing, which gives the valley's
# prosperity a direct, visible payoff for every viewer with a purse.
#
# Set once a day from Sim.town_level. Defaults wide open so the harness and
# any test that never builds a town are unaffected.
static var town_tier := 4

static func tier_for_town(level: int) -> int:
    return clampi(level, 1, 4)

const POTION_COST := 35
# A flask of lamp oil. Deliberately cheap: light is the one thing nobody
# should be priced out of, because a hero who cannot afford it drags the
# whole party into the dark (see Expedition).
const OIL_COST := 12
# S86: a hero already at the best forgeable tier pays this fraction (1/N) of the
# steel's cost to have it reworked into another kind. Named so the chat bot's
# `forge`.cost "a quarter" guard reads the engine rather than its own wording.
const REWORK_DIVISOR := 4
const REROLL_COST := 120
const RESPEC_COST := 300        # economy pass 18 Dec (was 200)

var heroes := {}        # user_id -> hero dictionary
var patrons := {}       # user_id -> {name, given} - who has given to the valley
var fallen := []        # newest first; the memorial
var bags := []          # S161: corpse-run bags {owner, name, floor, gold, potions, oil, t}

# S161 death model numbers (RULING sup-nov27-0209)
const DUR_DEGRADED_AT := 25      # above this, full power
const DUR_GRACE_DELVES := 3      # first 3 delves: no durability loss on death
const DUR_BASE_LOSS := 8         # every death
const DUR_PER_FLOOR := 3         # plus this per floor of depth
const BAG_OWNER_S := 3600        # owner-only retrieval window
const BAG_LIFE_S := 7200         # then anyone; gone after this
## FX-17 #10: after the walk-over window closes, a fallen hero's bag stays RECLAIMABLE by its owner
## for this long (channel-point reclaim from the hub). TODO Mr E: tune the window and the price.
const RECLAIM_WINDOW_SECONDS := 7 * 24 * 3600
const RECLAIM_COST_POINTS := 500
var rng := RandomNumberGenerator.new()

signal changed(user_id: String)
var gold_sinks: Node = null      # FX-38: set by town; every spend() that names a hero is tallied by category
signal announced(line: String, colour: Color)
## D70.2: a moment that belongs to ONE viewer - their hero died, was promoted, learned something.
## kind: "fell" | "rank" | "learned" | "lord" | "rare". text is GAME-generated only (no hero name,
## no viewer string).
signal hero_moment(user_id: String, kind: String, text: String)
signal letter_changed(user_id: String, was: String, now: String)   # S167 System 43
## D70.2 remainder: RARE is a find from the top of the ladder - a runed/dragontooth/scarforged
## weapon or plate/warded/scarwoven armour (tier >= RARE_TIER). It is told when the hero COMES HOME
## with it (Delve._finish -> came_home), not when it is prised loose - a hero who dies below did not
## come home with anything. Held per uid in memory only; never persisted, never told late.
const RARE_TIER := 3
var _rare_finds := {}               # uid -> {"what": game-made item name, "floor": int}

func _init() -> void:
    rng.randomize()

## D37: E3PO voice hook. The town-held Notables carries _e3po_say; Roster is
## a child of town in live play (town.gd:_start_guild adds it), so get_parent()
## reaches it. In the harness Roster is standalone and this no-ops, which keeps
## the tests that build a bare Roster unaffected.
func _e3po(cat: String, sub := "") -> void:
    var p := get_parent()
    if p == null:
        return
    var n = p.get("notables") if p.get("notables") != null else null
    if n != null and n.has_method("_e3po_say"):
        n._e3po_say(cat, sub)


## S300: push a notification line via the sibling Notifications node.
## Same pattern as _e3po: a child of town reaches siblings via get_parent().
## No-ops in the test harness where Roster is standalone.
func _notify(h: Dictionary, type: String, tokens: Dictionary = {}) -> void:
    var p := get_parent()
    if p == null:
        return
    var n = p.get("notifications")
    if n != null and n.has_method("push_line"):
        n.push_line(h, type, tokens)

# ----------------------------------------------------------------- lifecycle
func fresh(user_id: String, display: String, cls := "", species := "") -> Dictionary:
    # D37: a returning viewer - uid was in the roster already and their old hero
    # fell - is Mr. E's favourite tell for E3PO. A first-time enlist is NOT
    # "returns"; check before the write so "already had an entry" means a true
    # re-enlist after a death.
    var returning := heroes.has(user_id) and not bool(heroes[user_id].get("alive", true))
    if cls == "" or not CLASSES.has(cls):
        cls = CLASSES.keys()[rng.randi() % CLASSES.size()]
    if not SPECIES.has(species):
        species = _any_species()
    var h := {
        "id": user_id, "name": display, "class": cls, "species": species,
        "stats": _with_species(roll_stats(cls), species), "weapon": 0, "armour": 0, "potions": 0,
        "oil": 0,
        "gold": 0, "level": 1, "xp": 0,
        "delves": 0, "kills": 0, "deepest": 0, "alive": true,
    }
    load("res://scripts/starter_kit.gd").equip(h)    # System 14: plain steel, leather, 40g, 1 pot, 2 oil
    heroes[user_id] = h
    if returning:
        _e3po("viewer_returns")
    return h

# 4d6 drop lowest, the way a tabletop roll goes. Range 3-18, centred near 12.
#
# The six rolls are then ASSIGNED rather than dealt out blind: the best roll
# goes to the class's primary ability, exactly as a player would place it. A
# sage with STR 18 and WIS 8 is a wasted character sheet.
## Mr E, 20 Dec: a LITTLE harder to roll above 15 - a 16+ is thrown again this often (the second throw stands)
static var high_reroll := 0.25

func roll_stats(cls := "") -> Dictionary:
    var rolls := []
    for i in range(STATS.size()):
        var d := [rng.randi_range(1, 6), rng.randi_range(1, 6),
                  rng.randi_range(1, 6), rng.randi_range(1, 6)]
        d.sort()
        var total := int(d[1] + d[2] + d[3])
        if total > 15 and rng.randf() < high_reroll:
            d = [rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6), rng.randi_range(1, 6)]
            d.sort()
            total = int(d[1] + d[2] + d[3])
        rolls.append(total)
    rolls.sort()
    rolls.reverse()                       # best first
    var order := STATS.duplicate()
    if cls != "" and CLASSES.has(cls):
        var prim := String(CLASSES[cls].get("primary", "str"))
        order.erase(prim)
        _shuffle(order)
        order.push_front(prim)
    else:
        _shuffle(order)
    var out := {}
    for i in range(order.size()):
        out[String(order[i])] = int(rolls[i])
    return out

# own shuffle so a seeded rng gives reproducible characters
func _shuffle(a: Array) -> void:
    for i in range(a.size() - 1, 0, -1):
        var j := rng.randi_range(0, i)
        var t = a[i]; a[i] = a[j]; a[j] = t

func get_hero(user_id: String) -> Dictionary:
    return heroes.get(user_id, {})

func is_alive(user_id: String) -> bool:
    var h := get_hero(user_id)
    return not h.is_empty() and bool(h.get("alive", false))

# derived combat numbers: class base + stat modifiers + gear
# ---------------------------------------------------------- the 5E numbers
# Which two abilities each class is proficient in, as on the sheet.
const SAVES := {
    "knight": ["str", "con"], "warden": ["con", "wis"],
    "barbarian": ["str", "con"], "rogue": ["dex", "int"],
    "duelist": ["dex", "cha"], "ranger": ["dex", "str"],
    "mage": ["int", "wis"], "sage": ["wis", "cha"], "cleric": ["wis", "cha"],
    # L4, as the 5e sheets have them
    "paladin": ["wis", "cha"], "necromancer": ["int", "wis"], "monk": ["str", "dex"],
    "druid": ["int", "wis"], "warlock": ["wis", "cha"], "bard": ["dex", "cha"],
}

# 5E proficiency: +2 at level 1, +1 every four levels after.
func prof(h: Dictionary) -> int:
    return 2 + int(floor((float(int(h.get("level", 1))) - 1.0) / 4.0))

# 10 + DEX + armour, and +2 for a shield in the off hand, as 5E does it.
## S161: the threshold model. 1.0 above 25%, 0.5 at 1-25%, 0.0 broken. Missing = 100.
func dur_factor(h: Dictionary, slot: String) -> float:
    var d := int(h.get("dur_" + slot, 100))
    if d > DUR_DEGRADED_AT:
        return 1.0
    return 0.5 if d > 0 else 0.0

func durability(h: Dictionary, slot: String) -> int:
    return int(h.get("dur_" + slot, 100))

func armour_class(h: Dictionary) -> int:
    var ac := 10 + mod(h, "dex") + int(round(float(ARMOUR[int(h.get("armour", 0))].get("ac", 0)) * dur_factor(h, "armour")))
    var off := String(CLASSES[String(h["class"])].get("offhand", ""))
    if off.begins_with("shield"):
        ac += 2
    # L4: a monk in no more than leather adds WIS (unarmoured defence)
    if String(h["class"]) == "monk" and int(h.get("armour", 0)) <= 1:
        ac += maxi(0, mod(h, "wis"))
    ac += int(acc_bonus(h, "ac"))
    return ac

# d20 + proficiency + the class's own ability, as the attack line on the sheet.
func attack_bonus(h: Dictionary) -> int:
    return prof(h) + mod(h, String(CLASSES[String(h["class"])].get("primary", "str"))) + int(acc_bonus(h, "hit"))

func save_bonus(h: Dictionary, stat: String) -> int:
    var b := mod(h, stat)
    if stat in SAVES.get(String(h["class"]), []):
        b += prof(h)
    return b + int(acc_bonus(h, "saves"))

func save_line(h: Dictionary) -> String:
    var parts := []
    for k: String in SAVES.get(String(h["class"]), []):
        parts.append("%s %s" % [k.to_upper(), sign_str(save_bonus(h, k))])
    return " ".join(parts)

func mod(h: Dictionary, stat: String) -> int:
    return modifier(int(h["stats"].get(stat, 10)))

func max_hp(h: Dictionary) -> float:
    return float(CLASSES[h["class"]]["hp"]) + float(mod(h, "con")) * 5.0 \
         + float(ARMOUR[int(h["armour"])]["hp"]) + acc_bonus(h, "hp")

# S64 MANA (supervisor ruling 20 Nov 10:16 CT, under Mr. E's 07:24 "Diablo/WoW/Elder Scrolls
# style"). ONE pool per spellcaster and ONE gate: every spell a delver casts spends MANA_COST,
# and the pool refills at MANA_REGEN per second only out of combat. A caster who runs dry falls
# back to the melee swing every other class uses; a mender who runs dry holds the mending until
# the fight ends. Each hero publishes h["mana"], h["mana_max"], h["mana_regen"] for the HUD.
# Non-spellcasters publish 0 / 0 and are never gated. REVERT: set MANA_ON false - spells are
# free again and nothing else changes.
const MANA_ON := false      # Mr. E: mana stays cancelled (19 Dec; it had been left on)
const MANA_BASE := 30.0       # every spellcaster's well
const MANA_PER_MOD := 6.0     # + this per point of the class's primary stat modifier
const MANA_COST := 6.0        # one spell, any spell
const MANA_REGEN := 5.0       # per second, out of combat only

## who draws on a pool at all: the CASTERS plus anyone with a mending power (the paladin)
func uses_mana(h: Dictionary) -> bool:
    return String(h["class"]) in CASTERS or heal_power(h) > 0.0

func mana_max(h: Dictionary) -> float:
    if not uses_mana(h):
        return 0.0
    var prim := String((CLASSES[h["class"]] as Dictionary).get("primary", "int"))
    return maxf(MANA_BASE + float(mod(h, prim)) * MANA_PER_MOD, MANA_COST)

## the current pool, clamped to the max; a hero who has never cast starts full
func mana_of(h: Dictionary) -> float:
    var mx := mana_max(h)
    var cur := float(h.get("mana", mx))
    h["mana"] = clampf(cur, 0.0, mx)
    h["mana_max"] = mx
    h["mana_regen"] = MANA_REGEN if mx > 0.0 else 0.0
    return float(h["mana"])

## THE GATE. True = the spell may go off (and has been paid for). False = not enough mana.
func spend_mana(h: Dictionary) -> bool:
    if not MANA_ON or not uses_mana(h):
        return true
    var cur := mana_of(h)
    if cur < MANA_COST:
        return false
    h["mana"] = cur - MANA_COST
    return true

## out of combat only - the caller decides what "out of combat" is
func regen_mana(h: Dictionary, delta: float) -> void:
    if not uses_mana(h):
        mana_of(h)
        return
    h["mana"] = minf(mana_of(h) + MANA_REGEN * delta, float(h["mana_max"]))

# a class hits with its own ability: a mage's INT, a rogue's DEX, a knight's STR
func attack(h: Dictionary) -> float:
    var prim: String = String(CLASSES[h["class"]].get("primary", "str"))
    return float(CLASSES[h["class"]]["atk"]) + float(mod(h, prim)) * 1.6 \
         + float(WEAPONS[int(h["weapon"])]["atk"]) * dur_factor(h, "weapon")

func speed(h: Dictionary) -> float:
    return float(CLASSES[h["class"]]["spd"]) + float(mod(h, "dex")) * 0.15 + acc_bonus(h, "speed")

# WIS drives mending; sages mend harder than clerics
func heal_power(h: Dictionary) -> float:
    var cls: String = String(h["class"])
    if cls == "paladin":
        # L4: lay on hands - a smaller well, drawn on CHA
        return 5.0 + float(maxi(0, mod(h, "cha"))) * 2.0
    if cls not in ["sage", "cleric"]:
        return 0.0
    var base: float = 11.0 if cls == "sage" else 7.0
    return base + float(mod(h, "wis")) * 2.5

## L9: a weapon's damage dice by tier (bare hands 1d4 ... scarforged 2d8)
func weapon_dice(h: Dictionary) -> Array:
    if dur_factor(h, "weapon") <= 0.0:
        return WEAPONS[0].get("dice", [1, 4])     # S161: broken - bare-fist damage
    return WEAPONS[clampi(int(h.get("weapon", 0)), 0, WEAPONS.size() - 1)].get("dice", [1, 4])

func dice_str(h: Dictionary) -> String:
    var d := weapon_dice(h)
    return "%dd%d" % [int(d[0]), int(d[1])]

# L9 (DnD RULE): CHA no longer takes a flat cut off every price - the hero
# haggles, a CHA check at the counter (Roster.haggle). Kept for old callers.
func price_mult(_h: Dictionary) -> float:
    return 1.0

## Persuasion at the counter: d20 + CHA (+ proficiency for the talkers - bard,
## warlock, paladin, rogue) vs DC 12. Beat it: 10% off, +1% a point over, at most
## 20%. A natural 20: a quarter off. A natural 1: the smith takes offence, a
## tenth over. Otherwise the list price. last_haggle says what happened.
const HAGGLE_DC := 12
const TALKERS := ["bard", "warlock", "paladin", "rogue"]
var last_haggle := ""
func haggle(h: Dictionary, list_price: int) -> int:
    var d := rng.randi_range(1, 20)
    var total := d + mod(h, "cha") + (prof(h) if String(h["class"]) in TALKERS else 0)
    var k := 1.0
    last_haggle = ""
    var roll_kind := ""
    if d == 20:
        k = 0.75
        last_haggle = " A natural 20 at the counter - a quarter off."
        roll_kind = "crit"
    elif d == 1:
        k = 1.1
        last_haggle = " A natural 1 - the smith takes offence and charges a tenth over."
        roll_kind = "fumble"
    elif total >= HAGGLE_DC:
        k = 1.0 - clampf(0.10 + 0.01 * float(total - HAGGLE_DC), 0.10, 0.20)
        last_haggle = " Haggled %d%% off (%d)." % [int(round((1.0 - k) * 100.0)), total]
        roll_kind = "high"
    else:
        roll_kind = "low"
    # D37: E3PO calls out a viewer d20 (the haggle is the one viewer-triggered d20
    # that already lives on the Roster - crit/high/low/fumble are the written subs)
    _e3po("viewer_roll", roll_kind)
    return maxi(1, int(round(float(list_price) * k)))

# ------------------------------------------------------------------ spending
# Every purchase in the game goes through here, so the guild's rate goes here
# too rather than being sprinkled over each shop. Charisma haggles; rank is
# the guild telling the smith what this one pays.
func cost_for(h: Dictionary, base: int, npc := "") -> int:
    var off := float(rank_row(h).get("off", 0.0)) + (rep_off(h, npc) if npc != "" else 0.0)
    return maxi(1, int(round(float(base) * price_mult(h) * (1.0 - off))))

## S152 - SYSTEM 39, NPC REPUTATION (engine half). Each hero keeps a `reputation` dict, one count
## per townsperson they deal with, raised on every completed piece of business (never on a
## refusal or a purse that came up short). Standing crosses REP_AT milestones and each one is
## SILENT: no feed line, no popup, no emit - the smith's bill is simply smaller next time and the
## fishmonger's tips put a hero on better water. REPUTATION NEVER DECAYS: nothing here subtracts.
##   smithy     - +1 per weapon forged, reworked or armour fitted; REP_OFF off the forge per tier
##   chandler   - +1 per potion or oil purchase; REP_OFF off the chandler per tier
##   fishmonger - +1 per fish landed (town.gd _on_fish); +1 catch luck per tier
##   innkeeper  - +1 per staked game or duel at the tavern (economy.gd); counted, no perk yet -
##                the house cut is the gold sink System 38 rests on and is not mine to soften
##   trader     - the key exists and reads 0: no hero-facing trade exists in the engine yet, so
##                there is nothing to count. Counted the day a hero can trade.
## Static so economy.gd (which holds no Roster) can count the tavern through the same function.
const REP_NPCS := ["smithy", "innkeeper", "fishmonger", "chandler", "trader"]
const REP_AT := [10, 25, 50, 100]
const REP_OFF := 0.02

static func rep_of(h: Dictionary, npc: String) -> int:
    var r: Variant = h.get("reputation", {})
    return int((r as Dictionary).get(npc, 0)) if typeof(r) == TYPE_DICTIONARY else 0

static func rep_tier(h: Dictionary, npc: String) -> int:
    var n := rep_of(h, npc)
    var t := 0
    for at: int in REP_AT:
        if n >= at:
            t += 1
    return t

## Raise one count. Returns the new count. Unknown npc keys are refused (returns -1) so a typo
## at a call site cannot quietly open a sixth ledger.
static func rep_add(h: Dictionary, npc: String, n := 1) -> int:
    if not npc in REP_NPCS or n <= 0:
        return -1
    if typeof(h.get("reputation")) != TYPE_DICTIONARY:
        h["reputation"] = {}
    var r: Dictionary = h["reputation"]
    r[npc] = int(r.get(npc, 0)) + n
    return int(r[npc])

static func rep_off(h: Dictionary, npc: String) -> float:
    if npc != "smithy" and npc != "chandler":
        return 0.0
    return REP_OFF * float(rep_tier(h, npc))

## For the chat bot's `!rep`: every townsperson, the count and the next milestone. The perk
## itself is never named - the milestones are silent by design.
static func rep_line(h: Dictionary) -> String:
    var parts: Array = []
    for npc: String in REP_NPCS:
        var n := rep_of(h, npc)
        var nxt := -1
        for at: int in REP_AT:
            if n < at:
                nxt = at
                break
        parts.append("%s %d%s" % [npc, n, (" (next %d)" % nxt) if nxt > 0 else ""])
    return "%s's standing - %s." % [String(h.get("name", "A hero")), ", ".join(parts)]

func spend(h: Dictionary, cost: int, cat := "other", uid := "") -> bool:
    if int(h["gold"]) < cost:
        return false
    h["gold"] = int(h["gold"]) - cost
    if gold_sinks != null and uid != "":
        gold_sinks.spend(uid, cat, cost)      # FX-38
    Sfx.play("coin", -6.0)
    return true

func buy_weapon(user_id: String, kind := "") -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system(): return "%s is in jail and cannot shop." % String(h.get("name", "Someone"))
    # L3: !forge <kind> - a kind of this hero's family (sword, spear, mace, bow...)
    if kind != "":
        var fam := String(CLASSES[h["class"]]["family"])
        if not Gear.KINDS.has(kind) or String(Gear.KINDS[kind]["family"]) != fam:
            return "The smith does not make a %s for a %s. Ask for: %s." % [kind, h["class"], ", ".join(Gear.kinds_of(fam))]
        var top := mini(forged_max(WEAPONS), town_tier)
        if int(h["weapon"]) >= top and int(h["weapon"]) > 0:
            # nothing better to buy: the smith reworks what they carry into the new kind
            if String(h.get("wkind", "")) == kind:
                return "%s already carries %s %s." % [h["name"], _an(weapon_name(h)), weapon_name(h)]
            if bool(WEAPONS[int(h["weapon"])].get("found", false)):
                return "No smith in Bellmire will put a hammer to scarforged steel."
            var rework := haggle(h, cost_for(h, int(int(WEAPONS[int(h["weapon"])]["cost"]) / REWORK_DIVISOR), "smithy"))
            if not spend(h, rework, "forge", user_id):
                return "%s needs %d gold to have it reworked into a %s - you have %d." % [h["name"], rework, kind, int(h["gold"])]
            h["wkind"] = kind
            rep_add(h, "smithy")
            _stamp(h)
            changed.emit(user_id)
            return "The smith reworks %s's steel into %s %s.%s" % [h["name"], _an(weapon_name(h)), weapon_name(h), last_haggle]
    var nxt: int = int(h["weapon"]) + 1
    if nxt >= WEAPONS.size() or bool(WEAPONS[nxt].get("found", false)):
        return "%s already carries %s %s - nothing better is forged here." \
            % [h["name"], _an(weapon_name(h)), weapon_name(h)]
    if nxt > town_tier:
        return "%s wants %s, but no smith in Bellmire can forge it yet." \
            % [h["name"], WEAPONS[nxt]["name"]]
    var w: Dictionary = WEAPONS[nxt]
    var peek := h.duplicate(true)
    peek["weapon"] = nxt
    if kind != "":
        peek["wkind"] = kind
    var label := weapon_name(peek)
    var price := haggle(h, cost_for(h, int(w["cost"]), "smithy"))
    if not spend(h, price, "forge", user_id):
        return "%s needs %d gold for %s %s - you have %d." \
            % [h["name"], price, _an(label), label, int(h["gold"])]
    h["weapon"] = nxt
    if kind != "":
        h["wkind"] = kind
    rep_add(h, "smithy")
    _stamp(h)
    changed.emit(user_id)
    return "%s takes up %s %s. (+%d atk, %dd%d) %s%s" % [h["name"], _an(label), label, int(w["atk"]), int(w["dice"][0]), int(w["dice"][1]), forge_flavour(nxt), last_haggle]

## ---- L55: the smith fits out a hero who comes home with coin in their purse.
## FOUND BY THE CENSUS, reported by nobody: weapon and armour sat at w0/a0 for every hero through
## a soak. Measured here before changing anything, and NEITHER of the two suspected causes was it:
## buy_weapon/buy_armour raise a tier perfectly well when called with gold, and death does not
## strip the record (coming back is a FRESH hero, which is canon). The real fault is that nothing
## ever CALLED the forge for a viewer's hero. The town's own band kits up in Adventurers._kit_up,
## but a viewer's hero only ever forged if that viewer typed !forge. So heroes earned and never
## spent: survivors came home with 69-115 gold, tier 1 costs 52, and not one of them climbed.
## Deliberately conservative, because this is a VIEWER'S gold and not mine to empty:
##   - at most ONE step a delve, so nobody's purse is drained in a single run
##   - a RESERVE is always left (oil money and then some), so coming home never strands a hero
##     without the means to re-supply
##   - armour first while it trails the weapon, which is Adventurers._kit_up's own rule
##   - a viewer who is saving can still outpace it by hand with !forge
## Returns the smith's line, or "" when nothing was bought.
const KIT_RESERVE := OIL_COST * 3      # always leave at least this behind

func kit_up_after_delve(user_id: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty() or not bool(h.get("alive", true)):
        return ""
    var w := int(h.get("weapon", 0))
    var a := int(h.get("armour", 0))
    var want_armour := a <= w
    var nxt: int = (a + 1) if want_armour else (w + 1)
    var table: Array = ARMOUR if want_armour else WEAPONS
    if nxt >= table.size() or bool((table[nxt] as Dictionary).get("found", false)):
        return ""                                   # nothing the smith can make
    if nxt > town_tier:
        return ""                                   # the town cannot forge it yet
    # the UN-haggled price on purpose: haggle() rolls dice and sets last_haggle, so calling it
    # here and again inside buy_* would charge a different number than this check tested and
    # burn a roll for nothing. Haggling only ever reduces the price, so testing the full price
    # is the conservative side of the line.
    var price := cost_for(h, int((table[nxt] as Dictionary)["cost"]))
    if int(h.get("gold", 0)) - price < KIT_RESERVE:
        return ""                                   # not without leaving them skint
    return buy_armour(user_id) if want_armour else buy_weapon(user_id, "")

func _an(word: String) -> String:
    return "an" if word.substr(0, 1).to_lower() in ["a", "e", "i", "o", "u"] else "a"

func buy_armour(user_id: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system(): return "%s is in jail and cannot shop." % String(h.get("name", "Someone"))
    var nxt: int = int(h["armour"]) + 1
    if nxt >= ARMOUR.size() or bool(ARMOUR[nxt].get("found", false)):
        return "%s is already in %s - nothing better is made here." % [h["name"], ARMOUR[int(h["armour"])]["name"]]
    if nxt > town_tier:
        return "%s wants %s, but Bellmire has no one who can make it yet." \
            % [h["name"], ARMOUR[nxt]["name"]]
    var a: Dictionary = ARMOUR[nxt]
    var aprice := haggle(h, cost_for(h, int(a["cost"]), "smithy"))
    if not spend(h, aprice, "forge", user_id):
        return "%s needs %d gold for %s - you have %d." \
            % [h["name"], aprice, a["name"], int(h["gold"])]
    h["armour"] = nxt
    rep_add(h, "smithy")
    _stamp(h)
    changed.emit(user_id)
    return "%s is fitted with %s. (+%d hp)%s" % [h["name"], armour_name(h), int(a["hp"]), last_haggle]

func buy_potion(user_id: String, n := 1) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system(): return "%s is in jail and cannot shop." % String(h.get("name", "Someone"))
    var pprice := haggle(h, cost_for(h, POTION_COST * n, "chandler"))
    if not spend(h, pprice, "potion", user_id):
        return "%s needs %d gold - you have %d." % [h["name"], pprice, int(h["gold"])]
    h["potions"] = int(h["potions"]) + n
    rep_add(h, "chandler")
    changed.emit(user_id)
    return "%s buys %d %s. Now carrying %d.%s" % [h["name"], n,
        "potion" if n == 1 else "potions", int(h["potions"]), last_haggle]

# Lamp oil. A flask is one floor of good light; what a hero carries is pooled
# with the rest of the party at the mouth, so the miser and the spendthrift
# descend into the same darkness.
## B-01: a shop-shelf good (items.json shop_stock + each trade's own_goods) found by its display
## name - {key, name, cost} or {}. These are plain goods: bought into h["goods"], sold back at 40%.
static func goods_lookup(item_name: String) -> Dictionary:
    var w := item_name.strip_edges().to_lower()
    if w == "":
        return {}
    var it := Economy.items_data()
    var ss: Dictionary = it.get("shop_stock", {})
    for k in ss:
        if ss[k] is Dictionary and String((ss[k] as Dictionary).get("name", "")).to_lower() == w:
            return {"key": String(k), "name": String(ss[k]["name"]), "cost": maxi(1, int(ss[k].get("cost", 1)))}
    var trades: Dictionary = (it.get("trade_stock", {}) as Dictionary).get("trades", {})
    for tk in trades:
        var own: Dictionary = (trades[tk] as Dictionary).get("own_goods", {})
        for k2 in own:
            if own[k2] is Dictionary and String((own[k2] as Dictionary).get("name", "")).to_lower() == w:
                return {"key": String(k2), "name": String(own[k2]["name"]), "cost": maxi(1, int(own[k2].get("cost", 1)))}
    return {}

func buy_goods(user_id: String, item_name: String, n := 1) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system(): return "%s is in jail and cannot shop." % String(h.get("name", "Someone"))
    var g := goods_lookup(item_name)
    if g.is_empty():
        return "Nobody in Bellmire sells \"%s\"." % item_name.left(40)
    var price := haggle(h, cost_for(h, int(g["cost"]) * n))
    if not spend(h, price, "shop", user_id):
        return "%s needs %d gold for %s - you have %d." % [h["name"], price, String(g["name"]), int(h["gold"])]
    if not h.has("goods"):
        h["goods"] = {}
    var gd: Dictionary = h["goods"]
    gd[String(g["key"])] = int(gd.get(String(g["key"]), 0)) + n
    changed.emit(user_id)
    return "%s buys %s for %d gold.%s" % [h["name"], String(g["name"]), price, last_haggle]

## B-04: !sell <what> / the hub's Sell button - the counter pays SELL_BACK (40%) of shop cost for one
## spare accessory/cosmetic, one draught, one flask of oil or one shelf good. Worn pieces are refused.
func sell(user_id: String, what: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    var w := what.strip_edges().to_lower().replace("'", "").replace("\u2019", "")
    if w == "":
        return "Say what to sell - for example: !sell Willow Bark Tea. Your Bags tab on the hub lists everything the counter will buy."
    var rate := float(SnapshotPublisher.SELL_BACK)
    var worn := {}
    for slot in (h.get("acc", {}) as Dictionary):
        worn[String(h["acc"][slot])] = true
    for kind in (h.get("cos", {}) as Dictionary):
        if String(kind) != "dye":
            worn[String(h["cos"][kind])] = true
    # spare gear (accessory / cosmetic)
    for key in (h.get("owned", []) as Array):
        var it := item(String(key))
        var nm := String(it.get("name", key))
        if nm.to_lower().replace("'", "").replace("\u2019", "") == w or String(key) == w:
            if worn.has(String(key)):
                return "Your equipped gear can't be sold - unequip first."
            var v := int(floorf(float(it.get("cost", 0)) * rate))
            (h["owned"] as Array).erase(key)
            h["gold"] = int(h["gold"]) + v
            changed.emit(user_id)
            return "%s sells %s for %d gold." % [h["name"], nm, v]
    # a draught
    var pk := potion_key(w)
    if pk != "" and brew_count(h, pk) > 0:
        var pot := potion(pk) if pk != "mending" else {"name": "Mending draught", "cost": POTION_COST}
        var pv := int(floorf(float(pot.get("cost", 0)) * rate))
        add_brew(h, pk, -1)
        h["gold"] = int(h["gold"]) + pv
        changed.emit(user_id)
        return "%s sells a %s for %d gold." % [h["name"], String(pot.get("name", pk)), pv]
    # lamp oil
    if (w == "oil" or w == "flask of oil" or w == "flask of lamp oil" or w == "lamp oil") and int(h.get("oil", 0)) > 0:
        var ov := int(floorf(float(OIL_COST) * rate))
        h["oil"] = int(h["oil"]) - 1
        h["gold"] = int(h["gold"]) + ov
        changed.emit(user_id)
        return "%s sells a flask of lamp oil for %d gold." % [h["name"], ov]
    # a plain shelf good
    var g := goods_lookup(w)
    if not g.is_empty():
        var gd: Dictionary = h.get("goods", {})
        if int(gd.get(String(g["key"]), 0)) > 0:
            var gv := maxi(1, int(floorf(float(g["cost"]) * rate)))
            gd[String(g["key"])] = int(gd[String(g["key"])]) - 1
            if int(gd[String(g["key"])]) <= 0:
                gd.erase(String(g["key"]))
            h["gold"] = int(h["gold"]) + gv
            changed.emit(user_id)
            return "%s sells %s for %d gold." % [h["name"], String(g["name"]), gv]
    return "%s carries no \"%s\" the counter will buy." % [h["name"], what.strip_edges().left(40)]

func buy_oil(user_id: String, n := 1) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system(): return "%s is in jail and cannot shop." % String(h.get("name", "Someone"))
    var oprice := haggle(h, cost_for(h, OIL_COST * n, "chandler"))
    if not spend(h, oprice, "oil", user_id):
        return "%s needs %d gold for oil - you have %d." \
            % [h["name"], oprice, int(h["gold"])]
    h["oil"] = int(h.get("oil", 0)) + n
    rep_add(h, "chandler")
    changed.emit(user_id)
    return "%s buys %d flask%s of oil. Now carrying %d.%s" \
        % [h["name"], n, "" if n == 1 else "s", int(h.get("oil", 0)), last_haggle]

# `prepaid` is for redemptions already paid for in channel points or bits -
# the viewer has spent something real, so the gold cost is waived.
func reroll(user_id: String, prepaid := false) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    if not prepaid and not spend(h, cost_for(h, REROLL_COST), "reroll", user_id):
        return "%s needs %d gold to reroll - you have %d." \
            % [h["name"], REROLL_COST, int(h["gold"])]
    var before: Dictionary = h["stats"].duplicate()
    var a := _with_species(roll_stats(String(h["class"])), species_of(h))
    var b := _with_species(roll_stats(String(h["class"])), species_of(h))
    var best: Dictionary = a if _total(a) >= _total(b) else b
    # You gamble the GOLD, never the character. A paid reroll that leaves a
    # viewer strictly worse off is a refund request, not a highlight - so a
    # bad throw costs the fee and nothing else.
    if _total(best) <= _total(before):
        changed.emit(user_id)
        return "%s rerolls and the dice are unkind (%d vs %d) - the old fate stands." \
            % [h["name"], _total(best), _total(before)]
    h["stats"] = best
    changed.emit(user_id)
    return "%s rerolls: %s  ->  %s" % [h["name"], _stat_line(before), _stat_line(h["stats"])]

func _total(s: Dictionary) -> int:
    var t := 0
    for k: String in STATS:
        t += int(s[k])
    return t

func respec(user_id: String, cls: String, prepaid := false) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    cls = cls.to_lower()
    if not CLASSES.has(cls):
        return "No such calling. Try: %s" % ", ".join(CLASSES.keys())
    if cls == h["class"]:
        return "%s is already a %s." % [h["name"], cls]
    if spec_of(h) != "":     # S155: a path is permanent, so the calling under it is too
        return "%s walks the %s's road for good - the calling cannot be changed now." % [h["name"], calling_of(h)]
    var wait := int(float(h.get("respec_at", 0.0)) + float(RESPEC_WAIT) - Time.get_unix_time_from_system())
    if not prepaid and wait > 0:
        return "%s retrained lately - the next change of calling is open in %d day(s)." % [h["name"], int(ceil(float(wait) / 86400.0))]
    if not prepaid and not spend(h, cost_for(h, RESPEC_COST), "respec", user_id):
        return "%s needs %d gold to retrain - you have %d." \
            % [h["name"], RESPEC_COST, int(h["gold"])]
    var was: String = h["class"]
    h["class"] = cls
    h["respec_at"] = Time.get_unix_time_from_system()
    # a weapon kind of the old calling's family does not carry over (L3 kinds)
    if h.has("wkind") and not Gear.kinds_of(String(CLASSES[cls]["family"])).has(String(h["wkind"])):
        h.erase("wkind")
    changed.emit(user_id)
    return "%s abandons the %s's path and takes up the %s. %s" \
        % [h["name"], was, cls, CLASSES[cls]["blurb"]]

# ---------------------------------------------------- economy pass, 18 Dec (docs/ECONOMY_18DEC.md)
const RESPEC_WAIT := 7 * 24 * 3600   # a calling may be changed once a week
const XP_HOUR_BASE := 380       # XP in a rolling hour that counts in full: XP_HOUR_BASE + XP_HOUR_LEVEL x level
const XP_HOUR_LEVEL := 12
const XP_OVER_RATE := 0.25      # beyond that, a quarter
const UPKEEP_FREE := 150        # a purse up to this pays no upkeep
const UPKEEP_RATE := 0.30       # share of the gold above the free purse, taken when a hero comes home
const FLOOR_PAY_CAP := 8        # hoards and chests stop growing with depth here

## what one kill in the scar is worth
static func kill_gold(floor_no: int) -> int:
    return 2 + floor_no / 2

## XP for a kill, smaller the further the hero has outgrown the floor
func kill_xp(user_id: String, floor_no: int, base := -1) -> int:
    var h := get_hero(user_id)
    var lvl := int(h.get("level", 1))
    var f := clampf(1.0 - 0.15 * float(maxi(0, lvl - (2 * maxi(1, floor_no) + 3))), 0.2, 1.0)
    return maxi(1, int(round(float(base if base >= 0 else 6 + floor_no * 2) * f)))

## the hourly pace: what of `xp` counts for this hero now
func _paced_xp(h: Dictionary, xp: int, now: float) -> int:
    if xp <= 0:
        return 0
    if now - float(h.get("xp_hr_at", 0.0)) >= 3600.0:
        h["xp_hr_at"] = now
        h["xp_hr"] = 0
    var room := maxi(0, XP_HOUR_BASE + XP_HOUR_LEVEL * int(h.get("level", 1)) - int(h.get("xp_hr", 0)))
    h["xp_hr"] = int(h.get("xp_hr", 0)) + xp
    var full := mini(xp, room)
    return full + int(ceil(float(xp - full) * XP_OVER_RATE))

## a purse the hero keeps: enough for the next piece the smith will make for them, never less than UPKEEP_FREE
func _saving_for(h: Dictionary) -> int:
    var w := int(h.get("weapon", 0))
    var a := int(h.get("armour", 0))
    var nxt: int = (a + 1) if a <= w else (w + 1)
    var table: Array = ARMOUR if a <= w else WEAPONS
    if nxt >= table.size() or nxt > town_tier or bool((table[nxt] as Dictionary).get("found", false)):
        return UPKEEP_FREE
    return maxi(UPKEEP_FREE, cost_for(h, int((table[nxt] as Dictionary)["cost"])) + KIT_RESERVE)

## Supper, lodging and mending, paid out of a fat purse when a hero comes home. Returns the line to say, or "".
func upkeep(user_id: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty() or not bool(h.get("alive", true)):
        return ""
    var cost := int(float(int(h.get("gold", 0)) - _saving_for(h)) * UPKEEP_RATE)
    if cost < 1 or not spend(h, cost, "upkeep", user_id):
        return ""
    changed.emit(user_id)
    return "%s pays %d gold for supper, lodging and mending." % [h["name"], cost]

# -------------------------------------------------------------------- record
func award(user_id: String, gold: int, xp: int, kills := 0, floor_no := 0) -> void:
    var h := get_hero(user_id)
    if h.is_empty(): return
    h["gold"] = int(h["gold"]) + gold
    h["xp"] = int(h["xp"]) + _paced_xp(h, xp, Time.get_unix_time_from_system())
    h["kills"] = int(h["kills"]) + kills
    if floor_no > int(h["deepest"]):
        h["deepest"] = floor_no
    var rank_was := rank_of(h)
    while int(h["xp"]) >= _xp_needed(int(h["level"])):
        h["xp"] = int(h["xp"]) - _xp_needed(int(h["level"]))
        h["level"] = int(h["level"]) + 1
        var s: String = STATS[rng.randi() % STATS.size()]
        h["stats"][s] = int(h["stats"][s]) + 1
        Sfx.play("level_up", -4.0)          # S2
        _notify(h, "level_up", {"name": h["name"], "level": str(int(h["level"]))})  # S300
        announced.emit("%s reaches level %d (+1 %s)." % [h["name"], int(h["level"]), s],
            Color(0.95, 0.86, 0.45))
        # L48: a level-up that unlocks something SAYS so, by name and by what it does. A stat
        # bump nobody can see was the whole complaint; an unlock nobody can see would be the
        # same bug wearing a better hat.
        for key in unlocked_at(h, int(h["level"])):
            announced.emit("%s learns %s - %s." % [h["name"], ability_word(key), ability_blurb(key)],
                Color(0.70, 0.92, 1.0))
            hero_moment.emit(user_id, "learned", "your hero reached level %d and learned %s." % [int(h["level"]), ability_word(key)])
        if int(h["level"]) == SPEC_AT and spec_of(h) == "" and SPECS.has(String(h["class"])):
            announced.emit("%s may choose a path now - !paths to read both roads." % h["name"],
                Color(0.98, 0.80, 0.40))
            hero_moment.emit(user_id, "path_open", "your hero reached level %d and may choose a path (!paths)." % SPEC_AT)
            # FX-22-parallel (Dec 13): NPC fake viewers (uid starts "npc:") can't
            # type !specialize, so their heroes would never get a spec_way and
            # the taunt / trapsense / mend_party / death_ward / aura logic in
            # delve.gd stayed dark. Auto-pick a random road for them so the
            # class ability loop actually runs during the autonomous sim.
            if user_id.begins_with("npc:"):
                var _npc_opts: Dictionary = SPECS.get(String(h["class"]), {})
                if not _npc_opts.is_empty():
                    var _npc_keys: Array = _npc_opts.keys()
                    var _npc_pick: String = String(_npc_keys[randi() % _npc_keys.size()])
                    h["spec"] = _npc_pick
                    announced.emit("%s takes the %s's road - the valley will see what that looks like." %
                        [h["name"], calling_of(h)], Color(0.98, 0.80, 0.40))
    # A promotion is a story beat, so it is said out loud like a level-up.
    var rank_now := rank_of(h)
    if rank_now != rank_was:
        announced.emit("%s is raised to %s of the Bellmire Guild."
            % [h["name"], rank_now], Color(0.98, 0.90, 0.52))
        hero_moment.emit(user_id, "rank", "your hero was raised to %s of the Bellmire Guild." % rank_now)
        _e3po("rank_up")       # D37: the Commander of the Guards notes the promotion
        # SV-212-E: promotion burst visible on the hero body. Gold particle
        # burst + scale pulse + "RANK UP" floating text above the hero.
        # Roster lives as a child of town; roster's parent is town.
        var _hero_body: Node3D = null
        if is_inside_tree():
            for _hb in get_tree().get_nodes_in_group("viewer_heroes"):
                if is_instance_valid(_hb) and String(_hb.get("user_id")) == user_id:
                    _hero_body = _hb as Node3D
                    break
        var _town := get_parent() if is_inside_tree() else null
        if _hero_body != null and _town != null and _town.has_method("_promotion_burst"):
            _town.call("_promotion_burst", _hero_body, "RANK UP")
    _letter_check(user_id, h)  # S167: the S-F letter rides every award (kills, gear-bought gold, floors)
    changed.emit(user_id)

## D70.2: the hero is home from below. If they carried something rare up, tell the owner ONCE.
func came_home(user_id: String) -> bool:
    if not _rare_finds.has(user_id):
        return false
    var f: Dictionary = _rare_finds[user_id]
    _rare_finds.erase(user_id)
    var h := get_hero(user_id)
    if h.is_empty() or not bool(h.get("alive", false)):
        return false
    var what := String(f["what"])
    hero_moment.emit(user_id, "rare", "your hero came home from floor %d carrying %s %s." % [int(f["floor"]), _an(what), what])
    return true

## D70.2: this hero struck the blow that felled a lord. lord_name is the lord def's name (game data,
## never viewer-set). Only the hero whose blow it was is told - the share and the Chronicle card
## already go to the whole party.
func felled_lord(user_id: String, lord_name: String, floor_no: int) -> void:
    var h := get_hero(user_id)
    if h.is_empty():
        return
    hero_moment.emit(user_id, "lord", "your hero struck the blow that felled %s on floor %d." % [lord_name, floor_no])

func _xp_needed(level: int) -> int:
    return 60 + level * 20 + level * level * 18       # economy pass 18 Dec: level 5 ~3 active hours, 10 ~13, 20 ~58. Was 100+60L+12LL. Mr E 15 Dec: heroes hit level 17-19 after ~600 floor 1-3 kills; the old 40 + 30L curve was far too fast

## ---- L48: LEVELLING UNLOCKS, BY CLASS **AND** SPECIES.
## A level-up used to be "+1 to a random stat" and nothing else - nothing was unlocked, nothing
## was named, and two heroes of different blood levelled identically. Mr. E asked for unlocks
## that depend on BOTH, with tiers rather than a single step.
## Two TRACKS, deliberately, instead of one table of 15 classes x 6 species = 90 hand-written
## rows nobody could keep true: a hero draws from their CLASS track and their SPECIES track, so
## the combination is what makes them, and adding a class or a species costs one row, not six
## or fifteen. A dwarf knight and an orc knight share the knight line and differ by blood.
## Every ability named here is USED - each one resolves in delve.gd through the seams that
## already existed (_ability_mult and _ability_hit for what a hero deals, _soak for what they
## take). Nothing here is a label with no effect behind it.
const CLASS_UNLOCKS := {
    "knight":      {2: "cleave", 5: "bulwark"},
    "warden":      {2: "thorns", 5: "cleave"},
    "barbarian":   {2: "cleave", 5: "rage"},
    "rogue":       {2: "backstab", 5: "flurry"},
    "duelist":     {2: "riposte", 5: "backstab"},
    "ranger":      {2: "deadeye", 5: "cleave"},
    "mage":        {2: "arcane_surge", 5: "hex"},
    "sage":        {2: "arcane_surge", 5: "drain"},
    "cleric":      {2: "smite", 5: "bulwark"},
    "paladin":     {2: "smite", 5: "bulwark"},
    "necromancer": {2: "drain", 5: "hex"},
    "monk":        {2: "flurry", 5: "riposte"},
    "druid":       {2: "thorns", 5: "rage"},
    "warlock":     {2: "hex", 5: "drain"},
    "bard":        {2: "riposte", 5: "arcane_surge"},
}
const SPECIES_UNLOCKS := {
    "human":    {3: "resolve"},
    "elf":      {3: "keen"},
    "dwarf":    {3: "stoneblood"},
    "halfling": {3: "luck"},
    "orc":      {3: "rage"},
    "scarkin":  {3: "scarborn"},
}
## what each one is called out loud, and what it actually does - the Chronicle says both, so a
## viewer learns the hero's kit by watching rather than by reading a wiki that does not exist
const ABILITY_WORDS := {
    "cleave":       ["Cleave", "their blow carries into a second foe"],
    "bulwark":      ["Bulwark", "they take less from every blow"],
    "thorns":       ["Thorns", "what strikes them bleeds for it"],
    "rage":         ["Rage", "they hit markedly harder"],
    "backstab":     ["Backstab", "their telling blows cut deeper"],
    "flurry":       ["Flurry", "they strike faster, and lighter"],
    "riposte":      ["Riposte", "every blow is turned to advantage"],
    "deadeye":      ["Deadeye", "their aim tells at any range"],
    "arcane_surge": ["Arcane Surge", "their spells bite harder"],
    "hex":          ["Hex", "what they mark is easier for everyone to hurt"],
    "drain":        ["Drain", "they drink back a share of what they deal"],
    "smite":        ["Smite", "the dead and the fallen take double"],
    "resolve":      ["Resolve", "they give a little more than most"],
    "keen":         ["Keen Eye", "elf-sight finds the gap"],
    "stoneblood":   ["Stoneblood", "dwarf-stock shrugs off a share of it"],
    "luck":         ["Halfling Luck", "now and then a blow lands twice"],
    "scarborn":     ["Scarborn", "the scar's own are death to the undead"],
}

## ---- S155: SYSTEM 40 - CLASS SPECIALIZATION (Mr. E 27 Nov 02:18, engine half).
## At SPEC_AT a hero may choose ONE of two paths for their calling, and it is PERMANENT - the
## moment the hero becomes the viewer's own. The directive named five classes; roster.gd has
## FIFTEEN, so per its own caveat the tree adapts: every calling splits two ways. Two path
## names in the directive collide with existing CLASS keys ("Ranger", "Warden") and were renamed
## (Tracker, Oathkeeper) so a calling and a path can never read as the same word.
## Each path hands over one gift at SPEC_AT, a second at 15, a third at 20 (SPEC_GIFTS_AT).
## Every gift is an EXISTING ability key that already resolves in delve.gd through
## _ability_mult / _ability_hit / _soak (via abilities_of), and none repeats the calling's own
## kit - so no gift is a label with no effect behind it. Names and blurbs are tunable content.
## The chat commands (!paths / !specialize) are the chat bot's; they call paths_line/specialize.
# FX-22-parallel (Dec 13): SPEC_AT was 10 — but Mr E's FX-16 live-test
# party rarely cleared floor 6 before a wipe, and heroes were mostly level
# 2-4. The result: nobody ever specialized, so NO class abilities (taunt,
# trapsense, mend_party, death_ward, aura) ever fired in combat. Dropping
# to 5 lets a two-floor survivor pick their road. Gift levels (SPEC_GIFTS_AT)
# shifted down to match — first gift at 5, second at 10, third at 15.
# 19 Dec brief: paths open at 10, gifts at 10/15/20 (data/abilities.json spec_levels carries the same)
const SPEC_AT := 10
const SPEC_GIFTS_AT := [10, 15, 20]
const SPECS := {
    "knight": {
        "guardian": {"name": "Guardian", "gifts": ["thorns", "riposte", "resolve"]},
        "crusader": {"name": "Crusader", "gifts": ["smite", "rage", "backstab"]},
    },
    "warden": {
        "bastion": {"name": "Bastion", "gifts": ["bulwark", "riposte", "resolve"]},
        "reaver": {"name": "Reaver", "gifts": ["rage", "backstab", "smite"]},
    },
    "barbarian": {
        "berserker": {"name": "Berserker", "gifts": ["flurry", "backstab", "drain"]},
        "chieftain": {"name": "Chieftain", "gifts": ["hex", "resolve", "bulwark"]},
    },
    "rogue": {
        "shadow": {"name": "Shadow", "gifts": ["riposte", "hex", "rage"]},
        "tracker": {"name": "Tracker", "gifts": ["deadeye", "cleave", "resolve"]},
    },
    "duelist": {
        "blademaster": {"name": "Blademaster", "gifts": ["flurry", "rage", "cleave"]},
        "swashbuckler": {"name": "Swashbuckler", "gifts": ["deadeye", "resolve", "thorns"]},
    },
    "ranger": {
        "sharpshooter": {"name": "Sharpshooter", "gifts": ["backstab", "rage", "resolve"]},
        "strider": {"name": "Strider", "gifts": ["thorns", "bulwark", "riposte"]},
    },
    "mage": {
        "evoker": {"name": "Evoker", "gifts": ["cleave", "rage", "deadeye"]},
        "abjurer": {"name": "Abjurer", "gifts": ["bulwark", "drain", "resolve"]},
    },
    "sage": {
        "healer": {"name": "Healer", "gifts": ["resolve", "bulwark", "smite"]},
        "battlemage": {"name": "Battlemage", "gifts": ["cleave", "hex", "rage"]},
    },
    "cleric": {
        "templar": {"name": "Templar", "gifts": ["cleave", "rage", "riposte"]},
        "hospitaller": {"name": "Hospitaller", "gifts": ["resolve", "thorns", "drain"]},
    },
    "paladin": {
        "oathkeeper": {"name": "Oathkeeper", "gifts": ["thorns", "resolve", "riposte"]},
        "avenger": {"name": "Avenger", "gifts": ["rage", "backstab", "cleave"]},
    },
    "necromancer": {
        "deathcaller": {"name": "Deathcaller", "gifts": ["arcane_surge", "cleave", "rage"]},
        "bonewright": {"name": "Bonewright", "gifts": ["bulwark", "thorns", "resolve"]},
    },
    "monk": {
        "ironfist": {"name": "Ironfist", "gifts": ["rage", "backstab", "cleave"]},
        "stillwater": {"name": "Stillwater", "gifts": ["bulwark", "resolve", "thorns"]},
    },
    "druid": {
        "wildheart": {"name": "Wildheart", "gifts": ["flurry", "cleave", "backstab"]},
        "grovekeeper": {"name": "Grovekeeper", "gifts": ["bulwark", "drain", "resolve"]},
    },
    "warlock": {
        "hexblade": {"name": "Hexblade", "gifts": ["riposte", "backstab", "cleave"]},
        "pactbinder": {"name": "Pactbinder", "gifts": ["arcane_surge", "deadeye", "rage"]},
    },
    "bard": {
        "skald": {"name": "Skald", "gifts": ["rage", "cleave", "resolve"]},
        "loremaster": {"name": "Loremaster", "gifts": ["hex", "deadeye", "drain"]},
    },
}

## S158: the path's blurb is CONTENT'S, not ours - data/lore_lines.json -> spec_text[calling][path].blurb
## (C-237, keyed exactly as SPECS). The placeholder blurbs that lived in SPECS are deleted, so there is
## one source. Read once and cached; a missing file or row reads "" rather than a stale copy.
static var _spec_text_cache: Dictionary = {}
static var _spec_text_loaded := false
static func spec_blurb(cls: String, path: String) -> String:
    if not _spec_text_loaded:
        _spec_text_loaded = true
        var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
        if f != null:
            var d = JSON.parse_string(f.get_as_text())
            if d is Dictionary and (d as Dictionary).get("spec_text") is Dictionary:
                _spec_text_cache = (d as Dictionary)["spec_text"]
    var by_path = _spec_text_cache.get(cls, {})
    if not (by_path is Dictionary):
        return ""
    var row = (by_path as Dictionary).get(path, {})
    if not (row is Dictionary):
        return ""
    return String((row as Dictionary).get("blurb", ""))

static func spec_of(h: Dictionary) -> String:
    var s := String(h.get("spec", ""))
    return s if (SPECS.get(String(h.get("class", "")), {}) as Dictionary).has(s) else ""

static func spec_row(h: Dictionary) -> Dictionary:
    var s := spec_of(h)
    if s == "":
        return {}
    return (SPECS[String(h.get("class", ""))] as Dictionary)[s]

## what the hero is CALLED - the path's name once chosen ("Guardian", not "knight")
static func calling_of(h: Dictionary) -> String:
    var row := spec_row(h)
    return String(row["name"]) if not row.is_empty() else String(h.get("class", ""))

## the gifts the path has handed over by this level (in unlock order)
static func spec_gifts(h: Dictionary) -> Array:
    var out: Array = []
    var row := spec_row(h)
    if row.is_empty():
        return out
    var lvl := int(h.get("level", 1))
    var g: Array = row["gifts"]
    for i in mini(g.size(), SPEC_GIFTS_AT.size()):
        if lvl >= int(SPEC_GIFTS_AT[i]):
            out.append(String(g[i]))
    return out

## S156: SYSTEM 40's REMAINDER - the bespoke behaviours. Each path whose blurb promises a way of
## fighting carries ONE way, live in delve.gd from the moment the path is chosen (SPEC_AT):
##   taunt      - creatures within TAUNT_R go for this hero instead of the nearest
##   trapsense  - once a floor, the first trap the party meets is read before it is walked on
##   mend_party - once a floor, when a delver drops under a third, the whole party is mended
##   death_ward - a second death save in the same delve
##   aura       - while this hero stands, the whole party's blows land harder
## Paths not listed here fight through their gifts alone.
const SPEC_WAYS := {
    "guardian": "taunt", "bastion": "taunt", "oathkeeper": "taunt",
    "tracker": "trapsense", "strider": "trapsense", "loremaster": "trapsense",
    "healer": "mend_party", "hospitaller": "mend_party", "grovekeeper": "mend_party",
    "stillwater": "death_ward", "bonewright": "death_ward", "abjurer": "death_ward",
    "chieftain": "aura", "skald": "aura",
}

static func spec_way(h: Dictionary) -> String:
    return String(SPEC_WAYS.get(spec_of(h), ""))

## for !paths: both roads for this hero's calling, and what each gives first
func paths_line(user_id: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty():
        return "No hero yet - type !enlist to join the valley."
    var opts: Dictionary = SPECS.get(String(h["class"]), {})
    if opts.is_empty():
        return "%s's calling has no paths yet." % h["name"]
    if spec_of(h) != "":
        return "%s walks the %s's road for good - %s" % [h["name"], calling_of(h), spec_blurb(String(h["class"]), spec_of(h))]
    var parts: Array = []
    for k: String in opts:
        var row: Dictionary = opts[k]
        parts.append("%s: %s (first gift %s)" % [row["name"], spec_blurb(String(h["class"]), k), ability_word(String((row["gifts"] as Array)[0]))])
    var when := ("at level %d" % SPEC_AT) if int(h["level"]) < SPEC_AT else "now"
    return "%s the %s may choose %s, and only once - %s" % [h["name"], h["class"], when, "  |  ".join(parts)]

## for !specialize <path>. PERMANENT: a second call is refused, and so is a retrain afterwards.
func specialize(user_id: String, path: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty():
        return "No hero yet - type !enlist to join the valley."
    if not bool(h.get("alive", true)):
        return "%s is dead. !reroll to raise a new hero." % h["name"]
    if spec_of(h) != "":
        return "%s is already a %s, and that is for good." % [h["name"], calling_of(h)]
    var opts: Dictionary = SPECS.get(String(h["class"]), {})
    var key := path.strip_edges().to_lower()
    if not opts.has(key):
        var names: Array = []
        for k: String in opts:
            names.append(String(opts[k]["name"]))
        return "The %s's roads are %s." % [h["class"], " or ".join(names)]
    if int(h["level"]) < SPEC_AT:
        return "%s must reach level %d to choose a path (level %d now)." % [h["name"], SPEC_AT, int(h["level"])]
    h["spec"] = key
    var said: Array = []
    for g: String in spec_gifts(h):
        said.append("%s - %s" % [ability_word(g), ability_blurb(g)])
    announced.emit("%s takes the %s's road. %s" % [h["name"], calling_of(h), spec_blurb(String(h["class"]), key)],
        Color(0.98, 0.80, 0.40))
    hero_moment.emit(user_id, "specialized", "your hero became a %s." % calling_of(h))
    changed.emit(user_id)
    return "%s is a %s now, for good. Learns %s." % [h["name"], calling_of(h), "; ".join(said)]

static func ability_word(key: String) -> String:
    return String((ABILITY_WORDS.get(key, [key, ""]) as Array)[0])

static func ability_blurb(key: String) -> String:
    return String((ABILITY_WORDS.get(key, [key, ""]) as Array)[1])

## every ability a hero has RIGHT NOW: what their class was born with, plus everything their
## level has unlocked down both tracks. Deduplicated - a monk whose class grants flurry and
## whose blood grants it again is not twice as fast.
static func abilities_of(h: Dictionary) -> Array:
    var out: Array = []
    var base := String(CLASSES.get(String(h.get("class", "")), {}).get("ability", ""))
    if base != "":
        out.append(base)
    var lvl := int(h.get("level", 1))
    for src in [CLASS_UNLOCKS.get(String(h.get("class", "")), {}), SPECIES_UNLOCKS.get(species_of(h), {})]:
        for at in (src as Dictionary):
            if lvl >= int(at):
                var k := String((src as Dictionary)[at])
                if not out.has(k):
                    out.append(k)
    for g: String in spec_gifts(h):     # S155: the chosen path's gifts so far
        if not out.has(g):
            out.append(g)
    return out

## what a level-up hands over at THIS level, so the announcement can name it
static func unlocked_at(h: Dictionary, level: int) -> Array:
    var out: Array = []
    for src in [CLASS_UNLOCKS.get(String(h.get("class", "")), {}), SPECIES_UNLOCKS.get(species_of(h), {})]:
        var d: Dictionary = src
        if d.has(level):
            out.append(String(d[level]))
    # S155: a chosen path's second and third gifts arrive on the level-up (the first arrives
    # with the choice itself, in specialize())
    var row := spec_row(h)
    if not row.is_empty() and level != SPEC_AT:
        var i := SPEC_GIFTS_AT.find(level)
        if i >= 0 and i < (row["gifts"] as Array).size():
            out.append(String(row["gifts"][i]))
    return out

func kill(user_id: String, killed_by: String, floor_no: int, day: int) -> String:
    # S161 / RULING sup-nov27-0209: a fall is no longer the end. The hero stays in
    # `heroes`, alive, and wakes in town; the fall is recorded, gear is worn, and
    # what was carried is left on the floor in a bag for the corpse run.
    var h := get_hero(user_id)
    if h.is_empty() or not bool(h["alive"]):
        return ""
    _rare_finds.erase(user_id)      # D70.2: the fallen do not come home with anything
    Sfx.sting()
    h["deaths"] = int(h.get("deaths", 0)) + 1
    var worn := 0
    if int(h.get("delves_completed", 0)) >= DUR_GRACE_DELVES:
        worn = DUR_BASE_LOSS + DUR_PER_FLOOR * maxi(0, floor_no)
        for slot in ["weapon", "armour"]:
            h["dur_" + slot] = maxi(0, int(h.get("dur_" + slot, 100)) - worn)
    var bag := {}
    if floor_no > 0:
        bag = drop_bag(user_id, floor_no)
    fallen.push_front({
        "uid": user_id, "rose": true,
        "name": h["name"], "class": h["class"], "level": int(h["level"]),
        "deepest": max(int(h["deepest"]), floor_no), "kills": int(h["kills"]),
        "killed_by": killed_by, "day": day,
        "epitaph": _epitaph(),
    })
    if fallen.size() > 200:
        fallen.resize(200)
    changed.emit(user_id)
    _e3po("viewer_down")       # D37: a viewer's hero fell - E3PO notes it
    var tail := ""
    if not bag.is_empty() and (int(bag["gold"]) > 0 or int(bag["potions"]) > 0 or int(bag["oil"]) > 0):
        tail += " Your bag (%dg) lies on floor %d - !delve within the hour to fetch it." % [int(bag["gold"]), floor_no]
    if worn > 0:
        tail += " Gear worn to %d%%%s." % [durability(h, "weapon"), " - BROKEN, see the smith" if durability(h, "weapon") <= 0 or durability(h, "armour") <= 0 else ""]
    # D70.2: tell the OWNER, by login, in one line. killed_by is a monster/raider name the game made.
    hero_moment.emit(user_id, "fell", (("your hero was cut down defending Bellmire by %s, and wakes in town." % killed_by) if floor_no <= 0 else ("your hero fell on floor %d to %s and wakes in town." % [floor_no, killed_by])) + tail)
    # A hero cut down in the town by a raider was being announced as "falls on
    # floor 0", because this line assumed every death happens underground.
    if floor_no <= 0:
        return "%s the %s is cut down defending Bellmire by %s - and rises again. Fallen %d %s." \
            % [h["name"], h["class"], killed_by, int(h["deaths"]), "time" if int(h["deaths"]) == 1 else "times"]
    var _bagline := ""
    if not bag.is_empty() and (int(bag["gold"]) > 0 or int(bag["potions"]) > 0 or int(bag["oil"]) > 0):
        var _items: Array = ["%dg" % int(bag["gold"])]
        if int(bag["potions"]) > 0:
            _items.append("%d potion%s" % [int(bag["potions"]), "" if int(bag["potions"]) == 1 else "s"])
        if int(bag["oil"]) > 0:
            _items.append("%d oil" % int(bag["oil"]))
        _bagline = " Their bag of %s lies in the stones, waiting." % ", ".join(_items)    # FX-18 M: Chronicle line
    return "%s the %s fell on floor %d to %s - and wakes in Bellmire. Fallen %d %s.%s" \
        % [h["name"], h["class"], floor_no, killed_by, int(h["deaths"]), "time" if int(h["deaths"]) == 1 else "times", _bagline]

## S161: carried gold and consumables leave the hero and lie on the floor. Banked gold
## (System 25, not built yet) would be exempt; equipped gear never drops.
func drop_bag(user_id: String, floor_no: int) -> Dictionary:
    var h := get_hero(user_id)
    if h.is_empty():
        return {}
    var bag := {"owner": user_id, "name": String(h["name"]), "floor": floor_no,
        "gold": int(h.get("gold", 0)), "potions": int(h.get("potions", 0)),
        "oil": int(h.get("oil", 0)), "t": int(Time.get_unix_time_from_system())}
    bag["id"] = "%d-%s-%d" % [int(bag["t"]), user_id, floor_no]
    bag["reclaim_until"] = int(bag["t"]) + RECLAIM_WINDOW_SECONDS
    print("[DEATH-BAG] hero=%s owner=%s instance=floor%d contents=%dg/%dp/%do reclaim_until=%d" % [h["name"], user_id, floor_no, int(bag["gold"]), int(bag["potions"]), int(bag["oil"]), int(bag["reclaim_until"])])
    h["gold"] = 0
    h["potions"] = 0
    h["oil"] = 0
    bags.append(bag)
    _notify(h, "death", {"name": h["name"]})                   # S300
    return bag

## S161: a bag's state for `who` right now: "owner" (theirs, inside the hour),
## "anyone" (past the hour, finders keepers), "locked" (someone else's, inside the
## hour - visible, not takeable) or "gone" (past two hours).
func bag_state(bag: Dictionary, who: String, now := -1) -> String:
    var t := now if now >= 0 else int(Time.get_unix_time_from_system())
    var age := t - int(bag.get("t", t))
    if age >= BAG_LIFE_S:
        return "gone"
    if String(bag.get("owner", "")) == who:
        return "owner" if age < BAG_OWNER_S else "anyone"
    return "anyone" if age >= BAG_OWNER_S else "locked"

## S161: `who` walks over the bags on `floor_no`; takes every one they may take and
## returns the total. Expired bags are swept. The delve-side walk-over is the next slice.
func take_bags(who: String, floor_no: int, now := -1) -> Dictionary:
    var h := get_hero(who)
    var got := {"gold": 0, "potions": 0, "oil": 0, "bags": 0}
    var keep := []
    for bag: Dictionary in bags:
        var st := bag_state(bag, who, now)
        if st == "gone":
            if reclaimable(bag, who, now):
                keep.append(bag)    # FX-17: no body on the floor, but the owner may still reclaim it
            continue
        if int(bag["floor"]) == floor_no and not h.is_empty() and st in ["owner", "anyone"]:
            for k in ["gold", "potions", "oil"]:
                got[k] = int(got[k]) + int(bag[k])
                h[k] = int(h.get(k, 0)) + int(bag[k])
            got["bags"] = int(got["bags"]) + 1
            continue
        keep.append(bag)
    bags = keep
    if int(got["bags"]) > 0:
        changed.emit(who)
    return got

## FX-17 #10: is `bag` still the owner's to reclaim (worth something, inside the reclaim window)?
func reclaimable(bag: Dictionary, who: String, now := -1) -> bool:
    var t := now if now >= 0 else int(Time.get_unix_time_from_system())
    if String(bag.get("owner", "")) != who or t >= int(bag.get("reclaim_until", 0)):
        return false
    return int(bag.get("gold", 0)) > 0 or int(bag.get("potions", 0)) > 0 or int(bag.get("oil", 0)) > 0

## FX-17 #10: the owner reclaims a dropped bag (the hub has taken the channel points). The contents
## are delivered straight back to the hero - the orphan-delivery path of the spec, which is also the
## fallback when the instance is gone. First call wins; returns the contents or {} if refused.
func reclaim_bag(who: String, bag_id: String, now := -1) -> Dictionary:
    var h := get_hero(who)
    if h.is_empty():
        return {}
    for i in bags.size():
        var bag: Dictionary = bags[i]
        if String(bag.get("id", "")) != bag_id or not reclaimable(bag, who, now):
            continue
        for k in ["gold", "potions", "oil"]:
            h[k] = int(h.get(k, 0)) + int(bag.get(k, 0))
        bags.remove_at(i)
        print("[DEATH-BAG-RECLAIMED] hero=%s bag=%s" % [h["name"], bag_id])
        print("[DEATH-BAG-ORPHAN-DELIVERY] hero=%s bag=%s" % [h["name"], bag_id])
        changed.emit(who)
        return bag
    return {}

## FX-47: bags whose owner's reclaim window ran out with the bag never claimed. Removes them from the list
## (take_bags already drops a gone, un-reclaimable bag the next time anyone walks over it - this just does it on
## a clock) and returns the ones that still held something and expired within the last day, so the town can
## write one Chronicle line each. Older ones (an old save, a long gap) go quietly: no flood of stale lines.
## A bag with no reclaim_until (a pre-FX-17 save) is never touched here.
func expire_reclaims(now := -1) -> Array:
    var t := now if now >= 0 else int(Time.get_unix_time_from_system())
    var out: Array = []
    var keep: Array = []
    for bag: Dictionary in bags:
        var until := int(bag.get("reclaim_until", 0))
        var age := t - int(bag.get("t", t))
        if until <= 0 or t < until or age < BAG_LIFE_S:
            keep.append(bag)
            continue
        var worth := int(bag.get("gold", 0)) > 0 or int(bag.get("potions", 0)) > 0 or int(bag.get("oil", 0)) > 0
        if worth and t - until < 86400:
            out.append(bag)
    if keep.size() != bags.size():
        bags = keep
    return out

## S161: delves finished, for the grace period (first 3 delves wear no gear).
func note_delve_done(user_id: String) -> void:
    var h := get_hero(user_id)
    if not h.is_empty():
        h["delves_completed"] = int(h.get("delves_completed", 0)) + 1

# ------------------------------------------------------- S165: parties (System 42b, engine half)
# DIRECTIVE sup-nov27-1844. A party is keyed by its LEADER's uid. It survives a delve ending and
# lasts until the leader disbands it or leaves (a leader leaving dissolves it). Members are uids in
# join order, leader first. Invites are uids the leader named; join needs an invite. In memory only:
# a party is a sitting-together thing for one stream, not a save row (say so if Mr. E wants it kept).
# Every call returns a line for chat; the command surface (chatcmd.gd) is the CHAT BOT's.
const PARTY_CAP := 10           # Mr. E 18:44: no more than ten go down together
var parties := {}               # leader uid -> {"members": [uid...], "invites": [uid...]}

func _pname(uid: String) -> String:
    var h := get_hero(uid)
    return String(h.get("name", uid)) if not h.is_empty() else uid

func party_of(uid: String) -> String:
    ## the leader uid of the party uid is in, or "" when none
    for lead in parties:
        if (parties[lead]["members"] as Array).has(uid):
            return String(lead)
    return ""

func party_members(uid: String) -> Array:
    var lead := party_of(uid)
    return (parties[lead]["members"] as Array).duplicate() if lead != "" else []

func party_create(uid: String) -> String:
    if get_hero(uid).is_empty():
        return "You have no hero yet."
    var lead := party_of(uid)
    if lead == uid:
        return "You already lead a party."
    if lead != "":
        return "You are already in %s's party. !party leave first." % _pname(lead)
    parties[uid] = {"members": [uid], "invites": []}
    return "%s gathers a party. !party invite <name> to bring friends." % _pname(uid)

func party_invite(uid: String, who: String) -> String:
    if party_of(uid) != uid:
        return "Only a party's leader can invite. !party to start one."
    if get_hero(who).is_empty():
        return "No hero by that name."
    if who == uid:
        return "You are already in your own party."
    var p: Dictionary = parties[uid]
    if (p["members"] as Array).size() >= PARTY_CAP:
        return "Your party is full - ten is the most the scar takes together."
    if party_of(who) != "":
        return "%s is already in a party." % _pname(who)
    if not (p["invites"] as Array).has(who):
        (p["invites"] as Array).append(who)
    return "%s invites %s. !party join %s to accept." % [_pname(uid), _pname(who), _pname(uid)]

func party_join(uid: String, lead: String) -> String:
    if get_hero(uid).is_empty():
        return "You have no hero yet."
    if not parties.has(lead):
        return "No party led by that name."
    if party_of(uid) != "":
        return "You are already in a party. !party leave first."
    var p: Dictionary = parties[lead]
    if not (p["invites"] as Array).has(uid):
        return "%s has not invited you." % _pname(lead)
    if (p["members"] as Array).size() >= PARTY_CAP:
        return "%s's party is full." % _pname(lead)
    (p["invites"] as Array).erase(uid)
    (p["members"] as Array).append(uid)
    return "%s joins %s's party (%d of %d)." % [_pname(uid), _pname(lead), (p["members"] as Array).size(), PARTY_CAP]

func party_leave(uid: String) -> String:
    var lead := party_of(uid)
    if lead == "":
        return "You are not in a party."
    if lead == uid:
        parties.erase(uid)
        return "%s leaves, and the party breaks up." % _pname(uid)
    (parties[lead]["members"] as Array).erase(uid)
    return "%s leaves %s's party." % [_pname(uid), _pname(lead)]

func party_kick(uid: String, who: String) -> String:
    if party_of(uid) != uid:
        return "Only a party's leader can do that."
    if who == uid:
        return "You cannot kick yourself. !party disband ends the party."
    var m: Array = parties[uid]["members"]
    if not m.has(who):
        return "%s is not in your party." % _pname(who)
    m.erase(who)
    return "%s is turned out of %s's party." % [_pname(who), _pname(uid)]

func party_disband(uid: String) -> String:
    if party_of(uid) != uid:
        return "Only a party's leader can do that."
    parties.erase(uid)
    return "%s disbands the party." % _pname(uid)

func party_line(uid: String) -> String:
    var lead := party_of(uid)
    if lead == "":
        return "You are not in a party. !party to start one."
    var names: Array = []
    for m in parties[lead]["members"]:
        names.append(_pname(String(m)))
    return "%s's party (%d of %d): %s." % [_pname(lead), names.size(), PARTY_CAP, ", ".join(names)]

# --------------------------------------------------------------- leaderboard
# ------------------------------------------------------- the guild roll
# The Bellmire Guild keeps a roll, and standing on it is EARNED - how deep a
# hero has been, what they have put down, and how long they have survived
# doing it. Gold buys gear; it does not buy rank. A viewer who delves badly
# but gets lucky with a chest should not outrank one who has walked floor ten.
# Rank is not a label. A guild that gives nothing for climbing it is just a
# scoreboard, so each rung buys something real:
#   off    - the guild's rate at the forge and the chandler, as a fraction
#   stores - free flasks of oil drawn from guild stores at every muster
#   first  - stands ahead of lesser ranks when a party musters
const RANKS := [
    {"title": "Unproven", "at": 0, "off": 0.00, "stores": 0, "first": false},
    {"title": "Novice", "at": 8, "off": 0.10, "stores": 0, "first": false},
    {"title": "Delver", "at": 22, "off": 0.10, "stores": 1, "first": true},
    {"title": "Journeyman", "at": 46, "off": 0.15, "stores": 1, "first": true},
    {"title": "Veteran", "at": 84, "off": 0.20, "stores": 2, "first": true},
    {"title": "Master", "at": 140, "off": 0.25, "stores": 2, "first": true},
    {"title": "Grandmaster", "at": 230, "off": 0.30, "stores": 3, "first": true},
]

func standing(h: Dictionary) -> int:
    return int(h.get("deepest", 0)) * 6 + int(h.get("kills", 0)) * 2 \
         + (int(h.get("level", 1)) - 1) * 8

func rank_row(h: Dictionary) -> Dictionary:
    var sc := standing(h)
    var row: Dictionary = RANKS[0]
    for r: Dictionary in RANKS:
        if sc >= int(r["at"]):
            row = r
    return row

func rank_of(h: Dictionary) -> String:
    return String(rank_row(h)["title"])

# ------------------------------------------------ S167 SYSTEM 43: the S-F ladder
# DIRECTIVE sup-nov27-1856. A SECOND axis beside the guild roll above, not a rename of it: the
# roll's titles (Unproven..Grandmaster) still buy the forge rate and the stores; the LETTER is the
# adventurer's ranking, and it is what quest boards and the open queue gate on. Every new hero is
# F. The score is a composite and it is computed LIVE off the sheet, never stored - so it CAN go
# down: a hero who loses gear to a death or to wear drops the gear term at once.
#   solo_deepest - the deepest floor reached ALONE (!solo). The primary driver: it proves the
#                  player, not the party, so it carries the heaviest weight.
#   kills        - every kill, 1 each.
#   minibosses   - the elites put down while this hero stood in the party.
#   lords        - the eight lords put down while this hero stood in the party.
#   gear         - weapon tier + armour tier, as carried right now.
const LETTER_W := {"solo_deepest": 12, "kills": 1, "minibosses": 15, "lords": 60, "gear": 10}
const LETTER_RANKS := [
    {"letter": "F", "at": 0},
    {"letter": "E", "at": 40},
    {"letter": "D", "at": 120},
    {"letter": "C", "at": 280},
    {"letter": "B", "at": 520},
    {"letter": "A", "at": 900},
    {"letter": "S", "at": 11500},   # about 55 active hours in the model (was 1500, about 17)
]

func letter_parts(h: Dictionary) -> Dictionary:
    return {
        "solo_deepest": int(h.get("solo_deepest", 0)), "kills": int(h.get("kills", 0)),
        "minibosses": int(h.get("minibosses", 0)), "lords": int(h.get("lords", 0)),
        "gear": int(h.get("weapon", 0)) + int(h.get("armour", 0)),
    }

func letter_score(h: Dictionary) -> int:
    var parts := letter_parts(h)
    var sc := 0
    for k: String in LETTER_W:
        sc += int(parts[k]) * int(LETTER_W[k])
    return sc

## 0 = F .. 6 = S
func letter_index(h: Dictionary) -> int:
    var sc := letter_score(h)
    var idx := 0
    for i in range(LETTER_RANKS.size()):
        if sc >= int(LETTER_RANKS[i]["at"]):
            idx = i
    return idx

func letter_rank(h: Dictionary) -> String:
    return String(LETTER_RANKS[letter_index(h)]["letter"])

## {} at S; otherwise the next letter, its threshold and the points still owed.
func letter_next(h: Dictionary) -> Dictionary:
    var i := letter_index(h)
    if i >= LETTER_RANKS.size() - 1:
        return {}
    var nx: Dictionary = LETTER_RANKS[i + 1]
    return {"letter": String(nx["letter"]), "at": int(nx["at"]), "need": int(nx["at"]) - letter_score(h)}

## The open queue's band: one letter below, the hero's own, one above (S: A/S, F: E/F).
func letter_band(h: Dictionary) -> Array:
    var i := letter_index(h)
    var out := []
    for j in range(maxi(0, i - 1), mini(LETTER_RANKS.size() - 1, i + 1) + 1):
        out.append(String(LETTER_RANKS[j]["letter"]))
    return out

## Open-queue matching: two heroes may share a PUBLIC delve only within one letter. Private
## parties bypass this by not asking it.
func letters_match(a: Dictionary, b: Dictionary) -> bool:
    return absi(letter_index(a) - letter_index(b)) <= 1

func note_solo_floor(user_id: String, floor_no: int) -> void:
    var h := get_hero(user_id)
    if h.is_empty(): return
    if floor_no > int(h.get("solo_deepest", 0)):
        h["solo_deepest"] = floor_no
        _letter_check(user_id, h)

func note_miniboss(user_id: String) -> void:
    var h := get_hero(user_id)
    if h.is_empty(): return
    h["minibosses"] = int(h.get("minibosses", 0)) + 1
    _letter_check(user_id, h)

func note_lord(user_id: String) -> void:
    var h := get_hero(user_id)
    if h.is_empty(): return
    h["lords"] = int(h.get("lords", 0)) + 1
    _letter_check(user_id, h)

## The letter is recomputed on every record call (award, a floor alone, an elite, a lord) and
## said out loud when it moves - up OR down. `letter` on the sheet is only the last one SAID.
func _letter_check(user_id: String, h: Dictionary) -> void:
    var now := letter_rank(h)
    var was := String(h.get("letter", "F"))
    h["letter"] = now
    if now == was:
        return
    var was_i := 0
    for i in range(LETTER_RANKS.size()):
        if String(LETTER_RANKS[i]["letter"]) == was:
            was_i = i
    var up := letter_index(h) > was_i
    if up:
        announced.emit("%s is ranked %s by the Adventurer's Guild." % [h["name"], now], Color(0.98, 0.90, 0.52))
        hero_moment.emit(user_id, "rank", "your hero is now %s-rank." % now)
    else:
        announced.emit("%s slips to %s-rank." % [h["name"], now], Color(0.85, 0.70, 0.55))
        hero_moment.emit(user_id, "rank", "your hero slipped to %s-rank." % now)
    letter_changed.emit(user_id, was, now)

## The by_key feed for the HUB and HUD (published the way miniboss_feed is: read rows, never
## reach into roster dicts). Keyed by the hero's display name, which the payload already carries.
func rank_feed() -> Dictionary:
    var by_key := {}
    var counts := {}
    for r: Dictionary in LETTER_RANKS:
        counts[String(r["letter"])] = 0
    for id: String in heroes:
        var h: Dictionary = heroes[id]
        if not bool(h.get("alive", false)):
            continue
        var l := letter_rank(h)
        counts[l] = int(counts[l]) + 1
        var nx := letter_next(h)
        by_key[String(h.get("name", "?"))] = {
            "letter": l, "score": letter_score(h), "parts": letter_parts(h),
            "next": String(nx.get("letter", "")), "need": int(nx.get("need", 0)),
            "band": letter_band(h),
        }
    var ladder := []
    for i in range(LETTER_RANKS.size() - 1, -1, -1):
        ladder.append({"letter": String(LETTER_RANKS[i]["letter"]), "at": int(LETTER_RANKS[i]["at"])})
    return {"v": 1, "ladder": ladder, "weights": LETTER_W, "counts": counts, "by_key": by_key}

func leaderboard(kind := "deepest", n := 10) -> Array:
    var rows := []
    for id: String in heroes:
        var h: Dictionary = heroes[id]
        if not bool(h["alive"]):
            continue          # already represented by their `fallen` entry
        rows.append({"name": h["name"], "alive": true, "rank": rank_of(h),
            "standing": standing(h),
            "deepest": int(h["deepest"]), "gold": int(h["gold"]),
            "kills": int(h["kills"]), "level": int(h["level"])})
    for f: Dictionary in fallen:
        if heroes.has(String(f.get("uid", ""))):
            continue          # S161: a fall the hero rose from is a war record, not a board row
        rows.append({"name": f["name"], "alive": false, "rank": rank_of(f),
            "standing": standing(f),
            "deepest": int(f["deepest"]), "gold": 0,
            "kills": int(f["kills"]), "level": int(f["level"])})
    var key := kind if kind in ["deepest", "gold", "kills", "level", "standing"] else "standing"
    rows.sort_custom(func(a, b): return int(a[key]) > int(b[key]))
    return rows.slice(0, n)

# what this hero is holding, for Rig.equip()
func weapon_mesh(h: Dictionary) -> String:
    var t: int = int(h["weapon"])
    # D94: the NAMED piece decides the mesh (its kind from its name, its own mesh among its siblings)
    var pl := piece_look(h)
    if String(pl.get("path", "")) != "":
        return String(pl["path"])
    if t <= 0:
        return ""
    # L3: a chosen kind (!forge <kind>) has its own mesh per tier
    var kind := String(h.get("wkind", CLASSES[h["class"]].get("kind", "")))
    if Gear.KINDS.has(kind):
        return Gear.kind_path(kind, t)
    var fam: String = String(CLASSES[h["class"]]["family"])
    var list: Array = FAMILIES[fam]
    return String(list[clampi(t - 1, 0, list.size() - 1)])

func offhand_mesh(h: Dictionary) -> String:
    var off := String(CLASSES[h["class"]]["offhand"])
    # S20 (System 2 engine half, art's SYSTEM2_WEAPONS (d)): a shield-bearer at ARMOUR tier 1-3 carries the
    # KayKit dungeon pack's shield ladder on the off hand; tier 0 and 4-5 keep the class's own kit shield.
    # The class field is untouched, so the +2 AC (armour_class) and delve's shield check read exactly as before.
    if off.begins_with("shield"):
        var t := int(h.get("armour", 0))
        if t >= 1 and t <= 3:
            return Gear.DUN + "shield_%s.glb" % ["common", "uncommon", "rare"][t - 1]
        # S80 (System 8 row (b), shield variety): armour tiers 4-5 take the Quaternius Medieval Weapons shields (CC0,
        # LICENSE in assets/gear/shields/) instead of falling back to the class's kit shield. A round-shield class keeps
        # a round face at tier 4 (the quartered buckler); every bearer at tier 5 carries the gold Celtic shield.
        if t == 4:
            return Gear.SHD + ("shield_round_2.fbx" if off.begins_with("shield_round") else "shield_heater_2.fbx")
        if t >= 5:
            return Gear.SHD + "shield_celtic_golden.fbx"
    return off

# most offhands are held; a quiver is worn
func offhand_bone(h: Dictionary) -> String:
    # L3: HeroBody.refresh asks this just before Gear.rank_trim - the armour goes on there
    Gear._dressing = h
    return String(CLASSES[h["class"]].get("offhand_bone", "handslot.l"))

func weapon_look(h: Dictionary) -> Dictionary:
    var w: Dictionary = WEAPONS[clampi(int(h["weapon"]), 0, WEAPONS.size() - 1)]
    var path := weapon_mesh(h)
    var pl := piece_look(h)
    # D94: the tier sets the size and the smoulder (the numbers); the piece adds its own stuff.
    # A starting-kit piece at tier 0 is held at the plain tier's size (the ladder's 0.0 is "no mesh")
    var sc := float(w["scale"]) if int(h["weapon"]) > 0 else 0.92
    return {"scale": sc * float(pl.get("scale_mul", 1.0)) * Gear.hand_scale(path), "glow": float(w["glow"]), "piece": pl}

## ---- D94: the named piece a hero holds / wears (the tier's face; see Gear.weapon_id)
func weapon_piece_id(h: Dictionary) -> String:
    var fam := String(CLASSES.get(String(h.get("class", "")), {}).get("family", "blade"))
    var kind := String(h.get("wkind", CLASSES.get(String(h.get("class", "")), {}).get("kind", "")))
    return Gear.weapon_id(h, fam, kind)

func piece_look(h: Dictionary) -> Dictionary:
    var id := weapon_piece_id(h)
    if id == "":
        return {}
    var cls: Dictionary = CLASSES.get(String(h.get("class", "")), {})
    var fam := String(cls.get("family", "blade"))
    var kind := String(h.get("wkind", cls.get("kind", "")))
    if kind == "":
        var ks := Gear.kinds_of(fam)
        kind = String(ks[0]) if not ks.is_empty() else ""
    return Gear.weapon_piece_look(id, fam, int(h.get("weapon", 0)), kind)

func armour_name(h: Dictionary) -> String:
    var a := Gear.armour_piece(Gear.armour_id(h))
    if not a.is_empty():
        return String(a["name"])
    return String(ARMOUR[clampi(int(h.get("armour", 0)), 0, ARMOUR.size() - 1)]["name"])

func _stamp(h: Dictionary) -> void:
    var cls: Dictionary = CLASSES.get(String(h.get("class", "")), {})
    Gear.stamp(h, String(cls.get("family", "blade")), String(h.get("wkind", cls.get("kind", ""))))

# the full name a viewer sees: tier adjective + family noun
const FAMILY_NOUN := {"blade": "blade", "axe": "axe", "arcane": "focus", "ranged": "bow"}

func weapon_name(h: Dictionary) -> String:
    var t: int = int(h["weapon"])
    # D94: a viewer sees the NAME of the piece they hold, not the tier adjective
    var wp := Gear.weapon_piece(weapon_piece_id(h))
    if not wp.is_empty():
        return String(wp["name"])
    if t <= 0:
        return "bare hands"
    var kind := String(h.get("wkind", CLASSES[h["class"]].get("kind", "")))
    var noun: String = String(Gear.KINDS[kind]["noun"]) if Gear.KINDS.has(kind) else String(FAMILY_NOUN.get(String(CLASSES[h["class"]]["family"]), "weapon"))
    return "%s %s" % [WEAPONS[clampi(t, 0, WEAPONS.size() - 1)]["name"], noun]

## ---- L3: what the forge offers this hero: their family's kinds and the next tier
func forge_menu(user_id: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    var fam := String(CLASSES[h["class"]]["family"])
    var nxt := int(h["weapon"]) + 1
    var top := mini(forged_max(WEAPONS), town_tier)
    var next := "nothing better is forged here" if nxt > top else "next: %s, %d gold" % [WEAPONS[nxt]["name"], cost_for(h, int(WEAPONS[nxt]["cost"]))]
    return "The smith works %s for a %s: %s (!forge <kind>)  |  %s." % [
        "steel", h["class"], ", ".join(Gear.kinds_of(fam)), next]

## a deep floor gives up gear: one tier above what the finder carries (the
## forge's best at most), and from floor 10 scarforged steel or scarwoven mail
## for one already at the top. Returns the Chronicle line, or "".
func find_gear(user_id: String, floor_no: int, roll: float, lord := false) -> String:
    var h := get_hero(user_id)
    if h.is_empty() or floor_no < 6:
        return ""
    var chance := 0.05 + 0.01 * float(floor_no) + (0.2 if lord else 0.0)
    if roll >= chance:
        return ""
    var arm := int(h["armour"]) < int(h["weapon"])
    var key := "armour" if arm else "weapon"
    var list: Array = ARMOUR if arm else WEAPONS
    var cur := int(h[key])
    var top := forged_max(list)
    var nxt := cur + 1
    if cur >= top:
        if floor_no < 10 or nxt >= list.size():
            return ""
    h[key] = nxt
    if not arm:
        var kinds := Gear.kinds_of(String(CLASSES[h["class"]]["family"]))
        if not kinds.is_empty():
            h["wkind"] = kinds[randi() % kinds.size()]
    _stamp(h)
    changed.emit(user_id)
    var what := weapon_name(h) if not arm else armour_name(h)
    if nxt >= RARE_TIER:
        _rare_finds[user_id] = {"what": what, "floor": floor_no}   # D70.2: told on the way home
    return "%s prises %s %s from the dead on floor %d." % [h["name"], _an(what), what, floor_no] if not arm \
        else "%s strips a set of %s off the dead on floor %d." % [h["name"], what, floor_no]

func _stat_line(s: Dictionary) -> String:
    var parts := []
    for k: String in STATS:
        var v: int = int(s.get(k, 10))
        parts.append("%s %d(%s)" % [k.to_upper(), v, sign_str(modifier(v))])
    return " ".join(parts)

func describe(user_id: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty():
        return "No hero yet - type !enlist to join the valley."
    if not bool(h["alive"]):
        return "%s is dead. !reroll to raise a new hero." % h["name"]
    # Laid out like the sheet, but kept to chat lines so it costs no screen.
    return ("%s the %s, %s, level %d  |  AC %d  HP %d  prof %s  to-hit %s  |  %s" +
            "  |  saves %s  |  %s, %s  |  %d potions, %d oil, %d gold" +
            "  |  deepest floor %d, %d kills") \
        % [h["name"], "%s %s" % [species_of(h), calling_of(h)], rank_of(h), int(h["level"]),
           armour_class(h), int(max_hp(h)), sign_str(prof(h)),
           sign_str(attack_bonus(h)), _stat_line(h["stats"]), save_line(h),
           "%s (%s)" % [weapon_name(h), dice_str(h)], ARMOUR[int(h["armour"])]["name"],
           int(h["potions"]) + _other_brews(h), int(h.get("oil", 0)), int(h["gold"]),
           int(h["deepest"]), int(h["kills"])]

# ---------------------------------------------------------------- persistence
# ------------------------------------------------------------------- boons
# A permanent +1 to ONE ability for every living hero. This is safe precisely
# BECAUSE it is universal - nobody gains relative advantage, so a big cheer
# raises the whole valley without buying anyone a place on the leaderboard.
func boon_ability() -> String:
    var stat: String = STATS[rng.randi() % STATS.size()]
    for id: String in heroes:
        var h: Dictionary = heroes[id]
        if bool(h.get("alive", false)):
            h["stats"][stat] = int(h["stats"][stat]) + 1
    return String(STAT_FULL[stat])

## F9 gear showcase (AutoDirector): uid -> [weapon, armour] the heroes REALLY own while look-only gear is on them.
## save_all writes these, never the showcase tiers, so a live save can never keep showcase gear.
var showcase_orig := {}

## Mr E 17 Dec: every normal launch keeps a dated copy of the roster as it was found, the last BACKUPS_KEPT of them
const BACKUP_DIR := "user://roster_backups"
const BACKUPS_KEPT := 20
func backup_on_launch() -> void:
    if SafeFile.locked() or not FileAccess.file_exists(SAVE_PATH):
        return
    var text := FileAccess.get_file_as_string(SAVE_PATH)
    var j := JSON.new()
    var tag := "" if j.parse(text) == OK else "-unreadable"
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(BACKUP_DIR))
    var stamp := Time.get_datetime_string_from_system().replace("-", "").replace(":", "").replace("T", "-")
    var path := "%s/roster-%s%s.json" % [BACKUP_DIR, stamp, tag]
    var n := 1
    while FileAccess.file_exists(path):
        n += 1
        path = "%s/roster-%s_%d%s.json" % [BACKUP_DIR, stamp, n, tag]
    var f := FileAccess.open(path, FileAccess.WRITE)
    if f == null:
        push_warning("roster backup: cannot write %s" % path)
        return
    f.store_string(text)
    f.close()
    var kept: Array = Array(DirAccess.get_files_at(BACKUP_DIR)).filter(func(x): return String(x).begins_with("roster-") and String(x).ends_with(".json"))
    kept.sort()
    while kept.size() > BACKUPS_KEPT:
        DirAccess.remove_absolute(ProjectSettings.globalize_path("%s/%s" % [BACKUP_DIR, kept.pop_front()]))
    print("[ROSTER-BACKUP] ", path, " (", kept.size(), " kept)")

func save_all() -> void:
    if _save_blocked:
        return                      # the save was unreadable and had no backup: never write over it
    var out_heroes = heroes
    if not showcase_orig.is_empty():
        out_heroes = heroes.duplicate(true)
        for uid in showcase_orig:
            if out_heroes.has(uid):
                out_heroes[uid]["weapon"] = int((showcase_orig[uid] as Array)[0])
                out_heroes[uid]["armour"] = int((showcase_orig[uid] as Array)[1])
    SafeFile.write(SAVE_PATH, JSON.stringify({"heroes": out_heroes, "fallen": fallen,
        "patrons": patrons, "bags": bags}, "  "))

var _save_blocked := false

func load_all() -> void:
    var raw: Variant = SafeFile.read_json(SAVE_PATH)
    if typeof(raw) != TYPE_DICTIONARY:
        if FileAccess.file_exists(SAVE_PATH):
            _save_blocked = true
            push_error("roster: the save and its backups are unreadable - nothing will be written over it")
        return
    var d: Dictionary = raw
    heroes = d.get("heroes", {})
    # Saves written before a field existed simply lack it. Fill the gaps once,
    # here, rather than scattering .get() defaults through every call site.
    for h: Dictionary in heroes.values():
        # a gear tier past the end of the list threw errors every frame it was read
        h["weapon"] = clampi(int(h.get("weapon", 0)), 0, WEAPONS.size() - 1)
        h["armour"] = clampi(int(h.get("armour", 0)), 0, ARMOUR.size() - 1)
        if not h.has("oil"):
            h["oil"] = 2
        # FIX-STARTER (Dec 14 live): heroes enlisted before starter_kit existed never got the
        # kit_given flag. Mark them on load so the hub's Starter card isn't stuck empty.
        # Flag only: equip() would overwrite gold/gear a veteran hero has already earned.
        if not bool(h.get("kit_given", false)):
            h["kit_given"] = true
    fallen = d.get("fallen", [])
    bags = d.get("bags", [])
    patrons = d.get("patrons", {})


# --------------------------------------------------------------- generosity
# Everything bought with real money is a gift to the WHOLE valley, so what we
# record is how much someone has given, never how strong it made them. This
# ledger is a thank-you board; it must never be merged with the deepest-floor
# leaderboard, or giving turns into buying rank.
func record_gift(user_id: String, display: String, worth: int) -> void:
    if user_id == "":
        return
    var row: Dictionary = patrons.get(user_id, {"name": display, "given": 0})
    row["name"] = display if display != "" else String(row["name"])
    row["given"] = int(row["given"]) + worth
    patrons[user_id] = row

func patron_board(n := 5) -> Array:
    var rows := []
    for id: String in patrons:
        rows.append({"name": patrons[id]["name"], "given": int(patrons[id]["given"])})
    rows.sort_custom(func(a, b): return int(a["given"]) > int(b["given"]))
    return rows.slice(0, n)

# A boon reaches every living hero on the roster. `gold` and `potions` are
# per-head, not a pot to be divided - the point is that everyone feels it.
func grant_all(gold: int, potions: int) -> int:
    var touched := 0
    for id: String in heroes:
        var h: Dictionary = heroes[id]
        if not bool(h.get("alive", false)):
            continue
        h["gold"] = int(h["gold"]) + gold
        h["potions"] = int(h["potions"]) + potions
        touched += 1
    return touched

## ---- L12: potions (data/potions.json). A hero's Draughts of Mending stay in
## "potions" (old saves, !brew with no name); every other brew is counted in
## "brews" {key: n}.
static var _potions: Dictionary = {}
static func potions() -> Dictionary:
    if _potions.is_empty():
        var f := FileAccess.open("res://data/potions.json", FileAccess.READ)
        if f:
            _potions = JSON.parse_string(f.get_as_text())
    return _potions

static func potion(key: String) -> Dictionary:
    return (potions().get("potions", {}) as Dictionary).get(key, {})

## a name or alias a viewer typed -> the potion's key ("" if none)
static func potion_key(word: String) -> String:
    var w := word.to_lower().replace("'", "").replace("-", "").replace("_", "")
    var ps: Dictionary = potions().get("potions", {})
    for k in ps:
        if w == k or (ps[k].get("aliases", []) as Array).has(w):
            return k
        if String(ps[k]["name"]).to_lower().replace("'", "").replace("-", "").replace(" ", "") == w.replace(" ", ""):
            return k
    return ""

func brew_count(h: Dictionary, key: String) -> int:
    if key == "mending":
        return int(h.get("potions", 0))
    return int((h.get("brews", {}) as Dictionary).get(key, 0))

func add_brew(h: Dictionary, key: String, n: int) -> void:
    if key == "mending":
        h["potions"] = maxi(0, int(h.get("potions", 0)) + n)
        return
    if not h.has("brews"):
        h["brews"] = {}
    var b: Dictionary = h["brews"]
    b[key] = maxi(0, int(b.get(key, 0)) + n)
    if int(b[key]) == 0:
        b.erase(key)

## "2 Mending, 1 Quickwater" - what a hero carries
func brews_line(h: Dictionary) -> String:
    var bits: Array = []
    if int(h.get("potions", 0)) > 0:
        bits.append("%d Mending" % int(h["potions"]))
    for k in (h.get("brews", {}) as Dictionary):
        bits.append("%d %s" % [int(h["brews"][k]), String(potion(k).get("name", k))])
    return ", ".join(bits) if not bits.is_empty() else "no potions"

func buy_brew(user_id: String, key: String, n := 1) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    if float(h.get("jail_until", 0.0)) > Time.get_unix_time_from_system(): return "%s is in jail and cannot shop." % String(h.get("name", "Someone"))
    var p := potion(key)
    if p.is_empty():
        var names: Array = []
        for k in potions().get("potions", {}):
            names.append(k)
        return "The apothecary has no such brew. Ask for: %s." % ", ".join(names)
    if int(p.get("tier", 1)) > town_tier:
        return "%s wants %s, but Bellmire's apothecary cannot brew it yet." % [h["name"], p["name"]]
    var price := haggle(h, cost_for(h, int(p["cost"]) * n))
    if not spend(h, price, "potion", user_id):
        return "%s needs %d gold for %d %s - you have %d." % [h["name"], price, n, p["name"], int(h["gold"])]
    add_brew(h, key, n)
    changed.emit(user_id)
    return "%s buys %d %s. %s%s" % [h["name"], n, p["name"], String(p.get("flavour", "")), last_haggle]

func _other_brews(h: Dictionary) -> int:
    var t := 0
    for k in (h.get("brews", {}) as Dictionary):
        t += int(h["brews"][k])
    return t

## ---- L13: accessories (small 5e bonuses) and cosmetics (the look only), from
## data/items.json. A hero keeps what they own in "owned", what they wear in
## "acc" {slot: key} and "cos" {hat|banner|pet|title: key, dye: colour}.
static var _items: Dictionary = {}
static func items() -> Dictionary:
    if _items.is_empty():
        var f := FileAccess.open("res://data/items.json", FileAccess.READ)
        if f:
            _items = JSON.parse_string(f.get_as_text())
    return _items

static func item(key: String) -> Dictionary:
    var a: Dictionary = items().get("accessories", {})
    if a.has(key):
        return a[key]
    return (items().get("cosmetics", {}) as Dictionary).get(key, {})

## a name a viewer typed -> an item key ("" if none): the key, its full name,
## or any word of it that is unique ("!wear corgi", "!wear night watch")
static func item_key(words: String) -> String:
    var w := words.to_lower().strip_edges()
    var all: Dictionary = (items().get("accessories", {}) as Dictionary).duplicate()
    all.merge(items().get("cosmetics", {}))
    if all.has(w):
        return w
    var hits: Array = []
    for k in all:
        var nm := String(all[k]["name"]).to_lower()
        if nm == w or nm.trim_prefix("a ").trim_prefix("the ") == w:
            return k
        if w.length() >= 3 and (nm.contains(w) or String(k).contains(w.replace(" ", "_"))):
            hits.append(k)
    return hits[0] if hits.size() == 1 else ""

func acc_bonus(h: Dictionary, what: String) -> float:
    var t := 0.0
    for slot in (h.get("acc", {}) as Dictionary):
        t += float(item(String(h["acc"][slot])).get(what, 0))
    return t

func wear(user_id: String, words: String) -> String:
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    var w := words.to_lower().strip_edges()
    if w.begins_with("off ") or w == "off":
        var slot := w.trim_prefix("off").strip_edges()
        for d in ["acc", "cos"]:
            if (h.get(d, {}) as Dictionary).has(slot):
                (h[d] as Dictionary).erase(slot)
                changed.emit(user_id)
                return "%s takes off their %s." % [h["name"], slot]
        return "Take off what? (ring, amulet, cloak, boots, gloves, hat, banner, pet, title)"
    var key := item_key(w)
    if key == "":
        return "No such thing for sale in Bellmire. !help wear lists them."
    var it := item(key)
    var owned: Array = h.get("owned", [])
    var note := ""
    if not owned.has(key):
        if not preload("res://scripts/fit_flag.gd").ok(key, it):
            return "%s is not on sale yet - the tailor has not got it to sit right." % it["name"]
        var price := haggle(h, cost_for(h, int(it["cost"])))
        if not spend(h, price, "gear", user_id):
            return "%s needs %d gold for %s - you have %d." % [h["name"], price, it["name"], int(h["gold"])]
        owned.append(key)
        h["owned"] = owned
        note = " (%d gold)%s" % [price, last_haggle]
    if it.has("slot"):
        if not h.has("acc"):
            h["acc"] = {}
        h["acc"][String(it["slot"])] = key
    else:
        if not h.has("cos"):
            h["cos"] = {}
        h["cos"][String(it["kind"])] = key
    changed.emit(user_id)
    _e3po("viewer_cosmetic")   # D37: a viewer kitted out - E3PO comments on the style
    var what := String(it["name"])
    if String(it.get("kind", "")) == "title":
        return "%s is known now as %s, %s.%s" % [h["name"], h["name"], what, note]
    if String(it.get("kind", "")) == "pet":
        return "%s now has %s at their heels.%s" % [h["name"], what, note]
    return "%s wears %s.%s %s" % [h["name"], what, note, String(it.get("flavour", ""))]

func dye(user_id: String, colour: String, paid := false) -> String:     # paid = bought with channel points
    var h := get_hero(user_id)
    if h.is_empty(): return "no hero"
    var c := colour.to_lower().strip_edges()
    var dyes: Dictionary = items().get("dyes", {})
    if not dyes.has(c):
        # C-71 put 281 dyes in the book - the whole list ran ~2800 chars and chat cut it
        # at 480 mid-word. Name a handful and the count instead.
        var names: Array = dyes.keys()
        names.shuffle()
        return "The dyer has %d colours - try %s." % [dyes.size(), ", ".join(names.slice(0, 6))]
    var price := haggle(h, cost_for(h, int(items().get("dye_cost", 25))))
    if not paid and not spend(h, price, "dye", user_id):
        return "%s needs %d gold for the dyer - you have %d." % [h["name"], price, int(h["gold"])]
    if not h.has("cos"):
        h["cos"] = {}
    h["cos"]["dye"] = c
    changed.emit(user_id)
    _e3po("viewer_cosmetic")   # D37: a dye is a cosmetic change too
    return "%s's armour and cloak are dyed %s.%s" % [h["name"], c, last_haggle]

## what a hero wears, for the sheet: "Guild Cloak, Soft Boots | a corgi | the Lamplighter"
func worn_line(h: Dictionary) -> String:
    var bits: Array = []
    for slot in (h.get("acc", {}) as Dictionary):
        bits.append(String(item(String(h["acc"][slot])).get("name", "?")))
    for k in ["hat", "banner", "pet"]:
        if (h.get("cos", {}) as Dictionary).has(k):
            bits.append(String(item(String(h["cos"][k])).get("name", "?")))
    if (h.get("cos", {}) as Dictionary).has("dye"):
        bits.append("dyed " + String(h["cos"]["dye"]))
    return ", ".join(bits)

func title_of(h: Dictionary) -> String:
    var k := String((h.get("cos", {}) as Dictionary).get("title", ""))
    return String(item(k).get("name", "")) if k != "" else ""

## L19: a line for the memorial, in the old voice (data/lore_lines.json)
func _epitaph() -> String:
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f == null:
        return ""
    var eps: Array = (JSON.parse_string(f.get_as_text()) as Dictionary).get("epitaphs", [])
    return String(eps[rng.randi() % eps.size()]) if not eps.is_empty() else ""

## L19: the forge's word on a tier
## D98: drawn from [forge[tier]] + forge_alt[tier] (content's C-12 pick rule). The live value is ONE
## STRING per tier and the alt is a LIST, so the string is wrapped and the list joined, then drawn.
static func forge_pool(tier: int) -> Array:
    var f := FileAccess.open("res://data/lore_lines.json", FileAccess.READ)
    if f == null:
        return []
    var d := JSON.parse_string(f.get_as_text()) as Dictionary
    var pool: Array = []
    var live := String((d.get("forge", {}) as Dictionary).get(str(tier), ""))
    if live != "":
        pool.append(live)
    var alt = (d.get("forge_alt", {}) as Dictionary).get(str(tier), [])
    if alt is Array:
        for a in alt:
            if String(a) != "":
                pool.append(String(a))
    return pool

static func forge_flavour(tier: int) -> String:
    var pool := forge_pool(tier)
    return String(pool[randi() % pool.size()]) if not pool.is_empty() else ""
