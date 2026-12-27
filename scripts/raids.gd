extends Node
class_name Raids
const Bank := preload("res://scripts/audio_bank.gd")   # not the autoload name: bare test scripts have no autoloads

## SV-208-B: detect laptop GPU at startup. jestai (Mr E's live rig) is an
## RTX 2060; anything in the 2060 / 1660 / GTX / RTX 20 / RTX 30 bands is
## treated as "laptop" so we cap wave size and cull aggressively. RTX 40+ /
## 50 / data-center GPUs keep normal capacity. Logged once at boot so the
## wrap can confirm what decision was taken on live.
func _ready() -> void:
	if _gpu_logged:
		return
	_gpu_logged = true
	var adapter := ""
	if ClassDB.class_has_method("RenderingServer", "get_video_adapter_name"):
		adapter = String(RenderingServer.get_video_adapter_name())
	IS_LAPTOP_GPU = false
	for _tag in ["2060", "1660", "RTX 20", "RTX 30"]:
		if adapter.find(_tag) >= 0:
			IS_LAPTOP_GPU = true
			break
	# SV-208-B: also treat plain "GTX " as laptop-tier (covers older GTX 10xx)
	# but only when nothing stronger is in the adapter name.
	if not IS_LAPTOP_GPU and adapter.find("GTX ") >= 0 and adapter.find("RTX 40") < 0 \
			and adapter.find("RTX 50") < 0:
		IS_LAPTOP_GPU = true
	print("[IS_LAPTOP_GPU] ", IS_LAPTOP_GPU, "  adapter=", adapter)

# SV-182-E: lifecycle signals for the Spotlight 4-pane raid override.
# bits_summon_started fires when Jestiny spawns at the head of a Host;
# bits_summon_ended when the raid wraps and _jestiny_present flips off.
# Spotlight listens for both and pins the non-director panes to raid
# subjects while the override is on (see spotlight.gd _on_raid_override_*).
signal bits_summon_started
signal bits_summon_ended

## PERILS - ported from the old town._raid / _peril_pass / _combat_pass /
## _wreck_a_building / _rebuild_pass and villager.gd's FIGHT state. The
## read-only original is the rulebook:
##  - no raids until Bellmire is a market town (RAIDS_FROM_LEVEL 3) - "a hamlet
##    has nothing to defend itself with and nothing to lose";
##  - every 110-190 s; 62% boil out of the scar (skeleton warriors, rogues and
##    minions), otherwise bandits ride in on the west road; n = min(8,
##    2 + 0..2 + day/3 + renown/12); raiders hp 30, atk 5.5, speed 4;
##  - guards (hp 64, atk 11), the chief (hp 40, atk 6) and heroes fight; a
##    defender takes the nearest raider within 70 m, a raider the nearest
##    defender within 26 m, else it makes for the middle of town; anyone who
##    cannot fight runs 16 m away from a raider within 13 m;
##  - d20 + to-hit vs AC: a 1 always misses, a 20 lands double; swing 1.1 s,
##    reach 2.2 m, chase at 1.15x speed;
##  - while raiders are inside the walls a building is wrecked every 7-13 s
##    ("A building is burning!"); townsfolk raise the first ruin again every
##    22 s for 12 wood + 8 stone;
##  - "The attack is driven off. The gates hold." when the last one falls.
## D9 (the DnD RULE): every outcome here is a roll (scripts/dice.gd) - initiative
## (d20 + DEX, the side that wins swings first), every blow d20 + to-hit vs AC
## with its damage as dice + modifier (a 20 rolls the dice twice), a caster's
## bolt / chain / frost / smite as spell attacks, the fire burst as a DEX save vs
## the caster's spell DC (8 + prof + mod, a save halves it), mending as dice, one
## CON save DC 10 for anyone who goes down, the raiders' torch a check before a
## house burns, the townsfolk's rebuilding a check. Heroes' big rolls reach the
## Chronicle.
## Bellmire HD balance (cycle 55):
##  - a green hero (under GREEN_BELOW) does not charge the raiders: they hold
##    the market square with the townsfolk behind them and only fight what
##    comes within arm's reach - until raiders are inside the walls (the town
##    is breached), then everyone fights;
##  - a hero's first fall in a raid while still green is a grace, once ever:
##    knocked senseless, out of the fight, up again when the raid is over.

const SafeFile := preload("res://scripts/safe_file.gd")
const RAIDS_FROM_LEVEL := 3
const GREEN_BELOW := 3           # heroes under this level hang back
const HOLD_REACH := 9.0          # a hanging-back hero fights only this close
## D21b.3: before a guard reaches his mark, he takes his place in a line drawn
## between the market and the raiders' centroid - shoulder-to-shield, facing
## them. He breaks for the fight when a raider closes within LINE_HOLD.
const LINE_HOLD := 14.0          # a guard beyond this from his mark forms up instead of charging
const LINE_BREAK := 22.0         # ... and only while the raiders' centre is this far from the square
const LINE_FROM_CENTRE := 11.0   # the muster line sits this far out from the square, toward the raiders
const LINE_SPACING := 2.2        # arm-and-shield across
## D21b.4: the mounted watch CHARGES - a rider further than CHARGE_FROM from his
## mark lowers the lance and gallops in; if he covers CHARGE_RUNUP of ground
## before contact the charge LANDS: the blow is rolled twice (the weight of the
## horse - keep the better), adds CHARGE_DICE, throws the raider back CHARGE_PUSH
## and tramples anyone within TRAMPLE_R of the impact. Then he WHEELS away
## WHEEL_OUT and comes again - the stream sees a charge, not a horse in a scrum.
const CHARGE_FROM := 9.0
const CHARGE_RUNUP := 6.0
const CHARGE_SPEED := 1.3        # on top of the engage pace
const CHARGE_DICE := [2, 6]
const CHARGE_PUSH := 2.4
const TRAMPLE_R := 2.6
const TRAMPLE_DICE := [1, 6]
const TRAMPLE_PUSH := 1.3
const WHEEL_OUT := 12.0
const WHEEL_T := 2.6             # s at most spent wheeling before he turns in again
const DUST := Color(0.72, 0.60, 0.42)
var charges := 0                 # tests: charges that reached their mark
var charges_landed := 0          # ... and struck home
var tramples := 0                # raiders caught under the hooves
var _charge_said := false
const SKELETONS := ["warrior", "cutpurse", "minion"]

## SV-190-C: Jestiny's Host is a MIXED composition, not 25x bandits. Pools
## pick from NEW_TYPES bodies that spawn cleanly today (SV-186 .import fix
## in place). MONSTER_POOL is the common raiders (undead / beast / fallen
## mix), MINIBOSS_POOL is the lord-tier catalogue. Composition sums to 25
## per SV-190-B. BOSS_HP / BOSS_ATK give the 3 lord-tier spawns boss-tier
## stats so they're obvious on screen (Jestiny's own 10,000 HP is separate).
const BITS_SUMMON_HOST := {
	"bandits":    15,
	"monsters":    7,
	"minibosses":  3,
}
const BITS_SUMMON_MONSTER_POOL := ["hewer", "cutthroat", "gravecaller",
	"scarrat", "lurker", "gloombat", "ashwight"]
const BITS_SUMMON_MINIBOSS_POOL := ["broodglut", "lastcuff", "leech"]
const BITS_SUMMON_MONSTER_HP := 55.0
const BITS_SUMMON_MONSTER_ATK := 7.0
const BITS_SUMMON_MINIBOSS_HP := 240.0
const BITS_SUMMON_MINIBOSS_ATK := 11.0
const BITS_SUMMON_MINIBOSS_SPEED := 3.2

## SV-181-A: Jestiny nemesis. Raid leader on the `bits_summon` paid raid
## (Summon the Host, bits tier 4, 7500 bits, 14-day global cooldown).
## Launch-night scope: she spawns, chats, and rotates through four abilities
## (Red Luck, Fool's Step, Bomb, Cards) with flat damage / stat-flag effects.
## POST-LAUNCH (SV-182+): real bomb arc projectile + 1.5s fuse + spark
## particles, straight-line card-fan projectile, hero-move-speed hookup for
## Fool's Step, Last Bell / Mirth's Mending / Hollow Mirth / Bell-Blind.
## SV-184: body is the real jestiny.glb (ComfyUI Pixal3D & TRELLIS.2 pipeline,
## decimated 700K->28K faces, 1024 PBR textures, 2.4 MB). Static mesh - Monster
## gives it the procedural step-and-rock gait when no AnimationPlayer is found.
## See assets/characters/pantheon/README.md for the full generation pipeline.
const JESTINY_KEY := "jestiny"
const JESTINY_NAME := "Jestiny"
const JESTINY_BODY := "jestiny"              # SV-184: was JESTINY_PLACEHOLDER_BODY = "broodglut"
## SV-210-I: boss scaling. Mr E on retest: "1 hero + ~9 townsfolk killed a
## tier-4 premium boss in 300s" - unacceptable for a $75-bits event. New
## base HP 50k, +10k per active HeroBody at spawn, x (1 + 0.3 * town_lvl)
## afterwards. Attack damage x2.5, signature abilities x2 so her moves
## actually matter. Target: 8-15 minute fight against 1-3 heroes at L1.
const JESTINY_BASE_HP := 50_000.0
const JESTINY_HP_PER_HERO := 10_000.0
## SV-210-I: kept as a fallback for any legacy site that still reads it;
## _jestiny_spawn computes the real HP at spawn time and overrides.
const JESTINY_HP := JESTINY_BASE_HP           # legacy constant - overridden per-spawn
const JESTINY_ATK := 30.0                     # SV-210-I: 2.5x (was 12.0 = 2x bandit)
const JESTINY_SPEED := 3.5
const JESTINY_SWING := 2.8                   # slower melee than normal 1.1 - specials carry damage
const JESTINY_SPECIAL_GAP := 2.5             # min seconds between any two specials
## SV-210-B: tick-rate-independent per-ability floor so a frame spike
## can't let her fire 6 abilities in 3 seconds. Checked against _clock in
## _tick_jestiny before any ability fires; updated on each ability fire.
const JESTINY_MIN_ABILITY_GAP := 2.5
const JESTINY_BOMB_DMG := 44.0               # SV-210-I: 2x (was 22)
const JESTINY_BOMB_RADIUS := 4.5
const JESTINY_BOMB_CD := 4.0
const JESTINY_CARD_DMG := 11.0               # SV-210-I: 2x (was 5.5)
const JESTINY_CARDS_PER_FAN := 3
const JESTINY_CARD_CD := 2.2
const JESTINY_BUFF_RADIUS := 8.0
const JESTINY_DEBUFF_RADIUS := 8.0
const JESTINY_RED_LUCK_MIN_ALLIES := 2       # SV-183-A: was 3 - gate never opened with only 2 bandits (the other allies are Jestiny herself)
const JESTINY_RED_LUCK_MULT := 1.3           # +30% allies' atk
const JESTINY_RED_LUCK_DUR := 10.0
const JESTINY_RED_LUCK_CD := 25.0
const JESTINY_FOOLS_STEP_DMG := 8.0          # SV-210-I: 2x (was 4)
const JESTINY_FOOLS_STEP_DUR := 6.0          # SV-182: hero-speed hookup; today only a timestamp
const JESTINY_FOOLS_STEP_CD := 20.0
## SV-210-B: last ability fire timestamp (in _clock seconds). Latched in
## _tick_jestiny's ability selection block whenever any ability (red_luck,
## fools_step, bomb, cards) fires. Reset on raid end.
var _jestiny_last_ability_t := -99.0
## SV-210-A: bits_summon active edge detector. On rising edge
## (_bits_summon_active flips false -> true) _process forces a one-shot
## cull pass so SV-208 cull doesn't have to wait up to CULL_EVERY ticks
## at the per-frame 2-3 fps that Jestiny spawn used to drop us to. On
## falling edge, every culled raider is re-enabled.
var _was_bits_summon_active := false

var _clock := 0.0                            # SV-181-A: absolute seconds since raids.gd loaded
var _jestiny_present := false                # one Jestiny can be out at a time; tracks for post-raid lines

## SV-190-D: 10-minute floor on bits_summon raids. Jestiny's Host should
## not be driven off in under 10 min of real combat - a $75 raid earns a
## sustained fight. While _bits_summon_active is true and the host thins,
## we drop in reinforcement waves until the clock expires. A town loss
## (breach state) is not blocked; only the VICTORY-end is time-floored.
const MIN_RAID_DURATION := 600.0             # 10 minutes of real fight (normal raids)
# SV-204-10: bits_summon raids get a shorter floor - 5 min, not 10. A 25-raider
# Host under the SV-204-3 level scaling resolves in 4-7 min on live verify, and
# forcing a 10-min floor on a cleared field leads to idle reinforcements cycling
# nothing useful. Normal raids keep the 10-min floor; bits_summon uses this.
const MIN_RAID_DURATION_BITS_SUMMON := 300.0
## FX-17 #8: the host-summon is a long fight (10-15 real min). If the host still stands when this runs out it
## ESCAPES and the town pays: a number of buildings burn (tier-scaled), then the usual loss path runs.
const HOST_SUMMON_TIMER := 720.0
const BITS_SUMMON_REINFORCE_FLOOR := 10      # if raiders drop below this, send another wave
const BITS_SUMMON_REINFORCE_GAP := 25.0      # min seconds between reinforcement waves
var _bits_summon_active := false
var _bits_summon_started_at := 0.0
var _bits_summon_reinforce_cd := 0.0
# SV-204-11: raid outcome, set in _on_raid_end before rewards dispatch.
# "" (idle) / "VICTORY" / "TOWN_WIPE" / "TIMEOUT_DRAW" (treated as victory for
# dispatch purposes - the Host rode home but the town stands). Read by
# twitch_eventsub.gd when it fires the staged tier 1-3 rewards.
var _raid_outcome := ""
# SV-204-10: pending tier-4 reward context. Set by twitch_eventsub.gd at the
# tier-4 dispatch moment; drained by _dispatch_staged_rewards() when the raid
# wraps. Holds {uid, bits, buyer, who} - enough to re-run the tier 1-3 arms
# with the right viewer context.
var _pending_bits_summon_rewards: Dictionary = {}
# SV-205-E: set by town.gd's wipe detector so on_jestiny_loss fires exactly
# once per raid. Cleared when a new bits_summon raid starts.
var _wipe_fired := false
# SV-205-M: bits_summon raid hard cap. When elapsed exceeds
# MIN_RAID_DURATION_BITS_SUMMON and 3+ reinforce waves have fired, we arm a
# 60-second force-end timer. On timeout, we call victory or on_jestiny_loss
# depending on Jestiny HP.
var _bits_summon_reinforce_waves := 0
var _bits_summon_force_end_at := -1.0
# SV-205-G: delve/rally/muster need a single-source-of-truth test for
# whether a bits_summon raid is currently live in ANY form. Flag + raiders
# + _live together decide. Prevents the "6 delves started mid-raid" bug
# where _bits_summon_active briefly flipped off between reinforce waves.
func is_bits_summon_live() -> bool:
	if _bits_summon_active:
		return true
	if _jestiny_present:
		return true
	if _live and not raiders.is_empty():
		return true
	return false

## SV-190-F: Jestiny victory loot. Every chatter who posted within the
## raid window (tracked via h["last_seen_at"] in chatcmd.gd) earns a
## spoils drop when the Host falls. 3 items per viewer, 1 guaranteed
## epic. Gold value deposits into the viewer's per-viewer bank
## (System 25); the item name is logged to h["loot_log"] so !memorial /
## !chronicle can surface it. Mr E tunes the gold numbers after the
## first live run.
const JESTINY_VICTORY_LOOT := [
	# Epics (always at least one per active viewer)
	{"name": "Jestiny's Bone Die",     "rarity": "epic", "gold": 500},
	{"name": "Red Luck Coin",          "rarity": "epic", "gold": 450},
	{"name": "Bell of the Host",       "rarity": "epic", "gold": 500},
	{"name": "Jester's Curse Token",   "rarity": "epic", "gold": 400},
	{"name": "Harlequin's Veil Scrap", "rarity": "epic", "gold": 400},
	# Rares (two per active viewer)
	{"name": "Fool's Signet",          "rarity": "rare", "gold": 220},
	{"name": "Cracked Carnival Mask",  "rarity": "rare", "gold": 200},
	{"name": "Bandit's Jingle Spur",   "rarity": "rare", "gold": 180},
	{"name": "Painted Sawdust Pouch",  "rarity": "rare", "gold": 200},
	{"name": "Mocking Laugh (bottled)", "rarity": "rare", "gold": 200},
	{"name": "Red-silk Cuff",          "rarity": "rare", "gold": 180},
]
const JESTINY_VICTORY_BASE_GOLD := 200         # bonus gold to every active viewer regardless of item
const JESTINY_VICTORY_ITEMS_PER_VIEWER := 3    # 1 epic + 2 rares

## SV-191-Q: unique drops for the first hit and the killing blow.
const JESTINY_FIRST_HIT_LOOT := {"name": "Jester's Cracked Mirror", "rarity": "epic", "gold": 600}
const JESTINY_KILLING_BLOW_LOOT := {"name": "Red-silk Shroud of the Fallen Host", "rarity": "epic", "gold": 800}

## SV-191-E: miniboss visual differentiation in the bits_summon Host. 1.5x the
## chibi scale so the viewer reads the hierarchy at once - bandit, miniboss, BOSS.
const BITS_SUMMON_MINIBOSS_SCALE := 1.5

## SV-191-F: smart chat variation. Each special picks a flavor line at random so
## the 10-min fight does not read as the same four lines on repeat. The dedupe-
## within-30s guard still applies but now almost never catches twice from the
## same pool. One %d substitution per line (the hit count, matching the old call).
const JESTINY_BOMB_FLAVORS := [
	"Jestiny's bomb bursts - %d caught in the blast.",
	"A powder-pouch explodes in Jestiny's grip - %d burned.",
	"Red smoke blooms from a thrown bomb - %d stagger.",
	"Jestiny lobs a cracker; %d hit the ground hard.",
	"The jest ignites - %d scorched.",
	"A fuse hisses, then roars - %d folded by the flash.",
]
const JESTINY_CARD_FLAVORS := [
	"Jestiny fans three playing cards - %d struck.",
	"Painted edges fly from Jestiny's hand - %d bleed.",
	"Three cards cut the air; %d take the mark.",
	"A trio of jesters spins toward the line - %d catch steel.",
	"Jestiny flicks the fan - three cards, %d marked.",
]
const JESTINY_RED_LUCK_FLAVORS := [
	"Jestiny raises a red luck - %d allies swing wilder.",
	"A crimson sign blazes above Jestiny - %d of the Host go savage.",
	"Jestiny calls red fortune down - %d allies find their feet.",
	"The sign of red luck lifts - %d allies redden with it.",
]
const JESTINY_FOOLS_STEP_FLAVORS := [
	"Jestiny whispers 'fool's step' - %d heroes stagger.",
	"A hush falls - %d heroes lose the ground.",
	"The jest finds their footing - %d heroes reel.",
	"Jestiny slips sideways through a laugh - %d catch the step.",
]

## SV-191-K: Jestiny's mid-fight dialogue pools. Fired through _jestiny_announce
## so viewers see her speaking in BellmireBro chat and the town feed. One pool
## per trigger; pick-random per event.
const JESTINY_TAUNT_ON_SPAWN := [
	"Jestiny: Who called me? Oh, you.",
	"Jestiny: The bells ring red. I came.",
	"Jestiny: A jest demands an audience.",
	"Jestiny: Bellmire. How kind of you to open the gate.",
]
const JESTINY_TAUNT_ON_HERO_DEATH := [
	"Jestiny: Another jest.",
	"Jestiny: The gate thins.",
	"Jestiny: One less fool.",
	"Jestiny: Red laughter, well-earned.",
]
const JESTINY_TAUNT_ON_MINIBOSS_DEATH := [
	"Jestiny: My Host feels that.",
	"Jestiny: A good blow. Try another.",
	"Jestiny: Red grief. Mine for now.",
]
const JESTINY_TAUNT_ON_PHASE2 := [
	"Jestiny: The bells quicken.",
	"Jestiny: Faster. Harder. Redder.",
]
const JESTINY_TAUNT_ON_PHASE3 := [
	"Jestiny: The Bells of Last Hour toll.",
	"Jestiny: A good jest ends badly.",
	"Jestiny: Red laughter, from me to you.",
]

## SV-191-R / SV-191-S: phase gates. Latched once each so a hero healing back
## above a threshold does not re-trigger the phase line or re-boost cadence.
const JESTINY_PHASE2_HP_FRAC := 0.50
const JESTINY_PHASE3_HP_FRAC := 0.25
const JESTINY_PHASE2_CADENCE_MULT := 1.0 / 1.3
const JESTINY_PHASE3_CADENCE_MULT := 1.0 / 1.6

## SV-191-G: Jestiny AI targeting. When no defender is close, she wanders to
## the nearest standing building and wrecks it; on arrival she fires one
## _wreck_a_building() at her position, then picks the next nearest. The
## pathfind uses town.keep_walkable + a straight-line step (reuses raids.gd's
## _step helper); dungeon-grade pathfinding would be overkill for a boss that
## ignores doors anyway (she's thematically at the gate).
const JESTINY_TARGET_ARRIVE := 3.5           # m from the building before the wreck fires
const JESTINY_TARGET_RETHINK := 7.0          # s between re-picks if nothing is reached
const JESTINY_WRECK_CD := 9.0                # s between wrecks she personally fires

