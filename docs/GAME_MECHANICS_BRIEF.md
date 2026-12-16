# GAME MECHANICS + VISUAL AUDIT BRIEF (Dec 16, for Claude Code on the PC)

Owner: Mr E (JestSayin96). Written by the game-lane chat after a read-only look at the repo (tip `54d15ba5` on `laptop`).
Goal: finish the game's loose ends AND finally put eyes on everything that has only ever been checked in logs.

## Rules (read first)
- Work in `C:\hd adventure\jests-hd-medieval-adventure`, branch `laptop`. Never push. Mr E pushes. Never push `laptop` to `main`.
- `UNIVERSAL_HEROES` / `UNIVERSAL_TOWNSFOLK` stay **false** unless Mr E flips them. Test every visual item with the flags OFF and ON (`UBH_ON=1`, `UBC_ON=1`).
- Mana is **cancelled**. Do not build it.
- Mr E's Godot editor may be open. It holds old copies of scripts: reload, never save over.
- Indentation: town.gd, hero_body.gd, auto_director.gd, rig.gd, gear.gd, bestiary.gd, spells.gd use 4 spaces. raids.gd, delve.gd, rts_camera.gd, townsfolk.gd, hero_autonomy.gd, errand.gd, strays.gd use TABS or spaces by file: check each file before patching and check for `\r\n`.
- Quaternius files: never commit one without its licence copy in `licenses/`. Realistic bodies/armour stay in git-ignored `assets/local_only/`.
- Every visual item needs a **screenshot you have looked at**, saved in `renders/audit/`, with a one-line verdict in `docs/AUDIT_REPORT.md`. "Log says OK" does not count. If a screenshot shows a defect, fix it and take it again. Report anything you could not fix.
- Commit after each item with a message that names the item. Keep going through all parts without stopping. Send a push notification when everything is done.
- The hub lives in the other worktree, `C:\hd adventure\bellmire-hub` (branch `hub`). Part C touches it. Hub deploys go only as `deploy-hub-N:main`. Before touching `app.js`, `style.css`, `index.html`, `data/*.json` or lore, check `git log` on `hub` and `main` for recent commits from the Fixer Upper chat; if it is still active on the same item, stop and tell Mr E rather than editing the same file.

## What the read-only look found (so you do not redo it)
- Chat bubbles already exist: `scripts/chatter.gd` (119 lines). Five moods (gruff, cheerful, gossip, nervous, dreamy) picked by a hash of the person's name, plus a trade line per job. Two conversations at once, only near the camera. It is NOT yet "unique personalities".
- Strays already exist: `scripts/strays.gd`. One or two creatures walk out of the scar onto the guild road; `scar_guard` townsfolk and heroes above ground fight them.
- Guard posts at the gates exist (`town.gd` around line 8198). "KEEP THE DOOR." sign at the guild post before the scar (`town.gd` ~5092).
- Job work loops exist: `errand.gd` `_work_loop` for kinds `hunt`, `mine`, `wood`, `camp` (swing animations). Job data exists in `data/lore_lines.json` (~line 23529+).
- Viewer stalls exist (`viewer_shop.gd`, `shop_life.gd`) but `TRADEABLE` is only potions and oil. Crafted gear cannot be traded.
- Bank API exists: `scripts/bank.gd` (`balance`, `deposit`, `withdraw`).
- Dragon: ONE model, `res://addons/quaternius_monsters/Dragon.glb`, used as `whelp` (grave-whelp, h 2.3), `pitwyrm` (h 4.0), and the bosses `gravewyrm` (h 9) and `mourncoil` (h 10, blue tint). The bestiary already supports `tint`, `h` (height), `hp`, `atk`, `aura`. Check whether `Dragon_Evolved` exists in the pack.
- Last live log: 0 script errors, `[BODIES] total=87 universal=87 kaykit=0`, 88 animals (38 hostile), strays spawning, Harbinger spawned.
- `scripts/` holds many `*.bak_*` copies. Do not delete them; just do not edit them.

