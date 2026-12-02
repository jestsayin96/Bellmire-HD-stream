# The tier-5 artifact staff - the fit proof, and every fault I can see

Art lane, 29 Nov 2026, ~08:3x-09:0x CT. Mesh `assets/gear/artifact/staff_golden.glb`.
Sheet I actually looked at: `renders/art/staff/_carries_contact_sheet.png`
(3 carries x front/side/back, composited over mid grey because the renders are
RGBA and a transparent PNG on a dark page hides exactly the dark gold this
piece is made of - I would have been judging a picture the viewer never sees).

## 1. THE BEFORE PICTURE, AND IT IS THE FINDING OF THE RUN

`gearcarry.carry()` read the engine off `origin/main:scripts/gear.gd`, not off
this worktree, and reported for `res://assets/gear/artifact/staff_golden.glb`:

    held_rot_deg [0, 0, 0]   held_rot_arm "default"  (arm 4 of 4, i.e. fell through)
    hand_scale   0.6         arm "begins 'res://assets/gear/artifact/'"

`held_rot` has **no arm for `ART + "staff_"`**, so it returns `Vector3.ZERO`.
The measured consequence, and then the picture:

| carry | held_rot | reach above fist | tip z | clip | clip % |
|---|---|---|---|---|---|
| `engine_fallback` | [0,0,0] | **0.086** | 0.727 | 0 | 0.0 |
| `up_roll00` | [0,0,90] | 1.072 | 1.712 | 102 | 8.8 |
| `up_roll15` | **[0,15,90]** | 1.054 | 1.695 | 11 | **0.9** |

**I looked at row 1 and it is worse than its numbers read.** The staff lies
dead horizontal and sticks straight out of the fist like a lance - far out to
the LEFT in the front view, far out to the RIGHT in the back view, and in the
side view it is almost entirely hidden behind the body with only the blue head
poking past the belt. Note that `engine_fallback` has **clip 0** and passes
every hard gate. **A clip count of zero is what a weapon pointing into empty
air looks like.** That is the trap in this table and I am writing it down: the
cleanest row is the unusable one.

Clip is judged against the controls in `_scale_sweep.json`, not against zero:
the SHIPPED `staff_rare` clips **22.7%** and `staff_B` **5.8%**. So `up_roll00`
at 8.8% is between the two shipped staves, and `up_roll15` at 0.9% is better
than both.

## 2. WHAT I CHOSE AND WHY

**`up_roll15` - held_rot (0, 15, 90).** The 15 degrees tilts the shaft out of
the body so the head clears the silhouette, which is visible in all three
views and is also why clip falls 8.8% -> 0.9%. The moved-pixel counts (the
viewer's test - with and against without, through one camera, renderer does
the depth) are balanced across views at 2412 / 2039 / 2174, where `up_roll00`
collapses to **848 on the back** - and that number is a picture: at roll 0 the
shaft hides behind the body from behind, with only a sliver of gold showing.

(0,0,90) is not a new idea - it is the arm `DUN + "staff_"`, the golden bow and
the golden dagger already use. The 15 is the only new number and it is the one
the pictures and the clip control both pick.

## 3. EVERY FAULT I CAN SEE IN THE ONE I AM RECOMMENDING

Looking at `up_roll15`, not at its numbers:

1. **The head is small.** The blue stone reads at roughly 30-40 px in these
   frames. It is legible and it is radial so no angle hides it, but it is not
   a big legendary statement at stream distance. This is the honest cost of
   taking a pack staff built for a 2019 wizard rather than for this tier.
2. **The gold shaft reads tan, not gold.** Against grey armour it is visible
   but understated - closer to a wheat-coloured stick than to treasure. The
   material values are the shipped sceptre's, so it is consistent with the
   family; whether the family itself is bright enough at tier 5 is a separate
   question and not one I am closing here.
3. **The staff does not tower.** tip_z 1.695 on a 2.45 m hero, so the head
   sits about level with the top of the helmet rather than above it. A classic
   staff silhouette would clear the head. Lengthening it means re-deriving
   against `hand_scale` 0.6, which is the game build's constant, so I have not
   forced it.
4. **Side view crowds the face.** The head sits directly in front of the
   knight's chin/cheek. It does not clip (0.9%) but it is busy there.
5. **Back view, lower shaft is partly occluded by the red cape edge.**
6. **THE GRIP MATERIAL IS 100% INVISIBLE.** 40 faces of dark leather, entirely
   inside the fist, in all three views. My generator asserts the bucket is
   non-empty - and **non-empty is not the same as visible**. That is the
   `mask_of` lesson from pass 11 in a new coat: a count of faces answers how
   MANY, never whether a thing can be SEEN. On screen this piece is two-tone,
   not three, and the ASSET_SOURCES entry should be read with that in mind.

## 4. WHAT THIS PROOF DOES **NOT** COVER - owed, not claimed

- **I did not render the Skeleton_Staff it replaces side by side with it.** I
  measured it (2.1018 long, 1519 tris, material `skeleton`) but I did not
  picture it. So "the viewer plainly gets something that is not second-hand"
  is argued from the source material being an enemy asset, **not proven by a
  comparison image**. That comparison is the first thing the next art firing
  should do, and it is cheap - the carry harness needs a `--model` argument.
- Gates that DID run and are clean on all three carries: blanks `[]`,
  blind_views `[]`, frame_clipped `[]`, ground 0, and the checks ran over
  **1159 of 1268 vertices** - non-zero, so RED ON EMPTY is satisfied and none
  of these is a metric computed over nothing.
- **What the gate cannot see:** it cannot tell whether the piece is handsome,
  and it cannot tell whether the head reads at the real stream camera. These
  frames are the fit camera, not the broadcast one.
