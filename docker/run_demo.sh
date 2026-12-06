#!/bin/bash
# Headless RVG demo: C++ planner (mainRVGConfigRun) on bundled configs + Python bindings.
# Env: RVG_THREADS (default 3), RVG_RES (default 36), RVG_CONFIGS (default "EasyDemo HardDemo env3").
set -u
OUT=/out; mkdir -p $OUT
THREADS=${RVG_THREADS:-3}
RES=${RVG_RES:-36}
CONFIGS=${RVG_CONFIGS:-"EasyDemo HardDemo env3"}
cd /rvg/build
pass=1
for c in $CONFIGS; do
  echo "=== [demo] mainRVGConfigRun Configs/$c.xml resolution=$RES threads=$THREADS ==="
  log=$OUT/rvg_$c.txt
  timeout 900 ./mainRVGConfigRun ../Configs/$c.xml $RES $THREADS > $log 2>&1
  rc=$?
  grep -E "^Setup|RVG BuildTime|RVG SearchTime|RVG Path Length" $log
  len=$(grep "RVG Path Length" $log | grep -oE '[0-9]+\.[0-9]+' | head -1)
  if [ $rc -ne 0 ] || [ -z "$len" ] || ! awk -v l="$len" 'BEGIN{exit !(l>0 && l<1e9)}'; then
    echo "[demo] $c: FAILED (rc=$rc, length='$len'); tail of log:"; tail -5 $log; pass=0
  else
    echo "[demo] $c: OK path length $len"
  fi
done
# Drawing of the solution path for the easy demo (uses matplotlib via generated python script)
echo "=== [demo] drawing EasyDemo solution ==="
(cd $OUT && timeout 900 /rvg/build/mainRVGConfigRun /rvg/Configs/EasyDemo.xml $RES $THREADS $OUT/EasyDemo.gif > $OUT/rvg_EasyDemo_draw.txt 2>&1) \
  && ls -la $OUT/EasyDemo.* || echo "[demo] (drawing failed, not counted)"
echo "=== [demo] Python bindings ==="
python3 /rvg/docker/demo_python.py $OUT || pass=0
if [ $pass -eq 1 ]; then echo "[demo] RESULT: PASS"; else echo "[demo] RESULT: FAIL"; fi
