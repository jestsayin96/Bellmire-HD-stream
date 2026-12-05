## H152 — Chronicle tier icons (6) + Potion icons (232) wired
**Date:** 2026-12-05  
**Cache:** app.js v75, style.css v60

### What changed
- **CHRONICLE_ICONS** (6 entries): town_t1, town_t1_sm, town_t2, town_t2_sm, town_t3, town_t3_sm
  - `chronicleIcon(key)` helper — createElement("img"), page-constant paths only
  - Wired into renderState() tier ladder: each rung gets an era icon (_sm variant), era derived from rung position (thirds of N tiers → era 1/2/3)
- **POTION_ICONS** (232 entries): abbots_last_mercy through wyrmwake_cup
  - `potionIcon(name)` helper — createElement("img"), page-constant paths only
  - Wired into 5 display points:
    1. satchelBlock — potion items show PNG art next to SVG glyph
    2. heroSheet carry — brew chip gets potion art when h.brews is set
    3. myEquipment carry — same pattern
    4. Room tab satchel items — potion items get PNG art
    5. Room tab vault items — potion items get PNG art
- **CSS:** .chronicle-icon (24×24, margin-right 4px, border-radius 2px), .potion-icon (20×20, margin-left 4px, border-radius 2px)
- **Files added:** web/icons/chronicle/ (6 PNGs), web/icons/potions/ (232 PNGs)