---

## PART A. VISUAL AUDIT (do this first; fix what you find)
Run the real game (both flag states where it matters) and take screenshots. Group by area. For each, say what you saw.

A1. **Town at all four tiers + max tier.** Chief's Hall to castle growth in-engine (never checked), the four moved landmarks (b001 hall, b002 chapel, b003 workshop, b004 barracks) and b031/b035 tier meshes. Nothing floating, buried or overlapping, doors face the street.
A2. **Market square stalls.** Mr E's Dec 13 complaint: stalls look empty. Check stock dressing, keepers present, NPC stalls opening/closing (`shop_life.gd`).
A3. **New world sites.** Arena (walk in, a full rally with joined heroes walking in and fighting, boss cannot leave), Ore Rocks with miners swinging, the three or four groves with woodcutters, all four bandit camps and a raid marching from a camp, the Mire, Northwood, Eastwood, Old Footing, Shadow Guild quarter across the river, river bridge and ford.
A4. **Wildlife.** Hostile packs fighting heroes (wolves, bears, boars), shy animals, fantasy animals. Chronicle lines appear. Hunting jobs credit properly.
A5. **Strays + gate guards.** A stray comes out, the guards at the guild post engage it. Capture the whole sequence.
A6. **E3PO, medics, guard-station jail cell, Harbinger.** E3PO passes out at low health, medics carry him to the cell. Harbinger's prank and a jail escape.
A7. **Realistic bodies in motion** (flags ON): town crowd, trade animations, a delve party, a raid, rally at the arena, the 15 hero classes with armour tiers, shop cosmetics on a live purchase, rank rings, name plates and labels (flicker?), chat bubbles above realistic heads.
A8. **Spells and effects** for all 15 classes, crits, boss slams, storm and snow, raid shockwave. Confirm no white hex flash at world origin.
A9. **Festival, Summon the Host, caravan cargo, teleporters on floors 30/50/70/90** (one-way up), jail, inn, tavern.
A10. **Dungeon.** Floor look, traps, minibosses (70 bodies: spot-check at least 12 across families, esp. the FX-12 B animations that were left open), the Gravewyrm and Mourncoil bosses.
A11. **Stream layout.** Four panes (Director, Subs, Bits, Points): text overflow in the spotlight pane (the old "HER..." truncation), Director-only controls, ambient lanes (no collapse to one view).
A12. **Day/night and weather**: lanterns, water/river shader, rain/snow.
A13. **Performance with the stream running**: frame rate with the game plus OBS-like load if you can simulate it; report FPS at idle, raid, rally, festival with 100+ townsfolk.

Output: `docs/AUDIT_REPORT.md` listing each item PASS or FIXED (commit) or OPEN (why).

---

## PART B. MECHANICS TO FINISH

### B1. Dragons: small and big, same model, recolours
Mr E: "make big and small ones; small ones are regular monsters, big ones are bosses; same model big and small with recolours."
- Small tier (regular monsters, floors ~10 to 99): `whelp`, `pitwyrm` already exist. Add 3 to 4 more small recolour variants as regular monsters (e.g. ember whelp, frost whelp, bog whelp, ash whelp). Tint plus small stat changes through the existing `tint` / `hp` / `atk` fields. Each needs a name, a Chronicle line (content pools) and an icon if the bestiary needs one.
- Big tier (bosses): `gravewyrm` and `mourncoil` exist. Add 3 to 4 more big recolour bosses on the same model (e.g. emberdrake red, bog wyrm green, ashwing grey, stormwyrm), each with its own breath or nova mechanic like the existing ones (`bestiary.gd` around line 526), floor slots, rally-boss eligibility.
- If `Dragon_Evolved` exists in the pack, use it as the second body for the big tier. If it does not, say so and keep one body.
- Check Mr E's Dec 15 event idea: a "dragon attack" town event (`ev_dragon` icon exists). If the event is not built, build it: a big recoloured dragon attacks the town on the surface, heroes on the surface fight it (heroes in the dungeon are NEVER pulled out), the guards help, the Chronicle reports it.
- Screenshot each variant at stream distance. Colours must read apart from each other.

