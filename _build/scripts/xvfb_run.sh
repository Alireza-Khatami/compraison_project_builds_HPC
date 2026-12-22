#!/bin/bash
# usage: xvfb_run.sh CMD [ARGS...]  -- runs CMD under a virtual X display with software OpenGL (Xvfb + system Mesa llvmpipe).
E=/groups/czhang/axk230084/conda/envs/cmp_xvfb
D=$((100 + ${SLURM_JOB_ID:-$$} % 800))
export LIBGL_DRIVERS_PATH=/usr/lib64/dri
$E/bin/Xvfb :$D -screen 0 1280x1024x24 +extension GLX +render -noreset -ac >/dev/null 2>&1 &
XPID=$!
trap "kill $XPID 2>/dev/null" EXIT
sleep 3
export DISPLAY=:$D
"$@"
