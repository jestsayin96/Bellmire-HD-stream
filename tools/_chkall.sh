# compile-check the named scripts: sh tools/_chkall.sh a.gd b.gd
for f in "$@"; do CHK=res://scripts/$f JESTS_NO_PERSIST=1 timeout 150 sh tools/test_run.sh --headless --script res://tools/_chk.gd 2>&1 | grep -E "CHK|Parse|SCRIPT"; done
