# ICONS-22 FISHING (hub_fishing_text, The Ford)
8 icons, 64px (128px source downsample), assets/icons/fishing + web/icons/fishing. Generator: tools/art/hubicons22.py (framework of hubicons21).
Keys: fish_cast, fish_bait, fish_catch, fish_low, fish_still, fish_high, fish_sell, fish_record.
Wear is a variable: the same ford at three river states (fish_low stones showing and mud cracked, fish_still stones just dry, fish_high brown water over the stones, only the gauge post notches left). Plainness: the thing itself, no figures.
Fit: each icon fit to frame (span >= .6), blank + border asserted at 256 and 128, subject-without-plinth fraction gated > .05 (fish_bait enlarged 1.5x after failing at .047). Front/side/back sheet: renders/art/hub22_icons/_views_front_side_back.png (looked at: high, catch, sell, cast; earlier pass bait, low, record).
Fixed on look: flood water read as a tan slab (glossy) -> matte dark brown + foam rings; fish tail slab shrunk.
WIRING (hub): paintFishing can use icons/fishing/<key>.png; river state -> fish_low/fish_still/fish_high (river_low/river_still/river_high), rod_line->fish_cast, bait_title->fish_bait, catch_line->fish_catch, sell_title->fish_sell, record_title->fish_record.
