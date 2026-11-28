"""Red-proof for `_colspace_audit`: raise hallgen's floor above the truth
and the verdict MUST flip to RED. Asks the question the prompt demands of
every gate - what does a PASS look like if the subject is absent? - and
answers it by making the subject absent.
"""
import os, sys, json
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import _colspace_audit as A
A.MODULES = dict(A.MODULES); A.MODULES['hallgen'] = 99
A.main()