## SV-191-N / SV-191-O: audio paths. Files land in assets/audio/jestiny/ once the
## audio pipeline (Suno + mastering) wraps. Launching with the files absent is
## safe: AudioStreamPlayer3D.play() with a null stream is a no-op. The names
## match what the pipeline writes.
const JESTINY_BELL_AUDIO := "res://assets/audio/jestiny/jestiny_bell.wav"
const JESTINY_LAUGH_AUDIO := "res://assets/audio/jestiny/jestiny_laugh.wav"
# SV-204-11: the dedicated loss-laugh wav never landed (the audio pipeline wrote
# jestiny_laugh.wav + jestiny_victory_laugh[_1..6].wav, no _loss_laugh). Point
# at jestiny_laugh.wav as a stand-in so the loss cinematic has audio instead of
# silence; a future pass can swap in a bespoke loss stinger.
const JESTINY_LOSS_LAUGH_AUDIO := "res://assets/audio/jestiny/jestiny_laugh.wav"
const JESTINY_BELL_DB := -4.0
const JESTINY_LAUGH_DB := -6.0
const JESTINY_AUDIO_MAX_DIST := 90.0         # m; positional 3D audio

## SV-191-P / SV-191-Q: per-raid damage tracking. Keys are viewer uids (login).
## Reset on each bits_summon_started; summarized at _distribute_jestiny_loot.
var _bits_summon_dmg_by_uid: Dictionary = {}    # uid -> total dmg dealt to Jestiny this raid
var _bits_summon_kills_by_uid: Dictionary = {}  # uid -> raiders killed this raid
var _bits_summon_first_hit_uid: String = ""     # first viewer to hurt Jestiny
var _bits_summon_killing_blow_uid: String = ""  # fatal-hit viewer
var _bits_summon_banner_credit: String = ""     # @display name of the buyer for SV-191-L banner
var _jestiny_phase := 1                         # SV-191-R/S: 1 (>50% hp), 2 (50%), 3 (<=25%)
var _jestiny_wreck_cd := 0.0                    # SV-191-G: cooldown between her personal wrecks
var _jestiny_target_building = null              # Dictionary plot she is walking at
var _jestiny_target_rethink_t := 0.0            # SV-191-G: s remaining before re-pick

var town: Node3D
var economy: Economy
var raids := 0
## D19b (for the hub's "Raids turned back" pill): every attack driven off, counted
## and kept across streams in user://town_stats.json (saved only when the game
## persists, so tests never touch it).
const STATS_FILE := "user://town_stats.json"
var raids_turned := 0
var _stats_loaded := false
var _raid_t := randf_range(110.0, 190.0) if OS.get_environment("JESTS_RAID_T") == "" else float(OS.get_environment("JESTS_RAID_T"))
## Mr E 16 Dec: a raid is called ahead - the lookout (or a scout come in from the road) gives the town this long
const RAID_WARN_S := 40.0
var _warned := false
var _next_src := ""
var _pre_spawn := Vector3.ZERO
var _breach := 0.0
var _rebuild_t := 22.0
var _live := false
const RAID_TIMER := 360.0           # FX-17: game-world 2-3 h ~ 5-7 real min; a raid that outlasts it loots the town and melts away
var _raid_t0 := 0.0
var _raid_expired := false
var raiders: Array = []          # {node, hp, max, atk, ac, to_hit, speed, name, target, swing, kind}
## SV-207-B: per-instance dedup for the [RAIDER-TARGET] print so we see one
## line per raider (not per tick), and only during a bits_summon raid.
var _raider_target_logged: Dictionary = {}

## SV-208-B: detect laptop GPU at _ready so we can cap wave size and cull
## far raiders aggressively. Mr E on retest at `a4e5b1931`: physics ate
## 238.7 ms/tick when Jestiny spawned, log line 349. RTX 2060 (jestai) is
## the target device; keep normal capacity on anything bigger.
static var IS_LAPTOP_GPU := false
static var _gpu_logged := false

## SV-208-B: raider target bind is now cached. After the first bind, the
## nearest-defender fallback only re-runs when (a) target died, (b) the
## retarget timer expires (3-5 s jittered per raider), or (c) the raider is
## within 5 m of its target. Prevents the O(raiders x defenders) search on
## every physics tick. Cache lives on the raider dict as "retarget_t".

## SV-208-B: the nearest-defender fallback is throttled to 4 raiders per
## tick via a round-robin index. Every targetless raider still gets a
## chance within one second (25 raiders / 4 per tick ~ 6 ticks ~ 100 ms).
var _fallback_search_i := 0
const FALLBACK_SEARCHES_PER_TICK := 4

## SV-208-B: cull far raiders. Every CULL_EVERY ticks, raiders further than
## CULL_DIST_M from the active camera are made invisible and their physics
## process disabled. Re-enabled when they come back within range. Saves
## draw + physics on raiders the viewer can't see behind buildings.
var _cull_tick := 0
## SV-208-B / SV-210-A: cull cadence. Default 15 ticks (~0.25 s). SV-210-A
## tightens to 8 ticks (~0.13 s) while bits_summon is live, so the cull
## re-converges faster after Jestiny-spawn shock than the default cadence
## could. CULL_EVERY_ACTIVE picks that up at rising-edge in _process.
const CULL_EVERY := 15                    # default: every 15 _process ticks (~0.25 s)
const CULL_EVERY_ACTIVE := 8              # SV-210-A: tighter during bits_summon
const CULL_DIST_M := 80.0                 # beyond this: skip physics + hide
var _fighters := {}              # defender node -> {hp, max, atk, ac, to_hit, speed, target, swing, post, yaw, stay}
var ruins: Array = []            # {node, pos, debris}
var _slow := 0.0
var force_level := -1            # test hook
var breached := false            # raiders are inside the walls

func _level() -> int:
	return force_level if force_level > 0 else economy.town_level

func _say(line: String) -> void:
	# FX-25 followup: ring the Chronicle entry chime like chronicle_line does,
	# so raid narration sounds as weighty as town growth / E3PO lines. SFX is
	# throttled 1s inside AudioBank so burst raid lines won't spam.
	Bank.play_chronicle_entry()
	(town.get("feed") as Array).append(line)
	if town.has_method("tag_feed"):
		town.call("tag_feed", "raid")       # D60
	print("FEED ", line)

## ------------------------------------------------------------------ raid
## FX-17: the clock ran out with raiders still standing. Tier-scaled share of the treasury and of every good in the
## stores is carried off and recorded in economy.stolen (the Dark Guild sells it back); then the raiders disappear.
func _raid_expire() -> void:
	if economy == null:
		return
	_raid_expired = true
	var frac := clampf(0.08 + 0.03 * float(_level()), 0.08, 0.30)
	var g := int(float(economy.treasury) * frac)
	economy.treasury -= g
	economy.stolen["gold"] = int(economy.stolen.get("gold", 0)) + g
	var goods: Dictionary = economy.stolen["goods"]
	var parts: Array = []
	for k in economy.stock.keys():
		var take := floorf(float(economy.stock[k]) * frac)
		if take >= 1.0:
			economy.stock[k] = float(economy.stock[k]) - take
			goods[k] = float(goods.get(k, 0.0)) + take
			parts.append("%d %s" % [int(take), String(k)])
	print("[RAID-EXPIRE] looted gold=", g, " goods=", parts, " frac=", frac)
	_say("Time runs out. The raiders strip the town of %d gold%s and vanish." % [g, (", " + ", ".join(parts)) if not parts.is_empty() else ""])
	_vanish_raiders()

func _host_escape() -> void:
	var n := clampi(2 + _level() / 2, 2, 6)
	print("[HOST-ESCAPE] timer=", HOST_SUMMON_TIMER, " buildings_burned=", n, " level=", _level())
	_say("The host slips the town's grasp and torches Bellmire as it goes.")
	for i in n:
		_wreck_a_building(true)
	_vanish_raiders()
	on_jestiny_loss()

## FX-17: raiders that leave by timer disappear (nodes freed), not just dropped from the list.
func _vanish_raiders() -> void:
	for r in raiders:
		if r is Dictionary and is_instance_valid(r.get("node")):
			(r["node"] as Node).queue_free()
	raiders.clear()

## FX-26: what the Events tab may say about the raid in flight (the private timers stay private).
## `left` is seconds until the FX-17 expiry; the host-summoned Jestiny keeps her own, longer clock.
func current_raid_summary() -> Dictionary:
	if not _live:
		return {"active": false}
	var jest := _bits_summon_active or _jestiny_present
	var name_ := "Jestiny the Raider-Queen attacks" if jest else "Raid at the gates"
	var left := -1 if jest else maxi(0, int(RAID_TIMER - (_clock - _raid_t0)))
	return {"active": true, "name": name_, "phase": ("phase %d" % _jestiny_phase) if jest else "assault", "boss_name": "Jestiny" if jest else "", "left": maxi(left, 0), "raiders": raiders.size()}

func raid(source := "") -> void:
	# SV-177 e8 (11 Dec): log every call, and let a paid 'bits_summon' bypass
	# the market-town level gate - viewers paid 1000+ bits for the host, it fires.
	print("[RAIDS] raid('", source, "') level=", _level(), " gate=", RAIDS_FROM_LEVEL)
	if source != "bits_summon" and _level() < RAIDS_FROM_LEVEL and OS.get_environment("JESTS_RAIDS_FORCE") == "":
		print("[RAIDS] skipped - town level ", _level(), " < ", RAIDS_FROM_LEVEL)
		return
	raids += 1
	# SV-212-B: non-Jestiny raid dressing. Jestiny raids get their own
	# banner + full ambience shift via _summon_banner / _set_raid_ambience.
	# Ordinary bandit raids (source != bits_summon) got no on-screen signal
	# at all before SV-212. Light banner + sky tint only (no fog) so viewers
	# see something is happening without us over-dressing a 2-8 raider push.
	if source != "bits_summon" and town != null and town.has_method("_nonjestiny_raid_start"):
		town.call("_nonjestiny_raid_start", source)
	# SV-181-A: `bits_summon` is Jestiny leading bandits in through the gate.
	# Standard raids still randomize dungeon-vs-road per 62/38 split.
	var from_dungeon: bool
	if source == "bits_summon":
		from_dungeon = false
	else:
		from_dungeon = randf() < 0.62 if source == "" else source == "scar"
	var day := economy.day
	var n: int = min(8, 2 + randi() % 3 + int(day / 3) + int(economy.renown / 12))
	# SV-190-B: paid 7500-bit Summon is the most expensive viewer action - floor
	# it at 25 raiders so Jestiny's Host actually looks like one. Jestiny (+1) +
	# 25 raiders = 26 total. Overrides the MAX 8 cap above - bits_summon is the
	# one source permitted to exceed it. (SV-183-B was 5; too small for $75.)
	if source == "bits_summon":
		n = 25
	# D9: initiative - d20 + DEX for the raiders and for the watch; the side
	# that wins swings first
	_init_raid = Dice.d20() + 1
	_init_watch = Dice.d20() + 2
	_big_said.clear()
	_charge_said = false
	var spawn: Vector3
	var sc: Dictionary = town.get("_scar_info")
	if from_dungeon and sc.has("mouth"):
		spawn = sc["mouth"] + (sc["fwd"] as Vector3) * 6.0
	else:
		from_dungeon = false
		var gw: Vector3 = town.call("_gate", -1.0)
		spawn = gw + Vector3(gw.x, 0, gw.z).normalized() * 40.0
		var _vl = town.get("valley")      # Mr E 15 Dec: raids start from a bandit camp, not thin air
		if _vl != null and _vl.has_method("raid_spawn"):
			var _cs: Vector3 = _pre_spawn if _pre_spawn != Vector3.ZERO else _vl.call("raid_spawn")
			_pre_spawn = Vector3.ZERO
			if _cs != Vector3.ZERO:
				spawn = _cs
	# SV-190-C: for bits_summon, build the Host as a shuffled mix (15 bandits +
	# 7 monsters + 3 mini-bosses). For every other raid source the original
	# single-body loop is unchanged.
	# SV-208-B: on a laptop GPU (2060-class), cap the host to 12 total (7/3/2)
	# so physics stays playable. Jestiny + 12 is still a boss fight; 25 was a
	# slideshow (physics 238 ms/tick on retest). Normal desktop GPUs keep 25.
	var _comp: Array = []
	if source == "bits_summon":
		var _bandits := int(BITS_SUMMON_HOST["bandits"])
		var _monsters := int(BITS_SUMMON_HOST["monsters"])
		var _minibosses := int(BITS_SUMMON_HOST["minibosses"])
		if IS_LAPTOP_GPU:
			_bandits = 7
			_monsters = 3
			_minibosses = 2
			print("[RAIDS] bits_summon host capped for laptop GPU: ", _bandits, "/", _monsters, "/", _minibosses, " (was 15/7/3)")
		for _bi in range(_bandits):
			_comp.append(["bandit", ""])
		for _mi in range(_monsters):
			_comp.append(["monster", BITS_SUMMON_MONSTER_POOL[randi() % BITS_SUMMON_MONSTER_POOL.size()]])
		for _bi2 in range(_minibosses):
			_comp.append(["miniboss", BITS_SUMMON_MINIBOSS_POOL[randi() % BITS_SUMMON_MINIBOSS_POOL.size()]])
		_comp.shuffle()
		n = _comp.size()
	# SV-204-3: level-aware raider stat multiplier for bits_summon.
	# bits_summon fires at any town level (SV-186 bypass), so an L1 town
	# faced 25 full-stat raiders + miniboss HP on live verify and every
	# hero died in the opening 30 s. Scale raider HP/atk by 0.5 + 0.17*L:
	# L1 -> 0.67x, L2 -> 0.84x, L3 -> 1.00x, L4+ -> capped at 1.3x.
	var _sv204_mult := 1.0
	if source == "bits_summon":
		_sv204_mult = clampf(0.5 + 0.17 * float(_level()), 0.5, 1.3)
	# round four: eight bodies built in one frame was a 110-130 ms hitch - one a frame on screen.
	# (headless keeps the old all-at-once: the raid tests count them straight away)
	var stagger := source != "bits_summon" and DisplayServer.get_name() != "headless"
	for i in range(n):
		if stagger and i > 0:
			await get_tree().process_frame
		var at := spawn + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		at.y = float(town.call("height_at", at.x, at.z))
		var node: Node3D
		var nm := "Raider"
		var r_hp := 30.0
		var r_atk := 5.5
		var r_spd := 4.0
		var r_kind := "monster" if from_dungeon else "bandit"
		var want: String = ""
		if source == "bits_summon":
			var pair: Array = _comp[i]
			want = String(pair[0])
			if want == "bandit":
				var b := Townsfolk.new()
				b.role = "bandit"
				b.model = "Rogue_Hooded.glb"
				b.tint = Color(0.45, 0.36, 0.40)
				b.person_name = "Bandit"
				b.town = town
				b.stay = true
				node = b
				nm = "a bandit"
				r_kind = "bandit"
			else:
				var slug := String(pair[1])
				var m2 := Monster.new()
				m2.def = Bestiary.make(slug)
				if m2.def.is_empty():
					print("[RAIDS] bits_summon: Bestiary.make('%s') empty - falling back to bandit" % slug)
					m2.free()
					var b2 := Townsfolk.new()
					b2.role = "bandit"
					b2.model = "Rogue_Hooded.glb"
					b2.tint = Color(0.45, 0.36, 0.40)
					b2.person_name = "Bandit"
					b2.town = town
					b2.stay = true
					node = b2
					nm = "a bandit"
					r_kind = "bandit"
				else:
					m2.state = Monster.S.IDLE
					m2.ground_fn = Callable(town, "height_at")
					if want == "miniboss":
						r_hp = BITS_SUMMON_MINIBOSS_HP
						r_atk = BITS_SUMMON_MINIBOSS_ATK
						r_spd = BITS_SUMMON_MINIBOSS_SPEED
						r_kind = "miniboss"
					else:
						r_hp = BITS_SUMMON_MONSTER_HP
						r_atk = BITS_SUMMON_MONSTER_ATK
						r_spd = 4.0
						r_kind = "monster"
					# SV-204-3: apply the level-aware multiplier.
					r_hp *= _sv204_mult
					r_atk *= _sv204_mult
					m2.max_hp = r_hp
					m2.hp = r_hp
					node = m2
					nm = String(m2.def.get("name", "raider"))
		elif from_dungeon:
			var m := Monster.new()
			m.def = Bestiary.make(SKELETONS[randi() % SKELETONS.size()])
			m.state = Monster.S.IDLE
			m.ground_fn = Callable(town, "height_at")
			m.max_hp = 30.0
			m.hp = 30.0
			node = m
			nm = String(m.def.get("name", "raider"))
		else:
			var b := Townsfolk.new()
			b.role = "bandit"
			b.model = "Rogue_Hooded.glb"
			b.tint = Color(0.45, 0.36, 0.40)
			b.person_name = "Bandit"
			b.town = town
			b.stay = true
			node = b
			nm = "a bandit"
		node.position = at
		town.add_child(node)
		# SV-191-E: miniboss visual differentiation. 1.5x the chibi scale so the
		# viewer reads the hierarchy at once - bandit < miniboss < Jestiny(4x).
		if r_kind == "miniboss":
			node.scale = node.scale * BITS_SUMMON_MINIBOSS_SCALE
		# SV-204-3: apply level multiplier to the bandit/dungeon default stats
		# too. The miniboss / monster arms above already applied it inside
		# their branch; bandits (bits_summon) still use the top-of-loop defaults.
		if source == "bits_summon" and r_kind == "bandit":
			r_hp *= _sv204_mult
			r_atk *= _sv204_mult
		raiders.append({"node": node, "hp": r_hp, "max": r_hp, "atk": r_atk, "ac": 10, "to_hit": 2,
						"dice": [1, 6], "dmod": 2, "dex": 1, "con": 1,
						"speed": r_spd, "name": nm, "target": null, "swing": _first_swing(true),
						"kind": r_kind})
	# SV-181-A: Jestiny leads the Host in on a bits_summon raid. She spawns
	# a step behind the bandit line and gets her own pre-raid chat line via
	# announce() on TwitchEventSub. Only one Jestiny out at a time (the
	# 14-day cooldown in twitch_eventsub.gd enforces this upstream too).
	if source == "bits_summon" and not _jestiny_present:
		var jat := spawn + Vector3(0.0, 0.0, -2.5)
		jat.y = float(town.call("height_at", jat.x, jat.z))
		var jr := _spawn_jestiny(jat)
		if not jr.is_empty():
			raiders.append(jr)
			_jestiny_present = true
			_jestiny_announce("Jestiny steps out of the laughter. The bells ring red.")
			# SV-182-E: Spotlight pins its non-director panes to raid subjects
			# until bits_summon_ended fires (raid wraps). Paid moments during
			# the override queue (Spotlight.put) and pop when it's over.
			bits_summon_started.emit()
			# SV-190-D: start the 10-min floor clock.
			_bits_summon_active = true
			_bits_summon_started_at = _clock
			_bits_summon_reinforce_cd = BITS_SUMMON_REINFORCE_GAP
			# SV-191-Q: reset per-raid damage tracking ahead of the first hit.
			_bits_summon_dmg_by_uid.clear()
			_bits_summon_kills_by_uid.clear()
			_bits_summon_first_hit_uid = ""
			_bits_summon_killing_blow_uid = ""
			# SV-191-R/S: reset phase gates so each raid reopens phase 1->2->3.
			_jestiny_phase = 1
			_jestiny_wreck_cd = 0.0
			_jestiny_target_building = null
			_jestiny_target_rethink_t = 0.0
			# SV-191-I: ominous raid ambience (red sky + fog + dim sun). town.gd
			# sets the shift when _set_raid_ambience is present, otherwise
			# this is a no-op and the sky stays normal.
			if town.has_method("_set_raid_ambience"):
				town.call("_set_raid_ambience", true)
			# SV-191-L: persistent summon-credit banner. town.gd creates the UI
			# if _set_summon_banner is present; otherwise the chat line below
			# still fires, so viewers see the credit.
			if _bits_summon_banner_credit != "" and town.has_method("_set_summon_banner"):
				town.call("_set_summon_banner", _bits_summon_banner_credit)
			# SV-191-M: raid HUD overlay (Jestiny HP bar + host count + defenders
			# + elapsed). town.gd creates the overlay when _show_raid_hud is
			# present; silent no-op otherwise.
			if town.has_method("_show_raid_hud"):
				town.call("_show_raid_hud", true)
			# SV-191-Y: villager panic flee. town.gd routes bystanders into
			# buildings when _raid_panic is present.
			if town.has_method("_raid_panic"):
				town.call("_raid_panic", true)
			# SV-204-3 (option a): raider HP/atk already scaled by _sv204_mult
			# above based on town level - at L1 that's 0.67x, which brings a
			# 7500-bit Host within reach of green heroes.
			# SV-205-H: abort any in-progress rally so defenders focus on the Host.
			var _rally_node = town.get("rally") if town else null
			if _rally_node != null and _rally_node.has_method("abort_active_rally"):
				_rally_node.call("abort_active_rally", "bits_summon took priority")
			# SV-205-E/M: reset the per-raid detector flags and force-end timer.
			_wipe_fired = false
			_bits_summon_reinforce_waves = 0
			_bits_summon_force_end_at = -1.0
			# SV-190-E: queue Jestiny's intro beat on the director. 5s hold
			# above everything (pri 115) before combat cuts resume. Uses
			# town.director() per the SV-181-B lookup helper - the
			# AutoDirector lives under RtsCamera, not directly under town.
			# SV-191-B: debug line prints why intro add_cut fails (director
			# missing, add_cut missing, or no SV-190-E key) so the next cycle
			# can trace the no-fire case Mr E hit on live verify.
			var _dir_resolved = null
			if town.has_method("director"):
				_dir_resolved = town.call("director")
			if _dir_resolved and _dir_resolved.has_method("add_cut"):
				_dir_resolved.call("add_cut", "jestiny_intro", jat, "jestiny spawn")
				print("[RAIDS] jestiny_intro add_cut ok  dir=", _dir_resolved, " at=", jat)
			else:
				print("[RAIDS] jestiny_intro add_cut SKIPPED  has_dir_method=", town.has_method("director"),
					  "  dir=", _dir_resolved,
					  "  has_add_cut=", _dir_resolved.has_method("add_cut") if _dir_resolved else "no_dir")
	# S1: they announce themselves - a roar by kind at the spawn, a second voice
	# behind it (far from the camera Sfx.at keeps it quiet)
	_arrival_cry(spawn)
	if source == "bits_summon":
		_say("Jestiny rides at the head of a Host - %d bandits with her." % n)
	elif from_dungeon:
		_say("%d creatures boil out of the dungeon!" % n)
	else:
		_say("%d bandits are riding on the west road!" % n)
	_say("Initiative: the raiders %d, the watch %d - %s." % [_init_raid, _init_watch,
		"the raiders strike first" if _init_raid > _init_watch else "the watch is ready for them"])
	var riders := 0
	for p in town.get("people"):
		if is_instance_valid(p) and p is Cavalry and (p as Node3D).visible:
			riders += 1
	if riders > 0:
		_say("The mounted watch rides out to meet them - %d riders." % riders)

