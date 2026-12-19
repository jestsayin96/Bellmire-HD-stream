#!/bin/sh
# run a capture-harness script with its own log. usage: sh tools/_run3.sh <script.gd> <name>
S="C:/hd adventure/jests_test_userdata/cap_$2"
rm -rf "$S"; mkdir -p "$S"; cp "$1" "$S/010.gd"
export JESTS_NO_PERSIST=1 JESTS_CAP="$S"
timeout 590 sh tools/test_run.sh > "$S/out.log" 2>&1
echo "log: $S/out.log  exit=$?"
