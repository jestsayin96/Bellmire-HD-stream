extends RefCounted
## What each calling swings with, in turn. One table for every fight a hero's body is in (the arena, the road, the wild),
## so a fight is always SEEN: no blow lands, and nothing is paid, without a swing on screen.
const TABLE := {
	"knight": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop", "1H_Melee_Attack_Stab"],
	"warden": ["1H_Melee_Attack_Slice_Horizontal", "1H_Melee_Attack_Chop", "Block_Attack", "1H_Melee_Attack_Slice_Diagonal"],
	"barbarian": ["2H_Melee_Attack_Chop", "2H_Melee_Attack_Slice", "1H_Melee_Attack_Slice_Horizontal"],
	"rogue": ["1H_Melee_Attack_Stab", "Dual_Attack", "1H_Melee_Attack_Slice_Diagonal"],
	"duelist": ["Dual_Attack", "1H_Melee_Attack_Stab", "1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Stab", "1H_Melee_Attack_Slice_Horizontal"],
	"ranger": ["2H_Ranged_Shoot", "2H_Ranged_Shoot", "2H_Ranged_Reload"],
	"mage": ["Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Shoot"],
	"sage": ["Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Shoot"],
	"druid": ["Spellcast_Raise", "Spellcast_Shoot", "Spellcast_Shoot"],
	"warlock": ["Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Shoot"],
	"necromancer": ["Spellcast_Shoot", "Spellcast_Raise", "Spellcast_Shoot"],
	"cleric": ["Spellcast_Raise", "1H_Melee_Attack_Chop", "Spellcast_Shoot"],
	"paladin": ["1H_Melee_Attack_Slice_Diagonal", "1H_Melee_Attack_Chop", "Block_Attack"],
	"monk": ["Unarmed_Melee_Attack_Punch_A", "Unarmed_Melee_Attack_Kick", "Unarmed_Melee_Attack_Punch_A"],
	"bard": ["1H_Melee_Attack_Stab", "Spellcast_Raise", "1H_Melee_Attack_Slice_Diagonal"],
}

## the next swing for this class; `n` counts the fighter's swings
static func clip(cls: String, n: int) -> String:
	var l: Array = TABLE.get(cls, TABLE["knight"])
	return String(l[n % l.size()])
