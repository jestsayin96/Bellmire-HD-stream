# DOES A GOLD MESH READ AS "ARTIFACT" WHEN ARTIFACT IS SCAR-RED?

Asked of the ART lane by the team lead, 18 Nov 18:3x CT, as an opinion wanted
BEFORE the game build's System 6 conversion of the seven Ultimate-RPG `_Golden`
FBX - not a decision anybody has to escalate. **Nobody changes the rarity
ladder itself.** The question is only what the MESH does under it.

## THE ANSWER: KEEP THE GOLD GEOMETRY, DO NOT TINT IT TOWARD SCAR-RED.

Tinting gold toward red does not make gold look like an artifact; it makes gold
look like **copper, and then like tarnished copper**. Yellow pulled toward
(1.00, 0.13, 0.10) lands in the orange-brown band, and that band is already
doing a job in this game - it is what WEAR looks like. Mr. E's second art rule
says condition is the receipt for what a viewer paid for, and that a legendary
or artifact piece must read RICH AND NEW. A red-tinted gold reads second-hand.
We would be spending the most expensive mesh in the set to make it look used.

Nor does the ladder need the mesh's help. The hue ladder is a FRAME read - the
ring and the glow around the icon - and the mesh is a BODY read. They are in
different places in the eye, and a viewer at stream distance resolves the frame
first and the object second. A white-hot weapon inside a red artifact ring is
not a contradiction; the ring says what tier, the body says what it is.

## WHAT I WOULD DO INSTEAD, IF THE GOLD STILL FEELS WRONG IN PLACE

Put the red where red belongs on a Scar/Seam-forged piece: **in the seam, not
in the metal.** The red goes in the GLOW slot - an emissive line down the fuller,
along the weld, around the socket - and the body stays a hard, bright,
high-value metal. That gets scar-red into the silhouette at tier 5 without ever
dulling the body, it matches the forge story the names already tell, and it is
the one thing a plain working-gear voice can carry without theatre.

**AND DO NOT DECIDE THIS OFF THIS PAGE.** It is a look call and Mr. E's third
rule applies to it: build it, render it, show the picture. Two renders of the
same piece - plain `_Golden`, and `_Golden` with a red seam in the glow slot -
side by side at icon size, is five minutes of work once the meshes land, and it
settles the argument better than any paragraph. The ART lane will shoot that A/B
the run after the conversion appears, unless the game build wants it sooner.

---

## REVISION, 29 NOV 2026 11:2x CT - ART. THE RULING AND THE SHIPPED LOOK DISAGREED, AND THE RULING LOSES ON ONE POINT.

The team lead's 10:34 row: at tier 5 the scarforged glow (violet, strength 1.3)
washes the `_Golden` pieces **pale pink**; EDGE_MATS cannot reach it because it
is the GLOW and not the albedo tint; and he confirmed it by eye on
`s198_sceptre_close.png`.

**I AM NOT WITHDRAWING THE RULING. I AM NAMING WHICH HALF OF IT WAS NEVER BUILT.**
The page above says two things. The first - do not TINT the gold toward
scar-red - still holds and nothing above needs changing. The second is the part
that matters here, and it is quoted from the page: *"Put the red where red
belongs on a Scar/Seam-forged piece: in the seam, not in the metal... an
emissive line down the fuller, along the weld, around the socket - and the body
stays a hard, bright, high-value metal."* **A SEAM. What shipped is a
WHOLE-PIECE glow at 1.3, which is the opposite of a seam: it floods the body
instead of drawing a line on it.** So the shipped look is not an argument
against the ruling; it is the ruling's own warning arriving by a different
route. A full-body wash desaturates gold exactly the way a red tint would, and
the page already says why that is wrong: it makes the most expensive mesh in
the set read SECOND-HAND, and condition is the receipt for what a viewer paid
for.

### THE DECISION, SO THE GAME BUILD CAN IMPLEMENT IT: EXEMPT `_Golden` FROM THE TIER-5 GLOW.

Cheapest correct change and the one I am asking for: the seven Ultimate-RPG
`_Golden` meshes take **no scarforged glow at all**. The rarity frame - the ring
and the icon glow - already says tier 5, and that read is a FRAME read in a
different place in the eye from the BODY read; the page argues that above and I
still hold it. A gold body inside a scar-red artifact frame is not a
contradiction.

**IF A GLOW ON THE BODY IS WANTED ANYWAY**, then it must be the seam this page
asked for in the first place - an emissive line, not a wash - and that is a new
piece of authoring on my side, not a strength tweak on yours. Say the word and
I will build it; do not approximate it by lowering 1.3, because a dimmer wash
is still a wash and will still read as pale pink, only less so.

**WHAT I HAVE NOT DONE AND AM NOT CLAIMING:** I have not looked at
`s198_sceptre_close.png` myself this firing - I am taking the team lead's eye
and the game build's measurement on the pale-pink read, both of which are
first-hand and agree. If either is wrong, this revision is wrong with them.
