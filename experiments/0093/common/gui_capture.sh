#!/bin/bash
# usage: gui_capture.sh DONE_GLOB EXTRA_SECS TIMEOUT_SECS -- CMD...
# Runs a program that ends in a blocking polyscope::show() under Xvfb, waits for its outputs
# (DONE_GLOB) or for the program to exit, then stops only that program and the Xvfb it started.
GLOB=$1; EXTRA=$2; TMO=$3; shift 4
E=/groups/czhang/axk230084/conda/envs/cmp_xvfb
D=$((100 + ${SLURM_JOB_ID:-$$} % 800))
export LIBGL_DRIVERS_PATH=/usr/lib64/dri
$E/bin/Xvfb :$D -screen 0 1280x1024x24 +extension GLX +render -noreset -ac >/dev/null 2>&1 &
XPID=$!
sleep 3; export DISPLAY=:$D
"$@" &
CPID=$!
T0=$SECONDS; RC=timeout
while kill -0 $CPID 2>/dev/null; do
  if ls $GLOB >/dev/null 2>&1; then echo "[gui_capture] outputs present after $((SECONDS-T0))s, waiting ${EXTRA}s"; sleep $EXTRA; RC=captured; break; fi
  [ $((SECONDS-T0)) -gt $TMO ] && break
  sleep 5
done
if kill -0 $CPID 2>/dev/null; then echo "[gui_capture] stopping pid $CPID ($RC)"; kill $CPID; sleep 3; kill -9 $CPID 2>/dev/null; else wait $CPID; RC="exited rc=$?"; fi
kill $XPID 2>/dev/null
echo "[gui_capture] result: $RC"
