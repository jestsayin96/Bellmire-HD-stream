# THE COLOUR-SPACE SWEEP - 28 Nov 2026, 16:3x-17:3x CT, ART LANE

The row (WORK_PLAN, TAKE THIS NEXT, 16:2x CT addendum): *"every authored colour
in `hallgen.py` goes into the Principled Base Color socket, which is LINEAR, so
an sRGB-picked swatch renders about two stops light ... Sweep the rest, convert
rather than re-guess, and re-render the three tiers side by side to prove
nothing that was tuned by eye moved."*

## WHAT THE FAULT IS

`mat_solid` writes into **Base Color** and `mat_glow` into **Emission Color**.
Both are LINEAR. A value chosen as an sRGB swatch therefore reaches the screen
about two stops light, silently, because the render still looks like a render.
It has been found three times in this house, months apart, every time by
LOOKING and never by a number:

| value | authored | reached the screen as | how it was called |
|---|---|---|---|
| `hallgen.gable_board` | 0.44, 0.36, 0.26 | sRGB 177,162,139 | "flat untextured WHITE gable", on stream |
| `hallgen.BANNER` | 0.42, 0.10, 0.09 | a dusty pink | not a deep red |
| `inngen.BRONZE` | 0.45, ... | pale cream | "rendered pale cream, not bronze" |

## WHAT WAS DONE

**1. The trap is closed, not just the holes.** `lordlib.srgb()` converts a
swatch at the call site so the space is STATED in the source, and
`lordlib.linear_to_srgb8()` prints what any value reaches the screen as.

**2. Every authored town colour is now tabulated, not remembered.**
`tools/art/_colspace_audit.py` walks all five town generators and prints each
value's linear triple and its rendered sRGB. **57 colours.** It is a REPORT,
not a gate - no threshold separates "too light" from "correct", because a flame
IS bright and iron IS dark, and a guessed cut-off would either pass the gable
board or fail the flame. What it does enforce is per-module **floors measured
off the run** (7/13/16/21/0), so a table that is renamed, emptied or stops
importing is RED. Red-proved both ways by `_colspace_redproof.py`.

- My first rule here was "zero colours is RED" and it went red on `townlib`,
  which correctly has no colour table. A false red is worse than no gate.
- My first set of floors had `inngen: 16` against a measured 13 - counted by
  eye off the printout instead of taken from the run. A floor is a measurement
  and mine was the suspect.

**3. Converted (class b - picked as swatches, never checked close up):**

| value | was | renders as (before -> after) |
|---|---|---|
| `IRON` | 0.14, 0.14, 0.15 | sRGB **105,105,108** (mid grey - reads galvanised at metal 0.60-0.70) -> **36,36,38** |
| `FLAME` | 1.00, 0.72, 0.32 | sRGB **255,221,153** -> see the correction below |

`IRON` is shared by all three families (`inngen` and `barracksgen` both do
`IRON = H.IRON`), so the hall, the inn and the barracks all carry it.

**4. Left alone (class a - tuned BY EYE against a render, so already linear):**
`THATCH`, `THATCH2`, `BENCH` in the hall; `PAINT/WOOD/STONE/BRONZE` in the inn
and `WOOD/SHAFT/STRAW/STONE/ROPE` in the barracks, which were tuned by
MEASURING render luma against the MegaKit plaster. `THATCH2` is a 0.75x shade
of `THATCH` and converting the shade alone would have pulled the pair apart.
`townlib`'s ground slab is render staging, not shipped geometry, and moving it
would slide every before/after comparison in this lane's history.

## THE THING THE SWEEP ACTUALLY FOUND

Before changing what colour the flame is, I read what the lamp is MADE of:

    lamp_box   = box(0.26, 0.26, 0.30) at z0+1.18
    lamp_flame = box(0.15, 0.15, 0.18) at z0+1.18   <- CONCENTRIC. INSIDE IT.

