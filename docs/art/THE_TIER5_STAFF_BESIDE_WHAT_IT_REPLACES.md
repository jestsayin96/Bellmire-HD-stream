# THE TIER-5 STAFF BESIDE WHAT IT REPLACES - AND IT LOSES

**ART lane, 29 Nov 2026, 09:34 CT firing. Written 10:0x CT.**
Harness: `tools/art/_staffversus.py`. Evidence: `renders/art/staff/versus/live/`
and `renders/art/staff/versus/redproof/`.

## THE ROW, AND IT WAS THE RIGHT ROW

The 09:34 team lead row named the one claim in the 29 Nov `staff_golden` delivery
that was **argued rather than pictured**: that the golden staff is plainly not
second-hand beside the thing it replaces. It asked for the `--model` argument on
the carry harness and for `Skeleton_Staff` rendered beside `staff_golden` at the
same camera.

Both are done. **The picture does not support the claim.** The honest finding of
this run is that the tier-5 artifact is the QUIETEST object in the sheet and the
enemy's stick it replaces is the loudest.

## WHAT TIER 5 BUYS TODAY, READ OFF `origin/main`, NOT REMEMBERED

`gearcarry` walked the real branches of the real accessors in source order:

| | `held_rot` | arm | `hand_scale` | arm |
|---|---|---|---|---|
| `Skeleton_Staff.gltf` | `(0,0,0)` | default (arm 4 of 5) | `1.0` | default (arm 9 of 10) |
| `staff_golden.glb` | `(0,0,0)` | default (arm 4 of 5) | `0.6` | `begins 'res://assets/gear/artifact/'` (arm 5 of 10) |

`gear.gd:220` and `:227` - `KINDS["staff"].kit[4]` and
`KINDS["quarterstaff"].kit[4]` are both `SKA + "Skeleton_Staff.gltf"`. A viewer
who spends months of points on a tier-5 staff is handed **a skeleton's bone stick
with an animal skull lashed to it**. `staff_golden.glb` is on disk with its
`.import` sibling and has **no reference in `scripts/`** - it is shipped and not
wired.

## THE THREE PANELS, ONE CAMERA

The camera for each view is built ONCE from the union of the body's points and
every panel's world verts, and the body-only render shares it. Columns left to
right, rows front / side / back, in `_versus_sheet.png`:

1. **`today`** - `Skeleton_Staff.gltf` at the carry the engine gives it today.
2. **`golden_engine_fallback`** - `staff_golden.glb` if the game build swapped
   the kit path and changed nothing else.
3. **`golden_up_roll00`** - `staff_golden.glb` at `held_rot (0,0,90)`, the carry
   the 29 Nov delivery recommends. **Needs a `held_rot` row in `gear.gd` and that
   is the GAME BUILD's change, not mine.**

### WHAT I SEE, HAVING LOOKED AT IT

- **`today`** is a thick brown branch with a bleached horned skull on the end,
  held straight out sideways. It is big, it is legible at a glance, and it is
  unmistakably loot off a corpse. From the side the skull reads as a pale blob
  across the red cape and the belt - confusing, but **present**.
- **`golden_engine_fallback` settles the wiring question by itself.** The gold
  shaft lies HORIZONTAL, poking out of the hip like a short lance, and **from
  the side it is a single blue-and-gold nub at the waist and nothing else.** If
  the kit path is swapped and the carry is not, the viewer's tier-5 prize
  disappears at one of the three angles. That is the picture the argument needed
  and it is now on disk instead of in a sentence.
- **`golden_up_roll00` is the right one of the two golden options and it is still
  not good enough.** Front: the shaft runs vertically past the shoulder with the
  pale bud head level with the eyes, partly over the helmet cheek, and the butt
  stops at the belt - it reads as carried, not planted. Side: the head is beside
  the jaw and **the lower shaft is almost entirely behind the arm and body**.
  Back: a thin gold line down one edge and **the head is not visible at all**.

## THE WEAR GATE - NEW, AND IT FAILS ON MY OWN SHIPPED MESH

Mr. E's rule 2: *"A viewer who spent months of points on a legendary piece must
not get something second-hand. Condition is the RECEIPT for what viewers paid
for."* Every gate this harness already had - blank, border, blind, silhouette
IoU - can pass a tier-5 artifact that is smaller and quieter on screen than the
trash it replaces. They say "present and different". **"Present and different"
is not "worth the points."**

So presence is now measured the same viewer's way as everything else here: moved
pixels through the one camera, artifact over incumbent, per view.

| view | incumbent (`today`) | artifact (`golden_up_roll00`) | presence ratio |
|---|---|---|---|
| front | 12,425 px | 1,989 px | **0.160** |
| side | 9,063 px | 2,023 px | **0.223** |
| back | 11,198 px | 848 px | **0.076** |

