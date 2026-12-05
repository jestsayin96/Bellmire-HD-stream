"""_ironab - THE IRON CONVERSION, MEASURED ALONE, ON IDENTICAL CODE.

  blender -b -noaudio -P tools/art/_ironab.py -- --repo <repo>

28 Nov 2026, ~17:1x CT. Art lane.

*** WHY THIS EXISTS: MY FIRST ATTEMPT TO MEASURE `IRON` WAS NOT A MEASUREMENT
*** OF `IRON`. I diffed the barracks and inn tier sheets against the copies on
disk and got 90,868 and 52,640 moved pixels spread over the WHOLE frame, which
is far more than four iron props can account for. The cause is that those
sheets were rendered at 12:49 and 11:51 CT, BEFORE the gable-winding fix landed
in `hallgen`'s shared pack layer at ~15:3x - and `inngen` and `barracksgen`
import that layer. So the diff contained two changes and could attribute
neither. A number I cannot attribute is not evidence, and reporting it as the
iron figure would have been exactly the kind of borrowed measurement this lane
keeps catching.

This runs the barracks TWICE on the code as it stands now, changing one thing:
`hallgen.IRON` is set back to its pre-sweep (0.14, 0.14, 0.15) before
`barracksgen` is imported, so the module picks up the old value through its
own `IRON = H.IRON`. The barracks is the family chosen because it carries the
most iron - rack hooks, brazier bowl and legs, flag finial - and NO lantern
head, so nothing else this pass touched can leak into the number.
"""
import argparse, json, os, shutil, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import hallgen as H

OLD_IRON = (0.14, 0.14, 0.15)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", default=H.W5)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:]
                      if "--" in sys.argv else [])
    assert tuple(round(c, 6) for c in H.IRON) != OLD_IRON, \
        "hallgen.IRON is already the old value - this A/B would compare a " \
        "thing with itself and report 0 moved, which reads like a pass"
    H.IRON = OLD_IRON
    import barracksgen as B
    assert B.IRON == OLD_IRON, "barracksgen did not pick up the patched IRON"
    sys.argv = [sys.argv[0], "--", "--repo", a.repo]
    B.main()
    src = os.path.join(a.repo, "renders", "art", "town", "barracks",
                       "_tiers_side_by_side.png")
    dst = os.path.join(a.repo, "renders", "art", "town", "_colsweep_before",
                       "barracks_tiers_OLDIRON.png")
    os.makedirs(os.path.dirname(dst), exist_ok=True)
    shutil.copy2(src, dst)
    print("IRONAB " + json.dumps({"wrote": dst, "iron_used": list(B.IRON)}))


if __name__ == "__main__":
    main()
