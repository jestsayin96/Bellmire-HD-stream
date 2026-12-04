# Deed icons (System 32 - Deeds panel)

14 icons, one per deed in `scripts/achievements.gd` DEEDS. Generator: `tools/art/hubicons11.py`
(`blender -b -noaudio -P hubicons11.py -- <repo> icons|views [key,key]`). Output: `assets/icons/places/deed_<id>.png` and
`web/icons/places/deed_<id>.png`, 128px RGBA. Existing `deed_earned.png` / `deed_locked.png` are untouched (generic states).

Wear rule: the bigger the threshold, the better the object. Daily: sun-on-stone, notched stick (7), brass-bound tally board (30);
iron rings x3 -> steel chain x7. Errands: tied parcel -> full basket -> stone pillar with gilt cap. Prestige: wooden shield ->
iron-bound oak -> bronze with ribbon. Morality: Paragon = gold chalice under a halo; Shadow Sworn = hooded cloak, red eyes, dagger.
Night Owl = owl on a branch.

Checks: every PNG asserted opaque > 4%, clear border at 256 and 128, span > 60% of frame, and a subject-only render (plinth hidden)
asserted > 5% so a bare plinth cannot pass. Front/side/back views of the four smallest subjects were rendered and looked at.

| key | name | rarity | opaque | subject |
|---|---|---|---|---|
| deed_first_dawn | Deed: First Dawn | common | 0.178 | 0.09 |
| deed_week_walker | Deed: Week Walker | common | 0.159 | 0.12 |
| deed_month_keeper | Deed: Month Keeper | uncommon | 0.289 | 0.16 |
| deed_streak_three | Deed: Three in a Row | common | 0.189 | 0.11 |
| deed_streak_seven | Deed: Iron Will | uncommon | 0.170 | 0.10 |
| deed_first_errand | Deed: Willing Hands | common | 0.166 | 0.09 |
| deed_ten_errands | Deed: Trusted Worker | common | 0.190 | 0.09 |
| deed_fifty_errands | Deed: Pillar of the Town | uncommon | 0.214 | 0.16 |
| deed_first_prestige | Deed: Seasoned | common | 0.213 | 0.10 |
| deed_proven_rank | Deed: Proven | uncommon | 0.236 | 0.12 |
| deed_veteran_rank | Deed: Old Guard | rare | 0.248 | 0.14 |
| deed_virtuous | Deed: Paragon | legendary | 0.191 | 0.13 |
| deed_shadow_sworn | Deed: Shadow Sworn | rare | 0.203 | 0.12 |
| deed_night_owl | Deed: Night Owl | uncommon | 0.206 | 0.14 |

## WIRING (hub lane)
Map deed id -> `icons/places/deed_<id>.png` in the Deeds panel (fall back to deed_earned/deed_locked for unknown ids; keep
deed_locked for unearned, and show the specific icon when earned). Hidden deeds (shadow_sworn, night_owl) should show deed_locked until earned.
