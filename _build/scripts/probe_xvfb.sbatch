#!/bin/bash
#SBATCH -J probe_xvfb
#SBATCH --partition=cpu-preempt
#SBATCH --cpus-per-task=2
#SBATCH --time=00:10:00
hostname
E=/groups/czhang/axk230084/conda/envs/cmp_xvfb
ls $E/lib | grep -i -E "libGL|libglx|dri|libEGL" | head; find $E -name "*swrast*" -o -name "libglx*" | head
export LIBGL_DRIVERS_PATH=/usr/lib64/dri
$E/bin/Xvfb :77 -screen 0 1280x1024x24 +extension GLX +render -noreset -ac > /groups/czhang/axk230084/tmp/xvfb77.log 2>&1 &
sleep 4
export DISPLAY=:77
LIBGL_DEBUG=verbose glxinfo -B 2>&1 | head -30
grep -v "^>" /groups/czhang/axk230084/tmp/xvfb77.log | head
kill %1
