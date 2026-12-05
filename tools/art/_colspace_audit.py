"""_colspace_audit - WHAT DOES EVERY AUTHORED TOWN COLOUR REACH THE SCREEN AS?

  blender -b -noaudio -P tools/art/_colspace_audit.py -- --repo <repo>

28 Nov 2026, ~16:5x CT. Art lane. The 16:2x row: "every authored colour in
`hallgen.py` goes into the Principled Base Color socket, which is LINEAR, so
an sRGB-picked swatch renders about two stops light ... Sweep the rest,
convert rather than re-guess."

*** THIS EXISTS BECAUSE PATCHING THE VALUES DOES NOT CLOSE THE FAULT CLASS. ***
Three authored colours in this house have now been found wrong in exactly the
same way - `gable_board` (rendered sRGB 177,162,139 and read on stream as a
flat untextured WHITE gable), `BANNER` (a dusty pink, not a deep red) and
`inngen.BRONZE` ("0.45 rendered pale cream, not bronze"). Every one of them was
found BY LOOKING, months of authoring apart, and each fix left the trap armed
for the next value. This prints the table instead: for every module-level
authored colour in the five town generators, the linear value as written and
**what it reaches the screen as in sRGB 0-255**, so the question "is that the
colour you meant?" can be asked of a number before anybody has to see it on
stream.

IT IS A REPORT AND NOT A GATE, AND IT SAYS SO.
There is no threshold here, because there is no number that separates "too
light" from "correct" - a flame IS bright and iron IS dark, and a gate with a
guessed cut-off would either pass the gable board or fail the flame. The
judgement stays with the person reading the table. What the script DOES
enforce is the one thing it can: **RED ON EMPTY.** A run that finds zero
colours - a renamed table, a module that stopped importing, a filter that
quietly matched nothing - is RED, never a clean sheet. That is the fault this
lane shipped at System 1 and at pass 11 and it is not shipping it again.
"""
import argparse, json, os, sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import lordlib as L

# Which values were tuned BY EYE against a render. Those are ALREADY linear -
# they are whatever made the picture right - so a high rendered sRGB is not a
# fault for them and the table must not invite anybody to "fix" one.
BY_EYE = {
    ("hallgen", "THATCH"), ("hallgen", "THATCH2"), ("hallgen", "BENCH"),
    ("inngen", "PAINT"), ("inngen", "WOOD"), ("inngen", "STONE"),
    ("inngen", "BRONZE"),
    ("barracksgen", "WOOD"), ("barracksgen", "SHAFT"),
    ("barracksgen", "STRAW"), ("barracksgen", "STONE"),
    ("barracksgen", "ROPE"),
}
# *** FLOORS, NOT "NON-EMPTY" - AND MY FIRST VERSION OF THIS WAS A LIAR. ***
# I wrote the rule as "a module that harvests ZERO colours is RED", ran it, and
# it went RED on `townlib` - correctly finding nothing, because townlib has no
# colour TABLE at all: its one authored colour is the inline `gnd` literal
# inside `ground_plane`. A red on a module with nothing to find is a false red,
# and a false red is worse than no gate, because it is the thing that teaches
# everybody to stop reading the verdict.
# So the floor is MEASURED, per module, at the 16:5x CT run that first produced
# a full table, and the test is `>=`. Adding a colour can never trip it;
# a table that is RENAMED, emptied or stops importing - the fault the rule
# exists for - still does. The total being zero is red whatever the floors say.
# *** AND THE FIRST SET OF FLOORS I WROTE HERE CONTAINED A WRONG NUMBER OF
# MY OWN - inngen 16 against a measured 13 - SO THE GATE WENT RED ON A FILE
# WITH NOTHING WRONG WITH IT, ON ITS SECOND RUN. *** I had counted inngen's
# rows off the printed table by eye instead of taking the count the script
# itself reports. These five numbers are now READ OFF THE RUN
# (7 + 13 + 16 + 21 + 0 = 57 = the `n` the audit prints), not counted by hand.
# A floor is a measurement like any other and mine was the suspect.
MODULES = {"hallgen": 7, "inngen": 13, "barracksgen": 16,
           "townbuild": 21, "townlib": 0}