**The tier-5 artifact is between four and thirteen times LESS of a thing on
screen than the enemy weapon it replaces.** The run's verdict is **RED** on all
three views and the red is against my own work, not anybody else's.

The cause is not the length. At `hand_scale 0.6` the shaft is 1.2 m with the tip
at z 1.712 against a body topping out near 1.30 - that is a staff, correctly
proportioned. The cause is **cross-section and head**: 0.17 m across, and a bud
head where the incumbent has a skull. A tier-5 silhouette has to out-read a
trash mob's, and this one does not.

### WHAT THE OTHER NUMBERS SAY, AND THEY ALL PASS

- 0 blanks, 0 frame clips, 0 blind views, 0 verts through the floor, on all nine
  panels.
- Silhouette IoU between every pair, every view: highest is **0.159**
  (`today` vs `golden_engine_fallback`, back). Nowhere near the 0.90 bar. The
  three panels are not the bow ladder - they are genuinely different pictures.
  **A count is not a silhouette, and an IoU is not a receipt.**
- `clip`: `today` clips **23.4%** of its checked verts at its own engine carry -
  WORSE than the shipped `staff_rare` control at 22.7%. `golden_up_roll00` clips
  8.8%, `golden_engine_fallback` 0%. Reported, not gated, per `_wandscale.py`.

## TWO FAULTS OF MY OWN, BOTH FOUND BY LOOKING

1. **PASS 1 OF THIS FILE WROTE THE WHOLE SHEET UPSIDE DOWN AND SCORED IT GREEN.**
   `WF.read_png` returns Blender's bottom-up row order, `Image.pixels` consumes
   that same order, and my `[::-1]` on save inverted a sheet that was already
   right. **Not one gate could see it** - blank, border, blind and IoU are every
   one of them orientation-blind, and a mask taken over two renders inverted
   together is correct either way. `_staffsheet.py` has had the answer since it
   was written: flip each tile ON LOAD, flip once on save. Fixed, and the comment
   in the source says why. *Ask what your harness cannot see.*
2. **I RAN LIVE AND REDPROOF CONCURRENTLY INTO ONE DIRECTORY AND THEY READ EACH
   OTHER'S HALF-WRITTEN PNGS.** The redproof died on a `(0,0,4)` array and the
   live report came back missing a block I had just added. Neither failure was in
   the thing under test. Each mode now writes to its own directory and they run
   one after the other. The stale renders from that race are in
   `_to_delete/versus_stale_nov29/` - moved, not deleted, because deletion in a
   connected folder is not permitted to this lane and is not worth a dialog.

I also mislabelled a block `raw_import` when it was the span **at the identity
carry in world space**. `_staffcarry.py` measures the raw import in the model's
own axes and asserts the golden shaft comes back on `+Z`; it does. What this file
reports is what the HAND does to it, and both staves come out long on world X -
lying forward - which is the finding, not a contradiction. Renamed
`at_identity_carry_world` with the distinction written into the field.

## THE REDPROOF, RUN, NOT ASSUMED

`--redproof` hides `staff_golden` entirely and asserts the gate can see its
absence. **All 6 golden panels went blind-red on all 3 views; all 3 `today`
panels stayed green.** A panel whose weapon failed to import would otherwise be a
clean picture of a hero and would pass anything that only asks for opaque pixels.

## `--model` ON THE CARRY HARNESS

`tools/art/_staffcarry.py` now takes `--model`, `--res` and `--outroot`.
`--model` and `--res` must move together and the harness refuses otherwise:
`gear.gd` keys **both** accessors by the res:// PATH, so scoring one mesh against
another path's arms would be a number about nothing. A non-default model that is
not built on `+Z` is **reported, not fatal** - a model from another pack meaning
something different by the same `held_rot` is part of what the harness was
pointed at it to show.

## WHAT THIS PROOF DOES NOT COVER

- **The fit camera is not the broadcast camera.** Every number here is at
  `FRAME_H 3.80` ortho, 760x760, one hero filling the frame. At stream distance
  with a town behind him the ratios will be worse, not better, because the thin
  shaft loses sub-pixel width before the skull loses bulk.
- **One body, one pose.** `minibossfit.import_hero` in the idle pose. The carry
  is the same for every class, but the cape and pauldron that hide the lower
  shaft are this body's.
- **The incumbent is measured at its own engine carry, which is itself bad.**
  `today` clips 23.4% and is held horizontally. I am comparing against something
  that is also wrong; the artifact losing to it is the point, not a compliment
  to the incumbent.
- **Presence ratio is moved pixels, not legibility.** It cannot tell a bold
  silhouette from a large smear. It is a floor, not a verdict.