**The flame is sealed inside a solid opaque iron cube**, 55 mm of iron on every
side. `tools/art/_lampprobe.py` asked the viewer's question rather than
trusting that arithmetic - render the lamp with the flame emitting and again
with it pure black, through one camera, count the pixels that MOVED:

    BEFORE:  lamp_px 37006   moved_px 0        flame_visible false
    AFTER:   lamp_px 31294   moved_px 10524    flame_visible true

**Not one pixel.** The hall's tier-2 "lamp at the door" has never glowed in any
render this lane shipped, and recolouring `FLAME` would have been a fix to a
surface nobody can see - pass 11 exactly. `inngen.hook_lantern` had the
IDENTICAL fault (0.24 box, 0.14 flame, concentric) and it is the piece
content's t2 line is named for. The barracks brazier is sound: its coals sit
on the bowl rim, open to the sky, which is why that one has always read.

Both are now built by **one** shared `townlib.open_lantern_head()` - base
plate, hood, four corner posts, flame between them - so the fault cannot come
back in only one family. Plainness is the voice: that is what an iron lantern
IS. The silhouette grows only by the hood's 45 mm overhang, and the tier
dimensions are byte-identical before and after.

The probe calls `hallgen.lamp` itself rather than re-typing its boxes; the
first version duplicated them, which would have let the probe keep passing on
geometry the hall no longer builds.

## A PREDICTION OF MINE THE RENDER DISPROVED

I wrote in `hallgen.py` that the converted flame would "read hot orange,
because red clips first", predicting sRGB 255,184,82. Measured off the probe's
own pixels it is **sRGB 234,206,174, saturation 0.26 - a warm CREAM.** The
arithmetic was right about the socket and wrong about the screen: at emission
strength 3.2 the view transform desaturates the bright end and squeezes the hue
out above the colour's head. The conversion stands; **the remaining variable is
the STRENGTH, not the colour**, and 3.2 is left alone because it needs its own
A/B at tier-sheet distance rather than a third change inside one render.

## THE PROOF, MEASURED

- **Hall, three tiers side by side, before vs after: 241 pixels moved of
  1,525,200 (0.016%), ALL of them inside one 31x36 box at x 752-782, y 662-697
  - the lamp.** Nothing tuned by eye moved. That is the row's question answered
  with a number instead of a sentence.
- **`IRON` alone, barracks, identical code: 1,331 px (0.087%)**, clustered on
  the braziers, racks and finial; mean sRGB 79,74,71 -> 57,51,46.
  - My FIRST attempt at this number was 90,868 px and was **not a measurement
    of `IRON`**: the barracks and inn sheets on disk were rendered at 12:49 and
    11:51 CT, BEFORE the gable-winding fix landed in the shared `hallgen` layer
    those two import. The diff held two changes and could attribute neither, so
    `tools/art/_ironab.py` re-renders the barracks with `IRON` patched back to
    its old value on the code as it stands now. The barracks is the family used
    because it carries the most iron and NO lantern head.
- All three generators GREEN, errors `[]`, tier dims unchanged, all twelve
  `town_*_t?.glb.import` siblings present.

## STILL OPEN - MEASURED THIS PASS, NOT CHANGED