# townlib's 0 IS DECLARED AND IS NOT AN OVERSIGHT: `ground_plane`'s
# (0.21, 0.20, 0.18) is RENDER STAGING - the slab the contact sheet stands the
# building on - and is not in any shipped `.glb`. It renders at sRGB 126,124,118
# and is deliberately left alone: converting the backdrop would move every
# before/after comparison in this lane's history out from under its own sheets.


def _is_rgb(v):
    return (isinstance(v, (tuple, list)) and len(v) in (3, 4)
            and all(isinstance(c, (int, float)) and not isinstance(c, bool)
                    and 0.0 <= float(c) <= 1.0 for c in v))


def harvest(modname):
    """Every module-level 3-tuple, and every 3-tuple one dict deep (the per-tier
    palettes are `{1: {...}, 2: {...}}`, two deep)."""
    mod = __import__(modname)
    found = []

    def walk(name, val, depth=0):
        if _is_rgb(val):
            found.append((name, tuple(round(float(c), 6) for c in val[:3])))
        elif isinstance(val, dict) and depth < 2:
            for k, v in val.items():
                walk("%s[%r]" % (name, k), v, depth + 1)

    for nm in dir(mod):
        if nm.startswith("_") or not nm.isupper():
            continue
        walk(nm, getattr(mod, nm))
    return found


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--repo", required=True)
    a = ap.parse_args(sys.argv[sys.argv.index("--") + 1:]
                      if "--" in sys.argv else [])
    rows, errs, harvested = [], [], {}
    for m, floor in sorted(MODULES.items()):
        try:
            got = harvest(m)
        except Exception as e:                      # a module that stopped
            errs.append("%s: %s" % (m, e))         # importing is RED, not empty
            harvested[m] = None
            continue
        harvested[m] = len(got)
        if len(got) < floor:
            errs.append("%s: harvested %d colours, floor is %d - a table has "
                        "been renamed, emptied or moved" % (m, len(got), floor))
        for name, rgb in got:
            base = name.split("[")[0]
            rows.append({"module": m, "name": name,
                         "linear": list(rgb),
                         "renders_srgb8": list(L.linear_to_srgb8(rgb)),
                         "class": "by_eye" if (m, base) in BY_EYE else "swatch"})

    # *** RED ON EMPTY. A metric computed over nothing reads green and means
    # nothing - the exact fault this lane red-proved on itself at System 1. ***
    verdict = "RED" if (errs or not rows) else "GREEN"   # total 0 is red too
    # *** THE TEAM LEAD'S 16:58 ROW ASKS THE RIGHT QUESTION OF ME - "do not
    # lower a floor to make the report green" - SO THE REPORT ANSWERS IT
    # ITSELF RATHER THAN LEAVING IT ON MY WORD. *** I did lower one, inngen
    # 16 -> 13, because 16 was never a measurement: I counted it by eye off
    # the printout. `harvested` beside `floors` shows what each module
    # actually yields, and their sum equals `n`, so a reader can see in one
    # glance that no table went missing. It is printed, NOT asserted: floors
    # are a `>=` test on purpose, and adding a colour must never be a failure.
    out = {"verdict": verdict, "errors": errs, "n": len(rows),
           "floors": MODULES, "harvested": harvested,
           "sum_floors": sum(MODULES.values()),
           "note": "REPORT, NOT A GATE - no threshold exists that passes a "
                   "flame and fails the gable board. by_eye values are already "
                   "linear and a high sRGB is not a fault for them.",
           "rows": sorted(rows, key=lambda r: (r["module"], r["name"]))}
    root = os.path.join(a.repo, "renders", "art", "town")
    os.makedirs(root, exist_ok=True)
    with open(os.path.join(root, "_colourspace_audit.json"), "w") as f:
        json.dump(out, f, indent=1)
    for r in out["rows"]:
        print("  %-13s %-26s %-28s -> sRGB %-16s %s"
              % (r["module"], r["name"], str(tuple(r["linear"])),
                 str(tuple(r["renders_srgb8"])), r["class"]))
    print("COLSPACE_AUDIT " + json.dumps({"verdict": verdict, "n": len(rows),
                                          "errors": errs}))


if __name__ == "__main__":
    main()
