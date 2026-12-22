#!/bin/bash
#SBATCH -p cpu-preempt
#SBATCH --time=00:30:00
#SBATCH --cpus-per-task=4
#SBATCH --mem=32G
# backtrace of a vmas_cli segfault with glibc's libSegFault (no gdb on the nodes): sbatch segv_vmas.sbatch MESH.off
source /groups/czhang/axk230084/source/_build/scripts/common.sh
use_gcc9; activate cmp_cxx
S=/groups/czhang/axk230084/source
cp $1 /groups/czhang/axk230084/tmp/segv_mesh.off; cd /groups/czhang/axk230084/tmp
which gdb valgrind
export SEGFAULT_SIGNALS="abrt segv"
LD_PRELOAD=/lib64/libSegFault.so $S/_build/scripts/xvfb_run.sh $S/VMAS-code/build_cli/vmas_cli segv_mesh.off --out /groups/czhang/axk230084/tmp/segv_out --auto-stop --max-iterations 50 --max-nb-spheres 351 --slow-down 0 2>&1 | tail -n 60
