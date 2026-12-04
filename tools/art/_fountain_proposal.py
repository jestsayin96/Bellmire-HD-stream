"""_fountain_proposal - WHAT THE WELL LADDER LOOKS LIKE WITH ITS PALETTE
CONVERTED. A PICTURE, NOT A CHANGE.

  blender -b -noaudio -P tools/art/_fountain_proposal.py -- --repo <repo>

28 Nov 2026, ~17:1x CT. Art lane, out of the colour-space sweep.

`townbuild.PAL` - the well/fountain, the town square's centrepiece and the
thing viewers see on stream 24/7 - is the one town palette that was never
swept. All 21 of its values go into the LINEAR Base Color socket as though
they were sRGB swatches, and three of them are the gable board's own fault:

    PAL[3]['iron']   (0.45,0.32,0.13)  # bronze  -> reaches the screen as
                                          sRGB 179,153,101, a PALE CREAM.
    PAL[3]['stone']  (0.68,0.66,0.60)  -> sRGB 215,212,203, nearly white.
    PAL[1]['rope']   (0.52,0.46,0.33)  -> sRGB 191,181,155.

The bronze one is not a new discovery, it is a TWIN: `inngen.BRONZE` already
carries the comment "0.45 rendered pale cream, not bronze" and was fixed there
months of runs ago. The same 0.45, the same slot, the same symptom, never
swept here.

*** THIS SCRIPT CHANGES NOTHING THAT SHIPS. *** It runs `townbuildgen` against
a SCRATCH repo root, so the converted `.glb`s and the sheet land in
`renders/art/town/_colsweep_proposal/` and the live `assets/buildings/
town_well_t?.glb` are not touched. The fountain is art the game build has
already looked at on stream; a 21-value repaint of it is a decision that
should be made from a picture, which is art rule 3, and not slipped into a
render whose subject was the hall's lamp.
"""
import argparse, os, shutil, sys, json

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lordlib as L
import townbuild as TB

NEVER = ()          # nothing in PAL was tuned by eye - no comment claims it


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:]
                      if "--" in sys.argv else [])
    root = os.path.join(a.repo, "renders", "art", "town", "_colsweep_proposal")
    scratch = os.path.join(root, "_scratchrepo")
    os.makedirs(scratch, exist_ok=True)

    before = {}
    n = 0
    for tier, slots in TB.PAL.items():
        for slot, rgb in list(slots.items()):
            before["%s.%s" % (tier, slot)] = {
                "linear": list(rgb), "renders": list(L.linear_to_srgb8(rgb))}
            slots[slot] = L.srgb(*rgb)
            n += 1
    # RED ON EMPTY: a patch loop that matched nothing would render the
    # SHIPPED colours and the sheet would look like a proposal.
    assert n == 21, "patched %d values, expected 21 - PAL has changed shape" % n
    assert TB.PAL[3]['iron'] != tuple(before["3.iron"]["linear"]), \
        "PAL[3]['iron'] did not actually change"

    # *** THE ARGV SWAP MUST HAPPEN BEFORE THE IMPORT, AND THE FIRST VERSION
    # *** OF THIS SCRIPT DID IT AFTER - WHICH OVERWROTE THE SHIPPED FOUNTAIN.
    # `townbuildgen.py` ends in a BARE `main()` with no `if __name__` guard,
    # unlike the other four town generators, which I had checked. Importing it
    # therefore ran a full build immediately, under the argv Blender was
    # started with - `--repo <the live tree>` - and wrote the converted palette
    # straight over `assets/buildings/town_well_t1/t2/t3.glb` and all twelve
    # well renders. My own `TG.main()` then ran a SECOND time into the scratch,
    # which is why the log printed the TOWNBUILD report twice: that duplicate
    # is what gave it away, together with the live sheet's mtime. Nothing was
    # committed or pushed; the eight paths were restored from HEAD and the tree
    # verified clean. I had asserted import-safety for four modules and assumed
    # it for the fifth, in the one script whose whole purpose was to touch
    # nothing that ships.
    sys.argv = [sys.argv[0], "--", "--repo", scratch]
    import townbuildgen as TG
    live = os.path.join(a.repo, "assets", "buildings", "town_well_t1.glb")
    before_mtime = os.path.getmtime(live)
    TG.main()
    # AND THE SCRIPT NOW CHECKS RATHER THAN TRUSTING ITS OWN ISOLATION.
    assert os.path.getmtime(live) == before_mtime, (
        "the SHIPPED %s was written by this run - isolation failed, restore "
        "it with `git checkout HEAD -- assets/buildings renders/art/town`"
        % live)

    src = os.path.join(scratch, "renders", "art", "town",
                       "_tiers_side_by_side.png")
    dst = os.path.join(root, "well_tiers_CONVERTED.png")
    shutil.copy2(src, dst)
    after = {k: {"linear": [round(c, 6) for c in TB.PAL[int(k.split(".")[0])][k.split(".")[1]]],
                 "renders": list(L.linear_to_srgb8(TB.PAL[int(k.split(".")[0])][k.split(".")[1]]))}
             for k in before}
    with open(os.path.join(root, "_proposal.json"), "w") as f:
        json.dump({"n_patched": n, "before": before, "after": after,
                   "sheet": dst, "note": "PROPOSAL ONLY - nothing shipped "
                   "was rebuilt; the live town_well_t?.glb are untouched."},
                  f, indent=1)
    print("FOUNTAIN_PROPOSAL " + json.dumps({"n": n, "sheet": dst}))


if __name__ == "__main__":
    main()