## S1: the war cry of a raider by kind - goblins screech, orcs and trolls roar,
## the scar's dead rattle, the west road's bandits yell
static func cry_of(r: Dictionary) -> String:
	var n := String(r.get("name", "")).to_lower()
	if String(r.get("kind", "")) == "bandit":
		return "male_attack_yell"
	for k in [["goblin", "goblin_screech"], ["orc", "orc_roar"], ["troll", "troll_roar"], ["skelet", "skeleton_rattle"],
			  ["bone", "skeleton_rattle"], ["zombie", "zombie_moan"], ["ghost", "ghost_wail"], ["wraith", "wraith_whisper"]]:
		if n.contains(String(k[0])):
			return String(k[1])
	return "troll_roar"
var arrival_cries: Array = []    # S1 test telemetry: the kinds cried at each raid

func _arrival_cry(spawn: Vector3) -> void:
	if raiders.is_empty():
		return
	var kinds: Array = []
	for r in raiders:
		var c := cry_of(r)
		if not kinds.has(c):
			kinds.append(c)
	arrival_cries.append(kinds)
	Sfx.at(String(kinds[0]), spawn + Vector3(0, 1.6, 0), 2.0)
	var second := String(kinds[kinds.size() - 1])
	var at2 := spawn + Vector3(randf_range(-4, 4), 1.6, randf_range(-4, 4))
	get_tree().create_timer(1.3, false).timeout.connect(func() -> void:
		Sfx.at(second, at2, 0.0))

## ------------------------------------------------------------- defenders
func _defenders() -> Array:
	var out: Array = []
	for p in town.get("people"):
		if not is_instance_valid(p) or not (p as Node3D).visible:
			continue
		# Mr E 15 Dec: nothing pulls a hero out of the dungeon. Delvers (floors are built far below the valley) are
		# not defenders; only heroes standing in the town are called to the square.
		if (p as Node3D).global_position.y < -100.0:
			continue
		var is_hero: bool = p is HeroBody
		var role := String((p as Townsfolk).role)
		if not is_hero and role != "guard" and role != "chief":
			continue
		if not is_hero and (p as Townsfolk).notable_title == "Commander of the Guards":
			# D37 v2: the Commander FIGHTS - but is never killed. He sits a raid out
			# only while recovering at the barracks (see _defender_falls / notables).
			var _nb = town.get("notables")
			if _nb != null and String(_nb.get("_e3po_state")) in ["withdrawn", "down", "carried"]:
				continue
		if String((p as Townsfolk).gear_role) == "lookout":
			continue          # the tower lookouts keep their towers
		if (p as Townsfolk).has_meta("scar_guard"):
			continue          # audit: a raid on the square emptied the post at the scar; that pair keeps the door
		if not _fighters.has(p):
			var st := {"target": null, "swing": _first_swing(false), "post": (p as Node3D).global_position,
					   "yaw": (p as Node3D).rotation.y, "stay": (p as Townsfolk).stay}
			# D8: a hero caught on an errand (the docks, the smithy, the scar road) keeps
			# where they were going, and walks on there after the raid
			if is_hero and String((p as HeroBody).errand) != "" and not (p as Townsfolk)._route.is_empty():
				st["dest"] = (p as Townsfolk)._route.back()
			if is_hero:
				var r: Roster = (p as HeroBody).roster      # viewers' roll or the town's own
				var h: Dictionary = r.get_hero((p as HeroBody).user_id)
				st.merge({"hp": r.max_hp(h), "max": r.max_hp(h), "atk": r.attack(h), "ac": r.armour_class(h),
						  "to_hit": r.attack_bonus(h), "speed": r.speed(h)})
				# D9: the hero's own weapon dice + the class's ability; "flat" keeps the
				# sheet's average blow (gear, class) on top of the dice
				var dice: Array = r.weapon_dice(h)
				var md := r.mod(h, String(Roster.CLASSES[String(h["class"])].get("primary", "str")))
				st.merge({"dice": dice, "dmod": md, "flat": r.attack(h) - Dice.mean(dice) - float(md),
						  "dex": r.mod(h, "dex"), "con": r.save_bonus(h, "con")})
				st["green"] = int(h.get("level", 1)) < GREEN_BELOW
				st["cls"] = String(h.get("class", ""))
			elif p is Cavalry:
				# D4: the mounted watch - horsed, harder to bring down, rides at them
				st.merge({"hp": 80.0, "max": 80.0, "atk": 13.0, "ac": 13, "to_hit": 4, "speed": 9.0,
						  "dice": [2, 8], "dmod": 4, "dex": 1, "con": 3})       # the lance
			elif (p as Townsfolk).notable_title == "Commander of the Guards":
				# D37 v2: E3PO leads from the front - tough and hard-hitting, but at
				# 0 hp he is dragged off to heal, never slain (_defender_falls).
				st.merge({"hp": 140.0, "max": 140.0, "atk": 16.0, "ac": 15, "to_hit": 6, "speed": 4.8,
						  "dice": [2, 8], "dmod": 5, "dex": 2, "con": 4})       # the Commander's blade
			elif role == "guard":
				st.merge({"hp": 64.0, "max": 64.0, "atk": 11.0, "ac": 10, "to_hit": 2, "speed": 4.4,
						  "dice": [2, 6], "dmod": 4, "dex": 0, "con": 2})       # the watch's longsword
			else:
				st.merge({"hp": 40.0, "max": 40.0, "atk": 6.0, "ac": 10, "to_hit": 2, "speed": 3.4,
						  "dice": [1, 8], "dmod": 2, "dex": 0, "con": 1})
			_fighters[p] = st
		out.append(p)
	return out

func _d20() -> int:
	return Dice.d20()

## D9: initiative decides who swings first - the winning side's first blow
## comes at once, the other side's a beat later
var _init_raid := 0
var _init_watch := 0
func _first_swing(raider: bool) -> float:
	var first := (_init_raid > _init_watch) == raider
	return randf_range(0.0, 0.3) if first else randf_range(0.6, 1.1)

## one swing, by the sheet (D9): d20 + to-hit vs AC - a 1 always misses, a 20
## always hits and rolls the dice twice; damage is the dice + modifier (+ flat).
## `dice` overrides the striker's own (a spell's). last_nat keeps the d20.
var last_nat := 0
func _strike(st: Dictionary, ac: int, dice = null) -> float:
	var d := Dice.d20()
	last_nat = d
	if d == 1 or (d != 20 and d + int(st.get("to_hit", 0)) < ac):
		return 0.0
	var dd: Array = dice if dice != null else st.get("dice", [1, 6])
	return Dice.damage(dd, float(st.get("dmod", 0)) + float(st.get("flat", 0.0)), d == 20)

## heroes' big rolls reach the Chronicle - once per hero per raid
var _big_said := {}
func _big(who: String, what: String) -> void:
	if _big_said.has(who):
		return
	_big_said[who] = true
	_say("%s %s" % [who, what])

