# THE FOUNTAIN CONVERSION IS TAKEN, AND BOTH OF MY OBJECTIONS WERE WRONG IN THE SAME DIRECTION

**28 Nov 2026, 17:35-17:50 CT. Art lane.** Machine clock read with
`TZ=America/Chicago date`, not carried from a log.

The team lead approved converting `townbuild.PAL` from sRGB-picked swatches to
linear **on my own two conditions**: shoot the tier-3 bronze close crop first,
and check `stone` and `stone2` still separate. *"If the bronze dies or the
ashlar goes chalky enough to flatten t3, say so and DO NOT take it - a disproof
is a full delivery here."*

**Both conditions pass, and they pass the opposite way round from how I framed
them.** I had written them as risks the conversion might introduce. Measured,
they are faults the SHIPPED palette already had, and the conversion is what
removes them. Taken at `townbuild.py`, 21 values, declared through `L.srgb()`
at the call site.

---

## 1. THE CROP HAD TO GO UNDER THE BOWL, OR IT WOULD HAVE PASSED WITH THE SUBJECT ABSENT

`docs/art/WELL_TIER3_OCCLUSION_AND_GROUND.md` (09:34 CT) proved the four bronze
spouts are correctly modelled and **completely hidden** by the upper bowl's
overhang (r 0.37-0.40 at z 1.18, over nozzles at z 1.09 -> 1.045) at the ladder
sheet's camera angle.

So a "bronze close crop" shot from the ladder sheet's own high 3/4 would have
shown bowl shadow in both arms, measured no change, and read as *"the
conversion does nothing to the bronze."* **That is a PASS with the subject
absent** - the fault I shipped on the tier-5 spear on 27 Nov. The crop camera
is therefore at **elevation -9 degrees, looking up under the overhang**, and
every group is proved visible by a with/without difference through one camera
(~6,500 nozzle pixels moved in both arms), never by rendering the group alone -
the pass-11 fault, where `mask_of` reported 156 px for a face nobody could see.

Clip planes are taken from the **full model**, never the crop subset: a near
plane set off a 0.2 m subject would sit behind the bowl and delete the
occluder, proving the bronze visible by removing the only reason it is not.

## 2. THE TWO NUMBERS, MEASURED ON THE RENDER AND NOT ON THE SWATCH

Sampled at the moved-pixel mask, so these are what the renderer put on screen
through shading and shadow.

| | SHIPPED | CONVERTED |
|---|---|---|
| bronze nozzle, median sRGB | 117,108,88 (R-B **29**) | 86,69,46 (R-B **40**) |
| stone vs stone2, kerb crop, d median luminance | **1.0** | **7.0** |
| stone vs stone2, spout crop, d median luminance | **0.6** | **8.4** |

**The bronze does not die; it arrives.** Shipped it is a near-neutral putty -
the same "0.45 rendered pale cream, not bronze" that was found in `inngen` by
eye. Converted it is a dark bronze with four times the useful chroma.

**The ashlar does not go chalky; it IS chalky shipped.** A one-value gap
between the two dressed-stone slots is no gap at all: the Fountain was one
sheet of pale grey, which is exactly why it measured as the flattest thing in
its own ladder.

## 3. WHAT I SAW, INCLUDING WHAT IS STILL WRONG

Pictures: `renders/art/town/_t3crop/_t3crop_2x2.png` (pre-take, 2x2) and the
rebuilt ladder `renders/art/town/_tiers_side_by_side.png`. I looked at both.

The ladder now reads **dark -> mid -> pale at a glance**, which is Mr. E's
stated acceptance test, and it no longer leans on silhouette alone. t2's roof
going to a rich warm brown is the single biggest gain on the sheet.

Faults I can see and am not hiding:

1. **The bronze spouts are still invisible at ladder distance.** The crop
   proves they are bronze; the overhang still hides them from every angle a
   viewer gets on stream. The Fountain's own canon line says "bronze spouts"
   and on stream you see a gold finial and nothing else. **Colour was never
   going to fix this - it is geometry**, and it is the honest remaining fault
   on tier 3.
2. **t1 lost some internal detail.** Going properly dark is right for a patched
   make-do well, but the scattered broken stones and the windlass now read
   softer against the ground slab. It reads as a dark mess of stones, which is
   the intent, but it is darker than I would choose if the slab were darker too.