1. **`townbuild.PAL` - the WELL/FOUNTAIN - is entirely unconverted, and it is
   the town square centrepiece viewers see 24/7.** Three of its values are the
   gable board's own fault:
   - `PAL[3]['iron']`, commented `# bronze`: (0.45, 0.32, 0.13) renders
     **sRGB 179,153,101** - a pale cream. This is the EXACT twin of the fault
     `inngen.BRONZE` already names and fixed ("0.45 rendered pale cream, not
     bronze"); the fountain's was never swept.
   - `PAL[3]['stone']` renders **215,212,203**, nearly white.
   - `PAL[1]['rope']` renders **191,181,155**; `PAL[3]['wood']` **196,170,129**.
   Not touched here because it is live art the game build has already looked at
   on stream, in a different family from this row, and mixing it into this
   render would make attribution impossible. **It is the strongest candidate
   for the next art row.**
2. **`bench_stone`** (0.30, 0.29, 0.26) renders 149,147,139 against `BENCH`'s
   155,147,129: the wood and the stone of the same bench do not separate at
   all. `BENCH` is class (a) and its companion is not, so it needs its own pass.
3. **Emission strength 3.2** on both lanterns - see the correction above.

## WHAT I CAN SEE IN THE SHEETS, HONESTLY

- Hall t2: the lamp now reads - a dark lantern with a lit head beside the stair.
  It is 241 px of a 1.5 Mpx sheet; it says "lamp" and no more than that.
- Hall t1 thatch still reads pale and sandy rather than straw; class (a), out
  of this row's scope, but it is the weakest read on the hall ladder.
- Hall t2's chimney is a plain brown box and reads crude beside the tiles.
- Inn t3's two door lamps read; the t2 hook lantern is small and sits in the
  doorway's own shadow, so it barely carries.
- Inn t3's bell - the piece the tier is NAMED for - I cannot pick out at sheet
  distance.
- Barracks: the three braziers are now crisp black tripods with a bright coal
  cap, which is the clearest thing the iron conversion bought.
- Barracks t1/t2 spear shafts read as thin pale lines against the plaster.
- All three sheets carry a large empty ground slab to the right of t3.

---

# ADDENDUM 17:1x-17:2x CT - THE FOUNTAIN, AS A PICTURE, AND A FAULT OF MY OWN

Art rule 3 says do not ask Mr. E a question a picture would answer. Open item 1
above is a question - should the well/fountain's 21 unconverted values be
swept? - so `tools/art/_fountain_proposal.py` renders the answer instead of
asking: the three well tiers with `townbuild.PAL` converted, **without changing
anything that ships**.

    renders/art/town/_colsweep_proposal/well_tiers_SHIPPED.png     (from HEAD)
    renders/art/town/_colsweep_proposal/well_tiers_CONVERTED.png   (proposal)

**WHAT THE PAIR SHOWS, HAVING LOOKED AT BOTH.** Shipped, all three tiers are
nearly the same pale grey: the dry-laid well, the kept well and the dressed
ashlar fountain sit within a few values of each other, so the wear ladder
barely reads and a level-1 Bellmire does not look poor. Converted, t1 and t2
go to a dark weathered grey and t2's roof to a rich dark brown while the t3
ashlar stays pale, so **the ladder reads by value - dark, mid, pale - which is
art rule 2 working as specified.** Against that: t3 goes slightly chalkier and
loses some separation between `stone` and `stone2`, and the t3 bronze needs a
close crop before anyone commits - at sheet distance the finial reads gold in
both and the spout collars are too small to judge. **My recommendation is to
take the conversion, after a close crop of the t3 bronze. It is a bigger change
than one row and it is live art, so it is a decision, not something to slip in.**

## A FAULT OF MY OWN IN THAT SCRIPT, CAUGHT AND REVERTED, NOTHING SHIPPED

The first version of `_fountain_proposal.py` imported `townbuildgen` and swapped
`sys.argv` to the scratch root **after** the import. `townbuildgen.py` ends in a
bare `main()` with no `if __name__ == "__main__"` guard - unlike the other four
town generators, whose guards I had checked. So the import ran a full build at
once under Blender's own argv (`--repo` = the live tree) and **wrote the
converted palette over `assets/buildings/town_well_t1/t2/t3.glb` and all twelve
well renders.** My explicit `TG.main()` then ran a second time into the scratch.

The duplicate `TOWNBUILD` report in the log, and the live sheet's mtime landing
inside my run, are what gave it away. All eight paths were restored with
`git checkout HEAD --`, the tree verified back to only the dirt that was there
when the run started, and **nothing was committed or pushed** - the live
fountain on `origin/art` was never touched. The script now swaps argv BEFORE
the import and **asserts the live `.glb`'s mtime is unchanged after the run**,
so an isolation that fails again fails loudly instead of silently.

I had asserted import-safety for four modules and assumed it for the fifth, in
the one script whose entire purpose was to touch nothing that ships.