func _flat(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()

## D1: raiders and defenders walked a straight line at their mark - through
## houses, stalls and the wall. Now they follow the town's navmesh (re-asked
## when the mark moves or every 0.7 s) and never step off walkable ground:
## raiders come in by the gates.
var _paths := {}

var _slot_at := -1
var _slot_n := 0
func _path_slot() -> bool:
	if Engine.get_process_frames() != _slot_at:
		_slot_at = Engine.get_process_frames()
		_slot_n = 0
	_slot_n += 1
	return _slot_n <= 2


func _step(n: Node3D, to: Vector3, spd: float, delta: float) -> void:
	var th = n.get("tow_hold")
	if th != null and float(th) > 0.0:
		return      # D90: a hauler takes up its cart's shafts (under a second) before it runs
	var goal := to
	var nv = town.get("nav")
	if nv != null and nv.ready_ok:
		var k := n.get_instance_id()
		var now := Time.get_ticks_msec()
		var c: Dictionary = _paths.get(k, {})
		# a route costs ~1.5 ms: a moving mark far off needs a new one only when it has moved
		# far for that distance, and never more than twice a second
		var moved := 0.0 if c.is_empty() else _flat(c["to"], to)
		# Round two: fighters take the plain walkable path (the street-keeping route is for strollers, and
		# asking it for every fighter at once froze the game for half a second), and two new paths a frame
		if (c.is_empty() or (moved > maxf(1.0, _flat(n.global_position, to) * 0.2) and now - int(c["t"]) > 800) \
				or now - int(c["t"]) > (4000 if moved <= 1.0 else 1500)) and _path_slot():
			var way: PackedVector3Array = nv.path(n.global_position, to)
			var list: Array = []
			for i in range(1, way.size()):
				list.append(way[i])
			c = {"to": to, "t": now, "pts": list}
			_paths[k] = c
		var pts: Array = c.get("pts", [])
		while pts.size() > 1 and _flat(pts[0], n.global_position) < 0.45:
			pts.remove_at(0)
		if not pts.is_empty():
			goal = pts[0]
	var d := Vector3(goal.x - n.global_position.x, 0, goal.z - n.global_position.z)
	if d.length() < 0.05:
		return
	# one mover at a time: whatever walk or pacing they had of their own is dropped, or the two
	# pull them back and forth (the chief and the watch jittering)
	if n is Townsfolk:
		if not (n as Townsfolk)._route.is_empty():
			(n as Townsfolk)._route = []
		(n as Townsfolk)._pace = []
	if n is Townsfolk:
		spd = Townsfolk.gait_speed(spd)
	var p := n.global_position + d.normalized() * minf(spd * delta, d.length())
	n.global_position = town.call("keep_walkable", p)
	n.rotation.y = atan2(d.x, d.z)

func _anim(n: Node3D, key: String) -> void:
	if n is Cavalry:
		(n as Cavalry).mounted(key)
	elif n is Monster:
		(n as Monster)._play({"walk": "walk", "run": "walk", "attack": "attack", "idle": "idle", "die": "die"}[key])
	elif n is Townsfolk:
		var ap: AnimationPlayer = (n as Townsfolk)._anim
		var nm: String = {"walk": "Walking_A", "run": "Running_A", "attack": "1H_Melee_Attack_Chop", "idle": "Idle", "die": "Death_A"}[key]
		# D17c: blows and falls vary - the watch's longsword cuts three ways
		# and thrusts, a barbarian's two hands chop and sweep; two ways to fall
		if key == "attack":
			var pool: Array = SWINGS_2H if String((n as Townsfolk).model).begins_with("Barbarian") and randf() < 0.5 else SWINGS
			nm = pool[randi() % pool.size()]
			swings[nm] = int(swings.get(nm, 0)) + 1
		elif key == "die" and randf() < 0.5:
			nm = "Death_B"
		Rig.play(ap, nm)

## D17c: a blow that does not drop a body still lands - it reels (Hit_A/B), and
## a guard sometimes takes it on the shield (Block_Hit); a swing that misses a
## guard is often a parry (Block). Monsters (the laptop's) flash and number
## themselves; the mounted watch sits it out in the saddle.
const SWINGS := ["1H_Melee_Attack_Chop", "1H_Melee_Attack_Slice_Diagonal",
	"1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Stab"]
const SWINGS_2H := ["2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice", "2H_Melee_Attack_Stab"]
var swings := {}
var reels := 0
var parries := 0

func _reel(n: Node3D, missed := false) -> void:
	if not is_instance_valid(n) or n is Cavalry or not (n is Townsfolk):
		return
	var ap: AnimationPlayer = (n as Townsfolk)._anim
	if ap == null:
		return
	var guard := String((n as Townsfolk).role) == "guard"
	if missed:
		if guard and randf() < 0.45:
			Rig.play(ap, "Block", 0.08)
			parries += 1
		return
	var k := "Hit_A" if randf() < 0.5 else "Hit_B"
	if guard and randf() < 0.3:
		k = "Block_Hit"
	Rig.play(ap, k, 0.08)
	reels += 1

## ---------------------------------------------------------------- tick
func _load_stats() -> void:
	_stats_loaded = true
	var j: Variant = SafeFile.read_json(STATS_FILE)
	if typeof(j) == TYPE_DICTIONARY:
		raids_turned = int((j as Dictionary).get("raids_turned", 0))

func _save_stats() -> void:
	if town == null or not bool(town.get("persist")):
		return
	SafeFile.write(STATS_FILE, JSON.stringify({"raids_turned": raids_turned}))

func _process(delta: float) -> void:
	if town == null or economy == null:
		return
	if not _stats_loaded:
		_load_stats()
	_clock += delta                             # SV-181-A: feeds Jestiny timers
	_raid_t -= delta
	if not _warned and _raid_t <= RAID_WARN_S and not _live and (_level() >= RAIDS_FROM_LEVEL or OS.get_environment("JESTS_RAIDS_FORCE") != ""):
		_warned = true
		_next_src = "scar" if randf() < 0.62 else "road"
		var _where := Vector3.ZERO
		var _sc: Dictionary = town.get("_scar_info")
		if _next_src == "scar" and _sc.has("mouth"):
			_where = _sc["mouth"]
		else:
			_next_src = "road"
			var _vl2 = town.get("valley")
			if _vl2 != null and _vl2.has_method("raid_spawn"):
				_pre_spawn = _vl2.call("raid_spawn")
				_where = _pre_spawn
		if _where == Vector3.ZERO:
			_next_src = ""
		elif town.has_method("raid_warning"):
			town.call("raid_warning", "raid" if _next_src == "road" else "scar", _where)
	if _raid_t <= 0.0:
		_raid_t = randf_range(110.0, 190.0)
		_warned = false
		raid(_next_src)
		_next_src = ""
		_pre_spawn = Vector3.ZERO
	_rebuild_t -= delta
	if _rebuild_t <= 0.0:
		_rebuild_t = 22.0
		_rebuild_pass()
	_tick_ruin_fires(delta)
	# SV-205-M: bits_summon hard-cap. Once the soft floor
	# (MIN_RAID_DURATION_BITS_SUMMON, 300 s) has elapsed and we've already
	# pushed 3+ reinforce waves, arm a 60 s force-end timer. On expiry we
	# end the raid - victory if Jestiny is dead, loss if she still stands.
	# Prevents the "raid runs 10+ minutes" case Mr E saw where reinforcements
	# kept raiders.size() > 0 and the natural raid-end never fired.
	if _bits_summon_active:
		var _bs_live := _clock - _bits_summon_started_at
		if _bs_live >= MIN_RAID_DURATION_BITS_SUMMON and _bits_summon_reinforce_waves >= 3 \
				and _bits_summon_force_end_at < 0.0:
			_bits_summon_force_end_at = _clock + 60.0
			print("[RAIDS] bits_summon force-end armed  at=", _bits_summon_force_end_at,
				  "  elapsed=", _bs_live, "  waves=", _bits_summon_reinforce_waves)
		if _bits_summon_force_end_at > 0.0 and _clock >= _bits_summon_force_end_at:
			print("[RAIDS] bits_summon force-end fired")
			# Decide victory vs loss by Jestiny's HP. Find her in raiders.
			var _jestiny_hp_pct := 0.0
			for _r in raiders:
				if _r is Dictionary and String(_r.get("name", "")) == "Jestiny":
					var _mx := float(_r.get("max", 1.0))
					_jestiny_hp_pct = float(_r.get("hp", 0.0)) / max(_mx, 1.0)
					break
			if _jestiny_hp_pct <= 0.0 or not _jestiny_present:
				# No live Jestiny - clear the field so the raiders.is_empty
				# branch below handles the victory end cleanly.
				raiders.clear()
			else:
				# She's still fighting - call the loss path and stop ticking.
				on_jestiny_loss()
				_bits_summon_force_end_at = -1.0
				return
			_bits_summon_force_end_at = -1.0
	# SV-190-D: on a bits_summon raid, defer the "driven off" end until the
	# 10-min floor has elapsed. While active we also drop reinforcement waves
	# so the fight stays live rather than idling - defenders still have targets.
	if _bits_summon_active and raiders.is_empty() and _live:
		var _bs_elapsed := _clock - _bits_summon_started_at
		# SV-204-10: bits_summon-specific floor (300 s), not the 600 s normal floor.
		if _bs_elapsed < MIN_RAID_DURATION_BITS_SUMMON:
			_bits_summon_reinforce(spawn_hint())
			return
		else:
			_bits_summon_active = false  # floor expired; natural end fires below
	if raiders.is_empty():
		if _live:
			_live = false
			_breach = 0.0
			breached = false
			_say("The raiders slip away into the dark, laden with the town's coin." if _raid_expired else "The attack is driven off. The gates hold.")
			raids_turned += 1
			if town != null and town.get("morality") != null and not _raid_expired:   # FX-6 G: heroes standing in town when the raid broke
				for _hb in get_tree().get_nodes_in_group("viewer_heroes"):
					if not bool(_hb.get("npc")) and String(_hb.get("user_id")) != "":
						town.morality.shift(String(_hb.get("user_id")), 1, "raid_defended")
			# SV-212-B: non-Jestiny raid end banner. Jestiny-side end banner
			# is handled below in the _jestiny_present branch; this fires
			# ONLY for ordinary bandit raids (no Jestiny), which Mr E had no
			# on-screen signal for before.
			if not _jestiny_present and town != null and town.has_method("_nonjestiny_raid_end"):
				town.call("_nonjestiny_raid_end", true)
			# SV-181-A: if Jestiny was present, mark her gone and fire the
			# town-wins post-raid line. The loss line is a TODO - detecting
			# a decisive town loss reliably is a post-launch cycle.
			if _jestiny_present:
				_jestiny_present = false
				# SV-204-11: tag outcome before firing anything. Elapsed vs
				# floor time decides TIMEOUT_DRAW (floor hit with raiders
				# cleared = technically a draw, but town is still standing
				# so dispatch it as a VICTORY for staging purposes).
				var _bs_el := _clock - _bits_summon_started_at
				_raid_outcome = "TIMEOUT_DRAW" if _bs_el >= MIN_RAID_DURATION_BITS_SUMMON else "VICTORY"
				_jestiny_announce("Jestiny withdraws. Her bells fade into the dark.")
				# SV-182-E: release the Spotlight 4-pane raid override so the
				# non-director panes resume their resting / rotation picks and
				# any queued paid moments pop into their lanes next tick.
				bits_summon_ended.emit()
				# SV-190-F: distribute spoils to every active chatter who
				# was in the raid window. Only on a Jestiny victory - loss
				# path (town wiped) never reaches this branch.
				_distribute_jestiny_loot()
				# SV-191-T: end-of-raid summary card. town.gd shows it for 15 s if
				# the helper is present; no-op otherwise.
				if town.has_method("_show_raid_summary"):
					town.call("_show_raid_summary", _jestiny_summary_dict("victory"))
				# SV-191-V: trophy monument on first victory. town.gd persists it
				# across sessions if the helper is present.
				if town.has_method("_add_jestiny_trophy"):
					town.call("_add_jestiny_trophy")
				# SV-191-W: "Survived the Host" chronicle entries for every
				# active chatter (victory outcome).
				_chronicle_survivors("drove off Jestiny's Host")
				# SV-204-10: dispatch the staged tier 1-3 rewards 3 s after
				# the summary card goes up, so the rewards cinematic doesn't
				# fight the raid's own closing beat for the camera slot.
				_schedule_staged_rewards(3.0)
			# SV-191-I/L/M/Y: lift the raid ambience, banner, HUD overlay, panic.
			if town.has_method("_set_raid_ambience"):
				town.call("_set_raid_ambience", false)
			if town.has_method("_set_summon_banner"):
				town.call("_set_summon_banner", "")
			if town.has_method("_show_raid_hud"):
				town.call("_show_raid_hud", false)
			if town.has_method("_raid_panic"):
				town.call("_raid_panic", false)
			_bits_summon_banner_credit = ""
			# SV-190-D: close the 10-min floor state too.
			_bits_summon_active = false
			# SV-207-B: reset the per-raider [RAIDER-TARGET] log dedup so
			# the next raid's prints fire fresh.
			_raider_target_logged.clear()
			# SV-208-B: reset the fallback search round-robin + cull state
			# so the next raid starts clean.
			_fallback_search_i = 0
			_cull_tick = 0
			# SV-210-B: reset the tick-rate-independent ability floor so
			# the next Jestiny spawn's first ability fires without delay.
			_jestiny_last_ability_t = -99.0
			# D63.6: a raid survived is a reason to celebrate (the town's FEST_GAP keeps it rare)
			if randf() < 0.5 and town != null and town.has_method("start_festival"):
				town.call_deferred("start_festival", "raid")
			_save_stats()
		_stand_down(delta)
		if _paths.size() > 400:
			_paths.clear()
		return
	if not _live:
		_raid_t0 = _clock
		_raid_expired = false
	_live = true
	# FX-17: timer expiry (normal raids; the host-summon keeps its own, longer clock)
	if not _bits_summon_active and not raiders.is_empty() and _clock - _raid_t0 > RAID_TIMER:
		_raid_expire()
	if _bits_summon_active and not raiders.is_empty() and _clock - _bits_summon_started_at > HOST_SUMMON_TIMER:
		_host_escape()
		return
	# SV-190-D: trickle reinforcements while the 10-min floor is active and the
	# host has thinned. Cooldown prevents spam; the big top-up fires from the
	# raiders.is_empty branch above when the host is fully cleared.
	if _bits_summon_active:
		_bits_summon_reinforce_cd -= delta
		var _bs_elapsed2 := _clock - _bits_summon_started_at
		# SV-204-10: bits_summon reinforcements run until the 5-min floor, not 10.
		if _bs_elapsed2 < MIN_RAID_DURATION_BITS_SUMMON and raiders.size() < BITS_SUMMON_REINFORCE_FLOOR and _bits_summon_reinforce_cd <= 0.0:
			_bits_summon_reinforce(spawn_hint())
			_bits_summon_reinforce_cd = BITS_SUMMON_REINFORCE_GAP
	var defs := _defenders()
	_tick_blessings(delta)
	_tick_jestiny(delta, defs)                  # SV-181-A: her rotation + Red Luck expiry
	_volley(delta)
	var centre: Vector3 = town.get("_market_pos")
	# breach: raiders inside the walls wreck the town
	var inside := 0
	for r in raiders:
		if _inside_walls((r["node"] as Node3D).global_position):
			inside += 1
	breached = inside > 0
	if inside > 0:
		_breach -= delta
		if _breach <= 0.0:
			_breach = randf_range(7.0, 13.0)
			_wreck_a_building()
	# targeting (the old _combat_pass, twice a second)
	_slow -= delta
	if _slow <= 0.0:
		_slow = 0.5
		_targets(defs)
		_flee()
	# health bars on everyone in the fight
	for rr in raiders:
		var rn: Node3D = rr["node"]
		HealthBar3D.on(rn, Spells.body_height(rn) + 0.25 if rn is Monster else 2.05, true).set_hp(float(rr["hp"]), float(rr["max"]), rr["target"] != null)
	for dd in defs:
		# SV-209-C: defense-in-depth. This loop runs before any _engage
		# call today so _defender_falls can't have erased dd from
		# _fighters yet - the guard is a noop now. Added unconditionally
		# so a future reorder that interleaves attacks doesn't reopen the
		# same hole that crashed raids.gd:1030 on SV-207 retest.
		if not _fighters.has(dd):
			continue
		var st0: Dictionary = _fighters[dd]
		HealthBar3D.on(dd, 2.05, false).set_hp(float(st0["hp"]), float(st0["max"]), st0["target"] != null)
	# defenders
	var hold_i := 0
	# D21b.3: only muster while the raiders' centre is still well out
	var cent_r := _raider_centroid()
	var musterers: Array = []
	if cent_r != Vector3.ZERO and _flat(cent_r, centre) > LINE_BREAK:
		for d2 in defs:
			# SV-209-C: defense-in-depth .has() guard.
			if not _fighters.has(d2):
				continue
			var st2: Dictionary = _fighters[d2]
			if st2.get("ko", false):
				continue
			if _musters(d2, st2):
				musterers.append(d2)
	for d in defs:
		# SV-209-C: defense-in-depth .has() guard.
		if not _fighters.has(d):
			continue
		var st: Dictionary = _fighters[d]
		if st.get("ko", false):
			continue
		var tg = st["target"]
		if tg == null or not raiders.has(tg):
			st["target"] = null
			if _hangs_back(st):
				_hold_square(d, st, centre, hold_i, delta)
				hold_i += 1
			continue
		var mi := musterers.find(d)
		if mi >= 0:
			_line_up(d, st, mi, musterers.size(), centre, cent_r, delta)
			continue
		(d as Townsfolk).stay = true
		_engage(d, st, tg, delta, true)
	# raiders
	# SV-208-B: cull far raiders every CULL_EVERY ticks. Beyond CULL_DIST_M
	# from the active camera (not just centre, which could be far from where
	# the viewer is looking), set the raider invisible and skip its physics
	# process. Re-enable when it closes to within CULL_DIST_M again. Big
	# win on Mr E's 2060 - log line 349 showed _physics=238.7ms with Jestiny
	# in the fight; raider count was 25 at spawn, and ~18 of them were
	# fanned out around the west gate / outer walls, well behind the camera.
	# SV-210-A: bits_summon rising / falling edge detection. On rising
	# edge (_bits_summon_active flipped false -> true since last tick),
	# force a one-shot cull pass across every raider so SV-208's 15-tick
	# cadence doesn't have to wait up to 3 s at the 2-3 fps that Jestiny
	# spawn used to drop us to. On falling edge, re-enable everything we
	# had culled - raiders no longer exist by then, but a pass is cheap
	# and defensive. Tighter active-cull cadence (CULL_EVERY_ACTIVE = 8)
	# is used while the raid is live so re-convergence after reinforce
	# waves is quicker too.
	_cull_tick += 1
	var _edge_rising := _bits_summon_active and not _was_bits_summon_active
	var _edge_falling := _was_bits_summon_active and not _bits_summon_active
	_was_bits_summon_active = _bits_summon_active
	var _cull_period := CULL_EVERY_ACTIVE if _bits_summon_active else CULL_EVERY
	var _do_cull := _edge_rising or _edge_falling or (_cull_tick >= _cull_period and _bits_summon_active)
	if _do_cull:
		_cull_tick = 0
		var _cam := get_viewport().get_camera_3d() if is_inside_tree() else null
		if _cam != null or _edge_falling:
			var _cam_p: Vector3 = _cam.global_position if _cam != null else Vector3.ZERO
			for _r in raiders:
				var _rn = _r.get("node")
				if not is_instance_valid(_rn):
					continue
				# SV-210-A: on falling edge, re-enable unconditionally so
				# no raider is left paused if the raid wraps while they
				# were still > 80 m away.
				if _edge_falling:
					if not (_rn as Node3D).visible:
						(_rn as Node3D).visible = true
						(_rn as Node3D).set_physics_process(true)
					continue
				var _rd := _flat((_rn as Node3D).global_position, _cam_p)
				var _far := _rd > CULL_DIST_M
				# SV-209-A: physics-off cull. Symmetric flip so re-enter
				# un-pauses cleanly.
				if _far and (_rn as Node3D).visible:
					(_rn as Node3D).visible = false
					(_rn as Node3D).set_physics_process(false)
				elif not _far and not (_rn as Node3D).visible:
					(_rn as Node3D).visible = true
					(_rn as Node3D).set_physics_process(true)
		if _edge_rising:
			print("[SV-210-A] rising-edge cull pass complete, active cadence tick=", CULL_EVERY_ACTIVE)
	# SV-208-B: per-tick throttle for the nearest-defender fallback. Only
	# FALLBACK_SEARCHES_PER_TICK raiders run the O(defenders) distance scan
	# each _process tick; the rest coast on their cached fallback_dest.
	var _fallbacks_this_tick := 0
	for r in raiders.duplicate():
		var n: Node3D = r["node"]
		var tg = r["target"]
		# SV-208-B: cached-retarget tick. Decrement retarget_t so periodic
		# re-binds still happen when the current target stops being a good
		# choice (walked out of 180m, standing still too long).
		if r.has("retarget_t"):
			r["retarget_t"] = maxf(0.0, float(r.get("retarget_t", 0.0)) - delta)
		# SV-208-A: _fighters.has(tg) ALREADY guarded this check before, but
		# tighten the drop condition so a bogus ko/hp lookup can't slip past
		# an is_instance_valid race.
		if tg != null:
			if not is_instance_valid(tg) or not _fighters.has(tg):
				r["target"] = null
				tg = null
			elif float(_fighters[tg].get("hp", 0.0)) <= 0.0:
				r["target"] = null
				tg = null
		if tg == null:
			# SV-207-B / SV-208-B: during a bits_summon raid, don't drift to
			# the town square when there's no target - walk to the NEAREST
			# live defender even if it's out of the 180 m _targets() radius
			# this tick.  Normal (small) raids still fall back to the
			# courtyard.  THROTTLE: only FALLBACK_SEARCHES_PER_TICK raiders
			# per tick run the search; the rest reuse their cached
			# fallback_dest and retarget 1.5-3 s later.
			var fallback := centre
			var _did_search := false
			if _bits_summon_active:
				var _may_search: bool = false
				if _fallbacks_this_tick < FALLBACK_SEARCHES_PER_TICK:
					if not r.has("fallback_dest") or float(r.get("retarget_t", 0.0)) <= 0.0:
						_may_search = true
				if _may_search:
					_fallbacks_this_tick += 1
					_did_search = true
					var nearest: Node3D = null
					var nd := 1.0e18
					for d in defs:
						# SV-208-A: _defender_falls() can erase `d` from
						# `_fighters` mid-tick (defender death during the
						# earlier _engage loop), after which `_fighters[d]`
						# throws "Invalid access to property or key" (raids
						# .gd:1030 on live retest). Guard with .has(d).
						if not _fighters.has(d):
							continue
						if bool(_fighters[d].get("ko", false)):
							continue
						var dd := _flat((d as Node3D).global_position, n.global_position)
						if dd < nd:
							nd = dd
							nearest = d
					if nearest != null:
						fallback = nearest.global_position
						r["fallback_dest"] = fallback
						# SV-208-B: jitter 1.5-3 s so searches spread across
						# frames and never all expire together.
						r["retarget_t"] = randf_range(1.5, 3.0)
					else:
						r["fallback_dest"] = centre
						r["retarget_t"] = randf_range(1.0, 2.0)
				elif r.has("fallback_dest"):
					fallback = r["fallback_dest"]
			if _flat(n.global_position, fallback) > 3.0:
				_step(n, fallback, _speed(r), delta)
				_anim(n, "walk")
			continue
		_engage(n, r, tg, delta, false)

func _targets(defs: Array) -> void:
	for d in defs:
		var st: Dictionary = _fighters[d]
		if st.get("ko", false):
			st["target"] = null
			continue
		if _hangs_back(st):
			# a green hero keeps the square: only what comes to them
			var near = st["target"] if raiders.has(st["target"]) else null
			if near != null and _flat((near["node"] as Node3D).global_position, (d as Node3D).global_position) > HOLD_REACH * 1.5:
				near = null
			if near == null:
				var nd := HOLD_REACH
				for r in raiders:
					var dd := _flat((r["node"] as Node3D).global_position, (d as Node3D).global_position)
					if dd < nd:
						nd = dd
						near = r
			st["target"] = near
			continue
		if st["target"] == null or not raiders.has(st["target"]):
			# The old 70 m reached every guard in the little hex town (they
			# mustered at one barracks). Bellmire HD posts its guards at gates
			# ~350 m apart, so the horn turns the WHOLE garrison out - the same
			# outcome: every guard in the valley answers the raid.
			var best = null
			var bd := 1e9
			for r in raiders:
				var rp: Vector3 = (r["node"] as Node3D).global_position
				var dist := _flat(rp, (d as Node3D).global_position)
				if dist < bd:
					bd = dist
					best = r
			st["target"] = best
		elif _flat((st["target"]["node"] as Node3D).global_position, (d as Node3D).global_position) > 3.5:
			# chasing a far one while another is at its back: turn on the one in reach
			var close := 2.6
			for r in raiders:
				var cd := _flat((r["node"] as Node3D).global_position, (d as Node3D).global_position)
				if cd < close:
					close = cd
					st["target"] = r
	for r in raiders:
		if r["target"] != null and is_instance_valid(r["target"]) and is_instance_valid(r.get("node")) \
				and _flat((r["target"] as Node3D).global_position, (r["node"] as Node3D).global_position) > 3.5:
			var close2 := 2.6
			for d in defs:
				if _fighters.has(d) and not bool(_fighters[d].get("ko", false)):
					var cd2 := _flat((d as Node3D).global_position, (r["node"] as Node3D).global_position)
					if cd2 < close2:
						close2 = cd2
						r["target"] = d
		if r["target"] == null:
			var best2 = null
			# SV-204-2: during bits_summon the Host spawns 25-strong at the west
			# gate and heroes/guards are scattered across a ~350m town. The old
			# 26 m acquisition radius left ~22 of them with target=null, so they
			# all sprinted to _wreck_centre ("the courtyard") instead of fighting
			# whoever they passed. Open the radius to 180 m when a bits_summon
			# raid is live so raiders engage anyone they come within range of.
			# Normal bandit raids keep the 26 m gate-stand behaviour.
			var bd2 := 180.0 if _bits_summon_active else 26.0
			for d in defs:
				# SV-208-A: _defender_falls() may have erased `d` from
				# _fighters mid-tick (a defender died during the earlier
				# engage pass this frame). The bracket subscript throws
				# "Invalid access to property or key" when the key is
				# missing, which crashed the raid at raids.gd:1030 on live
				# retest. Guard with .has().
				if not _fighters.has(d):
					continue
				if bool(_fighters[d].get("ko", false)):
					continue
				var dist2 := _flat((d as Node3D).global_position, (r["node"] as Node3D).global_position)
				if dist2 < bd2:
					bd2 = dist2
					best2 = d
			r["target"] = best2
			# SV-207-B: single-shot per-raider telemetry so Mr E can see
			# whether the 180 m target search is actually binding on live.
			# Logs once per raider node (keyed by instance id) when it first
			# finds a target, and logs a <none> line once if the raider
			# couldn't find a defender in-range at first ask.
			if _bits_summon_active and is_instance_valid(r.get("node")):
				var _rid := (r["node"] as Node3D).get_instance_id()
				if not _raider_target_logged.has(_rid):
					_raider_target_logged[_rid] = true
					var _tname := "<none>"
					if best2 != null and is_instance_valid(best2):
						_tname = String((best2 as Townsfolk).person_name) if best2 is Townsfolk else String(best2.name)
					print("[RAIDER-TARGET] ", String(r.get("name", "?")), " → ", _tname, " (bd2=", "%.0f" % bd2, "m)")

## a green hero hangs back unless the town is breached
func _hangs_back(st: Dictionary) -> bool:
	return bool(st.get("green", false)) and not breached

## D21b.3: raiders' centre of mass - the muster line runs between here and the market.
func _raider_centroid() -> Vector3:
	var c := Vector3.ZERO
	var n := 0
	for r in raiders:
		var nd = r["node"]
		if is_instance_valid(nd):
			c += (nd as Node3D).global_position
			n += 1
	if n == 0:
		return Vector3.ZERO
	return c / float(n)

## is this defender a plain town guard who should form up on the line?
## (heroes keep their square-hold / charge rule; the mounted watch charges;
## the Commander leads; the chief / fisherfolk / ordinary folk never reach
## here since _defenders filters them out.)
func _musters(d: Node3D, st: Dictionary) -> bool:
	if breached:
		return false
	if d is HeroBody or d is Cavalry:
		return false
	if not (d is Townsfolk):
		return false
	if String((d as Townsfolk).role) != "guard":
		return false
	if String((d as Townsfolk).notable_title) != "":
		return false
	var tg = st["target"]
	if tg == null or not is_instance_valid(tg["node"]):
		return false                  # audit: the mark can be freed between ticks ("cast a freed object")
	var tp: Vector3 = (tg["node"] as Node3D).global_position
	return _flat((d as Node3D).global_position, tp) > LINE_HOLD

## a guard's place on the muster line: slot i of n, facing the raiders.
func _line_up(d: Node3D, st: Dictionary, i: int, n: int, centre: Vector3, cent_r: Vector3, delta: float) -> void:
	(d as Townsfolk).stay = true
	var v := Vector3(cent_r.x - centre.x, 0, cent_r.z - centre.z)
	if v.length() < 0.5:
		_anim(d, "idle")
		return
	var fwd := v.normalized()
	var side := Vector3(-fwd.z, 0, fwd.x)
	var mid := centre + fwd * LINE_FROM_CENTRE
	var off := (float(i) - float(n - 1) * 0.5) * LINE_SPACING
	var spot := mid + side * off
	spot = town.call("keep_walkable", spot)
	if _flat(d.global_position, spot) > 0.8:
		_step(d, spot, float(st["speed"]), delta)
		_anim(d, "run")
		return
	d.rotation.y = atan2(fwd.x, fwd.z)
	_anim(d, "idle")

## a green hero's place: a ring on the market square, facing out
func _hold_square(d: Node3D, st: Dictionary, centre: Vector3, i: int, delta: float) -> void:
	(d as Townsfolk).stay = true
	var a := float(i) * 1.3 + 0.4
	var spot := centre + Vector3(sin(a), 0, cos(a)) * (5.0 + float(i % 3) * 1.6)
	if _flat(d.global_position, spot) > 0.8:
		_step(d, spot, float(st["speed"]), delta)
		_anim(d, "run")
		return
	var out := spot - centre
	d.rotation.y = atan2(out.x, out.z)
	_anim(d, "idle")

## a fight between `me` (stats `st`) and `tg` - a raider dict (for a defender)
## or a defender node (for a raider)
func _engage(me: Node3D, st: Dictionary, tg, delta: float, defending: bool) -> void:
	if defending and BOOKS.has(String(st.get("cls", ""))):
		_cast_engage(me, st, tg, delta)
		return
	var tn: Node3D = (tg["node"] as Node3D) if defending else (tg as Node3D)
	st["swing"] = float(st["swing"]) - delta
	var dist := _flat(me.global_position, tn.global_position)
	var rider := defending and me is Cavalry
	if rider and _wheel(me, st, delta):
		return
	if rider and not bool(st.get("charging", false)) and dist > CHARGE_FROM:
		st["charging"] = true
		st["charge_at"] = me.global_position
	if dist > 2.2:
		st.erase("wind")
		var sp := _speed(st) * 1.15
		if rider and bool(st.get("charging", false)):
			sp *= CHARGE_SPEED
		_step(me, tn.global_position, sp, delta)
		_anim(me, "run")
		return
	if rider and bool(st.get("charging", false)):
		st["charging"] = false
		if _flat(me.global_position, st.get("charge_at", me.global_position)) >= CHARGE_RUNUP:
			_charge_lands(me, st, tg, tn)
			return
	var to := tn.global_position - me.global_position
	var faced := true
	if me is Townsfolk:
		faced = (me as Townsfolk).facing(tn.global_position)
	else:
		me.rotation.y = atan2(to.x, to.z)
	# 27 Dec: as in the dungeon, a blow is seen coming, and nothing is struck through a wall
	if not st.has("wind"):
		if float(st["swing"]) > 0.0 or not faced:
			return
		if not _in_sight(me.global_position, tn.global_position):
			st["blind"] = float(st.get("blind", 0.0)) + delta
			if float(st["blind"]) < 3.0:          # never a stand-off for good
				_step(me, tn.global_position, _speed(st), delta)
				_anim(me, "run")
				return
		st["blind"] = 0.0
		st["swing"] = 1.1
		st["wind"] = WIND_UP
		_anim(me, "attack")
		return
	st["wind"] = float(st["wind"]) - delta
	if float(st["wind"]) > 0.0:
		return
	st.erase("wind")
	winds += 1
	var ts: Dictionary = tg if defending else _fighters[tg]
	var dmg := _strike(st, int(ts["ac"]))
	var crit := last_nat == 20
	if dmg > 0.0 and not defending:
		dmg = _ward_soaks(ts, dmg)
	if dmg <= 0.0:
		Sfx.at("swing", tn.global_position, -4.0)
		_reel(tn, true)
		return
	# S1: steel on steel when a blade meets the watch or a bandit; a dull blow on
	# the scar's dead; every 20 lands hard
	Sfx.at("hit_impact" if (crit or tn is Monster) else "sword_clash", tn.global_position + Vector3(0, 1.1, 0), 2.0 if crit else -1.0)
	ts["hp"] = float(ts["hp"]) - dmg
	if tn is Monster:
		(tn as Monster).hp = float(ts["hp"])
		(tn as Monster)._number(dmg, crit)
		(tn as Monster)._flash()
	elif tn is Townsfolk:
		# D21b: defenders (guards, chief, watch, heroes) show the same
		# white flash + floating number as raiders when a blow lands.
		(tn as Townsfolk)._number(dmg, crit)
		(tn as Townsfolk)._flash()
	var killer := _name_of(me, st)
	# SV-191-Q: track per-viewer damage on Jestiny. Fires only when the hitter
	# is a HeroBody striking the raider side. First-hit and killing-blow uids
	# latch for the post-raid unique drops.
	if defending and me is HeroBody and String(tg.get("kind", "")) == JESTINY_KEY and dmg > 0.0:
		_track_jestiny_damage((me as HeroBody).user_id, dmg, float(ts["hp"]) <= 0.0)
	if crit and me is HeroBody and defending:
		var tname := String(tg.get("name", "the raider"))
		_big(killer, ("rolls a 20 - and %s falls." % tname) if float(ts["hp"]) <= 0.0 else ("rolls a 20 on %s!" % tname))
	if float(ts["hp"]) <= 0.0:
		if defending:
			# SV-191-K: miniboss death taunt during bits_summon.
			if _bits_summon_active and String(tg.get("kind", "")) == "monster" \
					and float(tg.get("max", 0.0)) >= BITS_SUMMON_MINIBOSS_HP:
				_jestiny_announce(JESTINY_TAUNT_ON_MINIBOSS_DEATH[randi() % JESTINY_TAUNT_ON_MINIBOSS_DEATH.size()])
			# SV-191-P: per-viewer kill tracking for the Savior MVP line.
			if _bits_summon_active and me is HeroBody:
				var k_uid := (me as HeroBody).user_id
				if k_uid != "":
					_bits_summon_kills_by_uid[k_uid] = int(_bits_summon_kills_by_uid.get(k_uid, 0)) + 1
			_raider_falls(tg, killer)
		else:
			# SV-191-K: hero death taunt during bits_summon.
			if _bits_summon_active and tn is HeroBody:
				_jestiny_announce(JESTINY_TAUNT_ON_HERO_DEATH[randi() % JESTINY_TAUNT_ON_HERO_DEATH.size()])
			_defender_falls(tn, ts, killer)
	else:
		_reel(tn)

const WIND_UP := 0.35
var winds := 0             # blows that landed after their wind-up (tests read this)

## nothing solid between the two of them
func _in_sight(a: Vector3, b: Vector3) -> bool:
	if town == null or not town.has_method("solid_at"):
		return true
	for t: float in [0.3, 0.5, 0.7]:
		if not (town.call("solid_at", a.lerp(b, t), -0.05) as Array).is_empty():
			return false
	return true

## SV-191-Q: record one viewer's blow on Jestiny. Latches the first-hit uid on
## the first non-zero hit of the raid, and the killing-blow uid on the fatal
## hit. Also accumulates total damage per uid for the MVP (Top Damage) callout.
func _track_jestiny_damage(uid: String, dmg: float, killed: bool) -> void:
	if uid == "":
		return
	_bits_summon_dmg_by_uid[uid] = float(_bits_summon_dmg_by_uid.get(uid, 0.0)) + float(dmg)
	if _bits_summon_first_hit_uid == "":
		_bits_summon_first_hit_uid = uid
		# SV-199-A note: first-hit sfx (keeps announce-only; no file assigned)
		# SV-204-8: SV-203-E's _display_name already returns a hero display name
		# like "Aldric Fenwick" for NPCs and real viewer names. The `@` prefix
		# on live verify read "@Aldric Fenwick drew first blood" which parses as
		# a twitch mention. Drop the `@`.
		var dn := _display_name(uid)
		_say("%s drew first blood against Jestiny. The Mirror is theirs." % dn)
	if killed:
		_bits_summon_killing_blow_uid = uid
		# SV-199-A: killing-blow victory laugh (town wins)
		Bank.play_jestiny_victory_laugh()

## SV-191-P: resolve a viewer's display name from the roster. Falls back to the
## uid if the hero dict is missing a name field.
## SV-203-E: NPC adventurers run with user_id "npc:N" which the roster has no
## record of, so the MVP "drew first blood" line read "@npc:8 drew first blood"
## on live verify. For an npc-shaped uid, walk town.people looking for the
## HeroBody whose user_id matches and use its person_name. Fall back to a
## generic "a defender" phrasing instead of leaking an id into the chronicle.
func _display_name(uid: String) -> String:
	if town == null:
		return uid
	var r: Roster = town.roster if "roster" in town else null
	if r != null and r.heroes != null and r.heroes.has(uid):
		var h: Dictionary = r.heroes[uid]
		return String(h.get("name", uid))
	# SV-203-E: NPC fallback. Look for a HeroBody in the town with this user_id.
	var ppl = town.get("people")
	if ppl is Array:
		for p in (ppl as Array):
			if is_instance_valid(p) and p is HeroBody and String((p as HeroBody).user_id) == uid:
				var nm := String((p as HeroBody).person_name)
				if nm != "":
					return nm
	if uid.begins_with("npc:"):
		return "a defender"
	return uid

## D21b.4: a rider who has just struck rides OUT past his mark before turning in
## again. True while he is still wheeling.
func _wheel(me: Node3D, st: Dictionary, delta: float) -> bool:
	if not st.has("wheel"):
		return false
	st["wheel_t"] = float(st.get("wheel_t", 0.0)) - delta
	var to: Vector3 = st["wheel"]
	if float(st["wheel_t"]) <= 0.0 or _flat(me.global_position, to) < 1.5:
		st.erase("wheel")
		return false
	_step(me, to, _speed(st) * 1.15 * CHARGE_SPEED, delta)
	_anim(me, "run")
	return true

## D21b.4: the charge strikes home
func _charge_lands(me: Node3D, st: Dictionary, tg: Dictionary, tn: Node3D) -> void:
	charges += 1
	st["swing"] = 1.4
	_anim(me, "attack")
	var fwd := Vector3(tn.global_position.x - me.global_position.x, 0, tn.global_position.z - me.global_position.z)
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(sin(me.rotation.y), 0, cos(me.rotation.y))
	me.rotation.y = atan2(fwd.x, fwd.z)
	# the weight of the horse: roll the blow twice, keep the better
	var dmg := _strike(st, int(tg["ac"]))
	var nat := last_nat
	var dmg2 := _strike(st, int(tg["ac"]))
	if dmg2 > dmg:
		dmg = dmg2
	else:
		last_nat = nat
	var crit := last_nat == 20
	var at := tn.global_position
	Sfx.at("horse_neigh", me.global_position + Vector3(0, 1.4, 0), 1.0)
	Spells._burst(town, at + Vector3(0, 0.35, 0), DUST, 1.4)
	Spells._ground_ring(town, at, DUST, TRAMPLE_R + 0.6, 0.9, 0.5)
	# then ride on through and out the far side, to come again
	st["wheel"] = town.call("keep_walkable", me.global_position + fwd * WHEEL_OUT)
	st["wheel_t"] = WHEEL_T
	if dmg <= 0.0:
		Sfx.at("swing", at, -2.0)
		return
	charges_landed += 1
	dmg += Dice.damage(CHARGE_DICE, 0.0, false)
	Sfx.at("hit_impact", at + Vector3(0, 1.1, 0), 4.0)
	_shout(me, "CHARGE!", Color(1.0, 0.82, 0.35))
	var who := _name_of(me, st)
	if not _charge_said:
		_charge_said = true
		_say("%s's charge crashes into %s!" % [who, String(tg.get("name", "the raiders"))])
	_hurt_raider(tg, dmg, crit, who, at + fwd * CHARGE_PUSH)
	# the hooves: everyone else at the point of impact
	for r in raiders.duplicate():
		if r == tg or not is_instance_valid(r["node"]):
			continue
		var rn: Node3D = r["node"]
		var off := Vector3(rn.global_position.x - at.x, 0, rn.global_position.z - at.z)
		if off.length() > TRAMPLE_R:
			continue
		tramples += 1
		var away := off.normalized() if off.length() > 0.05 else fwd
		_hurt_raider(r, Dice.damage(TRAMPLE_DICE, 0.0, false), false, who, rn.global_position + away * TRAMPLE_PUSH)

## D21b.4: a raider takes a blow that also throws him (to `push_to`)
func _hurt_raider(r: Dictionary, dmg: float, crit: bool, killer: String, push_to: Vector3) -> void:
	var n: Node3D = r["node"]
	r["hp"] = float(r["hp"]) - dmg
	if n is Monster:
		(n as Monster).hp = float(r["hp"])
		(n as Monster)._number(dmg, crit)
		(n as Monster)._flash()
	elif n is Townsfolk:
		(n as Townsfolk)._number(dmg, crit)
		(n as Townsfolk)._flash()
	if float(r["hp"]) <= 0.0:
		_raider_falls(r, killer)
		return
	var to: Vector3 = town.call("keep_walkable", push_to)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", to, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_reel(n)

## a word over a fighter's head - the FELLED! banner's shape, in another colour
func _shout(n: Node3D, text: String, col: Color) -> void:
	var lb := Label3D.new()
	lb.text = text
	lb.font_size = 112
	lb.pixel_size = 0.006 if Spotlight.mode != "off" else 0.01
	lb.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lb.no_depth_test = true
	lb.outline_size = 24
	lb.outline_modulate = Color(0, 0, 0, 0.95)
	lb.modulate = col
	lb.top_level = true
	n.add_child(lb)
	var p := n.global_position + Vector3(0, 2.8, 0)
	lb.global_position = p
	var tw := lb.create_tween()
	tw.set_parallel(true)
	tw.tween_property(lb, "global_position", p + Vector3(0, 1.6, 0), 1.4).set_ease(Tween.EASE_OUT)
	tw.tween_property(lb, "modulate:a", 0.0, 1.4).set_delay(0.5)
	tw.chain().tween_callback(lb.queue_free)

## ------------------------------------------------------------ spells (D2)
## The arcane callings (mage, sage, cleric) fight a raid with spells from
## SPELL_REACH, not a staff to the face. A mage works through its book (bolt,
## bolt, chain, fire); a sage first lays RENEW on the most hurt defender near
## it, else slows a raider with frost; a cleric first WARDS the most hurt,
## else SMITES (the scar's dead take it hardest). Damage lands when the spell
## does, after its flight. In a scar the cast misfires in turn (Spells).
const SPELL_REACH := 8.0
const SPELL_SWING := 1.6
const BOOKS := {"mage": ["bolt", "bolt", "chain", "fire"], "sage": ["frost", "bolt"], "cleric": ["smite", "bolt"]}
const MENDERS := {"sage": "renew", "cleric": "ward"}
const CHAIN_R := 5.0             # the chain leaps to a raider this near the last
const FIRE_R := 2.6              # the fire burst catches every raider this near its mark
const FROST_SLOW := 4.0          # s a frosted raider goes at half pace
const SMITE_DEAD := 1.5          # smite on the scar's dead
const RENEW_HEAL := 0.30         # of the target's max, over Spells.RENEW_T
const WARD_SOAK := 0.35          # of the target's max, soaked for WARD_T s
const WARD_T := 8.0

func _speed(st: Dictionary) -> float:
	return float(st["speed"]) * (0.5 if float(st.get("slow_t", 0.0)) > 0.0 else 1.0)

func _cast_engage(me: Node3D, st: Dictionary, tg: Dictionary, delta: float) -> void:
	var tn: Node3D = tg["node"]
	st["swing"] = float(st["swing"]) - delta
	if _flat(me.global_position, tn.global_position) > SPELL_REACH:
		_step(me, tn.global_position, _speed(st) * 1.15, delta)
		_anim(me, "run")
		return
	var to := tn.global_position - me.global_position
	me.rotation.y = atan2(to.x, to.z)
	if float(st["swing"]) > 0.0:
		return
	st["swing"] = SPELL_SWING
	var cls := String(st["cls"])
	var in_scar: bool = town.call("in_scar", me.global_position)
	var who := _name_of(me, st)
	if MENDERS.has(cls):
		var hurt = _most_hurt(me, SPELL_REACH)
		if hurt != null:
			var mk := Spells.cast(String(MENDERS[cls]), me, hurt, in_scar)
			Rig.play((me as Townsfolk)._anim, Spells.CAST_ANIM.get(mk, "Spellcasting"))
			Spells.name_over(me, mk)   # D30: the mend names itself over the caster
			_bless(hurt, mk, st)
			return
	var book: Array = BOOKS[cls]
	var kind: String = book[int(st.get("spell_i", 0)) % book.size()]
	st["spell_i"] = int(st.get("spell_i", 0)) + 1
	var hit: Array = [tg]
	var more: Array = []
	if kind == "chain":
		var at := tn.global_position
		for _k in range(2):
			var nx = null
			var nd := CHAIN_R
			for r in raiders:
				if hit.has(r):
					continue
				var d := _flat((r["node"] as Node3D).global_position, at)
				if d < nd:
					nd = d
					nx = r
			if nx == null:
				break
			hit.append(nx)
			more.append(nx["node"])
			at = (nx["node"] as Node3D).global_position
	var actual := Spells.cast(kind, me, tn, in_scar, more)
	Rig.play((me as Townsfolk)._anim, Spells.CAST_ANIM.get(actual, "Spellcast_Shoot"))
	Spells.name_over(me, actual)   # D30: the bolt/fire/frost/chain names itself over the caster
	if not Spells.HARM.has(actual):
		# a misfire into a mending spell mends the raider - wild magic
		if actual == "heal" or actual == "renew" or actual == "mend":
			tg["hp"] = minf(float(tg["max"]), float(tg["hp"]) + float(maxi(1, Dice.roll(1, 8) + int(st.get("dmod", 0)))))
		return
	var t := Spells.flight(actual, me, tn)
	get_tree().create_timer(t).timeout.connect(_spell_lands.bind(actual, hit, tn.global_position, st, who))

## D9: the spells' dice (+ the caster's ability mod and the sheet's flat bonus);
## bolt, chain, frost and smite are spell attacks (d20 + to-hit vs AC), the fire
## burst a DEX save for everyone in it vs the caster's spell DC (8 + to-hit)
const SPELL_DICE := {"bolt": [1, 10], "chain": [1, 10], "fire": [2, 6], "frost": [1, 8], "smite": [2, 8]}
const SMITE_DEAD_DICE := [3, 8]  # smite on the scar's dead
var fire_saves := [0, 0]         # saved, failed (tests)

func _spell_lands(kind: String, hit: Array, at: Vector3, st: Dictionary, who: String) -> void:
	var first: Dictionary = hit[0]
	var dice: Array = SPELL_DICE.get(kind, [1, 8])
	if kind == "fire":
		var p := at
		if raiders.has(first) and is_instance_valid(first["node"]):
			p = (first["node"] as Node3D).global_position
		var dc := 8 + int(st.get("to_hit", 0))
		var full := Dice.damage(dice, float(st.get("dmod", 0)) + float(st.get("flat", 0.0)) * 0.8)
		for r in raiders.duplicate():
			if _flat((r["node"] as Node3D).global_position, p) <= FIRE_R:
				var sv := Dice.check(int(r.get("dex", 0)), dc)
				fire_saves[0 if sv["ok"] else 1] += 1
				_spell_hurt(r, full * (0.5 if sv["ok"] else 1.0), false, who)
		return
	if kind == "chain":
		var k := 1.0
		for r in hit:
			if raiders.has(r):
				var cd := _strike(st, int(r["ac"]), dice) * k
				_spell_hurt(r, cd, last_nat == 20, who)
			k *= 0.65
		return
	if not raiders.has(first):
		return
	if kind == "smite" and String(first.get("kind", "")) == "monster":
		dice = SMITE_DEAD_DICE
	var dmg := _strike(st, int(first["ac"]), dice)
	var crit := last_nat == 20
	if kind == "frost":
		dmg *= 0.7
		if dmg > 0.0:
			first["slow_t"] = FROST_SLOW
	_spell_hurt(first, dmg, crit, who)

func _spell_hurt(r: Dictionary, dmg: float, crit: bool, who: String) -> void:
	var n: Node3D = r["node"]
	if dmg <= 0.0 or not raiders.has(r) or not is_instance_valid(n):
		return
	Sfx.at("hit", n.global_position)
	r["hp"] = float(r["hp"]) - dmg
	if n is Monster:
		(n as Monster).hp = float(r["hp"])
		(n as Monster)._number(dmg, crit)
		(n as Monster)._flash()
	if float(r["hp"]) <= 0.0:
		_raider_falls(r, who)
	else:
		_reel(n)

## the defender within reach worst off (under 60%), not already blessed
func _most_hurt(me: Node3D, reach: float):
	var best = null
	var bf := 0.6
	for d in _fighters.keys():
		if not is_instance_valid(d):
			continue
		var s: Dictionary = _fighters[d]
		if s.get("ko", false) or float(s["hp"]) <= 0.0 or float(s.get("blessed_t", 0.0)) > 0.0:
			continue
		if _flat((d as Node3D).global_position, me.global_position) > reach:
			continue
		var f := float(s["hp"]) / maxf(float(s["max"]), 1.0)
		if f < bf:
			bf = f
			best = d
	return best

## D9: mending is dice + the caster's mod - renew 4d8 over its time, a ward
## soaks 3d10, a heal or mend 2d8 at once
func _bless(d: Node3D, kind: String, by: Dictionary = {}) -> void:
	var s: Dictionary = _fighters.get(d, {})
	if s.is_empty():
		return
	var md := int(by.get("dmod", 0))
	s["blessed_t"] = Spells.RENEW_T
	match kind:
		"renew":
			s["hot_t"] = Spells.RENEW_T
			s["hot_rate"] = float(maxi(1, Dice.roll(4, 8) + md)) / Spells.RENEW_T
		"ward":
			s["ward"] = float(maxi(1, Dice.roll(3, 10) + md))
			s["ward_t"] = WARD_T
		"heal", "mend":
			s["hp"] = minf(float(s["max"]), float(s["hp"]) + float(maxi(1, Dice.roll(2, 8) + md)))
		_:
			pass         # a misfire into a harming spell fizzles on a friend

func _ward_soaks(ts: Dictionary, dmg: float) -> float:
	if float(ts.get("ward_t", 0.0)) <= 0.0 or float(ts.get("ward", 0.0)) <= 0.0:
		return dmg
	var soak := minf(float(ts["ward"]), dmg)
	ts["ward"] = float(ts["ward"]) - soak
	return dmg - soak

## renew mends a little every frame; wards, blessings and frost wear off
func _tick_blessings(delta: float) -> void:
	for d in _fighters.keys():
		var s: Dictionary = _fighters[d]
		for key in ["blessed_t", "ward_t"]:
			if float(s.get(key, 0.0)) > 0.0:
				s[key] = float(s[key]) - delta
		if float(s.get("hot_t", 0.0)) > 0.0 and not s.get("ko", false) and float(s["hp"]) > 0.0:
			s["hot_t"] = float(s["hot_t"]) - delta
			s["hp"] = minf(float(s["max"]), float(s["hp"]) + float(s["hot_rate"]) * delta)
	for r in raiders:
		if float(r.get("slow_t", 0.0)) > 0.0:
			r["slow_t"] = float(r["slow_t"]) - delta

func _name_of(n: Node3D, st: Dictionary) -> String:
	if st.has("name"):
		return String(st["name"])
	return String((n as Townsfolk).person_name)

# ========== SV-181-A: Jestiny nemesis =====================================
## Jestiny raid-leader spawn. Uses the real Jestiny .glb through the bestiary's
## NEW_TYPES "jestiny" entry (SV-184). Returns the raider dict, or {} if the
## body could not be built.
func _spawn_jestiny(at: Vector3) -> Dictionary:
	var m := Monster.new()
	var def: Dictionary = Bestiary.make(JESTINY_BODY)
	if def.is_empty():
		print("[RAIDS] jestiny spawn: Bestiary.make('%s') empty - no body" % JESTINY_BODY)
		return {}
	def["name"] = JESTINY_NAME
	m.def = def
	m.state = Monster.S.IDLE
	m.ground_fn = Callable(town, "height_at")
	# SV-210-I: boss scaling at spawn. Count active heroes to scale HP,
	# then apply town-level multiplier on top. Was JESTINY_HP = 10000 flat
	# (died in 300s to 1 hero + ~9 townsfolk per Mr E retest). Target:
	# 8-15 min fight against 1-3 heroes at town L1.
	var _hero_count := 0
	var _people_arr: Variant = town.get("people") if town != null else null
	if _people_arr is Array:
		for _p in (_people_arr as Array):
			if is_instance_valid(_p) and _p is HeroBody:
				_hero_count += 1
	var _town_lvl := _level()
	var _jhp: float = JESTINY_BASE_HP + float(_hero_count) * JESTINY_HP_PER_HERO
	_jhp = _jhp * (1.0 + 0.3 * float(_town_lvl))
	m.max_hp = _jhp
	m.hp = _jhp
	m.position = at
	town.add_child(m)
	# SV-205-J: raycast down from above the spawn point to the actual terrain
	# height at Jestiny's x/z, and use that instead of at.y. town.height_at()
	# can report the flat reference y while the real cobblestone or raised
	# plot under her feet sits higher by 0.5-2 m - that sank her into the
	# ground on live verify (pos y=4.35 with the terrain at her x/z near 6.0).
	var _ws := town.get_world_3d()
	if _ws != null:
		var _ss := _ws.direct_space_state
		if _ss != null:
			var _from := Vector3(at.x, at.y + 10.0, at.z)
			var _to := Vector3(at.x, at.y - 20.0, at.z)
			var _q := PhysicsRayQueryParameters3D.create(_from, _to)
			_q.collide_with_areas = false
			var _hit := _ss.intersect_ray(_q)
			if _hit.has("position"):
				m.position.y = float(_hit["position"].y)
	# SV-191-A: scale + y_offset override. Monster normalises the mesh to def["h"]
	# from its own AABB, but the static jestiny.glb has reported 0.9 m on Mr E's
	# verify even with h 2.0 - the AABB measurement is unreliable for this body.
	# Force scale and lift from the def so she reads at ~3 chibi heights and her
	# feet plant on the ground regardless of what Monster's AABB probe did.
	var _jscale := float(def.get("scale", 1.0))
	if _jscale > 0.01:
		m.scale = Vector3.ONE * _jscale
	var _jlift := float(def.get("y_offset", 0.0))
	if _jlift > 0.0:
		m.position.y += _jlift
	# SV-191-N: diegetic bell on spawn. Positional 3D audio; file path is
	# resolved at runtime so a missing wav during audio-pipeline landing is a
	# no-op, not a crash.
	_jestiny_play_sound(JESTINY_BELL_AUDIO, m.global_position, JESTINY_BELL_DB)
	# SV-203-H: monitor the first-spawn draw spike. jestai (RTX 2060 6GB)
	# dropped to 2-6 fps on live verify when 25 raiders + the scale-2.8
	# Jestiny mesh + CPU bomb/card particles all came in together. morta
	# (9070 XT 16GB) is the launch platform; a print here flags the spike
	# for comparison across machines without touching the budget.
	print("[RAIDS] jestiny_spawned  pos=", at, "  scale=", m.scale, "  at_y=", m.position.y,
		  "  monitor FPS: 2060 floor is ~10 under full host load")
	# SV-210-I: boss-scaling instrumentation. The AoE radii are logged
	# here because §F's investigation of inflated hit counts (11-14 per
	# bomb/cards/fools-step) wanted them in the log too. All read-only.
	print("[JESTINY-SCALE] hp=", int(_jhp),
			"  atk=", JESTINY_ATK,
			"  heroes=", _hero_count,
			"  town_lvl=", _town_lvl,
			"  bomb_r=", JESTINY_BOMB_RADIUS,
			"  debuff_r=", JESTINY_DEBUFF_RADIUS,
			"  bomb_dmg=", JESTINY_BOMB_DMG,
			"  card_dmg=", JESTINY_CARD_DMG,
			"  fools_dmg=", JESTINY_FOOLS_STEP_DMG)
	# SV-191-K: spawn taunt. Fires through _jestiny_announce so viewers see her
	# speaking in BellmireBro chat and the town feed.
	var _spawn_line: String = String(JESTINY_TAUNT_ON_SPAWN[randi() % JESTINY_TAUNT_ON_SPAWN.size()])
	_jestiny_announce(_spawn_line)
	return {
		"node": m, "hp": _jhp, "max": _jhp,
		"atk": JESTINY_ATK, "ac": 14, "to_hit": 5,
		"dice": [2, 6], "dmod": 4, "dex": 2, "con": 3,
		"speed": JESTINY_SPEED,
		"name": JESTINY_NAME,
		"target": null,
		"swing": JESTINY_SWING,
		"kind": JESTINY_KEY,
		"jestiny": {
			"special_cd":     2.0,              # warm-up before her first special
			"red_luck_cd":    0.0,
			"red_luck_until": 0.0,
			"fools_step_cd":  0.0,
			"bomb_cd":        1.5,
			"card_cd":        0.0,
		},
	}

## SV-181-A: also used to route her pre/post-raid chat lines through
## BellmireBro (announce()) AND the town feed (_say()).
func _jestiny_announce(line: String) -> void:
	_say(line)
	if town == null:
		return
	var es := town.get_node_or_null("TwitchEventSub")
	if es and es.has_method("announce"):
		es.call("announce", line)

## SV-190-D: reinforcement spawn point for bits_summon's 10-min floor. Uses
## the west gate (same spot as the initial Host) + some jitter.
func spawn_hint() -> Vector3:
	if town == null:
		return Vector3.ZERO
	var _vl = town.get("valley")
	if _vl != null and _vl.has_method("raid_spawn"):
		var _cs: Vector3 = _vl.call("raid_spawn")
		if _cs != Vector3.ZERO:
			return _cs
	var gw: Vector3 = town.call("_gate", -1.0)
	return gw + Vector3(gw.x, 0, gw.z).normalized() * 40.0

## SV-190-D: send a reinforcement wave (5 monsters + 2 bandits) toward the
## gate so Jestiny's Host keeps teeth on it. Uses the same Monster /
## Townsfolk construction the main spawn loop uses; monsters draw from the
## section-C MONSTER_POOL (mini-bosses do NOT reinforce - they stay unique).
## SV-190-F: distribute Jestiny-victory spoils. For each active chatter
## (h["last_seen_at"] >= _bits_summon_started_at), pick 1 epic + 2 rares
## from JESTINY_VICTORY_LOOT, deposit the gold total to the hero's bank
## slot (bypasses Bank.deposit because the gold doesn't flow from the
## purse - it's granted), and append the items to h["loot_log"] so the
## Chronicle / !memorial / the hub can surface them. Announces one
## chat line per viewer (dedupe cap at 8 to avoid chat flood).
func _distribute_jestiny_loot() -> void:
	if town == null:
		return
	var r: Roster = town.roster if "roster" in town else null
	if r == null or r.heroes == null:
		print("[RAIDS] jestiny loot: no roster - skipped")
		return
	var window_start := _bits_summon_started_at
	var now_unix := Time.get_unix_time_from_system()
	var epics: Array = []
	var rares: Array = []
	for it in JESTINY_VICTORY_LOOT:
		if String(it["rarity"]) == "epic":
			epics.append(it)
		else:
			rares.append(it)
	var active: Array = []
	for uid in r.heroes.keys():
		var h: Dictionary = r.heroes[uid]
		var seen := float(h.get("last_seen_at", 0.0))
		# Convert both to monotonic-ish comparison via unix-time minus _clock drift.
		# If last_seen_at (unix) is within MIN_RAID_DURATION of now, the hero
		# posted inside the raid window.
		if seen > 0.0 and (now_unix - seen) < MIN_RAID_DURATION + 15.0:
			active.append(uid)
	_say("The Host is driven off! Honours:")
	# SV-191-P: MVP callout - top damage dealt, killing blow, savior (most kills
	# among raiders so far). Fires BEFORE the loot lines so the viewer sees who
	# earned their loot. All three lines are optional - skipped if the raid had
	# no tracked damage or no kills (test raids / reinforce-only runs).
	var mvp_dmg: Array = _bits_summon_dmg_by_uid.keys()
	mvp_dmg.sort_custom(func(a, b) -> bool:
		return float(_bits_summon_dmg_by_uid[a]) > float(_bits_summon_dmg_by_uid[b]))
	if mvp_dmg.size() > 0:
		var top_uid := String(mvp_dmg[0])
		var top_dmg := int(round(float(_bits_summon_dmg_by_uid[top_uid])))
		_say("Top Damage: @%s (%d dealt)" % [_display_name(top_uid), top_dmg])
	if _bits_summon_killing_blow_uid != "":
		_say("Killing Blow: @%s" % _display_name(_bits_summon_killing_blow_uid))
	var mvp_kills: Array = _bits_summon_kills_by_uid.keys()
	mvp_kills.sort_custom(func(a, b) -> bool:
		return int(_bits_summon_kills_by_uid[a]) > int(_bits_summon_kills_by_uid[b]))
	if mvp_kills.size() > 0:
		var sav_uid := String(mvp_kills[0])
		var sav_kills := int(_bits_summon_kills_by_uid[sav_uid])
		_say("Savior: @%s (%d of the Host felled)" % [_display_name(sav_uid), sav_kills])
	_say("Spoils to Bellmire's defenders:")
	if active.is_empty():
		_say("(No chatter was active in the raid window - no spoils to distribute.)")
		return
	var es := town.get_node_or_null("TwitchEventSub")
	var announced := 0
	for uid in active:
		var h: Dictionary = r.heroes[uid]
		var picks: Array = []
		var gold := JESTINY_VICTORY_BASE_GOLD
		# SV-191-Q: first-hit and killing-blow bonus loot for the two latched uids.
		if uid == _bits_summon_first_hit_uid:
			picks.append(JESTINY_FIRST_HIT_LOOT)
			gold += int(JESTINY_FIRST_HIT_LOOT["gold"])
		if uid == _bits_summon_killing_blow_uid:
			picks.append(JESTINY_KILLING_BLOW_LOOT)
			gold += int(JESTINY_KILLING_BLOW_LOOT["gold"])
		# 1 guaranteed epic
		var e: Dictionary = epics[randi() % epics.size()]
		picks.append(e)
		gold += int(e["gold"])
		# 2 rares (allow dupes if the pool is small)
		for _i in range(JESTINY_VICTORY_ITEMS_PER_VIEWER - 1):
			var p: Dictionary = rares[randi() % rares.size()]
			picks.append(p)
			gold += int(p["gold"])
		h["bank"] = int(h.get("bank", 0)) + gold
		h["bank_at"] = now_unix
		if not h.has("loot_log"):
			h["loot_log"] = []
		var log: Array = h["loot_log"]
		for p in picks:
			log.append({"name": p["name"], "rarity": p["rarity"], "gold": p["gold"],
						"source": "jestiny_victory", "at": now_unix})
		var names := []
		for p in picks:
			names.append(String(p["name"]))
		var hname := String(h.get("name", uid))
		var line := "@%s: %s (+%d gold banked)" % [hname, ", ".join(names), gold]
		if announced < 8:
			_say(line)
			if es and es.has_method("announce"):
				es.call("announce", line)
			announced += 1
	if active.size() > announced:
		_say("(+%d more defenders received spoils to their bank.)" % (active.size() - announced))
	# Chronicle entry if available
	if town.has_method("chronicle_line"):
		town.call("chronicle_line",
			"The Host falls - Jestiny's defeat marks the Chronicle, and %d defenders are paid in spoils." % active.size(),
			"jestiny_victory", active)
	# Persist the roster so loot_log survives a crash before next save
	if r.has_method("save"):
		r.call("save")
	print("[RAIDS] jestiny loot distributed to %d active viewers" % active.size())

func _bits_summon_reinforce(from: Vector3) -> void:
	if town == null:
		return
	# SV-205-M: count waves for the force-end trigger.
	_bits_summon_reinforce_waves += 1
	var _bs_elapsed := _clock - _bits_summon_started_at
	print("[RAIDS] bits_summon reinforce wave #%d at t=%.1fs (host was %d)" % [_bits_summon_reinforce_waves, _bs_elapsed, raiders.size()])
	_say("More of the Host push through the gate.")
	var wave: Array = []
	for _mi in range(5):
		wave.append(["monster", BITS_SUMMON_MONSTER_POOL[randi() % BITS_SUMMON_MONSTER_POOL.size()]])
	wave.append(["bandit", ""])
	wave.append(["bandit", ""])
	for pair in wave:
		var at := from + Vector3(randf_range(-5, 5), 0, randf_range(-5, 5))
		at.y = float(town.call("height_at", at.x, at.z))
		var node: Node3D = null
		var nm := "Raider"
		var r_hp := 30.0
		var r_atk := 5.5
		var r_spd := 4.0
		var r_kind := "bandit"
		if String(pair[0]) == "bandit":
			var b := Townsfolk.new()
			b.role = "bandit"
			b.model = "Rogue_Hooded.glb"
			b.tint = Color(0.45, 0.36, 0.40)
			b.person_name = "Bandit"
			b.town = town
			b.stay = true
			node = b
			nm = "a bandit"
		else:
			var slug := String(pair[1])
			var m := Monster.new()
			m.def = Bestiary.make(slug)
			if m.def.is_empty():
				m.free()
				continue
			m.state = Monster.S.IDLE
			m.ground_fn = Callable(town, "height_at")
			r_hp = BITS_SUMMON_MONSTER_HP
			r_atk = BITS_SUMMON_MONSTER_ATK
			m.max_hp = r_hp
			m.hp = r_hp
			node = m
			nm = String(m.def.get("name", "raider"))
			r_kind = "monster"
		if node == null:
			continue
		node.position = at
		town.add_child(node)
		raiders.append({"node": node, "hp": r_hp, "max": r_hp, "atk": r_atk, "ac": 10, "to_hit": 2,
						"dice": [1, 6], "dmod": 2, "dex": 1, "con": 1,
						"speed": r_spd, "name": nm, "target": null, "swing": _first_swing(true),
						"kind": r_kind})

## Per-frame rotation. Decrements every Jestiny cooldown, expires Red Luck
## buffs that landed on allies, then (when the global special_cd is clear)
## picks the next ability by priority: buff > debuff > bomb > cards.
## SV-191-F: each announce picks a random line from its flavor pool.
## SV-191-H: each special spawns a VFX puff at Jestiny or the target.
## SV-191-O: each special plays a jester-laugh audio at Jestiny's position.
## SV-191-R / SV-191-S: phase gates fire once at 50% hp and 25% hp, boosting
## cadence and firing a phase taunt.
## SV-191-G: when no defender is in melee range, Jestiny walks to the nearest
## building and personally fires a wreck. This gets her moving instead of
## parked in town square.
func _tick_jestiny(delta: float, _defs: Array) -> void:
	_jestiny_expire_red_luck()
	_jestiny_wreck_cd = maxf(0.0, _jestiny_wreck_cd - delta)
	_jestiny_target_rethink_t = maxf(0.0, _jestiny_target_rethink_t - delta)
	for r in raiders:
		if String(r.get("kind", "")) != JESTINY_KEY:
			continue
		var js: Dictionary = r.get("jestiny", {})
		if js.is_empty():
			continue
		# SV-191-R/S: phase gating by HP fraction. Latched on _jestiny_phase.
		var hp_frac := float(r.get("hp", 0.0)) / maxf(1.0, float(r.get("max", JESTINY_HP)))
		_jestiny_check_phase_gates(hp_frac, r, js)
		# SV-191-R/S: cadence scales by phase so phase 2 is 30% faster, phase 3 60%.
		var cad_mult := 1.0
		if _jestiny_phase == 2:
			cad_mult = JESTINY_PHASE2_CADENCE_MULT
		elif _jestiny_phase == 3:
			cad_mult = JESTINY_PHASE3_CADENCE_MULT
		js["special_cd"]    = maxf(0.0, float(js["special_cd"])    - delta / cad_mult)
		js["red_luck_cd"]   = maxf(0.0, float(js["red_luck_cd"])   - delta / cad_mult)
		js["fools_step_cd"] = maxf(0.0, float(js["fools_step_cd"]) - delta / cad_mult)
		js["bomb_cd"]       = maxf(0.0, float(js["bomb_cd"])       - delta / cad_mult)
		js["card_cd"]       = maxf(0.0, float(js["card_cd"])       - delta / cad_mult)
		if float(js["special_cd"]) > 0.0:
			# SV-191-G: she still moves between specials. Pathfind to a building
			# if nothing is burning near her.
			_jestiny_ai_step(r, delta)
			continue
		if not is_instance_valid(r.get("node")):
			continue
		# SV-210-B: tick-rate-independent ability floor. Mr E saw 6 Jestiny
		# abilities fire in ~30 s during the 5-fps spike window, because her
		# ability roll runs every physics tick and a slow tick didn't advance
		# special_cd enough. _clock advances with delta; this gate is
		# measured in wall-ish seconds regardless of fps. Max one ability
		# per JESTINY_MIN_ABILITY_GAP (2.5 s).
		if _clock - _jestiny_last_ability_t < JESTINY_MIN_ABILITY_GAP:
			_jestiny_ai_step(r, delta)
			continue
		var pos: Vector3 = (r["node"] as Node3D).global_position
		# 1. Red Luck when at least 3 allies are within 8m and the CD is up.
		if float(js["red_luck_cd"]) <= 0.0:
			var ally_hits: int = _jestiny_apply_red_luck(r, pos)
			if ally_hits >= JESTINY_RED_LUCK_MIN_ALLIES:
				js["red_luck_cd"] = JESTINY_RED_LUCK_CD
				js["special_cd"]  = JESTINY_SPECIAL_GAP
				_jestiny_last_ability_t = _clock    # SV-210-B
				_jestiny_announce(JESTINY_RED_LUCK_FLAVORS[randi() % JESTINY_RED_LUCK_FLAVORS.size()] % ally_hits)
				_jestiny_vfx_at("red_luck", pos)
				_jestiny_play_sound(JESTINY_LAUGH_AUDIO, pos, JESTINY_LAUGH_DB)
				continue
		# 2. Fool's Step when any hero defender is within 8m and the CD is up.
		if float(js["fools_step_cd"]) <= 0.0:
			var hero_hits: int = _jestiny_apply_fools_step(pos)
			if hero_hits >= 1:
				js["fools_step_cd"] = JESTINY_FOOLS_STEP_CD
				js["special_cd"]    = JESTINY_SPECIAL_GAP
				_jestiny_last_ability_t = _clock    # SV-210-B
				_jestiny_announce(JESTINY_FOOLS_STEP_FLAVORS[randi() % JESTINY_FOOLS_STEP_FLAVORS.size()] % hero_hits)
				_jestiny_vfx_at("fools_step", pos)
				_jestiny_play_sound(JESTINY_LAUGH_AUDIO, pos, JESTINY_LAUGH_DB)
				# SV-199-A: fool's step teleport sfx
				if town != null:
					Bank.play_3d(town, Bank.pick_variant(Bank.JESTINY_FOOLSTEP), -4.0, pos)
				continue
		# 3. Bomb on the nearest defender within 40m.
		if float(js["bomb_cd"]) <= 0.0:
			var tgt: Node3D = _jestiny_nearest_defender(pos, 40.0)
			if tgt != null:
				var bhit: int = _jestiny_bomb(tgt)
				js["bomb_cd"]    = JESTINY_BOMB_CD
				js["special_cd"] = JESTINY_SPECIAL_GAP
				_jestiny_last_ability_t = _clock    # SV-210-B
				_jestiny_announce(JESTINY_BOMB_FLAVORS[randi() % JESTINY_BOMB_FLAVORS.size()] % bhit)
				_jestiny_vfx_at("bomb", (tgt as Node3D).global_position)
				_jestiny_play_sound(JESTINY_LAUGH_AUDIO, pos, JESTINY_LAUGH_DB)
				# SV-199-A: bomb burst sfx at impact
				if town != null:
					Bank.play_3d(town, Bank.pick_variant(Bank.JESTINY_BOMB_BURST), -4.0, (tgt as Node3D).global_position)
				continue
		# 4. Card fan - up to 3 defenders within 40m.
		if float(js["card_cd"]) <= 0.0:
			var tgts: Array = _jestiny_nearest_defenders(pos, 40.0, JESTINY_CARDS_PER_FAN)
			if tgts.size() >= 1:
				var chits: int = _jestiny_cards(tgts)
				js["card_cd"]    = JESTINY_CARD_CD
				js["special_cd"] = JESTINY_SPECIAL_GAP
				_jestiny_last_ability_t = _clock    # SV-210-B
				_jestiny_announce(JESTINY_CARD_FLAVORS[randi() % JESTINY_CARD_FLAVORS.size()] % chits)
				_jestiny_vfx_at("card", pos)
				_jestiny_play_sound(JESTINY_LAUGH_AUDIO, pos, JESTINY_LAUGH_DB)
				continue
		# 5. SV-191-G: no special fired this frame - keep her walking at a target.
		_jestiny_ai_step(r, delta)

## SV-191-R / SV-191-S: phase gates by HP fraction. Fires the phase taunt at each
## gate and bumps _jestiny_phase once; cadence is read in _tick_jestiny from the
## phase and does not need re-latching here. On phase 3 she also teleports to the
## town-square center and does a Fool's-Step-style puff, per the directive.
func _jestiny_check_phase_gates(hp_frac: float, r: Dictionary, _js: Dictionary) -> void:
	if _jestiny_phase <= 1 and hp_frac <= JESTINY_PHASE2_HP_FRAC:
		_jestiny_phase = 2
		_jestiny_announce(JESTINY_TAUNT_ON_PHASE2[randi() % JESTINY_TAUNT_ON_PHASE2.size()])
		# SV-199-A: phase 2 stinger (UI, non-positional)
		Bank.play_2d(Bank.pick_variant(Bank.JESTINY_PHASE2_STINGER), -2.0)
	if _jestiny_phase <= 2 and hp_frac <= JESTINY_PHASE3_HP_FRAC:
		_jestiny_phase = 3
		_jestiny_announce(JESTINY_TAUNT_ON_PHASE3[randi() % JESTINY_TAUNT_ON_PHASE3.size()])
		# SV-199-A: phase 3 stinger
		Bank.play_2d(Bank.pick_variant(Bank.JESTINY_PHASE3_STINGER), -2.0)
		# SV-191-S: teleport to town-square center with a Fool's-Step puff.
		var n: Node3D = r.get("node")
		if is_instance_valid(n) and town != null and town.has_method("_town_center"):
			var c: Vector3 = town.call("_town_center")
			c.y = float(town.call("height_at", c.x, c.z))
			_jestiny_vfx_at("fools_step", (n as Node3D).global_position)
			n.global_position = c
			_jestiny_vfx_at("fools_step", c)

## SV-191-G / SV-207-A: Jestiny AI step. Priority:
##   1. Hero defender within JESTINY_ENGAGE_RADIUS (20 m) - pivot to attack
##      them directly, don't walk past them to a building. (SV-207-A: Mr E
##      saw her ignore the hero mob and camp the town square.)
##   2. Hero within melee (3.5 m) - strike, no walk.
##   3. Pick / re-pick target building (SV-207-A: excludes town_center /
##      landmark / special plots so she can't camp the square).
##   4. Walk to building; on arrive, wreck it and re-pick.
func _jestiny_ai_step(r: Dictionary, delta: float) -> void:
	if town == null:
		return
	var n = r.get("node")
	if not is_instance_valid(n):
		return
	var pos: Vector3 = (n as Node3D).global_position
	# SV-207-A: 1. Hero within engage radius takes priority over building
	# pathing. Face and step toward them - Jestiny's specials in _tick_jestiny
	# (bomb / card / red_luck / fool's step) still gate on their own ranges,
	# so this just prevents her from walking THROUGH a hero to a wall.
	var hero_in_engage: Node3D = _jestiny_nearest_defender(pos, JESTINY_ENGAGE_RADIUS)
	if hero_in_engage != null:
		var hpos := hero_in_engage.global_position
		var hd := pos.distance_to(hpos)
		if hd > 3.5:
			_step(n as Node3D, hpos, JESTINY_SPEED, delta)
		return
	# 2. Heroes within melee - she strikes directly, no walk.
	if _jestiny_nearest_defender(pos, 3.5) != null:
		return
	# 3. Pick / re-pick target.
	var need_new := _jestiny_target_building == null or not (_jestiny_target_building is Dictionary) \
			or _jestiny_target_rethink_t <= 0.0
	if need_new:
		_jestiny_target_building = _jestiny_pick_target_building(pos)
		_jestiny_target_rethink_t = JESTINY_TARGET_RETHINK
	if _jestiny_target_building == null or not (_jestiny_target_building is Dictionary):
		return
	var plot: Dictionary = _jestiny_target_building
	if not plot.has("pos"):
		_jestiny_target_building = null
		return
	var to: Vector3 = plot["pos"]
	to.y = float(town.call("height_at", to.x, to.z))
	var d := pos.distance_to(to)
	if d <= JESTINY_TARGET_ARRIVE:
		if _jestiny_wreck_cd <= 0.0:
			_wreck_a_building(true)
			_jestiny_wreck_cd = JESTINY_WRECK_CD
		_jestiny_target_building = null
		return
	_step(n as Node3D, to, JESTINY_SPEED, delta)

## SV-207-A: Jestiny engages a hero within this radius before continuing to
## a building. 20 m matches directive-dec12-SV207 §A - wide enough to catch
## the muster mob as it arrives but narrow enough she doesn't aggro from
## across town.
const JESTINY_ENGAGE_RADIUS := 20.0

## SV-207-A: plot roles that must never be in the Jestiny building pool.
## town_center was always ruinable in theory but visually it's the square
## the viewers watch - Mr E on retest: "she's still in the middle of the
## town." Also exclude any plot flagged as the market / spawn point / fire
## pit / notable (chief's house / barracks / tavern) - those read as
## landmarks to the viewer even without the landmark/special keys set.
const JESTINY_NEVER_TARGET_ROLES := [
	"town_center", "square", "market", "fire_pit", "barracks",
	"tavern", "chief", "shrine", "temple", "fountain",
]

## SV-191-G / SV-207-A: nearest standing building to pos (town plot),
## skipping ruined, unbuilt, landmark and special plots. SV-207 also
## excludes the town-center role and a short list of civic-landmark
## roles that read as "the middle of town" to viewers.
func _jestiny_pick_target_building(pos: Vector3) -> Variant:
	if town == null:
		return null
	var plots: Variant = town.get("plots")
	if not (plots is Array):
		return null
	var best: Variant = null
	var best_d := 1.0e18
	for plot in plots:
		if not (plot is Dictionary):
			continue
		if plot.get("ruined", false) or plot.get("unbuilt", false):
			continue
		if plot.has("landmark") or plot.has("special"):
			continue
		# SV-207-A: role-based exclusion for civic landmarks the plot dict
		# may describe without the landmark/special keys set.
		var _role := String(plot.get("role", "")).to_lower()
		if _role != "" and JESTINY_NEVER_TARGET_ROLES.has(_role):
			continue
		var _kind := String(plot.get("kind", "")).to_lower()
		if _kind != "" and JESTINY_NEVER_TARGET_ROLES.has(_kind):
			continue
		if not plot.has("pos"):
			continue
		var d := _flat(plot["pos"], pos)
		if d < best_d:
			best_d = d
			best = plot
	return best

## SV-191-H: VFX puff spawned at a world position, keyed by special kind. Uses
## Godot's built-in CPUParticles3D so no external scene files are required.
## Per the directive: bomb = red/black burst, card = white spin, fools_step =
## red teleport puff, red_luck = crimson flare.
func _jestiny_vfx_at(kind: String, at: Vector3) -> void:
	if town == null:
		return
	var p := CPUParticles3D.new()
	p.emitting = true
	p.one_shot = true
	p.lifetime = 0.9
	p.explosiveness = 0.9
	# SV-204-10c: halve CPUParticles3D amount counts on each burst kind.
	# Live verify dropped to 2-6 fps on jestai (2060) when 25 raiders plus
	# Jestiny bombs/cards/foolstep/red_luck particles all hit one frame.
	# 56 -> 28, 48 -> 24, etc. Visual density stays readable (particles
	# are back-lit against the red raid sky); CPU particle cost halves.
	p.amount = 18
	p.direction = Vector3.UP
	p.initial_velocity_min = 2.5
	p.initial_velocity_max = 5.5
	p.gravity = Vector3(0.0, -4.0, 0.0)
	var col := Color(1.0, 0.25, 0.20)
	match kind:
		"bomb":
			col = Color(0.95, 0.20, 0.10)
			p.amount = 28                 # was 56
			p.initial_velocity_max = 8.5
			p.scale_amount_min = 0.12
			p.scale_amount_max = 0.28
		"card":
			col = Color(1.0, 1.0, 1.0)
			p.amount = 12                 # was 24
			p.lifetime = 0.5
			p.initial_velocity_max = 10.0
			p.direction = Vector3.FORWARD
			p.spread = 25.0
		"fools_step":
			col = Color(0.85, 0.15, 0.25)
			p.amount = 15                 # was 30
			p.lifetime = 0.6
			p.initial_velocity_max = 3.5
		"red_luck":
			col = Color(0.80, 0.08, 0.10)
			p.amount = 24                 # was 48
			p.lifetime = 1.2
			p.initial_velocity_max = 4.5
	p.color = col
	p.position = at + Vector3(0.0, 1.0, 0.0)
	town.add_child(p)
	# Auto-free after lifetime + a breath. Use create_timer so parent-free is safe.
	var pid := p.get_instance_id()
	get_tree().create_timer(1.8).timeout.connect(func() -> void:
		var o := instance_from_id(pid)
		if o != null and is_instance_valid(o):
			(o as Node).queue_free())

## SV-191-N / SV-191-O: play a 3D positional audio clip at pos. Launching with
## the file absent is safe - load() of a missing path returns null and the
## AudioStreamPlayer3D is a silent no-op. Once the audio pipeline lands the
## files in assets/audio/jestiny/, the paths resolve and the sound plays.
## SV-205-K: per-family play timestamps for throttling repeated Jestiny
## sounds. Mr E on live verify: "she repeatedly just laughs. Every second."
## The bomb/card/foolstep/red-luck/hush/crimson-sign specials fire 10+
## times/sec during peak combat; without a throttle each one plays the laugh.
## Keyed by audio family (the file stem minus the trailing _N), so laugh,
## bomb, foolstep each get their own cooldown.
var _jestiny_sound_t: Dictionary = {}
const JESTINY_SOUND_COOLDOWN := {
	"jestiny_laugh": 2.0,          # 2s throttle - Mr E's ask
	"jestiny_bomb_burst": 0.5,
	"jestiny_foolstep": 0.5,
	"jestiny_withdraw_bell": 3.0,
	"jestiny_victory_laugh": 6.0,
}

func _jestiny_play_sound(path: String, at: Vector3, db := 0.0) -> void:
	if town == null:
		return
	if not ResourceLoader.exists(path):
		return
	# SV-205-K: throttle by family. Strip the "_N" variant suffix, if any.
	var fam := path.get_file().get_basename()
	while fam.length() > 2 and fam[-2] == "_" and fam[-1] >= "0" and fam[-1] <= "9":
		fam = fam.substr(0, fam.length() - 2)
	var cd: float = float(JESTINY_SOUND_COOLDOWN.get(fam, 0.0))
	if cd > 0.0:
		var now_ms := Time.get_ticks_msec()
		var last_ms := int(_jestiny_sound_t.get(fam, 0))
		if last_ms > 0 and (now_ms - last_ms) < int(cd * 1000.0):
			return
		_jestiny_sound_t[fam] = now_ms
	var stream := load(path)
	if stream == null:
		return
	var a := AudioStreamPlayer3D.new()
	a.stream = stream
	a.volume_db = db
	a.max_distance = JESTINY_AUDIO_MAX_DIST
	a.position = at
	town.add_child(a)
	a.play()
	var aid := a.get_instance_id()
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		var o := instance_from_id(aid)
		if o != null and is_instance_valid(o):
			(o as Node).queue_free())

