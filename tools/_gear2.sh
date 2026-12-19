#!/bin/sh
S="C:/hd adventure/jests_test_userdata/cap_gear"
rm -rf "$S"; mkdir -p "$S"; cp tools/_gear2.gd "$S/010.gd"
export JESTS_NO_PERSIST=1 JESTS_CAP="$S"
timeout 400 sh tools/test_run.sh > "$S/out.log" 2>&1
grep -E "SCRIPT ERROR|at: GDScript" "$S/out.log" | head
