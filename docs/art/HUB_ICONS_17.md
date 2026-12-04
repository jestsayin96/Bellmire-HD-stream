# HUB ICONS 17 - Viewer Shops, Dice Table, Guild (Systems 29 / dice / 35)

14 icons, 128px PNG, delivered to `assets/icons/{shops,dice,guild}/` and `web/icons/{shops,dice,guild}/`.
Generator: `tools/art/hubicons17.py` (framework of hubicons16). Renders: `renders/art/hub17_icons/`.

## Wear rule (plainness is the voice; wear is a variable)
- Stall: shuttered = rope, plank, padlock (tier 1); open = canvas awning (tier 2); stocked = oak, gilt sign, shelf (tier 3); sold out = bare trestle and a fat purse (tier 1).
- Dice: stake is plain wood and bronze; a win is gilt coin stacks; a loss is a tipped cup and snake eyes; a tie is two equal silver stacks.
- Guild rank: hemp cord (recruit) -> pewter badge (member) -> silver badge and red ribbon (officer) -> gilt chain and wax-red signet (leader). Vault empty vs full.
No figures; the thing itself.

## Fit proof
Rendered on the standard plinth, orthographic, front / side / back (`_views_front_side_back.png`, worst cases: shop_closed, dice_lose, guild_leader, guild_vault_full, then dice_stake/win/tie, shop_sold). First pass had dice pips unreadable at 128px; dice enlarged and re-rendered.
Blank-and-border asserts pass on 256 and 128 (opaque > 4%, border alpha < .02), span > .6, subject (plinth hidden) > 5%.

| key | name | rarity | opaque | span | subject |
|---|---|---|---|---|---|
| shop_closed | Stall: Shuttered | common | 0.234 | 0.637 | 0.165 |
| shop_open | Stall: Open | uncommon | 0.283 | 0.684 | 0.163 |
| shop_stocked | Stall: Stocked | rare | 0.294 | 0.703 | 0.172 |
| shop_sold | Stall: Sold Out | common | 0.222 | 0.637 | 0.094 |
| dice_stake | Dice: Stake | common | 0.168 | 0.645 | 0.121 |
| dice_win | Dice: Won | rare | 0.188 | 0.645 | 0.147 |
| dice_lose | Dice: Lost | common | 0.174 | 0.645 | 0.133 |
| dice_tie | Dice: Tie | uncommon | 0.163 | 0.645 | 0.122 |
| guild_recruit | Guild: Recruit | common | 0.231 | 0.637 | 0.117 |
| guild_member | Guild: Member | uncommon | 0.199 | 0.648 | 0.051 |
| guild_officer | Guild: Officer | rare | 0.206 | 0.66 | 0.077 |
| guild_leader | Guild: Leader | very rare | 0.199 | 0.668 | 0.069 |
| guild_vault_empty | Guild Vault: Empty | common | 0.263 | 0.637 | 0.192 |
| guild_vault_full | Guild Vault: Full | rare | 0.263 | 0.637 | 0.192 |

## Wiring (game build / hub)
Hub panels `hub_shops_text`, `hub_viewershop_text`, `hub_dice_text`, `hub_guild_text` can show these by key: `shop_*`, `dice_*`, `guild_*`. Nothing wired by art.