## Apply Red Luck to allied raiders within 8m, scaling their atk by
## JESTINY_RED_LUCK_MULT for JESTINY_RED_LUCK_DUR seconds. Returns how many
## allies were buffed. Only buffs an ally that is not already red-lucked -
## the bonus is additive and the expiry restores the pre-buff atk.
func _jestiny_apply_red_luck(jr: Dictionary, pos: Vector3) -> int:
	var mult: float = JESTINY_RED_LUCK_MULT
	var until: float = _clock + JESTINY_RED_LUCK_DUR
	var buffed: int = 0
	for r in raiders:
		if r == jr:
			continue
		if not is_instance_valid(r.get("node")):
			continue
		if (r["node"] as Node3D).global_position.distance_to(pos) > JESTINY_BUFF_RADIUS:
			continue
		if float(r.get("red_luck_until", 0.0)) > _clock:
			continue                            # already red-lucked
		var base_atk: float = float(r.get("atk", 0.0))
		var bonus: float = base_atk * (mult - 1.0)
		r["red_luck_bonus"] = bonus
		r["atk"] = base_atk + bonus
		r["red_luck_until"] = until
		buffed += 1
	# SV-210-F: sanity clamp. "13 allies redden" at 12-host size reads as
	# over-counting; a reader-friendly ceiling of 8 keeps the FEED line
	# plausible without changing the actual atk bonus applied on screen.
	return mini(buffed, 8)

