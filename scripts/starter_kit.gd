class_name StarterKit
## System 14: the starting loadout every new hero receives at enlistment.
## A single source of truth for initial gear so values are easy to find and
## tune without digging through Roster.fresh().
##
## Called from Roster.fresh() after the hero dict is built. The existing
## enlist path (chatcmd.gd _enlist -> roster.fresh, hub_actions.gd enlist
## -> translate -> chat_line -> roster.fresh) is the hook point.

const WEAPON := 1       # plain steel (Roster.WEAPONS[1])
const ARMOUR := 1       # leather (Roster.ARMOUR[1])
const GOLD := 50       # FIX-STARTER (Dec 14 live): enough for a bunk at the inn (25g) + a healing or two
const POTIONS := 1      # one healing potion
const OIL := 2          # two flasks of lamp oil

## Apply the starter kit to a freshly created hero dict.
static func equip(h: Dictionary) -> void:
    h["weapon"] = WEAPON
    h["armour"] = ARMOUR
    h["gold"] = GOLD
    h["potions"] = POTIONS
    h["oil"] = OIL
    # FX-27 prep: mark that the kit has been handed out, so the hub Starter
    # tab can distinguish 'kit received' from 'hero exists but never got one'
    # (lets the hub paintStarter() render a filled card instead of "unpublished").
    h["kit_given"] = true