### B2. Door guards at the dungeon mouth
Mr E: the Keep the Door gate at the dungeon should have guards posted, and monsters occasionally wander out.
- Verify the scar guards (`scar_guard` meta) stand at the guild post by day and night, in sensible numbers (two to four), with a visible post, brazier or bench, and shift change if cheap.
- Strays already come out; confirm they engage, and that a stray never kills a hero below the surface rules (nothing pulls a hero out of the dungeon).
- Screenshot the post at day and night.

### B3. NPC chat bubbles with unique personalities
Mr E loves the idea ("unique personalities").
- Keep the five moods, but give every named or recurring person a **stable individual profile**: mood, a quirk (e.g. counts things, hates rain, boasts), one or two likes or dislikes, a trade line, and a few friends or rivals. Derived from a hash of the name so it needs no saved state, but stored data stays small.
- Conversations should pay attention to who is talking: friends greet warmly, rivals snipe, a gossip repeats something that actually happened in the Chronicle in the last day, a nervous person reacts when a stray or Harbinger is near.
- Heroes (viewers' characters) join in with short lines in their class voice, only for a few words, and never speak for the viewer in a way that misleads (no fake chat messages).
- Readability at stream distance: bubble size, outline, duration, never covering the hero nameplate, never more than two conversations at once. Check with realistic bodies on (the head is higher).
- Lines come from content pools (`LorePool`), so hub/lore can add more later. Write at least 10 lines per mood/trade combination you add.
- Screenshot three conversations.

### B4. The Exchange: a trading stall for crafted gear and anything else
Mr E's design (his words, tidied): crafted gear can be tradeable. There are viewer stalls already. A place is needed where trades are picked up. Idea: a market stall specifically for trading. A player drops an item off there. Buyers go to that stall. The stall keeper takes the gold and puts it in the seller's bank account.

Recommended design (change it if the code says otherwise):
1. **Keeper and stall.** One new always-staffed market stall by the square run by an NPC keeper (a "Factor"). Personal stalls (`!shop`, unlock-gated) stay as they are for veterans; the Exchange is open to everyone, no unlock.
2. **Listing (consignment).** A viewer lists an item at a price from the hub (and `!sell` stub pointing to the hub). The item leaves their bag and is held in escrow by the Exchange. Max listings per viewer (suggest 6). Listings expire after 7 days and the item returns to the seller's bag/inn room.
3. **Buying.** A buyer purchases from the hub. Gold is taken, the item goes into the buyer's bag at once (no stuck items), and the buyer's hero is shown walking to the stall to collect it (cosmetic, no waiting).
4. **Payout.** Sale price minus the market tax (reuse `viewer_shop.gd` `MARKET_TAX` = 10 percent, a gold sink) is credited **straight to the seller's bank balance** (`Bank.deposit` or the roster field). Works while the seller is offline. A notification goes to the seller (`Notifications`).
5. **Visual.** The keeper stands at a stall with the listed items dressed on the counter (up to a handful of icons/props), a sign, and a Chronicle line on each sale.
6. **Hub.** An "Exchange" panel under the market: search/filter by slot, rarity colour ladder on icons (uncommon white, rare blue, very rare purple, legendary tangerine, artifact bright red), list-my-item form, my listings with cancel. Write actions go through the existing hub action queue (`hub_actions.gd`).
7. **Rules.** Crafted gear becomes tradeable; keep durability, tier, rarity, dye. Starter-kit items and quest items are not tradeable. Equipped items are unequipped before listing. Banned: gold itself (that is the bank).
8. **Open data-model question: check first.** The Dec 14 ruling says crafted pieces "equip and raise the hero's gear tier". If gear is stored only as a tier per slot (not as owned item objects), the Exchange needs an owned-items list. Look at `roster.gd` and `hub_actions.gd` (`craft`, `wear`) before building. If an owned-items list does not exist, build the minimum (an `items` array per hero with the data above) and say so in the report; do not rewrite gear.
9. **Tests.** A headless self-test: list, buy, expire, cancel, tax maths, seller offline, buyer has no gold, seller buys own listing (refuse), two buyers racing. Then a screenshot of the stall and the hub panel.

### B5. Finish what the Fixer Upper was doing
Mr E said: do everything the Fixer Upper was doing. Their open list (from project docs, may already be partly done: verify each against `git log` before redoing):
- Hub map pins at the verified coordinates (arena, ore rocks, forests, four bandit camps, Mire, Old Footing, steadings, Shadow Guild, ford, scar); wall/gates/square/roads from `data/town/bellmire.json`.
- Bestiary data and Bellmirebro answers for the new creatures (bear, wolf, warg, ghoul wolf, giant spider, woolly rhino, woolly mammoth, frost bear, reindeer, starhart, plus the new dragons).
- Bellmirebro location answers using the exact hub path ("Top tab > Sub tab > what you see") and the v3.1 layout. Rally join is Delve > Rally.
- Lore lines: Mire, Northwood, Eastwood, four camps, arena, tavern yard, plaza bard stage and notice board, guild corner by the range.
- Jobs: hunting jobs (slay wolves, bear pelts), mining, lumber, camp bounty. Confirm the game credits them (the work loops exist; check payout, Chronicle line, hub display).
- Hub interactivity launch-blockers from the Dec 14 audit: viewer shop UI (open/stock/unstock/buy/close/browse), bounty claim/abandon, training lessons/graduate/leave/skip, notification mark-read, retreat cancel, shadow duel/confiscate. Check which are done.
- Hub mobile version (phone-friendly hub only).
- Still-open FX items from the Dec 13 report: FX-9 B-E (name clamp, bunching, shop dressing, tier renders), FX-11 C-E (loot, personality), FX-12 B minibosses animations, FX-13 B geometry chunking if frame rate needs it.
- Hub lint LAST.

---

## PART C. THE LAUNCH-GATE PASS
Mr E will not launch until every system the hub advertises is wired and visibly running. With **wiped level-1 heroes**, script and walk one fresh viewer through the whole loop and screenshot each step:
`!enlist` > starter kit > town job/errand > training yard (Floor 0) > fishing payout > buy gear > delve (solo and party) > die > respawn, durability, loot bag retrieval > retreat > bank deposit/withdraw > inn room store/take > craft (materials from mining, timber, drops) > Exchange list and buy > own stall > quest board / bounty > check-in streak > dice table > bets > rally > Shadow Hall join, job, caught and jailed, bail > reputation shifts prices > class specialisation at level 10 > rank S to F display > hero card on hub.
For every hub tab, confirm it shows live data from the running game, not "unpublished" or empty.

Output: a table in `docs/LAUNCH_GATE.md`: system, runs in game (Y/N), shows on hub (Y/N), screenshot, notes.

---

## PART D. HARDENING (Mr E leaves the game running AFK)
D1. 6-hour headless soak: memory growth, FPS drift, orphan nodes, log spam, any `SCRIPT ERROR`. Fix leaks.
D2. Recovery: what happens if the Twitch token expires, EventSub drops, Supabase is unreachable, the snapshot publish fails. The game must keep running and recover on its own.
D3. Persistence safety: roster/bank/inn data saved atomically with a rolling backup so a crash cannot wipe viewers' heroes.
D4. Balance sim: a 30-day headless simulation with N viewers (try 10, 50, 200) checking gold faucets against sinks (repair, tax, bank interest, dice, bets, trade tax), rank spread, and that nothing runs away.
D5. Repo hygiene: report how many `*.bak_*` files sit in `scripts/` and propose (do not do) a cleanup. Confirm no Quaternius file with a QAL licence problem sits in tracked paths of the public repo; list any.

## Final report
`docs/MECHANICS_REPORT.md`: what was built, what was fixed, what is open, commit list, screenshots index, and the push command for Mr E.
