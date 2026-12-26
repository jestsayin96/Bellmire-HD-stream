#!/bin/sh
# sh tools/_cap.sh script.gd name [godot args] : run one capture script, log in cap_<name>/out.log
C="C:/hd adventure/jests_test_userdata/cap_$2"; rm -rf "$C"; mkdir -p "$C"; cp "$1" "$C/010.gd"; shift 2
export JESTS_NO_PERSIST=1 JESTS_CAP="$C"
timeout ${CAP_T:-200} sh tools/test_run.sh "$@" > "$C/out.log" 2>&1
echo "exit=$? script_errors=$(grep -c 'SCRIPT ERROR' "$C/out.log")"