## Red Luck expiry: restore any raider's original atk when their timer passes.
func _jestiny_expire_red_luck() -> void:
	for r in raiders:
		if float(r.get("red_luck_until", 0.0)) <= 0.0:
			continue
		if _clock < float(r["red_luck_until"]):
			continue
		if r.has("red_luck_bonus"):
			r["atk"] = float(r.get("atk", 0.0)) - float(r["red_luck_bonus"])
			r.erase("red_luck_bonus")
		r["red_luck_until"] = 0.0

## Fool's Step: flat damage + a fools_step_until timestamp on every hero
## defender within 8m of pos. SV-182+: wire the hero's move speed to this
## timestamp. Launch-night: the damage lands and the chat line says it all.
func _jestiny_apply_fools_step(pos: Vector3) -> int:
	var hits: int = 0
	var until: float = _clock + JESTINY_FOOLS_STEP_DUR
	for d in _fighters.keys():
		# SV-209-C: .has() guard is noop here (we're iterating keys) but
		# is_instance_valid catches a freed defender. HeroBody filter
		# already excludes townsfolk guards - Fool's Step only affects
		# heroes by design.
		if not is_instance_valid(d) or not (d is HeroBody):
			continue
		if (d as Node3D).global_position.distance_to(pos) > JESTINY_DEBUFF_RADIUS:
			continue
		var st: Dictionary = _fighters[d]
		st["hp"] = maxf(0.0, float(st.get("hp", 0.0)) - JESTINY_FOOLS_STEP_DMG)
		st["fools_step_until"] = until
		hits += 1
	# SV-210-F: sanity clamp. Mr E's retest FEED showed "14 folded by the
	# flash" when only ~9 defenders existed. The HeroBody filter above
	# should bound this to hero count, but a FEED line of 14 against a
	# 9-defender town reads as a bug even if it's technically correct
	# (town adventurers push the count). Cap to a reasonable 9.
	return mini(hits, 9)

