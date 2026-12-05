# Icons-28 - Town Jobs / Errands (hub_errand_text)

4 Dec 2026, ART lane. 6 icons, 128px, in assets/icons/errands and web/icons/errands. Generator: tools/art/hubicons28.py (derived from hubicons27.py). Contact sheet, front/side/back and report in renders/art/hub28_icons/.

Chosen because the errand panel had NO icon set of its own (web/icons by name: only errand_board, deed_*_errands in places and notify_errand_done). The WORK_PLAN ART "NEXT: bank/stables/guild ladder" is stale: town_bank, town_stables and town_guild t1-t3 all exist, as does every town.gd building.

The thing itself, no figures. Wear tracks the job:
- errand_carry = patched hemp sack tied at the neck beside a roped crate. errand_message = sealed letter bound with twine on a stone, ink pot and quill. errand_help = spade driven into turned earth, iron-hooped water pail.
- errand_open = board thick with five fresh notices. errand_taken = same board stripped: bare nails, torn scraps, one old notice, a chalk tally. errand_done = coins, a stitched pouch and a slip with a red seal.

Checks: blank and border asserted in the generator on every 256 and 128 render; all 12 saved 128px PNGs (assets + web) re-opened: zero blank, zero border, all 128px. Subject-fraction gate (plinth hidden) > 0.05 on all six (lowest errand_done 0.109).
Looked at: front/side/back of errand_help, errand_carry, errand_message and errand_done (the lowest subject fractions), twice. Found and fixed: the spade was a bare pole with a tiny blade (read as a lamp post), the cream sack read as a garlic bulb, the pouch read as an onion, and four subjects were small on the plinth (GROW raised).
SAID PLAINLY: errand_carry's sack is still a smooth sphere with a cone neck, patched but plain; it reads as a bundle at 128px by colour and the crate beside it, not as sewn cloth. errand_done's pouch has a gold coin on top that reads a little like a hat. errand_open vs errand_taken differ by count and bare nails; at a glance on a dashboard that is the only cue.

Wiring (hub build): errand_carry <- kind_carry, errand_message <- kind_message, errand_help <- kind_help; errand_open <- status_open and board / board_empty is NOT this icon; errand_taken <- status_taken and current; errand_done <- status_done and complete.
