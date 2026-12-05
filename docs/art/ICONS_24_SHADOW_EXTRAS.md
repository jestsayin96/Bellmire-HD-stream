# Icons-24 - Shadow Hall extras (hub_shadow_extras_text, Hall Business)

8 icons, 128px, in assets/icons/shadow and web/icons/shadow. Generator: tools/art/hubicons25.py (derived from hubicons24.py).
The things themselves, no figures: crossed blades and gold on a board (duel), slit purse with cut cord and dagger (light fingers),
crate with a false lid and tucked sack (smuggling), broken wheel with cut rope and hammer (sabotage), pouch pinned to a post by a blade (extortion),
two sheets, wax seal and quill (forgery), barred stone cell door with padlock (cells note), chalk tally on a stone (duels won).

Wear tracks state/stakes: smuggling and sabotage are common-rim, plain timber; forgery is the rare rim (finest paper, brass seal).

Fit: each icon rendered ON ITS PLINTH; worst four (sabotage, forgery, steal, extortion) rendered front/side/back (_views_front_side_back.png) and looked at.
Blank + border asserted on every 256 and every 128 downsample; subject-fraction gate (plinth hidden) caught steal/extortion/forgery thin on first pass, rebuilt with GROW.

Wiring (game/hub build): shadow_duel (duel_title/duel_go), shadow_steal (steal_title/steal_go), shadow_job_smuggling/sabotage/extortion/forgery (job_smuggling.. job_forgery),
shadow_cells (cells_note/err_cells), shadow_record (duel_record).

{"shadow_duel": 0.098, "shadow_steal": 0.09, "shadow_job_smuggling": 0.13, "shadow_job_sabotage": 0.068, "shadow_job_extortion": 0.084, "shadow_job_forgery": 0.081, "shadow_cells": 0.186, "shadow_record": 0.133}