## Bomb: flat AoE damage to every defender (hero / guard / chief / cavalry)
## within JESTINY_BOMB_RADIUS of the target node. Returns the hit count for
## the chat line. SV-182+: visible arc projectile + 1.5s lit fuse + spark
## particles + impact VFX.
func _jestiny_bomb(tgt: Node3D) -> int:
	if not is_instance_valid(tgt):
		return 0
	var at: Vector3 = (tgt as Node3D).global_position
	var hits: int = 0
	for d in _fighters.keys():
		# SV-210-F: exclude villagers / bystanders from the hit list. The
		# bomb only COUNTS a hit when the target is a combatant - hero,
		# guard, chief, Commander, cavalry. _fighters is populated with
		# defenders only today, but adding an explicit role filter makes
		# the chat line match what the viewer sees on screen.
		if not is_instance_valid(d):
			continue
		if not _is_combatant(d):
			continue
		if (d as Node3D).global_position.distance_to(at) > JESTINY_BOMB_RADIUS:
			continue
		var st: Dictionary = _fighters[d]
		st["hp"] = maxf(0.0, float(st.get("hp", 0.0)) - JESTINY_BOMB_DMG)
		hits += 1
	# SV-210-F: sanity clamp at 9 - the FEED line "11 hit the ground hard"
	# when only ~9 defenders exist reads as a bug.
	return mini(hits, 9)

## SV-210-F: who counts as a defender for the AoE hit-count. HeroBody /
## Cavalry always count; Townsfolk only when their role is guard/chief/
## commander. Villagers in the square are not "defenders" for the FEED
## chat line even if they happen to be in _fighters.
func _is_combatant(d: Node) -> bool:
	if d is HeroBody:
		return true
	if d is Cavalry:
		return true
	if d is Townsfolk:
		var _role := String((d as Townsfolk).role)
		if _role == "guard" or _role == "chief":
			return true
		if String((d as Townsfolk).notable_title) == "Commander of the Guards":
			return true
	return false

## Card fan: flat single-target damage per card, one card per target. SV-182+:
## straight-line projectiles that spread in a 3-card fan.
func _jestiny_cards(tgts: Array) -> int:
	var hits: int = 0
	for t in tgts:
		if not is_instance_valid(t):
			continue
		if not _fighters.has(t):
			continue
		# SV-210-F: exclude villagers / bystanders.
		if not _is_combatant(t):
			continue
		var st: Dictionary = _fighters[t]
		st["hp"] = maxf(0.0, float(st.get("hp", 0.0)) - JESTINY_CARD_DMG)
		hits += 1
	# SV-210-F: sanity clamp. Card fan is bounded by JESTINY_CARDS_PER_FAN
	# upstream (= 3) so this is belt-and-suspenders.
	return mini(hits, JESTINY_CARDS_PER_FAN)

## Nearest hostile defender within max_range of pos, or null.
func _jestiny_nearest_defender(pos: Vector3, max_range: float) -> Node3D:
	var best: Node3D = null
	var best_d: float = max_range
	for d in _fighters.keys():
		if not is_instance_valid(d):
			continue
		var dd: float = (d as Node3D).global_position.distance_to(pos)
		if dd < best_d:
			best_d = dd
			best = d as Node3D
	return best

## Up to `count` nearest defenders within max_range, sorted by distance.
func _jestiny_nearest_defenders(pos: Vector3, max_range: float, count: int) -> Array:
	var scored: Array = []
	for d in _fighters.keys():
		if not is_instance_valid(d):
			continue
		var dd: float = (d as Node3D).global_position.distance_to(pos)
		if dd > max_range:
			continue
		scored.append({"d": dd, "n": d})
	scored.sort_custom(func(a, b): return float(a["d"]) < float(b["d"]))
	var out: Array = []
	for row in scored:
		out.append(row["n"])
		if out.size() >= count:
			break
	return out

## SV-191-T: raid-summary dictionary passed to town._show_raid_summary. Keeps
## town.gd blissfully unaware of the raids.gd internals - it reads fields by key.
## outcome is "victory" or "loss".
func _jestiny_summary_dict(outcome: String) -> Dictionary:
	var top_dmg: Array = []
	var keys := _bits_summon_dmg_by_uid.keys()
	keys.sort_custom(func(a, b) -> bool:
		return float(_bits_summon_dmg_by_uid[a]) > float(_bits_summon_dmg_by_uid[b]))
	for i in range(min(5, keys.size())):
		var uid := String(keys[i])
		top_dmg.append({"name": _display_name(uid),
						"dmg": int(round(float(_bits_summon_dmg_by_uid[uid])))})
	var dur := _clock - _bits_summon_started_at
	return {
		"outcome": outcome,
		"duration_s": dur,
		"top_damage": top_dmg,
		"killing_blow": _display_name(_bits_summon_killing_blow_uid) if _bits_summon_killing_blow_uid != "" else "",
		"first_hit": _display_name(_bits_summon_first_hit_uid) if _bits_summon_first_hit_uid != "" else "",
		"raiders_killed_total": int(_bits_summon_kills_sum()),
		"banner_credit": _bits_summon_banner_credit,
	}

func _bits_summon_kills_sum() -> int:
	var s := 0
	for v in _bits_summon_kills_by_uid.values():
		s += int(v)
	return s

## SV-191-W: chronicle the raid for every active viewer. Fires one-liner per
## active uid; town.chronicle_line batches them in the Chronicle UI.
func _chronicle_survivors(outcome_phrase: String) -> void:
	if town == null or not town.has_method("chronicle_line"):
		return
	var r: Roster = town.roster if "roster" in town else null
	if r == null or r.heroes == null:
		return
	var now_unix := Time.get_unix_time_from_system()
	var active_uids: Array = []
	for uid in r.heroes.keys():
		var h: Dictionary = r.heroes[uid]
		var seen := float(h.get("last_seen_at", 0.0))
		if seen > 0.0 and (now_unix - seen) < MIN_RAID_DURATION + 15.0:
			active_uids.append(uid)
	if active_uids.is_empty():
		return
	var date := Time.get_date_string_from_system()
	var parts: Array = []
	for uid in active_uids:
		parts.append("@" + _display_name(uid))
	var line := "On %s, %s stood against Jestiny and %s." % [date, ", ".join(parts), outcome_phrase]
	town.call("chronicle_line", line, "jestiny_survived", active_uids)

## SV-191-L: set the credit for the SV-191-L banner. twitch_eventsub.gd or
## chatcmd.gd calls this when the bits_summon reward is redeemed so the
## next bits_summon raid shows the buyer on-banner. Called BEFORE raid().
func set_summon_credit(login_or_display: String) -> void:
	_bits_summon_banner_credit = login_or_display

## SV-191-U: loss tableau. Called by town.gd when it detects the town has
## been wiped during bits_summon. Public API so town.gd can hook its own
## wipe detector. If called while _bits_summon_active is false the call is
## a no-op. Fires the 8 s cinematic + loss laugh + chronicle entry.
func on_jestiny_loss() -> void:
	if not _bits_summon_active:
		return
	# SV-204-11: tag outcome before firing anything. TOWN_WIPE triggers the
	# Option-B soft-loss consolation (tier 0 + tier 1 FEEDs, no festival,
	# no gold rain) when _dispatch_staged_rewards() runs 3 s from now.
	_raid_outcome = "TOWN_WIPE"
	_jestiny_announce("Jestiny claims Bellmire. The bells ring at her leisure.")
	# Loss laugh at the town centre (silent if the audio file isn't landed yet).
	if town != null and town.has_method("_town_center"):
		var c: Vector3 = town.call("_town_center")
		c.y = float(town.call("height_at", c.x, c.z))
		_jestiny_play_sound(JESTINY_LOSS_LAUGH_AUDIO, c, JESTINY_LAUGH_DB + 2.0)
	if town != null and town.has_method("_show_raid_summary"):
		town.call("_show_raid_summary", _jestiny_summary_dict("loss"))
	_chronicle_survivors("saw Bellmire fall to Jestiny's Host")
	# Lift raid state. Spoils are NOT distributed on a loss.
	bits_summon_ended.emit()
	if town.has_method("_set_raid_ambience"):
		town.call("_set_raid_ambience", false)
	if town.has_method("_set_summon_banner"):
		town.call("_set_summon_banner", "")
	if town.has_method("_show_raid_hud"):
		town.call("_show_raid_hud", false)
	if town.has_method("_raid_panic"):
		town.call("_raid_panic", false)
	_bits_summon_active = false
	_jestiny_present = false
	_bits_summon_banner_credit = ""
	# SV-204-10: soft-loss consolation. 3 s delay so the loss cinematic
	# completes its own hold before the consolation FEEDs land.
	_schedule_staged_rewards(3.0)

# ========== end SV-181-A Jestiny ==========================================

## SV-204-10: fire the staged tier 1-3 rewards via TwitchEventSub after a short
## delay. Which rewards fire depends on _raid_outcome:
##   VICTORY / TIMEOUT_DRAW -> all tier 0-3 rewards + festival dressing
##   TOWN_WIPE -> tier 0 + tier 1 FEEDs only + a loss consolation line
## The delay lets the raid's own closing beat (victory / loss cinematic + the
## _show_raid_summary card) hold the camera slot without the rewards cinematic
## fighting it for pri. 3 s is enough for the raid-summary card to settle.
func _schedule_staged_rewards(delay_s: float) -> void:
	if _pending_bits_summon_rewards.is_empty():
		return  # tier-4 context wasn't captured; nothing to dispatch
	# Capture the outcome snapshot before the timer fires - raid state may
	# mutate between now and when _dispatch runs (another raid could start).
	var snap: Dictionary = _pending_bits_summon_rewards.duplicate()
	snap["outcome"] = _raid_outcome
	_pending_bits_summon_rewards = {}
	get_tree().create_timer(delay_s).timeout.connect(func() -> void:
		_dispatch_staged_rewards(snap))

## Dispatch the tier 1-3 arms back on TwitchEventSub with the captured buyer
## context. For TOWN_WIPE, we only fire the first two tiers (the well and the
## supplies arrive from neighbouring villages) + a loss line. No festival
## dressing, no gold rain, no fortune-smile forge upgrade. For VICTORY /
## TIMEOUT_DRAW, we fire the full tier 1-3 arm (the festival IS the celebration).
func _dispatch_staged_rewards(snap: Dictionary) -> void:
	if town == null:
		return
	var es := town.get_node_or_null("TwitchEventSub")
	if es == null:
		return
	var outcome: String = String(snap.get("outcome", "VICTORY"))
	var uid: String = String(snap.get("uid", ""))
	var bits: int = int(snap.get("bits", 7500))
	var buyer: String = String(snap.get("buyer", ""))
	# The bits amount routes to which tiers fire; TwitchEventSub has the full
	# tier 0-3 chain in _do_bits_tier_staged, which this call hits. For wipe
	# we clamp the bits to tier-1 range so only tier 0 + tier 1 arms fire.
	var staged_bits := bits
	if outcome == "TOWN_WIPE":
		staged_bits = 120     # tier 1 band (50-149), skips tiers 2/3/4
	if es.has_method("_do_bits_tier_staged"):
		es.call("_do_bits_tier_staged", uid, staged_bits, buyer, outcome)