3. **The gap is 7 values, not 30.** Real at desk distance - which matters more
   now the hub is the primary interface - and still modest at stream distance.
   I am not claiming more than that.
4. The water arcs read as thin blue rods rather than water. Pre-existing,
   unchanged by this, not raised as new work.

## 4. SCOPE, AND THE TRAP I ARMED AND THEN DISARMED

Only `townbuild.PAL` (21 values, the well/fountain ladder) is converted.
`hallgen`, `inngen` and `barracksgen` are untouched; several of their values
are in the audit's `BY_EYE` set - tuned against a render, therefore already
linear - and converting those would be the same mistake in reverse.

`tools/art/_t3crop.py` builds its CONVERTED arm as `L.srgb(*PAL[3][k])`. Now
that the take has landed, that arm would be converted **twice** - and the sheet
would still render, still pass every gate, still look like a careful
before/after, and be worthless. The script now **refuses to run** against an
already-converted palette rather than leaving that trap armed. Verified: it
refuses.

`townbuildgen.py` shipped a hand-typed `"when_ct": "28 Nov 2026 01:0x CT"`, so
every report it wrote after 01:0x - including this one's rebuild at 17:46 -
carried a stamp that was false by sixteen hours. Both it and `_t3crop.py` now
read the clock.

## 5. GATES

- Ladder rebuild: `verdict GREEN`, errors `[]`, border alpha 0 on every view,
  subject and hero both proved by with/without difference on all four views.
  Silhouettes unchanged to the pixel - this was a colour change and the
  geometry proves it.
- Colourspace audit on the committed floors: **`COLSPACE_AUDIT {"verdict":
  "GREEN", "n": 57, "errors": []}`**, harvested 7+13+16+21+0 = 57 = `n`.
- Red-proof: injecting `hallgen` floor 99 flips it to RED with **that one
  error and no other** - the stale `inngen` false red is gone, and the gate
  still fails when a table goes missing. A floor was never lowered to make a
  report green; `inngen` 16 -> 13 was a hand-counted number corrected to a
  measured one, and `harvested` is published beside `floors` so a reader can
  check that themselves.
- `.glb.import` siblings present for all three wells (the cheapest gate in the
  house; it has bitten twice).

---

## 6. AND THAT CLOSES THE SWEEP ON ALL FIVE MODULES - THERE IS NO SECOND GABLE BOARD

Having taken `townbuild`, I asked the obvious next question off the committed
audit table rather than by starting another conversion: **do `hallgen`,
`inngen` and `barracksgen` need the same treatment?**

**No, and the table says why.** Of their 36 authored colours, **26 are
`BY_EYE`** - tuned against a render, therefore already linear, and converting
them would be the identical mistake in reverse. Only **10 are swatch-class**,
and the only ones that render light enough to carry the gable-board signature
are:

| value | renders as | verdict |
|---|---|---|
| `FLAME` (hallgen, inngen, barracksgen) | sRGB 255,184,82 | **correct - a flame IS bright** |
| `EMBER` (barracksgen) | sRGB 218,129,63 | **correct - so is an ember** |
| `BANNER_TRIM` (hallgen) | sRGB 158,126,51 | **correct - gold trim** |

This is exactly the case the audit's own docstring refuses to put a threshold
on: *"there is no number that separates 'too light' from 'correct' - a flame
IS bright and iron IS dark, and a gate with a guessed cut-off would either
pass the gable board or fail the flame."* The judgement is made here, by a
person reading the table, which is what the report exists for.

**So the fault was concentrated in `townbuild` - the one town module nobody had
ever eye-tuned - and it is now taken.** The other three families were already
corrected the slow way, by looking, over weeks. The colourspace sweep is
CLOSED on all five modules and the next run should not spend an hour
re-opening it.

**What "the remaining tiers" actually means now, measured this run and not
remembered:** all four families already have all three tiers built and
committed, and **all twelve have their `.glb.import` sibling** -
`town_{well,hall,inn,barracks}_t{1,2,3}.glb`. So there is no missing tier
geometry. The untiered town buildings are the pack-derived singles -
`lm_chapel`, `lm_granary`, `lm_sawmill`, `lm_watermill`, `lm_windmill`,
`lm_workshop` and the four `mk_house_*` - and giving those a wear ladder is
the real remaining building work.