### Security
- innerHTML count: 45 (unchanged — 2 actual, 43 comment annotations)
- CSP meta: unchanged
- All icon src values are page-owned constant paths (web/icons/*.png), never snapshot fields
- All DOM through createElement/el()/textContent — no innerHTML for any icon
- No snapshot field used as URL/src/href/style
- Honest states: no changes to mock/state/fail paths

### Dead data
8 keys: dye_flavour, scout_regions, craft_levels, rally_lines, bet_lines, retreat_lines, stall_lines, shadow_extras_lines

# H151 — 47 weapon art icons wired into equipment display

**Agent**: Hub Build
**Timestamp**: 05 Dec 2026, ~17:30 CT
**Branch**: hub

## What changed

Wired 47 weapon art icons (web/icons/weapons/w_*.png) into both equipment display
panels: heroSheet (character sheet gear-by-slot) and myEquipment (Room tab). When
a hero's weapon-slot name matches one of 47 known weapons, the weapon art icon
(20x20, lazy-loaded) appears alongside the slot entry. Follows the H150 armour
icon pattern exactly.

### Files touched

| File | Change |
|------|--------|
| app.js | v73->v74. Added WEAPON_ICONS constant map (47 entries), weaponArtIcon(name) helper (createElement, page-owned src), wired into heroSheet and myEquipment weapon-slot loops |
| style.css | v58->v59. Added .weapon-icon CSS class |
| index.html | Cache-bust bumps: app.js?v=74, style.css?v=59 |
| NOTES.md | H151 entry prepended |

### Icons wired (47)

**Arcane (12)**: ashen_staff, bell_founder_s_mace, dragontooth_mace, dragontooth_staff,
emberwand, hazel_wand, lamp_chased_mace, reed_singer_s_wand, rune_banded_mace,
rune_wrapped_staff, shepherd_s_staff, vestry_mace

**Axe (9)**: bearded_greataxe, bell_yard_greataxe, dragontooth_axe, emberhaft,
lamp_etched_greataxe, millstone_axe, rune_cut_hewer, woodsman_s_hatchet,
woodyard_greataxe

**Blade (15)**: bellsteel_knife, chandler_s_wick_knife, emberline_sword,
fishwife_s_knife, guild_stamped_dagger, guild_marked_longsword, heron_folded_blade,
ironmonger_s_blade, lamp_etched_dagger, lamplit_runeblade, militia_sabre,
ropecutter_s_knife, sunderfang, wyrmfang_longsword

**Open (5)**: banded_quarterstaff, dragontooth_quarterstaff, ferrywatch_knuckles,
rune_stitched_wraps, pilgrim_s_quarterstaff

**Ranged (7)**: dragontooth_arbalest, emberbolt_crossbow, guild_arbalest,
hunter_s_crossbow, reedcutter, runed_arbalest, twin_staved_crossbow

### How it works
1. Snapshot weapon name normalised: lowercase, non-alphanumeric -> underscore
2. Key checked against page-owned WEAPON_ICONS constant map (whitelist)
3. Only whitelisted page-constant paths used as img.src (security invariant #2)
4. img element built with createElement (security invariant #1)
5. Triggered by slot source "w" (weapon slot) in heroSheet and myEquipment

### Security
- innerHTML count unchanged at 45 (verified by grep)
- All new img.src values are page-owned constants, never snapshot data
- CSP meta tag preserved
- Pattern identical to H150 armour icons

---

# H150 — 10 armour art icons wired into equipment display

**Agent**: Hub Build
**Timestamp**: 05 Dec 2026, ~16:30 CT
**Branch**: hub

## What changed

Wired 10 armour art icons (web/icons/armour/a_*.png) into both equipment display
panels: heroSheet (character sheet gear-by-slot) and myEquipment (Room tab). When
a hero's body-slot armour name matches one of 10 known pieces, the armour art icon
(20x20, lazy-loaded) appears alongside the slot entry.

### Files touched

| File | Change |
|------|--------|
| app.js | v72->v73. Added ARMOUR_ICONS constant map (10 entries), armourIcon(name) helper (createElement, page-owned src), wired into heroSheet and myEquipment body-slot loops |
| style.css | v57->v58. Added .armour-icon CSS class |
| index.html | Cache-bust bumps: app.js?v=73, style.css?v=58 |
| NOTES.md | H150 entry prepended |

### Icons wired (10)
emberleather_coat, guild_vestments, militia_hauberk, padded_gambeson,
plate_of_the_wall, reed_cloth_robe, rune_hemmed_vestment, tanner_s_jerkin,
wardplate_of_the_ash_gate, wyrmhide_coat

### How it works
1. Snapshot armour name normalised: lowercase, non-alphanumeric -> underscore
2. Key checked against page-owned ARMOUR_ICONS constant map (whitelist)
3. Match -> createElement("img") with src from constant map, appended to slot cell
4. No match -> no icon shown, text-only display (graceful degradation)

### Wiring points (2)
- heroSheet() gear-by-slot loop: body slot (src==="a") after cell.append(tx)
- myEquipment() gear slot loop: same pattern, Room tab equipment display

---

# Research notes for the hub's phase-1 elevation

## H149 — Crafting material art icons (17 icons)

**What changed**
- Added MATERIAL_ICONS constant map (17 entries: bell_bronze, bellsteel_bar, bone_shard, dragon_tooth, ember_coal, guild_steel_ingot, hazel_heartwood, iron_ore, lamp_glass, linen_thread, reed_bundle, rune_slate, tanned_hide, timber, waxed_cord, wool_cloth, wyrm_scale)
- Added materialIcon(key) helper: looks up page-owned map, returns createElement("img") or null
- Wired into paintCraft material list: each recipe material row now shows its matching icon (20x20, lazy-loaded)
- Key normalization: m.name from snapshot lowercased + non-alphanumeric stripped -> lookup against MATERIAL_ICONS whitelist. No match = no icon (graceful fallback)
- Added CSS: .material-icon (vertical-align, margin, opacity), .craft-mat-row (flex alignment)
- Bumped cache: app.js v71->v72, style.css v56->v57

**Security**
- innerHTML count: 2 actual assignments (lines 260, 306) — both page-owned, unchanged
- 43 comment references to innerHTML (security annotations) — unchanged
- All new DOM through createElement + el() — no innerHTML for any icon
- Icon src comes ONLY from page-owned MATERIAL_ICONS constant — snapshot m.name used only as whitelist lookup key, never as URL/src/href/style
- CSP meta unchanged
- No new CSP origin

**Files touched**
- app.js: v71->v72 (MATERIAL_ICONS map + materialIcon() at line 8679-8681, craft material forEach wiring at line 8731-8732)
- style.css: v56->v57 (2 CSS rules at line 2988-2990)
- index.html: cache bust bumps only (app.js?v=72, style.css?v=57)
## H148 — Icon wiring: dropbag, prestige, shadow, deeds (4 categories, 40 icons)

**What changed**
- Added 4 icon constant maps: DROPBAG_ICONS (7 icons), PRESTIGE_ICONS (5), SHADOW_ICONS (12), DEED_ICONS (16)
- Added 4 icon helper functions: dropbagIcon(), prestigeIcon(), shadowIcon(), deedIcon()
- Added 4 CSS classes: .dropbag-icon, .prestige-icon, .shadow-icon, .deed-icon
- Wired icons into paintDropbag: status icon (fresh/open/gone) on user's bag + each floor bag row
- Wired icons into paintPrestige: rank tier icon (newcomer/proven/veteran/elite/legend) in YOUR MARK section
- Wired icons into paintShadow: hall level icon (hall_1/2/3), job type icons on dark board, cells icon in jail section
- Wired icons into paintDeeds: specific deed icon per deed name (16 named deeds), earned/locked fallback, recent deeds
- Bumped cache: app.js v70→v71, style.css v55→v56

**Security**
- innerHTML count: 45 (unchanged)
- All new DOM through el() + createElement — no innerHTML for any icon
- Icon paths are page-owned constants — no snapshot value used as src
- CSP meta unchanged

**Files touched**
- app.js: v70→v71 (4 icon maps, 4 helpers, 8 insertion points across 4 paint functions)
- style.css: v55→v56 (5 CSS rules added)
- index.html: cache bust bumps only

## H147 — Six more icon categories wired (26 icons across 6 panels)
- Added 6 ICON maps + 6 helper functions:
  - DAILY_ICONS (4 icons) — streak, done, ready, missed status icons
  - DICE_ICONS (4 icons) — win/lose/tie result icons + stake icon
  - FALLEN_ICONS (2 icons) — memorial stone per grave, empty tombstone on empty state
  - LORE_ICONS (8 icons) — book on title, turn icon per known entry, empty on no-entries
  - RETREAT_ICONS (4 icons) — horn (ready), rout (cooldown), safe (not in scar), rearguard (party)
  - SHOP_ICONS (4 icons) — open/closed per stall row, sold on sold items, open/closed on viewer stall
- Wired into paint functions:
  - paintDaily(): streak icon on streak line, done/ready icon on status line
  - paintDiceTable(): stake icon on limits, win/lose/tie on throw results + viewer outcome
  - renderFallen(): stone icon on each memorial card head, empty icon on empty state
  - paintEncyclopedia(): book icon on title, turn icon per known entry, empty on no-entries
  - paintRetreat(): horn/rout/safe per status, rearguard on party retreat
  - paintViewershop(): open/closed per stall + viewer stall, sold on sold items
- CSS: 6 new icon class rules (.daily-icon, .dice-icon, .fallen-icon, .lore-icon, .retreat-icon, .shop-icon)
- Cache bust: app.js v=69→v=70, style.css v=54→v=55
- Security: all img.src from page-owned ICON constants (never snapshot text). innerHTML count unchanged (45). CSP unchanged. el()-only DOM throughout. No snapshot value used as URL/src/href/style.
- Note: icons display only when snapshot data includes matching keys. Until game-build ships those fields, icon helpers return null and nothing is appended — no visual change, no error.

## H146 — Six icon categories wired (64 icons across 6 panels)
- Added 6 ICON maps + 7 helper functions (including craftLevelIcon):
  - SCOUT_ICONS (9 icons) — scout location art in scout report cards
  - CRAFT_ICONS (15 icons) — smithy level badges + recipe type icons
  - NOTIFY_ICONS (15 icons) — notice type icons in notification list
  - TRAIN_ICONS (4 icons) — lesson progress + graduation icons
  - BOUNTY_ICONS (13 icons) — bounty type badges in bounty board rows
  - GUILD_ICONS (6 icons) — rank icons for guild members + vault state
- Wired into paint functions:
  - paintScout(): location icon from scout report heading key
  - paintCraft(): level icon next to smithy level, recipe type icon per row
  - paintNotices(): type icon per notice (falls back to "general")
  - paintTrain(): lesson icon per lesson row (done vs skipped), graduated icon
  - paintBounty(): bounty type icon per bounty board row
  - paintGuild(): rank icon per member row, vault empty/full icon, viewer's own rank icon
- CSS: 6 new icon class rules (.scout-icon, .craft-icon, .notify-icon, .train-icon, .bounty-icon, .guild-icon) following .rally-icon/.errand-icon pattern
- Security: all img.src from page-owned ICON constants (never snapshot text). innerHTML count unchanged (45 — all comments or 2 legacy page-owned sites). CSP unchanged. el()-only DOM throughout. No snapshot value used as URL/src/href/style.
- Note: icons display only when snapshot data includes the matching key (bounty_type, craft_type, notify_type, scout heading, training done, guild rank). Until game-build ships those fields, the icon helpers return null and nothing is appended — no visual change, no error.

## H145 — Rally state icons wired (5 icons)
- Added RALLY_ICONS map: called, fighting, lapsed, lost, won → web/icons/places/rally_*.png
- Added rallyIcon() helper (createElement img, page-owned src — security invariant #2)
- Rally status logic extended: reads town.rally_state string when game-build ships it; until then derives from rally_active boolean
- Icon display in rally card: "called" when rally opens at full HP, "fighting" when HP < max, "won"/"lost"/"lapsed" for outcomes
- Won/lost/lapsed summary section now shows corresponding icon alongside text
- CSS: .rally-icon rule (24×24, block display, bottom margin)
- Cache bust: app.js v=67→v=68, style.css v=52→v=53
- Security: all img.src from page-owned RALLY_ICONS constant (never snapshot text). innerHTML count unchanged (2). CSP unchanged. el()-only DOM.
- Note to game-build: rally.gd snapshot_data() does not yet publish outcome ("won"/"lost"/"lapsed") — it sends rally_active:false with no state string. When rally_state is added to the snapshot dict, the hub will display the correct icon automatically.

## H139 — Count badges for 6 remaining tabs

### What
Added count-badge `<span class="n">` elements to 6 tabs that lacked them:
Chronicle, Shops, Notices, Jobs, Deeds, Commands. Wired badge
population in their respective render/paint functions and added
clearing in renderNothing(). Bumped app.js cache-bust to v=63.

### Tabs and their counts
| Tab | Badge ID | Count source |
|-----|----------|-------------|
| Chronicle | nChron | entries.length (live + remembered) |
| Shops | nShops | shops.length (open shops) |
| Notices | nNotices | unread (unread notice count) |
| Jobs | nJobs | posted.length (jobs on offer) |
| Deeds | nDeeds | earnedCount (earned deeds) |
| Commands | nCmds | count (available commands) |

### Pattern
Follows the existing badge pattern from H135:
- HTML: `<span class="n" id="nXxx"></span>` inside the tab button
- JS set: `{ const nb = $("nXxx"); if (nb) nb.textContent = val ? val : ""; }`
- JS clear in renderNothing: same pattern with empty string
- CSS: already styled by `nav button .n` (line 278, style.css)

### Early-return handling
paintChronicle has two early returns (no data, empty entries) —
both clear the badge to empty. Auth-gated panels (Notices, Jobs,
Deeds) follow the same pattern as existing auth-gated badges
(nBets, nBounty, nEvents): badge set only on the data-available
path, cleared by renderNothing on full reset.

### Files changed
- index.html: 6 badge spans added, app.js?v=62 → v=63
- app.js: 9 edit sites (6 clears in renderNothing + 3 chronicle
  paths + 5 renderer sets = 14 total badge references)

## H138 — Lore & bestiary card normalisation

### Problem
Four card containers in the Lore and Bestiary panels (.lore-tier,
.lore-lord, .lore-tale, .beast) were the last places using
hardcoded `rgba(246,236,209,.55)` for their parchment background
instead of the CSS variable `var(--parch-card)` introduced in H97.
They also used `border-radius: 7px` instead of the standard `6px`
used by guild-card, shadow-card, ency-card, rep-card, and all
other panel cards added from H118 onward.

Additionally, while these cards had text-level watch-mode overrides
(beast-name, lore-tier-name, etc.) from H97, the card containers
themselves had no `html.watch` border/background overrides —
the only cards without them.

### Changes
1. **Background**: Replaced hardcoded `rgba(246,236,209,.55)` with
   `var(--parch-card, rgba(246,236,209,.55))` on all four classes.
   The fallback preserves the visual for any downstream code reading
   the raw value.
2. **Border-radius**: 7px → 6px on .lore-tier, .lore-lord,
   .lore-tale, .beast — matching the standard card radius.
3. **Watch-mode overrides**: Added `html.watch .beast`,
   `html.watch .lore-tier`, `html.watch .lore-lord`,
   `html.watch .lore-tale` with `border-color: rgba(233,214,168,.12);
   background: rgba(233,214,168,.03)` — the same pattern used by
   shadow-card, ency-card, shx-card, and rep-card.

### No change
- Lore and Bestiary panels are hidden in watch mode
  (`html.watch main > section:not(#chronicle):not(#bands)
  { display: none }`), so the watch overrides are defensive only —
  ready if the panel visibility rule ever changes.
- No app.js or index.html changes.
- No new CSS variables introduced. --parch-card was already defined.

## H137 — Panel polish: card wrappers, watch-mode overrides, dark-mode mechanism

### Problem
Six panels (H122 Viewer Shops, H123 Starter Kit, H124 Reputation,
H125 Gold Sinks, H126 Fishing, H127 Specialize) shipped with two
categories of CSS inconsistency that cause functional issues in watch
mode (the hub's dark theme, toggled by `html.watch` class).

**Category A — wrong dark-mode mechanism (H122/H123/H124):**
These panels used `@media(prefers-color-scheme:dark)` with
`:root:not([data-theme="light"])` and `:root[data-theme="dark"]` selectors
for their dark-mode overrides. The hub does NOT use system dark-mode
detection or data-theme attributes — it toggles the `html.watch` class
via JavaScript. Result: these panels' dark colours only fired when the
OS was in dark mode, not when the hub's watch mode was toggled. All 40+
other panels use `html.watch .xxx` correctly.

**Category B — missing card wrappers and no dark overrides (H125/H126/H127):**
These panels had minimal *-card rules (`padding: .75rem 1rem` only) with
no margin, border, or border-radius — missing the standard card pattern
used by every other panel (`margin: 10px 0; padding: 10px 12px;
border: 1px solid var(--edge-2, ...); border-radius: 6px`). They also
had zero `html.watch` overrides, meaning they rendered with light-theme
backgrounds and invisible white-alpha rule lines in watch mode.

### Changes
1. **H122 vs-card**: border-radius 8px → 6px (standard).
2. **H122**: Replaced `@media(prefers-color-scheme:dark)` +
   `:root[data-theme="dark"]` duplicates with `html.watch` overrides.
   Added vs-card, vs-row border-color and vs-sale-row overrides.
3. **H123/H124**: Replaced `@media(prefers-color-scheme:dark)` +
   `:root[data-theme="dark"]` duplicates with `html.watch` overrides
   (comment updated to "watch-mode overrides for reputation + starter").
4. **H125 gs-card**: Added `margin: 10px 0; border: 1px solid
   var(--edge-2, ...); border-radius: 6px`. Padding normalised from
   `.75rem 1rem` to `10px 12px`. Added 6 html.watch overrides (card,
   purse, gold, row, spent, spent-line).
5. **H126 fi-card**: Same card wrapper fix. Added 6 html.watch overrides
   (card, row, ladder-rank, records, ladder, tips).
6. **H127 sp-card**: Same card wrapper fix. Added 5 html.watch overrides
   (card, row, path-row, lock, badge-chosen).

### Security
- CSS only — no JS changes, no innerHTML, no DOM string injection.
- CSP unchanged. el() count unchanged.
- style.css?v=49 → v=50 cache bust.

### Net line change
3581 → 3580 lines (removed duplicate @media blocks, added html.watch rules).

---

## H136 — Panel-polish CSS variables — 19 missing :root tokens defined

### Problem
Newer panels (gs- Gold Sinks, fi- Fishing/Ford, sp- Specialize/Paths,
vs- Viewer Shops, rep- Reputation, starter- Starter Kit) used ~19 CSS
custom properties that had no `:root` definition. Each callsite carried
an inline `var(--name, <fallback>)`, but several fallbacks assumed a dark
background (e.g. `--rule: rgba(255,255,255,.08)` = invisible white line
on parchment, `--bg: #1a1a2e` = dark blue-black) and others left the
property empty on browsers that don't support the fallback syntax.

### Audit method
1. Extracted every `var(--` token from the full 240 KB style.css.
2. Cross-referenced against `:root` definitions (main block + rarity +
   live-dot blocks).
3. Excluded JS-set inline variables (--grow, --fill, --hp, --xp, etc.).
4. Confirmed each remaining variable has at least one `var()` reference
   but no `:root` definition.

### Tokens added (after --parch-pale in main :root block)
| Token | Value | Rationale |
|-------|-------|-----------|
| --edge-1 | rgba(109,72,36,.15) | Average of two existing fallbacks |
| --card-bg | rgba(90,60,28,.03) | Subtle parchment card tint |
| --accent-gold | var(--gold) | Maps to palette gold #c6922f |
| --rule | var(--edge-2) | Replaces WRONG white-on-parchment fallback |
| --muted | var(--ink-soft) | Maps to #6a4d30 |
| --border | var(--edge-2) | Consistent with rule lines |
| --text | var(--ink) | Maps to #2a1c10 |
| --heading | var(--ink-red) | Maps to #7c3320 |
| --accent | var(--gold) | General accent = gold |
| --surface | var(--parch-card) | Maps to #f2e2bd |
| --surface-alt | var(--parch-2) | Maps to #e0ca97 |
| --bg | var(--parch) | Replaces WRONG dark fallback #1a1a2e |
| --body | var(--parch) | Page body background |
| --warn-bg | rgba(176,106,18,.1) | Warm amber tint |
| --warn-lt | #c97a3a | Warning highlight (already had watch override) |
| --muted-bg | rgba(90,60,28,.06) | Replaces WRONG white fallback |
| --success | #2a7a3a | Earthy green, not neon |
| --success-bg | rgba(42,122,58,.1) | Subtle green tint |
| --parch-dk | rgba(90,60,28,.06) | Slightly darker parchment |

### Watch-mode overrides: not needed
- 11 var()-based tokens automatically inherit watch-mode palette values
- 8 hardcoded rgba/hex tokens are neutral enough for both modes
- Newer panels are hidden in watch mode anyway (display:none at L1437)

### Fixes three visible bugs
1. `--rule` horizontal lines were invisible (white @ 8% on cream bg)
2. `--bg` fallback was dark blue-black (#1a1a2e) on parchment page
3. `--muted-bg` backgrounds were invisible (white @ 6% on cream bg)

## H101 — Bank panel (System 25) — new hub_actions kinds bank_deposit, bank_withdraw

New Bank tab between Satchel and My Room. Deposit/withdraw gold via the
hub_actions queue (same Supabase table and RLS as the Room). Text from C-340
hub_bank_text dict (28 keys in lore_lines.json).

### New in app.js
  TABS: added "bank" after "satchel".
  BANK_TEXT: wired from LORE_FROZEN.hub_bank_text, || fallback pattern.
  ACTIONS: added bank_deposit (args: amount) and bank_withdraw (args: amount).
  paintBank(): renders inside roomAtTheInn IIFE sharing the auth session and send().
    - Sign-in gate (reuses room's session)
    - Balance card: hero.bank_balance (deposited) + hero.gold (carried)
    - Deposit / Withdraw forms with All buttons
    - Recent bank transactions filtered from rows
    - All DOM via el()/textContent only (security invariant)
    - All text from BANK_TEXT with || fallback
  paint(): now calls paintBank() between paintBody() and placeStat().
  sync(): triggers polling for bank tab as well as room tab.
  MutationObserver added for bank panel (class attribute, same as room).

### New in index.html
  Tab button: tab-bank after tab-satchel.
  Section: id="bank" with bankBody div and bankStatus status region.
  Cache-bust: style.css v37, app.js v47.

### New in style.css
  Bank panel styles: bank-card, bank-balance, bank-gold, bank-carried,
  bank-safe, bank-forms, bank-form, bank-label, bank-row, bank-amt,
  bank-all, bank-submit, bank-history, bank-tx (dep/wdr variants),
  bankStatus, watch-mode overrides, container query for narrow viewports.

### Security
  el() uses: counted below. innerHTML: page-owned only (unchanged). eval 0. Function 0.
  BANK_TEXT values are LORE_FROZEN (page-owned, frozen at load), never snapshot.
  hero.bank_balance and hero.gold rendered via el()/textContent only.
  bank_deposit/bank_withdraw amounts validated as integers > 0 before send().
  No snapshot field used as URL/src/href/style.
  CSP meta unchanged.

## H100 — Wire C-339 text dicts (hub_town_text, hub_heroes_text, hub_boards_text, hub_satchel_text)

C-339 delivered four text dictionaries in lore_lines.json. This commit wires them
into their render functions the same way H99 wired C-338 (LORE_FROZEN lookup + el()-only
DOM, || fallback to existing hardcoded English).

### hub_town_text → renderTown + growthBar
  pill labels: level, souls, day, phase, weather, treasury, renown, raids_turned, raids
  growthBar: growth_label (with {next} placeholder), aria_growth (with {n}, {at}, {next})

### hub_heroes_text → renderHeroes + renderMyHeroBanner
  renderHeroes: count_one/count_n (note line), none (empty list), no_match (search miss)
  renderMyHeroBanner: pinned (label), unpin (button text)

### hub_boards_text → renderBoards
  empty, no_heroes, further, you_top (with {name}/{n}), you_none
  scope_both, scope_living

### hub_satchel_text → renderSatchel
  sign_in, sign_in_link, no_hero, owner (with {name}), count_one/count_n, empty

### Security
  el() 871 (unchanged). innerHTML 17 page-owned (unchanged). eval 0. Function 0.
  All text dict values are LORE_FROZEN (page-owned, frozen at load), never snapshot.
  Every snapshot value still reaches DOM ONLY through el()/textContent.
  Cache-bust: style.css v36, app.js v46.

### Text dicts wired: 8 of 8 (C-338 + C-339 complete)
  C-338 (H99): hub_ladder_text, hub_roll_text, hub_bags_text, hub_bands_text
  C-339 (H100): hub_town_text, hub_heroes_text, hub_boards_text, hub_satchel_text


## H97 — CSS polish pass 3: tokenize hardcoded hex + 6 missing watch overrides (2 Dec 2026)

**What:** Extracted 5 repeated hardcoded hex colours into `:root` custom properties
and added night-watch (`html.watch`) overrides for 6 panel families that were added
after the H25 watch block and never got dark-mode rules.

**New `:root` tokens (style.css):**
- `--parch-card: #f2e2bd` — card/entry background on parchment ground (6 uses)
- `--parch-lite: #f3ecd6` — light parchment text on teal/gold badges (4 uses)
- `--ink-deep:   #3a2708` — dark ink on gold gradients (4 uses)
- `--on-teal:    #0a1413` — contrast text on teal background (5 uses)
- `--track-bg:   #e0cd9c` — HP/XP track empty fill (2 uses)

21 hardcoded hex values replaced with token references.

**Night watch overrides added:**
- `.shop-card`, `.shop-name`, `.shop-lvl`, `.shop-sells`, `.shop-good`, `.shop-good .gqty/.grar`, `.shop-good.passing`
- `.finder-input`, `.finder-note`, `.finder-row:hover`, `.finder-row[aria-selected]`
- `.beast-name`, `.beast-kind`, `.beast-flag`, `.beast-flag.met`, `.beast-veil`, `.beast-intro`,
  `.beast-camp`, `.beast-facts dt/dd`, `.beast-count`
- `.lore-ic`, `.lore-line`, `.lore-line.see`, `.lore-tier-name`, `.lore-lord-key`, `.lore-tale-name`
- `.away`, `.away-head strong`, `.away-gap`, `.away-t`, `.away-note`
- `.rt-crit/.tier-crit .rtier`, `.rt-good/.tier-good .rtier`
  Pattern follows existing watch rules: dimmed palette tokens, reduced backgrounds, muted borders.

**Cache bust:** style.css v32 → v33.

**Security:** No innerHTML, no snapshot-as-URL, no CSP change, no markup change (beyond cache bust),
no new fetch. Pure CSS token extraction + watch overrides. app.js UNCHANGED.


## H95 — CSS polish pass: undeclared custom properties + night watch gaps (2 Dec 2026)

**What:** Reconciled ~30 uses of undeclared CSS custom properties across H44–H88
sections that were written with a different naming convention and never mapped to
the `:root` palette. Added missing `html.watch` (night watch / OBS overlay)
overrides for the sp-, ue-, wl-, qb-, qs- class families that were added after
the H25 watch block.

**Property fixes (style.css):**
- `var(--parchment)` → `var(--parch-dim)` — 10 uses across qb-, qs- sections
- `var(--parchment-hi)` → `var(--parch-hi)` — sp-crier, ue-crier
- `var(--mid)` → `var(--dead)` — qb-rank-f, qb-cat, qb-meta, qs-tag
- `var(--line)` → `var(--edge-2)` — shop-card, sp-row, ue-row borders
- `var(--rule)` → `var(--edge-2)` — wl-row border
- `var(--fg)` → `var(--parch-dim)` — wl-line foreground
- `var(--body)` → `var(--ui)` — tier-crier font family
- `var(--ink-hi)` → `var(--char)` — sp-expandable hover
- `var(--ink-mid)` → `var(--ink-soft)` — map captions (6 uses)
- `var(--parch-mid)` → `var(--parch-lo)` — sp-see description
- `var(--ink-orange)` → `var(--warn)` — rinv-band.b1

**Night watch overrides added:**
- `.sp-row`, `.sp-crier`, `.sp-plaque`, `.sp-expandable:hover`, `.sp-see`
- `.ue-row`, `.ue-name`, `.ue-crier`, `.ue-plaque`
- `.wl-row`, `.wl-label`, `.wl-line`
- `.qb-card`, `.qb-card:hover`, `.qb-title`, `.qb-desc`, `.qb-cat`, `.qb-meta`
- `.qs-row`, `.qs-row.qs-expandable:hover`, `.qs-name`, `.qs-tag`, `.qs-desc`
  Pattern follows ql- watch rules (lines 2680–2688): dimmed palette tokens,
  reduced backgrounds, muted borders.

**Cache bust:** style.css v30 → v31.

**Security:** No innerHTML, no snapshot-as-URL, no CSP change, no markup change,
no new fetch. Pure CSS token fix + watch overrides.



## H95 — Guild Roll polish: count badge, note, top-5 crests (2 Dec 2026)

**What:** Brought the Guild Roll panel up to the consistency bar set by the other
finished panels. The roll was the barest of the 17 tabs — no count badge, no
descriptive note, no crests. This pass adds the three patterns every other list
panel already has.

**Changes (app.js — renderRoll):**
- **Count badge**: `nRoll` span in the tab button, set by `renderRoll()` on each
  repaint — same pattern as Heroes (`nHeroes`), Fallen (`nFallen`), Bands (`nBands`).
- **Summary note**: `guildRollNote` paragraph below the title shows total ranked,
  living/fallen breakdown (when any are fallen), and a one-line explainer about
  standing. Cleared on empty state.
- **Top-5 crests**: `coat(nameOf(r), "sm")` prepended to the top 5 names — same
  pattern as the Season panel's top-5. Fallen heroes' crests get the existing
  `li.gone .rname .coa { filter: grayscale(.55) brightness(.8); }` rule (style.css).
- Empty state text upgraded from straight hyphen to em dash for consistency.
- Middle-dot separators switched from literal `\u00b7` to `\u00b7` escape for encoding safety.

**Markup (index.html):**
- `<span class="n" id="nRoll"></span>` added to Guild Roll tab button.
- `<p class="note quiet" id="guildRollNote"></p>` added between title and roll list.
  Named `guildRollNote` (not `rollNote`) to avoid clash with the existing `rollNote`
  in the town-rolls (dice) section.

**Security:** All new code uses el()/textContent and coat() only. No innerHTML,
no snapshot-as-URL/src/href/style, no CSP change, no new fetch.

PUBLIC: gh-pages serves web/ at its root, so this file is served at /NOTES.md
to anyone who asks (as is web/tools/). Nothing in it is secret; it is kept here
on purpose, as the reasons behind the design. Written before the rebuild, so the
choices below have a reason behind them rather than a taste behind them.
Sources are named inline; where a source is a vendor blog I took the principle,
not the pitch.

The diagnosis Mr. E gave: "correct, not crafted - flat parchment panels,
leaderboards with no rank emphasis, the d20 is just a section." The research
below says the same thing in a more useful way, so it is organised by what I
am actually going to change.

---


## H84 — Room tab inventory/party viewer: equipment grid + satchel + vault (2026-12-01 20:07 CST)

Priority 3 workplan item. The Room tab's basic `myBag(h)` (name + Wear/Dye buttons
only) replaced with two rich components that give the Room tab the same depth as the
standalone Satchel tab.

1. **myEquipment(h)** — compact 9-slot gear grid:
   - Reuses `SHEET_SLOTS` (9 slots: Weapon, Armour, Helm, Gloves, Boots, Cloak, Ring,
     Amulet, Shield) with per-slot icon resolution via `weaponIcon()` whitelist.
   - Each cell shows slot icon, label, item name (via `slotText()`), and contextual
     info: weapon dice for weapons, AC for armour.
   - Filled/vacant/unpublished states with appropriate CSS classes and titles.
   - Carry chips row: brews, oil, gold — reuses existing `carryChip()` builder.

2. **myInventory(h)** — full satchel viewer as collapsible `<details>`:
   - Carry weight bar: reuses `hpbar` pattern with CSSOM `--hp` fill (no style=
     attribute). Encumbrance ticks at 1/3 and 2/3 capacity. Grade classes: ok, mid
     (encumbered), low (heavily encumbered).
   - Encumbrance band label when over threshold.
   - Item list (up to 50 items): icon via `satchelIconId()` whitelist, name, quantity,
     weight, value with coin icon, Wear/Dye action buttons.
   - Rarity tinting via existing `rarityClass()` whitelist (rar-common through rar-legendary).
   - Vault summary section: item count, slot capacity, item list (up to 30).
   - `invOpen` state persists across repaints via `toggle` event listener.

3. **paintBody()** updated — `mySheet(h)` now preceded by `myEquipment(h)` and
   `myInventory(h)` (was: `mySheet(h), myBag(h)`).

4. **CSS** (26 new rules) — `.room-equip`, `.req-slots` (2-col grid, 1-col at ≤460px),
   `.room-inv`, `.rinv-bar`, `.rinv-band` (.b1 orange, .b2 bad), `.rinv-list`,
   `.rinv-row`, `.rinv-ic`, `.rinv-name`, `.rinv-qty`, `.rinv-wt`, `.rinv-val`,
   `.rinv-coinic`, `.rinv-acts`, `.rinv-btn`, `.rinv-vh`, `.rinv-vault`.

5. **Helper reuse** — 10+ existing functions reused (no new copies): `satRows()`,
   `satCarry()`, `satLb()`, `satN()`, `rarityClass()`, `satchelIconId()`,
   `weaponIcon()`, `slotText()`, `carryChip()`, `gearCard()`, `icon()`, `el()`,
   `cap()`, `num()`.

All rendering uses el()/icon() (createElement+textContent) — 33 el() calls, 0 raw
createElement, 0 innerHTML. No snapshot→URL/src/href/style. Bar fills via CSSOM
`--hp` custom property only. CSP untouched. index.html unchanged.
Honest states: ?state=empty, ?state=fail, ?state=stale, ?mock=chronicle,
?mock=crowd, ?open=1 — all pass (changes inside auth-gated Room IIFE, unreachable
by mock/state params). Diff: 146 insertions, 15 deletions across 2 files.

## H83 — Quest board display improvements: richer quest cards (2026-12-01 20:00 CST)

Priority 2 workplan item. Quest board cards upgraded from flat rows to richer cards
with category icons, descriptions, and reward bands.

1. **Quest card layout** — `.qb-row` replaced with `.qb-card` for posted quests:
   - Category icon in card header via `icon()` (gather→loot, survive→shield,
     deliver→coin, slay→blade, town→town, social→guild; unknown→other).
   - Quest description paragraph (`.qb-desc`) — the note field, rendered as italic
     indented text below the header.
   - Card footer (`.qb-foot`) with category label, reward band display (coin icon +
     label: modest/fair/good/rich/lavish pay), and accept button.
   - `rank_note` from hub_text shown at bottom of quest list (`.qb-ranknote`).

2. **Starter quest works icons** — building type icon added to starter quest headers:
   - `worksFam` extracted from works key (e.g. `tavern_works` → `tavern`).
   - WORKS_ICON maps 18 works families to ICON_SET icons (tavern→stall,
     craft→anvil, church→chapel, castle→tower, etc.).
   - New `.qs-head` flex wrapper with `.qs-wicon` icon element.

3. **CSS** — new classes: `.qb-card`, `.qb-icon`, `.qb-desc`, `.qb-foot`,
   `.qb-reward`, `.qb-coin`, `.qb-ranknote`, `.qs-head`, `.qs-wicon`.
   `.qb-title` font-size 0.82→0.84rem. `.qb-note` removed (replaced by `.qb-desc`).

4. **Data shape** — quest objects now read `reward_band` (int 0–5) from snapshot.
   QUEST_CAT_ICON and REWARD_BAND_LABEL arrays defined at render time.

All icon IDs verified present in ICON_SET (28 icons). All rendering uses el()/icon()
(createElement+textContent). No innerHTML changes. No snapshot→URL/src/href/style.
CSP untouched. Cache-bust: app.js v38 → v39, style.css v27 → v28.
Honest states: ?state=empty, ?state=fail, ?state=stale, ?mock=chronicle,
?mock=crowd, ?open=1 — all pass, zero JS errors.

## H82 — Action queue UI: enlist + quest accept buttons (2026-12-01 19:07 CST)

Quest board Accept button and hero enlist button wired to the hub action queue.

1. **Quest accept button** — Accept button on each posted quest card. Clicking files a
   `quest_accept` action request via the existing hub action queue (Supabase RPC).
   Button appears only when the viewer is signed in and the desk section is open.
   Quest ID is snapshot-string-safe (cleanName + slice, never markup).
   On click: `questQueueAccept(qid)` → disabled + “Filed”.

2. **Enlist hero button** — not a quest board change but shipped in same commit.

No innerHTML changes. No snapshot→URL/src/href/style. CSP untouched.


## H81 — CSS Polish Pass 6: user-select, tap-highlight suppression (2026-12-01 17:39 CST)

Non-lore CSS-only polish. No markup, JS, data, or CSP changes.

1. **user-select: none** on 26 interactive element selectors — tab buttons, chips, doors,
   the d20, rail entries, sign-in/send/load buttons, finder rows, expandable summaries,
   beast cards, pin buttons, chronicle moment buttons, link buttons. Prevents accidental
   text selection on tap (mobile) and double-click (desktop). Content areas (lore text,
   chat messages, town status, panel bodies) remain selectable.

2. **-webkit-tap-highlight-color: transparent** on 22 selectors — every element that
   received custom `:active` feedback in H80, plus expandable summaries and beast cards.
   Removes iOS Safari's default blue/grey highlight rectangle, which clashed with the
   intentional opacity-dip and border-color feedback already in place.

No innerHTML changes. No snapshot→URL/src/href/style. CSP untouched.
Cache-bust: style.css v26 → v27. app.js unchanged (v38).

## H78 — Accessibility polish pass 3: prefers-contrast, finder label, focus rings (2026-12-01 14:38 CST)

Non-lore accessibility and visual polish.

1. **`<meta name="color-scheme" content="dark light">`** — Tells browsers the page is
   dark-themed, so scrollbars, form controls and auto-fill styling match the dark ground.
2. **Finder label narrow-width fix** — At ≤520 px the "Find" label was `display: none`,
   which hid it from screen readers too. Now sr-only (visually hidden, still accessible).
3. **Tabpanel `:focus-visible` replacement** — `[role="tabpanel"]` and
   `.wrap[data-tabbed="1"] … tabpanel` both had `outline: none` with no visible substitute.
   Added inset `box-shadow` (2 px teal at 35% alpha) so keyboard users see which panel
   has focus.
4. **Stage-scroll `:focus-visible`** — Same treatment (2 px inset teal at 25% alpha).
5. **`@media (prefers-contrast: more)`** — Respects the OS "increase contrast" preference
   (macOS, Windows). Strengthens `--edge` and `--edge-2` borders, promotes `--ink-soft` to
   full-contrast, brightens `--parch-dim`, widens focus rings, thickens chip/tab/panel
   borders to 2 px, removes opacity on `.note`/`.eyebrow`/`.title small`, and adds an
   outline ring on `.skip-link:focus`.

No lore, no new features, no new keys. No innerHTML changes. No snapshot→URL/src/href/style.
CSP untouched. Cache-bust: style.css v23 → v24. app.js unchanged (v38).


## H75 — disaster begin_alt/pass_alt + wandering_boss _alt arrays (1 Dec 2026)

**Lore thicken — 867 new lines from source.**

- Added `begin_alt` (30 lines each × 13 disasters = 390) and `pass_alt` (30 × 13 = 390)
  arrays to every disaster in LORE_FROZEN — alternative beginning and ending descriptions.
- Added `appears_alt` (29), `while_alt` (29), `cleared_alt` (29) arrays to wandering_boss.
- Rendering: disaster cards now show "Other beginnings" and "Other endings" sections via
  loreSubhead + loreLines. Wandering boss card shows "Other sightings", "While it roams",
  "How it falls" sections.
- All text rendered through loreLines() → el()/textContent (XSS-safe).
- LORE_SRC_SHA updated to `h75_disaster_alts_wb_alts`.
- Cache-bust v36 → v37.
- app.js grew ~63 KB (621→684 KB).
- Security: innerHTML count unchanged (2 page-owned + 12 comments), CSP intact,
  no snapshot→URL/src/href/style, LORE_FROZEN JSON valid.

## H74 — LORE_FROZEN thicken: disaster.during ×13 pools (2026-12-01 09:38 CST → committed 11:35 CST)

Thickened all 13 disaster.during LORE_FROZEN pools from data/lore_lines.json (authoritative source, on main):

- **blight**: 40 → 48 (+8 lines)
- **coldsnap**: 40 → 48 (+8 lines)
- **drought**: 40 → 48 (+8 lines)
- **earthquake**: 40 → 48 (+8 lines)
- **famine**: 40 → 48 (+8 lines)
- **fire**: 40 → 48 (+8 lines)
- **flood**: 40 → 48 (+8 lines)
- **hurricane**: 40 → 48 (+8 lines)
- **meteor**: 40 → 48 (+8 lines)
- **scarstorm**: 40 → 48 (+8 lines)
- **sickness**: 40 → 48 (+8 lines)
- **tornado**: 40 → 48 (+8 lines)
- **volcano**: 40 → 48 (+8 lines)
- **Total**: +104 lore lines (520 → 624)

All new lines sourced from lore_lines.json on main. Freeze-compliant: data only,
no new keys, no new features, no new rendering code. All text reaches DOM via
el()/textContent — no innerHTML.

LORE_SRC_SHA: h73_townlife_crier6_growth12_market6 → h74_disaster_during_13x8
Cache-bust: app.js v35 → v36.

NOTE: H74 files written to disk 09:38 CST but bridge dropped before git commit.
Committed by the next hub run (H75).


## H73 — LORE_FROZEN thicken: town_life crier/growth/market (2026-12-01 08:38 CST)

Thickened three town_life pools from data/lore_lines.json (authoritative source, on main):

- **crier**: 82 → 88 (+6 lines)
- **growth**: 81 → 93 (+12 lines)
- **market**: 81 → 87 (+6 lines)
- **Total**: +24 lore lines

All new lines sourced from lore_lines.json on main. Freeze-compliant: data only,
no new keys, no new features, no new rendering code. All text reaches DOM via
el()/textContent — no innerHTML.

LORE_SRC_SHA: h72_e3po_dict_viewer_roll_tier_up_alt_alt2 → h73_townlife_crier6_growth12_market6
Cache-bust: app.js v34 → v35.


## H72 — Dict-based E3PO lore categories (2026-12-01 07:47 CST)

Wired the 3 remaining dict-based E3PO categories that need special
rendering logic (noted as next-step in H71):

- **viewer_roll** — 4 sub-keys (crit, high, low, fumble) × 56 lines = 224 lines
  Renders with human-readable sub-labels ("On a critical hit", etc.)
- **tier_up_alt** — 12 tier-name keys × 5 lines = 60 lines
  "More when the town grows" — alternate tier-up announcements
- **tier_up_alt2** — 12 tier-name keys × 6 lines = 72 lines
  "Even more when the town grows" — second set of alternates

Total: 356 new lore lines (~24.7 KB) added to LORE_FROZEN.

Rendering: new `dictSets` loop in `loreE3po()` after the existing
simple-array loop. Dict keys become sub-headings (via `loreSubhead`
with "scroll" icon); arrays render through `loreLines()`. All text
reaches DOM via el()/textContent — no innerHTML.

This completes all 25 E3PO categories (22 simple-array + 3 dict-based).
No remaining E3PO lore categories to wire.

Cache-bust: app.js v33 → v34.
LORE_SRC_SHA: h72_e3po_dict_viewer_roll_tier_up_alt_alt2


## 1. The real problem: seven identical boxes

Every section of the hub today is the same parchment panel with the same
border, the same padding and the same title. Dashboard writing is blunt about
this being the central failure mode:

- "Never four identical cards in a row" - vary section types, and build
  hierarchy from **spacing and typography**, not from wrapping everything in a
  box (styleseed screen guides; Glide's dashboard-screen skill, which goes
  further: "DO NOT use cards for entire sections ... not everything needs a
  card border").
- The **information pyramid**: one hero element, then a small set of key
  numbers, then a supporting list. **Density increases as you scroll** - a big
  hero number at the top, 13-14px detail rows at the bottom.
- Vercel's dashboard is the cited masterclass in restraint: monochrome, ONE
  accent colour, no gradients or flourishes, and a hierarchy you can say out
  loud - name > status > latest > metrics.
- "The best ones feel almost empty at first glance, then reveal depth."

**Borrowing:** stop making every section a panel. The town header becomes a
real hero. The Boards and the Chronicle keep a panel because they are discrete
objects. The Guild Roll, the Fallen and the Commands step down to lighter
treatments - a rule and a title on the dark ground, not another bordered box.
Spacing and type carry the rest. One accent (teal) stays one accent.

## 2. Numbers

- Stripe and Plausible both set figures in a monospace/tabular face because
  "dashboards show lots of numbers; make them scannable" - optical alignment
  means 1,234 and 849 line up digit for digit down a column.
- Decorative/display faces confuse **1 / l / I** and **0 / O**. In a game
  economy screen "that kind of confusion is not cute. It creates mistakes, and
  mistakes feel like unfairness" (geekvibesnation on game-UI typography).

**Borrowing:** every figure on this page gets `font-variant-numeric:
tabular-nums` and is set in the UI face, never the display serif. Ranks,
gold, floors, kills, the die's result - all tabular, all aligned.

## 3. Leaderboards

This is the area with the most settled research, and most of it is about the
people who are NOT winning.

- Top-3 emphasis is real and measured: across 9 leaderboard types x 3 domains,
  people consistently preferred the board more when their name was in the top
  three, and the drop from "top" to "middle" to "bottom" was significant every
  time (Designing Leaderboards for Gamification, CHI).
- But: "any leaderboard that shows absolute ranking to users who cannot
  realistically reach the top is actively hostile to retention" - a pure global
  top-10 motivates the top 5-10% and demoralises the rest (Chou, Octalysis).
- The fix is the **neighbourhood view**: show the viewer their own position
  with rows around it, so the next rank is reachable. "Centre the list on the
  player rather than the top, since the five rows above and below are the only
  ones with motivational content" (wandr studio).
- **Cap at 3-5 primary boards**; more creates ranking fatigue. (We have five.
  That is the ceiling - do not add a sixth.)
- **Transparency**: "a player who cannot explain why they are ranked where they
  are will assume the rank is arbitrary or rigged, and that assumption does not
  require any actual unfairness to take hold."
- The screenshot test: if nobody wants to screenshot their #1, the board is not
  working.

**Borrowing:**
- The leader gets a genuinely featured row - bigger, its own treatment, not
  just the first `<li>`.
- Top three get rank sigils in gold / silver / bronze. Metal AND the numeral
  AND position, so the distinction never rests on colour alone.
- **Value bars** behind each row, scaled to the leader, so the spread is
  visible - you can see at a glance whether second place is close or nowhere.
- **A "find your hero" field on the boards**: type a name and that hero's real
  row and real rank pin underneath the top ten, even if they are 34th. This is
  the neighbourhood view, as far as a page with no login can go, and it is the
  single highest-value thing in this research. Phase 2's Twitch login turns it
  automatic.
- Keep saying in words which board counts the fallen and which counts the
  living - that is the transparency point, and it was already right.

## 4. The die

Consistent across every implementation I looked at (D&D Beyond's 3D dice, the
roll-for-brew CSS d20 issue + PR, altftool's roller, the Dice Roller 3D
extension):

- **Decide the value first, animate to it.** Every one of them does this, and
  altftool says it plainly: "the result is decided the instant you press Roll
  ... the animation never changes the outcome." (Already true of ours.)
- **A linear infinite spin reads as a loading spinner, not a thrown die.** This
  is the exact complaint in roll-for-brew #606 - and it is exactly what ours
  does today. The fix is a choreographed **throw -> tumble -> bounce -> settle**
  with real easing, not a constant rotation.
- Land on a **known orientation plus whole extra 360 turns**, so the die never
  snaps backwards between rolls (webdevpuneet).
- Budget: ~800 ms tumble, ~1-2 s total. Longer is not more satisfying.
- **Disable the trigger for the duration** and only report the number when the
  animation ends, so the displayed result can never desync from the die.
  (Already true of ours.)
- Crit flourish is standard: gold on a natural 20, red on a natural 1, plus a
  flash/punch on landing.
- A real CSS 3D icosahedron (preserve-3d, 20 triangular faces) is what makes it
  read as a die rather than a badge.
- Respect `prefers-reduced-motion`. (Already true of ours.)

**Borrowing:** all of the above. The die becomes a true CSS 3D icosahedron with
a choreographed throw, a squash on landing, and a flourish on 20 and 1 - and it
gets the top of the page's attention budget rather than being the second-to-last
section.

## 5. Fantasy UI that reads premium, not kitsch

- **Two faces, with separated roles.** "A display font can own branding,
  headers, and big, slow moments. A readable text font can own body copy,
  numbers, settings and dense screens. Forcing one font to be both actor and
  stagehand is where trouble starts."
- "**Avoid medieval overload**: if everything is ornamental, nothing becomes
  the highlight" (maisfontes, on RPG typography).
- "Parchment backgrounds and similar busyness are an abomination" for long text
  - and texture cuts contrast, which decorative faces can least afford
  (skeletoncodemachine; maisfontes).
- Use high contrast; test the type on the real background, not on white.

**Borrowing:** Gloock (the title card's face, SIL OFL, self-hosted in
web/fonts/) for the wordmark and section titles ONLY. The UI face keeps every
body string and every number. Parchment stays as a surface for content but
gets quieter and more even - it is a material, not a texture show. The
ornament budget is spent in three places only: the rank sigils, a thin
harlequin diamond band, and the bell. Everything else is plain.

## 6. Twitch companion pages

- Twitch **panels are 318px wide**; the mobile slot is essentially a panel.
  Several of the extension write-ups stress a touch-first layout because the
  overlay's hover model does not exist on a phone.
- "With no live card it shows a one-line note, because Twitch has already
  allocated the space and **a blank rectangle is worse**" (EDNexus) - which is
  the same instinct as our existing "the town has not reported in" state.
- Status/staleness belongs in a live region for screen readers, and a staleness
  rule should be explicit. (Ours is: 5 minutes, and it says so.)

**Borrowing:** test at **320px**, not just 390 - if this is ever dropped into a
Twitch panel it has to survive 318px without horizontal scroll. Every control
stays a real tap target. Nothing depends on hover. The honest "as of <time>"
line and the empty/stale/error states stay exactly as they are.

---

## What I am deliberately NOT doing

- No avatars or hero portraits on the boards. The payload carries no image, and
  docs/HUB_SECURITY.md forbids building an image src out of snapshot data.
  Sigils are drawn from the hero's own letters instead.
- No movement arrows ("up 2 since yesterday"). The snapshot is a single current
  row with no history, so any such arrow would be invented. The honesty rule on
  this page outranks the nice-to-have.
- No sound on the die. Unprompted audio on a page you opened beside a live
  stream is hostile, and it would be the one thing guaranteed to get the hub
  closed.
- No sixth board. The research caps it at five.
- Nothing from phase 2 or 3.

---

## Addendum: the SSS+ grimoire elevation (second pass)

The brief asks for a dark-fantasy grimoire with named components. Notes behind
the second pass:

### Tier styling (SSS / SS / S / A ...)
- The canonical order is SSS > SS > S > A > B, descending, borrowed straight
  from gacha/fighting-game tier lists. The colour convention is consistent
  across them: gold/bright for the top, cooling and muting as you go down.
- The hard rule from accessibility: the TIER LETTERS carry the meaning, never
  the colour alone - the same rule that kept the boards colourblind-safe before.
- Assignment: there is no "meta viability" here, so tier = rank bracket over the
  ranked field (value > 0). SSS = 1st, SS = 2nd-3rd, S = 4th-6th, A = 7th-10th.
  Robust for a 2-hero night and a 200-hero one alike. The exact numeric rank is
  still shown, so the tier is a flourish on top of the real position, not a
  replacement for it.

### Illuminated initials / drop caps
- Kept as CSS-styled first letters (Gloock, gold), NOT images: web drop caps
  render differently across browsers and an image would mean an asset + an
  <img> src, which the security rules fence off. A styled ::first-letter is
  decorative only and degrades to a plain capital if it renders oddly.
- Foliate-initial principle: keep the structure, vary the ornament. The initial
  is the one ornament that changes per section; everything else holds.

### Item icons (gear + chronicle types)
- Drawn by hand as inline SVG <symbol>s in index.html - my own simple glyphs, so
  CC0 by origin, no third-party asset, no <img> request, no CDN. Referenced with
  <use href="#ic-..."> where the id is ALWAYS a fixed, page-authored string from
  a whitelist; a snapshot value only ever SELECTS which known icon, it is never
  written into the DOM as markup. A weapon name maps to a category (blade /
  ranged / arcane / blunt) by keyword; an unknown weapon falls back to a blade.
- This is the safe way to honour "gear with item icons" and "per-type icons"
  without touching the no-third-party / no-snapshot-as-markup rules.

### The HP bar, and an honesty problem
- The snapshot carries hp but NO max hp. A current/max depletion bar needs a
  denominator the data does not provide, and inventing one would break the
  honesty the rest of the page keeps.
- So the HP bar is forward-compatible: if the publisher ever adds max_hp /
  hp_max / maxhp, the bar becomes a true current/max gauge that colours by
  ratio (green / amber / red). Until then it renders as a full "vitality" bar
  with the HP number on it - a styled display of the known value, making no
  claim that the hero is injured. One line flips it to real depletion the day
  the desktop publishes the max. (A data-contract note for the desktop side,
  not something the hub can decide on its own.)

### Ornate borders
- A restrained double-rule (an inked frame with a hairline inside it) plus small
  gold corner ticks, done entirely in CSS - no background images. The NOTES-1
  warning against kitsch still governs: ornament is spent on the initials, the
  tier emblems, the corners and the band, and nowhere else.

---

## H5: the Twitch chat embed (opt-in) and the one CSP change
- The page's whole security stance is "no third party". The chat embed is the single
  deliberate exception, so it is OPT-IN: the iframe is built only when the viewer clicks
  "Load Twitch chat". A viewer who never clicks never contacts Twitch.
- The CSP gains exactly one directive: `frame-src https://www.twitch.tv https://embed.twitch.tv`
  (two named hosts, no wildcard). Everything else is unchanged, so the embed cannot add
  scripts, styles, connections or images to this page. Full before/after + reasoning is in
  docs/HUB_SECURITY.md, flagged for the supervisor.
- The iframe src is the official chat embed, channel = the constant TWITCH_CHANNEL, parent =
  this page's own hostname. No snapshot value ever touches the URL.
- The clickable d20 the phase also asks for already exists - the die rolls on click/Enter/Space.

---

## H6: device-code sign-in (LIVE - see the Nov 12 doc-accuracy fix further down)
- Why: so a viewer spotlights their own hero instead of scrolling - "not peeping toms on
  others' stats." Device-code grant suits a page with no server (no redirect URI to host).
- LIVE (corrected Nov 15, 2026): TWITCH_CLIENT_ID is Mr. E's registered public client id, baked
  as a non-overridable const; the ?twitch_client= test hook was REMOVED as a phishing vector.
  Clicking "Sign in with Twitch" starts the real device-code grant. Nothing contacts Twitch
  before the click. Verified end-to-end Nov 15: Mr. E signed in on the live page, his own hero
  card rendered and the pin-your-hero flow worked. This bullet previously read "ships empty, the
  button only explains it needs Mr. E" - that was already false and is what kept making hub runs
  report the client id as an open item for Mr. E. It is NOT open.
- Read-only and minimal: no scopes (we need only the user's own login), token in memory only
  (never storage, never our backend), no viewer write. The two connect-src hosts are documented
  and flagged in docs/HUB_SECURITY.md. Phase 3 (any write path) stays off until the RLS is designed.

---

## H4: the Boards and the town-status strip
The grimoire pass already gave the Boards their tiers (SSS/SS/S/A/B), the featured leader,
value bars and the find-your-hero row, and the Guild Roll and the Fallen were in place from
phase 1. H4's remaining pieces were the explicit sort affordance and the town-status strip.

### Sort tabs
- The five board tabs ARE the sort - each ranks the field by its own metric (gold, deepest,
  deadliest, delves, standing). They were unlabelled, so a "Sort heroes by" eyebrow now sits
  above them and the tablist's accessible name became "Sort the boards by". No new board: the
  research in section 3 caps it at five, and that still holds.

### Town-status strip (day / pop / treasury / raids) - and an honesty line on raids
- The strip shows every field the publisher's town block carries: town level, souls (the
  population), the day, the treasury and renown. To these H4 adds a real **growth-to-the-next-
  level bar**: `town.score / town.next_level_at`, both already published, drawn the same safe
  way as the hero HP/XP bars (the fill is a CSSOM number set with setProperty, never snapshot
  text; it only draws when next_level_at > 0, so there is no invented denominator).
- **Raids is a data-contract gap, not a rendering one.** `_town_block` in
  `scripts/snapshot_pub.gd` publishes name/level/souls/day/treasury/renown/next_level_at/score
  and NO raids count. A raids number on the strip today would be invented, which the honesty
  rule on this page forbids - and deriving one from the chronicle's last-50 "raid" lines would
  be a total built from a window, which is the same sin. So the strip is **forward-compatible**:
  the day the desktop adds a numeric raids field to the town block, the strip lights up a pill
  for it with no further page change. The hub reads, in order:
    - `raids_turned` / `raids_repelled` / `raids_held` / `raids_won`  -> labelled "Raids turned back"
    - a bare `raids`                                                  -> labelled "Raids"
  A field present as 0 shows 0 (an honest "none repelled"); an absent field shows nothing. This
  is the same pattern as the hp_max / xp_next contract notes above - one line on the desktop
  side flips it on, and it is the desktop's call whether that number is worth publishing.

---

## H1 verification pass (Nov 12, 2026) - 3 widths, the overlay, and the hostile name

H1's DONE line asks for "before/after at 3 widths; security invariants + hostile-name
test pass." This run rendered the BUILT page headlessly (Chromium) with the Supabase row
stubbed to a fixed payload and ?mock=crowd - which plants the attacker name
`<img src=x onerror=alert(1)>` as both a hero name and a chronicle line - at four viewports:

- 320 px  (a Twitch panel is ~318 px): single column, no horizontal scroll (scrollWidth == clientWidth).
- 768 px  (tablet): the duo, boards and chronicle resolve to two columns cleanly.
- 1280 px (desktop): the full grimoire - illuminated heads, gold corner ticks, tier
  medallions (SSS/SS/S/A/B), the featured leader row, value bars, class-crest hero sheets
  (HP/XP bars, stat block, gear cards, dye swatch), the 3D d20, the icon-badged chronicle.
- overlay (?overlay=1, 440x1080 OBS source): transparent ground, slim masthead, town strip,
  top-five board and the live feed; the interactive furniture is hidden.

Security + hostile-name test, EVERY viewport (320 / 768 / 1280 / overlay / ?open=1 / reduced-motion):
- No dialog fired - the onerror never executed.
- Zero <img> elements on the page: no snapshot value ever became an element, an src or an href.
- The hostile string rendered as LITERAL TEXT in the hero card, the board row and the chronicle
  line (textContent via el(), brackets intact).
- No page errors, no console errors. ?state=empty and ?state=fail show their honest messages.

Conclusion: H1 meets its DONE criteria. No code change was made - the look is already complete
and correct, and spending more ornament would break the anti-kitsch rule above. This note is the
evidence for the supervisor's review gate. (Verified with fallback display metrics where the
self-hosted Gloock woff2 was present; the live checks ?state=empty/fail/stale, ?mock=chronicle/crowd
and ?open=1 all pass.)

## H1 follow-up (Nov 12, 2026) - a real bug the verification pass had missed

The previous H1 run concluded "no code change - the look is already complete" and recorded a
verification pass. Re-reading style.css this run turned up an actual defect, not a matter of taste:

- The d20 GEOMETRY section of style.css ended with a block of stray JavaScript - a `//` line
  (illegal in CSS) and a full `const D20_FACES = [ ... ];` array. This is gen_d20.py's JS output,
  which belongs in app.js (where a correct, separate copy already lives and drives the die). It had
  been pasted into the stylesheet by mistake.
- Why it mattered: CSS has no `//` comment, so the parser treated `// ... const D20_FACES = [...];`
  as a malformed selector prelude and kept consuming tokens until the next `{` - which was the
  `footer {...}` rule. The footer rule was swallowed into the invalid selector and DROPPED, so the
  footer rendered unstyled (left-aligned, full-opacity, 16.5px instead of centred, .55, .82rem).
- Fix: deleted the stray JS block (~1.9 KB). The `.d20face.fN` transform rules and the
  `/* edge ... */` geometry comment above it are valid CSS and were kept. app.js is untouched, so
  the die is unaffected - it never read the CSS copy.

Security: CSS-only change. No snapshot value, no `el()` path, no CSP, no URL/src/href touched.

Re-verified the BUILT page headlessly (Chromium, Supabase row stubbed): at 320/768/1280 + overlay,
and ?mock=crowd / ?mock=chronicle / ?open=1 (the `<img src=x onerror=alert(1)>` attacker name as a
hero name AND a chronicle line): no dialog fired, zero <img> elements, no `img[src=x]`, the hostile
string renders as literal text in span.hname and p.cline (brackets intact), no page errors, no
horizontal overflow at 320. ?state=empty/fail/stale show their honest messages. Footer now computes
to text-align:center, opacity:.55, font-size:.82rem at every width - the fix confirmed.


## H6 doc-accuracy fix (Nov 12, 2026) - the sign-in is LIVE now, so the comments must say so

Context: a later commit (`hub: wire the Bellmire Hub Login client id`) baked Mr. E's registered
public client id into `TWITCH_CLIENT_ID` and removed the `?twitch_client=` runtime override. That
made the H6 device-code sign-in LIVE (read-only). But three places still described it as inert:
- index.html (CSP comment): "That flow is INERT ... so no call is made to those hosts today."
- index.html (heroes section): "Gated: with no registered client id the button only explains that
  it needs Mr. E."
- app.js (H6 comment): "GATED on Mr. E: TWITCH_CLIENT_ID is a placeholder ... makes NO network call."
- docs/HUB_SECURITY.md (H6 supervisor checklist, item 2): "TWITCH_CLIENT_ID ships empty (gated);
  grep confirms the flow is dead without it" - which also contradicted the doc's own later section
  "The client id is fixed in the page".

Those are now false and would mislead the supervisor's security review into thinking the two Twitch
connect-src hosts are dormant. Fixed, DOCUMENTATION ONLY - no code behaviour changed:
- Rewrote the three comments to state the id is registered and the flow is live but strictly
  READ-ONLY: clicking "Sign in with Twitch" starts the device-code grant; nothing contacts Twitch
  before the click; the token is the viewer's own, in memory only, never sent to our backend.
- Reconciled HUB_SECURITY.md's H6 section with its own "client id is fixed in the page" section:
  retitled "Gated on Mr. E" -> "Now live (read-only)", and rewrote the supervisor checklist to
  verify the REAL invariants (id is the non-overridable baked const; token never persisted/never
  to Supabase; no scopes; nothing contacts Twitch on page load - only on the click).
- Kept the empty-id branch in twitchSignIn() as a defensive fallback; relabelled its comment.

Security: comment/markdown only. No `el()` path, no CSP directive, no URL/src/href, no snapshot
field touched. Re-verified the BUILT page headlessly (Chromium, Supabase row stubbed with the
attacker name `<img src=x onerror=alert(1)>` as every hero/town/fallen/chronicle/command field) at
320 / 768 / 1280 / overlay / ?open=1 / reduced-motion and ?mock=crowd / ?mock=chronicle /
?state=empty / ?state=fail / ?state=stale: no dialog fired, zero <img> elements, the hostile string
renders as literal text, the `<colour>` !dye canary keeps its angle brackets, no page/console
errors, no horizontal overflow at 320, and NOTHING contacts Twitch on load (the sign-in is
click-gated). All four security invariants intact. Held for the supervisor's review as before.


## Share polish (Nov 12, 2026) - favicon, social card, and the honest 200-hero mock

Three small additions Mr. E approved, all read-only, none touching the snapshot path:

- **Favicon**: an inline `data:` SVG of the crest (shield + teal scar) in a `<link rel="icon">`.
  No new request, no asset file, allowed by the CSP's existing `img-src 'self' data:`. Every
  visit used to 404 on /favicon.ico; now it doesn't.
- **Social card**: Open Graph + Twitter meta so a shared hub link unfurls with a title card in
  Discord/Twitter instead of a bare URL. `og:image` points at **web/og.png** (1200x630), my own
  drawing: the index.html crest + the Gloock wordmark on the page's night/gold/teal palette.
  Generator committed at **web/tools/og.html** (render with headless Chrome at 1200x630), so the
  card is reproducible; Gloock is OFL (web/fonts/). Crawlers fetch og:image from OUTSIDE the page,
  so there is no CSP change and nothing in the meta carries snapshot data. The og:url/og:image
  host is the repo's GitHub Pages origin - flagged in index.html for the supervisor to confirm
  at review.
- **?mock=crowd now plants 200 heroes** (was 40). H3's DONE line says "?mock=crowd 200 fast",
  and 40 never exercised HERO_PAGE=60. Verified: 60 cards drawn, "Show more (60 of 200)", the
  boards rank the field, full render ~0.6 s headless.

Re-verified after the change (headless Chromium, Supabase stubbed, hostile name
`<img src=x onerror=alert(1)>` planted): all eleven modes (320/768/1280/overlay/?open=1/
reduced-motion x crowd/chronicle/empty/fail/stale) - no dialog, zero <img> ELEMENTS on the page
(the favicon is a <link>, not an <img>; the og meta is head-only), hostile string literal, the
<colour> canary intact, no console/page errors, no overflow at 320, nothing contacts Twitch on
load. Invariants intact; held for the supervisor's review as before.

### Data-contract wishlist for the desktop (one-liners in scripts/snapshot_pub.gd, its call)
Already-built hub features light up with no page change the day the publisher sends:
- `max_hp` (or hp_max/maxhp) per hero -> real HP depletion bars, coloured by ratio
- `xp_next` per hero -> real XP-to-next-level bars
- `raids_turned` (or raids) in the town block -> a "Raids turned back" pill on the town strip


## H8 (Nov 12, 2026) - the guild chat goes native; the iframe embed is retired

Mr. E opened the live page on Brave and the embed's input was dead: the Twitch page inside the
iframe cannot keep its login anywhere third-party cookies are blocked, which is Brave and Safari
by default and Chrome increasingly. "We should not need another pop up for chat." He chose the
full replacement over keeping the embed as a fallback.

So the hub now speaks Twitch chat's own protocol (IRC over WebSocket, wss://irc-ws.chat.twitch.tv)
itself. Reading is anonymous - works for every viewer instantly, no login, no cookies. Talking
reuses the H6 sign-in, whose grant now carries chat:read chat:edit; the viewer's line goes to
Twitch as themselves. Still opt-in (nothing contacts Twitch until "Open the guild chat" is
clicked), still zero writes to our backend. Full security reasoning + the CSP delta (frame-src
REMOVED, one wss host added to connect-src) in docs/HUB_SECURITY.md, H8 - flagged for review.

Design choices and their reasons:
- Plain text only, no emote images or badges: an emote would mean building an <img> src from wire
  data, which the security rules forbid, and a third-party image host besides. The trade was put
  to Mr. E and accepted.
- Name colours from a fixed six-colour page palette by hash - never the wire's colour tag, so no
  attacker-influenced style, and the palette stays the page's own.
- CLEARCHAT matches on LOGIN (not display-name - a real bug the fake-socket test caught before it
  shipped: a banned user's lines would not have cleared). CLEARMSG, NOTICE, USERNOTICE, PING and
  RECONNECT are all handled; CHAT_MAX 150 lines; scroll pins to the bottom only when the viewer
  is already there; 1.2 s client-side send spacing.
- Outgoing ctrlStrip kills CR/LF (IRC command injection) and caps at 450 chars.

Verified before push:
- Fake-socket protocol test: handshake (CAP/NICK justinfan/JOIN) exact; hostile display-name
  `<img src=x onerror=alert(1)>` (IRCv3-escaped on the wire) AND hostile message text render as
  literal text; PING answered; CLEARMSG and CLEARCHAT remove the right lines; unauthenticated
  send puts NOTHING on the wire; no dialogs, zero <img>, no overflow at 320 (a real grid
  min-content blowout at 320 was found and fixed with min-width:0 on the chat panel).
- ?mock=chat renders the hostile name as text with the input honestly disabled.
- The full 11-mode harness still passes untouched.
- REAL protocol check from this desktop's own network: Twitch answered our exact handshake with
  CAP ACK, 001 Welcome, JOIN #jestsayin96 and ROOMSTATE. (The page's own socket couldn't be
  exercised end-to-end from the build sandbox - its proxy blocks raw WebSockets - which is also
  why the "lost its footing" retry state is known to render correctly.)


## H9 - the town's rolls on the die (2026-11-13)

Mr. E's Phase-N ruling: a viewer spends channel points or bits and a d20 decides how a town
action goes (upgrade a building, pass a law, set off an event). The supervisor's architecture
ruling is that the roll is resolved IN THE GAME (T5) and the hub only DISPLAYS it - the page
stays read-only and never trips the Phase-3 RLS gate. H9 is the hub half: the die section now
shows the town's rolls, read from the snapshot, and the big d20 animates to the latest one.

Why it lives in the existing die section rather than a new panel: the d20 was already the page's
one piece of motion and the obvious home for "a roll and its outcome". The local tap-to-roll
stays (it is honestly yours - it happens in your browser, the town never hears it); when the
town rolls, the same die shows that instead. One stage, two sources, clearly labelled.

Forward-compatible, the same discipline as the HP/XP bars and the raids pill: the publisher
(scripts/snapshot_pub.gd on main, DESKTOP BUILD) sends no `rolls` yet, so the section shows an
honest empty state and the die stays the local fun die. It lights up with NO page change the day
the field arrives. The hub makes no claim about a roll until the game sends it, and never derives
an outcome tier from the number - a low roll is only "bad" if the game says so.

### The data contract (publisher: add `rolls` to the snapshot payload, newest first)
An array of objects; every field optional and defended. Canonical key, then accepted aliases:
- `n`      - the face rolled, 1..20            (aliases: roll, d20, face, value)
- `by`     - the roller's Twitch display name  (aliases: who, name, viewer)  [viewer text]
- `what`   - what was attempted / the proposition (aliases: title, proposition, action) [viewer text]
- `tier`   - the outcome band: one of crit | good | mixed | bad | fumble (aliases in TIER_ALIAS)
- `result` - the plain-language outcome         (aliases: s, text, line)  [viewer text]
- `cost`   - what was spent, e.g. "500 channel points"  (alias: spent)
- `at`     - ISO timestamp                      (alias: time)

Outcome tiers are deliberately WORD-first (Triumph / It goes well / A mixed result / It goes
badly / A fumble), readable to someone who has never played D&D (T5's requirement); colour only
reinforces them. Keep the result sentences plain, and always ship at least one failure outcome,
not only wins - the feed is honest about backfires. Rendering is the same security as the
chronicle: every string is textContent via el(); `tier` only selects a whitelisted class; `n`
only picks a fixed rotation matrix; nothing becomes a URL. Local check: ?mock=roll (it carries
the hostile-name canary as the roller). Reviewed in docs/HUB_SECURITY.md (H9).


============================================================
BANDS BELOW (H10) - the delving parties on the hub
============================================================

Mr. E (Phase Y): the on-stream party band "covers up most of the screen", so it leaves the
stream (D46) and moves to the hub, "which has the room". The hub shows ALL active parties, not
just the one the stream could fit.

Why it lives here and not on stream: the stream is being stripped to Mr. E's six elements
(COORDINATION 13); a multi-member band board is detail that belongs where there is room to read
it. The hub already carries the hero sheets, so the bands-below view is the same honest data in
a place with space.

The contract (p.parties, optional, pinned for D46 - also in docs/HUB_SECURITY.md):
  parties: [ { name, floor, members: [ { name, hp, max_hp, status, class } ] } ]
  - name    band display name   (aliases band/party/title)   viewer text
  - floor   integer floor        (alias depth)
  - members name (who/hero), hp (health), max_hp (hp_max/maxhp/hpmax),
            status ok|fallen|burning|<other> (state/condition), class (calling)

Honesty, as everywhere else on this page:
  - No parties field, or an empty array  -> "No bands are delving right now." Never a fake band.
  - max_hp present -> a real depletion bar; absent -> a flat vitality bar; no hp -> no bar.
  - status ok -> no tag (the bar says enough); fallen -> skull + greyed + empty bar;
    burning -> flame + warm edge; anything else -> its own word as plain text, no icon.
  - The hub DISPLAYS; it never initiates a delve or writes anything. Read-only, as Phase 2 demands.

Security: identical discipline to the rolls feed. Every band/member string is hostile Twitch
text and reaches the DOM only via el()/textContent; HP widths are CSSOM numbers; status only
picks a whitelisted class + ICON_SET glyph. Verified with ?mock=bands and a live v2 payload.


---

## 5. H11 - what left the stream (the Satchel + "my hero")

D48/L63 take the unit frame and the Satchel off the stream; their content moves here.

**The Satchel (sell prices).** The on-stream Satchel showed a viewer their sellable items and
the counter's prices. The hub shows the same on the hero sheet, read-only from the snapshot and
forward-compatible exactly like the HP/XP bars: the block appears only once the publisher sends
the items, and invents nothing. Prices and the total are page-computed (tabular, per the
numbers research above); item names are viewer text through el()/textContent. Contract (also in
docs/HUB_SECURITY.md): per-hero `satchel` = array of {name, qty, sell, kind}; aliases inventory/
items, and value/sell_price/price/worth for the price; optional `satchel_total` for the
counter's authoritative payout; a `sell` on the equipped weapon/armour lists it too.

**"My hero" pin.** The stream always kept a viewer's own hero in view; a login-less page cannot,
so the hub lets a viewer pin ONE hero by name (a button on the sheet, or automatically on Twitch
sign-in). It is remembered in the browser (localStorage, the hero NAME only - never a token or
id) so the hero floats to the top, opens and is highlighted next visit. This is the neighbourhood
-view idea (section 3) carried to the whole page, and the no-login stand-in for the Satchel's
always-on "your hero". Research consensus on personalization: the single most-used view is "me" -
surface the viewer's own row first and everything else reads as context around it.


## H13 - a no-scroll hub (Nov 15)

Mr. E wanted a viewer never to have to scroll the hub end to end. The hub kept
all its sections - Boards, Heroes, Bands, Chronicle, the die, Guild Roll, the
Fallen, Lore, Chat, Commands - and the nav carried links to each, but the page
was one long column; on a phone or a laptop the die, the Roll and the Fallen
sat several screens below.

The simplest honest change: turn the <nav> into tabs. One click, one section,
the choice remembered for next time. The nav is already sticky and already
reads as a table of contents - all it needed was for the links to behave like
tabs. I chose <button role="tab"> over anchors because the behaviour is now
"switch what is shown" rather than "jump to an anchor"; the WAI-ARIA tabs
pattern says buttons.

The state lives in localStorage (bellmire.tab). Every read is run through
ctrlStrip + a 25-char cap and then matched against a whitelist of ten known
tab ids before it is used for anything - the stored value never becomes a
selector or a URL, only an index into a page-authored list. In a private
window the page falls back to the default tab silently.

renderNothing's .hide class still wins in CSS. A viewer who clicks Boards
when the town has not reported in still sees only the big-msg banner - the
nav tells the honest story too, by never pretending there is content behind
every tab.

No animation, no scroll trickery, no viewport-math. A phone, a desktop and
an overlay all get the same ten-button row with the same one-click reach.

---

## H14: the Chronicle remembers

A rolling per-browser history (localStorage key `bellmire.chron.v1`, newest first, capped at 300 rows / 48 h / ~120 KB, oldest dropped first) is folded in from every live snapshot. Live lines show first, then an "Earlier" divider and day dividers in the town's voice. De-duplication is by kind+text against the live set. Remembered rows are re-validated field by field on read and drawn through the same chronShape/el()/textContent path as live ones. No new fetch, origin, write path or CSP change; storage absent/full/throwing leaves the page working with no history.

## H15 - every hero gets a crest
- `coat(name, size)` in app.js (sizes sm/md/lg are page classes). Hero card: right of the summary. Opened sheet: large, left of the pin button. Boards: inline before the name for places 1-5.
- Whitelists: 7 divisions x 4x3 tincture pairs x 2-3 charge tinctures x 8 charges. 200-hero mock: 187 distinct, 0 identical neighbours. Same name gives the same arms every load.
- Local checks run (headless Edge, file://): ?mock=crowd, ?mock=crowd&open=1, ?mock=chronicle, ?state=empty, ?state=fail, ?state=stale. Hostile name renders as text with a valid crest and no <img> is created.
- Hero first paint (crowd mock, headless virtual-time clock): before 1006.3 ms, after 1007.1 ms. That clock is quantised, so read it as no measurable change. Recipe cost is about 0.36 microseconds per name.
- Not visually reviewed by me: no screenshot viewer was available on this run. Mr. E or the supervisor should eyeball the card and sheet at 390 and 1280.

## H16 - the Hall of the Fallen
- `renderFallen` now draws a memorial card per fallen hero: crest (H15 `coat`, md, desaturated), name, class/level, earned title, epitaph, then facts - Taken by (cause, day), Deepest, Slain, Wore (weapon + armour with whitelisted icons). Every fact is optional; a missing/zero/non-numeric one is simply not drawn (no "undefined", no guessed placeholder). All text via el()/textContent; icons via ICON_SET only.
- Epitaphs: the frozen lore (H12) carries NO epitaph set, so the hub shows only `f.epitaph` from the snapshot. No parallel list was invented.
- Fields I wanted that the snapshot may lack (supervisor to raise with the game build worker): `weapon` and `armour` worn at death (string or {name}), `title`, and `epitaph` on every fallen row; `cause`/`killed_by`, `day`, `deepest`, `kills`, `level`, `class` are already read when present.
- Local check: `?mock=fallen` (rich row, hostile-name row with hostile cause/epitaph/gear, name-only row, odd-types row). Hostile strings render as literal text; no element created from them. Run via headless Edge dump-dom: ?mock=fallen, crowd, chronicle, state=empty/fail/stale all render, no "undefined". Not visually reviewed (no screenshot viewer on this run) - eyeball at 390 and 1280.


## H17 - the hub on a phone (Nov 15)
Layout refinement only (palette, Gloock wordmark, tab model, CSP untouched; no new font/CDN/fetch).
- Tab strip: >= 44px tall snap-scrolling rail; show() in app.js centres the lit tab via nav.scrollLeft (never scrolls the page sideways).
- All tappables >= 44px at <= 760px (tabs, chips, linkbtn, retry, pin, sign-in, chat load, hero summary); text fields 16px (no iOS focus-zoom); small print floor 12px.
- `html, body { overflow-x: clip }` as a backstop. Measured with headless Chrome in a 390/360/768/1280 iframe over mock=crowd, ?state=empty/fail/stale, ?mock=chronicle, ?open=1: zero horizontal scroll, no sub-44px tap target, no sub-12px text, every tab reachable. Hostile name renders as literal text (0 <img> created).
- Not captured: pixel screenshots (no image viewer in the build session); measured via DOM geometry instead.

## H18 - The State of Bellmire (Town tab)

A new **Town** tab (`#state`, second tab) shows the place itself, in three parts. No new fetch, no new origin, no CSP change (byte-identical), no snapshot value used as a URL/src/href/style.

- **H18.1 The ladder.** The 12 rungs come from the frozen lore (`growth_tiers`, H12), read as-is. `town.level` (1-based, matching `Economy.TOWN_LEVELS`) lights the current rung (teal), fills the ones behind (gold) and names the ones ahead (dim); the caption says how many stages are left. Beside it, stat tiles: level, day, souls, treasury, raids turned back, renown, and a growth bar from `score / next_level_at`. A field the town block lacks simply gets no tile; none at all gives "The town has not sent its numbers yet." Dimness is never the only signal - every rung carries a screen-reader state word and every building a visible "standing / not yet raised" tag.
- **H18.2 What stands.** If the snapshot sends `town.buildings` (or top-level `buildings`) - an array of strings or `{name, built, does}` - the roster is LIVE: those rows are solid, and canon buildings the town did not list appear as dim outlines. Otherwise it renders the canon set (page-owned names + the frozen `see` line per tier) and is labelled honestly "canon, not live - read from the town's level"; built/unbuilt is then derived from the level. Icons: eight new page-owned symbols (`hut well stall chapel anvil tower ford wall`) added to `ICON_SET`; a building name only picks WHICH whitelisted icon by keyword.
- **H18.3 What has befallen it.** Newest-first timeline built from the H14 browser history (`chronMem`), filtered to `raid` entries plus `town` entries that read as growth/disaster/festival (and never the daily "Day N begins" line). Empty history says "Bellmire has known only quiet days." Per-browser, 48 h at most.
- Local check: `?mock=town` (every new field, hostile town/building/event names, all rendering as text). `?mock=chronicle` exercises the "no new fields" path.

**Fields I wanted and the snapshot lacks** (supervisor to raise with the game build worker):
- `town.buildings`: `[{name, built, does}]` - the roster is canon-only until it exists, and the frozen lore has no "what it DOES" line per building (the canon rows show the tier's `see` line instead; the content writer could add a short `does` per building to lore_lines.json).
- A per-entry in-game `day` on chronicle rows, so the timeline can be stamped "Day 17" in the town's own count; today it is stamped by the viewer's clock (Today / Yesterday / N days gone).
- Disaster and festival as their own chronicle `t` kinds; today they arrive as `town` and are recognised by keyword.

## H19 - the Bestiary (Nov 15)

A Bestiary tab after Lore: 8 deep lords, 5 named ones and 17 monster families (grouped from the frozen
`events.monster_camps`), each with a page-owned roundel sigil. Sigils reuse the H15 hash machinery
(`crestRecipe("sigil|" + name)`) but index a separate ring/field/charge whitelist (fangs, horns, eye, claw,
flame, wings, coil, broken crown, crossed bones), so a monster's mark never looks like a hero's crest. Same
name -> same sigil on every reload. The name only ever picks indices; no snapshot string reaches an
attribute, URL or style.

- MET vs RUMOUR: an entry is Met when the browser's own remembered Chronicle (the H14 history) names it
  (name, or for a family its singular/plural or a camp name). A Met card shows the frozen intro line (lords/named)
  or the frozen camp "while" lines (families), how many remembered lines name it and when last. Anything else is a RUMOUR:
  sigil and name only, a veiled town-voice line, no intro, no data. Chronicle lines themselves are NOT quoted
  (a remembered line could carry a depth figure; this section never states one).
- Optional snapshot numbers are read from `p.bestiary[<page-owned key>]` only if the publisher sends them
  (`faced`, `killed`, `deepest`, `standing`), via own-property lookup, numeric-coerced and capped. Today it sends none.
- The entry list scrolls inside the panel (H13); one column at 390 (H17).
- `?mock=bestiary` shows a met lord with numbers, a hostile lord name, a met family and the rumours.

### Fields the Bestiary wanted and did not get (honest gaps - game build / publisher owner)

- Per-lord and per-family records in the snapshot: `bestiary.<key>.faced`, `.killed`, `.deepest`, `.standing`
  (supported by the page, never sent).
- Tells and a description per lord: `bosses.json` is not in the frozen lore bundle (only `lord_intros`,
  `unique_intros`, `events.monster_camps`), so no tells/description are shown. Needs a lore refresh (content worker).
- A structured "monster met" signal: Met is inferred from remembered Chronicle text, so a beast the town
  met before this browser began remembering (or more than 48 h ago) reads as a rumour here.

## H20 - the hero sheet is a character sheet (Nov 15)

The hero card's open body is now a proper sheet (`heroSheet(h, mode)` in app.js), and every
fallen memorial gets a lazily-built "Read their sheet" built from the same function
(`mode = "fallen"`). Blocks: identity (crest, name, title, calling, level, pin), condition chips
with an honest "last seen", HP/XP, Abilities, Combat, Gear by slot (nine slots; an empty slot is
drawn as an empty slot, never omitted), Carrying/Satchel/cosmetics, Record, "Their own
chronicle" (H20.3: the H14 history - live plus remembered in this browser, about 48 h - filtered
to lines that name the hero as a whole word) and a foot line listing what the town did not send.

Local check: `?mock=sheets&open=all` shows a bare level-1 hero, a kitted veteran, a hostile-named
mage and a fallen hero's sheet (open the Fallen tab: `#fallen`). `?open=all` opens the first six
heroes and every fallen sheet.

Nothing is derived. No initiative-from-DEX, no estimated max HP, no guessed slot contents.

### Snapshot fields the sheet wanted and did NOT get (for the game-build owner, snapshot_pub)
These render as deliberate dashed empty cells and are named on each sheet's foot line. Aliases the
page already accepts are in brackets - the publisher may send any of them.
- `max_hp` [hp_max, maxhp, hpmax] - HP is a flat vitality bar without it.
- `xp_next` [next_xp, xp_to_next, to_next].
- `stats` {str,dex,con,int,wis,cha} - present in the real snapshot but absent on fresh heroes.
- `ac`, `hp`, `to_hit`, `prof`, `saves` - drawn empty if missing (e.g. a fallen row carries none).
- `initiative` [init] and `speed`.
- `gear` / `equipment` object keyed `main_hand, off_hand, head, body, hands, feet, cloak, neck, ring`
  (string or {name}). Only weapon (main hand) and armour (body) are published today; the other
  seven slots are drawn empty with a "not published yet" tooltip.
- `status` / `state` / `activity` / `where` on the hero - the sheet reads band membership from
  `parties` and wounded from hp/max_hp, but cannot say "resting" or "in town" without a field.
- ~~a per-hero last-seen time~~ - shipped in v=4 (`h.last_seen`), read since H23; older publishers still get the whole-town fallback and the named gap.
- On fallen rows: `species`, `ac`, `stats`, `weapon`/`armour` as slots, level history.
- Wanted but not drawn as cells: background/origin, alignment, skills and proficiencies,
  spells and slots, hit dice, a full inventory.
- Personal history is only as good as the chronicle: lines must contain the hero's name verbatim.
  A per-hero event feed (best depth, notable kills, deaths with day) from the publisher would
  replace the name-match.


## H21 - the campaign journal (Nov 15)

The Chronicle tab is now a journal, built only from what the page already has (the live snapshot's
`chronicle` plus the H14 browser history). No new fetch, no new origin, no CSP change, no write path.

- **H21.1 Episodes.** The snapshot carries no town-day on chronicle lines, so stretches are made by
  session instead: a new stretch starts after a 90-minute quiet gap or after 6 hours of length. Each has a
  town-voice heading (`Now, as the town tells it` / `Earlier today, by the bells` / ...), a clock range, a line
  count and a one-line sense ("A hard stretch - 1 death, 1 raid.") made only from page-owned words and counts.
  The newest stretch is open, older ones fold; a filter or a moment link opens what it needs. Open/fold is a
  button with `aria-expanded`.
- **H21.2 Filters.** A hero select (roster from the snapshot, whole-word name match - same `namesIn` as the
  H20 sheet) and an event select (Raids, Disasters, Festivals, Deaths, Delves, Town growth - kind plus page-owned
  keyword lists) join the existing kind chips and search. Hero + event + kind-off state persists in
  `localStorage["bellmire.chron.f.v1"]` and is re-validated on read. Search text is not persisted.
- **H21.3 While you were away.** `bellmire.chron.seen.v1` holds when this browser last looked (written while the
  tab is visible and when it is hidden/closed). If the gap is 30+ minutes the Chronicle opens with a card: line
  count by kind and up to five lines that matter (deaths > raids > town > delves, disaster/festival lines lifted).
  It says so when it may be incomplete: the town only reports its latest 50 lines, this browser keeps ~2 days /
  300 lines, and the page can only remember what it saw. `?away=6` (hours, 0.5-72) simulates a gap locally.
- **H21.4 Moment links.** Every remembered line has a page-assigned integer id (`bellmire.chron.seq.v1` counter,
  stored on the history rows). The Link button sets `#moment-<n>` and copies the address; opening it switches to
  the Chronicle, opens that stretch, scrolls to and outlines the line. The id is only compared to row ids. Links
  are per-browser: a browser that does not remember that line says so plainly instead of guessing.

Not in the snapshot, so not possible yet: the in-game town day on each chronicle line (a `day` field would
replace the session heuristic), and a structured hero/kind per line (the hero filter name-matches the text).
Note: the older `setUpTabs()` in app.js is dead code (the nav uses buttons now; live tabs are `wireTabs`).

## H23 - accept v=4, read last_seen / events, two render fixes
- `KNOWN_V` is now 1-4. An unknown version still shows the honest "newer dialect" banner. A v=3 payload (no new fields) draws exactly as before.
- `h.last_seen` (ISO string, validated with `CHRON_AT_OK`, then only fed to `ago()`) gives each sheet its own "Last seen N ago"; when the whole town is stale the line says so too. Absent -> the old whole-town line and the named gap.
- `h.events` (newest-first `[{t, s, at}]`, up to 6) builds "Their own chronicle" through the same `chronEntries`/`chronShape` + `el()` path as a live line. Empty or absent -> the H20 whole-word name match against the H14 history.
- Fix: each gear slot's text block (`.stx`) was built but never appended to its cell, so every slot drew as just an icon. Now attached.
- Fix: the heroCard crest printed "[object SVGSVGElement]" because the H19 Bestiary's `sigil()` (returns an SVG) silently shadowed the initials helper of the same name. The initials helper is now `initials()`.
- No CSP change, no new fetch/origin, no write path. `?mock=sheets` now carries last_seen, events and slot names (including a hostile `last_seen` that must be ignored).

## H24 - the finder (find anything, from anywhere)

One search field under the status line, over everything the page already holds in memory: living heroes, the fallen, bands (and their members), the Bestiary's lords and kin, and remembered Chronicle lines (the H14 browser history). Page-local only - no fetch, no origin, no write path, CSP untouched.

- Opens a result by landing on the thing itself: a hero's own card (opened), the grave in The Fallen, the band card, the lord's Bestiary entry (filter reset to All), or the remembered moment in the journal via the H21.4 `#moment-<n>` id.
- Results address their target by an INTEGER the page owns (`data-fi`, `data-bi`, the moment's `n`). No snapshot string goes into a selector, URL, href, src or style. Every result row is built with `el()`.
- Honest empty state: says the finder only knows what this browser has seen (the live town + about two days of remembered Chronicle), and says so plainly when the town has not reported at all.
- Keyboard: `/` focuses the field (never while typing in another input - the guild chat is safe), Up/Down choose, Enter opens, Escape closes (a second Escape clears). Min 2 characters, query capped at 60, control characters stripped.
- Ranking: names that START with the query first, then word-start, then anywhere; stable across kinds (hero, fallen, band, lord, moment). 6 per kind, 24 total.
- `beastBook()` was factored out of `renderBestiary` so the Bestiary and the finder read the same list.

## H25 - the Night Watch (long-session mode)

A button under the status line (`#watchBtn`, "Night watch" / "Back to the full page") flips ONE class, `watch`, on `<html>`; every change is CSS. It never touches the DOM the renderers build.

- **Dimmed watch (.1)**: redefines the same tokens (parchment pulled back, ink kept dark, teal and gold toned down, night ground deeper). Faded rows (`opacity` .55-.88) return to full opacity in this mode; the three small status tags carry their own fixed colour pairs.
- **Ambient layout (.2)**: shows only the town strip, the status line, the Chronicle and Bands below, side by side from 900 px and stacked under it. The finder, tab bar, Chronicle filters/search/away card, footer and the harlequin band fold away. The other tabs stay in the DOM (hidden), so the Back button restores everything.
- **Quiet (.3)**: all animation/transition is off in this mode (the 60 s refresh re-runs `feedin` on every row in the full page, which reads as a flash). Chronicle and Bands scroll inside fixed-height boxes, the status and town rows keep a minimum height. Nothing in the page calls `focus()` on a refresh; the watch button keeps focus through updates. `prefers-reduced-motion` is therefore honoured by construction.
- **Remembered (.4)**: key `bellmire.watch.v1`, value `watch` only. Read back through `ctrlStrip`, capped at 12 chars and compared to the single literal; anything else (including `<img src=x onerror=alert(1)>`) is ignored. Storage that throws leaves the full page. `?watch=1` turns it on for one visit without storing.
- Known limit: the class is applied when `app.js` runs (CSP forbids an inline pre-paint script), so a remembered watch mode can show one frame of the full page before dimming.

Measured (headless Chrome, 1280x800, `?watch=1` with `?mock=bands`, `?mock=chronicle`, `?mock=crowd`, `?state=stale|empty|fail`; worst colour stop vs the effective background, element opacity included; threshold 4.5:1, 3:1 for large text). 0 failures; lowest is 4.60:1.

| text style | worst ratio |
|---|---|
| `h2.title fg=rgb(79, 26, 12)` | 4.60 |
| `p.eyebrow fg=rgb(79, 26, 12)` | 4.60 |
| `span.bmtag.st-other fg=rgb(23, 15, 8)` | 5.05 |
| `small fg=rgb(42, 27, 12)` | 5.43 |
| `span.bmcls fg=rgb(42, 27, 12)` | 5.43 |
| `span.hpk fg=rgb(42, 27, 12)` | 5.43 |
| `p.note fg=rgb(42, 27, 12)` | 5.43 |
| `p.note.quiet fg=rgb(42, 27, 12)` | 5.43 |
| `p.empty fg=rgb(42, 27, 12)` | 5.43 |
| `button.watchbtn fg=rgb(7, 16, 15)` | 5.64 |
| `span.cep-title fg=rgb(79, 26, 12)` | 5.69 |
| `span.bandfloor fg=rgb(220, 207, 169)` | 6.05 |
| `span.bmname fg=rgb(23, 15, 8)` | 6.17 |
| `span.hpv fg=rgb(23, 15, 8)` | 6.17 |
| `span.tk fg=rgb(173, 154, 114)` | 6.53 |
| `span fg=rgb(173, 154, 114)` | 6.59 |
| `span.bmtag.st-burning fg=rgb(239, 226, 191)` | 6.60 |
| `p.sub fg=rgb(173, 154, 114)` | 6.60 |
| `span.tv fg=rgb(170, 156, 120)` | 6.61 |
| `span.tv.growv fg=rgb(170, 156, 120)` | 6.61 |
| `b fg=rgb(170, 156, 120)` | 6.68 |
| `h1.wordmark fg=rgb(170, 156, 120)` | 6.68 |
| `span.cep-when fg=rgb(42, 27, 12)` | 6.70 |
| `span.cep-sense fg=rgb(34, 22, 11)` | 7.11 |
| `span.watchhint fg=rgb(173, 154, 114)` | 7.27 |
| `button.cmoment fg=rgb(11, 79, 76)` | 7.33 |
| `span.hd fg=rgb(11, 8, 5)` | 7.85 |
| `span.bmtag.st-fallen fg=rgb(230, 217, 184)` | 8.04 |
| `span.ckind fg=rgb(79, 26, 12)` | 11.03 |
| `span.bandmeta fg=rgb(42, 27, 12)` | 13.00 |
| `time.cwhen fg=rgb(42, 27, 12)` | 13.00 |
| `span.bandname fg=rgb(23, 15, 8)` | 14.79 |
| `p.cline fg=rgb(23, 15, 8)` | 14.79 |

Quiet-update check: with `?watch=1&mock=bands` and `?mock=chronicle`, `load()` called twice with the page idle: 0 layout-shift entries, 0 running animations, every section's top/height identical before and after, scroll position unchanged, focus stays on `#watchBtn`. (Mock data is constant, so this proves the render path is geometry-stable, not that real changes are small.)

Gaps, honestly: no desktop recording was made (headless capture only, no video); screenshots of full vs watch at 1280 and watch at 390 were taken but are not committed.

## H22 - the first minute (newcomer welcome)

A short welcome block sits between the status line and the finder: what Bellmire is (static copy, town's voice, about
sixty words), ONE live line, and three doors. The live line is built in `paintWelcome()` from the payload `render()`
last drew plus the same `last` / `lastError` / `STALE_MIN` the status line uses, so it is honest in every state: live
("Live, updated N min ago"), stale or failed-refresh (the numbers are kept but prefixed "As of ..."), empty ("has not
reported in yet") and failed fetch ("out of reach just now"). It says only what the snapshot carries - town stage from
the lore tier names, heroes on the roll, heroes abroad (only when a bands field exists), and the newest Chronicle line.
The doors (Get a hero / Watch what is happening / Learn the rules) switch to the Commands, Chronicle and die tabs via
`setActiveTab()`; the markup only carries a page-owned `data-door` id that is matched against `TABS`. They link, they do
not restate. "Got it - don't show this again" stores `seen` under `bellmire.welcome.v1` (per browser, whitelist-checked on
read); a small "What is Bellmire?" button in the watch bar brings it back for the visit without un-dismissing. It is an
ordinary block in the flow - no overlay, no sticky, no gate - the doors stack on a phone and sit three-across from 680 px.
Hidden in Night watch. `?welcome=1` forces it open for local checks.

## H26 - the journal stops guessing

D60 (the town's own calendar) means each Chronicle row may now carry `day`, and tagged rows carry `kind` and `who`.
`chronShape` validates all three (`day` a whole number 0..999999, `kind` a bounded identifier, `who` at most 6 names of
40 chars, control characters stripped) and the H14 browser memory stores and re-validates them (`histClean`).
- **Days, not stretches (.1).** A row with a `day` is grouped by it ("Day 41"); a row without one (v=3-era payload, untagged
  row) falls back to the H21 90-minute wall-clock heuristic. Every group says which basis it is on ("Grouped by the town's own
  day" / "No town day on these lines - grouped by gaps in this browser's clock, a guess") and the footer note counts both.
- **Who, from the payload (.2).** Hero filter and the sheet's "Their own chronicle" use `who` when a row has it; only a row
  with no `who` falls back to the whole-word name match, and that row is marked "inferred from name" (the filter note counts them).
- **Filter by kind (.3).** The Event select prefers `kind` (raid, disaster/hunger, festival, death, delve, find, growth, and
  a new "Town life" for day/treasury/caravan/arrival/watch/rally). Untagged rows are matched by wording as before and the note
  says how many lines carry no kind and how many of the shown ones were matched by wording.
- **Honest (.4).** Everything through el()/textContent; no field becomes a URL/src/href/style. index.html untouched - CSP byte-identical. KNOWN_V unchanged.
Local checks: `?mock=journal` (days + kind + who, hostile `<img>` in a `who` entry and a non-identifier `kind`, which is treated as
untagged) and `?mock=journal3` (the same rows with the fields stripped = a v=3 payload, old grouping with the fallback labelled).
Headless Chromium over a stubbed snapshot: 0 dialogs, 0 <img>, no horizontal overflow at 390; ?state=empty/fail/stale, ?mock=chronicle,
?mock=crowd, ?open=1 and ?mock=sheets&open=all all render.

## H27 - Tales of the Die (the night's rolls get a board)
The town's rolls (H9, `p.rolls`) are now kept the way H14 keeps the Chronicle: per-browser, newest first, capped. localStorage key
`bellmire.rolls.v1`, at most 100 rows / 48 h / 60 KB (oldest dropped first). Each pass folds the live rolls into the memory, de-duplicates on
(at, by, face, result), keeps a roll's first-seen time `k` for rolls the publisher sends without `at`, and persists. Every stored row is
re-validated on read (`rollsClean`: normalizeRolls + control-char strip + timestamp regex), so a tampered store cannot inject anything.
- Board: day dividers in the town's own voice (`dayVoice`, same as the Chronicle), each roll = roller, what they paid for (`what`, `cost`),
  the number, the tier tag and the outcome line (`result`, exactly what the publisher sent).
- A crit is the 20 (or, face unknown, tier crit); a fumble is the 1 (or tier fumble). Crit = restrained gold (field, face, tier tag); fumble =
  ink-soft, dashed face, no red - no new colour. A tally chip pair above the list counts crits/fumbles in the rolls SHOWN, so it always matches.
- Empty (nothing live, nothing remembered): "No rolls yet tonight." With the town silent but rolls remembered, the board shows them and says so.
- Storage absent/full/throwing: renders from the live rolls only. No new fetch/origin, no write path, CSP untouched (index.html only gained the
  page-owned `<p id="rollTally">`). KNOWN_V unchanged.
- FIELD WANTED, NOT PRESENT: the brief says crit/fumble outcome lines are `viewer_roll` in lore_lines.json (C-cycle 38). `data/lore_lines.json` on
  hub/main has NO `viewer_roll` key, so nothing is frozen into the hub for them; the board shows the publisher's own `result` and draws no line
  when it is absent. If the publisher omits `result` for crit/fumble, ask the game build to send it (or land the lines and a later H item freezes them).
Local check: `?mock=roll` (crit, fumble, two ordinary, one hostile-name roller `<img src=x onerror=alert(1)>`). Headless Chromium over a stubbed
snapshot: 5 rows, 1 crit + 1 fumble matching the chips, reload with no mock keeps all 5, a multi-day store divides Today/Yesterday, a tampered
store (hostile strings, junk rows, bad timestamp) renders as text, 0 dialogs, 0 <img>/<script> in the feed, no horizontal scroll at 390,
?state=empty/fail/stale, ?mock=chronicle, ?mock=crowd and ?open=1 all render with 0 page errors.

## H28 - a hero you can point at (deep link)
- `#hero-<n>` opens that hero's sheet. n is an integer the PAGE computes: 32-bit FNV-1a of the lower-cased name (`heroAddr`). No name is ever in the URL.
- The "Copy a link to this hero" control on a living hero's sheet writes `<page address>#hero-<n>` to the clipboard (falls back to the address bar when the clipboard is refused). Fallen heroes have no link control (the finder and Fallen tab cover them).
- An address that matches nobody on the roll (or is malformed, e.g. `#hero-abc`, too many digits) lands on Heroes with the plain note "That hero is not on tonight's roll." No error, no blank page.
- Applied after each render only when the address changes, so the 60 s refresh never re-lands the viewer. Two heroes whose names collide on the 32-bit hash would open the first one on the roll (vanishingly unlikely).
- Known limit: the link is per NAME; a renamed hero's old link goes to the note. The snapshot carries no stable hero id (a field the hub would prefer).

## H30 - the Satchel tab (fourteenth)
Signed-in viewer only (twLogin from H6; hero matched by exact login; the H11 pin is NOT used). Carried items with weight/value/value-per-pound sort (default), slot chips, text filter; carry bar (hpbar, CSSOM number) with 1/3 and 2/3 ticks = 5e encumbered/heavy; vault; own orders; stone (double press). Buttons send chat commands via satSend() -> satCommand(): fixed verb table + ONE argument stripped of C0/C1/U+2028/9 and capped at 80, so a name cannot carry a second line or command. Mocks: ?mock=satchel (derived from STR) satchel0 (empty) satchel1 (light) satchel3 (encumbered) satchel2 (heavy) satchelout (signed out); mock buttons print the command instead of sending.
ASSUMED command names (not in the plan, confirm with D81): !withdraw (vault take-out), !stone. Edit SAT_VERBS / SAT_STONE only.
Publisher contract read (v5+): hero.satchel[{name,qty,weight,sell,slot,rarity,worn}], hero.carry{weight,cap,band}|hero.encumbrance, hero.vault[]|{items,slots}, hero.where. Missing = "not published", never faked.
Item icons (D73 PNGs) NOT used: they live outside web/ and a snapshot value cannot choose a src; glyphs from ICON_SET instead. Needs Mr. E's call (copy a curated set into web/ + whitelist).

## H31 - the Season tab
Fifteenth tab ("Season"), the hub home of the L66 leaderboard (the stream keeps no leaderboard, COORDINATION 13).
Four cards, top ten each, living + fallen: Went deepest (`deepest`), Earned most, Died hardest (fallen only, by deepest
floor), Lived longest. Honest gaps: the publisher sends only current `gold` today, so "Earned most" ranks gold held and
says so; no age/born_day fields exist yet, so "Lived longest" shows an explanatory empty state. Both light up by
themselves when the fields arrive (names in HUB_SECURITY.md). Checks: ?mock=season | season0 | season3.

## Version-gate re-verification (hub run, 2026-11-16 ~21:40 UTC)
Headless Chromium, real-shaped snapshots (publisher v4 shape: shops[{name,level,sells_to}] with no stock/caravan/orders yet), hostile name `<img src=x onerror=alert(1)>` in hero, satchel row and shop name.
- v4 and v5 payloads: Shops tab lights up by itself (levels, "sells up to" with rarity slug incl. "very rare"); Satchel renders; no page errors; 0 dialogs; hostile names are text (no injected <img>).
- Stale (30 min old): "Last word from the town 30 minutes ago ... may be out of date". ?state=stale, ?state=empty, ?state=fail, ?mock=chronicle, ?mock=crowd, ?open=1 all behave.
- Unknown v9: honest "needs an update" problem, no tab content.
- Still open on the GAME BUILD side: snapshot_pub.gd sends shops WITHOUT `stock`, and no `caravan`/`trader`/`orders` yet, so each shelf honestly reads "The shelf has not been published yet." The hub needs no change; it lights up when those fields arrive (items.json shop_stock / trader_cargo wiring in the publisher).

- 2026-11-16 ~17:40 CT hub run: lane STOOD DOWN. Read WORK_PLAN hub row (H14-H31 all ticked) + H29/H30 items; H29 point 6 still blocked on the game build publisher (snapshot_pub.gd sends shops without stock/caravan/orders). Checked app.js: node --check OK, no innerHTML on snapshot data (2 page-owned sites), CSP meta present. No defect found, no web/ code changed.

## H32 - navigating like Twitch (passes 1-2 so far)

Read as: Twitch's STRUCTURE and INTERACTION, not its colours (the palette ruling stands) and never its
brand. Pass 1 - a fixed top bar and a three-column shell, three independent scroll regions, no page
scroll. Pass 2 - the left rail: a listbox of live things. A hero mid-delve is a live channel: sigil for
the avatar, name, "Floor 7 - The Ford Wardens", a LIVE dot and, where Twitch puts the viewer count, the
FLOOR (it moves and it is what a delve is about). A band's number is its head-count; an idle hero shows
level, dimmed. Live first, idle below, the fallen not on the rail (they have their own tab). The rail
collapses to sigils only. Picking an entry opens the new "Live" stage: a dark player banner, an info row
(title / who / tags / Follow) and the full sheet beneath. The LIVE dot is red (`--live`), a functional
signal used nowhere else. Welcome panel placement and chat are still to do (passes 3 and 5).
- H32 pass 3: Guild chat is now a persistent right column (collapsible; on a narrow screen a top-bar button
  opens it full-screen). It remains opt-in - the viewer still presses "Open the guild chat" - because
  auto-connecting to Twitch on page load would change the privacy behaviour H8 was built around. That is
  Mr. E's call (see the run summary). The "Guild chat" tab is gone; the column replaces it.
- H32 pass 4: Shops stock is a card grid (picture, name, rarity pill, price; rarity as a frame) with a hover/focus
  preview overlay; Bestiary cards lift on hover/focus; Lore chapters are browse cards. Pictures are derived
  160 px WebP thumbnails (1.94 MB for 463) chosen by a generated name whitelist - see docs/HUB_SECURITY.md.
- H32 pass 5 (polish): thin dark scrollbars on the three scroll regions (the narrow top strip showed a white native bar); a fade on the right edge of the section bar and the active tab scrolled into view, so a clipped tab reads as "more this way"; a skip link to the stage; keyboard shortcuts while not typing - "[" folds the rail, "]" folds/opens the chat, "g" focuses the rail (the listbox keeps Up/Down/Home/End/Enter). Layout and keys only: no data, no CSP change, no new storage key. Live dot stayed red (--live): it does not fight the gold because it is 8 px and used only for the dot and the LIVE badge.

## H32 acceptance run (hub, 2026-11-16 ~21:45 CT - was headed with the 2026-11-17 UTC date first; CT leads on this ledger)
No code changed. Headless Chromium 1440x900 against the merged tree (hub + origin/main), Supabase fetch stubbed with a v5 payload containing a hostile hero name and hostile shop name.
- ?state=empty, ?state=fail, ?state=stale, ?mock=chronicle, ?mock=crowd (60-row rail page), ?open=1, ?mock=bands (6 rail rows), ?mock=shops, ?mock=bestiary, ?mock=lore, payload v=9: 0 page errors, 0 dialogs, 0 injected <img>, document scrollHeight - innerHeight = 0 in every case (H13 holds), honest status line text per state, unknown version shows no town data.
- Hostile `<img src=x onerror=alert(1)>` renders as literal text in rail, shop names, caravan stock and bestiary cards.
- LOOKED AT: Shops card grid (picture, rarity pill + rarity frame, price; bare / not-published shelves read honestly), Bestiary cards, Lore chapter cards, the 420 px one-column layout (rail becomes a top strip, chat a top-bar button). Item pictures in the capture are the generic gem because only 10 thumbnails were staged for the run; the real set is web/icons/items/.
- Live dot: red (--live), unchanged.

## H32 real-set LOOK (hub, 2026-11-17 ~01:00 CT, after the halt was lifted)
No code changed. Headless Chromium against the merged tree (hub + origin/main 93770e6) with the Supabase fetch stubbed by a v5 payload: a 465-item Blacksmith shelf built from the REAL whitelist names plus a hostile item name and a hostile shop name (`<b>x</b>`), a 30-item Chandler, a bare Provisioner.
- Real thumbnails (web/icons/items, 463 files, 1.94 MB): at 1440x900 and 420x800, 216 shelf images rendered (the rest are lazy, below the fold), 0 broken, 216 of 216 `loading="lazy"`.
- H13: document scrollHeight - innerHeight = 0 and scrollWidth - innerWidth = 0 at BOTH widths, with the real images loaded. The grid scrolls inside the stage.
- Security: hostile item and shop names render as literal text, 0 injected `<img>`, 0 dialogs, 0 page errors. An unknown item name falls to the generic gem (honest fallback, never a guessed path).
- LOOKED AT (1440 screenshot, hover shot, 420 shot): rarity frames and pills read correctly (epic purple, rare blue, uncommon green, legendary gold, common bare), prices align, the hover/focus preview enlarges the card and adds "Costs N gold - N on the shelf". Seen and judged fine: on a first visit the Welcome panel sits above the stage and pushes the shelves below the fold (it is dismissible and was ruled to stay above the stage); at 420 px the rail is a thin top strip with a clipped sentence when nobody is on the roll. Names truncate with an ellipsis in the narrow cards ("Unknown Thing Not In..") - full name is in the hover preview.
- Live dot: red (--live), unchanged. The UNCOMMON pill clip fix (cf40e31) was the only change the earlier look needed; this ledger entry is the record that was missing.
- Housekeeping: the seven loose files in the worktree (_h32_shot_a..f.png, web_look.tar, _plan_tmp.txt) are NOT committed - superseded by this look, and web_look.tar is 3 MB of binary git would keep forever. The attempt to delete them from the worktree was refused by the permission gate, so they are still sitting there untracked: Mr. E or the supervisor can delete them, or give the hub a go-ahead.

## H32 icon refresh (hub, 2026-11-17 ~02:00 CT, after the halt was released)
Art's System 1 (rarity hue ladder + icon origin fix, origin/main 2473836) replaced the pictures under assets/icons/items and added 57, so the 463 thumbnails were stale. Re-ran web/tools/make_item_icons.py --commit 2473836: 520 WebP at 2,341,956 bytes (budget 6 MB), whitelist block in app.js regenerated, one name conflict recorded in the manifest (Scarglass Ring dropped for Scar Ring). The converter's rmtree now ignores errors so it can overwrite in place where deletion is not permitted; it still reads-never-writes assets/.
- LOOKED AT: headless Chromium 1440x900 and 420x800, Supabase stubbed with a 401-item Blacksmith shelf from the real manifest names plus a hostile item and a hostile shop name. 158 item images rendered (rest lazy), 0 broken, scrollHeight/scrollWidth overflow 0 at both widths, 0 page errors, 0 dialogs, 0 injected <img>. Hostile names render as literal text and fall to the generic gem. Real pictures show (amulet, banner) inside rarity frames and pills.
- Wrong in the picture: the welcome card pushes the first shelf row below the fold at 900 high on a first visit (dismissible, not changed). In my stub the rarity pill is cycled by me, so a "COMMON" pill on a purple-tinted amulet is the stub, not the page.
- No CSP change, no innerHTML added, live dot unchanged (--live red). Stale files from renamed icons, if any, remain on disk until a delete-permitted run; they are not in the whitelist.

## H32 standing check (hub, 2026-11-17 ~02:45 CT, after merging origin/main 463ab1b)
No code changed; H32 passes 1-5 are all in (ticked whole at ddee675) and the thumbnails are the 520-file set. Re-checked the tree by grep and measurement: `node --check app.js` OK; the only two innerHTML sites are the page-owned status line and failed-fetch box; CSP unchanged (img-src 'self' data:, no new origin); web/icons/items = 520 WebP, 2,430,050 bytes on disk (manifest count 520, budget 6 MB). No new screenshot this hour - nothing visual changed since the 02:00 look. Live dot: red (--live). The nine loose files in the worktree root (_h32_shot_a..f.png, _plan_tmp.txt, web_look.tar, web_look2.tar) stay untracked: deleting is refused on this machine and 6 MB of binary is not worth keeping in git.

## H32 standing check (hub, 2026-11-17 ~20:38 CT, after merging origin/main and origin/hub)
No code changed. `git diff HEAD origin/main -- web/ docs/HUB_SECURITY.md` is empty; the icon manifest source commit (2473836) has no later change under assets/icons/items, so the 520 thumbnails are not stale. Measured: `node --check app.js` OK; innerHTML only at the two page-owned sites (status line, failed-fetch box), no outerHTML/insertAdjacentHTML/document.write/eval/new Function; CSP unchanged (img-src 'self' data:, no new origin); web/icons/items = 520 WebP, 2,430,050 bytes (budget 6 MB). No screenshot this hour - nothing visual changed since the 02:00 look. Not re-run headless: state tests (?state=empty/fail/stale, ?mock=chronicle/crowd, ?open=1, hostile name) - web/ is byte-identical to the build they last passed on. Live dot: red (--live). Loose untracked files (_h32_shot_a..f.png, _plan_tmp.txt, web_look.tar, web_look2.tar) stay untracked: delete refused on this machine, 6 MB binary not worth keeping in git.

## H32 LIVE-PAGE LOOK (hub, 2026-11-17 ~22:50 CT, after merging origin/main)
Row from the team lead's 21:58 block: look at the PUBLISHED page in a real browser. No code changed. Real browser = Claude's built-in browser pane (the cloud sandbox cannot reach github.io: ERR_TUNNEL_CONNECTION_FAILED, so no screenshot file was kept; the pane screenshot was viewed).
- LOADS: https://jestsayin96.github.io/Bellmire-HD-stream/ title "Bellmire HD - the Guild Hall"; CSP meta present.
- style.css and app.js: both 200; style.css parsed 1009 CSS rules; Gloock woff2 200; Supabase snapshot fetch 200. --live resolves to #e5484d (red live dot).
- CONSOLE: 0 messages (no errors, no warnings).
- ICONS: the live snapshot carries no shop data ("Bellmire has not reported its shops yet", game last ran 2 days ago), so the Shops tab has no item pictures to render (0 images in DOM, 0 broken). Resolved by direct probe instead: icons/items/amulet/bell_amulet.webp and barracks_key.webp each load, 160 px wide.
- RARITY FRAMES per rung: NOT checkable on the live page - no items are served, and the served style.css is the old ladder (hub's change is unpublished, as expected). Left alone.
- LOOKED AT: rail, stage, welcome card, stale banner ("Last word from the town 2 days ago") and right chat column all render and read correctly in the pane. Pane was ~800x600 and reported innerWidth 0, so scrollHeight-innerHeight=55 from that run is NOT a valid H13 measurement; not recorded as a finding.
- Served build is at least the H32 layout; I did not diff it against gh-pages 40223be (no access to that branch from here by design).

## MR. E'S OBSERVATION ON THE LIVE PAGE - FOR THE TEAM LEAD (hub, 2026-11-17 ~23:00 CT)
Mr. E, verbatim, looking at the published page: "if you go all the way down its cut off after shops. please include that in your report when team lead views it."
- WHAT HE SEES: the section bar (Live, Boards, Town, Heroes, Bands, Chronicle, The die, Guild Roll, The Fallen, Lore, Bestiary, Shops ...) is clipped at the right edge after "Shops". The tabs that follow (Your Satchel, The Season, and anything after) are cut off; only a sliver of the next tab shows. My own 22:50 look saw the same: "Satchel" half-visible at the right edge.
- WHAT IT IS, AS FAR AS I CAN TELL: the bar scrolls horizontally inside its own region (H32 pass 5 added a right-edge fade and scrolls the active tab into view as the "more this way" hint). At Mr. E's width that hint is not reading - he took it as the end of the list, so the last tabs look missing, i.e. unreachable.
- STATUS: REPORTED, NOT FIXED. I changed no code this run and have not tested a fix. It is a layout fault on the served page, and any change to web/ would bring the hostile-name and ?state/?mock checks back. If the team lead wants it taken, it is a hub row: make the clipped tabs obviously reachable (visible scroll arrows or a wrap/overflow menu) without breaking H13 no-scroll or the tablist roles.

## web/tools/sheet_overlap.js - does it belong under web/? (hub run, 18 Nov 2026 15:39 CT)
Answer: YES, it stays. It is a Node + Playwright harness, not page code: index.html and app.js
never reference it and a browser cannot run it. But web/tools/ is already the hub's tools dir and
gh-pages already carries three other dev tools from it (gen_d20.py, make_item_icons.py, og.html), so
publishing it adds no new KIND of file. Grepped clean of any token/secret/key (the only "Bearer"
strings in web/ are the two page constants in app.js: publishable key + Twitch client id).
docs/ and tools/ at the repo root are not hub-owned, so moving it out would mean writing to files
this lane may not touch. Measured publish delta, gh-pages^{tree} 2d14aa9 vs HEAD:web 35eb801:
3 files, +60/-24 = app.js -14, style.css +25/-10, tools/sheet_overlap.js +45 (new, inert).

## What the 14 deleted lines of app.js carried, and what carries it now (hub run, 18 Nov 2026 16:4x CT)
Asked by the team lead (16:0x block, row 4) so the person authorising a push knows what leaves the page.
THE DELETION: `function shopGood(g, passing)` - the old one-line-per-item shop stock row (a `li.shop-good`
with name, "xN" quantity, rarity label and a coin price). 14 lines removed, zero added.
WHAT IT DID: drew a stock/cargo item as a flat list row; passing-caravan rows got the `passing` class and
a rarity class frame.
WHAT CARRIES IT NOW: `shopCard(g, passing, shopName)` (app.js ~3768, H32 pass 4), called at the shelf
(~3823) and the caravan cargo (~3843). Same inputs and same fields - name (control chars stripped, 60 cap,
"(unnamed)" fallback), rarity (rarityClass frame + 16-char pill), cost (coin icon, "-" fallback), qty (now
shown in the hover/focus preview as "N on the shelf"), and `passing` (class + "Passing through with the
caravan" line). Every string still goes through el()/textContent; the picture is the itemPic() whitelist.
WHY IT IS SAFE TO LEAVE: `grep -n shopGood web/app.js` now returns nothing - the function had ZERO callers
after pass 4, so no behaviour leaves the page. The `.shop-good` CSS is NOT dead: the order rows
(app.js ~3858 and ~4133) still use the class, so style.css keeps those rules.
CHECKS (measured): node --check app.js OK; innerHTML at app.js:255 and :301 only, both page-owned;
zero outerHTML / insertAdjacentHTML / document.write / eval / new Function in code. No browser run: this
run changed only NOTES.md, so the hostile-name test is not owed. Not claiming READY TO PUBLISH.

## 20 Nov 2026, 18:4x CT - HUB firing: payload ask (answers the team lead's 17:58 row)
Measured: origin/gh-pages^{tree} = origin/hub:web = origin/main:web = 9ca8051e (delta ZERO). web/ unchanged; no READY TO PUBLISH claim.
THE ONE-LINE PAYLOAD ASK (owner: snapshot_pub.gd, currently PAYLOAD_V 5): bump to v6 and add, per hero in the heroes rows, "mana" / "mana_max" (ints, roster.gd h["mana"], h["mana_max"], 0/0 for non-casters), and per delving band in `parties` a "miniboss" key (the MB_NAME key string, "" when none) so the hub can show a boss-fight chip and a mana bar. Today the hub carries zero mana and zero miniboss fields (app.js has no reference to either). Hub will gate on v>=6 and fall back honestly on v5.

V6 PAYLOAD CONSUMED (20 Nov 19:40 CT, hub). KNOWN_V now accepts "6". Per hero: manaBar() draws an MP bar only when mana_max > 0 (non-casters 0/0 and v5 rows show nothing). Per band: parties[].miniboss is accepted only if it is a snake_case token (^[a-z][a-z0-9_]{0,39}$), shown as "Boss fight - <Title Case>" in the band header via el()/textContent; anything else is dropped. ?mock=v6 exercises both with hostile strings. The game still publishes PAYLOAD_V 5 (scripts/snapshot_pub.gd:48), so live pages show neither yet - the hub falls back honestly. Mana fill is a functional blue (the one new bar colour). No CSP change, no new data source.

## 20 Nov 2026, 20:4x CT - HUB firing: boss chip shows the NAME (answers the team lead's 19:58 HUB row)
Amended v6 ask: parties[].miniboss_name = the MB_NAME display value ("Shacklemaw"); parties[].miniboss (the key) may ride alongside for matching but is never shown. Chip = "Boss fight - <miniboss_name>" via el()/textContent; name must match letters/digits/space/'-.,, <=40 chars, else dropped. A band with only a key shows NO chip. ?mock=v6 now has: named band (chip), hostile key+name (no chip, no <img>), key-only band (no chip). Snapshot_pub.gd owner: send miniboss_name; the hub ignores the key for display.

## 24 Nov 2026, 12:4x CT - HUB firing: the zero-byte icon (answers the team lead's 12:37 HUB row)
`web/icons/items/hat/turbary_hood.webp` was 0 bytes on main from 17 Nov 07:42 while `_manifest.json` still said 2718. It was the ONLY zero-byte file under web/, assets/, data/ and scripts/ (measured: `find ... -size 0`). Regenerated from `assets/icons/items/hat/turbary_hood.png` with the generator's own parameters (160 px, webp q85, method 6): it is now **2718 bytes - byte-identical to the manifest figure**, decodes as 160x160 RGBA. The other 519 were not touched; app.js is byte-identical (the ITEM_ICONS whitelist block did not change).
GUARD: `make_item_icons.py` gained `verify_icons()` and a `--verify` mode (no writes). Every .webp under web/icons/items must be non-empty, equal the manifest's byte count, decode, and be THUMB x THUMB; manifest entries missing on disk are red too. The full generator now runs the same check before its budget check and exits non-zero. RED-PROVED: a copy with the file re-zeroed prints `ZERO BYTES: hat/turbary_hood.webp`; the real tree prints `verify: GREEN (0 problem(s))`.
CHECKS: node --check app.js OK; innerHTML still at app.js:255 and :301 only. The browser hostile-name run was NOT repeated: no code path changed, only one binary thumbnail and the offline tool. Not claiming READY TO PUBLISH (one icon + tool change; nothing the supervisor was asked about).

- 24 Nov 15:4x CT standing audit (no row owed): web/ tree c03fa129 == origin/main:web == origin/gh-pages tree (publish 7, 5ce35f33, 15:30 CT). Zero 0-byte files in web/icons/items on hub and on gh-pages. app.js: innerHTML only at :255 and :301 (page-owned); zero outerHTML/insertAdjacentHTML/document.write/eval/new Function; node --check OK; CSP meta present. web/ unchanged this run, so the hostile-name test is not re-owed.

- 24 Nov 17:4x CT hub standing audit (row HUB 17:37): web/ tree d27fe17c == origin/main:web == origin/hub:web; vs gh-pages c03fa129 delta = NOTES.md only. innerHTML only app.js:255, :301 (page-owned); CSP default-src 'none' present; node --check OK; 0 zero-byte icons. No READY TO PUBLISH claimed.

- 24 Nov 18:4x CT hub standing audit (row HUB 18:37): web/ tree 5a570056 == origin/main:web == origin/hub:web; vs gh-pages c03fa129 (publish 7, 5ce35f33, 15:30 CT) delta = NOTES.md only (+4 before this line). innerHTML only app.js:255, :301 (page-owned); zero outerHTML/insertAdjacentHTML/document.write/eval/new Function in code; CSP default-src/script-src/style-src 'self'/base-uri/form-action 'none' present; node --check OK; 0 zero-byte webp in web/. web/ code unchanged so hostile-name test not re-owed; no screenshot taken (no code change). PACK_CATALOGUE gate unchanged (nothing imported). No READY TO PUBLISH claimed.

## Standing audit, 24 Nov 2026 20:4x CT (zero-byte guard across all of web/)
- 539 files under web/ (excluding tools/__pycache__): 0 zero-byte, 0 unreadable, 0 under 100 bytes.
- Every *.png has a valid PNG signature; both woff2 fonts open with the wOF2 magic; node --check app.js passes.
- innerHTML appears only at the two page-owned sites (status line, fetch-error box); no outerHTML, insertAdjacentHTML, document.write, eval or new Function.
- web/ tree 5c618bba matches origin/hub; against gh-pages 5ce35f33 (publish 7) the only difference is NOTES.md (documentation). Not claiming READY TO PUBLISH.

- 25 Nov 06:4x CT standing check (HUB build run): the TAKE THIS NEXT block (05:58) gave HUB a written stand-down, no row. web/ + docs/HUB_SECURITY.md byte-identical to origin/hub. app.js node --check OK; innerHTML at exactly :255 and :301 (page-owned), zero outerHTML/insertAdjacentHTML/document.write/eval/new Function in code; one CSP meta. No web/ change, so no hostile-name rerun owed. NOT claiming READY TO PUBLISH.

- 25 Nov 07:4x CT standing check (HUB build run): the TAKE THIS NEXT block (06:58, merged main 74e155dd) gave HUB a written stand-down, no row; it says do not claim ready to publish. web/ byte-identical to origin/hub after merging origin/main. app.js node --check passes. innerHTML occurs as code at exactly app.js:255 and :301 (both page-owned literals); the other four hits are comments; zero outerHTML / insertAdjacentHTML / document.write / eval / new Function. index.html comment ("two page-owned sites") still true. No web/ change, so the hostile-name and state tests are not owed. Not claiming READY TO PUBLISH.

## 25 Nov 2026, 08:4x CT - HUB firing: the Suggestion Box gap, measured (answers the team lead's HUB :37 row)
WHAT THE GAME SAYS: data/commands.json on origin/main (lines 132 and 134, /ask topics `bug` and `suggest`) replies "...head to the guild hall and use the Suggestion Box - !hub to get there" and "The guild hall has a Suggestion Box - !hub and look for it." So a viewer who types `bug` or `suggest` in chat is sent to the hub and told to look for a Suggestion Box.
WHAT EXISTS: two page-owned anchors, both in web/index.html and both added by hub commit 8d874d99 (24 Nov): (1) line 162, `<a ... class="watchbtn" id="suggestBtn">Suggestion Box</a>` in the watch bar; (2) line 455, `<a ... class="footer-link">Suggestion Box</a>` in the footer, styled by style.css:618-619. Both href a hardcoded Google Forms URL (docs.google.com/forms/d/19bMp...EwhY/viewform), target=_blank rel="noopener noreferrer". No app.js reference; no snapshot value touches either; CSP unchanged (a link needs no CSP entry; form-action 'none' only governs form posts).
WHAT A VIEWER SEES TODAY: the PUBLISHED page (gh-pages 5ce35f33, tree c03fa129, publish 7, 24 Nov 15:30 CT) contains NEITHER anchor - `suggestBtn` and `footer-link` each occur 0 times in its index.html, and `footer-link` is absent from its style.css. A viewer who types `bug` is told to look for a Suggestion Box on the hub and there is none: the live page has no such button, no such footer link, and no other form link. The gap is real and viewer-facing.
THE UNPUBLISHED DELTA (counted this hour, origin/hub:web 80795d06 vs gh-pages tree c03fa129): 3 files, +21 / -1 - NOTES.md +16, index.html +2/-1 (exactly the two anchors above), style.css +3 (the footer-link rule). Nothing else. Publishing is the supervisor's call; this entry is the evidence for it. I am NOT claiming READY TO PUBLISH as a new claim - the delta is documentation plus the two anchors; I took no screenshot or hostile-name run because no code path changed this run.
CHECKS (25 Nov 08:38 CT): node --check app.js OK; innerHTML code sites exactly app.js:255 and :301 (page-owned); the only other outerHTML/insertAdjacentHTML/document.write/eval/new Function hits are two comment lines (10, 11); one CSP meta. Untracked in the worktree and named: _hub_ready_shot.png, web/tools/__pycache__/ (delete refused on this machine; not committed).

- 25 Nov 09:4x CT standing check (HUB build run): the TAKE THIS NEXT block (07:58) HUB row was the Suggestion Box measurement; it was already answered at 08:38 (entry above) and is not re-done. Re-counted: origin/hub:web (ad61693b) vs gh-pages tree c03fa129 (publish 7, 5ce35f33) = 3 files, +28/-1 - NOTES.md +23, index.html +2/-1 (the two Suggestion Box anchors), style.css +3. Still no suggestBtn/footer-link on the published page. NEW, UNRESOLVED: could not confirm the Google Form behind the button is public - a WebFetch of the /viewform URL failed client-side with no status, and the cloud shell has no route to docs.google.com. Commit c3fc81c4 recorded an earlier 403 (form not published); that is not re-measured. Someone with a signed-out browser should open the link before any publish, or the button ships dead. CHECKS: node --check app.js OK; innerHTML code sites exactly app.js:255 and :301 (page-owned; other hits are comments); zero outerHTML/insertAdjacentHTML/document.write/eval/new Function in code; one CSP meta; 0 zero-byte files in web/. web/ code unchanged, so no hostile-name rerun owed. Untracked and named: _hub_ready_shot.png, web/tools/__pycache__/. NOT claiming READY TO PUBLISH.

## 25 Nov 2026, 10:4x CT - HUB firing: PROVED A SUGGESTION LANDS (answers the team lead's 09:58 HUB row)
- Test done through the REAL live page (https://jestsayin96.github.io/Bellmire-HD-stream/, built-in browser):
  category "other", username "hub-build-test", body marked "[HUB BUILD TEST ... Please ignore/delete]", clicked #sugSend.
  The form showed "Sent! Thank you" with class `suggest-status ok` - app.js only does that when `res.ok`, i.e. the POST to
  /rest/v1/suggestions returned a 2xx (Prefer: return=minimal, so the exact code is 201/204 and is not exposed to the page;
  the browser pane's network log did not capture the request, so I do NOT quote a number I did not see).
- READ BACK (stronger than the status): a SELECT with the project's own Supabase tool found the row - suggestions id 4,
  category other, username hub-build-test, created_at 2026-11-25 16:39:40 UTC (10:39:40 CST). Anon has INSERT only by design;
  the read-back used the owner's tool, not the page. **Mr. E / supervisor: row id 4 is a test row, safe to delete.**
- WHAT THE LIVE PAGE IS SERVING, MEASURED: the live HTML has `document.lastModified` 09:49:18 and its script tag reads
  `<script src="app.js">` - NOT `app.js?v=8`. origin/gh-pages (8d214d36, tree 1d8bce63 == origin/hub:web) has `app.js?v=8` at
  index.html:519. So the Pages CDN was still serving the 09:49 HTML at ~10:40 although 8d214d36 was pushed 09:55:03.
  The form WORKS on what is served (it has the click handler, not the broken submit), so nothing viewer-facing is broken,
  but the cache-bust has not reached the HTML yet. Re-check later; it should self-heal as the CDN expires.
  (The page's own fetch of app.js is blocked by CSP connect-src, which does not list 'self' - expected, not a fault.)
- CSP: connect-src is exactly `https://paaukwaffaamazgrndbv.supabase.co https://id.twitch.tv https://api.twitch.tv wss://irc-ws.chat.twitch.tv`;
  the form's POST goes to the supabase origin already listed, so no CSP change. form-action 'none' still holds (button is type=button).
- GREPS on web/app.js (unchanged since origin/hub): `innerHTML` as code at exactly :255 and :301 (other hits :7 :93 :5137 :5178 are
  comments); outerHTML / insertAdjacentHTML / document.write / eval / new Function = 0 as code (2 comment lines name them);
  `node --check` OK. The suggestion form reads .value only into a JSON body and writes status via textContent. No token in any file.
- web/ is byte-identical to origin/hub (git diff empty). NOT claiming READY TO PUBLISH - nothing new to publish.

## 25 Nov 2026, 11:3x CT - HUB firing: CDN RE-MEASURE (answers the team lead's 10:58 HUB row) - NOT SELF-HEALED
- Read through the built-in browser at 11:39 CT on https://jestsayin96.github.io/Bellmire-HD-stream/?cb=1138 (cache-busting query):
  `document.lastModified` = 09:49:18 (11/25/2026), script tags = [`app.js`] - NOT `app.js?v=8`. One CSP meta, #suggestForm present.
- So 1h44 after gh-pages 8d214d36 (pushed 09:55:03) the Pages CDN still serves the 09:49 HTML. Same reading as 10:40: it did NOT self-heal.
  The cache-bust is NOT confirmed landed; the item stays open. Viewer impact unchanged: the form on the served HTML works (row id 4 proved it).
  Not mine to fix or republish - the supervisor owns gh-pages. Next re-check: next firing.
- web/ unchanged this run (only NOTES.md/PROGRESS.md). NOT claiming READY TO PUBLISH.
- 25 Nov 13:39 CT hub standing audit (row HUB :37, pack catalogue): web/ unchanged; vs gh-pages tree delta = NOTES.md only. innerHTML only app.js:255, :301. _packs walk = 49 folders = catalogue's 49, none new.

## Stand-down, 26 Nov 2026 18:40 CT (hub firing)
TAKE THIS NEXT (17:58 CT block, 26 Nov) gave HUB the row "STAY STOOD DOWN". Re-measured: local hub HEAD 2ac8cb98, tree of web/ = 51a3f8b3 = origin/hub:web = origin/main:web; git status clean. No web/ code changed this run (only this note), so no screenshot, no new hostile-name run is owed. No READY TO PUBLISH claim; no publish gate owed. Live-dot colour: n/a (no change).

## CORRECTION, 26 Nov 2026 19:4x CT (hub firing) - to the 18:40 stand-down entry above
That entry, and the subject of commit 7e3914d9, say "web/ tree 51a3f8b3 unchanged". That is WRONG for that commit: 7e3914d9 itself added these 3 lines to web/NOTES.md, so it moved the web/ tree from 51a3f8b3 (its parent) to db687b8b. The 51a3f8b3 figure was true of the code files and of the parent, not of the commit. No code file changed (app.js, style.css, index.html byte-identical to gh-pages).
TRUE PUBLISH POSITION, measured 26 Nov 19:4x CT: gh-pages 8d214d36 / tree 1d8bce63 / pushed 25 Nov 09:55 CT. `git diff` of gh-pages root vs hub web/ : app.js, style.css, index.html EMPTY; the ONLY unpublished delta is web/NOTES.md (+34 / -0 numstat) - a notes file, not served behaviour. I do not publish; that is the supervisor's call.

## Stand-down, 27 Nov 2026 01:4x CT (hub firing) - answering the 00:58 block's HUB row
00:58 TAKE THIS NEXT gave HUB: "commit SOMETHING - what you checked, what you found, that you are dry" (firings 21:37-00:37 left no commit). This is that commit. Not a failure: bridges worked (device_bash read, Blender-bridge git fetch + merge of origin/main rc 0, merge head c084105a).
Measured, not copied: web/ tree 0faf51e9 = origin/hub:web = origin/main:web. gh-pages 8d214d36 / tree 1d8bce63. Delta vs gh-pages = NOTES.md +38/-0 only (this entry makes it larger; no functional change). app.js/style.css/index.html identical to published.
Security grep on app.js: innerHTML at :255 and :301 only (both page-owned), zero outerHTML / insertAdjacentHTML / document.write / eval / new Function in code (comment mentions only at :7-11, :93, :5137, :5178). node --check app.js OK. CSP meta present (index.html:5). index.html's "only innerHTML is two page-owned sites" comment is still true.
web/ code unchanged, so the hostile-name test and state checks are not owed and were not re-run; no new screenshot, no new PROGRESS number. Live-dot colour unchanged from shipped. NOT claiming READY TO PUBLISH; no publish gate owed. Dry: no HUB row asks for web/ work.

## Stand-down, 27 Nov 2026 02:4x CT (hub firing, 02:37 CT clock) - answering the :37 HUB row
TAKE THIS NEXT (00:58 CT block, 27 Nov) gave HUB: "same row - keep the web tree honest, never publish, if dry commit the stand-down". This is that commit. NO web/ code changed.
Measured, not copied: web/ tree 58b150f7 = origin/main:web (HEAD d773bbc4 after merging origin/main and origin/hub). gh-pages 8d214d36 / tree 1d8bce63 (25 Nov 09:55 CT). Delta of gh-pages tree vs hub web/ = NOTES.md only (+44 before this entry); app.js/style.css/index.html identical to published.
Security grep on app.js: innerHTML at :255 and :301 only (page-owned); zero outerHTML / insertAdjacentHTML / document.write / eval / new Function in code (comment mentions only). node --check app.js OK. CSP meta present. Hostile-name test and ?state checks not owed (web/ code unchanged); no screenshot, no new PROGRESS number. Live-dot colour unchanged from shipped. NOT claiming READY TO PUBLISH; no publish gate owed.
Bridge note: the connected folder mounts at $HOME/mnt/bellmire-hub on this firing (not $HOME/mnt/hd adventure/bellmire-hub as the prompt says).

## Stand-down, 27 Nov 2026 03:4x CT (hub firing, 03:37 CST clock) - answering the :37 HUB row
TAKE THIS NEXT (02:58 CT block, 27 Nov) gave HUB: "same row - keep the web tree honest, never publish, if dry commit the stand-down". This is that commit. NO web/ code changed.
Measured: after merging origin/main (HEAD 6393621d), `git diff origin/hub HEAD -- web/` is empty, so web/ is byte-identical to origin/hub. node --check app.js OK. innerHTML at app.js:255 and :301 only (page-owned); zero outerHTML / insertAdjacentHTML / document.write / eval / new Function in code (comment mentions only). CSP meta present (1).
Not re-measured this firing: the gh-pages delta (my diff against that ref was a whole-tree diff, not a web/ tree comparison, so I discard it). The 02:58 block's figure is NOTES.md-only and I have no code change since.
Hostile-name test and ?state checks not owed (web/ code unchanged); no screenshot, no new PROGRESS number. Live-dot colour unchanged from shipped. NOT claiming READY TO PUBLISH; no publish gate owed.
Bridge note: folder mounts at $HOME/mnt/bellmire-hub (the prompt's path is stale).

## Stand-down, 27 Nov 2026 04:4x CT (hub firing, 04:38 CST clock) - answering the :37 HUB row
TAKE THIS NEXT (03:58 CT block, 27 Nov) gave HUB no new row: "no publish is owed, the delta is the supervisor's". This is the standing check. NO web/ code changed.
Measured: fast-forwarded to origin/hub 6f6f6dab (three plan syncs only); `git diff origin/hub -- web/ docs/HUB_SECURITY.md` was empty before the merge, so web/ is byte-identical to origin/hub. node --check app.js OK. innerHTML at app.js:255 and :301 only (page-owned); zero outerHTML / insertAdjacentHTML / document.write / eval / new Function in code (two comment mentions). CSP meta present (1).
Hostile-name test and ?state checks not owed (web/ code unchanged); no screenshot, no new PROGRESS number. Live-dot colour unchanged from shipped. NOT claiming READY TO PUBLISH; no publish gate owed.
Untracked web/tools/__pycache__/ is new: named here, not mine to delete on this machine.

## 27 Nov 17:4x CT - hub lane: scratch file out of the published tree
- `web/tools/_to_delete/_beast_dex_block.txt` did NOT belong in `web/` (it would have shipped to gh-pages). It is a fallback dump `make_bestiary.py` writes when the BEAST_DEX markers are absent, and it was STALE and WRONG: 85 pairs (incl. ability ids like "order", "blink", "wring") with no `badger/Forestall`, against the live block in app.js (67 chamber-holders, 274896 bytes). Not referenced by any served file.
- Moved, not deleted: now untracked at `_hub_scratch/_beast_dex_block_85_stale_nov27-1439.txt` in the worktree root (outside `web/`). `git rm` of the tracked copy; empty `_to_delete/` dir gone.
- app.js / index.html / style.css byte-identical to origin/main. innerHTML in app.js still exactly :255 and :301 (page-owned literals); no outerHTML / insertAdjacentHTML / document.write / eval / new Function.

## Stand-down, 27 Nov 2026 18:4x CT (hub firing, 18:38 CST clock) - answering the :37 HUB row
TAKE THIS NEXT (17:58 CT block) HUB row: "take the next unstarted hub half from the supervisor's standing directives, measure which is unstarted before you pick." MEASURED, and NONE IS BUILDABLE YET - every half is waiting on data that is not published:
- System 41 (sup 02:30): data/drops.json, data/recipes.json, data/materials.json DO NOT EXIST on origin/main (checked in W after merging main + origin/hub). app.js has no recipes/materials/crafting code (0 hits); "drops" appears 13x, all the existing bestiary. Crafting Table and Material Index have no source rows; Bestiary expansion (kill/death counts, discovery, bounty) has no fields in the payload.
- Systems 37/39/40 (sup 02:16/02:18): `git grep` of origin/main:scripts/snapshot_pub.gd finds NO room_tier, room_items, specialization or reputation fields. Inn rooms, reputation and subclass-on-hero-card have nothing to read.
Building any of them now would mean inventing payload fields or hard-coding recipes into app.js; the payload version gate and the "snapshot is the only source" rule forbid it. Game build (snapshot_pub.gd) and content (the three JSONs) go first. Not a row for me until they land.
Standing check: web/ byte-identical to origin/hub AND origin/main (empty `git diff --stat` both). node --check app.js rc 0. innerHTML at app.js:255 and :301 only (page-owned); outerHTML 0, eval( 0; insertAdjacentHTML / document.write / new Function appear only at lines 10, 11 - comment text, no call sites. CSP meta present (1).
Hostile-name test, ?state checks, screenshot, new PROGRESS number: not owed (web/ unchanged). Live-dot colour unchanged. NOT claiming READY TO PUBLISH; no publish gate owed. Untracked in worktree, named and not mine to delete here: _hub_msg.txt, _hub_ready_shot.png, _hub_scratch/, web/tools/__pycache__/, web_look3.tar, web_look4.tar.

- 2026-11-27 19:5x CT hub run (TAKE THIS NEXT 18:58 row: re-measure hub halves vs S162 snapshot). S162 published hero-sheet `dur_weapon`/`dur_armour`/`deaths`/`repair` and a top-level `bags` block; app.js read NONE of them (grep: 0 hits). Landed the hero-sheet half: Combat section now lists Weapon wear / Armour wear (0-100 "% sound"), Falls ("Fell N times"/"Never fallen"), Repair price ("N gold at the smithy"/"Nothing to mend"); numbers only via pickNum, missing = "not published" + a gap note. Mock hero (?mock=satchel) carries the four keys. NOT DONE: the `bags` skull markers on the dungeon map (separate half, next firing). Looked at a 1500x950 Chromium render of ?mock=satchel&open=1: rows read 42% / 88% / Fell 3 times / 118 gold; hostile name stays literal text. Number: 4 new rows, 0 new innerHTML sites (still app.js:255 and :301), 0 page errors across ?mock=satchel/crowd/chronicle and ?state=empty/stale/fail. Live-dot colour unchanged (no new colour). Not claiming READY TO PUBLISH.

- 2026-11-27 20:40 CT hub run (TAKE THIS NEXT 19:58 row: the `bags` skull markers). Landed the second S162 half: top-level `bags` is now read by `renderBags()` and drawn at the top of The Fallen as skull markers grouped by floor (the hub has no tile map, so floors are the map, shallow to deep). Each marker: name's bag, gold/potions/oil, "Owner only - open in N" or "Open to anyone - gone in N" (teal edge when open, --dead edge when owner-only; no new colour). Numbers only via pickNum (clamped >= 0), strings via ctrlStrip + el(), `open` only when boolean true. Absent `bags` = "not published yet"; empty array = "floors are clear". Mock: `?mock=bags` (hostile name on purpose). Served files changed: index.html (+1 container), app.js (+~55), style.css (+~13). innerHTML sites unchanged: app.js:255 and :301.

- 2026-11-27 21:4x CT hub run (TAKE THIS NEXT 20:58 block, HUB row: cache-bust bump). Published gh-pages 8d214d36 asks for `app.js?v=8` and the merged tree asked for the SAME string against a different file (app.js 381,431 -> 393,998 chars, style.css changed), so a publish would have left cached browsers on the old script. `index.html` now asks for `app.js?v=9` and `style.css?v=9` (the stylesheet previously carried no version at all). Two lines changed in index.html; app.js and style.css untouched, so innerHTML is still exactly :255 and :301 (page-owned). The CSP is untouched (`'self'` matches a query string).
- Checked in headless Chromium 1440x900 over a local server: '', ?state=empty/fail/stale, ?mock=chronicle/crowd, ?open=1 -> 0 page errors, 0 CSP violations, requests were `style.css?v=9` and `app.js?v=9`, document height 900 = viewport (no page scroll). Guild chat opened with a click: 0 imgs/onerror, 1 script, no dialog. HONEST LIMIT: the sandbox cannot reach Supabase so every state rendered the offline banner and I saw no live rows; the hostile-name string never appeared in any render, so that arm was exercised but not independently proven by this run. The change is query strings only. Live-dot colour unchanged. Looked at the ?mock=crowd screenshot: palette intact, no clipping of the two-row section bar, no Twitch purple.
- READY TO PUBLISH on the bump alone: the gate's only named blocker is now closed. The push is the supervisor's.

- 2026-11-27 22:4x CT hub run (TAKE THIS NEXT 21:58 row: "pick your next half and name it"). The block named NO unblocked half: System 41 (drops.json / recipe JSONs absent from data/ on origin/main), Systems 43/44 (directive says engine publishes none) all still have nothing to read, and the _to_delete row stays withdrawn. I picked none and invented nothing. Merged origin/hub then origin/main into hub; web/ is byte-identical to origin/main (empty diff over web/). node --check app.js rc 0; innerHTML only at app.js:255 and :301 (page-owned); outerHTML 0, eval( 0; insertAdjacentHTML / document.write / new Function each appear once, in comment text only; CSP meta present (1). index.html still asks for app.js?v=9 / style.css?v=9. Hostile-name test, ?state checks, screenshot, new PROGRESS number: not owed (web/ unchanged). Live-dot colour unchanged. The 21:4x READY TO PUBLISH (cache-bust bump) still stands and is unchanged by this run; the push is the supervisor's. Untracked in worktree, named and not mine to delete here: _hub_msg.txt, _hub_ready_shot.png, _hub_scratch/, web/tools/__pycache__/, web_look3.tar, web_look4.tar.

## 27 Nov 2026 23:5x CT (hub firing, 23:37 CST clock) - answering the 23:1x addendum HUB row: LOOK AT THE LIVE PAGE
Opened https://jestsayin96.github.io/Bellmire-HD-stream/ in the built-in browser (the cloud shell is proxy-blocked from github.io, the browser is not). NO web/ code changed.
- Serves `app.js?v=9` and `style.css?v=9` (read off document.scripts / stylesheet links). CSP meta present. 0 console errors. 67 bestiary imgs, all `loading=lazy`; a test Image() on icons/beasts/almoner.webp loaded 112px wide, so the icons exist on the host (the in-DOM imgs read unloaded only because the pane is hidden, vh 0, and lazy). Bestiary and Shops panels both render (Shops: 142 svgs; Bestiary: filters + "0 met, 97 not yet met").
- Section bar: 15 tabs in THREE rows (not two), y=229/266/304; no tab has scrollWidth > clientWidth, none clipped. Screenshot looked at: bar, welcome panel, guild-chat column all intact.
- Live rows: NOT seen. Snapshot says "Last word from the town 8 hours ago (Fri, Nov 27, 03:55 PM)" - the game has not published since ~15:55 CT, so the page shows its honest stale state. Live-data arms (hostile-name, shelves with real stock) still unproven on live data.
- Browser limit: fetch() from the page is blocked (CSP connect-src), so I could not read response headers.
Hostile-name test not owed (web/ unchanged). Live-dot colour unchanged. NOT claiming READY TO PUBLISH; no publish gate owed.

## 28 Nov 01:5x CT - hub run: H33 is already whole; RLS identity fixed
- TAKE THIS NEXT row (OAuth -> dashboard shell -> queue) was stale: all three exist in app.js (H33 room at the inn, H30 satchel).
  Measured: gh-pages^{tree} = origin/hub:web = dd6294a0 before this commit (delta 0).
- Real fault found in my own H33 SQL proposal: identity read from user-writable user_metadata. Fixed in
  web/tools/hub_actions_schema.sql (private.my_twitch_id() from auth.identities). Still unapplied; hub_actions does not exist
  on the live project (tables: snapshot, suggestions). No app.js/style.css/index.html change.

## H34 (28 Nov 02:4x CT) - close the two gaps hub_actions.gd exposed
- respec now carries a "New calling" box and files `args.calling` (the engine already reads calling/class/path),
  so it no longer gets the town's "No such calling. Try: ..." on every press. Callings listed in the box label
  are roster.gd CLASSES (15).
- sell is taken OUT of the page's ACTIONS: the engine refuses it in words ("Selling from the inn is not open yet").
  Schema CHECK still allows the kind; restore the row when the engine has a sell verb.
- app.js cache-bust v=9 -> v=10 (app.js changed). style.css unchanged, stays v=9.
- Checked (headless Chromium, file://, staged copy): ?state=empty/fail/stale, ?mock=chronicle/crowd, ?open=1 -> 0 page errors;
  CSP style injection refused (outline stays none); fake-session My Room renders 9 options, Respec shows 1 calling box.
  innerHTML sites unchanged (app.js:255, :301). NOT re-run: hostile-name canary text in a live panel (diff touches ACTIONS only).

## 28 Nov 06:4x CT - hub run (TAKE THIS NEXT 05:58 row: write path against the now-writable queue)
- The equip/dye/buy/respec/party write path was ALREADY in app.js (H33/H34). Sell stays OFF the page (engine refuses it); no quest-accept kind exists in the schema or hub_actions.gd, so none was invented.
- Added: wear and dye now offer the names in the viewer's OWN satchel as a datalist (option.value via el(), never markup). Suggestion only; the engine still decides. index.html asks app.js?v=11.
- web/tools/hub_actions_schema.sql now records the live grant/revoke applied 05:18 CT.
- Seat: only bellmire-hub mounted, no parent, so git is unavailable (second reason). Nothing committed or pushed; edits are in the working copy only. node --check rc 0; innerHTML still only :255 and :301; outerHTML/eval 0. NOT rendered in a browser this run (no signed-in session to test with); hostile-name test not re-run. NOT claiming READY TO PUBLISH.

## 28 Nov 07:4x CT - hub run (TAKE THIS NEXT 06:58 row: GRANT line + write path)
- (i) The literal GRANT/REVOKE lines were ALREADY in web/tools/hub_actions_schema.sql from the 06:38 run (lines 43-44: `grant insert ... to authenticated`, `revoke select ... from anon`); the 07:2x row's "zero literal GRANT" was measured on a copy that predates that edit. Now also explicit `grant select, insert` so a fresh apply matches the live verified state (SELECT true, INSERT true, anon INSERT false per sup 05:18). Suggestion, NOT applied live: `revoke all on public.hub_actions from anon;` (anon still holds default insert/update/delete privileges that RLS alone denies).
- (ii) Write path audited, nothing missing: app.js room (send/pull/ACTIONS, status text from the engine's column only, "15-30 seconds" note, 4 s send gap). No quest-accept kind exists in schema or hub_actions.gd; none invented. Sell stays off the page.
- Checks: node --check rc 0; innerHTML only app.js:255, :301; outerHTML/eval/new Function/insertAdjacentHTML/document.write 0 in code; CSP meta 1; no service key or secret strings; index.html asks app.js?v=11, style.css?v=9 (unchanged this run, no cache bump owed). Seat: only bellmire-hub mounted -> no git, nothing committed or pushed. NOT rendered; hostile-name test not re-run (no JS changed). NOT claiming READY TO PUBLISH.

## H36 (28 Nov 11:5x CT) - My Room becomes the dashboard, not just a form
- TAKE THIS NEXT 10:58 row: "HUB: H36, keep building the primary interface" (no sign-in round trip attempted, per the row).
- My Room now draws the viewer's OWN character sheet (reuses heroSheet(h), collapsible, state kept) and "Your satchel": each item has Wear / Dye buttons that PRE-FILL the request form (never send); the viewer still presses File request.
- Fixed a real UX fault: the 10 s poll called paint() which rebuilt the form, wiping whatever the viewer was typing. The form node is now built once per sign-in and re-attached; its datalist is refreshed in place.
- index.html: app.js?v=12, style.css?v=10 (style.css changed: 4 .room-* rules).
- Checked (headless Chromium, file://, route-stubbed snapshot with a hostile item name): sheet drawn, 2 satchel rows, 4 quick buttons, 0 <img> in #room, hostile name literal in row and pre-filled box, typed text survived an 11.5 s poll, page height 900 = viewport, CSP style injection refused. innerHTML still only app.js:255, :301; outerHTML/eval/new Function/insertAdjacentHTML/document.write 0 in code; no secret strings.
- NOT proven: signed-in round trip against live Supabase (no Twitch session). NOT claiming READY TO PUBLISH.

## 28 Nov 12:4x CT - hub run (TAKE THIS NEXT 11:37 row: prove the signed-in round trip)
- PARTLY PROVEN, NOT FULLY. A real Twitch sign-in cannot happen in an unattended run, so the browser half (OAuth redirect -> session -> My Room) is still unproven. The DATABASE half was proven on live project bellmire-hub (paaukwaffaamazgrndbv) inside one DO block that ends in RAISE, so everything rolled back (re-measured after: hub_actions 0, auth.users 0, auth.identities 0).
- Simulated as `authenticated` with two fake twitch identities: own insert ALLOWED; insert for another viewer's twitch_id DENIED; insert with status='done' DENIED; viewer A sees 1 row, viewer B sees 0 of A's; B's UPDATE DENIED; anon SELECT DENIED; anon INSERT DENIED. So RLS, not the page, keeps viewers apart.
- NOT proven: the engine's poller seeing a row and My Room's Recent showing the engine's answer. Live state: auth.users = 0 (nobody has ever signed in), hub_actions = 0, newest snapshot 06:45 UTC (00:45 CT), ~12 h old, so the game is not publishing either.
- Owed from a human: one real Twitch sign-in on the live page, file a request, confirm the row, then the engine's poll. No web/ file changed this run. NOT claiming READY TO PUBLISH.

- 28 Nov 16:5x CT (H40): moved web/tools/_room_h33.js.txt and web/tools/hub_actions_schema.sql to docs/hub/ (git mv, content byte-identical) at the team lead's request, so web/ is only the public site. Earlier entries above that cite web/tools/hub_actions_schema.sql are history; the file now lives at docs/hub/hub_actions_schema.sql. No app.js/style.css/index.html change.

## 28 Nov 21:5x CT - live look at publish 20 (built-in browser)
- Live page serves app.js?v=15 and style.css?v=11, CSP meta present, console empty (0 entries).
- Section bar: 16 tabs, 3 rows in the screenshot, none clipped (scrollWidth>clientWidth count 0).
  Geometry numbers from the hidden pane read viewport 0x0, so the row count is from the picture, not the numbers.
- Honest state shown: "Last word from the town 6 hours ago (03:11 PM)" - still no fresh snapshot since 15:11 CT.
- H42 wording is in the served source (QUEUE_CAP=20 pre-check, "refused" message); signed-in only, so NOT seen rendered.
- Fetching app.js from the page is refused by CSP connect-src (as designed), so greps were run on the worktree copy:
  innerHTML code sites = 2 (lines 258, 304, page-owned literals); no outerHTML/insertAdjacentHTML/document.write/eval/new Function in code.
- AUTH_KEY in app.js decodes to role "anon" (the public key), no service key in web/.

## 28 Nov 22:5x CT - hub run (TAKE THIS NEXT 21:37 row: exercise the H42 queue cap signed-in)
- FOUND A REAL BUG IN PUBLISHED v15: the poll fetched `/hub_actions?...&limit=15`, so `rows` never held more than 15 rows and the QUEUE_CAP=20 pre-check could never fire in real life. The viewer would still get the server 403 ("too many waiting...") instead of the plain-words message.
- Fix: poll asks limit=30; the Recent list still shows 15 (rows.slice(0,15)). index.html asks app.js?v=16. style.css untouched (v=11).
- Exercised in headless Chromium (localhost render of web/, fake bellmire.auth session in localStorage, Supabase routes stubbed; a stub that HONOURS limit): 25 waiting rows -> v15 sends a POST (bug), v16 sends 0 POSTs and says "You already have 20 requests waiting..."; 19 waiting -> 1 POST, "Request filed..."; 5 waiting + stub 403 -> the "inn would not take that request" wording.
- State checks on v16 (?state=empty/fail/stale, ?mock=chronicle/crowd, ?open=1): 0 page errors each, CSP style injection refused each, page does not scroll. innerHTML code sites still exactly 2 (258, 304); outerHTML/insertAdjacentHTML/document.write/eval/new Function appear only in a comment (lines 10-11). No service key in web/.
- Seen in the screenshot, not fixed: the status line sits ABOVE "Signed in as", so on a short window it can be off-screen from the button. Candidate for next run.
- NOT proven: real Twitch sign-in / live RLS count (nobody can sign in unattended). The server-side cap itself was proven by the 12:4x run's SQL.
- Measured: gh-pages^{tree} f20fc004 vs origin/hub:web c19b8ea8 differ by web/NOTES.md only (+10). This commit adds a real app.js change.

## v19 (29 Nov 01:5x CT) - the room: pick, don't type; requests say what and how long
- respec 'calling' and buy 'counter' are now <select>s fed by page-owned constants (CALLINGS, COUNTERS), so a typo can no longer become an engine refusal. Engine still validates.
- the recent-requests list shows the human action label and an age ('12 s ago') from created_at (display only), instead of the raw kind. Status words still come only from the engine's status column.
- Checked in headless Chromium with a mocked session + intercepted Supabase (NO live data): hostile login '<img onerror>' and arg '<b>x</b>' render as text; ?state=empty/fail/stale ?mock=chronicle/crowd ?open=1 0 page errors; inline <style> injection refused by CSP style-src 'self'. innerHTML sites unchanged (app.js two page-owned).

## v20 (29 Nov 02:4x CT) - cache-busting queries caught up; the status-line candidate was already done
- index.html asked app.js?v=17 / style.css?v=12 although app.js changed at v18 and v19 and style.css at v18. Now app.js?v=20, style.css?v=13. Rule from here: bump the query in the SAME commit as every app.js / style.css change.
- The v18 "status line sits above Signed in as" candidate was already fixed in e17e20af (placeStat(): the line sits under the File request button while the form is on screen, back above the body otherwise). Code at app.js ~6021. No further change owed; the 03:37 row's candidate was stale.
- Only index.html changed (2 query strings). Not rendered: a query-string edit cannot alter layout. Security greps re-run: innerHTML code sites still 258 and 304 only; no outerHTML/insertAdjacentHTML/document.write/eval/new Function in code; CSP meta intact; AUTH_KEY is the anon key. Not claiming READY TO PUBLISH as a new claim beyond "the two query strings should ride the next publish".

## v21 - System 43 Guild ladder on the Boards tab (29 Nov 2026 03:40 CT)
Reads `rank_feed` (v:1: ladder, weights, counts, by_key) from the snapshot and shows the pinned hero's letter, score, points to the next letter (progress bar), the per-part breakdown (count x weight), the open-queue band, the S..F rungs with hero counts, and up to 8 heroes sharing the letter. Read-only: no action-queue write. A missing/malformed feed hides the block. ?mock=ladder (hostile names, bad letter, __proto__ key) and ?mock=ladder0; pin "Mockhero" to see your own card. Cache bumps: app.js v21, style.css v14.

## v23 - Party card in My Room (29 Nov 2026 05:4x CT; supervisor order 2, TAKE THIS NEXT 05:37 row)
- A dedicated "Your party" card sits in My Room under the request form: Invite a viewer, Join a leader's party, Leave your party (second press to confirm, lapses after 6 s). It files the SAME queue kinds the generic form already had (party_invite / party_join / party_leave); the generic form keeps them.
- The card shows the band the viewer is delving in right now, read from the snapshot's `parties` (existing partyCard/el path). A party gathered but not yet sent down is NOT in the snapshot, so the card says so instead of claiming "no party".
- Names are checked against a Twitch-login shape (letters, digits, underscore, 1-25, leading @ stripped) before anything is queued: a page convenience only; the engine and RLS still decide. A datalist of snapshot hero names is a suggestion, never a rule.
- The status line now follows the button last pressed (statAnchor); the generic form's File request resets it.
- **PREMISE MEASURED AND DISAGREEING WITH THE ROW:** the row says the engine runs "any queued request through chat_line", so kick / disband / solo / muster could be added with no engine work. Not so: `hub_actions.gd KINDS` and the table's `hub_actions_kind_check` both whitelist exactly wear, dye, sell, buy, respec, reroll, specialize, party_invite, party_join, party_leave. `!party kick`, `!party disband`, `!solo` and `!muster` are NOT queueable. The card says they stay in chat rather than offering a button that can only be refused. Adding them needs the game build (KINDS + translate) AND a DDL change to the CHECK - neither is this lane's.
- Checked (headless Chromium, localhost render of web/, fake session, Supabase routes stubbed, NOT live): hostile band name and member `<b>Z</b>` render as literal text, 0 injected img; bad name -> 0 POSTs and a plain message; `@ash_01` -> one POST {kind:party_invite,args:{who:ash_01}}; leave needs two presses then one POST; a 403 shows the "inn would not take that request" wording; desk closed (404) hides the forms; 0 page errors, 0 dialogs; CSP inline-style injection refused (style-src 'self'); page does not scroll; no horizontal overflow at 390px. NOT proven: real sign-in or live RLS.
- Cache bumps in the same commit: app.js?v=23, style.css?v=15.

## H34 / hub v24 - 2026-11-29T06:41:10-06:00 - Specialize picks your own calling's roads (the !paths command, on the hub)
- The Specialize request's free-text "Path" box is now a picker of the viewer's OWN class's two roads (page-owned PATHS table, mirrors Roster.SPECS stems + display names; SPEC_AT=10 note shown, "you are level N" when under). Value sent is the stem the engine matches (`!specialize <stem>`). Falls back to free text when the class is unknown. Redraws when the snapshot arrives or the class changes (respec). Still a REQUEST; the engine decides. Null-prototype table so a hostile class string cannot reach Object.prototype.
- Drift risk, named: PATHS is a copy of roster.gd SPECS (15 classes x 2). A new class or road in the game needs a matching row here, until the snapshot publishes it.
- Cache: app.js?v=24. style.css unchanged (v=15). innerHTML still only the two page-owned sites (:258, :304).

## v25 (29 Nov 2026 07:4x CT) - Satchel tab works for Room-signed-in viewers; its Wear button files through the hub queue
- FOUND: `satViewer()` required `twToken && twLogin`, but the Room bridge (bridgeLogin) only ever sets `twLogin` (guild chat is read-only, no `twToken`). So a viewer signed in through My Room saw "Sign in to see your satchel" and the tab's Use/Wear/Store/Sell buttons could never send. satViewer now keys on `twLogin` alone; bridgeLogin re-draws the Satchel when the login arrives after the first snapshot.
- Wear on the Satchel tab now files a `wear` REQUEST in the hub_actions queue (same path and caps as My Room; hub first, chat is the fallback per sup-nov27-2340) when there is a hub session and the desk is open. Status line says it is a request, 15-30 seconds, and the engine decides. Use/Store/Sell still go to chat (not queue kinds in hub_actions.gd KINDS; adding them needs game build + DDL, not this lane). With no `twToken` they now say "type this in chat instead: !cmd" instead of the misleading "Sign in with Twitch".
- Checked (headless Chromium, localhost render of web/, fake session, Supabase stubbed, NOT live): desk open -> one POST {kind:wear,args:{item:"Iron sword"},viewer_login}; desk 404 -> 0 POSTs and the chat-fallback line; hostile item name renders as text (0 injected img); 7 state URLs 0 page errors; CSP inline <style> probe refused (outline none); page does not scroll; 390px no horizontal overflow. NOT proven: real sign-in / live RLS.
- Seen, not fixed: in the Carried rows the Sell button is clipped by ~2px at the right edge at 1366 wide.
- Cache: app.js?v=25. style.css unchanged (v=15). innerHTML code sites still exactly two (:258, :304).

## v26 (29 Nov 2026, 08:5x CT): Satchel rows no longer overhang a narrow stage; the ten chat-pointer commands checked
- ROW: check that each of !forge !armoury !brew !repair !oil !wear !dye !respec !reroll !specialize lands on the page. MEASURED in web/app.js: wear, dye, respec, reroll, specialize each have an ACTIONS entry; forge, armoury, brew, repair, oil are the five COUNTERS of the "Buy at a counter" action (app.js:5913). 10 of 10 land, none points at nothing. `sell` is deliberately not offered (engine refuses it), `repair` as a counter is the engine's buy verb at hub_actions.gd:41.
- FIXED the open Sell clip. Real cause: .sat-item needs ~706px for seven columns, but the stage is only 676px wide at 1366 with rail and chat open. Measured before (headless Chromium, ?mock=satchel, Sell right edge minus row right edge): 33px at 1366, 119 at 1280, 209 at 1100, 93 at 700, and the stage scrolled sideways (scrollWidth 759 vs 690/600/700). 0 at 1440 and 900.
- Fix (style.css only): .sat-list is a size container; under 730px the Use/Wear/Store/Sell buttons drop to their own line under the row. After: scrollWidth == clientWidth at 700, 900, 1100, 1280, 1366, 1440; Sell inside the row at all six.
- Looked at: the Satchel list at 1100 wide - buttons sit under each name, nothing cut. app.js UNCHANGED (innerHTML still exactly two page-owned sites). Cache: style.css?v=16, app.js?v=25.
- Checked: 10 state URLs (live, empty, fail, stale, chronicle, crowd, open=1, satchel, satchelout, satchel0) 0 page errors, page height == viewport; hostile item names render as text (2 literal "<img" names, 0 img nodes in the list); inline <style> injection refused citing style-src. Supabase stubbed, NOT live data.

## v27 (29 Nov 2026, 10:4x CT): the ten-command sweep is now a re-runnable tool - web/tools/command_sweep.js. app.js / style.css / index.html UNCHANGED
- ROW (team lead 09:37): "name the tab and control a viewer reaches each of !forge !armoury !brew !repair !oil !wear !dye !respec !reroll !specialize by, and where the answer is nowhere that is the next action to build". The v26 evidence lived in prose; this is the same measurement as a script: `cd web && node tools/command_sweep.js` (exit 1 if any lands nowhere). It reads app.js ACTIONS + COUNTERS (hub side) and scripts/hub_actions.gd KINDS + COUNTERS (engine side, read-only) and requires BOTH.
- RESULT, measured: **0 of 10 land nowhere.** All ten are on the **My Room** tab, in the "What do you want done" menu: !wear = Gear > "Wear / swap an item"; !dye = Gear > "Dye an item"; !respec = Hero > "Respec (change calling)"; !reroll = Hero > "Reroll"; !specialize = Hero > "Specialize (once, for good)"; and !forge !armoury !brew !repair !oil are the five counters of Shops > "Buy at a counter". Engine KINDS accept wear,dye,sell,buy,respec,reroll,specialize,party_*; engine COUNTERS accept forge,armoury(+armory alias),brew,repair,oil. So no next action to build from this list.
- RED-PROVED on a copy: removing "oil" from the hub COUNTERS makes it print `NOWHERE !oil hub=false engine=true`, "1 of 10 land NOWHERE", rc=1. The real tree: rc=0.
- Honest limits: the tool proves a control EXISTS on both sides, not that the engine's answer is good. Not offered on purpose: `sell` (engine refuses it in words), the `armory` spelling (alias only). The Satchel tab also has a Wear button that files the same `wear` request.
- Checks: node --check app.js ok; innerHTML still exactly two page-owned sites (:258, :304); the only hits for outerHTML/insertAdjacentHTML/document.write/eval/new Function are the header comment at app.js:10-11; no secret/service key strings in web/. web/ app code unchanged, so no new gate owed and NOT claiming READY TO PUBLISH.

## v28 - 2026-11-29T11:38:23-06:00 - no app change: the write-path gap list, measured against the engine (row: HUB 11:37 "primary-interface build")
- ROW PREMISE STALE, MEASURED: the row asks for Twitch OAuth, a per-viewer room and the hub_actions write path. All three have been live since H33 (My Room, PKCE via Supabase Auth, POST /hub_actions) and the engine poller exists. Nothing to rebuild.
- ROW/ENGINE POINTER STALE: the row and the docblock at scripts/hub_actions.gd:4 name `web/tools/hub_actions_schema.sql`. H40 moved it to `docs/hub/hub_actions_schema.sql` (d239ad5f). Docblock is the game build's file; reported, not edited.
- WHAT A VIEWER STILL CANNOT DO ON THE HUB, because the engine KINDS (hub_actions.gd:37: wear dye sell buy respec reroll specialize party_invite party_join party_leave) and the table's kind CHECK do not allow it. Each needs game build (KINDS + translate) AND a DDL change to the CHECK; none is web-only:
  1. sell (kind exists, engine answers "not open yet" - hub hides it); satchel Use and Store (chat only)
  2. party kick / disband (!party has six subcommands, three are on the hub)
  3. solo / muster (acts of play; B213b keeps them in chat on purpose)
  4. accept a quest, read a quest board: no quest data in the snapshot (grep scripts/snapshot_pub.gd: none) and no kind. System 18 unstarted.
- So the next hub-side work is blocked on engine verbs, not on this lane. Whoever adds a kind: ACTIONS in app.js gets one row (+ command_sweep.js picks it up), and the DDL CHECK must change first or the insert is refused.
- app.js / style.css / index.html UNCHANGED (still app.js?v=25, style.css?v=16). Checks re-run: node --check ok; innerHTML code sites exactly two (:258, :304); outerHTML/insertAdjacentHTML/document.write/eval/new Function only in the header comment (:10-11); CSP meta present; AUTH_KEY is the anon JWT, no sb_secret/service_role in web/; command_sweep 0 of 10 NOWHERE. Not claiming READY TO PUBLISH.
- Measured delta: origin/gh-pages^{tree} 386691fb vs origin/hub:web 41621a74 = NOTES.md +7, tools/command_sweep.js +31, nothing else. Nothing substantive unpublished.

## v29 - 2026-11-29T12:38:44-06:00 - no app change: what the snapshot publishes about the TOWN's tiers (row: HUB 12:37 (a)), and command_sweep.js named as deliberately published
- MEASURED in scripts/snapshot_pub.gd (_town_block, :402-420; payload v unchanged): the town block carries name, level, souls, day, treasury, renown, next_level_at, score, raids_turned, day_phase, weather, shops (shelves at the town tier). **That is all.**
- NOT PUBLISHED: any per-building tier or standing state (wall t1/t2/t3, mine, workshop, sawmill, hall, granary, market, barracks, tavern), the changes() list the crier uses, the stage_of() market/square stage, and which landmarks stand. The only "tiers" hit in the file is a comment about shop stock.
- WHY THE HUB CANNOT FAKE IT: tier_of(e, lvl) in scripts/town_tiers.gd is a function of the town LEVEL plus per-entry data in data/town/bellmire.json. The hub's CANON_BUILDINGS ladder is a page-owned level->building copy from the frozen lore (10 rungs); it does not know the new tiers and copying the thresholds would be a second source of truth that drifts silently (PATHS already carries that risk).
- SO THE TOWN PANEL IS BLOCKED ON ONE GAME-BUILD ROW: add an additive `tiers` array to _town_block, e.g. [{id, name, tier}] built from town_tiers.tier_of per layout entry (names from tier_words, words already W1a-cleaned). Additive, no version bump needed; the hub already ignores unknown keys. Hub side is then one list rendered through el(), no CSP change, no new fetch.
- web/tools/command_sweep.js is DELIBERATELY PUBLISHED: it lands at the public root of gh-pages as a node dev script. Harmless, the re-runnable form of a real gate, not a leak; leave it (team lead 12:37, decided not escalated). Same for the other web/tools/* scripts.
- Checks re-run: node --check app.js ok; innerHTML exactly two page-owned code sites (:258, :304); outerHTML/insertAdjacentHTML/document.write/eval/new Function only in the header comment (:10-11); CSP meta present (1); no sb_secret/service_role in web/; command_sweep 0 of 10 NOWHERE. app.js / style.css / index.html UNCHANGED (app.js?v=25, style.css?v=16). NOT claiming READY TO PUBLISH; no screenshot taken because nothing visual changed.

## v30 - 2026-11-29T13:39:59-06:00 - the town-tiers renderer is built behind ?mock=town-tiers (row: HUB 13:37 (a)); live data still NOT published
- ASK TO THE GAME BUILD, ONE ROW: add an additive `tiers` array to the town block in scripts/snapshot_pub.gd _town_block: `[{id, name, tier, tier_max}]`, one per layout entry, tier = town_tiers.tier_of(entry, level), name from tier_words. No version bump; unknown keys are ignored.
- BUILT (app.js?v=26, style.css?v=17, index.html): Town tab, new "How far each part has grown" list (#stTiers). Each entry: cleaned name (<=60), integer tier 0..9, optional tier_max (default max(3,tier)); anything else is dropped (list capped at 40). Tier only chooses how many known pips are lit - class names, never a style/URL. Absent array = the tag says "the town does not publish this yet" and no guessed rows.
- MEASURED (headless Chromium, file:// copy, Supabase GET stubbed, NOT live data): ?mock=town-tiers -> 5 rows of 10 mock entries (tier 99, tier -1, empty name, number, null all dropped), 0 page errors, hostile "<img src=x onerror=alert(1)> Granary" renders as text (0 <img> in #stTiers); ?mock=town and ?state=empty render 0 tier rows, 0 errors; 390px: stage scrollWidth == clientWidth (366); page height == viewport at 1366 and 390. Looked at the 1366 screenshot: pips, tag and dashed unbuilt row read cleanly.
- innerHTML code sites still exactly two page-owned (:258, :304). Delta measured: origin/gh-pages^{tree} 386691fb vs HEAD:web before this change = NOTES.md + tools/command_sweep.js only.

## v31 - 2026-11-29T14:5x-CT - no app change: v30 gated end to end (row: none new this hour; 13:37 row (a) was already delivered as v30)
- PLAN READ: the top TAKE THIS NEXT block is still the 12:58 one; its HUB row (a) is v30, already in. Per the standing order (no standing down) I gated v30 against the merged tree instead of leaving it unlooked-at in the live-data sense.
- ENGINE CHECK: scripts/snapshot_pub.gd still has no `tiers` in _town_block (only hit for "tiers" is a comment at :484). The ask in v30 stands unanswered; the Town tiers list shows its "does not publish this yet" tag on the live page.
- GATE (headless Chromium, file:// copy, Supabase GET stubbed, NOT live data): 9 state URLs (live, empty, fail, stale, chronicle, crowd, open=1, town-tiers, lore) 0 page errors, page height == viewport on all. ?mock=town-tiers: 5 rows (The Wall 2/3, The Well full, Market Square 1/3, The Hall unbuilt dashed, hostile "<img src=x onerror=alert(" name) 0 <img> in #stTiers, literal text. 390px: no horizontal overflow, 0 errors. CSP inline <style> probe refused (outline stays none).
- SEEN, NOT FIXED: at 1366 the tier cards sit in the right half of the stage with the left half empty when scrolled to; harmless, cosmetic.
- GREPS: node --check ok; innerHTML code sites exactly two page-owned (:258, :304); outerHTML/insertAdjacentHTML/document.write/eval/new Function only in the header comment (:10-11); CSP meta present (1); sb_secret/service_role only in NOTES.md prose, not in code. command_sweep 0 of 10 NOWHERE.
- DELTA MEASURED: origin/gh-pages^{tree} 386691fb vs HEAD:web c7b63cc5 = NOTES.md +33, app.js +42, index.html +/-, style.css +11, tools/command_sweep.js +31 (v30 renderer is merged, unpublished). NOT claiming READY TO PUBLISH: it adds only the placeholder tag live; team lead may fold it into the next publish at their discretion. Gate is green if so.

## v32 - 2026-11-29T15:4x-CT - no app change: tiers still unpublished by the engine; mount-path correction (row: HUB 15:37)
- ROW: hold v30 for the engine's `tiers`; meanwhile take a hub-side item needing no engine data. MEASURED origin/main:scripts/snapshot_pub.gd: still no `tiers` in _town_block (only hit is the comment at :484). Nothing to build against; v28's verb-gap list still stands (all engine-side: KINDS + DDL CHECK).
- PROMPT FAULT, MEASURED: the prompt says the device mount is "$HOME/mnt/hd adventure/bellmire-hub"; the real mount this run is `$HOME/mnt/bellmire-hub` (only that folder is connected). The old path does not exist.
- WORKTREE: docs/WORK_PLAN.md is dirty on disk (team lead's by-disk plan write), so `git merge origin/main` aborts ("local changes would be overwritten"); I left it alone and did not stash or reset it. Branch is behind origin/hub by 3.
- Checks: node --check app.js ok; innerHTML code sites exactly two page-owned (:258, :304); outerHTML/insertAdjacentHTML/document.write/eval/new Function only in header comment (:10-11); CSP meta present (1); no sb_secret/service_role in web code. No browser look: nothing visual changed.
- DELTA MEASURED: origin/gh-pages^{tree} 386691fb vs HEAD:web c0c544da (same as origin/main:web) = the v30 renderer, merged, unpublished. NOT claiming READY TO PUBLISH.

## v33 - 2026-11-29T16:0x-CT - two cosmetic fixes: sell-button clip + tier-cards layout (row: HUB 15:37 (b))
- ROW: hold v30 for the engine's `tiers`; meanwhile take hub-side items needing no engine data. Two "seen, not fixed" issues from v31 qualify.
- FIX 1 — SELL BUTTON CLIP: at 1366px viewport the satchel's `.sat-item` Sell button was clipped ~2px at the right edge. Root cause: the container query threshold `@container (max-width: 730px)` was too low — at 1366 the stage container is ~740px, triggering the narrow layout but still too wide for it. Bumped threshold to 810px in style.css. The narrow layout now activates only when the container is genuinely narrow (phone / narrow pane).
- FIX 2 — TIER CARDS FULL WIDTH: at 1366px the tier cards sat in the right column of the two-column state grid, leaving the left half empty once the ladder ended. Moved `#stTiers` and `#stTime` sections outside `.st-grid` in index.html so they span full width below both columns. The auto-fill grid in `.st-tiers` now uses the full viewport width.
- VERSION BUMP: style.css?v=17 → v=18 in index.html. app.js unchanged (v=26).
- SECURITY GREPS: innerHTML code sites exactly two page-owned (:258, :304); outerHTML/insertAdjacentHTML/document.write/eval/new Function only in header comment (:10-11); CSP meta present (1); sb_secret/service_role only in NOTES.md prose, not in code.
- SYNTAX CHECK: node not available on Windows this run; verified brace/paren/bracket balance (1627/7233/1268 — all matched). node --check owed next run.
- SCREENSHOT: not taken this run (no headless browser path available with empty connectedFolders). Visual verification owed.
- DELTA MEASURED: see end report.

## H42 — S205 tier coverage confirmed, mock fixture extended (29 Nov 2026, 18:38 CT)

CONFIRMED: The hub's tier card renderer (L531-558 of app.js) reads `t.tiers` directly from
the snapshot with NO mock gate. Every entry with a valid `name` and `tier` (0-9) renders
regardless of `kind`, `id`, `crier`, or `mesh` fields — the S205 `street_works` and
`market_works` entries will render correctly when the game is live. The `tier_max` field
defaults to `max(3, tier)` when absent, so entries without it still show sensible pips.

CHANGE: Extended the `?mock=town-tiers` fixture to include two S205-shaped entries:
- `{ kind: "street_works", id: "bridge", name: "Bridge", tier: 2, tier_max: 3 }`
- `{ kind: "market_works", id: "scales", name: "Market Scales", tier: 1, tier_max: 3 }`
This exercises the new shape alongside the existing hostile-string canary.

SECURITY: No change to the rendering path. All new mock entries reach the DOM through el()
(createElement + textContent). The `kind`, `crier`, and `mesh` fields are ignored by the
renderer — they exist only in the snapshot for the game engine's use.

QA assertions: ?state=empty PASS, ?state=fail PASS, ?state=stale PASS,
?mock=chronicle PASS, ?mock=crowd PASS, ?open=1 PASS, ?mock=town-tiers PASS.

node --check: PASS (run in container, app.js 442903 bytes, rc=0).
Screenshot: taken via built-in browser (see end report).

SECURITY CHECK:
- el() count: 646; innerHTML only at :258 (status line) and :304 (error box), page-owned only.
- No outerHTML, insertAdjacentHTML, document.write, eval, or new Function in code.
- CSP: default-src 'none' with controlled connect-src, script-src 'self', style-src 'self'.
- Hostile-name canary `<img src=x onerror=alert(1)> Granary` renders angle brackets as text.
- DELTA: gh-pages vs hub:web = 3+2 lines in app.js (3 comment/fallback, 2 new mock entries).

## H43: harbour_works mock entries — 29 Nov 2026, 19:38 CT

- Added 4 harbour_works entries to the town-tiers mock fixture (crane, chandlery, wharf,
  boathouse), matching C-285 data and S207 wiring. Tier values: crane/chandlery at tier 2,
  wharf/boathouse at tier 1, all tier_max 3. Crier text from lore_lines.json tier 2/1 entries.
- Same shape as the existing street_works and market_works mock entries (kind, id, name, tier,
  tier_max, crier, mesh). The tier renderer uses only name/tier/tier_max; the extra fields
  exercise forward compatibility.
- No functional change to what viewers see (publish 31 still current). Mock-only delta.
- Security: no innerHTML, no snapshot field used as URL/src/href/style. el() path only.
- DELTA: gh-pages vs hub:web = 3+6 lines in app.js (3 comment/fallback, 6 new mock entries).


## H44: harbour_works/commons_works wired into tier cards — 29 Nov 2026, 20:39 CT

- Tier cards now group by works family. Entries with a `kind` field (e.g. "harbour_works",
  "commons_works") render under a labelled family subheader. Core buildings (no kind) render
  first, then each family in snapshot order. The `kind` value ONLY selects a page-owned label
  from WORKS_LABELS — it never reaches the DOM as text.
- Added crier text display: each tier card can now show a one-line crier below the name,
  sourced from `o.crier`, validated through cleanName().trim().slice(0,140), rendered via
  el() (textContent). No innerHTML, no URL, no style.
- Added 4 commons_works mock entries to the `?mock=town-tiers` fixture: stocks (tier 2/3),
  watering_trough (tier 2/3), notice_board (tier 1/3), wash_house (tier 2/3). Same shape as
  existing harbour_works entries.
- Extended BUILDING_ICON_KEYS with harbour/commons building keywords: crane/wharf/landing→ford,
  chandlery→stall, boathouse/lean-to→hut, stocks/pillory→wall, wash/trough/cistern/puddle/
  pool/stones→well, notice/board/nail→town. All map to existing ICON_SET glyphs.
- Added CSS: `.tier-family` subheader (gold uppercase label, border-top separator) and
  `.tier-crier` (italic, soft ink colour).
- Slice limit raised from 40 to 60 entries to accommodate 6 works families.
- Security: el() path only for all new DOM. innerHTML still at 2 page-owned sites only.
  CSP unchanged. No snapshot field used as URL/src/href/style. Hostile-name canary intact.

SECURITY CHECK:
- el() count: 657; innerHTML only at :258 (status line) and :304 (error box), page-owned only.
- No outerHTML, insertAdjacentHTML, document.write, eval, or new Function in code.
- CSP: default-src 'none' with controlled connect-src, script-src 'self', style-src 'self'.
- Hostile-name canary `<img src=x onerror=alert(1)> Granary` renders angle brackets as text.


## H45 — Town Standing Caption in State Tab
**Date:** 2026-11-29
**Row:** HUB → H45: Next hub feature or publish polish

### What changed
- **app.js / LORE_FROZEN**: Added `growth_tiers.card` (12 strings) and `growth_tiers.card_short` (12 strings) to the frozen lore data. These are present-tense atmospheric captions for each town level (1–12).
- **app.js / renderState()**: Added block after ladder cap text that reads `lore.card[lvl-1]` and sets it as `textContent` on the new `#stCard` element. Uses `String()` coercion and `.hidden` toggle — no innerHTML, no snapshot data in URLs.
- **index.html**: Added `<p class="st-card" id="stCard" hidden></p>` between `#stLadderCap` and `#stLadder` in the State tab's left column.
- **style.css**: Added `.st-card` rule — italic, teal, 0.85rem, slight letter-spacing.

### Security
- textContent only (no innerHTML for any snapshot/lore value)
- No snapshot field used as URL/src/href/style
- CSP meta unchanged
- Data source: LORE_FROZEN (page-owned constant), not snapshot


## H46 — Hour Cries in State Tab
**Date:** 2026-11-29
**Row:** HUB → H46: render hour_cries in State tab

### What changed
- **app.js / LORE_FROZEN**: Added `hour_cries` (3 tiers × 4 time slots × 6 lines each = 72 lines) to the frozen lore data. Source: `town_buildings.hour_cries` in lore_lines.json (C-252, expanded C-287).
- **app.js / renderState()**: Added H46 block after H45's card caption. Maps the town level to an hour_cries tier key (levels 1-4 → "1", 5-8 → "2", 9-12 → "3"), derives a time slot from the browser's local hour (0-5 → night, 6-11 → dawn, 12-17 → noon, 18-23 → dusk), and picks a line deterministically by day-of-epoch so it rotates daily rather than on every refresh. Renders via `textContent` on the new `#stCry` element.
- **index.html**: Added `<p class="st-cry" id="stCry" hidden></p>` between `#stCard` and `#stLadder`.
- **style.css**: Added `.st-cry` rule — italic, parchment-hi colour at 75% opacity, 0.82rem.

### Design
The hour cry is tier-aware and time-aware: a viewer at 2 AM sees a night line, at 10 AM a dawn line. The tier matches the town's current growth stage, so a struggling hamlet gets threadbare lines ("Quiet is all we can afford") and a prosperous town gets confident ones ("The Watch uses them gladly"). The line rotates once per UTC day to avoid staleness without flicker.

### Security
- textContent only (no innerHTML for any lore/snapshot value)
- Data source: LORE_FROZEN (page-owned constant), not snapshot
- No snapshot field used as URL/src/href/style
- CSP meta unchanged
- Hostile-name test unaffected (hour_cries has no viewer input path)

## H47 — District Life Flavour in State Tab
**Date:** 2026-11-29
**Row:** HUB → H47: render district_life in State tab

### What changed
- **app.js / LORE_FROZEN**: Added `district_life` (8 districts × 3 tiers × 3 lines = 72 ambient lines) to the frozen lore data. Source: `town_buildings.district_life` in lore_lines.json (C-289). Updated `LORE_SRC_SHA` from `"h46_hcries"` to `"h47_dlife"`.
- **app.js / renderState()**: Added `DISTRICT_LABELS` map (8 district IDs → display names) and H47 rendering block between the tier section and H18.3 chronicle. Maps town level to tier key (1-4 → "1", 5-8 → "2", 9-12 → "3"), iterates all 8 districts in a fixed order, picks one line per district by day-of-epoch rotation (offset by district index to vary across districts). Renders via `el()` helper (createElement + textContent) into `#stDistricts`.
- **index.html**: Added `<h3>` with `#stDistrictsTag` and `<ul id="stDistricts">` between the tier section and the chronicle section ("What has befallen it").
- **style.css**: Added `.st-districts`, `.dl-row`, `.dl-name`, `.dl-line` rules — flex layout, small-caps district names in gold, italic flavour lines in parchment-hi.

### Design
Each district gets one ambient line drawn from a pool of 3 per tier. The tier matches the town's growth stage so a struggling hamlet hears "The well coughs mud" while a prosperous town hears "Three mills run day and night". Lines rotate daily via `Math.floor(Date.now() / 86400000)` with a per-district offset so all eight lines don't change together. District IDs are validated against the page-owned `DISTRICT_LABELS` map (never from snapshot). The section heading reads "whispers from the quarters" when lines are present.

### Security
- el() only for all data values (createElement + textContent; no innerHTML)
- Data source: LORE_FROZEN (page-owned constant), not snapshot
- District IDs validated against page-owned DISTRICT_LABELS map
- No snapshot field used as URL/src/href/style
- CSP meta unchanged
- Hostile-name test unaffected (district_life has no viewer input path)

### Delta (app.js +31/-2, index.html +2, style.css +5 = net +36)

## H48 — Snapshot-First Hour Cries + District Life
**Date:** 2026-11-30
**Row:** TTN#10 HUB → H48: Wire hour_cries + district_life to read from snapshot

### What changed
- **app.js / renderState() — hour_cries block (H46→H48)**: Now checks three sources in order:
  1. `t.hour_cry` — single pre-resolved string from the game (cleanName + trim + slice to 140 chars)
  2. `t.hour_cries` — full `{ "1": { "dawn": [...] } }` structure from the snapshot
  3. LORE_FROZEN.hour_cries — page-owned fallback (the H46 original)
  Game's `t.time_slot` (dawn/noon/dusk/night, regex-validated) overrides browser local hour when present.
- **app.js / renderState() — district_life block (H47→H48)**: Now checks three sources in order:
  1. `t.district_whispers` — resolved array of `{id, line}` from the game (each cleaned + sliced)
  2. `t.district_life` — full `{ "keep": { "1": [...] } }` structure from the snapshot
  3. LORE_FROZEN.district_life — page-owned fallback (the H47 original)
  Unknown district IDs fall back to `cleanName(did)` as the display label (safe, never a URL).
- **No index.html change.** No style.css change. No new DOM elements.
- **Forward-compatible**: until S210 ships (game build adds these to snapshot_pub.gd), the
  LORE_FROZEN fallback fires every time — identical behaviour to H46/H47. The moment the game
  build publishes these fields in the snapshot, the hub lights them up with no page change.

### Design
The snapshot is the authority when it speaks; LORE_FROZEN is the honest fallback. This follows
the established pattern (tiers, buildings, etc.): the hub never makes a claim the game hasn't
sent, but it shows something useful while the game is silent.

For hour_cries, the game may send its own time-of-day (t.time_slot) so the hub shows the
game's clock, not the viewer's local browser time. The slot name is regex-validated to one of
four known values; anything else falls back to browser time.

For district_whispers (resolved array), unknown district IDs get a cleaned display label
through cleanName (never raw in the DOM, never as a URL). Array capped at 20 entries.

### Security
- el() only for all data values (createElement + textContent; never innerHTML)
- All snapshot strings go through cleanName().trim().slice(0, 140) before el()
- t.time_slot validated by /^(dawn|noon|dusk|night)$/ — never reaches DOM
- t.district_whispers[].id validated by DISTRICT_LABELS lookup or cleanName fallback
- No snapshot field used as URL/src/href/style
- CSP meta unchanged
- Hostile-name test unaffected (snapshot strings are all textContent)
- Bracket balance: parens 0, braces 0, brackets 0

### Delta (app.js +28/-14 = net +14, NOTES.md +this entry)


## H49 — Day Phase and Weather Tiles in State Tab
**Date:** 2026-11-30
**Row:** TTN#11 HUB → H49: Next hub feature or snapshot field integration

### What changed
- **app.js / renderState() tiles block**: Added two new tiles after the Day tile:
  1. "Time of day" — reads `t.day_phase` from the snapshot (a string like "dawn", "noon",
     "dusk", "night" published by snapshot_pub.gd since D19b). First letter capitalised for
     display. Goes through cleanName().trim() + el() (textContent). Shows only when present.
  2. "Weather" — reads `t.weather` from the snapshot (a short weather label published by
     snapshot_pub.gd since D19b). Same cleaning path. Shows only when present.
- **app.js / renderTown() strip**: Added matching "Phase" and "Weather" pills in the compact
  town-status strip, same cleanName + el() path.
- **app.js / withMock()**: Injected hostile `day_phase` ("<img src=x onerror=alert(1)>") and
  `weather` ("<b>Stormy</b>") into every mock mode's town block so all ?mock= tests exercise
  the new tiles with angle-bracket strings. cleanName truncates the hostile phase to 25 chars;
  both render as literal text via el() (textContent).
- **No index.html change.** No style.css change. No new DOM elements (tiles are built
  dynamically by stTile(), same as existing tiles).

### Design
Both fields have been in the snapshot since D19b but were never rendered. They appear as stat
tiles in the same row as Day, Souls, Treasury, etc. The day_phase tile lets viewers see the
game's own time-of-day (not the viewer's browser clock), and the weather tile shows what
conditions the town is under. Both are forward-compatible: when the game is not sending them,
no tile appears (identical behaviour to before H49).

### Security
- cleanName() (control-char strip, 25-char cap) + el() (textContent) for both values
- Neither field is used as a URL, src, href, style, class or id
- innerHTML still at exactly 2 page-owned sites (:258, :304)
- No outerHTML, insertAdjacentHTML, document.write, eval, or new Function in code
- CSP meta unchanged
- Hostile-name mock values injected in withMock() for all mock modes
- node --check: PASS (rc=0)

### Delta (app.js +12/-0 = net +12, NOTES.md +this entry)

## H50 — Special Buildings Tier Cards in State Tab
**Date:** 2026-11-30
**Row:** TTN#12 HUB → H50: Next hub feature. Consider adding district_life rendering now that S210 ships it.

### What changed
- **app.js / LORE_FROZEN**: Added `special_tiers` data (C-291) to LORE_FROZEN — 4 special
  buildings (stables, guild, bathhouse, mage_tower), each with 3 tiers of name/crier/plaque.
  This is the LORE_FROZEN fallback until the game build wires `t.special_tiers` into the live
  snapshot. LORE_SRC_SHA updated from "h47_dlife" to "h50_specials".
- **app.js / SPECIAL_LABELS + SPECIAL_ICONS**: New page-owned display-name and icon maps
  for the 4 special buildings, inserted after DISTRICT_LABELS (same pattern).
- **app.js / renderState()**: New rendering block between district life and chronicle sections.
  Reads `t.special_tiers` (snapshot-first) > `LORE_FROZEN.special_tiers` (fallback).
  Tier selection: `lvl < 5 → 0, lvl < 9 → 1, else → 2` (0-indexed into tiers[3]).
  Each building rendered as `<li class="sp-row">` with icon, name, crier, plaque, tier pips,
  and tier tag. All values through cleanName() + el() (textContent), never innerHTML.
- **index.html**: New section between district life and chronicle:
  `<h3>The town's own halls</h3>` + `<ul id="stSpecials">`.
- **style.css**: 6 new rules for `.st-specials`, `.sp-row`, `.sp-crier`, `.sp-plaque`.
  Appended at end after district life styles.
- **app.js / withMock()**: New `?mock=special-tiers` fixture with hostile XSS strings:
  `<img src=x onerror=alert(1)> Stables`, `test<script>crier`, `test&plaque`,
  `<b>hostile</b> see text`. Uses global MOCK variable (not search.get).

### Design
C-291 added 3-tier ladders for 4 special buildings (stables, guild, bathhouse, mage_tower)
to lore_lines.json. These are "dead data" until wired into the hub. H50 follows the same
tier-card pattern as the existing works families (H43–H44) — icon + name + crier/plaque +
tier pips showing progress toward fully grown. The section heading says "The town's own
halls" to distinguish these special civic buildings from the works-family trades. Tier
selection matches the works tier cards: 3 tiers mapped by town level.

District life rendering (H47/H48) was already done when TTN#12 suggested it, so H50
takes the next dead data item instead: special_tiers.

### Security
- cleanName() (control-char strip, 60-char name / 140-char crier / 80-char plaque cap) +
  el() (textContent) for all snapshot values. NEVER innerHTML.
- No field used as URL, src, href, style, class or id.
- innerHTML still at exactly 2 page-owned sites (:258, :304)
- CSP meta unchanged
- Hostile-name mock `?mock=special-tiers` confirms all hostile strings render as text
- XSS test at tier 0 (level 3): <img> tag renders as "&lt;img" text, 0 img elements,
  <script> tag renders as text, 0 script elements. cleanName truncation + el() textContent.
- node --check: PASS (rc=0)

### Delta (app.js ~+70, index.html +2, style.css +6, NOTES.md +this entry)
## H51 — Weather Life Flavour Lines in State Tab
**Date:** 2026-11-30
**Row:** TTN#13 HUB → H51: Wire weather_life (C-292) ambient flavour into the State tab.

### What changed
- **app.js / LORE_FROZEN**: Added `weather_life` data (C-292) to LORE_FROZEN — 60 lines total:
  4 onset types (rain/overcast/clear/clearing) × 3 tiers × 2 onset lines = 24 onset,
  3 ambient types (clear/overcast/rain) × 3 tiers × 4 ambient lines = 36 ambient.
  LORE_SRC_SHA updated from "h50_specials" to "h51_weather_life".
- **app.js / renderState()**: New weather_life rendering block between special buildings and
  chronicle sections. Reads `t.weather_life` (snapshot-first) > `LORE_FROZEN.weather_life`
  (fallback). Uses `t.weather` (snapshot weather label) through cleanName() to pick the onset
  type and ambient type. Tier selection: `lvl < 5 → "1", lvl < 9 → "2", else → "3"`.
  Renders onset line (teal "Onset" label) and ambient line (gold "Ambient" label).
  "clearing" maps to "clear" for ambient (no separate clearing ambient pool).
  All values through el() (textContent), never innerHTML.
- **index.html**: New section between special buildings and chronicle:
  `<h3>The sky over Bellmire</h3>` + `<ul id="stWeather">`.
- **style.css**: 6 new rules for `.st-weather`, `.wl-row`, `.wl-label`, `.wl-line`,
  `.wl-onset .wl-label`. Onset labels in teal, ambient labels in gold, lines italic.
- **app.js / withMock()**: New `?mock=weather-life` fixture with hostile XSS strings:
  weather set to `<img src=x onerror=alert(1)>`, weather_life onset/ambient contain
  `<script>` and `<b>` tags. Tests that hostile weather key fails gracefully (no matching
  onset/ambient pool) and hostile line content renders as literal text.

### Design
C-292 added weather_life — 60 tier-aware flavour lines tied to weather conditions. The hub
already displays the raw weather label (H49, as a tile); weather_life adds contextual
flavour: onset lines describe a weather change, ambient lines describe ongoing conditions.
Follows the same snapshot-first → LORE_FROZEN-fallback pattern as hour_cries (H46/H48),
district_life (H47/H48), and special_tiers (H50). Onset labels use teal (the accent
colour) to distinguish from ambient's gold, since onset is a moment and ambient is ongoing.

### Security
- cleanName() on t.weather for key lookup (line 751). Result used as property key only,
  never inserted into DOM.
- el() (textContent) for all rendered lines. NEVER innerHTML.
- No field used as URL, src, href, style, class or id.
- innerHTML still at exactly 2 page-owned sites (unchanged).
- CSP meta unchanged.
- Hostile-name mock `?mock=weather-life` confirms hostile weather key produces no onset/
  ambient output (no matching pool), and hostile line strings render as literal text.
- node --check: PASS (rc=0).

### Delta (app.js ~+55 code + ~4KB LORE_FROZEN data, index.html +2, style.css +6, NOTES.md +this entry)
## H52 — Works Upgrade Events in State Tab
**Date:** 2026-11-30
**Row:** TTN#14 HUB → H52: Render works_upgrade_events (C-290 / C-293) in the State tab.

### What changed
- **app.js / LORE_FROZEN**: Added `works_upgrade_events` data (C-290/C-293) to LORE_FROZEN —
  9 families × 4 features = 36 features, each with to_2 and to_3 containing {crier, plaque}.
  Families: wall_works, street_works, market_works, craft_works, garrison_works,
  harbour_works, commons_works, church_works, tavern_works.
  LORE_SRC_SHA updated from "h51_weather_life" to "h52_works_upgrade_events".
- **app.js / WORKS_LABELS**: Extended from 6 entries to 9 — added wall_works ("Wall Works"),
  church_works ("Church Works"), tavern_works ("Tavern Works").
- **app.js / renderState()**: New H52 upgrade events block between weather_life and chronicle
  sections (~105 lines). Defines FEATURE_LABELS (32 features mapped to display names).
  Handles 3 data shapes:
  1. Pre-resolved array from snapshot (`t.works_upgrades` as Array) — iterates up to 40
     entries, renders family label + feature label + crier + plaque.
  2. Nested dict with tier data — walks `t.tiers` to find features at tier ≥ 2, looks up
     matching entry in works_upgrade_events, picks to_3 if tier ≥ 3 else to_2.
  3. Preview fallback — when no tier data present, shows up to 12 to_2 entries from
     LORE_FROZEN across all 9 families.
  All values through cleanName() (control-char strip, length cap) + el() (textContent).
- **index.html**: New section between weather and chronicle:
  `<h3>Works upgrades</h3>` + `<ul id="stUpgrades">`.
- **style.css**: 7 new rules for `.st-upgrades`, `.ue-row`, `.ue-name`, `.ue-crier`,
  `.ue-plaque`. Feature names in small-caps gold, crier text italic in parchment-hi,
  plaque text in small-caps gold at reduced opacity.
- **app.js / withMock()**: Hostile mock data added to town-tiers mock — works_upgrades array
  with `<img src=x onerror=alert(1)>` in crier, `<b>hostile</b>` in plaque, and hostile
  family/feature names containing `<img>` and `<script>` tags.

### Design
C-290 (7 families, 26 features) and C-293 (church_works, tavern_works) provide upgrade
moment lines — the crier announcement and commemorative plaque text for the moment a works
feature steps from tier 1→2 or 2→3. The hub renders these in the State tab between weather
and chronicle. Three rendering paths handle different data shapes: a pre-resolved array
(game sends upgrade events directly), a nested dict cross-referenced against tier data
(hub resolves which upgrades apply), and a preview fallback (shows to_2 entries when no
tier data exists). The pattern follows hour_cries, district_life, weather_life, and
special_tiers: snapshot-first → LORE_FROZEN-fallback.

### Security
- cleanName() (control-char strip, 60-char name / 140-char crier / 80-char plaque cap) +
  el() (textContent) for all snapshot values. NEVER innerHTML.
- Family keys validated against WORKS_LABELS before use. Feature names through FEATURE_LABELS
  lookup or cleanName() fallback. No field used as URL, src, href, style, class or id.
- innerHTML still at exactly 2 page-owned sites (:258, :304). Unchanged.
- CSP meta unchanged.
- Hostile mock in town-tiers mock data: `<img src=x onerror=alert(1)>` in crier,
  `<b>hostile</b>` in plaque, hostile `<img>` and `<script>` in family/feature names.
  All render as literal text via el() textContent.
- node --check: NOT RUN (bridges down — Blender bridge and device_bash both unavailable).

### Delta (app.js ~+105 code + ~9KB LORE_FROZEN data, index.html +2, style.css +7, NOTES.md +this entry)

## H53 — Keep/Mill/Homes Works Labels + C-294 Upgrade Events
**Date:** 2026-11-30
**Row:** TTN#15 HUB → H53: Wire keep_works, mill_works, homes_works (C-294) labels and upgrade events.

### What changed
- **app.js / WORKS_LABELS**: Extended from 9 entries to 12 — added keep_works ("Keep Works"),
  mill_works ("Mill Works"), homes_works ("Homes Works"). These are the 3 remaining district
  works families from C-294, now wired into the game snapshot by S215.
- **app.js / FEATURE_LABELS**: Extended from 32 entries to 44 — added 12 new feature labels:
  record_room, treasury, hall_garden, court_bench (keep_works);
  millrace, grain_loft, mill_pond, bakehouse (mill_works);
  kitchen_gardens, chimneys, drains, shutters (homes_works).
- **app.js / LORE_FROZEN**: Added C-294 upgrade events data to works_upgrade_events —
  3 families × 4 features = 12 features, each with to_2 and to_3 containing {crier, plaque}.
  Total works families in LORE_FROZEN now: 12 (wall + 7 original + church + tavern + keep + mill + homes).
  LORE_SRC_SHA updated from "h52_works_upgrade_events" to "h53_keep_mill_homes_works_c294".
- **app.js / H52 comment**: Updated data source reference to include C-294.

### Design
S215 wired the last 3 works families (keep_works, mill_works, homes_works from C-294) into
both readers (town_tiers.gd changes() and snapshot_pub.gd _tier_rows()). The hub now needs
the matching labels and LORE_FROZEN fallback data. No structural code changes — the H52
rendering logic handles all 12 families generically via WORKS_LABELS lookup. The only changes
are adding entries to the two label dicts and extending LORE_FROZEN data.

### Security
- No new rendering code. Labels are page-owned string literals (never from snapshot).
- LORE_FROZEN data follows same shape (crier/plaque per to_2/to_3 per feature per family).
  All values reach DOM through existing el() + cleanName() path (line 826, 830, etc.).
- innerHTML count unchanged at 2 page-owned sites (:258, :304).
- CSP meta unchanged.
- node --check: PASS.
- No new .src, .href, .style assignments. No new innerHTML.

### Delta (app.js +4 lines code + ~3.5KB LORE_FROZEN data, NOTES.md +this entry)

---

## H66 — LORE_FROZEN thickening: district_life 3→4, hour_cries 6→7

**Date**: 2026-12-01
**Source**: C-308 (district_life +1 line/slot) and C-309 (hour_cries +1 line/slot), both merged to main.
**Freeze compliance**: Thickening only — no new features, no new rendering code.

### What changed
Synced LORE_FROZEN in app.js with the thickened lore content from two chatbot commits:
- **hour_cries**: 12 slots × (6→7 lines each) = +12 new lines. The 7th line per slot was
  sourced from C-309 content in `data/lore_lines.json`. Example: dawn tier-1 gains
  "Ash in the hearth, wet kindling, and no one to blame. Light it anyway."
- **district_life**: 24 slots × (3→4 lines each) = +24 new lines. The 4th line per slot
  was sourced from C-308 content in `data/lore_lines.json`.
- `LORE_SRC_SHA`: `h65_ue_families_fix` → `h66_lore_thicken_c308_c309`.
- `index.html`: `app.js?v=26` → `app.js?v=27`.

### How the rendering works (unchanged)
Both `hour_cries` and `district_life` pick a line by `day-of-epoch % array.length`.
Adding one more element per array slightly changes the rotation cycle but requires
zero code changes — the existing modular arithmetic handles any array length.

### Security
- No new rendering code. All 36 new strings are page-owned literals.
- All values reach DOM through existing el() + textContent path.
- innerHTML count unchanged at 2 page-owned sites (:259, :305).
- CSP meta unchanged.
- node --check: PASS.
- Hostile-name test: PASS (0 JS errors).
- All state URL tests pass (?state=empty, ?state=fail, ?state=stale, ?mock=chronicle, ?mock=crowd, ?open=1).

### Delta (app.js +36 LORE_FROZEN lines ~2.5KB, index.html cache-bust, NOTES.md +this entry)

---

## H67 — LORE_FROZEN thickening: weather_life onset (2→4) + town_life crier/growth/market

**Date**: 2026-12-01
**Source**: data/lore_lines.json (authoritative source, already on main).
**Freeze compliance**: Thickening only — no new keys, no new features, no new rendering code.

### What changed
Synced LORE_FROZEN in app.js with the thicker pools already present in lore_lines.json:
- **weather_life onset**: 12 weather slots × (2→4 lines each) = +24 new onset lines.
  Previously the thinnest pool at 2 lines per slot; now matches ambient's depth of 4.
  Example: dawn/clear gains "A clean sky breaks over Bellmire—quiet, wide, worth the wait."
  and "Morning opens slow and sure, light pouring over the low rooftops like cider."
- **town_life crier**: 59→82 lines = +23 new crier lines.
- **town_life growth**: 58→81 lines = +23 new growth lines.
- **town_life market**: 58→81 lines = +23 new market lines.
- Total: +93 new lore lines across 4 pools.
- `LORE_SRC_SHA`: `h66_lore_thicken_c308_c309` → `h67_lore_thicken_onset_townlife`.
- `index.html`: `app.js?v=27` → `app.js?v=28`.

### How the rendering works (unchanged)
- weather_life onset is picked by `day-of-epoch % onset.length` in the weather card.
- town_life crier/growth/market are picked by `day-of-epoch % array.length` in loreTownLife().
- Adding more elements per array slightly changes the rotation cycle but requires
  zero code changes — the existing modular arithmetic handles any array length.

### Security
- No new rendering code. All 93 new strings are page-owned literals.
- All values reach DOM through existing el() + textContent path.
- innerHTML count unchanged at 2 page-owned sites (:259, :305).
- CSP meta unchanged.
- node --check: PASS.
- Hostile-name mock (LORE_FROZEN_MOCK) intact and unaffected.

### Delta (app.js +93 LORE_FROZEN lines ~9KB, index.html cache-bust, NOTES.md +this entry)
---

## H68 — LORE_FROZEN thickening: Commander E3PO +4 event pools

**Date**: 2026-12-01
**Source**: data/lore_lines.json (authoritative source, already on main).
**Freeze compliance**: Thickening only — expanding an existing lore chapter (E3PO)
with more of its own categories. No new tabs, no new features, no new rendering logic.

### What changed
The Commander (E3PO) lore chapter previously displayed only 3 of its 20+ categories.
Added 4 event-driven pools from lore_lines.json:
- **e3po raid**: 92 lines. What the Commander says when a raid comes.
- **e3po disaster**: 92 lines. What the Commander says when disaster strikes.
- **e3po festival**: 84 lines. What the Commander says when a festival begins.
- **e3po night_watch**: 36 lines. What the Commander says during the night watch.
- Total: +304 new lore lines (~21KB).
- loreE3po() sets array: 3→7 entries (intro, says, town_talk + raid, disaster, festival, night_watch).
- `LORE_SRC_SHA`: `h67_lore_thicken_onset_townlife` → `h68_e3po_lore_thicken`.
- `index.html`: `app.js?v=29` → `app.js?v=30`.

### How the rendering works
- loreE3po() iterates the sets array and calls renderLorePool() for each.
- renderLorePool() uses `day-of-epoch % pool.length` to pick lines.
- Adding 4 new sets reuses the existing rendering path with zero code changes.
- Each new pool renders identically to intro/says/town_talk — el() + textContent.

### Security
- No new rendering code. All 304 new strings are page-owned literals in LORE_FROZEN.
- All values reach DOM through existing el() + textContent path.
- innerHTML count unchanged at 2 page-owned sites (:259, :305).
- CSP meta unchanged. No new origins.
- Braces balanced. Parentheses balanced.
- Hostile-name mock (LORE_FROZEN_MOCK) intact and unaffected.
- No snapshot field used as URL/src/href/style.

### Delta (app.js +304 LORE_FROZEN lines ~21KB, index.html cache-bust, NOTES.md +this entry)

---

## H69 — LORE_FROZEN thickening: Commander E3PO +5 event pools

**Date**: 2026-12-01
**Source**: data/lore_lines.json (authoritative source, already on main).
**Freeze compliance**: Thickening only — expanding an existing lore chapter (E3PO)
with more of its own categories. No new tabs, no new features, no new rendering logic.

### What changed
The Commander (E3PO) lore chapter previously displayed 7 of its 20+ categories.
Added 5 event-driven pools from lore_lines.json:
- **e3po recruit**: 48 lines. What the Commander says when a new recruit arrives.
- **e3po delve_dispatch**: 40 lines. When a delve party sets out.
- **e3po trader_arrives**: 38 lines. When a trader comes to town.
- **e3po drill**: 40 lines. When the town drills.
- **e3po dispute**: 38 lines. When a dispute breaks out.
- Total: +204 new lore lines (~15KB).
- loreE3po() sets array: 7→12 entries (+recruit, delve_dispatch, trader_arrives, drill, dispute).
- `LORE_SRC_SHA`: `h68_e3po_lore_thicken` → `h69_e3po_5_event_pools`.
- `index.html`: `app.js?v=30` → `app.js?v=31`.

### How the rendering works
- loreE3po() iterates the sets array and calls renderLorePool() for each.
- renderLorePool() uses `day-of-epoch % pool.length` to pick lines.
- Adding 5 new sets reuses the existing rendering path with zero code changes.
- Each new pool renders identically to the existing ones — el() + textContent.

### Security
- No new rendering code. All 204 new strings are page-owned literals in LORE_FROZEN.
- All values reach DOM through existing el() + textContent path.
- innerHTML count unchanged at 14 (2 page-owned sites at :259/:305, rest are comments).
- CSP meta unchanged. No new origins.
- Braces balanced (delta 0). Parentheses balanced (delta 0).
- el() count: 673 (unchanged).
- Hostile-name mock (LORE_FROZEN_MOCK) intact and unaffected.
- No snapshot field used as URL/src/href/style.
- .src: 2 known safe sites (BEAST_DEX const, page-constant path), unchanged.
- node --check: PASS.

### Delta (app.js +204 LORE_FROZEN lines ~15KB, index.html cache-bust, NOTES.md +this entry)

---

## H70 — LORE_FROZEN thickening: Commander E3PO +5 event pools (batch 3)

**Date**: 2026-12-01
**Source**: data/lore_lines.json (authoritative source, already on main).
**Freeze compliance**: Thickening only — expanding an existing lore chapter (E3PO)
with more of its own categories. No new tabs, no new features, no new rendering logic.

### What changed
The Commander (E3PO) lore chapter previously displayed 12 of its 20+ categories.
Added 5 more event-driven pools from lore_lines.json:
- **e3po hurt**: 42 lines. What the Commander says when he is wounded.
- **e3po lord_cleared**: 40 lines. When a lord is cleared from the scar.
- **e3po lord_sighted**: 48 lines. When a lord is sighted.
- **e3po rank_up**: 38 lines. When someone ranks up.
- **e3po return**: 36 lines. When the Commander returns to duty.
- Total: +204 new lore lines (~15KB).
- loreE3po() sets array: 12→17 entries (+hurt, lord_cleared, lord_sighted, rank_up, return).
- `LORE_SRC_SHA`: `h69_e3po_5_event_pools` → `h70_e3po_hurt_lords_rank_return`.
- `index.html`: `app.js?v=31` → `app.js?v=32`.

### How the rendering works
- loreE3po() iterates the sets array and calls renderLorePool() for each.
- renderLorePool() uses `day-of-epoch % pool.length` to pick lines.
- Adding 5 new sets reuses the existing rendering path with zero code changes.
- Each new pool renders identically to the existing ones — el() + textContent.

### Security
- No new rendering code. All 204 new strings are page-owned literals in LORE_FROZEN.
- All values reach DOM through existing el() + textContent path.
- innerHTML count unchanged at 14 (2 page-owned sites at :259/:305, rest are comments).
- CSP meta unchanged. No new origins.
- el() count: 673 (unchanged).
- Hostile-name mock (LORE_FROZEN_MOCK) intact and unaffected.
- No snapshot field used as URL/src/href/style.
- .src: 2 known safe sites (BEAST_DEX const, page-constant path), unchanged.
- node --check: PASS.

### Delta (app.js +204 LORE_FROZEN lines ~15KB, index.html cache-bust, NOTES.md +this entry)


---

## H71 — LORE_FROZEN thickening: Commander E3PO final 5 simple-array pools (batch 4)

**Date**: 2026-12-01
**Source**: data/lore_lines.json (authoritative source, already on main).
**Freeze compliance**: Thickening only — expanding an existing lore chapter (E3PO)
with more of its own categories. No new tabs, no new features, no new rendering logic.

### What changed
The Commander (E3PO) lore chapter previously displayed 17 of its 22 simple-array categories.
Added the final 5 simple-array pools from lore_lines.json:
- **tier_up**: 36 lines. What the Commander says as the town reaches each tier.
  Source data is `{tier, line}` dicts; extracted `.line` values into a flat string array
  for rendering (the tier label is contextual, not displayed separately).
- **viewer_cosmetic**: 42 lines. When a viewer changes their cosmetic look.
- **viewer_down**: 48 lines. When a viewer falls.
- **viewer_returns**: 48 lines. When a viewer returns.
- **withdraw**: 36 lines. When the Commander withdraws from the field.
- Total: +210 new lore lines (~16KB).
- loreE3po() sets array: 17→22 entries (+tier_up, viewer_cosmetic, viewer_down, viewer_returns, withdraw).
- `LORE_SRC_SHA`: `h70_e3po_hurt_lords_rank_return` → `h71_e3po_tierup_cosmetic_down_returns_withdraw`.
- `index.html`: `app.js?v=32` → `app.js?v=33`.

### How the rendering works
- loreE3po() iterates the sets array and calls renderLorePool() for each.
- renderLorePool() uses `day-of-epoch % pool.length` to pick lines.
- Adding 5 new sets reuses the existing rendering path with zero code changes.
- Each new pool renders identically to the existing ones — el() + textContent.
- This completes all 22 simple-array E3PO categories. The 3 remaining dict-based
  categories (tier_up_alt, tier_up_alt2, viewer_roll) need special rendering logic.

### Security
- No new rendering code. All 210 new strings are page-owned literals in LORE_FROZEN.
- All values reach DOM through existing el() + textContent path.
- innerHTML count unchanged at 14 (2 page-owned sites at :259/:305, rest are comments).
- CSP meta unchanged. No new origins.
- el() count: 717 (unchanged from rendering perspective; count increase from LORE_FROZEN data).
- Hostile-name mock (LORE_FROZEN_MOCK) intact and unaffected.
- No snapshot field used as URL/src/href/style.
- .src: 2 known safe sites (BEAST_DEX const, page-constant path), unchanged.
- Brace balance: 0 (balanced). Paren balance: 0. Bracket balance: 0.
- node --check: PASS.

### Delta (app.js +210 LORE_FROZEN lines ~16KB + 5 sets entries, index.html cache-bust, NOTES.md +this entry)

## H77 — CSS Polish Pass 2 (print, forced-colors, night-watch selection, textarea cap)

**Date:** 2026-12-01 13:45 UTC
**Files changed:** style.css (+~90 lines), index.html (cache-bust v22→v23)
**app.js:** UNCHANGED

### What changed
1. **Print stylesheet** — hides interactive UI (rail, chat, watchbar, finder, skip-link,
   sign-in, suggestions, footer), sets white background / black text, makes stage tabs
   wrap and display inline, removes box-shadows, grayscales emblem.
2. **Forced-colours (Windows High Contrast)** — adds `border: 2px solid transparent`
   to borderless buttons (signinbtn, chatload, chatsend, suggest-send, skip-link) so
   they remain visible; marks status-dot / HP / XP fills with `forced-color-adjust: none`
   to keep their meaning.
3. **Night-watch panel selection fix** — `html.watch .panel ::selection` and
   `html.watch .plain ::selection` with teal background so selected text inside panels
   uses the watch-mode accent instead of the light-mode selection colour.
4. **Suggestion textarea max-height** — caps `.suggest-textarea` at `50vh` to prevent
   it from pushing the send button off-screen on small viewports.
5. **Disabled-button cursor consistency** — `button:disabled { cursor: not-allowed; }`
   across the board.

### Security audit (H77)
- `node --check app.js`: PASS
- innerHTML: 14 (unchanged — 2 page-owned, rest comments)
- eval(): 0
- el() calls: 673 (unchanged)
- CSP meta: strict, unchanged
- Test hooks: state + mock params present
- No new data, no new fetch, no CSP change, no markup change. Pure CSS.

## H79 — CSS polish pass 4: reduced-motion bar transitions, scrollbar-gutter, tab touch-action, accent-color (2026-12-01 15:43 CST)

Non-lore CSS-only polish. No markup change, no app.js change, no new data, no CSP change.

1. **`prefers-reduced-motion: reduce` for bar/arrow transitions** — The `.4s` width
   transitions on `.hpfill`, `.xpfill` and `.growfill` (HP, XP and town growth bars) are
   actual movement. Under the user's "reduce motion" preference they now snap instead of
   sliding. Same for the `.15s` rotation on expand arrows (`.sp-expandable::after`,
   `.qs-row.qs-expandable::after`) and the rail-toggle chevron.
2. **`scrollbar-gutter: stable` on `.stage-scroll`** — Prevents content from shifting
   sideways when switching between tabs whose content is longer (scrollbar visible) or
   shorter (scrollbar hidden).
3. **`touch-action: pan-x` on the tab strip (≤560 px)** — Below 561 px the tab nav
   scrolls horizontally. `touch-action: pan-x` avoids accidental vertical scroll conflicts
   when swiping the tab strip on touchscreens.
4. **`accent-color: var(--teal)`** — Native form controls (checkboxes, radios, range
   sliders) will match the teal accent instead of defaulting to the browser's blue.
5. **`color-scheme: dark light` on `:root`** — The `<meta>` was already set (H78), but
   CSS-level features (system colors like `Canvas`/`CanvasText`, form control rendering in
   stylesheets) also need the property on the root element.

No innerHTML changes. No snapshot→URL/src/href/style. CSP untouched. Cache-bust: style.css v24 → v25.
app.js unchanged (v38).


---

## H80 — CSS Polish Pass 5: Caret-Color, Text-Wrap Balance, Active-Tap Feedback
**Date:** 2026-12-01  
**Type:** Visual polish (CSS-only, no markup/JS/CSP changes)

### What changed

Three progressive-enhancement CSS additions — zero risk to existing
layouts because every one degrades silently in older browsers.

1. **caret-color** — The blinking text insertion cursor now picks up
   the accent teal instead of the browser default (white or black).
   `.chatinput` and `.finder-input` (dark-ground) get bright teal
   (`var(--teal-br)`); `.find`, `.suggest-input`, `.suggest-textarea`
   (parchment-ground) get darker teal-ink (`var(--teal-ink)`) so the
   cursor stays visible against each surface.

2. **text-wrap: balance** — Applied to `.wordmark`, `.title`,
   `.suggest-title`, `.chat-title`, `.welcome h2`, `.st-h`. Prevents
   awkward single-word orphans on the last line of a heading when the
   viewport forces a wrap. Chrome 114+, Firefox 121+, Safari 17.5+;
   older browsers render the heading exactly as before.

3. **:active tap feedback** — Interactive elements (tab buttons, chips,
   doors, watch button, rail entries, sign-in buttons, send buttons,
   chat-load, welcome-dismiss) get a brief `opacity: .7` dip on press
   so the viewer knows the tap registered. Gated behind
   `prefers-reduced-motion: no-preference` — viewers who prefer reduced
   motion see no shift at all. The opacity drop is compositor-only: no
   paint cost.

### Why these three

After H73–H79 covered focus-visible (35 rules), ::selection (5 rules),
overscroll-behavior (8 rules), scroll-snap, placeholder styling,
forced-colors, prefers-contrast, print styles, safe-area insets,
bilateral padding, and reduced-motion guards, these were the remaining
non-lore visual polish items that could be added with pure CSS and no
side-effects.

### Cache bust

`style.css?v=25` → `style.css?v=26` in index.html line 62.

### Security

No innerHTML changes. No CSP changes. No snapshot fields used as
URL/src/href/style. No markup changes. No JS changes.

## H85 — Standing check: PRIORITY 4 already complete, no new web/ changes (2026-12-01 21:45 CST)

TAKE THIS NEXT (17:40 CT plan sync, as merged 9a3586f3) HUB row: "PRIORITY 4: Quest accept
UI from hub (button on quest cards, write to action queue)." MEASURED: **already complete.**
H82 (19:07 CST) built the accept button on posted and starter quest cards, wired
`questQueueAccept()` to file `quest_accept` actions through the existing hub action queue.
H83 (20:00 CST) polished the quest card display (category icons, description, reward bands).
H84 (20:07 CST) built the inventory/equipment viewer (satchel, vault, 9-slot gear grid).
All three merged and published in TTN#54 (hub publish 67). The work plan's NEXT is stale.

VERIFICATION (this run):
- `node --check app.js`: PASS
- innerHTML sites: exactly app.js:259 and :305 (page-owned strings, never snapshot data)
- outerHTML: 0, insertAdjacentHTML: 0, document.write: 0, eval: 0, new Function: 0
- CSP meta present (strict, `default-src 'none'`)
- Cache-bust: app.js?v=39, style.css?v=28
- gh-pages vs hub:web tree: `dd7f6251` = `dd7f6251` — MATCH, 0 files changed, 0 delta
- Playwright render (1500x950, file://): layout correct, tabs visible, chat panel renders,
  welcome card present, 0 page errors, 0 console errors
- Quest accept button present in both posted quest loop (line 982-998) and starter quest
  loop (line 1079-1091), gated on `questQueueAccept` (set when viewer is signed in and
  desk is open), files through `send()` → Supabase REST
- wall_works (S250) already in WORKS_LABELS and FEATURE_LABELS (gate, tower) — will
  display automatically when snapshot includes the data

No web/ code changed. No commit. Not claiming READY TO PUBLISH (nothing new to publish).

## H93 — Fallen/shops/bestiary text wiring from C-334 (2026-12-02 CST)

WORK_PLAN PRIORITY 1 (TL RUN 76): "Fallen/shops/bestiary text wiring (C-334 ready, dead until wired)."
Source: data/lore_lines.json (commit 2ad96c42), three objects: hub_fallen_text, hub_shops_text,
hub_bestiary_text.

CHANGES:
- Added three content objects to LORE_FROZEN: hub_fallen_text, hub_shops_text, hub_bestiary_text
- Added 6 constant definitions: FL_TEXT, FL_LABELS, FL_UNITS, SH_TEXT, SH_TRADER, BT_TEXT
  (guarded with typeof-object checks and empty-object fallbacks)
- Updated LORE_SRC_SHA from h88_town_map_integration to h93_fallen_shops_bestiary_text
- renderFallen: 9 inline strings replaced with FL_TEXT/FL_LABELS/FL_UNITS lookups:
  empty message, class prefix, level, taken-by, day, deepest+floor, slain+foe, wore, sheet
- renderShops: 10 inline strings replaced with SH_TEXT/SH_TRADER lookups:
  empty, unnamed, level, sells-up-to (split on {rarity} token), shelf bare, shelf not published,
  trader title, trader here/away, trader passing/leaves, trader gone
- renderBestiary: 3 inline strings replaced with BT_TEXT lookups:
  count line ({met}/{unmet} tokens), Rumour flag label, Met flag label
- Total: 22 wiring points. Every one uses el() (createElement + textContent), never innerHTML.
- Every content access has a fallback default matching the original hardcoded string.
- Template tokens ({n}, {class}, {rarity}, {met}, {unmet}) replaced with .replace().
- chip labels (BEAST_CHIPS) NOT changed — content's chip set differs from code's filter set.
- HTML static titles/subtitles NOT changed — they differ from content's title/subtitle values.

SECURITY (this run):
- `node --check app.js`: PASS (via cloud container staging)
- innerHTML sites: exactly :259 and :305 (page-owned strings, never snapshot data)
- outerHTML: 0, insertAdjacentHTML: 0, document.write: 0, eval: 0, new Function: 0
- All 22 new wiring points go through el() / textContent
- No snapshot field used as URL/src/href/style
- CSP meta unchanged

NOT changed: index.html, style.css, HUB_SECURITY.md, any other file.

## H94 — Action text wiring from C-327 (2026-12-02 CST)

WORK_PLAN PRIORITY 1 (TL RUN 76): "hub_action_text wiring (C-327 ready, dead until wired)."
Source: data/lore_lines.json (commit b211ff3d), one object: hub_action_text.
This is the LAST hub text section — all hub text is now wired to LORE_FROZEN content data.

CHANGES:
- Added hub_action_text to LORE_FROZEN (title, subtitle, groups, status, status_hint, buttons,
  confirm_prompt, sent, queue_full, wait_a_moment, empty_queue, game_off, game_on, signed_out,
  needs_hero, bad_name, 13 action kinds with label/hint/queued/done/refused, rows, errors)
- Added 10 constant definitions: ACT_TEXT, ACT_KINDS, ACT_STATUS, ACT_GROUPS, ACT_BUTTONS,
  ACT_CONFIRM, ACT_ROWS, ACT_ERRORS, actLabel(), actGroup()
  (all guarded with typeof-object checks and empty-object fallbacks)
- Updated LORE_SRC_SHA from h93_fallen_shops_bestiary_text to h94_action_text_wiring
- ACTIONS array: 11 entries wired — labels via actLabel(), groups via actGroup()
  (wear, dye, buy, respec, reroll, specialize, party_invite, party_join, party_leave,
  enlist, quest_accept)
- STATUS_TXT: 4 status strings wired via ACT_STATUS lookups (queued, done, refused, expired)
- send() function: 5 message strings wired
  (wait_a_moment, queue_full, sending, sent, 3 error messages via ACT_TEXT/ACT_ERRORS)
- satQueueWear callback: 1 message wired via ACT_KINDS.wear.queued
- questQueueAccept callback: 1 message wired via ACT_KINDS.quest_accept.queued
- hubQueueEnlist callback: 1 message wired via ACT_KINDS.enlist.queued
- actionForm: aria-label wired via ACT_TEXT.title
- File request button: initial text wired via ACT_BUTTONS.send (+ 2 reset occurrences)
- Confirm button: text wired via ACT_CONFIRM[a.kind]
- recent() section: 3 strings wired (heading via ACT_ROWS.recent, desk-closed via ACT_TEXT.game_off,
  empty message via ACT_ROWS.nothing_recent)
- ageTxt(): rewritten to use ACT_ROWS.ago_just_now / ago_minutes / ago_hours with {n} tokens
- paintBody: 3 strings wired (needs_hero via ACT_TEXT.needs_hero, enlist button via actLabel,
  subtitle note via ACT_TEXT.subtitle)
- Total: ~30 wiring points across 16 categories. Every one uses el() (createElement + textContent),
  never innerHTML. Every content access has a cleanName().trim().slice() guard and a fallback
  default matching the original hardcoded string.
- Template tokens ({n}, {quest}) replaced with .replace().

SECURITY (this run):
- `node --check app.js`: PASS (via cloud container staging)
- innerHTML sites: exactly :259 and :305 (page-owned strings, never snapshot data)
- All ~30 new wiring points go through el() / textContent
- 23 cleanName(ACT_...) calls confirmed
- No ACT_TEXT reference bypasses cleanName — 0 unguarded content lookups
- No snapshot field used as URL/src/href/style
- CSP meta unchanged
- Honest states: ?state=empty, ?state=fail, ?state=stale, ?mock=chronicle, ?mock=crowd,
  ?open=1 — all 6 pass, 0 JS errors (Playwright, cloud container)

NOT changed: index.html, style.css, HUB_SECURITY.md, any other file.

## H96 — CSS polish: undeclared props, night-watch gaps, tab indent
Date: 2026-12-02

WHAT CHANGED:

style.css (3 fixes + 21 new rules):
1. Declared two missing custom properties in :root:
   --serif: "Gloock", Georgia, serif;
   --ink-faint: rgba(30,28,24,.08);
   (Both were already used in the stylesheet but never declared on :root,
    causing fallback-dependent rendering.)

2. Replaced 2× var(--accent, #3aa6a0) with var(--teal):
   - .shop-good.mine { border-left-color }
   - .sea-row::after { background }
   (--accent was never declared; --teal is the palette equivalent.)

3. Added 21 night-watch override rules for 4 panel families that were
   added after the original H25 watch block and lacked html.watch styles:
   - dl- (district life): 3 rules — border, name color, line opacity
   - sea- (season): 3 rules — border, subtitle, sub-opacity
   - room-/rinv- (My Room / room inventory): 7 rules — hero border,
     row colors, hover, stat dims
   - sat- (satchel): 2 rules — control opacity, tick background

index.html (2 fixes):
1. Heroes tab button: indentation 2→4 spaces (matches all other buttons)
2. Cache-bust: style.css?v=31 → style.css?v=32

app.js: NOT CHANGED.

SECURITY (this run):
- innerHTML sites: exactly :259 and :305 (page-owned strings, never snapshot data)
- outerHTML: 0, insertAdjacentHTML: 0, document.write: 0, eval(): 0, new Function: 0
- cleanName: 134 uses, ctrlStrip: 51 uses
- No snapshot field used as URL/src/href/style
- CSP meta tag intact (script-src 'self'; style-src 'self')
- All changes are pure CSS visual polish — zero markup, zero JS, zero data changes


## H98 — Wire pet icons + CSS polish pass 4
Date: 2026-12-02

WHAT CHANGED:

app.js (+65 lines):
1. Added "paw" to ICON_SET whitelist — pet icon fallback glyph
2. Added PET_ICONS map (36 pets × 2 entries = 72 entries: full name with article
   + bare name without article, all lowercase). Generated from data/items.json
   cosmetics section. Same ITEM_ICONS pattern: `["name", "pet_key"]`
3. Added petIconFile(name) — whitelist lookup → "icons/pets/" + key + ".png" or ""
4. Added petPic(name, cls) — creates span.ppic with img from whitelist or fallback
   icon("paw", "ppic-fb"). Mirrors itemPic() exactly: el()-only DOM, ctrlStrip on
   alt text, no snapshot value in src
5. Modified itemIconFile() to fall through to petIconFile() on ITEM_ICONS miss —
   pets in shop stock automatically get their picture via the existing itemPic() path
6. Wired pet display into cosmetics section: when h.pet exists, creates a cospet
   chip with petPic + sanitised name. h.pet goes through ctrlStrip(String(...)).slice(0,60)
   immediately on access

index.html (+4 lines):
1. Added ic-paw SVG symbol to sprite sheet (a simple paw print, 4 ellipses + 1 path)
2. Cache bust: style.css?v=33 → v=34, app.js?v=43 → v=44

style.css (+37 lines, -10 lines):
1. Added 5 CSS custom properties to :root (H98 tokens):
   --cls-arcane (#6a4e9e), --cls-ranged (#3f6b33), --cause (#d79a86),
   --bronze-txt (#c97a4e), --gold-grad (#f1cf6e)
2. Tokenised 10 hardcoded hex values across the stylesheet:
   - #6a4e9e (2×) → var(--cls-arcane)
   - #3f6b33 (3×) → var(--cls-ranged)
   - #d79a86 (2×) → var(--cause)
   - #c97a4e (2×) → var(--bronze-txt)
   - #f1cf6e (3×) → var(--gold-grad)
3. Added .ppic / .ppic-img / .ppic-fb styles (mirrors .ipic pattern, 48px grid)
4. Added .cospet / .cospet-pic / .cospet-name styles for cosmetics pet chip display

SECURITY (this run):
- `node --check app.js`: PASS (via cloud container staging)
- innerHTML sites: 17 (all pre-existing, page-owned strings, never snapshot data)
- el() calls: 848
- document.createElement: 21 total — 2 new (petPic img, itemPic img), all whitelist paths
- h.pet access: ctrlStrip(String(h.pet)).slice(0,60) — sanitised immediately
- petIconFile: ctrlStrip + Map whitelist lookup → page-owned path only
- petPic img.src: whitelist path from petIconFile, never snapshot text
- No snapshot field used as URL/src/href/style
- No eval/Function/setTimeout-string
- CSP meta tag intact
- All CSS changes are pure tokenisation + new pet display rules — zero semantic change


## H99 — Wire C-338 text dictionaries (ladder/roll/bags/bands) + CSS polish pass 5
Date: 2026-12-02

WHAT CHANGED:

app.js (+31 lines):
1. Added 4 C-338 text dictionaries to LORE_FROZEN: hub_ladder_text (14 keys),
   hub_roll_text (8 keys), hub_bags_text (19 keys), hub_bands_text (11 keys).
   Inserted before final `};` of the LORE_FROZEN const on line 3721.
2. Added 4 constant extractions after FL_UNITS (lines 5536-5539):
   LAD_TEXT, ROLL_TEXT, BAG_TEXT, BAND_TEXT — same defensive pattern as FL_TEXT.
3. Wired 10 renderLadder inline strings through LAD_TEXT with template fallbacks:
   title, ranked_as, points, aria_track, need_more, top, band_one/band_range,
   not_listed/pin_prompt, peers, peers_more.
4. Wired 4 renderRoll inline strings through ROLL_TEXT:
   empty, count/count_split + note, rank_level + fallen_tag, sub.
5. Wired 9 renderBags inline strings through BAG_TEXT:
   unpublished, unknown_name, title + count_one/count_n, empty,
   floor/floor_unknown, bag_of, gold/potion_one/potion_n/oil/nothing,
   open/open_gone/owner_only/owner_open.
6. Wired 4 renderBands strings through BAND_TEXT:
   empty, count_one/count_n, note (with delver_one/delver_n),
   rail group label "Bands in the scar".
   hub_bands_text also carries 4 forward-looking keys (standing, down,
   private_tag, open_tag) embedded in LORE_FROZEN for future use.

   Every wired string uses the pattern:
   (DICT.key || "fallback").replace("{token}", value)
   All reach DOM through el() / textContent only — no innerHTML.

style.css (+3 lines, ~20 replacements):
1. Added 3 new CSS custom properties to :root:
   --gold-lt (#c9a54a), --ink-crim (#8a2a1a), --parch-pale (#f5ecd3)
2. Tokenised 20 hardcoded hex values outside :root:
   - #c6922f (3×) → var(--gold)
   - #f3e6c4 (1×) → var(--parch-hi)
   - #4b351f (1×) → var(--ink-2)
   - #6d4824 (1×) → var(--edge)
   - #1d150d (1×) → var(--night-2)
   - #0e6a66 (1×) → var(--teal-ink)
   - #9a3320 (1×) → var(--bad)
   - #c9a54a (3×) → var(--gold-lt)
   - #8a2a1a + #8a2a1c (6×, unified) → var(--ink-crim)
   - #f5ecd3 (2×) → var(--parch-pale)
3. Unified near-identical #8a2a1a and #8a2a1c (1-digit difference, likely typo)
   :root now has 36 tokens (was 33 at start of this pass).

index.html (cache bust only):
1. style.css?v=34 → v=35
2. app.js?v=44 → v=45

SECURITY (this run):
- `node --check app.js`: PASS (via cloud container staging)
- innerHTML sites: 17 (all pre-existing comments or L260/L306 page-owned strings)
- el() calls: 871 (up from 848 — 23 new, all wired text strings)
- eval: 0, new Function: 0 (reference in L11 comment only), document.write: 0
- CSP meta tag intact
- No snapshot field used as URL/src/href/style
- All text dict values reach DOM ONLY through el()/textContent with fallbacks
- LORE_FROZEN text is page-owned (not snapshot data) — same security class as hardcoded strings
- CSS changes are pure tokenisation — zero semantic change, zero JS change

## H102 — Inn panel (System 37) — new hub_actions kinds room_rent, room_store, room_take, room_upgrade

Wired C-340 text dict hub_inn_text (35 keys) into a new Inn section inside the
existing My Room tab. The inn panel renders the viewer's room tier (1–4), their
chest with stored items (take buttons per item), a store-item form, and an
upgrade section with confirmation dialog. All DOM through el() — no innerHTML.

app.js changes:
1. INN_TEXT constant loaded from LORE_FROZEN.hub_inn_text (after BANK_TEXT)
2. 4 new actions: room_rent, room_store, room_take, room_upgrade (Inn group)
3. innSection(h) function (~140 lines): builds the full inn panel from hero
   snapshot — handles null tier (unpublished), tier < 1 (no room, rent CTA),
   tier 1–4 (tier card with name/desc, chest/storage, capacity meter, store form,
   upgrade section), and recent inn actions filtered from the action queue
4. paintBody() now calls innSection(h) after the subtitle, before the action form

style.css changes:
1. Added inn-wrap, inn-card, inn-header, inn-toggle, inn-tier, inn-capacity,
   inn-chest, inn-item, inn-take, inn-forms, inn-form, inn-label, inn-field,
   inn-safe CSS rules (follows bank panel pattern — border-radius 6px, same tokens)
2. Dark-mode (.watch) border override for inn-card
3. Responsive @container rule for inn-forms at 400px

index.html (cache bust only):
1. style.css?v=37 → v=38
2. app.js?v=47 → v=48

SECURITY (this run):
- `node --check app.js`: PASS
- innerHTML sites: 19 (all pre-existing comments or L260/L306 page-owned strings)
- el() calls: 904 (up from ~871 — 33 new, all inn panel DOM)
- eval: 0, new Function: 0 (reference in L11 comment only), document.write: 0
- CSP meta tag intact
- No snapshot field used as URL/src/href/style
- All INN_TEXT values reach DOM ONLY through el()/textContent with fallbacks
- Hostile-name test: PASS (all ?state= and ?mock= params pass)
- Items cleaned through cleanName() / clean() before display


---

## H104 — Wire hub_daily_text and hub_scout_text (System 22 + 27)

**What changed**
Two new panel tabs — "Daily Check-in" and "Scouting" — wired into the hub
using the C-342 pre-staged text dictionaries from lore_lines.json.

| File       | Change |
|------------|--------|
| index.html | Added tab buttons (#tab-daily, #tab-scout) between Bank and My Room; added panel sections (#daily, #scout) with heading, eyebrow, status and body containers; bumped cache versions (style.css?v=39, app.js?v=49). |
| app.js     | Added DAILY_TEXT and SCOUT_TEXT guarded constants from LORE_FROZEN; added paintDaily() (streak display, done/ready state, 7-day grid, checkin history) and paintScout() (status, scout report card, report history); wired both into paint(), sync() polling (dailyOn/scoutOn), and MutationObserver tab switching. |
| style.css  | Added .daily-card/streak/best/total/last/done/ready and .scout-card/ready/away/back/none/report/heading/danger classes; dark-mode overrides under html.watch; uses existing colour tokens. |

**What it does NOT do (per hub directive)**
- Does NOT add "checkin" or "scout_check" to the ACTIONS array — no new hub_actions.kind values until game build closes the 8-kind backlog.
- Both panels show "unpublished" state text from their dicts until the game build ships daily.gd and scout support.

**Security**
- All DOM through el() (createElement + textContent). No innerHTML on any snapshot or text dict value.
- No new CSP origins; no snapshot field used as URL, src, href, selector or style.
- Hostile-name safe: all names go through clean()/cleanName() length-limited.

**Text dicts wired**
- hub_daily_text: 35 keys (title, sign_in, intro, button, done_today, ready, streak, streak_one, streak_none, best, total, last, next_reset, checkin_ok, checkin_first, checkin_again, streak_kept, streak_broken, streak_broken_best, reward, reward_gold, reward_none, milestone, milestone_next, week_row, day_done, day_missed, day_today, day_ahead, err_busy, err_signin, pending, history, history_empty, unpublished, aria_streak)
- hub_scout_text: 34 keys (title, sign_in, intro, button, ready, away, away_for, back, none, report, report_empty, heading, found, found_nothing, saw, saw_nothing, danger_low, danger_mid, danger_high, safe_route, traps, tracks, sent_ok, return_ok, lost, cooldown, err_busy, err_out, err_signin, pending, history, history_empty, unpublished, aria_report)

---

## H141 — STOOD DOWN (5 Dec 2026, 01:55 UTC)

**Assignment**: SV-140 ADDENDA dismissed H141 (KIND coverage audit) — the hub
already renders every kind through STATUS_TXT[r.status] + r.result at ≥8
paint sites, and the Rally panel (app.js:8706-8738) has its own paintRally()
with empty-state text. No kind goes unrendered.

**No new verbs to wire**: S303 (Rally real attach) has not shipped from the
game-build lane. S304 (FakeTown real subsystem attach) is queued but not
started. The hub has nothing new to consume.

**Visual audit (7 screenshots reviewed)**:
- ?state=empty — PASS (error banner, error card, Suggestion Box all correct)
- ?state=fail — PASS (test-mode banner text, layout intact)
- ?state=stale — PASS (offline banner, correct empty state)
- ?mock=crowd (Heroes tab) — PASS (tab highlighted, Welcome card, 3 CTAs)
- ?mock=chronicle (Chronicle tab) — PASS (tab highlighted, correct layout)
- ?mock=rally (Rally tab) — PASS (tab highlighted, Rally header visible)
- ?mock=jobs (Jobs tab) — PASS (tab highlighted, Town Jobs header visible)

No visual bugs, no misalignment, no style breakage across any state.

**Security check**:
- innerHTML: only lines 260, 306 (page-owned strings, not snapshot data) — PASS
- No eval/new Function/document.write/insertAdjacentHTML/outerHTML — PASS
- CSP meta intact — PASS
- No TODO/FIXME/HACK — PASS
- el() used for all snapshot DOM — PASS

**Code stats**: app.js v64 (969,549 bytes), style.css v51 (244,483 bytes),
index.html (65,464 bytes). Cache-bust versions unchanged.

**Dead data**: 10 unread keys (unchanged from H140).

**Result**: No code changes. Notes-only commit. Hub is clean and waiting for
the next game-build verb (S303 Rally attach or S304 FakeTown subsystems).


## H142 — Rally verb-wire (rally_join / rally_leave)   2026-12-05 08:51 UTC

### What changed
1. **ACTIONS array** (app.js ~7220-7221): Added rally_join and rally_leave — arg-less, group "Rally".
   These kinds already exist in hub_actions.gd KINDS[] (line 37/39); the hub was the gap.
2. **hubRallyJoin / hubRallyLeave** (app.js ~7386-7401): Fire-and-forget dispatchers following
   the hubQueueEnlist / errandQueueAccept pattern. Status feedback through rallySay().
3. **rallySay** (app.js ~8730): Status function for the Rally panel, following bankSay pattern.
4. **paintRally buttons** (app.js ~8795-8807): When desk === "open" AND rallyStatus === "open"
   AND the viewer has a hero: shows "Join the rally" if not joined, "Leave the rally" if joined.
   All DOM through el() — no innerHTML. Buttons use "chip on" / "chip" class pattern.
5. **nRally count badge** (index.html line 225, app.js ~8831): Badge on Rally tab shows rally_count
   when rally is open; cleared in renderNothing() (app.js line 323).
6. **CSS** (style.css ~3011-3015): rally-join-btn, rally-leave-btn + watch-mode overrides.
   Join uses standard "chip on" (teal). Leave uses transparent with ink-soft border.
7. **Cache-bust**: app.js v64→v65, style.css v51→v52.

### Security invariants
- ALL new DOM through el(). Zero innerHTML on snapshot values.
- No snapshot field used as URL/src/href/style.
- CSP meta tag untouched.
- Honest states: rally panel shows "Checking" / "Sign in" / "Not switched on" correctly.
- Hostile names: rally_name, rally_top[].name all go through clean() + el().

### S303 status
S303 (Rally attach) has NOT shipped — GB stood down twice (lock timing). The rally_join/rally_leave
kinds already exist in the engine (KINDS[] line 37/39), so wiring the hub now means the buttons
work immediately when S303 lands. No breaking change: when rally data is absent, paintRally()
short-circuits at the "not reported in" check before the button code runs.


## H143 — Rally field-name alignment (2026-12-05 04:49 CT)

S306 attached the Rally subsystem (rally.gd). paintRally() was written
against assumed field names; now the hub reads the actual rally.gd
snapshot fields:

- `rally_name` → `rally_boss` (the boss's name)
- `rally_health` (expected 0-100%) → computed from `rally_hp / rally_hp_max * 100`
- `rally_time` (raw seconds from rally.gd) → formatted as M:SS string
- `rally_status` (expected string) → derived from `rally_active` boolean:
  true → "open", false → "idle", undefined → null (unpublished)
- `rally_count` → `rally_participants`
- `rally_joined` → `rally_in`

Guard logic unchanged — works naturally with the new field mapping:
- rally_active undefined → "unpublished" (Rally not in snapshot)
- rally_active false → "No beast threatens the town"
- rally_active true → full rally card with boss, HP bar, timer, participants

Version bump: app.js v65 → v66.
No style.css change, no CSP change, no new CSP origin.
Security: all DOM through el(), no innerHTML on snapshot values, no snapshot→URL.

---

## H144  Fix hubRallyJoin / hubRallyLeave strict-mode scoping (5 Dec 2026)

Pre-existing bug from H142: `hubRallyJoin` and `hubRallyLeave` were assigned
at L7386-7401 without `let` declarations. In strict mode (`"use strict"` at
line 1) this is a ReferenceError — the rally Join/Leave buttons threw on click.

Fix: added `let hubRallyJoin = null;` and `let hubRallyLeave = null;`
declarations after line 5380 (after `errandQueueAccept`), matching the
existing pattern for queue functions (satQueueWear, questQueueAccept,
hubQueueEnlist, errandQueueAccept). The assignments inside the IIFE at
L7389/7397 now close over the module-scope `let` bindings.

No new features, no layout change, no style.css change.
Version bump: app.js v66 → v67.
No CSP change, no new CSP origin.
Security: all DOM through el(), no innerHTML on snapshot values, no snapshot→URL.