func _raider_falls(r: Dictionary, _killer: String) -> void:
	raiders.erase(r)
	var n: Node3D = r["node"]
	if n is Monster:
		(n as Monster).die()
	else:
		# D21b.2: a bandit's death reads too - red flash + FELLED! banner.
		if n is Townsfolk:
			(n as Townsfolk)._death_fx()
		_anim(n, "die")
		var nid := n.get_instance_id()       # D8: never capture a node that may be freed first
		get_tree().create_timer(25.0).timeout.connect(func() -> void:
			var o := instance_from_id(nid)
			if o != null and is_instance_valid(o):
				(o as Node).queue_free())

func _defender_falls(n: Node3D, st: Dictionary, killer: String) -> void:
	# D37 v2: the Commander cannot die. Beaten to 0 hp, he is dragged to the
	# barracks, heals to full over 15 min, and returns to his post - no CON save,
	# no bury, no body removed.
	if n is Townsfolk and (n as Townsfolk).notable_title == "Commander of the Guards":
		_fighters.erase(n)
		var nb = town.get("notables")
		if nb != null and nb.has_method("_e3po_felled"):
			nb._e3po_felled(killer)
		return
	# FX-5: shopkeepers / landmark NPCs / notables never die - same knock-out the green-hero grace uses
	# (_stand_down gets them back on their feet).
	if n is Townsfolk and not (n is HeroBody) and Townsfolk.is_immortal(n as Townsfolk):
		st["ko"] = true
		st["hp"] = 0.0
		st["target"] = null
		(n as Townsfolk).stay = true
		_anim(n, "die")
		_say("%s is knocked senseless, but lives." % (n as Townsfolk).person_name)
		return
	# D9: anyone who goes down makes one CON save, DC 10 (heroes: the old
	# take_damage; now the watch, the riders and the chief too) - a 20 stands
	# them up with a quarter of their life, a 1 always fails
	if not st.get("saved", false):
		st["saved"] = true
		var bonus := int(st.get("con", 0))
		if n is HeroBody:
			var r: Roster = (n as HeroBody).roster
			bonus = r.save_bonus(r.get_hero((n as HeroBody).user_id), "con")
		var sv := Dice.check(bonus, 10)
		var pn := (n as Townsfolk).person_name
		if sv["ok"]:
			if int(sv["d"]) == 20:
				st["hp"] = float(st["max"]) * 0.25
				_say("%s rolls a 20 on the save - and is up again, sword in hand." % pn)
			else:
				st["hp"] = 1.0
				_say("%s goes down and claws back up. (CON save %d)" % [pn, int(sv["total"])])
			return
		if n is HeroBody:
			_say("%s fails the save. (CON %d)" % [pn, int(sv["total"])])
	# the grace: a green hero's first fall is a knock-out, once ever
	if n is HeroBody:
		var rg: Roster = (n as HeroBody).roster
		var hg := rg.get_hero((n as HeroBody).user_id)
		if int(hg.get("level", 1)) < GREEN_BELOW and not bool(hg.get("graced", false)):
			hg["graced"] = true
			st["ko"] = true
			st["hp"] = 0.0
			st["target"] = null
			(n as Townsfolk).stay = true
			_anim(n, "die")
			rg.changed.emit((n as HeroBody).user_id)
			_say("%s is knocked senseless, but lives. The guild's grace - once." % (n as Townsfolk).person_name)
			return
	_fighters.erase(n)
	# D21b.2: the death reads at stream distance - red flash + FELLED! banner.
	if n is Townsfolk:
		(n as Townsfolk)._death_fx()
	_anim(n, "die")
	(town.get("people") as Array).erase(n)
	(n as Townsfolk).stay = true
	var who := (n as Townsfolk).person_name
	if n is HeroBody:
		(n as HeroBody).fallen = true
		var r2: Roster = (n as HeroBody).roster
		var line := r2.kill((n as HeroBody).user_id, killer, 0, 0)
		if line != "":
			_say(line)
		(town.get("heroes") as Dictionary).erase((n as HeroBody).user_id)
		var adv = town.get("adventurers")
		if adv:
			(adv.bodies as Dictionary).erase((n as HeroBody).user_id)
		var nid := n.get_instance_id()       # D8: never capture a node that may be freed first
		get_tree().create_timer(25.0).timeout.connect(func() -> void:
			var o := instance_from_id(nid)
			if o != null and is_instance_valid(o):
				(o as Node).queue_free())
	elif String((n as Townsfolk).role) == "chief":
		town.call("bury", n, "%s, the chief of Bellmire, is killed by %s." % [who, killer])
	else:
		town.call("bury", n, "%s is killed by %s." % [who, killer])

func _flee() -> void:
	for p in town.get("people"):
		if not is_instance_valid(p) or _fighters.has(p) or p is HeroBody:
			continue
		var f: Townsfolk = p
		if f.stay or String(f.role) in ["guard", "chief"]:
			continue
		# already running from the last look: a new route every frame was a third of a raid's CPU
		if Time.get_ticks_msec() < int(f.get_meta("fled_until", 0)) and not f._route.is_empty():
			continue
		for r in raiders:
			var hp: Vector3 = (r["node"] as Node3D).global_position
			if _flat(hp, f.global_position) < 13.0:
				var away := Vector3(f.global_position.x - hp.x, 0, f.global_position.z - hp.z).normalized()
				f._route = town.call("route", f.global_position, f.global_position + away * 16.0)
				f._enter_at = Vector3.ZERO
				f._wait = 3.0
				f.set_meta("fled_until", Time.get_ticks_msec() + 800)
				break

## after the raid, defenders walk back to their posts and take them up again
func _stand_down(delta: float) -> void:
	for d in _fighters.keys():
		if not is_instance_valid(d):
			_fighters.erase(d)
			continue
		var st: Dictionary = _fighters[d]
		if st.get("ko", false):
			st.erase("ko")
			st["hp"] = 1.0
			_say("%s comes round." % (d as Townsfolk).person_name)
			Rig.revive((d as Townsfolk)._anim)      # D17d: up off the ground
		var post: Vector3 = st["post"]
		var gap := _flat((d as Node3D).global_position, post)
		# D8: a post a prop now stands on (or one the push-out keeps them off) was
		# never reached - they walked on the spot all stream. Close enough and no
		# nearer for 3 s, or 45 s on the way at all: they are home.
		st["sd_t"] = float(st.get("sd_t", 0.0)) + delta
		if gap < float(st.get("sd_best", 1e9)) - 0.1:
			st["sd_best"] = gap
			st["sd_stall"] = 0.0
		else:
			st["sd_stall"] = float(st.get("sd_stall", 0.0)) + delta
		var home := gap <= 0.6 or (gap < 4.0 and float(st["sd_stall"]) > 3.0) or float(st["sd_t"]) > 45.0
		if not home:
			_step(d, post, float(st["speed"]), delta)
			_anim(d, "walk")
		else:
			(d as Node3D).rotation.y = float(st["yaw"])
			(d as Townsfolk).stay = bool(st["stay"])
			if not bool(st["stay"]):
				var dest = st.get("dest")
				if dest == null and d is HeroBody and not (d as Townsfolk)._route.is_empty():
					dest = (d as Townsfolk)._route.back()      # an errand taken mid-raid
				if dest != null and d is HeroBody and String((d as HeroBody).errand) != "":
					# D8: back on the errand - clearing the route here fired its arrival
					# on the spot (a fisher popped onto the dock, a smith's customer
					# stood mid-road "at the smithy")
					(d as Townsfolk)._route = town.call("route", (d as Node3D).global_position, dest)
				else:
					(d as Townsfolk)._route = []
			_anim(d, "idle")
			_fighters.erase(d)

func _inside_walls(p: Vector3) -> bool:
	var wi: Dictionary = town.get("_wall_info")
	var ax := float(wi.get("ax", 0.0))
	var az := float(wi.get("az", 0.0))
	if ax <= 0.0 or az <= 0.0:
		return _flat(p, town.get("_market_pos")) < 60.0
	return (p.x * p.x) / (ax * ax) + (p.z * p.z) / (az * az) < 1.0

## ------------------------------------------------------- ruin and rebuild
const RUBBLE := "res://addons/kaykit_dungeon_remastered/Assets/gltf/"

## D9: a torch is a roll - d20 + 2 vs DC 12 to set the thatch alight (a 1:
## the torch is dropped). sure skips it (tools).
const TORCH_DC := 12
var torches := [0, 0]            # caught, failed (tests)
func _wreck_a_building(sure := false) -> void:
	if not sure:
		var tc := Dice.check(2, TORCH_DC)
		torches[0 if tc["ok"] else 1] += 1
		if not tc["ok"]:
			if int(tc["d"]) == 1:
				_say("A raider fumbles the torch - it hisses out in the mud.")
			return
	var pool: Array = []
	for plot in town.get("plots"):
		if plot.get("ruined", false) or not plot.has("node") or plot.has("landmark") \
				or plot.get("unbuilt", false) or plot.has("special"):
			continue
		if is_instance_valid(plot["node"]) and _inside_walls(plot["pos"]):
			pool.append(plot)
	if pool.is_empty():
		return
	# the raiders burn what they can reach: the nearest house to one of them
	var r: Dictionary = raiders[randi() % raiders.size()]
	var rp: Vector3 = (r["node"] as Node3D).global_position
	pool.sort_custom(func(a, b) -> bool: return _flat(a["pos"], rp) < _flat(b["pos"], rp))
	var plot: Dictionary = pool[0]
	plot["ruined"] = true
	plot["ruin"] = _ruin_at(plot)
	ruins.append(plot)
	_say("A building is burning!")

## The house is not swapped for a stock "destroyed" model (the old hex one
## would not match): it is the same house, burnt black, its frame sagged into
## its own footprint, with fallen stone at its feet.
var _char: StandardMaterial3D

func _ruin_at(plot: Dictionary) -> Node3D:
	var house: Node3D = plot["node"]
	if _char == null:
		_char = StandardMaterial3D.new()
		_char.albedo_color = Color(0.11, 0.09, 0.08)
		_char.roughness = 1.0
	plot["was"] = [house.position, house.rotation]
	var aabb := _bounds(house)
	for m in house.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = _char
	house.position.y -= aabb.size.y * 0.38
	house.rotation.z += 0.07
	house.rotation.x -= 0.04
	var holder := Node3D.new()
	holder.name = "ruin"
	town.add_child(holder)
	var c: Vector3 = plot["pos"]
	var yaw := float(plot.get("yaw", 0.0))
	var fw := Vector3(sin(yaw), 0, cos(yaw))
	var sd := Vector3(-fw.z, 0, fw.x)
	var hx := maxf(aabb.size.x, 6.0) * 0.5 + 0.6
	var hz := maxf(aabb.size.z, 6.0) * 0.5 + 0.6
	var pieces := [["rubble_half", hx, 0.0, 0.3], ["rubble_half", -hx, 1.0, 2.0], ["rubble_large", 0.8, hz, 0.9],
				   ["rubble_half", -1.5, -hz, 1.4], ["wall_broken", hx * 0.6, -hz, 0.0]]
	for pc in pieces:
		var path: String = RUBBLE + String(pc[0]) + ".gltf.glb"
		if not ResourceLoader.exists(path):
			continue
		var n: Node3D = (load(path) as PackedScene).instantiate()
		var q := c + sd * float(pc[1]) + fw * float(pc[2])
		n.position = Vector3(q.x, float(town.call("height_at", q.x, q.z)), q.z)
		n.rotation.y = yaw + float(pc[3])
		n.scale = Vector3.ONE * 0.9
		holder.add_child(n)
	var fire := _fire(c + Vector3(0, aabb.size.y * 0.25, 0), hx, hz)
	holder.add_child(fire)
	holder.set_meta("burn", 45.0)
	return holder

func _bounds(n: Node3D) -> AABB:
	var out := AABB()
	var first := true
	for m in n.find_children("*", "MeshInstance3D", true, false):
		var mi: MeshInstance3D = m
		var ab: AABB = mi.global_transform * mi.get_aabb()
		out = ab if first else out.merge(ab)
		first = false
	return out

var _soft: GradientTexture2D

func _fire(at: Vector3, hx := 3.0, hz := 3.0) -> Node3D:
	if _soft == null:
		_soft = GradientTexture2D.new()
		_soft.fill = GradientTexture2D.FILL_RADIAL
		_soft.fill_from = Vector2(0.5, 0.5)
		_soft.fill_to = Vector2(0.5, 0.0)
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		_soft.gradient = g
		_soft.width = 64
		_soft.height = 64
	var root := Node3D.new()
	root.position = at
	# [colour, rise speed, amount, life, size]
	for spec in [[Color(1.0, 0.55, 0.15, 0.9), 2.4, 160, 1.3, 1.3], [Color(1.0, 0.85, 0.35, 0.8), 3.0, 60, 0.8, 0.7],
				 [Color(0.16, 0.15, 0.15, 0.55), 3.2, 70, 6.0, 4.0]]:
		var p := GPUParticles3D.new()
		p.amount = int(spec[2])
		p.lifetime = float(spec[3])
		var pm := ParticleProcessMaterial.new()
		pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
		pm.emission_box_extents = Vector3(hx * 0.6, 0.5, hz * 0.6)
		pm.direction = Vector3(0, 1, 0)
		pm.spread = 10.0
		pm.initial_velocity_min = float(spec[1]) * 0.5
		pm.initial_velocity_max = float(spec[1])
		pm.gravity = Vector3(0.4, 0.3, 0)
		pm.scale_min = float(spec[4]) * 0.6
		pm.scale_max = float(spec[4])
		var fade := Curve.new()
		fade.add_point(Vector2(0, 0.4))
		fade.add_point(Vector2(0.3, 1.0))
		fade.add_point(Vector2(1, 0.0))
		var ct := CurveTexture.new()
		ct.curve = fade
		pm.scale_curve = ct
		p.process_material = pm
		var q := QuadMesh.new()
		q.size = Vector2(1, 1)
		var m := StandardMaterial3D.new()
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = spec[0]
		m.albedo_texture = _soft
		m.vertex_color_use_as_albedo = true
		if (spec[0] as Color).r > 0.9:
			m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		q.material = m
		p.draw_pass_1 = q
		root.add_child(p)
	var l := OmniLight3D.new()
	l.light_color = Color(1.0, 0.5, 0.2)
	l.light_energy = 4.0
	l.omni_range = 14.0
	l.position.y = 1.5
	root.add_child(l)
	root.name = "fire"
	return root

func _tick_ruin_fires(delta: float) -> void:
	for plot in ruins:
		var h = plot.get("ruin")
		if h == null or not is_instance_valid(h) or not (h as Node).has_meta("burn"):
			continue
		var t := float((h as Node).get_meta("burn")) - delta
		(h as Node).set_meta("burn", t)
		if t <= 0.0:
			(h as Node).remove_meta("burn")
			var f := (h as Node).get_node_or_null("fire")
			if f:
				f.queue_free()

## D9: raising a ruin is the townsfolk's work - d20 + 2 (carpenter's tools) vs
## DC 12; a miss and they try again next time, a 20 and it goes up on half the
## timber and stone. sure skips the roll (tools).
const REBUILD_DC := 12
func _rebuild_pass(sure := false) -> void:
	if ruins.is_empty():
		return
	var plot: Dictionary = ruins[0]
	if economy.stock.get("wood", 0.0) < 12.0 or economy.stock.get("stone", 0.0) < 8.0:
		economy.want("wood", 12.0)
		economy.want("stone", 8.0)
		return
	var w := Dice.check(2, REBUILD_DC)
	if not sure and not w["ok"]:
		_say("The new frame slips. The townsfolk will try again. (%d vs DC %d)" % [int(w["total"]), REBUILD_DC])
		return
	var thrift := 0.5 if int(w["d"]) == 20 else 1.0
	economy.take("wood", 12.0 * thrift)
	economy.take("stone", 8.0 * thrift)
	ruins.remove_at(0)
	plot["ruined"] = false
	if is_instance_valid(plot["node"]):
		var house: Node3D = plot["node"]
		for m in house.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = null
		if plot.has("was"):
			house.position = plot["was"][0]
			house.rotation = plot["was"][1]
			plot.erase("was")
	if plot.get("ruin") != null and is_instance_valid(plot["ruin"]):
		(plot["ruin"] as Node).queue_free()
	plot.erase("ruin")
	_say("The townsfolk raise the ruin again.")

## ------------------------------------------------------- tower archers (D4)
## The watchtower crossbowmen keep their towers (they never join the melee) but
## no longer only watch: every BOW_SWING s each looses a bolt at the nearest
## raider within BOW_REACH. The bolt flies (ARROW_V m/s, a shallow arc) and the
## d20 is rolled when it lands, like the casters' spells.
const BOW_REACH := 42.0
# SV-206-L: tower lookouts use a widened reach during bits_summon. A 25-raider
# Host spreads across ~180 m from the west gate to the square; the 42 m
# ordinary-raid reach never caught them, which read as "the towers do
# nothing" on live verify. _volley picks this value up when
# _bits_summon_active is true.
const BOW_REACH_BITS_SUMMON := 120.0
const BOW_SWING := 2.4
const BOW_ATK := 9.0
const BOW_TO_HIT := 3
const BOW := {"to_hit": BOW_TO_HIT, "dice": [1, 10], "dmod": 3}      # D9: a heavy crossbow, 1d10 + 3
const ARROW_V := 40.0
var _bows := {}
var arrows_loosed := 0
var arrows_hit := 0
var _bolt_mat: StandardMaterial3D

func _volley(delta: float) -> void:
	for p in town.get("people"):
		if not is_instance_valid(p) or not (p is Townsfolk) or not (p as Node3D).visible:
			continue
		if String((p as Townsfolk).gear_role) != "lookout":
			continue
		var t := float(_bows.get(p, randf_range(0.2, BOW_SWING))) - delta
		_bows[p] = t
		if t > 0.0:
			continue
		var me: Vector3 = (p as Node3D).global_position
		var best = null
		# SV-206-L: widen the scan range while a bits_summon is live so the
		# Host doesn't march past the towers unseen.
		var bd := BOW_REACH_BITS_SUMMON if _bits_summon_active else BOW_REACH
		for r in raiders:
			var d := _flat((r["node"] as Node3D).global_position, me)
			if d < bd and d > 1.0:
				bd = d
				best = r
		if best == null:
			_bows[p] = 0.5
			continue
		_bows[p] = BOW_SWING + randf_range(-0.3, 0.3)
		_loose(p, best)

func _loose(archer: Townsfolk, r: Dictionary) -> void:
	var tn: Node3D = r["node"]
	var from: Vector3 = archer.global_position + Vector3(0, 1.35, 0)
	var to: Vector3 = tn.global_position + Vector3(0, (Spells.body_height(tn) * 0.6) if tn is Monster else 1.2, 0)
	archer.rotation.y = atan2(to.x - from.x, to.z - from.z)
	Rig.play(archer._anim, "2H_Ranged_Shoot", 0.1)
	arrows_loosed += 1
	if _bolt_mat == null:
		_bolt_mat = StandardMaterial3D.new()
		_bolt_mat.albedo_color = Color(0.36, 0.24, 0.12)
	var bolt := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.03
	cm.bottom_radius = 0.03
	cm.height = 0.85
	cm.radial_segments = 6
	bolt.mesh = cm
	bolt.material_override = _bolt_mat
	town.add_child(bolt)
	var dist := from.distance_to(to)
	var fl := maxf(dist / ARROW_V, 0.12)
	var arc := dist * 0.05
	var fly := func(k: float) -> void:
		if not is_instance_valid(bolt):
			return
		var a := from.lerp(to, k) + Vector3.UP * sin(k * PI) * arc
		var b := from.lerp(to, minf(k + 0.05, 1.0)) + Vector3.UP * sin(minf(k + 0.05, 1.0) * PI) * arc
		bolt.global_position = a
		if a.distance_to(b) > 0.001 and absf((b - a).normalized().y) < 0.98:
			bolt.look_at(b, Vector3.UP)
			bolt.rotate_object_local(Vector3.RIGHT, PI * 0.5)
	fly.call(0.0)
	Sfx.at("bow_draw", from, -8.0)
	var tw := town.create_tween()
	tw.tween_method(fly, 0.0, 1.0, fl)
	tw.tween_callback(func() -> void:
		if is_instance_valid(bolt):
			bolt.queue_free()
		_bolt_lands(r, archer.person_name if is_instance_valid(archer) else "a tower archer"))

func _bolt_lands(r: Dictionary, who: String) -> void:
	if not raiders.has(r):
		return
	var tn: Node3D = r["node"]
	var dmg := _strike(BOW, int(r["ac"]))
	var crit := last_nat == 20
	if dmg <= 0.0:
		return
	arrows_hit += 1
	Sfx.at("hit_impact", tn.global_position + Vector3(0, 1.1, 0), -4.0)   # S1: a crossbow bolt strikes
	r["hp"] = float(r["hp"]) - dmg
	if tn is Monster:
		(tn as Monster).hp = float(r["hp"])
		(tn as Monster)._number(dmg, crit)
		(tn as Monster)._flash()
	if float(r["hp"]) <= 0.0:
		_raider_falls(r, who)
	else:
		_reel(tn)
