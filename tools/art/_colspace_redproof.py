"""Red-proof for `_colspace_audit`: raise hallgen's floor above the truth and
the verdict MUST flip to RED. Asks the question the prompt demands of every
gate - what does a PASS look like if the subject is absent? - by making the
subject absent.

*** IT WRITES TO ITS OWN ROOT. *** The first version called `A.main()` with
the real repo, so the proof run's RED report OVERWROTE the audit's own
`_colourspace_audit.json` - and the file committed to the branch then said RED
with a floor of 99 in it, which is a false alarm aimed squarely at whoever
reads the report next. A proof that the gate can fail must not leave the
failure lying where the real verdict goes.
"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _colspace_audit as A

repo = sys.argv[sys.argv.index("--repo") + 1] if "--repo" in sys.argv else A.__file__
out = os.path.join(repo, "renders", "art", "town", "_colsweep_redproof")
os.makedirs(out, exist_ok=True)
A.MODULES = dict(A.MODULES)
A.MODULES["hallgen"] = 99
sys.argv = [sys.argv[0], "--", "--repo", out]   # <- its own root, not the real one
A.main()
